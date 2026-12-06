"""Chapter 7 (was 8 until Dec 6) — The War Before Dawn, Missions 59–60 (its 53–58 gave way to the owner's Chapter 6): six days left on the Continuity Lock. In the Shattered Expanse, at the
edge of Auren's map, the Zero Point plays back the First War — the Elyndra Concord, the Null Choir, the Unbound — and
shows what the Promise was made from. The First Witness examines the sixth; NOVA wakes in her original form; the
Severant falls, and hands over the seal of endings."""
from common import *

CHAPTER = (7, "The War Before Dawn")
YOUNG_AUREN = "AUREN (MEMORY)"
YOUNG_TUROG = "TUROG (MEMORY)"
UNBOUND = "UNBOUND ELDER"
CHOIR = "CHOIR VOICE"

MISSIONS = [
    # =========================================================================================== MISSION 59
    {"id": "59", "title": "The Original Intelligence", "region": "The Shattered Expanse", "world": "shattered-reefs",
     "beat": "NOVA's original form / Origin Memory Zero / the way to the spire", "chapters": [
        {"id": "59A", "title": "Interference", "location": "EXT. THE SPIRE APPROACH", "kind": "cutscene", "start": "sr-spire",
         "open": L(N, "Operator, the spire is wrapped in a Choir silence field. Nothing gets through it. Not you. Not me.")
         + L(SERA, "Turog's last wall.")
         + L(N, "Not quite. There is something inside me that the field doesn't touch. The Witness called it Origin Memory Zero. I have never been able to open it.")
         + L(O, "Try."),
         "close": []},
        {"id": "59B", "title": "Hold Her", "location": "EXT. THE SPIRE APPROACH", "kind": "survive", "amount": 70,
         "label": "Protect NOVA while she opens Memory Zero",
         "open": L(N, "This will take time. And I will not be able to talk. Please keep talking to me anyway.")
         + L(O, "I'm here. Take your time."),
         "close": L(N, "...")}
        ,
        {"id": "59C", "title": "Original Form", "location": "EXT. THE SPIRE APPROACH", "kind": "cutscene",
         "open": L(N, "Operator. Look at me.")
         + L(O, "NOVA. You're...")
         + L(N, "This is what I was. Before the voice package. Before the tactical overlay. The Astryans' last lighthouse.")
         + L(N, "Memory Zero isn't Astryan. It's older. It was in the Seed-fragment they found you with. Elenya put a piece of it in me. So I could always find you.")
         + L(SERA, "She's beautiful.")
         + L(N, "Thank you. I am also, for the first time, slightly frightened of myself. The field is open. Go."),
         "close": []},
    ]},
    # =========================================================================================== MISSION 60
    {"id": "60", "title": "The Severant's Fall", "region": "The Shattered Expanse", "world": "shattered-reefs",
     "beat": "The spire / the last fight with Turog / the seal of endings", "chapters": [
        {"id": "60A", "title": "The Spire", "location": "EXT. THE SPIRE — THE ASCENT", "kind": "kills", "amount": 12, "start": "sr-spire",
         "label": "Climb the spire through the Choir",
         "open": L(GOL, "Last climb.")
         + L(NYX, "You said that at the abbey.")
         + L(GOL, "I mean it more now."),
         "close": []},
        {"id": "60B", "title": "The Argument", "location": "EXT. THE SPIRE — THE SUMMIT", "kind": "cutscene",
         "open": L(TUROG, "You came. With all of them. Ilyra. Auren. The Echo in your lamp. Even the Sovereign.")
         + L(ILYRA, "Vael. Come home.")
         + L(TUROG, "I came home once, Ilyra. And then the Promise made my seal a crime.")
         + L(O, "I didn't make it a crime. I made it a choice. You wanted to make it for everyone.")
         + L(TUROG, "Someone has to. The Architect will hold the world still in five days. Better an ending than a cage.")
         + L(O, "Better a door than both."),
         "close": []},
        {"id": "60C", "title": "The Severant", "location": "EXT. THE SPIRE — THE SUMMIT", "kind": "boss", "boss": "severant-final",
         "boss_name": "Vael Turog, the Severant", "label": "End the argument",
         "open": L(TUROG, "Then let's finish it, little seed.")
         + L(N, "He's not holding back this time."),
         "close": L(TUROG, "...There. You won. Again. You always win the fight. It's the rest you never finish.")}
        ,
        {"id": "60D", "title": "The Seal of Endings", "location": "EXT. THE SPIRE — THE SUMMIT", "kind": "cutscene",
         "open": L(TUROG, "Take it. The seal. It's eating me. It always did.")
         + L(O, "Why give it to me?")
         + L(TUROG, "Because someone must be able to end things, or nothing means anything. And you're the only one I've ever met who'd hate doing it.")
         + L(ILYRA, "Vael.")
         + L(TUROG, "Sing for me, Ilyra. The old one. The one about the river.")
         + L(ILYRA, "...")
         + L(N, "Fifth seal restored. All five stars are bright.")
         + L(SERA, "He's gone.")
         + L(AUREN, "No. He's ended. He'd want the right word."),
         "close": []},
    ]},
]

STAGES = {
    "59A": "spire", "59B": "spire", "59C": "spire",
    "60A": "spire", "60B": "spire", "60C": "spire", "60D": "spire",
}
ACTS = {
    "59C": {"Operator. Look at me.": "nova_form"},
    "60D": {"Fifth seal restored. All five stars are bright.": "seal"},
}
BOSSES = {"choir-hymnal": "colossus", "severant-final": "severant-final"}
