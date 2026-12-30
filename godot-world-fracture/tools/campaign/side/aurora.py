"""Aurora Gate: the Aurora Observatory, Lake Lumen, the herders' camp, Ember Springs, Skywatch Hill."""
from regional_common import *
R, W = "Aurora Gate", "aurora-gate"
MISSIONS = [
    mission("AG01", "The Herder's Count", "character", "HERDER TOMAS", R, W, "23", "A herder is two hundred sheep short and the night sky is the wrong colour", [
        ch("talk", "Short of Sheep", "EXT. THE HERDERS' CAMP", "Find Herder Tomas at the camp", ["HERDER TOMAS| Two hundred and six ewes went out. Two hundred and six. I counted them in. I counted them out. Four are home."], ["HERDER TOMAS| They went up toward the lake. I'm too lame to follow. Please."], who="HERDER TOMAS", start="ag-camp"),
        ch("trace", "Hoof Prints to the Water", "EXT. LAKE LUMEN — THE SHORE", "Follow the flock's trail", ["N| Hundreds of hooves, all heading one way, all in step. They're being led."], []),
        ch("kills", "The Shepherd Light", "EXT. LAKE LUMEN — THE SHALLOWS", "Break the lights that are herding the flock", ["N| Aurora wisps. They've mistaken the sheep for the first people they ever protected."], ["N| The flock's whole. They'll walk home by themselves now."], amount=6),
    ]),
    mission("AG02", "A Star for Pilar", "character", "PILAR", R, W, "23", "A girl wants to see her father's star through the observatory telescope before it sets", [
        ch("talk", "Star Number Eleven", "EXT. AURORA OBSERVATORY — THE STEPS", "Meet Pilar on the observatory steps", ["PILAR| My father named a star for me before he died. They say the big telescope can see it. But the doors are shut."], ["PILAR| Can you open them? Please. It sets in an hour."], who="PILAR", start="ag-observatory"),
        ch("hack", "The Locked Dome", "INT. AURORA OBSERVATORY — THE DOME CONTROL", "Unlock the dome", ["N| The dome's locked down by the Fracture alarm. The lock is old, and stubborn."], ["N| It's turning. Slowly."]),
        ch("talk", "Her Star", "INT. AURORA OBSERVATORY — THE DOME", "Show Pilar the star", [], ["PILAR| That one. The small one? It's... it's winking at me.", "N| That's a binary. Two stars close together. Tell her it's him and a friend."], who="PILAR", to="ag-observatory"),
    ]),
    mission("AG03", "Springs Run Cold", "character", "BATHKEEPER NAMI", R, W, "30", "The hot springs have gone cold and the town's only income with them", [
        ch("talk", "A Cold Bath", "EXT. EMBER SPRINGS — THE POOLS", "Speak with Bathkeeper Nami", ["BATHKEEPER NAMI| Ember Springs hasn't been cold in nine hundred years. Yesterday I put my hand in and it was ice."], ["NAMI| Something plugged the vent. Please. I've guests booked into spring."], who="BATHKEEPER NAMI", start="ag-springs"),
        ch("kills", "The Plug", "EXT. EMBER SPRINGS — THE VENT CAVE", "Clear the vent cave", ["N| The vent is sealed with a cluster of Fracture ice. It's feeding on the heat."], ["N| Break it. Carefully. It's holding in a pressure."], amount=7),
        ch("talk", "Steam Again", "EXT. EMBER SPRINGS — THE POOLS", "Tell Nami the water runs warm", [], ["NAMI| I can feel it from here. The whole hillside's breathing out. Come in sometime. On the house. All your life."], who="BATHKEEPER NAMI", to="ag-springs"),
    ]),
    mission("AG04", "The Night Clerk", "character", "CLERK DOUGAL", R, W, "30", "The airport's night clerk keeps logging flights that haven't landed yet", [
        ch("talk", "Tomorrow's Arrivals", "INT. AURORA GATE AIRPORT — THE TERMINAL", "Find Clerk Dougal at the airport", ["CLERK DOUGAL| I log them in at night. A seven-forty from Skyhaven. A nine-ten from Nexus. They haven't taken off. They all do, the next day, right on time."], ["CLERK DOUGAL| I'm not mad. I'm just scared of what else I've written down."], who="CLERK DOUGAL", start="ag-airport"),
        ch("trace", "The Log Book", "INT. AURORA GATE AIRPORT — THE BACK OFFICE", "Follow the log to its source", ["N| It's a signal. It's writing into the terminal a day ahead. Someone's reading the future off the sky."], []),
        ch("hack", "Cut the Line", "INT. AURORA GATE AIRPORT — THE RELAY ROOM", "Cut the line", ["N| Cut it. A day's warning isn't a gift when it's all disasters."], ["CLERK DOUGAL| The log's blank. Oh, bless you. It's blank."]),
    ]),
    mission("AG05", "The Glass Heron", "character", "RANGER BRIN", R, W, "58", "A ranger tracks a heron made of aurora light that lives on Lake Lumen", [
        ch("talk", "Something on the Water", "EXT. LAKE LUMEN — THE JETTY", "Meet Ranger Brin at the jetty", ["RANGER BRIN| Every dawn there's a heron out there. Tall as a man. I could see through it.", "N| An aurora echo. A memory of a bird, kept alive by light."], ["RANGER BRIN| Poachers are after it. They've heard the glass fetches a price."], who="RANGER BRIN", start="ag-lake"),
        ch("kills", "The Poachers", "EXT. LAKE LUMEN — THE REED BEDS", "Stop the poachers", ["N| Five of them with nets. Don't let them close the nets."], ["N| The heron's watching from the far bank. It hasn't moved."], amount=5),
        ch("talk", "Dawn Over Lumen", "EXT. LAKE LUMEN — THE JETTY", "Walk the shore with Brin at dawn", [], ["RANGER BRIN| There. Look. It's standing in the sun. Not afraid of us at all."], who="RANGER BRIN", to="ag-lake"),
    ]),
    mission("AG06", "Keepers of the Dome", "faction", "ASTRONOMER ELIAS VOSK", R, W, "58", "The observatory's astronomers want a stolen lens back before an eclipse", [
        ch("talk", "A Lens Is Missing", "INT. AURORA OBSERVATORY — THE LOBBY", "Visit Astronomer Vosk", ["ELIAS VOSK| The four-metre lens, gone. The eclipse is in three days, and without it we won't see the thing we're waiting for."], ["ELIAS VOSK| A trader saw a cart heading up Skywatch Hill. Please."], who="ELIAS VOSK", start="ag-observatory"),
        ch("drive", "Up Skywatch Hill", "EXT. THE ROAD TO SKYWATCH HILL", "Drive after the cart", ["N| There. The cart's overturned. They left in a hurry."], [], to="ag-hill"),
        ch("kills", "The Thieves", "EXT. SKYWATCH HILL — THE SUMMIT", "Take the lens back", ["N| They're trying to carry it down the far side. It's heavy. They're slow."], ["N| Not a scratch. It's still perfect."], amount=6),
    ]),
    mission("AG07", "Herders' Truce", "faction", "ELDER SAMUEL", R, W, "64", "Two herding families are going to war over the same spring pasture", [
        ch("talk", "Fences in the Night", "EXT. THE HERDERS' CAMP — THE COUNCIL FIRE", "Meet Elder Samuel", ["ELDER SAMUEL| The Brannigans put up a fence. The Ostrows tore it down. Now it's guns. I'm too old to stop it. They don't listen to the old."], ["ELDER SAMUEL| They might listen to you."], who="ELDER SAMUEL", start="ag-camp"),
        ch("reach", "The Disputed Pasture", "EXT. THE UPPER PASTURE", "Reach the pasture before the families do", ["N| Two groups heading for the same ridge. About two minutes."], []),
        ch("choice", "Whose Grass", "EXT. THE UPPER PASTURE — THE FENCE LINE", "Settle the dispute", ["N| It's up to you. They'll accept whatever you say."], [], prompt="Both families wait on your word.", options=[["share", "Share the pasture", "Open the fence. Graze it by season, one family each half-year."], ["divide", "Split it", "Run a new fence down the middle and be done with it."]], by_choice={"share": lines("ELDER SAMUEL| A shared pasture. It's what their grandfathers did. They'll hate it for a year, then forget why."), "divide": lines("ELDER SAMUEL| A fence down the middle. Clean. They'll resent it equally, and that's the beginning of peace.")}),
    ]),
    mission("AG08", "Night Shift at the Dome", "faction", "TECH IMANI", R, W, "64", "The observatory's night crew must keep a Fracture signal logged without being pulled into it", [
        ch("talk", "A Signal at Midnight", "INT. AURORA OBSERVATORY — THE CONTROL ROOM", "Join Tech Imani in the control room", ["TECH IMANI| It's the same signal the Dominion used. It hits the dome at midnight and I have to log it. But it gets under your skin."], ["TECH IMANI| Stay with me. If I start answering it, pull me back."], who="TECH IMANI", start="ag-observatory"),
        ch("survive", "Don't Answer", "INT. AURORA OBSERVATORY — THE CONTROL ROOM", "Keep Imani logging until the signal fades", ["N| It's trying to get her to key her mic. Don't let her."], ["TECH IMANI| Forty minutes. I logged all of it. Look. It was a name. Just one name. Over and over."], amount=40),
    ]),
    mission("AG09", "Aurora Storm", "event", "RADIO — AURORA GATE", R, W, "23", "A solar storm lights the whole sky and the power fails across the valley", [
        ch("cutscene", "The Sky Burns Green", "EXT. AURORA GATE — THE TOWN SQUARE", "Watch the sky", ["RADIO| All of Aurora Gate. The sky is not on fire. Repeat, the sky is not on fire. Power will fail shortly.", "N| The light is Fracture-charged. It will knock out every circuit in the valley."], [], start="ag-town"),
        ch("survive", "The Blackout", "EXT. AURORA GATE — THE TOWN SQUARE", "Keep the square safe in the dark", ["N| The dark's drawing things in from the hills."], ["N| Power's back. The sky's calming. Listen. Everyone's talking at once."], amount=45),
    ]),
    mission("AG10", "The Frozen Lake", "event", "RANGER BRIN", R, W, "30", "Lake Lumen freezes in an hour, trapping a ferry in the middle", [
        ch("cutscene", "Ice in an Hour", "EXT. LAKE LUMEN — THE JETTY", "Reach the jetty", ["RANGER BRIN| The ferry's halfway across. And the ice is crossing faster than it can turn.", "N| It's Fracture frost. It will crack the hull in minutes."], [], start="ag-lake"),
        ch("drive", "Race the Ice", "EXT. LAKE LUMEN — THE SHORE ROAD", "Drive to the far shore", ["N| Reach the ferry's landing and drop the ramp before the ice does."], [], to="ag-springs"),
        ch("survive", "Hold the Gangway", "EXT. LAKE LUMEN — THE FAR LANDING", "Keep the gangway clear while the ferry unloads", ["N| Frost wraiths coming off the ice."], ["RANGER BRIN| Every one of them. Sixty-one aboard and sixty-one ashore."], amount=40),
    ]),
    mission("AG11", "Skywatch Vigil", "event", "ELDER SAMUEL", R, W, "58", "The whole valley climbs Skywatch Hill to watch a Fracture eclipse", [
        ch("reach", "The Climb", "EXT. THE ROAD TO SKYWATCH HILL", "Climb Skywatch Hill", ["ELDER SAMUEL| Everyone goes up for the eclipse. It's a tradition older than the Fracture. Come. The whole valley's waiting.", "N| Something else is coming up the hill with them."], [], start="ag-hill"),
        ch("kills", "Gatecrashers", "EXT. SKYWATCH HILL — THE SUMMIT", "Hold the summit", ["N| Raiders. They've come for the crowd."], ["N| Quiet. The moon's going over the sun. Look up."], amount=6),
    ]),
    mission("AG12", "The Gate Opens", "event", "AIR TRAFFIC — AURORA GATE", R, W, "64", "A convoy of refugees arrives at the airport with no papers and no beds", [
        ch("cutscene", "Strangers at the Terminal", "INT. AURORA GATE AIRPORT — THE TERMINAL", "Reach the terminal", ["AIR TRAFFIC| Four planes in an hour. Three hundred people, no manifests, no passports. They're from the Dominion border.", "N| They're scared. And there isn't enough of anything."], [], start="ag-airport"),
        ch("survive", "Find Them Beds", "EXT. AURORA GATE — THE TOWN", "Escort the convoy into town", ["N| Some of the town's afraid of them. Make sure no one throws a stone."], ["N| Every door in Aurora Gate opened. I don't think anyone told them to."], amount=45),
    ]),
]
