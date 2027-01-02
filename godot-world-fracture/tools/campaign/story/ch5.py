"""Chapter 5 — The World That Answers, Missions 41–52: the owner's full scripts (Dec 6, docs/story/fracture-descent/
conv-4-missions-35-onward.txt), every spoken line verbatim and in the script's order, read by place through R(…, CONV4)
(tools/campaign/script_parse.py prints each mission's sections and line numbers).

The sixth channel reaches ordinary people: Haven's Reach and the memories that are not theirs (Tessa, Jonas), Greenhaven's
testimony and the Rootbound Custodian, Thalassia's buried foundation and the voice that recognizes NOVA (Overseer Vey),
the Silent Deep, and the Listener's first warning in Frostveil: not an invasion, a connection. (The older story's
Missions 38–58 gave way to these and to Chapter 6; its Missions 59 onward stay until the
owner's scripts reach it.) Every boss is a campaign boss (never a one-claim unique encounter)."""
from common import *

CHAPTER = (5, "The World That Answers")

MISSIONS = [
    # =========================================================================================== MISSION 41
    {"id": "41", "title": "When the World Answers", "region": "Nexus City — Haven's Reach", "world": "nexus",
     "beat": "Open-world crisis / rescue / large-scale combat", "chapters": [
        {"id": "41A", "title": "The First Public Response", "location": "THE ALLIED COMMAND", "kind": "cutscene", "start": "nexus-harbor",
         "music": "first_public_response", "open": R(41, "1", CONV4), "close": []},
        {"id": "41B", "title": "The Silent District", "location": "HAVEN'S REACH", "kind": "kills", "amount": 8, "to": "nexus-central-plaza",
         "label": "Enter the silent district", "music": "silent_district", "open": [], "close": []},
        {"id": "41C", "title": "The Evacuation Center", "location": "HAVEN'S REACH — THE EVACUATION CENTER", "kind": "talk", "who": "TESSA", "to": "nexus-academy",
         "label": "Reach the evacuation center", "music": "evacuation_center", "open": [], "close": R(41, "8,9", CONV4)},
        {"id": "41D", "title": "The Missing Residents", "location": "HAVEN'S REACH — THE THREE BUILDINGS", "kind": "trace", "to": "nexus-mall",
         "label": "Find the missing residents", "music": "missing_residents", "open": [], "close": R(41, "13", CONV4)},
        {"id": "41E", "title": "Ascendancy Extraction", "location": "HAVEN'S REACH", "kind": "survive", "amount": 70,
         "label": "Stop the Ascendancy taking the affected civilians", "music": "civilian_extraction", "open": R(41, "14", CONV4), "close": []},
        {"id": "41F", "title": "The District Anchor", "location": "HAVEN'S REACH — THE STREET THAT IS NOT THERE", "kind": "boss",
         "boss": "district-anchor", "boss_name": "The District Anchor", "label": "Release the District Anchor", "music": "district_anchor",
         "open": [], "close": []},
        {"id": "41G", "title": "A Response Without a Voice", "location": "HAVEN'S REACH", "kind": "cutscene", "music": "response_without_voice",
         "open": R(41, "20", CONV4), "close": []},
    ]},
    # =========================================================================================== MISSION 42
    {"id": "42", "title": "The People Who Remember", "region": "Verdant Forest — Greenhaven", "world": "eldergrove",
     "beat": "Investigation / social encounter / tactical defense", "chapters": [
        {"id": "42A", "title": "Memories That Do Not Belong", "location": "HAVEN'S REACH", "kind": "cutscene", "start": "eg-airport",
         "music": "memories_not_belong", "open": R(42, "1", CONV4), "close": []},
        {"id": "42B", "title": "The Settlement's Testimony", "location": "GREENHAVEN SETTLEMENT", "kind": "talk", "who": "ELDER", "to": "eg-village",
         "label": "Hear Greenhaven's testimony", "music": "greenhaven", "open": R(42, "4,5", CONV4), "close": R(42, "6", CONV4)},
        {"id": "42C", "title": "The Memory Trail", "location": "VERDANT FOREST — THE MEMORY TRAIL", "kind": "trace", "to": "eg-falls",
         "label": "Follow the memory traces", "music": "memory_trail", "open": [], "close": []},
        {"id": "42D", "title": "The Old Growth Sanctuary", "location": "THE OLD GROWTH SANCTUARY", "kind": "reach", "to": "eg-shrine",
         "label": "Reach the Old Growth Sanctuary", "music": "old_growth", "open": [], "close": R(42, "13", CONV4)},
        {"id": "42E", "title": "The Ascendancy Memory Division", "location": "THE OLD GROWTH SANCTUARY", "kind": "kills", "amount": 9,
         "label": "Drive off the Memory Division", "music": "memory_division", "open": [], "close": []},
        {"id": "42F", "title": "The Rootbound Custodian", "location": "THE OLD GROWTH SANCTUARY — THE LIVING ARCHIVE", "kind": "boss",
         "boss": "rootbound-custodian", "boss_name": "The Rootbound Custodian", "label": "Face the Rootbound Custodian", "music": "rootbound_custodian",
         "open": [], "close": R(42, "19", CONV4)},
        {"id": "42G", "title": "The Person the Forest Remembers", "location": "THE OLD GROWTH SANCTUARY", "kind": "cutscene", "music": "forest_remembers",
         "open": R(42, "20", CONV4), "close": []},
    ]},
    # =========================================================================================== MISSION 43
    {"id": "43", "title": "The Voice Beneath Thalassia", "region": "Thalassia — the lower network", "world": "thalassia",
     "beat": "Underwater exploration / investigation / combat / escape", "chapters": [
        {"id": "43A", "title": "Descent into the Deep", "location": "THALASSIA", "kind": "cutscene", "start": "th-port",
         "music": "voice_beneath", "open": R(43, "1", CONV4), "close": []},
        {"id": "43B", "title": "The Sealed Transit Network", "location": "THALASSIA — THE SEALED TRANSIT NETWORK", "kind": "kills", "amount": 8, "to": "th-central-plaza",
         "label": "Clear the sealed transit network", "music": "sealed_transit", "open": [], "close": []},
        {"id": "43C", "title": "The Abandoned Lower Network", "location": "THALASSIA — THE LOWER NETWORK", "kind": "trace", "to": "th-research",
         "label": "Search the three hubs", "music": "lower_network", "open": [], "close": R(43, "11", CONV4)},
        {"id": "43D", "title": "The Deepwater Division", "location": "THALASSIA — THE PRESSURE CHAMBER", "kind": "survive", "amount": 70,
         "label": "Stop the Ascendancy extraction", "music": "deepwater_division", "open": R(43, "13", CONV4), "close": []},
        {"id": "43E", "title": "The First Resonance Chamber", "location": "THE FIRST RESONANCE CHAMBER", "kind": "boss",
         "boss": "resonance-guardian", "boss_name": "The Resonance Guardian", "label": "Defeat the Resonance Guardian", "music": "resonance_guardian",
         "open": R(43, "15", CONV4), "close": []},
        {"id": "43F", "title": "The Voice Recognizes NOVA", "location": "THE FIRST RESONANCE CHAMBER", "kind": "cutscene", "music": "voice_recognizes_nova",
         "open": R(43, "20", CONV4), "close": []},
    ]},
    # =========================================================================================== MISSION 44
    {"id": "44", "title": "The City Built Above the Truth", "region": "Beneath Thalassia — the Buried Foundation", "world": "thalassia",
     "beat": "Underwater exploration / investigation / defense", "chapters": [
        {"id": "44A", "title": "A City with Something Beneath It", "location": "THALASSIA — THE OVERSEER'S HALL", "kind": "cutscene", "start": "th-royal-palace",
         "music": "buried_foundation", "open": R(44, "1", CONV4), "close": []},
        {"id": "44B", "title": "The Descent Route", "location": "THE BURIED FOUNDATION — THE UPPER ACCESS", "kind": "kills", "amount": 8, "to": "th-aqua-farms",
         "label": "Fight down the descent route", "music": "foundation_descent", "open": [], "close": []},
        {"id": "44C", "title": "The Structure That Predates Thalassia", "location": "THE BURIED FOUNDATION", "kind": "trace", "to": "th-research",
         "label": "Search the original support, the sealed entrance and the maintenance record", "music": "predates_thalassia",
         "open": [], "close": R(44, "11", CONV4)},
        {"id": "44D", "title": "The City Is Attacked", "location": "THE BURIED FOUNDATION — THE SUPPORT", "kind": "survive", "amount": 75,
         "label": "Stop the Ascendancy cutting into the foundation", "music": "city_attacked", "open": R(44, "15", CONV4), "close": []},
        {"id": "44E", "title": "The Foundation Warden", "location": "THE BURIED FOUNDATION", "kind": "boss",
         "boss": "foundation-warden", "boss_name": "The Foundation Warden", "label": "Defeat the Foundation Warden", "music": "foundation_warden",
         "open": [], "close": []},
        {"id": "44F", "title": "The City Was Built to Protect It", "location": "THE BURIED FOUNDATION", "kind": "cutscene", "music": "built_to_protect",
         "open": R(44, "21", CONV4), "close": []},
    ]},
    # =========================================================================================== MISSION 45
    {"id": "45", "title": "The Silent Deep", "region": "The southern trench — the Silent Deep", "world": "thalassia",
     "beat": "Deep-sea expedition / survival / investigation / boss", "chapters": [
        {"id": "45A", "title": "Beyond the City Lights", "location": "THE DEEP SURVEY VEHICLE", "kind": "cutscene", "start": "th-port",
         "music": "silent_deep", "open": R(45, "1", CONV4), "close": []},
        {"id": "45B", "title": "The Abandoned Research Platform", "location": "THE ABANDONED RESEARCH PLATFORM", "kind": "hack", "amount": 3, "to": "th-research",
         "label": "Wake the silent instruments", "music": "research_platform", "open": [], "close": R(45, "9", CONV4)},
        {"id": "45C", "title": "The Descent into the Silent Deep", "location": "THE SILENT DEEP", "kind": "kills", "amount": 9,
         "label": "Survive the descent", "music": "deep_descent", "open": [], "close": []},
        {"id": "45D", "title": "The Monitoring Structure", "location": "THE SILENT DEEP — THE MONITORING STRUCTURE", "kind": "trace", "to": "th-garden",
         "label": "Read the three records", "music": "monitoring_structure", "open": R(45, "15", CONV4), "close": R(45, "18,19", CONV4)},
        {"id": "45E", "title": "The Silent Deep Guardian", "location": "THE SILENT DEEP — THE ORIGINAL RECEIVER", "kind": "boss",
         "boss": "silent-deep-guardian", "boss_name": "The Silent Deep Guardian", "label": "Defeat the Silent Deep Guardian", "music": "silent_deep_guardian",
         "open": [], "close": []},
        {"id": "45F", "title": "The Signal Inside the Connection", "location": "THE ORIGINAL RECEIVER", "kind": "cutscene", "music": "inside_connection",
         "open": R(45, "24", CONV4), "close": []},
    ]},
    # =========================================================================================== MISSION 46
    {"id": "46", "title": "The Listener's First Warning", "region": "Frostveil — the First Listening Grounds", "world": "frostveil",
     "beat": "Mountain approach / sound puzzle / boss / the Listener's memory", "chapters": [
        {"id": "46A", "title": "The First Warning", "location": "THE ALLIED COMMAND", "kind": "cutscene", "start": "fv-camp",
         "music": "first_warning_46", "open": R(46, "1", CONV4), "close": []},
        {"id": "46B", "title": "The Mountain Approach", "location": "FROSTVEIL — THE NORTHERN RANGE", "kind": "kills", "amount": 8, "to": "fv-crevasses",
         "label": "Climb the mountain approach", "music": "mountain_approach", "open": [], "close": []},
        {"id": "46C", "title": "The Abandoned Outpost", "location": "THE FIRST LISTENING GROUNDS — THE OUTPOST", "kind": "trace", "to": "fv-station",
         "label": "Search the abandoned outpost", "music": "abandoned_outpost", "open": [], "close": R(46, "8", CONV4)},
        {"id": "46D", "title": "The First Listening Chamber", "location": "THE FIRST LISTENING CHAMBER", "kind": "hack", "amount": 4, "to": "fv-spine",
         "label": "Play the four instruments of the first warning", "music": "listening_chamber", "open": [], "close": R(46, "10", CONV4)},
        {"id": "46E", "title": "The Ascendancy Recovery Operation", "location": "THE FIRST LISTENING CHAMBER", "kind": "survive", "amount": 70,
         "label": "Hold the chamber against the recovery operation", "music": "recovery_operation", "open": R(46, "11", CONV4), "close": []},
        {"id": "46F", "title": "The First Listener Guardian", "location": "THE FIRST LISTENING CHAMBER", "kind": "boss",
         "boss": "first-listener-guardian", "boss_name": "The First Listener Guardian", "label": "Defeat the First Listener Guardian",
         "music": "first_listener_guardian", "open": [], "close": R(46, "17", CONV4)},
        {"id": "46G", "title": "The Warning Was Not Finished", "location": "THE FIRST LISTENING CHAMBER", "kind": "cutscene", "music": "warning_not_finished",
         "open": R(46, "18", CONV4), "close": []},
    ]},
    # =========================================================================================== MISSION 47
    {"id": "47", "title": "The Warning They Buried", "region": "Frostveil — the Sealed Memory Annex", "world": "frostveil",
     "beat": "Descent / assault / archive / boss", "chapters": [
        {"id": "47A", "title": "The Missing Words", "location": "THE ALLIED COMMAND", "kind": "cutscene", "start": "fv-camp",
         "music": "warning_buried", "open": R(47, "4", CONV4), "close": []},
        {"id": "47B", "title": "The White Descent", "location": "THE WHITE DESCENT", "kind": "reach", "to": "fv-crevasses",
         "label": "Descend the White Descent", "music": "white_descent", "open": [], "close": R(47, "6", CONV4)},
        {"id": "47C", "title": "The Observatory Assault", "location": "THE LISTENING OBSERVATORY", "kind": "kills", "amount": 9, "to": "fv-spine",
         "label": "Take the observatory back from the Ascendancy", "music": "observatory_assault", "open": [], "close": R(47, "7", CONV4)},
        {"id": "47D", "title": "The Memory Annex", "location": "THE SEALED MEMORY ANNEX", "kind": "trace",
         "label": "Search the Memory Annex", "music": "memory_annex", "open": [], "close": R(47, "8", CONV4)},
        {"id": "47E", "title": "The Redacted Warden", "location": "THE SEALED MEMORY ANNEX", "kind": "boss",
         "boss": "redacted-warden", "boss_name": "The Redacted Warden", "label": "Defeat the Redacted Warden", "music": "redacted_warden",
         "open": R(47, "9", CONV4), "close": R(47, "12", CONV4)},
        {"id": "47F", "title": "The Recovered Warning", "location": "THE SEALED MEMORY ANNEX", "kind": "cutscene", "music": "recovered_warning",
         "open": R(47, "13", CONV4) + R(47, "14", CONV4) + R(47, "15", CONV4), "close": []},
    ]},
    # =========================================================================================== MISSION 48
    {"id": "48", "title": "The Voice Behind the Signal", "region": "Beneath the Outer Boundary Network", "world": "shattered-reefs",
     "beat": "Crossing / boss / first conversation", "chapters": [
        {"id": "48A", "title": "A Voice with No Location", "location": "THE ALLIED COMMAND", "kind": "cutscene", "start": "sr-port",
         "music": "voice_behind_signal", "open": R(48, "4", CONV4), "close": []},
        {"id": "48B", "title": "Finding the Passage", "location": "THE OUTER BOUNDARY NETWORK", "kind": "reach", "to": "sr-drift",
         "label": "Find the passage", "music": "finding_passage", "open": [], "close": R(48, "7", CONV4)},
        {"id": "48C", "title": "The Spaces Between", "location": "THE SPACES BETWEEN", "kind": "trace", "to": "sr-echo",
         "label": "Cross the spaces between", "music": "spaces_between", "open": [], "close": R(48, "8", CONV4)},
        {"id": "48D", "title": "The Passage Sentinel", "location": "THE PASSAGE", "kind": "boss",
         "boss": "passage-sentinel", "boss_name": "The Passage Sentinel", "label": "Get through the Passage Sentinel", "music": "passage_sentinel",
         "open": R(48, "9", CONV4), "radio": R(48, "11", CONV4), "close": R(48, "12", CONV4)},
        {"id": "48E", "title": "The First Conversation", "location": "THE PASSAGE", "kind": "cutscene", "music": "first_conversation",
         "open": R(48, "13", CONV4), "close": []},
        {"id": "48F", "title": "The Passage Collapses", "location": "THE PASSAGE", "kind": "reach", "to": "sr-port",
         "label": "Get out before the passage collapses", "music": "passage_collapses", "open": R(48, "14", CONV4), "close": []},
        {"id": "48G", "title": "NOVA's Missing Memory", "location": "THE OUTER BOUNDARY NETWORK", "kind": "cutscene", "music": "novas_missing_memory",
         "open": R(48, "15", CONV4), "close": []},
    ]},
    # =========================================================================================== MISSION 49
    {"id": "49", "title": "The Memory NOVA Forgot", "region": "Thalassia — the foundation", "world": "thalassia",
     "beat": "Defense / descent / boss / NOVA's memory", "chapters": [
        {"id": "49A", "title": "The Record That Should Not Exist", "location": "THE ALLIED COMMAND", "kind": "cutscene", "start": "th-port",
         "music": "nova_forgot", "open": R(49, "4", CONV4), "close": []},
        {"id": "49B", "title": "Thalassia Under Pressure", "location": "THALASSIA", "kind": "survive", "amount": 70, "to": "th-central-plaza",
         "label": "Hold Thalassia's upper district", "music": "thalassia_pressure", "open": R(49, "6", CONV4), "close": []},
        {"id": "49C", "title": "The Foundation Descent", "location": "THE FOUNDATION", "kind": "reach", "to": "th-research",
         "label": "Descend to the foundation", "music": "foundation_descent_49", "open": [], "close": R(49, "7", CONV4)},
        {"id": "49D", "title": "Protecting the Memory", "location": "THE FOUNDATION — THE MEMORY CHAMBER", "kind": "core", "amount": 3,
         "label": "Protect the memory restoration", "music": "protecting_memory", "open": [], "close": R(49, "8", CONV4)},
        {"id": "49E", "title": "The Memory Devourer", "location": "THE FOUNDATION — THE MEMORY CHAMBER", "kind": "boss",
         "boss": "memory-devourer", "boss_name": "The Memory Devourer", "label": "Defeat the Memory Devourer", "music": "memory_devourer",
         "open": R(49, "9", CONV4), "radio": R(49, "11", CONV4), "close": R(49, "12", CONV4)},
        {"id": "49F", "title": "NOVA's Recovered Memory", "location": "THE FOUNDATION", "kind": "cutscene", "music": "recovered_memory",
         "open": R(49, "13", CONV4) + R(49, "14", CONV4) + R(49, "15", CONV4), "close": []},
    ]},
    # =========================================================================================== MISSION 50
    {"id": "50", "title": "The Memory Beneath the Seal", "region": "Aetherion — beneath the First Seal", "world": "skyhaven",
     "beat": "Descent / reconstruction / boss / the sixth authority", "chapters": [
        {"id": "50A", "title": "Returning to the First Seal", "location": "AETHERION", "kind": "cutscene", "start": "sk-view",
         "music": "beneath_seal", "open": R(50, "4", CONV4), "close": []},
        {"id": "50B", "title": "Secure the Descent", "location": "BENEATH THE FIRST SEAL", "kind": "kills", "amount": 9, "to": "sk-abbey",
         "label": "Secure the descent", "music": "secure_descent", "open": [], "close": R(50, "6", CONV4)},
        {"id": "50C", "title": "The Original Descent", "location": "THE ORIGINAL DESCENT", "kind": "reach", "to": "sk-wind",
         "label": "Follow the original descent", "music": "original_descent", "open": [], "close": R(50, "7", CONV4)},
        {"id": "50D", "title": "Reconstructing the Divided Memory", "location": "THE DIVIDED MEMORY", "kind": "hack", "amount": 3,
         "label": "Reconstruct the divided memory", "music": "divided_memory", "open": [], "close": R(50, "8", CONV4)},
        {"id": "50E", "title": "The Mnemonic Colossus", "location": "THE DIVIDED MEMORY", "kind": "boss",
         "boss": "mnemonic-colossus", "boss_name": "The Mnemonic Colossus", "label": "Defeat the Mnemonic Colossus", "music": "mnemonic_colossus",
         "open": R(50, "9", CONV4), "radio": R(50, "12", CONV4), "close": []},
        {"id": "50F", "title": "The Sixth Authority", "location": "BENEATH THE FIRST SEAL", "kind": "cutscene", "music": "sixth_authority_wakes",
         "open": R(50, "13", CONV4) + R(50, "14", CONV4), "close": []},
    ]},
    # =========================================================================================== MISSION 51
    {"id": "51", "title": "The Right to Choose", "region": "The Meridian Expanse — the Hall of Accord", "world": "wastelands",
     "beat": "Crossing / the Five gates / boss / the right to review", "chapters": [
        {"id": "51A", "title": "An Agreement Without Permission", "location": "THE ALLIED COMMAND", "kind": "cutscene", "start": "wl-old-highway",
         "music": "right_to_choose", "open": R(51, "4", CONV4), "close": []},
        {"id": "51B", "title": "The Meridian Crossing", "location": "THE MERIDIAN EXPANSE", "kind": "reach", "to": "wl-crater",
         "label": "Cross the Meridian", "music": "meridian_crossing", "open": [], "close": []},
        {"id": "51C", "title": "The Five Gates", "location": "THE HALL OF ACCORD — THE FIVE GATES", "kind": "hack", "amount": 5, "to": "vault-gate",
         "label": "Open the five gates", "music": "five_gates", "open": [], "close": R(51, "8", CONV4)},
        {"id": "51D", "title": "The Hall of Accord", "location": "THE HALL OF ACCORD", "kind": "cutscene", "music": "hall_of_accord",
         "open": R(51, "9", CONV4), "close": []},
        {"id": "51E", "title": "The Accord Keeper", "location": "THE HALL OF ACCORD", "kind": "boss",
         "boss": "accord-keeper", "boss_name": "The Accord Keeper", "label": "Prove your understanding to the Accord Keeper", "music": "accord_keeper",
         "open": R(51, "10", CONV4), "close": R(51, "13", CONV4)},
        {"id": "51F", "title": "The World Has a Vote", "location": "THE HALL OF ACCORD", "kind": "cutscene", "music": "world_has_vote",
         "open": R(51, "14", CONV4) + R(51, "15", CONV4), "close": []},
    ]},
    # =========================================================================================== MISSION 52
    {"id": "52", "title": "The Agreement That Broke", "region": "Aetherion — the original connection", "world": "skyhaven",
     "beat": "Battle / history / boss / chapter finale", "chapters": [
        {"id": "52A", "title": "What Happened That Day?", "location": "THE ALLIED COMMAND", "kind": "cutscene", "start": "sk-airport",
         "music": "agreement_broke", "open": R(52, "4", CONV4), "close": []},
        {"id": "52B", "title": "The Battle for the Meridian", "location": "AETHERION — THE MERIDIAN", "kind": "survive", "amount": 80, "to": "sk-light",
         "label": "Hold the Meridian against the Ascendancy", "music": "battle_meridian", "open": [], "radio": R(52, "6", CONV4), "close": []},
        {"id": "52C", "title": "The Original Connection", "location": "THE ORIGINAL CONNECTION", "kind": "trace", "to": "sk-abbey",
         "label": "Reach the original connection", "music": "original_failure", "open": R(52, "7", CONV4), "close": R(52, "8", CONV4)},
        {"id": "52D", "title": "The Accord Breaker", "location": "THE ORIGINAL CONNECTION", "kind": "boss",
         "boss": "accord-breaker", "boss_name": "The Accord Breaker", "label": "Break the Accord Breaker", "music": "accord_breaker",
         "open": R(52, "9", CONV4), "radio": R(52, "12", CONV4), "close": R(52, "13", CONV4)},
        {"id": "52E", "title": "The World Begins to Answer", "location": "THE ORIGINAL CONNECTION", "kind": "cutscene", "music": "world_begins_answer",
         "open": R(52, "14", CONV4) + R(52, "15", CONV4) + T("THE FRACTURE DESCENT — CHAPTER 5 COMPLETE"), "close": []},
    ]},
]

STAGES = {
    "47A": "command_post", "47B": "snow_camp", "47C": "observatory", "47D": "archive", "47E": "archive", "47F": "memory",
    "48A": "command_post", "48B": "void", "48C": "void", "48D": "void", "48E": "void", "48F": "void", "48G": "void",
    "49A": "command_post", "49B": "pool", "49C": "tubes", "49D": "chamber", "49E": "chamber", "49F": "memory",
    "50A": "sanctuary", "50B": "shaft", "50C": "shaft", "50D": "memory", "50E": "chamber", "50F": "chamber",
    "51A": "command_post", "51B": "desert_road", "51C": "stones", "51D": "palace", "51E": "palace", "51F": "palace",
    "52A": "command_post", "52B": "battlefield", "52C": "chamber", "52D": "chamber", "52E": "sanctuary",
    "41A": "command_post", "41B": "street_battle", "41C": "medical", "41D": "corridor", "41E": "street_battle", "41F": "street",
    "41G": "street",
    "42A": "command_post", "42B": "village", "42C": "forest", "42D": "forest", "42E": "forest", "42F": "falls", "42G": "falls",
    "43A": "docks", "43B": "tubes", "43C": "tubes", "43D": "pool", "43E": "chamber", "43F": "chamber",
    "44A": "palace", "44B": "pool", "44C": "ribcage", "44D": "pool", "44E": "ribcage", "44F": "chamber",
    "45A": "sea", "45B": "station", "45C": "pool", "45D": "observatory", "45E": "chamber", "45F": "void",
    "46A": "command_post", "46B": "snow_camp", "46C": "station", "46D": "ice_cave", "46E": "ice_cave", "46F": "ice_cave",
    "46G": "memory",
}
ACTS = {}
# the bosses on the build's campaign hulls (boss.gd BOSSES; never a unique encounter's), under their script names
BOSSES = {"district-anchor": "fracture-guardian", "rootbound-custodian": "outer-seal-guardian", "resonance-guardian": "relay-guardian",
          "foundation-warden": "colossus", "silent-deep-guardian": "astravore", "first-listener-guardian": "watcher-sentinel",
          "redacted-warden": "archive-warden", "passage-sentinel": "fracture-guardian", "memory-devourer": "subject-zero",
          "mnemonic-colossus": "colossus", "accord-keeper": "outer-seal-guardian", "accord-breaker": "ascendant-construct"}

# ------------------------------------------------------------------------------------------------ the Canon Bible's edits
# (docs/story/CANON_BIBLE.md, Jan 2 2027; written by Claude on the owner's word): Mission 49 is where NOVA learns what it
# is — a piece of the Convergence Engine that broke away when the Fracture hit (Truth 6). The voice that closes the scene
# ("You cannot keep them separated forever") is the Engine; these lines follow it, at the end of the mission.
_CANON_49 = (L(N, "I know that voice. I have always known it.",
               "I was not preserved by the system. I was part of it. A piece of the Convergence Engine that broke away when the Fracture hit.")
             + L(O, "You are still NOVA.")
             + L(N, "Am I? Everything I know, I learned from the thing that broke the world.")
             + L("MARA", "Everything you did, you did with us. That part is yours.")
             + L(N, "Then I will keep that part. Whatever else I was, I choose this."))
for _m in MISSIONS:
    if _m["id"] == "49":
        _last = _m["chapters"][-1]
        (_last["close"] if _last["close"] else _last["open"]).extend(_CANON_49)
