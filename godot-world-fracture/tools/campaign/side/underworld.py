"""THE UNDERWORLD (owner, Dec 29: "Need to make storyline if player chooses to not do the storyline and wants to do heist be
a villain own a gang or a fraction"): a criminal storyline open from the first minute — no main mission gates any of it —
for a player who would rather take the city than save it. Twelve missions in three acts, each opened by the one before
(`needs`), each moving the player up the underworld (`underworld`, scripts/progress/underworld.gd):
  ACT I   THE COME-UP      Fixer Sable's jobs in Neon City: a courier van, a jewellery store, then a crew of your own
                           (its name your pick: LIFE's crew, founded with no fee)
  ACT II  THE GANG         a district taken from the Velvet Hand, an armoured car on the Cyan Loop, the crew's muscle
                           broken out of a Directorate transport in Nexus, and the war with Silk Delacroix — spare him
                           or end him
  ACT III THE SYNDICATE    the salt road through the Azure Isles, the Crown Casino emptied, Inspector Okafor's raid,
                           the Ascendancy's offer — take the seat (an Ascendancy Captain) or refuse it and found your
                           own syndicate — and the night the city decides who runs it: KINGPIN
Finishing ACT III's casino job also opens the three Grand Casino heists (H01-H03) to the underworld, story or no story.
The fights are the side-mission runner's (rival crews, house security, Directorate tactical teams in the same squads)."""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "story"))
from common import *

CATEGORY = "underworld"
SABLE = "FIXER SABLE"
DEX = "DEX MORROW"            # the wheelman
WIRE = "JUNO ASARE"           # "Wire", the netrunner
BRUNO = "BRUNO KALE"          # the muscle
SILK = "SILK DELACROIX"       # the Velvet Hand's boss
VANCE = "CAPTAIN VANCE"       # the salt road's smuggler queen
OKAFOR = "INSPECTOR OKAFOR"   # the Directorate's organised-crime unit
CALLOW = "ENVOY CALLOW"       # the Ascendancy's broker
SCANNER = "DIRECTORATE SCANNER"

MISSIONS = [
    # ============================================================================================ ACT I — THE COME-UP
    {"id": "V01", "title": "Small Hours", "giver": SABLE, "region": "Neon City", "world": "neon-city", "after": "",
     "underworld": {"rank": 1}, "beat": "A fixer at the Neon Street Dealer has a job for somebody nobody knows",
     "chapters": [
        {"id": "V01A", "title": "The Fixer", "location": "EXT. NEON CITY — THE STREET DEALER, 2 A.M.", "kind": "talk", "who": SABLE,
         "start": "neon-dealer", "label": "Find Fixer Sable at the Street Dealer",
         "open": L(N, "You have a message from a number that does not exist. It says: Street Dealer. Two a.m. Come alone.")
         + L(O, "Somebody wants to meet."),
         "close": L(SABLE, "You're the one who walked out of the Fracture with nothing. No name, no badge, nobody looking for you.")
         + L(SABLE, "That's worth something in this city. Nobody looking for you.")
         + L(O, "What's the job?")
         + L(SABLE, "A courier van, parked at Glitch Mods. Its driver is asleep with his keys in his pocket and a debt to the wrong people.")
         + L(SABLE, "Bring it to the harbour. Don't open the back. Don't get followed.")},
        {"id": "V01B", "title": "Wheels", "location": "EXT. NEON CITY — GLITCH MODS TO THE HARBOUR", "kind": "drive", "start": "neon-mods",
         "to": "neon-harbor", "label": "Drive the courier van to the harbour",
         "open": L(N, "For the record, I am logging this as a vehicle relocation.")
         + L(O, "Log it however you want."),
         "close": L(SABLE, "Clean. No tail, no scratches, and you didn't open the back. I can tell.")
         + L(SABLE, "Here. Your cut. Next time it'll be more interesting.")
         + L(N, "She paid you in cash. Nobody pays in cash.")
         + L(O, "Somebody does now.")},
    ]},
    {"id": "V02", "title": "Smash and Grab", "giver": SABLE, "region": "Neon City", "world": "neon-city", "after": "", "needs": "V01",
     "underworld": {"rank": 1}, "beat": "A jewellery store on the Velvet Circuit, three display cases and ninety seconds",
     "chapters": [
        {"id": "V02A", "title": "Window Shopping", "location": "EXT. NEON CITY — THE VELVET CIRCUIT", "kind": "reach", "start": "neon-dealer",
         "to": "neon-velvet-circuit", "label": "Case the store on the Velvet Circuit",
         "open": L(SABLE, "Lumière Atelier. Velvet Circuit. Their insurance pays out faster than their alarms go off.")
         + L(SABLE, "Three cases. Smart glass. Pop the locks, take the stones, be gone before security wakes up.")
         + L(O, "And if they wake up?")
         + L(SABLE, "Then you find out what you're made of."),
         "close": L(N, "Two guards inside, one in the back. The cases are on a wireless lock. I could open them. Hypothetically.")},
        {"id": "V02B", "title": "The Cases", "location": "INT. LUMIÈRE ATELIER", "kind": "hack", "amount": 3, "label": "Pop the three display cases",
         "stage": "backroom",
         "open": L(N, "Hypothetically, the first case is open.")
         + L(O, "Keep going."),
         "close": L(N, "That was the silent alarm. It was not silent for long.")},
        {"id": "V02C", "title": "Ninety Seconds", "location": "EXT. THE VELVET CIRCUIT", "kind": "survive", "amount": 45,
         "label": "Hold off store security until the heat passes",
         "open": L(SCANNER, "All units, armed robbery in progress, Velvet Circuit. Private security on scene.")
         + L(O, "Ninety seconds, she said."),
         "close": L(SABLE, "You held. Most people run. Running gets you caught.")
         + L(SABLE, "Bring the stones to me. I know a man who doesn't ask where diamonds have been.")},
    ]},
    {"id": "V03", "title": "Name on the Wall", "giver": SABLE, "region": "Neon City", "world": "neon-city", "after": "", "needs": "V02",
     "underworld": {"rank": 2, "crew": True}, "beat": "Sable says you need a crew. She knows two people who need a boss",
     "chapters": [
        {"id": "V03A", "title": "The Underlink", "location": "INT. NEON CITY — THE UNDERLINK", "kind": "talk", "who": DEX,
         "start": "neon-underground", "label": "Meet Sable's people in the Underlink",
         "open": L(SABLE, "Solo work keeps you poor. You need a crew. I know two people who need somebody to follow.")
         + L(SABLE, "The Underlink. Ask for the driver and the girl with the wires."),
         "close": L(DEX, "Dex Morrow. I drive. Anything with wheels, anything with a pulse under the hood.")
         + L(WIRE, "Juno Asare. People call me Wire. If it has a lock and a signal, it's mine.")
         + L(DEX, "Sable says you held the Velvet Circuit for a minute and a half with store security on top of you.")
         + L(O, "Closer to two.")
         + L(WIRE, "Then we're listening.")},
        {"id": "V03B", "title": "Colours", "location": "INT. THE UNDERLINK — THE BACK ROOM", "kind": "choice", "stage": "backroom",
         "prompt": "Dex and Wire wait for you to say what the crew is called.",
         "options": [["jackals", "Neon Jackals", "Fast, hungry, everywhere at once."],
                     ["kings", "Redline Kings", "Wheels first, questions never."],
                     ["ghosts", "Ninth Street Ghosts", "Nobody sees you coming. Nobody sees you leave."]],
         "by_choice": {
             "jackals": L(O, "Neon Jackals.") + L(DEX, "Jackals. I like it. We eat what the big dogs leave and then we eat the big dogs."),
             "kings": L(O, "Redline Kings.") + L(DEX, "Now that's a name you can paint on a hood."),
             "ghosts": L(O, "Ninth Street Ghosts.") + L(WIRE, "Ghosts. Good. I hate cameras anyway."),
         },
         "open": L(WIRE, "One thing. A crew needs a name. Something people whisper."),
         "close": L(SABLE, "Then it's done. Your name's on the wall now. Everybody who matters will know it by morning.")
         + L(SABLE, "Including the Velvet Hand. They run every corner in this city, and they don't share.")},
        {"id": "V03C", "title": "First Blood", "location": "EXT. NEON CITY — THE UNDERCITY", "kind": "kills", "amount": 8, "to": "undercity",
         "label": "Run the Velvet Hand's collectors out of the Undercity",
         "open": L(WIRE, "Velvet Hand collectors are shaking down the Undercity stalls right now. Eight of them.")
         + L(DEX, "Want to say hello?"),
         "close": L(O, "Tell the stall owners they pay us now. Half of what they paid the Hand.")
         + L(WIRE, "Half. That's how you make friends.")
         + L(N, "You have founded a criminal organisation. I would like it noted that I advised against it.")
         + L(O, "Noted.")},
    ]},
    # ============================================================================================= ACT II — THE GANG
    {"id": "V04", "title": "Protection", "giver": WIRE, "region": "Neon City", "world": "neon-city", "after": "", "needs": "V03",
     "underworld": {"rank": 2, "turf": "Market Grid", "recruit": 2}, "beat": "The Nightlife District pays the Velvet Hand. It could pay you",
     "chapters": [
        {"id": "V04A", "title": "Their Corner", "location": "EXT. NEON CITY — THE NIGHTLIFE DISTRICT", "kind": "reach", "start": "neon-underground",
         "to": "neon-nightlife", "label": "Walk into the Velvet Hand's district",
         "open": L(WIRE, "Every club on the strip pays the Hand a cut. Every bartender, every bouncer, every cab rank.")
         + L(WIRE, "Take the strip and we're not a crew anymore. We're a gang.")
         + L(O, "Then let's go take it."),
         "close": L(N, "Hand enforcers on the corners. They have seen you. They are making calls.")},
        {"id": "V04B", "title": "Eviction", "location": "EXT. THE NIGHTLIFE STRIP", "kind": "kills", "amount": 12,
         "label": "Clear the Velvet Hand off the strip",
         "open": L(DEX, "Car's running at the end of the block if this goes sideways.")
         + L(O, "It won't."),
         "close": L(WIRE, "Strip's ours. Two of their runners want to switch sides.")
         + L(O, "Take them. Anybody who switches once can switch twice, so watch them.")
         + L(N, "Your organisation now controls a district. Protection money will begin arriving.")},
    ]},
    {"id": "V05", "title": "Armoured Car", "giver": DEX, "region": "Neon City", "world": "neon-city", "after": "", "needs": "V04",
     "underworld": {"rank": 3}, "beat": "The Cyan Loop's cash truck runs the same route every Thursday",
     "chapters": [
        {"id": "V05A", "title": "The Route", "location": "EXT. NEON CITY — THE CYAN LOOP", "kind": "drive", "start": "neon-mods",
         "to": "cyan-loop-st-0.31", "label": "Cut off the armoured car at the Cyan Loop",
         "open": L(DEX, "Armoured car. Twelve tonnes, run-flat tyres, two guards up front and a payroll in the back.")
         + L(DEX, "It slows for the Cyan Loop crossing. We box it in there.")
         + L(O, "You drive. I'll handle the guards."),
         "close": L(DEX, "Boxed in! Wire, you're up.")},
        {"id": "V05B", "title": "The Doors", "location": "EXT. THE CYAN LOOP CROSSING", "kind": "hack", "amount": 2,
         "label": "Crack the armoured car's two door locks",
         "open": L(WIRE, "Two locks, two codes. Keep them off me for a minute."),
         "close": L(WIRE, "Doors open. Oh. Oh, that's a lot of money.")},
        {"id": "V05C", "title": "Response Time", "location": "EXT. THE CYAN LOOP", "kind": "survive", "amount": 60,
         "label": "Hold the crossing while the crew loads the cash",
         "open": L(SCANNER, "Armoured transport under attack, Cyan Loop. Tactical units responding.")
         + L(O, "Load it. All of it."),
         "close": L(DEX, "Last bag's in. Go, go, go!")
         + L(N, "That was a Directorate tactical team. They will remember your face.")
         + L(O, "Let them.")},
    ]},
    {"id": "V06", "title": "Inside Man", "giver": WIRE, "region": "Nexus City", "world": "nexus", "after": "", "needs": "V05",
     "underworld": {"rank": 3, "recruit": 2}, "beat": "Bruno Kale took the fall for half the Undercity. The Directorate is moving him tonight",
     "chapters": [
        {"id": "V06A", "title": "The Transfer", "location": "EXT. NEXUS — THE BASTION", "kind": "reach", "start": "nexus-drive-hub",
         "to": "nexus-bastion", "label": "Intercept the prison transport at the Bastion",
         "open": L(WIRE, "Bruno Kale. Broke three Velvet Hand collectors' arms and never gave up a name. Eight years.")
         + L(WIRE, "They're moving him from the Bastion to the island prison tonight. One transport, four guards.")
         + L(O, "Then he's not getting on the boat."),
         "close": L(N, "The transport is leaving the Bastion gate. Now or never.")},
        {"id": "V06B", "title": "Jailbreak", "location": "EXT. NEXUS — THE BASTION ROAD", "kind": "kills", "amount": 10,
         "label": "Take down the transport's escort",
         "open": L(O, "Hit them before they reach the highway."),
         "close": L(BRUNO, "...Who are you?")
         + L(O, "The one who's paying your lawyer from now on.")
         + L(BRUNO, "I don't need a lawyer. I need a job.")
         + L(O, "Then get in the car.")},
        {"id": "V06C", "title": "Gone", "location": "EXT. NEXUS — TO THE HARBOUR", "kind": "drive", "to": "nexus-harbor",
         "label": "Lose the pursuit and reach the harbour",
         "open": L(SCANNER, "Prisoner escape, Bastion road. All units. Repeat, all units.")
         + L(BRUNO, "They'll close the bridges. Take the harbour road."),
         "close": L(BRUNO, "Eight years. And some kid I've never met drives me out the front gate.")
         + L(BRUNO, "I owe you. I don't say that.")
         + L(O, "Then don't. Just stay.")},
    ]},
    {"id": "V07", "title": "The Velvet Hand", "giver": BRUNO, "region": "Neon City", "world": "neon-city", "after": "", "needs": "V06",
     "underworld": {"rank": 3, "turf": "Industrial"}, "beat": "Silk Delacroix has run Neon City's underworld for twenty years. He wants a word",
     "chapters": [
        {"id": "V07A", "title": "An Invitation", "location": "EXT. NEON CITY — THE PULSE ARRAY", "kind": "cutscene", "start": "neon-pulse-array",
         "open": L(SILK, "You've been busy. My corners. My armoured car. My collectors in the hospital.")
         + L(SILK, "I've had people killed for less. But I'm a businessman, so I'm offering you a conversation first.")
         + L(SILK, "Come to Afterglow. Come alone. Leave the gangster in the car.")
         + L(BRUNO, "It's a trap.")
         + L(O, "Of course it's a trap. I'm going anyway."),
         "close": []},
        {"id": "V07B", "title": "Afterglow", "location": "EXT. NEON CITY — AFTERGLOW", "kind": "survive", "amount": 75, "to": "neon-afterglow",
         "label": "Survive the Velvet Hand's ambush",
         "open": L(N, "Thirty signatures converging on your position. He did not want a conversation.")
         + L(BRUNO, "Told you. Hold on, we're coming."),
         "close": L(BRUNO, "That's all of them. He's in the back, behind the bar. No more guards.")},
        {"id": "V07C", "title": "Twenty Years", "location": "INT. AFTERGLOW — THE BACK ROOM", "kind": "choice", "stage": "backroom",
         "prompt": "Silk Delacroix sits alone in his back room, his hands flat on the table.",
         "options": [["spare", "Spare him", "He works for you now. His people, his contacts, his debts."],
                     ["end", "End him", "No second chances. The Hand dies with its boss."]],
         "open": L(SILK, "Twenty years I built this. Every corner, every cop on the payroll, every judge.")
         + L(SILK, "And you walked in from nowhere and took it in a month.")
         + L(SILK, "So. What happens now?"),
         "by_choice": {
             "spare": L(O, "Now you work for me.")
             + L(SILK, "...Smart. A dead man's contacts die with him. A living one's are yours.")
             + L(SILK, "The Velvet Hand answers to you. I'll make the calls tonight."),
             "end": L(O, "Now it's over.")
             + L(SILK, "Then I'll see you on the other side, kid. Save me a seat.")
             + L(BRUNO, "It's done. The Hand's finished. Every corner they had is up for grabs."),
         },
         "close": L(N, "Your organisation now controls the industrial district. The city is noticing.")
         + L(WIRE, "We're not a gang anymore. We're the gang.")},
    ]},
    # ========================================================================================= ACT III — THE SYNDICATE
    {"id": "V08", "title": "The Salt Road", "giver": VANCE, "region": "Azure Isles", "world": "azure-isles", "after": "", "needs": "V07",
     "underworld": {"rank": 4, "recruit": 2}, "beat": "Everything that comes into Neon City off the books comes up the salt road through the Azure Isles",
     "chapters": [
        {"id": "V08A", "title": "The Smuggler Queen", "location": "EXT. AZURE ISLES — THE MARINA", "kind": "talk", "who": VANCE,
         "start": "az-marina", "label": "Meet Captain Vance at the Azure Marina",
         "open": L(DEX, "Nothing comes into Neon City without going through the Azure Isles first. Guns, chips, medicine, all of it.")
         + L(DEX, "Captain Vance runs the boats. She used to run them for Silk."),
         "close": L(VANCE, "So you're the one who put Silk out of business. I'd say thank you, but he paid on time.")
         + L(O, "I'll pay on time. And more.")
         + L(VANCE, "Words are cheap on the water. A Directorate cutter's been sitting on my shipyard for three days.")
         + L(VANCE, "Get it off my back and the salt road is yours.")},
        {"id": "V08B", "title": "The Cutter", "location": "EXT. AZURE ISLES — THE SHIPYARD", "kind": "survive", "amount": 60, "to": "az-yard",
         "label": "Hold the shipyard while Vance's boats slip out",
         "open": L(VANCE, "Boats go when you say. Keep that boarding party busy."),
         "close": L(VANCE, "All six boats clear. You fight like you mean it.")},
        {"id": "V08C", "title": "Landing", "location": "EXT. AZURE ISLES — CORAL BAY", "kind": "trace", "to": "az-bay", "amount": 3,
         "label": "Mark the three landing beaches in Coral Bay",
         "open": L(VANCE, "Three beaches in Coral Bay. Mark them for your people. That's the salt road."),
         "close": L(VANCE, "The road's yours. Every crate that lands in Neon City lands in your hands first.")
         + L(N, "You now control the city's smuggling routes. This is what is called a syndicate.")},
    ]},
    {"id": "V09", "title": "The House Always Loses", "giver": WIRE, "region": "Neon City", "world": "neon-city", "after": "", "needs": "V08",
     "underworld": {"rank": 4, "heists": True}, "beat": "The Crown Casino's vault holds the city's dirty money. All of it",
     "chapters": [
        {"id": "V09A", "title": "High Roller", "location": "EXT. NEON CITY — THE CROWN CASINO", "kind": "reach", "start": "neon-casino-row",
         "to": "neon-crown-casino", "label": "Walk into the Crown Casino",
         "open": L(WIRE, "Every judge, every councillor, every Directorate captain on the take keeps their money in one place.")
         + L(WIRE, "The Crown Casino's vault. Two hundred million. And they can't report it stolen.")
         + L(O, "Then it isn't stealing."),
         "close": L(DEX, "I'm at the loading dock. Bruno's on the floor. Wire's in their cameras. It's your show.")},
        {"id": "V09B", "title": "Lights Out", "location": "INT. THE CROWN CASINO", "kind": "hack", "amount": 3, "label": "Take the three power relays",
         "open": L(WIRE, "Three relays and the whole floor goes dark. Ninety seconds of nothing on the cameras."),
         "close": L(WIRE, "Lights out. Go!")},
        {"id": "V09C", "title": "The Vault", "location": "INT. THE CROWN CASINO VAULT", "kind": "hack", "amount": 1, "stage": "vault",
         "label": "Crack the main vault",
         "open": L(BRUNO, "House security's coming down the stairs. I'll keep them busy. Open that door."),
         "close": L(WIRE, "It's open. It's... all of it. It's all of it.")},
        {"id": "V09D", "title": "Cash Out", "location": "INT. THE SERVICE TUNNEL", "kind": "survive", "amount": 75,
         "label": "Hold the tunnel until the last van is clear",
         "open": L(DEX, "Vans are loading. Three trips. Hold the tunnel."),
         "close": L(DEX, "Last van's out! We're clear!")
         + L(N, "Two hundred million in untraceable money. Every powerful person in Neon City now owes you, fears you, or both.")
         + L(SABLE, "I've done this thirty years. I have never seen a crew walk out of the Crown. The Grand Casino will be next, and everyone knows it.")},
    ]},
    {"id": "V10", "title": "Heat", "giver": BRUNO, "region": "Neon City", "world": "neon-city", "after": "", "needs": "V09",
     "underworld": {"rank": 4}, "beat": "Inspector Okafor has wanted you since the armoured car. Tonight she has a warrant",
     "chapters": [
        {"id": "V10A", "title": "The Warrant", "location": "INT. NEON CITY — THE UNDERCITY SAFEHOUSE", "kind": "cutscene", "start": "undercity",
         "open": L(OKAFOR, "This is Inspector Renata Okafor, Directorate Organised Crime. The building is surrounded.")
         + L(OKAFOR, "I have a warrant for every person inside. Come out with your hands where I can see them.")
         + L(BRUNO, "Somebody talked.")
         + L(O, "Then we find out who later. Right now, we hold."),
         "close": []},
        {"id": "V10B", "title": "Siege", "location": "INT. THE UNDERCITY SAFEHOUSE", "kind": "survive", "amount": 90,
         "label": "Hold the safehouse against the Directorate raid",
         "open": L(WIRE, "I need ninety seconds to wipe the servers. Everything we've got is on them."),
         "close": L(WIRE, "Wiped. They've got nothing. Tunnel's open.")},
        {"id": "V10C", "title": "Face to Face", "location": "EXT. THE UNDERCITY", "kind": "talk", "who": OKAFOR, "to": "neon-metro",
         "label": "Slip out through the metro",
         "open": L(N, "There is one person at the metro exit. She is alone. She is waiting for you."),
         "close": L(OKAFOR, "I knew you'd come out this way. I've been reading your file for months.")
         + L(OKAFOR, "I can't prove a thing. Your hacker saw to that. But I know.")
         + L(O, "Then why are you alone?")
         + L(OKAFOR, "Because half my unit is on Silk's old payroll, and now it's yours. I wanted to see your face.")
         + L(OKAFOR, "Run your city. I'll be there the day you slip.")},
    ]},
    {"id": "V11", "title": "A Seat at the Table", "giver": CALLOW, "region": "Neon City", "world": "neon-city", "after": "", "needs": "V10",
     "underworld": {"rank": 5, "faction": True}, "beat": "The Ascendancy sends an envoy. They want to make you an offer",
     "chapters": [
        {"id": "V11A", "title": "The Envoy", "location": "INT. NEON CITY — THE VELVET CIRCUIT PENTHOUSE", "kind": "talk", "who": CALLOW,
         "start": "neon-velvet-circuit", "label": "Meet the Ascendancy's envoy",
         "open": L(SABLE, "The Ascendancy want a meeting. They don't ask twice. Go, and watch your back."),
         "close": L(CALLOW, "You've done in a season what took Silk Delacroix twenty years. The Ascendancy admires efficiency.")
         + L(CALLOW, "The world is breaking. Factions will rule what's left. We'd like you inside the tent, not outside it.")
         + L(CALLOW, "A captaincy. Our protection. Our reach. In exchange, Neon City answers to us, through you.")},
        {"id": "V11B", "title": "The Offer", "location": "INT. THE PENTHOUSE", "kind": "choice", "stage": "backroom",
         "prompt": "Envoy Callow slides an Ascendancy seal across the table.",
         "options": [["seat", "Take the seat", "Join the Ascendancy as a Captain. Their protection, their reach, their rules."],
                     ["crown", "Refuse it", "Neon City answers to nobody but you. Found your own syndicate."]],
         "open": L(CALLOW, "Take your time. Take the rest of your life, if you like. It may be short either way."),
         "by_choice": {
             "seat": L(O, "Captain. I like the sound of that.")
             + L(CALLOW, "Wise. The Ascendancy takes care of its own. Welcome to the table.")
             + L(N, "You are now a Captain of the Ascendancy. I hope you read the terms."),
             "crown": L(O, "Tell your masters Neon City has one already.")
             + L(CALLOW, "Bold. The Ascendancy will remember this.")
             + L(O, "So will everyone else.")
             + L(N, "You have founded your own faction. The Ascendancy now considers you a rival power."),
         },
         "close": L(BRUNO, "Whatever you picked, boss, the whole city heard about it before you left the building.")},
    ]},
    {"id": "V12", "title": "Kingpin", "giver": SABLE, "region": "Neon City", "world": "neon-city", "after": "", "needs": "V11",
     "underworld": {"rank": 6, "turf": "Corporate Row", "recruit": 2}, "beat": "Everybody who wanted your city is coming for it on the same night",
     "chapters": [
        {"id": "V12A", "title": "The Long Night", "location": "EXT. NEON CITY — CASINO ROW", "kind": "cutscene", "start": "neon-casino-row",
         "open": L(SABLE, "Every crew you put out of business, every Hand loyalist, every rival who smelled weakness.")
         + L(SABLE, "They've all picked tonight. They're coming for the Crown.")
         + L(WIRE, "Forty, fifty of them. Maybe more.")
         + L(O, "Then tonight the city finds out who runs it."),
         "close": []},
        {"id": "V12B", "title": "The Crown", "location": "EXT. THE CROWN CASINO", "kind": "kills", "amount": 18, "to": "neon-crown-casino",
         "label": "Break the rival crews at the Crown Casino",
         "open": L(BRUNO, "Front doors. I've got your back. I've always got your back."),
         "close": L(DEX, "They're falling back! They're running!")},
        {"id": "V12C", "title": "Last Stand", "location": "EXT. CASINO ROW", "kind": "survive", "amount": 90,
         "label": "Hold Casino Row until dawn",
         "open": L(WIRE, "One more wave. Everything they've got left. Then it's over, one way or another."),
         "close": L(SABLE, "Dawn. Look at that. Thirty years I've watched people try to own this city.")
         + L(SABLE, "You're the first one who did it.")
         + L(DEX, "Kingpin of Neon City. You want me to paint that on something?")
         + L(BRUNO, "Paint it on everything.")
         + L(N, "Every district, every corner, every route in and out. The city is yours.")
         + L(N, "I will be honest. I did not think you would live this long.")
         + L(O, "Neither did they.")},
    ]},
]
