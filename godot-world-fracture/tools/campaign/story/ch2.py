"""Chapter 2 — The War Beyond the Seal, Missions 11–16: the owner's full scripts (Dec 6, docs/story/fracture-descent/
conv-3-missions-08-onward.txt), every spoken line verbatim and in the script's order, read by place through R()
(tools/campaign/script_parse.py prints each mission's sections and line numbers).

The boundaries: the First Seal held (Chapter 1), the Drowned Archive under Thalassia, the Silent Witness in Frost Spire,
the second boundary beneath Glasswind Basin (Solara's desert), forced open by the Ascendancy and stabilized in Mission 16.
Dr. Ilyra Sen (ILYRA SEN) is the rescued researcher from Mission 15. Every boss is a campaign boss (never a one-claim
unique encounter)."""
from common import *

CHAPTER = (2, "The War Beyond the Seal")

MISSIONS = [
    # =========================================================================================== MISSION 11
    {"id": "11", "title": "After the First Seal", "region": "Aetherion — the First Seal Front", "world": "skyhaven",
     "beat": "Aftermath / defense / investigation", "chapters": [
        {"id": "11A", "title": "A Victory That Doesn't Feel Like One", "location": "AETHERION — THE RETURNED CAMP", "kind": "cutscene",
         "start": "sk-view", "music": "hollow_victory", "open": R(11, "1"), "close": []},
        {"id": "11B", "title": "The Eastern Perimeter", "location": "AETHERION — THE EASTERN PERIMETER", "kind": "core", "amount": 3,
         "label": "Destroy the three enemy signal beacons", "music": "perimeter_attack",
         "open": R(11, "2"), "radio": R(11, "3"), "close": []},
        {"id": "11C", "title": "The Siege Engine", "location": "AETHERION — THE EASTERN APPROACH", "kind": "boss",
         "boss": "siege-engine", "boss_name": "The Siege Engine", "label": "Stop the Siege Engine before it reaches the camp",
         "music": "siege_engine", "open": R(11, "5"), "close": []},
        {"id": "11D", "title": "The Machine Was Not Attacking Randomly", "location": "AETHERION — THE SIEGE ENGINE'S WRECK", "kind": "trace",
         "label": "Search the Siege Engine's wreck", "music": "machine_investigation", "open": [], "close": R(11, "8")},
        {"id": "11E", "title": "A Second Signal", "location": "AETHERION — THE COMMAND SHELTER", "kind": "cutscene", "music": "second_signal",
         "open": R(11, "9"), "close": []},
    ]},
    # =========================================================================================== MISSION 12
    {"id": "12", "title": "The Drowned Archive", "region": "Thalassia", "world": "thalassia",
     "beat": "Underwater exploration / investigation / boss", "chapters": [
        {"id": "12A", "title": "Beneath the Surface", "location": "THE COASTLINE — THE OLD TRANSIT ROUTE", "kind": "cutscene",
         "start": "th-port", "music": "beneath_surface", "open": R(12, "1"), "close": []},
        {"id": "12B", "title": "Entering the Underwater City", "location": "THALASSIA — THE SILENT PLAZA", "kind": "reach", "to": "th-central-plaza",
         "label": "Enter Thalassia", "music": "thalassia", "open": R(12, "2"), "close": []},
        {"id": "12C", "title": "Drowned Sentinels", "location": "THALASSIA — THE SILENT PLAZA", "kind": "kills", "amount": 7,
         "label": "Clear the Drowned Sentinels", "music": "drowned_sentinels", "open": [], "close": []},
        {"id": "12D", "title": "Restore the Transit Network", "location": "THALASSIA — THE PRESSURE GARDENS", "kind": "hack", "amount": 2, "to": "th-garden",
         "label": "Restore the transit network", "music": "thalassia", "open": R(12, "6"), "close": R(12, "7")},
        {"id": "12E", "title": "The Drowned Archive", "location": "THALASSIA — THE ARCHIVE", "kind": "trace", "to": "th-research",
         "label": "Read the archive's records", "music": "drowned_archive",
         "open": R(12, "8"), "close": R(12, "9,10,11")},
        {"id": "12F", "title": "The Abyssal Warden", "location": "THALASSIA — THE ARCHIVE", "kind": "boss",
         "boss": "abyssal-warden", "boss_name": "The Abyssal Warden", "label": "Defeat the Abyssal Warden", "music": "abyssal_warden",
         "open": R(12, "12"), "close": R(12, "17")},
        {"id": "12G", "title": "Something Remembers", "location": "THALASSIA — ABOVE THE ARCHIVE", "kind": "cutscene", "music": "something_remembers",
         "open": R(12, "18"), "close": []},
    ]},
    # =========================================================================================== MISSION 13
    {"id": "13", "title": "The Silent Witness", "region": "Frost Spire", "world": "frostveil",
     "beat": "Cold-weather traversal / investigation / boss", "chapters": [
        {"id": "13A", "title": "The Frozen Signal", "location": "FROST SPIRE — THE APPROACH", "kind": "cutscene",
         "start": "fv-camp", "music": "frozen_signal", "open": R(13, "1"), "close": []},
        {"id": "13B", "title": "Cross the Frozen Approach", "location": "FROST SPIRE — THE ABANDONED EXPEDITION", "kind": "reach", "to": "fv-crevasses",
         "label": "Cross the frozen approach", "music": "frozen_approach", "open": [], "close": R(13, "4")},
        {"id": "13C", "title": "The Mountain Patrol", "location": "FROST SPIRE — THE RIDGE", "kind": "kills", "amount": 7,
         "label": "Break the Ascendancy mountain patrol", "music": "mountain_patrol", "open": [], "radio": R(13, "5"), "close": []},
        {"id": "13D", "title": "The Three Observations", "location": "INSIDE FROST SPIRE", "kind": "hack", "amount": 3, "to": "fv-spine",
         "label": "Solve the Three Observations", "music": "frost_spire", "open": R(13, "6"), "close": R(13, "7")},
        {"id": "13E", "title": "The Silent Observatory", "location": "FROST SPIRE — THE SILENT OBSERVATORY", "kind": "cutscene", "music": "observatory",
         "open": R(13, "8"), "close": []},
        {"id": "13F", "title": "The Witness", "location": "FROST SPIRE — THE SILENT OBSERVATORY", "kind": "boss",
         "boss": "the-witness", "boss_name": "The Witness", "label": "Defeat the Witness", "music": "the_witness",
         "open": R(13, "9"), "radio": R(13, "11"), "close": R(13, "14")},
        {"id": "13G", "title": "Harbinger's Next Move", "location": "AN ASCENDANCY COMMAND POST", "kind": "cutscene", "music": "harbinger_theme",
         "open": R(13, "15"), "close": []},
    ]},
    # =========================================================================================== MISSION 14
    {"id": "14", "title": "Beneath the Burning Sky", "region": "Glasswind Basin", "world": "solara",
     "beat": "Desert traversal / excavation / boss", "chapters": [
        {"id": "14A", "title": "Coordinates in the Sand", "location": "GLASSWIND BASIN", "kind": "cutscene",
         "start": "solara-dunegate", "music": "burning_sky", "open": R(14, "1"), "close": []},
        {"id": "14B", "title": "The Sunken Highway", "location": "GLASSWIND BASIN — THE SUNKEN HIGHWAY", "kind": "kills", "amount": 8, "to": "colonnade",
         "label": "Break the checkpoint on the Sunken Highway", "music": "sunken_highway", "open": R(14, "5"), "close": []},
        {"id": "14C", "title": "The Buried Expedition Site", "location": "GLASSWIND BASIN — THE EXPEDITION SITE", "kind": "hack", "amount": 3, "to": "sunken-arcology",
         "label": "Restore the excavation lift", "music": "buried_site", "open": R(14, "7"), "close": R(14, "8")},
        {"id": "14D", "title": "The Dune Colossus", "location": "GLASSWIND BASIN — THE EXCAVATION", "kind": "boss",
         "boss": "dune-colossus", "boss_name": "The Dune Colossus", "label": "Defeat the Dune Colossus", "music": "dune_colossus",
         "open": R(14, "9"), "close": R(14, "14")},
        {"id": "14E", "title": "The Excavation Continues", "location": "THE ASCENDANCY EXCAVATION", "kind": "cutscene", "music": "harbinger_theme",
         "open": R(14, "15"), "close": []},
    ]},
    # =========================================================================================== MISSION 15
    {"id": "15", "title": "The Enemy Beneath", "region": "Glasswind Basin — the Ascendancy excavation", "world": "solara",
     "beat": "Infiltration / rescue / boss", "chapters": [
        {"id": "15A", "title": "Inside Enemy Territory", "location": "THE ASCENDANCY EXCAVATION PERIMETER", "kind": "cutscene",
         "start": "sunken-arcology", "music": "enemy_territory", "open": R(15, "1"), "close": []},
        {"id": "15B", "title": "The Control Network", "location": "THE EXCAVATION — THE CONTROL NETWORK", "kind": "hack", "amount": 2, "to": "solar-array",
         "label": "Breach the excavation perimeter and reach the control network", "music": "control_network", "open": [], "close": R(15, "5")},
        {"id": "15C", "title": "Rescue the Researchers", "location": "THE EXCAVATION — THE RESEARCH WING", "kind": "talk", "who": "ILYRA SEN", "to": "ribcage",
         "label": "Rescue the researchers", "music": "rescue", "open": [], "close": R(15, "6")},
        {"id": "15D", "title": "The Lower Boundary Works", "location": "THE LOWER BOUNDARY WORKS", "kind": "cutscene", "music": "boundary_works",
         "open": R(15, "8"), "close": []},
        {"id": "15E", "title": "The Excavation Overseer", "location": "THE LOWER BOUNDARY WORKS", "kind": "boss",
         "boss": "excavation-overseer", "boss_name": "The Excavation Overseer", "label": "Defeat the Excavation Overseer", "music": "excavation_overseer",
         "open": [], "radio": R(15, "11,12"), "close": R(15, "14")},
        {"id": "15F", "title": "The Cost of Interference", "location": "GLASSWIND BASIN", "kind": "cutscene", "music": "cost_of_interference",
         "open": R(15, "15"), "close": []},
    ]},
    # =========================================================================================== MISSION 16
    {"id": "16", "title": "The Second Boundary", "region": "Glasswind Basin — the second boundary", "world": "solara",
     "beat": "Large-scale assault / ancient trial / major boss / chapter finale", "chapters": [
        {"id": "16A", "title": "The Final Warning", "location": "GLASSWIND BASIN — THE ALLIED LINE", "kind": "cutscene",
         "start": "colonnade", "music": "final_warning", "open": R(16, "1"), "close": []},
        {"id": "16B", "title": "Break the Outer Defenses", "location": "THE EXCAVATION PERIMETER", "kind": "core", "amount": 3, "to": "solar-array",
         "label": "Break the outer defenses", "music": "boundary_assault", "open": [], "radio": R(16, "4"), "close": []},
        {"id": "16C", "title": "Stop the Drilling Machinery", "location": "THE EXCAVATION — THE DRILLS", "kind": "core", "amount": 3,
         "label": "Stop the drilling machinery", "music": "boundary_assault", "open": [], "close": R(16, "6")},
        {"id": "16D", "title": "The Ancient Trial", "location": "THE SECOND BOUNDARY — THE TRIAL", "kind": "trace", "to": "sunken-arcology",
         "label": "Pass the three trials", "music": "ancient_trial", "open": R(16, "7"), "close": R(16, "10")},
        {"id": "16E", "title": "Harbinger's Chosen", "location": "THE SECOND BOUNDARY — THE CENTRAL CHAMBER", "kind": "boss",
         "boss": "harbingers-chosen", "boss_name": "Harbinger's Chosen", "label": "Defeat Harbinger's Chosen", "music": "harbingers_chosen",
         "open": R(16, "11"), "radio": R(16, "13,14"), "close": R(16, "17")},
        {"id": "16F", "title": "Stabilize the Second Boundary", "location": "THE SECOND BOUNDARY — THE CENTRAL CHAMBER", "kind": "core", "amount": 3,
         "label": "Restore the stabilizers", "music": "boundary_stabilized", "open": [], "close": R(16, "18")},
        {"id": "16G", "title": "The War Expands", "location": "GLASSWIND BASIN — AND FAR BEYOND", "kind": "cutscene", "music": "war_expands",
         "open": R(16, "19") + R(16, "20") + T("THE FRACTURE DESCENT — CHAPTER 2 COMPLETE"), "close": []},
    ]},
]

STAGES = {
    "11A": "camp", "11B": "street_battle", "11C": "battlefield", "11D": "crater", "11E": "command_post",
    "12A": "docks", "12B": "pool", "12C": "pool", "12D": "garden", "12E": "archive", "12F": "archive", "12G": "pool",
    "13A": "snow_camp", "13B": "snow_camp", "13C": "snow_camp", "13D": "ice_cave", "13E": "observatory", "13F": "observatory",
    "13G": "command_post",
    "14A": "desert_camp", "14B": "desert_road", "14C": "dig", "14D": "dig", "14E": "dig",
    "15A": "desert_camp", "15B": "lab_red", "15C": "lab", "15D": "chamber", "15E": "chamber", "15F": "desert_camp",
    "16A": "desert_camp", "16B": "street_battle", "16C": "dig", "16D": "stones", "16E": "chamber", "16F": "chamber",
    "16G": "sanctuary",
}
ACTS = {}
# the bosses on the build's campaign hulls (boss.gd BOSSES; never a unique encounter's), under their script names
BOSSES = {'siege-engine': 'ascendant-construct', 'abyssal-warden': 'astravore', 'the-witness': 'watcher-sentinel', 'dune-colossus': 'colossus', 'excavation-overseer': 'lockdown-warden', 'harbingers-chosen': 'fracture-executioner'}
