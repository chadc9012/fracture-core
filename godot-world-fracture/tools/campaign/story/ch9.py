"""Chapter 9 — The First Keeper, Missions 101–112: the owner's full scripts (Dec 25, docs/story/fracture-descent/
conv-6b-missions-101-103.txt, assembled verbatim from conversation (6), and conv-6-missions-92-onward.txt for 104–112), every spoken line verbatim and in the script's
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
    # =========================================================================================== MISSION 104
    {"id": "104", "title": 'The Continuance Engine', "region": 'Farther Reach — Continuance Engine', "world": "goldenreach",
     "beat": "From the owner's script", "chapters": [
        {"id": "104A", "title": 'The Continuance Engine', "location": 'FARTHER REACH — CONTINUANCE ENGINE', "kind": "cutscene", "start": "gf-village", "music": "the_continuance_engine", "open": R(104, "1", CONV6), "close": []},
        {"id": "104B", "title": 'Enter the Engine', "location": 'FARTHER REACH — CONTINUANCE ENGINE', "kind": "reach", "to": "gf-mill", "label": 'Enter the engine', "music": "enter_the_engine", "open": [], "close": []},
        {"id": "104C", "title": 'Recover the Maintenance Protocol', "location": 'FARTHER REACH — CONTINUANCE ENGINE', "kind": "trace", "to": "gf-ridge", "label": 'Recover the maintenance protocol', "music": "recover_the_maintenance_prot", "open": [], "close": R(104, "5", CONV6)},
        {"id": "104D", "title": 'Investigate the Unauthorized Command', "location": 'FARTHER REACH — CONTINUANCE ENGINE', "kind": "trace", "to": "gf-ranch", "label": 'Investigate the unauthorized command', "music": "investigate_the_unauthorized", "open": [], "close": []},
        {"id": "104E", "title": 'Stabilize the Engine', "location": 'FARTHER REACH — CONTINUANCE ENGINE', "kind": "trace", "to": "gf-orchards", "label": 'Stabilize the engine', "music": "stabilize_the_engine", "open": [], "close": []},
        {"id": "104F", "title": 'The Continuance Guardian', "location": 'FARTHER REACH — CONTINUANCE ENGINE', "kind": "boss", "boss": "104-the-continuance-guardian", "boss_name": 'The Continuance Guardian', "label": 'Defeat The Continuance Guardian', "music": "the_continuance_guardian", "open": [], "close": R(104, "11", CONV6)},
        {"id": "104G", "title": 'The Continuance Engine: Aftermath', "location": 'FARTHER REACH — CONTINUANCE ENGINE', "kind": "cutscene", "music": "the_continuance_engine_after", "open": R(104, "13", CONV6), "close": []},
    ]},
    # =========================================================================================== MISSION 105
    {"id": "105", "title": 'The Receiver', "region": 'Farther Reach — The Receiver', "world": "goldenreach",
     "beat": "From the owner's script", "chapters": [
        {"id": "105A", "title": 'The Receiver', "location": 'FARTHER REACH — THE RECEIVER', "kind": "cutscene", "start": "gf-halt", "music": "the_receiver", "open": R(105, "1", CONV6), "close": []},
        {"id": "105B", "title": 'Restore the Signal Index', "location": 'FARTHER REACH — THE RECEIVER', "kind": "hack", "to": "gf-ridge", "amount": 3, "label": 'Restore the signal index', "music": "restore_the_signal_index", "open": [], "close": []},
        {"id": "105C", "title": 'Compare the Reports', "location": 'FARTHER REACH — THE RECEIVER', "kind": "trace", "to": "gf-ranch", "label": 'Compare the reports', "music": "compare_the_reports", "open": [], "close": R(105, "5", CONV6)},
        {"id": "105D", "title": 'Enter the Monitoring Chamber', "location": 'FARTHER REACH — THE RECEIVER', "kind": "reach", "to": "gf-orchards", "label": 'Enter the monitoring chamber', "music": "enter_the_monitoring_chamber", "open": [], "close": []},
        {"id": "105E", "title": 'Prevent Record Destruction', "location": 'FARTHER REACH — THE RECEIVER', "kind": "trace", "to": "gf-lake", "label": 'Prevent record destruction', "music": "prevent_record_destruction", "open": [], "close": []},
        {"id": "105F", "title": 'The Receiver Warden', "location": 'FARTHER REACH — THE RECEIVER', "kind": "boss", "boss": "105-the-receiver-warden", "boss_name": 'The Receiver Warden', "label": 'Defeat The Receiver Warden', "music": "the_receiver_warden", "open": [], "close": R(105, "11", CONV6)},
        {"id": "105G", "title": 'The Receiver: Aftermath', "location": 'FARTHER REACH — THE RECEIVER', "kind": "cutscene", "music": "the_receiver_aftermath", "open": R(105, "13", CONV6), "close": []},
    ]},
    # =========================================================================================== MISSION 106
    {"id": "106", "title": 'The Closed Council', "region": 'Farther Reach — The Closed Council', "world": "goldenreach",
     "beat": "From the owner's script", "chapters": [
        {"id": "106A", "title": 'The Closed Council', "location": 'FARTHER REACH — THE CLOSED COUNCIL', "kind": "cutscene", "start": "gf-village", "music": "the_closed_council", "open": R(106, "1", CONV6), "close": []},
        {"id": "106B", "title": 'Enter the Restricted Council Archive', "location": 'FARTHER REACH — THE CLOSED COUNCIL', "kind": "reach", "to": "gf-ranch", "label": 'Enter the restricted council archive', "music": "enter_the_restricted_council", "open": [], "close": []},
        {"id": "106C", "title": 'Recover the Council Mandate', "location": 'FARTHER REACH — THE CLOSED COUNCIL', "kind": "trace", "to": "gf-orchards", "label": 'Recover the council mandate', "music": "recover_the_council_mandate", "open": [], "close": R(106, "5", CONV6)},
        {"id": "106D", "title": 'Investigate the Succession Interference', "location": 'FARTHER REACH — THE CLOSED COUNCIL', "kind": "trace", "to": "gf-lake", "label": 'Investigate the succession interference', "music": "investigate_the_succession_i", "open": [], "close": []},
        {"id": "106E", "title": 'Defend the Council Records', "location": 'FARTHER REACH — THE CLOSED COUNCIL', "kind": "survive", "to": "gf-farm", "amount": 70, "label": 'Defend the council records', "music": "defend_the_council_records", "open": [], "close": []},
        {"id": "106F", "title": 'The Council Adjudicator', "location": 'FARTHER REACH — THE CLOSED COUNCIL', "kind": "boss", "boss": "106-the-council-adjudicator", "boss_name": 'The Council Adjudicator', "label": 'Defeat The Council Adjudicator', "music": "the_council_adjudicator", "open": [], "close": R(106, "11", CONV6)},
        {"id": "106G", "title": 'Major Revelation', "location": 'FARTHER REACH — THE CLOSED COUNCIL', "kind": "cutscene", "music": "major_revelation", "open": R(106, "12", CONV6) + R(106, "13", CONV6), "close": []},
    ]},
    # =========================================================================================== MISSION 107
    {"id": "107", "title": 'The Authority Archive', "region": 'Farther Reach — Authority Archive', "world": "goldenreach",
     "beat": "From the owner's script", "chapters": [
        {"id": "107A", "title": 'The Authority Archive', "location": 'FARTHER REACH — AUTHORITY ARCHIVE', "kind": "cutscene", "start": "gf-halt", "music": "the_authority_archive", "open": R(107, "2", CONV6), "close": []},
        {"id": "107B", "title": 'Enter the Authorization Repository', "location": 'FARTHER REACH — AUTHORITY ARCHIVE', "kind": "reach", "to": "gf-orchards", "label": 'Enter the authorization repository', "music": "enter_the_authorization_repo", "open": [], "close": []},
        {"id": "107C", "title": 'Recover the Council Submission', "location": 'FARTHER REACH — AUTHORITY ARCHIVE', "kind": "trace", "to": "gf-lake", "label": 'Recover the council submission', "music": "recover_the_council_submissi", "open": [], "close": []},
        {"id": "107D", "title": 'Trace the Approval Signature', "location": 'FARTHER REACH — AUTHORITY ARCHIVE', "kind": "trace", "to": "gf-farm", "label": 'Trace the approval signature', "music": "trace_the_approval_signature", "open": [], "close": R(107, "6", CONV6)},
        {"id": "107E", "title": 'Prevent the Archive Purge', "location": 'FARTHER REACH — AUTHORITY ARCHIVE', "kind": "trace", "to": "gf-mill", "label": 'Prevent the archive purge', "music": "prevent_the_archive_purge", "open": [], "close": []},
        {"id": "107F", "title": 'Phase 3: The Matching Signature', "location": 'FARTHER REACH — AUTHORITY ARCHIVE', "kind": "cutscene", "music": "phase_3_the_matching_signatu", "open": R(107, "11", CONV6) + R(107, "13", CONV6), "close": []},
    ]},
    # =========================================================================================== MISSION 108
    {"id": "108", "title": 'The Seat of Regency', "region": 'Farther Reach — Seat of Regency', "world": "goldenreach",
     "beat": "From the owner's script", "chapters": [
        {"id": "108A", "title": 'The Seat of Regency', "location": 'FARTHER REACH — SEAT OF REGENCY', "kind": "cutscene", "start": "gf-village", "music": "the_seat_of_regency", "open": R(108, "2", CONV6), "close": []},
        {"id": "108B", "title": 'Breach the Outer Defenses', "location": 'FARTHER REACH — SEAT OF REGENCY', "kind": "survive", "to": "gf-lake", "amount": 70, "label": 'Breach the outer defenses', "music": "breach_the_outer_defenses", "open": [], "close": []},
        {"id": "108C", "title": 'Recover the Original Regency Mandate', "location": 'FARTHER REACH — SEAT OF REGENCY', "kind": "trace", "to": "gf-farm", "label": 'Recover the original regency mandate', "music": "recover_the_original_regency", "open": [], "close": R(108, "6", CONV6)},
        {"id": "108D", "title": 'Investigate the Amended Mandate', "location": 'FARTHER REACH — SEAT OF REGENCY', "kind": "trace", "to": "gf-mill", "label": 'Investigate the amended mandate', "music": "investigate_the_amended_mand", "open": [], "close": []},
        {"id": "108E", "title": 'Reach the Central Command Chamber', "location": 'FARTHER REACH — SEAT OF REGENCY', "kind": "reach", "to": "gf-ridge", "label": 'Reach the central command chamber', "music": "reach_the_central_command_ch", "open": [], "close": []},
        {"id": "108F", "title": 'The Regency Marshal', "location": 'FARTHER REACH — SEAT OF REGENCY', "kind": "boss", "boss": "108-the-regency-marshal", "boss_name": 'The Regency Marshal', "label": 'Defeat The Regency Marshal', "music": "the_regency_marshal", "open": [], "close": R(108, "12", CONV6)},
        {"id": "108G", "title": 'The Regent Refused to Relinquish Authority', "location": 'FARTHER REACH — SEAT OF REGENCY', "kind": "cutscene", "music": "the_regent_refused_to_relinq", "open": R(108, "13", CONV6) + R(108, "14", CONV6), "close": []},
    ]},
    # =========================================================================================== MISSION 109
    {"id": "109", "title": "The Regent's Witness", "region": "Farther Reach — The Regent's Witness", "world": "goldenreach",
     "beat": "From the owner's script", "chapters": [
        {"id": "109A", "title": 'The Last Observer', "location": "FARTHER REACH — THE REGENT'S WITNESS", "kind": "cutscene", "start": "gf-halt", "music": "the_last_observer", "open": R(109, "2", CONV6), "close": []},
        {"id": "109B", "title": "Recover the Regent's Original Identity Record", "location": "FARTHER REACH — THE REGENT'S WITNESS", "kind": "trace", "to": "gf-farm", "label": "Recover the Regent's original identity record", "music": "recover_the_regent_s_origina", "open": [], "close": []},
        {"id": "109C", "title": "Recover the Regent's Private Correspondence", "location": "FARTHER REACH — THE REGENT'S WITNESS", "kind": "trace", "to": "gf-mill", "label": "Recover the Regent's private correspondence", "music": "recover_the_regent_s_private", "open": [], "close": R(109, "6", CONV6)},
        {"id": "109D", "title": 'Defend the Witness Facility', "location": "FARTHER REACH — THE REGENT'S WITNESS", "kind": "survive", "to": "gf-ridge", "amount": 70, "label": 'Defend the witness facility', "music": "defend_the_witness_facility", "open": [], "close": []},
        {"id": "109E", "title": 'The Identity Enforcer', "location": "FARTHER REACH — THE REGENT'S WITNESS", "kind": "boss", "boss": "109-the-identity-enforcer", "boss_name": 'The Identity Enforcer', "label": 'Defeat The Identity Enforcer', "music": "the_identity_enforcer", "open": [], "close": R(109, "11", CONV6)},
        {"id": "109F", "title": 'The Regent Disappeared', "location": "FARTHER REACH — THE REGENT'S WITNESS", "kind": "cutscene", "music": "the_regent_disappeared", "open": R(109, "12", CONV6) + R(109, "13", CONV6), "close": []},
    ]},
    # =========================================================================================== MISSION 110
    {"id": "110", "title": 'The Place of Withdrawal', "region": 'Farther Reach — The Place of Withdrawal', "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "110A", "title": 'The Place of Withdrawal', "location": 'FARTHER REACH — THE PLACE OF WITHDRAWAL', "kind": "cutscene", "start": "sr-drift", "music": "the_place_of_withdrawal", "open": R(110, "2", CONV6), "close": []},
        {"id": "110B", "title": 'Follow the Regent’s Personal Trail', "location": 'FARTHER REACH — THE PLACE OF WITHDRAWAL', "kind": "reach", "to": "sr-fracture", "label": 'Follow the Regent’s personal trail', "music": "follow_the_regent_s_personal", "open": [], "close": []},
        {"id": "110C", "title": 'Recover the Departure Records', "location": 'FARTHER REACH — THE PLACE OF WITHDRAWAL', "kind": "trace", "to": "sr-echo", "label": 'Recover the departure records', "music": "recover_the_departure_record", "open": [], "close": R(110, "6", CONV6)},
        {"id": "110D", "title": 'Descend Into the Withdrawal Shelter', "location": 'FARTHER REACH — THE PLACE OF WITHDRAWAL', "kind": "reach", "to": "sr-vault", "label": 'Descend into the withdrawal shelter', "music": "descend_into_the_withdrawal", "open": [], "close": []},
        {"id": "110E", "title": 'The Credential Collector', "location": 'FARTHER REACH — THE PLACE OF WITHDRAWAL', "kind": "boss", "boss": "110-the-credential-collector", "boss_name": 'The Credential Collector', "label": 'Defeat The Credential Collector', "music": "the_credential_collector", "open": [], "close": R(110, "11", CONV6)},
        {"id": "110F", "title": 'Major Discovery', "location": 'FARTHER REACH — THE PLACE OF WITHDRAWAL', "kind": "cutscene", "music": "major_discovery", "open": R(110, "12", CONV6), "close": []},
    ]},
    # =========================================================================================== MISSION 111
    {"id": "111", "title": 'The Chamber of Custody', "region": 'Farther Reach — The Chamber of Custody', "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "111A", "title": 'The Chamber of Custody', "location": 'FARTHER REACH — THE CHAMBER OF CUSTODY', "kind": "cutscene", "start": "sr-drift", "music": "the_chamber_of_custody", "open": R(111, "2", CONV6), "close": []},
        {"id": "111B", "title": 'Search the Custody Records', "location": 'FARTHER REACH — THE CHAMBER OF CUSTODY', "kind": "trace", "to": "sr-fracture", "label": 'Search the custody records', "music": "search_the_custody_records", "open": [], "close": []},
        {"id": "111C", "title": 'Locate the Regent', "location": 'FARTHER REACH — THE CHAMBER OF CUSTODY', "kind": "trace", "to": "sr-echo", "label": 'Locate the Regent', "music": "locate_the_regent", "open": [], "close": R(111, "5", CONV6)},
        {"id": "111D", "title": 'Recover the First Keeper’s Final Objection', "location": 'FARTHER REACH — THE CHAMBER OF CUSTODY', "kind": "trace", "to": "sr-vault", "label": 'Recover the First Keeper’s final objection', "music": "recover_the_first_keeper_s_f", "open": [], "close": R(111, "6", CONV6)},
        {"id": "111E", "title": 'The Custody Executor', "location": 'FARTHER REACH — THE CHAMBER OF CUSTODY', "kind": "boss", "boss": "111-the-custody-executor", "boss_name": 'The Custody Executor', "label": 'Defeat The Custody Executor', "music": "the_custody_executor", "open": [], "close": R(111, "10", CONV6)},
        {"id": "111F", "title": 'Major Revelation', "location": 'FARTHER REACH — THE CHAMBER OF CUSTODY', "kind": "cutscene", "music": "major_revelation", "open": R(111, "11", CONV6), "close": []},
    ]},
    # =========================================================================================== MISSION 112
    {"id": "112", "title": 'The First Keeper', "region": 'Farther Reach — The First Keeper’s Final Station', "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "112A", "title": 'The First Keeper', "location": 'FARTHER REACH — THE FIRST KEEPER’S FINAL STATION', "kind": "cutscene", "start": "sr-drift", "music": "the_first_keeper", "open": R(112, "2", CONV6), "close": []},
        {"id": "112B", "title": 'Restore the Succession Record', "location": 'FARTHER REACH — THE FIRST KEEPER’S FINAL STATION', "kind": "hack", "to": "sr-fracture", "amount": 3, "label": 'Restore the succession record', "music": "restore_the_succession_recor", "open": [], "close": R(112, "4", CONV6)},
        {"id": "112C", "title": 'Investigate the Unfinished Succession', "location": 'FARTHER REACH — THE FIRST KEEPER’S FINAL STATION', "kind": "trace", "to": "sr-echo", "label": 'Investigate the unfinished succession', "music": "investigate_the_unfinished_s", "open": [], "close": []},
        {"id": "112D", "title": 'Defend the Final Station', "location": 'FARTHER REACH — THE FIRST KEEPER’S FINAL STATION', "kind": "survive", "to": "sr-vault", "amount": 70, "label": 'Defend the Final Station', "music": "defend_the_final_station", "open": [], "close": []},
        {"id": "112E", "title": 'The Authority Reveals Itself', "location": 'FARTHER REACH — THE FIRST KEEPER’S FINAL STATION', "kind": "cutscene", "music": "the_authority_reveals_itself", "open": R(112, "7", CONV6) + R(112, "9", CONV6) + R(112, "10", CONV6) + R(112, "12", CONV6), "close": []},
    ]},
])

STAGES = {'104A': 'command_post', '104B': 'chamber', '104C': 'chamber', '104D': 'chamber', '104E': 'chamber', '104F': 'chamber', '104G': 'memory', '105A': 'command_post', '105B': 'chamber', '105C': 'chamber', '105D': 'chamber', '105E': 'chamber', '105F': 'chamber', '105G': 'memory', '106A': 'command_post', '106B': 'chamber', '106C': 'chamber', '106D': 'chamber', '106E': 'street_battle', '106F': 'chamber', '106G': 'memory', '107A': 'command_post', '107B': 'chamber', '107C': 'chamber', '107D': 'chamber', '107E': 'chamber', '107F': 'memory', '108A': 'command_post', '108B': 'street_battle', '108C': 'chamber', '108D': 'chamber', '108E': 'chamber', '108F': 'chamber', '108G': 'memory', '109A': 'command_post', '109B': 'chamber', '109C': 'chamber', '109D': 'street_battle', '109E': 'chamber', '109F': 'memory', '110A': 'command_post', '110B': 'chamber', '110C': 'chamber', '110D': 'chamber', '110E': 'chamber', '110F': 'memory', '111A': 'command_post', '111B': 'chamber', '111C': 'chamber', '111D': 'chamber', '111E': 'chamber', '111F': 'memory', '112A': 'command_post', '112B': 'chamber', '112C': 'chamber', '112D': 'street_battle', '112E': 'memory', '101A': 'command_post', '101B': 'chamber', '101C': 'chamber', '101D': 'street_battle', '101E': 'chamber', '101F': 'chamber', '101G': 'memory', '102A': 'command_post', '102B': 'chamber', '102C': 'chamber', '102D': 'chamber', '102E': 'chamber', '102F': 'chamber', '102G': 'memory', '103A': 'command_post', '103B': 'chamber', '103C': 'chamber', '103D': 'chamber', '103E': 'street_battle', '103F': 'chamber', '103G': 'memory'}
ACTS = {}
# the bosses on the build's campaign hulls (boss.gd BOSSES; never a unique encounter's), under their script names
BOSSES = {'101-the-route-custodian': 'outer-seal-guardian', '102-the-observatory-watcher': 'relay-guardian', '103-the-succession-arbiter': 'archive-warden', '104-the-continuance-guardian': 'outer-seal-guardian', '105-the-receiver-warden': 'relay-guardian', '106-the-council-adjudicator': 'archive-warden', '108-the-regency-marshal': 'fracture-guardian', '109-the-identity-enforcer': 'ascendant-construct', '110-the-credential-collector': 'colossus', '111-the-custody-executor': 'watcher-sentinel'}

# ------------------------------------------------------------------------------------------------ Destiny pass (Jan 2 2027)
# The owner: "make sure all the missions are like Destiny's game play". Mission 112, the close of Chapter 8, had no
# boss: the Final Station's defence now ends on its warden, a warded boss. No new lines; a free chapter letter after 112D.
for _m in MISSIONS:
    if _m["id"] == "112":
        _i = next(i for i, c in enumerate(_m["chapters"]) if c["id"] == "112D")
        _m["chapters"].insert(_i + 1, {"id": "112F", "title": "The Succession Warden",
                                       "location": "FARTHER REACH — THE FIRST KEEPER’S FINAL STATION", "kind": "boss",
                                       "boss": "original-warden", "boss_name": "The Succession Warden",
                                       "label": "Defeat the Succession Warden", "music": "original_warden",
                                       "open": [], "close": []})
STAGES["112F"] = "vault"
