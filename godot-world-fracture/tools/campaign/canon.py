"""World Fracture's Canon Bible in data (owner, Jan 2 2027: "can you fix story and get it back on track to where everything
makes sense" — picks: the Fracture Descent is the backbone, about 70 main missions, the Fracture is the real world broken
by an AI experiment; "I like it so far"). The bible itself: docs/story/CANON_BIBLE.md
(https://claude.ai/artifact/GX9SvrdE9XfzBaqVMKxcPm).

Mission ids never change (the voices, saves, rewards and music are keyed by them); the canon adds to each written mission
its place: its number in the 70-mission main story and its chapter, or the track it moved to.

    main      the main story, played in order by the campaign runner (aftershock.gd)
    story     a side mission in its region, on the SIDE MISSIONS board
    faction   a faction mission (the Dominion's politics, life inside the Dominion)
    origin    THE ORIGIN ARCHIVE, an optional chain with more of the origin story
    character a character quest (the First Keeper's past)
    dlc       kept for the space DLC, "The Voices Beyond" — not played in the main game
    merged    the same mission written twice; folded into `MERGED[id]`
"""

# the ten chapters: (title, [current mission ids in play order]); Mission 01 is mission_01.gd, the opening
CHAPTERS = [
    ("The Awakening", ["01", "02", "03", "04", "05", "06", "07", "08", "09", "10"]),
    ("The War Beyond the Seal", ["11", "12", "13", "14", "15", "16"]),
    ("Echoes of the Fallen", ["17", "18", "19", "21", "22", "24", "25"]),
    ("The Origin of the Signal", ["26", "28", "30", "34", "37", "38", "39", "40"]),
    ("The World That Answers", ["41", "43", "44", "45", "46", "48", "49", "52"]),
    ("The World Responds", ["54", "55", "59", "61", "63", "64", "69", "70"]),
    ("The Unwritten Beginning", ["71", "74", "75", "79", "86", "88"]),
    ("The First Keeper", ["101", "103", "109", "111", "112"]),
    ("The Dominion of the Unnamed", ["113", "116", "119", "120", "123", "124"]),
    ("The Convergence", ["128", "129", "130", "137", "199", "200"]),
]
# the finale's two missions, written Jan 2 2027 (tools/campaign/story/ch16.py): ids 199 and 200, the canon's 69 and 70
UNWRITTEN = {}

TRACK_OF = {}
for _ids, _track in (
        (["20", "23", "27", "29", "31", "32", "33", "35", "36", "42", "47", "50"], "story"),
        (["56", "57", "58", "60", "62", "65", "66", "67", "68"], "faction"),
        (["72", "73", "76", "77", "78", "80", "81", "82", "83", "84", "85", "87"], "origin"),
        (["102", "104", "105", "106", "107", "108", "110"], "character"),
        (["114", "115", "117", "118", "121", "122"], "faction"),
        ([str(i) for i in range(89, 101)] + ["125", "126", "127"] + [str(i) for i in range(131, 137)]
         + [str(i) for i in range(138, 199) if i != 151], "dlc"),
        (["53", "51"], "merged")):
    for _i in _ids:
        TRACK_OF[_i] = _track
MERGED = {"53": "41", "51": "67"}

# the board's names for the tracks that leave the main story
SIDE_TITLE = {"story": "Story", "faction": "Faction", "origin": "The Origin Archive", "character": "The First Keeper"}


def place(mid):
    """a written mission's place: {"track": "main", "no": 1..70, "chapter": [n, title]} or {"track": <other>}"""
    n = 0
    for ci, (title, ids) in enumerate(CHAPTERS):
        for i in ids:
            n += 1
            if i == mid:
                return {"track": "main", "no": n, "chapter": [ci + 1, title]}
    if mid in TRACK_OF:
        return {"track": TRACK_OF[mid]}
    raise KeyError("mission %s has no place in the canon (tools/campaign/canon.py)" % mid)


def main_order():
    return [i for _t, ids in CHAPTERS for i in ids]


def check(written_ids):
    """every written mission is placed exactly once; every main mission but the unwritten finale is written"""
    main = main_order()
    assert len(main) == 70, len(main)
    assert len(set(main)) == 70
    assert not set(main) & set(TRACK_OF), set(main) & set(TRACK_OF)
    written = set(written_ids) | {"01"}
    missing = [i for i in main if i not in written and i not in UNWRITTEN]
    assert not missing, "main missions not written: %s" % missing
    unplaced = [i for i in written if i not in main and i not in TRACK_OF]
    assert not unplaced, "written missions with no place: %s" % unplaced

# the space DLC, "Beyond the Mandate" (the bible; owner Jan 2 2027: "make the DLC in space some planet sees that we are
# becoming to advanced and wants us to stop or war with the galaxy is possible"): the Meridian Compact of Aurelis and its
# Mandate. Four acts of the DLC missions kept in story_dlc.json, in play order; "NEW:" ones are still to be written.
DLC_TITLE = "Beyond the Mandate"
DLC_ACTS = [
    ("The Signal That Answered Back", ["89", "143", "144", "131", "132", "NEW:The Ultimatum"]),
    ("The Road to Aurelis", ["157", "142", "96", "154", "168", "155"]),
    ("The World Council", ["169", "149", "150", "180", "181", "NEW:Vaelor's Gambit"]),
    ("The Quarantine War", ["184", "185", "93", "198", "NEW:The Mandate Ark", "NEW:Beyond the Mandate"]),
]
