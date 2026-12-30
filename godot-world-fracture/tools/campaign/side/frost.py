"""Frostveil: the Station, the Glacier Cave, the Ice Shelf, the Buried Relay, the Nomad Camp, the Crevasse Fields, the Black Spine."""
from regional_common import *
R, W = "Frostveil", "frostveil"
MISSIONS = [
    mission("FV01", "Station Cook's Secret", "character", "COOK BENEDIKT", R, W, "13", "The station cook hides a pantry of real fruit in a place of ice", [
        ch("talk", "A Lemon", "INT. FROSTVEIL STATION — THE GALLEY", "Meet Cook Benedikt", ["COOK BENEDIKT| One lemon. I've kept it three years in the ice, for a day someone needs it. Today the doctor says someone does."], ["COOK BENEDIKT| It's in the glacier cave. It's been moved. Please."], who="COOK BENEDIKT", start="fv-station"),
        ch("reach", "The Glacier Cave", "INT. THE GLACIER CAVE", "Reach the cave", ["N| It's cold enough to freeze breath. The cache is a hundred metres in."], []),
        ch("kills", "Ice Gnawers", "INT. THE GLACIER CAVE — THE CACHE", "Clear whatever has gnawed the cache", ["N| Small, white, and very fast."], ["N| The lemon's whole. Frozen solid, like a little sun."], amount=6),
    ]),
    mission("FV02", "Nomad Names", "character", "ELDER ISARA", R, W, "13", "A nomad elder wants her people's names carved before the ice takes them", [
        ch("talk", "A Wall of Names", "EXT. THE NOMAD CAMP — THE ELDER'S TENT", "Visit Elder Isara", ["ELDER ISARA| We carve each child's name on the standing ice. Four years the ice has been moving. The first names are gone."], ["ELDER ISARA| There's a stable face on the Black Spine. We need a guard while we carve."], who="ELDER ISARA", start="fv-camp"),
        ch("reach", "The Black Spine", "EXT. THE BLACK SPINE", "Escort the carvers", ["N| The face is a mirror. Smooth, straight, and permanent."], []),
        ch("survive", "Carve", "EXT. THE BLACK SPINE", "Guard the carvers", ["N| Whiteout wraiths. They hate words."], ["ELDER ISARA| Two hundred and nine names. Safe, for a thousand winters."], amount=40),
    ]),
    mission("FV03", "Relay Ghost", "character", "TECH SIGRID", R, W, "27", "A relay technician hears her late brother on the buried relay", [
        ch("talk", "A Voice on the Line", "INT. FROSTVEIL STATION — THE RADIO ROOM", "Meet Tech Sigrid", ["TECH SIGRID| Every night at three, the buried relay carries my brother's voice. He died on the shelf six winters ago."], ["TECH SIGRID| Is it him? Or something wearing him?"], who="TECH SIGRID", start="fv-station"),
        ch("reach", "The Buried Relay", "EXT. THE BURIED RELAY", "Dig to the relay", ["N| It's half under the snow. We'll hear it from here."], []),
        ch("talk", "A Last Word", "EXT. THE BURIED RELAY", "Tell Sigrid what you heard", [], ["N| It was the Choir. A listener. It learned his voice from the old recordings.", "TECH SIGRID| Then I'll hear him say goodnight one more time. And let it be the last."], who="TECH SIGRID", to="fv-relay"),
    ]),
    mission("FV04", "The Sled Dog", "character", "MIKKEL", R, W, "27", "A boy's sled dog goes missing in the crevasse fields", [
        ch("talk", "Gone Past the Flags", "EXT. THE NOMAD CAMP — THE DOG LINES", "Meet Mikkel in the dog lines", ["MIKKEL| Aska ran past the flags this morning. She never does. She was following a sound."], ["MIKKEL| I can't go past the flags. It's the rule. You can."], who="MIKKEL", start="fv-camp"),
        ch("trace", "Paw Prints on Blue Ice", "EXT. THE CREVASSE FIELDS", "Follow the paw prints", ["N| Small prints. Then a big bear's. They're walking side by side."], []),
        ch("kills", "Aska Found", "EXT. THE CREVASSE FIELDS — THE LEDGE", "Clear the ledge", ["N| She's on a ledge. Something's circling her. And she isn't afraid."], ["MIKKEL| Aska! She brought a friend home?", "N| A tiny snow fox. I think it chose her."], amount=5),
    ]),
    mission("FV05", "Shelf Surveyor", "character", "DR. AMARA FJELL", R, W, "31", "A surveyor measures the Ice Shelf and finds it has moved overnight", [
        ch("talk", "A Mile in a Night", "EXT. THE ICE SHELF — THE SURVEY MARKER", "Meet Dr. Fjell", ["DR. FJELL| My markers are a mile from where I put them. The shelf is walking."], ["DR. FJELL| I need more markers. And someone to hold the line while I set them."], who="DR. AMARA FJELL", start="fv-shelf"),
        ch("survive", "Setting Markers", "EXT. THE ICE SHELF", "Guard the survey while markers are set", ["N| The ice is groaning. Things are coming up out of the cracks."], ["DR. FJELL| It's moving toward the Black Spine. Toward something. Why?"], amount=40),
    ]),
    mission("FV06", "Ranger's Rations", "faction", "RANGER ULLA", R, W, "31", "A ranger post is running out of food and the supply sled is lost", [
        ch("talk", "A Sled Gone Missing", "EXT. FROSTVEIL STATION — THE RANGER POST", "Talk to Ranger Ulla", ["RANGER ULLA| The supply sled left the station six days ago. It never arrived at the post. We've got three days of food."], ["RANGER ULLA| It followed the shelf road. You can track it by the runners."], who="RANGER ULLA", start="fv-station"),
        ch("drive", "Along the Shelf Road", "EXT. THE SHELF ROAD", "Drive along the shelf road", ["N| There. Runner marks. The sled swerved off here."], [], to="fv-shelf"),
        ch("kills", "The Sled Thieves", "EXT. THE ICE SHELF — THE SLED", "Recover the sled", ["N| A crew of scavengers has taken it."], ["RANGER ULLA| Every crate. Every tin. We eat tomorrow."], amount=6),
    ]),
    mission("FV07", "The Quiet Observers", "faction", "OBSERVER TEIJO", R, W, "31", "The silent observatory crew want company for one night of listening", [
        ch("talk", "Listening Post", "INT. FROSTVEIL STATION — THE OBSERVATORY", "Join Observer Teijo", ["OBSERVER TEIJO| We listen to the ice. Nothing speaks. Tonight it might. I'd rather not be alone."], ["OBSERVER TEIJO| Sit. Be still. And please, whatever you hear, don't answer."], who="OBSERVER TEIJO", start="fv-station"),
        ch("survive", "Don't Answer", "INT. FROSTVEIL STATION — THE OBSERVATORY", "Keep the watch until dawn", ["N| It's a voice. Many voices. Under the ice."], ["OBSERVER TEIJO| Dawn. Not one of us said a word. We'll talk about this over the best coffee I own."], amount=45),
    ]),
    mission("FV08", "Guides' Guild", "faction", "GUILD-MASTER ODDNY", R, W, "46", "The guides' guild needs a path through the crevasse fields marked before the thaw", [
        ch("talk", "A Safe Line", "EXT. THE NOMAD CAMP — THE GUIDES' TENT", "Meet Guild-Master Oddny", ["GUILD-MASTER ODDNY| Three guides lost in the fields last winter. We need a marked line before the thaw. Flags every fifty paces."], ["ODDNY| You walk first. We follow and flag."], who="GUILD-MASTER ODDNY", start="fv-camp"),
        ch("reach", "The Line", "EXT. THE CREVASSE FIELDS", "Walk the safe line", ["N| Left of the blue ice. Right of the hollow. Straight, then straight again."], []),
        ch("kills", "Ice Stalkers", "EXT. THE CREVASSE FIELDS — THE FAR EDGE", "Clear the stalkers", ["N| They've been following us the whole way."], ["ODDNY| A flagged line. All the way across. We'll name it after you."], amount=6),
    ]),
    mission("FV09", "Whiteout", "event", "RADIO — FROSTVEIL STATION", R, W, "13", "A whiteout cuts the station off from the nomad camp", [
        ch("cutscene", "The World Goes White", "EXT. FROSTVEIL STATION", "Watch the whiteout arrive", ["RADIO| Station to camp. We have a whiteout. Visibility zero. Do not move.", "N| There's someone out in it, calling."], [], start="fv-station"),
        ch("survive", "Guide Them In", "EXT. FROSTVEIL STATION — THE BEACON", "Keep the beacon lit while the whiteout lasts", ["N| Fire the flares. Keep the beacon burning."], ["N| It's lifting. The last of the herders are in. Every one."], amount=45),
    ]),
    mission("FV10", "Aurora Over the Spine", "event", "ELDER ISARA", R, W, "27", "The aurora comes down to the Black Spine and the nomads gather to watch", [
        ch("reach", "A Green Curtain", "EXT. THE BLACK SPINE", "Climb to the Spine", ["ELDER ISARA| It happens once in a generation. The sky comes down and sings.", "N| It's a Fracture. A gentle one."], [], start="fv-camp"),
        ch("survive", "The Sky Sings", "EXT. THE BLACK SPINE", "Guard the gathering", ["N| Raiders have smelled the crowd."], ["ELDER ISARA| We'll tell our grandchildren. And they won't believe us."], amount=40),
    ]),
    mission("FV11", "Glacier Calving", "event", "DR. AMARA FJELL", R, W, "46", "A glacier sheds a block the size of a city and a camp sits in its path", [
        ch("cutscene", "A Roar in the Ice", "EXT. THE GLACIER CAVE — THE MOUTH", "Reach the camp below", ["DR. FJELL| It's calving. The whole face. A camp of forty is directly below.", "N| Four minutes."], [], start="fv-cave"),
        ch("survive", "Move the Camp", "EXT. THE GLACIER FOOT", "Move the camp clear", ["N| Go. Faster."], ["N| The face came down. Where the camp was is a field of blue ice. Every tent is empty."], amount=35),
    ]),
    mission("FV12", "The Long Night's End", "event", "COOK BENEDIKT", R, W, "46", "The last night of polar winter, and the station hosts the whole camp", [
        ch("talk", "Midwinter Feast", "INT. FROSTVEIL STATION — THE GALLEY", "Join the feast", ["COOK BENEDIKT| The sun comes up tomorrow for the first time in four months. We eat. We sing. We watch the horizon.", "N| Something's out there, too. Watching."], ["COOK BENEDIKT| Guard the door. Just for tonight."], who="COOK BENEDIKT", start="fv-station"),
        ch("survive", "Dawn", "EXT. FROSTVEIL STATION — THE DOOR", "Guard the station until sunrise", ["N| Whatever it is, it wants in."], ["COOK BENEDIKT| There. The first sliver of sun. Four months in the dark. Lovely."], amount=45),
    ]),
]
