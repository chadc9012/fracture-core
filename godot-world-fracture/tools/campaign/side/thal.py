"""Thalassia: the Royal Palace, Central Plaza, Market District, Garden District, Entertainment, Research, Aqua Farms, Arcadia Mall, the port."""
from regional_common import *
R, W = "Thalassia", "thalassia"
MISSIONS = [
    mission("TH01", "The Palace Gardener", "character", "GARDENER ILON", R, W, "12", "The palace gardener grows one flower that only blooms for the sad", [
        ch("talk", "A Flower for the Queen", "EXT. THE ROYAL PALACE — THE GARDEN", "Meet Gardener Ilon", ["GARDENER ILON| My blue lotus only opens when someone nearby is truly grieving. It's opened for the Queen every night since the Fracture."], ["GARDENER ILON| It's dying. I need a cutting from the first plant. It's in the Garden District."], who="GARDENER ILON", start="th-royal-palace"),
        ch("reach", "The First Plant", "EXT. THE GARDEN DISTRICT", "Reach the first plant", ["N| A single blue lotus in a cracked pot. Forgotten."], []),
        ch("kills", "Greenhouse Pests", "EXT. THE GARDEN DISTRICT — THE GREENHOUSE", "Clear the greenhouse", ["N| Fracture aphids. The size of cats."], ["GARDENER ILON| You got it! Oh, look, it's already opening. Someone nearby is sad. It's me."], amount=6),
    ]),
    mission("TH02", "Market Day Pickpocket", "character", "STALLHOLDER RENEE", R, W, "12", "A stallholder's takings are stolen by a thief too quick to catch", [
        ch("talk", "Four Hundred Missing", "EXT. THE MARKET DISTRICT — THE FISH STALLS", "Talk to Stallholder Renee", ["STALLHOLDER RENEE| Four hundred in a morning, gone. The thief's quicker than my eyes. It's the third time."], ["RENEE| Catch her. Don't hurt her."], who="STALLHOLDER RENEE", start="th-market"),
        ch("drive", "Chase", "EXT. THE MARKET DISTRICT", "Chase the thief through the market", ["N| There. Blue hood. She's cutting through the stalls."], [], to="th-port"),
        ch("talk", "Her Reasons", "EXT. NEXUS PORT — THE LOWER DOCK", "Speak to the thief", [], ["THIEF| My brother's ship is held at the port. They want a bond. I only needed four hundred.", "RENEE| Four hundred? Child. I'd have lent it."], who="RENEE", to="th-market"),
    ]),
    mission("TH03", "Understudy", "character", "ACTRESS CLEO", R, W, "22", "A star actress needs someone to cover a fight scene on opening night", [
        ch("talk", "Opening Night", "EXT. THE ENTERTAINMENT DISTRICT — THE THEATRE", "Meet Actress Cleo", ["ACTRESS CLEO| The stage fight is the whole third act. My stunt double has sprained her ankle. I need someone who can look like they know what they're doing."], ["CLEO| Don't actually fight. Just look dangerous."], who="ACTRESS CLEO", start="th-entertainment"),
        ch("kills", "Stage Combat", "EXT. THE ENTERTAINMENT DISTRICT — THE STAGE", "Perform the fight", ["N| And in the wings: real raiders. They've come for the box office."], ["CLEO| The audience gave a standing ovation. Nobody noticed the real ones."], amount=5),
    ]),
    mission("TH04", "Research Leak", "character", "DR. HALDOR VANCE", R, W, "22", "A scientist fears his lab has leaked something into the aqua farms", [
        ch("talk", "A Strange Sample", "EXT. THE RESEARCH DISTRICT — THE LAB ENTRANCE", "Meet Dr. Vance", ["DR. HALDOR VANCE| An experimental culture is missing from the lab. If it's in the aqua farms, it will grow."], ["DR. HALDOR VANCE| Please. Quietly. I'd lose my post."], who="DR. HALDOR VANCE", start="th-research"),
        ch("trace", "Contamination", "EXT. THE AQUA FARMS — THE TANKS", "Trace the culture", ["N| A faint glow in tank nine. It's spreading."], []),
        ch("kills", "Burn It Out", "EXT. THE AQUA FARMS — TANK NINE", "Clear the glowing growth", ["N| It's already hatching."], ["DR. HALDOR VANCE| Contained. Thank God. I'll write the report honestly."], amount=6),
    ]),
    mission("TH05", "Arcadia After Hours", "character", "NIGHT GUARD BUCK", R, W, "32", "A night guard swears the mall's mannequins rearrange themselves", [
        ch("talk", "They Move", "INT. ARCADIA MALL — THE ATRIUM", "Meet Night Guard Buck", ["NIGHT GUARD BUCK| Every morning the mannequins are in new poses. Last night they were all looking at the exit."], ["BUCK| You think I'm mad. Wait here till midnight."], who="NIGHT GUARD BUCK", start="th-arcadia"),
        ch("survive", "Midnight Shift", "INT. ARCADIA MALL — THE ATRIUM", "Keep the watch till dawn", ["N| They're Fracture constructs. Imitating shoppers."], ["BUCK| I wasn't mad. Thank God. I wasn't mad."], amount=40),
    ]),
    mission("TH06", "Port Authority", "faction", "HARBOURMASTER LYRA", R, W, "22", "The port authority needs a quiet hand in a smuggling inspection", [
        ch("talk", "Suspect Cargo", "EXT. NEXUS PORT — THE HARBOURMASTER'S OFFICE", "Meet Harbourmaster Lyra", ["HARBOURMASTER LYRA| A container on pier six is listed as fish. It hums. Fish don't hum."], ["LYRA| Open it before my inspector does. I don't trust him."], who="HARBOURMASTER LYRA", start="th-port"),
        ch("reach", "Pier Six", "EXT. NEXUS PORT — PIER SIX", "Reach the container", ["N| It's sealed with a Dominion seal. It's warm."], []),
        ch("kills", "Container Guards", "EXT. NEXUS PORT — PIER SIX", "Clear the guards", ["N| They've been waiting for a buyer."], ["LYRA| Dominion cargo. In my harbour. I'll make a call."], amount=6),
    ]),
    mission("TH07", "Palace Etiquette", "faction", "CHAMBERLAIN ODILE", R, W, "32", "A palace chamberlain needs a visitor to pass a state dinner without a scandal", [
        ch("talk", "A Seat at the Table", "EXT. THE ROYAL PALACE — THE STATE ENTRANCE", "Meet Chamberlain Odile", ["CHAMBERLAIN ODILE| A delegation arrives tonight. I need a guest of honour with the right manners and the wrong reputation."], ["ODILE| Don't smash anything. And don't answer when the minister insults you."], who="CHAMBERLAIN ODILE", start="th-royal-palace"),
        ch("survive", "The Dinner", "INT. THE ROYAL PALACE — THE BANQUET HALL", "Get through the dinner", ["N| Assassins in the kitchen. Quietly."], ["ODILE| The delegation left charmed. Nobody noticed the kitchen. You're hired for life."], amount=40),
    ]),
    mission("TH08", "Guild of the Deep Divers", "faction", "DIVE CAPTAIN MARU", R, W, "43", "The deep divers need an escort to the trench station", [
        ch("talk", "Descent", "EXT. THALASSIA SUB-DOCK", "Meet Dive Captain Maru", ["DIVE CAPTAIN MARU| The trench station's gone quiet. We need a team down there. You're the only one the Guild trusts who can fight."], ["DIVE CAPTAIN MARU| Suit up. Seventy atmospheres. Lovely."], who="DIVE CAPTAIN MARU", start="base-04"),
        ch("reach", "The Trench Station", "EXT. THE SOUTHERN TRENCH", "Reach the trench station", ["N| It's dark. And there are eyes."], []),
        ch("kills", "The Silent Crew", "INT. THE TRENCH STATION", "Fight through the station", ["N| The crew's been replaced by something that looks like them."], ["DIVE CAPTAIN MARU| They're gone. All of them. We'll hold a service on the surface."], amount=6),
    ]),
    mission("TH09", "Tide Festival", "event", "RADIO — THALASSIA", R, W, "12", "The annual tide festival floods the plaza on purpose", [
        ch("cutscene", "The Plaza Floods", "EXT. CENTRAL PLAZA", "Watch the festival begin", ["RADIO| Tide Festival is beginning. The plaza will flood to knee depth. Please remain calm.", "N| The Fracture noticed. It's attracted."], [], start="th-central-plaza"),
        ch("survive", "Knee Deep", "EXT. CENTRAL PLAZA", "Keep the plaza safe through the festival", ["N| Things are swimming in the flood."], ["N| It ebbs. A thousand paper boats float away. They're beautiful."], amount=40),
    ]),
    mission("TH10", "Blackout on the Strip", "event", "RADIO — ENTERTAINMENT DISTRICT", R, W, "22", "The district's neon dies and the crowd riots in the dark", [
        ch("cutscene", "Lights Out", "EXT. THE ENTERTAINMENT DISTRICT", "Reach the district", ["RADIO| Power's out across the whole strip. Crowds are pushing. Someone's going to get hurt.", "N| Restore the grid before the crowd breaks."], [], start="th-entertainment"),
        ch("hack", "The Substation", "INT. THE DISTRICT SUBSTATION", "Restart the substation", ["N| The breaker's fused. Bypass it."], ["N| The neon's back. Every sign at once. It's like the sun coming up."]),
    ]),
    mission("TH11", "Aqua Farm Harvest", "event", "FARMER SOLEDAD", R, W, "32", "The aqua farms' biggest harvest of the year is ready, and raiders have heard", [
        ch("talk", "A Heavy Net", "EXT. THE AQUA FARMS — THE HARVEST DOCK", "Meet Farmer Soledad", ["FARMER SOLEDAD| Forty tonnes of kelp, ready today. The market opens in an hour. And a raider crew has been watching from the roof."], ["SOLEDAD| Hold the dock while we load."], who="FARMER SOLEDAD", start="th-aqua-farms"),
        ch("survive", "Load the Trucks", "EXT. THE AQUA FARMS — THE HARVEST DOCK", "Hold the dock until the trucks leave", ["N| They're coming over the roof."], ["SOLEDAD| Every tonne to market. Dinner's on me for a year."], amount=40),
    ]),
    mission("TH12", "The Queen's Walk", "event", "CHAMBERLAIN ODILE", R, W, "43", "The Queen walks the city on foot for the first time in a decade", [
        ch("talk", "A Surprise Procession", "EXT. THE ROYAL PALACE — THE STATE ENTRANCE", "Meet Chamberlain Odile", ["CHAMBERLAIN ODILE| She wants to walk to the port. No carriage. No guard. I've lost the argument. Please, stay close."], ["ODILE| Just don't be obvious."], who="CHAMBERLAIN ODILE", start="th-royal-palace"),
        ch("survive", "Walk With Her", "EXT. THALASSIA — THE PROMENADE", "Guard the Queen's walk", ["N| Every eye in the city on her."], ["ODILE| She waved to a child. She hasn't done that in years. Thank you."], amount=45),
    ]),
]
