# The Fracture Descent — the owner's campaign scripts

**Jan 2 2027: the story's source of truth is now the Canon Bible, [docs/story/CANON_BIBLE.md](../CANON_BIBLE.md)** (the owner's picks: this campaign is the backbone, 70 main missions in 10 chapters, the Fracture is the real world broken by an AI experiment). These scripts stay as written; `godot-world-fracture/tools/campaign/canon.py` places each one — the main story, the SIDE MISSIONS board, or the space DLC — and the bible says which edits each still needs.

The owner's storyline (Dec 6, 2026: "We are giving the story what it really needs follow this storyline instead"),
written with ChatGPT and pasted into the Claude session. These files are the scripts **verbatim**; the game's story data
(`godot-world-fracture/tools/campaign/aftershock.py`, `tools/campaign/story/ch*.py` → `data/dialogue/aftershock.json`)
is built from them. When a script and the game disagree, the script wins.

Owner decisions (Dec 6):
- The new cast replaces the old in Chapter 1 (Missions 02–10): Lt. Mara Voss, Sgt. Elias Rook, Captain Cole,
  Commander Sera Kade, NOVA, the First Keeper, the Harbinger. The old Chapter 1 people (Commander Elias Voss,
  Dr. Seraphine Vale, Director Ward, Kael Draven, Prefect Crane, General Rainer) leave the story.
- Lt. Mara Voss is NOT the Mission 01 neighbor; the neighbor is renamed.
- Missions 11–70 stay playable as they are until their new scripts arrive, then are rewritten batch by batch.
- Every unique encounter is one-time for the whole game (solo or one party); the main story never depends on one.

| File | Covers | In the game |
| --- | --- | --- |
| 00-campaign-rules-and-mission-01-draft.txt | campaign rules, unique-encounter rules, Mission 01 draft | rules |
| 00-chapter-1-continuity-bible.txt | Chapter 1 outline, Missions 01–10 | outline (the full scripts win) |
| mission-06-the-first-siege.txt | Mission 06 full script | built |
| missions-08-10-chapter-1-finale.txt | Missions 08, 09, 10 full scripts | built |
| mission-07-beneath-the-ashes.txt | Mission 07 full script, plus the rule that every action scene gets its own cinematic music | built |
| mission-13-the-silent-witness.txt | Mission 13 full script | built (from conv-3) |
| mission-16-the-second-boundary.txt | Mission 16 full script (Chapter 2 finale) | built (from conv-3) |
| mission-19-the-truth-beneath-the-first-seal.txt | Mission 19 full script | built (from conv-3) |
| missions-26-31-chapter-4.txt | Chapter 4: Missions 26–31 full scripts | built (from conv-3) |
| chat-2-expand-storyline-integration.txt | Missions 02, 03, 04 full scripts (shared chat, read Dec 6); it ends with only the outline of 05 | 02–04 built |
| chat-2b-mission-06.txt | Mission 06 as shared (same script as mission-06-the-first-siege.txt) | built |
| chat-3-expand-storyline-integration.txt | Missions 23, 24, 25 and 26–31 full scripts (shared chat) | built (from conv-3) |
| conv-1-mission-01.txt | the owner's conversation: Mission 01 (Apartment 12-04) screenplay (read Dec 6 from the owner's browser) | Mission 01 in game |
| conv-2-missions-01-05.txt | the owner's conversation: Missions 01–07, incl. the full Mission 05 script | 05 built |
| conv-3-missions-08-onward.txt | the owner's conversation: Missions 08–37 full scripts (Chapter 2 The War Beyond the Seal 11–16, Chapter 3 Echoes of the Fallen 17–25, Chapter 4 The Origin of the Signal 26–37) | 11–37 built (ch2.py, ch3.py, ch4.py) |
| conv-4-missions-35-onward.txt | the owner's conversation (4): Missions 35–37 again (same as conv-3), 38–40 (end of Chapter 4) and Chapter 5 The World That Answers 41–46 | 38–40 in ch4.py, 41–52 in ch5.py, 53–64 in ch6.py; its own 65–67 (Nyx, Cipher, Goliath) not used — conv-5 is |
| conv-5-missions-65-onward.txt | the owner's conversation (5): Missions 65–70 (end of Chapter 6) and Chapter 7 The Unwritten Beginning 71–82, the current cast | 65–70 in ch6.py, 71–88 in ch7.py, Chapter 8 The Voices Beyond 89–91 in ch8.py |
| conv-6-missions-92-onward.txt | the owner's conversation (6): Chapter 8 Missions 92–97 (the owner plans the main story to end with room for a space DLC) | 92–100 in ch8.py |
| conv-6b-missions-101-103.txt | Chapter 9 The First Keeper, Missions 101–103 as conversation (6) settled them (Dec 25: 102 is 'The Keeper's Observatory'; the cut-off 'Refuge' draft left out) | 101–103 in ch9.py |
| conv-6-missions-92-onward.txt (Dec 25 read) | also Missions 104–115: the rest of Chapter 9 (to 112, The First Keeper) and Chapter 10 The Dominion of the Unnamed 113–115 | 104–112 in ch9.py, 113–115 in ch10.py |
| conv-7-chapter-10.txt | conversation (7): a summary of 101–112, a second draft of 113–114 (not used: conv-6's 113–115 are), then Chapter 10 Missions 116–119 | 116–119 in ch10.py |
| conv-8-chapter-10.txt | conversation (8): Missions 120–130 (120 repeats conv-7's last answer; Chapter 11 starts at 125) | 120–124 in ch10.py, 125–130 in ch11.py |
| conv-9-chapter-11.txt | conversation (9): Missions 130–138 (130 repeats conv-8's last answer; from 133 the lines are unquoted, which script_parse.py now reads) | 131–136 in ch11.py |
| conv-9b-mission-137-full.txt | conversation (9)'s dialogue-complete Mission 137 (the owner asked for full dialogue; the first draft is not used) | 137 in ch11.py |
| conv-10-chapter-11.txt | conversation (10): Missions 138–146 (138 repeats conv-9's last answer) | 138–145 in ch11.py |
| conv-11-chapter-11.txt | conversation (11): Missions 146–156; the owner's numbering skips 151 | 146–150, 152–156 in ch11.py |
| conv-12-chapter-11.txt | conversation (12): Missions 157–165 (156 repeated) | 157–167 in ch11.py, 168 on in ch15.py |
| conv-13.txt | conversation (13): Missions 165–175 | 165–167 in ch11.py; 168–172, 174–175 in ch15.py |
| conv-14.txt | conversation (14): Mission 175 again, the owner's rewrite of 173 ("go back and write 173"), 176–184 | 173, 176–184 in ch15.py |
| conv-15.txt | conversation (15), continued from (14) when it filled up: Mission 184 again, 185–194 | 185–194 in ch15.py |
| conv-16.txt | conversation (16), continued from (15) when it filled up: Mission 194 again, 195 on | 195–198 in ch15.py |

Built through Mission 198 (there is no Mission 151 in the owner's scripts) (Dec 6 – Jan 1, from the owner's ChatGPT conversations). The scripts number 159–167 "Chapter 11", 168–172 "Chapter 15", 173–187 "Chapter 13" and 188 on "Chapter 13 — The Terms of Continuance": 168 on are kept as one chapter, "The Unfinished World" (ch15.py). Chapter 2 is 11–16, Chapter 3 is 17–25, Chapter 4 is 26–40, Chapter 5 is 41–52, Chapter 6 is 53–70, Chapter 7 is 71–88, Chapter 8 is 89 on.
Note: in the new story Dr. Ilyra Sen is a researcher (Missions 16, 19); the old Missions 11–12 made Ilyra Sen a singing keeper.
The older story is now fully replaced (Dec 6: the owner's 65+ come from conversation (5)). Owner Dec 6: Overseer Vey (43–45) and Ilyan (49–53) are two different people of Thalassia until scripts for them come. Chapter files read the conversations' lines by place:
`python3 godot-world-fracture/tools/campaign/script_parse.py conv-3-missions-08-onward.txt <mission>` prints the numbering.
Note: the old Chapter 1 people (Commander Elias Voss, Dr. Seraphine Vale, Director Ward, Kael Draven, General Rainer) are gone
from Missions 02–05 and from the old Missions 11–37 (now replaced); some still speak in the old Missions 38 onward. Their
avenue walk-ons now wait for Chapter 1's end, since the new Mission 05 has no faction choice (faction side missions open
after Mission 08 for everyone).

Dec 25: Captain Cole dies in Mission 06 and stays dead (the owner's bible), but the later scripts give him live lines in 95, 97, 98 and 101–103; those go to Commander Kade (common.cole_lives_on_as). His recordings (Mission 21) stay his.

The Regent of Chapter 9 (Missions 109–111) and the Nameless Regent of Chapter 10 are one character, with one voice (Dec 25).
In Mission 123 the candidate, the unknown person and the Last Unnamed are one person and share one voice.
Mission 131's Mara is Mara Venn, the Quiet Station's medical officer, not Lieutenant Mara Voss; she has her own speaker and voice, as does Dr. Elian Voss.
From Mission 141 one person named several ways ("SIXTH CUSTODIAN — THERON", "RECORDING — THERON") is one speaker with one voice (ch11.py _SAME).
