#!/usr/bin/env python3
"""Evaluate a NogorSheba field test (the CSV exported from the app's
Evaluation tools → Field test).

Prints, for the photos you labelled in the street:
  * per-class precision / recall / F1 and overall accuracy
  * a confusion matrix (also saved as a PNG if matplotlib is installed)
  * false alarms on "none" photos and missed hazards
  * accuracy by lighting (day / night)
  * inference time: average, 95th percentile, min, max

Each photo counts once, with the app's own rule: among detections at or above
the threshold, the most severe one decides the photo's class (ties → higher
confidence); no detection → "none".

Usage:
  python3 tools/field_eval.py nogorsheba_field_test.csv
  python3 tools/field_eval.py field.csv --threshold 0.6     # re-decide at 60 %
  python3 tools/field_eval.py field.csv --sweep             # recall vs false alarms
  python3 tools/field_eval.py field.csv --png confusion.png

Only the standard library is needed; matplotlib is optional (for the PNG).
"""
import argparse
import csv
import math
import os
import statistics
import sys

CLASSES = ["severePothole", "openManhole", "waterloggedRoad", "roadCrack", "none"]
NICE = {"severePothole": "Severe pothole", "openManhole": "Open manhole",
        "waterloggedRoad": "Waterlogging", "roadCrack": "Road crack", "none": "No hazard"}
LABEL_TO_CLASS = {"Severe_Pothole": "severePothole", "Open_Manhole": "openManhole",
                  "Waterlogged_Road": "waterloggedRoad", "Road_Crack": "roadCrack"}

# Same numbers as lib/config/app_constants.dart (severity).
BASE = {"openManhole": 4.0, "severePothole": 3.5, "waterloggedRoad": 3.0, "roadCrack": 2.0}
FULL_SIZE_AREA, SIZE_WEIGHT, PROXIMITY_WEIGHT, DISTANT_PENALTY = 0.15, 1.0, 0.5, 0.5


def dart_round(x):
    """Dart's round(): halves away from zero."""
    return int(math.floor(x + 0.5)) if x >= 0 else -int(math.floor(-x + 0.5))


def severity(cls, x, y, w, h):
    """lib/services/severity.dart assessSeverity()."""
    size = min(1.0, max(0.0, math.sqrt(max(0.0, w) * max(0.0, h)) / math.sqrt(FULL_SIZE_AREA)))
    proximity = min(1.0, max(0.0, ((y + h) - 0.5) / 0.5))
    score = BASE[cls] - DISTANT_PENALTY + SIZE_WEIGHT * size + PROXIMITY_WEIGHT * proximity
    return min(5, max(1, dart_round(score)))


def parse_detections(text):
    out = []
    for part in filter(None, (text or "").split(";")):
        label, score, x, y, w, h = part.split(":")
        cls = LABEL_TO_CLASS.get(label)
        if cls:
            out.append((cls, float(score), float(x), float(y), float(w), float(h)))
    return out


def decide(detections, threshold):
    """lib/services/report_assessment.dart assessPhotoDetections()."""
    best = None
    for cls, score, x, y, w, h in detections:
        if score < threshold:
            continue
        key = (severity(cls, x, y, w, h), score)
        if best is None or key > best[0]:
            best = (key, cls)
    return best[1] if best else "none"


def load(path):
    with open(path, newline="", encoding="utf-8") as f:
        rows = list(csv.DictReader(f))
    if not rows:
        sys.exit("The CSV has no rows.")
    for r in rows:
        r["_dets"] = parse_detections(r.get("detections", ""))
        r["_ms"] = float(r["inference_ms"]) if r.get("inference_ms") else None
    return rows


def predictions(rows, threshold):
    if threshold is None:
        return [r["predicted"] for r in rows]
    raw = min(float(r.get("raw_threshold") or 0) for r in rows)
    if threshold < raw:
        print(f"note: detections were only kept down to {raw:.2f}; "
              f"results below that threshold are incomplete", file=sys.stderr)
    return [decide(r["_dets"], threshold) for r in rows]


def metrics(truth, pred):
    m = {t: {p: 0 for p in CLASSES} for t in CLASSES}
    for t, p in zip(truth, pred):
        m[t][p] += 1
    per = {}
    for c in CLASSES:
        tp = m[c][c]
        fp = sum(m[t][c] for t in CLASSES) - tp
        fn = sum(m[c].values()) - tp
        prec = tp / (tp + fp) if tp + fp else None
        rec = tp / (tp + fn) if tp + fn else None
        f1 = 2 * prec * rec / (prec + rec) if prec and rec else None
        per[c] = (prec, rec, f1, tp + fn)
    return m, per


def pct(v):
    return "  —  " if v is None else f"{100 * v:5.1f}%"


def report(rows, pred, threshold_label):
    truth = [r["ground_truth"] for r in rows]
    m, per = metrics(truth, pred)
    n = len(rows)
    acc = sum(t == p for t, p in zip(truth, pred)) / n
    print(f"\n=== NogorSheba field test · {n} photos · threshold {threshold_label} ===")
    print(f"Overall accuracy: {100 * acc:.1f}%\n")
    print(f"{'class':18}{'precision':>10}{'recall':>9}{'F1':>8}{'photos':>8}")
    for c in CLASSES:
        p, r, f1, support = per[c]
        print(f"{NICE[c]:18}{pct(p):>10}{pct(r):>9}{pct(f1):>8}{support:>8}")

    print("\nConfusion matrix (rows = really there, columns = AI said)")
    short = {"severePothole": "Pothole", "openManhole": "Manhole",
             "waterloggedRoad": "Water", "roadCrack": "Crack", "none": "None"}
    print(" " * 10 + "".join(f"{short[c]:>9}" for c in CLASSES))
    for t in CLASSES:
        print(f"{short[t]:10}" + "".join(f"{m[t][p]:>9}" for p in CLASSES))

    none_rows = [p for t, p in zip(truth, pred) if t == "none"]
    hazard_rows = [p for t, p in zip(truth, pred) if t != "none"]
    if none_rows:
        fa = sum(p != "none" for p in none_rows)
        print(f"\nFalse alarms on hazard-free photos: {fa} / {len(none_rows)} "
              f"({100 * fa / len(none_rows):.1f}%)")
    if hazard_rows:
        missed = sum(p == "none" for p in hazard_rows)
        wrong = sum(p not in ("none", t) for t, p in zip(truth, pred) if t != "none")
        print(f"Hazards missed: {missed} / {len(hazard_rows)} · "
              f"found but wrong type: {wrong}")

    by_light = {}
    for r, t, p in zip(rows, truth, pred):
        by_light.setdefault(r.get("lighting", "?"), []).append(t == p)
    if len(by_light) > 1 or "night" in by_light:
        print("\nBy lighting:")
        for k, v in sorted(by_light.items()):
            print(f"  {k:6} {sum(v):>3} / {len(v):<3} correct ({100 * sum(v) / len(v):.1f}%)")

    ms = sorted(r["_ms"] for r in rows if r["_ms"] is not None)
    if ms:
        p95 = ms[round(0.95 * (len(ms) - 1))]
        print(f"\nInference time on the phone ({len(ms)} photos): "
              f"avg {statistics.mean(ms):.1f} ms · p95 {p95:.1f} ms · "
              f"min {ms[0]:.1f} · max {ms[-1]:.1f}  "
              f"[{rows[0].get('delegate', '?')}]")
    return m


def sweep(rows):
    truth = [r["ground_truth"] for r in rows]
    print("\nThreshold sweep (photo-level):")
    print(f"{'threshold':>10}{'accuracy':>10}{'hazard recall':>15}{'false alarms':>14}")
    for th in [x / 20 for x in range(4, 18)]:
        pred = [decide(r["_dets"], th) for r in rows]
        acc = sum(t == p for t, p in zip(truth, pred)) / len(rows)
        hz = [(t, p) for t, p in zip(truth, pred) if t != "none"]
        no = [p for t, p in zip(truth, pred) if t == "none"]
        rec = sum(t == p for t, p in hz) / len(hz) if hz else float("nan")
        fa = sum(p != "none" for p in no) / len(no) if no else float("nan")
        print(f"{th:>10.2f}{100 * acc:>9.1f}%{100 * rec:>14.1f}%{100 * fa:>13.1f}%")


def save_png(m, path, title):
    try:
        import matplotlib
        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
    except ImportError:
        print(f"\n(matplotlib not installed — no PNG. pip install matplotlib)")
        return
    data = [[m[t][p] for p in CLASSES] for t in CLASSES]
    fig, ax = plt.subplots(figsize=(6.5, 5.5))
    im = ax.imshow(data, cmap="Blues")
    labels = [NICE[c] for c in CLASSES]
    ax.set_xticks(range(len(CLASSES)), labels, rotation=30, ha="right")
    ax.set_yticks(range(len(CLASSES)), labels)
    ax.set_xlabel("AI prediction")
    ax.set_ylabel("Ground truth (street)")
    ax.set_title(title)
    top = max(max(r) for r in data) or 1
    for i, row in enumerate(data):
        for j, v in enumerate(row):
            ax.text(j, i, v, ha="center", va="center",
                    color="white" if v > top / 2 else "black")
    fig.colorbar(im, ax=ax, fraction=0.046)
    fig.tight_layout()
    fig.savefig(path, dpi=150)
    print(f"\nConfusion matrix saved: {path}")


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("csv")
    ap.add_argument("--threshold", type=float,
                    help="re-decide every photo at this confidence (default: the app's decision)")
    ap.add_argument("--sweep", action="store_true", help="print a threshold sweep")
    ap.add_argument("--png", help="confusion-matrix PNG path "
                                  "(default: <csv name>_confusion.png)")
    args = ap.parse_args()
    rows = load(args.csv)
    label = f"{args.threshold:.2f}" if args.threshold is not None else \
        f"{rows[0].get('threshold', '?')} (app)"
    m = report(rows, predictions(rows, args.threshold), label)
    if args.sweep:
        sweep(rows)
    png = args.png or os.path.splitext(args.csv)[0] + "_confusion.png"
    save_png(m, png, f"NogorSheba field test (n={len(rows)}, threshold {label})")


if __name__ == "__main__":
    main()
