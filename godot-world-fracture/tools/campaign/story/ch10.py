"""Chapter 10 — The Dominion of the Unnamed, Missions 113–115: the owner's full scripts (Dec 25, docs/story/fracture-descent/
conv-6-missions-92-onward.txt; conversation (7) holds a second draft of 113–114, conv-7-chapter-10.txt, not used), every
spoken line verbatim and in the script's order, read by place through R(…, CONV6); drafted by
tools/campaign/script_chapters.py. Captain Cole's live lines go to Commander Kade (common.cole_lives_on_as). Every boss is a
campaign boss (never a one-claim unique encounter)."""
from common import *

CHAPTER = (10, "The Dominion of the Unnamed")

MISSIONS = cole_lives_on_as([
    # =========================================================================================== MISSION 113
    {"id": "113", "title": "The Dominion's Edge", "region": 'Farther Reach — Dominion Frontier', "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "113A", "title": "The Dominion's Edge", "location": 'FARTHER REACH — DOMINION FRONTIER', "kind": "cutscene", "start": "sr-drift", "music": "the_dominion_s_edge", "open": R(113, "2", CONV6), "close": []},
        {"id": "113B", "title": 'Cross the Frontier', "location": 'FARTHER REACH — DOMINION FRONTIER', "kind": "reach", "to": "sr-fracture", "label": 'Cross the frontier', "music": "cross_the_frontier", "open": [], "close": []},
        {"id": "113C", "title": 'Defend the Settlement Entrance', "location": 'FARTHER REACH — DOMINION FRONTIER', "kind": "survive", "to": "sr-echo", "amount": 70, "label": 'Defend the settlement entrance', "music": "defend_the_settlement_entran", "open": [], "close": []},
        {"id": "113D", "title": "Meet the Dominion's Representative", "location": 'FARTHER REACH — DOMINION FRONTIER', "kind": "trace", "to": "sr-vault", "label": "Meet the Dominion's representative", "music": "meet_the_dominion_s_represen", "open": [], "close": R(113, "7", CONV6)},
        {"id": "113E", "title": 'Recover the Frontier Incident Record', "location": 'FARTHER REACH — DOMINION FRONTIER', "kind": "trace", "to": "sr-spire", "label": 'Recover the frontier incident record', "music": "recover_the_frontier_inciden", "open": [], "close": []},
        {"id": "113F", "title": 'The Dominion Breaker', "location": 'FARTHER REACH — DOMINION FRONTIER', "kind": "boss", "boss": "113-the-dominion-breaker", "boss_name": 'The Dominion Breaker', "label": 'Defeat The Dominion Breaker', "music": "the_dominion_breaker", "open": [], "close": []},
        {"id": "113G", "title": "The Dominion's Edge: Aftermath", "location": 'FARTHER REACH — DOMINION FRONTIER', "kind": "cutscene", "music": "the_dominion_s_edge_aftermat", "open": R(113, "13", CONV6), "close": []},
    ]},
    # =========================================================================================== MISSION 114
    {"id": "114", "title": 'The Names We Abandoned', "region": 'Dominion — The Nameless Quarter', "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "114A", "title": 'The Names We Abandoned', "location": 'DOMINION — THE NAMELESS QUARTER', "kind": "cutscene", "start": "sr-drift", "music": "the_names_we_abandoned", "open": R(114, "2", CONV6), "close": []},
        {"id": "114B", "title": 'Investigate the Identity Stations', "location": 'DOMINION — THE NAMELESS QUARTER', "kind": "trace", "to": "sr-fracture", "label": 'Investigate the identity stations', "music": "investigate_the_identity_sta", "open": [], "close": []},
        {"id": "114C", "title": 'Help Recover the Community Archive', "location": 'DOMINION — THE NAMELESS QUARTER', "kind": "trace", "to": "sr-echo", "label": 'Help recover the community archive', "music": "help_recover_the_community_a", "open": [], "close": []},
        {"id": "114D", "title": 'Defend the Archive Keepers', "location": 'DOMINION — THE NAMELESS QUARTER', "kind": "survive", "to": "sr-vault", "amount": 70, "label": 'Defend the archive keepers', "music": "defend_the_archive_keepers", "open": [], "close": []},
        {"id": "114E", "title": 'Reconstruct the Removal Decision', "location": 'DOMINION — THE NAMELESS QUARTER', "kind": "hack", "to": "sr-spire", "amount": 3, "label": 'Reconstruct the removal decision', "music": "reconstruct_the_removal_deci", "open": [], "close": R(114, "8", CONV6)},
        {"id": "114F", "title": 'The Namekeeper', "location": 'DOMINION — THE NAMELESS QUARTER', "kind": "boss", "boss": "114-the-namekeeper", "boss_name": 'The Namekeeper', "label": 'Defeat The Namekeeper', "music": "the_namekeeper", "open": [], "close": []},
        {"id": "114G", "title": 'The Names We Abandoned: Aftermath', "location": 'DOMINION — THE NAMELESS QUARTER', "kind": "cutscene", "music": "the_names_we_abandoned_after", "open": R(114, "13", CONV6), "close": []},
    ]},
    # =========================================================================================== MISSION 115
    {"id": "115", "title": 'The Unnamed Assembly', "region": 'Dominion — The Unnamed Assembly', "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "115A", "title": 'The Unnamed Assembly', "location": 'DOMINION — THE UNNAMED ASSEMBLY', "kind": "cutscene", "start": "sr-drift", "music": "the_unnamed_assembly", "open": R(115, "2", CONV6), "close": []},
        {"id": "115B", "title": 'Activate the Five Known Positions', "location": 'DOMINION — THE UNNAMED ASSEMBLY', "kind": "hack", "to": "sr-fracture", "amount": 3, "label": 'Activate the five known positions', "music": "activate_the_five_known_posi", "open": [], "close": []},
        {"id": "115C", "title": 'Restore the Sixth Position', "location": 'DOMINION — THE UNNAMED ASSEMBLY', "kind": "hack", "to": "sr-echo", "amount": 3, "label": 'Restore the sixth position', "music": "restore_the_sixth_position", "open": [], "close": []},
        {"id": "115D", "title": 'Recover the Withheld Statement', "location": 'DOMINION — THE UNNAMED ASSEMBLY', "kind": "trace", "to": "sr-vault", "label": 'Recover the withheld statement', "music": "recover_the_withheld_stateme", "open": [], "close": R(115, "7", CONV6)},
        {"id": "115E", "title": 'Survive the Assembly Defense', "location": 'DOMINION — THE UNNAMED ASSEMBLY', "kind": "survive", "to": "sr-spire", "amount": 70, "label": 'Survive the assembly defense', "music": "survive_the_assembly_defense", "open": [], "close": []},
        {"id": "115F", "title": 'The Assembly Arbiter', "location": 'DOMINION — THE UNNAMED ASSEMBLY', "kind": "boss", "boss": "115-the-assembly-arbiter", "boss_name": 'The Assembly Arbiter', "label": 'Defeat The Assembly Arbiter', "music": "the_assembly_arbiter", "open": [], "close": R(115, "12", CONV6)},
        {"id": "115G", "title": 'The Record that Survived', "location": 'DOMINION — THE UNNAMED ASSEMBLY', "kind": "cutscene", "music": "the_record_that_survived", "open": R(115, "14", CONV6), "close": []},
    ]},
])

STAGES = {'113A': 'command_post', '113B': 'chamber', '113C': 'street_battle', '113D': 'chamber', '113E': 'chamber', '113F': 'chamber', '113G': 'memory', '114A': 'command_post', '114B': 'chamber', '114C': 'chamber', '114D': 'street_battle', '114E': 'chamber', '114F': 'chamber', '114G': 'memory', '115A': 'command_post', '115B': 'chamber', '115C': 'chamber', '115D': 'chamber', '115E': 'street_battle', '115F': 'chamber', '115G': 'memory'}
ACTS = {}
# the bosses on the build's campaign hulls (boss.gd BOSSES; never a unique encounter's), under their script names
BOSSES = {'113-the-dominion-breaker': 'outer-seal-guardian', '114-the-namekeeper': 'relay-guardian', '115-the-assembly-arbiter': 'archive-warden'}
