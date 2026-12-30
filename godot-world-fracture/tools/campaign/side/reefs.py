"""The Shattered Reefs: Echo Isles, Echo Ruins, the Ancient Vault, Driftmarker, the Sunken Spire, the Deep, Echo Piers."""
from regional_common import *
R, W = "Shattered Reefs", "shattered-reefs"
MISSIONS = [
    mission("SR01", "The Piermaster's Tide Table", "character", "PIERMASTER OLU", R, W, "37", "The tides have stopped following the moon and the piermaster can't schedule a single boat", [
        ch("talk", "A Table Gone Wrong", "EXT. ECHO PIERS — THE HARBOUR OFFICE", "Meet Piermaster Olu", ["PIERMASTER OLU| Forty years I've read the tide. This week it comes in at noon, goes out at one, comes in again at two. Like it's breathing wrong."], ["PIERMASTER OLU| Something under the water's pulling it. Find what."], who="PIERMASTER OLU", start="sr-port"),
        ch("trace", "Where the Water Goes", "EXT. THE DRIFTMARKER SHALLOWS", "Follow the pull of the water", ["N| The currents all point at one spot. Like a drain."], []),
        ch("kills", "The Drain", "EXT. DRIFTMARKER — THE WHIRLPOOL", "Clear what feeds the whirlpool", ["N| Reef leviathan young. They're swimming in circles. Breaking the pattern should stop it."], ["N| Tide's turning on time. Listen to the harbour bell. Slow. Steady."], amount=6),
    ]),
    mission("SR02", "Salvage Rights", "character", "NERA THORNE", R, W, "37", "A salvager claims a wreck on the reef and a diver dies defending her claim", [
        ch("talk", "A Claim in Dispute", "EXT. ECHO PIERS — THE SALVAGE YARD", "Speak with Nera Thorne", ["NERA THORNE| It's my wreck. I found it, I staked it, I paid the fee. Now Harbour Guard says it's evidence. A man died on it. A man I hired."], ["NERA THORNE| I want to know what killed him before I dive it again."], who="NERA THORNE", start="sr-port"),
        ch("reach", "The Wreck", "EXT. THE REEF — THE WRECK OF THE HOLLOW GULL", "Dive the wreck", ["N| It's a cargo ship. Pre-Fracture. The hold is open."], []),
        ch("kills", "In the Hold", "INT. THE HOLLOW GULL — THE CARGO HOLD", "Fight through the hold", ["N| Something nested in the cargo. It's defending a clutch."], ["N| Eggs. Hundreds of them. He died protecting that nest from men who wanted it for the market."], amount=7),
    ]),
    mission("SR03", "A Song in the Echo", "character", "VESNA", R, W, "40", "A singer hears her own voice coming back in the ruins, singing words she never wrote", [
        ch("talk", "Her Voice, Late", "EXT. ECHO ISLES — THE AMPHITHEATRE", "Find Vesna at the amphitheatre", ["VESNA| I sing, and the ruins sing back. Not the same song. A verse I haven't written. Every night, a new one."], ["VESNA| I need to know whose words they are."], who="VESNA", start="sr-echo"),
        ch("reach", "Into the Ruins", "EXT. ECHO RUINS — THE LOWER CHAMBER", "Follow the echo to its source", ["N| The stone remembers. The Echo Ruins keep a recording of everyone who ever sang in them."], []),
        ch("talk", "Her Own Verse", "EXT. ECHO ISLES — THE AMPHITHEATRE", "Tell Vesna what you found", [], ["N| The words are hers. Years from now, she'll write them. The stone heard her sing them first.", "VESNA| Then I'd better write them well."], who="VESNA", to="sr-echo"),
    ]),
    mission("SR04", "Little Brother, Big Reef", "character", "DECKHAND MARCO", R, W, "48", "A boy dives for his brother's lost boat and won't leave the water until he finds it", [
        ch("talk", "Waterlogged", "EXT. ECHO PIERS — THE LOWER DOCK", "Find Marco on the lower dock", ["DECKHAND MARCO| Enzo's boat went out in the storm. They found the sail. Not him. I'm going down till I find the hull."], ["DECKHAND MARCO| I can't hold my breath long enough. Will you go?"], who="DECKHAND MARCO", start="sr-port"),
        ch("reach", "The Sunken Hull", "EXT. THE REEF — THE SHALLOWS", "Reach the sunken hull", ["N| It's in forty feet. There's an air pocket. Someone's inside."], []),
        ch("kills", "The Air Pocket", "INT. THE SUNKEN HULL", "Clear what's circling the hull", ["N| Reef jackals. They've been waiting for the air to run out."], ["ENZO| I stayed with the engine. It was dry. You're not the harbour guard.", "P| No. Your brother sent us."], amount=5),
    ]),
    mission("SR05", "The Vault Keeper's Cat", "character", "MAREN", R, W, "50", "A vault keeper's cat has stolen the key to the Ancient Vault", [
        ch("talk", "A Missing Key", "EXT. THE ANCIENT VAULT — THE ENTRANCE", "Meet Maren at the Vault", ["MAREN| I've kept this door shut twenty years. Last night my cat took the key. She's black, she's called Ledger, and she loves to climb."], ["MAREN| She went into the rocks. Please be gentle."], who="MAREN", start="sr-vault"),
        ch("trace", "Pawprints", "EXT. THE VAULT HEIGHTS", "Follow Ledger", ["N| Small prints. A few drops of wet. She's very pleased with herself."], []),
        ch("talk", "Ledger Returns", "EXT. THE ANCIENT VAULT — THE ENTRANCE", "Return the key", [], ["MAREN| There you are, you thief. And here's my key. Thank you. Truly."], who="MAREN", to="sr-vault"),
    ]),
    mission("SR06", "Harbour Guard Trial", "faction", "CAPTAIN IRIS DOYLE", R, W, "50", "The Harbour Guard test a new recruit and need a stranger to play the villain", [
        ch("talk", "A Little Theatre", "EXT. ECHO PIERS — THE GUARD HOUSE", "Visit Captain Doyle", ["CAPTAIN IRIS DOYLE| My recruit's nervous. I want her blooded. I need a stranger to run through the docks, make a mess and let her catch you."], ["CAPTAIN DOYLE| Nothing real. Rubber rounds. Mostly."], who="CAPTAIN IRIS DOYLE", start="sr-port"),
        ch("drive", "The Chase", "EXT. ECHO PIERS — THE DOCKSIDE", "Lead the chase", ["N| Don't make it too easy."], [], to="sr-drift"),
        ch("kills", "Real Trouble", "EXT. DRIFTMARKER — THE FLOATS", "Back up the recruit", ["N| Those aren't Doyle's people. Someone else saw the chase and thought they'd join in."], ["CAPTAIN IRIS DOYLE| She held. Under real fire, she held. Good."], amount=5),
    ]),
    mission("SR07", "Reef Diplomacy", "faction", "AMBASSADOR TEO HALVORSEN", R, W, "62", "Three island factions are about to sign a reef treaty, and someone is trying to stop it", [
        ch("talk", "A Table in the Sea", "EXT. ECHO ISLES — THE TREATY PAVILION", "Meet Ambassador Halvorsen", ["TEO HALVORSEN| Three delegations arrive tomorrow. One poisoned wine glass and it falls apart."], ["TEO HALVORSEN| Stand watch. Quietly."], who="TEO HALVORSEN", start="sr-echo"),
        ch("survive", "The Night Before", "EXT. ECHO ISLES — THE TREATY PAVILION", "Guard the pavilion", ["N| Boats at the jetty. Not delegates."], ["N| That's the last of them. The saboteurs had a boat and a plan. They don't have either now."], amount=40),
        ch("talk", "Signed", "EXT. ECHO ISLES — THE TREATY PAVILION", "Witness the signing", [], ["TEO HALVORSEN| Three signatures. And one witness. If you want your name on it, there's room."], who="TEO HALVORSEN", to="sr-echo"),
    ]),
    mission("SR08", "Divers' Union", "faction", "FOREWOMAN KESA", R, W, "62", "Reef divers strike over a spire that makes their ears bleed", [
        ch("talk", "No Dive Today", "EXT. ECHO PIERS — THE DIVERS' HALL", "Speak with Foreman Kesa", ["FOREWOMAN KESA| We're not going down near the Spire. The sound it makes burst two of my crew's eardrums. The owners say go anyway."], ["FOREWOMAN KESA| Find out what it is. Then we'll talk."], who="FOREWOMAN KESA", start="sr-port"),
        ch("reach", "The Sunken Spire", "EXT. THE SUNKEN SPIRE", "Dive to the Spire", ["N| It's resonating. At a pitch just under hearing. It's tuning itself to something."], []),
        ch("hack", "Mute the Spire", "INT. THE SUNKEN SPIRE — THE TUNING CHAMBER", "Damp the resonator", ["N| An old tuning fork the size of a tower. Dampen it."], ["N| Quiet. The divers can go back."]),
    ]),
    mission("SR09", "The Drifting Isle", "event", "RADIO — DRIFTMARKER", R, W, "37", "A whole island is drifting toward the shipping lane", [
        ch("cutscene", "An Island Underway", "EXT. DRIFTMARKER — THE LOOKOUT", "Reach the lookout", ["RADIO| Driftmarker to all vessels. An island is moving. Yes, an island. Heading north-north-east at six knots.", "N| It's a Fracture-grown reef raft. It's heading for the shipping lane."], [], start="sr-drift"),
        ch("survive", "Tow Line", "EXT. THE DRIFTING ISLE", "Hold the tow line while the tugs turn it", ["N| Tugs are hooked up. Keep everything off the line."], ["N| It's turning. Slowly. The shipping lane is clear."], amount=45),
    ]),
    mission("SR10", "Echo Storm", "event", "RADIO — ECHO PIERS", R, W, "48", "Every sound made on the reef returns a hundred times louder", [
        ch("cutscene", "A Shout Comes Back", "EXT. ECHO PIERS — THE QUAY", "Hear the storm roll in", ["RADIO| Echo Piers to all hands. Do not shout. Do not whistle. Anything you say will come back, and louder.", "N| It's the ruins. They're repeating everything."], [], start="sr-port"),
        ch("hack", "Silence the Ruins", "EXT. ECHO RUINS — THE RESONATOR", "Reach the resonator and mute it", ["N| It's a sound amplifier. A very old one. Quietly now."], ["N| Quiet. And the quiet's very beautiful."]),
        ch("kills", "What the Echo Woke", "EXT. ECHO RUINS — THE LOWER COURT", "Hold the court", ["N| Everything shouted for a day drew them out of the water."], [], amount=6),
    ]),
    mission("SR11", "Deep Signal", "event", "RADIO — THE DEEP", R, W, "62", "Something knocks on the hulls of ships passing over the Deep", [
        ch("cutscene", "Knocking from Below", "EXT. THE DEEP — A FISHING BOAT", "Reach the fishing boat", ["RADIO| Fishing vessel Marguerite to Echo Piers. Something's knocking on the hull. Three taps. Three taps. Three taps.", "N| It's a pattern. Someone is asking for a reply."], [], start="sr-deep"),
        ch("survive", "Answer in Kind", "EXT. THE DEEP — A FISHING BOAT", "Hold the deck while the knocking continues", ["N| Whatever's below it doesn't want us gone. It wants to be heard."], ["N| It stopped. And left a gift: a smooth, white shell. As big as a door."], amount=40),
    ]),
    mission("SR12", "Vault Open Day", "event", "MAREN", R, W, "50", "The Ancient Vault opens once a year and every thief on the reef knows the date", [
        ch("talk", "Once a Year", "EXT. THE ANCIENT VAULT — THE ENTRANCE", "Meet Maren at the Vault", ["MAREN| One day a year the door unlocks itself. Tourists come to look. So do thieves. Help me keep the peace."], ["MAREN| I'll watch the door. You watch everyone else."], who="MAREN", start="sr-vault"),
        ch("survive", "Visiting Hours", "EXT. THE ANCIENT VAULT — THE ENTRANCE", "Keep the entrance until sundown", ["N| Thieves and tourists, and they look exactly the same."], ["MAREN| Sundown. The door's shut. Nothing taken. For the first time in nineteen years."], amount=45),
    ]),
]
