"""Skyhaven (Aetherion's highlands): Cloudreach Abbey, the Gale Turbines, the Hanging Gardens, the Sky-dock."""
from regional_common import *
R, W = "Skyhaven", "skyhaven"
MISSIONS = [
    mission("SK01", "The Bellringer's Silence", "character", "BROTHER ANSEL", R, W, "09", "The abbey's bell stopped ringing the hour it was always rung", [
        ch("talk", "A Rope Gone Slack", "EXT. CLOUDREACH ABBEY — THE BELL TOWER", "Find Brother Ansel at the abbey", ["BROTHER ANSEL| Four hundred years that bell has marked the hour. Yesterday it rang once, wrong, and stopped.", "N| The bell is humming at a pitch I can't place. It isn't metal making that sound."], ["BROTHER ANSEL| Someone has to climb up. I'm too old, and the novices won't go."], who="BROTHER ANSEL", start="sk-abbey"),
        ch("kills", "What Hangs in the Bell", "INT. THE BELL TOWER — THE LOFT", "Clear the loft", ["N| Fracture sprites. They've nested in the bell and they're singing back to it."], ["N| The clapper's cracked clean through. Not from fighting. From listening."], amount=7),
        ch("talk", "One Clear Note", "EXT. CLOUDREACH ABBEY — THE BELL TOWER", "Tell Brother Ansel", [], ["BROTHER ANSEL| You rang it? Then I will hear the hour again. Thank you, stranger.", "P| It sounds a little different now.", "BROTHER ANSEL| So do we all."], who="BROTHER ANSEL", to="sk-abbey"),
    ]),
    mission("SK02", "Gale Turbine Nine", "character", "FOREMAN TESS ARLO", R, W, "09", "A turbine spins backwards and the engineers are blaming each other", [
        ch("talk", "It Spins the Wrong Way", "EXT. THE GALE TURBINES — THE FOOT OF NINE", "Meet Foreman Arlo at the turbines", ["FOREMAN TESS ARLO| Nine is turning against the wind. Five hundred tonnes of blade, fighting the weather like it has a grudge."], ["FOREMAN TESS ARLO| The nacelle's two hundred metres up and my crew won't go near it. Will you?"], who="FOREMAN TESS ARLO", start="sk-wind"),
        ch("reach", "Up the Tower", "EXT. TURBINE NINE — THE LADDER", "Climb to the nacelle", ["N| Climb. And don't look at the horizon. It's leaning."], ["N| There's a Fracture shard wedged in the gearbox, humming. It's turning the blades to match its own pulse."]),
        ch("kills", "Hold the Platform", "EXT. TURBINE NINE — THE NACELLE", "Keep the platform while the shard is cut loose", ["N| Things are coming up the outside of the tower. Quickly."], ["FOREMAN TESS ARLO| Nine's turning the right way. Our grandmothers would've called that a miracle."], amount=6),
    ]),
    mission("SK03", "Paper Kites", "character", "MIRA", R, W, "10", "A girl flies kites over the Edge of the World to send messages to her father at sea", [
        ch("talk", "A Kite on the Wind", "EXT. THE EDGE OF THE WORLD — THE LOOKOUT", "Find Mira at the lookout", ["MIRA| I write on the kite and let it go. The wind takes it down to the sea where Papa's boat is.", "N| It's sweet. And it won't work."], ["MIRA| This one came back. Something's catching them. Will you look?"], who="MIRA", start="sk-view"),
        ch("trace", "Where They Go", "EXT. THE CLIFFS BELOW THE LOOKOUT", "Follow the kite strings down the cliff", ["N| Dozens of kites snagged on the same ledge. Someone's been collecting them."], ["N| A Choir listener. It's been reading her letters. It doesn't understand why anyone would write to the sea."]),
        ch("talk", "Papa Writes Back", "EXT. THE EDGE OF THE WORLD — THE LOOKOUT", "Take the kites back to Mira", [], ["MIRA| They're all here! Some of them are wet. Do you think that means he read them?", "P| I think it means he did."], who="MIRA", to="sk-view"),
    ]),
    mission("SK04", "The Gardener of Hanging Gardens", "character", "OLD WREN", R, W, "11", "An old gardener refuses to leave terraces that are sliding off the mountain", [
        ch("talk", "Roots", "EXT. THE HANGING GARDENS — THE UPPER TERRACE", "Visit Old Wren on the terraces", ["OLD WREN| They want me down in the town. I've tended these beds for sixty years. The mountain can take me with them."], ["OLD WREN| Hold the north wall for me, will you? Without it I've no argument left."], who="OLD WREN", start="sk-gardens"),
        ch("survive", "The Wall Holds", "EXT. THE HANGING GARDENS — THE NORTH WALL", "Hold the wall while the terrace is braced", ["N| Fracture tremors. The wall is shifting a hand's width a minute."], ["N| The beds are stable. She'll keep her terraces for another winter."], amount=40),
        ch("talk", "Sixty-One Years", "EXT. THE HANGING GARDENS — THE UPPER TERRACE", "Tell Old Wren it holds", [], ["OLD WREN| Then I'll plant the winter beans. Here. Take some seed. A gardener never lets a guest leave empty-handed."], who="OLD WREN", to="sk-gardens"),
    ]),
    mission("SK05", "Dockmaster's Debt", "character", "DOCKMASTER HALE", R, W, "19", "A dockmaster owes the wrong people for a cargo that never arrived", [
        ch("talk", "Late Cargo", "EXT. THE SKY-DOCK — THE DOCKMASTER'S OFFICE", "Speak with Dockmaster Hale", ["DOCKMASTER HALE| A freighter of medicine went missing over the clouds. I put my name on it. Now the people who paid want it, or me."], ["DOCKMASTER HALE| Find it, or find a good lie. I'll take either."], who="DOCKMASTER HALE", start="sk-dock"),
        ch("drive", "Cargo Run", "EXT. THE HIGHLAND ROAD", "Drive to the crashed freighter", ["N| There's a beacon on the old highland road. The freighter put down hard."], ["N| The crates survived. The crew didn't, but they're not the ones who'll complain."], to="sk-airport"),
        ch("talk", "Honest Weight", "EXT. THE SKY-DOCK — THE DOCKMASTER'S OFFICE", "Return the cargo to Hale", [], ["DOCKMASTER HALE| All of it, signed and sealed? Then I owe you a favour the size of a freighter."], who="DOCKMASTER HALE", to="sk-dock"),
    ]),
    mission("SK06", "The Novices' Climb", "faction", "SISTER OBA", R, W, "19", "Abbey novices are sent to prove their courage and one doesn't come back", [
        ch("talk", "Seven Went Up", "EXT. CLOUDREACH ABBEY — THE GATE", "Meet Sister Oba at the gate", ["SISTER OBA| Seven novices climbed to the high cairn this morning. Six returned. The seventh is a boy of fourteen, and the weather has turned."], ["SISTER OBA| The abbey cannot go. The rule says the climb is theirs alone. But no rule forbids a stranger."], who="SISTER OBA", start="sk-abbey"),
        ch("trace", "Boot Prints in the Snow", "EXT. THE HIGH CAIRN TRAIL", "Follow the boy's tracks", ["N| One set of small prints. Then a larger, wrong set joins them."], []),
        ch("kills", "The Cairn", "EXT. THE HIGH CAIRN", "Drive off what circles the cairn", ["N| Gale wraiths. They're drawn to fear. He must be terrified."], ["BOY| I didn't leave the cairn. The rule said stay until dawn, so I stayed.", "N| I like him."], amount=6),
    ]),
    mission("SK07", "Wind Merchants", "faction", "CAPTAIN LUCIA ROJAS", R, W, "34", "A caravan of airship traders is being bled by a toll nobody authorised", [
        ch("talk", "A Toll in the Sky", "EXT. THE SKY-DOCK — THE MOORING MAST", "Talk to Captain Rojas", ["CAPTAIN LUCIA ROJAS| Somebody on the south mast takes a tenth of every hold. No uniform, no ledger. Just a smile and a gun."], ["CAPTAIN LUCIA ROJAS| I want the tollmen gone. Not killed, if you can help it. Gone."], who="CAPTAIN LUCIA ROJAS", start="sk-dock"),
        ch("kills", "The South Mast", "EXT. THE SOUTH MOORING MAST", "Clear the tollmen from the mast", ["N| Six armed men on a platform. They're nervous. That's useful."], ["N| Their ledger shows who they answered to. A name I didn't expect: a customs officer in the town."], amount=6),
        ch("talk", "A Clean Dock", "EXT. THE SKY-DOCK — THE MOORING MAST", "Bring the ledger to Rojas", [], ["CAPTAIN LUCIA ROJAS| The customs officer. Of course. I'll take this to the town council myself.", "P| Don't go alone.", "CAPTAIN LUCIA ROJAS| Operator, I've flown through storms. I'll manage a clerk."], who="CAPTAIN LUCIA ROJAS", to="sk-dock"),
    ]),
    mission("SK08", "Keepers of the Light", "faction", "KEEPER VESPER", R, W, "36", "The lighthouse keepers need the great lamp relit before the airships arrive", [
        ch("talk", "A Dark Lamp", "EXT. SKYHAVEN LIGHT — THE GALLERY", "Climb to the lighthouse gallery", ["KEEPER VESPER| The lamp went dark at dusk. A hundred hulls come in on that beam. I have three hours."], ["KEEPER VESPER| The lens oil is in the cellar and something's living in the cellar."], who="KEEPER VESPER", start="sk-light"),
        ch("kills", "The Cellar", "INT. SKYHAVEN LIGHT — THE OIL CELLAR", "Clear the cellar", ["N| Seven of them, small, slow, and very hungry."], ["N| Oil's intact. Carry it up."], amount=7),
        ch("survive", "Relight", "INT. SKYHAVEN LIGHT — THE LAMP ROOM", "Hold the lamp room while Vesper relights it", ["KEEPER VESPER| Don't let anything near the lens. Not for a minute."], ["KEEPER VESPER| There. Do you see it? Go to the window and see how far it reaches."], amount=35),
    ]),
    mission("SK09", "Cloud Sea Fever", "event", "RADIO — SKYHAVEN TOWER", R, W, "40", "A fog of Fracture dust rolls up the mountain and the town starts seeing doubles", [
        ch("cutscene", "The Fog Climbs", "EXT. SKYHAVEN — THE MAIN STREET", "Watch the fog arrive", ["RADIO| Skyhaven Tower to all residents. A cloud bank is climbing the south face. It is not weather. Stay indoors.", "N| Everyone in it is seeing someone they know. Twice."], [], start="sk-town"),
        ch("survive", "Two of Everyone", "EXT. SKYHAVEN — THE MAIN STREET", "Keep the streets calm until it burns off", ["N| The doubles are copies drawn from memory. They'll fade. Make sure no one follows them off the edge."], ["N| It's lifting. A woman is sitting on the kerb beside her own double, holding its hand. Neither is afraid."], amount=45),
    ]),
    mission("SK10", "The Edge Walkers", "event", "RANGER ISHA", R, W, "50", "A crowd gathers at the Edge of the World, drawn toward the drop", [
        ch("reach", "A Crowd at the Cliff", "EXT. THE EDGE OF THE WORLD", "Reach the Edge before they step off", ["RANGER ISHA| Dozens of them. Quiet, smiling, walking toward the drop like it's a doorway.", "N| It's a call. Low, under hearing. Someone is singing to them."], [], start="sk-view"),
        ch("hack", "Silence the Singer", "EXT. THE EDGE OF THE WORLD — THE OLD RELAY", "Shut the relay that's carrying the call", ["N| The old signal relay is amplifying it. Cut it."], ["N| They're waking up. Confused. Some of them are crying."]),
        ch("kills", "What Sang", "EXT. THE EDGE OF THE WORLD — THE CLIFF PATH", "Drive off the singers", ["N| The singers are still here. Not many."], ["RANGER ISHA| Nobody went over. I'll hold that thought for a long time."], amount=5),
    ]),
    mission("SK11", "Abbey Archives", "event", "BROTHER ANSEL", R, W, "52", "A fire in the abbey library saves one book the monks never wrote", [
        ch("talk", "Smoke from the Library", "EXT. CLOUDREACH ABBEY — THE LIBRARY", "Run to the abbey library", ["BROTHER ANSEL| The archive is burning. Four hundred years of ledgers. Please, whatever you can carry."], ["BROTHER ANSEL| Go. The lower stacks first. They're the oldest."], who="BROTHER ANSEL", start="sk-abbey"),
        ch("survive", "The Lower Stacks", "INT. THE ABBEY LIBRARY — THE LOWER STACKS", "Carry out what you can before the roof falls", ["N| Fracture-flame. It burns paper and nothing else. Careful, it's not hot, it only feels like it is."], ["N| A book I don't recognise. It isn't in the catalogue. It's written in someone's hand, and she's still alive."], amount=40),
        ch("talk", "A Book No One Wrote", "EXT. CLOUDREACH ABBEY — THE LIBRARY", "Show Brother Ansel the book", [], ["BROTHER ANSEL| The hand is the abbot's. But she died before this was dated.", "N| Then it was written afterward. The Fracture writes back."], who="BROTHER ANSEL", to="sk-abbey"),
    ]),
    mission("SK12", "Last Flight Out", "event", "AIR TRAFFIC — SKYHAVEN", R, W, "59", "A last passenger flight must leave before the airfield is overrun", [
        ch("cutscene", "The Tower Calls", "EXT. SKYHAVEN AIRPORT — THE APRON", "Reach the airfield", ["AIR TRAFFIC| Skyhaven approach. One flight left on the apron, one hundred and twelve souls, and a Fracture storm at the fence.", "N| We have until the storm crosses the runway."], [], start="sk-airport"),
        ch("survive", "Hold the Fence", "EXT. SKYHAVEN AIRPORT — THE PERIMETER", "Hold the fence until the flight lifts", ["N| It's coming through the fence in three places."], ["AIR TRAFFIC| Wheels up. All one hundred and twelve. Skyhaven, you did that."], amount=50),
    ]),
]
