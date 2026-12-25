"""Chapter 9 — The First Keeper, Missions 101–103: the owner's full scripts (Dec 25, docs/story/fracture-descent/
conv-6b-missions-101-103.txt, assembled verbatim from conversation (6)), every spoken line verbatim and in the script's
order, read by place through R(…, CONV6B); drafted by tools/campaign/script_chapters.py. Captain Cole's live lines go to
Commander Kade (common.cole_lives_on_as: Cole dies in Mission 06 and stays dead). Every boss is a campaign boss (never a
one-claim unique encounter)."""
from common import *

CHAPTER = (9, "The First Keeper")

MISSIONS = cole_lives_on_as([
    # =========================================================================================== MISSION 101
    {"id": "101", "title": "The Keeper's Trail", "region": "Farther Reach — The Keeper's Causeway", "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "101A", "title": "The Keeper's Trail", "location": "FARTHER REACH — THE KEEPER'S CAUSEWAY", "kind": "cutscene", "start": "sr-drift", "music": "opening_cinematic", "open": R(101, "1", CONV6B), "close": []},
        {"id": "101B", "title": 'Follow the Maintenance Route', "location": "FARTHER REACH — THE KEEPER'S CAUSEWAY", "kind": "reach", "to": "sr-fracture", "label": 'Follow the maintenance route', "music": "follow_the_maintenance_route", "open": [], "close": R(101, "4", CONV6B)},
        {"id": "101C", "title": 'Investigate the Abandoned Maintenance Station', "location": "FARTHER REACH — THE KEEPER'S CAUSEWAY", "kind": "trace", "to": "sr-echo", "label": 'Investigate the abandoned maintenance station', "music": "investigate_the_abandoned_ma", "open": [], "close": []},
        {"id": "101D", "title": "Defeat the Causeway's Security Forces", "location": "FARTHER REACH — THE KEEPER'S CAUSEWAY", "kind": "kills", "to": "sr-vault", "amount": 9, "label": "Defeat the Causeway's security forces", "music": "defeat_the_causeway_s_securi", "open": [], "close": []},
        {"id": "101E", "title": 'Secure the Final Coordinate Fragment', "location": "FARTHER REACH — THE KEEPER'S CAUSEWAY", "kind": "trace", "to": "sr-spire", "label": 'Secure the final coordinate fragment', "music": "secure_the_final_coordinate", "open": [], "close": []},
        {"id": "101F", "title": 'The Route Custodian', "location": "FARTHER REACH — THE KEEPER'S CAUSEWAY", "kind": "boss", "boss": "101-the-route-custodian", "boss_name": 'The Route Custodian', "label": 'Defeat The Route Custodian', "music": "the_route_custodian", "open": [], "close": R(101, "11", CONV6B)},
        {"id": "101G", "title": 'Major Discovery', "location": "FARTHER REACH — THE KEEPER'S CAUSEWAY", "kind": "cutscene", "music": "major_discovery", "open": R(101, "12", CONV6B) + R(101, "13", CONV6B), "close": []},
    ]},
    # =========================================================================================== MISSION 102
    {"id": "102", "title": "The Keeper's Observatory", "region": "Farther Reach — The Keeper's Observatory", "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "102A", "title": 'The Silent Observer', "location": "FARTHER REACH — THE KEEPER'S OBSERVATORY", "kind": "cutscene", "start": "sr-drift", "music": "the_silent_observer", "open": R(102, "1", CONV6B), "close": []},
        {"id": "102B", "title": 'Restore the Observation Network', "location": "FARTHER REACH — THE KEEPER'S OBSERVATORY", "kind": "hack", "to": "sr-fracture", "amount": 3, "label": 'Restore the observation network', "music": "restore_the_observation_netw", "open": [], "close": []},
        {"id": "102C", "title": 'Investigate the Official Records', "location": "FARTHER REACH — THE KEEPER'S OBSERVATORY", "kind": "trace", "to": "sr-echo", "label": 'Investigate the official records', "music": "investigate_the_official_rec", "open": [], "close": R(102, "5", CONV6B)},
        {"id": "102D", "title": 'Find the Independent Archive', "location": "FARTHER REACH — THE KEEPER'S OBSERVATORY", "kind": "trace", "to": "sr-vault", "label": 'Find the independent archive', "music": "find_the_independent_archive", "open": [], "close": []},
        {"id": "102E", "title": "Recover the Keeper's Private Record", "location": "FARTHER REACH — THE KEEPER'S OBSERVATORY", "kind": "trace", "to": "sr-spire", "label": "Recover the Keeper's private record", "music": "recover_the_keeper_s_private", "open": [], "close": R(102, "7", CONV6B)},
        {"id": "102F", "title": 'The Observatory Watcher', "location": "FARTHER REACH — THE KEEPER'S OBSERVATORY", "kind": "boss", "boss": "102-the-observatory-watcher", "boss_name": 'The Observatory Watcher', "label": 'Defeat The Observatory Watcher', "music": "the_observatory_watcher", "open": [], "close": []},
        {"id": "102G", "title": 'The Keeper Anticipated an Override', "location": "FARTHER REACH — THE KEEPER'S OBSERVATORY", "kind": "cutscene", "music": "the_keeper_anticipated_an_ov", "open": R(102, "12", CONV6B) + R(102, "13", CONV6B), "close": []},
    ]},
    # =========================================================================================== MISSION 103
    {"id": "103", "title": 'The Vault of Succession', "region": 'Farther Reach — Vault of Succession', "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "103A", "title": 'The Empty Appointment', "location": 'FARTHER REACH — VAULT OF SUCCESSION', "kind": "cutscene", "start": "sr-drift", "music": "the_empty_appointment", "open": R(103, "1", CONV6B), "close": []},
        {"id": "103B", "title": 'Establish Control of the Outer Vault', "location": 'FARTHER REACH — VAULT OF SUCCESSION', "kind": "trace", "to": "sr-fracture", "label": 'Establish control of the outer vault', "music": "establish_control_of_the_out", "open": [], "close": []},
        {"id": "103C", "title": 'Restore the Transfer Sequence', "location": 'FARTHER REACH — VAULT OF SUCCESSION', "kind": "hack", "to": "sr-echo", "amount": 3, "label": 'Restore the transfer sequence', "music": "restore_the_transfer_sequenc", "open": [], "close": []},
        {"id": "103D", "title": 'Investigate the Sealed Personnel Chambers', "location": 'FARTHER REACH — VAULT OF SUCCESSION', "kind": "trace", "to": "sr-vault", "label": 'Investigate the sealed personnel chambers', "music": "investigate_the_sealed_perso", "open": [], "close": []},
        {"id": "103E", "title": 'Defend the Succession Mechanism', "location": 'FARTHER REACH — VAULT OF SUCCESSION', "kind": "survive", "to": "sr-spire", "amount": 70, "label": 'Defend the succession mechanism', "music": "defend_the_succession_mechan", "open": [], "radio": R(103, "7", CONV6B), "close": []},
        {"id": "103F", "title": 'The Succession Arbiter', "location": 'FARTHER REACH — VAULT OF SUCCESSION', "kind": "boss", "boss": "103-the-succession-arbiter", "boss_name": 'The Succession Arbiter', "label": 'Defeat The Succession Arbiter', "music": "the_succession_arbiter", "open": [], "close": R(103, "11", CONV6B)},
        {"id": "103G", "title": 'The Keeper Did Not Abandon the Boundary', "location": 'FARTHER REACH — VAULT OF SUCCESSION', "kind": "cutscene", "music": "the_keeper_did_not_abandon_t", "open": R(103, "12", CONV6B) + R(103, "13", CONV6B), "close": []},
    ]},
])

STAGES = {'101A': 'command_post', '101B': 'chamber', '101C': 'chamber', '101D': 'street_battle', '101E': 'chamber', '101F': 'chamber', '101G': 'memory', '102A': 'command_post', '102B': 'chamber', '102C': 'chamber', '102D': 'chamber', '102E': 'chamber', '102F': 'chamber', '102G': 'memory', '103A': 'command_post', '103B': 'chamber', '103C': 'chamber', '103D': 'chamber', '103E': 'street_battle', '103F': 'chamber', '103G': 'memory'}
ACTS = {}
# the bosses on the build's campaign hulls (boss.gd BOSSES; never a unique encounter's), under their script names
BOSSES = {'101-the-route-custodian': 'outer-seal-guardian', '102-the-observatory-watcher': 'relay-guardian', '103-the-succession-arbiter': 'archive-warden'}
