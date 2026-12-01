# The model story: from "everything is a pothole" to a working detector

This is how the first NogorSheba model failed, how the failure was traced to its
training labels, and how it was fixed. Numbers marked **[fill in]** come from the
final training run and field test; everything else was measured during development.

## 1. Symptom

On the phone, the first model (YOLOv8n, int8 TFLite) reported **"Severe Pothole"
at about 62 %** almost everywhere:

| Input | Old model |
|---|---|
| Clean roads (5 photos) | "Pothole" 0.62 on all 5 |
| Curtains and rooms (10 photos) | "Pothole" 0.31–0.62 |
| Closed manhole covers (4 photos) | "Pothole" up to 0.62 |
| Lens covered: black, white, grey frames | "Pothole" 0.50–0.62 |
| Classes other than pothole | never predicted |

A constant score on a black frame cannot come from the image. It meant either the
app fed the model the wrong input, or the model had learned something unrelated to
the content.

## 2. Ruling out the app

Before blaming the model, the app pipeline was checked:

- **Preprocessing.** `tools/compare_inference.py` runs the same TFLite file in Python
  on the exact 416 × 416 tensor the phone used (saved by the app's debug self-test).
  App and Python gave the same boxes and scores.
- **Colour order.** The RGBA and BGRA camera paths gave identical results.
- **Letterboxing and box placement** were fixed and verified separately.

The app was faithful to the model. The model itself was wrong.

## 3. Root cause: fake labels in the training notebook

The original Colab notebook (`tools/original_training_notebook.ipynb`, cell 1) copied each image and then
looked for a YOLO `.txt` label next to it. When there was none, it **wrote one**:

```python
lbl = img.rsplit('.', 1)[0] + '.txt'
if os.path.exists(lbl):
    shutil.copy(lbl, f"{master_dir}/train/labels/")
else:
    base = os.path.splitext(os.path.basename(img))[0]
    with open(f"{master_dir}/train/labels/{base}.txt", 'w') as f:
        f.write("0 0.5 0.5 0.4 0.3\n")   # class 0 (pothole), centred box
```

The datasets did not have YOLO `.txt` files:

- `chitholian/annotated-potholes-dataset` stores its boxes as **VOC XML**, so its real
  boxes were ignored and every image got the fake label.
- `atulyakumar98/pothole-detection-dataset` is a classification set with "normal"
  (undamaged) road photos — they were **also** labelled "pothole in the centre".

So the training data said: *every picture contains a pothole in the middle, 40 % wide
and 30 % tall*. The model learned exactly that, which is why it answered "pothole" for
curtains and black frames.

**Why exactly 62 %?** The int8 export quantised the class scores just before the final
sigmoid, so the model could never output more than about 0.62, and only in coarse
steps. A model that is "always sure it's a pothole" therefore always said 0.62.

## 4. The fix

A new training notebook (`tools/retrain.ipynb` for Colab, `tools/retrain_kaggle.ipynb`
for Kaggle) never invents labels:

1. **Real labels only.** VOC XML is converted to YOLO boxes; Roboflow datasets bring
   their own boxes; images without real labels are **skipped** and counted.
2. **Class mapping by name**, e.g. RDD2022 D00/D10/D20 → road crack and D40 →
   pothole; "open/uncovered manhole" → open manhole; a closed manhole cover is
   dropped because it is not a hazard.
3. **Background images (about 12 %)** with no boxes: our own photos (curtains, walls,
   floors, covered lens), blank black/grey/white frames, and undamaged roads — so the
   model learns what is *not* a hazard.
4. **Checks before training:** box counts per class (it stops below 150), and real
   boxes drawn on sample images for a human to check.
5. **Evaluation after training:** precision, recall and mAP per class, false
   detections on background images, and a check that blank frames give no detection.
6. **Export:** int8 calibrated on our own data at first; then **float32**, because int8
   still capped scores at 0.72 in steps of about 0.07. float32 gives smooth scores and
   runs on the iPhone GPU (Metal).
7. **Thresholds re-tuned** in `lib/config/app_constants.dart` on a small test set of
   39 photos (11 hazards, 28 hard negatives).

## 5. Before and after

| Measure | Old model | New model |
|---|---|---|
| Blank frames (black/white/grey) | "Pothole" 0.50–0.62 | **0.00** (no detection) |
| Clean roads (5) | "Pothole" 0.62 on all | 4 near zero, 1 snowy road 0.42 *(int8 retrain)* |
| Curtains and rooms (10) | "Pothole" 0.31–0.62 | 8 near zero, 2 curtains "Waterlogged" 0.50 *(int8 retrain)* |
| Classes ever predicted | pothole only | all four |
| Test set at the 60 % alert threshold (39 photos) | — | 5 / 11 hazards with the right type, 1 wrong type, 1 false alarm in 28 |
| Inference on iPhone 15 Pro Max | — | **[fill in]** ms (Benchmark screen) |
| Validation mAP50 (all classes) | not meaningful (fake labels) | **[fill in]** (`tools/metrics_to_json.py`) |
| Per-class precision / recall | — | **[fill in]** |
| Field test accuracy (street photos) | — | **[fill in]** (`tools/field_eval.py`) |
| False alarms on hazard-free street photos | — | **[fill in]** |

## 6. What is still weak

- **Road cracks** are often missed: thin cracks are hard to see at 416 px.
- **Curtains, dark cloth and shiny floors** can still look like water.
- **Night, rain on the lens and motion blur** lower accuracy.
- The test set is small; the field test (`tools/field_eval.py`) is the real measure.

Because of this, the AI only **suggests** a type and severity: an officer reviews every
report before it reaches the public map, and the dashcam needs the same hazard in 4 of 6
frames at ≥ 60 % before it warns.

## 7. Lessons

1. A suspiciously **constant** output is a data problem until proven otherwise.
2. **Look at the labels**, drawn on the images, before training.
3. Test with inputs that must give *nothing*: blank frames, curtains, empty roads.
4. Compare app and Python on the **same tensor** to separate app bugs from model bugs.
5. Quantisation can hide or create problems in the score range; check the output
   range after export.
