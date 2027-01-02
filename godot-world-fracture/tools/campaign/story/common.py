"""Shared names for the main story's chapter files (tools/campaign/story/ch*.py), read by tools/campaign/aftershock.py.

Each chapter file defines CHAPTER (its number and title), MISSIONS (the same shape as aftershock.py's: missions of
chapters, each chapter a gameplay kind with its opening and closing lines), STAGES (chapter id -> stage.gd set) and
ACTS (chapter id -> {spoken text: staged moment}). Speakers are UPPER CASE; the operator speaks as PLAYER.
"""
N, O = "NOVA", "PLAYER"
VOSS, SERA, RAINER, WARD, KAEL, COLE = "VOSS", "SERAPHINE", "RAINER", "WARD", "KAEL", "COLE"
CRANE = "CRANE"                      # Prefect Lysander Crane, the Ascendancy
ARCH = "THE ARCHITECT"               # the first of the two figures, named from Mission 13
VASQ = "OREN VASQ"                   # the second figure, the Architect's Second, named from Mission 13
TUROG = "VAEL TUROG"                 # the Severant, the ruler the Harbinger answers to, named from Mission 9
HARB = "THE HARBINGER"
ILYRA = "ILYRA SEN"
AUREN = "AUREN THALE"
ECHO = "THE ECHO"
VEIL = "VEILED SOVEREIGN"
WITNESS = "FIRST WITNESS"
GOL, NYX, CIPH = "GOLIATH", "NYX", "CIPHER"
DANIEL = "DANIEL"


def L(sp, *texts):
    return [(sp, t) for t in texts]


# the owner's Dec 6 scripts, read verbatim by place (tools/campaign/script_parse.py): R(mission, "3:1-4,5")
import os as _os, sys as _sys
_sys.path.insert(0, _os.path.dirname(_os.path.dirname(_os.path.abspath(__file__))))
import script_parse as _sp

CONV3 = _os.path.join(_sp.DOCS, "conv-3-missions-08-onward.txt")
CONV4 = _os.path.join(_sp.DOCS, "conv-4-missions-35-onward.txt")   # Missions 38–64
CONV5 = _os.path.join(_sp.DOCS, "conv-5-missions-65-onward.txt")   # Missions 65–91
CONV6 = _os.path.join(_sp.DOCS, "conv-6-missions-92-onward.txt")   # Missions 92–100
CONV7 = _os.path.join(_sp.DOCS, "conv-7-chapter-10.txt")            # Missions 116 onward (Chapter 10)
CONV8 = _os.path.join(_sp.DOCS, "conv-8-chapter-10.txt")            # Missions 120 onward (Chapter 10)
CONV9 = _os.path.join(_sp.DOCS, "conv-9-chapter-11.txt")            # Missions 131 onward (Chapter 11)
CONV9B137 = _os.path.join(_sp.DOCS, "conv-9b-mission-137-full.txt")  # the dialogue-complete Mission 137
CONV10 = _os.path.join(_sp.DOCS, "conv-10-chapter-11.txt")          # Missions 138 onward (Chapter 11)
CONV11 = _os.path.join(_sp.DOCS, "conv-11-chapter-11.txt")          # Missions 146 onward (Chapter 11)
CONV12 = _os.path.join(_sp.DOCS, "conv-12-chapter-11.txt")          # Missions 157 onward (Chapter 11)
CONV13 = _os.path.join(_sp.DOCS, "conv-13.txt")                     # Missions 166 onward (Chapter 11, then Chapter 15)
CONV14 = _os.path.join(_sp.DOCS, "conv-14.txt")                     # the rewritten Mission 173 onward
CONV15 = _os.path.join(_sp.DOCS, "conv-15.txt")                     # Mission 185 onward (conv 14 filled up)
CONV16 = _os.path.join(_sp.DOCS, "conv-16.txt")                     # Mission 195 onward (conv 15 filled up)
CONV6B = _os.path.join(_sp.DOCS, "conv-6b-missions-101-103.txt")  # Missions 101–103 as settled (Dec 25)


def R(mid, spec, script=CONV3):
    """the script's own lines for mission `mid`, by section and line number (script_parse.py prints the numbering)"""
    return list(_sp.refs(script, mid, spec))


def T(*texts):
    """what a screen shows: a caption"""
    return [("TERMINAL", t) for t in texts]


def cole_lives_on_as(missions, who="KADE"):
    """Captain Cole dies in Mission 06 and stays dead (the owner's bible). Later scripts sometimes still give him live
    lines; those go to `who`, who commands after him. Recordings of Cole stay his."""
    for m in missions:
        for c in m["chapters"]:
            for k in ("open", "close", "radio"):
                if c.get(k):
                    c[k] = [(who if sp == "COLE" else sp, t) for sp, t in c[k]]
    return missions
