"""Ember Peaks / Obsidian Reach: Ash Outpost, the Fire Spire, the Ancient Forge, the Lava Caverns, Obsidian Ridge, Lava Docks."""
from regional_common import *
R, W = "Obsidian Reach", "ember"
MISSIONS = [
    mission("EM01", "The Forge Apprentice", "character", "SMITH KALEB", R, W, "28", "A master smith's apprentice is afraid of the fire he was born to work", [
        ch("talk", "Afraid of the Heat", "EXT. THE ANCIENT FORGE — THE ANVIL", "Meet Smith Kaleb", ["SMITH KALEB| My apprentice Dara flinches at every spark. In Obsidian Reach, that's like a sailor afraid of water."], ["SMITH KALEB| Take her to the cavern vent. She needs to see the fire isn't an enemy."], who="SMITH KALEB", start="sp-ancient-forge"),
        ch("reach", "The Cavern Vent", "INT. THE LAVA CAVERNS — THE VENT", "Escort Dara to the vent", ["N| Stay close to her. She's shaking."], []),
        ch("kills", "Fire Sprites", "INT. THE LAVA CAVERNS — THE VENT", "Fend off the fire sprites", ["DARA| They're so bright. They're just... bright. They're not cruel at all."], ["DARA| I'll hold the tongs myself tomorrow."], amount=5),
    ]),
    mission("EM02", "Ash Outpost Supper", "character", "COOK PETRA", R, W, "28", "The outpost cook needs ingredients from a market that went up in smoke", [
        ch("talk", "A Hungry Garrison", "EXT. ASH OUTPOST — THE MESS", "Talk to Cook Petra", ["COOK PETRA| Sixty soldiers, a stew, and not a single onion. The depot burned. I need whatever's left."], ["COOK PETRA| There's a root cellar by the old docks. They'll have kept some."], who="COOK PETRA", start="sp-ash-outpost"),
        ch("drive", "To the Docks", "EXT. LAVA DOCKS", "Drive to the docks", ["N| The cellar's under a collapsed warehouse."], [], to="seaport:ember"),
        ch("kills", "The Cellar Rats", "INT. LAVA DOCKS — THE ROOT CELLAR", "Clear the cellar", ["N| Fracture rats. The size of dogs. They guard the onions."], ["COOK PETRA| Onions! Real onions! I could kiss you."], amount=6),
    ]),
    mission("EM03", "Obsidian Poet", "character", "TALLIS", R, W, "55", "A poet carves verse into obsidian and wants a stone that won't crack", [
        ch("talk", "A Glassy Verse", "EXT. OBSIDIAN RIDGE — THE QUARRY", "Meet Tallis the poet", ["TALLIS| I write my poems in black glass. If the stone cracks, the poem dies. Every block I get is flawed."], ["TALLIS| There's a perfect seam on the north ridge. Rumoured. Guarded."], who="TALLIS", start="obsidian-ridge"),
        ch("reach", "The North Seam", "EXT. OBSIDIAN RIDGE — THE NORTH FACE", "Reach the seam", ["N| It's real. A single sheet of obsidian, clean as a mirror."], []),
        ch("kills", "Seam Guard", "EXT. OBSIDIAN RIDGE — THE NORTH FACE", "Clear the seam's guards", ["N| Dominion remnants. They want the glass for lens-making."], ["TALLIS| It rings when you tap it. Like a bell. Thank you. I'll write you the first line."], amount=6),
    ]),
    mission("EM04", "The Lamp Lighter of the Spire", "character", "OLD CASSIAN", R, W, "56", "An old man climbs the Fire Spire every dusk to light a beacon he's forbidden to light", [
        ch("talk", "A Forbidden Flame", "EXT. THE FIRE SPIRE — THE FOOT", "Find Old Cassian at the Spire", ["OLD CASSIAN| My wife died when the Spire went dark. I light it every dusk so she can find her way home. The garrison says it draws bombers."], ["OLD CASSIAN| Help an old man up the stairs?"], who="OLD CASSIAN", start="sp-fire-spire"),
        ch("reach", "A Thousand Steps", "EXT. THE FIRE SPIRE — THE STAIRS", "Climb the Spire", ["N| It's seven hundred steps. He's done it every night for two years."], []),
        ch("talk", "A Light for Her", "EXT. THE FIRE SPIRE — THE SUMMIT", "Light the beacon with Cassian", [], ["OLD CASSIAN| There. She'll see it. Do you think the garrison will mind?", "P| Not tonight."], who="OLD CASSIAN", to="sp-fire-spire"),
    ]),
    mission("EM05", "Lava Fisher", "character", "NAYA", R, W, "56", "A girl fishes the lava flows and keeps pulling out things that shouldn't be there", [
        ch("talk", "Fishing for Glass", "EXT. LAVA DOCKS — THE PIER", "Meet Naya on the pier", ["NAYA| I cast into the lava. Cooled in the sea, the bait comes out glass. Last week I pulled out a ring."], ["NAYA| Today I pulled out a hand. A glass hand. It waved."], who="NAYA", start="seaport:ember"),
        ch("trace", "The Waving Hand", "EXT. LAVA DOCKS — THE OUTFALL", "Follow the glass hand", ["N| A figure made of cooled glass, walking along the outfall. Following."], []),
        ch("talk", "A Glass Friend", "EXT. LAVA DOCKS — THE PIER", "Bring the figure to Naya", [], ["NAYA| It's shy. It wants to stay with me. Can it?", "N| It's harmless. It's a memory in glass."], who="NAYA", to="seaport:ember"),
    ]),
    mission("EM06", "Foundry Rivals", "faction", "FOREMAN GRAUN", R, W, "55", "Two foundries fight over the last good coal seam", [
        ch("talk", "A Disputed Seam", "EXT. ASH OUTPOST — THE FOUNDRY ROW", "Meet Foreman Graun", ["FOREMAN GRAUN| There's one seam left under the Reach. Orlan's crew says it's theirs. I say it's ours. They've got guns. I've got a long memory."], ["FOREMAN GRAUN| Go and look at the seam. Tell me whose side of the line it's on."], who="FOREMAN GRAUN", start="sp-ash-outpost"),
        ch("reach", "The Survey Line", "INT. THE LAVA CAVERNS — THE SEAM", "Survey the seam", ["N| It straddles the line exactly. Half in each claim."], []),
        ch("kills", "Both Sides Armed", "INT. THE LAVA CAVERNS — THE SEAM", "Break up the standoff", ["N| They've both brought crews. Stop it before it starts."], ["N| Seam shared. Both foundries burning the same coal. It'll hold as long as the coal does."], amount=6),
    ]),
    mission("EM07", "Blacksite Clearing", "faction", "COLONEL ADRIAN WEST", R, W, "56", "The army needs a small team to clear a Dominion blacksite without being seen", [
        ch("talk", "A Quiet Job", "EXT. ASH OUTPOST — THE COMMAND TENT", "Meet Colonel West", ["COLONEL WEST| A satellite site. Project Dominion. Eleven personnel, we think, all of them armed. I want it quiet."], ["COLONEL WEST| You'll have two minutes before the next patrol."], who="COLONEL ADRIAN WEST", start="sp-ash-outpost"),
        ch("reach", "The Blacksite", "EXT. OBSIDIAN RIDGE — THE BLACKSITE FENCE", "Reach the fence", ["N| Cameras at each corner. We can slip between sweeps."], []),
        ch("hack", "The Data Core", "INT. THE BLACKSITE — THE SERVER ROOM", "Pull the data core", ["N| It's all here. Names, shipments, orders."], ["COLONEL WEST| This changes things. Good. I'll take it from here."]),
    ]),
    mission("EM08", "The Garrison Choir", "faction", "SERGEANT LENA ORTEGA", R, W, "28", "A garrison's soldiers want to hold a concert before they ship out", [
        ch("talk", "Songs Before the Storm", "EXT. ASH OUTPOST — THE PARADE GROUND", "Talk to Sergeant Ortega", ["SERGEANT ORTEGA| We ship out Friday. Half of us won't be back. We want to sing. We just need a stage."], ["SERGEANT ORTEGA| The old forge floor's big enough. But it's full of crates."], who="SERGEANT LENA ORTEGA", start="sp-ash-outpost"),
        ch("kills", "Clear the Floor", "EXT. THE ANCIENT FORGE — THE FLOOR", "Clear whatever's squatting in the forge", ["N| Fire sprites are nesting in the old crates."], [], amount=6),
        ch("survive", "The Concert", "EXT. THE ANCIENT FORGE — THE FLOOR", "Guard the concert", ["N| The sound will draw things. Keep them away."], ["SERGEANT ORTEGA| Every verse. Every one. Thank you."], amount=40),
    ]),
    mission("EM09", "Magma Surge", "event", "RADIO — LAVA DOCKS", R, W, "28", "The docks' lava channel rises faster than it should", [
        ch("cutscene", "The Channel Rises", "EXT. LAVA DOCKS — THE CHANNEL", "Reach the docks", ["RADIO| Docks to all hands. The channel's overtopping. Move the barges. Move everything.", "N| The pressure's building. Something is pushing from below."], [], start="seaport:ember"),
        ch("survive", "Move the Barges", "EXT. LAVA DOCKS — THE CHANNEL", "Move the barges clear", ["N| Don't let anyone stay on the lower quay."], ["N| The channel's crested. It's falling. Everyone's clear."], amount=40),
    ]),
    mission("EM10", "Ash Fall", "event", "RADIO — ASH OUTPOST", R, W, "55", "A black snow of ash falls for a day and the whole Reach goes still", [
        ch("cutscene", "A Day of Dark Snow", "EXT. ASH OUTPOST — THE YARD", "Watch the ash arrive", ["RADIO| All Ash Outpost, masks on. The ash is heavy. Don't breathe it. Don't light fires.", "N| It's falling in sheets. Something is walking in it."], [], start="sp-ash-outpost"),
        ch("kills", "Ash Walkers", "EXT. ASH OUTPOST — THE YARD", "Fight off the ash walkers", ["N| Silhouettes. Made of the ash itself."], ["N| When the ash settles, it's very quiet. And very white. Like the world is clean."], amount=7),
    ]),
    mission("EM11", "Forge Night", "event", "SMITH KALEB", R, W, "56", "Once a year the Ancient Forge lights itself and everyone brings a blade", [
        ch("talk", "Bring a Blade", "EXT. THE ANCIENT FORGE — THE ANVIL", "Join Smith Kaleb", ["SMITH KALEB| Forge Night. Everyone brings something that needs mending. The fire here takes any flaw out of any steel."], ["SMITH KALEB| Mind the crowd. And mind the sparks."], who="SMITH KALEB", start="sp-ancient-forge"),
        ch("survive", "A Thousand Blades", "EXT. THE ANCIENT FORGE", "Keep order through the night", ["N| A long queue and a short temper in every line."], ["SMITH KALEB| Dawn. Every blade mended. I think there's something for you on the anvil."], amount=40),
    ]),
    mission("EM12", "The Spire Burns Blue", "event", "OLD CASSIAN", R, W, "56", "The Fire Spire flares blue and the whole mountain hums", [
        ch("reach", "A Blue Fire", "EXT. THE FIRE SPIRE — THE FOOT", "Reach the Spire", ["OLD CASSIAN| It's burning blue. I never lit it blue. It's her. It's her answering.", "N| It's a Fracture resonance. And it's not hostile."], [], start="sp-fire-spire"),
        ch("survive", "The Fire Answers", "EXT. THE FIRE SPIRE — THE SUMMIT", "Hold the summit until the flare passes", ["N| Don't touch the flame. It's listening."], ["OLD CASSIAN| She says she's well. That she's not alone. Thank you for coming up with me."], amount=40),
    ]),
]
