# World Fracture — mission music cue sheets

Every mission has its own score; every action scene its own cue (owner, Dec 6). Placeholder music for every cue
is in the game now (`tools/make_score.py`). To replace a cue with your own track, make it with your AI music tool
from the prompt below and drop it into the repo at the path shown: the game plays your file instead of the
placeholder, nothing else to change. Boss cues can have phase versions (`_p2`, `_p3`) that the game blends to as
the boss's health falls. Make loops 60–120 s long, OGG Vorbis, no fade-out at the end.

Recurring themes live in `audio/score/themes/` and play in every mission that uses them.

## Mission 02 — No Way Back

### stalled_transport — The stalled transport and the rear carriage
- **File:** `godot-world-fracture/audio/score/m02/stalled_transport.ogg`
- **Direction (your script):** Low mechanical ambience, restrained tension (the owner's script).
- **Prompt:** Restrained cinematic tension, underground train tunnel, low mechanical rumble, sparse pulsing synth bass, distant metallic hits, 80 bpm, uneasy, loopable

### maintenance_tunnel — The abandoned maintenance tunnel and the crystals
- **File:** `godot-world-fracture/audio/score/m02/maintenance_tunnel.ogg`
- **Direction (your script):** Distant metallic impacts, electrical interference.
- **Prompt:** Dark ambient mystery, narrow maintenance tunnel, distant metallic impacts, crackling electrical interference, glassy crystal tones, slow, eerie, loopable

### junction_defense — Junction defense at the barricade
- **File:** `godot-world-fracture/audio/score/m02/junction_defense.ogg`
- **Direction (your script):** Percussion, weapons, shouted commands.
- **Prompt:** Gritty hybrid action music, outnumbered civilians and security holding a subway barricade, driving percussion, tense low strings, 128 bpm, desperate, loopable

### evacuation_broadcast — The Haven control broadcast
- **File:** `godot-world-fracture/audio/score/m02/evacuation_broadcast.ogg`
- **Direction (your script):** A breath after the fight; hope through static.
- **Prompt:** Quiet hopeful cinematic underscore, radio static texture, soft piano and warm strings, fragile hope, slow, loopable

### surface_route — The surface route and the checkpoint
- **File:** `godot-world-fracture/audio/score/m02/surface_route.ogg`
- **Direction (your script):** Wide cinematic orchestral atmosphere.
- **Prompt:** Wide cinematic orchestral atmosphere, ruined city skyline, a vast rift in the sky, slow brass swells, low choir, awe and dread, 70 bpm, loopable

### western_breach — The western district breach, defending the convoy
- **File:** `godot-world-fracture/audio/score/m02/western_breach.ogg`
- **Direction (your script):** Large-scale combat score, layered enemy sounds.
- **Prompt:** Large-scale hybrid orchestral combat score, convoy under attack, pounding taiko, urgent string ostinato, brass hits, 136 bpm, relentless, loopable

### heavy_attacker — The heavy attacker
- **File:** `godot-world-fracture/audio/score/m02/heavy_attacker.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** Large-scale combat score; climbs as the armored attacker breaks.
- **Prompt:** Heavy boss battle music, armored creature charging, massive drums, distorted low brass, rising choir in later phases, 140 bpm, aggressive, loopable

### haven_arrival — Arrival at Haven-01, meeting Captain Cole
- **File:** `godot-world-fracture/audio/score/m02/haven_arrival.ogg`
- **Direction (your script):** Emotional orchestral theme with human environmental audio.
- **Prompt:** Emotional orchestral theme, crowded refugee shelter, warm strings and solo horn, exhausted relief, slow, human, loopable

### haven_briefing — The Haven briefing
- **File:** `godot-world-fracture/audio/score/m02/haven_briefing.ogg`
- **Direction (your script):** Quiet command-room tension under the briefing.
- **Prompt:** Low cinematic briefing underscore, war room, soft pulsing synth, muted strings, measured tension, 72 bpm, loopable

### first_night — The first night
- **File:** `godot-world-fracture/audio/score/m02/first_night.ogg`
- **Direction (your script):** Introduces a recurring musical motif for the campaign mystery.
- **Prompt:** Mysterious cinematic night theme, recurring mystery motif on celesta and low strings, distant rift hum, quiet, haunting, slow, loopable

## Mission 03 — The Missing Signal

### missing_signal_briefing — Haven-01 command center, the repeating signal
- **File:** `godot-world-fracture/audio/score/m03/missing_signal_briefing.ogg`
- **Direction (your script):** A signal that sends, stops, repeats: the music pulses with it.
- **Prompt:** Cinematic investigation tension, repeating radio pulse motif, low synth drones, ticking percussion, 76 bpm, curious and uneasy, loopable

### haven_prep — Haven-01 before departure
- **File:** `godot-world-fracture/audio/score/m03/haven_prep.ogg`
- **Direction (your script):** The shelter as a place worth coming back to.
- **Prompt:** Gentle cinematic underscore, shelter camp life, soft guitar and strings, quiet warmth with an undercurrent of worry, slow, loopable

### industrial_approach — The drive into the eastern industrial district
- **File:** `godot-world-fracture/audio/score/m03/industrial_approach.ogg`
- **Direction (your script):** Deserted roads, fragmented radio, a rotating antenna that should not move.
- **Prompt:** Desolate industrial approach, abandoned factories, sparse metallic percussion, radio static, low drone, 84 bpm, ominous, loopable

### facility_investigation — Inside the monitoring facility and the director's logs
- **File:** `godot-world-fracture/audio/score/m03/facility_investigation.ogg`
- **Direction (your script):** An investigator, not a soldier: careful, curious music.
- **Prompt:** Cinematic investigation music, abandoned research facility, glassy synth arpeggio, soft low strings, flickering electronics, slow, mysterious, loopable

### observation_breach — Observation breach, holding the corridor and the Brute
- **File:** `godot-world-fracture/audio/score/m03/observation_breach.ogg`
- **Direction (your script):** Close-quarters, emergency lights, a heavy enemy.
- **Prompt:** Intense close-quarters action music, emergency red lights, staccato strings, metallic percussion, hybrid synth bass, 132 bpm, urgent, loopable

### lower_chamber — The descent and the lower observation chamber
- **File:** `godot-world-fracture/audio/score/m03/lower_chamber.ogg`
- **Direction (your script):** Something watching back; it changes when you look away.
- **Prompt:** Unsettling cinematic mystery, enormous chamber, suspended crystal, shimmering reversed textures, deep sub drone, sparse choir, very slow, eerie, loopable

### watcher_sentinel — The Watcher Sentinel
- **File:** `godot-world-fracture/audio/score/m03/watcher_sentinel.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** Precise, deliberate, tracking: the music watches the player before it strikes.
- **Prompt:** Boss battle music, mechanical-organic sentinel that studies its prey, precise ticking rhythms, scanning synth sweeps, heavy brass, 138 bpm, rising intensity in later phases, loopable

### signal_discovery — A signal from before the Fracture
- **File:** `godot-world-fracture/audio/score/m03/signal_discovery.ogg`
- **Direction (your script):** Subject response detected: the player's own energy matches.
- **Prompt:** Haunting revelation cue, a decoded transmission, pulsing heartbeat synth, cold strings, recurring mystery motif, slow, loopable

### facility_collapse — Facility collapse, the escape
- **File:** `godot-world-fracture/audio/score/m03/facility_collapse.ogg`
- **Direction (your script):** Alarms and falling debris; get everyone out.
- **Prompt:** Urgent escape action music, collapsing facility, alarm-like brass, fast string runs, pounding drums, 144 bpm, frantic, loopable

### something_noticed — Something has noticed
- **File:** `godot-world-fracture/audio/score/m03/something_noticed.ogg`
- **Direction (your script):** The signal has been found; it knows we are listening.
- **Prompt:** Dark cinematic outro, an unknown presence listening, low distorted drone, faint transmission static, a single piano note, slow, ominous, loopable

## Mission 04 — First Contact

### first_contact_transmission — The transmission in the communications room
- **File:** `godot-world-fracture/audio/score/m04/first_contact_transmission.ogg`
- **Direction (your script):** Observation acknowledged. Response expected.
- **Prompt:** Cinematic first-contact tension, alien signal on a display, low pulsing synth, sparse orchestral hits, unknown symbols texture, 72 bpm, uneasy, loopable

### array_approach — The northern communications array and its perimeter
- **File:** `godot-world-fracture/audio/score/m04/array_approach.ogg`
- **Direction (your script):** Elevated ground over damaged districts; something just noticed us.
- **Prompt:** Tense exploration music, abandoned communications array on a hill, rotating antenna whir, sparse percussion, low strings, 88 bpm, wary, loopable

### array_puzzle — Aligning the three receiver arrays
- **File:** `godot-world-fracture/audio/score/m04/array_puzzle.ogg`
- **Direction (your script):** Three signals: traffic, symbols and a faint voice.
- **Prompt:** Investigation puzzle music, tuning radio receivers, layered static and tones, gentle arpeggio, slow, curious, loopable

### communications_breach — Communications breach, protecting the antenna
- **File:** `godot-world-fracture/audio/score/m04/communications_breach.ogg`
- **Direction (your script):** The enemy follows an objective for the first time.
- **Prompt:** Hybrid orchestral defense battle music, protecting a communications array, driving percussion, brass stabs, electronic pulses, 134 bpm, intense, loopable

### fracture_perimeter — The fracture perimeter, the voice speaks
- **File:** `godot-world-fracture/audio/score/m04/fracture_perimeter.ogg`
- **Direction (your script):** A stable fracture used as a transmission medium.
- **Prompt:** Dark cinematic first contact, a stable rift humming over a ruined intersection, reversed choir, deep sub drone, distorted voice textures, slow, alien, loopable

### fracture_guardian — The Fracture Guardian
- **File:** `godot-world-fracture/audio/score/m04/fracture_guardian.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** Alien and dangerous; it drinks from the fracture.
- **Prompt:** Epic alien boss battle music, crystalline guardian, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, overwhelming, loopable

### nova_recognized — The signal recognizes NOVA
- **File:** `godot-world-fracture/audio/score/m04/nova_recognized.ogg`
- **Direction (your script):** NOVA becomes part of the mystery.
- **Prompt:** Intimate uncertain cue, an AI realizing it is missing pieces of itself, soft synth pad, fragile piano, recurring mystery motif, slow, loopable

### something_larger — The beginning of something larger
- **File:** `godot-world-fracture/audio/score/m04/something_larger.ogg`
- **Direction (your script):** Thirty beacons and a military distress call: the storm turns toward Haven.
- **Prompt:** Building cinematic tension, war room as distress calls flood in, rising strings, war drums swelling, 90 bpm, foreboding, loopable

### haven_prep — Haven-01 before the communications investigation
- **File:** `godot-world-fracture/audio/score/m04/haven_prep.ogg`
- **Direction (your script):** The shelter growing into a hub; people who need you to come back.
- **Prompt:** Warm restrained cinematic underscore, a shelter becoming a home, soft strings and piano, quiet resolve, slow, loopable

## Mission 05 — The Gathering Storm

### western_corridor — Holding the western evacuation corridor
- **File:** `godot-world-fracture/audio/score/m05/western_corridor.ogg`
- **Direction (your script):** The corridor Cole will not lose.
- **Prompt:** Hybrid orchestral battle music, holding an evacuation corridor, driving taiko, urgent strings, brass, 132 bpm, determined, loopable

### gathering_supplies — Recovering supplies for Haven-01
- **File:** `godot-world-fracture/audio/score/m05/gathering_supplies.ogg`
- **Direction (your script):** Quiet scavenging while the threat builds.
- **Prompt:** Low tension scavenging music, empty depots, soft pulse, sparse percussion, distant thunder, 84 bpm, wary, loopable

### defensive_network — Bringing Haven-01's defenses online
- **File:** `godot-world-fracture/audio/score/m05/defensive_network.ogg`
- **Direction (your script):** Building the wall people will stand behind.
- **Prompt:** Building cinematic preparation music, fortifying a shelter, steady drums, rising strings and horns, resolve, 96 bpm, loopable

### hostile_formations — Scouting the hostile formations
- **File:** `godot-world-fracture/audio/score/m05/hostile_formations.ogg`
- **Direction (your script):** The enemy concentrating around the shelter.
- **Prompt:** Dark ominous scouting music, an enemy army massing on a plain, low brass, deep drums far away, sub drone, slow, dread, loopable

### gathering_storm — Haven-01 detects a massive approaching entity
- **File:** `godot-world-fracture/audio/score/m05/gathering_storm.ogg`
- **Direction (your script):** The storm arrives: straight into The First Siege.
- **Prompt:** Rising cinematic tension, red alert, massive entity approaching, swelling brass, war drums, choir building to a cliff, 80 bpm, loopable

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

