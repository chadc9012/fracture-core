# Adds score.json cues for the given missions' chapters (one per chapter's `music`), typed by the chapter's kind.
import json, sys
lo, hi = int(sys.argv[1]), int(sys.argv[2])
a = json.load(open("data/dialogue/aftershock.json"))
p = "data/music/score.json"
sc = json.load(open(p))
TYPE = {"cutscene": "mystery", "trace": "mystery", "hack": "mystery", "slice": "mystery", "boss": "boss", "reach": "tension",
        "talk": "tension", "survive": "action", "kills": "action", "core": "action"}
PROMPT = {
    "tension": "Cinematic tension, %s in %s, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable",
    "mystery": "Mysterious cinematic exploration music, %s in %s, glassy synth textures, low strings, slow, curious, loopable",
    "action": "Driving hybrid orchestral combat music, %s in %s, taiko and snare, urgent strings, brass hits, 132 bpm, loopable",
    "emotional": "Restrained emotional cinematic underscore, %s in %s, soft strings and piano, slow, loopable",
    "boss": "Epic cinematic boss battle music, %s in %s, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable",
    "grand": "Grand cinematic orchestral finale, %s in %s, swelling brass and choir, wide and vast, 70 bpm, loopable",
}
n = 0
for m in a["missions"]:
    if not (lo <= int(m["id"]) <= hi):
        continue
    ms = sc["missions"].setdefault(m["id"], {"title": m["title"], "cues": {}})
    for c in m["chapters"]:
        cue = c.get("music")
        if not cue or cue in ms["cues"]:
            continue
        t = TYPE.get(c["kind"], "mystery")
        if c["kind"] == "cutscene" and c["title"].endswith("Aftermath"):
            t = "emotional"
        ms["cues"][cue] = {"scene": c["title"], "type": t, "direction": c["title"], "prompt": PROMPT[t] % (c["title"].lower(), m["title"])}
        n += 1
json.dump(sc, open(p, "w"), indent=1, ensure_ascii=False)
print("cues added", n)
