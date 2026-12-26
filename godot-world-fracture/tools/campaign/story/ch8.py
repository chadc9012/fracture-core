"""Chapter 8 — The Voices Beyond, Missions 89–100: the owner's full scripts (Dec 6, docs/story/fracture-descent/
conv-5-missions-65-onward.txt for 89–91, conv-6-missions-92-onward.txt for 92 on), every spoken line verbatim and in the script's order, read by place through R(…, CONV5);
drafted by tools/campaign/script_chapters.py. Captain Cole's live lines (Missions 95, 97, 98) go to Commander Kade
(common.cole_lives_on_as: Cole dies in Mission 06 and stays dead). Every boss is a campaign boss (never a one-claim unique encounter)."""
from common import *

CHAPTER = (8, "The Voices Beyond")

MISSIONS = cole_lives_on_as([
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
    # =========================================================================================== MISSION 92
    {"id": "92", "title": 'The Unfinished Assembly', "region": 'Outer Expanse — The Unfinished Assembly', "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "92A", "title": 'Six Empty Places', "location": 'OUTER EXPANSE — THE UNFINISHED ASSEMBLY', "kind": "cutscene", "start": "sr-drift", "music": "six_empty_places", "open": R(92, "1", CONV6), "close": []},
        {"id": "92B", "title": 'Activate the Six Stations', "location": 'OUTER EXPANSE — THE UNFINISHED ASSEMBLY', "kind": "hack", "to": "sr-fracture", "amount": 3, "label": 'Activate the Six Stations', "music": "activate_the_six_stations", "open": [], "close": []},
        {"id": "92C", "title": 'Recover the Missing Records', "location": 'OUTER EXPANSE — THE UNFINISHED ASSEMBLY', "kind": "trace", "to": "sr-echo", "label": 'Recover the Missing Records', "music": "recover_the_missing_records", "open": [], "close": []},
        {"id": "92D", "title": 'Defend the Assembly', "location": 'OUTER EXPANSE — THE UNFINISHED ASSEMBLY', "kind": "survive", "to": "sr-vault", "amount": 70, "label": 'Defend the Assembly', "music": "defend_the_assembly", "open": [], "close": []},
        {"id": "92E", "title": 'The Third Voice', "location": 'OUTER EXPANSE — THE UNFINISHED ASSEMBLY', "kind": "cutscene", "music": "the_third_voice", "open": R(92, "7", CONV6), "close": []},
        {"id": "92F", "title": 'The Assembly Arbiter', "location": 'OUTER EXPANSE — THE UNFINISHED ASSEMBLY', "kind": "boss", "boss": "92-the-assembly-arbiter", "boss_name": 'The Assembly Arbiter', "label": 'Defeat The Assembly Arbiter', "music": "the_assembly_arbiter", "open": [], "close": []},
        {"id": "92G", "title": 'The Missing Position', "location": 'OUTER EXPANSE — THE UNFINISHED ASSEMBLY', "kind": "cutscene", "music": "the_missing_position", "open": R(92, "12", CONV6) + R(92, "13", CONV6), "close": []},
    ]},
    # =========================================================================================== MISSION 93
    {"id": "93", "title": 'The Authority Between Decisions', "region": 'Outer Expanse — Interim Authority Complex', "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "93A", "title": 'The Authority Remains', "location": 'OUTER EXPANSE — INTERIM AUTHORITY COMPLEX', "kind": "cutscene", "start": "sr-drift", "music": "the_authority_remains", "open": R(93, "1", CONV6), "close": []},
        {"id": "93B", "title": 'Breach the Outer Security Network', "location": 'OUTER EXPANSE — INTERIM AUTHORITY COMPLEX', "kind": "reach", "to": "sr-fracture", "label": 'Breach the Outer Security Network', "music": "breach_the_outer_security_ne", "open": [], "close": []},
        {"id": "93C", "title": 'Enter the Authority Archive', "location": 'OUTER EXPANSE — INTERIM AUTHORITY COMPLEX', "kind": "reach", "to": "sr-echo", "label": 'Enter the Authority Archive', "music": "enter_the_authority_archive", "open": [], "close": []},
        {"id": "93D", "title": 'Trace the Amendment', "location": 'OUTER EXPANSE — INTERIM AUTHORITY COMPLEX', "kind": "trace", "to": "sr-vault", "label": 'Trace the Amendment', "music": "trace_the_amendment", "open": [], "close": R(93, "6", CONV6)},
        {"id": "93E", "title": 'The First Voice Defends Its Decision', "location": 'OUTER EXPANSE — INTERIM AUTHORITY COMPLEX', "kind": "cutscene", "music": "the_first_voice_defends_its", "open": R(93, "7", CONV6), "close": []},
        {"id": "93F", "title": 'The Authority Enforcer', "location": 'OUTER EXPANSE — INTERIM AUTHORITY COMPLEX', "kind": "boss", "boss": "93-the-authority-enforcer", "boss_name": 'The Authority Enforcer', "label": 'Defeat The Authority Enforcer', "music": "the_authority_enforcer", "open": [], "close": []},
        {"id": "93G", "title": 'The Hidden Authorization', "location": 'OUTER EXPANSE — INTERIM AUTHORITY COMPLEX', "kind": "cutscene", "music": "the_hidden_authorization", "open": R(93, "14", CONV6) + R(93, "15", CONV6), "close": []},
    ]},
    # =========================================================================================== MISSION 94
    {"id": "94", "title": 'The Moment the System Answered', "region": 'Outer Expanse — The Response Observatory', "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "94A", "title": 'The Observatory', "location": 'OUTER EXPANSE — THE RESPONSE OBSERVATORY', "kind": "cutscene", "start": "sr-drift", "music": "the_observatory", "open": R(94, "1", CONV6), "close": []},
        {"id": "94B", "title": 'Activate Three Observation Rings', "location": 'OUTER EXPANSE — THE RESPONSE OBSERVATORY', "kind": "hack", "to": "sr-fracture", "amount": 3, "label": 'Activate Three Observation Rings', "music": "activate_three_observation_r", "open": [], "close": []},
        {"id": "94C", "title": 'Defend the Observatory', "location": 'OUTER EXPANSE — THE RESPONSE OBSERVATORY', "kind": "survive", "to": "sr-echo", "amount": 70, "label": 'Defend the Observatory', "music": "defend_the_observatory", "open": [], "close": []},
        {"id": "94D", "title": 'The Record', "location": 'OUTER EXPANSE — THE RESPONSE OBSERVATORY', "kind": "cutscene", "music": "the_record", "open": R(94, "6", CONV6), "close": []},
        {"id": "94E", "title": 'The Observatory Colossus', "location": 'OUTER EXPANSE — THE RESPONSE OBSERVATORY', "kind": "boss", "boss": "94-the-observatory-colossus", "boss_name": 'The Observatory Colossus', "label": 'Defeat The Observatory Colossus', "music": "the_observatory_colossus", "open": [], "close": []},
        {"id": "94F", "title": 'The Moment the System Answered', "location": 'OUTER EXPANSE — THE RESPONSE OBSERVATORY', "kind": "cutscene", "music": "the_moment_the_system_answer", "open": R(94, "13", CONV6) + R(94, "14", CONV6) + R(94, "15", CONV6), "close": []},
    ]},
    # =========================================================================================== MISSION 95
    {"id": "95", "title": 'The Farther Reach', "region": 'Outer Expanse — The Farther Reach', "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "95A", "title": 'A Passage Beyond the Map', "location": 'OUTER EXPANSE — THE FARTHER REACH', "kind": "cutscene", "start": "sr-drift", "music": "a_passage_beyond_the_map", "open": R(95, "1", CONV6), "close": []},
        {"id": "95B", "title": 'Gameplay Sequence', "location": 'OUTER EXPANSE — THE FARTHER REACH', "kind": "trace", "to": "sr-fracture", "label": 'Cross the open ground to the first marker', "music": "gameplay_sequence", "open": [], "close": []},
        {"id": "95C", "title": 'Cross the Threshold', "location": 'OUTER EXPANSE — THE FARTHER REACH', "kind": "survive", "to": "sr-echo", "amount": 70, "label": 'Cross the threshold', "music": "cross_the_threshold", "open": [], "radio": R(95, "4", CONV6), "close": []},
        {"id": "95D", "title": 'Secure the Landing Structure', "location": 'OUTER EXPANSE — THE FARTHER REACH', "kind": "trace", "to": "sr-vault", "label": 'Secure the landing structure', "music": "secure_the_landing_structure", "open": [], "close": R(95, "5", CONV6)},
        {"id": "95E", "title": 'Restore the Navigation Platform', "location": 'OUTER EXPANSE — THE FARTHER REACH', "kind": "hack", "to": "sr-spire", "amount": 3, "label": 'Restore the navigation platform', "music": "restore_the_navigation_platf", "open": [], "close": []},
        {"id": "95F", "title": 'Discover the Silent Settlement', "location": 'OUTER EXPANSE — THE FARTHER REACH', "kind": "trace", "to": "sr-deep", "label": 'Discover the silent settlement', "music": "discover_the_silent_settleme", "open": [], "close": R(95, "7", CONV6)},
        {"id": "95G", "title": 'The Reach Sentinel Prime', "location": 'OUTER EXPANSE — THE FARTHER REACH', "kind": "boss", "boss": "95-the-reach-sentinel-prime", "boss_name": 'The Reach Sentinel Prime', "label": 'Defeat The Reach Sentinel Prime', "music": "the_reach_sentinel_prime", "open": [], "close": R(95, "11", CONV6)},
        {"id": "95H", "title": 'The People Who Refused', "location": 'OUTER EXPANSE — THE FARTHER REACH', "kind": "cutscene", "music": "the_people_who_refused", "open": R(95, "12", CONV6), "close": []},
    ]},
    # =========================================================================================== MISSION 96
    {"id": "96", "title": 'The Silent Meridian', "region": 'The Farther Reach — Silent Meridian', "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "96A", "title": 'The Meridian Wakes', "location": 'THE FARTHER REACH — SILENT MERIDIAN', "kind": "cutscene", "start": "sr-drift", "music": "the_meridian_wakes", "open": R(96, "1", CONV6), "close": []},
        {"id": "96B", "title": 'Gameplay Sequence', "location": 'THE FARTHER REACH — SILENT MERIDIAN', "kind": "trace", "to": "sr-fracture", "label": 'Follow the meridian line to the sealed gate', "music": "gameplay_sequence", "open": [], "close": []},
        {"id": "96C", "title": 'Enter the Meridian', "location": 'THE FARTHER REACH — SILENT MERIDIAN', "kind": "reach", "to": "sr-echo", "label": 'Enter the Meridian', "music": "enter_the_meridian", "open": [], "close": R(96, "4", CONV6)},
        {"id": "96D", "title": 'Find the Isolation Records', "location": 'THE FARTHER REACH — SILENT MERIDIAN', "kind": "trace", "to": "sr-vault", "label": 'Find the isolation records', "music": "find_the_isolation_records", "open": [], "close": R(96, "5", CONV6)},
        {"id": "96E", "title": 'Restore the Central Archive', "location": 'THE FARTHER REACH — SILENT MERIDIAN', "kind": "hack", "to": "sr-spire", "amount": 3, "label": 'Restore the central archive', "music": "restore_the_central_archive", "open": [], "close": []},
        {"id": "96F", "title": 'Defend the Archive', "location": 'THE FARTHER REACH — SILENT MERIDIAN', "kind": "survive", "to": "sr-deep", "amount": 70, "label": 'Defend the archive', "music": "defend_the_archive", "open": [], "radio": R(96, "7", CONV6), "close": []},
        {"id": "96G", "title": 'The Meridian Custodian', "location": 'THE FARTHER REACH — SILENT MERIDIAN', "kind": "boss", "boss": "96-the-meridian-custodian", "boss_name": 'The Meridian Custodian', "label": 'Defeat The Meridian Custodian', "music": "the_meridian_custodian", "open": [], "close": R(96, "11", CONV6)},
        {"id": "96H", "title": 'The Missing Vote', "location": 'THE FARTHER REACH — SILENT MERIDIAN', "kind": "cutscene", "music": "the_missing_vote", "open": R(96, "12", CONV6) + R(96, "13", CONV6), "close": []},
    ]},
    # =========================================================================================== MISSION 97
    {"id": "97", "title": 'The Unanswered Shore', "region": 'The Farther Reach — The Unanswered Shore', "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "97A", "title": 'The Shore Beyond Silence', "location": 'THE FARTHER REACH — THE UNANSWERED SHORE', "kind": "cutscene", "start": "sr-drift", "music": "the_shore_beyond_silence", "open": R(97, "1", CONV6), "close": []},
        {"id": "97B", "title": 'Gameplay Sequence', "location": 'THE FARTHER REACH — THE UNANSWERED SHORE', "kind": "trace", "to": "sr-fracture", "label": 'Work along the shore to the first signal', "music": "gameplay_sequence", "open": [], "close": []},
        {"id": "97C", "title": 'Establish a Forward Position', "location": 'THE FARTHER REACH — THE UNANSWERED SHORE', "kind": "trace", "to": "sr-echo", "label": 'Establish a forward position', "music": "establish_a_forward_position", "open": [], "close": R(97, "4", CONV6)},
        {"id": "97D", "title": 'Locate the First Transmission Tower', "location": 'THE FARTHER REACH — THE UNANSWERED SHORE', "kind": "trace", "to": "sr-vault", "label": 'Locate the first transmission tower', "music": "locate_the_first_transmissio", "open": [], "close": R(97, "5", CONV6)},
        {"id": "97E", "title": 'Recover the Expedition Logs', "location": 'THE FARTHER REACH — THE UNANSWERED SHORE', "kind": "trace", "to": "sr-spire", "label": 'Recover the expedition logs', "music": "recover_the_expedition_logs", "open": [], "close": []},
        {"id": "97F", "title": 'Enter the Buried Structure', "location": 'THE FARTHER REACH — THE UNANSWERED SHORE', "kind": "reach", "to": "sr-deep", "label": 'Enter the buried structure', "music": "enter_the_buried_structure", "open": [], "close": R(97, "7", CONV6)},
        {"id": "97G", "title": 'The Shoreline Executor', "location": 'THE FARTHER REACH — THE UNANSWERED SHORE', "kind": "boss", "boss": "97-the-shoreline-executor", "boss_name": 'The Shoreline Executor', "label": 'Defeat The Shoreline Executor', "music": "the_shoreline_executor", "open": [], "close": R(97, "11", CONV6)},
        {"id": "97H", "title": 'The Transmission that Was Rejected', "location": 'THE FARTHER REACH — THE UNANSWERED SHORE', "kind": "cutscene", "music": "the_transmission_that_was_re", "open": R(97, "12", CONV6) + R(97, "13", CONV6), "close": []},
    ]},
    # =========================================================================================== MISSION 98
    {"id": "98", "title": 'The Archive of First Contact', "region": 'The Farther Reach — Archive of First Contact', "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "98A", "title": 'The Library Beyond Time', "location": 'THE FARTHER REACH — ARCHIVE OF FIRST CONTACT', "kind": "cutscene", "start": "sr-drift", "music": "the_library_beyond_time", "open": R(98, "1", CONV6), "close": []},
        {"id": "98B", "title": 'Gameplay Sequence', "location": 'THE FARTHER REACH — ARCHIVE OF FIRST CONTACT', "kind": "trace", "to": "sr-fracture", "label": "Trace the archive's outer corridor", "music": "gameplay_sequence", "open": [], "close": []},
        {"id": "98C", "title": 'Enter the Central Archive', "location": 'THE FARTHER REACH — ARCHIVE OF FIRST CONTACT', "kind": "reach", "to": "sr-echo", "label": 'Enter the central archive', "music": "enter_the_central_archive", "open": [], "close": []},
        {"id": "98D", "title": 'Reconstruct the First-contact Sequence', "location": 'THE FARTHER REACH — ARCHIVE OF FIRST CONTACT', "kind": "hack", "to": "sr-vault", "amount": 3, "label": 'Reconstruct the first-contact sequence', "music": "reconstruct_the_first_contac", "open": [], "close": R(98, "5", CONV6)},
        {"id": "98E", "title": 'Open the Restricted Record Chamber', "location": 'THE FARTHER REACH — ARCHIVE OF FIRST CONTACT', "kind": "hack", "to": "sr-spire", "amount": 3, "label": 'Open the restricted record chamber', "music": "open_the_restricted_record_c", "open": [], "close": []},
        {"id": "98F", "title": 'Protect the Original Record', "location": 'THE FARTHER REACH — ARCHIVE OF FIRST CONTACT', "kind": "survive", "to": "sr-deep", "amount": 70, "label": 'Protect the original record', "music": "protect_the_original_record", "open": [], "radio": R(98, "7", CONV6), "close": []},
        {"id": "98G", "title": 'The First Contact Warden', "location": 'THE FARTHER REACH — ARCHIVE OF FIRST CONTACT', "kind": "boss", "boss": "98-the-first-contact-warden", "boss_name": 'The First Contact Warden', "label": 'Defeat The First Contact Warden', "music": "the_first_contact_warden", "open": [], "close": R(98, "11", CONV6)},
        {"id": "98H", "title": 'The First Response', "location": 'THE FARTHER REACH — ARCHIVE OF FIRST CONTACT', "kind": "cutscene", "music": "the_first_response", "open": R(98, "12", CONV6) + R(98, "13", CONV6), "close": []},
    ]},
    # =========================================================================================== MISSION 99
    {"id": "99", "title": 'The Witness Gallery', "region": 'The Farther Reach — Witness Gallery', "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "99A", "title": 'The People Who Saw It', "location": 'THE FARTHER REACH — WITNESS GALLERY', "kind": "cutscene", "start": "sr-drift", "music": "the_people_who_saw_it", "open": R(99, "1", CONV6), "close": []},
        {"id": "99B", "title": 'Gameplay Sequence', "location": 'THE FARTHER REACH — WITNESS GALLERY', "kind": "trace", "to": "sr-fracture", "label": 'Cross the gallery floor to the witness chambers', "music": "gameplay_sequence", "open": [], "close": []},
        {"id": "99C", "title": 'Activate the Witness Chambers', "location": 'THE FARTHER REACH — WITNESS GALLERY', "kind": "hack", "to": "sr-echo", "amount": 3, "label": 'Activate the witness chambers', "music": "activate_the_witness_chamber", "open": [], "close": []},
        {"id": "99D", "title": 'Follow the Altered Records', "location": 'THE FARTHER REACH — WITNESS GALLERY', "kind": "reach", "to": "sr-vault", "label": 'Follow the altered records', "music": "follow_the_altered_records", "open": [], "close": R(99, "5", CONV6)},
        {"id": "99E", "title": 'Reach the Central Gallery', "location": 'THE FARTHER REACH — WITNESS GALLERY', "kind": "reach", "to": "sr-spire", "label": 'Reach the central gallery', "music": "reach_the_central_gallery", "open": [], "close": []},
        {"id": "99F", "title": 'Reconstruct the Disagreement', "location": 'THE FARTHER REACH — WITNESS GALLERY', "kind": "hack", "to": "sr-deep", "amount": 3, "label": 'Reconstruct the disagreement', "music": "reconstruct_the_disagreement", "open": [], "close": R(99, "7", CONV6)},
        {"id": "99G", "title": 'The Memory Tribunal', "location": 'THE FARTHER REACH — WITNESS GALLERY', "kind": "boss", "boss": "99-the-memory-tribunal", "boss_name": 'The Memory Tribunal', "label": 'Defeat The Memory Tribunal', "music": "the_memory_tribunal", "open": [], "close": R(99, "11", CONV6)},
        {"id": "99H", "title": 'The Disagreement Was Never Resolved', "location": 'THE FARTHER REACH — WITNESS GALLERY', "kind": "cutscene", "music": "the_disagreement_was_never_r", "open": R(99, "12", CONV6) + R(99, "13", CONV6), "close": []},
    ]},
    # =========================================================================================== MISSION 100
    {"id": "100", "title": 'The Chamber of the Unnamed', "region": 'The Farther Reach — Chamber of the Unnamed', "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "100A", "title": 'A Name Removed', "location": 'THE FARTHER REACH — CHAMBER OF THE UNNAMED', "kind": "cutscene", "start": "sr-drift", "music": "a_name_removed", "open": R(100, "1", CONV6), "close": []},
        {"id": "100B", "title": 'Gameplay Sequence', "location": 'THE FARTHER REACH — CHAMBER OF THE UNNAMED', "kind": "trace", "to": "sr-fracture", "label": 'Follow the unnamed trail into the chamber', "music": "gameplay_sequence", "open": [], "close": []},
        {"id": "100C", "title": 'Restore the Authorization Sequence', "location": 'THE FARTHER REACH — CHAMBER OF THE UNNAMED', "kind": "hack", "to": "sr-echo", "amount": 3, "label": 'Restore the authorization sequence', "music": "restore_the_authorization_se", "open": [], "close": R(100, "4", CONV6)},
        {"id": "100D", "title": 'Access the Lower Chamber', "location": 'THE FARTHER REACH — CHAMBER OF THE UNNAMED', "kind": "trace", "to": "sr-vault", "label": 'Access the lower chamber', "music": "access_the_lower_chamber", "open": [], "close": []},
        {"id": "100E", "title": 'Recover the Issuing Record', "location": 'THE FARTHER REACH — CHAMBER OF THE UNNAMED', "kind": "trace", "to": "sr-spire", "label": 'Recover the issuing record', "music": "recover_the_issuing_record", "open": [], "close": R(100, "6", CONV6)},
        {"id": "100F", "title": 'Defend the Reconstruction', "location": 'THE FARTHER REACH — CHAMBER OF THE UNNAMED', "kind": "survive", "to": "sr-deep", "amount": 70, "label": 'Defend the reconstruction', "music": "defend_the_reconstruction", "open": [], "close": []},
        {"id": "100G", "title": 'The Unnamed Executor', "location": 'THE FARTHER REACH — CHAMBER OF THE UNNAMED', "kind": "boss", "boss": "100-the-unnamed-executor", "boss_name": 'The Unnamed Executor', "label": 'Defeat The Unnamed Executor', "music": "the_unnamed_executor", "open": [], "close": R(100, "11", CONV6)},
        {"id": "100H", "title": 'The Order Without a Signature', "location": 'THE FARTHER REACH — CHAMBER OF THE UNNAMED', "kind": "cutscene", "music": "the_order_without_a_signatur", "open": R(100, "12", CONV6) + R(100, "13", CONV6), "close": []},
    ]},
])

STAGES = {'98A': 'command_post', '98B': 'chamber', '98C': 'chamber', '98D': 'chamber', '98E': 'chamber', '98F': 'street_battle', '98G': 'chamber', '98H': 'memory', '99A': 'command_post', '99B': 'chamber', '99C': 'chamber', '99D': 'chamber', '99E': 'chamber', '99F': 'chamber', '99G': 'chamber', '99H': 'memory', '100A': 'command_post', '100B': 'chamber', '100C': 'chamber', '100D': 'chamber', '100E': 'chamber', '100F': 'street_battle', '100G': 'chamber', '100H': 'memory', '92A': 'command_post', '92B': 'chamber', '92C': 'chamber', '92D': 'street_battle', '92E': 'memory', '92F': 'chamber', '92G': 'memory', '93A': 'command_post', '93B': 'chamber', '93C': 'chamber', '93D': 'chamber', '93E': 'memory', '93F': 'chamber', '93G': 'memory', '94A': 'command_post', '94B': 'chamber', '94C': 'street_battle', '94D': 'memory', '94E': 'chamber', '94F': 'memory', '95A': 'command_post', '95B': 'chamber', '95C': 'street_battle', '95D': 'chamber', '95E': 'chamber', '95F': 'chamber', '95G': 'chamber', '95H': 'memory', '96A': 'command_post', '96B': 'chamber', '96C': 'chamber', '96D': 'chamber', '96E': 'chamber', '96F': 'street_battle', '96G': 'chamber', '96H': 'memory', '97A': 'command_post', '97B': 'chamber', '97C': 'chamber', '97D': 'chamber', '97E': 'chamber', '97F': 'chamber', '97G': 'chamber', '97H': 'memory', '89A': 'command_post', '89B': 'chamber', '89C': 'chamber', '89D': 'chamber', '89E': 'memory', '89F': 'chamber', '89G': 'memory', '90A': 'command_post', '90B': 'chamber', '90C': 'chamber', '90D': 'street_battle', '90E': 'memory', '90F': 'chamber', '90G': 'memory', '91A': 'command_post', '91B': 'chamber', '91C': 'chamber', '91D': 'chamber', '91E': 'memory', '91F': 'chamber', '91G': 'memory'}
ACTS = {}
# the bosses on the build's campaign hulls (boss.gd BOSSES; never a unique encounter's), under their script names
BOSSES = {'89-the-resonance-devourer': 'outer-seal-guardian', '90-the-echo-custodian': 'relay-guardian', '91-the-erasure-engine': 'archive-warden', '92-the-assembly-arbiter': 'outer-seal-guardian', '93-the-authority-enforcer': 'relay-guardian', '94-the-observatory-colossus': 'archive-warden', '95-the-reach-sentinel-prime': 'fracture-guardian', '96-the-meridian-custodian': 'ascendant-construct', '97-the-shoreline-executor': 'colossus', '98-the-first-contact-warden': 'outer-seal-guardian', '99-the-memory-tribunal': 'relay-guardian', '100-the-unnamed-executor': 'archive-warden'}
