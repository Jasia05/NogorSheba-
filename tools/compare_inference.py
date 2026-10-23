#!/usr/bin/env python3
"""Run the app's .tflite model on an image in Python and print the top detections,
so they can be compared with the app's self-test / debug output.

Preprocessing modes:
  (default)      Ultralytics-style: letterbox with cv2 INTER_LINEAR resize and gray
                 (114) padding, RGB, 0..1 — what the model saw during validation.
  --nearest      Same letterbox but nearest-neighbour resize — what the app does.
  --app-input    The image is the exact 416×416 model input PNG saved from the app's
                 debug overlay ("Save model input"); no preprocessing at all. Results
                 should then match the app's detections exactly.

Decoding (YOLOv8 [1, 4+classes, anchors], threshold, NMS IoU 0.45, top 5) mirrors
lib/services/detector_worker.dart.

Usage (needs: pip install ai-edge-litert==1.3.0 numpy opencv-python-headless):
    python3 tools/compare_inference.py assets/test/pothole_test.jpg
    python3 tools/compare_inference.py assets/test/pothole_test.jpg --nearest
    python3 tools/compare_inference.py model_input_123.png --app-input
"""

import argparse
import sys

import numpy as np

PAD = 114
NMS_IOU = 0.45
MAX_DETECTIONS = 5


def load_interpreter(model_path):
    for module in ("ai_edge_litert.interpreter", "tflite_runtime.interpreter"):
        try:
            mod = __import__(module, fromlist=["Interpreter"])
            return mod.Interpreter(model_path=model_path), module
        except ImportError:
            continue
    import tensorflow as tf  # last resort

    return tf.lite.Interpreter(model_path=model_path), "tensorflow.lite"


def read_rgb(path):
    """RGB uint8 HxWx3 with EXIF orientation applied (like cv2.imread)."""
    try:
        import cv2

        bgr = cv2.imread(path, cv2.IMREAD_COLOR)
        if bgr is None:
            raise FileNotFoundError(path)
        return cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB)
    except ImportError:
        from PIL import Image, ImageOps

        return np.asarray(ImageOps.exif_transpose(Image.open(path)).convert("RGB"))


def letterbox(rgb, size, nearest=False):
    """Ultralytics LetterBox(center=True). Returns (image, scale, pad_x, pad_y)."""
    h, w = rgb.shape[:2]
    r = min(size / h, size / w)
    new_w, new_h = int(round(w * r)), int(round(h * r))
    dw, dh = (size - new_w) / 2, (size - new_h) / 2
    if (w, h) != (new_w, new_h):
        if nearest:
            # Same sampling as the app: pixel centre → source index
            xs = np.minimum(((np.arange(new_w) + 0.5) * w / new_w).astype(int), w - 1)
            ys = np.minimum(((np.arange(new_h) + 0.5) * h / new_h).astype(int), h - 1)
            resized = rgb[ys][:, xs]
        else:
            import cv2

            resized = cv2.resize(rgb, (new_w, new_h), interpolation=cv2.INTER_LINEAR)
    else:
        resized = rgb
    top, left = int(round(dh - 0.1)), int(round(dw - 0.1))
    out = np.full((size, size, 3), PAD, dtype=np.uint8)
    out[top:top + new_h, left:left + new_w] = resized
    return out, (new_w, new_h), (left, top)


def iou(a, b):
    x1, y1 = max(a[0], b[0]), max(a[1], b[1])
    x2, y2 = min(a[2], b[2]), min(a[3], b[3])
    inter = max(0.0, x2 - x1) * max(0.0, y2 - y1)
    union = (a[2] - a[0]) * (a[3] - a[1]) + (b[2] - b[0]) * (b[3] - b[1]) - inter
    return inter / union if union > 0 else 0.0


def decode(output, labels, size, content, pad, threshold):
    """[4+nc, N] → detections in frame-normalised xyxy (letterbox removed)."""
    out = output[0]
    nc = min(out.shape[0] - 4, len(labels))
    scores = out[4:4 + nc]
    cls = scores.argmax(axis=0)
    best = scores.max(axis=0)
    dets = []
    cw, ch = content
    px, py = pad
    for i in np.nonzero(best >= threshold)[0]:
        cx, cy, bw, bh = (float(v) for v in out[:4, i])
        if max(cx, cy, bw, bh) > 1.5:  # pixel space → 0..1 (same rule as the app)
            cx, cy, bw, bh = cx / size, cy / size, bw / size, bh / size

        def fx(v):
            return float(np.clip((v * size - px) / cw, 0, 1))

        def fy(v):
            return float(np.clip((v * size - py) / ch, 0, 1))

        box = (fx(cx - bw / 2), fy(cy - bh / 2), fx(cx + bw / 2), fy(cy + bh / 2))
        if box[2] > box[0] and box[3] > box[1]:
            dets.append((float(best[i]), labels[int(cls[i])], box))
    dets.sort(key=lambda d: -d[0])
    kept = []
    for d in dets:
        if all(iou(d[2], k[2]) <= NMS_IOU for k in kept):
            kept.append(d)
    return kept[:MAX_DETECTIONS]


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("image")
    ap.add_argument("--model", default="assets/models/road_hazard_model.tflite")
    ap.add_argument("--labels", default="assets/models/labels.txt")
    ap.add_argument("--threshold", type=float, default=0.25)
    group = ap.add_mutually_exclusive_group()
    group.add_argument("--nearest", action="store_true")
    group.add_argument("--app-input", action="store_true")
    args = ap.parse_args()

    labels = [l.strip() for l in open(args.labels) if l.strip()]
    interp, runtime = load_interpreter(args.model)
    interp.allocate_tensors()
    inp = interp.get_input_details()[0]
    shape = [int(v) for v in inp["shape"]]
    channels_first = shape[1] == 3
    size = shape[2] if channels_first else shape[1]

    rgb = read_rgb(args.image)
    if args.app_input:
        if rgb.shape[:2] != (size, size):
            sys.exit(f"--app-input expects a {size}x{size} image, got {rgb.shape[1]}x{rgb.shape[0]}")
        # Content area unknown here: report boxes relative to the 416 input
        boxed, content, pad, mode = rgb, (size, size), (0, 0), "app input (as-is)"
    else:
        boxed, content, pad = letterbox(rgb, size, nearest=args.nearest)
        mode = "nearest (app-style)" if args.nearest else "INTER_LINEAR (Ultralytics)"

    x = boxed.astype(np.float32) / 255.0
    x = x.transpose(2, 0, 1)[None] if channels_first else x[None]
    interp.set_tensor(inp["index"], x)
    interp.invoke()
    output = interp.get_tensor(interp.get_output_details()[0]["index"])

    dets = decode(output, labels, size, content, pad, args.threshold)
    h, w = rgb.shape[:2]
    print(f"model={args.model} runtime={runtime} input={shape} preprocessing={mode}")
    print(f"image={args.image} {w}x{h} content={content[0]}x{content[1]} pad=({pad[0]},{pad[1]}) threshold={args.threshold}")
    print(f"mean input RGB = {tuple(round(float(v), 4) for v in x.reshape(3, -1).mean(axis=1)) if channels_first else ''}")
    if not dets:
        print("no detections")
    for score, label, (x1, y1, x2, y2) in dets:
        print(f"  {label:18} {score:.3f}  box(norm xyxy)=({x1:.3f}, {y1:.3f}, {x2:.3f}, {y2:.3f})")


if __name__ == "__main__":
    main()
