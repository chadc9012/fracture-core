#!/usr/bin/env python3
"""The fire team's barks at Fort Kessler (scripts/military/fort_duty.gd, owner Nov 28: "start" — the squadmates by name):
Private Teo Marsh, from the ARMY side missions, and Private Dana Kim, on every duty with you. Written to
data/dialogue/duty_lines.json (ids D_<who>_<event>_<n>), voiced by tools/make_voices.py. fort_duty.gd picks one line
per event and speaker; events: start_range / start_patrol / start_gate / checkpoint / contact / win / fail.

    python3 tools/duty_lines.py
"""
import json, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEO = "PRIVATE TEO MARSH"
KIM = "PRIVATE DANA KIM"
LINES = {
    ("teo", "start_range"): [(TEO, "Range day. Try not to show me up too badly, boss."),
                             (TEO, "Kovac says I'm still a disgrace on the range. I'm a smaller disgrace now.")],
    ("kim", "start_range"): [(KIM, "Lanes are hot. Short bursts, call your reloads.")],
    ("teo", "start_patrol"): [(TEO, "North wire again. I'll watch the left, you watch the scenery."),
                              (TEO, "Big sky, long fence. My favourite kind of boring.")],
    ("kim", "start_patrol"): [(KIM, "Kim, on your right. Keep the fence on our left and we'll see them first.")],
    ("teo", "start_gate"): [(TEO, "Raiders on the road. Same as always: we hold, they leave."),
                            (TEO, "Gate duty. Somebody tell them we're closed.")],
    ("kim", "start_gate"): [(KIM, "Garrison's set on the wall. We take the road.")],
    ("teo", "checkpoint"): [(TEO, "Checkpoint clear. Nothing but wind."), (TEO, "Fence is good here. On to the next.")],
    ("kim", "checkpoint"): [(KIM, "Clear. Moving.")],
    ("teo", "contact"): [(TEO, "Contact! Contact front! I said it right that time!"), (TEO, "Here they come. Stay on me!")],
    ("kim", "contact"): [(KIM, "Eyes on! Engaging!"), (KIM, "Raiders, twelve o'clock!")],
    ("teo", "win"): [(TEO, "That's the job. Coffee's on me. It's terrible, but it's on me."),
                     (TEO, "Everyone's still here. I'll never get tired of saying that.")],
    ("kim", "win"): [(KIM, "Clean. Nobody's bleeding. I'll take it.")],
    ("teo", "fail"): [(TEO, "We'll get it next time. We always get it next time.")],
    ("kim", "fail"): [(KIM, "Regroup. Again.")],
}


def main():
    out = {"version": 1, "source": "tools/duty_lines.py", "lines": []}
    for (who, ev), seq in LINES.items():
        for n, (sp, text) in enumerate(seq, 1):
            out["lines"].append({"id": "D_%s_%s_%d" % (who, ev, n), "speaker": sp, "text": text, "who": who, "event": ev})
    json.dump(out, open(os.path.join(ROOT, "data", "dialogue", "duty_lines.json"), "w"), indent=1, ensure_ascii=False)
    print("duty lines: %d" % len(out["lines"]))


if __name__ == "__main__":
    main()
