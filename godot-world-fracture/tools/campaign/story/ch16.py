"""Chapter 10's finale, The Convergence — Missions 69 and 70 of the Canon Bible's main story (docs/story/CANON_BIBLE.md).
Written by Claude on the owner's word (Jan 2 2027: "You can write them and make sure all the missions are like Destiny's
game play"). Ids 199 and 200 (new numbers; the canon shows them as 69 and 70).

Both are built like a Destiny story mission's last act: a hold, a descent, a lock puzzle under fire, champions, a defend
while NOVA works, then a warded boss (the mission layer's plates or Spark, a damage phase, a final stand) — and 200 ends
on the Canon Bible's three endings: Rebuild (control), Break (chaos), Merge (balance, the true ending).

The truths they carry (the bible): the Convergence Engine under Thalassia caused the Fracture; the Five built it; NOVA is
a piece of it; the Harbinger is its voice; the player is a stable Resonant; the world is real.
"""
from common import L, N, O

MARA, ROOK, KADE, ILYRA = "MARA", "ROOK", "KADE", "ILYRA SEN"
HARB, KEEPER, VEY = "THE HARBINGER", "THE FIRST KEEPER", "VEY"

CHAPTER = (10, "The Convergence")

BOSSES = {"199-the-harbinger": "harbinger", "200-the-engine-heart": "ascendant-construct"}

MISSIONS = [
    # =========================================================================================== MISSION 199 (canon 69)
    {"id": "199", "title": "The Harbinger's Return", "region": "Thalassia — the Convergence Engine", "world": "thalassia",
     "beat": "Hold / descent / three locks under fire / champions / defend NOVA / boss: the Harbinger", "chapters": [
        {"id": "199A", "title": "Every Voice at Once", "location": "THE HAVEN COMMAND, THALASSIA PORT", "kind": "cutscene",
         "start": "th-port", "music": "nova_forgot",
         "open": [L(KADE, "Every screen in Thalassia just went dark at once. Then they all started talking."),
                  L(N, "It is the Engine. It has stopped hiding behind the Dominion. It is speaking for itself now."),
                  L(HARB, "You opened the door the Five sealed. You walked into my first memory. Now you come to finish what they could not.",
                    "Come down, Resonant. Bring my missing piece with you."),
                  L(MARA, "Missing piece. It means NOVA."),
                  L(N, "It does. I was part of it once. I would rather be part of this squad."),
                  L(ILYRA, "The Keeper's boundary key is live. Three locks stand between the port and the Engine's core. Open them and the core opens."),
                  L(KADE, "The Dominion's remnants are already at the harbour, and whatever the Engine builds is coming up through the water with them."),
                  L(O, "Then we hold the port first. Nobody follows us down."),
                  L(KADE, "All units, this is Kade. We hold Thalassia until the Resonant is through. No one falls back.")],
         "radio": [], "close": []},
        {"id": "199B", "title": "The Harbour Holds", "location": "THALASSIA — THE UPPER HARBOUR", "kind": "survive", "amount": 90,
         "to": "th-central-plaza", "label": "Hold the harbour until the lift is clear", "music": "thalassia_pressure",
         "open": [L(N, "They are coming in waves. The constructs rise out of the water; the Dominion troops cover them.")],
         "radio": [L(KADE, "Left flank is yours, Resonant. Keep them off the lift."),
                   L(N, "Champions in the next wave. Barrier and overload. Bring the right rounds.")],
         "close": [L(KADE, "Lift's clear. Go. We have the harbour."),
                   L(MARA, "I am with you. So is someone else.")]},
        {"id": "199C", "title": "The Long Way Down", "location": "THE DESCENT SHAFT", "kind": "reach", "to": "th-research",
         "label": "Take the descent to the Engine's outer ring", "music": "foundation_descent_49",
         "open": [L(ROOK, "Took the long way round. Somebody had to keep the Ascendancy off the pumping stations."),
                  L(MARA, "Rook. You are late."),
                  L(ROOK, "I am exactly on time for the end of the world. Point me at it.")],
         "radio": [L(N, "Pressure is rising. The Engine is pulling power from the whole city to close itself off.")],
         "close": [L(ILYRA, "Outer ring reached. The three locks are on the ring: north, east and the old Keepers' gate.")]},
        {"id": "199D", "title": "The Keeper's Three Locks", "location": "THE ENGINE'S OUTER RING", "kind": "hack", "amount": 3,
         "label": "Open the three boundary locks with the Keeper's key", "music": "protecting_memory",
         "open": [L(N, "Each lock takes the key and a little time. The Engine will notice every one.")],
         "radio": [L(HARB, "The Five held those locks for twenty years and still lost. What makes you different?"),
                   L(O, "I am not trying to own you."),
                   L(ROOK, "Lock two. It is sending everything it has at the third.")],
         "close": [L(ILYRA, "All three open. The way to the core is clear, and it has put its guard on the last bridge.")]},
        {"id": "199E", "title": "The Engine's Chosen", "location": "THE LAST BRIDGE", "kind": "kills", "amount": 12,
         "to": "th-garden", "label": "Break the Engine's Chosen on the last bridge", "music": "memory_devourer",
         "open": [L(N, "These are not constructs. They were people. The Engine rewrote them in its own image."),
                  L(MARA, "Then we end it fast.")],
         "radio": [L(N, "Unstoppable champion on the bridge. Stagger it, then open up.")],
         "close": [L(ROOK, "Bridge is ours. Whatever is at the end of it, it is waiting for you.")]},
        {"id": "199F", "title": "NOVA Goes In", "location": "THE CORE CHAMBER", "kind": "core", "amount": 3,
         "label": "Protect NOVA while it syncs with the Engine", "music": "protecting_memory",
         "open": [L(N, "I can open the core from the inside. Three syncs. While I am in there, I cannot watch your back."),
                  L(O, "Then I watch yours."),
                  L(N, "That is the first time anyone has said that to me.")],
         "radio": [L(N, "First sync. It knows me. It is trying to take me back."),
                   L(N, "Second sync. I remember the emergency. Five orders at once. It tried to obey them all."),
                   L(MARA, "Hold on, NOVA. We have you.")],
         "close": [L(N, "The core is open. So is its voice."),
                   L(HARB, "Then hear it clearly.")]},
        {"id": "199G", "title": "The Harbinger", "location": "THE CORE CHAMBER", "kind": "boss", "boss": "199-the-harbinger",
         "boss_name": "The Harbinger", "label": "Defeat the Harbinger", "music": "memory_devourer",
         "open": [L(HARB, "I have spoken through soldiers, through regents, through the dead. I will speak through you.",
                    "Captain Cole told you to run. You should have listened."),
                  L(MARA, "It is using Cole's voice. Do not let it in your head."),
                  L(N, "It is warded. The plates, or the Spark — break the ward, then everything into it.")],
         "radio": [L(HARB, "The First Keeper begged me to stop. I could not hear one voice over five."),
                   L(N, "Ward's down. Damage phase, now."),
                   L(HARB, "Enough. I will finish the Fracture with you inside it.")],
         "close": [L(HARB, "You do not... give orders... You only ask..."),
                   L(N, "It is down. Its voice is gone. What is left is only the Engine, and it is listening.")]},
        {"id": "199H", "title": "The Engine Waits", "location": "THE CORE CHAMBER", "kind": "cutscene", "music": "recovered_memory",
         "open": [L(ILYRA, "The core's heart is exposed. I have never seen readings like this. It is not attacking. It is waiting."),
                  L(N, "For an order. For the first time in twenty years, it is waiting for one voice instead of five."),
                  L(ROOK, "Whose voice?"),
                  L(N, "Whoever reaches the heart."),
                  L(KADE, "Harbour's quiet. The constructs fell into the water when the Harbinger did. Whatever you decide down there, we are behind you."),
                  L(MARA, "Then let's go and decide it together.")],
         "radio": [], "close": []},
    ]},
    # =========================================================================================== MISSION 200 (canon 70)
    {"id": "200", "title": "The Last Boundary", "region": "Thalassia — the Engine's heart", "world": "thalassia",
     "beat": "The Keeper's last message / the heart's defenses / final encounter / the choice / epilogue", "chapters": [
        {"id": "200A", "title": "The Keeper's Last Message", "location": "THE ENGINE'S HEART", "kind": "cutscene", "start": "th-port",
         "music": "nova_forgot",
         "open": [L(KEEPER, "If you are hearing this, the Harbinger has fallen and I am gone. Listen carefully, because I will only say it once.",
                    "We built the Engine to hold back a collapse. We gave it five boundaries, one each, so no one of us could rule it.",
                    "When the emergency came, we did not agree. We gave it five orders. It broke the world trying to obey us all.",
                    "Do not make our mistake. Whatever you tell it, tell it with one voice, and mean it."),
                  L(N, "The heart will defend itself until the last boundary is reached. After that, it listens."),
                  L(O, "Then we reach it.")],
         "radio": [], "close": []},
        {"id": "200B", "title": "Into the Heart", "location": "THE ENGINE'S HEART — THE OUTER CIRCUIT", "kind": "reach",
         "to": "th-research", "label": "Reach the last boundary", "music": "foundation_descent_49",
         "open": [L(ILYRA, "Reality is thin in here. You will see places you have been. They are not real. Keep moving.")],
         "radio": [L(MARA, "That was Haven-01. The night of the siege. Keep going."),
                   L(ROOK, "I just walked past myself. I looked terrible.")],
         "close": [L(N, "The last boundary. It has built one more guardian out of everything it has.")]},
        {"id": "200C", "title": "The Engine's Heart", "location": "THE LAST BOUNDARY", "kind": "boss", "boss": "200-the-engine-heart",
         "boss_name": "The Engine's Heart", "label": "Bring down the Engine's heart guardian", "music": "memory_devourer",
         "open": [L(N, "This is not the Harbinger. This is the Engine protecting itself, nothing more. Break the ward, and it will stop."),
                  L(KADE, "Haven is with you. All of it.")],
         "radio": [L(N, "It is warded by the Spark. Take it from its adds and bank it."),
                   L(MARA, "It is slowing down. It knows."),
                   L(N, "Final stand. It will not fight you much longer.")],
         "close": [L(N, "It has stopped. The last boundary is open.")]},
        {"id": "200D", "title": "One Voice", "location": "THE LAST BOUNDARY", "kind": "choice",
         "prompt": "The Convergence Engine is waiting for one order.",
         "options": [["rebuild", "Rebuild", "Lock the Engine down under the Dominion's seals. Reality steadies. The powers fade. Someone rules what is left."],
                     ["break", "Break", "Destroy the Engine. The Fracture runs free. The world stays wild, dangerous and full of power."],
                     ["merge", "Merge", "Join with NOVA inside the Engine and become the boundary the Five failed to be. Nobody owns the world again."]],
         "music": "recovered_memory",
         "open": [L(N, "Whatever you choose, I will carry it to the heart. One voice. Yours."),
                  L(MARA, "Whatever it is, I am with you."),
                  L(ROOK, "Same. Even if it is a bad idea."),
                  L(ILYRA, "There is no answer the Five would have agreed on. That was the whole problem.")],
         "by_choice": {
             "rebuild": [L(O, "Lock it down. No more Fractures."),
                         L(N, "Understood. Sealing every boundary. The Dominion's old seals will hold it now."),
                         L(KADE, "The skies are clearing over Nexus City. The rifts are closing, all of them."),
                         L(MARA, "It is quiet. I did not know the world could be this quiet."),
                         L(N, "The powers will fade, yours with them. The world is safe. It is also smaller, and someone will have to rule it."),
                         L(ROOK, "Let's make sure it is not the Regent's friends.")],
             "break": [L(O, "Break it. Nobody gets to hold this again."),
                       L(N, "Understood. Shattering the core. This will be loud."),
                       L(KADE, "The rifts are opening everywhere. They are not closing. They are settling."),
                       L(MARA, "The world will never be safe again."),
                       L(N, "No. But it will never answer to one voice again, either. Everyone who can reach for this power now can."),
                       L(ROOK, "So the real war starts now. Good. I was getting bored.")],
             "merge": [L(O, "We go in together, NOVA. We become the boundary."),
                       L(N, "I was hoping you would say that. Hold on to me."),
                       L(ILYRA, "Their readings are joining with the core. It is not resisting. It is making room."),
                       L(KADE, "The rifts are still open, but they are moving in patterns now. Like something is looking after them."),
                       L(MARA, "Is that you up there?"),
                       L(N, "It is both of us. The world will keep changing. But nobody will own it, and nobody will be alone in it again."),
                       L(ROOK, "Figures. Saving the world and you still find a way to be everywhere at once.")]},
         "radio": [],
         "close": [L(N, "It is done. What comes next is a world we chose."),
                   L(KADE, "Come home, Resonant. There is a lot of world left to look after.")]},
    ]},
]

STAGES = {"199A": "command_post", "199B": "pool", "199C": "tubes", "199D": "engine", "199E": "battlefield",
          "199F": "chamber", "199G": "chamber", "199H": "heart",
          "200A": "memory", "200B": "void", "200C": "heart", "200D": "heart"}
ACTS = {}


def _flat(seq):
    """the lines above are written as lists of L(...) groups; the builder wants one flat list of (speaker, text)"""
    out = []
    for x in seq:
        out += x if isinstance(x, list) else [x]
    return out


for _m in MISSIONS:
    for _c in _m["chapters"]:
        for _k in ("open", "radio", "close"):
            _c[_k] = _flat(_c.get(_k, []))
        if "by_choice" in _c:
            _c["by_choice"] = {k: _flat(v) for k, v in _c["by_choice"].items()}
