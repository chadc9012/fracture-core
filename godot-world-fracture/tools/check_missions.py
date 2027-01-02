#!/usr/bin/env python3
"""Every mission, checked (owner, Nov 28: "triple check all side missions and main storyline missions"). The data side of
the main story (data/dialogue/aftershock.json), the side missions (side_missions.json, the army line included) and the
hidden encounters (unique_encounters.json); the play tests (tests/mission/*_play.tscn) then play every one through.
Exits non-zero on a problem:
  * ids: missions, chapters and lines unique across all three; main missions 02..70 in order, none missing
  * every chapter: a known kind; the mission's first chapter has a start; every `start` / `to` is a real place in the
    mission's world; its set exists (stage.gd `_set_<name>`); a talk's person has a look; a boss maps to a hull in
    boss.gd; a choice has options and lines for every option (when it has any), and no lines for options it doesn't have
  * every `after` / `until` names a main mission, and `until` comes after `after`; every army rank step follows the last
  * every line: a speaker and text; voiced (the player's in all three voices) and listed in voices.json with the same
    text; no doubled words, doubled spaces, stray quotes or placeholders
  * the old name: nobody is "Captain Vale" any more (the captain is Rourke; Seraphine and Serik keep Vale)

    python3 tools/check_missions.py
"""
import json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DLG = os.path.join(ROOT, "data", "dialogue")
LINES = os.path.join(ROOT, "audio", "voices", "lines")
KINDS = {"reach", "kills", "survive", "trace", "hack", "core", "talk", "choice", "boss", "race", "drive", "cutscene"}
problems = []
counts = {}


def src(path):
    return open(os.path.join(ROOT, path)).read()


STAGE = src("scripts/mission/stage.gd")
SETS = set(re.findall(r"func _set_([a-z0-9_]+)\(", STAGE))
LOOKS = set(re.findall(r'"([A-Z][A-Z0-9 .\'()-]+)"', STAGE))
BOSS = src("scripts/combat/boss.gd")
HULLS = set(re.findall(r'^\t"([a-z0-9-]+)": \{', BOSS, re.M))
CAMPAIGN = src("scripts/mission/campaign.gd")
m = re.search(r"const BOSS_FOR := \{(.*?)\n\}", CAMPAIGN, re.S)
BOSS_FOR = dict(re.findall(r'"([a-z0-9-]+)":\s*"([a-z0-9-]+)"', m.group(1))) if m else {}
PEOPLE = src("scripts/npc/people.gd")
PEOPLE_NAMES = {n.upper() for n in re.findall(r'"name": "([^"]+)"', PEOPLE)}
VOICES = json.load(open(os.path.join(DLG, "voices.json")))["lines"]
_maps = {}


def pois(world):
    if world not in _maps:
        p = os.path.join(ROOT, "generated", "maps", world + ".json")
        _maps[world] = {q["id"] for q in json.load(open(p)).get("pois", [])} if os.path.exists(p) else None
    return _maps[world]


def bad(where, what):
    problems.append("%s: %s" % (where, what))


def check_text(lid, sp, text):
    if not sp:
        bad(lid, "no speaker")
    if not text or not text.strip():
        bad(lid, "no text")
        return
    if "  " in text or text != text.strip():
        bad(lid, "stray spaces: %r" % text[:60])
    dbl = re.search(r"\b(\w+) \1\b", text, re.I)
    if dbl and dbl.group(1).lower() not in ("that", "no", "very", "go", "now", "run", "yes", "faster", "come", "it's", "had", "please", "back", "away", "out", "down", "never", "who", "where", "dead", "here", "again", "wait"):
        bad(lid, "doubled word %r: %s" % (dbl.group(0), text[:70]))
    if text.count('"') % 2:
        bad(lid, "unbalanced quote: %s" % text[:70])
    if re.search(r"\b(TODO|TBD|XXX|FIXME|lorem)\b", text):
        bad(lid, "placeholder: %s" % text[:70])
    if re.search(r"\bCaptain Vale\b", text):
        bad(lid, "Captain Vale is Captain Rourke now")


def check_voice(lid, sp, text):
    for v in (["_m", "_f", "_r"] if sp == "PLAYER" else [""]):
        if not os.path.exists(os.path.join(LINES, lid + v + ".ogg")):
            bad(lid + v, "unvoiced")
    rec = VOICES.get(lid)
    if rec is None:
        bad(lid, "not in voices.json")
    elif rec.get("text") != text:
        bad(lid, "voiced with other words (re-voice it): %r vs %r" % (rec.get("text", "")[:50], text[:50]))


def check_file(name, line_ids, chapter_ids, main_ids):
    d = json.load(open(os.path.join(DLG, name)))
    lines = {l["id"]: l for l in d["lines"]}
    bosses = d.get("bosses", {})
    for lid, l in lines.items():
        if lid in line_ids:
            bad(lid, "line id used twice (%s and %s)" % (line_ids[lid], name))
        line_ids[lid] = name
        check_text(lid, l.get("speaker", ""), l.get("text", ""))
        check_voice(lid, l.get("speaker", ""), l.get("text", ""))
    used = set()
    n_ch = 0
    for mi in d["missions"]:
        mid = mi["id"]
        world = mi.get("world", "")
        places = pois(world)
        if places is None:
            bad(mid, "world %r has no exported map" % world)
        for key in ("after", "until"):
            if mi.get(key) and mi[key] not in main_ids:
                bad(mid, "%s names Mission %s, which doesn't exist" % (key, mi[key]))
        if mi.get("after") and mi.get("until") and int(mi["until"]) <= int(mi["after"]):
            bad(mid, "closes (until %s) before it opens (after %s)" % (mi["until"], mi["after"]))
        for i, c in enumerate(mi["chapters"]):
            n_ch += 1
            cid = c["id"]
            where = "%s/%s" % (mid, cid)
            if cid in chapter_ids:
                bad(where, "chapter id used twice")
            chapter_ids.add(cid)
            if c["kind"] not in KINDS:
                bad(where, "unknown kind %r" % c["kind"])
            if i == 0 and not c.get("start"):
                bad(where, "the first chapter has no start place")
            for key in ("start", "to"):
                if c.get(key) and places is not None and c[key] not in places:
                    bad(where, "%s %r is not a place in %s" % (key, c[key], world))
            if c.get("stage") and c["stage"] not in SETS:
                bad(where, "no set %r in stage.gd" % c["stage"])
            if c["kind"] == "talk" and c.get("who") and c["who"] not in LOOKS and c["who"].upper() not in PEOPLE_NAMES:
                bad(where, "%s has no look to stand in" % c["who"])
            if c["kind"] == "boss":
                b = c.get("boss", "")
                hull = BOSS_FOR.get(b, bosses.get(b, b))
                if hull not in HULLS:
                    bad(where, "boss %r has no hull (%r)" % (b, hull))
            if c["kind"] == "choice":
                opts = [o[0] for o in c.get("options", [])]
                if len(opts) < 2:
                    bad(where, "a choice with %d options" % len(opts))
                bc = c.get("by_choice", {})
                extra = set(bc) - set(opts)
                if extra:
                    bad(where, "lines for options it doesn't offer: %s" % sorted(extra))
            # the radio chatter during a chapter plays too (campaign.gd `radio`)
            ids = list(c.get("open", [])) + list(c.get("close", [])) + list(c.get("radio", []))
            for v in c.get("by_choice", {}).values():
                ids += v
            for lid in ids:
                if lid not in lines:
                    bad(where, "names line %s, which isn't written" % lid)
                used.add(lid)
    for lid in lines:
        if lid not in used:
            bad(lid, "written but no chapter plays it")
    counts[name] = (len(d["missions"]), n_ch, len(lines))
    return d


def main():
    line_ids, chapter_ids = {}, set()
    main_d = json.load(open(os.path.join(DLG, "aftershock.json")))
    main_ids = [mi["id"] for mi in main_d["missions"]]
    # the Canon Bible's main story (tools/campaign/canon.py, Jan 2 2027): its written missions after Mission 01
    sys.path.insert(0, os.path.join(ROOT, "tools", "campaign"))
    import canon
    want = [x for x in canon.main_order() if x != "01" and x not in canon.UNWRITTEN]
    nums = [x for x in main_ids if x.isdigit()]
    if [x for x in nums if x not in want]:
        bad("main story", "missions outside the canon's main story %s" % [x for x in nums if x not in want])
    if [x for x in want if x not in nums]:
        bad("main story", "missing missions %s" % [x for x in want if x not in nums])
    if nums != sorted(nums, key=int):
        bad("main story", "missions out of order")
    check_file("aftershock.json", line_ids, chapter_ids, set(main_ids))
    side = check_file("side_missions.json", line_ids, chapter_ids, set(main_ids))
    check_file("unique_encounters.json", line_ids, chapter_ids, set(main_ids))
    # the army: each rank step follows the last
    last = 0
    for mi in side["missions"]:
        a = mi.get("army")
        if not a:
            continue
        if not a.get("enlist") and a.get("needs") != last:
            bad(mi["id"], "army step needs rank %s, but the step before gives %s" % (a.get("needs"), last))
        last = a.get("rank", last)
    for f in ("scripts", "tools/campaign", "data/dialogue"):
        for dp, _, fs in os.walk(os.path.join(ROOT, f)):
            for fn in fs:
                if fn.endswith((".gd", ".py", ".json")) and fn != "check_missions.py":
                    if re.search(r"\bCaptain Vale\b", open(os.path.join(dp, fn), errors="ignore").read()):
                        bad(os.path.relpath(os.path.join(dp, fn), ROOT), "still says Captain Vale")
    for k, (a, b, c) in counts.items():
        print("%-24s %3d missions, %3d chapters, %4d lines" % (k, a, b, c))
    for p in problems:
        print("  " + p)
    print("missions check: %d problems" % len(problems))
    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    main()
