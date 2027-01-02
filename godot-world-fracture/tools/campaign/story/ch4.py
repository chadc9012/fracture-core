"""Chapter 4 — The Origin of the Signal, Missions 26–40 (38–40 from conv-4-missions-35-onward.txt, CONV4): the owner's full scripts (Dec 6, docs/story/fracture-descent/
conv-3-missions-08-onward.txt), every spoken line verbatim and in the script's order, read by place through R()
(tools/campaign/script_parse.py prints each mission's sections and line numbers).

The Listener (the Fifth Member) and the name the First Keeper erased; the White Meridian and the debt he carried;
Eidolon Crossing, the House of Listening, the boundary that moved; the Signal Cathedral beneath Thalassia, the city that
remembered, the beginning beneath the First Seal; the arrival, the world holding its breath and the Convergence, where the
Listener speaks for itself. Places: Old Harrow's marsh (26), Frostveil (27, 29, 31), the Ember peaks (28), Aurora
Gate's mountain (30), Thalassia (32), Neon City (33), Aetherion (34, 36), Old Harrow's fortress (35), the Shattered Reefs'
rift (37). Every boss is a campaign boss (never a one-claim unique encounter)."""
from common import *

CHAPTER = (4, "The Origin of the Signal")

MISSIONS = [
    # =========================================================================================== MISSION 26
    {"id": "26", "title": "Where the Fifth Signal Began", "region": "The western marsh — Lantern Village", "world": "old-harrow",
     "beat": "Investigation / exploration / boss", "chapters": [
        {"id": "26A", "title": "The Signal Beneath the Water", "location": "THE WESTERN MARSH", "kind": "cutscene", "start": "oh-market",
         "music": "fifth_signal_began", "open": R(26, "2"), "close": []},
        {"id": "26B", "title": "Lantern Village", "location": "LANTERN VILLAGE", "kind": "talk", "who": "EDDA", "to": "oh-market",
         "label": "Ask about the lanterns in the village", "music": "lantern_village", "open": [], "close": R(26, "4")},
        {"id": "26C", "title": "The Drowned Route", "location": "THE DROWNED ROUTE", "kind": "kills", "amount": 8, "to": "oh-cathedral",
         "label": "Follow the drowned route", "music": "drowned_route", "open": [], "close": R(26, "5")},
        {"id": "26D", "title": "The First Listening Post", "location": "THE FIRST LISTENING POST", "kind": "trace",
         "label": "Search the First Listening Post", "music": "listening_post", "open": [], "close": R(26, "7")},
        {"id": "26E", "title": "The Mirebound Listener", "location": "THE FIRST LISTENING POST", "kind": "boss",
         "boss": "mirebound-listener", "boss_name": "The Mirebound Listener", "label": "Defeat the Mirebound Listener", "music": "mirebound_listener",
         "open": [], "radio": R(26, "9,11"), "close": []},
        {"id": "26F", "title": "The First Warning", "location": "THE FIRST LISTENING POST", "kind": "cutscene", "music": "first_warning",
         "open": R(26, "12"), "close": []},
    ]},
    # =========================================================================================== MISSION 27
    {"id": "27", "title": "The Names We Buried", "region": "Frost Spire — the Silent Observatory", "world": "frostveil",
     "beat": "Infiltration / records / boss / confession", "chapters": [
        {"id": "27A", "title": "The Empty Records", "location": "THE ALLIED COMMAND", "kind": "cutscene", "start": "fv-camp",
         "music": "empty_records", "open": R(27, "2"), "close": []},
        {"id": "27B", "title": "The Frozen Approach", "location": "FROST SPIRE — THE APPROACH", "kind": "kills", "amount": 8, "to": "fv-crevasses",
         "label": "Stop the Ascendancy deletion teams", "music": "frozen_approach_return", "open": [], "close": R(27, "4")},
        {"id": "27C", "title": "Infiltrate the Silent Observatory", "location": "FROST SPIRE — THE SILENT OBSERVATORY", "kind": "hack", "amount": 3, "to": "fv-spine",
         "label": "Recover the three records", "music": "silent_observatory_return", "open": [], "close": R(27, "6,7,8")},
        {"id": "27D", "title": "The Archive of Names", "location": "THE ARCHIVE OF NAMES", "kind": "trace",
         "label": "Search the Archive of Names", "music": "archive_of_names", "open": [], "close": R(27, "10")},
        {"id": "27E", "title": "The Nameless Regent", "location": "THE ARCHIVE OF NAMES", "kind": "boss",
         "boss": "nameless-regent", "boss_name": "The Nameless Regent", "label": "Defeat the Nameless Regent", "music": "nameless_regent",
         "open": [], "radio": R(27, "12"), "close": []},
        {"id": "27F", "title": "The Keeper's Confession", "location": "THE ARCHIVE OF NAMES", "kind": "cutscene", "music": "keepers_confession",
         "open": R(27, "15"), "close": []},
    ]},
    # =========================================================================================== MISSION 28
    {"id": "28", "title": "A Debt Paid in Light", "region": "The White Meridian", "world": "ember",
     "beat": "Defense / extraction / two bosses / revelation", "chapters": [
        {"id": "28A", "title": "The Last Reserve", "location": "THE ALLIED COMMAND", "kind": "cutscene", "start": "sp-ash-outpost",
         "music": "last_reserve", "open": R(28, "2"), "close": []},
        {"id": "28B", "title": "The Northern Defense", "location": "THE WHITE MERIDIAN — THE NORTHERN APPROACH", "kind": "survive", "amount": 75, "to": "obsidian-ridge",
         "label": "Hold the northern defense", "music": "northern_defense", "open": R(28, "4"), "close": []},
        {"id": "28C", "title": "The Extraction Commander", "location": "THE WHITE MERIDIAN — THE EXTRACTION SITE", "kind": "boss",
         "boss": "extraction-commander", "boss_name": "Ascendancy Extraction Commander", "label": "Defeat the Extraction Commander", "music": "extraction_commander",
         "open": R(28, "5"), "close": R(28, "8")},
        {"id": "28D", "title": "The Lightwell", "location": "THE WHITE MERIDIAN — THE LIGHTWELL", "kind": "reach", "to": "sp-ancient-forge",
         "label": "Reach the Lightwell", "music": "lightwell", "open": [], "close": R(28, "9") + R(28, "10")},
        {"id": "28E", "title": "The Lightwell Guardian", "location": "THE WHITE MERIDIAN — THE LIGHTWELL", "kind": "boss",
         "boss": "lightwell-guardian", "boss_name": "The Lightwell Guardian", "label": "Defeat the Lightwell Guardian", "music": "lightwell_guardian",
         "open": [], "radio": R(28, "12,13,14"), "close": []},
        {"id": "28F", "title": "What the Keeper Carried", "location": "THE WHITE MERIDIAN", "kind": "cutscene", "music": "keeper_carried",
         "open": R(28, "15"), "close": []},
    ]},
    # =========================================================================================== MISSION 29
    {"id": "29", "title": "The Settlement That Never Existed", "region": "Beyond Frostveil — Eidolon Crossing", "world": "frostveil",
     "beat": "Exploration / defense / boss / revelation", "chapters": [
        {"id": "29A", "title": "The Road Beyond Frostveil", "location": "BEYOND FROSTVEIL", "kind": "cutscene", "start": "fv-station",
         "music": "never_existed", "open": R(29, "2"), "close": []},
        {"id": "29B", "title": "Entering the Settlement", "location": "EIDOLON CROSSING — THE GATE", "kind": "reach", "to": "fv-cave",
         "label": "Find a way into the settlement", "music": "eidolon_gate", "open": [], "close": R(29, "5")},
        {"id": "29C", "title": "The Settlement Defenders", "location": "EIDOLON CROSSING", "kind": "kills", "amount": 8,
         "label": "Get past the settlement's defenders", "music": "settlement_defenders", "open": [], "close": []},
        {"id": "29D", "title": "The Residential District", "location": "EIDOLON CROSSING — THE RESIDENTIAL DISTRICT", "kind": "trace",
         "label": "Search the residential district", "music": "residential_district", "open": [], "close": R(29, "8")},
        {"id": "29E", "title": "The Warden of the Last Address", "location": "EIDOLON CROSSING — THE CENTRAL TOWER", "kind": "boss",
         "boss": "last-address-warden", "boss_name": "The Warden of the Last Address", "label": "Defeat the Warden of the Last Address", "music": "last_address_warden",
         "open": [], "close": R(29, "13")},
        {"id": "29F", "title": "The Erased Records", "location": "EIDOLON CROSSING — THE CENTRAL TOWER", "kind": "cutscene", "music": "erased_records",
         "open": R(29, "14") + R(29, "15"), "close": []},
    ]},
    # =========================================================================================== MISSION 30
    {"id": "30", "title": "The House of Listening", "region": "The House of Listening", "world": "aurora-gate",
     "beat": "Stealth / investigation / boss / NOVA", "chapters": [
        {"id": "30A", "title": "The Mountain That Hears", "location": "THE MOUNTAIN", "kind": "cutscene", "start": "ag-airport",
         "music": "mountain_hears", "open": R(30, "2"), "close": []},
        {"id": "30B", "title": "The Silent Approach", "location": "THE HOUSE OF LISTENING — THE APPROACH", "kind": "reach", "to": "ag-observatory",
         "label": "Approach the House without answering the signal", "music": "silent_approach", "open": [], "close": []},
        {"id": "30C", "title": "The Resonance Chamber", "location": "THE HOUSE OF LISTENING — THE RESONANCE CHAMBER", "kind": "trace",
         "label": "Search the Resonance Chamber and the Listener's quarters", "music": "resonance_chamber", "open": [], "close": R(30, "5,6")},
        {"id": "30D", "title": "The Ascendancy Intrusion", "location": "THE HOUSE OF LISTENING", "kind": "kills", "amount": 8,
         "label": "Drive out the Ascendancy intrusion", "music": "ascendancy_intrusion", "open": [], "close": []},
        {"id": "30E", "title": "The Resonance Collector", "location": "THE HOUSE OF LISTENING", "kind": "boss",
         "boss": "resonance-collector", "boss_name": "The Resonance Collector", "label": "Defeat the Resonance Collector", "music": "resonance_collector",
         "open": [], "radio": R(30, "12"), "close": R(30, "13")},
        {"id": "30F", "title": "The Second Message", "location": "THE HOUSE OF LISTENING — THE INTERPRETATION CHAMBER", "kind": "cutscene", "music": "second_message",
         "open": R(30, "14") + R(30, "15"), "close": []},
    ]},
    # =========================================================================================== MISSION 31
    {"id": "31", "title": "The Boundary That Moved", "region": "The ice shelf — the third boundary", "world": "frostveil",
     "beat": "Assault / set piece / boss / revelation", "chapters": [
        {"id": "31A", "title": "The Changing Coordinates", "location": "THE ICE SHELF", "kind": "cutscene", "start": "fv-camp",
         "music": "changing_coordinates", "open": R(31, "2"), "close": []},
        {"id": "31B", "title": "Surface Assault", "location": "THE ICE SHELF — THE ASCENDANCY PERIMETER", "kind": "core", "amount": 3, "to": "fv-crevasses",
         "label": "Break the Ascendancy perimeter", "music": "surface_assault", "open": [], "close": []},
        {"id": "31C", "title": "The Research Station", "location": "THE ICE SHELF — THE RESEARCH STATION", "kind": "trace", "to": "fv-station",
         "label": "Search the research station", "music": "research_station", "open": [], "close": R(31, "10")},
        {"id": "31D", "title": "Descent into the Cavern", "location": "THE SUBSURFACE CAVERN", "kind": "kills", "amount": 8, "to": "fv-cave",
         "label": "Fight through the boundary's defenders", "music": "cavern_descent", "open": R(31, "12"), "close": []},
        {"id": "31E", "title": "The Anchor Colossus", "location": "THE MOVING STRUCTURE", "kind": "boss",
         "boss": "anchor-colossus", "boss_name": "The Anchor Colossus", "label": "Defeat the Anchor Colossus", "music": "anchor_colossus",
         "open": [], "close": R(31, "17")},
        {"id": "31F", "title": "Inside the Moving Boundary", "location": "INSIDE THE MOVING BOUNDARY", "kind": "cutscene", "music": "original_agreement",
         "open": R(31, "18") + R(31, "19") + R(31, "20"), "close": []},
        {"id": "31G", "title": "The World Beyond", "location": "INSIDE THE MOVING BOUNDARY", "kind": "cutscene", "music": "world_beyond",
         "open": R(31, "21"), "close": []},
    ]},
    # =========================================================================================== MISSION 32
    {"id": "32", "title": "The Signal Beneath the World", "region": "Beneath Thalassia — the Signal Cathedral", "world": "thalassia",
     "beat": "Investigation / descent / boss / NOVA", "chapters": [
        {"id": "32A", "title": "Return to Thalassia", "location": "THALASSIA", "kind": "cutscene", "start": "th-port",
         "music": "signal_beneath", "open": R(32, "2"), "close": []},
        {"id": "32B", "title": "Harbor Investigation", "location": "THALASSIA — THE HARBOR", "kind": "trace", "to": "th-market",
         "label": "Ask the harbor what it heard", "music": "harbor_investigation", "open": [], "close": R(32, "4")},
        {"id": "32C", "title": "The Abyssal Descent", "location": "BENEATH THALASSIA", "kind": "reach", "to": "th-research",
         "label": "Descend beneath the city", "music": "abyssal_descent", "open": [], "radio": R(32, "5"), "close": R(32, "6")},
        {"id": "32D", "title": "The Deepwater Intruders", "location": "BENEATH THALASSIA", "kind": "kills", "amount": 8,
         "label": "Clear the Deepwater Intruders", "music": "deepwater_intruders", "open": [], "close": []},
        {"id": "32E", "title": "The Abyssal Guardian", "location": "BENEATH THALASSIA — THE CATHEDRAL GATE", "kind": "boss",
         "boss": "abyssal-guardian", "boss_name": "The Abyssal Guardian", "label": "Defeat the Abyssal Guardian", "music": "abyssal_guardian",
         "open": [], "close": R(32, "11")},
        {"id": "32F", "title": "The Signal Cathedral", "location": "THE SIGNAL CATHEDRAL", "kind": "cutscene", "music": "signal_cathedral",
         "open": R(32, "12") + R(32, "13") + R(32, "14"), "close": []},
    ]},
    # =========================================================================================== MISSION 33
    {"id": "33", "title": "The City That Remembered", "region": "Neon City", "world": "neon-city",
     "beat": "Defense / investigation / boss", "chapters": [
        {"id": "33A", "title": "Familiar Strangers", "location": "THE CITY", "kind": "cutscene", "start": "terminal:neon",
         "music": "city_remembered", "open": R(33, "2"), "close": []},
        {"id": "33B", "title": "Protect the Residential District", "location": "THE RESIDENTIAL DISTRICT", "kind": "survive", "amount": 70,
         "label": "Protect the residential district", "music": "protect_district", "open": [], "close": []},
        {"id": "33C", "title": "Mara's Discovery", "location": "THE CITY RECORDS OFFICE", "kind": "talk", "who": "MARA", "to": "neon-dealer",
         "label": "Find Mara at the records office", "music": "maras_discovery", "open": [], "close": R(33, "6")},
        {"id": "33D", "title": "The Old Transit Station", "location": "THE OLD TRANSIT STATION", "kind": "reach", "to": "neon-underground",
         "label": "Search the old transit station", "music": "old_transit", "open": [], "close": R(33, "7")},
        {"id": "33E", "title": "The Memory Breaker", "location": "BENEATH THE CITY", "kind": "boss",
         "boss": "memory-breaker", "boss_name": "The Memory Breaker", "label": "Defeat the Memory Breaker", "music": "memory_breaker",
         "open": [], "close": R(33, "12")},
        {"id": "33F", "title": "The Message Left Behind", "location": "THE CITY", "kind": "cutscene", "music": "message_left_behind",
         "open": R(33, "13") + R(33, "14"), "close": []},
    ]},
    # =========================================================================================== MISSION 34
    {"id": "34", "title": "The Beginning Beneath the Beginning", "region": "Beneath the First Seal", "world": "skyhaven",
     "beat": "Descent / defense / boss / the sixth channel", "chapters": [
        {"id": "34A", "title": "Beneath the Known Chamber", "location": "AETHERION — THE MEMORY VAULT", "kind": "cutscene", "start": "sk-abbey",
         "music": "beneath_beginning", "open": R(34, "2"), "close": []},
        {"id": "34B", "title": "The Descent", "location": "BENEATH THE MEMORY VAULT", "kind": "trace", "to": "sk-wind",
         "label": "Pass the three chambers", "music": "unwritten_passage", "open": [], "close": R(34, "6")},
        {"id": "34C", "title": "The Ascendancy Arrives", "location": "THE ORIGINAL CHAMBER", "kind": "kills", "amount": 9,
         "label": "Hold off the Ascendancy and the Original Defenders", "music": "original_defenders", "open": R(34, "8"), "close": []},
        {"id": "34D", "title": "The Original Warden", "location": "THE ORIGINAL CHAMBER", "kind": "boss",
         "boss": "original-warden", "boss_name": "The Original Warden", "label": "Defeat the Original Warden", "music": "original_warden",
         "open": [], "close": R(34, "13")},
        {"id": "34E", "title": "The Original Connection Chamber", "location": "THE ORIGINAL CONNECTION CHAMBER", "kind": "cutscene", "music": "sixth_channel",
         "open": R(34, "14") + R(34, "15") + R(34, "16"), "close": []},
        {"id": "34F", "title": "The Next Warning", "location": "THE ORIGINAL CONNECTION CHAMBER", "kind": "cutscene", "music": "next_warning",
         "open": R(34, "17"), "close": []},
    ]},
    # =========================================================================================== MISSION 35
    {"id": "35", "title": "Something Is Coming Through", "region": "The arrival site", "world": "old-harrow",
     "beat": "Large-scale defense / set piece / boss", "chapters": [
        {"id": "35A", "title": "The Sky Changes", "location": "THE ARRIVAL SITE", "kind": "cutscene", "start": "oh-castle",
         "music": "sky_changes", "open": R(35, "2"), "close": []},
        {"id": "35B", "title": "Establish the Defensive Perimeter", "location": "THE ARRIVAL SITE — THE PERIMETER", "kind": "survive", "amount": 80,
         "label": "Hold the perimeter against the approaching army", "music": "approaching_army", "open": [], "close": []},
        {"id": "35C", "title": "The Falling Fortress", "location": "THE FALLING FORTRESS", "kind": "reach", "to": "oh-cathedral",
         "label": "Get through the falling fortress", "music": "falling_fortress", "open": [], "close": []},
        {"id": "35D", "title": "The Arrival Chamber", "location": "THE ARRIVAL CHAMBER", "kind": "boss",
         "boss": "arrival-sentinel", "boss_name": "The Arrival Sentinel", "label": "Defeat the Arrival Sentinel", "music": "arrival_sentinel",
         "open": R(35, "7"), "close": R(35, "11")},
        {"id": "35E", "title": "The Warning Spreads", "location": "THE ARRIVAL CHAMBER — AND ACROSS THE WORLD", "kind": "cutscene", "music": "warning_spreads",
         "open": R(35, "12") + R(35, "13"), "close": []},
    ]},
    # =========================================================================================== MISSION 36
    {"id": "36", "title": "The World Holds Its Breath", "region": "Aetherion, Thalassia and Frostveil", "world": "skyhaven",
     "beat": "Three fronts / boss / the emergency protocol", "chapters": [
        {"id": "36A", "title": "Three Warnings", "location": "THE ALLIED COMMAND", "kind": "cutscene", "start": "sk-view",
         "music": "holds_breath", "open": R(36, "2"), "close": []},
        {"id": "36B", "title": "Aetherion: The Silent Front", "location": "AETHERION — THE SILENT FRONT", "kind": "trace", "to": "sk-light",
         "label": "Find out why the Silent Front is waiting", "music": "silent_front", "open": [], "close": R(36, "4")},
        {"id": "36C", "title": "Thalassia: The Closed City", "location": "THALASSIA — THE CLOSED CITY", "kind": "hack", "amount": 2,
         "label": "Reach the signal the city is isolating", "music": "closed_city", "open": [], "close": R(36, "5")},
        {"id": "36D", "title": "Frostveil: The Empty Observatory", "location": "FROSTVEIL — THE EMPTY OBSERVATORY", "kind": "core", "amount": 3,
         "label": "Shut down the observatory's protocol nodes", "music": "empty_observatory", "open": [], "close": R(36, "7")},
        {"id": "36E", "title": "The Protocol Enforcer", "location": "THE NETWORK", "kind": "boss",
         "boss": "protocol-enforcer", "boss_name": "The Protocol Enforcer", "label": "Defeat the Protocol Enforcer", "music": "protocol_enforcer",
         "open": [], "close": R(36, "11")},
        {"id": "36F", "title": "The Unregistered Destination", "location": "THE NETWORK", "kind": "cutscene", "music": "unregistered_destination",
         "open": R(36, "12") + R(36, "13"), "close": []},
    ]},
    # =========================================================================================== MISSION 37
    {"id": "37", "title": "The Place Between Worlds", "region": "The Convergence", "world": "shattered-reefs",
     "beat": "Traversal / boss / the Listener", "chapters": [
        {"id": "37A", "title": "The Doorway Without a Door", "location": "THE CONVERGENCE", "kind": "cutscene", "start": "sr-drift",
         "music": "place_between", "open": R(37, "2"), "close": []},
        {"id": "37B", "title": "The Shifting Passage", "location": "THE CONVERGENCE — THE SHIFTING PASSAGE", "kind": "reach", "to": "sr-fracture",
         "label": "Cross the shifting passage", "music": "shifting_passage", "open": [], "close": R(37, "6")},
        {"id": "37C", "title": "The Convergence Hunters", "location": "THE CONVERGENCE", "kind": "kills", "amount": 9,
         "label": "Survive the Convergence Hunters", "music": "convergence_hunters", "open": [], "close": []},
        {"id": "37D", "title": "The Convergence Keeper", "location": "THE CONVERGENCE — THE DIVIDED ARENA", "kind": "boss",
         "boss": "convergence-keeper", "boss_name": "The Convergence Keeper", "label": "Defeat the Convergence Keeper", "music": "convergence_keeper",
         "open": [], "close": []},
        {"id": "37E", "title": "The Chamber of Intersections", "location": "THE CHAMBER OF INTERSECTIONS", "kind": "reach", "to": "sr-vault",
         "label": "Enter the chamber of intersections", "music": "listener_theme", "open": [], "close": R(37, "11") + R(37, "12")},
        {"id": "37F", "title": "The Listener's Warning", "location": "THE CHAMBER OF INTERSECTIONS", "kind": "cutscene", "music": "listener_theme",
         "open": R(37, "13") + R(37, "14"), "close": []},
        {"id": "37G", "title": "The Next Choice", "location": "THE CONVERGENCE", "kind": "cutscene", "music": "next_choice",
         "open": R(37, "15"), "close": []},
    ]},
    # =========================================================================================== MISSION 38
    {"id": "38", "title": "The Memory NOVA Lost", "region": "The Convergence and the Unwritten Observatory", "world": "skyhaven",
     "beat": "Investigation / combat / psychological encounter", "chapters": [
        {"id": "38A", "title": "A Voice Without a Beginning", "location": "THE CONVERGENCE", "kind": "cutscene", "start": "sk-view",
         "music": "memory_nova_lost", "open": R(38, "1", CONV4), "close": []},
        {"id": "38B", "title": "The Rooms That Never Happened", "location": "THE UNWRITTEN OBSERVATORY", "kind": "trace", "to": "sk-abbey",
         "label": "Walk the three chambers", "music": "rooms_never_happened", "open": [], "close": R(38, "10,11,12", CONV4)},
        {"id": "38C", "title": "Ascendancy Intrusion", "location": "THE UNWRITTEN OBSERVATORY — THE MEMORY CHAMBER", "kind": "survive", "amount": 70,
         "label": "Protect the memory chamber", "music": "memory_chamber_defense", "open": R(38, "13", CONV4), "close": []},
        {"id": "38D", "title": "The Archivist of Unwritten Things", "location": "THE UNWRITTEN OBSERVATORY", "kind": "boss",
         "boss": "unwritten-archivist", "boss_name": "The Archivist of Unwritten Things", "label": "Defeat the Archivist of Unwritten Things",
         "music": "unwritten_archivist", "open": [], "close": R(38, "18", CONV4)},
        {"id": "38E", "title": "A Memory Without an Owner", "location": "THE UNWRITTEN OBSERVATORY", "kind": "cutscene", "music": "memory_without_owner",
         "open": R(38, "19", CONV4), "close": []},
    ]},
    # =========================================================================================== MISSION 39
    {"id": "39", "title": "The Sixth Authority", "region": "The Meridian Expanse — the Authority Engine", "world": "wastelands",
     "beat": "Investigation / tactical assault / environmental puzzle", "chapters": [
        {"id": "39A", "title": "A Disagreement Older Than the War", "location": "THE ALLIED COMMAND", "kind": "cutscene", "start": "wl-old-highway",
         "music": "sixth_authority", "open": R(39, "1", CONV4), "close": []},
        {"id": "39B", "title": "The Route That Changes Its Destination", "location": "THE MERIDIAN EXPANSE", "kind": "reach", "to": "wl-crater",
         "label": "Align the Meridian and cross the Expanse", "music": "meridian_expanse", "open": [], "close": []},
        {"id": "39C", "title": "The Authority Engine", "location": "THE AUTHORITY ENGINE", "kind": "hack", "amount": 3, "to": "vault-gate",
         "label": "Pass the three authority trials", "music": "authority_trials", "open": R(39, "6", CONV4), "close": R(39, "11", CONV4)},
        {"id": "39D", "title": "Ascendancy Takes the Engine", "location": "THE AUTHORITY ENGINE — THE CENTRAL CHAMBER", "kind": "kills", "amount": 9,
         "label": "Stop the Ascendancy taking the Engine", "music": "engine_assault", "open": R(39, "12", CONV4), "close": []},
        {"id": "39E", "title": "The Authority Arbiter", "location": "THE AUTHORITY ENGINE — THE CENTRAL CHAMBER", "kind": "boss",
         "boss": "authority-arbiter", "boss_name": "The Authority Arbiter", "label": "Defeat the Authority Arbiter", "music": "authority_arbiter",
         "open": [], "close": R(39, "16", CONV4)},
        {"id": "39F", "title": "The Authority Is Not a Weapon", "location": "THE AUTHORITY ENGINE", "kind": "cutscene", "music": "authority_not_weapon",
         "open": R(39, "17", CONV4), "close": []},
    ]},
    # =========================================================================================== MISSION 40
    {"id": "40", "title": "The Price of an Answer", "region": "Aetherion — beneath the First Seal", "world": "skyhaven",
     "beat": "Character conflict / infiltration / large-scale battle / chapter finale", "chapters": [
        {"id": "40A", "title": "The Keeper's Refusal", "location": "AETHERION", "kind": "cutscene", "start": "sk-view",
         "music": "keepers_refusal", "open": R(40, "1", CONV4), "close": []},
        {"id": "40B", "title": "The First Seal Front Revisited", "location": "THE FIRST SEAL FRONT", "kind": "reach", "to": "sk-light",
         "label": "Return to the First Seal Front", "music": "front_revisited", "open": [], "close": R(40, "3", CONV4)},
        {"id": "40C", "title": "The Reliquary Entrance", "location": "THE KEEPER'S RELIQUARY — THE ENTRANCE", "kind": "survive", "amount": 75,
         "label": "Hold the outer defense", "music": "reliquary_entrance", "open": [], "close": []},
        {"id": "40D", "title": "The Keeper's Reliquary", "location": "THE KEEPER'S RELIQUARY", "kind": "trace", "to": "sk-abbey",
         "label": "Reconstruct the removal", "music": "reliquary", "open": [], "close": R(40, "10,11", CONV4)},
        {"id": "40E", "title": "The Reliquary Warden", "location": "THE KEEPER'S RELIQUARY", "kind": "boss",
         "boss": "reliquary-warden", "boss_name": "The Reliquary Warden", "label": "Defeat the Reliquary Warden", "music": "reliquary_warden",
         "open": [], "close": []},
        {"id": "40F", "title": "Harbinger Arrives", "location": "THE KEEPER'S RELIQUARY", "kind": "boss", "to": "sk-light",
         "boss": "harbinger", "boss_name": "Harbinger", "label": "Face Harbinger in the Reliquary", "music": "harbinger_battle",
         "open": R(40, "20", CONV4), "radio": R(40, "22", CONV4), "close": []},
        {"id": "40G", "title": "The Price of an Answer", "location": "THE KEEPER'S RELIQUARY", "kind": "cutscene", "music": "price_of_answer",
         "open": R(40, "23", CONV4) + T("THE FRACTURE DESCENT — CHAPTER 4 COMPLETE"), "close": []},
    ]},
]

STAGES = {
    "38A": "void", "38B": "memory", "38C": "observatory", "38D": "observatory", "38E": "memory",
    "39A": "command_post", "39B": "desert_road", "39C": "engine", "39D": "engine", "39E": "engine", "39F": "engine",
    "40A": "sanctuary", "40B": "battlefield", "40C": "vault_gate", "40D": "archive", "40E": "archive", "40F": "chamber", "40G": "chamber",
    "26A": "village", "26B": "village", "26C": "falls", "26D": "stones", "26E": "stones", "26F": "stones",
    "27A": "command_post", "27B": "snow_camp", "27C": "observatory", "27D": "archive", "27E": "archive", "27F": "archive",
    "28A": "command_post", "28B": "battlefield", "28C": "engine", "28D": "shaft", "28E": "engine", "28F": "engine",
    "29A": "snow_camp", "29B": "station", "29C": "street_battle", "29D": "village", "29E": "tower", "29F": "tower",
    "30A": "snow_camp", "30B": "observatory", "30C": "observatory", "30D": "lab_red", "30E": "observatory", "30F": "memory",
    "31A": "snow_camp", "31B": "battlefield", "31C": "station", "31D": "ice_cave", "31E": "ice_cave", "31F": "void", "31G": "void",
    "32A": "docks", "32B": "market", "32C": "tubes", "32D": "pool", "32E": "pool", "32F": "chamber",
    "33A": "neon_street", "33B": "street_battle", "33C": "backroom", "33D": "subway", "33E": "subway", "33F": "neon_street",
    "34A": "memory", "34B": "shaft", "34C": "chamber", "34D": "chamber", "34E": "chamber", "34F": "chamber",
    "35A": "battlefield", "35B": "battlefield", "35C": "palace", "35D": "chamber", "35E": "chamber",
    "36A": "command_post", "36B": "battlefield", "36C": "pool", "36D": "observatory", "36E": "void", "36F": "void",
    "37A": "void", "37B": "void", "37C": "void", "37D": "void", "37E": "void", "37F": "memory", "37G": "void",
}
ACTS = {}
# the bosses on the build's campaign hulls (boss.gd BOSSES; never a unique encounter's), under their script names
BOSSES = {'mirebound-listener': 'astravore', 'nameless-regent': 'watcher-sentinel', 'extraction-commander': 'ascendant-construct', 'lightwell-guardian': 'outer-seal-guardian', 'last-address-warden': 'lockdown-warden', 'resonance-collector': 'relay-guardian', 'anchor-colossus': 'colossus', 'abyssal-guardian': 'research-guardian', 'memory-breaker': 'subject-zero', 'original-warden': 'archive-warden', 'arrival-sentinel': 'fracture-guardian', 'protocol-enforcer': 'fracture-commander', 'convergence-keeper': 'outer-seal-guardian', 'unwritten-archivist': 'archive-warden', 'authority-arbiter': 'ascendant-construct', 'reliquary-warden': 'research-guardian'}

# ------------------------------------------------------------------------------------------------ the Canon Bible's edits
# (docs/story/CANON_BIBLE.md, Jan 2 2027; written by Claude on the owner's word): Chapter 4 ends with the Harbinger's
# offer refused and the Harbinger withdrawing into Thalassia, so it can return for the finale (Mission 199). The lines go
# at the end of Mission 40's last scene, before its CHAPTER 4 COMPLETE card, so no earlier line's id moves.
_CANON_40 = (L(HARB, "You will not answer the Signal. Then you will come to me, where the answer began.",
               "I will be waiting beneath Thalassia. Bring my missing piece.")
             + L("MARA", "It is pulling back. All of it. Every construct on the ridge is going into the sea.")
             + L(N, "Thalassia. It is going home.")
             + L(O, "Then that is where this ends."))
for _m in MISSIONS:
    if _m["id"] == "40":
        _last = _m["chapters"][-1]
        _seq = _last["close"] if _last["close"] else _last["open"]
        _cut = len(_seq) - 1 if _seq and _seq[-1][0] == "TERMINAL" else len(_seq)
        _seq[_cut:_cut] = _CANON_40
