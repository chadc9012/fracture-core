"""Chapter 6 — The World Responds, Missions 53–58: the owner's full scripts (Dec 6, docs/story/fracture-descent/
conv-4-missions-35-onward.txt), every spoken line verbatim and in the script's order, read by place through R(…, CONV4)
(tools/campaign/script_parse.py prints each mission's sections and line numbers).

The review begins: the world answers in three regions at once, the people left outside the protected zones (Darian, Rhea
and the Wastelands settlement), the Ascendancy's false authority and Project Dominion, the sealed city of Veyra beneath
the black glass, and the first response record at the Observatory. Every boss is a campaign boss (never a one-claim
unique encounter)."""
from common import *

CHAPTER = (6, "The World Responds")

MISSIONS = [
    # =========================================================================================== MISSION 53
    {"id": "53", "title": "When the World Answers", "region": "Nexus City, Verdant Forest and Thalassia", "world": "nexus",
     "beat": "Three regions / convergence / boss", "chapters": [
        {"id": "53A", "title": "The First Response", "location": "THE ALLIED COMMAND", "kind": "cutscene", "start": "nexus-harbor",
         "music": "first_response", "open": R(53, "4", CONV4), "close": []},
        {"id": "53B", "title": "Nexus City: The Silent District", "location": "NEXUS CITY — THE SILENT DISTRICT", "kind": "hack", "amount": 3, "to": "nexus-central-plaza",
         "label": "Bring the district's network back", "music": "silent_district_53", "open": [], "close": R(53, "6", CONV4)},
        {"id": "53C", "title": "Verdant Forest: The Living Signal", "location": "VERDANT FOREST", "kind": "trace", "to": "nexus-university",
         "label": "Follow the signal through the forest", "music": "living_signal", "open": [], "close": R(53, "7", CONV4)},
        {"id": "53D", "title": "Thalassia: The City That Hears", "location": "THALASSIA", "kind": "reach", "to": "nexus-bastion",
         "label": "Reach the city that hears", "music": "city_that_hears", "open": [], "close": R(53, "8", CONV4)},
        {"id": "53E", "title": "The Three Signals Converge", "location": "THE SHARED NETWORK", "kind": "boss",
         "boss": "convergence-engine", "boss_name": "The Convergence Engine", "label": "Stop the Convergence Engine", "music": "convergence_engine",
         "open": R(53, "9", CONV4) + R(53, "10", CONV4), "radio": R(53, "13", CONV4), "close": []},
        {"id": "53F", "title": "The World Is Not One Voice", "location": "THE SHARED NETWORK", "kind": "cutscene", "music": "not_one_voice",
         "open": R(53, "14", CONV4) + R(53, "15", CONV4), "close": []},
    ]},
    # =========================================================================================== MISSION 54
    {"id": "54", "title": "The People Left Outside", "region": "The western Wastelands", "world": "wastelands",
     "beat": "Settlement / dispute / assault / boss", "chapters": [
        {"id": "54A", "title": "Outside the Protection", "location": "THE ALLIED COMMAND", "kind": "cutscene", "start": "wl-old-highway",
         "music": "left_outside", "open": R(54, "4", CONV4), "close": []},
        {"id": "54B", "title": "Crossing the Wastelands", "location": "THE WASTELANDS — THE BARRICADE", "kind": "reach", "to": "wl-crater",
         "label": "Cross the Wastelands to the settlement", "music": "crossing_wastelands", "open": [], "close": R(54, "6", CONV4)},
        {"id": "54C", "title": "The Settlement", "location": "THE SETTLEMENT", "kind": "talk", "who": "DARIAN", "to": "wl-crater",
         "label": "Find who sent the signal", "music": "the_settlement", "open": [], "close": R(54, "7", CONV4) + R(54, "8", CONV4)},
        {"id": "54D", "title": "The Monitoring Station Assault", "location": "THE MONITORING STATION", "kind": "kills", "amount": 9, "to": "vault-gate",
         "label": "Stop the extraction team at the station", "music": "station_assault", "open": R(54, "9", CONV4), "close": []},
        {"id": "54E", "title": "The Exclusion Marshal", "location": "THE MONITORING STATION", "kind": "boss",
         "boss": "exclusion-marshal", "boss_name": "The Exclusion Marshal", "label": "Defeat the Exclusion Marshal", "music": "exclusion_marshal",
         "open": R(54, "10", CONV4), "radio": R(54, "13", CONV4), "close": R(54, "14", CONV4)},
        {"id": "54F", "title": "A Place on the Map", "location": "THE SETTLEMENT", "kind": "cutscene", "music": "place_on_map",
         "open": R(54, "15", CONV4), "close": []},
    ]},
    # =========================================================================================== MISSION 55
    {"id": "55", "title": "The False Authority", "region": "Obsidian Reach — the blacksite", "world": "ember",
     "beat": "Infiltration / archive / boss / Project Dominion", "chapters": [
        {"id": "55A", "title": "A Stolen Decision", "location": "THE ALLIED COMMAND", "kind": "cutscene", "start": "sp-ash-outpost",
         "music": "false_authority", "open": R(55, "4", CONV4), "close": []},
        {"id": "55B", "title": "Infiltration", "location": "OBSIDIAN REACH", "kind": "reach", "to": "obsidian-ridge",
         "label": "Infiltrate the Obsidian Reach blacksite", "music": "infiltration", "open": [], "close": []},
        {"id": "55C", "title": "The Artificial Archive", "location": "THE BLACKSITE — THE ARTIFICIAL ARCHIVE", "kind": "hack", "amount": 3,
         "label": "Break into the artificial archive", "music": "artificial_archive", "open": [], "close": R(55, "7", CONV4) + R(55, "8", CONV4)},
        {"id": "55D", "title": "The False Arbiter", "location": "THE BLACKSITE — THE AGREEMENT CHAMBER", "kind": "boss",
         "boss": "false-arbiter", "boss_name": "The False Arbiter", "label": "Defeat the False Arbiter", "music": "false_arbiter",
         "open": R(55, "9", CONV4), "close": R(55, "12", CONV4) + R(55, "13", CONV4)},
        {"id": "55E", "title": "The Hidden Recording", "location": "THE BLACKSITE", "kind": "trace", "to": "sp-ancient-forge",
         "label": "Find the hidden recording", "music": "hidden_recording", "open": [], "close": R(55, "14", CONV4)},
        {"id": "55F", "title": "Project Dominion", "location": "THE BLACKSITE", "kind": "cutscene", "music": "project_dominion",
         "open": R(55, "15", CONV4), "close": []},
    ]},
    # =========================================================================================== MISSION 56
    {"id": "56", "title": "The Three Dominion Sites", "region": "Project Dominion — Sites Alpha, Beta and Gamma", "world": "ember",
     "beat": "Three sites / boss", "chapters": [
        {"id": "56A", "title": "Three Points on the Map", "location": "THE ALLIED COMMAND", "kind": "cutscene", "start": "sp-ash-outpost",
         "music": "dominion_sites", "open": R(56, "4", CONV4), "close": []},
        {"id": "56B", "title": "Site Alpha — The Archive Factory", "location": "SITE ALPHA", "kind": "core", "amount": 3, "to": "obsidian-ridge",
         "label": "Shut down the Archive Factory", "music": "archive_factory", "open": [], "close": R(56, "6", CONV4)},
        {"id": "56C", "title": "Site Beta — The Crucible", "location": "SITE BETA", "kind": "core", "amount": 3, "to": "sp-ancient-forge",
         "label": "Shut down the Crucible", "music": "crucible", "open": [], "close": R(56, "7", CONV4)},
        {"id": "56D", "title": "Site Gamma — The Synchronization Tower", "location": "SITE GAMMA", "kind": "reach", "to": "sp-ash-outpost",
         "label": "Reach the Synchronization Tower", "music": "synchronization_tower", "open": [], "close": R(56, "8", CONV4)},
        {"id": "56E", "title": "Dominion Siege Architect", "location": "THE SYNCHRONIZATION TOWER", "kind": "boss",
         "boss": "siege-architect", "boss_name": "Dominion Siege Architect", "label": "Defeat the Dominion Siege Architect", "music": "siege_architect",
         "open": R(56, "9", CONV4), "radio": R(56, "12", CONV4), "close": R(56, "13", CONV4)},
        {"id": "56F", "title": "The Foundation Remains", "location": "THE SYNCHRONIZATION TOWER", "kind": "cutscene", "music": "foundation_remains",
         "open": R(56, "14", CONV4), "close": []},
    ]},
    # =========================================================================================== MISSION 57
    {"id": "57", "title": "The City Beneath the Black Glass", "region": "Veyra — the sealed city", "world": "solara",
     "beat": "Exploration / memory / boss / the buried decision", "chapters": [
        {"id": "57A", "title": "The Sealed City", "location": "THE BLACK GLASS", "kind": "cutscene", "start": "solara-dunegate",
         "music": "black_glass", "open": R(57, "4", CONV4), "close": []},
        {"id": "57B", "title": "The Empty Streets", "location": "VEYRA — THE EMPTY STREETS", "kind": "trace", "to": "colonnade",
         "label": "Walk the empty streets", "music": "empty_streets", "open": [], "close": R(57, "6", CONV4)},
        {"id": "57C", "title": "The Lower City", "location": "VEYRA — THE LOWER CITY", "kind": "kills", "amount": 9, "to": "sunken-arcology",
         "label": "Fight into the lower city", "music": "lower_city", "open": [], "close": []},
        {"id": "57D", "title": "The City Remembers", "location": "VEYRA — THE LOWER CITY", "kind": "cutscene", "music": "veyra_remembers",
         "open": R(57, "8", CONV4), "close": []},
        {"id": "57E", "title": "The Glassbound Sovereign", "location": "VEYRA — THE CONTAINMENT HALL", "kind": "boss",
         "boss": "glassbound-sovereign", "boss_name": "The Glassbound Sovereign", "label": "Defeat the Glassbound Sovereign", "music": "glassbound_sovereign",
         "open": R(57, "9", CONV4), "close": R(57, "13", CONV4)},
        {"id": "57F", "title": "The First Respondent", "location": "VEYRA", "kind": "cutscene", "music": "first_respondent_57",
         "open": R(57, "14", CONV4), "close": []},
    ]},
    # =========================================================================================== MISSION 58
    {"id": "58", "title": "The First Respondent", "region": "The Observatory — the Broken Meridian", "world": "aurora-gate",
     "beat": "Trials / the original transmission / boss / NOVA", "chapters": [
        {"id": "58A", "title": "The Broken Horizon", "location": "THE OBSERVATORY", "kind": "cutscene", "start": "ag-airport",
         "music": "broken_horizon", "open": R(58, "4", CONV4), "close": []},
        {"id": "58B", "title": "The Broken Meridian", "location": "THE BROKEN MERIDIAN", "kind": "reach", "to": "ag-observatory",
         "label": "Cross the Broken Meridian", "music": "broken_meridian", "open": [], "close": R(58, "6", CONV4)},
        {"id": "58C", "title": "The Observation Trials", "location": "THE OBSERVATORY — THE TRIALS", "kind": "hack", "amount": 3,
         "label": "Pass the three observation trials", "music": "observation_trials", "open": [], "close": R(58, "10", CONV4)},
        {"id": "58D", "title": "The Original Transmission", "location": "THE OBSERVATORY — THE RECEIVER", "kind": "cutscene", "music": "original_transmission",
         "open": R(58, "11", CONV4), "close": []},
        {"id": "58E", "title": "The First Response Warden", "location": "THE OBSERVATORY — THE RECEIVER", "kind": "boss",
         "boss": "first-response-warden", "boss_name": "The First Response Warden", "label": "Defeat the First Response Warden", "music": "first_response_warden",
         "open": R(58, "12", CONV4), "close": R(58, "16", CONV4)},
        {"id": "58F", "title": "NOVA's Reaction", "location": "THE OBSERVATORY", "kind": "cutscene", "music": "novas_reaction",
         "open": R(58, "17", CONV4), "close": []},
        {"id": "58G", "title": "The Response Continues", "location": "THE OBSERVATORY", "kind": "cutscene", "music": "response_continues",
         "open": R(58, "18", CONV4), "close": []},
    ]},
]

STAGES = {
    "53A": "command_post", "53B": "street", "53C": "forest", "53D": "pool", "53E": "void", "53F": "void",
    "54A": "command_post", "54B": "desert_road", "54C": "desert_camp", "54D": "station", "54E": "station", "54F": "desert_camp",
    "55A": "command_post", "55B": "engine", "55C": "lab_red", "55D": "lab_red", "55E": "lab", "55F": "lab",
    "56A": "command_post", "56B": "engine", "56C": "engine", "56D": "tower", "56E": "tower", "56F": "tower",
    "57A": "crater", "57B": "ribcage", "57C": "ribcage", "57D": "memory", "57E": "palace", "57F": "palace",
    "58A": "observatory", "58B": "observatory", "58C": "observatory", "58D": "memory", "58E": "observatory", "58F": "observatory",
    "58G": "observatory",
}
ACTS = {}
# the bosses on the build's campaign hulls (boss.gd BOSSES; never a unique encounter's), under their script names
BOSSES = {"convergence-engine": "relay-guardian", "exclusion-marshal": "fracture-commander", "false-arbiter": "ascendant-construct",
          "siege-architect": "colossus", "glassbound-sovereign": "astravore", "first-response-warden": "watcher-sentinel"}
