"""Chapter 1 — The Awakening, Missions 6–10: the owner's full scripts (Dec 6, docs/story/fracture-descent/
mission-06-the-first-siege.txt, mission-07-beneath-the-ashes.txt, missions-08-10-chapter-1-finale.txt), every spoken line
verbatim and in the script's order. Missions 2–5 are still the earlier screenplays in tools/campaign/aftershock.py until
the owner's new scripts for them arrive.

The cast from Mission 6 (owner, Dec 6: the new cast replaces the old): Lieutenant Mara Voss (MARA; not the Mission 01
neighbour), Sergeant Elias Rook (ROOK), Captain Cole (COLE, dies in Mission 6 and stays dead), Commander Sera Kade (KADE,
from Mission 8), NOVA, the First Keeper (Mission 9 on), the Harbinger.

Each chapter is one of the runner's kinds (scripts/mission/campaign.gd): its scene's lines open it, its objective is
played, its after-lines close it. Two fields the scripts asked for:
  radio  lines called out DURING the objective (the scripts' battlefield dialogue), spoken one by one as the fight goes
  music  the chapter's cue in this mission's own score (scripts/audio/score.gd, data/music/score.json): every mission
         has its own music, every action scene its own cue (owner, Dec 6)
On-screen read-outs (terminal and archive text the scripts show) are TERMINAL lines: captions, never voiced.

The bosses: the Siege Beast and the Harbinger (story bosses, boss.gd STORY), the Research Guardian (Mission 7), the Relay
Guardian (Mission 8), the Outer Seal Guardian (Mission 9). All are campaign bosses, never one-claim unique encounters.
Aetherion (Missions 9–10) is played on Skyhaven's highlands (the abbey is the ancient structure)."""
from common import *

CHAPTER = (1, "The Awakening")

MARA, ROOK, KADE = "MARA", "ROOK", "KADE"
FK = "THE FIRST KEEPER"
TERM = "TERMINAL"
UV = "UNKNOWN VOICE"


def T(*texts):
    """what a screen shows: a caption, not a voice"""
    return [(TERM, t) for t in texts]


MISSIONS = [
    # =========================================================================================== MISSION 6
    {"id": "06", "title": "The First Siege", "region": "Nexus City — Haven-01", "world": "nexus",
     "beat": "Large-scale siege / survival / boss encounters / cinematic story", "chapters": [
        {"id": "06A", "title": "The Alarm", "location": "HAVEN-01 COMMAND CENTER", "kind": "cutscene", "start": "nexus-harbor",
         "music": "siege_alarm",
         "open": L(ROOK, "Western perimeter has confirmed visual contact.")
         + L(COLE, "How far out?")
         + L(ROOK, "Too close.")
         + L(MARA, "Outer sensors are detecting multiple heavy signatures.")
         + L(N, "Warning. Hostile concentration exceeds Haven-01 defensive capacity.")
         + L(COLE, "Can we hold the perimeter?")
         + L(N, "Estimated survival probability is declining.")
         + L(COLE, "That's not an answer.")
         + L(N, "It is the most accurate answer available.")
         + L(COLE, "We knew this was coming. We've got civilians underground, soldiers on the walls, and nowhere left to retreat.")
         + L(COLE, "Today, this shelter does not fall.")
         + L(COLE, "DEFENSIVE POSITIONS! NOW!"),
         "close": []},
        {"id": "06B", "title": "The Outer Wall", "location": "HAVEN-01 — THE WESTERN DEFENSIVE PERIMETER", "kind": "survive", "amount": 75,
         "label": "Defend the outer wall", "music": "siege_wall",
         "open": L(MARA, "Stay close. We don't know what they're bringing.")
         + L(ROOK, "First wave approaching the western road!"),
         "radio": L(ROOK, "Main road! They're pushing through!")
         + L(MARA, "Elevated walkway! I've got movement!")
         + L("SOLDIER", "Generator access is compromised!")
         + L(COLE, "Hold your positions! Don't let them reach the inner gate!"),
         "close": []},
        {"id": "06C", "title": "The Siege Beast", "location": "HAVEN-01 — THE WESTERN ROAD AND THE OUTER WALL", "kind": "boss",
         "boss": "siege-beast", "boss_name": "The Siege Beast", "label": "Stop the Siege Beast", "music": "siege_beast",
         "open": L("SOLDIER", "What the hell is that?")
         + L(N, "Hostile signature exceeds previously recorded biological mass.")
         + L(COLE, "Can we stop it?")
         + L(N, "Unknown.")
         + L(COLE, "Then we'll find out."),
         "radio": L(ROOK, "Those conduits! They're powering its armor!")
         + L(MARA, "Hit them when they expose!")
         + L(COLE, "Close that gate!")
         + L(ROOK, "We can't! The system's offline!")
         + L(COLE, "Then get it online!")
         + L(N, "Internal energy chamber exposed. Recommend concentrated fire.")
         + L(MARA, "That's our opening!"),
         "close": L(ROOK, "That was the heavy unit?")
         + L(MARA, "Looks like it.")
         + L(N, "Warning. Additional hostile signatures detected.")},
        {"id": "06D", "title": "Something Bigger", "location": "HAVEN-01 — BEYOND THE DESTROYED WESTERN WALL", "kind": "cutscene",
         "music": "harbinger_theme",
         "open": L(N, "Unknown entity detected.")
         + L(COLE, "Another one?")
         + L(N, "Classification unavailable.")
         + L(N, "Unknown entity. Energy pattern—")
         + L(N, "That signature...")
         + L(MARA, "What is it?")
         + L(HARB, "You.")
         + L(HARB, "Awake.")
         + L(ROOK, "Did it just speak?")
         + L(COLE, "Everyone fall back to the inner perimeter!"),
         "close": []},
        {"id": "06E", "title": "Harbinger's Assault", "location": "HAVEN-01 — THE INNER PERIMETER", "kind": "survive", "amount": 60,
         "label": "Survive Harbinger's assault", "music": "siege_assault",
         "open": [], "close": []},
        {"id": "06F", "title": "The Inner Gate", "location": "HAVEN-01 — THE INNER GATE", "kind": "kills", "amount": 6,
         "label": "Protect the inner gate", "music": "siege_assault",
         "open": L(ROOK, "Power system is overloaded!")
         + L(MARA, "We need to get the civilians deeper underground!")
         + L(COLE, "Fall back! Everybody inside!"),
         "close": []},
        {"id": "06G", "title": "The Choice", "location": "HAVEN-01 INNER ACCESS CORRIDOR", "kind": "cutscene", "music": "cole_theme",
         "open": T("CRITICAL POWER FAILURE")
         + L(COLE, "How long?")
         + L(ROOK, "Without manual stabilization? Maybe two minutes.")
         + L(MARA, "Then we evacuate the command section.")
         + L(COLE, "We can't leave the inner gate open.")
         + L(MARA, "We'll find another way.")
         + L(ROOK, "Manual control is damaged.")
         + L(MARA, "Then we need to repair it.")
         + L(COLE, "Get the civilians through. I'll stabilize the system.")
         + L(O, "You're coming with us.")
         + L(COLE, "That's an order.")
         + L(O, "Then give me a better one.")
         + L(COLE, "You're starting to sound like an officer.")
         + L(MARA, "Captain, we need to move!")
         + L(COLE, "Get everyone inside."),
         "close": []},
        {"id": "06H", "title": "Captain Cole's Last Stand", "location": "HAVEN-01 INNER ACCESS CORRIDOR", "kind": "survive", "amount": 50,
         "label": "Keep the evacuation route open", "music": "cole_last_stand",
         "open": [],
         "radio": L(COLE, "How many left?")
         + L(MARA, "Last group is moving!")
         + L(COLE, "Then get them out!"),
         "close": L(O, "Captain, we're not leaving you.")
         + L(COLE, "Listen to me.")
         + L(COLE, "Those people down there? They're not soldiers. They're not fighters. They didn't choose this.")
         + L(COLE, "They deserve a chance to see tomorrow.")
         + L(O, "There's another way!")
         + L(COLE, "Maybe.")
         + L(COLE, "But not today.")
         + L(COLE, "Voss! That's an order!")
         + L(COLE, "Take care of them.")
         + L(COLE, "And don't let this place become the reason you forget who you are.")
         + L(N, "Captain Cole's life-signature is no longer detectable.")
         + L(MARA, "He got them through.")
         + L(MARA, "He got everyone through.")},
        {"id": "06I", "title": "The Signal Beneath the Siege", "location": "LOWER HAVEN-01 — THE UNREGISTERED LEVELS", "kind": "trace",
         "label": "Investigate the hidden facility", "music": "genesis_mystery",
         "open": L(N, "Anomalous energy signature detected beneath the shelter.")
         + L(ROOK, "How far down?")
         + L(N, "Approximately four levels below the current command structure.")
         + L(MARA, "There's nothing beneath us on the facility plans.")
         + L(N, "That statement is incorrect.")
         + L(N, "An unregistered structure exists below Haven-01.")
         + L(N, "Unknown architecture detected.")
         + L(MARA, "Can you identify it?")
         + L(N, "Negative."),
         "close": L("RESEARCHER", "Containment report. Subject Six remains unresponsive to conventional communication.")
         + L("RESEARCHER", "Neural activity has increased since the latest energy exposure.")
         + L("SECOND RESEARCHER", "Do we know what it is?")
         + L("RESEARCHER", "No.")
         + L("SECOND RESEARCHER", "Then why are we keeping it here?")
         + L("RESEARCHER", "Because it responded.")
         + T("SUBJECT SIX", "PROJECT STATUS: CLASSIFICATION WITHHELD", "CONNECTION STATUS: UNKNOWN", "ORIGIN: UNCONFIRMED")
         + L(N, "Accessing archive...")
         + L(MARA, "That's the same signal.")
         + L(ROOK, "Then this place was connected to the Fracture before it happened.")
         + L(N, "Archive contains information that conflicts with my current operational records.")
         + L(O, "What does that mean?")
         + L(N, "I do not know.")
         + T("SUBJECT SIX — GENESIS")},
        {"id": "06J", "title": "Something Has Changed", "location": "HAVEN-01 — AFTER THE SIEGE", "kind": "cutscene", "music": "cole_theme",
         "open": L(MARA, "We held the shelter.")
         + L(MARA, "But I don't think we understand what we're fighting.")
         + L(ROOK, "Found this near the command station.")
         + L(ROOK, "He'd want you to have it.")
         + L(N, "Additional archive data has been detected.")
         + L(N, "The signal appears to be connected to the Subject Six archive.")
         + L(MARA, "Then that's where we're going."),
         "close": []},
    ]},
    # =========================================================================================== MISSION 7
    {"id": "07", "title": "Beneath the Ashes", "region": "Nexus City — the eastern district", "world": "nexus",
     "beat": "Investigation / exploration / combat / discovery", "chapters": [
        {"id": "07A", "title": "After the Storm", "location": "HAVEN-01 MEMORIAL", "kind": "talk", "who": "MARA", "start": "nexus-harbor",
         "to": "nexus-harbor", "label": "Find Mara at the memorial", "music": "memorial",
         "open": [],
         "close": L(MARA, "Couldn't sleep either?")
         + L(MARA, "He used to tell us that surviving the mission wasn't the same as winning it.")
         + L(MARA, "I hated that saying.")
         + L(O, "He got everyone out.")
         + L(MARA, "Yeah.")
         + L(MARA, "And now he's gone.")
         + L(ROOK, "Sorry to interrupt.")
         + L(ROOK, "We've got something.")
         + L(ROOK, "The signal from the lower facility is active again.")
         + L(N, "Additional energy activity detected beneath the eastern district.")
         + L(MARA, "Connected to Subject Six?")
         + L(N, "Probability of connection: elevated.")
         + L(ROOK, "Then we find out what they were hiding.")
         + L(MARA, "Let's finish what Cole started.")},
        {"id": "07B", "title": "Into the Eastern District", "location": "EASTERN NEXUS CITY", "kind": "reach", "to": "nexus-mall",
         "label": "Reach the eastern district", "music": "eastern_district",
         "open": L(ROOK, "Command says the shelter's stable for now.")
         + L(MARA, "For now.")
         + L(ROOK, "You're going to have to stop saying that.")
         + L(MARA, "Give me a reason.")
         + L(ROOK, "Fair enough.")
         + L(N, "Approaching the eastern district. Signal strength increasing.")
         + L(O, "Can you identify its source?")
         + L(N, "Not yet. The signal is being transmitted through multiple subterranean relay points.")
         + L(MARA, "Meaning?")
         + L(N, "Meaning the source is likely connected to a larger network."),
         "close": []},
        {"id": "07C", "title": "The Forgotten Entrance", "location": "EASTERN TRANSIT MAINTENANCE STATION", "kind": "trace", "start": "terminal:nexus",
         "label": "Restore underground access", "music": "eastern_district", "open": [], "close": []},
        {"id": "07D", "title": "Underground Ambush", "location": "EASTERN TRANSIT MAINTENANCE STATION", "kind": "kills", "amount": 7,
         "label": "Fight off the ambush", "music": "ambush",
         "open": L(MARA, "Contact!")
         + L(ROOK, "They're coming out of the walls!"),
         "close": L(N, "Structural composition differs from the upper facility.")
         + L(ROOK, "How old is this place?")
         + L(N, "Unable to determine.")
         + L(MARA, "That's becoming your favorite answer.")},
        {"id": "07E", "title": "The Research Complex", "location": "SUBTERRANEAN RESEARCH COMPLEX", "kind": "trace",
         "label": "Search the three research sectors", "music": "genesis_mystery",
         "open": T("ACCESS RESTRICTED — GENESIS PROJECT")
         + L(N, "Archive integrity compromised.")
         + L(O, "Can you recover it?")
         + L(N, "Partial recovery possible.")
         + L("RESEARCHER", "Day 184. Subject Six continues to respond to energy exposure.")
         + L("SECOND RESEARCHER", "Is it conscious?")
         + L("RESEARCHER", "We believe so.")
         + L("SECOND RESEARCHER", "Then why does it never communicate?")
         + L("RESEARCHER", "Because we may not understand what communication looks like."),
         "close": L(MARA, "Whatever they were keeping here isn't here anymore.")
         + L(ROOK, "How long has it been gone?")
         + L(N, "Unable to determine. However, the damage indicates a release from within.")
         + L("RESEARCHER", "Containment stability is deteriorating.")
         + L(UV, "You're still trying to contain it?")
         + L("RESEARCHER", "We don't have another option.")
         + L(UV, "You never understood what you were dealing with.")
         + T("SUBJECT SIX — GENESIS")
         + L(MARA, "That's the same pattern.")
         + L(N, "Confirmed.")
         + L(ROOK, "Why would your systems recognize it?")
         + L(N, "I do not have a complete explanation.")
         + T("OBSERVATION STATUS: INTERRUPTED", "SUBJECT RESPONSE: DETECTED")},
        {"id": "07F", "title": "Security Lockdown", "location": "SUBTERRANEAN RESEARCH COMPLEX — LABORATORY CORRIDOR", "kind": "hack", "amount": 30,
         "label": "Hold the corridor while Mara disables the turrets", "music": "lockdown",
         "open": L(ROOK, "Tell me that was a generator.")
         + L(N, "It was not."),
         "radio": L(ROOK, "Keep them busy!")
         + L(MARA, "Working on it!")
         + L(ROOK, "Work faster!"),
         "close": []},
        {"id": "07G", "title": "The Guardian Below", "location": "CENTRAL RESEARCH CHAMBER", "kind": "boss",
         "boss": "research-guardian", "boss_name": "The Research Guardian", "label": "Destroy the Research Guardian", "music": "research_guardian",
         "open": L(UV, "Unauthorized access.")
         + L(N, "Defensive entity detected.")
         + L(ROOK, "Another boss?")
         + L(N, "Classification: Research Guardian."),
         "radio": L(MARA, "Those conduits are feeding its shield!")
         + L(ROOK, "Then let's cut them off!")
         + L(N, "Guardian attack pattern adapting.")
         + L(O, "Can you predict it?")
         + L(N, "Partially.")
         + L(MARA, "Partially is better than nothing!"),
         "close": []},
        {"id": "07H", "title": "The Missing Researchers", "location": "CENTRAL RESEARCH CHAMBER — THE ARCHIVE", "kind": "cutscene", "music": "genesis_mystery",
         "open": L(N, "Archive access restored.")
         + T("STATUS: UNCONFIRMED", "PROJECT DIRECTOR — LOCATION UNKNOWN", "SUBJECT SIX — STATUS: REMOVED")
         + L(MARA, "Removed?")
         + L(ROOK, "That doesn't sound like a containment failure.")
         + L("RESEARCH DIRECTOR", "If this recording is recovered, the facility is no longer secure.")
         + L("RESEARCH DIRECTOR", "Genesis was never supposed to become active.")
         + L("UNKNOWN RESEARCHER", "Then why did it respond?")
         + L("RESEARCH DIRECTOR", "Because we made contact.")
         + L("UNKNOWN RESEARCHER", "With what?")
         + L("RESEARCH DIRECTOR", "Something that was already waiting.")
         + T("PROJECT GENESIS — ACCESS KEY REQUIRED")
         + L(N, "Access denied.")
         + L(O, "Can you bypass it?")
         + L(N, "Negative. The archive requires an authorization key.")
         + L(MARA, "Then we find whoever had access.")
         + L(ROOK, "Assuming they're still alive.")
         + L(N, "Unexpected connection detected.")
         + L(MARA, "NOVA?")
         + L(N, "Connection attempt originating from the research network.")
         + L(UV, "Recognition confirmed.")
         + L(UV, "You're not supposed to be here.")
         + L(O, "Who are you?")
         + L(UV, "That question should be directed toward the one traveling with you.")
         + L(N, "Connection severed.")
         + L(ROOK, "Did it just talk to you?")
         + L(N, "Affirmative.")
         + L(MARA, "What did it want?")
         + L(N, "Unknown.")
         + T("GENESIS PROJECT — SECONDARY ARCHIVE")
         + L(N, "Warning. Hostile entity approaching."),
         "close": []},
        {"id": "07I", "title": "Escape the Facility", "location": "SUBTERRANEAN RESEARCH COMPLEX — THE MAINTENANCE ROUTE", "kind": "kills", "amount": 5,
         "label": "Fight your way to the surface", "music": "facility_escape",
         "open": [],
         "close": L(ROOK, "Everyone still alive?")
         + L(MARA, "Unfortunately for you.")
         + L(ROOK, "Good. Thought I'd have to start liking you.")
         + L(N, "Recovered archive data secured.")
         + L(O, "What did we find?")
         + L(N, "Information concerning Project Genesis.")
         + L(O, "And?")
         + L(N, "Insufficient information to establish its complete purpose.")},
        {"id": "07J", "title": "The Ashes Remember", "location": "EASTERN NEXUS CITY — NIGHT", "kind": "cutscene", "music": "ashes_remember",
         "open": L(MARA, "We went looking for answers.")
         + L(ROOK, "And found more questions.")
         + L(MARA, "At least we know this wasn't random.")
         + L(N, "Additional information recovered.")
         + T("GENESIS — EASTERN DISTRICT", "ASCENDANCY — UNKNOWN LOCATION", "RELAY NETWORK — LOCATION UNCONFIRMED")
         + L(O, "How many facilities are there?")
         + L(N, "Unable to determine.")
         + T("SECONDARY RELAY ACTIVATED")
         + L(UV, "Genesis has been disturbed.")
         + L(UV, "Then the others will know."),
         "close": []},
    ]},
    # =========================================================================================== MISSION 8
    {"id": "08", "title": "The Broken Alliance", "region": "Nexus City — the eastern district", "world": "nexus",
     "beat": "Faction encounter / investigation / alliance negotiation / boss battle", "chapters": [
        {"id": "08A", "title": "The Unwanted Visitors", "location": "HAVEN-01 COMMAND CENTER", "kind": "cutscene", "start": "nexus-harbor",
         "music": "command_tension",
         "open": L("UNKNOWN TRANSMISSION", "To whoever is monitoring this frequency: stop approaching the eastern relay.")
         + L(ROOK, "That's new.")
         + L(MARA, "Can you trace it?")
         + L(N, "Signal originates from the eastern district. Source appears to be a mobile military transmitter.")
         + L("UNKNOWN TRANSMISSION", "We know what you're looking for. You do not understand what you're about to activate.")
         + L(O, "Who is this?")
         + L("UNKNOWN TRANSMISSION", "Someone who has already lost enough people to this.")
         + L(MARA, "We need answers. They may have some.")
         + L(ROOK, "Or they may be setting a trap.")
         + L(N, "Both possibilities remain viable."),
         "close": []},
        {"id": "08B", "title": "A City Divided", "location": "EASTERN NEXUS CITY — THE FORTIFIED DISTRICT", "kind": "reach", "to": "nexus-mall",
         "label": "Deploy to the eastern district", "music": "command_tension",
         "open": L(ROOK, "They've built a perimeter.")
         + L(MARA, "People don't build one that size unless they're expecting trouble."),
         "close": []},
        {"id": "08C", "title": "Commander Kade", "location": "EASTERN DISTRICT OPERATIONS BUILDING", "kind": "talk", "who": "KADE", "to": "nexus-mall",
         "label": "Speak with the checkpoint's commander", "music": "kade_theme",
         "open": [],
         "close": L(KADE, "You brought the signal with you.")
         + L(MARA, "We brought questions.")
         + L(KADE, "Questions get people killed down here.")
         + L(O, "Then tell us what you know.")
         + L(KADE, "We found this place before your people did. Our scouts entered it. Three never came back.")
         + L(ROOK, "What happened to them?")
         + L(KADE, "Something inside woke up.")
         + L(KADE, "We've kept the entrance sealed ever since.")
         + L(N, "That symbol is associated with the Ascendancy network.")
         + L(KADE, "Your machine knows the name.")
         + L(N, "Affirmative.")
         + L(KADE, "Then perhaps we have a reason to cooperate.")},
        {"id": "08D", "title": "The Missing Patrol", "location": "UNDERGROUND MILITARY TRANSIT NETWORK", "kind": "trace", "start": "terminal:nexus",
         "label": "Locate the missing patrol", "music": "tunnel_search",
         "open": [],
         "close": L("MISSING SOLDIER", "Don't go farther in.")
         + L(MARA, "What happened?")
         + L("MISSING SOLDIER", "The machines started moving. Then the walls lit up. Something knew we were there.")
         + L(ROOK, "Contact!")},
        {"id": "08E", "title": "Tunnel Pursuit", "location": "UNDERGROUND MILITARY TRANSIT NETWORK", "kind": "survive", "amount": 50,
         "label": "Fight your way back to the maintenance lift", "music": "tunnel_pursuit", "open": [], "close": []},
        {"id": "08F", "title": "The Relay Complex", "location": "ASCENDANCY RELAY FACILITY — THE SEALED ENTRANCE", "kind": "reach", "to": "aqua-shipyard",
         "label": "Reach the relay complex", "music": "relay_discovery",
         "open": [],
         "close": L(N, "Ascendancy network detected.")
         + L(ROOK, "That's convenient.")
         + L(MARA, "Or dangerous.")
         + T("ASCENDANCY NETWORK — RELAY STATUS: DORMANT")
         + L(N, "Relay activation sequence available.")
         + L(KADE, "Don't touch anything.")
         + T("UNAUTHORIZED ACCESS DETECTED.")},
        {"id": "08G", "title": "Relay Guardian", "location": "ASCENDANCY RELAY CHAMBER", "kind": "boss",
         "boss": "relay-guardian", "boss_name": "The Relay Guardian", "label": "Destroy the Relay Guardian", "music": "relay_guardian",
         "open": [],
         "radio": L(N, "Energy anchors sustain its defensive field.")
         + L(MARA, "Then we take them out!")
         + L(KADE, "Your machine opened this place!")
         + L(O, "And we're trying to stop it from tearing itself apart!")
         + L(N, "Core instability detected. Concentrate fire."),
         "close": []},
        {"id": "08H", "title": "The Broken Alliance", "location": "ASCENDANCY RELAY CHAMBER — THE CENTRAL CONSOLE", "kind": "cutscene", "music": "relay_discovery",
         "open": L(KADE, "How many of these things are connected?")
         + L(N, "Unknown. The relay network extends beyond this district.")
         + T("ASCENDANCY — OUTER NETWORK CONNECTION AVAILABLE")
         + L(KADE, "Your people want to use this network.")
         + L(MARA, "We want to understand it.")
         + L(KADE, "That's what everyone says before they decide other lives are expendable.")
         + L(KADE, "I'll give you access to the relay. But I won't promise that we'll follow you.")
         + L(O, "We aren't asking you to."),
         "close": []},
        {"id": "08I", "title": "Aetherion", "location": "ASCENDANCY RELAY CHAMBER — THE PLANETARY MAP", "kind": "cutscene", "music": "aetherion_reveal",
         "open": T("AETHERION", "FIRST KEEPER — SIGNAL DETECTED")
         + L(N, "Connection established.")
         + L(UV, "You have reached the outer threshold.")
         + L(O, "Who are you?")
         + L(UV, "The question is not who I am.")
         + L(UV, "The question is whether you are ready to know who has been watching.")
         + L(KADE, "Whatever is waiting in Aetherion, don't assume it wants to help you."),
         "close": []},
    ]},
    # =========================================================================================== MISSION 9
    {"id": "09", "title": "The Five", "region": "Aetherion", "world": "skyhaven",
     "beat": "Expedition / mystery / ancient network / boss encounter", "chapters": [
        {"id": "09A", "title": "The Journey to Aetherion", "location": "ABOARD THE TRANSPORT — APPROACHING AETHERION", "kind": "cutscene", "start": "sk-airport",
         "music": "aetherion_arrival",
         "open": L(ROOK, "That place doesn't look like anything in the city.")
         + L(MARA, "It doesn't look like anything I've seen.")
         + L(N, "Regional architecture predates known Nexus City construction records.")
         + L(O, "How old?")
         + L(N, "Unable to determine.")
         + L(MARA, "Something knows we're here."),
         "close": []},
        {"id": "09B", "title": "The Outer Threshold", "location": "AETHERION ARRIVAL BASIN", "kind": "kills", "amount": 6, "to": "sk-abbey",
         "label": "Defeat the Threshold Defenders", "music": "threshold_defenders", "open": [], "close": []},
        {"id": "09C", "title": "The First Keeper", "location": "HALL OF THE THRESHOLD", "kind": "reach", "to": "sk-abbey",
         "label": "Reach the ancient structure", "music": "first_keeper",
         "open": [],
         "close": L(FK, "You have crossed the threshold.")
         + L(MARA, "Who are you?")
         + L(FK, "The one who remains.")
         + L(ROOK, "That's not much of an introduction.")
         + L(FK, "And you carry a voice that should not have returned.")
         + L(N, "Identity recognition unavailable.")
         + L(O, "You know NOVA?")
         + L(FK, "I know the pattern.")
         + L(FK, "You have awakened something that was meant to remain silent.")},
        {"id": "09D", "title": "The Five", "location": "HALL OF THE THRESHOLD — THE CENTRAL PROJECTION", "kind": "cutscene", "music": "five_motif",
         "open": L(FK, "There were Five.")
         + L(MARA, "Five what?")
         + L(FK, "Keepers of the balance. Guardians of the boundaries. Witnesses to the beginning.")
         + L(FK, "They were not kings. They were not gods. They were entrusted with a responsibility.")
         + L(O, "What responsibility?")
         + L(FK, "To keep the boundaries between worlds from collapsing.")
         + L(FK, "One boundary is failing.")
         + L(ROOK, "Is that what caused the Fracture?")
         + L(FK, "The Fracture is not the whole cause. It is the consequence of a much greater failure.")
         + L(MARA, "Who broke it?")
         + L(FK, "That answer is not yet yours to carry."),
         "close": []},
        {"id": "09E", "title": "The Resonance Bridge", "location": "AETHERION — THE FIRST TRIAL", "kind": "trace", "to": "sk-wind",
         "label": "Align the resonance bridge", "music": "aetherion_trials",
         "open": L(N, "These systems respond to your energy signature.")
         + L(O, "Why?")
         + L(N, "Unknown."),
         "close": []},
        {"id": "09F", "title": "The Broken Passage", "location": "AETHERION — THE THIRD TRIAL", "kind": "hack", "amount": 30,
         "label": "Hold the passage and bring down its shield generator", "music": "broken_passage", "open": [], "close": []},
        {"id": "09G", "title": "The Outer Seal Guardian", "location": "OUTER SEAL CHAMBER", "kind": "boss", "to": "sk-light",
         "boss": "outer-seal-guardian", "boss_name": "The Outer Seal Guardian", "label": "Defeat the Outer Seal Guardian", "music": "outer_seal_guardian",
         "open": L(FK, "Beyond this chamber lies the boundary.")
         + L(O, "Then let us through.")
         + L(FK, "Not until you understand what protects it."),
         "radio": L(N, "Those structures maintain the Guardian's outer configuration.")
         + L(MARA, "Then bring them down!"),
         "close": []},
        {"id": "09H", "title": "The Warning of the First Keeper", "location": "AETHERION — THE FIRST SEAL", "kind": "cutscene", "music": "first_seal",
         "open": L(FK, "You have passed the guardian.")
         + L(O, "Now tell us how to repair the seal.")
         + L(FK, "Repair is not the same as restoration.")
         + L(MARA, "Explain.")
         + L(FK, "The boundary has been weakened from beyond its limits. Something has been pressing against it.")
         + L(ROOK, "Harbinger?")
         + L(FK, "That name belongs to the approaching war.")
         + L(O, "What do we need?")
         + L(FK, "The First Seal must be secured. Its anchor must be restored. But the route is no longer safe.")
         + L(FK, "An enemy force is approaching the seal. You must reach it before they do."),
         "close": []},
        {"id": "09I", "title": "The First War Approaches", "location": "AETHERION — THE VALLEY", "kind": "cutscene", "music": "harbinger_theme",
         "open": L(HARB, "You have reached the boundary.")
         + L(HARB, "You were warned not to awaken it.")
         + L(O, "What happens if the seal breaks?")
         + L(HARB, "Then you will understand why the Five failed."),
         "close": []},
    ]},
    # =========================================================================================== MISSION 10
    {"id": "10", "title": "The First War", "region": "Aetherion — the First Seal Front", "world": "skyhaven",
     "beat": "Large-scale offensive / multi-stage combat / major boss / campaign finale", "chapters": [
        {"id": "10A", "title": "Before the Offensive", "location": "AETHERION FORWARD COMMAND", "kind": "cutscene", "start": "sk-view",
         "music": "first_war",
         "open": L(KADE, "I've seen the formation. You weren't exaggerating.")
         + L(ROOK, "We rarely exaggerate.")
         + L(MARA, "That's not true.")
         + L(KADE, "My people will hold the eastern approach. Your team takes the central route.")
         + L(O, "And if the enemy reaches the seal?")
         + L(KADE, "Then none of us leave this valley.")
         + L(FK, "The boundary must be secured.")
         + L(MARA, "We're aware.")
         + L(FK, "Then understand this: the enemy will not surrender the path.")
         + L(FK, "Your actions here will be remembered.")
         + L(N, "Hostile formation advancing. Estimated engagement imminent."),
         "close": []},
        {"id": "10B", "title": "Break the Front Line", "location": "FIRST SEAL VALLEY", "kind": "core", "amount": 3,
         "label": "Destroy the enemy forward defenses", "music": "front_line", "open": [], "close": []},
        {"id": "10C", "title": "The Siege Infrastructure", "location": "FIRST SEAL VALLEY — THE FRACTURE ANCHORS", "kind": "core", "amount": 3,
         "label": "Destroy the Fracture anchors", "music": "anchors",
         "open": [],
         "close": L(N, "Fracture energy concentration declining.")
         + L(MARA, "Are we winning?")
         + L(N, "Current battlefield conditions have improved.")
         + L(ROOK, "I'll take that as a yes.")},
        {"id": "10D", "title": "The Broken Causeway", "location": "THE BROKEN CAUSEWAY", "kind": "kills", "amount": 9,
         "label": "Clear the Broken Causeway", "music": "causeway", "open": [], "close": []},
        {"id": "10E", "title": "Harbinger", "location": "THE FIRST SEAL GATE", "kind": "boss", "to": "sk-light",
         "boss": "harbinger", "boss_name": "Harbinger", "label": "Face Harbinger", "music": "harbinger_battle",
         "open": L(HARB, "You continue to mistake survival for victory.")
         + L(O, "Then tell me what victory looks like.")
         + L(HARB, "You will not live long enough to recognize it."),
         "radio": L(HARB, "That response...")
         + L(N, "Unknown energy interaction detected.")
         + L(HARB, "You are not what you were meant to be.")
         + L(MARA, "The whole arena is changing!")
         + L(ROOK, "Then keep moving!")
         + L(HARB, "Found you.")
         + L(N, "Unauthorized connection attempt.")
         + L(HARB, "You should have remained silent.")
         + L(N, "Signal match—"),
         "close": L(FK, "Enough.")
         + L(HARB, "You still believe this can be preserved?")
         + L(FK, "It must be.")
         + L(HARB, "Then let them witness what preservation costs.")
         + L(N, "Harbinger signature no longer present.")
         + L(MARA, "Did we kill it?")
         + L(N, "Unable to confirm.")
         + L(ROOK, "Of course.")
         + L(FK, "The enemy has been driven from the outer boundary.")
         + L(O, "Then secure it.")
         + L(FK, "The seal must be anchored.")},
        {"id": "10F", "title": "The First Seal", "location": "AETHERION — THE FIRST SEAL", "kind": "trace", "to": "sk-light",
         "label": "Activate the three anchor points", "music": "seal_restoration", "open": [], "close": []},
        {"id": "10G", "title": "The Cost of Victory", "location": "AETHERION — THE FIRST SEAL", "kind": "cutscene", "music": "seal_restoration",
         "open": L(KADE, "My people are still standing.")
         + L(O, "So are we.")
         + L(KADE, "Then perhaps we can work together again.")
         + L(MARA, "Cole would have wanted to see this.")
         + L(ROOK, "He would've complained about the damage.")
         + L(MARA, "He would've complained about everything.")
         + L(FK, "The First Seal has been secured.")
         + L(O, "What happens now?")
         + L(FK, "Now the others will know.")
         + L(MARA, "The Five?")
         + L(FK, "Yes.")
         + L(FK, "Your victory has not ended the conflict. It has announced your presence."),
         "close": []},
        {"id": "10H", "title": "The War Has Begun", "location": "AETHERION — AND FAR BEYOND", "kind": "cutscene", "music": "chapter_finale",
         "open": L(N, "Multiple network responses detected.")
         + L(O, "From the Five?")
         + L(N, "Source identification incomplete.")
         + L(UV, "The first boundary has been restored.")
         + L(UV, "Then the war has begun.")
         + T("THE FRACTURE DESCENT — CHAPTER 1 COMPLETE"),
         "close": []},
    ]},
]

STAGES = {
    "06A": "command_post", "06B": "haven", "06C": "haven", "06D": "battlefield", "06E": "haven", "06F": "corridor",
    "06G": "corridor", "06H": "corridor", "06I": "lab", "06J": "command_post",
    "07A": "haven", "07B": "street", "07C": "subway", "07D": "subway", "07E": "lab", "07F": "lab_red", "07G": "chamber",
    "07H": "chamber", "07I": "lab_red", "07J": "street",
    "08A": "command_post", "08B": "street", "08C": "hq_hall", "08D": "subway", "08E": "subway", "08F": "vault_gate",
    "08G": "chamber", "08H": "chamber", "08I": "map_room",
    "09A": "transport", "09B": "sanctuary", "09C": "sanctuary", "09D": "sanctuary", "09E": "sanctuary", "09F": "sanctuary",
    "09G": "sanctuary", "09H": "sanctuary", "09I": "sanctuary",
    "10A": "command_post", "10B": "street_battle", "10C": "street_battle", "10D": "street_battle", "10E": "sanctuary",
    "10F": "sanctuary", "10G": "sanctuary", "10H": "sanctuary",
}
ACTS = {}
BOSSES = {"research-guardian": "research-guardian", "relay-guardian": "relay-guardian", "outer-seal-guardian": "outer-seal-guardian"}
