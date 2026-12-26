#!/usr/bin/env python3
"""Story pacing audit (review step 3, Dec 25). Reads data/dialogue/aftershock.json, prints per-act load and flags:
placeholder objective labels, 3+ identical objectives in a row, thin missions (<25 spoken lines), long same-world runs.
Exits non-zero only on placeholder labels (the one thing the player sees as broken).   python3 tools/check_pacing.py"""
import json, os, sys, collections
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ms = json.load(open(os.path.join(ROOT, "data", "dialogue", "aftershock.json")))["missions"]
bad = 0
acts = collections.defaultdict(list)
for m in ms:
    ch = m["chapters"]
    lines = sum(len(c["open"]) + len(c["close"]) for c in ch)
    acts[m["chapter"][0]].append((m["id"], lines, len(ch), m.get("world")))
    for c in ch:
        if c["kind"] != "cutscene" and "gameplay sequence" in (c.get("label") or "").lower():
            print("PLACEHOLDER label:", m["id"], c["id"]); bad += 1
    k = [c["kind"] for c in ch]
    for i in range(len(k) - 2):
        if k[i] == k[i + 1] == k[i + 2] and k[i] not in ("cutscene",):
            print("3 in a row (%s): mission %s" % (k[i], m["id"]))
for a, v in sorted(acts.items()):
    print("act %2d: %2d missions, avg %3.0f lines, avg %.1f segments, %d thin, worlds %d" % (a, len(v), sum(x[1] for x in v) / len(v), sum(x[2] for x in v) / len(v), sum(1 for x in v if x[1] < 25), len({x[3] for x in v})))
run = best = 1
for a, b in zip(ms, ms[1:]):
    run = run + 1 if a.get("world") == b.get("world") else 1
    best = max(best, run)
print("longest same-world run: %d missions" % best)
sys.exit(1 if bad else 0)
