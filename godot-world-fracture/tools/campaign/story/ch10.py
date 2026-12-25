"""Chapter 10 — The Dominion of the Unnamed, Missions 113–119: the owner's full scripts (116–119 from conv-7-chapter-10.txt, CONV7) (Dec 25, docs/story/fracture-descent/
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
    # =========================================================================================== MISSION 116
    {"id": "116", "title": "The Null Expanse", "region": "The Null Expanse — beyond Dominion territory", "world": "wastelands",
     "beat": "Exploration / large-scale combat / traversal / investigation / boss", "chapters": [
        {"id": "116A", "title": "Departure", "location": "THE DOMINION CAPITAL", "kind": "cutscene", "start": "wl-old-highway",
         "music": "null_expanse_departure", "open": R(116, "3", CONV7), "close": []},
        {"id": "116B", "title": "Crossing the Boundary", "location": "THE NULL EXPANSE", "kind": "reach", "to": "wl-crater",
         "label": "Cross into the Null Expanse", "music": "crossing_null", "open": [], "radio": R(116, "7", CONV7), "close": []},
        {"id": "116C", "title": "The Settlement That Disappeared", "location": "THE NULL EXPANSE — THE EMPTY SETTLEMENT", "kind": "trace",
         "label": "Search the settlement that disappeared", "music": "settlement_disappeared", "open": [], "close": R(116, "8,11", CONV7)},
        {"id": "116D", "title": "The Expanse Patrol", "location": "THE NULL EXPANSE", "kind": "kills", "amount": 9, "to": "vault-gate",
         "label": "Break the Expanse patrol", "music": "expanse_patrol", "open": R(116, "12", CONV7), "close": R(116, "15", CONV7)},
        {"id": "116E", "title": "The Road Beneath the Road", "location": "THE NULL EXPANSE — UNDERGROUND", "kind": "hack", "amount": 3,
         "label": "Open the road beneath the road", "music": "road_beneath_road", "open": [], "close": R(116, "16", CONV7)},
        {"id": "116F", "title": "The Null Warden", "location": "THE NULL EXPANSE — THE BURIED TRANSIT", "kind": "boss",
         "boss": "116-the-null-warden", "boss_name": "The Null Warden", "label": "Defeat the Null Warden", "music": "null_warden",
         "open": R(116, "18", CONV7), "radio": R(116, "20", CONV7), "close": R(116, "22", CONV7)},
        {"id": "116G", "title": "The Signal Beneath the Silence", "location": "THE NULL EXPANSE", "kind": "cutscene", "music": "signal_beneath_silence",
         "open": R(116, "23", CONV7), "close": []},
    ]},
    # =========================================================================================== MISSION 117
    {"id": "117", "title": "The City Without Records", "region": "The city without records", "world": "wastelands",
     "beat": "Exploration / social / combat / boss", "chapters": [
        {"id": "117A", "title": "A City Without a Name", "location": "THE CITY WITHOUT RECORDS", "kind": "cutscene", "start": "vault-gate",
         "music": "city_without_name", "open": R(117, "3", CONV7), "close": []},
        {"id": "117B", "title": "Entering the City", "location": "THE CITY WITHOUT RECORDS", "kind": "talk", "who": "SERA NAHL", "to": "wl-crater",
         "label": "Ask the city how it works", "music": "entering_city", "open": [], "close": R(117, "7", CONV7)},
        {"id": "117C", "title": "The Civic Gathering", "location": "THE CITY — THE CIVIC GATHERING", "kind": "cutscene", "music": "civic_gathering",
         "open": R(117, "8", CONV7), "close": []},
        {"id": "117D", "title": "The Stolen Identity Records", "location": "THE CITY — THE RECORD VAULT", "kind": "kills", "amount": 9, "to": "wl-old-highway",
         "label": "Recover the stolen identity records", "music": "stolen_records", "open": R(117, "9", CONV7), "close": R(117, "12", CONV7)},
        {"id": "117E", "title": "The Identity Collector", "location": "THE CITY — THE RECORD VAULT", "kind": "boss",
         "boss": "117-the-identity-collector", "boss_name": "The Identity Collector", "label": "Defeat the Identity Collector", "music": "identity_collector",
         "open": R(117, "13", CONV7), "radio": R(117, "16", CONV7), "close": R(117, "17", CONV7)},
        {"id": "117F", "title": "The Truth of the City", "location": "THE CITY WITHOUT RECORDS", "kind": "cutscene", "music": "truth_of_city",
         "open": R(117, "18", CONV7), "close": []},
        {"id": "117G", "title": "A Promise to Remember", "location": "THE CITY WITHOUT RECORDS", "kind": "cutscene", "music": "promise_to_remember",
         "open": R(117, "19", CONV7), "close": []},
    ]},
    # =========================================================================================== MISSION 118
    {"id": "118", "title": "The Memory Keepers", "region": "The city's archive of living memories", "world": "wastelands",
     "beat": "Investigation / memory / defense / boss / revelation", "chapters": [
        {"id": "118A", "title": "The People Who Remember", "location": "THE ARCHIVE OF LIVING MEMORIES", "kind": "cutscene", "start": "wl-crater",
         "music": "people_who_remember", "open": R(118, "3", CONV7), "close": []},
        {"id": "118B", "title": "The Archive of Living Memories", "location": "THE ARCHIVE OF LIVING MEMORIES", "kind": "trace", "to": "vault-gate",
         "label": "Walk the archive's memories", "music": "living_memories", "open": [], "close": R(118, "7", CONV7)},
        {"id": "118C", "title": "The Memory That Does Not Belong", "location": "THE ARCHIVE — THE BROKEN CHRONOLOGY", "kind": "hack", "amount": 3,
         "label": "Put the broken chronology back in order", "music": "broken_chronology", "open": R(118, "8", CONV7), "close": R(118, "9", CONV7)},
        {"id": "118D", "title": "The Archive Breach", "location": "THE ARCHIVE", "kind": "survive", "amount": 75,
         "label": "Hold the archive against the breach", "music": "archive_breach", "open": R(118, "10", CONV7), "radio": R(118, "14", CONV7), "close": []},
        {"id": "118E", "title": "The Archive Executioner", "location": "THE ARCHIVE", "kind": "boss",
         "boss": "118-the-archive-executioner", "boss_name": "The Archive Executioner", "label": "Defeat the Archive Executioner", "music": "archive_executioner",
         "open": R(118, "15", CONV7), "radio": R(118, "17", CONV7), "close": R(118, "19", CONV7)},
        {"id": "118F", "title": "The Sixth Participant's Message", "location": "THE ARCHIVE", "kind": "cutscene", "music": "sixth_message",
         "open": R(118, "20", CONV7), "close": []},
        {"id": "118G", "title": "The Regent's Warning", "location": "THE ARCHIVE", "kind": "cutscene", "music": "regents_warning",
         "open": R(118, "21", CONV7), "close": []},
    ]},
    # =========================================================================================== MISSION 119
    {"id": "119", "title": "The Sixth Position", "region": "The Dominion capital — the Observatory", "world": "wastelands",
     "beat": "Investigation / puzzle / combat / boss / revelation", "chapters": [
        {"id": "119A", "title": "Six Positions, One Responsibility", "location": "THE DOMINION CAPITAL", "kind": "cutscene", "start": "wl-old-highway",
         "music": "six_positions_one", "open": R(119, "3", CONV7), "close": []},
        {"id": "119B", "title": "Through the Central District", "location": "THE DOMINION CAPITAL — THE CENTRAL DISTRICT", "kind": "reach", "to": "vault-gate",
         "label": "Reach the Observatory", "music": "central_district", "open": [], "close": R(119, "7", CONV7)},
        {"id": "119C", "title": "The Six-Channel Mechanism", "location": "THE OBSERVATORY", "kind": "hack", "amount": 6,
         "label": "Align the six channels without forcing the sixth", "music": "six_channel_mechanism", "open": [], "close": R(119, "9", CONV7)},
        {"id": "119D", "title": "Why the Sixth Position Disappeared", "location": "THE OBSERVATORY", "kind": "cutscene", "music": "sixth_disappeared",
         "open": R(119, "10", CONV7), "close": []},
        {"id": "119E", "title": "Dominion Security Turns", "location": "THE OBSERVATORY", "kind": "survive", "amount": 75,
         "label": "Survive Dominion security turning on the expedition", "music": "security_turns", "open": R(119, "11", CONV7), "radio": R(119, "14", CONV7), "close": []},
        {"id": "119F", "title": "The Sixfold Sentinel", "location": "THE OBSERVATORY", "kind": "boss",
         "boss": "119-the-sixfold-sentinel", "boss_name": "The Sixfold Sentinel", "label": "Defeat the Sixfold Sentinel", "music": "sixfold_sentinel",
         "open": R(119, "15", CONV7), "radio": R(119, "17", CONV7), "close": R(119, "19", CONV7)},
        {"id": "119G", "title": "The Nameless Regent", "location": "THE OBSERVATORY", "kind": "cutscene", "music": "nameless_regent_119",
         "open": R(119, "20", CONV7), "close": []},
    ]},
])

STAGES = {'119A': 'palace', '119B': 'street', '119C': 'observatory', '119D': 'memory', '119E': 'observatory', '119F': 'observatory', '119G': 'observatory', '116A': 'command_post', '116B': 'desert_road', '116C': 'village', '116D': 'battlefield', '116E': 'shaft', '116F': 'tubes', '116G': 'void', '117A': 'neon_street', '117B': 'market', '117C': 'palace', '117D': 'vault', '117E': 'vault', '117F': 'neon_street', '117G': 'neon_street', '118A': 'archive', '118B': 'archive', '118C': 'memory', '118D': 'archive', '118E': 'archive', '118F': 'memory', '118G': 'archive', '113A': 'command_post', '113B': 'chamber', '113C': 'street_battle', '113D': 'chamber', '113E': 'chamber', '113F': 'chamber', '113G': 'memory', '114A': 'command_post', '114B': 'chamber', '114C': 'chamber', '114D': 'street_battle', '114E': 'chamber', '114F': 'chamber', '114G': 'memory', '115A': 'command_post', '115B': 'chamber', '115C': 'chamber', '115D': 'chamber', '115E': 'street_battle', '115F': 'chamber', '115G': 'memory'}
ACTS = {}
# the bosses on the build's campaign hulls (boss.gd BOSSES; never a unique encounter's), under their script names
BOSSES = {'113-the-dominion-breaker': 'outer-seal-guardian', '114-the-namekeeper': 'relay-guardian', '115-the-assembly-arbiter': 'archive-warden', '116-the-null-warden': 'lockdown-warden', '117-the-identity-collector': 'fracture-commander', '118-the-archive-executioner': 'fracture-executioner', '119-the-sixfold-sentinel': 'colossus'}
