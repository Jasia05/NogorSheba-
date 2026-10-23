#!/usr/bin/env python3
"""Convert training metrics into the JSON the app's "About the AI" screen reads.

Accepted inputs (detected automatically):
  * metrics.txt written by tools/retrain*.ipynb
        class                  P      R   mAP50  mAP50-95
        Severe_Pothole     0.712  0.654   0.689     0.412
        ...
        all                0.701  0.640   0.672     0.398
        Background val images with any detection (conf 0.25): 3 / 120  OK
        black frame: no detections OK
  * the table Ultralytics prints after `model.val()` / `yolo val`
        Class  Images  Instances  Box(P  R  mAP50  mAP50-95)
          all     123        456  0.712  ...
  * results.csv from a training run (overall numbers only; uses the epoch with
    the best mAP50-95)

Usage:
  python3 tools/metrics_to_json.py metrics.txt
  python3 tools/metrics_to_json.py results.csv --model "YOLOv8n float32 416"
  # writes assets/models/model_metrics.json (use -o to change)

Only the standard library is used.
"""
import argparse
import csv
import datetime as dt
import json
import os
import re
import sys

CLASSES = ["Severe_Pothole", "Waterlogged_Road", "Road_Crack", "Open_Manhole"]
DEFAULT_OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "models",
                           "model_metrics.json")
NUM = r"([0-9]*\.?[0-9]+)"


def _metrics(p, r, m50, m5095):
    return {"precision": round(float(p), 4), "recall": round(float(r), 4),
            "mAP50": round(float(m50), 4), "mAP50_95": round(float(m5095), 4)}


def parse_text(text):
    """metrics.txt or the Ultralytics val printout."""
    classes, overall, notes = {}, None, []
    for raw in text.splitlines():
        line = raw.strip()
        if not line:
            continue
        # Ultralytics: name, images, instances, P, R, mAP50, mAP50-95
        m = re.match(rf"^(\S+)\s+\d+\s+\d+\s+{NUM}\s+{NUM}\s+{NUM}\s+{NUM}$", line)
        # metrics.txt: name, P, R, mAP50, mAP50-95
        m = m or re.match(rf"^(\S+)\s+{NUM}\s+{NUM}\s+{NUM}\s+{NUM}$", line)
        if m:
            name, values = m.group(1), m.groups()[1:]
            if name.lower() == "all":
                overall = _metrics(*values)
            else:
                classes[name] = _metrics(*values)
            continue
        m = re.match(r"^(\S+)\s+—?\s*no validation boxes", line)
        if m:
            classes[m.group(1)] = None
            continue
        if line.lower().startswith(("background", "black", "white", "grey", "gray")):
            notes.append(line)
    if overall is None and not classes:
        raise ValueError("no metrics table found")
    return {"overall": overall, "classes": classes, "notes": notes}


def parse_results_csv(path):
    with open(path, newline="") as f:
        rows = [{k.strip(): v.strip() for k, v in row.items() if k}
                for row in csv.DictReader(f)]
    if not rows:
        raise ValueError("results.csv is empty")
    key = "metrics/mAP50-95(B)"
    best = max(rows, key=lambda r: float(r.get(key) or 0))
    return {
        "overall": _metrics(best["metrics/precision(B)"], best["metrics/recall(B)"],
                            best["metrics/mAP50(B)"], best[key]),
        "classes": {},
        "notes": [f"From results.csv, best epoch {best.get('epoch', '?')} of {len(rows)} "
                  "(per-class numbers need metrics.txt)."],
    }


def convert(path, model=None):
    if path.lower().endswith(".csv"):
        data = parse_results_csv(path)
    else:
        with open(path, encoding="utf-8") as f:
            data = parse_text(f.read())
    classes = {c: data["classes"].get(c) for c in CLASSES}
    extra = sorted(set(data["classes"]) - set(CLASSES))
    if extra:
        print(f"note: ignoring unknown classes {extra}", file=sys.stderr)
    return {
        "placeholder": False,
        "source": os.path.basename(path),
        "generatedAt": dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "model": model,
        "overall": data["overall"],
        "classes": classes,
        "notes": data["notes"],
    }


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("input", help="metrics.txt, Ultralytics val output, or results.csv")
    ap.add_argument("-o", "--output", default=DEFAULT_OUT)
    ap.add_argument("--model", help='e.g. "YOLOv8n float32, 416 px"')
    args = ap.parse_args()
    out = convert(args.input, args.model)
    with open(args.output, "w", encoding="utf-8") as f:
        json.dump(out, f, indent=2, ensure_ascii=False)
        f.write("\n")
    o = out["overall"]
    print(f"✅ wrote {os.path.normpath(args.output)}")
    if o:
        print(f"   overall P {o['precision']:.3f}  R {o['recall']:.3f}  "
              f"mAP50 {o['mAP50']:.3f}  mAP50-95 {o['mAP50_95']:.3f}")
    for c, m in out["classes"].items():
        print(f"   {c:18} " + ("—" if m is None else
                               f"P {m['precision']:.3f}  R {m['recall']:.3f}  mAP50 {m['mAP50']:.3f}"))


if __name__ == "__main__":
    main()
