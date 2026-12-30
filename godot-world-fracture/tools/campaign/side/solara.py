"""Solara and the Glasswind Basin: Dune Gate, the Ribcage, the Sun Colonnade, the solar array, the sunken arcology."""
from regional_common import *
R, W = "Solara Desert", "solara"
MISSIONS = [
    mission("SO01", "Water for the Dune Gate", "character", "WELL-MASTER YUSRA", R, W, "14", "The Dune Gate well is dry and the well-master won't leave it", [
        ch("talk", "A Dry Well", "EXT. DUNE GATE OUTPOST — THE WELL", "Talk to Well-Master Yusra", ["WELL-MASTER YUSRA| Sixty years it's given water. Yesterday it gave sand. I'll not leave it till I know why."], ["WELL-MASTER YUSRA| Climb down. Look. My knees can't."], who="WELL-MASTER YUSRA", start="solara-dunegate"),
        ch("reach", "Down the Shaft", "INT. THE DUNE GATE WELL — THE SHAFT", "Descend the well", ["N| The shaft's blocked at the bottom by something solid and warm."], []),
        ch("kills", "The Plug", "INT. THE DUNE GATE WELL — THE BOTTOM", "Clear what's blocking the spring", ["N| A burrower. A big one. It's sleeping on the spring."], ["N| The water's running again. Cold and sweet."], amount=5),
    ]),
    mission("SO02", "The Ribcage Guide", "character", "GUIDE SAMIRA", R, W, "14", "A desert guide takes tourists through the Ribcage and one never comes back", [
        ch("talk", "A Tourist Short", "EXT. THE RIBCAGE — THE TRAILHEAD", "Meet Guide Samira", ["GUIDE SAMIRA| I took eleven in. I brought ten out. He wandered off while I was pointing at a rock."], ["GUIDE SAMIRA| He's a banker. He'll hate it. Please."], who="GUIDE SAMIRA", start="ribcage"),
        ch("trace", "A City Shoe in the Sand", "EXT. THE RIBCAGE — THE WINDWORN HALLS", "Find the missing tourist", ["N| Polished leather. It's a very expensive shoe."], []),
        ch("kills", "Dune Wolves", "EXT. THE RIBCAGE — THE INNER COURT", "Rescue the banker", ["BANKER| I'm an excellent negotiator, but these animals refuse to be reasoned with."], ["N| He tipped Samira in advance. Generously."], amount=5),
    ]),
    mission("SO03", "The Sun Singer", "character", "ILEANA", R, W, "15", "A woman sings to the Sun Colonnade at dawn and the stones sing back", [
        ch("talk", "A Stone Choir", "EXT. THE SUN COLONNADE — THE STEPS", "Meet Ileana at the Colonnade", ["ILEANA| I sing at dawn. The columns hum a note. My mother did this. And her mother."], ["ILEANA| Last week the columns went silent. I think they're waiting for something."], who="ILEANA", start="colonnade"),
        ch("hack", "Re-tune the Columns", "EXT. THE SUN COLONNADE — THE CAPITALS", "Re-tune the crystal at the top of the columns", ["N| There's a resonator in each capital. Dust has clogged them."], []),
        ch("talk", "Dawn", "EXT. THE SUN COLONNADE — THE STEPS", "Listen at dawn", [], ["ILEANA| Can you hear it? The whole Colonnade. Thank you."], who="ILEANA", to="colonnade"),
    ]),
    mission("SO04", "Garage Hands", "character", "MECHANIC TARIK", R, W, "16", "A convoy mechanic loses his tools and can't repair the one truck that matters", [
        ch("talk", "No Wrench", "INT. THE CONVOY WORKSHOP", "Meet Mechanic Tarik", ["MECHANIC TARIK| Someone took my toolbox. Forty years of tools. The convoy leaves at dawn and the lead truck is dead."], ["MECHANIC TARIK| A thief doesn't carry that far. Try the dune market."], who="MECHANIC TARIK", start="solara-garage"),
        ch("trace", "Market Rumours", "EXT. THE DUNE PORT — THE MARKET", "Find the stall that sells wrenches", ["N| A stall selling suspiciously familiar spanners."], []),
        ch("kills", "Take It Back", "EXT. THE DUNE PORT — THE BACK ALLEY", "Take the toolbox back", ["N| The thieves aren't happy about losing a sale."], ["MECHANIC TARIK| Every tool. In order. Even the one I lost in 1998."], amount=5),
    ]),
    mission("SO05", "Solar Array Alpha", "character", "TECH RIVKA", R, W, "57", "A technician's panels turn at night, facing a sun nobody sees", [
        ch("talk", "Panels at Midnight", "EXT. SOLAR ARRAY ALPHA", "Meet Tech Rivka", ["TECH RIVKA| At midnight, the whole array turns east. Away from the dunes. Like it's tracking a second sun."], ["TECH RIVKA| I can't tell the colonel. He'll think I've cracked."], who="TECH RIVKA", start="solar-array"),
        ch("trace", "What the Panels See", "EXT. SOLAR ARRAY ALPHA — THE EAST ROW", "Follow the line of the panels", ["N| They're all pointed at a patch of sky over the sunken arcology."], []),
        ch("talk", "A Second Sun", "EXT. SOLAR ARRAY ALPHA", "Tell Rivka what you saw", [], ["TECH RIVKA| A signal from beneath the sand. The arcology is awake?", "N| Not yet. Only dreaming."], who="TECH RIVKA", to="solar-array"),
    ]),
    mission("SO06", "Caravan Law", "faction", "CARAVAN-MASTER HADI", R, W, "15", "A caravan master wants the old road rules re-learned by a new generation of drivers", [
        ch("talk", "The Old Rules", "EXT. DUNE GATE OUTPOST — THE CARAVAN YARD", "Visit Caravan-Master Hadi", ["CARAVAN-MASTER HADI| Never drive past a stranded truck. Never take the last water. Never leave a stranger in the sand. The young ones don't know them."], ["CARAVAN-MASTER HADI| Show them. Take them out. Let them see why."], who="CARAVAN-MASTER HADI", start="solara-dunegate"),
        ch("drive", "Out on the Sand", "EXT. THE GLASS FLATS", "Lead the apprentices across the dunes", ["N| Four young drivers behind you. Don't lose them."], [], to="quicksand-basin"),
        ch("survive", "A Stranded Truck", "EXT. THE QUICKSAND BASIN", "Help the stranded truck", ["N| Lesson one. Everyone stops."], ["CARAVAN-MASTER HADI| Now they know. Thank you."], amount=40),
    ]),
    mission("SO07", "Arcology Claims", "faction", "SURVEYOR TOLLIVER", R, W, "57", "Three factions each demand the sunken arcology's first salvage rights", [
        ch("talk", "A Race to the Vaults", "EXT. THE SUNKEN ARCOLOGY — THE RIM", "Talk to Surveyor Tolliver", ["SURVEYOR TOLLIVER| The Legion, the Ascendancy and the Dune Gate Compact all say they have rights. I'm the only one with a map."], ["SURVEYOR TOLLIVER| Get to the Vault door first. It'll decide who gets in."], who="SURVEYOR TOLLIVER", start="sunken-arcology"),
        ch("drive", "Race to the Vault", "EXT. THE SUNKEN ARCOLOGY — THE DUNES", "Race to the Vault door", ["N| Two other convoys on the same dune."], [], to="sunken-arcology"),
        ch("kills", "Door Guards", "EXT. THE SUNKEN ARCOLOGY — THE VAULT DOOR", "Hold the door", ["N| Both convoys have brought guns."], ["SURVEYOR TOLLIVER| First in. Fair and square. I'll write the ledger."], amount=6),
    ]),
    mission("SO08", "Refraction Run", "faction", "COURIER LEILA", R, W, "57", "A courier crew must carry a crystal across the Refraction City's shifting streets", [
        ch("talk", "Fragile", "EXT. REFRACTION CITY — THE CRYSTAL GATE", "Meet Courier Leila", ["COURIER LEILA| One crystal, the size of my fist. It sings if you jostle it. If it sings, everything in the city turns to glass."], ["COURIER LEILA| Smooth driving, please."], who="COURIER LEILA", start="cb-refraction-city"),
        ch("drive", "Smooth Hands", "EXT. REFRACTION CITY — THE MAIN STREET", "Drive the crystal through the city", ["N| It's humming a little. Easy."], [], to="cb-crystal-spire"),
        ch("survive", "Don't Let It Sing", "EXT. THE CRYSTAL SPIRE", "Hold at the Spire until it settles", ["N| It's trying to resonate with the Spire. Keep it quiet."], ["COURIER LEILA| Delivered, whole, and silent. Mother of mercy."], amount=35),
    ]),
    mission("SO09", "Sandstorm Season", "event", "RADIO — SOLARA", R, W, "14", "The first sandstorm of the year arrives with something in it", [
        ch("cutscene", "A Wall of Orange", "EXT. DUNE GATE OUTPOST", "Watch it arrive", ["RADIO| Solara Control to all. Sandstorm. Fifteen minutes. Everyone to the shelters.", "N| There's more in it than sand. Voices."], [], start="solara-dunegate"),
        ch("survive", "Shelter In Place", "EXT. DUNE GATE OUTPOST", "Hold the shelter doors", ["N| The voices want in."], ["N| It's passed. A little girl's asking whose voices those were. I don't know."], amount=45),
    ]),
    mission("SO10", "Mirage City", "event", "RANGER YASIR", R, W, "16", "A shimmering city appears in the dunes and half the garrison walks into it", [
        ch("cutscene", "A City on the Horizon", "EXT. THE GLASS FLATS", "Reach the flats", ["RANGER YASIR| Towers, domes, lights. Where there was nothing yesterday. And forty of our people just walked in.", "N| It's a Fracture mirage. It feeds on the people inside."], [], start="solara-dunegate"),
        ch("kills", "Into the Mirage", "EXT. THE MIRAGE CITY", "Pull the garrison out", ["N| The streets look real. The things walking them aren't."], ["RANGER YASIR| Forty and one. The extra one's a boy who joined them for the free ice cream."], amount=7),
    ]),
    mission("SO11", "The Quicksand Rescue", "event", "RANGER YASIR", R, W, "57", "A whole pilgrim column sinks into the Moving Quicksand Basin", [
        ch("cutscene", "Sinking", "EXT. THE QUICKSAND BASIN", "Reach the basin", ["RANGER YASIR| The Moving Basin's shifted. A pilgrim column of sixty is in it up to the knees.", "N| Hurry. It's a slow fall. But it doesn't stop."], [], start="quicksand-basin"),
        ch("survive", "Ropes and Planks", "EXT. THE QUICKSAND BASIN", "Hold the line while they are pulled out", ["N| Raiders have noticed. They want the pilgrims' donations."], ["RANGER YASIR| Sixty alive. I will tell that story at my wedding."], amount=40),
    ]),
    mission("SO12", "Sun Festival", "event", "ILEANA", R, W, "57", "The Sun Colonnade's annual festival needs a safe night", [
        ch("talk", "Festival Eve", "EXT. THE SUN COLONNADE — THE STEPS", "Join Ileana at the Colonnade", ["ILEANA| Midsummer. A thousand lanterns. Everyone dances on the steps. And somebody always starts a fight."], ["ILEANA| Keep the peace, please. Gently."], who="ILEANA", start="colonnade"),
        ch("survive", "A Thousand Lanterns", "EXT. THE SUN COLONNADE", "Keep the festival safe until dawn", ["N| They're lighting the lanterns. Beautiful. And very flammable."], ["ILEANA| Dawn. Every lantern lit and every dancer home. What a year."], amount=45),
    ]),
]
