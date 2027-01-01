#!/usr/bin/env python3
"""The main story's builder: reads the chapter files in tools/campaign/story/ (ch1.py: Chapter 1 — The Awakening,
Missions 2–10 from the owner's Dec 6 scripts; ch2.py onward) and writes data/dialogue/aftershock.json, the story the
campaign runner plays (scripts/mission/aftershock.gd). Mission 1 — The Day Everything Changed — is Mission 01
(scripts/mission/mission_01.gd), the established opening. (Until Dec 6 this file held the Nov 22 screenplays for
Missions 2–7 inline; the owner's new scripts replaced them, so MISSIONS here starts empty.)

Every spoken line is the owner's, verbatim and in the script's order (stage directions are left to the scene). The
OPERATOR speaks as PLAYER (voiced for the body the player built). Each chapter: its scene's lines as the opening
cutscene, its gameplay objective in the runner's kinds, the after-lines as its close.

    python3 tools/campaign/aftershock.py      # writes data/dialogue/aftershock.json
"""
import json, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

N, O = "NOVA", "PLAYER"
VOSS, SERA, RAINER, WARD, KAEL, COLE = "VOSS", "SERAPHINE", "RAINER", "WARD", "KAEL", "COLE"


def L(sp, *texts):
    return [(sp, t) for t in texts]


MISSIONS = [
]

# the set each chapter plays on (scripts/mission/stage.gd `_set_<name>`): the scene's place, its people and their shots
STAGES = {
}
# staged moments a line sets off (stage.gd `act`): chapter -> {spoken text: act}
ACTS = {}

# the boss ids campaign.gd BOSS_FOR already maps to a hull
KNOWN_BOSSES = {"vyrak", "crownkeeper", "fracture-heart", "convergence", "fracture-commander", "subject-zero",
                "fracture-executioner", "siege-beast", "harbinger", "archive-warden"}

KINDS = {"reach", "kills", "survive", "trace", "hack", "core", "talk", "choice", "boss", "race", "drive", "cutscene", "slice"}


def load_story():
    """Missions 8 onward: the chapter files in tools/campaign/story/ (ch1.py: Missions 8–10, ch2.py …), each mission
    tagged with its chapter; their sets, staged moments and boss hulls join the tables above."""
    import glob, importlib.util, sys
    here = os.path.join(os.path.dirname(os.path.abspath(__file__)), "story")
    sys.path.insert(0, here)
    for m in MISSIONS:
        m.setdefault("chapter", [1, "The Aftershock"])
    bosses = {}
    for path in sorted(glob.glob(os.path.join(here, "ch*.py")), key=lambda p: int(os.path.basename(p)[2:-3])):
        spec = importlib.util.spec_from_file_location(os.path.basename(path)[:-3], path)
        mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mod)
        for m in mod.MISSIONS:
            m["chapter"] = list(mod.CHAPTER)
            MISSIONS.append(m)
        STAGES.update(getattr(mod, "STAGES", {}))
        ACTS.update(getattr(mod, "ACTS", {}))
        bosses.update(getattr(mod, "BOSSES", {}))
    return bosses


def main():
    bosses = load_story()
    out = {"version": 1, "chapter": "World Fracture — the main story (Chapter 1 — The Aftershock onward)",
           "bosses": bosses,
           "source": "The owner's Chapter 1 screenplays (Nov 22), Missions 2–7, every spoken line verbatim in the script's order "
                     "(tools/campaign/aftershock.py); Missions 8 onward from tools/campaign/story/ch*.py. Mission 1 is "
                     "Mission 01 (scripts/mission/mission_01.gd).",
           "missions": [], "lines": []}
    for m in MISSIONS:
        n = [0]

        def ids(seq, m=m, n=n):
            res = []
            for sp, text in seq:
                n[0] += 1
                lid = "A%s_%03d" % (m["id"], n[0])
                out["lines"].append({"id": lid, "mission": m["id"], "speaker": sp, "text": text})
                res.append(lid)
            return res

        mo = {k: v for k, v in m.items() if k != "chapters"}
        mo["chapters"] = []
        for c in m["chapters"]:
            assert c["kind"] in KINDS, c["kind"]
            co = {k: v for k, v in c.items() if k not in ("open", "close", "by_choice", "radio", "parts")}
            co["id"] = "A" + c["id"]
            co["open"] = ids(c["open"])
            co["close"] = ids(c["close"])
            if c.get("parts"):
                # named groups of lines a `slice` mission plays at its own moments (scripts/mission/m146/memory_slice.gd)
                co["parts"] = {k: ids(v) for k, v in c["parts"].items()}
            if c.get("radio"):
                co["radio"] = ids(c["radio"])   # called out during the objective (campaign.gd `_radio_step`)
            if "by_choice" in c:
                co["by_choice"] = {k: ids(v) for k, v in c["by_choice"].items()}
            if c["id"] in STAGES:
                co["stage"] = STAGES[c["id"]]
            if c["id"] in ACTS:
                by_text = {l["text"]: l["id"] for l in out["lines"] if l["id"] in co["open"] + co["close"]}
                co["acts"] = {by_text[t]: a for t, a in ACTS[c["id"]].items()}
            mo["chapters"].append(co)
        out["missions"].append(mo)
    path = os.path.join(ROOT, "data", "dialogue", "aftershock.json")
    json.dump(out, open(path, "w"), indent=1, ensure_ascii=False)
    ids = [c["id"] for m in out["missions"] for c in m["chapters"]]
    assert len(ids) == len(set(ids)), "duplicate chapter ids"
    for m in out["missions"]:
        for c in m["chapters"]:
            if c["kind"] == "boss":
                assert c["boss"] in bosses or c["boss"] in KNOWN_BOSSES, c["boss"]
    print("aftershock: %d missions, %d chapters, %d lines" % (len(out["missions"]), sum(len(m["chapters"]) for m in out["missions"]), len(out["lines"])))


if __name__ == "__main__":
    main()
