# World Fracture — mission music cue sheets

Every mission has its own score; every action scene its own cue (owner, Dec 6). Placeholder music for every cue
is in the game now (`tools/make_score.py`). To replace a cue with your own track, make it with your AI music tool
from the prompt below and drop it into the repo at the path shown: the game plays your file instead of the
placeholder, nothing else to change. Boss cues can have phase versions (`_p2`, `_p3`) that the game blends to as
the boss's health falls. Make loops 60–120 s long, OGG Vorbis, no fade-out at the end.

Recurring themes live in `audio/score/themes/` and play in every mission that uses them.

## Mission 06 — The First Siege

### siege_alarm — The alarm in Haven-01's command center
- **File:** `godot-world-fracture/audio/score/m06/siege_alarm.ogg`
- **Direction (your script):** Large-scale orchestral percussion, distant military communications, heavy impacts and layered battlefield ambience; the music should make the player feel surrounded.
- **Prompt:** Cinematic military tension, red-alert command center, low orchestral pulse, distant war drums building, radio chatter texture, dark hybrid, 70 bpm, ominous, loopable

### siege_wall — Defending the outer wall, three lanes
- **File:** `godot-world-fracture/audio/score/m06/siege_wall.ogg`
- **Direction (your script):** Large-scale orchestral percussion and layered battlefield ambience; the player is surrounded.
- **Prompt:** Epic hybrid orchestral battle music, defending a fortress wall, driving taiko and snare, urgent string ostinato, brass hits, 130 bpm, relentless, loopable

### siege_beast — The Siege Beast, three phases
- **File:** `godot-world-fracture/audio/score/m06/siege_beast.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** Powerful low-frequency impacts, heavy creature movement and distorted energy sounds; each attack a distinct audio warning.
- **Prompt:** Massive monster boss battle, colossal siege creature, sub-bass impacts, giant taiko, distorted brass, aggressive strings, 140 bpm, phase-escalating, loopable

### harbinger_theme — The Harbinger's arrival (recurring)
- **File:** `godot-world-fracture/audio/score/themes/harbinger_theme.ogg`
- **Direction (your script):** The soundtrack drops away; silence, distorted communications, subtle changes; its voice intelligent, controlled, unsettling.
- **Prompt:** Dark villain theme, intelligent and controlled, low brass motif, restrained choir, distorted electronic textures, slow, menacing, minimal, recurring leitmotif

### siege_assault — Harbinger's coordinated assault and the inner gate
- **File:** `godot-world-fracture/audio/score/m06/siege_assault.ogg`
- **Direction (your script):** Coordinated enemy formations; the score gets more organized and relentless after the Harbinger appears.
- **Prompt:** Relentless hybrid orchestral combat, synchronized enemy assault, marching percussion, dark ostinato strings, low brass, 135 bpm, loopable

### cole_theme — Cole's choice (recurring Cole theme)
- **File:** `godot-world-fracture/audio/score/themes/cole_theme.ogg`
- **Direction (your script):** Restrained music, no dramatic vocal choir, no exaggerated heroic speech; silence and environment carry the scene.
- **Prompt:** Restrained emotional cinematic piece, solo cello and soft strings, sacrifice, quiet resolve, no choir, no percussion, slow, recurring character theme

### cole_last_stand — Captain Cole's last stand
- **File:** `godot-world-fracture/audio/score/m06/cole_last_stand.ogg`
- **Direction (your script):** Restrained; allow silence and environmental audio to carry the scene.
- **Prompt:** Tragic last-stand cinematic underscore, soft heartbeat pulse, sustained low strings, solo cello melody, restrained, devastating, no choir

### genesis_mystery — The hidden facility, the Subject Six revelation
- **File:** `godot-world-fracture/audio/score/m06/genesis_mystery.ogg`
- **Direction (your script):** Subtle atmospheric score with unfamiliar electronic textures; discovery and unease rather than explanation.
- **Prompt:** Mysterious sci-fi discovery score, abandoned research facility, unfamiliar electronic textures, sparse bells, low pad, unease, slow, loopable

## Mission 07 — Beneath the Ashes

### memorial — Haven-01 memorial (recognizable on return)
- **File:** `godot-world-fracture/audio/score/m07/memorial.ogg`
- **Direction (your script):** Solo piano introduces the melody; low strings; a distant cello carries Cole's motif. No heavy percussion, no heroic choir.
- **Prompt:** Quiet memorial theme, solo piano melody, low strings, distant cello, grief and resolve, slow, intimate, no percussion

### eastern_district — Into the eastern district, restoring power
- **File:** `godot-world-fracture/audio/score/m07/eastern_district.ogg`
- **Direction (your script):** A darker investigative theme after the memorial.
- **Prompt:** Dark investigative cinematic music, ruined city after a siege, low pulse, sparse percussion, uneasy strings, 80 bpm, loopable

### ambush — The underground ambush
- **File:** `godot-world-fracture/audio/score/m07/ambush.ogg`
- **Direction (your script):** Low repeating pulse; irregular metallic percussion as enemies appear; electronic distortion following the Stalkers; accelerates when the Brute enters; stops abruptly at the end.
- **Prompt:** Underground ambush action music, metallic irregular percussion, low string tension, electronic distortion, accelerating, 125 bpm, loopable

### lockdown — Security lockdown firefight
- **File:** `godot-world-fracture/audio/score/m07/lockdown.ogg`
- **Direction (your script):** Deep orchestral percussion, rapid strings, electronic rhythmic pulses following the security system, brass accents.
- **Prompt:** Fast hybrid orchestral action, security lockdown, rapid strings, electronic rhythmic pulses, brass accents, 140 bpm, loopable

### research_guardian — The Research Guardian, three phases
- **File:** `godot-world-fracture/audio/score/m07/research_guardian.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** Intro: heavy low brass, slow percussion, wordless dark choir, rising electronic tone. P1 rhythmic strings; P2 faster percussion, aggressive brass; P3 darker main theme, full crescendo.
- **Prompt:** Boss battle against a research facility guardian machine, heavy low brass, dark wordless choir, rising electronic tone, escalating orchestral percussion, 135 bpm, phase-escalating, loopable

### facility_escape — Escaping the collapsing facility
- **File:** `godot-world-fracture/audio/score/m07/facility_escape.ogg`
- **Direction (your script):** Urgent strings, deep rhythmic percussion, heavy impacts with structural failures, rising to a full crescendo at the elevator.
- **Prompt:** Escape sequence cinematic action, collapsing facility, urgent string ostinato, heavy orchestral impacts, rising crescendo, 150 bpm, loopable

### ashes_remember — The Ashes Remember (closing)
- **File:** `godot-world-fracture/audio/score/m07/ashes_remember.ogg`
- **Direction (your script):** A dark orchestral mystery theme.
- **Prompt:** Dark orchestral mystery theme, night city, unanswered questions, low strings, distant choir, slow, ominous

### genesis_mystery — The research complex, the missing researchers, the Genesis archive
- **File:** `godot-world-fracture/audio/score/m07/genesis_mystery.ogg`
- **Direction (your script):** A mysterious atmospheric hybrid score for the Genesis revelation; music briefly drops during major reveals.
- **Prompt:** Mysterious atmospheric hybrid score, secret research complex, Genesis revelation, unfamiliar electronic textures, low choir, sparse bells, slow, uneasy, loopable

## Mission 08 — The Broken Alliance

### command_tension — The unwanted transmission; travel east
- **File:** `godot-world-fracture/audio/score/m08/command_tension.ogg`
- **Direction (your script):** A restrained low-string motif interrupted by radio interference; resolves into a determined travel theme.
- **Prompt:** Restrained low string motif with radio interference textures, tense command room, resolving into a determined travel theme, 85 bpm

### kade_theme — Commander Kade
- **File:** `godot-world-fracture/audio/score/m08/kade_theme.ogg`
- **Direction (your script):** Composed, suspicious, exhausted: a guarded new ally.
- **Prompt:** Guarded tense character theme, military commander, suspicion, low strings and soft snare, 75 bpm

### tunnel_search — The missing patrol in the flooded tunnels
- **File:** `godot-world-fracture/audio/score/m08/tunnel_search.ogg`
- **Direction (your script):** Searching a flooded tunnel with flickering lights.
- **Prompt:** Creeping underground search music, flooded tunnels, dripping textures, low drone, sparse metallic hits, slow, tense

### tunnel_pursuit — Tunnel pursuit
- **File:** `godot-world-fracture/audio/score/m08/tunnel_pursuit.ogg`
- **Direction (your script):** Fast hybrid cue, pulsing low strings and sharp percussion; electronic rhythms follow the drones; a short escape climax at the lift.
- **Prompt:** Fast hybrid action chase in tunnels, pulsing low strings, sharp percussion, electronic rhythms, escape climax, 145 bpm, loopable

### relay_discovery — The relay complex and its console
- **File:** `godot-world-fracture/audio/score/m08/relay_discovery.ogg`
- **Direction (your script):** A restrained discovery theme when the central display activates.
- **Prompt:** Restrained discovery theme, ancient relay machine, glowing channels, low choir pad, bells, slow, wonder and dread

### relay_guardian — The Relay Guardian, three phases
- **File:** `godot-world-fracture/audio/score/m08/relay_guardian.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** A powerful brass statement, deep percussion and a mysterious electronic motif; it pauses as the Guardian activates, then a heavy combat rhythm.
- **Prompt:** Boss battle against an ancient relay guardian construct, powerful brass statement, deep percussion, mysterious electronic motif, heavy combat rhythm, 138 bpm, phase-escalating, loopable

### aetherion_reveal — The planetary map: Aetherion
- **File:** `godot-world-fracture/audio/score/m08/aetherion_reveal.ogg`
- **Direction (your script):** A connection established; the five-note motif hinted.
- **Prompt:** Mysterious reveal theme, planetary hologram, distant five-note bell motif, low choir, awe, slow

## Mission 09 — The Five

### aetherion_arrival — The journey to Aetherion
- **File:** `godot-world-fracture/audio/score/m09/aetherion_arrival.ogg`
- **Direction (your script):** Sweeping strings for scale, horns and low brass for grandeur, a distant choir for mystery, subtle electronics; ancient, vast, important.
- **Prompt:** Grand cinematic arrival theme, ancient mountain civilization, sweeping strings, french horns, distant choir, subtle electronics, majestic, 90 bpm

### threshold_defenders — The Threshold Defenders
- **File:** `godot-world-fracture/audio/score/m09/threshold_defenders.ogg`
- **Direction (your script):** Rhythmic strings, low brass, controlled percussion; the Aetherion melody in an aggressive arrangement.
- **Prompt:** Focused action cue, ancient automated defenders, rhythmic strings, low brass, controlled percussion, heroic ancient melody, 125 bpm, loopable

### first_keeper — The First Keeper
- **File:** `godot-world-fracture/audio/score/m09/first_keeper.ogg`
- **Direction (your script):** Age, authority and an unfamiliar relationship with the ancient structure.
- **Prompt:** Ancient enigmatic presence theme, deep choir, slow bells, sustained strings, authority and mystery, slow

### five_motif — The Five (recurring five-note motif)
- **File:** `godot-world-fracture/audio/score/themes/five_motif.ogg`
- **Direction (your script):** A distinctive five-note motif associated with the ancient system and the Five; returns in later chapters.
- **Prompt:** Five-note ancient leitmotif, bells and low choir, mysterious and sacred, slow, recurring theme

### aetherion_trials — The resonance bridge and the Hall of Echoes
- **File:** `godot-world-fracture/audio/score/m09/aetherion_trials.ogg`
- **Direction (your script):** Puzzles in an ancient place.
- **Prompt:** Ancient puzzle chamber music, floating platforms, resonant tones, soft pulse, curiosity, slow

### broken_passage — The Broken Passage fight
- **File:** `godot-world-fracture/audio/score/m09/broken_passage.ogg`
- **Direction (your script):** A cinematic combat piece on the Aetherion theme with stronger percussion and brass; a choir layer as the passage opens.
- **Prompt:** Cinematic combat on an ancient heroic theme, strong percussion and brass, choir layer rising, 130 bpm, loopable

### outer_seal_guardian — The Outer Seal Guardian, three phases
- **File:** `godot-world-fracture/audio/score/m09/outer_seal_guardian.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** A slow orchestral build with deep brass, choir and heavy percussion; the five-note motif appears for the first time; then a powerful battle theme. At the end the motif remains alone.
- **Prompt:** Colossal ancient guardian boss battle, deep brass, choir, heavy percussion, five-note motif, slow build into powerful battle theme, 132 bpm, phase-escalating, loopable

### first_seal — The warning at the First Seal
- **File:** `godot-world-fracture/audio/score/m09/first_seal.ogg`
- **Direction (your script):** The five-note motif alone, fading.
- **Prompt:** Sparse five-note motif on bells over a low drone, the edge of an ancient boundary, ominous calm, slow

## Mission 10 — The First War

### first_war — Before the offensive (the campaign war theme)
- **File:** `godot-world-fracture/audio/score/m10/first_war.ogg`
- **Direction (your script):** One of Chapter 1's largest statements: full brass, powerful percussion, rapid strings, electronic pulses, the five-note motif and a phrase for the player's resistance.
- **Prompt:** Epic campaign war theme, armies preparing, full orchestral brass, powerful percussion, rapid strings, electronic pulses, five-note motif, heroic resistance melody, 100 bpm

### front_line — Breaking the front line
- **File:** `godot-world-fracture/audio/score/m10/front_line.ogg`
- **Direction (your script):** Fast, aggressive orchestral action; changes when each position falls; a victory accent at the command relay.
- **Prompt:** Fast aggressive orchestral battle music, assaulting enemy lines, driving percussion, brass and strings, 145 bpm, loopable

### anchors — Destroying the Fracture anchors
- **File:** `godot-world-fracture/audio/score/m10/anchors.ogg`
- **Direction (your script):** Heavy percussion for the first, faster strings for the second, a rising theme culminating at the central anchor.
- **Prompt:** Rising orchestral action, destroying giant energy anchors, heavy percussion, fast strings, culminating hits, 140 bpm, loopable

### causeway — The Broken Causeway
- **File:** `godot-world-fracture/audio/score/m10/causeway.ogg`
- **Direction (your script):** Fast cinematic battle music.
- **Prompt:** Fast cinematic battle music, collapsing causeway, relentless percussion, string ostinato, brass, 150 bpm, loopable

### harbinger_battle — Harbinger, three phases
- **File:** `godot-world-fracture/audio/score/m10/harbinger_battle.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The war theme disappears: a dark, controlled theme with low brass, restrained choir and distorted electronics; P2 escalating percussion; P3 full climax; the score cuts out at the decisive strike.
- **Prompt:** Villain boss battle, dark controlled theme, low brass leitmotif, restrained choir, distorted electronics, escalating to full cinematic climax, 128 bpm, phase-escalating, loopable

### seal_restoration — Securing the First Seal and its aftermath
- **File:** `godot-world-fracture/audio/score/m10/seal_restoration.ogg`
- **Direction (your script):** A powerful resolution: the five-note motif with a broader theme, rising strings, brass, restrained choir; victory, but not complete safety.
- **Prompt:** Powerful orchestral resolution, ancient seal restored, five-note motif with broad theme, rising strings, restrained choir, hopeful but uneasy, 80 bpm

### chapter_finale — The War Has Begun (Chapter 1 finale)
- **File:** `godot-world-fracture/audio/score/m10/chapter_finale.ogg`
- **Direction (your script):** A grand cinematic mystery theme as distant structures answer.
- **Prompt:** Grand cinematic mystery finale, distant ancient structures awakening, low brass, choir, rising unresolved ending, slow

