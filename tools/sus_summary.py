#!/usr/bin/env python3
"""Summarise SUS (System Usability Scale) results exported from the app
(Evaluation tools → Usability survey → Export CSV).

Accepts one or more CSV files (e.g. one per phone) and prints:
  * number of participants, mean, SD, median, min/max, 95 % confidence interval
  * grade on the Sauro–Lewis curved scale and Bangor et al. adjective
  * mean per question and per survey language

Scores are recomputed from q1..q10 (odd items: answer − 1, even items: 5 − answer,
sum × 2.5) so a hand-edited CSV can't drift from the method.

Usage:
  python3 tools/sus_summary.py nogorsheba_sus.csv [more.csv ...]
"""
import csv
import math
import statistics
import sys

# Sauro & Lewis (2016) curved grading scale.
GRADES = [(84.1, "A+"), (80.8, "A"), (78.9, "A-"), (77.2, "B+"), (74.1, "B"),
          (72.6, "B-"), (71.1, "C+"), (65.0, "C"), (62.7, "C-"), (51.7, "D"), (0, "F")]
T95 = {1: 12.706, 2: 4.303, 3: 3.182, 4: 2.776, 5: 2.571, 6: 2.447, 7: 2.365, 8: 2.306,
       9: 2.262, 10: 2.228, 11: 2.201, 12: 2.179, 13: 2.160, 14: 2.145, 15: 2.131,
       16: 2.120, 17: 2.110, 18: 2.101, 19: 2.093, 20: 2.086, 25: 2.060, 30: 2.042}


def sus(answers):
    if len(answers) != 10 or any(a < 1 or a > 5 for a in answers):
        raise ValueError(f"need 10 answers from 1 to 5, got {answers}")
    return 2.5 * sum((a - 1) if i % 2 == 0 else (5 - a) for i, a in enumerate(answers))


def grade(score):
    return next(g for cut, g in GRADES if score >= cut)


def adjective(score):  # Bangor, Kortum & Miller (2009)
    return ("Excellent" if score >= 85 else "Good" if score >= 71 else
            "OK" if score >= 51 else "Poor" if score >= 39 else "Awful")


def t_value(df):
    if df in T95:
        return T95[df]
    keys = sorted(k for k in T95 if k <= df)
    return T95[keys[-1]] if df < 30 else 1.96


def main(paths):
    rows = []
    for p in paths:
        with open(p, newline="", encoding="utf-8") as f:
            for r in csv.DictReader(f):
                answers = [int(r[f"q{i}"]) for i in range(1, 11)]
                rows.append((r.get("participant", "?"), r.get("language", "?"), answers))
    if not rows:
        sys.exit("No responses found.")
    scores = [sus(a) for _, _, a in rows]
    n = len(scores)
    mean = statistics.mean(scores)
    sd = statistics.stdev(scores) if n > 1 else 0.0
    print(f"=== SUS · {n} participant(s) ===")
    print(f"Mean SUS: {mean:.1f}  (SD {sd:.1f}, median {statistics.median(scores):.1f}, "
          f"min {min(scores):.1f}, max {max(scores):.1f})")
    if n > 1:
        half = t_value(n - 1) * sd / math.sqrt(n)
        print(f"95% CI: {mean - half:.1f} – {mean + half:.1f}")
    print(f"Grade: {grade(mean)} (Sauro–Lewis)  ·  Adjective: {adjective(mean)} (Bangor et al.)")
    print("Benchmark: 68 is the average SUS across many studies.")
    if n < 12:
        print(f"Note: with {n} participants the interval is wide; 12+ is recommended.")

    print("\nMean answer per question (1 = strongly disagree … 5 = strongly agree):")
    labels = ["use frequently (+)", "unnecessarily complex (−)", "easy to use (+)",
              "need technical support (−)", "well integrated (+)", "inconsistent (−)",
              "quick to learn (+)", "cumbersome (−)", "felt confident (+)", "had to learn a lot (−)"]
    for i, label in enumerate(labels):
        vals = [a[i] for _, _, a in rows]
        print(f"  Q{i + 1:<2} {label:28} {statistics.mean(vals):.2f}")

    langs = {}
    for (_, lang, _), s in zip(rows, scores):
        langs.setdefault(lang, []).append(s)
    if len(langs) > 1:
        print("\nBy survey language:")
        for lang, v in sorted(langs.items()):
            print(f"  {lang}: n={len(v)}, mean {statistics.mean(v):.1f}")

    print("\nPer participant:")
    for (pid, lang, _), s in zip(rows, scores):
        print(f"  {pid:6} {lang:3} {s:5.1f}")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1:])
