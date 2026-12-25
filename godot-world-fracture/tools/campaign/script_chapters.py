#!/usr/bin/env python3
"""Drafts a chapter file's missions from the owner's scripts when they follow the conversation's later layout
(Opening cinematic / Objective … / Major encounter — <boss> with Phase sections / closing sections): one chapter per
objective, the boss with its phase lines as radio call-outs, the cutscenes around them; every line read by place with
R(). It prints Python for the chapter file — a draft to read and keep, not a build step.

    python3 tools/campaign/script_chapters.py conv-5-missions-65-onward.txt 65 70 CONV5
"""
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import script_parse as sp

WORLDS = [  # (keywords in the script's Location line, world, start POI, objective POIs)
    (("thalassia",), "thalassia", "th-port", ["th-central-plaza", "th-research", "th-garden", "th-market"]),
    (("frostveil", "frost"), "frostveil", "fv-camp", ["fv-crevasses", "fv-spine", "fv-station", "fv-cave"]),
    (("aetherion", "first seal"), "skyhaven", "sk-view", ["sk-abbey", "sk-wind", "sk-light", "sk-airport"]),
    (("nexus",), "nexus", "nexus-harbor", ["nexus-central-plaza", "nexus-bastion", "nexus-mall", "nexus-university"]),
    (("solara", "glass"), "solara", "solara-dunegate", ["colonnade", "sunken-arcology", "ribcage", "solar-array"]),
    (("verdant", "forest"), "eldergrove", "eg-airport", ["eg-village", "eg-falls", "eg-shrine"]),
    (("wasteland", "ashen"), "wastelands", "wl-old-highway", ["wl-crater", "vault-gate"]),
    ((), "shattered-reefs", "sr-drift", ["sr-fracture", "sr-echo", "sr-vault", "sr-spire", "sr-deep", "sr-ruins"]),
]
SKIP = ("premise", "environment", "visual", "music", "reward", "optional", "continuity", "production", "persistent",
        "atmosphere", "main objectives", "gameplay objectives", "mission identity", "story premise", "chapter ")
HULLS = ["outer-seal-guardian", "relay-guardian", "archive-warden", "fracture-guardian", "ascendant-construct", "colossus",
         "watcher-sentinel", "research-guardian", "astravore", "lockdown-warden", "fracture-commander", "subject-zero"]


SMALL = {"a", "an", "the", "of", "to", "in", "on", "for", "and", "or", "at", "by", "with", "from", "that", "is"}


def tcase(t):
    w = t.split()
    return " ".join(x if (i and x.lower() in SMALL) else x[:1].upper() + x[1:] for i, x in enumerate(w))


def slug(t):
    return re.sub(r"[^a-z0-9]+", "_", t.lower()).strip("_")[:28].rstrip("_")


def kind_of(title):
    t = title.lower()
    if any(w in t for w in ("defend", "protect", "hold", "survive", "defense")):
        return "survive", ' "amount": 70,'
    if any(w in t for w in ("defeat", "assault", "clear", "fight", "break the", "stop the")):
        return "kills", ' "amount": 9,'
    if any(w in t for w in ("restore", "activate", "align", "open", "rebuild", "reconstruct", "disable", "repair", "synchron")):
        return "hack", ' "amount": 3,'
    if any(w in t for w in ("cross", "reach", "enter", "follow", "descend", "approach", "travel", "navigate")):
        return "reach", ""
    return "trace", ""


def main():
    src, lo, hi, const = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4]
    path = os.path.join(sp.DOCS, src)
    text = open(path).read()
    out, stages, bosses = [], {}, {}
    hull_i = 0
    for mid in range(lo, hi + 1):
        m = str(mid)
        block = sp.mission_text(path, m)
        title = re.search(r"Mission %s\s*[:—–-]\s*([^\n<*]+)" % m, block).group(1).strip()
        loc = (re.search(r"\*\*Location:\*\*\s*([^\n]*)", block) or re.search(r"Location:\*?\*?\s*([^\n]*)", block))
        loc = loc.group(1).strip() if loc else "The original network"
        w = next(x for x in WORLDS if not x[0] or any(k in loc.lower() for k in x[0]))
        secs = sp.sections(path, m)
        chs, letter, poi_i = [], iter("ABCDEFGHIJKLMNOPQRSTUVWXYZ"), 0
        boss = None
        def ref(*ix):
            return " + ".join('R(%s, "%d", %s)' % (m, i, const) for i in ix) or "[]"
        i = 0
        while i < len(secs):
            s, low = secs[i], secs[i]["title"].lower()
            st = re.sub(r"^\d+\.\s*", "", s["title"]).strip()
            if "opening cinematic" in low:
                name = st.split("—", 1)[-1].strip()
                chs.append(dict(kind="cutscene", title=name, open=[i], start=True, stage="command_post" if not chs else "void"))
            elif low.startswith("objective") or "gameplay sequence" in low:
                name = re.sub(r"^(objective|gameplay sequence)\s*[A-Z0-9]*\s*[:—–-]\s*", "", st, flags=re.I).strip() or st
                k, amt = kind_of(name)
                c = dict(kind=k, title=name, amt=amt, close=[i] if s["lines"] else [], label=name, stage="street_battle" if k in ("survive", "kills") else "chamber")
                if k not in ("survive", "kills", "hack") or True:
                    c["to"] = w[3][poi_i % len(w[3])]; poi_i += 1
                if k == "survive" and s["lines"]:
                    c["radio"], c["close"] = [i], []
                chs.append(c)
            elif "major encounter" in low or "major boss" in low:
                name = re.sub(r"^.*?major (boss|encounter)( encounter)?\s*[—–:-]\s*", "", st, flags=re.I).strip()
                c = dict(kind="boss", title=name, open=[i] if s["lines"] else [], radio=[], close=[], stage="chamber")
                j = i + 1
                while j < len(secs) and (secs[j]["title"].lower().startswith(("phase", "introduction"))):
                    if secs[j]["title"].lower().startswith("introduction"):
                        c["open"].append(j)
                    elif secs[j]["lines"]:
                        c["radio"].append(j)
                    j += 1
                # the last phase's lines close the fight
                if c["radio"]:
                    c["close"] = [c["radio"].pop()]
                boss = "%s-%s" % (m, slug(name).replace("_", "-")[:24])
                bosses[boss] = HULLS[hull_i % len(HULLS)]; hull_i += 1
                c["boss"], c["boss_name"] = boss, name
                chs.append(c)
                i = j
                continue
            elif s["lines"] and not any(k in low for k in SKIP):
                name = st.split("—", 1)[-1].strip()
                if chs and chs[-1]["kind"] == "cutscene" and "closing" not in low:
                    chs[-1]["open"].append(i)
                else:
                    chs.append(dict(kind="cutscene", title=name[:1].upper() + name[1:], open=[i], stage="memory"))
            i += 1
        out.append('    # =========================================================================================== MISSION %s' % m)
        out.append('    {"id": "%s", "title": %r, "region": %r, "world": "%s",' % (m, title, loc.replace("→", "—"), w[1]))
        out.append('     "beat": "From the owner\'s script", "chapters": [')
        for c in chs:
            cid = m + next(letter)
            stages[cid] = c["stage"]
            if c["title"].lower() in ("closing cinematic", "opening cinematic", "ending cinematic", "ending", "closing"):
                c["title"] = title if c["title"].lower().startswith("opening") else title + ": Aftermath"
            c["title"] = tcase(c["title"])
            parts = ['"id": "%s"' % cid, '"title": %r' % c["title"], '"location": %r' % loc.split("→")[-1].strip().upper(), '"kind": "%s"' % c["kind"]]
            if c.get("start"):
                parts.append('"start": "%s"' % w[2])
            if c.get("to"):
                parts.append('"to": "%s"' % c["to"])
            if c.get("amt"):
                parts.append(c["amt"].strip().rstrip(","))
            if c["kind"] == "boss":
                parts += ['"boss": "%s"' % c["boss"], '"boss_name": %r' % c["boss_name"], '"label": %r' % ("Defeat " + c["boss_name"])]
            elif c["kind"] != "cutscene":
                parts.append('"label": %r' % c["label"])
            parts.append('"music": "%s"' % slug(c["title"]))
            parts.append('"open": %s' % ref(*c.get("open", [])))
            if c.get("radio"):
                parts.append('"radio": %s' % ref(*c["radio"]))
            parts.append('"close": %s' % ref(*c.get("close", [])))
            out.append("        {" + ", ".join(parts) + "},")
        out.append("    ]},")
    print("\n".join(out))
    print("STAGES_ADD = %r" % stages)
    print("BOSSES_ADD = %r" % bosses)


if __name__ == "__main__":
    main()
