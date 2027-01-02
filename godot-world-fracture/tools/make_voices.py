#!/usr/bin/env python3
"""World Fracture's voice bank: every line in data/dialogue/*.json, voiced.

Sources: the owner's campaign dialogue draft (campaign_draft1.json, 257 lines, stable ids), the campaign's playable
chapters (campaign_full.json, the lead's draft lines M<nn>_D<nn>), the people's talk (people.json) and Mission 01's opening
(m01_opening.json: the owner's cinematic script, ten lines of it recorded by the owner, plus the lines that join it to
the game). Lines with a `provided` recording use it (from assets-src/voices-provided); everything else is voiced with
Piper (local neural TTS, voices from github.com/rhasspy/piper v0.0.2), one cast voice per speaker, then given the
speaker's treatment with ffmpeg (NOVA's synthetic shimmer, the building PA, phone and radio speakers, Vyrak's depth).

PLAYER lines are voiced three times (_m, _f, _r) so they match the body the player built.

Writes audio/voices/lines/<id>.ogg and data/dialogue/voices.json:
  { "lines": { id: { "speaker", "text", "dur", "variants": [..] } }, "by_text": { "SPEAKER|text": id } }

Usage: python3 tools/make_voices.py <piper voices dir> [--force] [--only ID_PREFIX]
       python3 tools/make_voices.py --relink      # only move takes to their lines' current ids (no TTS)
Re-running skips lines whose .ogg exists (unless --force). Every run first relinks: ids are positions, and a take is
moved with its text when lines are written in (relink), never left under an id that now says something else.
"""
import shutil
import json, os, re, subprocess, sys, tempfile, wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROVIDED = os.path.join(os.path.dirname(ROOT), "assets-src", "voices-provided")
# VOICES_OUT / VOICES_INDEX: write the takes and the index elsewhere (a long re-voice runs outside the git work tree,
# then the results are copied in)
OUT = os.environ.get("VOICES_OUT") or os.path.join(ROOT, "audio", "voices", "lines")

LT = "en-us-libritts-high"
# speaker -> (model, libritts speaker id or None, treatment)
CAST = {
    "NOVA": (LT, 723, "nova"),       # closest cast voice to the owner's NOVA recordings (was 555)
    "PLAYER_m": (LT, 90, "plain"),
    "PLAYER_f": (LT, 195, "plain"),
    "PLAYER_r": (LT, 90, "robot"),
    "NEWS": (LT, 764, "tv"),         # closest to the owner's news anchor (was 15)
    "RADIO": (LT, 330, "radio"),
    "AIR TRAFFIC": (LT, 330, "radio"),   # the airfield towers of the regional side missions (Dec 30)
    "DIRECTORATE SCANNER": (LT, 330, "radio"),   # the police band (the underworld, Dec 29)
    "MOM": (LT, 255, "phone"),
    "LENA": (LT, 525, "plain"),      # the Mission 01 neighbour (was MARA until Dec 6: Lt. Mara Voss is someone else)
    # the owner's Chapter 1 cast from Mission 06 (Dec 6, docs/story/fracture-descent): voices nobody else uses,
    # picked by pitch from the unused LibriTTS speakers
    "MARA": (LT, 343, "plain"),      # Lieutenant Mara Voss
    "ROOK": (LT, 42, "plain"),       # Sergeant Elias Rook
    "KADE": (LT, 161, "plain"),      # Commander Sera Kade
    "THE FIRST KEEPER": (LT, 182, "deep"),
    "MISSING SOLDIER": (LT, 49, "plain"),
    "RESEARCHER": (LT, 21, "tv"),            # recordings
    "SECOND RESEARCHER": (LT, 413, "tv"),
    "RESEARCH DIRECTOR": (LT, 518, "tv"),
    "UNKNOWN RESEARCHER": (LT, 448, "tv"),
    "UNKNOWN TRANSMISSION": (LT, 427, "radio"),
    "TERMINAL": ("en-us-amy-low", None, "pa"),   # what a screen reads out
    # Missions 02-04 (Dec 6, chat-2-expand-storyline-integration.txt): the transit, the junction, the monitoring facility
    "SECOND OFFICER": (LT, 84, "plain"),
    "MILITARY OFFICER": (LT, 118, "plain"),
    "WOMAN": (LT, 163, "plain"),
    "RECORDED TECHNICIAN": (LT, 198, "phone"),
    "UNKNOWN COMMANDER": (LT, 229, "radio"),
    "FACILITY DIRECTOR": (LT, 289, "tv"),
    "UNKNOWN MILITARY VOICE": (LT, 311, "radio"),
    "TRANSPORT SYSTEM": ("en-us-amy-low", None, "pa"),
    "FACILITY SYSTEM": ("en-gb-alan-low", None, "pa"),
    "VOLUNTEER": (LT, 323, "plain"),
    "MEDICAL OFFICER": (LT, 366, "plain"),
    "TECHNICIAN": (LT, 374, "plain"),
    "EMERGENCY BROADCAST": (LT, 412, "radio"),
    # Missions 176-177 (Jan 1, conv-14)
    "WATCHER": (LT, 352, "plain"),
    "GARDENER": (LT, 219, "plain"),
    "FIRST RECORDED SPEAKER": (LT, 167, "tv"),
    "SECOND RECORDED SPEAKER": (LT, 301, "tv"),
    "ORIGIN PURSUER": ("en-gb-alan-low", None, "fracture"),
    "SOVEREIGN BLOOM": ("en-gb-alan-low", None, "fracture"),
    # Missions 178-179
    "AVEN": (LT, 83, "plain"),
    "OREN": (LT, 240, "plain"),
    "SELA": (LT, 305, "plain"),
    "NIMA": (LT, 118, "plain"),
    "SEVENTH COMMUNITY REPRESENTATIVE": (LT, 272, "plain"),
    "ACCORD EXECUTOR": ("en-gb-alan-low", None, "fracture"),
    "ALTERATION RECORD": ("en-gb-alan-low", None, "fracture"),
    "CONFLUENCE WARDEN": ("en-gb-alan-low", None, "fracture"),
    # Mission 180
    "VAELOR": (LT, 57, "tv"),
    "WATER KEEPER": (LT, 212, "plain"),
    "RECORD KEEPER": (LT, 333, "plain"),
    "GATEKEEPER": (LT, 96, "plain"),
    "FIFTH REPRESENTATIVE": (LT, 281, "plain"),
    "SIXTH REPRESENTATIVE": (LT, 177, "plain"),
    "UNKNOWN ARCHIVE OFFICIAL": (LT, 263, "phone"),
    "DELEGATION EXECUTOR": ("en-gb-alan-low", None, "fracture"),
    # Mission 181
    "MORROW": (LT, 141, "tv"),
    "THIRD RECORDED SPEAKER": (LT, 199, "tv"),
    "FOURTH RECORDED SPEAKER": (LT, 318, "tv"),
    "FIFTH RECORDED SPEAKER": (LT, 88, "tv"),
    "SIXTH RECORDED SPEAKER": (LT, 246, "tv"),
    "SECONDARY CUSTODIAN": ("en-gb-alan-low", None, "fracture"),
    "FALSE VAELOR": ("en-gb-alan-low", None, "fracture"),
    # Mission 183
    "STATION VOICE": ("en-us-amy-low", None, "pa"),
    "COMMUNITY REPRESENTATIVE": (LT, 339, "tv"),
    "FALSE SERIN": ("en-gb-alan-low", None, "fracture"),
    "FALSE LYRA": ("en-gb-alan-low", None, "fracture"),
    # Mission 184
    "OUTPOST SYSTEM": ("en-gb-alan-low", None, "pa"),
    "FIRST RESPONSE": ("en-us-amy-low", None, "fracture"),
    # Mission 185 (conv-15)
    "RECORDED RESIDENT": (LT, 156, "tv"),
    "RECORDED ARCHIVIST": (LT, 287, "tv"),
    "RECORDED SETTLER": (LT, 74, "tv"),
    "HAVEN RESIDENT": (LT, 209, "plain"),
    "UNKNOWN SETTLER": (LT, 343, "tv"),
    "RECOVERED INSTRUCTION": ("en-gb-alan-low", None, "pa"),
    "ORIGINAL TRANSFER RECORD": ("en-gb-alan-low", None, "pa"),
    # Mission 186
    "ILYEN": (LT, 122, "plain"),
    "FOUNDING RECORD — ACCOUNT ONE": (LT, 191, "tv"),
    "FOUNDING RECORD — ACCOUNT TWO": (LT, 44, "tv"),
    "FOUNDING RECORD — ACCOUNT THREE": (LT, 298, "tv"),
    "FOUNDING RESEARCHER": (LT, 233, "tv"),
    "RECOVERED RESEARCHER": (LT, 361, "tv"),
    "FALSE ILYEN": ("en-gb-alan-low", None, "fracture"),
    # Mission 187
    "ASSEMBLY ELDER": (LT, 102, "plain"),
    "RECORDED WITNESS": (LT, 274, "tv"),
    "QUESTIONER": (LT, 29, "tv"),
    "LAST WITNESS": (LT, 355, "tv"),
    "ARCHIVE CONSTRUCT": ("en-gb-alan-low", None, "fracture"),
    "FALSE COMMUNITY VOICE": ("en-gb-alan-low", None, "fracture"),
    # Mission 188
    "FIRST RECEIVER": (LT, 207, "tv"),
    # Mission 189
    "TAVIAN": (LT, 135, "plain"),
    "FORMER ASSISTANT": (LT, 317, "plain"),
    "SELENE ARCT": (LT, 162, "tv"),
    "INTERPRETER": ("en-gb-alan-low", None, "fracture"),
    # Mission 190
    "ESHARA": (LT, 251, "plain"),
    "TESTIMONY": (LT, 186, "tv"),
    "ORIGIN VOICE": ("en-us-amy-low", None, "fracture"),
    # Missions 191-193
    "PRESENCE": ("en-us-amy-low", None, "fracture"),
    "FIRST ASSUMPTION": ("en-gb-alan-low", None, "fracture"),
    "ORIN": (LT, 178, "plain"),
    "FIRST INHERITOR": (LT, 92, "tv"),
    "SECOND INHERITOR": (LT, 314, "tv"),
    "THIRD INHERITOR": (LT, 48, "tv"),
    "COUNCIL SPEAKER": (LT, 267, "plain"),
    "LEGACY EXECUTOR": ("en-gb-alan-low", None, "fracture"),
    "SETTLEMENT RESIDENT": (LT, 231, "plain"),
    "SETTLEMENT ENGINEER": (LT, 113, "plain"),
    "UNKNOWN RECORDED WITNESS": (LT, 296, "tv"),
    # Mission 194
    "RECORDED OBSERVATION": (LT, 145, "tv"),
    "UNKNOWN WITNESS": (LT, 328, "radio"),
    "WITNESS ZERO": (LT, 71, "tv"),
    "FIRST WITNESS SENTINEL": ("en-gb-alan-low", None, "fracture"),
    # Missions 195-196 (conv-16)
    "SECOND PRESENCE": ("en-gb-alan-low", None, "crown"),
    "INTERPRETATION ENGINE": ("en-gb-alan-low", None, "fracture"),
    "ARRIVAL WARDEN": ("en-gb-alan-low", None, "fracture"),
    # Missions 197-198
    "RECORDED SYSTEM": ("en-gb-alan-low", None, "pa"),
    "STATION SYSTEM": ("en-us-amy-low", None, "pa"),
    "ARCHIVE RECORD": ("en-gb-alan-low", None, "pa"),
    "INDEPENDENT OBSERVATION RECORD": ("en-us-amy-low", None, "pa"),
    "AUTHORITY ARCHITECT": ("en-gb-alan-low", None, "fracture"),
    # Missions 173-175 (Jan 1, conv-13/conv-14)
    "ANCIENT REPRESENTATIVE": (LT, 133, "tv"),
    "ASSEMBLY DEFENDER": ("en-gb-alan-low", None, "fracture"),
    "ASSEMBLY PRETENDER": ("en-gb-alan-low", None, "fracture"),
    "ASSEMBLY PROJECTION": ("en-gb-alan-low", None, "fracture"),
    "ASSEMBLY REPRESENTATIVE FIVE": (LT, 254, "plain"),
    "ASSEMBLY REPRESENTATIVE FOUR": (LT, 403, "plain"),
    "ASSEMBLY REPRESENTATIVE ONE": (LT, 505, "plain"),
    "ASSEMBLY REPRESENTATIVE SEVEN": (LT, 592, "plain"),
    "ASSEMBLY REPRESENTATIVE SIX": (LT, 671, "plain"),
    "ASSEMBLY REPRESENTATIVE THREE": (LT, 748, "plain"),
    "ASSEMBLY REPRESENTATIVE TWO": (LT, 828, "plain"),
    "COMMUNITY MEMBER": (LT, 104, "plain"),
    "DEPARTURE WARDEN": ("en-gb-alan-low", None, "fracture"),
    "FALSE REPRESENTATIVE": (LT, 227, "plain"),
    "FIRST INTERPRETER": (LT, 379, "plain"),
    "FOUNDER": (LT, 479, "tv"),
    "FOUNDER FIVE": (LT, 576, "tv"),
    "FOUNDER FOUR": (LT, 653, "tv"),
    "FOUNDER ONE": (LT, 733, "tv"),
    "FOUNDER RECORDING": (LT, 814, "tv"),
    "FOUNDER SEVEN": (LT, 71, "tv"),
    "FOUNDER SIX": (LT, 206, "tv"),
    "FOUNDER THREE": (LT, 359, "tv"),
    "FOUNDER TWO": (LT, 462, "tv"),
    "RESEARCH ASSISTANT": (LT, 557, "plain"),
    "SECOND COMMUNITY MEMBER": (LT, 638, "plain"),
    # Missions 159-172 (Jan 1, conv-12/conv-13)
    "ADMINISTRATOR": ("en-gb-alan-low", None, "fracture"),
    "ARCHIVE INTELLIGENCE": ("en-gb-alan-low", None, "fracture"),
    "ARCHIVE KEEPER RECORDING": (LT, 111, "tv"),
    "AREN SOL": (LT, 209, "plain"),
    "ASHA": (LT, 297, "plain"),
    "CIVILIAN ONE": (LT, 425, "plain"),
    "CIVILIAN RECORDING": (LT, 506, "tv"),
    "CIVILIAN TWO": (LT, 577, "plain"),
    "CONTINUATION AUTHORITY": ("en-gb-alan-low", None, "fracture"),
    "CONVERGENCE MARSHAL": ("en-gb-alan-low", None, "fracture"),
    "COUNCIL MEMBER ONE": (LT, 639, "plain"),
    "COUNCIL MEMBER THREE": (LT, 699, "plain"),
    "COUNCIL MEMBER TWO": (LT, 768, "plain"),
    "COUNCIL REPRESENTATIVE FIVE": (LT, 827, "plain"),
    "COUNCIL REPRESENTATIVE FOUR": (LT, 73, "plain"),
    "COUNCIL REPRESENTATIVE ONE": (LT, 183, "plain"),
    "COUNCIL REPRESENTATIVE SIX": (LT, 272, "plain"),
    "COUNCIL REPRESENTATIVE THREE": (LT, 401, "plain"),
    "COUNCIL REPRESENTATIVE TWO": (LT, 478, "plain"),
    "COUNCIL TRANSMISSION": (LT, 556, "tv"),
    "CUSTODY AUTHORITY": ("en-gb-alan-low", None, "fracture"),
    "DISSENTING REPRESENTATIVE": (LT, 623, "plain"),
    "ELDERLY RESIDENT": (LT, 683, "plain"),
    "EVACUATION OFFICER": (LT, 746, "plain"),
    "FALSE MAELIN": (LT, 812, "plain"),
    "FIFTH SPEAKER": (LT, 43, "plain"),
    "FIRST CITY REPRESENTATIVE": (LT, 152, "plain"),
    "FIRST CITY TRANSMISSION": (LT, 249, "tv"),
    "FIRST CUSTODIAN FIVE": (LT, 377, "plain"),
    "FIRST CUSTODIAN FOUR": (LT, 457, "plain"),
    "FIRST CUSTODIAN ONE": (LT, 539, "plain"),
    "FIRST CUSTODIAN SIX": (LT, 603, "plain"),
    "FIRST CUSTODIAN THREE": (LT, 668, "plain"),
    "FIRST CUSTODIAN TWO": (LT, 730, "plain"),
    "FIRST RECOGNIZER": ("en-gb-alan-low", None, "fracture"),
    "FIRST REMEMBERER": (LT, 792, "plain"),
    "FIRST SPEAKER": (LT, 854, "plain"),
    "FOUNDATION SOVEREIGN": ("en-gb-alan-low", None, "fracture"),
    "FOUNDATION SYSTEM": ("en-gb-alan-low", None, "fracture"),
    "FOURTH SPEAKER": (LT, 128, "plain"),
    "FRAGMENT": ("en-gb-alan-low", None, "fracture"),
    "HABITAT SOVEREIGN": ("en-gb-alan-low", None, "fracture"),
    "HORIZON INTERPRETER": ("en-gb-alan-low", None, "fracture"),
    "LAST CUSTODIAN": (LT, 222, "plain"),
    "LIORA": (LT, 355, "plain"),
    "LIVING ARCHIVIST": ("en-gb-alan-low", None, "fracture"),
    "MAERA": (LT, 438, "plain"),
    "MEMORY HARVESTER": ("en-gb-alan-low", None, "fracture"),
    "MEMORY RECORDING": (LT, 515, "tv"),
    "MIRA SOLEN": (LT, 587, "plain"),
    "NINTH HAVEN SECURITY": ("en-gb-alan-low", None, "fracture"),
    "ORIGINAL ENGINEER": (LT, 648, "plain"),
    "ORIGINAL HABITAT COUNCIL": (LT, 711, "plain"),
    "ORIGINAL RECORDING": (LT, 776, "tv"),
    "PILOT RECORDING": (LT, 835, "tv"),
    "PRESERVATION GUARDIAN": ("en-gb-alan-low", None, "fracture"),
    "RECORDED CHILD": (LT, 95, "tv"),
    "RECORDED COMMUNITY REPRESENTATIVE": (LT, 201, "tv"),
    "RECORDED COUNCIL MEMBER": (LT, 283, "tv"),
    "RECORDED PARENT": (LT, 415, "tv"),
    "RECORDED RESEARCHER": (LT, 498, "tv"),
    "RESIDENT TWO": (LT, 564, "plain"),
    "RIDGE BREAKER": ("en-gb-alan-low", None, "fracture"),
    "SECOND RECORDING": (LT, 632, "tv"),
    "SECOND SPEAKER": (LT, 692, "plain"),
    "SERIN": (LT, 756, "plain"),
    "SEVENTH FIGURE": (LT, 820, "plain"),
    "SEVENTH OBSERVER": (LT, 59, "plain"),
    "SILENT WITNESS": ("en-gb-alan-low", None, "fracture"),
    "SIXTH SPEAKER": (LT, 170, "plain"),
    "STONE COUNCIL RECORDING": (LT, 263, "tv"),
    "TALEN": (LT, 390, "plain"),
    "TESSA RENN": (LT, 470, "plain"),
    "THE IDENTITY SOVEREIGN": ("en-gb-alan-low", None, "fracture"),
    "THE MEMORY OF THE FIRST REMEMBERER": ("en-gb-alan-low", None, "fracture"),
    "THE ORIGINAL DIVIDE GUARDIAN": ("en-gb-alan-low", None, "fracture"),
    "THE UNANIMOUS PRETENDER": ("en-gb-alan-low", None, "fracture"),
    "THE WORLD REMEMBERER": ("en-gb-alan-low", None, "fracture"),
    "THIRD SPEAKER": (LT, 548, "plain"),
    "TRANSMISSION": (LT, 611, "tv"),
    "TWELFTH REPRESENTATIVE": (LT, 676, "plain"),
    "UNKNOWN COUNCIL VOICE": (LT, 739, "plain"),
    "UNKNOWN SPEAKER": (LT, 801, "plain"),
    # Missions 157-158 (Dec 26, conv-12)
    "MERIDIAN INTELLIGENCE": ("en-gb-alan-low", None, "fracture"),
    "MERIDIAN CONDUCTOR": ("en-gb-alan-low", None, "fracture"),
    "THRESHOLD SENTINEL": ("en-gb-alan-low", None, "fracture"),
    "IRENA": (LT, 103, "plain"),
    "UNKNOWN CUSTODIAN": (LT, 192, "tv"),
    "FOURTH RESEARCHER": (LT, 269, "tv"),
    "RESEARCHER THREE": (LT, 388, "tv"),
    "ANOTHER CUSTODIAN": (LT, 455, "tv"),
    # Missions 141-156 (Dec 26, conv-10/conv-11)
    "ALL SIX CUSTODIANS": (LT, 89, "plain"),
    "ANCIENT INSCRIPTION": ("en-gb-alan-low", None, "fracture"),
    "ANCIENT RESEARCHER": (LT, 164, "tv"),
    "ARCHIVE KEEPER": (LT, 232, "plain"),
    "ARCHIVE OFFICIAL": (LT, 296, "plain"),
    "ARCHIVE ONE — EXPEDITION LOG": (LT, 400, "tv"),
    "ARCHIVE THREE — INCIDENT LOG": (LT, 456, "tv"),
    "ARCHIVE TWO — RESEARCH LOG": (LT, 516, "tv"),
    "ASSEMBLY ARBITER": ("en-gb-alan-low", None, "fracture"),
    "AUREN": (LT, 566, "plain"),
    "CELESTIAL SURVEYOR": ("en-gb-alan-low", None, "fracture"),
    "CIVILIAN WITNESS": (LT, 614, "plain"),
    "COMMUNITY LEADER": (LT, 662, "plain"),
    "CONTINUATION ENFORCER": ("en-gb-alan-low", None, "fracture"),
    "COUNCIL BREAKER": ("en-gb-alan-low", None, "fracture"),
    "DAMAGED RECORDING": (LT, 710, "tv"),
    "DAREN": (LT, 758, "plain"),
    "DR. VEYRA": (LT, 805, "plain"),
    "EVARA": (LT, 851, "plain"),
    "FALSE TRANSMISSION": ("en-gb-alan-low", None, "fracture"),
    "FALSE WITNESS": (LT, 94, "plain"),
    "FIFTH CUSTODIAN": (LT, 168, "plain"),
    "FINAL CUSTODIAN": (LT, 234, "plain"),
    "FINAL CUSTODIAN RECORD": (LT, 298, "tv"),
    "FIRST CUSTODIAN": (LT, 402, "plain"),
    "FIRST REPRESENTATIVE": (LT, 458, "plain"),
    "FIRST WITNESS GUARDIAN": ("en-gb-alan-low", None, "fracture"),
    "FOURTH CUSTODIAN": (LT, 519, "plain"),
    "FOURTH REPRESENTATIVE": (LT, 568, "plain"),
    "GUARD": (LT, 617, "plain"),
    "ILYRA VENN": (LT, 665, "plain"),
    "KAIRA": (LT, 712, "plain"),
    "LEDGER EXECUTOR": ("en-gb-alan-low", None, "fracture"),
    "LEDGER STEWARD": (LT, 760, "plain"),
    "LYRA": (LT, 807, "plain"),
    "MANDATE EXECUTOR": ("en-gb-alan-low", None, "fracture"),
    "MEMORY EATER": ("en-gb-alan-low", None, "fracture"),
    "MIRA": (LT, 853, "plain"),
    "ORIGIN CUSTODIAN": ("en-gb-alan-low", None, "fracture"),
    "ORIGIN WITNESS": (LT, 96, "plain"),
    "ORIGINAL RESEARCHER": (LT, 171, "tv"),
    "ORIGINAL SIXTH PARTICIPANT": (LT, 237, "tv"),
    "ORREN": (LT, 303, "plain"),
    "PACT EXECUTOR": ("en-gb-alan-low", None, "fracture"),
    "RECORDED MESSAGE": (LT, 404, "tv"),
    "RECORDING": (LT, 460, "tv"),
    "RECOVERED RECORDING": (LT, 522, "tv"),
    "REFUGE EXECUTOR": ("en-gb-alan-low", None, "fracture"),
    "RHEM": (LT, 571, "plain"),
    "SECOND CUSTODIAN": (LT, 620, "plain"),
    "SECOND REPRESENTATIVE": (LT, 667, "plain"),
    "SELENE": (LT, 714, "plain"),
    "SETTLEMENT REPRESENTATIVE": (LT, 762, "plain"),
    "SEVENTH WITNESS": (LT, 809, "plain"),
    "SIXTH CUSTODIAN": (LT, 855, "plain"),
    "SOVEN": (LT, 98, "plain"),
    "TAREN": (LT, 174, "plain"),
    "THE FIRST ARRIVAL": ("en-gb-alan-low", None, "fracture"),
    "THERON": (LT, 241, "plain"),
    "THIRD CUSTODIAN": (LT, 348, "plain"),
    "THRESHOLD GUARDIAN": ("en-gb-alan-low", None, "fracture"),
    "UNKNOWN RECORDING": (LT, 407, "tv"),
    "UNKNOWN SURVIVOR": (LT, 463, "plain"),
    "UNMOORED GUARDIAN": ("en-gb-alan-low", None, "fracture"),
    "VAEL": (LT, 524, "plain"),
    "VESKA": (LT, 573, "plain"),
    # Missions 135-140 (Dec 26, conv-9/conv-10)
    "ORIGIN REGISTRAR": ("en-gb-alan-low", None, "fracture"),
    "DELEGATION WARDEN": ("en-gb-alan-low", None, "fracture"),
    "MAINTENANCE CUSTODIAN": ("en-gb-alan-low", None, "fracture"),
    "CONTINUATION ARBITER": ("en-gb-alan-low", None, "fracture"),
    "ADMINISTRATIVE VOICE": ("en-gb-alan-low", None, "fracture"),
    "ADMINISTRATIVE RECORDER": ("en-gb-alan-low", None, "fracture"),
    "DELEGATION WITNESS": (LT, 80, "tv"),
    "UNKNOWN RECIPIENT": (LT, 149, "plain"),
    "INDEPENDENT VERIFIER": (LT, 217, "tv"),
    "ORIGINAL ISSUING AUTHORITY": (LT, 276, "tv"),
    "EXTENSION AUTHORITY": (LT, 376, "tv"),
    "RECOVERED RECORD": (LT, 433, "tv"),
    "CONTINUATION COMMANDER": (LT, 481, "radio"),
    "ARCHIVE TECHNICIAN": (LT, 538, "radio"),
    "RECOVERED MESSAGE": (LT, 583, "tv"),
    # Missions 132-134 (Dec 26, conv-9)
    "INDEX KEEPER": ("en-gb-alan-low", None, "fracture"),
    "CURATOR": ("en-gb-alan-low", None, "fracture"),
    "WITNESS SENTINEL": ("en-gb-alan-low", None, "fracture"),
    "ORIGINAL WITNESS": (LT, 74, "tv"),
    "REDACTION COMMANDER": (LT, 139, "radio"),
    "REVIEW WITNESS": (LT, 197, "tv"),
    "MAINTENANCE WITNESS": (LT, 251, "tv"),
    "TERRITORIAL WITNESS": (LT, 304, "tv"),
    "RECIPROCAL WITNESS": (LT, 396, "tv"),
    # Missions 128-131 (Dec 25, conv-8/conv-9)
    "FACILITY INTELLIGENCE": ("en-gb-alan-low", None, "fracture"),
    "VAULT INTELLIGENCE": ("en-gb-alan-low", None, "fracture"),
    "STATION INTELLIGENCE": ("en-gb-alan-low", None, "fracture"),
    "STATION WARDEN": ("en-gb-alan-low", None, "fracture"),
    "CONVERGENCE WARDEN": ("en-gb-alan-low", None, "fracture"),
    "ARRAY INTELLIGENCE": ("en-gb-alan-low", None, "fracture"),
    "ARRAY EXECUTOR": ("en-gb-alan-low", None, "fracture"),
    "LEAD RESEARCHER": (LT, 68, "tv"),
    "MARA VENN": (LT, 117, "plain"),
    "DR. ELIAN VOSS": (LT, 169, "tv"),
    "RESEARCHER TWO": (LT, 214, "tv"),
    "ASSISTANT": (LT, 259, "tv"),
    "RESEARCHER ONE": (LT, 299, "tv"),
    "THIRD RESEARCHER": (LT, 383, "tv"),
    "LATER RESEARCHER": (LT, 422, "tv"),
    # Missions 124-127 (Dec 25, conv-8)
    "FIRST SEAL KEEPER": ("en-gb-alan-low", None, "fracture"),
    "SECOND WITNESS": (LT, 63, "tv"),
    "FINAL WITNESS": (LT, 110, "tv"),
    "ORIGINAL ASSEMBLY RECORDING": (LT, 155, "tv"),
    "WITNESS ONE": (LT, 199, "tv"),
    "WITNESS TWO": (LT, 236, "tv"),
    "WITNESS THREE": (LT, 275, "tv"),
    "ORIGINAL ASSEMBLY MEMBER": (LT, 354, "tv"),
    "UNKNOWN OPERATIVE": (LT, 392, "radio"),
    "RECOVERED CONDITION": (LT, 428, "tv"),
    "OPPOSING REPRESENTATIVE": (LT, 461, "tv"),
    "THIRD REPRESENTATIVE": (LT, 503, "tv"),
    # Chapter 10, Mission 123 (Dec 25, conv-8); the candidate, the unknown person and the Last Unnamed are one person, one voice
    "THE LAST UNNAMED": (LT, 384, "plain"),
    "UNKNOWN PERSON": (LT, 384, "plain"),
    "CANDIDATE": (LT, 384, "tv"),
    "CANDIDATE — HISTORICAL RECORDING": (LT, 384, "tv"),
    "COUNCIL REPRESENTATIVE": (LT, 109, "plain"),
    "ASSEMBLY WITNESS": (LT, 185, "tv"),
    "ASSEMBLY REPRESENTATIVE": (LT, 252, "plain"),
    "ANOTHER REPRESENTATIVE": (LT, 288, "plain"),
    # Chapter 10, Missions 120-122 (Dec 25, conv-8)
    "SYSTEM": ("en-gb-alan-low", None, "fracture"),
    "MANDATE ENFORCER": ("en-gb-alan-low", None, "fracture"),
    "PALE ARCHITECT": (LT, 53, "radio"),
    "DOMINION SYSTEM": ("en-gb-alan-low", None, "fracture"),
    "SECOND CIVILIAN": (LT, 92, "plain"),
    "SECURITY DRONE": ("en-gb-alan-low", None, "fracture"),
    "EXILE WARDEN": ("en-gb-alan-low", None, "fracture"),
    "ORIGINAL ASSEMBLY RECORD": (LT, 127, "tv"),
    "ANCHOR WARDEN": ("en-gb-alan-low", None, "fracture"),
    # Chapter 10, Mission 119 (Dec 25, conv-7)
    "FIRST ASSEMBLY MEMBER": (LT, 48, "tv"),
    "SECOND ASSEMBLY MEMBER": (LT, 79, "tv"),
    "THIRD ASSEMBLY MEMBER": (LT, 107, "tv"),
    "SECURITY SYSTEM": ("en-gb-alan-low", None, "fracture"),
    "SIXFOLD SENTINEL": ("en-gb-alan-low", None, "fracture"),
    "NAMELESS REGENT": (LT, 134, "plain"),
    # Chapter 10, Missions 116–118 (Dec 25, conv-7): Sera Nahl, Maelin, Aren Voss, Marshal Kael, the sixth participant
    "AREN": (LT, 58, "plain"),
    "UNKNOWN RESIDENT": (LT, 93, "plain"),
    "NULL WARDEN": ("en-gb-alan-low", None, "fracture"),
    "SERA NAHL": (LT, 124, "plain"),
    "REPRESENTATIVE ONE": (LT, 154, "plain"),
    "REPRESENTATIVE THREE": (LT, 187, "plain"),
    "IDENTITY COLLECTOR": ("en-gb-alan-low", None, "fracture"),
    "MAELIN": (LT, 216, "plain"),
    "ASSEMBLY MEMBER ONE": (LT, 246, "tv"),
    "ASSEMBLY MEMBER TWO": (LT, 273, "tv"),
    "ASSEMBLY MEMBER THREE": (LT, 302, "tv"),
    "SIXTH PARTICIPANT": (LT, 369, "tv"),
    "ARCHIVE EXECUTIONER": ("en-gb-alan-low", None, "fracture"),
    # Chapters 9–10, Missions 104–115 (Dec 25, conv-6)
    "ADJUDICATOR": ("en-gb-alan-low", None, "fracture"),
    "MAGISTRATE": (LT, 66, "plain"),
    "MARSHAL": ("en-gb-alan-low", None, "fracture"),
    "REGENT": (LT, 106, "plain"),
    "REGENT RECORDING": (LT, 143, "tv"),
    "UNKNOWN AUTHORITY": (LT, 184, "plain"),
    "DOMINION SENTINEL": ("en-gb-alan-low", None, "fracture"),
    "DOMINION REPRESENTATIVE": (LT, 219, "plain"),
    "REPRESENTATIVE": (LT, 256, "plain"),
    "SIXTH-POSITION RECORDING": (LT, 287, "tv"),
    "ARBITER": ("en-gb-alan-low", None, "fracture"),
    # Chapter 9, Missions 101–103 (Dec 25, conv-6b)
    "FIRST KEEPER RECORDING": (LT, 61, "tv"),
    "SUCCESSION ARBITER": ("en-gb-alan-low", None, "fracture"),
    # Chapter 8, Missions 98–100 (Dec 6, conv-6)
    "TRIBUNAL": ("en-gb-alan-low", None, "fracture"),
    "WITNESS": (LT, 86, "tv"),
    # Chapter 8, Missions 92–97 (Dec 6, conv-6)
    "FIFTH VOICE": (LT, 81, "tv"),
    "SECOND UNKNOWN VOICE": (LT, 121, "tv"),
    "FIRST UNKNOWN VOICE": (LT, 158, "tv"),
    "THIRD UNKNOWN VOICE": (LT, 200, "tv"),
    # Chapter 8, Missions 89–91 (Dec 6, conv-5)
    "UNKNOWN VOICE ONE": (LT, 72, "tv"),
    "FOURTH VOICE": (LT, 131, "tv"),
    # Chapter 7, Missions 83–88 (Dec 6, conv-5)
    "THIRD FIGURE": (LT, 67, "plain"),
    "PRESERVATION WARDEN": ("en-gb-alan-low", None, "fracture"),
    "MAINTAINER": (LT, 119, "plain"),
    "FIRST VOICE": (LT, 172, "tv"),
    # Chapters 6–7, Missions 65–82 (Dec 6, conv-5): the First Respondent, the Last Keeper, the machines
    "FIRST RESPONDENT": ("en-us-libritts-high", 120, "fracture"),
    "COMMANDER": (LT, 51, "plain"),
    "RECOVERED VOICE": (LT, 99, "tv"),
    "ARCHIVIST": (LT, 146, "plain"),
    "REGIONAL REPRESENTATIVE": (LT, 196, "plain"),
    "SETTLEMENT KEEPER": ("en-gb-alan-low", None, "fracture"),
    "THALASSIAN ENGINEER": ("en-gb-alan-low", None, "fracture"),
    "ENGINEER": ("en-gb-alan-low", None, "fracture"),
    "NEXUS REPRESENTATIVE": (LT, 245, "plain"),
    "VERDANT REPRESENTATIVE": (LT, 292, "plain"),
    "THALASSIAN REPRESENTATIVE": (LT, 382, "plain"),
    "FOUNDATION SENTINEL": ("en-gb-alan-low", None, "fracture"),
    "ARCHIVE ECHO": ("en-gb-alan-low", None, "fracture"),
    "MEMORY CUSTODIAN": ("en-gb-alan-low", None, "fracture"),
    "QUESTION KEEPER": ("en-gb-alan-low", None, "fracture"),
    "RESONANCE ARBITER": ("en-gb-alan-low", None, "fracture"),
    "SEVERANCE EXECUTOR": ("en-gb-alan-low", None, "fracture"),
    "UNKNOWN HISTORICAL VOICE": (LT, 430, "tv"),
    "SECOND HISTORICAL VOICE": (LT, 475, "tv"),
    "INSCRIPTION": (LT, 531, "plain"),
    "REPRESENTATIVE FOUR": (LT, 575, "plain"),
    "REPRESENTATIVE TWO": (LT, 619, "plain"),
    "REPRESENTATIVE FIVE": (LT, 663, "plain"),
    "FIRST RESEARCHER": (LT, 707, "plain"),
    "UNKNOWN REPRESENTATIVE": (LT, 752, "plain"),
    "THE LAST KEEPER": (LT, 151, "deep"),
    "LAST KEEPER": (LT, 151, "deep"),
    "UNKNOWN VOICE TWO": (LT, 796, "tv"),
    "UNKNOWN VOICE THREE": (LT, 838, "tv"),
    "RESTORATION LEAD": (LT, 56, "plain"),
    # Chapter 6, Missions 59–64 (Dec 6, conv-4)
    "ACCORD CUSTODIAN": ("en-gb-alan-low", None, "fracture"),
    "ANALYST": (LT, 55, "plain"),
    "VERDICT ENGINE": ("en-gb-alan-low", None, "fracture"),
    "DOMINION BROADCAST": (LT, 115, "radio"),
    "ASCENDANCY OFFICER": (LT, 177, "plain"),
    "ARBITRATION MARSHAL": ("en-gb-alan-low", None, "fracture"),
    "REVIEW GUARDIAN": ("en-gb-alan-low", None, "fracture"),
    "DOMINION AUTHORITY ENGINE": ("en-gb-alan-low", None, "fracture"),
    "RECORDED REPRESENTATIVE": (LT, 239, "tv"),
    "FIVEFOLD JUDGMENT": ("en-gb-alan-low", None, "fracture"),
    # Chapters 5–6 (Dec 6, conv-4): Ilyan of Thalassia, Darian and Rhea of the Wastelands settlement, the machines
    "REDACTED WARDEN": ("en-gb-alan-low", None, "fracture"),
    "PASSAGE SENTINEL": ("en-gb-alan-low", None, "fracture"),
    "ILYAN": (LT, 40, "plain"),
    "OPTIONAL RECORDING": (LT, 83, "tv"),
    "MEMORY DEVOURER": ("en-gb-alan-low", None, "fracture"),
    "MNEMONIC COLOSSUS": ("en-gb-alan-low", None, "fracture"),
    "ACCORD KEEPER": ("en-gb-alan-low", None, "fracture"),
    "ACCORD BREAKER": ("en-gb-alan-low", None, "fracture"),
    "CONVERGENCE ENGINE": ("en-gb-alan-low", None, "fracture"),
    "UNKNOWN SENDER": (LT, 125, "radio"),
    "SETTLEMENT GUARD": (LT, 167, "plain"),
    "DARIAN": (LT, 208, "plain"),
    "RHEA": (LT, 250, "plain"),
    "EXCLUSION MARSHAL": ("en-gb-alan-low", None, "fracture"),
    "FALSE ARBITER": ("en-gb-alan-low", None, "fracture"),
    "ASCENDANCY OFFICIAL": (LT, 291, "plain"),
    "SUPERVISOR": (LT, 373, "plain"),
    "SIEGE ARCHITECT": ("en-gb-alan-low", None, "fracture"),
    "GLASSBOUND SOVEREIGN": ("en-gb-alan-low", None, "fracture"),
    "MESSAGE": ("en-gb-alan-low", None, "fracture"),
    "FIRST FIGURE": (LT, 417, "tv"),
    "FIRST RESPONSE WARDEN": ("en-gb-alan-low", None, "fracture"),
    "OBSERVATORY": ("en-gb-alan-low", None, "fracture"),
    # Chapter 5 (Dec 6, conv-4): Overseer Vey of Thalassia, Tessa and Jonas of Haven's Reach, Greenhaven's people
    "VEY": (LT, 487, "plain"),
    "TESSA": (LT, 491, "plain"),
    "JONAS": (LT, 488, "plain"),
    "FARMER": (LT, 485, "plain"),
    "ELDER": (LT, 483, "plain"),
    "FIRST SILHOUETTE": (LT, 493, "tv"),
    "SECOND SILHOUETTE": (LT, 490, "tv"),
    "THIRD SILHOUETTE": (LT, 492, "tv"),
    "THIRD VOICE": (LT, 486, "tv"),
    "AUTHORITY ENGINE": ("en-gb-alan-low", None, "fracture"),
    "ROOTBOUND CUSTODIAN": ("en-gb-alan-low", None, "deep"),
    # Chapters 2–4 (Dec 6, conv-3-missions-08-onward.txt): the Listener, the Custodian, the people met, the recordings
    "LISTENER": (LT, 319, "plain"),
    "LISTENER'S RECORDING": (LT, 319, "tv"),
    "LISTENER'S RECONSTRUCTED VOICE": (LT, 319, "tv"),
    "CUSTODIAN": (LT, 320, "deep"),
    "FORGOTTEN CUSTODIAN": (LT, 320, "deep"),
    "RECORDED CUSTODIAN": (LT, 320, "tv"),
    "EDDA": (LT, 318, "plain"),
    "TAMSIN": (LT, 321, "plain"),
    "NERIS": (LT, 322, "plain"),
    "SETTLEMENT LEADER": (LT, 317, "plain"),
    "PATROL LEADER": (LT, 324, "plain"),
    "TRANSIT OPERATOR": (LT, 325, "plain"),
    "MAINTENANCE WORKER": (LT, 316, "plain"),
    "SECOND RESIDENT": (LT, 326, "plain"),
    "SECOND SOLDIER": (LT, 327, "plain"),
    "UNKNOWN MAN": (LT, 314, "radio"),
    "UNKNOWN MEMBER": (LT, 328, "plain"),
    "ASCENDANCY COMMANDER": (LT, 329, "plain"),
    "THALASSIA OFFICER": (LT, 313, "plain"),
    "FROSTVEIL RESEARCHER": (LT, 331, "plain"),
    "RECORDED VOICE": (LT, 332, "tv"),
    "RECORDED VOICE ONE": (LT, 312, "tv"),
    "RECORDED VOICE TWO": (LT, 333, "tv"),
    "RECORDED VOICE THREE": (LT, 334, "tv"),
    "SECOND RECORDED VOICE": (LT, 310, "tv"),
    "SECOND VOICE": (LT, 335, "tv"),
    "WITNESS RECORDING": (LT, 336, "tv"),
    "ANCIENT RECORDING": (LT, 309, "tv"),
    "PROJECTION": (LT, 337, "tv"),
    "RESEARCHER RECORDING": (LT, 338, "tv"),
    "RESEARCHER RECORDING 1": (LT, 308, "tv"),
    "RESEARCHER RECORDING 2": (LT, 339, "tv"),
    "RESEARCHER RECORDING 3": (LT, 340, "tv"),
    "RECORDED OFFICER": (LT, 307, "tv"),
    "DRIVER RECORDING": (LT, 341, "tv"),
    "TRAVELER RECORDING": (LT, 342, "tv"),
    "RECORDING — SETTLEMENT RESIDENT": (LT, 306, "tv"),
    "RECORDED ANNOUNCEMENT": (LT, 344, "tv"),
    "TRANSIT ANNOUNCEMENT": (LT, 347, "tv"),
    "WARDEN": ("en-gb-alan-low", None, "fracture"),
    "SENTINEL": ("en-gb-alan-low", None, "fracture"),
    "HOLLOW ARCHITECT": ("en-gb-alan-low", None, "fracture"),
    "COLOSSUS": ("en-gb-alan-low", None, "fracture"),
    "GUARDIAN": ("en-gb-alan-low", None, "fracture"),
    "ENFORCER": ("en-gb-alan-low", None, "fracture"),
    "VANGUARD": ("en-gb-alan-low", None, "fracture"),
    "CARTOGRAPHER ENGINE": ("en-gb-alan-low", None, "fracture"),
    "ARCHIVE SYSTEM": ("en-gb-alan-low", None, "fracture"),
    "ANCIENT SYSTEM": ("en-gb-alan-low", None, "fracture"),
    "UNKNOWN SYSTEM VOICE": ("en-gb-alan-low", None, "fracture"),
    "UNKNOWN SIGNAL": ("en-gb-alan-low", None, "fracture"),
    "UNKNOWN INTELLIGENCE": ("en-gb-alan-low", None, "fracture"),
    "NEXUS ALERT": ("en-us-amy-low", None, "phone"),
    "BUILDING": ("en-gb-alan-low", None, "pa"),
    "RESIDENT": (LT, 45, "shout"),
    "CIVILIAN": (LT, 0, "plain"),
    # the street's four voices shouting at what happens (scripts/npc/reactions.gd → data/dialogue/reactions.json)
    "CIVILIAN M1": (LT, 600, "street"), "CIVILIAN M2": (LT, 78, "street"),
    "CIVILIAN F1": (LT, 450, "street"), "CIVILIAN F2": (LT, 12, "street"),
    "CHILD": (LT, 60, "child"),
    "SURVIVOR": (LT, 45, "plain"),
    "CAPTAIN ROURKE": (LT, 615, "plain"),
    "VYRAK": (LT, 720, "vyrak"),
    "FIXER SABLE": (LT, 840, "plain"),
    "PILOT NERI": (LT, 180, "comms"),
    "WARDEN ILYA": (LT, 435, "plain"),
    "SCOUT MIRA": (LT, 765, "plain"),
    "MECHANIC ROOK": (LT, 135, "plain"),
    "ARCHIVIST SEN": (LT, 705, "plain"),
    "MARSHAL DRAEV": (LT, 720, "deep"),
    "WANDERER": (LT, 885, "plain"),
    "RANGER KEST": (LT, 375, "plain"),
    "CROWNKEEPER": (LT, 870, "crown"),
    "FRACTURE VOICE": (LT, 300, "fracture"),
    "RACER": (LT, 570, "plain"),
    "TRADER": (LT, 225, "plain"),
    "PEDESTRIAN": (LT, 105, "plain"),
    "SHOPKEEPER": (LT, 120, "plain"),
    "MECHANIC": (LT, 540, "plain"),
    "DIVER": (LT, 690, "comms"),
    "TRAVELER": (LT, 450, "plain"),
    "SOLDIER": (LT, 405, "comms"),
    "ELLIS": (LT, 600, "plain"),
    # Chapter 1 — The Aftershock (data/dialogue/aftershock.json, the owner's Nov 22 screenplays)
    "VOSS": (LT, 660, "plain"),
    "SERAPHINE": (LT, 450, "plain"),
    "RAINER": (LT, 780, "deep"),
    "WARD": (LT, 735, "plain"),
    "KAEL": (LT, 270, "plain"),
    "COLE": (LT, 495, "plain"),
    "BOY": (LT, 60, "child"),
    "DANIEL": (LT, 60, "child"),
    "MAN": (LT, 105, "plain"),
    "OFFICER": (LT, 405, "plain"),
    "MILITARY RADIO": (LT, 330, "radio"),
    "SCIENTIST": (LT, 346, "tv"),
    "DR. CROSS": (LT, 346, "tv"),
    "UNKNOWN VOICE": (LT, 300, "fracture"),
    "UNKNOWN FIGURE": (LT, 870, "crown"),
    "SECOND FIGURE": (LT, 885, "crown"),
    "UNKNOWN RULER": (LT, 840, "vyrak"),
    "THE HARBINGER": (LT, 720, "vyrak"),
    "ENEMY COMMANDER": (LT, 30, "fracture"),
    "FRACTURE INFILTRATOR": (LT, 75, "fracture"),
    "ARCHIVE WARDEN": (LT, 600, "crown"),
    "ARCHIVE RECORDING": (LT, 225, "crown"),
    "GLOBAL BROADCAST": (LT, 764, "tv"),
    # the main story from Mission 8 (tools/campaign/story/ch*.py)
    "CRANE": (LT, 540, "plain"),
    "THE ARCHITECT": (LT, 870, "crown"),
    "COUNCILLOR": (LT, 870, "plain"),
    "OREN VASQ": (LT, 885, "plain"),
    "VAEL TUROG": (LT, 840, "vyrak"),
    "TUROG (MEMORY)": (LT, 840, "plain"),
    "ILYRA SEN": (LT, 240, "plain"),
    "AUREN THALE": (LT, 180, "deep"),
    "AUREN (MEMORY)": (LT, 180, "plain"),
    "THE ECHO": (LT, 585, "crown"),
    "VEILED SOVEREIGN": (LT, 450, "crown"),
    "FIRST WITNESS": ("en-gb-alan-low", None, "crown"),
    "GOLIATH": (LT, 150, "deep"),
    "NYX": (LT, 345, "plain"),
    "CIPHER": (LT, 420, "plain"),
    "VESPER": (LT, 480, "plain"),
    "CHIEF ODA": (LT, 510, "plain"),
    "HIEROPHANT": (LT, 630, "deep"),
    "DR. HALVARD": (LT, 555, "plain"),
    "TALLIS": (LT, 210, "fracture"),
    "RAIDER": (LT, 165, "shout"),
    "ELDER MAREN": (LT, 810, "plain"),
    "COLLECTOR": (LT, 30, "comms"),
    "EXECUTOR": (LT, 360, "comms"),
    "ASTRYAN MAKER": (LT, 520, "tv"),
    "PHANTOM CHILD": (LT, 60, "child"),
    "UNBOUND ELDER": (LT, 700, "plain"),
    "CHOIR VOICE": (LT, 630, "fracture"),
    "ENGINE VOICE": ("en-us-amy-low", None, "pa"),
    "SEVENTH PROTOCOL": ("en-gb-alan-low", None, "fracture"),
    "MEMORY": (LT, 395, "crown"),
    # the side missions (tools/campaign/side_missions.py)
    "SERGEANT IMANI": (LT, 465, "plain"),
    "RESEARCHER LUNE": (LT, 285, "plain"),
    "FREE OPERATOR": (LT, 225, "plain"),
    "RADIO FREE NEXUS": (LT, 615, "radio"),
    "MRS. REYES": (LT, 690, "plain"),
    "ANNA VOLK": (LT, 735, "plain"),
    "LIGHTHOUSE KEEPER": (LT, 780, "plain"),
    "RANGER": (LT, 375, "plain"),
    "MEDIC": (LT, 300, "plain"),
    # the army (tools/campaign/side/army.py)
    "DRILL SERGEANT KOVAC": (LT, 346, "plain"), "COLONEL ASHER": (LT, 585, "plain"),
    "PRIVATE TEO MARSH": (LT, 30, "plain"), "LIEUTENANT REYES": (LT, 60, "plain"), "PRIVATE DANA KIM": (LT, 300, "comms"),
    # the unique encounters (tools/campaign/unique/encounters.py)
    "NARRATOR": (LT, 330, "plain"),
    "DARK KNIGHT": (LT, 765, "crown"), "SERIK VALE": (LT, 765, "plain"), "SERIK VALE (RECORDING)": (LT, 765, "radio"),
    "FORTRESS RECORDING": ("en-us-amy-low", None, "radio"), "UNKNOWN SOLDIER": (LT, 405, "radio"),
    "ANCHOR CONTINUITY RECORD": ("en-gb-alan-low", None, "radio"), "THALASSIAN ARCHIVE": ("en-us-amy-low", None, "tv"),
    "SURVEY LOG": (LT, 75, "radio"), "CHILD (MEMORY)": (LT, 240, "child"),
    "RESEARCHER (MEMORY)": (LT, 315, "crown"), "RESEARCHER (RECORDING)": (LT, 315, "radio"), "RESEARCH DIRECTOR (RECORDING)": (LT, 570, "radio"),
    "DROWNED MONARCH": (LT, 346, "deep"), "KING AVARON (RECORDING)": (LT, 346, "radio"), "QUEEN SELENE (RECORDING)": (LT, 860, "radio"),
    "HOLLOW SAINT": (LT, 525, "crown"), "FALSE SAINT": (LT, 525, "fracture"), "ELIAN (RECORDING)": (LT, 525, "radio"),
    "UNKNOWN WOMAN": (LT, 230, "plain"), "UNKNOWN WOMAN (TRANSMISSION)": (LT, 230, "radio"), "UNKNOWN MAN (TRANSMISSION)": (LT, 135, "radio"),
    "VAELITH": (LT, 270, "vyrak"), "THE RED RONIN": (LT, 380, "plain"), "THE BLACK MARKET PHANTOM": (LT, 15, "comms"),
    "THE CLOCKWORK SAINT": ("en-gb-alan-low", None, "tv"), "THE ETERNAL HUNTRESS": (LT, 255, "crown"),
    "THE EXILED ARCHITECT": (LT, 750, "plain"), "THE IRON BEHEMOTH": ("en-gb-alan-low", None, "robot"),
    "THE GALE REGENT": (LT, 330, "crown"), "THE LAST DISPATCHER": (LT, 330, "robot"), "THE HUSH": (LT, 255, "crown"), "THE LIGHTWEAVER": (LT, 255, "crown"), "THE VAULT WARDEN": (LT, 330, "robot"),
    "THE KING BENEATH THE CITY": (LT, 645, "robot"), "THE VERDANT SOVEREIGN": (LT, 690, "fracture"),
}
FALLBACK = (LT, 885, "plain")

# the named people (people.json): a LibriTTS speaker per person, fixed by their id, from pools that sound their body
# and age (young / grown / older), so Rosa always sounds like Rosa
VOICE_POOLS = {
    # measured, not guessed (Nov 28): each LibriTTS speaker voiced one line and its median pitch taken — the old pools
    # were picked by id and half of them were the other body (Rosa spoke at 118 Hz, Marcus at 220). Young / grown /
    # older by pitch within the body: higher for the young, lower for the older
    "female": {"young": [372, 12, 180, 840, 60, 558, 396, 378], "grown": [492, 348, 258, 450, 564, 234, 546, 228],
               "older": [366, 768, 756, 894, 582, 312, 282]},
    "male": {"young": [72, 528, 402, 264, 318, 78, 690, 816], "grown": [720, 858, 822, 600, 660, 750, 198, 222],
             "older": [498, 90, 132, 342, 288, 432, 738]},
}


_EXTRAS = {}


def stage_extras():
    """speaker -> (body, scale) from scripts/mission/stage.gd EXTRAS: the people of the side missions have no people.json row, so
    their voice pool is picked from the body their stage look wears (Dec 30)"""
    if not _EXTRAS:
        src = open(os.path.join(ROOT, "scripts", "mission", "stage.gd"), encoding="utf-8").read()
        block = src[src.index("const EXTRAS := {"):]
        block = block[:block.index("\n}")]
        for m in re.finditer(r'"([^"]+)": \["[a-z-]+", "(male|female)", "[a-z]+", ([0-9.]+)', block):
            _EXTRAS[m.group(1)] = (m.group(2), float(m.group(3)))
    return _EXTRAS


def side_person(l):
    """the voice-pool facts of a side-mission speaker that has no cast row: body, age band from the title, and the name"""
    sp = l["speaker"]
    table = stage_extras()
    ex = table.get(sp)
    if not ex:
        # a short name in the lines ("ODILE", "CAPTAIN DOYLE") is the same person as the full name the talk chapter has
        last = sp.split()[-1]
        hits = [k for k in table if k.split()[-1] == last and k != sp]
        if len(hits) != 1:
            return l
        ex, sp = table[hits[0]], hits[0]
    age = 12 if ex[1] < 0.8 else (62 if any(sp.startswith(k) for k in ("OLD ", "ELDER ", "MOTHER ", "BROTHER ", "SISTER ", "KEEPER ")) else 35)
    return dict(l, body=ex[0], age=age, person=sp)


def person_voice(l):
    body = "female" if str(l.get("body", "")).startswith("f") else "male"
    age = int(l.get("age", 35))
    band = "young" if age < 28 else ("older" if age >= 50 else "grown")
    pool = VOICE_POOLS[body][band]
    spk = pool[sum(ord(c) for c in str(l.get("person", l["id"]))) % len(pool)]
    return (LT, spk, "plain")


# ffmpeg -af chains per treatment (the input is mono 22.05 kHz)
FX = {
    "plain": "highpass=f=70,acompressor=threshold=-18dB:ratio=2.5:attack=5:release=80",
    # calm, synthetic: a hair of pitch-locked chorus, a short metallic slap, airy top, vibrato kept tiny
    "nova": "highpass=f=120,chorus=0.55:0.85:22|31:0.32|0.24:0.3|0.45:1.6|2.2,aecho=0.8:0.6:14|29:0.16|0.1,"
            "treble=g=3:f=6500,vibrato=f=5.5:d=0.04,acompressor=threshold=-20dB:ratio=3:attack=4:release=60",
    "robot": "afftfilt=real='hypot(re,im)*cos(0)':imag='0':win_size=512:overlap=0.75,chorus=0.6:0.8:18:0.4:0.3:2,"
             "highpass=f=100,acompressor=threshold=-18dB:ratio=3",
    "tv": "highpass=f=160,lowpass=f=7000,equalizer=f=2500:t=q:w=1:g=3,acompressor=threshold=-20dB:ratio=3",
    "radio": "highpass=f=250,lowpass=f=5000,equalizer=f=1800:t=q:w=1:g=4,acompressor=threshold=-22dB:ratio=4",
    "phone": "highpass=f=320,lowpass=f=3400,acrusher=bits=10:mode=log:aa=1:mix=0.35,acompressor=threshold=-20dB:ratio=4",
    "comms": "highpass=f=280,lowpass=f=4200,acrusher=bits=11:mode=log:aa=1:mix=0.25,acompressor=threshold=-20dB:ratio=3",
    "pa": "highpass=f=400,lowpass=f=3500,acrusher=bits=9:mode=log:aa=1:mix=0.3,aecho=0.8:0.7:180|360:0.35|0.2,"
          "acompressor=threshold=-20dB:ratio=4",
    # out on the street, raised: a touch brighter and pushed, no room echo (the street is outdoors)
    "street": "highpass=f=110,equalizer=f=2200:t=q:w=1:g=3,volume=1.3,acompressor=threshold=-16dB:ratio=4:attack=3:release=60",
    "shout": "highpass=f=120,volume=1.4,aecho=0.7:0.5:60:0.2,acompressor=threshold=-14dB:ratio=5",
    "child": "asetrate=22050*1.22,aresample=22050,atempo=0.84,highpass=f=150",
    "vyrak": "asetrate=22050*0.8,aresample=22050,atempo=1.12,lowpass=f=6000,aecho=0.8:0.75:90|170:0.3|0.2,"
             "bass=g=5:f=120,acompressor=threshold=-18dB:ratio=3",
    "deep": "asetrate=22050*0.9,aresample=22050,atempo=1.08,bass=g=3:f=120",
    "crown": "asetrate=22050*0.86,aresample=22050,atempo=1.1,aecho=0.8:0.8:300|600:0.3|0.18",
    "fracture": "asetrate=22050*0.75,aresample=22050,atempo=1.2,aecho=0.6:0.9:40|90|200:0.5|0.4|0.3,"
                "chorus=0.5:0.9:50|70:0.4|0.32:0.25|0.4:2|1.3,highpass=f=90",
}
# the owner's recorded lines get a lighter touch: NOVA still gets her shimmer, the news its set speaker
PROVIDED_FX = {"NOVA": FX["nova"], "NEWS": FX["tv"], "PLAYER": "highpass=f=70"}


def slug(s: str) -> str:
    return re.sub(r"[^a-z0-9]+", "-", s.lower()).strip("-")


def load_lines():
    lines = []
    d = json.load(open(os.path.join(ROOT, "data", "dialogue", "m01_opening.json")))
    for l in d["lines"]:
        lines.append(l)
    c = json.load(open(os.path.join(ROOT, "data", "dialogue", "campaign_draft1.json")))
    for l in c["lines"]:
        lines.append({"id": l["id"], "speaker": l["speaker"], "text": l["text"]})
    # the campaign's playable chapters (tools/campaign/build.py): the lead's draft lines around the owner's
    full = os.path.join(ROOT, "data", "dialogue", "campaign_full.json")
    if os.path.exists(full):
        for l in json.load(open(full))["lines"]:
            lines.append({"id": l["id"], "speaker": l["speaker"], "text": l["text"]})
    # Chapter 1 — The Aftershock (tools/campaign/aftershock.py)
    aft = os.path.join(ROOT, "data", "dialogue", "aftershock.json")
    if os.path.exists(aft):
        for l in json.load(open(aft))["lines"]:
            lines.append({"id": l["id"], "speaker": l["speaker"], "text": l["text"]})
    # the side missions (tools/campaign/side_missions.py)
    side = os.path.join(ROOT, "data", "dialogue", "side_missions.json")
    if os.path.exists(side):
        for l in json.load(open(side))["lines"]:
            lines.append({"id": l["id"], "speaker": l["speaker"], "text": l["text"]})
    # the story missions kept for the space DLC (Canon Bible, Jan 2 2027; aftershock.py apply_canon): still voiced, so
    # their recorded takes are kept, not removed as stale
    dlc = os.path.join(ROOT, "data", "dialogue", "story_dlc.json")
    if os.path.exists(dlc):
        for l in json.load(open(dlc))["lines"]:
            lines.append({"id": l["id"], "speaker": l["speaker"], "text": l["text"]})
    # the unique encounters (tools/campaign/unique_encounters.py)
    uniq = os.path.join(ROOT, "data", "dialogue", "unique_encounters.json")
    if os.path.exists(uniq):
        for l in json.load(open(uniq))["lines"]:
            lines.append(dict(l))
    # the fire team's barks at Fort Kessler (tools/duty_lines.py)
    dl = os.path.join(ROOT, "data", "dialogue", "duty_lines.json")
    if os.path.exists(dl):
        for l in json.load(open(dl))["lines"]:
            lines.append({"id": l["id"], "speaker": l["speaker"], "text": l["text"]})
    # the Fracture Descent's NOVA lines (the road out of Nexus, between Missions 10 and 11)
    fd = os.path.join(ROOT, "data", "dialogue", "descent_lines.json")
    if os.path.exists(fd):
        for l in json.load(open(fd))["lines"]:
            lines.append({"id": l["id"], "speaker": l["speaker"], "text": l["text"]})
    # the people's talk lines (tools/people_lines.py → data/dialogue/people.json): each person their own voice from their
    # body and age (person_voice). Until Nov 28 the person / body / age were dropped here, so all 65 people spoke in the
    # one fallback voice — Rosa sounded like Marcus.
    people = os.path.join(ROOT, "data", "dialogue", "people.json")
    if os.path.exists(people):
        for l in json.load(open(people))["lines"]:
            lines.append({"id": l["id"], "speaker": l["speaker"], "text": l["text"], "person": l.get("person", ""), "body": l.get("body", ""), "age": l.get("age", 35)})
    # the people's lives with each other and their counters (tools/dump_street_life.gd → data/dialogue/street_life.json):
    # the same person, the same voice
    sl = os.path.join(ROOT, "data", "dialogue", "street_life.json")
    if os.path.exists(sl):
        for l in json.load(open(sl))["lines"]:
            lines.append({"id": l["id"], "speaker": l["speaker"], "text": l["text"], "person": l.get("person", ""), "body": l.get("body", ""), "age": l.get("age", 35)})
    # what people shout when something happens on the street (tools/dump_reactions.gd → data/dialogue/reactions.json):
    # the street voices by CAST, the named people in their own voice
    rx = os.path.join(ROOT, "data", "dialogue", "reactions.json")
    if os.path.exists(rx):
        for l in json.load(open(rx))["lines"]:
            lines.append(dict(l))
    return lines


_voices = {}


def piper(model_dir, model, speaker, text, out_wav, pace=1.0):
    from piper import PiperVoice
    from piper.config import SynthesisConfig
    if model not in _voices:
        _voices[model] = PiperVoice.load(os.path.join(model_dir, model, model + ".onnx"))
    v = _voices[model]
    cfg = SynthesisConfig(speaker_id=speaker, length_scale=pace, noise_scale=0.6 if pace == 1.0 else 0.75, noise_w_scale=0.75)
    with wave.open(out_wav, "wb") as w:
        v.synthesize_wav(text, w, syn_config=cfg)


# Kokoro-82M (owner, Dec 6: "i don't like any of the voices"): open weights (Apache-2.0), far more natural than Piper's
# LibriTTS; a CAST entry ("kokoro", "<voice>", fx) uses it. The model files (kokoro-v1.0.onnx, voices-v1.0.bin, from
# github.com/thewh1teagle/kokoro-onnx releases) live in $KOKORO_DIR (default: the voices dir given on the command line).
_kokoro = []
_kc = os.path.join(ROOT, "data", "dialogue", "kokoro_cast.json")
KOKORO_CAST = json.load(open(_kc)) if os.path.exists(_kc) and os.environ.get("VOICE_ENGINE", "kokoro") == "kokoro" else {}


def kokoro(model_dir, voice, text, out_wav, pace=1.0):
    import soundfile as sf
    from kokoro_onnx import Kokoro
    if not _kokoro:
        d = os.environ.get("KOKORO_DIR", model_dir)
        _kokoro.append(Kokoro(os.path.join(d, "kokoro-v1.0.onnx"), os.path.join(d, "voices-v1.0.bin")))
    y, sr = _kokoro[0].create(text, voice=voice, speed=1.0 / pace, lang="en-gb" if voice.startswith("b") else "en-us")
    # at 22.05 kHz like Piper's, so the treatments' asetrate pitch shifts come out the same
    raw = out_wav + ".24k.wav"
    sf.write(raw, y, sr)
    subprocess.run(stdin=subprocess.DEVNULL, args=["ffmpeg", "-v", "error", "-y", "-i", raw, "-ar", "22050", "-ac", "1", out_wav], check=True)
    os.remove(raw)


try:
    import piper as _piper_probe  # noqa: F401
    HAVE_PIPER = True
except ImportError:
    HAVE_PIPER = False
# the takes already in the game (the Piper machine voices are kept from here when Piper is not installed)
REPO_LINES = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "audio", "voices", "lines")


def synth(model_dir, model, speaker, text, out_wav, pace=1.0):
    if model == "kokoro":
        kokoro(model_dir, speaker, text, out_wav, pace)
    else:
        piper(model_dir, model, speaker, text, out_wav, pace)


# NOVA and the news anchor have lines the owner recorded (the opening cinematic) and lines voiced here: the voiced ones
# take the cast speaker closest to the recordings (tools/match_voice.py picked them by pitch and timbre) and are then
# equalised to the recordings' long-term spectrum, so the two kinds sound like one person (owner, Nov 15: "Fix NOVA
# dialogue and voice same for the news reporter")
MATCH = {"NOVA": ["04.ogg", "06.ogg", "08.ogg", "09.ogg"], "NEWS": ["00.ogg", "02.ogg"]}
_ltas = {}


def _spectrum(y):
    import numpy as np, librosa
    m = np.abs(librosa.stft(y, n_fft=1024, hop_length=256))
    e = (m ** 2).sum(axis=0)
    keep = e > e.max() * 0.01
    return np.sqrt((m[:, keep] ** 2).mean(axis=1)) + 1e-9


def eq_match(model_dir, model, spk, sp, wav):
    import numpy as np, librosa, soundfile as sf
    from scipy.ndimage import uniform_filter1d
    if sp not in _ltas:
        ref = np.concatenate([librosa.load(os.path.join(PROVIDED, f), sr=22050)[0] for f in MATCH[sp]])
        probe = os.path.join(tempfile.mkdtemp(), "probe.wav")
        synth(model_dir, model, spk, "My designation is NOVA. Your reality is collapsing. Good morning, Nexus City. "
              "We are receiving reports of an unidentified phenomenon above the central district. Move. Now.", probe)
        src = librosa.load(probe, sr=22050)[0]
        g = _spectrum(ref) / _spectrum(src)
        g = g / np.median(g[20:200])
        g = np.exp(uniform_filter1d(np.log(g), 9))
        _ltas[sp] = np.clip(g, 10 ** (-9 / 20), 10 ** (9 / 20))
    y, sr = librosa.load(wav, sr=22050)
    S = librosa.stft(y, n_fft=1024, hop_length=256)
    out = librosa.istft(S * _ltas[sp][:, None], hop_length=256, length=len(y))
    sf.write(wav, out / max(1e-6, np.abs(out).max()) * 0.9, sr)


# a treatment that came out silent on a take: the same filters, the compressor ahead of the vibrato (on some NOVA lines
# the vibrato hands the compressor a bad first sample and it shuts the take to silence, Dec 6: ten lines)
FX_SAFE = {"nova": FX["nova"].replace(",vibrato=f=5.5:d=0.04,acompressor=threshold=-20dB:ratio=3:attack=4:release=60",
                                      ",acompressor=threshold=-20dB:ratio=3:attack=4:release=60,vibrato=f=5.5:d=0.04")}


def ffmpeg(src, out, af):
    # 0.12 s of air before and after, the treatment, then evened out in two passes: measure the speech's mean level,
    # gain it to -19 dB mean, and a limiter keeps the peaks under -1.5 dB (loudnorm pumps on clips under three seconds)
    tmp = out + ".tmp.wav"
    subprocess.run(stdin=subprocess.DEVNULL, args=["ffmpeg", "-v", "error", "-y", "-i", src, "-ac", "1", "-af", "adelay=120|120,apad=pad_dur=0.12," + af + ",aresample=22050",
                    tmp], check=True)
    r = subprocess.run(stdin=subprocess.DEVNULL, args=["ffmpeg", "-i", tmp, "-af", "silenceremove=stop_periods=-1:stop_threshold=-45dB,volumedetect", "-f", "null", "-"],
                       capture_output=True, text=True)
    m = re.search(r"mean_volume: (-?[0-9.]+) dB", r.stderr)
    gain = -19.0 - float(m.group(1)) if m else 0.0
    subprocess.run(stdin=subprocess.DEVNULL, args=["ffmpeg", "-v", "error", "-y", "-i", tmp, "-af", "volume=%.2fdB,alimiter=limit=0.84:attack=3:release=40" % gain,
                    "-c:a", "libvorbis", "-q:a", "3", out], check=True)
    os.remove(tmp)


def audible(path):
    import soundfile as sf, numpy as np
    try:
        y, _ = sf.read(path)
    except Exception:
        return False
    return len(y) > 0 and float(np.abs(y).max()) >= 0.05


def duration(path):
    r = subprocess.run(stdin=subprocess.DEVNULL, args=["ffprobe", "-v", "quiet", "-show_entries", "format=duration", "-of", "csv=p=0", path],
                       capture_output=True, text=True)
    return round(float(r.stdout.strip() or 0), 2)


def speakable(text):
    # stage directions in parentheses are not read out; Vyrak's capitals read as words
    t = re.sub(r"\([^)]*\)", "", text).strip()
    return t.capitalize() if t.isupper() else t


def relink(lines):
    """Line ids are positions (aftershock.json numbers each mission's lines A<mission>_<nnn> in order), so a line written
    into a mission shifts every id after it, and the .ogg named for an id would then belong to another line. Before
    anything is voiced, every existing take is moved to the id that now carries its speaker and text, and a take whose
    text no id carries any more is removed, so a line is never played with another line's audio (Dec 6). Returns the
    index rebuilt for the takes that remain. No TTS needed: `make_voices.py --relink`."""
    import shutil
    idx_path = os.environ.get("VOICES_INDEX") or os.path.join(ROOT, "data", "dialogue", "voices.json")
    old = json.load(open(idx_path)) if os.path.exists(idx_path) else {"lines": {}, "by_text": {}}
    new_by_id = {l["id"]: l for l in lines if l.get("speaker")}
    stale = {lid: e for lid, e in old["lines"].items()
             if lid not in new_by_id or (new_by_id[lid]["speaker"], new_by_id[lid]["text"]) != (e["speaker"], e["text"])}
    hold = tempfile.mkdtemp()
    parked = {}   # "SPEAKER|text" -> (old entry, {variant: parked path})
    for lid, e in stale.items():
        files = {}
        for var in e.get("variants", [""]):
            src = os.path.join(OUT, lid + var + ".ogg")
            if os.path.exists(src):
                dst = os.path.join(hold, lid + var + ".ogg")
                shutil.move(src, dst)
                files[var] = dst
            imp = src + ".import"
            if os.path.exists(imp):
                os.remove(imp)
        parked.setdefault(e["speaker"] + "|" + e["text"], (e, files))
    moved = dropped = 0
    out = {"lines": {}, "by_text": {}}
    for lid, l in new_by_id.items():
        key = l["speaker"] + "|" + l["text"]
        if lid in old["lines"] and lid not in stale:
            out["lines"][lid] = old["lines"][lid]
        elif key in parked and parked[key][1]:
            e, files = parked.pop(key)
            for var, path in files.items():
                shutil.move(path, os.path.join(OUT, lid + var + ".ogg"))
            out["lines"][lid] = dict(e, variants=sorted(files.keys(), key=lambda v: ["", "_m", "_f", "_r"].index(v)))
            moved += 1
        else:
            continue
        out["by_text"].setdefault(key, lid)
    for _, files in parked.values():
        dropped += len(files)
    shutil.rmtree(hold, ignore_errors=True)
    json.dump(out, open(idx_path, "w"), indent=0, ensure_ascii=False)
    print("relink: %d takes moved to their new ids, %d stale takes removed" % (moved, dropped), flush=True)
    return out


def main():
    if "--relink" in sys.argv:
        relink(load_lines())
        return
    relink(load_lines())
    model_dir = sys.argv[1]
    force = "--force" in sys.argv
    only = sys.argv[sys.argv.index("--only") + 1] if "--only" in sys.argv else ""
    # --speakers NOVA,NEWS: re-voice only those speakers' lines (with --force)
    speakers = sys.argv[sys.argv.index("--speakers") + 1].split(",") if "--speakers" in sys.argv else []
    os.makedirs(OUT, exist_ok=True)
    idx_path = os.path.join(ROOT, "data", "dialogue", "voices.json")
    index = {"lines": {}, "by_text": {}}
    tmp = tempfile.mkdtemp()
    for l in load_lines():
        lid, sp, text = l["id"], l["speaker"], l["text"]
        if not sp:
            continue
        variants = ["_m", "_f", "_r"] if sp == "PLAYER" else [""]
        made = []
        for var in variants:
            out = os.path.join(OUT, lid + var + ".ogg")
            key = sp + var if sp == "PLAYER" else sp
            if (force or not os.path.exists(out)) and (not only or lid.startswith(only)) and (not speakers or sp in speakers):
                prov = l.get("provided")
                if prov and var in ("", "_m"):
                    ffmpeg(os.path.join(PROVIDED, prov), out, PROVIDED_FX.get(sp, "highpass=f=70"))
                elif prov and var == "_r":
                    ffmpeg(os.path.join(PROVIDED, prov), out, FX["robot"])
                else:
                    if key not in CAST and not l.get("body"):
                        l = side_person(l)
                    model, spk, fx = CAST.get(key, person_voice(l) if l.get("body") else FALLBACK)
                    # the Dec 6 re-voice: every LibriTTS voice goes to its Kokoro casting (tools/kokoro_cast.py); the
                    # machine voices (Piper's alan / amy) stay as they are
                    if model == LT and key in KOKORO_CAST:
                        model, spk = "kokoro", KOKORO_CAST[key]
                    if model != "kokoro" and not HAVE_PIPER:
                        # the machine voices stay Piper's: keep the take the game already has; with no Piper here and
                        # no take yet (a line added since), the nearest Kokoro voice says it through the same treatment
                        kept = os.path.join(REPO_LINES, lid + var + ".ogg")
                        if os.path.exists(kept) and os.path.abspath(kept) != os.path.abspath(out):
                            shutil.copyfile(kept, out)
                            made.append(var)
                            continue
                        model, spk = "kokoro", ("bf_emma" if "amy" in model else "bm_lewis" if "alan" in model else "am_michael")
                    # the same cast voice saying the same words (PLAYER_m and the robot PLAYER_r share one) is spoken once
                    wav = os.path.join(tmp, "%s-%s-%d.wav" % (model, spk, abs(hash(text))))
                    # a shout comes out quicker than a conversation (the street's reactions, RX_)
                    pace = 0.86 if lid.startswith("RX_") else 1.0
                    if not os.path.exists(wav):
                        synth(model_dir, model, spk, speakable(text), wav, pace)
                        if sp in MATCH:
                            eq_match(model_dir, model, spk, sp, wav)
                    ffmpeg(wav, out, FX[fx])
                    # a take came out silent now and then on long runs (eleven NOVA lines, Nov 22): check every take
                    # and voice it again from scratch until it is audible
                    for attempt in range(3):
                        if audible(out):
                            break
                        print("silent take, again:", lid + var, flush=True)
                        os.remove(wav)
                        synth(model_dir, model, spk, speakable(text), wav, pace)
                        if sp in MATCH:
                            eq_match(model_dir, model, spk, sp, wav)
                        ffmpeg(wav, out, FX_SAFE.get(fx, FX[fx]))
                    if not audible(out):
                        print("STILL SILENT", lid + var, flush=True)
                print("voiced", lid + var, flush=True)
            if os.path.exists(out):
                made.append(var)
        if made:
            first = os.path.join(OUT, lid + made[0] + ".ogg")
            index["lines"][lid] = {"speaker": sp, "text": text, "dur": duration(first), "variants": made}
            index["by_text"].setdefault(sp + "|" + text, lid)
    json.dump(index, open(idx_path, "w"), indent=0, ensure_ascii=False)
    print("lines", len(index["lines"]))


if __name__ == "__main__":
    main()
