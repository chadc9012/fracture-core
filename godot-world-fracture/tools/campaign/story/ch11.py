"""Chapter 11 — Beyond the Mandate, Missions 125–127: the owner's full scripts from conv-8-chapter-10.txt (CONV8)
(Dec 25, docs/story/fracture-descent/), every spoken line verbatim and in the script's order, read by place through
R(…, CONV8). Every boss is a campaign boss (never a one-claim unique encounter)."""
from common import *

CHAPTER = (11, "Beyond the Mandate")

MISSIONS = cole_lives_on_as([
    # =========================================================================================== MISSION 125
    {"id": "125", "title": "The Separation Record", "region": "Dominion of the Unnamed — the First Boundary Archive", "world": "wastelands",
     "beat": "Investigation / archive puzzle / combat / boss / revelation", "chapters": [
        {"id": "125A", "title": "A Question Older Than the Dominion", "location": "THE ASSEMBLY CITADEL — THE REVIEW CHAMBER", "kind": "cutscene", "start": "wl-old-highway",
         "music": "question_older", "open": R(125, "4", CONV8), "close": []},
        {"id": "125B", "title": "The First Boundary Archive", "location": "THE FIRST BOUNDARY ARCHIVE", "kind": "reach", "to": "vault-gate",
         "label": "Enter the First Boundary Archive", "music": "first_boundary_archive", "open": [], "close": R(125, "7", CONV8)},
        {"id": "125C", "title": "Restore the Original Testimony", "location": "THE FIRST BOUNDARY ARCHIVE", "kind": "hack", "amount": 4,
         "label": "Restore the four testimony chambers", "music": "original_testimony", "open": [], "radio": R(125, "9,10,11", CONV8), "close": R(125, "12", CONV8)},
        {"id": "125D", "title": "Archive Recovery Units", "location": "THE FIRST BOUNDARY ARCHIVE", "kind": "kills", "amount": 9, "to": "wl-crater",
         "label": "Stop the archive recovery units", "music": "archive_recovery_units", "open": [], "radio": R(125, "15", CONV8), "close": []},
        {"id": "125E", "title": "The Separation Was Not an Exile", "location": "THE FIRST BOUNDARY ARCHIVE", "kind": "cutscene", "music": "not_an_exile",
         "open": R(125, "16", CONV8), "close": []},
        {"id": "125F", "title": "The First Seal Keeper", "location": "THE FIRST BOUNDARY ARCHIVE — THE SEAL CHAMBER", "kind": "boss",
         "boss": "125-the-first-seal-keeper", "boss_name": "The First Seal Keeper", "label": "Defeat the First Seal Keeper", "music": "first_seal_keeper_125",
         "open": [], "radio": R(125, "20", CONV8), "close": R(125, "21", CONV8)},
        {"id": "125G", "title": "The First Seal", "location": "THE FIRST BOUNDARY ARCHIVE", "kind": "cutscene", "music": "the_first_seal_125",
         "open": R(125, "23", CONV8), "close": []},
    ]},
    # =========================================================================================== MISSION 126
    {"id": "126", "title": "The First Seal", "region": "The First Seal — ancient terrestrial authority site", "world": "wastelands",
     "beat": "Expedition / traversal / seal puzzle / combat / boss", "chapters": [
        {"id": "126A", "title": "The Land Before the Seal", "location": "THE REMOTE LANDS AROUND THE FIRST SEAL", "kind": "cutscene", "start": "wl-old-highway",
         "music": "land_before_seal", "open": R(126, "4", CONV8), "close": []},
        {"id": "126B", "title": "The Road to the Seal", "location": "THE REMOTE LANDS AROUND THE FIRST SEAL", "kind": "reach", "to": "wl-crater",
         "label": "Cross the land to the First Seal", "music": "road_to_seal", "open": [], "close": []},
        {"id": "126C", "title": "Restore the Seal's Historical Interface", "location": "THE FIRST SEAL", "kind": "hack", "amount": 3,
         "label": "Restore the agreement, maintenance and review records", "music": "seal_interface", "open": [], "radio": R(126, "11", CONV8), "close": []},
        {"id": "126D", "title": "The Original Conditions", "location": "THE FIRST SEAL", "kind": "cutscene", "music": "original_conditions",
         "open": R(126, "13", CONV8), "close": []},
        {"id": "126E", "title": "Unauthorized Investigators", "location": "THE FIRST SEAL", "kind": "survive", "amount": 75,
         "label": "Stop the unauthorized investigators", "music": "unauthorized_investigators", "open": [], "radio": R(126, "15", CONV8), "close": R(126, "16", CONV8)},
        {"id": "126F", "title": "The First Seal Keeper", "location": "THE FIRST SEAL — THE KEEPER'S RING", "kind": "boss",
         "boss": "126-the-first-seal-keeper", "boss_name": "The First Seal Keeper", "label": "Defeat the First Seal Keeper", "music": "first_seal_keeper_126",
         "open": [], "radio": R(126, "20,21", CONV8), "close": R(126, "22", CONV8)},
        {"id": "126G", "title": "The Missing Condition", "location": "THE FIRST SEAL", "kind": "cutscene", "music": "missing_condition",
         "open": R(126, "23", CONV8), "close": []},
        {"id": "126H", "title": "The Other Side's Right", "location": "THE FIRST SEAL", "kind": "cutscene", "music": "other_sides_right",
         "open": R(126, "24", CONV8), "close": []},
    ]},
    # =========================================================================================== MISSION 127
    {"id": "127", "title": "The Second Witness", "region": "The Second Witness Chamber — the shared settlement", "world": "wastelands",
     "beat": "Investigation / reconstruction puzzle / combat / boss / revelation", "chapters": [
        {"id": "127A", "title": "A History That Was Never Ours", "location": "THE SECOND WITNESS CHAMBER", "kind": "cutscene", "start": "wl-old-highway",
         "music": "history_never_ours", "open": R(127, "4", CONV8), "close": []},
        {"id": "127B", "title": "The Shared Settlement", "location": "THE SHARED SETTLEMENT", "kind": "trace", "to": "vault-gate",
         "label": "Search the four districts of the shared settlement", "music": "shared_settlement", "open": [], "radio": R(127, "6", CONV8), "close": []},
        {"id": "127C", "title": "Historical Reconstruction", "location": "THE SHARED SETTLEMENT — THE WITNESS VAULT", "kind": "hack", "amount": 3,
         "label": "Reconcile the two records of the same event", "music": "historical_reconstruction", "open": [], "radio": R(127, "12", CONV8), "close": []},
        {"id": "127D", "title": "The First Intact Testimony", "location": "THE WITNESS VAULT", "kind": "cutscene", "music": "first_intact_testimony",
         "open": R(127, "13", CONV8), "close": []},
        {"id": "127E", "title": "The Silenced Record", "location": "THE WITNESS VAULT", "kind": "survive", "amount": 75,
         "label": "Protect the witness records", "music": "silenced_record", "open": [], "radio": R(127, "17", CONV8), "close": []},
        {"id": "127F", "title": "The Redaction Commander", "location": "THE WITNESS VAULT", "kind": "boss",
         "boss": "127-the-redaction-commander", "boss_name": "The Redaction Commander", "label": "Defeat the Redaction Commander", "music": "redaction_commander",
         "open": [], "radio": R(127, "21", CONV8), "close": R(127, "22", CONV8)},
        {"id": "127G", "title": "The Interrupted Testimony", "location": "THE WITNESS VAULT", "kind": "cutscene", "music": "interrupted_testimony",
         "open": R(127, "23", CONV8), "close": []},
        {"id": "127H", "title": "The Second Communication Channel", "location": "THE COMMUNICATION HALL", "kind": "cutscene", "music": "second_channel",
         "open": R(127, "24", CONV8), "close": []},
        {"id": "127I", "title": "The History Between Us", "location": "THE SHARED SETTLEMENT", "kind": "cutscene", "music": "history_between_us",
         "open": R(127, "25", CONV8), "close": []},
    ]},
])

STAGES = {'125A': 'palace', '125B': 'vault', '125C': 'observatory', '125D': 'vault', '125E': 'memory', '125F': 'vault', '125G': 'void',
          '126A': 'desert_road', '126B': 'desert_road', '126C': 'observatory', '126D': 'memory', '126E': 'battlefield', '126F': 'shaft', '126G': 'memory', '126H': 'void',
          '127A': 'village', '127B': 'village', '127C': 'vault', '127D': 'memory', '127E': 'vault', '127F': 'vault', '127G': 'memory', '127H': 'command_post', '127I': 'market'}
ACTS = {}
# the bosses on the build's campaign hulls (boss.gd BOSSES; never a unique encounter's), under their script names
BOSSES = {'125-the-first-seal-keeper': 'archive-warden', '126-the-first-seal-keeper': 'outer-seal-guardian', '127-the-redaction-commander': 'fracture-commander'}
