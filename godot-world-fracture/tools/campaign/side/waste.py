"""The Wastelands: Rust Port, the scrapyard, Dust Rose, the raider camps, the Crater, the Old Highway, the Vault Gate."""
from regional_common import *
R, W = "The Wastelands", "wastelands"
MISSIONS = [
    mission("WL01", "Scrap Saint", "character", "MOTHER CABLE", R, W, "20", "A woman builds a chapel out of wrecks and wants one last bell", [
        ch("talk", "A Chapel of Cars", "EXT. THE SCRAPYARD — THE CHAPEL", "Visit Mother Cable", ["MOTHER CABLE| I've been welding a chapel for ten years out of whatever the dust gave me. All it lacks is a bell."], ["MOTHER CABLE| There's a church bell in a crashed bus on the Old Highway. I can't lift it. You can."], who="MOTHER CABLE", start="wl-scrapyard"),
        ch("drive", "The Bus on the Highway", "EXT. THE OLD HIGHWAY", "Drive to the crashed bus", ["N| Raiders have been stripping it for scrap. They haven't found the bell yet."], [], to="wl-old-highway"),
        ch("kills", "Strip the Strippers", "EXT. THE OLD HIGHWAY — THE WRECK", "Clear the scavengers", ["N| Six of them. They'll melt the bell for the brass."], ["N| It's heavy. Beautiful, though. The clapper's still on."], amount=6),
    ]),
    mission("WL02", "Dust Rose Rider", "character", "ROSA CALDERON", R, W, "20", "A racer wants to run the Dust Rose without a map, just to see what's out there", [
        ch("talk", "No Map", "EXT. DUST ROSE — THE STARTING LINE", "Meet Rosa Calderon", ["ROSA CALDERON| The Dust Rose is where the wasteland blooms, they say. Nobody who goes out comes back with the same story. I want to see it for myself."], ["ROSA CALDERON| I need a second pair of eyes. And a second gun."], who="ROSA CALDERON", start="wl-dust-rose"),
        ch("drive", "Into the Bloom", "EXT. THE DUST ROSE", "Drive the Dust Rose", ["N| The ground's turned red. It's the dust. A Fracture bloom, flowering in the sand."], [], to="wl-crater"),
        ch("talk", "Her Story", "EXT. THE CRATER — THE RIM", "Share the view", [], ["ROSA CALDERON| It's a flower. A whole valley of them. Made out of rust.", "N| Tell no one. They'll want to build on it."], who="ROSA CALDERON", to="wl-crater"),
    ]),
    mission("WL03", "The Quartermaster's Ledger", "character", "QUARTERMASTER VANE", R, W, "24", "The Legion's quartermaster is short by twelve crates and knows who took them", [
        ch("talk", "Twelve Crates", "EXT. THE LEGION QUARTERMASTER'S POST", "Meet Quartermaster Vane", ["QUARTERMASTER VANE| Twelve crates of rations vanished from my store. The thief left a note: 'Sorry. The kids were hungry.'"], ["QUARTERMASTER VANE| I don't want him punished. I want to know how many kids."], who="QUARTERMASTER VANE", start="legion-quartermaster"),
        ch("trace", "A Trail of Crumbs", "EXT. THE WASTELAND TOWN — THE BACK STREETS", "Follow the ration crates", ["N| A small cart, one wheel bent. Heading for the old school."], []),
        ch("talk", "Fourteen Children", "EXT. THE WASTELAND TOWN — THE OLD SCHOOL", "Tell Vane what you found", [], ["QUARTERMASTER VANE| Fourteen. And a teacher with a bad leg. Then they eat as long as I'm quartermaster. Lose the crates from the books."], who="QUARTERMASTER VANE", to="legion-quartermaster"),
    ]),
    mission("WL04", "Garage Rules", "character", "BIG DEE", R, W, "24", "The Rust-Runner Garage's boss wants her best mechanic back from a rival crew", [
        ch("talk", "A Mechanic Short", "INT. THE RUST-RUNNER GARAGE", "Meet Big Dee", ["BIG DEE| Joss was the best wrench in the wastes. Last week the Hollow Crown crew offered him double. He took it."], ["BIG DEE| I don't want to beat him up. I want to ask him why."], who="BIG DEE", start="waste-garage"),
        ch("reach", "The Crown's Pit", "EXT. THE HOLLOW CROWN", "Reach the Hollow Crown's pit", ["N| He's on the pit floor, working. There's a guard behind him."], []),
        ch("kills", "Joss Decides", "EXT. THE HOLLOW CROWN — THE PIT", "Clear the guards", ["JOSS| I didn't take their money to leave. I took it to pay Dee's debts. Tell her I'll be home by Friday."], ["N| That's a very expensive way to be loyal."], amount=5),
    ]),
    mission("WL05", "The Last Rain", "character", "OLD MARU", R, W, "39", "An old woman wants to stand in rain one more time and has heard of a storm", [
        ch("talk", "A Cloud on the Horizon", "EXT. WASTELAND TOWN — THE WATER TOWER", "Visit Old Maru", ["OLD MARU| There's a storm out over the Crater. A real one. Forty years since I felt rain. I want to be standing in it."], ["OLD MARU| I can't walk that far. Carry me? Please."], who="OLD MARU", start="wl-town"),
        ch("drive", "To the Crater", "EXT. THE ROAD TO THE CRATER", "Drive Old Maru to the storm", ["N| The storm's real. It's unusual enough to be a Fracture rain. It'll taste of metal."], [], to="wl-crater"),
        ch("survive", "Keep Her Dry of Danger", "EXT. THE CRATER — THE RIM", "Guard Old Maru while the storm passes", ["N| Raiders have smelled the water. They'll want to collect it."], ["OLD MARU| It tastes like rust. Isn't it wonderful?"], amount=40),
    ]),
    mission("WL06", "Raider Parley", "faction", "WARLORD HEX", R, W, "39", "A raider boss wants to talk and nobody on the Frontier trusts her to keep it short", [
        ch("talk", "A White Flag", "EXT. THE RAIDER CAMPS — THE GATE", "Meet Warlord Hex", ["WARLORD HEX| I'm told you're the only Operator they'll let in. I want to talk. Ten minutes, no shooting."], ["WARLORD HEX| My people are hungry. The Legion's closed the roads. I can't feed them without raiding."], who="WARLORD HEX", start="wl-raider-camps"),
        ch("choice", "Terms", "EXT. THE RAIDER CAMPS — THE COUNCIL TENT", "Carry her terms", ["N| The Legion will listen if you ask. But she may be lying."], [], prompt="Hex offers to stop raiding if the Legion opens the south road for her people's convoys.", options=[["carry", "Carry the offer", "Take the terms to the Legion and argue for her."], ["refuse", "Refuse", "Tell her the raids stop first, or there's no deal."]], by_choice={"carry": lines("WARLORD HEX| You'll tell them? I didn't think you would. Tell them I keep my word. Ask the dust."), "refuse": lines("WARLORD HEX| Raids stop first. Hmm. Fair. My people won't like it, but they'll like starving less.")}),
    ]),
    mission("WL07", "Convoy Escort", "faction", "SERGEANT MIRA OKONKWO", R, W, "44", "A Legion convoy needs an escort across the worst stretch of the Old Highway", [
        ch("talk", "Eight Trucks", "EXT. THE OLD HIGHWAY — THE MUSTER POINT", "Meet Sergeant Okonkwo", ["SERGEANT OKONKWO| Eight trucks, forty tonnes of water, one road. Raiders know every mile. We could use someone fast and cheerful."], ["SERGEANT OKONKWO| Go ahead. I'll bring up the rear."], who="SERGEANT MIRA OKONKWO", start="wl-old-highway"),
        ch("drive", "The Long Stretch", "EXT. THE OLD HIGHWAY", "Drive ahead of the convoy", ["N| Road's clear for two miles. Then a barricade."], [], to="vault-gate"),
        ch("kills", "The Barricade", "EXT. THE OLD HIGHWAY — THE BARRICADE", "Break the barricade", ["N| Eight raiders behind a burning truck."], ["SERGEANT OKONKWO| Eight trucks. Eight. Not one scratch. The Legion owes you a drink."], amount=8),
    ]),
    mission("WL08", "Vault Gate Census", "faction", "CENSUS CLERK EBO", R, W, "44", "The Vault Gate's keepers want an honest count of everyone living above the underground city", [
        ch("talk", "Head Count", "EXT. THE VAULT GATE — THE CENSUS TABLE", "Visit Clerk Ebo", ["CLERK EBO| We want to count everyone living on the surface. Nobody wants to be counted. They think it's a tax."], ["CLERK EBO| You're trusted. Knock on a few doors. Tell them it's for the water ration."], who="CLERK EBO", start="vault-gate"),
        ch("reach", "Door to Door", "EXT. THE WASTELAND TOWN — THE LOWER STREETS", "Visit the lower streets", ["N| Forty doors. Half of them won't open."], []),
        ch("survive", "A Rough Door", "EXT. THE WASTELAND TOWN — THE LOWER STREETS", "Hold the street when a door goes wrong", ["N| One of the households has a crew of looters in the cellar. They're not happy."], ["CLERK EBO| Two hundred and seven. More than we guessed. We'll need more water."], amount=35),
    ]),
    mission("WL09", "Dust Wall", "event", "RADIO — RUST PORT", R, W, "20", "A wall of dust four miles high rolls toward Rust Port", [
        ch("cutscene", "The Horizon Stands Up", "EXT. RUST HARBOUR — THE QUAY", "Watch the dust wall approach", ["RADIO| Rust Port to everyone. Dust wall at four miles, moving at forty. Get indoors. Repeat, get indoors.", "N| It's a full Fracture haboob. We have twenty minutes."], [], start="seaport:wastelands"),
        ch("survive", "Shelter Everyone", "EXT. RUST HARBOUR — THE QUAY", "Get the dockers under cover", ["N| Open the warehouse doors. Everyone inside."], ["N| It's passed. The harbour is under a foot of orange sand and nobody's missing."], amount=45),
    ]),
    mission("WL10", "Fuel Fever", "event", "RADIO — WASTELAND TOWN", R, W, "39", "A fuel tanker has flipped and the whole town is running at it with buckets", [
        ch("cutscene", "A Tanker on its Side", "EXT. WASTELAND TOWN — THE HIGHWAY EXIT", "Reach the tanker", ["RADIO| Tanker down on the town road. Everyone's going for the fuel. Someone's going to light a cigarette.", "N| Eighty thousand litres. And a hundred people with buckets."], [], start="wl-town"),
        ch("survive", "Keep the Crowd Back", "EXT. WASTELAND TOWN — THE HIGHWAY EXIT", "Hold the crowd back from the spill", ["N| Don't shoot anyone. Do shout."], ["N| The Legion's tanker crew is here to pump it out. Nobody lit anything."], amount=40),
    ]),
    mission("WL11", "Scrap Derby", "event", "ANNOUNCER JACKS", R, W, "44", "The wasteland's wildest derby needs a last-minute driver", [
        ch("talk", "A Driver Down", "EXT. DERBY ARENA — THE PITS", "Report to Announcer Jacks", ["ANNOUNCER JACKS| The headliner's got a broken arm. Two thousand people in the stands. You. You'll do."], ["ANNOUNCER JACKS| It's a wreck-everything derby. Last one moving wins."], who="ANNOUNCER JACKS", start="derby-arena"),
        ch("kills", "Last One Moving", "EXT. DERBY ARENA — THE RING", "Win the derby", ["N| Six cars, no rules. Don't get cornered."], ["ANNOUNCER JACKS| The crowd's on its feet. Thirty thousand eyes can't be wrong."], amount=6),
    ]),
    mission("WL12", "The Crater Sings", "event", "MOTHER CABLE", R, W, "50", "A low song rises out of the Crater every full moon and the scrapyard comes to listen", [
        ch("talk", "Full Moon Mass", "EXT. THE SCRAPYARD — THE CHAPEL", "Join Mother Cable at the chapel", ["MOTHER CABLE| Tonight the Crater sings. Everyone goes up to the rim to listen. Come. It's the only church I trust."], ["MOTHER CABLE| Be still when you hear it."], who="MOTHER CABLE", start="wl-scrapyard"),
        ch("reach", "The Rim at Night", "EXT. THE CRATER — THE RIM", "Climb to the rim", ["N| It's a resonance. The crater is a bell and the wind is the clapper."], []),
        ch("survive", "Listen", "EXT. THE CRATER — THE RIM", "Keep the vigil until dawn", ["N| Raiders have heard the congregation. Don't let them break the silence."], ["MOTHER CABLE| Did you hear it? Underneath? A name. Whose name, d'you think?"], amount=45),
    ]),
]
