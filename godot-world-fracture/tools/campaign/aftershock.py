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
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))     # canon.py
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


def apply_canon(out):
    """the Canon Bible (tools/campaign/canon.py, owner Jan 2 2027): the main story keeps only its 70-mission spine, in the
    bible's order, each mission stamped with its new number and chapter; the missions that left it go to
    data/dialogue/story_side.json (played from the SIDE MISSIONS board, side_missions.py merges them in, each opening
    after the main mission it used to follow) or data/dialogue/story_dlc.json (kept for the space DLC); a mission written
    twice is dropped for the one it merged into. Ids, lines and voices stay as they are."""
    import canon
    written = [m["id"] for m in out["missions"]]
    canon.check(written)
    order = {mid: i for i, mid in enumerate(canon.main_order())}
    main, side, dlc = [], [], []
    for m in out["missions"]:
        pl = canon.place(m["id"])
        if pl["track"] == "main":
            m["no"] = pl["no"]
            m["chapter"] = pl["chapter"]
            main.append(m)
        elif pl["track"] == "dlc":
            dlc.append(m)
        elif pl["track"] != "merged":
            m["category"] = "origin" if pl["track"] == "origin" else ("story" if pl["track"] == "story" else pl["track"])
            m["story_id"] = m["id"]
            before = [x for x in canon.main_order() if x.isdigit() and int(x) < int(m["id"])]
            m["after"] = before[-1]
            m["giver"] = next((l["speaker"] for c in m["chapters"] for lid in c["open"] for l in [line_of(out, lid)]
                               if l["speaker"] not in ("NOVA", "PLAYER")), "NOVA")
            m["id"] = "A" + m["id"]
            side.append(m)
    main.sort(key=lambda m: order[m["id"]])
    keep = lambda ms: {m.get("story_id", m["id"]) for m in ms}
    lines_of = lambda ms: [l for l in out["lines"] if l["mission"] in keep(ms)]
    side_doc = {"version": 1, "source": "tools/campaign/aftershock.py apply_canon: the story missions that left the main story",
                "bosses": out["bosses"], "missions": side, "lines": lines_of(side)}
    dlc_doc = {"version": 1, "source": "tools/campaign/aftershock.py apply_canon: kept for the space DLC, The Voices Beyond",
               "bosses": out["bosses"], "missions": dlc, "lines": lines_of(dlc)}
    out["missions"] = main
    out["lines"] = lines_of(main)
    out["canon"] = {"bible": "docs/story/CANON_BIBLE.md", "unwritten": canon.UNWRITTEN}
    return out, side_doc, dlc_doc


_LINE = {}


def line_of(out, lid):
    if not _LINE:
        _LINE.update({l["id"]: l for l in out["lines"]})
    return _LINE[lid]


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
    out, side, dlc = apply_canon(out)
    for name, doc in (("story_side.json", side), ("story_dlc.json", dlc)):
        json.dump(doc, open(os.path.join(ROOT, "data", "dialogue", name), "w"), indent=1, ensure_ascii=False)
    path = os.path.join(ROOT, "data", "dialogue", "aftershock.json")
    json.dump(out, open(path, "w"), indent=1, ensure_ascii=False)
    ids = [c["id"] for m in out["missions"] for c in m["chapters"]]
    assert len(ids) == len(set(ids)), "duplicate chapter ids"
    for m in out["missions"]:
        for c in m["chapters"]:
            if c["kind"] == "boss":
                assert c["boss"] in bosses or c["boss"] in KNOWN_BOSSES, c["boss"]
    print("story side: %d missions, DLC: %d missions" % (len(side["missions"]), len(dlc["missions"])))
    print("aftershock: %d missions, %d chapters, %d lines" % (len(out["missions"]), sum(len(m["chapters"]) for m in out["missions"]), len(out["lines"])))


if __name__ == "__main__":
    main()
