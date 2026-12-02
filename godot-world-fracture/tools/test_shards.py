#!/usr/bin/env python3
"""Every Godot test, split into balanced shards for CI (.github/workflows/godot-tests.yml).

  python3 tools/test_shards.py            -> every test, one per line
  python3 tools/test_shards.py 3 8        -> shard 3 of 8 (0-based)

A test is a scene under tests/ (run as `godot --headless --path . res://<scene>`) or a script under tests/ that
`extends SceneTree` (run with `--script`); tests/tools/ holds look-dev shots, not tests. Shards are filled longest
first into the lightest shard, by the seconds in tools/test_times.txt (an unlisted test counts as 20 s), so the long
mission runs land one to a shard and the rest even out round them.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DEFAULT_S = 20.0


def tests() -> list[str]:
    out = []
    for dirpath, dirs, files in os.walk(os.path.join(ROOT, "tests")):
        rel_dir = os.path.relpath(dirpath, ROOT)
        if rel_dir == os.path.join("tests", "tools") or rel_dir.startswith(os.path.join("tests", "tools") + os.sep):
            dirs[:] = []
            continue
        for f in files:
            rel = os.path.join(rel_dir, f)
            if f.endswith(".tscn"):
                out.append(rel)
            elif f.endswith(".gd"):
                with open(os.path.join(dirpath, f), encoding="utf-8", errors="replace") as fh:
                    if any(line.startswith("extends SceneTree") for line in fh):
                        out.append(rel)
    return sorted(out)


def times() -> dict[str, float]:
    t = {}
    path = os.path.join(HERE, "test_times.txt")
    if os.path.exists(path):
        for line in open(path, encoding="utf-8"):
            parts = line.split()
            if len(parts) >= 2 and not line.startswith("#"):
                try:
                    t[parts[0]] = float(parts[1])
                except ValueError:
                    pass
    return t


def shards(n: int) -> list[list[str]]:
    t = times()
    load = [0.0] * n
    out: list[list[str]] = [[] for _ in range(n)]
    for test in sorted(tests(), key=lambda x: (-t.get(x, DEFAULT_S), x)):
        i = min(range(n), key=lambda k: (load[k], k))
        out[i].append(test)
        load[i] += t.get(test, DEFAULT_S)
    return out


if __name__ == "__main__":
    if len(sys.argv) == 3:
        for test in shards(int(sys.argv[2]))[int(sys.argv[1])]:
            print(test)
    else:
        for test in tests():
            print(test)
