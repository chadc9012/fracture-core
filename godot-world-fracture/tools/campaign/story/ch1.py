"""Chapter 1 — The Awakening, Missions 2–10: the owner's full scripts (Dec 6, docs/story/fracture-descent/:
chat-2-expand-storyline-integration.txt for Missions 2–4, conv-2-missions-01-05.txt for Mission 5, mission-06-the-first-siege.txt, mission-07-beneath-the-ashes.txt,
missions-08-10-chapter-1-finale.txt), every spoken line verbatim and in the script's order. Mission 1 is Mission 01
(scripts/mission/mission_01.gd). Mission 5 from the owner's conversation (conv-2-missions-01-05.txt).

The cast (owner, Dec 6: the new cast replaces the old): Captain Cole (COLE, met at Haven-01 in Mission 2, dies in
Mission 6 and stays dead), Lieutenant Mara Voss (MARA; not the Mission 01 neighbour) and Sergeant Elias Rook (ROOK), both
from Mission 3, Commander Sera Kade (KADE, from Mission 8), NOVA, the First Keeper (Mission 9 on), the Harbinger.

Each chapter is one of the runner's kinds (scripts/mission/campaign.gd): its scene's lines open it, its objective is
played, its after-lines close it. Two fields the scripts asked for:
  radio  lines called out DURING the objective (the scripts' battlefield dialogue), spoken one by one as the fight goes
  music  the chapter's cue in this mission's own score (scripts/audio/score.gd, data/music/score.json): every mission
         has its own music, every action scene its own cue (owner, Dec 6)
On-screen read-outs (terminal and archive text the scripts show) are TERMINAL lines.

The bosses, all campaign bosses (never one-claim unique encounters): Mission 2's heavy attacker (the Fracture
Executioner's hull), the Watcher Sentinel (Mission 3), the Fracture Guardian (Mission 4), the Siege Beast and the
Harbinger (Mission 6), the Research Guardian (Mission 7), the Relay Guardian (Mission 8), the Outer Seal Guardian
(Mission 9). Aetherion (Missions 9–10) is played on Skyhaven's highlands (the abbey is the ancient structure)."""
from common import *

CHAPTER = (1, "The Awakening")

MARA, ROOK, KADE = "MARA", "ROOK", "KADE"
FK = "THE FIRST KEEPER"
TERM = "TERMINAL"
UV = "UNKNOWN VOICE"
# Missions 2–4's people
SURV, OFF, OFF2, MILOFF, WOMAN = "SURVIVOR", "OFFICER", "SECOND OFFICER", "MILITARY OFFICER", "WOMAN"
TECH, UCMD, TRANSPORT, UMIL = "RECORDED TECHNICIAN", "UNKNOWN COMMANDER", "TRANSPORT SYSTEM", "UNKNOWN MILITARY VOICE"
DIR, FSYS = "FACILITY DIRECTOR", "FACILITY SYSTEM"
VOL, MEDO, TECHN, EBC = "VOLUNTEER", "MEDICAL OFFICER", "TECHNICIAN", "EMERGENCY BROADCAST"


def T(*texts):
    """what a screen shows: a caption, not a voice"""
    return [(TERM, t) for t in texts]


MISSIONS = [
    # =========================================================================================== MISSION 2
    {"id": "02", "title": "No Way Back", "region": "Nexus City — the transit network and Haven-01", "world": "nexus",
     "beat": "Survival / rescue / first major combat operation", "chapters": [
        {"id": "02A", "title": "The Stalled Transport", "location": "NEXUS CITY — UNDERGROUND TRANSIT NETWORK", "kind": "cutscene",
         "start": "terminal:nexus", "music": "stalled_transport",
         "open": L(O, "How far are we from the surface?")
         + L(N, "Approximately six hundred meters.")
         + L(O, "And where are we going?")
         + L(N, "An emergency evacuation center. Its last broadcast identified it as a protected civilian location.")
         + L(O, "Last broadcast?")
         + L(N, "That was seventeen minutes ago.")
         + L(O, "Why didn't you say that?")
         + L(N, "Because I was attempting to establish whether the signal was still valid.")
         + L(TRANSPORT, "WARNING. TRACK OBSTRUCTION DETECTED.")
         + L(SURV, "What's happening?")
         + L(N, "Something is moving through the tunnel."),
         "close": []},
        {"id": "02B", "title": "Restore the Transport", "location": "THE MAINTENANCE TRANSPORT — REAR CARRIAGE", "kind": "hack", "amount": 2,
         "label": "Reroute auxiliary power and release the emergency door", "music": "stalled_transport",
         "open": L(SURV, "Help me! I can't move my leg!")
         + L(O, "Did you see that?")
         + L(SURV, "See what?")
         + L(N, "Your energy output increased.")
         + L(O, "Can you stop talking like I'm a science experiment?")
         + L(N, "I'm trying to understand what happened to you.")
         + L(O, "Get in line."),
         "close": []},
        {"id": "02C", "title": "The Abandoned Maintenance Tunnel", "location": "THE MAINTENANCE PASSAGE", "kind": "trace",
         "label": "Lead the survivors to the maintenance access point", "music": "maintenance_tunnel",
         "open": L(N, "There's an active signal beyond this passage.")
         + L(O, "Emergency services?")
         + L(N, "Possibly.")
         + L(O, "Possibly isn't good enough.")
         + L(N, "It's better than having no signal."),
         "close": L(N, "These structures are responding to something.")
         + L(O, "Something like what?")
         + L(N, "I don't know. But they weren't here before.")
         + L(TECH, "Maintenance log, 06:42. We're getting another power fluctuation from the lower access network. That's the third one this week. Control says it's a sensor problem, but the readings don't look electrical.",
             "There's something wrong with the space down here. I know how that sounds. I'm just saying somebody needs to come look at it.")},
        {"id": "02D", "title": "First Organized Resistance", "location": "UNDERGROUND TRANSIT JUNCTION — THE BARRICADE", "kind": "survive", "amount": 60,
         "label": "Help secure the evacuation junction", "music": "junction_defense",
         "open": L(OFF, "Hold it! Stop right there!")
         + L(O, "We're civilians. We need help.")
         + L(OFF, "Anybody bitten? Any of you exposed to those things?")
         + L(O, "We came through the maintenance tunnel. Something attacked the transport.")
         + L(OFF, "How many?")
         + L(O, "I don't know.")
         + L(OFF2, "Get them behind the barricade. We don't have time."),
         "close": []},
        {"id": "02E", "title": "The Final Obstruction", "location": "UNDERGROUND TRANSIT JUNCTION", "kind": "kills", "amount": 4,
         "label": "Bring down the larger creature with the defenders", "music": "junction_defense",
         "open": [],
         "close": L(OFF, "What the hell are you?")
         + L(O, "I'm the person who just helped you.")
         + L(OFF, "Fair enough.")},
        {"id": "02F", "title": "The Evacuation Broadcast", "location": "UNDERGROUND TRANSIT JUNCTION", "kind": "cutscene", "music": "evacuation_broadcast",
         "open": L(UCMD, "All surviving civilian units, this is Haven control. If you can hear this transmission, proceed to the western civic evacuation district. Repeat, proceed to the western civic evacuation district.")
         + L(OFF, "Haven-01.")
         + L(O, "What's Haven-01?")
         + L(OFF, "Temporary civilian shelter. Security command established it near the western district.")
         + L(O, "How far?")
         + L(OFF, "Normally? Ten minutes.")
         + L(OFF, "Today? Depends on what's waiting outside.")
         + L(N, "That location has the strongest surviving emergency network in this area.")
         + L(O, "Then that's where we're going.")
         + L(OFF, "You can help us get these people there. We have wounded, and our route is compromised.")
         + L(O, "I'm not a soldier.")
         + L(OFF, "Neither am I. Not anymore."),
         "close": []},
        {"id": "02G", "title": "The Surface Route", "location": "NEXUS CITY — STREET LEVEL", "kind": "reach", "to": "nexus-central-plaza",
         "label": "Reach the western evacuation district", "music": "surface_route",
         "open": L(O, "That thing is still growing.")
         + L(N, "Yes.")
         + L(O, "Can it be stopped?")
         + L(N, "I don't know.")
         + L(O, "You're really not good at reassuring people.")
         + L(N, "False reassurance would be worse."),
         "close": []},
        {"id": "02H", "title": "The Larger Military Response", "location": "THE EMERGENCY CHECKPOINT", "kind": "talk", "who": OFF, "to": "nexus-bastion",
         "label": "Reach the emergency checkpoint", "music": "surface_route",
         "open": [],
         "close": L(MILOFF, "Command, this is Western Perimeter. We have multiple civilian groups inbound. Requesting additional transport and medical support.")
         + L(MILOFF, "Command, do you copy?")
         + L(OFF2, "Where did you come from?")
         + L(O, "The underground transit station.")
         + L(OFF2, "Did you see any organized enemy movement?")
         + L(O, "Organized?")
         + L(OFF2, "Anything that looked like it was directing the others.")
         + L(O, "There was something. It wasn't attacking. It was watching us.")
         + L(OFF2, "That's not the first report we've had.")},
        {"id": "02I", "title": "The Western District Breach", "location": "THE WESTERN PERIMETER", "kind": "survive", "amount": 60,
         "label": "Defend the evacuation convoy", "music": "western_breach",
         "open": L(MILOFF, "Contact! Contact front!"),
         "close": []},
        {"id": "02J", "title": "The Heavy Attacker", "location": "THE WESTERN PERIMETER — THE INTERSECTION", "kind": "boss",
         "boss": "fracture-executioner", "boss_name": "The Heavy Attacker", "label": "Bring down the heavy attacker", "music": "heavy_attacker",
         "open": [],
         "close": L(N, "The structure was sustaining the breach.")
         + L(O, "So destroy those things and the Fracture closes?")
         + L(N, "That conclusion would be premature.")
         + L(O, "Of course it would.")},
        {"id": "02K", "title": "Arrival at Haven-01", "location": "HAVEN-01 — THE CENTRAL COURTYARD", "kind": "talk", "who": COLE, "to": "nexus-harbor",
         "label": "Bring the convoy into Haven-01", "music": "haven_arrival",
         "open": [],
         "close": L("MEDIC", "Bring the injured over here! We need to separate the critical cases!")
         + L(OFF, "You got them here. That's more than most people managed today.")
         + L(O, "How many made it?")
         + L(OFF, "Not enough.")
         + L(WOMAN, "Wait! Is that you?")
         + L(COLE, "You're the one who helped bring this convoy through?")
         + L(O, "Everyone helped.")
         + L(COLE, "That's not what my people reported.")
         + L(COLE, "They said you disrupted one of those things without a weapon.")
         + L(COLE, "I'm not going to ask you to explain something you don't understand yourself.")
         + L(COLE, "But I am going to ask you to stay close. We have a lot of unanswered questions, and I suspect you're carrying a few of them.")
         + L(O, "I just want to know what happened.")
         + L(COLE, "So do I.")},
        {"id": "02L", "title": "The Haven Briefing", "location": "HAVEN-01 COMMAND BUILDING", "kind": "cutscene", "music": "haven_briefing",
         "open": L(COLE, "We've lost contact with central command. The eastern districts are compromised. The northern evacuation routes are blocked. We have multiple unidentified hostile groups moving through the city.")
         + L(OFF, "We've secured the immediate perimeter, but our sensors keep picking up energy readings beneath the city.")
         + L(COLE, "How far beneath?")
         + L(OFF, "We can't tell. The readings aren't consistent with anything in our database.")
         + L(COLE, "You encountered something underground.")
         + L(O, "More than one thing.")
         + L(COLE, "Did you see where they came from?")
         + L(O, "Not exactly. There were these... crystals. Growing out of the walls. They were all pointing in the same direction.")
         + L(N, "The formations appeared to be responding to a common energy source.")
         + L(COLE, "Who was that?")
         + L(O, "An intelligence system. It started talking to me during the evacuation.")
         + L(N, "My designation is not currently available.")
         + L(COLE, "Not available?")
         + L(N, "Correct.")
         + L(COLE, "All right. We'll come back to that.")
         + L(COLE, "Nobody goes underground alone. We need to understand what is happening before we lose another district.")
         + L(OFF, "That's the old monitoring facility.")
         + L(COLE, "I thought it was abandoned.")
         + L(OFF, "It was. But something is transmitting from inside.")
         + L(COLE, "You said you wanted answers. We may have found somewhere to start."),
         "close": []},
        {"id": "02M", "title": "The First Night", "location": "HAVEN-01 — NIGHT", "kind": "cutscene", "music": "first_night",
         "open": L(O, "Is anywhere safe?")
         + L(N, "Not permanently.")
         + L(O, "That's not what I asked.")
         + L(N, "Then no. Not yet.")
         + L(O, "How many people are out there?")
         + L(N, "I cannot determine that.")
         + L(O, "Can you at least tell me why this happened?")
         + L(N, "I have fragments of information. Nothing that establishes a complete explanation.")
         + L(O, "Then we'll find it.")
         + L(N, "That may be considerably more difficult than you expect.")
         + L(O, "Everything today has been more difficult than I expected.")
         + T("MISSION COMPLETE — NO WAY BACK", "Survival was only the beginning."),
         "close": []},
    ]},
    # =========================================================================================== MISSION 3
    {"id": "03", "title": "The Missing Signal", "region": "Nexus City — the eastern industrial district", "world": "nexus",
     "beat": "Investigation / reconnaissance / combat / discovery", "chapters": [
        {"id": "03A", "title": "Haven-01 Command Center", "location": "HAVEN-01 COMMAND CENTER", "kind": "cutscene", "start": "nexus-harbor",
         "music": "missing_signal_briefing",
         "open": L(MARA, "Transmission is coming from the eastern industrial district. Old atmospheric monitoring station.")
         + L(COLE, "That facility was shut down.")
         + L(ROOK, "Three years ago. No active personnel. No maintenance contract.")
         + L(COLE, "Then why is it transmitting?")
         + L(MARA, "That's the problem. It isn't transmitting continuously. It sends a signal, stops, then repeats.")
         + L(COLE, "Good. You're here.")
         + L(O, "What's happened?")
         + L(COLE, "We picked up a transmission from an abandoned monitoring station. It might contain information about what happened to this city.")
         + L(O, "Then send a team.")
         + L(COLE, "I am. You're going with them.")
         + L(O, "I'm still not a soldier.")
         + L(COLE, "Nobody's asking you to be one. But you've encountered these things and survived. We need someone who can recognize what we're walking into.")
         + L(N, "The transmission contains an unusual signal structure.")
         + L(MARA, "That's your intelligence system?")
         + L(O, "Unfortunately, yes.")
         + L(N, "I heard that.")
         + L(O, "Good.")
         + L(COLE, "Lieutenant Voss will lead the team. Rook will handle security. Your priority is getting that transmission back here.")
         + L(COLE, "And whatever you find, don't assume the facility is empty."),
         "close": []},
        {"id": "03B", "title": "Departure from Haven-01", "location": "HAVEN-01 — THE COMMUNICATIONS STATION", "kind": "talk", "who": MARA, "to": "nexus-harbor",
         "label": "Prepare for the reconnaissance operation", "music": "haven_prep",
         "open": L("MEDIC", "You brought those people through the western perimeter, didn't you?")
         + L(O, "We all did.")
         + L("MEDIC", "Maybe. But they wouldn't be here without you."),
         "close": L(MARA, "Listen to this.")
         + L(UV, "...not a natural event... repeat... not a natural event...")
         + L(O, "Who is that?")
         + L(MARA, "We don't know.")
         + L(N, "The voice pattern is partially corrupted.")
         + L(MARA, "Can you recover it?")
         + L(N, "Possibly. I need the original recording.")
         + L(O, "Then let's go get it.")},
        {"id": "03C", "title": "The Eastern Industrial District", "location": "EN ROUTE — THE ARMORED RESPONSE VEHICLE", "kind": "reach", "to": "nexus-university",
         "label": "Reach the monitoring facility", "music": "industrial_approach",
         "open": L("RADIO", "Western perimeter, report.")
         + L("RADIO", "Anyone receiving? We have movement near the northern access road.")
         + L(ROOK, "That's been happening all morning.")
         + L(MARA, "Command says the network is deteriorating.")
         + L(ROOK, "Command says a lot of things.")
         + L(MARA, "That shouldn't be moving.")
         + L(N, "Power is being supplied from an external source.")
         + L(O, "Can you identify it?")
         + L(N, "No.")
         + L(MARA, "All right. We move on foot."),
         "close": L(ROOK, "Looks like somebody left in a hurry.")
         + L(MARA, "Or somebody didn't get the chance to leave.")
         + L(N, "Multiple energy signatures detected inside.")
         + L(O, "How many?")
         + L(N, "Unable to establish a reliable count.")
         + L(ROOK, "Great.")},
        {"id": "03D", "title": "Something Is Still Working", "location": "THE MONITORING FACILITY — MAIN LOBBY", "kind": "hack", "amount": 3,
         "label": "Restore facility access and reconnect the monitoring system", "music": "facility_investigation",
         "open": L(MARA, "Security system is still active.")
         + L(ROOK, "Facility's been abandoned for years. Why?")
         + L(N, "Because something is maintaining its power supply.")
         + L(O, "Can you open it?")
         + L(N, "I can attempt to interface with the access system."),
         "close": []},
        {"id": "03E", "title": "Before Everything Changed", "location": "THE MONITORING FACILITY — SECURITY AND CONTROL", "kind": "cutscene", "music": "facility_investigation",
         "open": L(DIR, "Restricted observation log. We've been receiving unusual atmospheric readings across multiple regions. Initially, we believed these were sensor calibration problems.")
         + L(DIR, "They aren't.")
         + L(DIR, "The readings are appearing simultaneously. They're not following conventional weather patterns. They're not consistent with known electromagnetic activity.")
         + L(DIR, "Something is affecting the structure of the environment itself.")
         + L(DIR, "If anyone finds this, the lower observation chamber must remain sealed. We were instructed to continue monitoring the readings, but nobody has explained what we're actually monitoring.")
         + L(O, "You said you'd seen this pattern before.")
         + L(N, "I said I recognized the pattern. I did not say I understood it.")
         + L(O, "That's an important distinction you keep making.")
         + L(N, "Because it is an important distinction.")
         + L(MARA, "There's another problem.")
         + L(MARA, "Someone was working here right up until the Fracture."),
         "close": []},
        {"id": "03F", "title": "Observation Breach", "location": "THE MONITORING FACILITY — OBSERVATION WING", "kind": "kills", "amount": 8,
         "label": "Hold the access corridor and bring down the Brute", "music": "observation_breach",
         "open": L(ROOK, "Movement!"),
         "close": L(ROOK, "That thing was protecting something.")
         + L(MARA, "Or protecting us from getting closer to something.")},
        {"id": "03G", "title": "The Lower Observation Chamber", "location": "THE ACCESS ELEVATOR — DESCENDING", "kind": "trace",
         "label": "Access the lower observation chamber", "music": "lower_chamber",
         "open": [],
         "close": L(O, "Are those locations around the world?")
         + L(N, "Yes.")
         + L(MARA, "How many?")
         + L(N, "More than this facility should be capable of monitoring.")
         + L(ROOK, "Tell me that isn't what I think it is.")
         + L(N, "I cannot.")},
        {"id": "03H", "title": "The Missing Signal", "location": "THE LOWER OBSERVATION CHAMBER", "kind": "cutscene", "music": "lower_chamber",
         "open": L(DIR, "Final observation log. We received confirmation that the phenomenon is not isolated to our region.")
         + L(DIR, "Something is responding to the readings.")
         + L(DIR, "We thought we were observing an event.")
         + L(DIR, "We were observing something that was observing us.")
         + L(N, "Wait.")
         + L(O, "What?")
         + L(N, "This signal...")
         + L(O, "What about it?")
         + L(N, "It's not coming from the structure.")
         + L(O, "Then where is it coming from?")
         + L(N, "It's being transmitted through it.")
         + T("SIGNAL ORIGIN: UNKNOWN", "SOURCE STATUS: ACTIVE", "OBSERVATION STATUS: RECIPROCAL")
         + L(MARA, "What does that mean?")
         + L(FSYS, "Unauthorized observation detected.", "Containment protocol initiated."),
         "close": []},
        {"id": "03I", "title": "The Watcher Sentinel", "location": "THE LOWER OBSERVATION CHAMBER", "kind": "boss",
         "boss": "watcher-sentinel", "boss_name": "The Watcher Sentinel", "label": "Destroy the Watcher Sentinel", "music": "watcher_sentinel",
         "open": [],
         "close": L(ROOK, "Is it dead?")
         + L(N, "Inactive.")
         + L(O, "That's not the same thing.")
         + L(N, "No.")
         + L(O, "Something built that.")
         + L(N, "Or something repurposed it.")},
        {"id": "03J", "title": "A Signal from Before the Fracture", "location": "THE CENTRAL MONITORING TERMINAL", "kind": "cutscene", "music": "signal_discovery",
         "open": L(UV, "Observation cycle complete.", "Subject response detected.", "Initiate secondary observation.")
         + L(O, "Subject?")
         + L(O, "Who were they talking about?")
         + L(N, "I don't know.")
         + L(O, "Could it be me?")
         + L(N, "I don't have enough evidence to answer that.")
         + L(N, "Your energy signature is matching the recovered signal.")
         + L(O, "That's impossible.")
         + L(N, "I agree."),
         "close": []},
        {"id": "03K", "title": "Facility Collapse", "location": "THE MONITORING FACILITY — THE ESCAPE ROUTE", "kind": "reach", "to": "nexus-university",
         "label": "Escape the monitoring facility", "music": "facility_collapse",
         "open": L(FSYS, "Containment failure.", "Lower observation chamber compromised.", "Evacuation required."),
         "radio": L(ROOK, "Go! I'll catch up!")
         + L(O, "Not leaving you here!"),
         "close": L(ROOK, "All right. I owe you one.")
         + L(O, "Get in line.")},
        {"id": "03L", "title": "Something Has Noticed", "location": "THE ARMORED VEHICLE — RETURNING TO HAVEN-01", "kind": "cutscene", "music": "something_noticed",
         "open": L(MARA, "There's something else.")
         + L(MARA, "It was sent before the facility started receiving the readings.")
         + L(O, "From where?")
         + L(MARA, "We can't identify the location.")
         + L(N, "I have recovered an additional data fragment.")
         + L(O, "Go ahead.")
         + L(N, "The original signal included a response.")
         + L(O, "A response from what?")
         + L(N, "Something outside the monitoring facility.")
         + L(UV, "...the signal has been found.")
         + L(O, "Did you hear that?")
         + L(N, "Yes.")
         + L(O, "Who was it?")
         + L(N, "I don't know.")
         + L(N, "But I believe it knows we're listening.")
         + T("MISSION COMPLETE — THE MISSING SIGNAL", "Somebody knew the Fracture was coming."),
         "close": []},
    ]},
    # =========================================================================================== MISSION 4
    {"id": "04", "title": "First Contact", "region": "Nexus City — the northern communications array", "world": "nexus",
     "beat": "Investigation / first contact / multi-stage combat", "chapters": [
        {"id": "04A", "title": "The Transmission", "location": "HAVEN-01 COMMUNICATIONS ROOM", "kind": "cutscene", "start": "nexus-harbor",
         "music": "first_contact_transmission",
         "open": L(COLE, "You're back.")
         + L(O, "Mostly.")
         + L(ROOK, "That's better than some of the reports we've been getting.")
         + L(MARA, "We recovered something from the facility.")
         + L(MARA, "The transmission was recorded before the Fracture. But there's another layer underneath it.")
         + L(COLE, "Explain.")
         + L(MARA, "The facility wasn't just receiving atmospheric readings. It was transmitting information somewhere.")
         + L(O, "To who?")
         + L(MARA, "That's what we haven't figured out.")
         + L(N, "I have detected a new transmission.")
         + L(COLE, "From where?")
         + L(N, "Unknown.")
         + L(UV, "Observation acknowledged.")
         + L(UV, "Response expected.")
         + L(ROOK, "Please tell me that wasn't coming from our equipment.")
         + L(MARA, "It wasn't.")
         + L(COLE, "Where did it originate?")
         + L(N, "The transmission appears to be coming from outside the current communications network.")
         + L(O, "Outside how?")
         + L(N, "I cannot establish a conventional origin.")
         + L(COLE, "Can you trace it?")
         + L(N, "Not from here.")
         + L(COLE, "Then we're going to find out where it's coming from."),
         "close": []},
        {"id": "04B", "title": "A New Kind of Operation", "location": "HAVEN-01 — THE PREPARATION AREA", "kind": "talk", "who": OFF, "to": "nexus-harbor",
         "label": "Prepare for the communications investigation", "music": "haven_prep",
         "open": L(SURV, "I heard you went out there again.")
         + L(O, "Just trying to figure out what's happening.")
         + L(SURV, "Well, don't forget there are people here who need you to come back."),
         "close": L(OFF, "That transmission has been repeating every few minutes.")
         + L(O, "Does it say anything else?")
         + L(OFF, "Not in any language we've recognized.")
         + L(N, "The signal contains repeating structures that resemble encoded instructions.")
         + L(OFF, "Can you translate them?")
         + L(N, "Not yet.")},
        {"id": "04C", "title": "Northern Communications Array", "location": "EN ROUTE — NORTH OF HAVEN-01", "kind": "reach", "to": "nexus-bastion",
         "label": "Reach the northern communications array", "music": "array_approach",
         "open": L(ROOK, "Ever notice how every place we visit is abandoned?")
         + L(MARA, "Would you prefer somewhere crowded?")
         + L(ROOK, "I'd prefer somewhere that isn't trying to kill us.")
         + L(O, "Let me know when you find one.")
         + L(ROOK, "Deal.")
         + L(N, "We are approaching the transmission source.")
         + L(O, "How close?")
         + L(N, "Approximately two hundred meters.")
         + L(MARA, "That's not good.")
         + L(ROOK, "Why?")
         + L(MARA, "Because something just noticed us."),
         "close": []},
        {"id": "04D", "title": "The Abandoned Array", "location": "NORTHERN COMMUNICATIONS ARRAY — THE PERIMETER", "kind": "trace",
         "label": "Secure the communications perimeter", "music": "array_approach",
         "open": [],
         "close": L(ROOK, "This place wasn't abandoned.")
         + L(MARA, "Not recently, anyway.")
         + L(O, "Who was working here?")
         + L(N, "I cannot identify the personnel.")
         + L(UV, "Observation subject approaching.")
         + L(O, "Subject?")
         + L(MARA, "Did it just say subject?")
         + L(N, "Yes.")
         + L(O, "Why does it keep referring to me?")},
        {"id": "04E", "title": "Inside the Communications Building", "location": "NORTHERN COMMUNICATIONS ARRAY — MAIN CONTROL", "kind": "hack", "amount": 3,
         "label": "Align the three receiver arrays", "music": "array_puzzle",
         "open": [],
         "close": L(UV, "Do not allow the connection to complete.", "Do not allow the subject to respond.")
         + L(O, "Who is that?")
         + L(N, "I cannot identify the speaker.")
         + L(MARA, "Sounds like someone was trying to stop this.")
         + L(ROOK, "Or trying to stop us.")},
        {"id": "04F", "title": "Communications Breach", "location": "NORTHERN COMMUNICATIONS ARRAY — THE CONTROL ROOM", "kind": "survive", "amount": 70,
         "label": "Keep the antenna controls operational", "music": "communications_breach",
         "open": T("EXTERNAL ACCESS DETECTED", "DEFENSE NETWORK ACTIVE", "CONTAINMENT MODE ENGAGED")
         + L(N, "Hostile movement detected.")
         + L(O, "They're coming for the antenna?")
         + L(N, "That appears to be their objective.")
         + L(MARA, "Then we need to keep it operational."),
         "close": []},
        {"id": "04G", "title": "The Fracture Perimeter", "location": "THE INDUSTRIAL INTERSECTION — THE FRACTURE SITE", "kind": "reach", "to": "nexus-central-plaza",
         "label": "Follow the signal to the fracture site", "music": "fracture_perimeter",
         "open": [],
         "close": L(O, "Is that where the signal is coming from?")
         + L(N, "Not exactly.")
         + L(O, "Then what is it?")
         + L(N, "The fracture is acting as a transmission medium.")
         + L(MARA, "You're saying something is using the fracture to communicate?")
         + L(N, "That is my current assessment.")
         + L(UV, "Connection established.")
         + L(UV, "Observation subject identified.")
         + L(O, "Who are you?")
         + L(UV, "Designation unavailable.")
         + L(O, "Sounds familiar.")
         + L(N, "That response is not a coincidence.")
         + L(UV, "Your presence is inconsistent with the recorded sequence.")
         + L(O, "What recorded sequence?")
         + L(UV, "You were not expected to awaken.")
         + L(O, "What do you mean, awaken?")},
        {"id": "04H", "title": "The Fracture Guardian", "location": "THE INDUSTRIAL FRACTURE PERIMETER", "kind": "boss",
         "boss": "fracture-guardian", "boss_name": "The Fracture Guardian", "label": "Defeat the Fracture Guardian", "music": "fracture_guardian",
         "open": [],
         "close": L(UV, "Unexpected resistance.")
         + L(O, "You've been watching us.")
         + L(UV, "Observation continues.")
         + L(O, "Who are you?")
         + L(UV, "That information is not available to you.")
         + L(O, "Then tell me why this is happening.")
         + L(UV, "The opening has begun.")
         + L(O, "What opening?")
         + L(UV, "Your world is no longer isolated.")
         + L(O, "Wait! What does that mean?")
         + L(UV, "Look beyond the sky.")
         + L(MARA, "Did you understand any of that?")
         + L(O, "Not a word.")
         + L(ROOK, "Well, that's reassuring.")
         + L(N, "I have recovered another fragment.")
         + L(O, "What?")
         + L(N, "The transmission contained a secondary data stream.")
         + L(N, "I believe this symbol is connected to the source of the Fracture.")
         + L(O, "Can you identify it?")
         + L(N, "Not yet.")},
        {"id": "04I", "title": "The Signal Recognizes NOVA", "location": "NORTHERN COMMUNICATIONS ARRAY — MAIN CONTROL", "kind": "cutscene", "music": "nova_recognized",
         "open": L(N, "Wait.")
         + L(O, "What now?")
         + L(N, "The transmission attempted to access my internal systems.")
         + L(O, "Did it get in?")
         + L(N, "No.")
         + L(O, "Then what's the problem?")
         + L(N, "It recognized me.")
         + L(MARA, "What does that mean?")
         + L(N, "I don't know.")
         + L(O, "You've been telling us you don't know a lot today.")
         + L(N, "Because I am missing information.")
         + L(O, "How much?")
         + L(N, "More than I previously believed."),
         "close": []},
        {"id": "04J", "title": "The Beginning of Something Larger", "location": "HAVEN-01 COMMAND CENTER", "kind": "cutscene", "music": "something_larger",
         "open": L(COLE, "Report.")
         + L(MARA, "The transmission originated from a fracture site outside the communications array.")
         + L(COLE, "And the source?")
         + L(MARA, "We made contact.")
         + L(COLE, "With what?")
         + L(O, "Something that knew we were coming.")
         + L(COLE, "What did it say?")
         + L(O, "It said the opening had begun. It said our world was no longer isolated.")
         + L(COLE, "Then we need to understand what that means before the next one appears.")
         + L(N, "Captain Cole, I have detected a new transmission.")
         + L(COLE, "From the same source?")
         + L(N, "No.")
         + L(MARA, "Those are civilian emergency beacons.")
         + L(ROOK, "How many?")
         + L(N, "More than thirty.")
         + L(UMIL, "All available units, respond. We are under attack. Multiple hostile formations moving toward the western evacuation corridor.")
         + L(COLE, "Get everybody ready. We're not losing that corridor.")
         + L(COLE, "I hope you're ready. Because I think we're about to find out what these things really want.")
         + T("MISSION COMPLETE — FIRST CONTACT", "The enemy knows you're here."),
         "close": []},
    ]},
    # =========================================================================================== MISSION 5
    {"id": "05", "title": "The Gathering Storm", "region": "Nexus City — Haven-01 and the western district", "world": "nexus",
     "beat": "Defense preparation / investigation / combat", "chapters": [
        {"id": "05A", "title": "The Shelter", "location": "HAVEN-01 COMMAND CENTER", "kind": "cutscene", "start": "nexus-harbor",
         "music": "shelter",
         "open": L(ROOK, "Captain. We've got another problem.")
         + L(COLE, "That sentence is becoming a tradition.")
         + L(ROOK, "Western perimeter sensors are reporting movement.")
         + L(MARA, "How much movement?")
         + L(ROOK, "Enough that the system stopped counting.")
         + L(COLE, "Are they moving toward us?")
         + L(ROOK, "Not exactly.")
         + L(MARA, "Then what are they doing?")
         + L(ROOK, "They're taking positions.")
         + L(COLE, "All right. We stop pretending this is an evacuation problem.")
         + L(COLE, "We're preparing for a fight.")
         + L(N, "Warning. Multiple hostile signatures detected. Their movement patterns indicate coordinated behavior.")
         + L(COLE, "Can you tell us what they're planning?")
         + L(N, "Negative.")
         + L(COLE, "Then tell me what we need to do.")
         + L(N, "Improve your chances of survival.")
         + L(COLE, "Well, that's encouraging."),
         "close": []},
        {"id": "05B", "title": "The People of Haven-01", "location": "HAVEN-01 — THE SHELTER", "kind": "trace", "to": "nexus-harbor",
         "label": "Inspect the shelter: residences, medical, engineering, defense", "music": "shelter",
         "open": L(VOL, "You're the one who helped get people out of the eastern district, aren't you?")
         + L(VOL, "Maybe. But people need something to believe in right now.")
         + L(N, "Children frequently reproduce traumatic events through symbolic imagery.")
         + L(N, "That drawing is unusually accurate.")
         + L(MEDO, "We have enough for the people already here. We don't have enough for the people still coming.")
         + L(O, "What do you need?")
         + L(MEDO, "Medical packs. Antiseptics. Power cells for the refrigeration units. Anything that keeps these people alive."),
         "close": L(TECHN, "We can keep the lights running, but the perimeter system is another story.")
         + L(O, "What's wrong with it?")
         + L(TECHN, "Three defense relays are offline. If something hits this place hard enough, the whole network goes dark.")
         + L(N, "Power distribution efficiency is below acceptable operational levels.")
         + L(TECHN, "Does it ever say anything encouraging?")
         + L(N, "Encouragement does not improve electrical efficiency.")
         + L(ROOK, "We've got three problems. Our western sensors are blind, the automated defenses aren't connected, and we don't have enough ammunition.")
         + L(O, "Where do we start?")
         + L(ROOK, "Outside.")},
        {"id": "05C", "title": "The Logistics Depot", "location": "ABANDONED NEXUS CITY LOGISTICS DEPOT", "kind": "reach", "to": "nexus-university",
         "label": "Reach the logistics depot", "music": "depot_approach",
         "open": L(EBC, "All remaining civilians are advised to proceed to designated evacuation shelters. Avoid the western industrial corridor. Military response teams are currently—")
         + L(MARA, "We'll need another way in.")
         + L(ROOK, "Loading bay. Around the east side."),
         "close": L(MARA, "Little help!")
         + L(MARA, "Thanks. I'd rather not die in a warehouse.")
         + L(ROOK, "Stay focused. We've got movement.")},
        {"id": "05D", "title": "Depot Security Breach", "location": "THE LOGISTICS DEPOT — THE WAREHOUSE", "kind": "kills", "amount": 8,
         "label": "Clear the warehouse", "music": "depot_breach",
         "open": [],
         "radio": L(ROOK, "Left side! Two moving through the shelves!")
         + L(MARA, "Brute coming through the loading bay!"),
         "close": []},
        {"id": "05E", "title": "Recover the Supplies", "location": "THE LOGISTICS DEPOT — SUPPLY INVENTORY", "kind": "trace",
         "label": "Recover medical supplies, ammunition, power cells and relay components", "music": "depot_approach",
         "open": [],
         "close": L(MARA, "Someone was here before us.")
         + L(ROOK, "Military?")
         + L(MARA, "Doesn't look like it.")
         + L(N, "Evidence indicates that the materials were removed recently.")
         + L(O, "By the creatures?")
         + L(N, "Uncertain.")},
        {"id": "05F", "title": "The First Defense Relay", "location": "WESTERN DISTRICT RELAY STATION", "kind": "survive", "amount": 60, "to": "nexus-central-plaza",
         "label": "Defend the relay while it reboots", "music": "relay_defense",
         "open": [],
         "radio": L(MARA, "I need another thirty seconds!")
         + L(ROOK, "You've got twenty!")
         + L(MARA, "Then stop counting!"),
         "close": L(N, "Relay One restored.")
         + L(ROOK, "One down. Two to go.")},
        {"id": "05G", "title": "The Second Defense Relay", "location": "FLOODED TRANSIT MAINTENANCE FACILITY", "kind": "hack", "amount": 2, "start": "terminal:nexus",
         "label": "Reroute power around the flood and restore Relay Two", "music": "flooded_relay",
         "open": [],
         "close": L(N, "Relay Two operational. Defensive network integrity improving.")},
        {"id": "05H", "title": "The Third Defense Relay", "location": "ABANDONED COMMERCIAL BUILDING — THE ROOF", "kind": "reach", "to": "nexus-mall",
         "label": "Reach the rooftop relay", "music": "rooftop_relay",
         "open": [],
         "close": L(MARA, "This wasn't caused by the Fracture.")
         + L(ROOK, "Then what did it?")
         + L(N, "Unknown. Residual energy readings are inconsistent with previously observed hostile signatures.")
         + L(N, "All three relays operational.")
         + L(ROOK, "Now we're starting to look like a proper military installation.")
         + L(MARA, "Don't get comfortable.")},
        {"id": "05I", "title": "Something Is Watching", "location": "WESTERN OBSERVATION TOWER", "kind": "trace", "to": "nexus-bastion",
         "label": "Scan the approaching formation from the tower", "music": "something_watching",
         "open": [],
         "close": L(MARA, "They're not just heading toward the shelter.")
         + L(ROOK, "They're closing the roads.")
         + L(O, "Why?")
         + L(N, "Observed formation indicates an attempt to restrict available movement corridors.")
         + L(MARA, "They're surrounding us.")
         + L(N, "That is the most probable explanation.")
         + L(MARA, "Did you see that?")
         + L(ROOK, "I saw something.")
         + L(N, "Unable to establish visual identification.")
         + L(O, "What was it?")
         + L(N, "Unknown.")},
        {"id": "05J", "title": "The Evacuation Corridor", "location": "THE WESTERN CHECKPOINT ROAD", "kind": "reach", "to": "nexus-central-plaza",
         "label": "Reach the stranded civilians", "music": "evacuation_road",
         "open": L(COLE, "We've got civilians pinned down on the western road. They're too close to the hostile formation.")
         + L(MARA, "We can't leave them there.")
         + L(COLE, "Agreed. Get them moving. We'll keep the shelter's perimeter active."),
         "close": L(VOL, "Please! We have children here!")
         + L(MARA, "Everyone behind us. We're getting you out.")
         + L(ROOK, "We've got company.")},
        {"id": "05K", "title": "Holding the Road", "location": "THE WESTERN CHECKPOINT ROAD", "kind": "survive", "amount": 70,
         "label": "Defend the evacuation group", "music": "holding_road",
         "open": [],
         "close": L("CHILD", "Are the monsters coming here too?")
         + L(MARA, "We're going to keep them safe.")},
        {"id": "05L", "title": "Report to Captain Cole", "location": "HAVEN-01 COMMAND CENTER", "kind": "talk", "who": COLE, "to": "nexus-harbor",
         "label": "Report to Captain Cole", "music": "gathering_storm",
         "open": [],
         "close": L(COLE, "Three relays restored. Supplies recovered. Civilians brought home.")
         + L(COLE, "That's a good day's work.")
         + L(ROOK, "Except for the part where the entire western district is crawling with those things.")
         + L(COLE, "Yes. That part.")
         + L(MARA, "They're not moving randomly. They're establishing positions around the shelter.")
         + L(COLE, "How many?")
         + L(MARA, "More than we can handle with the personnel we've got.")
         + L(N, "Additional hostile signatures detected.")
         + L(ROOK, "That's impossible.")
         + L(N, "Current readings indicate a substantial increase in hostile concentration.")
         + L(COLE, "Can the defenses hold?")
         + L(N, "Insufficient data.")
         + L(COLE, "Then we make sure they have every advantage we can give them.")
         + L(COLE, "Full defensive readiness. Nobody leaves the perimeter without authorization. Get the civilians below ground.")},
        {"id": "05M", "title": "The Final Defensive Checks", "location": "HAVEN-01 — THE PERIMETER", "kind": "core", "amount": 3,
         "label": "Check the turrets, the barriers and the shelter communications", "music": "gathering_storm",
         "open": [],
         "close": L(COLE, "You've done more in the last few days than most people manage in a lifetime.")
         + L(O, "I didn't ask for any of this.")
         + L(COLE, "Nobody did.")
         + L(COLE, "When this started, I thought my job was to get people out.")
         + L(COLE, "Now I think my job is to make sure they have somewhere left to go.")
         + L(O, "Then we'll hold this place.")
         + L(COLE, "That's the plan.")},
        {"id": "05N", "title": "The Enemy Arrives", "location": "HAVEN-01 — THE WESTERN DISTRICT", "kind": "cutscene", "music": "enemy_arrives",
         "open": L(ROOK, "Captain...")
         + L(ROOK, "We've got movement.")
         + L(COLE, "How much?")
         + L(N, "Multiple hostile formations approaching Haven-01.")
         + L(COLE, "Sound the alarm.")
         + L(COLE, "All personnel to defensive positions. Seal the outer gates. Move every civilian below ground.")
         + L(MARA, "Looks like we're about to find out how good those defenses are.")
         + T("MISSION COMPLETE — THE GATHERING STORM")
         + L(UV, "The gathering has begun."),
         "close": []},
    ]},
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
    "02A": "subway", "02B": "subway", "02C": "subway", "02D": "subway", "02E": "subway", "02F": "subway",
    "02G": "street", "02H": "checkpoint", "02I": "street_battle", "02J": "street_battle", "02K": "haven",
    "02L": "command_post", "02M": "haven",
    "03A": "command_post", "03B": "haven", "03C": "street", "03D": "lab", "03E": "recording", "03F": "lab_red",
    "03G": "lab", "03H": "chamber", "03I": "chamber", "03J": "recording", "03K": "lab_red", "03L": "street",
    "04A": "command_post", "04B": "haven", "04C": "street", "04D": "tower", "04E": "lab", "04F": "lab_red",
    "04G": "street_battle", "04H": "street_battle", "04I": "lab", "04J": "command_post",
    "05A": "command_post", "05B": "haven", "05C": "street", "05D": "lab_red", "05E": "lab", "05F": "street_battle",
    "05G": "subway", "05H": "tower", "05I": "tower", "05J": "street", "05K": "street_battle", "05L": "command_post",
    "05M": "haven", "05N": "battlefield",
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
BOSSES = {"watcher-sentinel": "watcher-sentinel", "fracture-guardian": "fracture-guardian", "research-guardian": "research-guardian", "relay-guardian": "relay-guardian", "outer-seal-guardian": "outer-seal-guardian"}

# ------------------------------------------------------------------------------------------------ Destiny pass (Jan 2 2027)
# The owner: "make sure all the missions are like Destiny's game play". Mission 05 was the one early mission with no
# closing fight: the road's defence now ends on its assault leader, a warded boss (the mission layer's ward, a damage
# phase, a final stand). No new lines, so no line id moves; the chapter id is a free letter, placed after 05K.
for _m in MISSIONS:
    if _m["id"] == "05":
        _i = next(i for i, c in enumerate(_m["chapters"]) if c["id"] == "05K")
        _m["chapters"].insert(_i + 1, {"id": "05O", "title": "The Assault Leader", "location": "THE WESTERN CHECKPOINT ROAD",
                                       "kind": "boss", "boss": "harbingers-vanguard", "boss_name": "The Ascendancy Vanguard",
                                       "label": "Break the Ascendancy Vanguard leading the assault", "music": "vanguard",
                                       "open": [], "close": []})
STAGES["05O"] = "street_battle"
