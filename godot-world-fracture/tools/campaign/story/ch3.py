"""Chapter 3 — Echoes of the Fallen, Missions 17–25: the owner's full scripts (Dec 6, docs/story/fracture-descent/
conv-3-missions-08-onward.txt), every spoken line verbatim and in the script's order, read by place through R()
(tools/campaign/script_parse.py prints each mission's sections and line numbers).

The world out of balance after two restorations; the custodians and the Forgotten Custodian; the First Keeper's buried
record and his debt; the Meridian road, the borrowed voices (Cole's among them, never live), the Fifth Signal, the buried
city of the Five, and the Third Boundary that refused. Places: Eldergrove's forest (17–18), Aetherion (19), the
wastelands' road and buried city (20, 24–25), Nexus City's broadcast towers (21), Thalassia (22), Aurora Gate's
observatory (23). Every boss is a campaign boss (never a one-claim unique encounter)."""
from common import *

CHAPTER = (3, "Echoes of the Fallen")

MISSIONS = [
    # =========================================================================================== MISSION 17
    {"id": "17", "title": "A World Out of Balance", "region": "The eastern transit settlement", "world": "eldergrove",
     "beat": "Investigation / rescue / boss", "chapters": [
        {"id": "17A", "title": "The World Is Changing", "location": "THE ALLIED COMMAND", "kind": "cutscene", "start": "eg-airport",
         "music": "out_of_balance", "open": R(17, "1"), "close": []},
        {"id": "17B", "title": "The Evacuation Road", "location": "THE FOREST ROAD", "kind": "trace", "to": "eg-falls",
         "label": "Investigate the abandoned evacuation road", "music": "forest_road_mystery", "open": [], "close": R(17, "4")},
        {"id": "17C", "title": "The Forest Road", "location": "THE FOREST ROAD", "kind": "kills", "amount": 8,
         "label": "Save the pinned-down patrol", "music": "forest_road", "open": R(17, "5"), "close": []},
        {"id": "17D", "title": "The Settlement's Problem", "location": "THE EASTERN TRANSIT SETTLEMENT", "kind": "hack", "amount": 2, "to": "eg-village",
         "label": "Restore the settlement's power station", "music": "settlement", "open": R(17, "8"), "close": R(17, "9")},
        {"id": "17E", "title": "The Hollow Sentinel", "location": "THE FOREST'S UNDERGROUND NETWORK", "kind": "boss",
         "boss": "hollow-sentinel", "boss_name": "The Hollow Sentinel", "label": "Defeat the Hollow Sentinel", "music": "hollow_sentinel",
         "open": R(17, "10"), "close": R(17, "15")},
        {"id": "17F", "title": "A Warning from the Forest", "location": "THE EASTERN TRANSIT SETTLEMENT", "kind": "cutscene", "music": "forest_warning",
         "open": R(17, "16"), "close": []},
    ]},
    # =========================================================================================== MISSION 18
    {"id": "18", "title": "The Forgotten Custodian", "region": "The northern forest sanctuary", "world": "eldergrove",
     "beat": "Exploration / dungeon / boss", "chapters": [
        {"id": "18A", "title": "A Message from the Dead", "location": "THE ALLIED COMMAND", "kind": "cutscene", "start": "eg-village",
         "music": "message_from_dead", "open": R(18, "1"), "close": []},
        {"id": "18B", "title": "Find the Forgotten Sanctuary", "location": "THE NORTHERN FOREST", "kind": "reach", "to": "eg-shrine",
         "label": "Find the Forgotten Sanctuary", "music": "forgotten_sanctuary", "open": [], "close": R(18, "3")},
        {"id": "18C", "title": "The Sanctuary Defenders", "location": "THE FORGOTTEN SANCTUARY — THE GATE", "kind": "kills", "amount": 8,
         "label": "Break the sanctuary's defenders", "music": "sanctuary_defenders", "open": R(18, "4"), "close": []},
        {"id": "18D", "title": "The Custodian's Path", "location": "THE FORGOTTEN SANCTUARY — THE HALL OF NAMES", "kind": "trace",
         "label": "Walk the Custodian's Path", "music": "custodians_path", "open": [], "close": R(18, "8")},
        {"id": "18E", "title": "The Forgotten Custodian", "location": "THE FORGOTTEN SANCTUARY — THE LAST CHAMBER", "kind": "boss",
         "boss": "forgotten-custodian", "boss_name": "The Forgotten Custodian", "label": "Face the Forgotten Custodian", "music": "forgotten_custodian",
         "open": R(18, "9"), "radio": R(18, "11"), "close": R(18, "14")},
        {"id": "18F", "title": "A History Deliberately Buried", "location": "THE FORGOTTEN SANCTUARY", "kind": "cutscene", "music": "history_buried",
         "open": R(18, "15"), "close": []},
    ]},
    # =========================================================================================== MISSION 19
    {"id": "19", "title": "The Truth Beneath the First Seal", "region": "Aetherion — beneath the First Seal", "world": "skyhaven",
     "beat": "Return / memory vault / confrontation / boss", "chapters": [
        {"id": "19A", "title": "Returning to the Beginning", "location": "AETHERION — THE FIRST SEAL FRONT", "kind": "cutscene", "start": "sk-view",
         "music": "return_beginning", "open": R(19, "1"), "close": []},
        {"id": "19B", "title": "The Ascendancy Interruption", "location": "AETHERION — THE WESTERN RIDGE", "kind": "kills", "amount": 8, "to": "sk-light",
         "label": "Break the Ascendancy ambush", "music": "ascendancy_interruption", "open": [], "radio": R(19, "3"), "close": []},
        {"id": "19C", "title": "The Subterranean Memory Vault", "location": "BENEATH THE FIRST SEAL", "kind": "reach", "to": "sk-abbey",
         "label": "Descend into the memory vault", "music": "memory_vault", "open": [], "close": R(19, "5")},
        {"id": "19D", "title": "Reconstruct the Missing History", "location": "THE MEMORY VAULT", "kind": "hack", "amount": 3,
         "label": "Reconstruct the three memories", "music": "missing_history", "open": [], "close": R(19, "7,8,9")},
        {"id": "19E", "title": "The Confrontation", "location": "THE MEMORY VAULT", "kind": "cutscene", "music": "keeper_confrontation",
         "open": R(19, "10"), "close": []},
        {"id": "19F", "title": "The Memory Warden", "location": "THE MEMORY VAULT — THE FINAL RECORD", "kind": "boss",
         "boss": "memory-warden", "boss_name": "The Memory Warden", "label": "Defeat the Memory Warden", "music": "memory_warden",
         "open": R(19, "11"), "close": R(19, "16")},
        {"id": "19G", "title": "Someone Else Is Listening", "location": "AETHERION — AND ELSEWHERE", "kind": "cutscene", "music": "someone_listening",
         "open": R(19, "17"), "close": []},
    ]},
    # =========================================================================================== MISSION 20
    {"id": "20", "title": "The Road That Remembers", "region": "The Meridian road", "world": "wastelands",
     "beat": "Convoy escort / exploration / boss", "chapters": [
        {"id": "20A", "title": "The Coordinates", "location": "THE ALLIED COMMAND", "kind": "cutscene", "start": "wl-old-highway",
         "music": "road_coordinates", "open": R(20, "2"), "close": []},
        {"id": "20B", "title": "Protect the Survey Convoy", "location": "THE ROAD THAT REMEMBERS", "kind": "survive", "amount": 70,
         "label": "Protect the survey convoy", "music": "survey_convoy", "open": R(20, "4"), "close": []},
        {"id": "20C", "title": "Nomad Crossing", "location": "NOMAD CROSSING", "kind": "talk", "who": "TAMSIN", "to": "wl-crater",
         "label": "Find the nomads at the crossing", "music": "nomad_crossing", "open": [], "close": R(20, "6")},
        {"id": "20D", "title": "The Buried Meridian", "location": "THE BURIED MERIDIAN", "kind": "trace", "to": "vault-gate",
         "label": "Find the Buried Meridian", "music": "buried_meridian", "open": [], "close": R(20, "7")},
        {"id": "20E", "title": "The Cartographer Engine", "location": "THE BURIED MERIDIAN", "kind": "boss",
         "boss": "cartographer-engine", "boss_name": "The Cartographer Engine", "label": "Defeat the Cartographer Engine", "music": "cartographer_engine",
         "open": [], "radio": R(20, "9,10"), "close": R(20, "11")},
        {"id": "20F", "title": "Something Remembers", "location": "THE BURIED MERIDIAN", "kind": "cutscene", "music": "road_remembers",
         "open": R(20, "12"), "close": []},
    ]},
    # =========================================================================================== MISSION 21
    {"id": "21", "title": "The Borrowed Voices", "region": "Nexus City — the broadcast network", "world": "nexus",
     "beat": "Investigation / infiltration / boss", "chapters": [
        {"id": "21A", "title": "The Voice on the Radio", "location": "NEXUS CITY", "kind": "cutscene", "start": "nexus-harbor",
         "music": "borrowed_voices", "open": R(21, "2"), "close": []},
        {"id": "21B", "title": "Follow the Transmission", "location": "NEXUS CITY — TRANSIT CONTROL, THE TOWER, THE WATERFRONT", "kind": "trace", "to": "terminal:nexus",
         "label": "Follow the transmission through the city", "music": "follow_transmission", "open": [], "close": R(21, "5,6")},
        {"id": "21C", "title": "The Tower Infiltration", "location": "THE BROADCAST TOWER", "kind": "hack", "amount": 3, "to": "nexus-bastion",
         "label": "Infiltrate the broadcast tower", "music": "tower_infiltration", "open": [], "close": R(21, "8")},
        {"id": "21D", "title": "The Voice That Shouldn't Exist", "location": "THE BROADCAST TOWER — THE TOP", "kind": "cutscene", "music": "voice_shouldnt_exist",
         "open": R(21, "10"), "close": []},
        {"id": "21E", "title": "The Signal Broker", "location": "THE BROADCAST TOWER — THE TOP", "kind": "boss",
         "boss": "signal-broker", "boss_name": "The Signal Broker", "label": "Defeat the Signal Broker", "music": "signal_broker",
         "open": [], "radio": R(21, "12,13"), "close": R(21, "14")},
        {"id": "21F", "title": "A Message for the First Keeper", "location": "NEXUS CITY", "kind": "cutscene", "music": "keeper_message",
         "open": R(21, "15"), "close": []},
    ]},
    # =========================================================================================== MISSION 22
    {"id": "22", "title": "The Keeper's Debt", "region": "Thalassia — the Hall of Witnesses", "world": "thalassia",
     "beat": "Investigation / memory / boss / revelation", "chapters": [
        {"id": "22A", "title": "Beneath the Ocean", "location": "THALASSIA", "kind": "cutscene", "start": "th-port",
         "music": "keepers_debt", "open": R(22, "2"), "close": []},
        {"id": "22B", "title": "The City's Warning", "location": "THALASSIA — THE ARCHIVE GATE", "kind": "talk", "who": "NERIS", "to": "th-market",
         "label": "Ask the archive's warden for passage", "music": "city_warning", "open": [], "close": R(22, "4")},
        {"id": "22C", "title": "The Sunken Transit Network", "location": "THALASSIA — THE SUNKEN TRANSIT NETWORK", "kind": "hack", "amount": 2, "to": "th-research",
         "label": "Open the sealed transit network", "music": "sunken_transit", "open": [], "close": R(22, "5")},
        {"id": "22D", "title": "The Hall of Witnesses", "location": "THALASSIA — THE HALL OF WITNESSES", "kind": "trace",
         "label": "Recover the three memory fragments", "music": "hall_of_witnesses", "open": R(22, "7"), "close": R(22, "8,9,10")},
        {"id": "22E", "title": "The Oathbound Executor", "location": "THALASSIA — THE HALL OF WITNESSES", "kind": "boss",
         "boss": "oathbound-executor", "boss_name": "The Oathbound Executor", "label": "Defeat the Oathbound Executor", "music": "oathbound_executor",
         "open": [], "radio": R(22, "12,13"), "close": R(22, "14")},
        {"id": "22F", "title": "The Cost of Silence", "location": "THALASSIA — THE HALL OF WITNESSES", "kind": "cutscene", "music": "cost_of_silence",
         "open": R(22, "15"), "close": []},
    ]},
    # =========================================================================================== MISSION 23
    {"id": "23", "title": "The Fifth Signal", "region": "The Eastern Relay District and the Aetherion Observatory", "world": "aurora-gate",
     "beat": "Strategic operation / defense / boss", "chapters": [
        {"id": "23A", "title": "The World Responds", "location": "THE ALLIED COMMAND", "kind": "cutscene", "start": "ag-airport",
         "music": "fifth_signal", "open": R(23, "2"), "close": []},
        {"id": "23B", "title": "The Selected Operation", "location": "THE EASTERN RELAY DISTRICT", "kind": "survive", "amount": 70,
         "label": "Hold the relay district against the Ascendancy", "music": "selected_operation", "open": [], "close": []},
        {"id": "23C", "title": "The Four Transmissions", "location": "THE AETHERION OBSERVATORY", "kind": "hack", "amount": 4, "to": "ag-observatory",
         "label": "Recover the four transmissions", "music": "four_transmissions", "open": [], "close": R(23, "9")},
        {"id": "23D", "title": "The Ascendancy Signal Marshal", "location": "THE OBSERVATORY RELAY", "kind": "boss",
         "boss": "signal-marshal", "boss_name": "The Ascendancy Signal Marshal", "label": "Defeat the Signal Marshal", "music": "signal_marshal",
         "open": [], "radio": R(23, "11"), "close": []},
        {"id": "23E", "title": "The Missing Component", "location": "THE AETHERION OBSERVATORY", "kind": "cutscene", "music": "missing_component",
         "open": R(23, "14"), "close": []},
    ]},
    # =========================================================================================== MISSION 24
    {"id": "24", "title": "The City Beneath the Dust", "region": "The buried city", "world": "wastelands",
     "beat": "Descent / exploration / boss", "chapters": [
        {"id": "24A", "title": "The Ground Opens", "location": "THE WASTELANDS", "kind": "cutscene", "start": "wl-crater",
         "music": "ground_opens", "open": R(24, "2"), "close": []},
        {"id": "24B", "title": "The Descent", "location": "THE BURIED CITY — THE DESCENT", "kind": "kills", "amount": 8,
         "label": "Get past the city's defense network", "music": "descent", "open": R(24, "4"), "close": []},
        {"id": "24C", "title": "The Residential Quarter", "location": "THE BURIED CITY — THE RESIDENTIAL QUARTER", "kind": "trace", "to": "vault-gate",
         "label": "Search the residential quarter", "music": "residential_quarter", "open": [], "close": R(24, "5")},
        {"id": "24D", "title": "The Council Chamber", "location": "THE BURIED CITY — THE COUNCIL CHAMBER", "kind": "hack", "amount": 3,
         "label": "Wake the council chamber", "music": "council_chamber", "open": [], "close": R(24, "6")},
        {"id": "24E", "title": "The Hollow Architect", "location": "THE BURIED CITY — THE COUNCIL CHAMBER", "kind": "boss",
         "boss": "hollow-architect", "boss_name": "The Hollow Architect", "label": "Defeat the Hollow Architect", "music": "hollow_architect",
         "open": R(24, "8"), "radio": R(24, "10"), "close": R(24, "11")},
        {"id": "24F", "title": "The Fifth Seat", "location": "THE BURIED CITY — THE COUNCIL CHAMBER", "kind": "cutscene", "music": "fifth_seat",
         "open": R(24, "12"), "close": []},
    ]},
    # =========================================================================================== MISSION 25
    {"id": "25", "title": "The Boundary That Refused", "region": "The buried city — the Threshold Chamber", "world": "wastelands",
     "beat": "Large-scale defense / vanguard / Harbinger / chapter finale", "chapters": [
        {"id": "25A", "title": "The Army Beneath the Horizon", "location": "THE BURIED CITY — THE CENTRAL OBSERVATORY", "kind": "cutscene", "start": "vault-gate",
         "music": "army_horizon", "open": R(25, "2"), "close": []},
        {"id": "25B", "title": "Hold the Outer Approach", "location": "THE OUTER APPROACH", "kind": "survive", "amount": 80, "to": "wl-crater",
         "label": "Hold the outer approach", "music": "outer_approach", "open": [], "radio": R(25, "4"), "close": []},
        {"id": "25C", "title": "The City Under Attack", "location": "THE BURIED CITY", "kind": "core", "amount": 3,
         "label": "Help the city's defenses wake", "music": "city_under_attack", "open": R(25, "5"), "close": []},
        {"id": "25D", "title": "Harbinger's Vanguard", "location": "THE BURIED CITY — THE THRESHOLD GATE", "kind": "boss",
         "boss": "harbingers-vanguard", "boss_name": "Harbinger's Vanguard", "label": "Break Harbinger's Vanguard", "music": "vanguard",
         "open": R(25, "6"), "close": R(25, "9")},
        {"id": "25E", "title": "The Descent to the Threshold Chamber", "location": "THE THRESHOLD CHAMBER", "kind": "reach", "to": "vault-gate",
         "label": "Descend to the Threshold Chamber", "music": "threshold_descent", "open": [], "close": R(25, "10")},
        {"id": "25F", "title": "Harbinger", "location": "THE THRESHOLD CHAMBER", "kind": "boss",
         "boss": "harbinger", "boss_name": "Harbinger", "label": "Face Harbinger", "music": "harbinger_battle",
         "open": R(25, "11"), "radio": R(25, "12,13"), "close": R(25, "14")},
        {"id": "25G", "title": "The Boundary Refuses", "location": "THE THRESHOLD CHAMBER", "kind": "cutscene", "music": "boundary_refuses",
         "open": R(25, "15") + T("THE FRACTURE DESCENT — CHAPTER 3 COMPLETE"), "close": []},
    ]},
]

STAGES = {
    "17A": "command_post", "17B": "forest", "17C": "forest", "17D": "village", "17E": "falls", "17F": "village",
    "18A": "command_post", "18B": "forest", "18C": "stones", "18D": "murals", "18E": "sanctuary", "18F": "sanctuary",
    "19A": "sanctuary", "19B": "battlefield", "19C": "shaft", "19D": "memory", "19E": "memory", "19F": "archive", "19G": "void",
    "20A": "command_post", "20B": "desert_road", "20C": "desert_camp", "20D": "dig", "20E": "dig", "20F": "dig",
    "21A": "broadcast", "21B": "neon_street", "21C": "tower", "21D": "broadcast", "21E": "broadcast", "21F": "command_post",
    "22A": "docks", "22B": "market", "22C": "tubes", "22D": "archive", "22E": "archive", "22F": "memory",
    "23A": "command_post", "23B": "street_battle", "23C": "observatory", "23D": "observatory", "23E": "observatory",
    "24A": "crater", "24B": "ribcage", "24C": "vault", "24D": "palace", "24E": "palace", "24F": "palace",
    "25A": "observatory", "25B": "battlefield", "25C": "street_battle", "25D": "vault_gate", "25E": "shaft", "25F": "chamber",
    "25G": "chamber",
}
ACTS = {}
# the bosses on the build's campaign hulls (boss.gd BOSSES; never a unique encounter's), under their script names
BOSSES = {'hollow-sentinel': 'research-guardian', 'forgotten-custodian': 'outer-seal-guardian', 'memory-warden': 'archive-warden', 'cartographer-engine': 'relay-guardian', 'signal-broker': 'fracture-commander', 'oathbound-executor': 'fracture-executioner', 'signal-marshal': 'ascendant-construct', 'hollow-architect': 'colossus', 'harbingers-vanguard': 'fracture-guardian'}
