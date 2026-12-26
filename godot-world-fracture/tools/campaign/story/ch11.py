"""Chapter 11 — Beyond the Mandate, Missions 125–131: the owner's full scripts from conv-8-chapter-10.txt (CONV8, 125–130) and conv-9-chapter-11.txt (CONV9, 131)
(Dec 25, docs/story/fracture-descent/), every spoken line verbatim and in the script's order, read by place through
R(…, CONV8). Every boss is a campaign boss (never a one-claim unique encounter)."""
from common import *

CHAPTER = (11, "Beyond the Mandate")


def _mara_venn(missions):
    """Mission 131's Mara is Mara Venn, the Quiet Station's medical officer (not Lieutenant Mara Voss), and its Dr. Voss is
    Dr. Elian Voss; the "survivor" of the medical district is Mara Venn before she gives her name: their own speakers, so they get their own voices."""
    ren = {"MARA": "MARA VENN", "SURVIVOR": "MARA VENN", "DR. VOSS": "DR. ELIAN VOSS"}
    for m in missions:
        if m["id"] != "131":
            continue
        for c in m["chapters"]:
            for k in ("open", "close", "radio"):
                if c.get(k):
                    c[k] = [(ren.get(sp, sp), t) for sp, t in c[k]]
    return missions

MISSIONS = _mara_venn(cole_lives_on_as([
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
    # =========================================================================================== MISSION 128
    {"id": "128", "title": "The Convergence Site", "region": "The Convergence Site — the last research facility", "world": "wastelands",
     "beat": "Exploration / authorization puzzle / containment combat / boss / revelation", "chapters": [
        {"id": "128A", "title": "The Place They Left Behind", "location": "THE CONVERGENCE SITE", "kind": "cutscene", "start": "wl-old-highway",
         "music": "place_left_behind", "open": R(128, "4", CONV8), "close": []},
        {"id": "128B", "title": "The Last Research Team", "location": "THE CONVERGENCE SITE — THE SURFACE RESEARCH DISTRICT", "kind": "trace", "to": "vault-gate",
         "label": "Search the research districts", "music": "last_research_team", "open": [], "radio": R(128, "10", CONV8), "close": []},
        {"id": "128C", "title": "Two-Sided Authorization", "location": "THE CONVERGENCE SITE — THE AUTHORIZATION STATIONS", "kind": "hack", "amount": 2,
         "label": "Restore both authorization stations", "music": "two_sided_authorization", "open": [], "close": R(128, "13", CONV8)},
        {"id": "128D", "title": "The First Observation", "location": "THE CENTRAL OBSERVATION CHAMBER", "kind": "cutscene", "music": "first_observation",
         "open": R(128, "14", CONV8), "close": []},
        {"id": "128E", "title": "The Containment Failure", "location": "THE SUBTERRANEAN RESEARCH DISTRICT", "kind": "survive", "amount": 75,
         "label": "Survive the containment failure", "music": "containment_failure", "open": [], "radio": R(128, "17", CONV8), "close": []},
        {"id": "128F", "title": "The Deep Research Chamber", "location": "THE DEEP RESEARCH CHAMBER", "kind": "cutscene", "music": "deep_research_chamber",
         "open": R(128, "18", CONV8), "close": []},
        {"id": "128G", "title": "The Convergence Warden", "location": "THE DEEP RESEARCH CHAMBER", "kind": "boss",
         "boss": "128-the-convergence-warden", "boss_name": "The Convergence Warden", "label": "Defeat the Convergence Warden", "music": "convergence_warden",
         "open": [], "radio": [], "close": R(128, "23", CONV8)},
        {"id": "128H", "title": "The Original Discovery", "location": "THE DEEP RESEARCH CHAMBER", "kind": "cutscene", "music": "original_discovery",
         "open": R(128, "24,25", CONV8), "close": []},
        {"id": "128I", "title": "The Voice From the Other Side", "location": "THE DEEP RESEARCH CHAMBER", "kind": "cutscene", "music": "voice_other_side",
         "open": R(128, "26", CONV8), "close": []},
        {"id": "128J", "title": "Project Return", "location": "THE CONVERGENCE SITE", "kind": "cutscene", "music": "project_return_128",
         "open": R(128, "27", CONV8), "close": []},
    ]},
    # =========================================================================================== MISSION 129
    {"id": "129", "title": "Project Return", "region": "The Return Array", "world": "wastelands",
     "beat": "Investigation / six towers / combat / boss / revelation", "chapters": [
        {"id": "129A", "title": "The Array", "location": "THE RETURN ARRAY", "kind": "cutscene", "start": "wl-old-highway",
         "music": "the_array", "open": R(129, "4", CONV8), "close": []},
        {"id": "129B", "title": "Investigate the Six Towers", "location": "THE RETURN ARRAY — THE SIX TOWERS", "kind": "hack", "amount": 5,
         "label": "Investigate the first five towers", "music": "six_towers", "open": [], "close": R(129, "16", CONV8)},
        {"id": "129C", "title": "The Array's Defenders", "location": "THE RETURN ARRAY", "kind": "kills", "amount": 10, "to": "vault-gate",
         "label": "Break through the Array's defenders", "music": "arrays_defenders", "open": [], "radio": R(129, "19", CONV8), "close": []},
        {"id": "129D", "title": "Tower Six — The Return Process", "location": "THE RETURN ARRAY — TOWER SIX", "kind": "cutscene", "music": "tower_six",
         "open": R(129, "20", CONV8), "close": []},
        {"id": "129E", "title": "The Array Executor", "location": "THE CENTRAL ARRAY", "kind": "boss",
         "boss": "129-the-array-executor", "boss_name": "The Array Executor", "label": "Defeat the Array Executor", "music": "array_executor",
         "open": [], "radio": [], "close": R(129, "25", CONV8)},
        {"id": "129F", "title": "The Real Purpose of Project Return", "location": "THE CENTRAL ARRAY", "kind": "cutscene", "music": "real_purpose",
         "open": R(129, "26", CONV8), "close": []},
        {"id": "129G", "title": "The Seventh Record", "location": "THE CENTRAL ARRAY", "kind": "cutscene", "music": "seventh_record",
         "open": R(129, "27", CONV8), "close": []},
        {"id": "129H", "title": "The Other Population Responds", "location": "THE CENTRAL ARRAY", "kind": "cutscene", "music": "other_population_responds",
         "open": R(129, "28", CONV8), "close": []},
        {"id": "129I", "title": "The Arrival", "location": "THE RETURN ARRAY", "kind": "cutscene", "music": "the_arrival_129",
         "open": R(129, "29", CONV8), "close": []},
    ]},
    # =========================================================================================== MISSION 130
    {"id": "130", "title": "The Arrival Vault", "region": "The Arrival Vault", "world": "wastelands",
     "beat": "Investigation / reconstruction / combat / boss / revelation", "chapters": [
        {"id": "130A", "title": "The Locked Door", "location": "THE ARRIVAL VAULT — THE EXTERIOR ENTRANCE", "kind": "cutscene", "start": "wl-old-highway",
         "music": "locked_door", "open": R(130, "4", CONV8), "close": []},
        {"id": "130B", "title": "The Missing Research Team", "location": "THE ARRIVAL VAULT — THE UPPER ARCHIVE", "kind": "trace", "to": "vault-gate",
         "label": "Recover the five research logs", "music": "missing_research_team", "open": [], "close": R(130, "15", CONV8)},
        {"id": "130C", "title": "Reconstruct the Arrival", "location": "THE ARRIVAL VAULT", "kind": "hack", "amount": 3,
         "label": "Restore the before, during and after systems", "music": "reconstruct_arrival", "open": [], "close": []},
        {"id": "130D", "title": "The Arrival Record", "location": "THE CENTRAL ARRIVAL CHAMBER", "kind": "cutscene", "music": "arrival_record",
         "open": R(130, "20", CONV8), "close": []},
        {"id": "130E", "title": "The Vault's Resident Defenses", "location": "THE LOWER CONTAINMENT DISTRICT", "kind": "survive", "amount": 75,
         "label": "Survive the vault's defenses", "music": "vault_defenses", "open": [], "radio": R(130, "24", CONV8), "close": []},
        {"id": "130F", "title": "The Empty Containment Chamber", "location": "THE LOWER CONTAINMENT DISTRICT", "kind": "cutscene", "music": "empty_containment",
         "open": R(130, "25", CONV8), "close": []},
        {"id": "130G", "title": "The Vault Anomaly", "location": "THE CENTRAL ARRIVAL CHAMBER", "kind": "boss",
         "boss": "130-the-vault-anomaly", "boss_name": "The Vault Anomaly", "label": "Defeat the Vault Anomaly", "music": "vault_anomaly",
         "open": [], "radio": [], "close": R(130, "30", CONV8)},
        {"id": "130H", "title": "The Identity of the Missing Researcher", "location": "THE CENTRAL ARRIVAL CHAMBER", "kind": "cutscene", "music": "missing_researcher",
         "open": R(130, "31", CONV8), "close": []},
        {"id": "130I", "title": "The Unknown Voice — A Warning", "location": "THE CENTRAL ARRIVAL CHAMBER", "kind": "cutscene", "music": "unknown_voice_warning",
         "open": R(130, "32", CONV8), "close": []},
        {"id": "130J", "title": "The Transferred Researcher", "location": "THE ARRIVAL VAULT", "kind": "cutscene", "music": "transferred_researcher",
         "open": R(130, "33", CONV8), "close": []},
    ]},
    # =========================================================================================== MISSION 131
    {"id": "131", "title": "The Quiet Station", "region": "The Quiet Station", "world": "wastelands",
     "beat": "Exploration / personnel archive / combat / survivor / boss / revelation", "chapters": [
        {"id": "131A", "title": "The Place That Doesn't Answer", "location": "THE QUIET STATION", "kind": "cutscene", "start": "wl-old-highway",
         "music": "place_doesnt_answer", "open": R(131, "4", CONV9), "close": []},
        {"id": "131B", "title": "The People Who Stayed", "location": "THE QUIET STATION — THE PERSONNEL DISTRICT", "kind": "trace", "to": "vault-gate",
         "label": "Search the personnel district", "music": "people_who_stayed", "open": [], "close": R(131, "10", CONV9)},
        {"id": "131C", "title": "The Personnel Transfer Archive", "location": "THE QUIET STATION — THE RESTRICTED DISTRICT", "kind": "hack", "amount": 3,
         "label": "Recover the arrival, identity and destination records", "music": "personnel_archive", "open": [], "close": R(131, "14", CONV9)},
        {"id": "131D", "title": "The Station's Security", "location": "THE QUIET STATION", "kind": "kills", "amount": 9, "to": "wl-crater",
         "label": "Get past the station's security", "music": "station_security", "open": [], "radio": R(131, "17", CONV9), "close": []},
        {"id": "131E", "title": "A Survivor", "location": "THE QUIET STATION — THE MEDICAL DISTRICT", "kind": "talk", "who": "MARA VENN",
         "label": "Find the survivor", "music": "a_survivor", "open": [], "close": R(131, "18", CONV9)},
        {"id": "131F", "title": "The Hidden Research Room", "location": "THE QUIET STATION — THE HIDDEN RESEARCH ROOM", "kind": "cutscene", "music": "hidden_research_room",
         "open": R(131, "19", CONV9), "close": []},
        {"id": "131G", "title": "The Station Warden", "location": "THE CENTRAL STATION", "kind": "boss",
         "boss": "131-the-station-warden", "boss_name": "The Station Warden", "label": "Defeat the Station Warden", "music": "station_warden",
         "open": [], "radio": R(131, "24", CONV9), "close": []},
        {"id": "131H", "title": "Dr. Elian Voss — The Last Recording", "location": "THE CENTRAL STATION", "kind": "cutscene", "music": "elian_voss_recording",
         "open": R(131, "25", CONV9), "close": []},
        {"id": "131I", "title": "Mara's Final Testimony", "location": "THE QUIET STATION — THE MEDICAL DISTRICT", "kind": "cutscene", "music": "maras_testimony",
         "open": R(131, "26", CONV9), "close": []},
        {"id": "131J", "title": "The Far Meridian", "location": "THE QUIET STATION", "kind": "cutscene", "music": "far_meridian",
         "open": R(131, "27", CONV9), "close": []},
    ]},
]))

STAGES = {'128A': 'desert_road', '128B': 'village', '128C': 'command_post', '128D': 'observatory', '128E': 'tubes', '128F': 'memory', '128G': 'shaft', '128H': 'memory', '128I': 'void', '128J': 'desert_road', '129A': 'desert_road', '129B': 'observatory', '129C': 'battlefield', '129D': 'observatory', '129E': 'shaft', '129F': 'memory', '129G': 'memory', '129H': 'void', '129I': 'observatory', '130A': 'vault', '130B': 'vault', '130C': 'command_post', '130D': 'memory', '130E': 'tubes', '130F': 'vault', '130G': 'void', '130H': 'memory', '130I': 'void', '130J': 'vault', '131A': 'village', '131B': 'village', '131C': 'command_post', '131D': 'street', '131E': 'village', '131F': 'memory', '131G': 'shaft', '131H': 'memory', '131I': 'village', '131J': 'desert_road', '125A': 'palace', '125B': 'vault', '125C': 'observatory', '125D': 'vault', '125E': 'memory', '125F': 'vault', '125G': 'void',
          '126A': 'desert_road', '126B': 'desert_road', '126C': 'observatory', '126D': 'memory', '126E': 'battlefield', '126F': 'shaft', '126G': 'memory', '126H': 'void',
          '127A': 'village', '127B': 'village', '127C': 'vault', '127D': 'memory', '127E': 'vault', '127F': 'vault', '127G': 'memory', '127H': 'command_post', '127I': 'market'}
ACTS = {}
# the bosses on the build's campaign hulls (boss.gd BOSSES; never a unique encounter's), under their script names
BOSSES = {'125-the-first-seal-keeper': 'archive-warden', '126-the-first-seal-keeper': 'outer-seal-guardian', '127-the-redaction-commander': 'fracture-commander', '128-the-convergence-warden': 'relay-guardian', '129-the-array-executor': 'fracture-executioner', '130-the-vault-anomaly': 'astravore', '131-the-station-warden': 'lockdown-warden'}
