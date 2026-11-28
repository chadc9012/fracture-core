"""The army (owner, Nov 28: "Make it so you can join the army if you want as a side mission"): enlisting in the Frontier
Defense Initiative — Voss's army, garrisoned at Fort Kessler — and coming up through its ranks. Optional from the first
mission: R01 ends on a choice, and walking away leaves the recruiting desk open to come back to. Each later mission needs
the rank before it (`army.needs`) and gives the next (`army.rank`), scripts/military/army.gd:
  R01 Recruit · R02 Private · R03 Corporal · R04 Sergeant (the tank at Fort Kessler) · R05 Lieutenant (the jets) · R06 Captain
Open after Mission 8 for everyone, after Mission 5 for whoever stood with the FDI (`faction`)."""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "story"))
from common import *

CATEGORY = "army"
SGT = "SERGEANT IMANI"
RADIO = "MILITARY RADIO"
KOVAC = "DRILL SERGEANT KOVAC"
ASHER = "COLONEL ASHER"
TEO = "PRIVATE TEO MARSH"
REYES = "LIEUTENANT REYES"

MISSIONS = [
    {"id": "R01", "title": "The Recruiting Desk", "faction": "fdi", "giver": "SERGEANT IMANI", "region": "Nexus City", "world": "nexus", "after": "08",
     "beat": "Optional: join the Frontier Defense Initiative — or don't", "army": {"enlist": "enlist", "rank": 1}, "chapters": [
        {"id": "R01A", "title": "The Bastion", "location": "INT. NEXUS — THE BASTION, RECRUITING DESK", "kind": "talk", "who": "SERGEANT IMANI", "start": "nexus-bastion",
         "label": "Talk to Sergeant Imani at the Bastion", "stage": "hq",
         "open": L(N, "The Frontier Defense Initiative is recruiting. Sergeant Imani asked for you by name.")
         + L(O, "Recruiting me?")
         + L(N, "She says it's an offer, not an order. That's unusual for her."),
         "close": L(SGT, "Operator. Sit. This won't take long, and you can say no.")
         + L(SGT, "You've been fighting for the Initiative for weeks without a rank, a number, or anyone obliged to come and get you when it goes wrong.")
         + L(SGT, "Sign, and that changes. You train at the Calibration Range, you serve out of Fort Kessler, and when you're pinned in a crater, a whole army comes looking.")
         + L(O, "And when Voss gives an order I don't like?")
         + L(SGT, "Then you say so, to his face, the way I do. We're soldiers, not machines. That's the whole point of us.")
         + L(SGT, "The pay is fair. The coffee is terrible. The people are the best I've ever known.")},
        {"id": "R01B", "title": "Sign or Walk", "location": "INT. THE BASTION — RECRUITING DESK", "kind": "choice", "stage": "hq",
         "prompt": "Sergeant Imani slides the enlistment papers across the desk.",
         "options": [["enlist", "Enlist", "Join the Frontier Defense Initiative as a Recruit. You can leave later."],
                     ["not-now", "Not now", "Walk away. The desk stays open; you can come back."]],
         "by_choice": {
             "enlist": L(O, "Where do I sign?")
             + L(SGT, "Bottom line. Print your name, and the name of whoever we should call.")
             + L(SGT, "Welcome to the Frontier Defense Initiative, Recruit. Report to Drill Sergeant Kovac at the Calibration Range. Don't be late. He takes it personally.")
             + L(N, "Congratulations. I've updated your records. You are now, legally, somebody's problem."),
             "not-now": L(O, "Not today. I'm not ready to wear anyone's colours.")
             + L(SGT, "Fair. Better a straight no than a soldier who doesn't want to be here.")
             + L(SGT, "The desk isn't going anywhere. Neither am I. When you're ready, you know where to find me.")},
         "open": [], "close": []},
    ]},
    {"id": "R02", "title": "Basic Training", "faction": "fdi", "giver": "DRILL SERGEANT KOVAC", "region": "Nexus City", "world": "nexus", "after": "08",
     "beat": "The Calibration Range: live fire, a night exercise, a graduation", "army": {"needs": 1, "rank": 2}, "chapters": [
        {"id": "R02A", "title": "Day One", "location": "EXT. NEXUS — THE CALIBRATION RANGE, DAWN", "kind": "talk", "who": KOVAC, "start": "nexus-calibration",
         "label": "Report to Drill Sergeant Kovac", "stage": "checkpoint",
         "open": L(N, "The Calibration Range. Recruits are already lined up. You're the only one who's been in a real fight.")
         + L(TEO, "You're the operator, right? Teo Marsh. I'm from the Harbor District. I've never fired anything bigger than a flare gun."),
         "close": L(KOVAC, "Recruits! I don't care what you did out there. In here you are all exactly as useless as each other.")
         + L(KOVAC, "Operator. I've read your file. Impressive. It means nothing on my range. You'll learn our way, then you can do it your way.")
         + L(KOVAC, "Live-fire course. Targets pop, you put them down. Miss and the whole squad runs it again.")
         + L(TEO, "No pressure, then.")},
        {"id": "R02B", "title": "Live Fire", "location": "EXT. THE CALIBRATION RANGE — LIVE-FIRE COURSE", "kind": "kills", "amount": 10, "stage": "checkpoint",
         "label": "Clear the live-fire course",
         "open": L(KOVAC, "Course is hot! Move like you mean it! Short bursts, check your corners, call your reloads!")
         + L(TEO, "Reloading! Is that how you say it? Reloading!"),
         "close": L(KOVAC, "Adequate. Marsh, you shot a target that was already down. Twice.")
         + L(TEO, "It looked like it was getting up, Sergeant.")
         + L(KOVAC, "...Good instinct. Bad aim. We'll fix the aim.")},
        {"id": "R02C", "title": "The Night Exercise", "location": "EXT. THE CALIBRATION RANGE — NIGHT", "kind": "survive", "amount": 45, "stage": "checkpoint",
         "label": "Hold the range through the night exercise",
         "open": L(KOVAC, "Night exercise. The rift-runners from the old quarry come out after dark. Tonight that's not a drill.")
         + L(KOVAC, "Hold the line until dawn. Nobody goes home alone.")
         + L(TEO, "Sergeant, is it supposed to be this many?")
         + L(KOVAC, "No, Marsh. Shoot faster."),
         "close": L(KOVAC, "Dawn. Everybody's breathing. That's a pass.")
         + L(KOVAC, "Fall in. Uniforms and tags from the quartermaster. You graduate at noon.")
         + L(KOVAC, "Private. Of everyone I've trained, you're the one I worried about least, and that worries me. Don't get comfortable.")
         + L(TEO, "We made it. We actually made it. My mum's going to cry.")
         + L(RADIO, "All new privates, report to Fort Kessler for assignment. Colonel Asher commanding.")},
    ]},
    {"id": "R03", "title": "First Patrol", "faction": "fdi", "giver": "COLONEL ASHER", "region": "The Wastelands", "world": "wastelands", "after": "10",
     "beat": "Out of Fort Kessler: a supply road raiders keep cutting", "army": {"needs": 2, "rank": 3}, "chapters": [
        {"id": "R03A", "title": "Assignment", "location": "EXT. THE WASTELANDS — SCRAP-OUTPOST ALPHA", "kind": "talk", "who": ASHER, "start": "scrap-outpost",
         "label": "Report to Colonel Asher at the forward outpost", "stage": "command_post",
         "open": L(N, "Colonel Asher commands Fort Kessler. She came out to the forward outpost to brief your patrol herself."),
         "close": L(ASHER, "Private. Marsh. You're both mine now. Welcome to the Wastelands.")
         + L(ASHER, "The Old Highway carries every crate that keeps Fort Kessler fed. Raiders out of the camps have cut it three times this month.")
         + L(ASHER, "Patrol the road. Find where they're hitting us from. If they shoot, you shoot back. If they run, let them; I want them scared, not martyred.")
         + L(TEO, "Ma'am, how many raiders are we talking?")
         + L(ASHER, "Enough that I'm sending the operator with you, Marsh.")},
        {"id": "R03B", "title": "The Old Highway", "location": "EXT. THE OLD HIGHWAY", "kind": "reach", "to": "wl-old-highway", "stage": "wasteland",
         "label": "Patrol the Old Highway",
         "open": L(TEO, "Big sky out here. Nothing to hide behind. I don't like it.")
         + L(N, "Burned-out trucks ahead. Fresh tracks leading off toward the raider camps."),
         "close": L(N, "Three of the convoy's trucks. Emptied. The tracks go north.")
         + L(TEO, "They took the medical crates too. Who steals medicine?")
         + L(O, "Somebody who needs it. Or somebody who sells it.")},
        {"id": "R03C", "title": "The Camps", "location": "EXT. THE RAIDER CAMPS", "kind": "kills", "amount": 8, "to": "wl-raider-camps", "stage": "wasteland",
         "label": "Drive the raiders out of the camps",
         "open": L(RADIO, "Patrol, Kessler. You're cleared to engage. Bring the crates home if you can.")
         + L(TEO, "Contact! Contact left! I said it right, didn't I?"),
         "close": L(TEO, "They're running. They're actually running.")
         + L(N, "The medical crates are here. Unopened. They hadn't found a buyer yet.")
         + L(ASHER, "Good work, both of you. Crates home, nobody lost. That's how I like my patrols.")
         + L(ASHER, "Private, you're a Corporal now. Marsh is yours. Bring him back every time.")},
    ]},
    {"id": "R04", "title": "Hold the Line", "faction": "fdi", "giver": "COLONEL ASHER", "region": "The Wastelands", "world": "wastelands", "after": "15",
     "beat": "A Fracture surge rolls toward the Grid-Iron checkpoint", "army": {"needs": 3, "rank": 4}, "chapters": [
        {"id": "R04A", "title": "The Surge", "location": "EXT. THE WASTELANDS — GRID-IRON CHECKPOINT", "kind": "cutscene", "start": "grid-iron-highway", "stage": "checkpoint",
         "open": L(RADIO, "All units, all units. Fracture surge, inbound from the Crater. Grid-Iron checkpoint is the only thing between it and the refugee road.")
         + L(ASHER, "Corporal, the checkpoint's yours. Three squads, two hundred refugees behind you, and no tank until the surge is past.")
         + L(O, "How long?")
         + L(ASHER, "Long enough that I'm not going to say it out loud.")
         + L(TEO, "Corporal? The refugees are asking if they should keep walking or stay put.")
         + L(O, "Keep walking. We'll stay put."),
         "close": []},
        {"id": "R04B", "title": "The Checkpoint", "location": "EXT. GRID-IRON CHECKPOINT", "kind": "survive", "amount": 60, "stage": "checkpoint",
         "label": "Hold the checkpoint until the surge passes",
         "open": L(N, "Here it comes. The air's bending. Things are coming through the bend.")
         + L(TEO, "Squads are set! Everyone's looking at you, Corporal!"),
         "close": L(N, "The surge is breaking up. The bend is closing.")
         + L(TEO, "Is that it? Is it over? Everyone's still here. Everyone's still here!")
         + L(ASHER, "Checkpoint, Kessler. The refugee road is clear. All two hundred.")
         + L(ASHER, "Sergeant. That's your rank now, and the tank in my motor pool is yours to sign out. Try to bring it back with paint on it.")},
    ]},
    {"id": "R05", "title": "Wings", "faction": "fdi", "giver": "COLONEL ASHER", "region": "The Wastelands", "world": "wastelands", "after": "20",
     "beat": "A Kessler pilot down near the Crater", "army": {"needs": 4, "rank": 5}, "chapters": [
        {"id": "R05A", "title": "Mayday", "location": "EXT. THE WASTELANDS — WASTELAND TOWN", "kind": "trace", "start": "wl-town", "stage": "wasteland",
         "label": "Follow Lieutenant Reyes's beacon",
         "open": L(RADIO, "Mayday, mayday, Kessler Two-One is down near the Crater, I can't feel my leg, I've got company coming...")
         + L(ASHER, "That's Lieutenant Reyes. Best pilot I have. Sergeant, go and get her.")
         + L(TEO, "Sergeant, I'm coming with you. Don't argue."),
         "close": L(N, "Wreckage. And a lot of tracks circling it.")
         + L(REYES, "Took you long enough. They've been circling for an hour. They know I'm out of rounds.")},
        {"id": "R05B", "title": "Circling", "location": "EXT. THE CRATER'S EDGE", "kind": "kills", "amount": 8, "stage": "crater",
         "label": "Keep the pack off Lieutenant Reyes",
         "open": L(REYES, "Here they come. Give me a sidearm, I can still shoot sitting down.")
         + L(TEO, "Ma'am, here. It's loaded. I checked twice."),
         "close": L(REYES, "Good shooting. Both of you. Now somebody carry me, I've done enough walking for one war.")},
        {"id": "R05C", "title": "Extraction", "location": "EXT. SCRAP-OUTPOST ALPHA", "kind": "reach", "to": "scrap-outpost", "stage": "command_post",
         "label": "Get Reyes to the outpost",
         "open": L(REYES, "You know what I miss? Flying. Not the crash. The flying.")
         + L(O, "You'll be back up there.")
         + L(REYES, "You too, Sergeant, if I have anything to do with it."),
         "close": L(ASHER, "Reyes is in surgery. She'll fly again. She's already arguing with the surgeons, which is a good sign.")
         + L(ASHER, "She also filed a recommendation. It's for you. Lieutenant.")
         + L(REYES, "I told her you'd be wasted on the ground. The jets at Kessler will answer to you now. Bring one back in one piece. Unlike me.")},
    ]},
    {"id": "R06", "title": "Command", "faction": "fdi", "giver": "COLONEL ASHER", "region": "The Wastelands", "world": "wastelands", "after": "25",
     "beat": "The raider warlord's war-machine, and a company to lead against it", "army": {"needs": 5, "rank": 6}, "chapters": [
        {"id": "R06A", "title": "Orders", "location": "EXT. SCRAP-OUTPOST ALPHA — THE MAP TABLE", "kind": "talk", "who": ASHER, "start": "scrap-outpost",
         "label": "Take your orders from Colonel Asher", "stage": "command_post",
         "open": L(N, "The raiders have rebuilt. They've found a war-machine in the old military salvage and they've given it a crew."),
         "close": L(ASHER, "Lieutenant, they're dug in at the Hollow Crown with something that used to be ours. A siege-frame, the old Iron-Breaker pattern.")
         + L(ASHER, "You're leading the assault. Not following, leading. Corporal Marsh is your second.")
         + L(TEO, "Corporal? Me? Since when?")
         + L(ASHER, "Since your lieutenant put the paperwork in a week ago. Try to look less surprised in front of the troops.")},
        {"id": "R06B", "title": "The Assault", "location": "EXT. THE HOLLOW CROWN", "kind": "kills", "amount": 10, "to": "hollow-crown", "stage": "battlefield",
         "label": "Lead the assault on the Hollow Crown",
         "open": L(TEO, "Company's in position, Lieutenant. Your call.")
         + L(O, "On me. Nobody gets left behind."),
         "close": L(N, "The defenders are breaking. The siege-frame is powering up.")
         + L(TEO, "That's not a machine, that's a building with legs!")},
        {"id": "R06C", "title": "The Iron-Breaker", "location": "EXT. THE HOLLOW CROWN", "kind": "boss", "boss": "iron-brute", "boss_name": "The Warlord's Iron-Breaker",
         "label": "Bring down the siege-frame", "stage": "battlefield",
         "open": L(N, "Old Initiative armour. Its joints were always the weak point. Some things never change."),
         "close": L(TEO, "It's down! Company, it's down!")
         + L(ASHER, "Hollow Crown is ours. No dead. I've stopped being surprised by you, which surprises me.")
         + L(ASHER, "Captain. It suits you. Fort Kessler is as much yours as mine now.")
         + L(SGT, "Told you the coffee was terrible. Told you the people were worth it. Congratulations, Captain.")
         + L(TEO, "Captain. Captain! My mum's going to cry again.")},
    ]},
]
