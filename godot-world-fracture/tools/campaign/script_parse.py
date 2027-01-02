#!/usr/bin/env python3
"""Reads the owner's mission scripts (docs/story/fracture-descent/conv-*.txt, markdown as the conversations hold them)
into numbered sections of spoken lines, verbatim, so a chapter file can name its lines by place instead of retyping them.

    python3 tools/campaign/script_parse.py <script file> <mission number>     # prints the sections and their lines

The script's own format: a speaker in bold on its own line ("**Mara:**") with the line in quotes below it, or on the same
line ("**Mara:** \"…\""); a run of quoted paragraphs under one speaker is one line each. Headings (#, ##, ###) start
sections. On-screen text (a quoted line with no speaker) is left out; the chapter file adds it as TERMINAL lines.

`refs(script, mission, "3:1-4,5:2")` returns [(SPEAKER, text), …] for sections 3 (lines 1–4) and 5 (line 2).
"""
import os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
DOCS = os.path.join(ROOT, "docs", "story", "fracture-descent")

# the script's names for the cast -> the game's speakers
NAMES = {
    "player": "PLAYER", "player operator": "PLAYER", "operator": "PLAYER", "the player": "PLAYER",
    "nova": "NOVA", "mara": "MARA", "mara voss": "MARA", "lieutenant mara voss": "MARA", "lt. mara voss": "MARA",
    "rook": "ROOK", "elias rook": "ROOK", "sergeant elias rook": "ROOK", "sergeant rook": "ROOK",
    "kade": "KADE", "commander kade": "KADE", "sera kade": "KADE", "commander sera kade": "KADE",
    "cole": "COLE", "captain cole": "COLE",
    "first keeper": "THE FIRST KEEPER", "the first keeper": "THE FIRST KEEPER",
    "harbinger": "THE HARBINGER", "the harbinger": "THE HARBINGER",
    "captain cole's recorded voice": "COLE", "recorded voice — captain cole": "COLE", "recorded voice — mara": "MARA",
    "recorded voice — unknown child": "CHILD",
    "sera nahl": "SERA NAHL", "sera": "SERA NAHL", "aren voss": "AREN", "marshal kael": "KAEL", "regent": "NAMELESS REGENT", "maintenance custodian": "MAINTENANCE CUSTODIAN", "administrative voice": "ADMINISTRATIVE VOICE", "continuation commander": "CONTINUATION COMMANDER", "independent verifier": "INDEPENDENT VERIFIER", "continuation arbiter": "CONTINUATION ARBITER", "administrative recorder": "ADMINISTRATIVE RECORDER", "original issuing authority": "ORIGINAL ISSUING AUTHORITY", "extension authority": "EXTENSION AUTHORITY", "origin registrar": "ORIGIN REGISTRAR", "archive technician": "ARCHIVE TECHNICIAN", "delegation witness": "DELEGATION WITNESS", "delegation warden": "DELEGATION WARDEN", "dr. voss": "DR. ELIAN VOSS", "dr. elian voss": "DR. ELIAN VOSS", "nova gameplay guidance": "NOVA", "redaction commander": "REDACTION COMMANDER", "original witness": "ORIGINAL WITNESS", "witness sentinel": "WITNESS SENTINEL", "index keeper": "INDEX KEEPER", "territorial witness": "TERRITORIAL WITNESS", "reciprocal witness": "RECIPROCAL WITNESS", "review witness": "REVIEW WITNESS", "maintenance witness": "MAINTENANCE WITNESS", "last unnamed": "THE LAST UNNAMED", "regent, recorded": "NAMELESS REGENT", "sixth participant — historical recording": "SIXTH PARTICIPANT",
    "the listener": "LISTENER", "listener": "LISTENER",
    "dr. sen": "ILYRA SEN", "dr. ilyra sen": "ILYRA SEN", "ilyra sen": "ILYRA SEN", "ilyra": "ILYRA SEN",
}

_cache = {}


# speakers already cast (tools/make_voices.py CAST): a bold label that names one of them opens a line even unquoted
KNOWN = set(re.findall(r'^\s+"([^"]+)": \(', open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "make_voices.py")).read(), re.M)) | {"PLAYER"}


def speaker(raw):
    k = raw.strip().strip("*").strip().rstrip(":").strip()
    k = re.sub(r"\s*\(.*?\)\s*", " ", k).split(",")[0].strip()
    return NAMES.get(k.lower(), k.upper())


def _clean(t):
    t = t.strip()
    t = re.sub(r"\s+", " ", t)
    if t and t[0] in "\"“":
        t = t[1:]
    if t and t[-1] in "\"”":
        t = t[:-1]
    return t.strip()


def mission_text(path, mid):
    """the block of the script for one mission: from its MISSION heading to the next mission's (or the next turn)"""
    text = open(path).read()
    pat = re.compile(r"^(?:<WritingBlock[^>]*>)?#{1,3}\s*(?:World Fracture\s*[—-]\s*)?(?:MISSION|Mission)\s*0*%d\b[^\n]*$" % int(mid), re.M)
    starts = [m.start() for m in pat.finditer(text)]
    if not starts:
        raise KeyError("no Mission %s heading in %s" % (mid, path))
    # the heading that opens the script itself: the first one followed by a section heading soon after
    start = starts[0]
    for s in starts:
        win = text[s:s + 3000].split("=====ROLE:")[0]      # a heading in a summary must not borrow the next turn's sections
        if "# 1." in win or "## Mission premise" in win:
            start = s
            break
    # a heading in an earlier turn's summary or handoff ("# MISSION 141 — …" closing Mission 140) holds no script: when
    # the chosen heading's turn has no spoken lines, take the first heading whose turn does
    def _spoken(s):
        return len(re.findall(r"^\*\*[^*\n]{1,60}:\*\*\s*\S", text[s:].split("=====ROLE:")[0], re.M))
    if _spoken(start) < 5:
        for s in starts:
            if _spoken(s) >= 5:
                start = s
                break
    nxt = re.compile(r"^(?:<WritingBlock[^>]*>)?#{1,3}\s*(?:World Fracture\s*[—-]\s*)?(?:MISSION|Mission)\s*0*(\d+)\b|^=====ROLE:|^:::\s*$|</WritingBlock>", re.M)
    end = len(text)
    for m in nxt.finditer(text, start + 1):
        if m.group(1) and int(m.group(1)) == int(mid):
            continue
        end = m.start()
        break
    return text[start:end]


# from Mission 159 the owner's scripts give most lines unquoted after a name ("**Serin:** I stayed."): any bold label that
# reads as a speaker — one to five words, capitalised, not one of the scripts' field labels — opens a line there
_FIELDS = {"location", "chapter", "mission", "mission type", "objective", "objectives", "music", "camera", "enemies", "enemy",
           "reward", "rewards", "gameplay", "phase", "note", "notes", "mechanic", "mechanics", "setting", "time", "duration",
           "weakness", "weak point", "attacks", "attack", "ability", "abilities", "boss", "result", "outcome", "choice", "hint",
           "tone", "theme", "goal", "purpose", "type", "status", "level", "difficulty", "unlock", "unlocks", "next mission",
           "consequence", "consequences", "discovery", "record", "environment", "visual", "audio", "sound", "action",
           "player action", "ui", "hud", "prompt", "title", "estimated playtime", "primary characters", "characters",
           "classification", "designation", "threat level", "origin", "appearance", "boss mechanic", "combat waves", "boss identity", "boss type", "arena", "background"}
def _speakerish(label):
    l = label.strip()
    if not l or l.lower() in _FIELDS or len(l.split()) > 5 or not l[0].isupper():
        return False
    return all(w[:1].isupper() or w.lower() in ("of", "the", "a", "an", "to", "from", "in", "on", "—", "-") or w[:1].isdigit() for w in l.replace("—", " ").split())

def sections(path, mid):
    key = (path, mid)
    if key in _cache:
        return _cache[key]
    block = mission_text(path, mid)
    out = [{"title": "(top)", "lines": []}]
    who = None
    for raw in block.split("\n"):
        line = raw.strip()
        h = re.match(r"^(#{1,4})\s+(.*)$", line)
        if h:
            out.append({"title": h.group(2).strip(), "lines": []})
            who = None
            continue
        if not line:
            continue
        m = re.match(r"^\*\*([^*]{1,60}?):\*\*\s*(.*)$", line)
        if m:
            who = speaker(m.group(1))
            rest = m.group(2).strip()
            if rest and rest[0] in "\"“":
                out[-1]["lines"].append((who, _clean(rest)))
            elif rest and (m.group(1).strip().lower() in NAMES or who in KNOWN or (int(mid) >= 159 and _speakerish(m.group(1)))):
                out[-1]["lines"].append((who, _clean(rest)))    # "**Maelin:** I recognize…" (unquoted, conv-9 from Mission 133)
            elif rest:
                who = None      # "**Objective:** …": not a speaker
            elif int(mid) >= 188 and not (m.group(1).strip().lower() in NAMES or who in KNOWN or _speakerish(m.group(1))):
                who = None
            continue
        if who and line[0] in "\"“":
            out[-1]["lines"].append((who, _clean(line)))
            continue
        if who and int(mid) >= 188 and line[0] not in "*-<|>#" and not re.match(r"\d+[.)]\s", line):
            out[-1]["lines"].append((who, _clean(line)))    # from Mission 188 the name stands alone and the line follows unquoted
            continue
        who = None
    out = [s for s in out if s["title"] != "(top)" or s["lines"]]
    if int(mid) >= 159:     # "My name is **Tavian Rell**.": bold inside a spoken line is emphasis, not text
        for s in out:
            s["lines"] = [(w, re.sub(r"\*\*([^*]+)\*\*", r"\1", t)) for w, t in s["lines"]]
    _cache[key] = out
    return out


def refs(path, mid, spec):
    """'3:1-4,5,7:2' -> the lines (1-based) of those sections, in that order"""
    secs = sections(path, mid)
    res = []
    for part in [p.strip() for p in spec.split(",") if p.strip()]:
        if ":" in part:
            si, rng = part.split(":")
            lines = secs[int(si)]["lines"]
            if "-" in rng:
                a, b = rng.split("-")
                res += lines[int(a) - 1:int(b)]
            else:
                res.append(lines[int(rng) - 1])
        else:
            res += secs[int(part)]["lines"]
    return res


if __name__ == "__main__":
    path = sys.argv[1] if os.path.exists(sys.argv[1]) else os.path.join(DOCS, sys.argv[1])
    for i, s in enumerate(sections(path, sys.argv[2])):
        print("[%d] %s" % (i, s["title"]))
        for j, (sp, t) in enumerate(s["lines"], 1):
            print("    %d %s: %s" % (j, sp, t))
