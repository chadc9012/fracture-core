#!/usr/bin/env python3
"""Gives every giver of the nine small maps' side missions (Jan 1 2027) a look in stage.gd EXTRAS and a Kokoro voice in
data/dialogue/kokoro_cast.json: gender from the first name, outfit from the title, voice picked by a hash of the name.
Idempotent: a name already in either file keeps its row."""
import json, os, re, sys
HERE = os.path.dirname(__file__)
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
FEMALE = set("""BRIONY WILHELMINA LUCINDA CLEMENTINE HANNAH ROSE OONA MARGIT LYSANDRA ISOLDE ISOLT ODALYS ANAIS JUNO RUTH LENA NAOMI TAMSIN
 MARISOL MIRABEL ORSOLA PERPETUA ROSALIND ROSALIE DOROTHEA CALLIOPE ORLA TESS TEMPEST BEATRIX ASTRID ISADORA AGATHA HESTER SABINE ULRIKA
 DELIA DOLORES ELSPETH LOLA NELL PENNY MARIGOLD PRUDENCE PAOLA GRACE NADIA MARGERY SABINE RAVEN ROSE""".split())
NEUTRAL_RAVEN_FEMALE = True
MALE_VOICES = ["am_eric", "am_puck", "am_fenrir", "am_liam", "am_onyx", "am_echo", "bm_fable", "bm_lewis"]
FEMALE_VOICES = ["af_sky", "af_nicole", "af_river", "af_sarah", "af_aoede", "af_alloy", "af_nova", "bf_isabella", "bf_alice", "bf_emma", "bf_lily"]
OUTFIT = [
    (("ACOLYTE", "PRIESTESS", "PRECENTOR", "SHRINEKEEPER", "PILGRIM", "SEXTON", "HERMIT", "OLD ", "WIDOW"), "npc-elder"),
    (("RANGER", "WARDEN ", "SURVEYOR", "NOMAD", "SCAVENGER", "GUIDE", "NATURALIST", "DIVER", "STORMWATCHER", "KEEPER"), "npc-hunter"),
    (("ENGINEER", "FOREMAN", "MILLWRIGHT", "MECHANIC", "DOCKBOSS", "ROPEWRIGHT", "BOATWRIGHT", "HUBMASTER", "LINESWOMAN",
      "SIGNALMAN", "CONTROLLER", "WIRELESS", "BRIDGEKEEPER", "SHOP STEWARD", "FERRYMAN", "SKIPPER"), "npc-engineer"),
    (("CONSTABLE", "CUSTOMS", "QUARTERMASTER", "HARBOURER", "TOWNWARDEN", "RIVERWARDEN"), "npc-swat"),
    (("HERBALIST", "VOLCANOLOGIST", "PROFESSOR", "HISTORIAN", "ARCHAEOLOGIST", "LUMINIST", "CURATOR", "PRISMWARDEN", "TEACHER",
      "CLERK", "COMMODORE", "MAYOR", "GUILDMASTER", "HARBOURMASTER", "PORTMASTER", "CARAVAN", "REEVE", "CASTELLAN"), "npc-beige-suit"),
]


def look(name, female):
    for keys, outfit in OUTFIT:
        if any(name.startswith(k) or (" " + k) in name for k in keys):
            return outfit
    return "npc-summer" if female else "npc-tee-jeans"


def main():
    d = json.load(open(os.path.join(ROOT, "data", "dialogue", "side_missions.json")))
    givers = sorted({m["giver"] for m in d["missions"] if m["id"][:2] in ("EG", "OH", "VD", "SW", "CB", "AZ", "GR", "RD", "ST") and m["id"][2:].isdigit()})
    stage_p = os.path.join(ROOT, "scripts", "mission", "stage.gd")
    stage = open(stage_p).read()
    cast_p = os.path.join(ROOT, "data", "dialogue", "kokoro_cast.json")
    cast = json.load(open(cast_p))
    rows, added = [], 0
    for g in givers:
        words = g.split()
        first = next((w for w in words if w in FEMALE), None)
        female = first is not None
        h = sum(ord(c) for c in g)
        if '"%s":' % g not in stage:
            body = "female" if female else "male"
            build = ("slim", "athletic", "athletic", "heavy")[h % 4] if not g.startswith(("OLD ", "WIDOW")) else "slim"
            scale = 1.0
            rows.append('\t"%s": ["%s", "%s", "%s", %.1f],' % (g, look(g, female), body, build, scale))
            added += 1
        if g not in cast:
            pool = FEMALE_VOICES if female else MALE_VOICES
            cast[g] = pool[h % len(pool)]
    if rows:
        # EXTRAS closes at the first `\n}` after its opening line
        i = stage.index("const EXTRAS := {")
        j = stage.index("\n}", i)
        stage = stage[:j] + "\n\t# the nine small maps' side-mission givers (Jan 1 2027; tools/campaign/side/cast_small.py)\n" + "\n".join(rows) + stage[j:]
        open(stage_p, "w").write(stage)
    open(cast_p, "w").write("{\n" + ",\n".join("%s: %s" % (json.dumps(k, ensure_ascii=False), json.dumps(v)) for k, v in sorted(cast.items())) + "\n}\n")
    print("looks added: %d, voices now %d" % (added, len(cast)))


if __name__ == "__main__":
    main()
