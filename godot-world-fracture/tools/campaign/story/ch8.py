"""Chapter 8 — The Voices Beyond, Missions 89–91: the owner's full scripts (Dec 6, docs/story/fracture-descent/
conv-5-missions-65-onward.txt), every spoken line verbatim and in the script's order, read by place through R(…, CONV5);
drafted by tools/campaign/script_chapters.py. Every boss is a campaign boss (never a one-claim unique encounter)."""
from common import *

CHAPTER = (8, "The Voices Beyond")

MISSIONS = [
    # =========================================================================================== MISSION 89
    {"id": "89", "title": 'The Signal That Answered Back', "region": 'Outer Expanse — The Resonance Fields', "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "89A", "title": 'The Signal Travels', "location": 'OUTER EXPANSE — THE RESONANCE FIELDS', "kind": "cutscene", "start": "sr-drift", "music": "the_signal_travels", "open": R(89, "1", CONV5), "close": []},
        {"id": "89B", "title": 'Locate the First Resonance Tower', "location": 'OUTER EXPANSE — THE RESONANCE FIELDS', "kind": "trace", "to": "sr-fracture", "label": 'Locate the First Resonance Tower', "music": "locate_the_first_resonance_t", "open": [], "close": []},
        {"id": "89C", "title": 'Restore the Signal Array', "location": 'OUTER EXPANSE — THE RESONANCE FIELDS', "kind": "hack", "to": "sr-echo", "amount": 3, "label": 'Restore the Signal Array', "music": "restore_the_signal_array", "open": [], "close": R(89, "5", CONV5)},
        {"id": "89D", "title": 'Trace the Second Transmission', "location": 'OUTER EXPANSE — THE RESONANCE FIELDS', "kind": "trace", "to": "sr-vault", "label": 'Trace the Second Transmission', "music": "trace_the_second_transmissio", "open": [], "close": R(89, "6", CONV5)},
        {"id": "89E", "title": 'Two Different Warnings', "location": 'OUTER EXPANSE — THE RESONANCE FIELDS', "kind": "cutscene", "music": "two_different_warnings", "open": R(89, "7", CONV5), "close": []},
        {"id": "89F", "title": 'The Resonance Devourer', "location": 'OUTER EXPANSE — THE RESONANCE FIELDS', "kind": "boss", "boss": "89-the-resonance-devourer", "boss_name": 'The Resonance Devourer', "label": 'Defeat The Resonance Devourer', "music": "the_resonance_devourer", "open": [], "close": []},
        {"id": "89G", "title": "The Signal's True Message", "location": 'OUTER EXPANSE — THE RESONANCE FIELDS', "kind": "cutscene", "music": "the_signal_s_true_message", "open": R(89, "12", CONV5) + R(89, "13", CONV5), "close": []},
    ]},
    # =========================================================================================== MISSION 90
    {"id": "90", "title": 'The Voice That Remembered', "region": 'Outer Expanse — The Archive of Echoes', "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "90A", "title": 'A Memory That Continues', "location": 'OUTER EXPANSE — THE ARCHIVE OF ECHOES', "kind": "cutscene", "start": "sr-drift", "music": "a_memory_that_continues", "open": R(90, "1", CONV5), "close": []},
        {"id": "90B", "title": 'Enter the First Memory Hall', "location": 'OUTER EXPANSE — THE ARCHIVE OF ECHOES', "kind": "reach", "to": "sr-fracture", "label": 'Enter the First Memory Hall', "music": "enter_the_first_memory_hall", "open": [], "close": []},
        {"id": "90C", "title": 'Reconstruct the Sequence', "location": 'OUTER EXPANSE — THE ARCHIVE OF ECHOES', "kind": "hack", "to": "sr-echo", "amount": 3, "label": 'Reconstruct the Sequence', "music": "reconstruct_the_sequence", "open": [], "close": []},
        {"id": "90D", "title": 'Defend the Memory Network', "location": 'OUTER EXPANSE — THE ARCHIVE OF ECHOES', "kind": "survive", "to": "sr-vault", "amount": 70, "label": 'Defend the Memory Network', "music": "defend_the_memory_network", "open": [], "close": []},
        {"id": "90E", "title": 'The Witness', "location": 'OUTER EXPANSE — THE ARCHIVE OF ECHOES', "kind": "cutscene", "music": "the_witness", "open": R(90, "7", CONV5), "close": []},
        {"id": "90F", "title": 'The Echo Custodian', "location": 'OUTER EXPANSE — THE ARCHIVE OF ECHOES', "kind": "boss", "boss": "90-the-echo-custodian", "boss_name": 'The Echo Custodian', "label": 'Defeat The Echo Custodian', "music": "the_echo_custodian", "open": [], "close": []},
        {"id": "90G", "title": 'The Final Memory', "location": 'OUTER EXPANSE — THE ARCHIVE OF ECHOES', "kind": "cutscene", "music": "the_final_memory", "open": R(90, "17", CONV5) + R(90, "18", CONV5), "close": []},
    ]},
    # =========================================================================================== MISSION 91
    {"id": "91", "title": 'The Chamber They Erased', "region": 'Outer Expanse — The First Response Chamber', "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "91A", "title": 'A Place Without a Name', "location": 'OUTER EXPANSE — THE FIRST RESPONSE CHAMBER', "kind": "cutscene", "start": "sr-drift", "music": "a_place_without_a_name", "open": R(91, "1", CONV5), "close": []},
        {"id": "91B", "title": 'Search the Outer Chamber', "location": 'OUTER EXPANSE — THE FIRST RESPONSE CHAMBER', "kind": "trace", "to": "sr-fracture", "label": 'Search the Outer Chamber', "music": "search_the_outer_chamber", "open": [], "close": []},
        {"id": "91C", "title": 'Restore the Recording Network', "location": 'OUTER EXPANSE — THE FIRST RESPONSE CHAMBER', "kind": "hack", "to": "sr-echo", "amount": 3, "label": 'Restore the Recording Network', "music": "restore_the_recording_networ", "open": [], "close": []},
        {"id": "91D", "title": 'Reconstruct the First Response', "location": 'OUTER EXPANSE — THE FIRST RESPONSE CHAMBER', "kind": "hack", "to": "sr-vault", "amount": 3, "label": 'Reconstruct the First Response', "music": "reconstruct_the_first_respon", "open": [], "close": []},
        {"id": "91E", "title": 'The First Voice Returns', "location": 'OUTER EXPANSE — THE FIRST RESPONSE CHAMBER', "kind": "cutscene", "music": "the_first_voice_returns", "open": R(91, "7", CONV5), "close": []},
        {"id": "91F", "title": 'The Erasure Engine', "location": 'OUTER EXPANSE — THE FIRST RESPONSE CHAMBER', "kind": "boss", "boss": "91-the-erasure-engine", "boss_name": 'The Erasure Engine', "label": 'Defeat The Erasure Engine', "music": "the_erasure_engine", "open": [], "close": R(91, "12", CONV5)},
        {"id": "91G", "title": 'The Original Response', "location": 'OUTER EXPANSE — THE FIRST RESPONSE CHAMBER', "kind": "cutscene", "music": "the_original_response", "open": R(91, "14", CONV5) + R(91, "15", CONV5), "close": []},
    ]},
]

STAGES = {'89A': 'command_post', '89B': 'chamber', '89C': 'chamber', '89D': 'chamber', '89E': 'memory', '89F': 'chamber', '89G': 'memory', '90A': 'command_post', '90B': 'chamber', '90C': 'chamber', '90D': 'street_battle', '90E': 'memory', '90F': 'chamber', '90G': 'memory', '91A': 'command_post', '91B': 'chamber', '91C': 'chamber', '91D': 'chamber', '91E': 'memory', '91F': 'chamber', '91G': 'memory'}
ACTS = {}
# the bosses on the build's campaign hulls (boss.gd BOSSES; never a unique encounter's), under their script names
BOSSES = {'89-the-resonance-devourer': 'outer-seal-guardian', '90-the-echo-custodian': 'relay-guardian', '91-the-erasure-engine': 'archive-warden'}
