"""Chapter 7 — The Unwritten Beginning, Missions 71–88: the owner's full scripts (Dec 6, docs/story/fracture-descent/
conv-5-missions-65-onward.txt), every spoken line verbatim and in the script's order, read by place through R(…, CONV5).
Drafted by tools/campaign/script_chapters.py from the scripts' own layout (opening cinematic, objectives, the major
encounter and its phases, the closing scenes). The older story's Missions 65–70 gave way to the owner's (Dec 6, owner:
"check browser in chatgpt for 65"). Every boss is a campaign boss (never a one-claim unique encounter)."""
from common import *

CHAPTER = (7, "The Unwritten Beginning")

MISSIONS = [
    # =========================================================================================== MISSION 71
    {"id": "71", "title": 'The Question That Was Never Asked', "region": 'Original Network — Precursor Archive — Interrupted Passage — The Question Chamber', "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "71A", "title": 'An Incomplete Sentence', "location": 'THE QUESTION CHAMBER', "kind": "cutscene", "start": "sr-drift", "music": "an_incomplete_sentence", "open": R(71, "1", CONV5), "close": []},
        {"id": "71B", "title": 'Reconstruct the Interrupted Passage', "location": 'THE QUESTION CHAMBER', "kind": "hack", "to": "sr-fracture", "amount": 3, "label": 'Reconstruct the interrupted passage', "music": "reconstruct_the_interrupted", "open": [], "close": R(71, "6", CONV5)},
        {"id": "71C", "title": 'Open the Question Chamber', "location": 'THE QUESTION CHAMBER', "kind": "hack", "to": "sr-echo", "amount": 3, "label": 'Open the Question Chamber', "music": "open_the_question_chamber", "open": [], "close": []},
        {"id": "71D", "title": 'Defend the Recovered Recordings', "location": 'THE QUESTION CHAMBER', "kind": "survive", "to": "sr-vault", "amount": 70, "label": 'Defend the recovered recordings', "music": "defend_the_recovered_recordi", "open": [], "close": []},
        {"id": "71E", "title": 'The Question Keeper', "location": 'THE QUESTION CHAMBER', "kind": "boss", "boss": "71-the-question-keeper", "boss_name": 'The Question Keeper', "label": 'Defeat The Question Keeper', "music": "the_question_keeper", "open": R(71, "10", CONV5), "radio": R(71, "12", CONV5), "close": R(71, "13", CONV5)},
        {"id": "71F", "title": 'The Recovered Question', "location": 'THE QUESTION CHAMBER', "kind": "cutscene", "music": "the_recovered_question", "open": R(71, "14", CONV5), "close": []},
        {"id": "71G", "title": 'A Question for the Living', "location": 'THE QUESTION CHAMBER', "kind": "cutscene", "music": "a_question_for_the_living", "open": R(71, "15", CONV5), "close": []},
    ]},
    # =========================================================================================== MISSION 72
    {"id": "72", "title": 'The First Answer', "region": 'Precursor Archive — First Response Corridor — The Resonance Observatory', "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "72A", "title": 'More Than One Voice', "location": 'THE RESONANCE OBSERVATORY', "kind": "cutscene", "start": "sr-drift", "music": "more_than_one_voice", "open": R(72, "1", CONV5), "close": []},
        {"id": "72B", "title": 'Recover the First Response Fragments', "location": 'THE RESONANCE OBSERVATORY', "kind": "trace", "to": "sr-fracture", "label": 'Recover the first response fragments', "music": "recover_the_first_response_f", "open": [], "close": R(72, "6", CONV5)},
        {"id": "72C", "title": 'Restore the Resonance Observatory', "location": 'THE RESONANCE OBSERVATORY', "kind": "hack", "to": "sr-echo", "amount": 3, "label": 'Restore the Resonance Observatory', "music": "restore_the_resonance_observ", "open": [], "close": []},
        {"id": "72D", "title": 'Survive the Resonance Collapse', "location": 'THE RESONANCE OBSERVATORY', "kind": "survive", "to": "sr-vault", "amount": 70, "label": 'Survive the Resonance Collapse', "music": "survive_the_resonance_collap", "open": [], "close": []},
        {"id": "72E", "title": 'The Resonance Arbiter', "location": 'THE RESONANCE OBSERVATORY', "kind": "boss", "boss": "72-the-resonance-arbiter", "boss_name": 'The Resonance Arbiter', "label": 'Defeat The Resonance Arbiter', "music": "the_resonance_arbiter", "open": R(72, "10", CONV5), "radio": R(72, "12", CONV5), "close": R(72, "13", CONV5)},
        {"id": "72F", "title": 'The First Answer', "location": 'THE RESONANCE OBSERVATORY', "kind": "cutscene", "music": "the_first_answer", "open": R(72, "14", CONV5), "close": []},
        {"id": "72G", "title": 'The Answer Was Changed', "location": 'THE RESONANCE OBSERVATORY', "kind": "cutscene", "music": "the_answer_was_changed", "open": R(72, "15", CONV5), "close": []},
    ]},
    # =========================================================================================== MISSION 73
    {"id": "73", "title": 'The First Betrayal', "region": 'Precursor Archive — First Modification Record — The Severance Foundry', "world": "storm",
     "beat": "From the owner's script", "chapters": [
        {"id": "73A", "title": 'The First Change', "location": 'THE SEVERANCE FOUNDRY', "kind": "cutscene", "start": "storm-sky-dock", "music": "the_first_change", "open": R(73, "1", CONV5), "close": []},
        {"id": "73B", "title": 'Enter the Severance Foundry', "location": 'THE SEVERANCE FOUNDRY', "kind": "reach", "to": "storm-signal-spire", "label": 'Enter the Severance Foundry', "music": "enter_the_severance_foundry", "open": [], "close": []},
        {"id": "73C", "title": 'Recover the Original Design', "location": 'THE SEVERANCE FOUNDRY', "kind": "trace", "to": "storm-windward-ruins", "label": 'Recover the original design', "music": "recover_the_original_design", "open": [], "close": R(73, "8", CONV5)},
        {"id": "73D", "title": 'Disable the Severance Machinery', "location": 'THE SEVERANCE FOUNDRY', "kind": "hack", "to": "storm-thunder-nest", "amount": 3, "label": 'Disable the severance machinery', "music": "disable_the_severance_machin", "open": [], "close": []},
        {"id": "73E", "title": 'Open the Authorization Record', "location": 'THE SEVERANCE FOUNDRY', "kind": "hack", "to": "storm-aether-temple", "amount": 3, "label": 'Open the authorization record', "music": "open_the_authorization_recor", "open": [], "close": []},
        {"id": "73F", "title": 'The Severance Executor', "location": 'THE SEVERANCE FOUNDRY', "kind": "boss", "boss": "73-the-severance-executor", "boss_name": 'The Severance Executor', "label": 'Defeat The Severance Executor', "music": "the_severance_executor", "open": R(73, "12", CONV5), "radio": R(73, "14", CONV5), "close": R(73, "15", CONV5)},
        {"id": "73G", "title": 'The First Betrayal Revealed', "location": 'THE SEVERANCE FOUNDRY', "kind": "cutscene", "music": "the_first_betrayal_revealed", "open": R(73, "16", CONV5), "close": []},
        {"id": "73H", "title": 'The Cost of Certainty', "location": 'THE SEVERANCE FOUNDRY', "kind": "cutscene", "music": "the_cost_of_certainty", "open": R(73, "17", CONV5), "close": []},
    ]},
    # =========================================================================================== MISSION 74
    {"id": "74", "title": 'The Five Who Disagreed', "region": 'Precursor Archive — The Fivefold Assembly', "world": "storm",
     "beat": "From the owner's script", "chapters": [
        {"id": "74A", "title": 'The Assembly Beneath the Archive', "location": 'PRECURSOR ARCHIVE — THE FIVEFOLD ASSEMBLY', "kind": "cutscene", "start": "storm-sky-dock", "music": "the_assembly_beneath_the_arc", "open": R(74, "1", CONV5), "close": []},
        {"id": "74B", "title": 'Restore the Assembly', "location": 'PRECURSOR ARCHIVE — THE FIVEFOLD ASSEMBLY', "kind": "hack", "to": "storm-windward-ruins", "amount": 3, "label": 'Restore the Assembly', "music": "restore_the_assembly", "open": [], "close": []},
        {"id": "74C", "title": 'Hear the Five', "location": 'PRECURSOR ARCHIVE — THE FIVEFOLD ASSEMBLY', "kind": "trace", "to": "storm-thunder-nest", "label": 'Hear the Five', "music": "hear_the_five", "open": [], "close": R(74, "5", CONV5)},
        {"id": "74D", "title": 'Reconstruct the Missing Debate', "location": 'PRECURSOR ARCHIVE — THE FIVEFOLD ASSEMBLY', "kind": "hack", "to": "storm-aether-temple", "amount": 3, "label": 'Reconstruct the Missing Debate', "music": "reconstruct_the_missing_deba", "open": [], "close": R(74, "6", CONV5)},
        {"id": "74E", "title": 'The Assembly Enforcer', "location": 'PRECURSOR ARCHIVE — THE FIVEFOLD ASSEMBLY', "kind": "boss", "boss": "74-the-assembly-enforcer", "boss_name": 'The Assembly Enforcer', "label": 'Defeat The Assembly Enforcer', "music": "the_assembly_enforcer", "open": [], "close": R(74, "10", CONV5)},
        {"id": "74F", "title": 'The Objection', "location": 'PRECURSOR ARCHIVE — THE FIVEFOLD ASSEMBLY', "kind": "cutscene", "music": "the_objection", "open": R(74, "11", CONV5), "close": []},
    ]},
    # =========================================================================================== MISSION 75
    {"id": "75", "title": 'The Emergency That Changed Everything', "region": 'Precursor Archive — The Collapse Observatory', "world": "storm",
     "beat": "From the owner's script", "chapters": [
        {"id": "75A", "title": 'The Emergency Signal', "location": 'PRECURSOR ARCHIVE — THE COLLAPSE OBSERVATORY', "kind": "cutscene", "start": "storm-sky-dock", "music": "the_emergency_signal", "open": R(75, "1", CONV5), "close": []},
        {"id": "75B", "title": 'Enter the Observatory', "location": 'PRECURSOR ARCHIVE — THE COLLAPSE OBSERVATORY', "kind": "reach", "to": "storm-thunder-nest", "label": 'Enter the Observatory', "music": "enter_the_observatory", "open": [], "close": []},
        {"id": "75C", "title": 'Reconstruct the Emergency', "location": 'PRECURSOR ARCHIVE — THE COLLAPSE OBSERVATORY', "kind": "hack", "to": "storm-aether-temple", "amount": 3, "label": 'Reconstruct the Emergency', "music": "reconstruct_the_emergency", "open": [], "close": R(75, "5", CONV5)},
        {"id": "75D", "title": 'Survive the Boundary Surge', "location": 'PRECURSOR ARCHIVE — THE COLLAPSE OBSERVATORY', "kind": "survive", "to": "storm-eye-of-storm", "amount": 70, "label": 'Survive the Boundary Surge', "music": "survive_the_boundary_surge", "open": [], "close": []},
        {"id": "75E", "title": 'Follow the Signal', "location": 'PRECURSOR ARCHIVE — THE COLLAPSE OBSERVATORY', "kind": "reach", "to": "storm-signal-spire", "label": 'Follow the Signal', "music": "follow_the_signal", "open": [], "close": R(75, "7", CONV5)},
        {"id": "75F", "title": 'The Collapse Warden', "location": 'PRECURSOR ARCHIVE — THE COLLAPSE OBSERVATORY', "kind": "boss", "boss": "75-the-collapse-warden", "boss_name": 'The Collapse Warden', "label": 'Defeat The Collapse Warden', "music": "the_collapse_warden", "open": [], "close": R(75, "11", CONV5)},
        {"id": "75G", "title": 'Temporary', "location": 'PRECURSOR ARCHIVE — THE COLLAPSE OBSERVATORY', "kind": "cutscene", "music": "temporary", "open": R(75, "12", CONV5), "close": []},
    ]},
    # =========================================================================================== MISSION 76
    {"id": "76", "title": 'The Keeper of the Sixth Channel', "region": 'Precursor Archive — The Unregistered Sanctuary', "world": "storm",
     "beat": "From the owner's script", "chapters": [
        {"id": "76A", "title": 'The Unregistered Route', "location": 'PRECURSOR ARCHIVE — THE UNREGISTERED SANCTUARY', "kind": "cutscene", "start": "storm-sky-dock", "music": "the_unregistered_route", "open": R(76, "1", CONV5), "close": []},
        {"id": "76B", "title": 'Enter the Sanctuary', "location": 'PRECURSOR ARCHIVE — THE UNREGISTERED SANCTUARY', "kind": "reach", "to": "storm-aether-temple", "label": 'Enter the Sanctuary', "music": "enter_the_sanctuary", "open": [], "close": []},
        {"id": "76C", "title": 'Discover the Keepers', "location": 'PRECURSOR ARCHIVE — THE UNREGISTERED SANCTUARY', "kind": "trace", "to": "storm-eye-of-storm", "label": 'Discover the Keepers', "music": "discover_the_keepers", "open": [], "close": R(76, "5", CONV5)},
        {"id": "76D", "title": 'Rebuild the Preservation Route', "location": 'PRECURSOR ARCHIVE — THE UNREGISTERED SANCTUARY', "kind": "hack", "to": "storm-signal-spire", "amount": 3, "label": 'Rebuild the Preservation Route', "music": "rebuild_the_preservation_rou", "open": [], "close": R(76, "6", CONV5)},
        {"id": "76E", "title": 'Meet the Last Keeper', "location": 'PRECURSOR ARCHIVE — THE UNREGISTERED SANCTUARY', "kind": "trace", "to": "storm-windward-ruins", "label": 'Meet the Last Keeper', "music": "meet_the_last_keeper", "open": [], "close": R(76, "7", CONV5)},
        {"id": "76F", "title": "The Keeper's Trial", "location": 'PRECURSOR ARCHIVE — THE UNREGISTERED SANCTUARY', "kind": "boss", "boss": "76-the-keeper-s-trial", "boss_name": "The Keeper's Trial", "label": "Defeat The Keeper's Trial", "music": "the_keeper_s_trial", "open": [], "close": R(76, "11", CONV5)},
        {"id": "76G", "title": 'The Door That Remained Open', "location": 'PRECURSOR ARCHIVE — THE UNREGISTERED SANCTUARY', "kind": "cutscene", "music": "the_door_that_remained_open", "open": R(76, "12", CONV5), "close": []},
    ]},
    # =========================================================================================== MISSION 77
    {"id": "77", "title": 'The Signal Beneath the Signal', "region": 'Unregistered Sanctuary — The Substrate Descent', "world": "storm",
     "beat": "From the owner's script", "chapters": [
        {"id": "77A", "title": 'Beneath the Open Door', "location": 'UNREGISTERED SANCTUARY — THE SUBSTRATE DESCENT', "kind": "cutscene", "start": "storm-sky-dock", "music": "beneath_the_open_door", "open": R(77, "1", CONV5), "close": []},
        {"id": "77B", "title": 'Descend Through the Substrate', "location": 'UNREGISTERED SANCTUARY — THE SUBSTRATE DESCENT', "kind": "reach", "to": "storm-eye-of-storm", "label": 'Descend Through the Substrate', "music": "descend_through_the_substrat", "open": [], "close": []},
        {"id": "77C", "title": 'Activate the Three Foundation Markers', "location": 'UNREGISTERED SANCTUARY — THE SUBSTRATE DESCENT', "kind": "hack", "to": "storm-signal-spire", "amount": 3, "label": 'Activate the Three Foundation Markers', "music": "activate_the_three_foundatio", "open": [], "close": R(77, "5", CONV5)},
        {"id": "77D", "title": 'Recover the Foundation Record', "location": 'UNREGISTERED SANCTUARY — THE SUBSTRATE DESCENT', "kind": "trace", "to": "storm-windward-ruins", "label": 'Recover the Foundation Record', "music": "recover_the_foundation_recor", "open": [], "close": R(77, "6", CONV5)},
        {"id": "77E", "title": 'Defend the Foundation Marker', "location": 'UNREGISTERED SANCTUARY — THE SUBSTRATE DESCENT', "kind": "survive", "to": "storm-thunder-nest", "amount": 70, "label": 'Defend the Foundation Marker', "music": "defend_the_foundation_marker", "open": [], "close": []},
        {"id": "77F", "title": 'The Substrate Custodian', "location": 'UNREGISTERED SANCTUARY — THE SUBSTRATE DESCENT', "kind": "boss", "boss": "77-the-substrate-custodian", "boss_name": 'The Substrate Custodian', "label": 'Defeat The Substrate Custodian', "music": "the_substrate_custodian", "open": [], "close": R(77, "11", CONV5)},
        {"id": "77G", "title": 'The Older Principle', "location": 'UNREGISTERED SANCTUARY — THE SUBSTRATE DESCENT', "kind": "cutscene", "music": "the_older_principle", "open": R(77, "12", CONV5), "close": []},
    ]},
    # =========================================================================================== MISSION 78
    {"id": "78", "title": 'The Voices Beyond Six', "region": 'Substrate Foundation — The Uncounted Chamber', "world": "veridan",
     "beat": "From the owner's script", "chapters": [
        {"id": "78A", "title": 'The Seventh Pattern', "location": 'SUBSTRATE FOUNDATION — THE UNCOUNTED CHAMBER', "kind": "cutscene", "start": "vanguard-outpost", "music": "the_seventh_pattern", "open": R(78, "1", CONV5), "close": []},
        {"id": "78B", "title": 'Map the Uncounted Pathways', "location": 'SUBSTRATE FOUNDATION — THE UNCOUNTED CHAMBER', "kind": "trace", "to": "vf-ruins", "label": 'Map the Uncounted Pathways', "music": "map_the_uncounted_pathways", "open": [], "close": []},
        {"id": "78C", "title": 'Reconstruct the Original Routing System', "location": 'SUBSTRATE FOUNDATION — THE UNCOUNTED CHAMBER', "kind": "hack", "to": "vf-elder-tree", "amount": 3, "label": 'Reconstruct the Original Routing System', "music": "reconstruct_the_original_rou", "open": [], "close": R(78, "5", CONV5)},
        {"id": "78D", "title": 'Open the Uncounted Routes', "location": 'SUBSTRATE FOUNDATION — THE UNCOUNTED CHAMBER', "kind": "hack", "to": "vf-grotto", "amount": 3, "label": 'Open the Uncounted Routes', "music": "open_the_uncounted_routes", "open": [], "close": []},
        {"id": "78E", "title": 'Defend the Listening Structure', "location": 'SUBSTRATE FOUNDATION — THE UNCOUNTED CHAMBER', "kind": "survive", "to": "vf-lumina-falls", "amount": 70, "label": 'Defend the Listening Structure', "music": "defend_the_listening_structu", "open": [], "close": []},
        {"id": "78F", "title": 'The Pathway Nullifier', "location": 'SUBSTRATE FOUNDATION — THE UNCOUNTED CHAMBER', "kind": "boss", "boss": "78-the-pathway-nullifier", "boss_name": 'The Pathway Nullifier', "label": 'Defeat The Pathway Nullifier', "music": "the_pathway_nullifier", "open": [], "close": []},
        {"id": "78G", "title": 'Not Six', "location": 'SUBSTRATE FOUNDATION — THE UNCOUNTED CHAMBER', "kind": "cutscene", "music": "not_six", "open": R(78, "12", CONV5), "close": []},
    ]},
    # =========================================================================================== MISSION 79
    {"id": "79", "title": 'The Boundary Before the Fracture', "region": 'Substrate Foundation — The First Boundary Vault', "world": "veridan",
     "beat": "From the owner's script", "chapters": [
        {"id": "79A", "title": 'The Gateway Opens', "location": 'SUBSTRATE FOUNDATION — THE FIRST BOUNDARY VAULT', "kind": "cutscene", "start": "vf-village", "music": "the_gateway_opens", "open": R(79, "1", CONV5), "close": []},
        {"id": "79B", "title": 'Explore the First Boundary Vault', "location": 'SUBSTRATE FOUNDATION — THE FIRST BOUNDARY VAULT', "kind": "trace", "to": "vf-elder-tree", "label": 'Explore the First Boundary Vault', "music": "explore_the_first_boundary_v", "open": [], "close": []},
        {"id": "79C", "title": 'Recover the Three Boundary Records', "location": 'SUBSTRATE FOUNDATION — THE FIRST BOUNDARY VAULT', "kind": "trace", "to": "vf-grotto", "label": 'Recover the Three Boundary Records', "music": "recover_the_three_boundary_r", "open": [], "close": R(79, "5", CONV5)},
        {"id": "79D", "title": 'Witness the First Boundary Memory', "location": 'SUBSTRATE FOUNDATION — THE FIRST BOUNDARY VAULT', "kind": "trace", "to": "vf-lumina-falls", "label": 'Witness the First Boundary Memory', "music": "witness_the_first_boundary_m", "open": [], "close": R(79, "6", CONV5)},
        {"id": "79E", "title": 'Defend the First Boundary Record', "location": 'SUBSTRATE FOUNDATION — THE FIRST BOUNDARY VAULT', "kind": "survive", "to": "z-tear", "amount": 70, "label": 'Defend the First Boundary Record', "music": "defend_the_first_boundary_re", "open": [], "close": []},
        {"id": "79F", "title": 'The Boundary Keeper', "location": 'SUBSTRATE FOUNDATION — THE FIRST BOUNDARY VAULT', "kind": "boss", "boss": "79-the-boundary-keeper", "boss_name": 'The Boundary Keeper', "label": 'Defeat The Boundary Keeper', "music": "the_boundary_keeper", "open": [], "close": []},
        {"id": "79G", "title": 'The Boundary Was Not the Fracture', "location": 'SUBSTRATE FOUNDATION — THE FIRST BOUNDARY VAULT', "kind": "cutscene", "music": "the_boundary_was_not_the_fra", "open": R(79, "12", CONV5), "close": []},
    ]},
    # =========================================================================================== MISSION 80
    {"id": "80", "title": 'The Pathways They Erased', "region": 'First Boundary Vault — The Severed Pathways', "world": "veridan",
     "beat": "From the owner's script", "chapters": [
        {"id": "80A", "title": 'The Missing Routes', "location": 'FIRST BOUNDARY VAULT — THE SEVERED PATHWAYS', "kind": "cutscene", "start": "crash-site", "music": "the_missing_routes", "open": R(80, "1", CONV5), "close": []},
        {"id": "80B", "title": 'Locate the First Severed Route', "location": 'FIRST BOUNDARY VAULT — THE SEVERED PATHWAYS', "kind": "trace", "to": "vf-grotto", "label": 'Locate the First Severed Route', "music": "locate_the_first_severed_rou", "open": [], "close": []},
        {"id": "80C", "title": 'Reconstruct the Disconnection Sequence', "location": 'FIRST BOUNDARY VAULT — THE SEVERED PATHWAYS', "kind": "hack", "to": "vf-lumina-falls", "amount": 3, "label": 'Reconstruct the Disconnection Sequence', "music": "reconstruct_the_disconnectio", "open": [], "close": R(80, "5", CONV5)},
        {"id": "80D", "title": 'Restore the Severed Receiver', "location": 'FIRST BOUNDARY VAULT — THE SEVERED PATHWAYS', "kind": "hack", "to": "z-tear", "amount": 3, "label": 'Restore the Severed Receiver', "music": "restore_the_severed_receiver", "open": [], "close": R(80, "6", CONV5)},
        {"id": "80E", "title": 'Defend the Receiver', "location": 'FIRST BOUNDARY VAULT — THE SEVERED PATHWAYS', "kind": "survive", "to": "vf-canopy", "amount": 70, "label": 'Defend the Receiver', "music": "defend_the_receiver", "open": [], "close": []},
        {"id": "80F", "title": 'The Route Executioner', "location": 'FIRST BOUNDARY VAULT — THE SEVERED PATHWAYS', "kind": "boss", "boss": "80-the-route-executioner", "boss_name": 'The Route Executioner', "label": 'Defeat The Route Executioner', "music": "the_route_executioner", "open": [], "close": []},
        {"id": "80G", "title": 'Before the Five', "location": 'FIRST BOUNDARY VAULT — THE SEVERED PATHWAYS', "kind": "cutscene", "music": "before_the_five", "open": R(80, "12", CONV5), "close": []},
    ]},
    # =========================================================================================== MISSION 81
    {"id": "81", "title": 'The First Attempt to Reconnect', "region": 'Substrate Foundation — The Reconnection Engine', "world": "veridan",
     "beat": "From the owner's script", "chapters": [
        {"id": "81A", "title": 'An Abandoned Restoration', "location": 'SUBSTRATE FOUNDATION — THE RECONNECTION ENGINE', "kind": "cutscene", "start": "vanguard-outpost", "music": "an_abandoned_restoration", "open": R(81, "1", CONV5), "close": []},
        {"id": "81B", "title": 'Reach the Reconnection Engine', "location": 'SUBSTRATE FOUNDATION — THE RECONNECTION ENGINE', "kind": "reach", "to": "vf-lumina-falls", "label": 'Reach the Reconnection Engine', "music": "reach_the_reconnection_engin", "open": [], "close": []},
        {"id": "81C", "title": "Recover the Restoration Team's Record", "location": 'SUBSTRATE FOUNDATION — THE RECONNECTION ENGINE', "kind": "trace", "to": "z-tear", "label": "Recover the Restoration Team's Record", "music": "recover_the_restoration_team", "open": [], "close": R(81, "5", CONV5)},
        {"id": "81D", "title": 'Restart the Reconnection Engine', "location": 'SUBSTRATE FOUNDATION — THE RECONNECTION ENGINE', "kind": "trace", "to": "vf-canopy", "label": 'Restart the Reconnection Engine', "music": "restart_the_reconnection_eng", "open": [], "close": R(81, "6", CONV5)},
        {"id": "81E", "title": 'Defend the Reconnection', "location": 'SUBSTRATE FOUNDATION — THE RECONNECTION ENGINE', "kind": "survive", "to": "vf-north-grove", "amount": 70, "label": 'Defend the Reconnection', "music": "defend_the_reconnection", "open": [], "close": []},
        {"id": "81F", "title": 'The Reconnection Sentinel', "location": 'SUBSTRATE FOUNDATION — THE RECONNECTION ENGINE', "kind": "boss", "boss": "81-the-reconnection-sentine", "boss_name": 'The Reconnection Sentinel', "label": 'Defeat The Reconnection Sentinel', "music": "the_reconnection_sentinel", "open": [], "close": []},
        {"id": "81G", "title": 'It Was Already There', "location": 'SUBSTRATE FOUNDATION — THE RECONNECTION ENGINE', "kind": "cutscene", "music": "it_was_already_there", "open": R(81, "12", CONV5), "close": []},
    ]},
    # =========================================================================================== MISSION 82
    {"id": "82", "title": 'The Ones Who Heard First', "region": 'Substrate Foundation — The First Witness Observatory', "world": "veridan",
     "beat": "From the owner's script", "chapters": [
        {"id": "82A", "title": 'Different Answers', "location": 'SUBSTRATE FOUNDATION — THE FIRST WITNESS OBSERVATORY', "kind": "cutscene", "start": "vf-village", "music": "different_answers", "open": R(82, "1", CONV5), "close": []},
        {"id": "82B", "title": 'Restore the Observation Stations', "location": 'SUBSTRATE FOUNDATION — THE FIRST WITNESS OBSERVATORY', "kind": "hack", "to": "z-tear", "amount": 3, "label": 'Restore the Observation Stations', "music": "restore_the_observation_stat", "open": [], "close": []},
        {"id": "82C", "title": 'Hear the First Witnesses', "location": 'SUBSTRATE FOUNDATION — THE FIRST WITNESS OBSERVATORY', "kind": "trace", "to": "vf-canopy", "label": 'Hear the First Witnesses', "music": "hear_the_first_witnesses", "open": [], "close": R(82, "5", CONV5)},
        {"id": "82D", "title": 'Reconstruct the Sixth Observation', "location": 'SUBSTRATE FOUNDATION — THE FIRST WITNESS OBSERVATORY', "kind": "hack", "to": "vf-north-grove", "amount": 3, "label": 'Reconstruct the Sixth Observation', "music": "reconstruct_the_sixth_observ", "open": [], "close": R(82, "6", CONV5)},
        {"id": "82E", "title": 'Survive the Observatory Response', "location": 'SUBSTRATE FOUNDATION — THE FIRST WITNESS OBSERVATORY', "kind": "survive", "to": "riverdale", "amount": 70, "label": 'Survive the Observatory Response', "music": "survive_the_observatory_resp", "open": [], "close": []},
        {"id": "82F", "title": 'The First Witness', "location": 'SUBSTRATE FOUNDATION — THE FIRST WITNESS OBSERVATORY', "kind": "boss", "boss": "82-the-first-witness", "boss_name": 'The First Witness', "label": 'Defeat The First Witness', "music": "the_first_witness", "open": [], "close": []},
        {"id": "82G", "title": 'The Question in the Signal', "location": 'SUBSTRATE FOUNDATION — THE FIRST WITNESS OBSERVATORY', "kind": "cutscene", "music": "the_question_in_the_signal", "open": R(82, "12", CONV5), "close": []},
    ]},
    # =========================================================================================== MISSION 83
    {"id": "83", "title": 'The World Beyond the Boundary', "region": 'First Boundary Vault — The Outer Expanse', "world": "riverdale",
     "beat": "From the owner's script", "chapters": [
        {"id": "83A", "title": 'Crossing the Line', "location": 'FIRST BOUNDARY VAULT — THE OUTER EXPANSE', "kind": "cutscene", "start": "riverdale-square", "music": "crossing_the_line", "open": R(83, "1", CONV5), "close": []},
        {"id": "83B", "title": 'Survey the Outer Expanse', "location": 'FIRST BOUNDARY VAULT — THE OUTER EXPANSE', "kind": "trace", "to": "riverdale-square", "label": 'Survey the Outer Expanse', "music": "survey_the_outer_expanse", "open": [], "close": []},
        {"id": "83C", "title": 'Find the Source of the Transmission', "location": 'FIRST BOUNDARY VAULT — THE OUTER EXPANSE', "kind": "trace", "to": "riverdale-square", "label": 'Find the Source of the Transmission', "music": "find_the_source_of_the_trans", "open": [], "close": R(83, "5", CONV5)},
        {"id": "83D", "title": 'Investigate the Empty Settlement', "location": 'FIRST BOUNDARY VAULT — THE OUTER EXPANSE', "kind": "trace", "to": "riverdale-square", "label": 'Investigate the Empty Settlement', "music": "investigate_the_empty_settle", "open": [], "close": []},
        {"id": "83E", "title": 'Activate the Outer Receiver', "location": 'FIRST BOUNDARY VAULT — THE OUTER EXPANSE', "kind": "hack", "to": "riverdale-square", "amount": 3, "label": 'Activate the Outer Receiver', "music": "activate_the_outer_receiver", "open": [], "close": []},
        {"id": "83F", "title": 'The Expanse Guardian', "location": 'FIRST BOUNDARY VAULT — THE OUTER EXPANSE', "kind": "boss", "boss": "83-the-expanse-guardian", "boss_name": 'The Expanse Guardian', "label": 'Defeat The Expanse Guardian', "music": "the_expanse_guardian", "open": [], "close": []},
        {"id": "83G", "title": 'Someone Answered', "location": 'FIRST BOUNDARY VAULT — THE OUTER EXPANSE', "kind": "cutscene", "music": "someone_answered", "open": R(83, "12", CONV5), "close": []},
    ]},
    # =========================================================================================== MISSION 84
    {"id": "84", "title": 'What Remains Connected', "region": 'Outer Expanse — The Connected Ruins', "world": "swamps",
     "beat": "From the owner's script", "chapters": [
        {"id": "84A", "title": 'The Warning', "location": 'OUTER EXPANSE — THE CONNECTED RUINS', "kind": "cutscene", "start": "ss-boardwalks", "music": "the_warning", "open": R(84, "1", CONV5), "close": []},
        {"id": "84B", "title": 'Follow the Active Connections', "location": 'OUTER EXPANSE — THE CONNECTED RUINS', "kind": "reach", "to": "ss-drowned-ruins", "label": 'Follow the Active Connections', "music": "follow_the_active_connection", "open": [], "close": []},
        {"id": "84C", "title": 'Discover the Seven Connections', "location": 'OUTER EXPANSE — THE CONNECTED RUINS', "kind": "trace", "to": "temple-of-echoes", "label": 'Discover the Seven Connections', "music": "discover_the_seven_connectio", "open": [], "close": R(84, "5", CONV5)},
        {"id": "84D", "title": 'Restore the Central Connection', "location": 'OUTER EXPANSE — THE CONNECTED RUINS', "kind": "hack", "to": "ss-mangrove-maze", "amount": 3, "label": 'Restore the Central Connection', "music": "restore_the_central_connecti", "open": [], "close": R(84, "6", CONV5)},
        {"id": "84E", "title": 'Survive the Connection Collapse', "location": 'OUTER EXPANSE — THE CONNECTED RUINS', "kind": "survive", "to": "z-sink", "amount": 70, "label": 'Survive the Connection Collapse', "music": "survive_the_connection_colla", "open": [], "close": []},
        {"id": "84F", "title": 'The Connected Warden', "location": 'OUTER EXPANSE — THE CONNECTED RUINS', "kind": "boss", "boss": "84-the-connected-warden", "boss_name": 'The Connected Warden', "label": 'Defeat The Connected Warden', "music": "the_connected_warden", "open": [], "close": []},
        {"id": "84G", "title": 'The Route That Knows NOVA', "location": 'OUTER EXPANSE — THE CONNECTED RUINS', "kind": "cutscene", "music": "the_route_that_knows_nova", "open": R(84, "12", CONV5), "close": []},
    ]},
    # =========================================================================================== MISSION 85
    {"id": "85", "title": 'The Memory That Was Separated', "region": 'Outer Expanse — The Memory Vault', "world": "swamps",
     "beat": "From the owner's script", "chapters": [
        {"id": "85A", "title": 'The Fragment', "location": 'OUTER EXPANSE — THE MEMORY VAULT', "kind": "cutscene", "start": "ss-ferry-dock", "music": "the_fragment", "open": R(85, "1", CONV5), "close": []},
        {"id": "85B", "title": 'Enter the Memory Vault', "location": 'OUTER EXPANSE — THE MEMORY VAULT', "kind": "reach", "to": "temple-of-echoes", "label": 'Enter the Memory Vault', "music": "enter_the_memory_vault", "open": [], "close": []},
        {"id": "85C", "title": 'Reconstruct the Separated Memory', "location": 'OUTER EXPANSE — THE MEMORY VAULT', "kind": "hack", "to": "ss-mangrove-maze", "amount": 3, "label": 'Reconstruct the Separated Memory', "music": "reconstruct_the_separated_me", "open": [], "close": R(85, "5", CONV5)},
        {"id": "85D", "title": "Examine NOVA's Pattern", "location": 'OUTER EXPANSE — THE MEMORY VAULT', "kind": "trace", "to": "z-sink", "label": "Examine NOVA's Pattern", "music": "examine_nova_s_pattern", "open": [], "close": R(85, "6", CONV5)},
        {"id": "85E", "title": 'Protect the Memory Vault', "location": 'OUTER EXPANSE — THE MEMORY VAULT', "kind": "survive", "to": "swamp-relics", "amount": 70, "label": 'Protect the Memory Vault', "music": "protect_the_memory_vault", "open": [], "close": []},
        {"id": "85F", "title": 'The Memory Guardian', "location": 'OUTER EXPANSE — THE MEMORY VAULT', "kind": "boss", "boss": "85-the-memory-guardian", "boss_name": 'The Memory Guardian', "label": 'Defeat The Memory Guardian', "music": "the_memory_guardian", "open": [], "close": []},
        {"id": "85G", "title": 'The Unfinished Instruction', "location": 'OUTER EXPANSE — THE MEMORY VAULT', "kind": "cutscene", "music": "the_unfinished_instruction", "open": R(85, "12", CONV5), "close": []},
    ]},
    # =========================================================================================== MISSION 86
    {"id": "86", "title": 'The Structure That Kept It', "region": 'Outer Expanse — The Preservation Structure', "world": "swamps",
     "beat": "From the owner's script", "chapters": [
        {"id": "86A", "title": 'A Structure Without a Foundation', "location": 'OUTER EXPANSE — THE PRESERVATION STRUCTURE', "kind": "cutscene", "start": "airboat-hub", "music": "a_structure_without_a_founda", "open": R(86, "1", CONV5), "close": []},
        {"id": "86B", "title": 'Cross the Outer Ring', "location": 'OUTER EXPANSE — THE PRESERVATION STRUCTURE', "kind": "reach", "to": "ss-mangrove-maze", "label": 'Cross the Outer Ring', "music": "objective_a_cross_the_outer", "open": [], "close": []},
        {"id": "86C", "title": 'Restore the Three Anchors', "location": 'OUTER EXPANSE — THE PRESERVATION STRUCTURE', "kind": "hack", "to": "z-sink", "amount": 3, "label": 'Restore the Three Anchors', "music": "objective_b_restore_the_thre", "open": [], "close": R(86, "5", CONV5)},
        {"id": "86D", "title": 'Enter the Central Chamber', "location": 'OUTER EXPANSE — THE PRESERVATION STRUCTURE', "kind": "reach", "to": "swamp-relics", "label": 'Enter the Central Chamber', "music": "objective_c_enter_the_centra", "open": [], "close": []},
        {"id": "86E", "title": 'The Maintained Promise', "location": 'OUTER EXPANSE — THE PRESERVATION STRUCTURE', "kind": "cutscene", "music": "the_maintained_promise", "open": R(86, "7", CONV5), "close": []},
        {"id": "86F", "title": 'The Preservation Warden', "location": 'OUTER EXPANSE — THE PRESERVATION STRUCTURE', "kind": "boss", "boss": "86-the-preservation-warden", "boss_name": 'The Preservation Warden', "label": 'Defeat The Preservation Warden', "music": "the_preservation_warden", "open": [], "radio": R(86, "10", CONV5), "close": R(86, "11", CONV5)},
        {"id": "86G", "title": 'The Central Revelation', "location": 'OUTER EXPANSE — THE PRESERVATION STRUCTURE', "kind": "cutscene", "music": "the_central_revelation", "open": R(86, "12", CONV5) + R(86, "13", CONV5), "close": []},
    ]},
    # =========================================================================================== MISSION 87
    {"id": "87", "title": 'The People Who Maintained the Silence', "region": 'Outer Expanse — The Silent Settlement', "world": "swamps",
     "beat": "From the owner's script", "chapters": [
        {"id": "87A", "title": 'The Settlement That Never Slept', "location": 'OUTER EXPANSE — THE SILENT SETTLEMENT', "kind": "cutscene", "start": "ss-boardwalks", "music": "the_settlement_that_never_sl", "open": R(87, "1", CONV5), "close": []},
        {"id": "87B", "title": 'Enter the Residential Quarter', "location": 'OUTER EXPANSE — THE SILENT SETTLEMENT', "kind": "reach", "to": "z-sink", "label": 'Enter the Residential Quarter', "music": "objective_a_enter_the_reside", "open": [], "close": []},
        {"id": "87C", "title": 'Restore the Assembly Hall', "location": 'OUTER EXPANSE — THE SILENT SETTLEMENT', "kind": "hack", "to": "swamp-relics", "amount": 3, "label": 'Restore the Assembly Hall', "music": "objective_b_restore_the_asse", "open": [], "close": R(87, "5", CONV5)},
        {"id": "87D", "title": 'Locate the Living Record', "location": 'OUTER EXPANSE — THE SILENT SETTLEMENT', "kind": "trace", "to": "ss-drowned-ruins", "label": 'Locate the Living Record', "music": "objective_c_locate_the_livin", "open": [], "close": []},
        {"id": "87E", "title": 'The Maintainer', "location": 'OUTER EXPANSE — THE SILENT SETTLEMENT', "kind": "cutscene", "music": "the_maintainer", "open": R(87, "7", CONV5), "close": []},
        {"id": "87F", "title": 'The Silent Executor', "location": 'OUTER EXPANSE — THE SILENT SETTLEMENT', "kind": "boss", "boss": "87-the-silent-executor", "boss_name": 'The Silent Executor', "label": 'Defeat The Silent Executor', "music": "the_silent_executor", "open": [], "close": R(87, "15", CONV5)},
        {"id": "87G", "title": 'The Recovered Record', "location": 'OUTER EXPANSE — THE SILENT SETTLEMENT', "kind": "cutscene", "music": "the_recovered_record", "open": R(87, "16", CONV5) + R(87, "17", CONV5) + R(87, "18", CONV5), "close": []},
    ]},
    # =========================================================================================== MISSION 88
    {"id": "88", "title": 'The Door That Was Never Meant to Open', "region": 'Outer Expanse — The Original Access Chamber', "world": "shattered-reefs",
     "beat": "From the owner's script", "chapters": [
        {"id": "88A", "title": 'The Final Approach', "location": 'OUTER EXPANSE — THE ORIGINAL ACCESS CHAMBER', "kind": "cutscene", "start": "sr-drift", "music": "the_final_approach", "open": R(88, "1", CONV5) + R(88, "9", CONV5) + R(88, "11", CONV5), "close": []},
        {"id": "88B", "title": 'The Threshold Guardian', "location": 'OUTER EXPANSE — THE ORIGINAL ACCESS CHAMBER', "kind": "boss", "boss": "88-the-threshold-guardian", "boss_name": 'The Threshold Guardian', "label": 'Defeat The Threshold Guardian', "music": "the_threshold_guardian", "open": [], "close": R(88, "15", CONV5)},
        {"id": "88C", "title": 'But Not Completely', "location": 'OUTER EXPANSE — THE ORIGINAL ACCESS CHAMBER', "kind": "cutscene", "music": "but_not_completely", "open": R(88, "17", CONV5) + R(88, "18", CONV5) + R(88, "19", CONV5), "close": []},
    ]},
]

STAGES = {'83A': 'command_post', '83B': 'chamber', '83C': 'chamber', '83D': 'chamber', '83E': 'chamber', '83F': 'chamber', '83G': 'memory', '84A': 'command_post', '84B': 'chamber', '84C': 'chamber', '84D': 'chamber', '84E': 'street_battle', '84F': 'chamber', '84G': 'memory', '85A': 'command_post', '85B': 'chamber', '85C': 'chamber', '85D': 'chamber', '85E': 'street_battle', '85F': 'chamber', '85G': 'memory', '86A': 'command_post', '86B': 'chamber', '86C': 'chamber', '86D': 'chamber', '86E': 'memory', '86F': 'chamber', '86G': 'memory', '87A': 'command_post', '87B': 'chamber', '87C': 'chamber', '87D': 'chamber', '87E': 'memory', '87F': 'chamber', '87G': 'memory', '88A': 'command_post', '88B': 'chamber', '88C': 'memory', '71A': 'command_post', '71B': 'chamber', '71C': 'chamber', '71D': 'street_battle', '71E': 'chamber', '71F': 'memory', '71G': 'memory', '72A': 'command_post', '72B': 'chamber', '72C': 'chamber', '72D': 'street_battle', '72E': 'chamber', '72F': 'memory', '72G': 'memory', '73A': 'command_post', '73B': 'chamber', '73C': 'chamber', '73D': 'chamber', '73E': 'chamber', '73F': 'chamber', '73G': 'memory', '73H': 'memory', '74A': 'command_post', '74B': 'chamber', '74C': 'chamber', '74D': 'chamber', '74E': 'chamber', '74F': 'memory', '75A': 'command_post', '75B': 'chamber', '75C': 'chamber', '75D': 'street_battle', '75E': 'chamber', '75F': 'chamber', '75G': 'memory', '76A': 'command_post', '76B': 'chamber', '76C': 'chamber', '76D': 'chamber', '76E': 'chamber', '76F': 'chamber', '76G': 'memory', '77A': 'command_post', '77B': 'chamber', '77C': 'chamber', '77D': 'chamber', '77E': 'street_battle', '77F': 'chamber', '77G': 'memory', '78A': 'command_post', '78B': 'chamber', '78C': 'chamber', '78D': 'chamber', '78E': 'street_battle', '78F': 'chamber', '78G': 'memory', '79A': 'command_post', '79B': 'chamber', '79C': 'chamber', '79D': 'chamber', '79E': 'street_battle', '79F': 'chamber', '79G': 'memory', '80A': 'command_post', '80B': 'chamber', '80C': 'chamber', '80D': 'chamber', '80E': 'street_battle', '80F': 'chamber', '80G': 'memory', '81A': 'command_post', '81B': 'chamber', '81C': 'chamber', '81D': 'chamber', '81E': 'street_battle', '81F': 'chamber', '81G': 'memory', '82A': 'command_post', '82B': 'chamber', '82C': 'chamber', '82D': 'chamber', '82E': 'street_battle', '82F': 'chamber', '82G': 'memory'}
ACTS = {}
# the bosses on the build's campaign hulls (boss.gd BOSSES; never a unique encounter's), under their script names
BOSSES = {'71-the-question-keeper': 'outer-seal-guardian', '72-the-resonance-arbiter': 'relay-guardian', '73-the-severance-executor': 'archive-warden', '74-the-assembly-enforcer': 'fracture-guardian', '75-the-collapse-warden': 'ascendant-construct', '76-the-keeper-s-trial': 'colossus', '77-the-substrate-custodian': 'watcher-sentinel', '78-the-pathway-nullifier': 'research-guardian', '79-the-boundary-keeper': 'astravore', '80-the-route-executioner': 'lockdown-warden', '81-the-reconnection-sentine': 'fracture-commander', '82-the-first-witness': 'subject-zero', '83-the-expanse-guardian': 'outer-seal-guardian', '84-the-connected-warden': 'relay-guardian', '85-the-memory-guardian': 'archive-warden', '86-the-preservation-warden': 'fracture-guardian', '87-the-silent-executor': 'ascendant-construct', '88-the-threshold-guardian': 'colossus'}
