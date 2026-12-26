#!/usr/bin/env python3
"""The phone build's mission score (Dec 26: the APK had grown to 2325 MB, past GitHub's 2 GiB release limit, and no phone
build had been published since Dec 6). Run by the APK workflow on the build machine's checkout only, before the import:
the per-mission score (audio/score, ~270 MB of Vorbis at 32 kHz) is re-encoded mono at 22.05 kHz, about a quarter
smaller, the way phone games ship their music, and the spoken lines (audio/voices) at 16 kHz. The radio's songs are
left alone. The computer keeps the originals.

    python3 tools/phone_audio.py        (needs ffmpeg)
"""
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def main() -> int:
    before = after = n = 0
    # the score at 22.05 kHz; the spoken lines at 16 kHz, phone-call quality (the radio's songs are left alone)
    jobs = [(os.path.join(ROOT, "audio", "score"), "22050"), (os.path.join(ROOT, "audio", "voices"), "16000")]
    for top, rate in jobs:
        b, a, k = _folder(top, rate)
        before += b
        after += a
        n += k
    print("phone audio: %d files, %.0f MB -> %.0f MB" % (n, before / 1e6, after / 1e6))
    return 0


def _folder(top: str, rate: str):
    before = after = n = 0
    for root, _d, files in os.walk(top):
        for f in files:
            if not f.endswith(".ogg"):
                continue
            p = os.path.join(root, f)
            tmp = p + ".phone.ogg"
            r = subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", p, "-c:a", "libvorbis", "-q:a", "-1", "-ac", "1", "-ar", rate, tmp])
            if r.returncode != 0 or not os.path.exists(tmp):
                print("kept " + os.path.relpath(p, ROOT))
                continue
            b, a = os.path.getsize(p), os.path.getsize(tmp)
            if a < b:
                os.replace(tmp, p)
                before += b
                after += a
                n += 1
            else:
                os.remove(tmp)
    return before, after, n


if __name__ == "__main__":
    sys.exit(main())
