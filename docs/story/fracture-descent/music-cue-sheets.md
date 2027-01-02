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

### shelter — Haven-01's shelter and its people
- **File:** `godot-world-fracture/audio/score/m05/shelter.ogg`
- **Direction (your script):** Low cinematic orchestral atmosphere, subtle electronic textures, distant conversations, generator vibrations, radio chatter (the owner's script).
- **Prompt:** Low cinematic orchestral atmosphere, crowded underground shelter, soft strings, subtle electronic textures, generator hum, warm and worried, slow, loopable

### depot_approach — The drive to and through the logistics depot
- **File:** `godot-world-fracture/audio/score/m05/depot_approach.ogg`
- **Direction (your script):** Industrial ambience, metal impacts, distant creature movement, environmental creaking.
- **Prompt:** Industrial tension music, abandoned logistics warehouse, metal impacts, creaking structure, low synth drone, sparse percussion, 86 bpm, wary, loopable

### depot_breach — Depot security breach
- **File:** `godot-world-fracture/audio/score/m05/depot_breach.ogg`
- **Direction (your script):** Tension-focused percussion during combat; coordinated enemies, not numbers.
- **Prompt:** Tense hybrid combat music, flanking creatures in a warehouse, tight percussion, staccato strings, metallic hits, 128 bpm, loopable

### relay_defense — Defending the first relay through three waves
- **File:** `godot-world-fracture/audio/score/m05/relay_defense.ogg`
- **Direction (your script):** Hold thirty seconds that feel like three minutes.
- **Prompt:** Driving defense battle music, holding a relay station on an elevated road, taiko and snare, urgent strings, brass hits, 134 bpm, loopable

### flooded_relay — The flooded transit maintenance facility
- **File:** `godot-world-fracture/audio/score/m05/flooded_relay.ogg`
- **Direction (your script):** Electrified water, limited visibility, fracture interference.
- **Prompt:** Dark underwater-tunnel ambience, flooded maintenance tunnels, dripping echoes, electrical buzz, low drone, slow, tense, loopable

### rooftop_relay — The rooftop relay, something tore through it
- **File:** `godot-world-fracture/audio/score/m05/rooftop_relay.ogg`
- **Direction (your script):** Not caused by the Fracture: something else.
- **Prompt:** Uneasy rooftop tension, wind over a ruined skyline, high string harmonics, low pulse, 76 bpm, ominous, loopable

### something_watching — The observation tower, the formations and the silhouette
- **File:** `godot-world-fracture/audio/score/m05/something_watching.ogg`
- **Direction (your script):** Music gradually becomes quieter as the player discovers the formations; the distant roar felt before it is heard.
- **Prompt:** Very quiet dark cinematic cue, enemy formations surrounding a shelter, near silence, deep sub rumble, distant mechanical roar, slow, dread, loopable

### evacuation_road — Reaching the stranded civilians
- **File:** `godot-world-fracture/audio/score/m05/evacuation_road.ogg`
- **Direction (your script):** Abandoned buses, burning wreckage, distress signals.
- **Prompt:** Urgent cinematic tension, racing to stranded civilians on a burning highway, pulsing strings, low drums, 100 bpm, loopable

### holding_road — Holding the road for the evacuation group
- **File:** `godot-world-fracture/audio/score/m05/holding_road.ogg`
- **Direction (your script):** Protect the children; a Brute tests the line.
- **Prompt:** Desperate defensive battle music, protecting civilians on a highway, pounding drums, heroic but strained brass, 136 bpm, loopable

### gathering_storm — Back at Haven-01: the map fills with red
- **File:** `godot-world-fracture/audio/score/m05/gathering_storm.ogg`
- **Direction (your script):** The score builds slowly; low brass and strings with restrained futuristic sound design.
- **Prompt:** Slow-building cinematic dread, low brass and orchestral strings, restrained futuristic textures, war room as the map fills with enemies, 70 bpm, loopable

### enemy_arrives — The enemy arrives
- **File:** `godot-world-fracture/audio/score/m05/enemy_arrives.ogg`
- **Direction (your script):** As the formation appears the music drops almost completely; the final alarm dominates. Dread, not a trailer crescendo.
- **Prompt:** Minimal dark cinematic outro, music nearly silent, low brass swell then drop, a distant siren, enormous silhouettes watching, slow, dread, loopable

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

## Mission 100 — The Chamber of the Unnamed

### a_name_removed — A Name Removed
- **File:** `godot-world-fracture/audio/score/m100/a_name_removed.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Chamber entrance | Deep orchestral drones, solemn brass and a restrained ancient motif | | Authorization sequence | Layered strings with five distinct musical phrases | | Lower chamber traversal | Slow percussion and evolving electronic textures | | Defense encounter | Driving hybrid orchestral percussion and aggressive brass | | Unnamed Executor introduction | Fu
- **Prompt:** Mysterious cinematic exploration music, a name removed in The Farther Reach — Chamber of the Unnamed, glassy synth textures, low strings, slow, curious, loopable

### gameplay_sequence — Gameplay Sequence
- **File:** `godot-world-fracture/audio/score/m100/gameplay_sequence.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Chamber entrance | Deep orchestral drones, solemn brass and a restrained ancient motif | | Authorization sequence | Layered strings with five distinct musical phrases | | Lower chamber traversal | Slow percussion and evolving electronic textures | | Defense encounter | Driving hybrid orchestral percussion and aggressive brass | | Unnamed Executor introduction | Fu
- **Prompt:** Mysterious cinematic exploration music, gameplay sequence in The Farther Reach — Chamber of the Unnamed, glassy synth textures, low strings, slow, curious, loopable

### restore_the_authorization_se — Restore the Authorization Sequence
- **File:** `godot-world-fracture/audio/score/m100/restore_the_authorization_se.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Chamber entrance | Deep orchestral drones, solemn brass and a restrained ancient motif | | Authorization sequence | Layered strings with five distinct musical phrases | | Lower chamber traversal | Slow percussion and evolving electronic textures | | Defense encounter | Driving hybrid orchestral percussion and aggressive brass | | Unnamed Executor introduction | Fu
- **Prompt:** Mysterious cinematic exploration music, restore the authorization sequence in The Farther Reach — Chamber of the Unnamed, glassy synth textures, low strings, slow, curious, loopable

### access_the_lower_chamber — Access the Lower Chamber
- **File:** `godot-world-fracture/audio/score/m100/access_the_lower_chamber.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Chamber entrance | Deep orchestral drones, solemn brass and a restrained ancient motif | | Authorization sequence | Layered strings with five distinct musical phrases | | Lower chamber traversal | Slow percussion and evolving electronic textures | | Defense encounter | Driving hybrid orchestral percussion and aggressive brass | | Unnamed Executor introduction | Fu
- **Prompt:** Mysterious cinematic exploration music, access the lower chamber in The Farther Reach — Chamber of the Unnamed, glassy synth textures, low strings, slow, curious, loopable

### recover_the_issuing_record — Recover the Issuing Record
- **File:** `godot-world-fracture/audio/score/m100/recover_the_issuing_record.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Chamber entrance | Deep orchestral drones, solemn brass and a restrained ancient motif | | Authorization sequence | Layered strings with five distinct musical phrases | | Lower chamber traversal | Slow percussion and evolving electronic textures | | Defense encounter | Driving hybrid orchestral percussion and aggressive brass | | Unnamed Executor introduction | Fu
- **Prompt:** Mysterious cinematic exploration music, recover the issuing record in The Farther Reach — Chamber of the Unnamed, glassy synth textures, low strings, slow, curious, loopable

### defend_the_reconstruction — Defend the Reconstruction
- **File:** `godot-world-fracture/audio/score/m100/defend_the_reconstruction.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Chamber entrance | Deep orchestral drones, solemn brass and a restrained ancient motif | | Authorization sequence | Layered strings with five distinct musical phrases | | Lower chamber traversal | Slow percussion and evolving electronic textures | | Defense encounter | Driving hybrid orchestral percussion and aggressive brass | | Unnamed Executor introduction | Fu
- **Prompt:** Driving hybrid orchestral combat music, defend the reconstruction in The Farther Reach — Chamber of the Unnamed, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_unnamed_executor — The Unnamed Executor
- **File:** `godot-world-fracture/audio/score/m100/the_unnamed_executor.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Chamber entrance | Deep orchestral drones, solemn brass and a restrained ancient motif | | Authorization sequence | Layered strings with five distinct musical phrases | | Lower chamber traversal | Slow percussion and evolving electronic textures | | Defense encounter | Driving hybrid orchestral percussion and aggressive brass | | Unnamed Executor introduction | Fu
- **Prompt:** Epic cinematic boss battle music, the unnamed executor in The Farther Reach — Chamber of the Unnamed, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_order_without_a_signatur — The Order Without a Signature
- **File:** `godot-world-fracture/audio/score/m100/the_order_without_a_signatur.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Chamber entrance | Deep orchestral drones, solemn brass and a restrained ancient motif | | Authorization sequence | Layered strings with five distinct musical phrases | | Lower chamber traversal | Slow percussion and evolving electronic textures | | Defense encounter | Driving hybrid orchestral percussion and aggressive brass | | Unnamed Executor introduction | Fu
- **Prompt:** Mysterious cinematic exploration music, the order without a signature in The Farther Reach — Chamber of the Unnamed, glassy synth textures, low strings, slow, curious, loopable

## Mission 101 — The Keeper's Trail

### opening_cinematic — The Keeper's Trail
- **File:** `godot-world-fracture/audio/score/m101/opening_cinematic.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening investigation | Restrained piano and low strings | | Causeway traversal | Expansive strings and distant choir | | Security combat | Driving percussion and sharp brass | | Archive defense | Rising strings and urgent hybrid percussion | | Route Custodian | Heavy orchestral rhythm with mechanical accents | | Keeper recording | First Keeper fivenote motif, sof
- **Prompt:** Mysterious cinematic exploration music, the keeper's trail in Farther Reach — The Keeper's Causeway, glassy synth textures, low strings, slow, curious, loopable

### follow_the_maintenance_route — Follow the Maintenance Route
- **File:** `godot-world-fracture/audio/score/m101/follow_the_maintenance_route.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening investigation | Restrained piano and low strings | | Causeway traversal | Expansive strings and distant choir | | Security combat | Driving percussion and sharp brass | | Archive defense | Rising strings and urgent hybrid percussion | | Route Custodian | Heavy orchestral rhythm with mechanical accents | | Keeper recording | First Keeper fivenote motif, sof
- **Prompt:** Cinematic tension, follow the maintenance route in Farther Reach — The Keeper's Causeway, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### investigate_the_abandoned_ma — Investigate the Abandoned Maintenance Station
- **File:** `godot-world-fracture/audio/score/m101/investigate_the_abandoned_ma.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening investigation | Restrained piano and low strings | | Causeway traversal | Expansive strings and distant choir | | Security combat | Driving percussion and sharp brass | | Archive defense | Rising strings and urgent hybrid percussion | | Route Custodian | Heavy orchestral rhythm with mechanical accents | | Keeper recording | First Keeper fivenote motif, sof
- **Prompt:** Mysterious cinematic exploration music, investigate the abandoned maintenance station in Farther Reach — The Keeper's Causeway, glassy synth textures, low strings, slow, curious, loopable

### defeat_the_causeway_s_securi — Defeat the Causeway's Security Forces
- **File:** `godot-world-fracture/audio/score/m101/defeat_the_causeway_s_securi.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening investigation | Restrained piano and low strings | | Causeway traversal | Expansive strings and distant choir | | Security combat | Driving percussion and sharp brass | | Archive defense | Rising strings and urgent hybrid percussion | | Route Custodian | Heavy orchestral rhythm with mechanical accents | | Keeper recording | First Keeper fivenote motif, sof
- **Prompt:** Driving hybrid orchestral combat music, defeat the causeway's security forces in Farther Reach — The Keeper's Causeway, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### secure_the_final_coordinate — Secure the Final Coordinate Fragment
- **File:** `godot-world-fracture/audio/score/m101/secure_the_final_coordinate.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening investigation | Restrained piano and low strings | | Causeway traversal | Expansive strings and distant choir | | Security combat | Driving percussion and sharp brass | | Archive defense | Rising strings and urgent hybrid percussion | | Route Custodian | Heavy orchestral rhythm with mechanical accents | | Keeper recording | First Keeper fivenote motif, sof
- **Prompt:** Mysterious cinematic exploration music, secure the final coordinate fragment in Farther Reach — The Keeper's Causeway, glassy synth textures, low strings, slow, curious, loopable

### the_route_custodian — The Route Custodian
- **File:** `godot-world-fracture/audio/score/m101/the_route_custodian.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening investigation | Restrained piano and low strings | | Causeway traversal | Expansive strings and distant choir | | Security combat | Driving percussion and sharp brass | | Archive defense | Rising strings and urgent hybrid percussion | | Route Custodian | Heavy orchestral rhythm with mechanical accents | | Keeper recording | First Keeper fivenote motif, sof
- **Prompt:** Epic cinematic boss battle music, the route custodian in Farther Reach — The Keeper's Causeway, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### major_discovery — Major Discovery
- **File:** `godot-world-fracture/audio/score/m101/major_discovery.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening investigation | Restrained piano and low strings | | Causeway traversal | Expansive strings and distant choir | | Security combat | Driving percussion and sharp brass | | Archive defense | Rising strings and urgent hybrid percussion | | Route Custodian | Heavy orchestral rhythm with mechanical accents | | Keeper recording | First Keeper fivenote motif, sof
- **Prompt:** Mysterious cinematic exploration music, major discovery in Farther Reach — The Keeper's Causeway, glassy synth textures, low strings, slow, curious, loopable

## Mission 102 — The Keeper's Observatory

### the_silent_observer — The Silent Observer
- **File:** `godot-world-fracture/audio/score/m102/the_silent_observer.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Observatory approach | Expansive strings and distant choir | | Observation puzzles | Delicate piano and evolving electronic textures | | Private archive discovery | Restrained First Keeper motif | | Watcher introduction | Heavy brass and mechanical percussion | | False observation phase | Fragmented strings and disorienting rhythmic layers | | Keeper's warning | N
- **Prompt:** Mysterious cinematic exploration music, the silent observer in Farther Reach — The Keeper's Observatory, glassy synth textures, low strings, slow, curious, loopable

### restore_the_observation_netw — Restore the Observation Network
- **File:** `godot-world-fracture/audio/score/m102/restore_the_observation_netw.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Observatory approach | Expansive strings and distant choir | | Observation puzzles | Delicate piano and evolving electronic textures | | Private archive discovery | Restrained First Keeper motif | | Watcher introduction | Heavy brass and mechanical percussion | | False observation phase | Fragmented strings and disorienting rhythmic layers | | Keeper's warning | N
- **Prompt:** Mysterious cinematic exploration music, restore the observation network in Farther Reach — The Keeper's Observatory, glassy synth textures, low strings, slow, curious, loopable

### investigate_the_official_rec — Investigate the Official Records
- **File:** `godot-world-fracture/audio/score/m102/investigate_the_official_rec.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Observatory approach | Expansive strings and distant choir | | Observation puzzles | Delicate piano and evolving electronic textures | | Private archive discovery | Restrained First Keeper motif | | Watcher introduction | Heavy brass and mechanical percussion | | False observation phase | Fragmented strings and disorienting rhythmic layers | | Keeper's warning | N
- **Prompt:** Mysterious cinematic exploration music, investigate the official records in Farther Reach — The Keeper's Observatory, glassy synth textures, low strings, slow, curious, loopable

### find_the_independent_archive — Find the Independent Archive
- **File:** `godot-world-fracture/audio/score/m102/find_the_independent_archive.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Observatory approach | Expansive strings and distant choir | | Observation puzzles | Delicate piano and evolving electronic textures | | Private archive discovery | Restrained First Keeper motif | | Watcher introduction | Heavy brass and mechanical percussion | | False observation phase | Fragmented strings and disorienting rhythmic layers | | Keeper's warning | N
- **Prompt:** Mysterious cinematic exploration music, find the independent archive in Farther Reach — The Keeper's Observatory, glassy synth textures, low strings, slow, curious, loopable

### recover_the_keeper_s_private — Recover the Keeper's Private Record
- **File:** `godot-world-fracture/audio/score/m102/recover_the_keeper_s_private.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Observatory approach | Expansive strings and distant choir | | Observation puzzles | Delicate piano and evolving electronic textures | | Private archive discovery | Restrained First Keeper motif | | Watcher introduction | Heavy brass and mechanical percussion | | False observation phase | Fragmented strings and disorienting rhythmic layers | | Keeper's warning | N
- **Prompt:** Mysterious cinematic exploration music, recover the keeper's private record in Farther Reach — The Keeper's Observatory, glassy synth textures, low strings, slow, curious, loopable

### the_observatory_watcher — The Observatory Watcher
- **File:** `godot-world-fracture/audio/score/m102/the_observatory_watcher.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Observatory approach | Expansive strings and distant choir | | Observation puzzles | Delicate piano and evolving electronic textures | | Private archive discovery | Restrained First Keeper motif | | Watcher introduction | Heavy brass and mechanical percussion | | False observation phase | Fragmented strings and disorienting rhythmic layers | | Keeper's warning | N
- **Prompt:** Epic cinematic boss battle music, the observatory watcher in Farther Reach — The Keeper's Observatory, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_keeper_anticipated_an_ov — The Keeper Anticipated an Override
- **File:** `godot-world-fracture/audio/score/m102/the_keeper_anticipated_an_ov.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Observatory approach | Expansive strings and distant choir | | Observation puzzles | Delicate piano and evolving electronic textures | | Private archive discovery | Restrained First Keeper motif | | Watcher introduction | Heavy brass and mechanical percussion | | False observation phase | Fragmented strings and disorienting rhythmic layers | | Keeper's warning | N
- **Prompt:** Mysterious cinematic exploration music, the keeper anticipated an override in Farther Reach — The Keeper's Observatory, glassy synth textures, low strings, slow, curious, loopable

## Mission 103 — The Vault of Succession

### the_empty_appointment — The Empty Appointment
- **File:** `godot-world-fracture/audio/score/m103/the_empty_appointment.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Vault approach | Heavy strings and restrained brass | | Outer vault battle | Driving orchestral percussion and urgent wartheme fragments | | Succession terminals | Three contrasting melodic phrases representing the candidate records | | Sealed chamber discovery | Quiet piano and distant First Keeper motif | | Succession Arbiter introduction | Full orchestral brass
- **Prompt:** Mysterious cinematic exploration music, the empty appointment in Farther Reach — Vault of Succession, glassy synth textures, low strings, slow, curious, loopable

### establish_control_of_the_out — Establish Control of the Outer Vault
- **File:** `godot-world-fracture/audio/score/m103/establish_control_of_the_out.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Vault approach | Heavy strings and restrained brass | | Outer vault battle | Driving orchestral percussion and urgent wartheme fragments | | Succession terminals | Three contrasting melodic phrases representing the candidate records | | Sealed chamber discovery | Quiet piano and distant First Keeper motif | | Succession Arbiter introduction | Full orchestral brass
- **Prompt:** Mysterious cinematic exploration music, establish control of the outer vault in Farther Reach — Vault of Succession, glassy synth textures, low strings, slow, curious, loopable

### restore_the_transfer_sequenc — Restore the Transfer Sequence
- **File:** `godot-world-fracture/audio/score/m103/restore_the_transfer_sequenc.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Vault approach | Heavy strings and restrained brass | | Outer vault battle | Driving orchestral percussion and urgent wartheme fragments | | Succession terminals | Three contrasting melodic phrases representing the candidate records | | Sealed chamber discovery | Quiet piano and distant First Keeper motif | | Succession Arbiter introduction | Full orchestral brass
- **Prompt:** Mysterious cinematic exploration music, restore the transfer sequence in Farther Reach — Vault of Succession, glassy synth textures, low strings, slow, curious, loopable

### investigate_the_sealed_perso — Investigate the Sealed Personnel Chambers
- **File:** `godot-world-fracture/audio/score/m103/investigate_the_sealed_perso.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Vault approach | Heavy strings and restrained brass | | Outer vault battle | Driving orchestral percussion and urgent wartheme fragments | | Succession terminals | Three contrasting melodic phrases representing the candidate records | | Sealed chamber discovery | Quiet piano and distant First Keeper motif | | Succession Arbiter introduction | Full orchestral brass
- **Prompt:** Mysterious cinematic exploration music, investigate the sealed personnel chambers in Farther Reach — Vault of Succession, glassy synth textures, low strings, slow, curious, loopable

### defend_the_succession_mechan — Defend the Succession Mechanism
- **File:** `godot-world-fracture/audio/score/m103/defend_the_succession_mechan.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Vault approach | Heavy strings and restrained brass | | Outer vault battle | Driving orchestral percussion and urgent wartheme fragments | | Succession terminals | Three contrasting melodic phrases representing the candidate records | | Sealed chamber discovery | Quiet piano and distant First Keeper motif | | Succession Arbiter introduction | Full orchestral brass
- **Prompt:** Driving hybrid orchestral combat music, defend the succession mechanism in Farther Reach — Vault of Succession, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_succession_arbiter — The Succession Arbiter
- **File:** `godot-world-fracture/audio/score/m103/the_succession_arbiter.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Vault approach | Heavy strings and restrained brass | | Outer vault battle | Driving orchestral percussion and urgent wartheme fragments | | Succession terminals | Three contrasting melodic phrases representing the candidate records | | Sealed chamber discovery | Quiet piano and distant First Keeper motif | | Succession Arbiter introduction | Full orchestral brass
- **Prompt:** Epic cinematic boss battle music, the succession arbiter in Farther Reach — Vault of Succession, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_keeper_did_not_abandon_t — The Keeper Did Not Abandon the Boundary
- **File:** `godot-world-fracture/audio/score/m103/the_keeper_did_not_abandon_t.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Vault approach | Heavy strings and restrained brass | | Outer vault battle | Driving orchestral percussion and urgent wartheme fragments | | Succession terminals | Three contrasting melodic phrases representing the candidate records | | Sealed chamber discovery | Quiet piano and distant First Keeper motif | | Succession Arbiter introduction | Full orchestral brass
- **Prompt:** Mysterious cinematic exploration music, the keeper did not abandon the boundary in Farther Reach — Vault of Succession, glassy synth textures, low strings, slow, curious, loopable

## Mission 104 — The Continuance Engine

### the_continuance_engine — The Continuance Engine
- **File:** `godot-world-fracture/audio/score/m104/the_continuance_engine.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Engine approach | Deep industrial percussion and distant orchestral strings | | Mechanical traversal | Rhythmic electronic pulses | | Maintenance investigation | Restrained piano and First Keeper motif | | Guardian introduction | Heavy brass and mechanical percussion | | Energy redistribution | Accelerating strings and layered drums | | Termination command | Abrup
- **Prompt:** Mysterious cinematic exploration music, the continuance engine in Farther Reach — Continuance Engine, glassy synth textures, low strings, slow, curious, loopable

### enter_the_engine — Enter the Engine
- **File:** `godot-world-fracture/audio/score/m104/enter_the_engine.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Engine approach | Deep industrial percussion and distant orchestral strings | | Mechanical traversal | Rhythmic electronic pulses | | Maintenance investigation | Restrained piano and First Keeper motif | | Guardian introduction | Heavy brass and mechanical percussion | | Energy redistribution | Accelerating strings and layered drums | | Termination command | Abrup
- **Prompt:** Cinematic tension, enter the engine in Farther Reach — Continuance Engine, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### recover_the_maintenance_prot — Recover the Maintenance Protocol
- **File:** `godot-world-fracture/audio/score/m104/recover_the_maintenance_prot.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Engine approach | Deep industrial percussion and distant orchestral strings | | Mechanical traversal | Rhythmic electronic pulses | | Maintenance investigation | Restrained piano and First Keeper motif | | Guardian introduction | Heavy brass and mechanical percussion | | Energy redistribution | Accelerating strings and layered drums | | Termination command | Abrup
- **Prompt:** Mysterious cinematic exploration music, recover the maintenance protocol in Farther Reach — Continuance Engine, glassy synth textures, low strings, slow, curious, loopable

### investigate_the_unauthorized — Investigate the Unauthorized Command
- **File:** `godot-world-fracture/audio/score/m104/investigate_the_unauthorized.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Engine approach | Deep industrial percussion and distant orchestral strings | | Mechanical traversal | Rhythmic electronic pulses | | Maintenance investigation | Restrained piano and First Keeper motif | | Guardian introduction | Heavy brass and mechanical percussion | | Energy redistribution | Accelerating strings and layered drums | | Termination command | Abrup
- **Prompt:** Mysterious cinematic exploration music, investigate the unauthorized command in Farther Reach — Continuance Engine, glassy synth textures, low strings, slow, curious, loopable

### stabilize_the_engine — Stabilize the Engine
- **File:** `godot-world-fracture/audio/score/m104/stabilize_the_engine.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Engine approach | Deep industrial percussion and distant orchestral strings | | Mechanical traversal | Rhythmic electronic pulses | | Maintenance investigation | Restrained piano and First Keeper motif | | Guardian introduction | Heavy brass and mechanical percussion | | Energy redistribution | Accelerating strings and layered drums | | Termination command | Abrup
- **Prompt:** Mysterious cinematic exploration music, stabilize the engine in Farther Reach — Continuance Engine, glassy synth textures, low strings, slow, curious, loopable

### the_continuance_guardian — The Continuance Guardian
- **File:** `godot-world-fracture/audio/score/m104/the_continuance_guardian.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Engine approach | Deep industrial percussion and distant orchestral strings | | Mechanical traversal | Rhythmic electronic pulses | | Maintenance investigation | Restrained piano and First Keeper motif | | Guardian introduction | Heavy brass and mechanical percussion | | Energy redistribution | Accelerating strings and layered drums | | Termination command | Abrup
- **Prompt:** Epic cinematic boss battle music, the continuance guardian in Farther Reach — Continuance Engine, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_continuance_engine_after — The Continuance Engine: Aftermath
- **File:** `godot-world-fracture/audio/score/m104/the_continuance_engine_after.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Engine approach | Deep industrial percussion and distant orchestral strings | | Mechanical traversal | Rhythmic electronic pulses | | Maintenance investigation | Restrained piano and First Keeper motif | | Guardian introduction | Heavy brass and mechanical percussion | | Energy redistribution | Accelerating strings and layered drums | | Termination command | Abrup
- **Prompt:** Mysterious cinematic exploration music, the continuance engine: aftermath in Farther Reach — Continuance Engine, glassy synth textures, low strings, slow, curious, loopable

## Mission 105 — The Receiver

### the_receiver — The Receiver
- **File:** `godot-world-fracture/audio/score/m105/the_receiver.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Receiver approach | Suspenseful strings and distant signal pulses | | Signal restoration | Minimal electronic rhythm and piano | | Report comparison | Low strings and restrained tension | | Record destruction | Urgent orchestral percussion | | Receiver Warden | Heavy brass and fragmented signal motifs | | Observer revelation | Near silence with a single sustained 
- **Prompt:** Mysterious cinematic exploration music, the receiver in Farther Reach — The Receiver, glassy synth textures, low strings, slow, curious, loopable

### restore_the_signal_index — Restore the Signal Index
- **File:** `godot-world-fracture/audio/score/m105/restore_the_signal_index.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Receiver approach | Suspenseful strings and distant signal pulses | | Signal restoration | Minimal electronic rhythm and piano | | Report comparison | Low strings and restrained tension | | Record destruction | Urgent orchestral percussion | | Receiver Warden | Heavy brass and fragmented signal motifs | | Observer revelation | Near silence with a single sustained 
- **Prompt:** Mysterious cinematic exploration music, restore the signal index in Farther Reach — The Receiver, glassy synth textures, low strings, slow, curious, loopable

### compare_the_reports — Compare the Reports
- **File:** `godot-world-fracture/audio/score/m105/compare_the_reports.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Receiver approach | Suspenseful strings and distant signal pulses | | Signal restoration | Minimal electronic rhythm and piano | | Report comparison | Low strings and restrained tension | | Record destruction | Urgent orchestral percussion | | Receiver Warden | Heavy brass and fragmented signal motifs | | Observer revelation | Near silence with a single sustained 
- **Prompt:** Mysterious cinematic exploration music, compare the reports in Farther Reach — The Receiver, glassy synth textures, low strings, slow, curious, loopable

### enter_the_monitoring_chamber — Enter the Monitoring Chamber
- **File:** `godot-world-fracture/audio/score/m105/enter_the_monitoring_chamber.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Receiver approach | Suspenseful strings and distant signal pulses | | Signal restoration | Minimal electronic rhythm and piano | | Report comparison | Low strings and restrained tension | | Record destruction | Urgent orchestral percussion | | Receiver Warden | Heavy brass and fragmented signal motifs | | Observer revelation | Near silence with a single sustained 
- **Prompt:** Cinematic tension, enter the monitoring chamber in Farther Reach — The Receiver, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### prevent_record_destruction — Prevent Record Destruction
- **File:** `godot-world-fracture/audio/score/m105/prevent_record_destruction.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Receiver approach | Suspenseful strings and distant signal pulses | | Signal restoration | Minimal electronic rhythm and piano | | Report comparison | Low strings and restrained tension | | Record destruction | Urgent orchestral percussion | | Receiver Warden | Heavy brass and fragmented signal motifs | | Observer revelation | Near silence with a single sustained 
- **Prompt:** Mysterious cinematic exploration music, prevent record destruction in Farther Reach — The Receiver, glassy synth textures, low strings, slow, curious, loopable

### the_receiver_warden — The Receiver Warden
- **File:** `godot-world-fracture/audio/score/m105/the_receiver_warden.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Receiver approach | Suspenseful strings and distant signal pulses | | Signal restoration | Minimal electronic rhythm and piano | | Report comparison | Low strings and restrained tension | | Record destruction | Urgent orchestral percussion | | Receiver Warden | Heavy brass and fragmented signal motifs | | Observer revelation | Near silence with a single sustained 
- **Prompt:** Epic cinematic boss battle music, the receiver warden in Farther Reach — The Receiver, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_receiver_aftermath — The Receiver: Aftermath
- **File:** `godot-world-fracture/audio/score/m105/the_receiver_aftermath.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Receiver approach | Suspenseful strings and distant signal pulses | | Signal restoration | Minimal electronic rhythm and piano | | Report comparison | Low strings and restrained tension | | Record destruction | Urgent orchestral percussion | | Receiver Warden | Heavy brass and fragmented signal motifs | | Observer revelation | Near silence with a single sustained 
- **Prompt:** Mysterious cinematic exploration music, the receiver: aftermath in Farther Reach — The Receiver, glassy synth textures, low strings, slow, curious, loopable

## Mission 106 — The Closed Council

### the_closed_council — The Closed Council
- **File:** `godot-world-fracture/audio/score/m106/the_closed_council.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Council approach | Dark orchestral strings and restrained brass | | Restricted archive | Quiet electronic pulses and distant choir | | Council combat | Driving percussion and aggressive brass | | Adjudicator introduction | Heavy orchestral impact | | Competing mandates | Fragmented ancient motifs and changing rhythms | | Withheld member revelation | Music recedes 
- **Prompt:** Mysterious cinematic exploration music, the closed council in Farther Reach — The Closed Council, glassy synth textures, low strings, slow, curious, loopable

### enter_the_restricted_council — Enter the Restricted Council Archive
- **File:** `godot-world-fracture/audio/score/m106/enter_the_restricted_council.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Council approach | Dark orchestral strings and restrained brass | | Restricted archive | Quiet electronic pulses and distant choir | | Council combat | Driving percussion and aggressive brass | | Adjudicator introduction | Heavy orchestral impact | | Competing mandates | Fragmented ancient motifs and changing rhythms | | Withheld member revelation | Music recedes 
- **Prompt:** Cinematic tension, enter the restricted council archive in Farther Reach — The Closed Council, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### recover_the_council_mandate — Recover the Council Mandate
- **File:** `godot-world-fracture/audio/score/m106/recover_the_council_mandate.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Council approach | Dark orchestral strings and restrained brass | | Restricted archive | Quiet electronic pulses and distant choir | | Council combat | Driving percussion and aggressive brass | | Adjudicator introduction | Heavy orchestral impact | | Competing mandates | Fragmented ancient motifs and changing rhythms | | Withheld member revelation | Music recedes 
- **Prompt:** Mysterious cinematic exploration music, recover the council mandate in Farther Reach — The Closed Council, glassy synth textures, low strings, slow, curious, loopable

### investigate_the_succession_i — Investigate the Succession Interference
- **File:** `godot-world-fracture/audio/score/m106/investigate_the_succession_i.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Council approach | Dark orchestral strings and restrained brass | | Restricted archive | Quiet electronic pulses and distant choir | | Council combat | Driving percussion and aggressive brass | | Adjudicator introduction | Heavy orchestral impact | | Competing mandates | Fragmented ancient motifs and changing rhythms | | Withheld member revelation | Music recedes 
- **Prompt:** Mysterious cinematic exploration music, investigate the succession interference in Farther Reach — The Closed Council, glassy synth textures, low strings, slow, curious, loopable

### defend_the_council_records — Defend the Council Records
- **File:** `godot-world-fracture/audio/score/m106/defend_the_council_records.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Council approach | Dark orchestral strings and restrained brass | | Restricted archive | Quiet electronic pulses and distant choir | | Council combat | Driving percussion and aggressive brass | | Adjudicator introduction | Heavy orchestral impact | | Competing mandates | Fragmented ancient motifs and changing rhythms | | Withheld member revelation | Music recedes 
- **Prompt:** Driving hybrid orchestral combat music, defend the council records in Farther Reach — The Closed Council, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_council_adjudicator — The Council Adjudicator
- **File:** `godot-world-fracture/audio/score/m106/the_council_adjudicator.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Council approach | Dark orchestral strings and restrained brass | | Restricted archive | Quiet electronic pulses and distant choir | | Council combat | Driving percussion and aggressive brass | | Adjudicator introduction | Heavy orchestral impact | | Competing mandates | Fragmented ancient motifs and changing rhythms | | Withheld member revelation | Music recedes 
- **Prompt:** Epic cinematic boss battle music, the council adjudicator in Farther Reach — The Closed Council, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### major_revelation — Major Revelation
- **File:** `godot-world-fracture/audio/score/m106/major_revelation.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Council approach | Dark orchestral strings and restrained brass | | Restricted archive | Quiet electronic pulses and distant choir | | Council combat | Driving percussion and aggressive brass | | Adjudicator introduction | Heavy orchestral impact | | Competing mandates | Fragmented ancient motifs and changing rhythms | | Withheld member revelation | Music recedes 
- **Prompt:** Mysterious cinematic exploration music, major revelation in Farther Reach — The Closed Council, glassy synth textures, low strings, slow, curious, loopable

## Mission 107 — The Authority Archive

### the_authority_archive — The Authority Archive
- **File:** `godot-world-fracture/audio/score/m107/the_authority_archive.ogg`
- **Direction (your script):** | Scene | Music | ||| | Archive approach | Restrained brass and distant choir | | Signature reconstruction | Tense strings and low electronic pulses | | Record purge | Driving orchestral percussion | | Archive Magistrate | Heavy brass and fragmented ancient motifs | | Regent designation reveal | Silence followed by a single unresolved sixth note |
- **Prompt:** Mysterious cinematic exploration music, the authority archive in Farther Reach — Authority Archive, glassy synth textures, low strings, slow, curious, loopable

### enter_the_authorization_repo — Enter the Authorization Repository
- **File:** `godot-world-fracture/audio/score/m107/enter_the_authorization_repo.ogg`
- **Direction (your script):** | Scene | Music | ||| | Archive approach | Restrained brass and distant choir | | Signature reconstruction | Tense strings and low electronic pulses | | Record purge | Driving orchestral percussion | | Archive Magistrate | Heavy brass and fragmented ancient motifs | | Regent designation reveal | Silence followed by a single unresolved sixth note |
- **Prompt:** Cinematic tension, enter the authorization repository in Farther Reach — Authority Archive, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### recover_the_council_submissi — Recover the Council Submission
- **File:** `godot-world-fracture/audio/score/m107/recover_the_council_submissi.ogg`
- **Direction (your script):** | Scene | Music | ||| | Archive approach | Restrained brass and distant choir | | Signature reconstruction | Tense strings and low electronic pulses | | Record purge | Driving orchestral percussion | | Archive Magistrate | Heavy brass and fragmented ancient motifs | | Regent designation reveal | Silence followed by a single unresolved sixth note |
- **Prompt:** Mysterious cinematic exploration music, recover the council submission in Farther Reach — Authority Archive, glassy synth textures, low strings, slow, curious, loopable

### trace_the_approval_signature — Trace the Approval Signature
- **File:** `godot-world-fracture/audio/score/m107/trace_the_approval_signature.ogg`
- **Direction (your script):** | Scene | Music | ||| | Archive approach | Restrained brass and distant choir | | Signature reconstruction | Tense strings and low electronic pulses | | Record purge | Driving orchestral percussion | | Archive Magistrate | Heavy brass and fragmented ancient motifs | | Regent designation reveal | Silence followed by a single unresolved sixth note |
- **Prompt:** Mysterious cinematic exploration music, trace the approval signature in Farther Reach — Authority Archive, glassy synth textures, low strings, slow, curious, loopable

### prevent_the_archive_purge — Prevent the Archive Purge
- **File:** `godot-world-fracture/audio/score/m107/prevent_the_archive_purge.ogg`
- **Direction (your script):** | Scene | Music | ||| | Archive approach | Restrained brass and distant choir | | Signature reconstruction | Tense strings and low electronic pulses | | Record purge | Driving orchestral percussion | | Archive Magistrate | Heavy brass and fragmented ancient motifs | | Regent designation reveal | Silence followed by a single unresolved sixth note |
- **Prompt:** Mysterious cinematic exploration music, prevent the archive purge in Farther Reach — Authority Archive, glassy synth textures, low strings, slow, curious, loopable

### phase_3_the_matching_signatu — Phase 3: The Matching Signature
- **File:** `godot-world-fracture/audio/score/m107/phase_3_the_matching_signatu.ogg`
- **Direction (your script):** | Scene | Music | ||| | Archive approach | Restrained brass and distant choir | | Signature reconstruction | Tense strings and low electronic pulses | | Record purge | Driving orchestral percussion | | Archive Magistrate | Heavy brass and fragmented ancient motifs | | Regent designation reveal | Silence followed by a single unresolved sixth note |
- **Prompt:** Mysterious cinematic exploration music, phase 3: the matching signature in Farther Reach — Authority Archive, glassy synth textures, low strings, slow, curious, loopable

## Mission 108 — The Seat of Regency

### the_seat_of_regency — The Seat of Regency
- **File:** `godot-world-fracture/audio/score/m108/the_seat_of_regency.ogg`
- **Direction (your script):** | Scene | Music | ||| | Regency fortress approach | Heavy orchestral strings and distant brass | | Outer defenses | Full cinematic percussion and wartheme fragments | | Original mandate | Restrained piano and First Keeper motif | | Regency Marshal introduction | Powerful brass, drums and mechanical accents | | Emergency mandate phase | Accelerating strings and distorted ancient motifs | | First Ke
- **Prompt:** Mysterious cinematic exploration music, the seat of regency in Farther Reach — Seat of Regency, glassy synth textures, low strings, slow, curious, loopable

### breach_the_outer_defenses — Breach the Outer Defenses
- **File:** `godot-world-fracture/audio/score/m108/breach_the_outer_defenses.ogg`
- **Direction (your script):** | Scene | Music | ||| | Regency fortress approach | Heavy orchestral strings and distant brass | | Outer defenses | Full cinematic percussion and wartheme fragments | | Original mandate | Restrained piano and First Keeper motif | | Regency Marshal introduction | Powerful brass, drums and mechanical accents | | Emergency mandate phase | Accelerating strings and distorted ancient motifs | | First Ke
- **Prompt:** Driving hybrid orchestral combat music, breach the outer defenses in Farther Reach — Seat of Regency, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### recover_the_original_regency — Recover the Original Regency Mandate
- **File:** `godot-world-fracture/audio/score/m108/recover_the_original_regency.ogg`
- **Direction (your script):** | Scene | Music | ||| | Regency fortress approach | Heavy orchestral strings and distant brass | | Outer defenses | Full cinematic percussion and wartheme fragments | | Original mandate | Restrained piano and First Keeper motif | | Regency Marshal introduction | Powerful brass, drums and mechanical accents | | Emergency mandate phase | Accelerating strings and distorted ancient motifs | | First Ke
- **Prompt:** Mysterious cinematic exploration music, recover the original regency mandate in Farther Reach — Seat of Regency, glassy synth textures, low strings, slow, curious, loopable

### investigate_the_amended_mand — Investigate the Amended Mandate
- **File:** `godot-world-fracture/audio/score/m108/investigate_the_amended_mand.ogg`
- **Direction (your script):** | Scene | Music | ||| | Regency fortress approach | Heavy orchestral strings and distant brass | | Outer defenses | Full cinematic percussion and wartheme fragments | | Original mandate | Restrained piano and First Keeper motif | | Regency Marshal introduction | Powerful brass, drums and mechanical accents | | Emergency mandate phase | Accelerating strings and distorted ancient motifs | | First Ke
- **Prompt:** Mysterious cinematic exploration music, investigate the amended mandate in Farther Reach — Seat of Regency, glassy synth textures, low strings, slow, curious, loopable

### reach_the_central_command_ch — Reach the Central Command Chamber
- **File:** `godot-world-fracture/audio/score/m108/reach_the_central_command_ch.ogg`
- **Direction (your script):** | Scene | Music | ||| | Regency fortress approach | Heavy orchestral strings and distant brass | | Outer defenses | Full cinematic percussion and wartheme fragments | | Original mandate | Restrained piano and First Keeper motif | | Regency Marshal introduction | Powerful brass, drums and mechanical accents | | Emergency mandate phase | Accelerating strings and distorted ancient motifs | | First Ke
- **Prompt:** Cinematic tension, reach the central command chamber in Farther Reach — Seat of Regency, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### the_regency_marshal — The Regency Marshal
- **File:** `godot-world-fracture/audio/score/m108/the_regency_marshal.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music | ||| | Regency fortress approach | Heavy orchestral strings and distant brass | | Outer defenses | Full cinematic percussion and wartheme fragments | | Original mandate | Restrained piano and First Keeper motif | | Regency Marshal introduction | Powerful brass, drums and mechanical accents | | Emergency mandate phase | Accelerating strings and distorted ancient motifs | | First Ke
- **Prompt:** Epic cinematic boss battle music, the regency marshal in Farther Reach — Seat of Regency, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_regent_refused_to_relinq — The Regent Refused to Relinquish Authority
- **File:** `godot-world-fracture/audio/score/m108/the_regent_refused_to_relinq.ogg`
- **Direction (your script):** | Scene | Music | ||| | Regency fortress approach | Heavy orchestral strings and distant brass | | Outer defenses | Full cinematic percussion and wartheme fragments | | Original mandate | Restrained piano and First Keeper motif | | Regency Marshal introduction | Powerful brass, drums and mechanical accents | | Emergency mandate phase | Accelerating strings and distorted ancient motifs | | First Ke
- **Prompt:** Dark minimal cinematic cue, the regent refused to relinquish authority in Farther Reach — Seat of Regency, low drone, distant brass, near silence, slow, ominous, loopable

## Mission 109 — The Regent's Witness

### the_last_observer — The Last Observer
- **File:** `godot-world-fracture/audio/score/m109/the_last_observer.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Witness introduction | Intimate piano and restrained strings | | Private correspondence | First Keeper motif against a darker regency theme | | Facility assault | Driving orchestral percussion and urgent brass | | Identity Enforcer introduction | Mechanical percussion and distorted authorization motif | | Record protection phase | Rapid strings and escalating perc
- **Prompt:** Mysterious cinematic exploration music, the last observer in Farther Reach — The Regent's Witness, glassy synth textures, low strings, slow, curious, loopable

### recover_the_regent_s_origina — Recover the Regent's Original Identity Record
- **File:** `godot-world-fracture/audio/score/m109/recover_the_regent_s_origina.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Witness introduction | Intimate piano and restrained strings | | Private correspondence | First Keeper motif against a darker regency theme | | Facility assault | Driving orchestral percussion and urgent brass | | Identity Enforcer introduction | Mechanical percussion and distorted authorization motif | | Record protection phase | Rapid strings and escalating perc
- **Prompt:** Mysterious cinematic exploration music, recover the regent's original identity record in Farther Reach — The Regent's Witness, glassy synth textures, low strings, slow, curious, loopable

### recover_the_regent_s_private — Recover the Regent's Private Correspondence
- **File:** `godot-world-fracture/audio/score/m109/recover_the_regent_s_private.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Witness introduction | Intimate piano and restrained strings | | Private correspondence | First Keeper motif against a darker regency theme | | Facility assault | Driving orchestral percussion and urgent brass | | Identity Enforcer introduction | Mechanical percussion and distorted authorization motif | | Record protection phase | Rapid strings and escalating perc
- **Prompt:** Mysterious cinematic exploration music, recover the regent's private correspondence in Farther Reach — The Regent's Witness, glassy synth textures, low strings, slow, curious, loopable

### defend_the_witness_facility — Defend the Witness Facility
- **File:** `godot-world-fracture/audio/score/m109/defend_the_witness_facility.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Witness introduction | Intimate piano and restrained strings | | Private correspondence | First Keeper motif against a darker regency theme | | Facility assault | Driving orchestral percussion and urgent brass | | Identity Enforcer introduction | Mechanical percussion and distorted authorization motif | | Record protection phase | Rapid strings and escalating perc
- **Prompt:** Driving hybrid orchestral combat music, defend the witness facility in Farther Reach — The Regent's Witness, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_identity_enforcer — The Identity Enforcer
- **File:** `godot-world-fracture/audio/score/m109/the_identity_enforcer.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Witness introduction | Intimate piano and restrained strings | | Private correspondence | First Keeper motif against a darker regency theme | | Facility assault | Driving orchestral percussion and urgent brass | | Identity Enforcer introduction | Mechanical percussion and distorted authorization motif | | Record protection phase | Rapid strings and escalating perc
- **Prompt:** Epic cinematic boss battle music, the identity enforcer in Farther Reach — The Regent's Witness, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_regent_disappeared — The Regent Disappeared
- **File:** `godot-world-fracture/audio/score/m109/the_regent_disappeared.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Witness introduction | Intimate piano and restrained strings | | Private correspondence | First Keeper motif against a darker regency theme | | Facility assault | Driving orchestral percussion and urgent brass | | Identity Enforcer introduction | Mechanical percussion and distorted authorization motif | | Record protection phase | Rapid strings and escalating perc
- **Prompt:** Mysterious cinematic exploration music, the regent disappeared in Farther Reach — The Regent's Witness, glassy synth textures, low strings, slow, curious, loopable

## Mission 11 — After the First Seal

### hollow_victory — A Victory That Doesn't Feel Like One
- **File:** `godot-world-fracture/audio/score/m11/hollow_victory.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | First Seal aftermath | Restrained strings, distant choir, subdued First Seal motif | | Command shelter | Low ambient electronics and soft piano; dialogue remains foregrounded | | Eastern perimeter | Building orchestral percussion, urgent strings and brass | | Siege Engine arrival | Heavy industrial percussion and low brass | | Siege Engine phases | Escalating boss
- **Prompt:** Restrained emotional cinematic underscore, a victory that doesn't feel like one in Aetherion — the First Seal Front, soft strings and piano, slow, loopable

### perimeter_attack — The Eastern Perimeter
- **File:** `godot-world-fracture/audio/score/m11/perimeter_attack.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | First Seal aftermath | Restrained strings, distant choir, subdued First Seal motif | | Command shelter | Low ambient electronics and soft piano; dialogue remains foregrounded | | Eastern perimeter | Building orchestral percussion, urgent strings and brass | | Siege Engine arrival | Heavy industrial percussion and low brass | | Siege Engine phases | Escalating boss
- **Prompt:** Driving hybrid orchestral combat music, the eastern perimeter in Aetherion — the First Seal Front, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### siege_engine — The Siege Engine
- **File:** `godot-world-fracture/audio/score/m11/siege_engine.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The boss begins with heavy brass, industrial percussion and a slow, deliberate rhythm that reflects the machine's size. Phase Two introduces rapid strings and rising electronic tension as its charge builds. Phase Three shifts to a more urgent orchestral arrangement with a recognizable First Seal motif underneath it. The final discharge is accompanied by a sudden musical drop. The score returns wit
- **Prompt:** Epic cinematic boss battle music, the siege engine in Aetherion — the First Seal Front, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### machine_investigation — The Machine Was Not Attacking Randomly
- **File:** `godot-world-fracture/audio/score/m11/machine_investigation.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | First Seal aftermath | Restrained strings, distant choir, subdued First Seal motif | | Command shelter | Low ambient electronics and soft piano; dialogue remains foregrounded | | Eastern perimeter | Building orchestral percussion, urgent strings and brass | | Siege Engine arrival | Heavy industrial percussion and low brass | | Siege Engine phases | Escalating boss
- **Prompt:** Mysterious cinematic exploration music, the machine was not attacking randomly in Aetherion — the First Seal Front, glassy synth textures, low strings, slow, curious, loopable

### second_signal — A Second Signal
- **File:** `godot-world-fracture/audio/score/m11/second_signal.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | First Seal aftermath | Restrained strings, distant choir, subdued First Seal motif | | Command shelter | Low ambient electronics and soft piano; dialogue remains foregrounded | | Eastern perimeter | Building orchestral percussion, urgent strings and brass | | Siege Engine arrival | Heavy industrial percussion and low brass | | Siege Engine phases | Escalating boss
- **Prompt:** Mysterious cinematic exploration music, a second signal in Aetherion — the First Seal Front, glassy synth textures, low strings, slow, curious, loopable

## Mission 110 — The Place of Withdrawal

### the_place_of_withdrawal — The Place of Withdrawal
- **File:** `godot-world-fracture/audio/score/m110/the_place_of_withdrawal.ogg`
- **Direction (your script):** | Scene | Music | ||| | Settlement arrival | Lonely piano and distant atmospheric strings | | Regent’s personal records | Reflective orchestral theme | | Credential Hunter assault | Heavy percussion and distorted regency motif | | Collector introduction | Mechanical brass and low strings | | Final boss phase | Full orchestral escalation | | Custody revelation | Quiet strings and unresolved ancient
- **Prompt:** Mysterious cinematic exploration music, the place of withdrawal in Farther Reach — The Place of Withdrawal, glassy synth textures, low strings, slow, curious, loopable

### follow_the_regent_s_personal — Follow the Regent’s Personal Trail
- **File:** `godot-world-fracture/audio/score/m110/follow_the_regent_s_personal.ogg`
- **Direction (your script):** | Scene | Music | ||| | Settlement arrival | Lonely piano and distant atmospheric strings | | Regent’s personal records | Reflective orchestral theme | | Credential Hunter assault | Heavy percussion and distorted regency motif | | Collector introduction | Mechanical brass and low strings | | Final boss phase | Full orchestral escalation | | Custody revelation | Quiet strings and unresolved ancient
- **Prompt:** Cinematic tension, follow the regent’s personal trail in Farther Reach — The Place of Withdrawal, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### recover_the_departure_record — Recover the Departure Records
- **File:** `godot-world-fracture/audio/score/m110/recover_the_departure_record.ogg`
- **Direction (your script):** | Scene | Music | ||| | Settlement arrival | Lonely piano and distant atmospheric strings | | Regent’s personal records | Reflective orchestral theme | | Credential Hunter assault | Heavy percussion and distorted regency motif | | Collector introduction | Mechanical brass and low strings | | Final boss phase | Full orchestral escalation | | Custody revelation | Quiet strings and unresolved ancient
- **Prompt:** Mysterious cinematic exploration music, recover the departure records in Farther Reach — The Place of Withdrawal, glassy synth textures, low strings, slow, curious, loopable

### descend_into_the_withdrawal — Descend Into the Withdrawal Shelter
- **File:** `godot-world-fracture/audio/score/m110/descend_into_the_withdrawal.ogg`
- **Direction (your script):** | Scene | Music | ||| | Settlement arrival | Lonely piano and distant atmospheric strings | | Regent’s personal records | Reflective orchestral theme | | Credential Hunter assault | Heavy percussion and distorted regency motif | | Collector introduction | Mechanical brass and low strings | | Final boss phase | Full orchestral escalation | | Custody revelation | Quiet strings and unresolved ancient
- **Prompt:** Cinematic tension, descend into the withdrawal shelter in Farther Reach — The Place of Withdrawal, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### the_credential_collector — The Credential Collector
- **File:** `godot-world-fracture/audio/score/m110/the_credential_collector.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music | ||| | Settlement arrival | Lonely piano and distant atmospheric strings | | Regent’s personal records | Reflective orchestral theme | | Credential Hunter assault | Heavy percussion and distorted regency motif | | Collector introduction | Mechanical brass and low strings | | Final boss phase | Full orchestral escalation | | Custody revelation | Quiet strings and unresolved ancient
- **Prompt:** Epic cinematic boss battle music, the credential collector in Farther Reach — The Place of Withdrawal, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### major_discovery — Major Discovery
- **File:** `godot-world-fracture/audio/score/m110/major_discovery.ogg`
- **Direction (your script):** | Scene | Music | ||| | Settlement arrival | Lonely piano and distant atmospheric strings | | Regent’s personal records | Reflective orchestral theme | | Credential Hunter assault | Heavy percussion and distorted regency motif | | Collector introduction | Mechanical brass and low strings | | Final boss phase | Full orchestral escalation | | Custody revelation | Quiet strings and unresolved ancient
- **Prompt:** Mysterious cinematic exploration music, major discovery in Farther Reach — The Place of Withdrawal, glassy synth textures, low strings, slow, curious, loopable

## Mission 111 — The Chamber of Custody

### the_chamber_of_custody — The Chamber of Custody
- **File:** `godot-world-fracture/audio/score/m111/the_chamber_of_custody.ogg`
- **Direction (your script):** | Scene | Music | ||| | Prison arrival | Low strings and distant metallic ambience | | Regent testimony | Restrained piano and mournful orchestration | | First Keeper exchange | Emotional counterpoint between Keeper and Regent themes | | Custody Executor | Heavy cinematic percussion and brass | | Final objection recovery | Silence followed by the First Keeper motif | | Final Station discovery | Ex
- **Prompt:** Mysterious cinematic exploration music, the chamber of custody in Farther Reach — The Chamber of Custody, glassy synth textures, low strings, slow, curious, loopable

### search_the_custody_records — Search the Custody Records
- **File:** `godot-world-fracture/audio/score/m111/search_the_custody_records.ogg`
- **Direction (your script):** | Scene | Music | ||| | Prison arrival | Low strings and distant metallic ambience | | Regent testimony | Restrained piano and mournful orchestration | | First Keeper exchange | Emotional counterpoint between Keeper and Regent themes | | Custody Executor | Heavy cinematic percussion and brass | | Final objection recovery | Silence followed by the First Keeper motif | | Final Station discovery | Ex
- **Prompt:** Mysterious cinematic exploration music, search the custody records in Farther Reach — The Chamber of Custody, glassy synth textures, low strings, slow, curious, loopable

### locate_the_regent — Locate the Regent
- **File:** `godot-world-fracture/audio/score/m111/locate_the_regent.ogg`
- **Direction (your script):** | Scene | Music | ||| | Prison arrival | Low strings and distant metallic ambience | | Regent testimony | Restrained piano and mournful orchestration | | First Keeper exchange | Emotional counterpoint between Keeper and Regent themes | | Custody Executor | Heavy cinematic percussion and brass | | Final objection recovery | Silence followed by the First Keeper motif | | Final Station discovery | Ex
- **Prompt:** Mysterious cinematic exploration music, locate the regent in Farther Reach — The Chamber of Custody, glassy synth textures, low strings, slow, curious, loopable

### recover_the_first_keeper_s_f — Recover the First Keeper’s Final Objection
- **File:** `godot-world-fracture/audio/score/m111/recover_the_first_keeper_s_f.ogg`
- **Direction (your script):** | Scene | Music | ||| | Prison arrival | Low strings and distant metallic ambience | | Regent testimony | Restrained piano and mournful orchestration | | First Keeper exchange | Emotional counterpoint between Keeper and Regent themes | | Custody Executor | Heavy cinematic percussion and brass | | Final objection recovery | Silence followed by the First Keeper motif | | Final Station discovery | Ex
- **Prompt:** Mysterious cinematic exploration music, recover the first keeper’s final objection in Farther Reach — The Chamber of Custody, glassy synth textures, low strings, slow, curious, loopable

### the_custody_executor — The Custody Executor
- **File:** `godot-world-fracture/audio/score/m111/the_custody_executor.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music | ||| | Prison arrival | Low strings and distant metallic ambience | | Regent testimony | Restrained piano and mournful orchestration | | First Keeper exchange | Emotional counterpoint between Keeper and Regent themes | | Custody Executor | Heavy cinematic percussion and brass | | Final objection recovery | Silence followed by the First Keeper motif | | Final Station discovery | Ex
- **Prompt:** Epic cinematic boss battle music, the custody executor in Farther Reach — The Chamber of Custody, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### major_revelation — Major Revelation
- **File:** `godot-world-fracture/audio/score/m111/major_revelation.ogg`
- **Direction (your script):** | Scene | Music | ||| | Prison arrival | Low strings and distant metallic ambience | | Regent testimony | Restrained piano and mournful orchestration | | First Keeper exchange | Emotional counterpoint between Keeper and Regent themes | | Custody Executor | Heavy cinematic percussion and brass | | Final objection recovery | Silence followed by the First Keeper motif | | Final Station discovery | Ex
- **Prompt:** Mysterious cinematic exploration music, major revelation in Farther Reach — The Chamber of Custody, glassy synth textures, low strings, slow, curious, loopable

## Mission 112 — The First Keeper

### the_first_keeper — The First Keeper
- **File:** `godot-world-fracture/audio/score/m112/the_first_keeper.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Final Station arrival | Monumental strings, choir and ancient Keeper motif | | Succession restoration | Slowly building orchestral tension | | Unknown authority reveal | Deep brass and distorted regency theme | | Continuance Sovereign introduction | Full orchestral power and heavy percussion | | Phase 2 — Boundary breaks | Rapid strings, hybrid electronics and esc
- **Prompt:** Mysterious cinematic exploration music, the first keeper in Farther Reach — The First Keeper’s Final Station, glassy synth textures, low strings, slow, curious, loopable

### restore_the_succession_recor — Restore the Succession Record
- **File:** `godot-world-fracture/audio/score/m112/restore_the_succession_recor.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Final Station arrival | Monumental strings, choir and ancient Keeper motif | | Succession restoration | Slowly building orchestral tension | | Unknown authority reveal | Deep brass and distorted regency theme | | Continuance Sovereign introduction | Full orchestral power and heavy percussion | | Phase 2 — Boundary breaks | Rapid strings, hybrid electronics and esc
- **Prompt:** Mysterious cinematic exploration music, restore the succession record in Farther Reach — The First Keeper’s Final Station, glassy synth textures, low strings, slow, curious, loopable

### investigate_the_unfinished_s — Investigate the Unfinished Succession
- **File:** `godot-world-fracture/audio/score/m112/investigate_the_unfinished_s.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Final Station arrival | Monumental strings, choir and ancient Keeper motif | | Succession restoration | Slowly building orchestral tension | | Unknown authority reveal | Deep brass and distorted regency theme | | Continuance Sovereign introduction | Full orchestral power and heavy percussion | | Phase 2 — Boundary breaks | Rapid strings, hybrid electronics and esc
- **Prompt:** Mysterious cinematic exploration music, investigate the unfinished succession in Farther Reach — The First Keeper’s Final Station, glassy synth textures, low strings, slow, curious, loopable

### defend_the_final_station — Defend the Final Station
- **File:** `godot-world-fracture/audio/score/m112/defend_the_final_station.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Final Station arrival | Monumental strings, choir and ancient Keeper motif | | Succession restoration | Slowly building orchestral tension | | Unknown authority reveal | Deep brass and distorted regency theme | | Continuance Sovereign introduction | Full orchestral power and heavy percussion | | Phase 2 — Boundary breaks | Rapid strings, hybrid electronics and esc
- **Prompt:** Driving hybrid orchestral combat music, defend the final station in Farther Reach — The First Keeper’s Final Station, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_authority_reveals_itself — The Authority Reveals Itself
- **File:** `godot-world-fracture/audio/score/m112/the_authority_reveals_itself.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Final Station arrival | Monumental strings, choir and ancient Keeper motif | | Succession restoration | Slowly building orchestral tension | | Unknown authority reveal | Deep brass and distorted regency theme | | Continuance Sovereign introduction | Full orchestral power and heavy percussion | | Phase 2 — Boundary breaks | Rapid strings, hybrid electronics and esc
- **Prompt:** Mysterious cinematic exploration music, the authority reveals itself in Farther Reach — The First Keeper’s Final Station, glassy synth textures, low strings, slow, curious, loopable

## Mission 113 — The Dominion's Edge

### the_dominion_s_edge — The Dominion's Edge
- **File:** `godot-world-fracture/audio/score/m113/the_dominion_s_edge.ogg`
- **Direction (your script):** | Scene | Music | ||| | Dominion approach | Expansive orchestral strings with unfamiliar regional percussion | | Frontier crossing | Restrained tension and distant choir | | Settlement defense | Main campaign war theme with Dominion percussion | | Representative dialogue | Sparse strings and a new threenote motif | | Dominion Breaker | Heavy brass, drums and mechanical rhythm | | Unnamed Assembly 
- **Prompt:** Mysterious cinematic exploration music, the dominion's edge in Farther Reach — Dominion Frontier, glassy synth textures, low strings, slow, curious, loopable

### cross_the_frontier — Cross the Frontier
- **File:** `godot-world-fracture/audio/score/m113/cross_the_frontier.ogg`
- **Direction (your script):** | Scene | Music | ||| | Dominion approach | Expansive orchestral strings with unfamiliar regional percussion | | Frontier crossing | Restrained tension and distant choir | | Settlement defense | Main campaign war theme with Dominion percussion | | Representative dialogue | Sparse strings and a new threenote motif | | Dominion Breaker | Heavy brass, drums and mechanical rhythm | | Unnamed Assembly 
- **Prompt:** Cinematic tension, cross the frontier in Farther Reach — Dominion Frontier, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### defend_the_settlement_entran — Defend the Settlement Entrance
- **File:** `godot-world-fracture/audio/score/m113/defend_the_settlement_entran.ogg`
- **Direction (your script):** | Scene | Music | ||| | Dominion approach | Expansive orchestral strings with unfamiliar regional percussion | | Frontier crossing | Restrained tension and distant choir | | Settlement defense | Main campaign war theme with Dominion percussion | | Representative dialogue | Sparse strings and a new threenote motif | | Dominion Breaker | Heavy brass, drums and mechanical rhythm | | Unnamed Assembly 
- **Prompt:** Driving hybrid orchestral combat music, defend the settlement entrance in Farther Reach — Dominion Frontier, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### meet_the_dominion_s_represen — Meet the Dominion's Representative
- **File:** `godot-world-fracture/audio/score/m113/meet_the_dominion_s_represen.ogg`
- **Direction (your script):** | Scene | Music | ||| | Dominion approach | Expansive orchestral strings with unfamiliar regional percussion | | Frontier crossing | Restrained tension and distant choir | | Settlement defense | Main campaign war theme with Dominion percussion | | Representative dialogue | Sparse strings and a new threenote motif | | Dominion Breaker | Heavy brass, drums and mechanical rhythm | | Unnamed Assembly 
- **Prompt:** Mysterious cinematic exploration music, meet the dominion's representative in Farther Reach — Dominion Frontier, glassy synth textures, low strings, slow, curious, loopable

### recover_the_frontier_inciden — Recover the Frontier Incident Record
- **File:** `godot-world-fracture/audio/score/m113/recover_the_frontier_inciden.ogg`
- **Direction (your script):** | Scene | Music | ||| | Dominion approach | Expansive orchestral strings with unfamiliar regional percussion | | Frontier crossing | Restrained tension and distant choir | | Settlement defense | Main campaign war theme with Dominion percussion | | Representative dialogue | Sparse strings and a new threenote motif | | Dominion Breaker | Heavy brass, drums and mechanical rhythm | | Unnamed Assembly 
- **Prompt:** Mysterious cinematic exploration music, recover the frontier incident record in Farther Reach — Dominion Frontier, glassy synth textures, low strings, slow, curious, loopable

### the_dominion_breaker — The Dominion Breaker
- **File:** `godot-world-fracture/audio/score/m113/the_dominion_breaker.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music | ||| | Dominion approach | Expansive orchestral strings with unfamiliar regional percussion | | Frontier crossing | Restrained tension and distant choir | | Settlement defense | Main campaign war theme with Dominion percussion | | Representative dialogue | Sparse strings and a new threenote motif | | Dominion Breaker | Heavy brass, drums and mechanical rhythm | | Unnamed Assembly 
- **Prompt:** Epic cinematic boss battle music, the dominion breaker in Farther Reach — Dominion Frontier, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_dominion_s_edge_aftermat — The Dominion's Edge: Aftermath
- **File:** `godot-world-fracture/audio/score/m113/the_dominion_s_edge_aftermat.ogg`
- **Direction (your script):** | Scene | Music | ||| | Dominion approach | Expansive orchestral strings with unfamiliar regional percussion | | Frontier crossing | Restrained tension and distant choir | | Settlement defense | Main campaign war theme with Dominion percussion | | Representative dialogue | Sparse strings and a new threenote motif | | Dominion Breaker | Heavy brass, drums and mechanical rhythm | | Unnamed Assembly 
- **Prompt:** Mysterious cinematic exploration music, the dominion's edge: aftermath in Farther Reach — Dominion Frontier, glassy synth textures, low strings, slow, curious, loopable

## Mission 114 — The Names We Abandoned

### the_names_we_abandoned — The Names We Abandoned
- **File:** `godot-world-fracture/audio/score/m114/the_names_we_abandoned.ogg`
- **Direction (your script):** | Scene | Music | ||| | Residential quarter | Warm strings and restrained regional percussion | | Identity stations | Sparse piano and subtle electronic pulses | | Archive infiltration | Low strings and rhythmic ticking percussion | | Archive defense | Urgent orchestral action theme | | Namekeeper | Distorted vocal textures and heavy percussion | | Sixthposition discovery | Sixnote sequence, with 
- **Prompt:** Mysterious cinematic exploration music, the names we abandoned in Dominion — The Nameless Quarter, glassy synth textures, low strings, slow, curious, loopable

### investigate_the_identity_sta — Investigate the Identity Stations
- **File:** `godot-world-fracture/audio/score/m114/investigate_the_identity_sta.ogg`
- **Direction (your script):** | Scene | Music | ||| | Residential quarter | Warm strings and restrained regional percussion | | Identity stations | Sparse piano and subtle electronic pulses | | Archive infiltration | Low strings and rhythmic ticking percussion | | Archive defense | Urgent orchestral action theme | | Namekeeper | Distorted vocal textures and heavy percussion | | Sixthposition discovery | Sixnote sequence, with 
- **Prompt:** Mysterious cinematic exploration music, investigate the identity stations in Dominion — The Nameless Quarter, glassy synth textures, low strings, slow, curious, loopable

### help_recover_the_community_a — Help Recover the Community Archive
- **File:** `godot-world-fracture/audio/score/m114/help_recover_the_community_a.ogg`
- **Direction (your script):** | Scene | Music | ||| | Residential quarter | Warm strings and restrained regional percussion | | Identity stations | Sparse piano and subtle electronic pulses | | Archive infiltration | Low strings and rhythmic ticking percussion | | Archive defense | Urgent orchestral action theme | | Namekeeper | Distorted vocal textures and heavy percussion | | Sixthposition discovery | Sixnote sequence, with 
- **Prompt:** Mysterious cinematic exploration music, help recover the community archive in Dominion — The Nameless Quarter, glassy synth textures, low strings, slow, curious, loopable

### defend_the_archive_keepers — Defend the Archive Keepers
- **File:** `godot-world-fracture/audio/score/m114/defend_the_archive_keepers.ogg`
- **Direction (your script):** | Scene | Music | ||| | Residential quarter | Warm strings and restrained regional percussion | | Identity stations | Sparse piano and subtle electronic pulses | | Archive infiltration | Low strings and rhythmic ticking percussion | | Archive defense | Urgent orchestral action theme | | Namekeeper | Distorted vocal textures and heavy percussion | | Sixthposition discovery | Sixnote sequence, with 
- **Prompt:** Driving hybrid orchestral combat music, defend the archive keepers in Dominion — The Nameless Quarter, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### reconstruct_the_removal_deci — Reconstruct the Removal Decision
- **File:** `godot-world-fracture/audio/score/m114/reconstruct_the_removal_deci.ogg`
- **Direction (your script):** | Scene | Music | ||| | Residential quarter | Warm strings and restrained regional percussion | | Identity stations | Sparse piano and subtle electronic pulses | | Archive infiltration | Low strings and rhythmic ticking percussion | | Archive defense | Urgent orchestral action theme | | Namekeeper | Distorted vocal textures and heavy percussion | | Sixthposition discovery | Sixnote sequence, with 
- **Prompt:** Mysterious cinematic exploration music, reconstruct the removal decision in Dominion — The Nameless Quarter, glassy synth textures, low strings, slow, curious, loopable

### the_namekeeper — The Namekeeper
- **File:** `godot-world-fracture/audio/score/m114/the_namekeeper.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music | ||| | Residential quarter | Warm strings and restrained regional percussion | | Identity stations | Sparse piano and subtle electronic pulses | | Archive infiltration | Low strings and rhythmic ticking percussion | | Archive defense | Urgent orchestral action theme | | Namekeeper | Distorted vocal textures and heavy percussion | | Sixthposition discovery | Sixnote sequence, with 
- **Prompt:** Epic cinematic boss battle music, the namekeeper in Dominion — The Nameless Quarter, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_names_we_abandoned_after — The Names We Abandoned: Aftermath
- **File:** `godot-world-fracture/audio/score/m114/the_names_we_abandoned_after.ogg`
- **Direction (your script):** | Scene | Music | ||| | Residential quarter | Warm strings and restrained regional percussion | | Identity stations | Sparse piano and subtle electronic pulses | | Archive infiltration | Low strings and rhythmic ticking percussion | | Archive defense | Urgent orchestral action theme | | Namekeeper | Distorted vocal textures and heavy percussion | | Sixthposition discovery | Sixnote sequence, with 
- **Prompt:** Mysterious cinematic exploration music, the names we abandoned: aftermath in Dominion — The Nameless Quarter, glassy synth textures, low strings, slow, curious, loopable

## Mission 115 — The Unnamed Assembly

### the_unnamed_assembly — The Unnamed Assembly
- **File:** `godot-world-fracture/audio/score/m115/the_unnamed_assembly.ogg`
- **Direction (your script):** | Scene | Music | ||| | Assembly chamber opening | Monumental ancient choir and low strings | | Five positions restoration | Fivenote motif, each position adding a distinct orchestral layer | | Sixth position activation | Complete sixnote sequence, final note sustained but unresolved | | Assembly Arbiter introduction | Heavy brass and ceremonial percussion | | Boss phase transitions | Dynamic orch
- **Prompt:** Mysterious cinematic exploration music, the unnamed assembly in Dominion — The Unnamed Assembly, glassy synth textures, low strings, slow, curious, loopable

### activate_the_five_known_posi — Activate the Five Known Positions
- **File:** `godot-world-fracture/audio/score/m115/activate_the_five_known_posi.ogg`
- **Direction (your script):** | Scene | Music | ||| | Assembly chamber opening | Monumental ancient choir and low strings | | Five positions restoration | Fivenote motif, each position adding a distinct orchestral layer | | Sixth position activation | Complete sixnote sequence, final note sustained but unresolved | | Assembly Arbiter introduction | Heavy brass and ceremonial percussion | | Boss phase transitions | Dynamic orch
- **Prompt:** Mysterious cinematic exploration music, activate the five known positions in Dominion — The Unnamed Assembly, glassy synth textures, low strings, slow, curious, loopable

### restore_the_sixth_position — Restore the Sixth Position
- **File:** `godot-world-fracture/audio/score/m115/restore_the_sixth_position.ogg`
- **Direction (your script):** | Scene | Music | ||| | Assembly chamber opening | Monumental ancient choir and low strings | | Five positions restoration | Fivenote motif, each position adding a distinct orchestral layer | | Sixth position activation | Complete sixnote sequence, final note sustained but unresolved | | Assembly Arbiter introduction | Heavy brass and ceremonial percussion | | Boss phase transitions | Dynamic orch
- **Prompt:** Mysterious cinematic exploration music, restore the sixth position in Dominion — The Unnamed Assembly, glassy synth textures, low strings, slow, curious, loopable

### recover_the_withheld_stateme — Recover the Withheld Statement
- **File:** `godot-world-fracture/audio/score/m115/recover_the_withheld_stateme.ogg`
- **Direction (your script):** | Scene | Music | ||| | Assembly chamber opening | Monumental ancient choir and low strings | | Five positions restoration | Fivenote motif, each position adding a distinct orchestral layer | | Sixth position activation | Complete sixnote sequence, final note sustained but unresolved | | Assembly Arbiter introduction | Heavy brass and ceremonial percussion | | Boss phase transitions | Dynamic orch
- **Prompt:** Mysterious cinematic exploration music, recover the withheld statement in Dominion — The Unnamed Assembly, glassy synth textures, low strings, slow, curious, loopable

### survive_the_assembly_defense — Survive the Assembly Defense
- **File:** `godot-world-fracture/audio/score/m115/survive_the_assembly_defense.ogg`
- **Direction (your script):** | Scene | Music | ||| | Assembly chamber opening | Monumental ancient choir and low strings | | Five positions restoration | Fivenote motif, each position adding a distinct orchestral layer | | Sixth position activation | Complete sixnote sequence, final note sustained but unresolved | | Assembly Arbiter introduction | Heavy brass and ceremonial percussion | | Boss phase transitions | Dynamic orch
- **Prompt:** Driving hybrid orchestral combat music, survive the assembly defense in Dominion — The Unnamed Assembly, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_assembly_arbiter — The Assembly Arbiter
- **File:** `godot-world-fracture/audio/score/m115/the_assembly_arbiter.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music | ||| | Assembly chamber opening | Monumental ancient choir and low strings | | Five positions restoration | Fivenote motif, each position adding a distinct orchestral layer | | Sixth position activation | Complete sixnote sequence, final note sustained but unresolved | | Assembly Arbiter introduction | Heavy brass and ceremonial percussion | | Boss phase transitions | Dynamic orch
- **Prompt:** Epic cinematic boss battle music, the assembly arbiter in Dominion — The Unnamed Assembly, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_record_that_survived — The Record that Survived
- **File:** `godot-world-fracture/audio/score/m115/the_record_that_survived.ogg`
- **Direction (your script):** | Scene | Music | ||| | Assembly chamber opening | Monumental ancient choir and low strings | | Five positions restoration | Fivenote motif, each position adding a distinct orchestral layer | | Sixth position activation | Complete sixnote sequence, final note sustained but unresolved | | Assembly Arbiter introduction | Heavy brass and ceremonial percussion | | Boss phase transitions | Dynamic orch
- **Prompt:** Mysterious cinematic exploration music, the record that survived in Dominion — The Unnamed Assembly, glassy synth textures, low strings, slow, curious, loopable

## Mission 116 — The Null Expanse

### null_expanse_departure — Departure
- **File:** `godot-world-fracture/audio/score/m116/null_expanse_departure.ogg`
- **Direction (your script):** Opening: Vast cinematic orchestral score with low strings and distant brass. Expanse traversal: Atmospheric strings, restrained percussion and environmental sound design. The score should create scale and isolation without becoming repetitive. Settlement discovery: Emotional orchestral theme with restrained piano and strings. Null Reaver combat: Aggressive hybrid percussion and distorted electroni
- **Prompt:** Mysterious cinematic exploration music, departure in The Null Expanse — beyond Dominion territory, glassy synth textures, low strings, slow, curious, loopable

### crossing_null — Crossing the Boundary
- **File:** `godot-world-fracture/audio/score/m116/crossing_null.ogg`
- **Direction (your script):** Opening: Vast cinematic orchestral score with low strings and distant brass. Expanse traversal: Atmospheric strings, restrained percussion and environmental sound design. The score should create scale and isolation without becoming repetitive. Settlement discovery: Emotional orchestral theme with restrained piano and strings. Null Reaver combat: Aggressive hybrid percussion and distorted electroni
- **Prompt:** Cinematic tension, crossing the boundary in The Null Expanse — beyond Dominion territory, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### settlement_disappeared — The Settlement That Disappeared
- **File:** `godot-world-fracture/audio/score/m116/settlement_disappeared.ogg`
- **Direction (your script):** Opening: Vast cinematic orchestral score with low strings and distant brass. Expanse traversal: Atmospheric strings, restrained percussion and environmental sound design. The score should create scale and isolation without becoming repetitive. Settlement discovery: Emotional orchestral theme with restrained piano and strings. Null Reaver combat: Aggressive hybrid percussion and distorted electroni
- **Prompt:** Mysterious cinematic exploration music, the settlement that disappeared in The Null Expanse — beyond Dominion territory, glassy synth textures, low strings, slow, curious, loopable

### expanse_patrol — The Expanse Patrol
- **File:** `godot-world-fracture/audio/score/m116/expanse_patrol.ogg`
- **Direction (your script):** Opening: Vast cinematic orchestral score with low strings and distant brass. Expanse traversal: Atmospheric strings, restrained percussion and environmental sound design. The score should create scale and isolation without becoming repetitive. Settlement discovery: Emotional orchestral theme with restrained piano and strings. Null Reaver combat: Aggressive hybrid percussion and distorted electroni
- **Prompt:** Driving hybrid orchestral combat music, the expanse patrol in The Null Expanse — beyond Dominion territory, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### road_beneath_road — The Road Beneath the Road
- **File:** `godot-world-fracture/audio/score/m116/road_beneath_road.ogg`
- **Direction (your script):** Opening: Vast cinematic orchestral score with low strings and distant brass. Expanse traversal: Atmospheric strings, restrained percussion and environmental sound design. The score should create scale and isolation without becoming repetitive. Settlement discovery: Emotional orchestral theme with restrained piano and strings. Null Reaver combat: Aggressive hybrid percussion and distorted electroni
- **Prompt:** Mysterious cinematic exploration music, the road beneath the road in The Null Expanse — beyond Dominion territory, glassy synth textures, low strings, slow, curious, loopable

### null_warden — The Null Warden
- **File:** `godot-world-fracture/audio/score/m116/null_warden.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** Opening: Vast cinematic orchestral score with low strings and distant brass. Expanse traversal: Atmospheric strings, restrained percussion and environmental sound design. The score should create scale and isolation without becoming repetitive. Settlement discovery: Emotional orchestral theme with restrained piano and strings. Null Reaver combat: Aggressive hybrid percussion and distorted electroni
- **Prompt:** Epic cinematic boss battle music, the null warden in The Null Expanse — beyond Dominion territory, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### signal_beneath_silence — The Signal Beneath the Silence
- **File:** `godot-world-fracture/audio/score/m116/signal_beneath_silence.ogg`
- **Direction (your script):** Opening: Vast cinematic orchestral score with low strings and distant brass. Expanse traversal: Atmospheric strings, restrained percussion and environmental sound design. The score should create scale and isolation without becoming repetitive. Settlement discovery: Emotional orchestral theme with restrained piano and strings. Null Reaver combat: Aggressive hybrid percussion and distorted electroni
- **Prompt:** Dark minimal cinematic cue, the signal beneath the silence in The Null Expanse — beyond Dominion territory, low drone, distant brass, near silence, slow, ominous, loopable

## Mission 117 — The City Without Records

### city_without_name — A City Without a Name
- **File:** `godot-world-fracture/audio/score/m117/city_without_name.ogg`
- **Direction (your script):** City introduction: A warm orchestral and ambient hybrid theme, with human musical elements and restrained futuristic textures. Market exploration: Subtle regional instruments, environmental sound and a lively city ambience. Civic gathering: Intimate strings and piano with a restrained version of the sixthposition motif. Citywide attack: Dynamic orchestral combat score with heavy percussion and rap
- **Prompt:** Mysterious cinematic exploration music, a city without a name in The city without records, glassy synth textures, low strings, slow, curious, loopable

### entering_city — Entering the City
- **File:** `godot-world-fracture/audio/score/m117/entering_city.ogg`
- **Direction (your script):** City introduction: A warm orchestral and ambient hybrid theme, with human musical elements and restrained futuristic textures. Market exploration: Subtle regional instruments, environmental sound and a lively city ambience. Civic gathering: Intimate strings and piano with a restrained version of the sixthposition motif. Citywide attack: Dynamic orchestral combat score with heavy percussion and rap
- **Prompt:** Cinematic tension, entering the city in The city without records, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### civic_gathering — The Civic Gathering
- **File:** `godot-world-fracture/audio/score/m117/civic_gathering.ogg`
- **Direction (your script):** City introduction: A warm orchestral and ambient hybrid theme, with human musical elements and restrained futuristic textures. Market exploration: Subtle regional instruments, environmental sound and a lively city ambience. Civic gathering: Intimate strings and piano with a restrained version of the sixthposition motif. Citywide attack: Dynamic orchestral combat score with heavy percussion and rap
- **Prompt:** Mysterious cinematic exploration music, the civic gathering in The city without records, glassy synth textures, low strings, slow, curious, loopable

### stolen_records — The Stolen Identity Records
- **File:** `godot-world-fracture/audio/score/m117/stolen_records.ogg`
- **Direction (your script):** City introduction: A warm orchestral and ambient hybrid theme, with human musical elements and restrained futuristic textures. Market exploration: Subtle regional instruments, environmental sound and a lively city ambience. Civic gathering: Intimate strings and piano with a restrained version of the sixthposition motif. Citywide attack: Dynamic orchestral combat score with heavy percussion and rap
- **Prompt:** Driving hybrid orchestral combat music, the stolen identity records in The city without records, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### identity_collector — The Identity Collector
- **File:** `godot-world-fracture/audio/score/m117/identity_collector.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** City introduction: A warm orchestral and ambient hybrid theme, with human musical elements and restrained futuristic textures. Market exploration: Subtle regional instruments, environmental sound and a lively city ambience. Civic gathering: Intimate strings and piano with a restrained version of the sixthposition motif. Citywide attack: Dynamic orchestral combat score with heavy percussion and rap
- **Prompt:** Epic cinematic boss battle music, the identity collector in The city without records, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### truth_of_city — The Truth of the City
- **File:** `godot-world-fracture/audio/score/m117/truth_of_city.ogg`
- **Direction (your script):** City introduction: A warm orchestral and ambient hybrid theme, with human musical elements and restrained futuristic textures. Market exploration: Subtle regional instruments, environmental sound and a lively city ambience. Civic gathering: Intimate strings and piano with a restrained version of the sixthposition motif. Citywide attack: Dynamic orchestral combat score with heavy percussion and rap
- **Prompt:** Mysterious cinematic exploration music, the truth of the city in The city without records, glassy synth textures, low strings, slow, curious, loopable

### promise_to_remember — A Promise to Remember
- **File:** `godot-world-fracture/audio/score/m117/promise_to_remember.ogg`
- **Direction (your script):** City introduction: A warm orchestral and ambient hybrid theme, with human musical elements and restrained futuristic textures. Market exploration: Subtle regional instruments, environmental sound and a lively city ambience. Civic gathering: Intimate strings and piano with a restrained version of the sixthposition motif. Citywide attack: Dynamic orchestral combat score with heavy percussion and rap
- **Prompt:** Mysterious cinematic exploration music, a promise to remember in The city without records, glassy synth textures, low strings, slow, curious, loopable

## Mission 118 — The Memory Keepers

### people_who_remember — The People Who Remember
- **File:** `godot-world-fracture/audio/score/m118/people_who_remember.ogg`
- **Direction (your script):** Archive introduction: Restrained orchestral strings, piano and subtle atmospheric layers. The ancient fivenote motif should be recognizable but incomplete. First assembly memory: A solemn orchestral arrangement. Each of the six positions has a distinct musical layer; the sixth note remains unresolved. Broken chronology puzzle: Quiet, investigative sound design with subtle rhythmic pulses that resp
- **Prompt:** Mysterious cinematic exploration music, the people who remember in The city's archive of living memories, glassy synth textures, low strings, slow, curious, loopable

### living_memories — The Archive of Living Memories
- **File:** `godot-world-fracture/audio/score/m118/living_memories.ogg`
- **Direction (your script):** Archive introduction: Restrained orchestral strings, piano and subtle atmospheric layers. The ancient fivenote motif should be recognizable but incomplete. First assembly memory: A solemn orchestral arrangement. Each of the six positions has a distinct musical layer; the sixth note remains unresolved. Broken chronology puzzle: Quiet, investigative sound design with subtle rhythmic pulses that resp
- **Prompt:** Mysterious cinematic exploration music, the archive of living memories in The city's archive of living memories, glassy synth textures, low strings, slow, curious, loopable

### broken_chronology — The Memory That Does Not Belong
- **File:** `godot-world-fracture/audio/score/m118/broken_chronology.ogg`
- **Direction (your script):** Archive introduction: Restrained orchestral strings, piano and subtle atmospheric layers. The ancient fivenote motif should be recognizable but incomplete. First assembly memory: A solemn orchestral arrangement. Each of the six positions has a distinct musical layer; the sixth note remains unresolved. Broken chronology puzzle: Quiet, investigative sound design with subtle rhythmic pulses that resp
- **Prompt:** Mysterious cinematic exploration music, the memory that does not belong in The city's archive of living memories, glassy synth textures, low strings, slow, curious, loopable

### archive_breach — The Archive Breach
- **File:** `godot-world-fracture/audio/score/m118/archive_breach.ogg`
- **Direction (your script):** Archive introduction: Restrained orchestral strings, piano and subtle atmospheric layers. The ancient fivenote motif should be recognizable but incomplete. First assembly memory: A solemn orchestral arrangement. Each of the six positions has a distinct musical layer; the sixth note remains unresolved. Broken chronology puzzle: Quiet, investigative sound design with subtle rhythmic pulses that resp
- **Prompt:** Driving hybrid orchestral combat music, the archive breach in The city's archive of living memories, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### archive_executioner — The Archive Executioner
- **File:** `godot-world-fracture/audio/score/m118/archive_executioner.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** Archive introduction: Restrained orchestral strings, piano and subtle atmospheric layers. The ancient fivenote motif should be recognizable but incomplete. First assembly memory: A solemn orchestral arrangement. Each of the six positions has a distinct musical layer; the sixth note remains unresolved. Broken chronology puzzle: Quiet, investigative sound design with subtle rhythmic pulses that resp
- **Prompt:** Epic cinematic boss battle music, the archive executioner in The city's archive of living memories, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### sixth_message — The Sixth Participant's Message
- **File:** `godot-world-fracture/audio/score/m118/sixth_message.ogg`
- **Direction (your script):** Archive introduction: Restrained orchestral strings, piano and subtle atmospheric layers. The ancient fivenote motif should be recognizable but incomplete. First assembly memory: A solemn orchestral arrangement. Each of the six positions has a distinct musical layer; the sixth note remains unresolved. Broken chronology puzzle: Quiet, investigative sound design with subtle rhythmic pulses that resp
- **Prompt:** Mysterious cinematic exploration music, the sixth participant's message in The city's archive of living memories, glassy synth textures, low strings, slow, curious, loopable

### regents_warning — The Regent's Warning
- **File:** `godot-world-fracture/audio/score/m118/regents_warning.ogg`
- **Direction (your script):** Archive introduction: Restrained orchestral strings, piano and subtle atmospheric layers. The ancient fivenote motif should be recognizable but incomplete. First assembly memory: A solemn orchestral arrangement. Each of the six positions has a distinct musical layer; the sixth note remains unresolved. Broken chronology puzzle: Quiet, investigative sound design with subtle rhythmic pulses that resp
- **Prompt:** Dark minimal cinematic cue, the regent's warning in The city's archive of living memories, low drone, distant brass, near silence, slow, ominous, loopable

## Mission 119 — The Sixth Position

### six_positions_one — Six Positions, One Responsibility
- **File:** `godot-world-fracture/audio/score/m119/six_positions_one.ogg`
- **Direction (your script):** Central district arrival: Monumental orchestral music with brass, strings and restrained futuristic percussion. The Dominion's established fivenote motif should be present. Observatory exploration: A mysterious orchestral arrangement built around six musical layers. The sixth layer should sound separated from the other five. Constitutional reveal: Restrained strings and choir, gradually revealing 
- **Prompt:** Mysterious cinematic exploration music, six positions, one responsibility in The Dominion capital — the Observatory, glassy synth textures, low strings, slow, curious, loopable

### central_district — Through the Central District
- **File:** `godot-world-fracture/audio/score/m119/central_district.ogg`
- **Direction (your script):** Central district arrival: Monumental orchestral music with brass, strings and restrained futuristic percussion. The Dominion's established fivenote motif should be present. Observatory exploration: A mysterious orchestral arrangement built around six musical layers. The sixth layer should sound separated from the other five. Constitutional reveal: Restrained strings and choir, gradually revealing 
- **Prompt:** Cinematic tension, through the central district in The Dominion capital — the Observatory, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### six_channel_mechanism — The Six-Channel Mechanism
- **File:** `godot-world-fracture/audio/score/m119/six_channel_mechanism.ogg`
- **Direction (your script):** Central district arrival: Monumental orchestral music with brass, strings and restrained futuristic percussion. The Dominion's established fivenote motif should be present. Observatory exploration: A mysterious orchestral arrangement built around six musical layers. The sixth layer should sound separated from the other five. Constitutional reveal: Restrained strings and choir, gradually revealing 
- **Prompt:** Mysterious cinematic exploration music, the six-channel mechanism in The Dominion capital — the Observatory, glassy synth textures, low strings, slow, curious, loopable

### sixth_disappeared — Why the Sixth Position Disappeared
- **File:** `godot-world-fracture/audio/score/m119/sixth_disappeared.ogg`
- **Direction (your script):** Central district arrival: Monumental orchestral music with brass, strings and restrained futuristic percussion. The Dominion's established fivenote motif should be present. Observatory exploration: A mysterious orchestral arrangement built around six musical layers. The sixth layer should sound separated from the other five. Constitutional reveal: Restrained strings and choir, gradually revealing 
- **Prompt:** Mysterious cinematic exploration music, why the sixth position disappeared in The Dominion capital — the Observatory, glassy synth textures, low strings, slow, curious, loopable

### security_turns — Dominion Security Turns
- **File:** `godot-world-fracture/audio/score/m119/security_turns.ogg`
- **Direction (your script):** Central district arrival: Monumental orchestral music with brass, strings and restrained futuristic percussion. The Dominion's established fivenote motif should be present. Observatory exploration: A mysterious orchestral arrangement built around six musical layers. The sixth layer should sound separated from the other five. Constitutional reveal: Restrained strings and choir, gradually revealing 
- **Prompt:** Driving hybrid orchestral combat music, dominion security turns in The Dominion capital — the Observatory, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### sixfold_sentinel — The Sixfold Sentinel
- **File:** `godot-world-fracture/audio/score/m119/sixfold_sentinel.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** Central district arrival: Monumental orchestral music with brass, strings and restrained futuristic percussion. The Dominion's established fivenote motif should be present. Observatory exploration: A mysterious orchestral arrangement built around six musical layers. The sixth layer should sound separated from the other five. Constitutional reveal: Restrained strings and choir, gradually revealing 
- **Prompt:** Epic cinematic boss battle music, the sixfold sentinel in The Dominion capital — the Observatory, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### nameless_regent_119 — The Nameless Regent
- **File:** `godot-world-fracture/audio/score/m119/nameless_regent_119.ogg`
- **Direction (your script):** Central district arrival: Monumental orchestral music with brass, strings and restrained futuristic percussion. The Dominion's established fivenote motif should be present. Observatory exploration: A mysterious orchestral arrangement built around six musical layers. The sixth layer should sound separated from the other five. Constitutional reveal: Restrained strings and choir, gradually revealing 
- **Prompt:** Mysterious cinematic exploration music, the nameless regent in The Dominion capital — the Observatory, glassy synth textures, low strings, slow, curious, loopable

## Mission 12 — The Drowned Archive

### beneath_surface — Beneath the Surface
- **File:** `godot-world-fracture/audio/score/m12/beneath_surface.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Azure Isles arrival | Expansive cinematic strings, soft choir and ocean ambience | | Thalassia reveal | Wonderdriven orchestral theme with glasslike electronic textures | | Silent Plaza | Restrained piano, distant choral layers and aquatic ambience | | Drowned Sentinel combat | Hybrid orchestral action with fluid percussion | | Pressure Gardens | Atmospheric strin
- **Prompt:** Mysterious cinematic exploration music, beneath the surface in Thalassia, glassy synth textures, low strings, slow, curious, loopable

### thalassia — Entering the Underwater City
- **File:** `godot-world-fracture/audio/score/m12/thalassia.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Azure Isles arrival | Expansive cinematic strings, soft choir and ocean ambience | | Thalassia reveal | Wonderdriven orchestral theme with glasslike electronic textures | | Silent Plaza | Restrained piano, distant choral layers and aquatic ambience | | Drowned Sentinel combat | Hybrid orchestral action with fluid percussion | | Pressure Gardens | Atmospheric strin
- **Prompt:** Cinematic tension, entering the underwater city in Thalassia, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### drowned_sentinels — Drowned Sentinels
- **File:** `godot-world-fracture/audio/score/m12/drowned_sentinels.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Azure Isles arrival | Expansive cinematic strings, soft choir and ocean ambience | | Thalassia reveal | Wonderdriven orchestral theme with glasslike electronic textures | | Silent Plaza | Restrained piano, distant choral layers and aquatic ambience | | Drowned Sentinel combat | Hybrid orchestral action with fluid percussion | | Pressure Gardens | Atmospheric strin
- **Prompt:** Driving hybrid orchestral combat music, drowned sentinels in Thalassia, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### drowned_archive — The Drowned Archive
- **File:** `godot-world-fracture/audio/score/m12/drowned_archive.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Azure Isles arrival | Expansive cinematic strings, soft choir and ocean ambience | | Thalassia reveal | Wonderdriven orchestral theme with glasslike electronic textures | | Silent Plaza | Restrained piano, distant choral layers and aquatic ambience | | Drowned Sentinel combat | Hybrid orchestral action with fluid percussion | | Pressure Gardens | Atmospheric strin
- **Prompt:** Mysterious cinematic exploration music, the drowned archive in Thalassia, glassy synth textures, low strings, slow, curious, loopable

### abyssal_warden — The Abyssal Warden
- **File:** `godot-world-fracture/audio/score/m12/abyssal_warden.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The opening uses deep strings, low brass and submerged percussion, with long reverberant textures suggesting immense underwater space. Phase One introduces a driving orchestral rhythm. Phase Two uses faster percussion, distorted electronic pulses and rising strings as the chamber becomes unstable. Phase Three brings back the fivenote ancient motif in a darker arrangement. When the Warden falls, th
- **Prompt:** Epic cinematic boss battle music, the abyssal warden in Thalassia, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### something_remembers — Something Remembers
- **File:** `godot-world-fracture/audio/score/m12/something_remembers.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Azure Isles arrival | Expansive cinematic strings, soft choir and ocean ambience | | Thalassia reveal | Wonderdriven orchestral theme with glasslike electronic textures | | Silent Plaza | Restrained piano, distant choral layers and aquatic ambience | | Drowned Sentinel combat | Hybrid orchestral action with fluid percussion | | Pressure Gardens | Atmospheric strin
- **Prompt:** Mysterious cinematic exploration music, something remembers in Thalassia, glassy synth textures, low strings, slow, curious, loopable

## Mission 120 — The Silent Mandate

### the_invitation_120 — The Invitation
- **File:** `godot-world-fracture/audio/score/m120/the_invitation_120.ogg`
- **Direction (your script):** Citadel arrival: Grand, controlled orchestral music with a strong brass and string foundation. The fiveposition motif should dominate. Audience chamber: Restrained strings, low choir and a slow pulse. The Regent's theme should suggest authority mixed with regret. Investigation: Quiet investigative music with intermittent variations of the fivenote motif. The sixth note appears when the altered aut
- **Prompt:** Mysterious cinematic exploration music, the invitation in Dominion Central Territory — the Regent's Citadel, glassy synth textures, low strings, slow, curious, loopable

### citadel_five_authorities — The Citadel of Five Authorities
- **File:** `godot-world-fracture/audio/score/m120/citadel_five_authorities.ogg`
- **Direction (your script):** Citadel arrival: Grand, controlled orchestral music with a strong brass and string foundation. The fiveposition motif should dominate. Audience chamber: Restrained strings, low choir and a slow pulse. The Regent's theme should suggest authority mixed with regret. Investigation: Quiet investigative music with intermittent variations of the fivenote motif. The sixth note appears when the altered aut
- **Prompt:** Mysterious cinematic exploration music, the citadel of five authorities in Dominion Central Territory — the Regent's Citadel, glassy synth textures, low strings, slow, curious, loopable

### regents_account — The Regent's Account
- **File:** `godot-world-fracture/audio/score/m120/regents_account.ogg`
- **Direction (your script):** Citadel arrival: Grand, controlled orchestral music with a strong brass and string foundation. The fiveposition motif should dominate. Audience chamber: Restrained strings, low choir and a slow pulse. The Regent's theme should suggest authority mixed with regret. Investigation: Quiet investigative music with intermittent variations of the fivenote motif. The sixth note appears when the altered aut
- **Prompt:** Cinematic tension, the regent's account in Dominion Central Territory — the Regent's Citadel, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### silent_mandate_trace — The Silent Mandate
- **File:** `godot-world-fracture/audio/score/m120/silent_mandate_trace.ogg`
- **Direction (your script):** Citadel arrival: Grand, controlled orchestral music with a strong brass and string foundation. The fiveposition motif should dominate. Audience chamber: Restrained strings, low choir and a slow pulse. The Regent's theme should suggest authority mixed with regret. Investigation: Quiet investigative music with intermittent variations of the fivenote motif. The sixth note appears when the altered aut
- **Prompt:** Mysterious cinematic exploration music, the silent mandate in Dominion Central Territory — the Regent's Citadel, glassy synth textures, low strings, slow, curious, loopable

### regents_lost_authority — The Regent's Lost Authority
- **File:** `godot-world-fracture/audio/score/m120/regents_lost_authority.ogg`
- **Direction (your script):** Citadel arrival: Grand, controlled orchestral music with a strong brass and string foundation. The fiveposition motif should dominate. Audience chamber: Restrained strings, low choir and a slow pulse. The Regent's theme should suggest authority mixed with regret. Investigation: Quiet investigative music with intermittent variations of the fivenote motif. The sixth note appears when the altered aut
- **Prompt:** Mysterious cinematic exploration music, the regent's lost authority in Dominion Central Territory — the Regent's Citadel, glassy synth textures, low strings, slow, curious, loopable

### citadel_lockdown — The Citadel Lockdown
- **File:** `godot-world-fracture/audio/score/m120/citadel_lockdown.ogg`
- **Direction (your script):** Citadel arrival: Grand, controlled orchestral music with a strong brass and string foundation. The fiveposition motif should dominate. Audience chamber: Restrained strings, low choir and a slow pulse. The Regent's theme should suggest authority mixed with regret. Investigation: Quiet investigative music with intermittent variations of the fivenote motif. The sixth note appears when the altered aut
- **Prompt:** Driving hybrid orchestral combat music, the citadel lockdown in Dominion Central Territory — the Regent's Citadel, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### mandate_enforcer — The Mandate Enforcer
- **File:** `godot-world-fracture/audio/score/m120/mandate_enforcer.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** Citadel arrival: Grand, controlled orchestral music with a strong brass and string foundation. The fiveposition motif should dominate. Audience chamber: Restrained strings, low choir and a slow pulse. The Regent's theme should suggest authority mixed with regret. Investigation: Quiet investigative music with intermittent variations of the fivenote motif. The sixth note appears when the altered aut
- **Prompt:** Epic cinematic boss battle music, the mandate enforcer in Dominion Central Territory — the Regent's Citadel, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### pale_architect_speaks — The Pale Architect Speaks
- **File:** `godot-world-fracture/audio/score/m120/pale_architect_speaks.ogg`
- **Direction (your script):** Citadel arrival: Grand, controlled orchestral music with a strong brass and string foundation. The fiveposition motif should dominate. Audience chamber: Restrained strings, low choir and a slow pulse. The Regent's theme should suggest authority mixed with regret. Investigation: Quiet investigative music with intermittent variations of the fivenote motif. The sixth note appears when the altered aut
- **Prompt:** Mysterious cinematic exploration music, the pale architect speaks in Dominion Central Territory — the Regent's Citadel, glassy synth textures, low strings, slow, curious, loopable

### regents_decision — The Regent's Decision
- **File:** `godot-world-fracture/audio/score/m120/regents_decision.ogg`
- **Direction (your script):** Citadel arrival: Grand, controlled orchestral music with a strong brass and string foundation. The fiveposition motif should dominate. Audience chamber: Restrained strings, low choir and a slow pulse. The Regent's theme should suggest authority mixed with regret. Investigation: Quiet investigative music with intermittent variations of the fivenote motif. The sixth note appears when the altered aut
- **Prompt:** Mysterious cinematic exploration music, the regent's decision in Dominion Central Territory — the Regent's Citadel, glassy synth textures, low strings, slow, curious, loopable

## Mission 121 — The Exile Protocol

### city_disappearing — A City Begins Disappearing
- **File:** `godot-world-fracture/audio/score/m121/city_disappearing.ogg`
- **Direction (your script):** Opening emergency: Immediate cinematic orchestral tension with fast percussion, urgent strings and a rising Dominion motif. Civilian rescue: Emotional strings and restrained piano. Music should emphasize the human consequences without interrupting gameplay dialogue. Three relay encounters: Distinct action arrangements for each environment: Residential tower: tense orchestral percussion. Transit st
- **Prompt:** Mysterious cinematic exploration music, a city begins disappearing in Dominion Central Territory — the Exile Complex, glassy synth textures, low strings, slow, curious, loopable

### divided_city — The Divided City
- **File:** `godot-world-fracture/audio/score/m121/divided_city.ogg`
- **Direction (your script):** Opening emergency: Immediate cinematic orchestral tension with fast percussion, urgent strings and a rising Dominion motif. Civilian rescue: Emotional strings and restrained piano. Music should emphasize the human consequences without interrupting gameplay dialogue. Three relay encounters: Distinct action arrangements for each environment: Residential tower: tense orchestral percussion. Transit st
- **Prompt:** Driving hybrid orchestral combat music, the divided city in Dominion Central Territory — the Exile Complex, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### three_relays — The Three Relays
- **File:** `godot-world-fracture/audio/score/m121/three_relays.ogg`
- **Direction (your script):** Opening emergency: Immediate cinematic orchestral tension with fast percussion, urgent strings and a rising Dominion motif. Civilian rescue: Emotional strings and restrained piano. Music should emphasize the human consequences without interrupting gameplay dialogue. Three relay encounters: Distinct action arrangements for each environment: Residential tower: tense orchestral percussion. Transit st
- **Prompt:** Mysterious cinematic exploration music, the three relays in Dominion Central Territory — the Exile Complex, glassy synth textures, low strings, slow, curious, loopable

### regents_confession — The Regent's Confession
- **File:** `godot-world-fracture/audio/score/m121/regents_confession.ogg`
- **Direction (your script):** Opening emergency: Immediate cinematic orchestral tension with fast percussion, urgent strings and a rising Dominion motif. Civilian rescue: Emotional strings and restrained piano. Music should emphasize the human consequences without interrupting gameplay dialogue. Three relay encounters: Distinct action arrangements for each environment: Residential tower: tense orchestral percussion. Transit st
- **Prompt:** Restrained emotional cinematic underscore, the regent's confession in Dominion Central Territory — the Exile Complex, soft strings and piano, slow, loopable

### transfer_complex — The Underground Transfer Complex
- **File:** `godot-world-fracture/audio/score/m121/transfer_complex.ogg`
- **Direction (your script):** Opening emergency: Immediate cinematic orchestral tension with fast percussion, urgent strings and a rising Dominion motif. Civilian rescue: Emotional strings and restrained piano. Music should emphasize the human consequences without interrupting gameplay dialogue. Three relay encounters: Distinct action arrangements for each environment: Residential tower: tense orchestral percussion. Transit st
- **Prompt:** Mysterious cinematic exploration music, the underground transfer complex in Dominion Central Territory — the Exile Complex, glassy synth textures, low strings, slow, curious, loopable

### exile_warden — The Exile Warden
- **File:** `godot-world-fracture/audio/score/m121/exile_warden.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** Opening emergency: Immediate cinematic orchestral tension with fast percussion, urgent strings and a rising Dominion motif. Civilian rescue: Emotional strings and restrained piano. Music should emphasize the human consequences without interrupting gameplay dialogue. Three relay encounters: Distinct action arrangements for each environment: Residential tower: tense orchestral percussion. Transit st
- **Prompt:** Epic cinematic boss battle music, the exile warden in Dominion Central Territory — the Exile Complex, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### people_beneath — The People Beneath the Dominion
- **File:** `godot-world-fracture/audio/score/m121/people_beneath.ogg`
- **Direction (your script):** Opening emergency: Immediate cinematic orchestral tension with fast percussion, urgent strings and a rising Dominion motif. Civilian rescue: Emotional strings and restrained piano. Music should emphasize the human consequences without interrupting gameplay dialogue. Three relay encounters: Distinct action arrangements for each environment: Residential tower: tense orchestral percussion. Transit st
- **Prompt:** Mysterious cinematic exploration music, the people beneath the dominion in Dominion Central Territory — the Exile Complex, glassy synth textures, low strings, slow, curious, loopable

### pale_architects_message — The Pale Architect's Message
- **File:** `godot-world-fracture/audio/score/m121/pale_architects_message.ogg`
- **Direction (your script):** Opening emergency: Immediate cinematic orchestral tension with fast percussion, urgent strings and a rising Dominion motif. Civilian rescue: Emotional strings and restrained piano. Music should emphasize the human consequences without interrupting gameplay dialogue. Three relay encounters: Distinct action arrangements for each environment: Residential tower: tense orchestral percussion. Transit st
- **Prompt:** Mysterious cinematic exploration music, the pale architect's message in Dominion Central Territory — the Exile Complex, glassy synth textures, low strings, slow, curious, loopable

## Mission 122 — The Authority Beneath

### door_below — The Door Below
- **File:** `godot-world-fracture/audio/score/m122/door_below.ogg`
- **Direction (your script):** Music must be scenespecific and cinematic. No generic repeating combat loop.
- **Prompt:** Mysterious cinematic exploration music, the door below in Dominion of the Unnamed — Subterranean Authority Complex, glassy synth textures, low strings, slow, curious, loopable

### authority_complex — Enter the Original Authority Complex
- **File:** `godot-world-fracture/audio/score/m122/authority_complex.ogg`
- **Direction (your script):** Music must be scenespecific and cinematic. No generic repeating combat loop.
- **Prompt:** Cinematic tension, enter the original authority complex in Dominion of the Unnamed — Subterranean Authority Complex, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### lower_transit — Restore the Lower Transit Network
- **File:** `godot-world-fracture/audio/score/m122/lower_transit.ogg`
- **Direction (your script):** Music must be scenespecific and cinematic. No generic repeating combat loop.
- **Prompt:** Driving hybrid orchestral combat music, restore the lower transit network in Dominion of the Unnamed — Subterranean Authority Complex, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### never_a_throne — The Anchor Was Never a Throne
- **File:** `godot-world-fracture/audio/score/m122/never_a_throne.ogg`
- **Direction (your script):** Music must be scenespecific and cinematic. No generic repeating combat loop.
- **Prompt:** Mysterious cinematic exploration music, the anchor was never a throne in Dominion of the Unnamed — Subterranean Authority Complex, glassy synth textures, low strings, slow, curious, loopable

### sixth_channel_puzzle — The Sixth-Channel Puzzle
- **File:** `godot-world-fracture/audio/score/m122/sixth_channel_puzzle.ogg`
- **Direction (your script):** Music must be scenespecific and cinematic. No generic repeating combat loop.
- **Prompt:** Mysterious cinematic exploration music, the sixth-channel puzzle in Dominion of the Unnamed — Subterranean Authority Complex, glassy synth textures, low strings, slow, curious, loopable

### original_authority_record — The Original Authority Record
- **File:** `godot-world-fracture/audio/score/m122/original_authority_record.ogg`
- **Direction (your script):** Music must be scenespecific and cinematic. No generic repeating combat loop.
- **Prompt:** Mysterious cinematic exploration music, the original authority record in Dominion of the Unnamed — Subterranean Authority Complex, glassy synth textures, low strings, slow, curious, loopable

### anchor_warden — The Anchor Warden
- **File:** `godot-world-fracture/audio/score/m122/anchor_warden.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** Music must be scenespecific and cinematic. No generic repeating combat loop.
- **Prompt:** Epic cinematic boss battle music, the anchor warden in Dominion of the Unnamed — Subterranean Authority Complex, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### pale_second_message — The Pale Architect's Second Message
- **File:** `godot-world-fracture/audio/score/m122/pale_second_message.ogg`
- **Direction (your script):** Music must be scenespecific and cinematic. No generic repeating combat loop.
- **Prompt:** Mysterious cinematic exploration music, the pale architect's second message in Dominion of the Unnamed — Subterranean Authority Complex, glassy synth textures, low strings, slow, curious, loopable

### return_exile_complex — Return to the Exile Complex
- **File:** `godot-world-fracture/audio/score/m122/return_exile_complex.ogg`
- **Direction (your script):** Music must be scenespecific and cinematic. No generic repeating combat loop.
- **Prompt:** Mysterious cinematic exploration music, return to the exile complex in Dominion of the Unnamed — Subterranean Authority Complex, glassy synth textures, low strings, slow, curious, loopable

### unfinished_succession — The Unfinished Succession
- **File:** `godot-world-fracture/audio/score/m122/unfinished_succession.ogg`
- **Direction (your script):** Music must be scenespecific and cinematic. No generic repeating combat loop.
- **Prompt:** Mysterious cinematic exploration music, the unfinished succession in Dominion of the Unnamed — Subterranean Authority Complex, glassy synth textures, low strings, slow, curious, loopable

## Mission 123 — The Last Unnamed

### the_empty_seat — The Empty Seat
- **File:** `godot-world-fracture/audio/score/m123/the_empty_seat.ogg`
- **Direction (your script):** The Empty Seat
- **Prompt:** Mysterious cinematic exploration music, the empty seat in Dominion of the Unnamed — Assembly Citadel and Original Succession Chamber, glassy synth textures, low strings, slow, curious, loopable

### succession_descent — The Succession Descent
- **File:** `godot-world-fracture/audio/score/m123/succession_descent.ogg`
- **Direction (your script):** The Succession Descent
- **Prompt:** Cinematic tension, the succession descent in Dominion of the Unnamed — Assembly Citadel and Original Succession Chamber, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### reconstruct_succession — Reconstruct the Succession
- **File:** `godot-world-fracture/audio/score/m123/reconstruct_succession.ogg`
- **Direction (your script):** Reconstruct the Succession
- **Prompt:** Mysterious cinematic exploration music, reconstruct the succession in Dominion of the Unnamed — Assembly Citadel and Original Succession Chamber, glassy synth textures, low strings, slow, curious, loopable

### witness_defense — Defend the Witness Records
- **File:** `godot-world-fracture/audio/score/m123/witness_defense.ogg`
- **Direction (your script):** Defend the Witness Records
- **Prompt:** Driving hybrid orchestral combat music, defend the witness records in Dominion of the Unnamed — Assembly Citadel and Original Succession Chamber, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### maelins_revelation — Maelin's Revelation
- **File:** `godot-world-fracture/audio/score/m123/maelins_revelation.ogg`
- **Direction (your script):** Maelin's Revelation
- **Prompt:** Mysterious cinematic exploration music, maelin's revelation in Dominion of the Unnamed — Assembly Citadel and Original Succession Chamber, glassy synth textures, low strings, slow, curious, loopable

### identity_chamber — The Identity Chamber
- **File:** `godot-world-fracture/audio/score/m123/identity_chamber.ogg`
- **Direction (your script):** The Identity Chamber
- **Prompt:** Mysterious cinematic exploration music, the identity chamber in Dominion of the Unnamed — Assembly Citadel and Original Succession Chamber, glassy synth textures, low strings, slow, curious, loopable

### pale_architect_confrontation — The Pale Architect Confrontation
- **File:** `godot-world-fracture/audio/score/m123/pale_architect_confrontation.ogg`
- **Direction (your script):** The Pale Architect Confrontation
- **Prompt:** Mysterious cinematic exploration music, the pale architect confrontation in Dominion of the Unnamed — Assembly Citadel and Original Succession Chamber, glassy synth textures, low strings, slow, curious, loopable

### succession_arbiter — The Succession Arbiter
- **File:** `godot-world-fracture/audio/score/m123/succession_arbiter.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Succession Arbiter
- **Prompt:** Epic cinematic boss battle music, the succession arbiter in Dominion of the Unnamed — Assembly Citadel and Original Succession Chamber, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_last_unnamed — The Last Unnamed
- **File:** `godot-world-fracture/audio/score/m123/the_last_unnamed.ogg`
- **Direction (your script):** The Last Unnamed
- **Prompt:** Mysterious cinematic exploration music, the last unnamed in Dominion of the Unnamed — Assembly Citadel and Original Succession Chamber, glassy synth textures, low strings, slow, curious, loopable

### return_unrecorded_city — Return to the Unrecorded City
- **File:** `godot-world-fracture/audio/score/m123/return_unrecorded_city.ogg`
- **Direction (your script):** Return to the Unrecorded City
- **Prompt:** Cinematic tension, return to the unrecorded city in Dominion of the Unnamed — Assembly Citadel and Original Succession Chamber, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### person_without_position — The Person Without a Position
- **File:** `godot-world-fracture/audio/score/m123/person_without_position.ogg`
- **Direction (your script):** The Person Without a Position
- **Prompt:** Mysterious cinematic exploration music, the person without a position in Dominion of the Unnamed — Assembly Citadel and Original Succession Chamber, glassy synth textures, low strings, slow, curious, loopable

## Mission 124 — The Dominion's Choice

### last_unnamed_speaks — The Last Unnamed Speaks
- **File:** `godot-world-fracture/audio/score/m124/last_unnamed_speaks.ogg`
- **Direction (your script):** A largescale orchestral action theme begins with urgent strings and deep percussion. As the Operator moves between districts, the music shifts into faster rhythmic patterns. When civilian routes are secured, the score briefly introduces a hopeful version of the Dominion theme before returning to combat.
- **Prompt:** Mysterious cinematic exploration music, the last unnamed speaks in Unrecorded City, Assembly Citadel, Original Authority Anchor, glassy synth textures, low strings, slow, curious, loopable

### defend_unrecorded_city — Defend the Unrecorded City
- **File:** `godot-world-fracture/audio/score/m124/defend_unrecorded_city.ogg`
- **Direction (your script):** A largescale orchestral action theme begins with urgent strings and deep percussion. As the Operator moves between districts, the music shifts into faster rhythmic patterns. When civilian routes are secured, the score briefly introduces a hopeful version of the Dominion theme before returning to combat.
- **Prompt:** Driving hybrid orchestral combat music, defend the unrecorded city in Unrecorded City, Assembly Citadel, Original Authority Anchor, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### public_assembly — The Public Assembly
- **File:** `godot-world-fracture/audio/score/m124/public_assembly.ogg`
- **Direction (your script):** A largescale orchestral action theme begins with urgent strings and deep percussion. As the Operator moves between districts, the music shifts into faster rhythmic patterns. When civilian routes are secured, the score briefly introduces a hopeful version of the Dominion theme before returning to combat.
- **Prompt:** Mysterious cinematic exploration music, the public assembly in Unrecorded City, Assembly Citadel, Original Authority Anchor, glassy synth textures, low strings, slow, curious, loopable

### final_intervention — The Pale Architect's Final Intervention
- **File:** `godot-world-fracture/audio/score/m124/final_intervention.ogg`
- **Direction (your script):** A largescale orchestral action theme begins with urgent strings and deep percussion. As the Operator moves between districts, the music shifts into faster rhythmic patterns. When civilian routes are secured, the score briefly introduces a hopeful version of the Dominion theme before returning to combat.
- **Prompt:** Mysterious cinematic exploration music, the pale architect's final intervention in Unrecorded City, Assembly Citadel, Original Authority Anchor, glassy synth textures, low strings, slow, curious, loopable

### descent_to_anchor — The Descent to the Anchor
- **File:** `godot-world-fracture/audio/score/m124/descent_to_anchor.ogg`
- **Direction (your script):** A largescale orchestral action theme begins with urgent strings and deep percussion. As the Operator moves between districts, the music shifts into faster rhythmic patterns. When civilian routes are secured, the score briefly introduces a hopeful version of the Dominion theme before returning to combat.
- **Prompt:** Cinematic tension, the descent to the anchor in Unrecorded City, Assembly Citadel, Original Authority Anchor, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### authority_avatar — The Pale Architect's Authority Avatar
- **File:** `godot-world-fracture/audio/score/m124/authority_avatar.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** A largescale orchestral action theme begins with urgent strings and deep percussion. As the Operator moves between districts, the music shifts into faster rhythmic patterns. When civilian routes are secured, the score briefly introduces a hopeful version of the Dominion theme before returning to combat.
- **Prompt:** Epic cinematic boss battle music, the pale architect's authority avatar in Unrecorded City, Assembly Citadel, Original Authority Anchor, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### architect_withdrawal — The Pale Architect's Withdrawal
- **File:** `godot-world-fracture/audio/score/m124/architect_withdrawal.ogg`
- **Direction (your script):** A largescale orchestral action theme begins with urgent strings and deep percussion. As the Operator moves between districts, the music shifts into faster rhythmic patterns. When civilian routes are secured, the score briefly introduces a hopeful version of the Dominion theme before returning to combat.
- **Prompt:** Mysterious cinematic exploration music, the pale architect's withdrawal in Unrecorded City, Assembly Citadel, Original Authority Anchor, glassy synth textures, low strings, slow, curious, loopable

### dominions_decision — The Dominion's Decision
- **File:** `godot-world-fracture/audio/score/m124/dominions_decision.ogg`
- **Direction (your script):** A largescale orchestral action theme begins with urgent strings and deep percussion. As the Operator moves between districts, the music shifts into faster rhythmic patterns. When civilian routes are secured, the score briefly introduces a hopeful version of the Dominion theme before returning to combat.
- **Prompt:** Mysterious cinematic exploration music, the dominion's decision in Unrecorded City, Assembly Citadel, Original Authority Anchor, glassy synth textures, low strings, slow, curious, loopable

### chapter_10_ending — The Dominion of the Unnamed
- **File:** `godot-world-fracture/audio/score/m124/chapter_10_ending.ogg`
- **Direction (your script):** A largescale orchestral action theme begins with urgent strings and deep percussion. As the Operator moves between districts, the music shifts into faster rhythmic patterns. When civilian routes are secured, the score briefly introduces a hopeful version of the Dominion theme before returning to combat.
- **Prompt:** Mysterious cinematic exploration music, the dominion of the unnamed in Unrecorded City, Assembly Citadel, Original Authority Anchor, glassy synth textures, low strings, slow, curious, loopable

## Mission 125 — The Separation Record

### question_older — A Question Older Than the Dominion
- **File:** `godot-world-fracture/audio/score/m125/question_older.ogg`
- **Direction (your script):** The encounter begins with ancient orchestral tension, deep percussion, and distant choir. The second phase introduces faster strings and heavy rhythmic impacts. When the original instruction returns, the music transitions into the sixnote assembly motif, finally completing its melodic phrase for the first time.
- **Prompt:** Mysterious cinematic exploration music, a question older than the dominion in Dominion of the Unnamed — the First Boundary Archive, glassy synth textures, low strings, slow, curious, loopable

### first_boundary_archive — The First Boundary Archive
- **File:** `godot-world-fracture/audio/score/m125/first_boundary_archive.ogg`
- **Direction (your script):** The encounter begins with ancient orchestral tension, deep percussion, and distant choir. The second phase introduces faster strings and heavy rhythmic impacts. When the original instruction returns, the music transitions into the sixnote assembly motif, finally completing its melodic phrase for the first time.
- **Prompt:** Cinematic tension, the first boundary archive in Dominion of the Unnamed — the First Boundary Archive, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### original_testimony — Restore the Original Testimony
- **File:** `godot-world-fracture/audio/score/m125/original_testimony.ogg`
- **Direction (your script):** The encounter begins with ancient orchestral tension, deep percussion, and distant choir. The second phase introduces faster strings and heavy rhythmic impacts. When the original instruction returns, the music transitions into the sixnote assembly motif, finally completing its melodic phrase for the first time.
- **Prompt:** Mysterious cinematic exploration music, restore the original testimony in Dominion of the Unnamed — the First Boundary Archive, glassy synth textures, low strings, slow, curious, loopable

### archive_recovery_units — Archive Recovery Units
- **File:** `godot-world-fracture/audio/score/m125/archive_recovery_units.ogg`
- **Direction (your script):** The encounter begins with ancient orchestral tension, deep percussion, and distant choir. The second phase introduces faster strings and heavy rhythmic impacts. When the original instruction returns, the music transitions into the sixnote assembly motif, finally completing its melodic phrase for the first time.
- **Prompt:** Driving hybrid orchestral combat music, archive recovery units in Dominion of the Unnamed — the First Boundary Archive, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### not_an_exile — The Separation Was Not an Exile
- **File:** `godot-world-fracture/audio/score/m125/not_an_exile.ogg`
- **Direction (your script):** The encounter begins with ancient orchestral tension, deep percussion, and distant choir. The second phase introduces faster strings and heavy rhythmic impacts. When the original instruction returns, the music transitions into the sixnote assembly motif, finally completing its melodic phrase for the first time.
- **Prompt:** Mysterious cinematic exploration music, the separation was not an exile in Dominion of the Unnamed — the First Boundary Archive, glassy synth textures, low strings, slow, curious, loopable

### first_seal_keeper_125 — The First Seal Keeper
- **File:** `godot-world-fracture/audio/score/m125/first_seal_keeper_125.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The encounter begins with ancient orchestral tension, deep percussion, and distant choir. The second phase introduces faster strings and heavy rhythmic impacts. When the original instruction returns, the music transitions into the sixnote assembly motif, finally completing its melodic phrase for the first time.
- **Prompt:** Epic cinematic boss battle music, the first seal keeper in Dominion of the Unnamed — the First Boundary Archive, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_first_seal_125 — The First Seal
- **File:** `godot-world-fracture/audio/score/m125/the_first_seal_125.ogg`
- **Direction (your script):** The encounter begins with ancient orchestral tension, deep percussion, and distant choir. The second phase introduces faster strings and heavy rhythmic impacts. When the original instruction returns, the music transitions into the sixnote assembly motif, finally completing its melodic phrase for the first time.
- **Prompt:** Mysterious cinematic exploration music, the first seal in Dominion of the Unnamed — the First Boundary Archive, glassy synth textures, low strings, slow, curious, loopable

## Mission 126 — The First Seal

### land_before_seal — The Land Before the Seal
- **File:** `godot-world-fracture/audio/score/m126/land_before_seal.ogg`
- **Direction (your script):** The Land Before the Seal
- **Prompt:** Mysterious cinematic exploration music, the land before the seal in The First Seal — ancient terrestrial authority site, glassy synth textures, low strings, slow, curious, loopable

### road_to_seal — The Road to the Seal
- **File:** `godot-world-fracture/audio/score/m126/road_to_seal.ogg`
- **Direction (your script):** The Road to the Seal
- **Prompt:** Cinematic tension, the road to the seal in The First Seal — ancient terrestrial authority site, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### seal_interface — Restore the Seal's Historical Interface
- **File:** `godot-world-fracture/audio/score/m126/seal_interface.ogg`
- **Direction (your script):** Restore the Seal's Historical Interface
- **Prompt:** Mysterious cinematic exploration music, restore the seal's historical interface in The First Seal — ancient terrestrial authority site, glassy synth textures, low strings, slow, curious, loopable

### original_conditions — The Original Conditions
- **File:** `godot-world-fracture/audio/score/m126/original_conditions.ogg`
- **Direction (your script):** The Original Conditions
- **Prompt:** Mysterious cinematic exploration music, the original conditions in The First Seal — ancient terrestrial authority site, glassy synth textures, low strings, slow, curious, loopable

### unauthorized_investigators — Unauthorized Investigators
- **File:** `godot-world-fracture/audio/score/m126/unauthorized_investigators.ogg`
- **Direction (your script):** Unauthorized Investigators
- **Prompt:** Driving hybrid orchestral combat music, unauthorized investigators in The First Seal — ancient terrestrial authority site, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### first_seal_keeper_126 — The First Seal Keeper
- **File:** `godot-world-fracture/audio/score/m126/first_seal_keeper_126.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The First Seal Keeper
- **Prompt:** Epic cinematic boss battle music, the first seal keeper in The First Seal — ancient terrestrial authority site, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### missing_condition — The Missing Condition
- **File:** `godot-world-fracture/audio/score/m126/missing_condition.ogg`
- **Direction (your script):** The Missing Condition
- **Prompt:** Mysterious cinematic exploration music, the missing condition in The First Seal — ancient terrestrial authority site, glassy synth textures, low strings, slow, curious, loopable

### other_sides_right — The Other Side's Right
- **File:** `godot-world-fracture/audio/score/m126/other_sides_right.ogg`
- **Direction (your script):** The Other Side's Right
- **Prompt:** Mysterious cinematic exploration music, the other side's right in The First Seal — ancient terrestrial authority site, glassy synth textures, low strings, slow, curious, loopable

## Mission 127 — The Second Witness

### history_never_ours — A History That Was Never Ours
- **File:** `godot-world-fracture/audio/score/m127/history_never_ours.ogg`
- **Direction (your script):** A History That Was Never Ours
- **Prompt:** Mysterious cinematic exploration music, a history that was never ours in The Second Witness Chamber — the shared settlement, glassy synth textures, low strings, slow, curious, loopable

### shared_settlement — The Shared Settlement
- **File:** `godot-world-fracture/audio/score/m127/shared_settlement.ogg`
- **Direction (your script):** The Shared Settlement
- **Prompt:** Mysterious cinematic exploration music, the shared settlement in The Second Witness Chamber — the shared settlement, glassy synth textures, low strings, slow, curious, loopable

### historical_reconstruction — Historical Reconstruction
- **File:** `godot-world-fracture/audio/score/m127/historical_reconstruction.ogg`
- **Direction (your script):** Historical Reconstruction
- **Prompt:** Mysterious cinematic exploration music, historical reconstruction in The Second Witness Chamber — the shared settlement, glassy synth textures, low strings, slow, curious, loopable

### first_intact_testimony — The First Intact Testimony
- **File:** `godot-world-fracture/audio/score/m127/first_intact_testimony.ogg`
- **Direction (your script):** The First Intact Testimony
- **Prompt:** Mysterious cinematic exploration music, the first intact testimony in The Second Witness Chamber — the shared settlement, glassy synth textures, low strings, slow, curious, loopable

### silenced_record — The Silenced Record
- **File:** `godot-world-fracture/audio/score/m127/silenced_record.ogg`
- **Direction (your script):** The Silenced Record
- **Prompt:** Driving hybrid orchestral combat music, the silenced record in The Second Witness Chamber — the shared settlement, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### redaction_commander — The Redaction Commander
- **File:** `godot-world-fracture/audio/score/m127/redaction_commander.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Redaction Commander
- **Prompt:** Epic cinematic boss battle music, the redaction commander in The Second Witness Chamber — the shared settlement, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### interrupted_testimony — The Interrupted Testimony
- **File:** `godot-world-fracture/audio/score/m127/interrupted_testimony.ogg`
- **Direction (your script):** The Interrupted Testimony
- **Prompt:** Mysterious cinematic exploration music, the interrupted testimony in The Second Witness Chamber — the shared settlement, glassy synth textures, low strings, slow, curious, loopable

### second_channel — The Second Communication Channel
- **File:** `godot-world-fracture/audio/score/m127/second_channel.ogg`
- **Direction (your script):** The Second Communication Channel
- **Prompt:** Mysterious cinematic exploration music, the second communication channel in The Second Witness Chamber — the shared settlement, glassy synth textures, low strings, slow, curious, loopable

### history_between_us — The History Between Us
- **File:** `godot-world-fracture/audio/score/m127/history_between_us.ogg`
- **Direction (your script):** The History Between Us
- **Prompt:** Mysterious cinematic exploration music, the history between us in The Second Witness Chamber — the shared settlement, glassy synth textures, low strings, slow, curious, loopable

## Mission 128 — The Convergence Site

### place_left_behind — The Place They Left Behind
- **File:** `godot-world-fracture/audio/score/m128/place_left_behind.ogg`
- **Direction (your script):** Surface arrival: Expansive orchestral exploration theme with low brass, strings, and restrained electronic textures. Research discoveries: Scientific mystery score built around evolving piano notes and layered string harmonics. Central observation: The sixnote motif returns with a new unresolved harmonic layer. Containment failure: Urgent cinematic percussion, aggressive strings, and metallic rhyt
- **Prompt:** Mysterious cinematic exploration music, the place they left behind in The Convergence Site — the last research facility, glassy synth textures, low strings, slow, curious, loopable

### last_research_team — The Last Research Team
- **File:** `godot-world-fracture/audio/score/m128/last_research_team.ogg`
- **Direction (your script):** Surface arrival: Expansive orchestral exploration theme with low brass, strings, and restrained electronic textures. Research discoveries: Scientific mystery score built around evolving piano notes and layered string harmonics. Central observation: The sixnote motif returns with a new unresolved harmonic layer. Containment failure: Urgent cinematic percussion, aggressive strings, and metallic rhyt
- **Prompt:** Mysterious cinematic exploration music, the last research team in The Convergence Site — the last research facility, glassy synth textures, low strings, slow, curious, loopable

### two_sided_authorization — Two-Sided Authorization
- **File:** `godot-world-fracture/audio/score/m128/two_sided_authorization.ogg`
- **Direction (your script):** Surface arrival: Expansive orchestral exploration theme with low brass, strings, and restrained electronic textures. Research discoveries: Scientific mystery score built around evolving piano notes and layered string harmonics. Central observation: The sixnote motif returns with a new unresolved harmonic layer. Containment failure: Urgent cinematic percussion, aggressive strings, and metallic rhyt
- **Prompt:** Mysterious cinematic exploration music, two-sided authorization in The Convergence Site — the last research facility, glassy synth textures, low strings, slow, curious, loopable

### first_observation — The First Observation
- **File:** `godot-world-fracture/audio/score/m128/first_observation.ogg`
- **Direction (your script):** Surface arrival: Expansive orchestral exploration theme with low brass, strings, and restrained electronic textures. Research discoveries: Scientific mystery score built around evolving piano notes and layered string harmonics. Central observation: The sixnote motif returns with a new unresolved harmonic layer. Containment failure: Urgent cinematic percussion, aggressive strings, and metallic rhyt
- **Prompt:** Mysterious cinematic exploration music, the first observation in The Convergence Site — the last research facility, glassy synth textures, low strings, slow, curious, loopable

### containment_failure — The Containment Failure
- **File:** `godot-world-fracture/audio/score/m128/containment_failure.ogg`
- **Direction (your script):** Surface arrival: Expansive orchestral exploration theme with low brass, strings, and restrained electronic textures. Research discoveries: Scientific mystery score built around evolving piano notes and layered string harmonics. Central observation: The sixnote motif returns with a new unresolved harmonic layer. Containment failure: Urgent cinematic percussion, aggressive strings, and metallic rhyt
- **Prompt:** Driving hybrid orchestral combat music, the containment failure in The Convergence Site — the last research facility, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### deep_research_chamber — The Deep Research Chamber
- **File:** `godot-world-fracture/audio/score/m128/deep_research_chamber.ogg`
- **Direction (your script):** Surface arrival: Expansive orchestral exploration theme with low brass, strings, and restrained electronic textures. Research discoveries: Scientific mystery score built around evolving piano notes and layered string harmonics. Central observation: The sixnote motif returns with a new unresolved harmonic layer. Containment failure: Urgent cinematic percussion, aggressive strings, and metallic rhyt
- **Prompt:** Mysterious cinematic exploration music, the deep research chamber in The Convergence Site — the last research facility, glassy synth textures, low strings, slow, curious, loopable

### convergence_warden — The Convergence Warden
- **File:** `godot-world-fracture/audio/score/m128/convergence_warden.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** Surface arrival: Expansive orchestral exploration theme with low brass, strings, and restrained electronic textures. Research discoveries: Scientific mystery score built around evolving piano notes and layered string harmonics. Central observation: The sixnote motif returns with a new unresolved harmonic layer. Containment failure: Urgent cinematic percussion, aggressive strings, and metallic rhyt
- **Prompt:** Epic cinematic boss battle music, the convergence warden in The Convergence Site — the last research facility, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### original_discovery — The Original Discovery
- **File:** `godot-world-fracture/audio/score/m128/original_discovery.ogg`
- **Direction (your script):** Surface arrival: Expansive orchestral exploration theme with low brass, strings, and restrained electronic textures. Research discoveries: Scientific mystery score built around evolving piano notes and layered string harmonics. Central observation: The sixnote motif returns with a new unresolved harmonic layer. Containment failure: Urgent cinematic percussion, aggressive strings, and metallic rhyt
- **Prompt:** Mysterious cinematic exploration music, the original discovery in The Convergence Site — the last research facility, glassy synth textures, low strings, slow, curious, loopable

### voice_other_side — The Voice From the Other Side
- **File:** `godot-world-fracture/audio/score/m128/voice_other_side.ogg`
- **Direction (your script):** Surface arrival: Expansive orchestral exploration theme with low brass, strings, and restrained electronic textures. Research discoveries: Scientific mystery score built around evolving piano notes and layered string harmonics. Central observation: The sixnote motif returns with a new unresolved harmonic layer. Containment failure: Urgent cinematic percussion, aggressive strings, and metallic rhyt
- **Prompt:** Mysterious cinematic exploration music, the voice from the other side in The Convergence Site — the last research facility, glassy synth textures, low strings, slow, curious, loopable

### project_return_128 — Project Return
- **File:** `godot-world-fracture/audio/score/m128/project_return_128.ogg`
- **Direction (your script):** Surface arrival: Expansive orchestral exploration theme with low brass, strings, and restrained electronic textures. Research discoveries: Scientific mystery score built around evolving piano notes and layered string harmonics. Central observation: The sixnote motif returns with a new unresolved harmonic layer. Containment failure: Urgent cinematic percussion, aggressive strings, and metallic rhyt
- **Prompt:** Mysterious cinematic exploration music, project return in The Convergence Site — the last research facility, glassy synth textures, low strings, slow, curious, loopable

## Mission 129 — Project Return

### the_array — The Array
- **File:** `godot-world-fracture/audio/score/m129/the_array.ogg`
- **Direction (your script):** Opening: Expansive cinematic orchestration with heavy low brass, distant choir, and restrained percussion. Sixtower investigation: Six evolving musical phrases, each introducing a different instrument associated with its research function. Authorization fraud reveal: The music becomes colder and more restrained, using distorted versions of the Dominion's ancient motif. Array defense battle: Aggres
- **Prompt:** Mysterious cinematic exploration music, the array in The Return Array, glassy synth textures, low strings, slow, curious, loopable

### six_towers — Investigate the Six Towers
- **File:** `godot-world-fracture/audio/score/m129/six_towers.ogg`
- **Direction (your script):** Opening: Expansive cinematic orchestration with heavy low brass, distant choir, and restrained percussion. Sixtower investigation: Six evolving musical phrases, each introducing a different instrument associated with its research function. Authorization fraud reveal: The music becomes colder and more restrained, using distorted versions of the Dominion's ancient motif. Array defense battle: Aggres
- **Prompt:** Mysterious cinematic exploration music, investigate the six towers in The Return Array, glassy synth textures, low strings, slow, curious, loopable

### arrays_defenders — The Array's Defenders
- **File:** `godot-world-fracture/audio/score/m129/arrays_defenders.ogg`
- **Direction (your script):** Opening: Expansive cinematic orchestration with heavy low brass, distant choir, and restrained percussion. Sixtower investigation: Six evolving musical phrases, each introducing a different instrument associated with its research function. Authorization fraud reveal: The music becomes colder and more restrained, using distorted versions of the Dominion's ancient motif. Array defense battle: Aggres
- **Prompt:** Driving hybrid orchestral combat music, the array's defenders in The Return Array, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### tower_six — Tower Six — The Return Process
- **File:** `godot-world-fracture/audio/score/m129/tower_six.ogg`
- **Direction (your script):** Opening: Expansive cinematic orchestration with heavy low brass, distant choir, and restrained percussion. Sixtower investigation: Six evolving musical phrases, each introducing a different instrument associated with its research function. Authorization fraud reveal: The music becomes colder and more restrained, using distorted versions of the Dominion's ancient motif. Array defense battle: Aggres
- **Prompt:** Mysterious cinematic exploration music, tower six — the return process in The Return Array, glassy synth textures, low strings, slow, curious, loopable

### array_executor — The Array Executor
- **File:** `godot-world-fracture/audio/score/m129/array_executor.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** Opening: Expansive cinematic orchestration with heavy low brass, distant choir, and restrained percussion. Sixtower investigation: Six evolving musical phrases, each introducing a different instrument associated with its research function. Authorization fraud reveal: The music becomes colder and more restrained, using distorted versions of the Dominion's ancient motif. Array defense battle: Aggres
- **Prompt:** Epic cinematic boss battle music, the array executor in The Return Array, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### real_purpose — The Real Purpose of Project Return
- **File:** `godot-world-fracture/audio/score/m129/real_purpose.ogg`
- **Direction (your script):** Opening: Expansive cinematic orchestration with heavy low brass, distant choir, and restrained percussion. Sixtower investigation: Six evolving musical phrases, each introducing a different instrument associated with its research function. Authorization fraud reveal: The music becomes colder and more restrained, using distorted versions of the Dominion's ancient motif. Array defense battle: Aggres
- **Prompt:** Mysterious cinematic exploration music, the real purpose of project return in The Return Array, glassy synth textures, low strings, slow, curious, loopable

### seventh_record — The Seventh Record
- **File:** `godot-world-fracture/audio/score/m129/seventh_record.ogg`
- **Direction (your script):** Opening: Expansive cinematic orchestration with heavy low brass, distant choir, and restrained percussion. Sixtower investigation: Six evolving musical phrases, each introducing a different instrument associated with its research function. Authorization fraud reveal: The music becomes colder and more restrained, using distorted versions of the Dominion's ancient motif. Array defense battle: Aggres
- **Prompt:** Mysterious cinematic exploration music, the seventh record in The Return Array, glassy synth textures, low strings, slow, curious, loopable

### other_population_responds — The Other Population Responds
- **File:** `godot-world-fracture/audio/score/m129/other_population_responds.ogg`
- **Direction (your script):** Opening: Expansive cinematic orchestration with heavy low brass, distant choir, and restrained percussion. Sixtower investigation: Six evolving musical phrases, each introducing a different instrument associated with its research function. Authorization fraud reveal: The music becomes colder and more restrained, using distorted versions of the Dominion's ancient motif. Array defense battle: Aggres
- **Prompt:** Mysterious cinematic exploration music, the other population responds in The Return Array, glassy synth textures, low strings, slow, curious, loopable

### the_arrival_129 — The Arrival
- **File:** `godot-world-fracture/audio/score/m129/the_arrival_129.ogg`
- **Direction (your script):** Opening: Expansive cinematic orchestration with heavy low brass, distant choir, and restrained percussion. Sixtower investigation: Six evolving musical phrases, each introducing a different instrument associated with its research function. Authorization fraud reveal: The music becomes colder and more restrained, using distorted versions of the Dominion's ancient motif. Array defense battle: Aggres
- **Prompt:** Mysterious cinematic exploration music, the arrival in The Return Array, glassy synth textures, low strings, slow, curious, loopable

## Mission 13 — The Silent Witness

### frozen_signal — The Frozen Signal
- **File:** `godot-world-fracture/audio/score/m13/frozen_signal.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Frostveil approach | Cold atmospheric orchestral score, low strings and distant choir | | Mountain traversal | Restrained tension with wind and subtle percussion | | Mountain patrol | Aggressive hybrid orchestral combat | | Frost Spire entrance | Ancient, mysterious strings and resonant electronic tones | | Three Observations puzzle | Minimal piano and the fivenot
- **Prompt:** Mysterious cinematic exploration music, the frozen signal in Frost Spire, glassy synth textures, low strings, slow, curious, loopable

### frozen_approach — Cross the Frozen Approach
- **File:** `godot-world-fracture/audio/score/m13/frozen_approach.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Frostveil approach | Cold atmospheric orchestral score, low strings and distant choir | | Mountain traversal | Restrained tension with wind and subtle percussion | | Mountain patrol | Aggressive hybrid orchestral combat | | Frost Spire entrance | Ancient, mysterious strings and resonant electronic tones | | Three Observations puzzle | Minimal piano and the fivenot
- **Prompt:** Cinematic tension, cross the frozen approach in Frost Spire, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### mountain_patrol — The Mountain Patrol
- **File:** `godot-world-fracture/audio/score/m13/mountain_patrol.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Frostveil approach | Cold atmospheric orchestral score, low strings and distant choir | | Mountain traversal | Restrained tension with wind and subtle percussion | | Mountain patrol | Aggressive hybrid orchestral combat | | Frost Spire entrance | Ancient, mysterious strings and resonant electronic tones | | Three Observations puzzle | Minimal piano and the fivenot
- **Prompt:** Driving hybrid orchestral combat music, the mountain patrol in Frost Spire, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### frost_spire — The Three Observations
- **File:** `godot-world-fracture/audio/score/m13/frost_spire.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Frostveil approach | Cold atmospheric orchestral score, low strings and distant choir | | Mountain traversal | Restrained tension with wind and subtle percussion | | Mountain patrol | Aggressive hybrid orchestral combat | | Frost Spire entrance | Ancient, mysterious strings and resonant electronic tones | | Three Observations puzzle | Minimal piano and the fivenot
- **Prompt:** Mysterious cinematic exploration music, the three observations in Frost Spire, glassy synth textures, low strings, slow, curious, loopable

### observatory — The Silent Observatory
- **File:** `godot-world-fracture/audio/score/m13/observatory.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Frostveil approach | Cold atmospheric orchestral score, low strings and distant choir | | Mountain traversal | Restrained tension with wind and subtle percussion | | Mountain patrol | Aggressive hybrid orchestral combat | | Frost Spire entrance | Ancient, mysterious strings and resonant electronic tones | | Three Observations puzzle | Minimal piano and the fivenot
- **Prompt:** Mysterious cinematic exploration music, the silent observatory in Frost Spire, glassy synth textures, low strings, slow, curious, loopable

### the_witness — The Witness
- **File:** `godot-world-fracture/audio/score/m13/the_witness.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Witness needs its own musical identity. Its opening theme begins with isolated high strings, low choir and a repeating fivenote pattern. The music should feel intelligent, unsettling and deliberate rather than simply aggressive. Phase One introduces measured percussion and pulsing electronic textures. Phase Two adds faster strings, irregular percussion and shifting musical patterns to reflect 
- **Prompt:** Epic cinematic boss battle music, the witness in Frost Spire, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

## Mission 130 — The Arrival Vault

### locked_door — The Locked Door
- **File:** `godot-world-fracture/audio/score/m130/locked_door.ogg`
- **Direction (your script):** The Locked Door
- **Prompt:** Mysterious cinematic exploration music, the locked door in The Arrival Vault, glassy synth textures, low strings, slow, curious, loopable

### missing_research_team — The Missing Research Team
- **File:** `godot-world-fracture/audio/score/m130/missing_research_team.ogg`
- **Direction (your script):** The Missing Research Team
- **Prompt:** Mysterious cinematic exploration music, the missing research team in The Arrival Vault, glassy synth textures, low strings, slow, curious, loopable

### reconstruct_arrival — Reconstruct the Arrival
- **File:** `godot-world-fracture/audio/score/m130/reconstruct_arrival.ogg`
- **Direction (your script):** Reconstruct the Arrival
- **Prompt:** Mysterious cinematic exploration music, reconstruct the arrival in The Arrival Vault, glassy synth textures, low strings, slow, curious, loopable

### arrival_record — The Arrival Record
- **File:** `godot-world-fracture/audio/score/m130/arrival_record.ogg`
- **Direction (your script):** The Arrival Record
- **Prompt:** Mysterious cinematic exploration music, the arrival record in The Arrival Vault, glassy synth textures, low strings, slow, curious, loopable

### vault_defenses — The Vault's Resident Defenses
- **File:** `godot-world-fracture/audio/score/m130/vault_defenses.ogg`
- **Direction (your script):** The Vault's Resident Defenses
- **Prompt:** Driving hybrid orchestral combat music, the vault's resident defenses in The Arrival Vault, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### empty_containment — The Empty Containment Chamber
- **File:** `godot-world-fracture/audio/score/m130/empty_containment.ogg`
- **Direction (your script):** The Empty Containment Chamber
- **Prompt:** Mysterious cinematic exploration music, the empty containment chamber in The Arrival Vault, glassy synth textures, low strings, slow, curious, loopable

### vault_anomaly — The Vault Anomaly
- **File:** `godot-world-fracture/audio/score/m130/vault_anomaly.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Vault Anomaly
- **Prompt:** Epic cinematic boss battle music, the vault anomaly in The Arrival Vault, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### missing_researcher — The Identity of the Missing Researcher
- **File:** `godot-world-fracture/audio/score/m130/missing_researcher.ogg`
- **Direction (your script):** The Identity of the Missing Researcher
- **Prompt:** Mysterious cinematic exploration music, the identity of the missing researcher in The Arrival Vault, glassy synth textures, low strings, slow, curious, loopable

### unknown_voice_warning — The Unknown Voice — A Warning
- **File:** `godot-world-fracture/audio/score/m130/unknown_voice_warning.ogg`
- **Direction (your script):** The Unknown Voice — A Warning
- **Prompt:** Dark minimal cinematic cue, the unknown voice — a warning in The Arrival Vault, low drone, distant brass, near silence, slow, ominous, loopable

### transferred_researcher — The Transferred Researcher
- **File:** `godot-world-fracture/audio/score/m130/transferred_researcher.ogg`
- **Direction (your script):** The Transferred Researcher
- **Prompt:** Mysterious cinematic exploration music, the transferred researcher in The Arrival Vault, glassy synth textures, low strings, slow, curious, loopable

## Mission 131 — The Quiet Station

### place_doesnt_answer — The Place That Doesn't Answer
- **File:** `godot-world-fracture/audio/score/m131/place_doesnt_answer.ogg`
- **Direction (your script):** Opening: Restrained cinematic strings with distant mechanical textures. Personnel district: Emotional piano and orchestral ambience, emphasizing the lives of the people who stayed. Security encounter: Industrial percussion and aggressive low brass, with a dynamic shift when the original defense system is restored. Mara's testimony: Intimate strings and sparse piano, allowing the emotional dialogue
- **Prompt:** Mysterious cinematic exploration music, the place that doesn't answer in The Quiet Station, glassy synth textures, low strings, slow, curious, loopable

### people_who_stayed — The People Who Stayed
- **File:** `godot-world-fracture/audio/score/m131/people_who_stayed.ogg`
- **Direction (your script):** Opening: Restrained cinematic strings with distant mechanical textures. Personnel district: Emotional piano and orchestral ambience, emphasizing the lives of the people who stayed. Security encounter: Industrial percussion and aggressive low brass, with a dynamic shift when the original defense system is restored. Mara's testimony: Intimate strings and sparse piano, allowing the emotional dialogue
- **Prompt:** Mysterious cinematic exploration music, the people who stayed in The Quiet Station, glassy synth textures, low strings, slow, curious, loopable

### personnel_archive — The Personnel Transfer Archive
- **File:** `godot-world-fracture/audio/score/m131/personnel_archive.ogg`
- **Direction (your script):** Opening: Restrained cinematic strings with distant mechanical textures. Personnel district: Emotional piano and orchestral ambience, emphasizing the lives of the people who stayed. Security encounter: Industrial percussion and aggressive low brass, with a dynamic shift when the original defense system is restored. Mara's testimony: Intimate strings and sparse piano, allowing the emotional dialogue
- **Prompt:** Mysterious cinematic exploration music, the personnel transfer archive in The Quiet Station, glassy synth textures, low strings, slow, curious, loopable

### station_security — The Station's Security
- **File:** `godot-world-fracture/audio/score/m131/station_security.ogg`
- **Direction (your script):** Opening: Restrained cinematic strings with distant mechanical textures. Personnel district: Emotional piano and orchestral ambience, emphasizing the lives of the people who stayed. Security encounter: Industrial percussion and aggressive low brass, with a dynamic shift when the original defense system is restored. Mara's testimony: Intimate strings and sparse piano, allowing the emotional dialogue
- **Prompt:** Driving hybrid orchestral combat music, the station's security in The Quiet Station, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### a_survivor — A Survivor
- **File:** `godot-world-fracture/audio/score/m131/a_survivor.ogg`
- **Direction (your script):** Opening: Restrained cinematic strings with distant mechanical textures. Personnel district: Emotional piano and orchestral ambience, emphasizing the lives of the people who stayed. Security encounter: Industrial percussion and aggressive low brass, with a dynamic shift when the original defense system is restored. Mara's testimony: Intimate strings and sparse piano, allowing the emotional dialogue
- **Prompt:** Cinematic tension, a survivor in The Quiet Station, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### hidden_research_room — The Hidden Research Room
- **File:** `godot-world-fracture/audio/score/m131/hidden_research_room.ogg`
- **Direction (your script):** Opening: Restrained cinematic strings with distant mechanical textures. Personnel district: Emotional piano and orchestral ambience, emphasizing the lives of the people who stayed. Security encounter: Industrial percussion and aggressive low brass, with a dynamic shift when the original defense system is restored. Mara's testimony: Intimate strings and sparse piano, allowing the emotional dialogue
- **Prompt:** Mysterious cinematic exploration music, the hidden research room in The Quiet Station, glassy synth textures, low strings, slow, curious, loopable

### station_warden — The Station Warden
- **File:** `godot-world-fracture/audio/score/m131/station_warden.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** Opening: Restrained cinematic strings with distant mechanical textures. Personnel district: Emotional piano and orchestral ambience, emphasizing the lives of the people who stayed. Security encounter: Industrial percussion and aggressive low brass, with a dynamic shift when the original defense system is restored. Mara's testimony: Intimate strings and sparse piano, allowing the emotional dialogue
- **Prompt:** Epic cinematic boss battle music, the station warden in The Quiet Station, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### elian_voss_recording — Dr. Elian Voss — The Last Recording
- **File:** `godot-world-fracture/audio/score/m131/elian_voss_recording.ogg`
- **Direction (your script):** Opening: Restrained cinematic strings with distant mechanical textures. Personnel district: Emotional piano and orchestral ambience, emphasizing the lives of the people who stayed. Security encounter: Industrial percussion and aggressive low brass, with a dynamic shift when the original defense system is restored. Mara's testimony: Intimate strings and sparse piano, allowing the emotional dialogue
- **Prompt:** Mysterious cinematic exploration music, dr. elian voss — the last recording in The Quiet Station, glassy synth textures, low strings, slow, curious, loopable

### maras_testimony — Mara's Final Testimony
- **File:** `godot-world-fracture/audio/score/m131/maras_testimony.ogg`
- **Direction (your script):** Opening: Restrained cinematic strings with distant mechanical textures. Personnel district: Emotional piano and orchestral ambience, emphasizing the lives of the people who stayed. Security encounter: Industrial percussion and aggressive low brass, with a dynamic shift when the original defense system is restored. Mara's testimony: Intimate strings and sparse piano, allowing the emotional dialogue
- **Prompt:** Mysterious cinematic exploration music, mara's final testimony in The Quiet Station, glassy synth textures, low strings, slow, curious, loopable

### far_meridian — The Far Meridian
- **File:** `godot-world-fracture/audio/score/m131/far_meridian.ogg`
- **Direction (your script):** Opening: Restrained cinematic strings with distant mechanical textures. Personnel district: Emotional piano and orchestral ambience, emphasizing the lives of the people who stayed. Security encounter: Industrial percussion and aggressive low brass, with a dynamic shift when the original defense system is restored. Mara's testimony: Intimate strings and sparse piano, allowing the emotional dialogue
- **Prompt:** Mysterious cinematic exploration music, the far meridian in The Quiet Station, glassy synth textures, low strings, slow, curious, loopable

## Mission 132 — The Far Meridian

### the_coordinates — The Coordinates
- **File:** `godot-world-fracture/audio/score/m132/the_coordinates.ogg`
- **Direction (your script):** The approach begins with low strings, distant atmospheric percussion, and a restrained variation of the Chapter 11 sixnote motif. Each pylon encounter introduces a different rhythmic layer. The final entrance activation brings in the full orchestral theme, then cuts to silence as the doors open.
- **Prompt:** Mysterious cinematic exploration music, the coordinates in The Far Meridian, glassy synth textures, low strings, slow, curious, loopable

### reach_far_meridian — Reach the Far Meridian
- **File:** `godot-world-fracture/audio/score/m132/reach_far_meridian.ogg`
- **Direction (your script):** The approach begins with low strings, distant atmospheric percussion, and a restrained variation of the Chapter 11 sixnote motif. Each pylon encounter introduces a different rhythmic layer. The final entrance activation brings in the full orchestral theme, then cuts to silence as the doors open.
- **Prompt:** Mysterious cinematic exploration music, reach the far meridian in The Far Meridian, glassy synth textures, low strings, slow, curious, loopable

### observation_facility — The Observation Facility
- **File:** `godot-world-fracture/audio/score/m132/observation_facility.ogg`
- **Direction (your script):** The approach begins with low strings, distant atmospheric percussion, and a restrained variation of the Chapter 11 sixnote motif. Each pylon encounter introduces a different rhythmic layer. The final entrance activation brings in the full orchestral theme, then cuts to silence as the doors open.
- **Prompt:** Mysterious cinematic exploration music, the observation facility in The Far Meridian, glassy synth textures, low strings, slow, curious, loopable

### the_observers — The Observers
- **File:** `godot-world-fracture/audio/score/m132/the_observers.ogg`
- **Direction (your script):** The approach begins with low strings, distant atmospheric percussion, and a restrained variation of the Chapter 11 sixnote motif. Each pylon encounter introduces a different rhythmic layer. The final entrance activation brings in the full orchestral theme, then cuts to silence as the doors open.
- **Prompt:** Driving hybrid orchestral combat music, the observers in The Far Meridian, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### restricted_observation — The Restricted Observation Chamber
- **File:** `godot-world-fracture/audio/score/m132/restricted_observation.ogg`
- **Direction (your script):** The approach begins with low strings, distant atmospheric percussion, and a restrained variation of the Chapter 11 sixnote motif. Each pylon encounter introduces a different rhythmic layer. The final entrance activation brings in the full orchestral theme, then cuts to silence as the doors open.
- **Prompt:** Mysterious cinematic exploration music, the restricted observation chamber in The Far Meridian, glassy synth textures, low strings, slow, curious, loopable

### meridian_curator — The Meridian Curator
- **File:** `godot-world-fracture/audio/score/m132/meridian_curator.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** Phase One: restrained orchestral tension and mechanical percussion. Phase Two: faster strings, distorted pulses, and shifting rhythmic patterns. Phase Three: full hybrid orchestral action theme, incorporating the sixnote motif and the Far Meridian's new threenote signal. Final strike: music drops to silence. After the boss falls: a quiet piano and low strings introduce the next revelation.
- **Prompt:** Epic cinematic boss battle music, the meridian curator in The Far Meridian, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### maintenance_network — The Maintenance Network
- **File:** `godot-world-fracture/audio/score/m132/maintenance_network.ogg`
- **Direction (your script):** The approach begins with low strings, distant atmospheric percussion, and a restrained variation of the Chapter 11 sixnote motif. Each pylon encounter introduces a different rhythmic layer. The final entrance activation brings in the full orchestral theme, then cuts to silence as the doors open.
- **Prompt:** Mysterious cinematic exploration music, the maintenance network in The Far Meridian, glassy synth textures, low strings, slow, curious, loopable

### secondary_point — The Secondary Observation Point
- **File:** `godot-world-fracture/audio/score/m132/secondary_point.ogg`
- **Direction (your script):** The approach begins with low strings, distant atmospheric percussion, and a restrained variation of the Chapter 11 sixnote motif. Each pylon encounter introduces a different rhythmic layer. The final entrance activation brings in the full orchestral theme, then cuts to silence as the doors open.
- **Prompt:** Mysterious cinematic exploration music, the secondary observation point in The Far Meridian, glassy synth textures, low strings, slow, curious, loopable

### record_never_sent — The Record That Was Never Sent
- **File:** `godot-world-fracture/audio/score/m132/record_never_sent.ogg`
- **Direction (your script):** The approach begins with low strings, distant atmospheric percussion, and a restrained variation of the Chapter 11 sixnote motif. Each pylon encounter introduces a different rhythmic layer. The final entrance activation brings in the full orchestral theme, then cuts to silence as the doors open.
- **Prompt:** Mysterious cinematic exploration music, the record that was never sent in The Far Meridian, glassy synth textures, low strings, slow, curious, loopable

## Mission 133 — The Original Witness

### original_witness_opening — The Original Witness
- **File:** `godot-world-fracture/audio/score/m133/original_witness_opening.ogg`
- **Direction (your script):** The Original Witness
- **Prompt:** Mysterious cinematic exploration music, the original witness in The Witness Sanctuary, glassy synth textures, low strings, slow, curious, loopable

### sanctuary_arrival — Arrival at the Witness Sanctuary
- **File:** `godot-world-fracture/audio/score/m133/sanctuary_arrival.ogg`
- **Direction (your script):** Arrival at the Witness Sanctuary
- **Prompt:** Cinematic tension, arrival at the witness sanctuary in The Witness Sanctuary, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### sanctuary_entrance — Restore the Sanctuary Entrance
- **File:** `godot-world-fracture/audio/score/m133/sanctuary_entrance.ogg`
- **Direction (your script):** Restore the Sanctuary Entrance
- **Prompt:** Mysterious cinematic exploration music, restore the sanctuary entrance in The Witness Sanctuary, glassy synth textures, low strings, slow, curious, loopable

### hall_of_testimony — The Hall of Testimony
- **File:** `godot-world-fracture/audio/score/m133/hall_of_testimony.ogg`
- **Direction (your script):** The Hall of Testimony
- **Prompt:** Mysterious cinematic exploration music, the hall of testimony in The Witness Sanctuary, glassy synth textures, low strings, slow, curious, loopable

### redaction_division — The Redaction Division
- **File:** `godot-world-fracture/audio/score/m133/redaction_division.ogg`
- **Direction (your script):** The Redaction Division
- **Prompt:** Driving hybrid orchestral combat music, the redaction division in The Witness Sanctuary, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### witness_chamber — The Original Witness Chamber
- **File:** `godot-world-fracture/audio/score/m133/witness_chamber.ogg`
- **Direction (your script):** The Original Witness Chamber
- **Prompt:** Mysterious cinematic exploration music, the original witness chamber in The Witness Sanctuary, glassy synth textures, low strings, slow, curious, loopable

### witness_sentinel — The Witness Sentinel
- **File:** `godot-world-fracture/audio/score/m133/witness_sentinel.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Witness Sentinel
- **Prompt:** Epic cinematic boss battle music, the witness sentinel in The Witness Sanctuary, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### original_testimony_133 — Recover the Original Testimony
- **File:** `godot-world-fracture/audio/score/m133/original_testimony_133.ogg`
- **Direction (your script):** Recover the Original Testimony
- **Prompt:** Mysterious cinematic exploration music, recover the original testimony in The Witness Sanctuary, glassy synth textures, low strings, slow, curious, loopable

### discover_witness_index — The Witness Index
- **File:** `godot-world-fracture/audio/score/m133/discover_witness_index.ogg`
- **Direction (your script):** The Witness Index
- **Prompt:** Mysterious cinematic exploration music, the witness index in The Witness Sanctuary, glassy synth textures, low strings, slow, curious, loopable

### distant_witness — The Distant Witness
- **File:** `godot-world-fracture/audio/score/m133/distant_witness.ogg`
- **Direction (your script):** The Distant Witness
- **Prompt:** Mysterious cinematic exploration music, the distant witness in The Witness Sanctuary, glassy synth textures, low strings, slow, curious, loopable

## Mission 134 — The Witness Index

### registration_pattern — The Registration Pattern
- **File:** `godot-world-fracture/audio/score/m134/registration_pattern.ogg`
- **Direction (your script):** The Registration Pattern
- **Prompt:** Mysterious cinematic exploration music, the registration pattern in The Witness Index, beneath the Dominion's northern mountain range, glassy synth textures, low strings, slow, curious, loopable

### enter_witness_index — Enter the Witness Index
- **File:** `godot-world-fracture/audio/score/m134/enter_witness_index.ogg`
- **Direction (your script):** Enter the Witness Index
- **Prompt:** Cinematic tension, enter the witness index in The Witness Index, beneath the Dominion's northern mountain range, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### three_registries — Restore the Three Registration Systems
- **File:** `godot-world-fracture/audio/score/m134/three_registries.ogg`
- **Direction (your script):** Restore the Three Registration Systems
- **Prompt:** Mysterious cinematic exploration music, restore the three registration systems in The Witness Index, beneath the Dominion's northern mountain range, glassy synth textures, low strings, slow, curious, loopable

### witness_network — The Original Witness Network
- **File:** `godot-world-fracture/audio/score/m134/witness_network.ogg`
- **Direction (your script):** The Original Witness Network
- **Prompt:** Mysterious cinematic exploration music, the original witness network in The Witness Index, beneath the Dominion's northern mountain range, glassy synth textures, low strings, slow, curious, loopable

### archive_breach — The Archive Breach
- **File:** `godot-world-fracture/audio/score/m134/archive_breach.ogg`
- **Direction (your script):** The Archive Breach
- **Prompt:** Driving hybrid orchestral combat music, the archive breach in The Witness Index, beneath the Dominion's northern mountain range, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### index_keeper — The Index Keeper
- **File:** `godot-world-fracture/audio/score/m134/index_keeper.ogg`
- **Direction (your script):** The Index Keeper
- **Prompt:** Mysterious cinematic exploration music, the index keeper in The Witness Index, beneath the Dominion's northern mountain range, glassy synth textures, low strings, slow, curious, loopable

### continuation_route — The Continuation Route
- **File:** `godot-world-fracture/audio/score/m134/continuation_route.ogg`
- **Direction (your script):** The Continuation Route
- **Prompt:** Mysterious cinematic exploration music, the continuation route in The Witness Index, beneath the Dominion's northern mountain range, glassy synth textures, low strings, slow, curious, loopable

### archive_sovereign — The Archive Sovereign
- **File:** `godot-world-fracture/audio/score/m134/archive_sovereign.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Archive Sovereign
- **Prompt:** Epic cinematic boss battle music, the archive sovereign in The Witness Index, beneath the Dominion's northern mountain range, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### surviving_index — The Surviving Witness Index
- **File:** `godot-world-fracture/audio/score/m134/surviving_index.ogg`
- **Direction (your script):** The Surviving Witness Index
- **Prompt:** Mysterious cinematic exploration music, the surviving witness index in The Witness Index, beneath the Dominion's northern mountain range, glassy synth textures, low strings, slow, curious, loopable

### maintenance_witness — The Maintenance Witness
- **File:** `godot-world-fracture/audio/score/m134/maintenance_witness.ogg`
- **Direction (your script):** The Maintenance Witness
- **Prompt:** Mysterious cinematic exploration music, the maintenance witness in The Witness Index, beneath the Dominion's northern mountain range, glassy synth textures, low strings, slow, curious, loopable

## Mission 135 — The Maintenance Witness

### maintenance_witness_opening — The Maintenance Witness
- **File:** `godot-world-fracture/audio/score/m135/maintenance_witness_opening.ogg`
- **Direction (your script):** The Maintenance Witness
- **Prompt:** Mysterious cinematic exploration music, the maintenance witness in The Maintenance Archive, glassy synth textures, low strings, slow, curious, loopable

### maintenance_archive — Travel to the Maintenance Archive
- **File:** `godot-world-fracture/audio/score/m135/maintenance_archive.ogg`
- **Direction (your script):** Travel to the Maintenance Archive
- **Prompt:** Cinematic tension, travel to the maintenance archive in The Maintenance Archive, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### archive_entrance_135 — Secure the Archive Entrance
- **File:** `godot-world-fracture/audio/score/m135/archive_entrance_135.ogg`
- **Direction (your script):** Secure the Archive Entrance
- **Prompt:** Mysterious cinematic exploration music, secure the archive entrance in The Maintenance Archive, glassy synth textures, low strings, slow, curious, loopable

### original_maintenance — The Original Maintenance System
- **File:** `godot-world-fracture/audio/score/m135/original_maintenance.ogg`
- **Direction (your script):** The Original Maintenance System
- **Prompt:** Mysterious cinematic exploration music, the original maintenance system in The Maintenance Archive, glassy synth textures, low strings, slow, curious, loopable

### maintenance_interceptors — The Maintenance Interceptors
- **File:** `godot-world-fracture/audio/score/m135/maintenance_interceptors.ogg`
- **Direction (your script):** The Maintenance Interceptors
- **Prompt:** Driving hybrid orchestral combat music, the maintenance interceptors in The Maintenance Archive, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### witness_quarters — The Maintenance Witness's Quarters
- **File:** `godot-world-fracture/audio/score/m135/witness_quarters.ogg`
- **Direction (your script):** The Maintenance Witness's Quarters
- **Prompt:** Mysterious cinematic exploration music, the maintenance witness's quarters in The Maintenance Archive, glassy synth textures, low strings, slow, curious, loopable

### continuation_structure — The Unauthorized Continuation Structure
- **File:** `godot-world-fracture/audio/score/m135/continuation_structure.ogg`
- **Direction (your script):** The Unauthorized Continuation Structure
- **Prompt:** Mysterious cinematic exploration music, the unauthorized continuation structure in The Maintenance Archive, glassy synth textures, low strings, slow, curious, loopable

### maintenance_custodian — The Maintenance Custodian
- **File:** `godot-world-fracture/audio/score/m135/maintenance_custodian.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Maintenance Custodian
- **Prompt:** Epic cinematic boss battle music, the maintenance custodian in The Maintenance Archive, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### final_testimony_135 — The Final Testimony
- **File:** `godot-world-fracture/audio/score/m135/final_testimony_135.ogg`
- **Direction (your script):** The Final Testimony
- **Prompt:** Mysterious cinematic exploration music, the final testimony in The Maintenance Archive, glassy synth textures, low strings, slow, curious, loopable

### first_continuation_chamber — The First Continuation Chamber
- **File:** `godot-world-fracture/audio/score/m135/first_continuation_chamber.ogg`
- **Direction (your script):** The First Continuation Chamber
- **Prompt:** Mysterious cinematic exploration music, the first continuation chamber in The Maintenance Archive, glassy synth textures, low strings, slow, curious, loopable

### how_they_changed — How They Changed the System
- **File:** `godot-world-fracture/audio/score/m135/how_they_changed.ogg`
- **Direction (your script):** How They Changed the System
- **Prompt:** Mysterious cinematic exploration music, how they changed the system in The Maintenance Archive, glassy synth textures, low strings, slow, curious, loopable

## Mission 136 — The First Continuation

### first_continuation_opening — The First Continuation
- **File:** `godot-world-fracture/audio/score/m136/first_continuation_opening.ogg`
- **Direction (your script):** The First Continuation
- **Prompt:** Mysterious cinematic exploration music, the first continuation in The First Continuation Chamber, beneath the succession complex, glassy synth textures, low strings, slow, curious, loopable

### descend_succession — Descend Beneath the Succession Complex
- **File:** `godot-world-fracture/audio/score/m136/descend_succession.ogg`
- **Direction (your script):** Descend Beneath the Succession Complex
- **Prompt:** Cinematic tension, descend beneath the succession complex in The First Continuation Chamber, beneath the succession complex, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### authorization_sequence — Restore the Original Authorization Sequence
- **File:** `godot-world-fracture/audio/score/m136/authorization_sequence.ogg`
- **Direction (your script):** Restore the Original Authorization Sequence
- **Prompt:** Mysterious cinematic exploration music, restore the original authorization sequence in The First Continuation Chamber, beneath the succession complex, glassy synth textures, low strings, slow, curious, loopable

### first_instruction — The First Continuation Instruction
- **File:** `godot-world-fracture/audio/score/m136/first_instruction.ogg`
- **Direction (your script):** The First Continuation Instruction
- **Prompt:** Mysterious cinematic exploration music, the first continuation instruction in The First Continuation Chamber, beneath the succession complex, glassy synth textures, low strings, slow, curious, loopable

### continuation_guard — The Continuation Guard
- **File:** `godot-world-fracture/audio/score/m136/continuation_guard.ogg`
- **Direction (your script):** The Continuation Guard
- **Prompt:** Driving hybrid orchestral combat music, the continuation guard in The First Continuation Chamber, beneath the succession complex, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### extension_mechanism — The Extension Mechanism
- **File:** `godot-world-fracture/audio/score/m136/extension_mechanism.ogg`
- **Direction (your script):** The Extension Mechanism
- **Prompt:** Mysterious cinematic exploration music, the extension mechanism in The First Continuation Chamber, beneath the succession complex, glassy synth textures, low strings, slow, curious, loopable

### independent_vault — The Independent Authority Vault
- **File:** `godot-world-fracture/audio/score/m136/independent_vault.ogg`
- **Direction (your script):** The Independent Authority Vault
- **Prompt:** Mysterious cinematic exploration music, the independent authority vault in The First Continuation Chamber, beneath the succession complex, glassy synth textures, low strings, slow, curious, loopable

### continuation_arbiter — The Continuation Arbiter
- **File:** `godot-world-fracture/audio/score/m136/continuation_arbiter.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Continuation Arbiter
- **Prompt:** Epic cinematic boss battle music, the continuation arbiter in The First Continuation Chamber, beneath the succession complex, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### authorization_reference — The Original Authorization Reference
- **File:** `godot-world-fracture/audio/score/m136/authorization_reference.ogg`
- **Direction (your script):** The Original Authorization Reference
- **Prompt:** Mysterious cinematic exploration music, the original authorization reference in The First Continuation Chamber, beneath the succession complex, glassy synth textures, low strings, slow, curious, loopable

### authorization_origin_136 — The Authorization Origin
- **File:** `godot-world-fracture/audio/score/m136/authorization_origin_136.ogg`
- **Direction (your script):** The Authorization Origin
- **Prompt:** Mysterious cinematic exploration music, the authorization origin in The First Continuation Chamber, beneath the succession complex, glassy synth textures, low strings, slow, curious, loopable

### temporary_instruction — A Temporary Instruction
- **File:** `godot-world-fracture/audio/score/m136/temporary_instruction.ogg`
- **Direction (your script):** A Temporary Instruction
- **Prompt:** Mysterious cinematic exploration music, a temporary instruction in The First Continuation Chamber, beneath the succession complex, glassy synth textures, low strings, slow, curious, loopable

## Mission 137 — The Authorization Origin

### question_of_authority — The Question of Authority
- **File:** `godot-world-fracture/audio/score/m137/question_of_authority.ogg`
- **Direction (your script):** The Question of Authority
- **Prompt:** Mysterious cinematic exploration music, the question of authority in The Authorization Origin facility, glassy synth textures, low strings, slow, curious, loopable

### facility_remembers — The Facility That Remembers
- **File:** `godot-world-fracture/audio/score/m137/facility_remembers.ogg`
- **Direction (your script):** The Facility That Remembers
- **Prompt:** Cinematic tension, the facility that remembers in The Authorization Origin facility, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### northern_station — The Northern Identity Station
- **File:** `godot-world-fracture/audio/score/m137/northern_station.ogg`
- **Direction (your script):** The Northern Identity Station
- **Prompt:** Mysterious cinematic exploration music, the northern identity station in The Authorization Origin facility, glassy synth textures, low strings, slow, curious, loopable

### southern_station — The Southern Authorization Station
- **File:** `godot-world-fracture/audio/score/m137/southern_station.ogg`
- **Direction (your script):** The Southern Authorization Station
- **Prompt:** Mysterious cinematic exploration music, the southern authorization station in The Authorization Origin facility, glassy synth textures, low strings, slow, curious, loopable

### western_station — The Western Witness Station
- **File:** `godot-world-fracture/audio/score/m137/western_station.ogg`
- **Direction (your script):** The Western Witness Station
- **Prompt:** Mysterious cinematic exploration music, the western witness station in The Authorization Origin facility, glassy synth textures, low strings, slow, curious, loopable

### issuing_authority — The Original Issuing Authority
- **File:** `godot-world-fracture/audio/score/m137/issuing_authority.ogg`
- **Direction (your script):** The Original Issuing Authority
- **Prompt:** Mysterious cinematic exploration music, the original issuing authority in The Authorization Origin facility, glassy synth textures, low strings, slow, curious, loopable

### origin_recovery_force — The Origin Recovery Force
- **File:** `godot-world-fracture/audio/score/m137/origin_recovery_force.ogg`
- **Direction (your script):** The Origin Recovery Force
- **Prompt:** Driving hybrid orchestral combat music, the origin recovery force in The Authorization Origin facility, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### verifiers_chamber — The Independent Verifier's Chamber
- **File:** `godot-world-fracture/audio/score/m137/verifiers_chamber.ogg`
- **Direction (your script):** The Independent Verifier's Chamber
- **Prompt:** Mysterious cinematic exploration music, the independent verifier's chamber in The Authorization Origin facility, glassy synth textures, low strings, slow, curious, loopable

### origin_registrar — The Origin Registrar
- **File:** `godot-world-fracture/audio/score/m137/origin_registrar.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Origin Registrar
- **Prompt:** Epic cinematic boss battle music, the origin registrar in The Authorization Origin facility, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### issuing_identity — The Issuing Identity
- **File:** `godot-world-fracture/audio/score/m137/issuing_identity.ogg`
- **Direction (your script):** The Issuing Identity
- **Prompt:** Mysterious cinematic exploration music, the issuing identity in The Authorization Origin facility, glassy synth textures, low strings, slow, curious, loopable

### delegation_record_137 — The Delegation Record
- **File:** `godot-world-fracture/audio/score/m137/delegation_record_137.ogg`
- **Direction (your script):** The Delegation Record
- **Prompt:** Mysterious cinematic exploration music, the delegation record in The Authorization Origin facility, glassy synth textures, low strings, slow, curious, loopable

### unfinished_authority — The Unfinished Authority
- **File:** `godot-world-fracture/audio/score/m137/unfinished_authority.ogg`
- **Direction (your script):** The Unfinished Authority
- **Prompt:** Mysterious cinematic exploration music, the unfinished authority in The Authorization Origin facility, glassy synth textures, low strings, slow, curious, loopable

## Mission 138 — The Delegation Record

### changed_hands — The Authority That Changed Hands
- **File:** `godot-world-fracture/audio/score/m138/changed_hands.ogg`
- **Direction (your script):** The Authority That Changed Hands
- **Prompt:** Mysterious cinematic exploration music, the authority that changed hands in The archive beneath the highlands, glassy synth textures, low strings, slow, curious, loopable

### archive_highlands — The Archive Beneath the Highlands
- **File:** `godot-world-fracture/audio/score/m138/archive_highlands.ogg`
- **Direction (your script):** The Archive Beneath the Highlands
- **Prompt:** Cinematic tension, the archive beneath the highlands in The archive beneath the highlands, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### delegation_agreement — The Delegation Agreement
- **File:** `godot-world-fracture/audio/score/m138/delegation_agreement.ogg`
- **Direction (your script):** The Delegation Agreement
- **Prompt:** Mysterious cinematic exploration music, the delegation agreement in The archive beneath the highlands, glassy synth textures, low strings, slow, curious, loopable

### recipient_registry — The Recipient Registry
- **File:** `godot-world-fracture/audio/score/m138/recipient_registry.ogg`
- **Direction (your script):** The Recipient Registry
- **Prompt:** Mysterious cinematic exploration music, the recipient registry in The archive beneath the highlands, glassy synth textures, low strings, slow, curious, loopable

### delegation_history — The Delegation History
- **File:** `godot-world-fracture/audio/score/m138/delegation_history.ogg`
- **Direction (your script):** The Delegation History
- **Prompt:** Mysterious cinematic exploration music, the delegation history in The archive beneath the highlands, glassy synth textures, low strings, slow, curious, loopable

### delegation_witness — The Delegation Witness
- **File:** `godot-world-fracture/audio/score/m138/delegation_witness.ogg`
- **Direction (your script):** The Delegation Witness
- **Prompt:** Mysterious cinematic exploration music, the delegation witness in The archive beneath the highlands, glassy synth textures, low strings, slow, curious, loopable

### delegation_recovery_force — The Delegation Recovery Force
- **File:** `godot-world-fracture/audio/score/m138/delegation_recovery_force.ogg`
- **Direction (your script):** The Delegation Recovery Force
- **Prompt:** Driving hybrid orchestral combat music, the delegation recovery force in The archive beneath the highlands, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### protected_identity — Restore the Protected Recipient Identity
- **File:** `godot-world-fracture/audio/score/m138/protected_identity.ogg`
- **Direction (your script):** Restore the Protected Recipient Identity
- **Prompt:** Mysterious cinematic exploration music, restore the protected recipient identity in The archive beneath the highlands, glassy synth textures, low strings, slow, curious, loopable

### witness_final_testimony — The Witness's Final Testimony
- **File:** `godot-world-fracture/audio/score/m138/witness_final_testimony.ogg`
- **Direction (your script):** The Witness's Final Testimony
- **Prompt:** Mysterious cinematic exploration music, the witness's final testimony in The archive beneath the highlands, glassy synth textures, low strings, slow, curious, loopable

### delegation_warden — The Delegation Warden
- **File:** `godot-world-fracture/audio/score/m138/delegation_warden.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Delegation Warden
- **Prompt:** Epic cinematic boss battle music, the delegation warden in The archive beneath the highlands, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### recipients_identity — The Recipient's Identity
- **File:** `godot-world-fracture/audio/score/m138/recipients_identity.ogg`
- **Direction (your script):** The Recipient's Identity
- **Prompt:** Mysterious cinematic exploration music, the recipient's identity in The archive beneath the highlands, glassy synth textures, low strings, slow, curious, loopable

### discover_continuation_seat — The Continuation Seat
- **File:** `godot-world-fracture/audio/score/m138/discover_continuation_seat.ogg`
- **Direction (your script):** The Continuation Seat
- **Prompt:** Mysterious cinematic exploration music, the continuation seat in The archive beneath the highlands, glassy synth textures, low strings, slow, curious, loopable

### person_behind_position — The Person Behind the Position
- **File:** `godot-world-fracture/audio/score/m138/person_behind_position.ogg`
- **Direction (your script):** The Person Behind the Position
- **Prompt:** Mysterious cinematic exploration music, the person behind the position in The archive beneath the highlands, glassy synth textures, low strings, slow, curious, loopable

## Mission 139 — The Continuation Seat

### below_original_complex — Below the Original Complex
- **File:** `godot-world-fracture/audio/score/m139/below_original_complex.ogg`
- **Direction (your script):** Opening: Deep atmospheric strings, distant metallic resonance and a slow continuation motif. Exploration: Restrained orchestral textures with subtle mechanical pulses. Environmental audio should make the chamber feel ancient, operational and isolated. Gallery restoration: Gradually layered strings and percussion, with a distinct musical accent each time an original safeguard is restored. Combat: F
- **Prompt:** Mysterious cinematic exploration music, below the original complex in The Continuation Chamber, below the original complex, glassy synth textures, low strings, slow, curious, loopable

### enter_continuation_chamber — Enter the Continuation Chamber
- **File:** `godot-world-fracture/audio/score/m139/enter_continuation_chamber.ogg`
- **Direction (your script):** Opening: Deep atmospheric strings, distant metallic resonance and a slow continuation motif. Exploration: Restrained orchestral textures with subtle mechanical pulses. Environmental audio should make the chamber feel ancient, operational and isolated. Gallery restoration: Gradually layered strings and percussion, with a distinct musical accent each time an original safeguard is restored. Combat: F
- **Prompt:** Cinematic tension, enter the continuation chamber in The Continuation Chamber, below the original complex, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### identity_gallery — The Identity Preservation Gallery
- **File:** `godot-world-fracture/audio/score/m139/identity_gallery.ogg`
- **Direction (your script):** Opening: Deep atmospheric strings, distant metallic resonance and a slow continuation motif. Exploration: Restrained orchestral textures with subtle mechanical pulses. Environmental audio should make the chamber feel ancient, operational and isolated. Gallery restoration: Gradually layered strings and percussion, with a distinct musical accent each time an original safeguard is restored. Combat: F
- **Prompt:** Mysterious cinematic exploration music, the identity preservation gallery in The Continuation Chamber, below the original complex, glassy synth textures, low strings, slow, curious, loopable

### delegation_control — The Delegation Control Gallery
- **File:** `godot-world-fracture/audio/score/m139/delegation_control.ogg`
- **Direction (your script):** Opening: Deep atmospheric strings, distant metallic resonance and a slow continuation motif. Exploration: Restrained orchestral textures with subtle mechanical pulses. Environmental audio should make the chamber feel ancient, operational and isolated. Gallery restoration: Gradually layered strings and percussion, with a distinct musical accent each time an original safeguard is restored. Combat: F
- **Prompt:** Mysterious cinematic exploration music, the delegation control gallery in The Continuation Chamber, below the original complex, glassy synth textures, low strings, slow, curious, loopable

### continuation_security — Continuation Security Units
- **File:** `godot-world-fracture/audio/score/m139/continuation_security.ogg`
- **Direction (your script):** Opening: Deep atmospheric strings, distant metallic resonance and a slow continuation motif. Exploration: Restrained orchestral textures with subtle mechanical pulses. Environmental audio should make the chamber feel ancient, operational and isolated. Gallery restoration: Gradually layered strings and percussion, with a distinct musical accent each time an original safeguard is restored. Combat: F
- **Prompt:** Driving hybrid orchestral combat music, continuation security units in The Continuation Chamber, below the original complex, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### continuation_records — The Continuation Record Gallery
- **File:** `godot-world-fracture/audio/score/m139/continuation_records.ogg`
- **Direction (your script):** Opening: Deep atmospheric strings, distant metallic resonance and a slow continuation motif. Exploration: Restrained orchestral textures with subtle mechanical pulses. Environmental audio should make the chamber feel ancient, operational and isolated. Gallery restoration: Gradually layered strings and percussion, with a distinct musical accent each time an original safeguard is restored. Combat: F
- **Prompt:** Mysterious cinematic exploration music, the continuation record gallery in The Continuation Chamber, below the original complex, glassy synth textures, low strings, slow, curious, loopable

### chamber_warden — The Chamber Warden
- **File:** `godot-world-fracture/audio/score/m139/chamber_warden.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** Opening: Deep atmospheric strings, distant metallic resonance and a slow continuation motif. Exploration: Restrained orchestral textures with subtle mechanical pulses. Environmental audio should make the chamber feel ancient, operational and isolated. Gallery restoration: Gradually layered strings and percussion, with a distinct musical accent each time an original safeguard is restored. Combat: F
- **Prompt:** Epic cinematic boss battle music, the chamber warden in The Continuation Chamber, below the original complex, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### recipient_identity_record — The Recipient's Identity Record
- **File:** `godot-world-fracture/audio/score/m139/recipient_identity_record.ogg`
- **Direction (your script):** Opening: Deep atmospheric strings, distant metallic resonance and a slow continuation motif. Exploration: Restrained orchestral textures with subtle mechanical pulses. Environmental audio should make the chamber feel ancient, operational and isolated. Gallery restoration: Gradually layered strings and percussion, with a distinct musical accent each time an original safeguard is restored. Combat: F
- **Prompt:** Mysterious cinematic exploration music, the recipient's identity record in The Continuation Chamber, below the original complex, glassy synth textures, low strings, slow, curious, loopable

### continuation_intelligence — The Continuation Intelligence
- **File:** `godot-world-fracture/audio/score/m139/continuation_intelligence.ogg`
- **Direction (your script):** Opening: Deep atmospheric strings, distant metallic resonance and a slow continuation motif. Exploration: Restrained orchestral textures with subtle mechanical pulses. Environmental audio should make the chamber feel ancient, operational and isolated. Gallery restoration: Gradually layered strings and percussion, with a distinct musical accent each time an original safeguard is restored. Combat: F
- **Prompt:** Mysterious cinematic exploration music, the continuation intelligence in The Continuation Chamber, below the original complex, glassy synth textures, low strings, slow, curious, loopable

### person_behind_seat — The Person Behind the Seat
- **File:** `godot-world-fracture/audio/score/m139/person_behind_seat.ogg`
- **Direction (your script):** Opening: Deep atmospheric strings, distant metallic resonance and a slow continuation motif. Exploration: Restrained orchestral textures with subtle mechanical pulses. Environmental audio should make the chamber feel ancient, operational and isolated. Gallery restoration: Gradually layered strings and percussion, with a distinct musical accent each time an original safeguard is restored. Combat: F
- **Prompt:** Mysterious cinematic exploration music, the person behind the seat in The Continuation Chamber, below the original complex, glassy synth textures, low strings, slow, curious, loopable

## Mission 14 — Beneath the Burning Sky

### burning_sky — Coordinates in the Sand
- **File:** `godot-world-fracture/audio/score/m14/burning_sky.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Desert arrival | Expansive orchestral theme with warm strings and distant choir | | Desert exploration | Sparse percussion, atmospheric strings and wind | | Sunken Highway | Hybrid action music with brass and driving drums | | Excavation site | Industrial suspense with low strings and mechanical pulses | | Expedition recordings | Restrained piano and atmospheric s
- **Prompt:** Mysterious cinematic exploration music, coordinates in the sand in Glasswind Basin, glassy synth textures, low strings, slow, curious, loopable

### sunken_highway — The Sunken Highway
- **File:** `godot-world-fracture/audio/score/m14/sunken_highway.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Desert arrival | Expansive orchestral theme with warm strings and distant choir | | Desert exploration | Sparse percussion, atmospheric strings and wind | | Sunken Highway | Hybrid action music with brass and driving drums | | Excavation site | Industrial suspense with low strings and mechanical pulses | | Expedition recordings | Restrained piano and atmospheric s
- **Prompt:** Driving hybrid orchestral combat music, the sunken highway in Glasswind Basin, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### buried_site — The Buried Expedition Site
- **File:** `godot-world-fracture/audio/score/m14/buried_site.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Desert arrival | Expansive orchestral theme with warm strings and distant choir | | Desert exploration | Sparse percussion, atmospheric strings and wind | | Sunken Highway | Hybrid action music with brass and driving drums | | Excavation site | Industrial suspense with low strings and mechanical pulses | | Expedition recordings | Restrained piano and atmospheric s
- **Prompt:** Mysterious cinematic exploration music, the buried expedition site in Glasswind Basin, glassy synth textures, low strings, slow, curious, loopable

### dune_colossus — The Dune Colossus
- **File:** `godot-world-fracture/audio/score/m14/dune_colossus.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Colossus receives a heavy desertwar theme: low brass, large cinematic drums, distorted metallic impacts and a deep rhythmic pulse. Phase Two adds faster strings and swirling electronic textures to reflect the unstable arena. Phase Three introduces the main ancient fivenote motif, distorted and layered beneath the action score. When the Colossus falls, percussion stops abruptly. A deep subterra
- **Prompt:** Epic cinematic boss battle music, the dune colossus in Glasswind Basin, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

## Mission 140 — The Custodial Transit Network

### abandoned_entrance — The Abandoned Entrance
- **File:** `godot-world-fracture/audio/score/m140/abandoned_entrance.ogg`
- **Direction (your script):** Opening: Low orchestral strings, distant metallic echoes and an understated transit rhythm. Routing restoration: Gradual percussion and rising strings. Each recovered system adds a new musical layer. Transit sequence: Expansive cinematic orchestration, subtle electronic textures and a sense of impossible distance. Avoid generic synthetic loops. Preservation Node exploration: Sparse piano, warm str
- **Prompt:** Mysterious cinematic exploration music, the abandoned entrance in The Custodial Transit Network, glassy synth textures, low strings, slow, curious, loopable

### transit_facility — Enter the Transit Facility
- **File:** `godot-world-fracture/audio/score/m140/transit_facility.ogg`
- **Direction (your script):** Opening: Low orchestral strings, distant metallic echoes and an understated transit rhythm. Routing restoration: Gradual percussion and rising strings. Each recovered system adds a new musical layer. Transit sequence: Expansive cinematic orchestration, subtle electronic textures and a sense of impossible distance. Avoid generic synthetic loops. Preservation Node exploration: Sparse piano, warm str
- **Prompt:** Cinematic tension, enter the transit facility in The Custodial Transit Network, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### routing_hall — Restore the Central Routing Hall
- **File:** `godot-world-fracture/audio/score/m140/routing_hall.ogg`
- **Direction (your script):** Opening: Low orchestral strings, distant metallic echoes and an understated transit rhythm. Routing restoration: Gradual percussion and rising strings. Each recovered system adds a new musical layer. Transit sequence: Expansive cinematic orchestration, subtle electronic textures and a sense of impossible distance. Avoid generic synthetic loops. Preservation Node exploration: Sparse piano, warm str
- **Prompt:** Mysterious cinematic exploration music, restore the central routing hall in The Custodial Transit Network, glassy synth textures, low strings, slow, curious, loopable

### transfer_manifest — The Transfer Manifest
- **File:** `godot-world-fracture/audio/score/m140/transfer_manifest.ogg`
- **Direction (your script):** Opening: Low orchestral strings, distant metallic echoes and an understated transit rhythm. Routing restoration: Gradual percussion and rising strings. Each recovered system adds a new musical layer. Transit sequence: Expansive cinematic orchestration, subtle electronic textures and a sense of impossible distance. Avoid generic synthetic loops. Preservation Node exploration: Sparse piano, warm str
- **Prompt:** Mysterious cinematic exploration music, the transfer manifest in The Custodial Transit Network, glassy synth textures, low strings, slow, curious, loopable

### transit_interceptors — Transit Interceptors
- **File:** `godot-world-fracture/audio/score/m140/transit_interceptors.ogg`
- **Direction (your script):** Opening: Low orchestral strings, distant metallic echoes and an understated transit rhythm. Routing restoration: Gradual percussion and rising strings. Each recovered system adds a new musical layer. Transit sequence: Expansive cinematic orchestration, subtle electronic textures and a sense of impossible distance. Avoid generic synthetic loops. Preservation Node exploration: Sparse piano, warm str
- **Prompt:** Driving hybrid orchestral combat music, transit interceptors in The Custodial Transit Network, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### original_transfer_route — Follow the Original Transfer Route
- **File:** `godot-world-fracture/audio/score/m140/original_transfer_route.ogg`
- **Direction (your script):** Opening: Low orchestral strings, distant metallic echoes and an understated transit rhythm. Routing restoration: Gradual percussion and rising strings. Each recovered system adds a new musical layer. Transit sequence: Expansive cinematic orchestration, subtle electronic textures and a sense of impossible distance. Avoid generic synthetic loops. Preservation Node exploration: Sparse piano, warm str
- **Prompt:** Cinematic tension, follow the original transfer route in The Custodial Transit Network, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### node_seven — Preservation Node Seven
- **File:** `godot-world-fracture/audio/score/m140/node_seven.ogg`
- **Direction (your script):** Opening: Low orchestral strings, distant metallic echoes and an understated transit rhythm. Routing restoration: Gradual percussion and rising strings. Each recovered system adds a new musical layer. Transit sequence: Expansive cinematic orchestration, subtle electronic textures and a sense of impossible distance. Avoid generic synthetic loops. Preservation Node exploration: Sparse piano, warm str
- **Prompt:** Mysterious cinematic exploration music, preservation node seven in The Custodial Transit Network, glassy synth textures, low strings, slow, curious, loopable

### locate_recipient — Locate the Original Recipient
- **File:** `godot-world-fracture/audio/score/m140/locate_recipient.ogg`
- **Direction (your script):** Opening: Low orchestral strings, distant metallic echoes and an understated transit rhythm. Routing restoration: Gradual percussion and rising strings. Each recovered system adds a new musical layer. Transit sequence: Expansive cinematic orchestration, subtle electronic textures and a sense of impossible distance. Avoid generic synthetic loops. Preservation Node exploration: Sparse piano, warm str
- **Prompt:** Mysterious cinematic exploration music, locate the original recipient in The Custodial Transit Network, glassy synth textures, low strings, slow, curious, loopable

### recipient_speaks — The Recipient Speaks
- **File:** `godot-world-fracture/audio/score/m140/recipient_speaks.ogg`
- **Direction (your script):** Opening: Low orchestral strings, distant metallic echoes and an understated transit rhythm. Routing restoration: Gradual percussion and rising strings. Each recovered system adds a new musical layer. Transit sequence: Expansive cinematic orchestration, subtle electronic textures and a sense of impossible distance. Avoid generic synthetic loops. Preservation Node exploration: Sparse piano, warm str
- **Prompt:** Mysterious cinematic exploration music, the recipient speaks in The Custodial Transit Network, glassy synth textures, low strings, slow, curious, loopable

### transfer_warden — The Transfer Warden
- **File:** `godot-world-fracture/audio/score/m140/transfer_warden.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** Opening: Low orchestral strings, distant metallic echoes and an understated transit rhythm. Routing restoration: Gradual percussion and rising strings. Each recovered system adds a new musical layer. Transit sequence: Expansive cinematic orchestration, subtle electronic textures and a sense of impossible distance. Avoid generic synthetic loops. Preservation Node exploration: Sparse piano, warm str
- **Prompt:** Epic cinematic boss battle music, the transfer warden in The Custodial Transit Network, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### recipients_choice — The Recipient's Choice
- **File:** `godot-world-fracture/audio/score/m140/recipients_choice.ogg`
- **Direction (your script):** Opening: Low orchestral strings, distant metallic echoes and an understated transit rhythm. Routing restoration: Gradual percussion and rising strings. Each recovered system adds a new musical layer. Transit sequence: Expansive cinematic orchestration, subtle electronic textures and a sense of impossible distance. Avoid generic synthetic loops. Preservation Node exploration: Sparse piano, warm str
- **Prompt:** Restrained emotional cinematic underscore, the recipient's choice in The Custodial Transit Network, soft strings and piano, slow, loopable

### second_route — The Second Route
- **File:** `godot-world-fracture/audio/score/m140/second_route.ogg`
- **Direction (your script):** Opening: Low orchestral strings, distant metallic echoes and an understated transit rhythm. Routing restoration: Gradual percussion and rising strings. Each recovered system adds a new musical layer. Transit sequence: Expansive cinematic orchestration, subtle electronic textures and a sense of impossible distance. Avoid generic synthetic loops. Preservation Node exploration: Sparse piano, warm str
- **Prompt:** Mysterious cinematic exploration music, the second route in The Custodial Transit Network, glassy synth textures, low strings, slow, curious, loopable

### route_beyond_map — A Route Beyond the Map
- **File:** `godot-world-fracture/audio/score/m140/route_beyond_map.ogg`
- **Direction (your script):** Opening: Low orchestral strings, distant metallic echoes and an understated transit rhythm. Routing restoration: Gradual percussion and rising strings. Each recovered system adds a new musical layer. Transit sequence: Expansive cinematic orchestration, subtle electronic textures and a sense of impossible distance. Avoid generic synthetic loops. Preservation Node exploration: Sparse piano, warm str
- **Prompt:** Grand cinematic orchestral finale, a route beyond the map in The Custodial Transit Network, swelling brass and choir, wide and vast, 70 bpm, loopable

## Mission 141 — The Sixth Position’s Response

### an_unexpected_summons_141 — An unexpected summons
- **File:** `godot-world-fracture/audio/score/m141/an_unexpected_summons_141.ogg`
- **Direction (your script):** An unexpected summons
- **Prompt:** Mysterious cinematic exploration music, an unexpected summons in The Sixth Position’s Response, glassy synth textures, low strings, slow, curious, loopable

### return_to_the_sixfold_observ_141 — Return to the Sixfold Observatory
- **File:** `godot-world-fracture/audio/score/m141/return_to_the_sixfold_observ_141.ogg`
- **Direction (your script):** Return to the Sixfold Observatory
- **Prompt:** Cinematic tension, return to the sixfold observatory in The Sixth Position’s Response, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### recover_the_original_sixth_p_141 — Recover the original Sixth Position mandate
- **File:** `godot-world-fracture/audio/score/m141/recover_the_original_sixth_p_141.ogg`
- **Direction (your script):** Recover the original Sixth Position mandate
- **Prompt:** Mysterious cinematic exploration music, recover the original sixth position mandate in The Sixth Position’s Response, glassy synth textures, low strings, slow, curious, loopable

### meet_the_sixth_position_s_re_141 — Meet the Sixth Position's representative
- **File:** `godot-world-fracture/audio/score/m141/meet_the_sixth_position_s_re_141.ogg`
- **Direction (your script):** Meet the Sixth Position's representative
- **Prompt:** Mysterious cinematic exploration music, meet the sixth position's representative in The Sixth Position’s Response, glassy synth textures, low strings, slow, curious, loopable

### defend_the_observatory_141 — Defend the Observatory
- **File:** `godot-world-fracture/audio/score/m141/defend_the_observatory_141.ogg`
- **Direction (your script):** Defend the Observatory
- **Prompt:** Driving hybrid orchestral combat music, defend the observatory in The Sixth Position’s Response, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_mandate_executor_141 — The Mandate Executor
- **File:** `godot-world-fracture/audio/score/m141/the_mandate_executor_141.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Mandate Executor
- **Prompt:** Epic cinematic boss battle music, the mandate executor in The Sixth Position’s Response, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### hear_the_sixth_position_s_te_141 — Hear the Sixth Position's testimony
- **File:** `godot-world-fracture/audio/score/m141/hear_the_sixth_position_s_te_141.ogg`
- **Direction (your script):** Hear the Sixth Position's testimony
- **Prompt:** Mysterious cinematic exploration music, hear the sixth position's testimony in The Sixth Position’s Response, glassy synth textures, low strings, slow, curious, loopable

### the_right_to_be_heard_141 — The right to be heard
- **File:** `godot-world-fracture/audio/score/m141/the_right_to_be_heard_141.ogg`
- **Direction (your script):** The right to be heard
- **Prompt:** Mysterious cinematic exploration music, the right to be heard in The Sixth Position’s Response, glassy synth textures, low strings, slow, curious, loopable

## Mission 142 — The Far Side

### beyond_the_known_boundary_142 — Beyond the known boundary
- **File:** `godot-world-fracture/audio/score/m142/beyond_the_known_boundary_142.ogg`
- **Direction (your script):** Beyond the known boundary
- **Prompt:** Grand cinematic orchestral finale, beyond the known boundary in The Far Side, swelling brass and choir, wide and vast, 70 bpm, loopable

### cross_the_separation_corrido_142 — Cross the separation corridor
- **File:** `godot-world-fracture/audio/score/m142/cross_the_separation_corrido_142.ogg`
- **Direction (your script):** Cross the separation corridor
- **Prompt:** Cinematic tension, cross the separation corridor in The Far Side, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### restore_the_abandoned_commun_142 — Restore the abandoned communication relay
- **File:** `godot-world-fracture/audio/score/m142/restore_the_abandoned_commun_142.ogg`
- **Direction (your script):** Restore the abandoned communication relay
- **Prompt:** Mysterious cinematic exploration music, restore the abandoned communication relay in The Far Side, glassy synth textures, low strings, slow, curious, loopable

### reach_the_first_settlement_142 — Reach the First Settlement
- **File:** `godot-world-fracture/audio/score/m142/reach_the_first_settlement_142.ogg`
- **Direction (your script):** Reach the First Settlement
- **Prompt:** Cinematic tension, reach the first settlement in The Far Side, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### investigate_the_first_witnes_142 — Investigate the First Witness archive
- **File:** `godot-world-fracture/audio/score/m142/investigate_the_first_witnes_142.ogg`
- **Direction (your script):** Investigate the First Witness archive
- **Prompt:** Mysterious cinematic exploration music, investigate the first witness archive in The Far Side, glassy synth textures, low strings, slow, curious, loopable

### recover_the_missing_testimon_142 — Recover the missing testimony
- **File:** `godot-world-fracture/audio/score/m142/recover_the_missing_testimon_142.ogg`
- **Direction (your script):** Recover the missing testimony
- **Prompt:** Mysterious cinematic exploration music, recover the missing testimony in The Far Side, glassy synth textures, low strings, slow, curious, loopable

### meet_the_first_witness_142 — Meet the First Witness
- **File:** `godot-world-fracture/audio/score/m142/meet_the_first_witness_142.ogg`
- **Direction (your script):** Meet the First Witness
- **Prompt:** Mysterious cinematic exploration music, meet the first witness in The Far Side, glassy synth textures, low strings, slow, curious, loopable

### stop_the_continuation_enforc_142 — Stop the Continuation Enforcer
- **File:** `godot-world-fracture/audio/score/m142/stop_the_continuation_enforc_142.ogg`
- **Direction (your script):** Stop the Continuation Enforcer
- **Prompt:** Driving hybrid orchestral combat music, stop the continuation enforcer in The Far Side, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### a_choice_not_a_reunion_142 — A choice, not a reunion
- **File:** `godot-world-fracture/audio/score/m142/a_choice_not_a_reunion_142.ogg`
- **Direction (your script):** A choice, not a reunion
- **Prompt:** Restrained emotional cinematic underscore, a choice, not a reunion in The Far Side, soft strings and piano, slow, loopable

## Mission 143 — The Signal Beyond

### something_is_listening_143 — Something is listening
- **File:** `godot-world-fracture/audio/score/m143/something_is_listening_143.ogg`
- **Direction (your script):** Something is listening
- **Prompt:** Dark minimal cinematic cue, something is listening in The Signal Beyond, low drone, distant brass, near silence, slow, ominous, loopable

### reach_the_outer_observation__143 — Reach the Outer Observation Territory
- **File:** `godot-world-fracture/audio/score/m143/reach_the_outer_observation__143.ogg`
- **Direction (your script):** Reach the Outer Observation Territory
- **Prompt:** Cinematic tension, reach the outer observation territory in The Signal Beyond, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### restore_the_observation_stat_143 — Restore the observation station
- **File:** `godot-world-fracture/audio/score/m143/restore_the_observation_stat_143.ogg`
- **Direction (your script):** Restore the observation station
- **Prompt:** Mysterious cinematic exploration music, restore the observation station in The Signal Beyond, glassy synth textures, low strings, slow, curious, loopable

### investigate_the_restricted_e_143 — Investigate the restricted experimentation wing
- **File:** `godot-world-fracture/audio/score/m143/investigate_the_restricted_e_143.ogg`
- **Direction (your script):** Investigate the restricted experimentation wing
- **Prompt:** Mysterious cinematic exploration music, investigate the restricted experimentation wing in The Signal Beyond, glassy synth textures, low strings, slow, curious, loopable

### enter_the_anomaly_chamber_143 — Enter the anomaly chamber
- **File:** `godot-world-fracture/audio/score/m143/enter_the_anomaly_chamber_143.ogg`
- **Direction (your script):** Enter the anomaly chamber
- **Prompt:** Cinematic tension, enter the anomaly chamber in The Signal Beyond, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### recover_the_moving_signal_co_143 — Recover the moving signal coordinates
- **File:** `godot-world-fracture/audio/score/m143/recover_the_moving_signal_co_143.ogg`
- **Direction (your script):** Recover the moving signal coordinates
- **Prompt:** Mysterious cinematic exploration music, recover the moving signal coordinates in The Signal Beyond, glassy synth textures, low strings, slow, curious, loopable

### survive_the_first_direct_res_143 — Survive the first direct response
- **File:** `godot-world-fracture/audio/score/m143/survive_the_first_direct_res_143.ogg`
- **Direction (your script):** Survive the first direct response
- **Prompt:** Driving hybrid orchestral combat music, survive the first direct response in The Signal Beyond, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_threshold_guardian_143 — The Threshold Guardian
- **File:** `godot-world-fracture/audio/score/m143/the_threshold_guardian_143.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Threshold Guardian
- **Prompt:** Epic cinematic boss battle music, the threshold guardian in The Signal Beyond, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_signal_answers_143 — The signal answers
- **File:** `godot-world-fracture/audio/score/m143/the_signal_answers_143.ogg`
- **Direction (your script):** The signal answers
- **Prompt:** Mysterious cinematic exploration music, the signal answers in The Signal Beyond, glassy synth textures, low strings, slow, curious, loopable

## Mission 144 — The First Arrival

### the_place_that_remembers_144 — The place that remembers
- **File:** `godot-world-fracture/audio/score/m144/the_place_that_remembers_144.ogg`
- **Direction (your script):** The place that remembers
- **Prompt:** Restrained emotional cinematic underscore, the place that remembers in The First Arrival, soft strings and piano, slow, loopable

### establish_an_expedition_foot_144 — Establish an expedition foothold
- **File:** `godot-world-fracture/audio/score/m144/establish_an_expedition_foot_144.ogg`
- **Direction (your script):** Establish an expedition foothold
- **Prompt:** Cinematic tension, establish an expedition foothold in The First Arrival, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### follow_the_first_expedition__144 — Follow the first expedition route
- **File:** `godot-world-fracture/audio/score/m144/follow_the_first_expedition__144.ogg`
- **Direction (your script):** Follow the first expedition route
- **Prompt:** Cinematic tension, follow the first expedition route in The First Arrival, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### recover_the_first_arrival_re_144 — Recover the First Arrival records
- **File:** `godot-world-fracture/audio/score/m144/recover_the_first_arrival_re_144.ogg`
- **Direction (your script):** Recover the First Arrival records
- **Prompt:** Mysterious cinematic exploration music, recover the first arrival records in The First Arrival, glassy synth textures, low strings, slow, curious, loopable

### locate_the_original_arrival__144 — Locate the original arrival chamber
- **File:** `godot-world-fracture/audio/score/m144/locate_the_original_arrival__144.ogg`
- **Direction (your script):** Locate the original arrival chamber
- **Prompt:** Mysterious cinematic exploration music, locate the original arrival chamber in The First Arrival, glassy synth textures, low strings, slow, curious, loopable

### survive_the_memory_displacem_144 — Survive the memory displacement
- **File:** `godot-world-fracture/audio/score/m144/survive_the_memory_displacem_144.ogg`
- **Direction (your script):** Survive the memory displacement
- **Prompt:** Driving hybrid orchestral combat music, survive the memory displacement in The First Arrival, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### investigate_the_origin_of_th_144 — Investigate the origin of the fragment
- **File:** `godot-world-fracture/audio/score/m144/investigate_the_origin_of_th_144.ogg`
- **Direction (your script):** Investigate the origin of the fragment
- **Prompt:** Mysterious cinematic exploration music, investigate the origin of the fragment in The First Arrival, glassy synth textures, low strings, slow, curious, loopable

### the_first_arrival_144 — The First Arrival
- **File:** `godot-world-fracture/audio/score/m144/the_first_arrival_144.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The First Arrival
- **Prompt:** Epic cinematic boss battle music, the first arrival in The First Arrival, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### recover_the_final_recording_144 — Recover the final recording
- **File:** `godot-world-fracture/audio/score/m144/recover_the_final_recording_144.ogg`
- **Direction (your script):** Recover the final recording
- **Prompt:** Mysterious cinematic exploration music, recover the final recording in The First Arrival, glassy synth textures, low strings, slow, curious, loopable

### six_pieces_of_something_olde_144 — Six pieces of something older
- **File:** `godot-world-fracture/audio/score/m144/six_pieces_of_something_olde_144.ogg`
- **Direction (your script):** Six pieces of something older
- **Prompt:** Mysterious cinematic exploration music, six pieces of something older in The First Arrival, glassy synth textures, low strings, slow, curious, loopable

## Mission 145 — The Shattered Origin

### the_missing_place_145 — The missing place
- **File:** `godot-world-fracture/audio/score/m145/the_missing_place_145.ogg`
- **Direction (your script):** The missing place
- **Prompt:** Mysterious cinematic exploration music, the missing place in The Shattered Origin, glassy synth textures, low strings, slow, curious, loopable

### enter_the_shattered_origin_145 — Enter the Shattered Origin
- **File:** `godot-world-fracture/audio/score/m145/enter_the_shattered_origin_145.ogg`
- **Direction (your script):** Enter the Shattered Origin
- **Prompt:** Cinematic tension, enter the shattered origin in The Shattered Origin, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### locate_the_missing_expeditio_145 — Locate the missing expedition
- **File:** `godot-world-fracture/audio/score/m145/locate_the_missing_expeditio_145.ogg`
- **Direction (your script):** Locate the missing expedition
- **Prompt:** Mysterious cinematic exploration music, locate the missing expedition in The Shattered Origin, glassy synth textures, low strings, slow, curious, loopable

### restore_the_ancient_transit__145 — Restore the ancient transit bridges
- **File:** `godot-world-fracture/audio/score/m145/restore_the_ancient_transit__145.ogg`
- **Direction (your script):** Restore the ancient transit bridges
- **Prompt:** Mysterious cinematic exploration music, restore the ancient transit bridges in The Shattered Origin, glassy synth textures, low strings, slow, curious, loopable

### discover_the_original_struct_145 — Discover the original structure
- **File:** `godot-world-fracture/audio/score/m145/discover_the_original_struct_145.ogg`
- **Direction (your script):** Discover the original structure
- **Prompt:** Mysterious cinematic exploration music, discover the original structure in The Shattered Origin, glassy synth textures, low strings, slow, curious, loopable

### recover_the_missing_inscript_145 — Recover the missing inscription
- **File:** `godot-world-fracture/audio/score/m145/recover_the_missing_inscript_145.ogg`
- **Direction (your script):** Recover the missing inscription
- **Prompt:** Mysterious cinematic exploration music, recover the missing inscription in The Shattered Origin, glassy synth textures, low strings, slow, curious, loopable

### rescue_the_missing_expeditio_145 — Rescue the missing expedition
- **File:** `godot-world-fracture/audio/score/m145/rescue_the_missing_expeditio_145.ogg`
- **Direction (your script):** Rescue the missing expedition
- **Prompt:** Mysterious cinematic exploration music, rescue the missing expedition in The Shattered Origin, glassy synth textures, low strings, slow, curious, loopable

### stop_the_forced_synchronizat_145 — Stop the forced synchronization
- **File:** `godot-world-fracture/audio/score/m145/stop_the_forced_synchronizat_145.ogg`
- **Direction (your script):** Stop the forced synchronization
- **Prompt:** Driving hybrid orchestral combat music, stop the forced synchronization in The Shattered Origin, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_origin_custodian_145 — The Origin Custodian
- **File:** `godot-world-fracture/audio/score/m145/the_origin_custodian_145.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Origin Custodian
- **Prompt:** Epic cinematic boss battle music, the origin custodian in The Shattered Origin, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_missing_piece_145 — The missing piece
- **File:** `godot-world-fracture/audio/score/m145/the_missing_piece_145.ogg`
- **Direction (your script):** The missing piece
- **Prompt:** Mysterious cinematic exploration music, the missing piece in The Shattered Origin, glassy synth textures, low strings, slow, curious, loopable

## Mission 146 — The Origin’s Memory

### the_door_that_remembers_146 — The Door That Remembers
- **File:** `godot-world-fracture/audio/score/m146/the_door_that_remembers_146.ogg`
- **Direction (your script):** The Door That Remembers
- **Prompt:** Restrained emotional cinematic underscore, the door that remembers in The Origin’s Memory, soft strings and piano, slow, loopable

### enter_the_memory_vault_146 — Enter The Memory Vault
- **File:** `godot-world-fracture/audio/score/m146/enter_the_memory_vault_146.ogg`
- **Direction (your script):** Enter The Memory Vault
- **Prompt:** Cinematic tension, enter the memory vault in The Origin’s Memory, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### enter_the_memory_vault_comba_146 — Enter The Memory Vault — Combat
- **File:** `godot-world-fracture/audio/score/m146/enter_the_memory_vault_comba_146.ogg`
- **Direction (your script):** Enter The Memory Vault — Combat
- **Prompt:** Driving hybrid orchestral combat music, enter the memory vault — combat in The Origin’s Memory, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### recover_the_first_memory_146 — Recover The First Memory
- **File:** `godot-world-fracture/audio/score/m146/recover_the_first_memory_146.ogg`
- **Direction (your script):** Recover The First Memory
- **Prompt:** Mysterious cinematic exploration music, recover the first memory in The Origin’s Memory, glassy synth textures, low strings, slow, curious, loopable

### find_the_internal_breach_146 — Find The Internal Breach
- **File:** `godot-world-fracture/audio/score/m146/find_the_internal_breach_146.ogg`
- **Direction (your script):** Find The Internal Breach
- **Prompt:** Mysterious cinematic exploration music, find the internal breach in The Origin’s Memory, glassy synth textures, low strings, slow, curious, loopable

### locate_dr_voss_146 — Locate Dr. Voss
- **File:** `godot-world-fracture/audio/score/m146/locate_dr_voss_146.ogg`
- **Direction (your script):** Locate Dr. Voss
- **Prompt:** Mysterious cinematic exploration music, locate dr. voss in The Origin’s Memory, glassy synth textures, low strings, slow, curious, loopable

### defend_the_original_memory_146 — Defend The Original Memory
- **File:** `godot-world-fracture/audio/score/m146/defend_the_original_memory_146.ogg`
- **Direction (your script):** Defend The Original Memory
- **Prompt:** Driving hybrid orchestral combat music, defend the original memory in The Origin’s Memory, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_memory_eater_146 — The Memory Eater
- **File:** `godot-world-fracture/audio/score/m146/the_memory_eater_146.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Memory Eater
- **Prompt:** Epic cinematic boss battle music, the memory eater in The Origin’s Memory, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### access_the_final_memory_146 — Access The Final Memory
- **File:** `godot-world-fracture/audio/score/m146/access_the_final_memory_146.ogg`
- **Direction (your script):** Access The Final Memory
- **Prompt:** Mysterious cinematic exploration music, access the final memory in The Origin’s Memory, glassy synth textures, low strings, slow, curious, loopable

### the_second_memory_146 — The Second Memory
- **File:** `godot-world-fracture/audio/score/m146/the_second_memory_146.ogg`
- **Direction (your script):** The Second Memory
- **Prompt:** Mysterious cinematic exploration music, the second memory in The Origin’s Memory, glassy synth textures, low strings, slow, curious, loopable

### the_memory_survives_146 — The Memory Survives
- **File:** `godot-world-fracture/audio/score/m146/the_memory_survives_146.ogg`
- **Direction (your script):** The Memory Survives
- **Prompt:** Mysterious cinematic exploration music, the memory survives in The Origin’s Memory, glassy synth textures, low strings, slow, curious, loopable

## Mission 147 — The Witness Beyond

### the_seventh_point_147 — The Seventh Point
- **File:** `godot-world-fracture/audio/score/m147/the_seventh_point_147.ogg`
- **Direction (your script):** The Seventh Point
- **Prompt:** Mysterious cinematic exploration music, the seventh point in The Witness Beyond, glassy synth textures, low strings, slow, curious, loopable

### reach_the_witness_sanctuary_147 — Reach The Witness Sanctuary
- **File:** `godot-world-fracture/audio/score/m147/reach_the_witness_sanctuary_147.ogg`
- **Direction (your script):** Reach The Witness Sanctuary
- **Prompt:** Cinematic tension, reach the witness sanctuary in The Witness Beyond, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### reach_the_witness_sanctuary__147 — Reach The Witness Sanctuary — Combat
- **File:** `godot-world-fracture/audio/score/m147/reach_the_witness_sanctuary__147.ogg`
- **Direction (your script):** Reach The Witness Sanctuary — Combat
- **Prompt:** Driving hybrid orchestral combat music, reach the witness sanctuary — combat in The Witness Beyond, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### restore_the_witness_archive_147 — Restore The Witness Archive
- **File:** `godot-world-fracture/audio/score/m147/restore_the_witness_archive_147.ogg`
- **Direction (your script):** Restore The Witness Archive
- **Prompt:** Mysterious cinematic exploration music, restore the witness archive in The Witness Beyond, glassy synth textures, low strings, slow, curious, loopable

### restore_the_witness_archive__147 — Restore The Witness Archive — Combat
- **File:** `godot-world-fracture/audio/score/m147/restore_the_witness_archive__147.ogg`
- **Direction (your script):** Restore The Witness Archive — Combat
- **Prompt:** Driving hybrid orchestral combat music, restore the witness archive — combat in The Witness Beyond, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### view_the_first_testimony_147 — View The First Testimony
- **File:** `godot-world-fracture/audio/score/m147/view_the_first_testimony_147.ogg`
- **Direction (your script):** View The First Testimony
- **Prompt:** Mysterious cinematic exploration music, view the first testimony in The Witness Beyond, glassy synth textures, low strings, slow, curious, loopable

### recover_the_three_disputed_t_147 — Recover The Three Disputed Testimonies
- **File:** `godot-world-fracture/audio/score/m147/recover_the_three_disputed_t_147.ogg`
- **Direction (your script):** Recover The Three Disputed Testimonies
- **Prompt:** Mysterious cinematic exploration music, recover the three disputed testimonies in The Witness Beyond, glassy synth textures, low strings, slow, curious, loopable

### find_the_witness_key_147 — Find The Witness Key
- **File:** `godot-world-fracture/audio/score/m147/find_the_witness_key_147.ogg`
- **Direction (your script):** Find The Witness Key
- **Prompt:** Mysterious cinematic exploration music, find the witness key in The Witness Beyond, glassy synth textures, low strings, slow, curious, loopable

### find_the_witness_key_combat_147 — Find The Witness Key — Combat
- **File:** `godot-world-fracture/audio/score/m147/find_the_witness_key_combat_147.ogg`
- **Direction (your script):** Find The Witness Key — Combat
- **Prompt:** Driving hybrid orchestral combat music, find the witness key — combat in The Witness Beyond, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_false_witness_147 — The False Witness
- **File:** `godot-world-fracture/audio/score/m147/the_false_witness_147.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The False Witness
- **Prompt:** Epic cinematic boss battle music, the false witness in The Witness Beyond, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### restore_the_missing_testimon_147 — Restore The Missing Testimony
- **File:** `godot-world-fracture/audio/score/m147/restore_the_missing_testimon_147.ogg`
- **Direction (your script):** Restore The Missing Testimony
- **Prompt:** Mysterious cinematic exploration music, restore the missing testimony in The Witness Beyond, glassy synth textures, low strings, slow, curious, loopable

### the_record_that_refused_to_d_147 — The Record That Refused To Disappear
- **File:** `godot-world-fracture/audio/score/m147/the_record_that_refused_to_d_147.ogg`
- **Direction (your script):** The Record That Refused To Disappear
- **Prompt:** Dark minimal cinematic cue, the record that refused to disappear in The Witness Beyond, low drone, distant brass, near silence, slow, ominous, loopable

## Mission 148 — The Living Ledger

### below_the_shelf_148 — Below The Shelf
- **File:** `godot-world-fracture/audio/score/m148/below_the_shelf_148.ogg`
- **Direction (your script):** Below The Shelf
- **Prompt:** Mysterious cinematic exploration music, below the shelf in The Living Ledger, glassy synth textures, low strings, slow, curious, loopable

### enter_the_living_ledger_148 — Enter The Living Ledger
- **File:** `godot-world-fracture/audio/score/m148/enter_the_living_ledger_148.ogg`
- **Direction (your script):** Enter The Living Ledger
- **Prompt:** Cinematic tension, enter the living ledger in The Living Ledger, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### enter_the_living_ledger_comb_148 — Enter The Living Ledger — Combat
- **File:** `godot-world-fracture/audio/score/m148/enter_the_living_ledger_comb_148.ogg`
- **Direction (your script):** Enter The Living Ledger — Combat
- **Prompt:** Driving hybrid orchestral combat music, enter the living ledger — combat in The Living Ledger, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### restore_the_central_ledger_148 — Restore The Central Ledger
- **File:** `godot-world-fracture/audio/score/m148/restore_the_central_ledger_148.ogg`
- **Direction (your script):** Restore The Central Ledger
- **Prompt:** Mysterious cinematic exploration music, restore the central ledger in The Living Ledger, glassy synth textures, low strings, slow, curious, loopable

### recover_the_missing_testimon_148 — Recover The Missing Testimonies
- **File:** `godot-world-fracture/audio/score/m148/recover_the_missing_testimon_148.ogg`
- **Direction (your script):** Recover The Missing Testimonies
- **Prompt:** Mysterious cinematic exploration music, recover the missing testimonies in The Living Ledger, glassy synth textures, low strings, slow, curious, loopable

### investigate_the_removed_reco_148 — Investigate The Removed Records
- **File:** `godot-world-fracture/audio/score/m148/investigate_the_removed_reco_148.ogg`
- **Direction (your script):** Investigate The Removed Records
- **Prompt:** Mysterious cinematic exploration music, investigate the removed records in The Living Ledger, glassy synth textures, low strings, slow, curious, loopable

### stop_the_record_extraction_148 — Stop The Record Extraction
- **File:** `godot-world-fracture/audio/score/m148/stop_the_record_extraction_148.ogg`
- **Direction (your script):** Stop The Record Extraction
- **Prompt:** Driving hybrid orchestral combat music, stop the record extraction in The Living Ledger, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_ledger_executor_148 — The Ledger Executor
- **File:** `godot-world-fracture/audio/score/m148/the_ledger_executor_148.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Ledger Executor
- **Prompt:** Epic cinematic boss battle music, the ledger executor in The Living Ledger, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### meet_the_last_archive_keeper_148 — Meet The Last Archive Keeper
- **File:** `godot-world-fracture/audio/score/m148/meet_the_last_archive_keeper_148.ogg`
- **Direction (your script):** Meet The Last Archive Keeper
- **Prompt:** Mysterious cinematic exploration music, meet the last archive keeper in The Living Ledger, glassy synth textures, low strings, slow, curious, loopable

### the_people_behind_the_record_148 — The People Behind The Record
- **File:** `godot-world-fracture/audio/score/m148/the_people_behind_the_record_148.ogg`
- **Direction (your script):** The People Behind The Record
- **Prompt:** Mysterious cinematic exploration music, the people behind the record in The Living Ledger, glassy synth textures, low strings, slow, curious, loopable

## Mission 149 — The Independent Settlement Council

### another_world_149 — Another World
- **File:** `godot-world-fracture/audio/score/m149/another_world_149.ogg`
- **Direction (your script):** Another World
- **Prompt:** Mysterious cinematic exploration music, another world in The Independent Settlement Council, glassy synth textures, low strings, slow, curious, loopable

### enter_the_council_district_149 — Enter The Council District
- **File:** `godot-world-fracture/audio/score/m149/enter_the_council_district_149.ogg`
- **Direction (your script):** Enter The Council District
- **Prompt:** Cinematic tension, enter the council district in The Independent Settlement Council, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### attend_the_independent_counc_149 — Attend The Independent Council
- **File:** `godot-world-fracture/audio/score/m149/attend_the_independent_counc_149.ogg`
- **Direction (your script):** Attend The Independent Council
- **Prompt:** Mysterious cinematic exploration music, attend the independent council in The Independent Settlement Council, glassy synth textures, low strings, slow, curious, loopable

### hear_the_settlements_149 — Hear The Settlements
- **File:** `godot-world-fracture/audio/score/m149/hear_the_settlements_149.ogg`
- **Direction (your script):** Hear The Settlements
- **Prompt:** Mysterious cinematic exploration music, hear the settlements in The Independent Settlement Council, glassy synth textures, low strings, slow, curious, loopable

### investigate_the_unauthorized_149 — Investigate The Unauthorized Message
- **File:** `godot-world-fracture/audio/score/m149/investigate_the_unauthorized_149.ogg`
- **Direction (your script):** Investigate The Unauthorized Message
- **Prompt:** Mysterious cinematic exploration music, investigate the unauthorized message in The Independent Settlement Council, glassy synth textures, low strings, slow, curious, loopable

### defend_the_council_district_149 — Defend The Council District
- **File:** `godot-world-fracture/audio/score/m149/defend_the_council_district_149.ogg`
- **Direction (your script):** Defend The Council District
- **Prompt:** Driving hybrid orchestral combat music, defend the council district in The Independent Settlement Council, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_council_breaker_149 — The Council Breaker
- **File:** `godot-world-fracture/audio/score/m149/the_council_breaker_149.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Council Breaker
- **Prompt:** Epic cinematic boss battle music, the council breaker in The Independent Settlement Council, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### return_to_the_council_149 — Return To The Council
- **File:** `godot-world-fracture/audio/score/m149/return_to_the_council_149.ogg`
- **Direction (your script):** Return To The Council
- **Prompt:** Mysterious cinematic exploration music, return to the council in The Independent Settlement Council, glassy synth textures, low strings, slow, curious, loopable

### an_agreement_to_disagree_149 — An Agreement To Disagree
- **File:** `godot-world-fracture/audio/score/m149/an_agreement_to_disagree_149.ogg`
- **Direction (your script):** An Agreement To Disagree
- **Prompt:** Mysterious cinematic exploration music, an agreement to disagree in The Independent Settlement Council, glassy synth textures, low strings, slow, curious, loopable

## Mission 15 — The Enemy Beneath

### enemy_territory — Inside Enemy Territory
- **File:** `godot-world-fracture/audio/score/m15/enemy_territory.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Excavation observation | Restrained strings and industrial ambience | | Perimeter infiltration | Low electronic suspense and subtle percussion | | Control network combat | Hybrid orchestral action | | Research wing | Emotional piano and restrained strings | | Researcher recording | Atmospheric mystery score | | Lower Boundary Works reveal | Expansive ancient orche
- **Prompt:** Mysterious cinematic exploration music, inside enemy territory in Glasswind Basin — the Ascendancy excavation, glassy synth textures, low strings, slow, curious, loopable

### control_network — The Control Network
- **File:** `godot-world-fracture/audio/score/m15/control_network.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Excavation observation | Restrained strings and industrial ambience | | Perimeter infiltration | Low electronic suspense and subtle percussion | | Control network combat | Hybrid orchestral action | | Research wing | Emotional piano and restrained strings | | Researcher recording | Atmospheric mystery score | | Lower Boundary Works reveal | Expansive ancient orche
- **Prompt:** Mysterious cinematic exploration music, the control network in Glasswind Basin — the Ascendancy excavation, glassy synth textures, low strings, slow, curious, loopable

### rescue — Rescue the Researchers
- **File:** `godot-world-fracture/audio/score/m15/rescue.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Excavation observation | Restrained strings and industrial ambience | | Perimeter infiltration | Low electronic suspense and subtle percussion | | Control network combat | Hybrid orchestral action | | Research wing | Emotional piano and restrained strings | | Researcher recording | Atmospheric mystery score | | Lower Boundary Works reveal | Expansive ancient orche
- **Prompt:** Cinematic tension, rescue the researchers in Glasswind Basin — the Ascendancy excavation, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### boundary_works — The Lower Boundary Works
- **File:** `godot-world-fracture/audio/score/m15/boundary_works.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Excavation observation | Restrained strings and industrial ambience | | Perimeter infiltration | Low electronic suspense and subtle percussion | | Control network combat | Hybrid orchestral action | | Research wing | Emotional piano and restrained strings | | Researcher recording | Atmospheric mystery score | | Lower Boundary Works reveal | Expansive ancient orche
- **Prompt:** Mysterious cinematic exploration music, the lower boundary works in Glasswind Basin — the Ascendancy excavation, glassy synth textures, low strings, slow, curious, loopable

### excavation_overseer — The Excavation Overseer
- **File:** `godot-world-fracture/audio/score/m15/excavation_overseer.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Overseer receives a harsh industrial combat theme with metallic percussion, aggressive brass and mechanical rhythm. Phase Two introduces rising strings and unstable electronic pulses. Phase Three layers the Fracture motif into the machinery's rhythm. As the Overseer draws directly from the boundary, the music becomes increasingly distorted. Its destruction is followed by a brief silence, then 
- **Prompt:** Epic cinematic boss battle music, the excavation overseer in Glasswind Basin — the Ascendancy excavation, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### cost_of_interference — The Cost of Interference
- **File:** `godot-world-fracture/audio/score/m15/cost_of_interference.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Excavation observation | Restrained strings and industrial ambience | | Perimeter infiltration | Low electronic suspense and subtle percussion | | Control network combat | Hybrid orchestral action | | Research wing | Emotional piano and restrained strings | | Researcher recording | Atmospheric mystery score | | Lower Boundary Works reveal | Expansive ancient orche
- **Prompt:** Dark minimal cinematic cue, the cost of interference in Glasswind Basin — the Ascendancy excavation, low drone, distant brass, near silence, slow, ominous, loopable

## Mission 150 — The First Meeting Ground

### where_the_agreement_began_150 — Where The Agreement Began
- **File:** `godot-world-fracture/audio/score/m150/where_the_agreement_began_150.ogg`
- **Direction (your script):** Where The Agreement Began
- **Prompt:** Mysterious cinematic exploration music, where the agreement began in The First Meeting Ground, glassy synth textures, low strings, slow, curious, loopable

### restore_the_six_monuments_150 — Restore The Six Monuments
- **File:** `godot-world-fracture/audio/score/m150/restore_the_six_monuments_150.ogg`
- **Direction (your script):** Restore The Six Monuments
- **Prompt:** Mysterious cinematic exploration music, restore the six monuments in The First Meeting Ground, glassy synth textures, low strings, slow, curious, loopable

### restore_the_six_monuments_co_150 — Restore The Six Monuments — Combat
- **File:** `godot-world-fracture/audio/score/m150/restore_the_six_monuments_co_150.ogg`
- **Direction (your script):** Restore The Six Monuments — Combat
- **Prompt:** Driving hybrid orchestral combat music, restore the six monuments — combat in The First Meeting Ground, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### witness_the_original_negotia_150 — Witness The Original Negotiation
- **File:** `godot-world-fracture/audio/score/m150/witness_the_original_negotia_150.ogg`
- **Direction (your script):** Witness The Original Negotiation
- **Prompt:** Mysterious cinematic exploration music, witness the original negotiation in The First Meeting Ground, glassy synth textures, low strings, slow, curious, loopable

### recover_the_four_negotiation_150 — Recover The Four Negotiation Records
- **File:** `godot-world-fracture/audio/score/m150/recover_the_four_negotiation_150.ogg`
- **Direction (your script):** Recover The Four Negotiation Records
- **Prompt:** Mysterious cinematic exploration music, recover the four negotiation records in The First Meeting Ground, glassy synth textures, low strings, slow, curious, loopable

### find_the_original_decision_r_150 — Find The Original Decision Record
- **File:** `godot-world-fracture/audio/score/m150/find_the_original_decision_r_150.ogg`
- **Direction (your script):** Find The Original Decision Record
- **Prompt:** Mysterious cinematic exploration music, find the original decision record in The First Meeting Ground, glassy synth textures, low strings, slow, curious, loopable

### stop_the_record_suppression_150 — Stop The Record Suppression
- **File:** `godot-world-fracture/audio/score/m150/stop_the_record_suppression_150.ogg`
- **Direction (your script):** Stop The Record Suppression
- **Prompt:** Driving hybrid orchestral combat music, stop the record suppression in The First Meeting Ground, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_pact_executor_150 — The Pact Executor
- **File:** `godot-world-fracture/audio/score/m150/the_pact_executor_150.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Pact Executor
- **Prompt:** Epic cinematic boss battle music, the pact executor in The First Meeting Ground, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### recover_the_final_testimony_150 — Recover The Final Testimony
- **File:** `godot-world-fracture/audio/score/m150/recover_the_final_testimony_150.ogg`
- **Direction (your script):** Recover The Final Testimony
- **Prompt:** Mysterious cinematic exploration music, recover the final testimony in The First Meeting Ground, glassy synth textures, low strings, slow, curious, loopable

### the_sixth_decision_150 — The Sixth Decision
- **File:** `godot-world-fracture/audio/score/m150/the_sixth_decision_150.ogg`
- **Direction (your script):** The Sixth Decision
- **Prompt:** Mysterious cinematic exploration music, the sixth decision in The First Meeting Ground, glassy synth textures, low strings, slow, curious, loopable

## Mission 152 — The Six Who Remained

### the_abandoned_refuge_152 — The abandoned refuge
- **File:** `godot-world-fracture/audio/score/m152/the_abandoned_refuge_152.ogg`
- **Direction (your script):** The abandoned refuge
- **Prompt:** Mysterious cinematic exploration music, the abandoned refuge in The Six Who Remained, glassy synth textures, low strings, slow, curious, loopable

### enter_the_refuge_152 — Enter the Refuge
- **File:** `godot-world-fracture/audio/score/m152/enter_the_refuge_152.ogg`
- **Direction (your script):** Enter the Refuge
- **Prompt:** Cinematic tension, enter the refuge in The Six Who Remained, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### the_five_departures_152 — The Five Departures
- **File:** `godot-world-fracture/audio/score/m152/the_five_departures_152.ogg`
- **Direction (your script):** The Five Departures
- **Prompt:** Mysterious cinematic exploration music, the five departures in The Six Who Remained, glassy synth textures, low strings, slow, curious, loopable

### the_hidden_sixth_chamber_152 — The Hidden Sixth Chamber
- **File:** `godot-world-fracture/audio/score/m152/the_hidden_sixth_chamber_152.ogg`
- **Direction (your script):** The Hidden Sixth Chamber
- **Prompt:** Mysterious cinematic exploration music, the hidden sixth chamber in The Six Who Remained, glassy synth textures, low strings, slow, curious, loopable

### the_unauthorized_authority_152 — The Unauthorized Authority
- **File:** `godot-world-fracture/audio/score/m152/the_unauthorized_authority_152.ogg`
- **Direction (your script):** The Unauthorized Authority
- **Prompt:** Mysterious cinematic exploration music, the unauthorized authority in The Six Who Remained, glassy synth textures, low strings, slow, curious, loopable

### the_refuge_executor_152 — The Refuge Executor
- **File:** `godot-world-fracture/audio/score/m152/the_refuge_executor_152.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Refuge Executor
- **Prompt:** Epic cinematic boss battle music, the refuge executor in The Six Who Remained, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### theron_s_last_testimony_152 — Theron's Last Testimony
- **File:** `godot-world-fracture/audio/score/m152/theron_s_last_testimony_152.ogg`
- **Direction (your script):** Theron's Last Testimony
- **Prompt:** Mysterious cinematic exploration music, theron's last testimony in The Six Who Remained, glassy synth textures, low strings, slow, curious, loopable

### the_unanswered_seat_152 — The unanswered seat
- **File:** `godot-world-fracture/audio/score/m152/the_unanswered_seat_152.ogg`
- **Direction (your script):** The unanswered seat
- **Prompt:** Mysterious cinematic exploration music, the unanswered seat in The Six Who Remained, glassy synth textures, low strings, slow, curious, loopable

## Mission 153 — The Silent Assembly

### a_meeting_that_never_ended_153 — A meeting that never ended
- **File:** `godot-world-fracture/audio/score/m153/a_meeting_that_never_ended_153.ogg`
- **Direction (your script):** A meeting that never ended
- **Prompt:** Mysterious cinematic exploration music, a meeting that never ended in The Silent Assembly, glassy synth textures, low strings, slow, curious, loopable

### reach_the_central_chamber_153 — Reach the Central Chamber
- **File:** `godot-world-fracture/audio/score/m153/reach_the_central_chamber_153.ogg`
- **Direction (your script):** Reach the Central Chamber
- **Prompt:** Cinematic tension, reach the central chamber in The Silent Assembly, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### reconstruct_the_final_meetin_153 — Reconstruct the Final Meeting
- **File:** `godot-world-fracture/audio/score/m153/reconstruct_the_final_meetin_153.ogg`
- **Direction (your script):** Reconstruct the Final Meeting
- **Prompt:** Mysterious cinematic exploration music, reconstruct the final meeting in The Silent Assembly, glassy synth textures, low strings, slow, curious, loopable

### find_the_seventh_voice_153 — Find the Seventh Voice
- **File:** `godot-world-fracture/audio/score/m153/find_the_seventh_voice_153.ogg`
- **Direction (your script):** Find the Seventh Voice
- **Prompt:** Mysterious cinematic exploration music, find the seventh voice in The Silent Assembly, glassy synth textures, low strings, slow, curious, loopable

### the_chamber_beneath_the_cham_153 — The Chamber Beneath the Chamber
- **File:** `godot-world-fracture/audio/score/m153/the_chamber_beneath_the_cham_153.ogg`
- **Direction (your script):** The Chamber Beneath the Chamber
- **Prompt:** Mysterious cinematic exploration music, the chamber beneath the chamber in The Silent Assembly, glassy synth textures, low strings, slow, curious, loopable

### confront_the_assembly_s_defe_153 — Confront the Assembly's Defense
- **File:** `godot-world-fracture/audio/score/m153/confront_the_assembly_s_defe_153.ogg`
- **Direction (your script):** Confront the Assembly's Defense
- **Prompt:** Driving hybrid orchestral combat music, confront the assembly's defense in The Silent Assembly, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_assembly_arbiter_153 — The Assembly Arbiter
- **File:** `godot-world-fracture/audio/score/m153/the_assembly_arbiter_153.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Assembly Arbiter
- **Prompt:** Epic cinematic boss battle music, the assembly arbiter in The Silent Assembly, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### hear_vael_s_recording_153 — Hear Vael's Recording
- **File:** `godot-world-fracture/audio/score/m153/hear_vael_s_recording_153.ogg`
- **Direction (your script):** Hear Vael's Recording
- **Prompt:** Mysterious cinematic exploration music, hear vael's recording in The Silent Assembly, glassy synth textures, low strings, slow, curious, loopable

### the_missing_custodian_153 — The missing custodian
- **File:** `godot-world-fracture/audio/score/m153/the_missing_custodian_153.ogg`
- **Direction (your script):** The missing custodian
- **Prompt:** Mysterious cinematic exploration music, the missing custodian in The Silent Assembly, glassy synth textures, low strings, slow, curious, loopable

## Mission 154 — The Last Observatory

### the_observatory_in_the_storm_154 — The observatory in the storm
- **File:** `godot-world-fracture/audio/score/m154/the_observatory_in_the_storm_154.ogg`
- **Direction (your script):** The observatory in the storm
- **Prompt:** Mysterious cinematic exploration music, the observatory in the storm in The Last Observatory, glassy synth textures, low strings, slow, curious, loopable

### restore_the_observatory_154 — Restore the Observatory
- **File:** `godot-world-fracture/audio/score/m154/restore_the_observatory_154.ogg`
- **Direction (your script):** Restore the Observatory
- **Prompt:** Mysterious cinematic exploration music, restore the observatory in The Last Observatory, glassy synth textures, low strings, slow, curious, loopable

### recover_vael_s_research_154 — Recover Vael's Research
- **File:** `godot-world-fracture/audio/score/m154/recover_vael_s_research_154.ogg`
- **Direction (your script):** Recover Vael's Research
- **Prompt:** Mysterious cinematic exploration music, recover vael's research in The Last Observatory, glassy synth textures, low strings, slow, curious, loopable

### descend_to_the_lower_array_154 — Descend to the Lower Array
- **File:** `godot-world-fracture/audio/score/m154/descend_to_the_lower_array_154.ogg`
- **Direction (your script):** Descend to the Lower Array
- **Prompt:** Cinematic tension, descend to the lower array in The Last Observatory, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### separate_vael_s_instructions_154 — Separate Vael's Instructions from the Network
- **File:** `godot-world-fracture/audio/score/m154/separate_vael_s_instructions_154.ogg`
- **Direction (your script):** Separate Vael's Instructions from the Network
- **Prompt:** Mysterious cinematic exploration music, separate vael's instructions from the network in The Last Observatory, glassy synth textures, low strings, slow, curious, loopable

### the_celestial_surveyor_154 — The Celestial Surveyor
- **File:** `godot-world-fracture/audio/score/m154/the_celestial_surveyor_154.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Celestial Surveyor
- **Prompt:** Epic cinematic boss battle music, the celestial surveyor in The Last Observatory, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### find_vael_154 — Find Vael
- **File:** `godot-world-fracture/audio/score/m154/find_vael_154.ogg`
- **Direction (your script):** Find Vael
- **Prompt:** Mysterious cinematic exploration music, find vael in The Last Observatory, glassy synth textures, low strings, slow, curious, loopable

### the_signal_predates_everythi_154 — The signal predates everything
- **File:** `godot-world-fracture/audio/score/m154/the_signal_predates_everythi_154.ogg`
- **Direction (your script):** The signal predates everything
- **Prompt:** Mysterious cinematic exploration music, the signal predates everything in The Last Observatory, glassy synth textures, low strings, slow, curious, loopable

## Mission 155 — The Unmoored Gate

### beyond_the_known_map_155 — Beyond the known map
- **File:** `godot-world-fracture/audio/score/m155/beyond_the_known_map_155.ogg`
- **Direction (your script):** Beyond the known map
- **Prompt:** Grand cinematic orchestral finale, beyond the known map in The Unmoored Gate, swelling brass and choir, wide and vast, 70 bpm, loopable

### reach_the_outer_gate_155 — Reach the Outer Gate
- **File:** `godot-world-fracture/audio/score/m155/reach_the_outer_gate_155.ogg`
- **Direction (your script):** Reach the Outer Gate
- **Prompt:** Cinematic tension, reach the outer gate in The Unmoored Gate, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### restore_the_three_anchors_155 — Restore the Three Anchors
- **File:** `godot-world-fracture/audio/score/m155/restore_the_three_anchors_155.ogg`
- **Direction (your script):** Restore the Three Anchors
- **Prompt:** Mysterious cinematic exploration music, restore the three anchors in The Unmoored Gate, glassy synth textures, low strings, slow, curious, loopable

### discover_the_original_inscri_155 — Discover the Original Inscription
- **File:** `godot-world-fracture/audio/score/m155/discover_the_original_inscri_155.ogg`
- **Direction (your script):** Discover the Original Inscription
- **Prompt:** Mysterious cinematic exploration music, discover the original inscription in The Unmoored Gate, glassy synth textures, low strings, slow, curious, loopable

### enter_the_gate_155 — Enter the Gate
- **File:** `godot-world-fracture/audio/score/m155/enter_the_gate_155.ogg`
- **Direction (your script):** Enter the Gate
- **Prompt:** Cinematic tension, enter the gate in The Unmoored Gate, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### find_vael_155 — Find Vael
- **File:** `godot-world-fracture/audio/score/m155/find_vael_155.ogg`
- **Direction (your script):** Find Vael
- **Prompt:** Mysterious cinematic exploration music, find vael in The Unmoored Gate, glassy synth textures, low strings, slow, curious, loopable

### the_unmoored_guardian_155 — The Unmoored Guardian
- **File:** `godot-world-fracture/audio/score/m155/the_unmoored_guardian_155.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Unmoored Guardian
- **Prompt:** Epic cinematic boss battle music, the unmoored guardian in The Unmoored Gate, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_truth_beneath_the_signal_155 — The Truth Beneath the Signal
- **File:** `godot-world-fracture/audio/score/m155/the_truth_beneath_the_signal_155.ogg`
- **Direction (your script):** The Truth Beneath the Signal
- **Prompt:** Mysterious cinematic exploration music, the truth beneath the signal in The Unmoored Gate, glassy synth textures, low strings, slow, curious, loopable

### the_gate_remembers_155 — The Gate remembers
- **File:** `godot-world-fracture/audio/score/m155/the_gate_remembers_155.ogg`
- **Direction (your script):** The Gate remembers
- **Prompt:** Restrained emotional cinematic underscore, the gate remembers in The Unmoored Gate, soft strings and piano, slow, loopable

## Mission 156 — The Origin Witness

### seven_positions_156 — Seven positions
- **File:** `godot-world-fracture/audio/score/m156/seven_positions_156.ogg`
- **Direction (your script):** Seven positions
- **Prompt:** Mysterious cinematic exploration music, seven positions in The Origin Witness, glassy synth textures, low strings, slow, curious, loopable

### recover_the_two_testimonies_156 — Recover the Two Testimonies
- **File:** `godot-world-fracture/audio/score/m156/recover_the_two_testimonies_156.ogg`
- **Direction (your script):** Recover the Two Testimonies
- **Prompt:** Mysterious cinematic exploration music, recover the two testimonies in The Origin Witness, glassy synth textures, low strings, slow, curious, loopable

### stabilize_the_six_independen_156 — Stabilize the Six Independent Fields
- **File:** `godot-world-fracture/audio/score/m156/stabilize_the_six_independen_156.ogg`
- **Direction (your script):** Stabilize the Six Independent Fields
- **Prompt:** Mysterious cinematic exploration music, stabilize the six independent fields in The Origin Witness, glassy synth textures, low strings, slow, curious, loopable

### acknowledge_the_seventh_witn_156 — Acknowledge the Seventh Witness
- **File:** `godot-world-fracture/audio/score/m156/acknowledge_the_seventh_witn_156.ogg`
- **Direction (your script):** Acknowledge the Seventh Witness
- **Prompt:** Mysterious cinematic exploration music, acknowledge the seventh witness in The Origin Witness, glassy synth textures, low strings, slow, curious, loopable

### enter_the_first_arrival_arch_156 — Enter the First Arrival Archive
- **File:** `godot-world-fracture/audio/score/m156/enter_the_first_arrival_arch_156.ogg`
- **Direction (your script):** Enter the First Arrival Archive
- **Prompt:** Cinematic tension, enter the first arrival archive in The Origin Witness, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### defend_the_origin_archive_156 — Defend the Origin Archive
- **File:** `godot-world-fracture/audio/score/m156/defend_the_origin_archive_156.ogg`
- **Direction (your script):** Defend the Origin Archive
- **Prompt:** Driving hybrid orchestral combat music, defend the origin archive in The Origin Witness, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_first_witness_guardian_156 — The First Witness Guardian
- **File:** `godot-world-fracture/audio/score/m156/the_first_witness_guardian_156.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The First Witness Guardian
- **Prompt:** Epic cinematic boss battle music, the first witness guardian in The Origin Witness, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### hear_the_origin_witness_156 — Hear the Origin Witness
- **File:** `godot-world-fracture/audio/score/m156/hear_the_origin_witness_156.ogg`
- **Direction (your script):** Hear the Origin Witness
- **Prompt:** Mysterious cinematic exploration music, hear the origin witness in The Origin Witness, glassy synth textures, low strings, slow, curious, loopable

### the_first_threshold_156 — The first threshold
- **File:** `godot-world-fracture/audio/score/m156/the_first_threshold_156.ogg`
- **Direction (your script):** The first threshold
- **Prompt:** Mysterious cinematic exploration music, the first threshold in The Origin Witness, glassy synth textures, low strings, slow, curious, loopable

## Mission 157 — The First Threshold

### the_place_nobody_returned_to_157 — The place nobody returned to
- **File:** `godot-world-fracture/audio/score/m157/the_place_nobody_returned_to_157.ogg`
- **Direction (your script):** The place nobody returned to
- **Prompt:** Mysterious cinematic exploration music, the place nobody returned to in The First Threshold, glassy synth textures, low strings, slow, curious, loopable

### establish_the_expedition_per_157 — Establish the expedition perimeter
- **File:** `godot-world-fracture/audio/score/m157/establish_the_expedition_per_157.ogg`
- **Direction (your script):** Establish the expedition perimeter
- **Prompt:** Cinematic tension, establish the expedition perimeter in The First Threshold, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### recover_the_first_expedition_157 — Recover the first expedition records
- **File:** `godot-world-fracture/audio/score/m157/recover_the_first_expedition_157.ogg`
- **Direction (your script):** Recover the first expedition records
- **Prompt:** Mysterious cinematic exploration music, recover the first expedition records in The First Threshold, glassy synth textures, low strings, slow, curious, loopable

### rescue_the_expedition_surviv_157 — Rescue the expedition survivor
- **File:** `godot-world-fracture/audio/score/m157/rescue_the_expedition_surviv_157.ogg`
- **Direction (your script):** Rescue the expedition survivor
- **Prompt:** Mysterious cinematic exploration music, rescue the expedition survivor in The First Threshold, glassy synth textures, low strings, slow, curious, loopable

### stop_the_observation_cycle_157 — Stop the observation cycle
- **File:** `godot-world-fracture/audio/score/m157/stop_the_observation_cycle_157.ogg`
- **Direction (your script):** Stop the observation cycle
- **Prompt:** Driving hybrid orchestral combat music, stop the observation cycle in The First Threshold, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### investigate_the_central_stru_157 — Investigate the central structure
- **File:** `godot-world-fracture/audio/score/m157/investigate_the_central_stru_157.ogg`
- **Direction (your script):** Investigate the central structure
- **Prompt:** Mysterious cinematic exploration music, investigate the central structure in The First Threshold, glassy synth textures, low strings, slow, curious, loopable

### the_threshold_sentinel_157 — The Threshold Sentinel
- **File:** `godot-world-fracture/audio/score/m157/the_threshold_sentinel_157.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Threshold Sentinel
- **Prompt:** Epic cinematic boss battle music, the threshold sentinel in The First Threshold, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_first_researchers_157 — The first researchers
- **File:** `godot-world-fracture/audio/score/m157/the_first_researchers_157.ogg`
- **Direction (your script):** The first researchers
- **Prompt:** Mysterious cinematic exploration music, the first researchers in The First Threshold, glassy synth textures, low strings, slow, curious, loopable

### the_first_meridian_157 — The First Meridian
- **File:** `godot-world-fracture/audio/score/m157/the_first_meridian_157.ogg`
- **Direction (your script):** The First Meridian
- **Prompt:** Mysterious cinematic exploration music, the first meridian in The First Threshold, glassy synth textures, low strings, slow, curious, loopable

## Mission 158 — The First Meridian

### the_convergence_158 — The convergence
- **File:** `godot-world-fracture/audio/score/m158/the_convergence_158.ogg`
- **Direction (your script):** The convergence
- **Prompt:** Mysterious cinematic exploration music, the convergence in The First Meridian, glassy synth textures, low strings, slow, curious, loopable

### follow_the_six_observation_p_158 — Follow the six observation paths
- **File:** `godot-world-fracture/audio/score/m158/follow_the_six_observation_p_158.ogg`
- **Direction (your script):** Follow the six observation paths
- **Prompt:** Cinematic tension, follow the six observation paths in The First Meridian, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### the_missing_research_station_158 — The missing research station
- **File:** `godot-world-fracture/audio/score/m158/the_missing_research_station_158.ogg`
- **Direction (your script):** The missing research station
- **Prompt:** Mysterious cinematic exploration music, the missing research station in The First Meridian, glassy synth textures, low strings, slow, curious, loopable

### the_observation_theft_158 — The observation theft
- **File:** `godot-world-fracture/audio/score/m158/the_observation_theft_158.ogg`
- **Direction (your script):** The observation theft
- **Prompt:** Mysterious cinematic exploration music, the observation theft in The First Meridian, glassy synth textures, low strings, slow, curious, loopable

### defend_the_convergence_chamb_158 — Defend the convergence chamber
- **File:** `godot-world-fracture/audio/score/m158/defend_the_convergence_chamb_158.ogg`
- **Direction (your script):** Defend the convergence chamber
- **Prompt:** Driving hybrid orchestral combat music, defend the convergence chamber in The First Meridian, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_meridian_conductor_158 — The Meridian Conductor
- **File:** `godot-world-fracture/audio/score/m158/the_meridian_conductor_158.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Meridian Conductor
- **Prompt:** Epic cinematic boss battle music, the meridian conductor in The First Meridian, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_first_meridian_record_158 — The First Meridian record
- **File:** `godot-world-fracture/audio/score/m158/the_first_meridian_record_158.ogg`
- **Direction (your script):** The First Meridian record
- **Prompt:** Mysterious cinematic exploration music, the first meridian record in The First Meridian, glassy synth textures, low strings, slow, curious, loopable

### the_seventh_observation_158 — The seventh observation
- **File:** `godot-world-fracture/audio/score/m158/the_seventh_observation_158.ogg`
- **Direction (your script):** The seventh observation
- **Prompt:** Mysterious cinematic exploration music, the seventh observation in The First Meridian, glassy synth textures, low strings, slow, curious, loopable

### what_the_network_concealed_158 — What the network concealed
- **File:** `godot-world-fracture/audio/score/m158/what_the_network_concealed_158.ogg`
- **Direction (your script):** What the network concealed
- **Prompt:** Mysterious cinematic exploration music, what the network concealed in The First Meridian, glassy synth textures, low strings, slow, curious, loopable

## Mission 16 — The Second Boundary

### final_warning — The Final Warning
- **File:** `godot-world-fracture/audio/score/m16/final_warning.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening briefing | Restrained strings, low brass and the campaign war motif | | Excavation assault | Largescale orchestral action with layered percussion | | Drilling machinery encounters | Industrial hybrid score with rising tension | | Ancient trial | Fivenote motif, piano and evolving orchestral textures | | Harbinger appearance | Dark antagonist theme with res
- **Prompt:** Dark minimal cinematic cue, the final warning in Glasswind Basin — the second boundary, low drone, distant brass, near silence, slow, ominous, loopable

### boundary_assault — Break the Outer Defenses
- **File:** `godot-world-fracture/audio/score/m16/boundary_assault.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening briefing | Restrained strings, low brass and the campaign war motif | | Excavation assault | Largescale orchestral action with layered percussion | | Drilling machinery encounters | Industrial hybrid score with rising tension | | Ancient trial | Fivenote motif, piano and evolving orchestral textures | | Harbinger appearance | Dark antagonist theme with res
- **Prompt:** Driving hybrid orchestral combat music, break the outer defenses in Glasswind Basin — the second boundary, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### ancient_trial — The Ancient Trial
- **File:** `godot-world-fracture/audio/score/m16/ancient_trial.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening briefing | Restrained strings, low brass and the campaign war motif | | Excavation assault | Largescale orchestral action with layered percussion | | Drilling machinery encounters | Industrial hybrid score with rising tension | | Ancient trial | Fivenote motif, piano and evolving orchestral textures | | Harbinger appearance | Dark antagonist theme with res
- **Prompt:** Mysterious cinematic exploration music, the ancient trial in Glasswind Basin — the second boundary, glassy synth textures, low strings, slow, curious, loopable

### harbingers_chosen — Harbinger's Chosen
- **File:** `godot-world-fracture/audio/score/m16/harbingers_chosen.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The boss theme begins with Harbinger's antagonist motif, supported by heavy orchestral brass and aggressive percussion. Phase Two introduces the Fracture motif, distorted and layered with rapid strings and electronic pulses. Phase Three combines both themes into a full cinematic battle arrangement. At the moment the connection is severed, the music stops. A deep resonant sound from the boundary re
- **Prompt:** Epic cinematic boss battle music, harbinger's chosen in Glasswind Basin — the second boundary, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### boundary_stabilized — Stabilize the Second Boundary
- **File:** `godot-world-fracture/audio/score/m16/boundary_stabilized.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening briefing | Restrained strings, low brass and the campaign war motif | | Excavation assault | Largescale orchestral action with layered percussion | | Drilling machinery encounters | Industrial hybrid score with rising tension | | Ancient trial | Fivenote motif, piano and evolving orchestral textures | | Harbinger appearance | Dark antagonist theme with res
- **Prompt:** Driving hybrid orchestral combat music, stabilize the second boundary in Glasswind Basin — the second boundary, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### war_expands — The War Expands
- **File:** `godot-world-fracture/audio/score/m16/war_expands.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening briefing | Restrained strings, low brass and the campaign war motif | | Excavation assault | Largescale orchestral action with layered percussion | | Drilling machinery encounters | Industrial hybrid score with rising tension | | Ancient trial | Fivenote motif, piano and evolving orchestral textures | | Harbinger appearance | Dark antagonist theme with res
- **Prompt:** Grand cinematic orchestral finale, the war expands in Glasswind Basin — the second boundary, swelling brass and choir, wide and vast, 70 bpm, loopable

## Mission 17 — A World Out of Balance

### out_of_balance — The World Is Changing
- **File:** `godot-world-fracture/audio/score/m17/out_of_balance.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Planetary montage | Expansive orchestral theme with subtle regional variations | | Haven01 briefing | Restrained strings and investigative electronics | | Forest investigation | Atmospheric woodwinds, piano and natural ambience | | Patrol rescue | Urgent hybrid orchestral action | | Settlement scenes | Emotional piano and warm strings | | Generator defense | Drivi
- **Prompt:** Mysterious cinematic exploration music, the world is changing in The eastern transit settlement, glassy synth textures, low strings, slow, curious, loopable

### forest_road_mystery — The Evacuation Road
- **File:** `godot-world-fracture/audio/score/m17/forest_road_mystery.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Planetary montage | Expansive orchestral theme with subtle regional variations | | Haven01 briefing | Restrained strings and investigative electronics | | Forest investigation | Atmospheric woodwinds, piano and natural ambience | | Patrol rescue | Urgent hybrid orchestral action | | Settlement scenes | Emotional piano and warm strings | | Generator defense | Drivi
- **Prompt:** Mysterious cinematic exploration music, the evacuation road in The eastern transit settlement, glassy synth textures, low strings, slow, curious, loopable

### forest_road — The Forest Road
- **File:** `godot-world-fracture/audio/score/m17/forest_road.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Planetary montage | Expansive orchestral theme with subtle regional variations | | Haven01 briefing | Restrained strings and investigative electronics | | Forest investigation | Atmospheric woodwinds, piano and natural ambience | | Patrol rescue | Urgent hybrid orchestral action | | Settlement scenes | Emotional piano and warm strings | | Generator defense | Drivi
- **Prompt:** Driving hybrid orchestral combat music, the forest road in The eastern transit settlement, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### settlement — The Settlement's Problem
- **File:** `godot-world-fracture/audio/score/m17/settlement.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Planetary montage | Expansive orchestral theme with subtle regional variations | | Haven01 briefing | Restrained strings and investigative electronics | | Forest investigation | Atmospheric woodwinds, piano and natural ambience | | Patrol rescue | Urgent hybrid orchestral action | | Settlement scenes | Emotional piano and warm strings | | Generator defense | Drivi
- **Prompt:** Mysterious cinematic exploration music, the settlement's problem in The eastern transit settlement, glassy synth textures, low strings, slow, curious, loopable

### hollow_sentinel — The Hollow Sentinel
- **File:** `godot-world-fracture/audio/score/m17/hollow_sentinel.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Hollow Sentinel's theme begins with low strings, woodwind textures and distant metallic percussion. It should feel ancient and tragic rather than purely hostile. Phase Two introduces heavier percussion and rising orchestral layers as the forest becomes unstable. Phase Three uses a powerful orchestral arrangement with the Fracture motif woven into the rhythm. When the core breaks, the music tra
- **Prompt:** Epic cinematic boss battle music, the hollow sentinel in The eastern transit settlement, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### forest_warning — A Warning from the Forest
- **File:** `godot-world-fracture/audio/score/m17/forest_warning.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Planetary montage | Expansive orchestral theme with subtle regional variations | | Haven01 briefing | Restrained strings and investigative electronics | | Forest investigation | Atmospheric woodwinds, piano and natural ambience | | Patrol rescue | Urgent hybrid orchestral action | | Settlement scenes | Emotional piano and warm strings | | Generator defense | Drivi
- **Prompt:** Dark minimal cinematic cue, a warning from the forest in The eastern transit settlement, low drone, distant brass, near silence, slow, ominous, loopable

## Mission 18 — The Forgotten Custodian

### message_from_dead — A Message from the Dead
- **File:** `godot-world-fracture/audio/score/m18/message_from_dead.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Research briefing | Restrained investigative score | | Forest approach | Atmospheric strings and natural ambience | | Sanctuary entrance | Ancient choir and low orchestral textures | | Hall of Names | Minimal piano and resonant percussion | | Moving Foundation | Rhythmic strings and suspense percussion | | Unfinished Record | Mysterious fivenote motif | | Custodia
- **Prompt:** Mysterious cinematic exploration music, a message from the dead in The northern forest sanctuary, glassy synth textures, low strings, slow, curious, loopable

### forgotten_sanctuary — Find the Forgotten Sanctuary
- **File:** `godot-world-fracture/audio/score/m18/forgotten_sanctuary.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Research briefing | Restrained investigative score | | Forest approach | Atmospheric strings and natural ambience | | Sanctuary entrance | Ancient choir and low orchestral textures | | Hall of Names | Minimal piano and resonant percussion | | Moving Foundation | Rhythmic strings and suspense percussion | | Unfinished Record | Mysterious fivenote motif | | Custodia
- **Prompt:** Cinematic tension, find the forgotten sanctuary in The northern forest sanctuary, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### sanctuary_defenders — The Sanctuary Defenders
- **File:** `godot-world-fracture/audio/score/m18/sanctuary_defenders.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Research briefing | Restrained investigative score | | Forest approach | Atmospheric strings and natural ambience | | Sanctuary entrance | Ancient choir and low orchestral textures | | Hall of Names | Minimal piano and resonant percussion | | Moving Foundation | Rhythmic strings and suspense percussion | | Unfinished Record | Mysterious fivenote motif | | Custodia
- **Prompt:** Driving hybrid orchestral combat music, the sanctuary defenders in The northern forest sanctuary, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### custodians_path — The Custodian's Path
- **File:** `godot-world-fracture/audio/score/m18/custodians_path.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Research briefing | Restrained investigative score | | Forest approach | Atmospheric strings and natural ambience | | Sanctuary entrance | Ancient choir and low orchestral textures | | Hall of Names | Minimal piano and resonant percussion | | Moving Foundation | Rhythmic strings and suspense percussion | | Unfinished Record | Mysterious fivenote motif | | Custodia
- **Prompt:** Mysterious cinematic exploration music, the custodian's path in The northern forest sanctuary, glassy synth textures, low strings, slow, curious, loopable

### forgotten_custodian — The Forgotten Custodian
- **File:** `godot-world-fracture/audio/score/m18/forgotten_custodian.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Custodian's music should feel different from the mechanical bosses. Its opening theme uses deep strings, restrained choir and a slow fivenote motif. Phase Two introduces a stronger orchestral rhythm and a more personal melodic line, suggesting that this enemy is not simply a machine. Phase Three uses full brass and strings, but the melody becomes increasingly sorrowful. After defeat, the music
- **Prompt:** Epic cinematic boss battle music, the forgotten custodian in The northern forest sanctuary, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### history_buried — A History Deliberately Buried
- **File:** `godot-world-fracture/audio/score/m18/history_buried.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Research briefing | Restrained investigative score | | Forest approach | Atmospheric strings and natural ambience | | Sanctuary entrance | Ancient choir and low orchestral textures | | Hall of Names | Minimal piano and resonant percussion | | Moving Foundation | Rhythmic strings and suspense percussion | | Unfinished Record | Mysterious fivenote motif | | Custodia
- **Prompt:** Dark minimal cinematic cue, a history deliberately buried in The northern forest sanctuary, low drone, distant brass, near silence, slow, ominous, loopable

## Mission 19 — The Truth Beneath the First Seal

### return_beginning — Returning to the Beginning
- **File:** `godot-world-fracture/audio/score/m19/return_beginning.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Aetherion return | Main campaign theme with a warmer, victorious arrangement | | Ascendancy attack | Largescale orchestral war music | | Vault entrance | Deep ancient choir, low strings and resonant ambience | | Agreement memory | Restrained strings and fivenote motif | | Disagreement memory | Conflicting orchestral melodies and subtle percussion | | Missing Custo
- **Prompt:** Mysterious cinematic exploration music, returning to the beginning in Aetherion — beneath the First Seal, glassy synth textures, low strings, slow, curious, loopable

### ascendancy_interruption — The Ascendancy Interruption
- **File:** `godot-world-fracture/audio/score/m19/ascendancy_interruption.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Aetherion return | Main campaign theme with a warmer, victorious arrangement | | Ascendancy attack | Largescale orchestral war music | | Vault entrance | Deep ancient choir, low strings and resonant ambience | | Agreement memory | Restrained strings and fivenote motif | | Disagreement memory | Conflicting orchestral melodies and subtle percussion | | Missing Custo
- **Prompt:** Driving hybrid orchestral combat music, the ascendancy interruption in Aetherion — beneath the First Seal, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### memory_vault — The Subterranean Memory Vault
- **File:** `godot-world-fracture/audio/score/m19/memory_vault.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Aetherion return | Main campaign theme with a warmer, victorious arrangement | | Ascendancy attack | Largescale orchestral war music | | Vault entrance | Deep ancient choir, low strings and resonant ambience | | Agreement memory | Restrained strings and fivenote motif | | Disagreement memory | Conflicting orchestral melodies and subtle percussion | | Missing Custo
- **Prompt:** Cinematic tension, the subterranean memory vault in Aetherion — beneath the First Seal, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### missing_history — Reconstruct the Missing History
- **File:** `godot-world-fracture/audio/score/m19/missing_history.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Aetherion return | Main campaign theme with a warmer, victorious arrangement | | Ascendancy attack | Largescale orchestral war music | | Vault entrance | Deep ancient choir, low strings and resonant ambience | | Agreement memory | Restrained strings and fivenote motif | | Disagreement memory | Conflicting orchestral melodies and subtle percussion | | Missing Custo
- **Prompt:** Mysterious cinematic exploration music, reconstruct the missing history in Aetherion — beneath the First Seal, glassy synth textures, low strings, slow, curious, loopable

### keeper_confrontation — The Confrontation
- **File:** `godot-world-fracture/audio/score/m19/keeper_confrontation.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Aetherion return | Main campaign theme with a warmer, victorious arrangement | | Ascendancy attack | Largescale orchestral war music | | Vault entrance | Deep ancient choir, low strings and resonant ambience | | Agreement memory | Restrained strings and fivenote motif | | Disagreement memory | Conflicting orchestral melodies and subtle percussion | | Missing Custo
- **Prompt:** Mysterious cinematic exploration music, the confrontation in Aetherion — beneath the First Seal, glassy synth textures, low strings, slow, curious, loopable

### memory_warden — The Memory Warden
- **File:** `godot-world-fracture/audio/score/m19/memory_warden.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Memory Warden's theme combines the ancient fivenote motif with fragmented orchestral melodies. Phase One uses deep brass, measured percussion and restrained choir. Phase Two introduces overlapping musical patterns, reversed strings and shifting electronic textures to represent the fragmented memories. Phase Three combines the campaign's ancient and Fracture motifs into a full orchestral confro
- **Prompt:** Epic cinematic boss battle music, the memory warden in Aetherion — beneath the First Seal, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### someone_listening — Someone Else Is Listening
- **File:** `godot-world-fracture/audio/score/m19/someone_listening.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Aetherion return | Main campaign theme with a warmer, victorious arrangement | | Ascendancy attack | Largescale orchestral war music | | Vault entrance | Deep ancient choir, low strings and resonant ambience | | Agreement memory | Restrained strings and fivenote motif | | Disagreement memory | Conflicting orchestral melodies and subtle percussion | | Missing Custo
- **Prompt:** Dark minimal cinematic cue, someone else is listening in Aetherion — beneath the First Seal, low drone, distant brass, near silence, slow, ominous, loopable

## Mission 20 — The Road That Remembers

### road_coordinates — The Coordinates
- **File:** `godot-world-fracture/audio/score/m20/road_coordinates.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening coordinates | Restrained low strings, distant metallic pulses, and a slowly developing fivenote motif. | | First convoy departure | Expansive orchestral percussion with rhythmic strings and restrained electronic bass. | | Road ambush | Fast hybrid action score; driving percussion, aggressive strings, and sharp brass accents. | | Nomad Crossing | 
- **Prompt:** Mysterious cinematic exploration music, the coordinates in The Meridian road, glassy synth textures, low strings, slow, curious, loopable

### survey_convoy — Protect the Survey Convoy
- **File:** `godot-world-fracture/audio/score/m20/survey_convoy.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening coordinates | Restrained low strings, distant metallic pulses, and a slowly developing fivenote motif. | | First convoy departure | Expansive orchestral percussion with rhythmic strings and restrained electronic bass. | | Road ambush | Fast hybrid action score; driving percussion, aggressive strings, and sharp brass accents. | | Nomad Crossing | 
- **Prompt:** Driving hybrid orchestral combat music, protect the survey convoy in The Meridian road, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### nomad_crossing — Nomad Crossing
- **File:** `godot-world-fracture/audio/score/m20/nomad_crossing.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening coordinates | Restrained low strings, distant metallic pulses, and a slowly developing fivenote motif. | | First convoy departure | Expansive orchestral percussion with rhythmic strings and restrained electronic bass. | | Road ambush | Fast hybrid action score; driving percussion, aggressive strings, and sharp brass accents. | | Nomad Crossing | 
- **Prompt:** Cinematic tension, nomad crossing in The Meridian road, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### buried_meridian — The Buried Meridian
- **File:** `godot-world-fracture/audio/score/m20/buried_meridian.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening coordinates | Restrained low strings, distant metallic pulses, and a slowly developing fivenote motif. | | First convoy departure | Expansive orchestral percussion with rhythmic strings and restrained electronic bass. | | Road ambush | Fast hybrid action score; driving percussion, aggressive strings, and sharp brass accents. | | Nomad Crossing | 
- **Prompt:** Mysterious cinematic exploration music, the buried meridian in The Meridian road, glassy synth textures, low strings, slow, curious, loopable

### cartographer_engine — The Cartographer Engine
- **File:** `godot-world-fracture/audio/score/m20/cartographer_engine.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening coordinates | Restrained low strings, distant metallic pulses, and a slowly developing fivenote motif. | | First convoy departure | Expansive orchestral percussion with rhythmic strings and restrained electronic bass. | | Road ambush | Fast hybrid action score; driving percussion, aggressive strings, and sharp brass accents. | | Nomad Crossing | 
- **Prompt:** Epic cinematic boss battle music, the cartographer engine in The Meridian road, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### road_remembers — Something Remembers
- **File:** `godot-world-fracture/audio/score/m20/road_remembers.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening coordinates | Restrained low strings, distant metallic pulses, and a slowly developing fivenote motif. | | First convoy departure | Expansive orchestral percussion with rhythmic strings and restrained electronic bass. | | Road ambush | Fast hybrid action score; driving percussion, aggressive strings, and sharp brass accents. | | Nomad Crossing | 
- **Prompt:** Mysterious cinematic exploration music, something remembers in The Meridian road, glassy synth textures, low strings, slow, curious, loopable

## Mission 21 — The Borrowed Voices

### borrowed_voices — The Voice on the Radio
- **File:** `godot-world-fracture/audio/score/m21/borrowed_voices.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening city panorama | Modern orchestralelectronic hybrid with restrained synth pulses and cinematic strings. | | Captain Cole transmission | Briefly introduce Cole's established memorial motif, played with muted piano and low strings. | | Transit station investigation | Tense rhythmic percussion and subtle electronic textures. | | Residential tower | W
- **Prompt:** Mysterious cinematic exploration music, the voice on the radio in Nexus City — the broadcast network, glassy synth textures, low strings, slow, curious, loopable

### follow_transmission — Follow the Transmission
- **File:** `godot-world-fracture/audio/score/m21/follow_transmission.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening city panorama | Modern orchestralelectronic hybrid with restrained synth pulses and cinematic strings. | | Captain Cole transmission | Briefly introduce Cole's established memorial motif, played with muted piano and low strings. | | Transit station investigation | Tense rhythmic percussion and subtle electronic textures. | | Residential tower | W
- **Prompt:** Mysterious cinematic exploration music, follow the transmission in Nexus City — the broadcast network, glassy synth textures, low strings, slow, curious, loopable

### tower_infiltration — The Tower Infiltration
- **File:** `godot-world-fracture/audio/score/m21/tower_infiltration.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening city panorama | Modern orchestralelectronic hybrid with restrained synth pulses and cinematic strings. | | Captain Cole transmission | Briefly introduce Cole's established memorial motif, played with muted piano and low strings. | | Transit station investigation | Tense rhythmic percussion and subtle electronic textures. | | Residential tower | W
- **Prompt:** Mysterious cinematic exploration music, the tower infiltration in Nexus City — the broadcast network, glassy synth textures, low strings, slow, curious, loopable

### voice_shouldnt_exist — The Voice That Shouldn't Exist
- **File:** `godot-world-fracture/audio/score/m21/voice_shouldnt_exist.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening city panorama | Modern orchestralelectronic hybrid with restrained synth pulses and cinematic strings. | | Captain Cole transmission | Briefly introduce Cole's established memorial motif, played with muted piano and low strings. | | Transit station investigation | Tense rhythmic percussion and subtle electronic textures. | | Residential tower | W
- **Prompt:** Mysterious cinematic exploration music, the voice that shouldn't exist in Nexus City — the broadcast network, glassy synth textures, low strings, slow, curious, loopable

### signal_broker — The Signal Broker
- **File:** `godot-world-fracture/audio/score/m21/signal_broker.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening city panorama | Modern orchestralelectronic hybrid with restrained synth pulses and cinematic strings. | | Captain Cole transmission | Briefly introduce Cole's established memorial motif, played with muted piano and low strings. | | Transit station investigation | Tense rhythmic percussion and subtle electronic textures. | | Residential tower | W
- **Prompt:** Epic cinematic boss battle music, the signal broker in Nexus City — the broadcast network, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### keeper_message — A Message for the First Keeper
- **File:** `godot-world-fracture/audio/score/m21/keeper_message.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening city panorama | Modern orchestralelectronic hybrid with restrained synth pulses and cinematic strings. | | Captain Cole transmission | Briefly introduce Cole's established memorial motif, played with muted piano and low strings. | | Transit station investigation | Tense rhythmic percussion and subtle electronic textures. | | Residential tower | W
- **Prompt:** Mysterious cinematic exploration music, a message for the first keeper in Nexus City — the broadcast network, glassy synth textures, low strings, slow, curious, loopable

## Mission 22 — The Keeper's Debt

### keepers_debt — Beneath the Ocean
- **File:** `godot-world-fracture/audio/score/m22/keepers_debt.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening underwater approach | Expansive atmospheric strings, low choir, and deep resonant tones suggesting the scale of Thalassia. | | Thalassia docking | Restrained orchestral theme with soft piano and subtle futuristic textures. | | First Keeper warning | Introduce the fivenote motif with low strings and a distant choir. | | Transit network exploration
- **Prompt:** Restrained emotional cinematic underscore, beneath the ocean in Thalassia — the Hall of Witnesses, soft strings and piano, slow, loopable

### city_warning — The City's Warning
- **File:** `godot-world-fracture/audio/score/m22/city_warning.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening underwater approach | Expansive atmospheric strings, low choir, and deep resonant tones suggesting the scale of Thalassia. | | Thalassia docking | Restrained orchestral theme with soft piano and subtle futuristic textures. | | First Keeper warning | Introduce the fivenote motif with low strings and a distant choir. | | Transit network exploration
- **Prompt:** Cinematic tension, the city's warning in Thalassia — the Hall of Witnesses, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### sunken_transit — The Sunken Transit Network
- **File:** `godot-world-fracture/audio/score/m22/sunken_transit.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening underwater approach | Expansive atmospheric strings, low choir, and deep resonant tones suggesting the scale of Thalassia. | | Thalassia docking | Restrained orchestral theme with soft piano and subtle futuristic textures. | | First Keeper warning | Introduce the fivenote motif with low strings and a distant choir. | | Transit network exploration
- **Prompt:** Mysterious cinematic exploration music, the sunken transit network in Thalassia — the Hall of Witnesses, glassy synth textures, low strings, slow, curious, loopable

### hall_of_witnesses — The Hall of Witnesses
- **File:** `godot-world-fracture/audio/score/m22/hall_of_witnesses.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening underwater approach | Expansive atmospheric strings, low choir, and deep resonant tones suggesting the scale of Thalassia. | | Thalassia docking | Restrained orchestral theme with soft piano and subtle futuristic textures. | | First Keeper warning | Introduce the fivenote motif with low strings and a distant choir. | | Transit network exploration
- **Prompt:** Mysterious cinematic exploration music, the hall of witnesses in Thalassia — the Hall of Witnesses, glassy synth textures, low strings, slow, curious, loopable

### oathbound_executor — The Oathbound Executor
- **File:** `godot-world-fracture/audio/score/m22/oathbound_executor.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening underwater approach | Expansive atmospheric strings, low choir, and deep resonant tones suggesting the scale of Thalassia. | | Thalassia docking | Restrained orchestral theme with soft piano and subtle futuristic textures. | | First Keeper warning | Introduce the fivenote motif with low strings and a distant choir. | | Transit network exploration
- **Prompt:** Epic cinematic boss battle music, the oathbound executor in Thalassia — the Hall of Witnesses, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### cost_of_silence — The Cost of Silence
- **File:** `godot-world-fracture/audio/score/m22/cost_of_silence.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening underwater approach | Expansive atmospheric strings, low choir, and deep resonant tones suggesting the scale of Thalassia. | | Thalassia docking | Restrained orchestral theme with soft piano and subtle futuristic textures. | | First Keeper warning | Introduce the fivenote motif with low strings and a distant choir. | | Transit network exploration
- **Prompt:** Dark minimal cinematic cue, the cost of silence in Thalassia — the Hall of Witnesses, low drone, distant brass, near silence, slow, ominous, loopable

## Mission 23 — The Fifth Signal

### fifth_signal — The World Responds
- **File:** `godot-world-fracture/audio/score/m23/fifth_signal.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Three simultaneous attacks | Urgent orchestral percussion, rapidly layered strings, and rising brass. | | Strategic selection | Restrained tactical score, with distinct musical accents for each operation. | | Archive convoy | Fast cinematic action with rhythmic percussion and driving strings. | | Eastern Relay defense | Largescale war score with powerful
- **Prompt:** Mysterious cinematic exploration music, the world responds in The Eastern Relay District and the Aetherion Observatory, glassy synth textures, low strings, slow, curious, loopable

### selected_operation — The Selected Operation
- **File:** `godot-world-fracture/audio/score/m23/selected_operation.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Three simultaneous attacks | Urgent orchestral percussion, rapidly layered strings, and rising brass. | | Strategic selection | Restrained tactical score, with distinct musical accents for each operation. | | Archive convoy | Fast cinematic action with rhythmic percussion and driving strings. | | Eastern Relay defense | Largescale war score with powerful
- **Prompt:** Driving hybrid orchestral combat music, the selected operation in The Eastern Relay District and the Aetherion Observatory, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### four_transmissions — The Four Transmissions
- **File:** `godot-world-fracture/audio/score/m23/four_transmissions.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Three simultaneous attacks | Urgent orchestral percussion, rapidly layered strings, and rising brass. | | Strategic selection | Restrained tactical score, with distinct musical accents for each operation. | | Archive convoy | Fast cinematic action with rhythmic percussion and driving strings. | | Eastern Relay defense | Largescale war score with powerful
- **Prompt:** Mysterious cinematic exploration music, the four transmissions in The Eastern Relay District and the Aetherion Observatory, glassy synth textures, low strings, slow, curious, loopable

### signal_marshal — The Ascendancy Signal Marshal
- **File:** `godot-world-fracture/audio/score/m23/signal_marshal.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Three simultaneous attacks | Urgent orchestral percussion, rapidly layered strings, and rising brass. | | Strategic selection | Restrained tactical score, with distinct musical accents for each operation. | | Archive convoy | Fast cinematic action with rhythmic percussion and driving strings. | | Eastern Relay defense | Largescale war score with powerful
- **Prompt:** Epic cinematic boss battle music, the ascendancy signal marshal in The Eastern Relay District and the Aetherion Observatory, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### missing_component — The Missing Component
- **File:** `godot-world-fracture/audio/score/m23/missing_component.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Three simultaneous attacks | Urgent orchestral percussion, rapidly layered strings, and rising brass. | | Strategic selection | Restrained tactical score, with distinct musical accents for each operation. | | Archive convoy | Fast cinematic action with rhythmic percussion and driving strings. | | Eastern Relay defense | Largescale war score with powerful
- **Prompt:** Mysterious cinematic exploration music, the missing component in The Eastern Relay District and the Aetherion Observatory, glassy synth textures, low strings, slow, curious, loopable

## Mission 24 — The City Beneath the Dust

### ground_opens — The Ground Opens
- **File:** `godot-world-fracture/audio/score/m24/ground_opens.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Desert expedition | Broad orchestral strings, distant percussion, and restrained atmospheric electronics. | | City emergence | Massive cinematic brass and choir, with a gradual orchestral crescendo. | | Descent | Low strings, deep drones, and subtle rhythmic pulses. | | Residential quarter | Emotional piano and restrained strings. | | Council chamber | A
- **Prompt:** Mysterious cinematic exploration music, the ground opens in The buried city, glassy synth textures, low strings, slow, curious, loopable

### descent — The Descent
- **File:** `godot-world-fracture/audio/score/m24/descent.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Desert expedition | Broad orchestral strings, distant percussion, and restrained atmospheric electronics. | | City emergence | Massive cinematic brass and choir, with a gradual orchestral crescendo. | | Descent | Low strings, deep drones, and subtle rhythmic pulses. | | Residential quarter | Emotional piano and restrained strings. | | Council chamber | A
- **Prompt:** Driving hybrid orchestral combat music, the descent in The buried city, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### residential_quarter — The Residential Quarter
- **File:** `godot-world-fracture/audio/score/m24/residential_quarter.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Desert expedition | Broad orchestral strings, distant percussion, and restrained atmospheric electronics. | | City emergence | Massive cinematic brass and choir, with a gradual orchestral crescendo. | | Descent | Low strings, deep drones, and subtle rhythmic pulses. | | Residential quarter | Emotional piano and restrained strings. | | Council chamber | A
- **Prompt:** Mysterious cinematic exploration music, the residential quarter in The buried city, glassy synth textures, low strings, slow, curious, loopable

### council_chamber — The Council Chamber
- **File:** `godot-world-fracture/audio/score/m24/council_chamber.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Desert expedition | Broad orchestral strings, distant percussion, and restrained atmospheric electronics. | | City emergence | Massive cinematic brass and choir, with a gradual orchestral crescendo. | | Descent | Low strings, deep drones, and subtle rhythmic pulses. | | Residential quarter | Emotional piano and restrained strings. | | Council chamber | A
- **Prompt:** Mysterious cinematic exploration music, the council chamber in The buried city, glassy synth textures, low strings, slow, curious, loopable

### hollow_architect — The Hollow Architect
- **File:** `godot-world-fracture/audio/score/m24/hollow_architect.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Desert expedition | Broad orchestral strings, distant percussion, and restrained atmospheric electronics. | | City emergence | Massive cinematic brass and choir, with a gradual orchestral crescendo. | | Descent | Low strings, deep drones, and subtle rhythmic pulses. | | Residential quarter | Emotional piano and restrained strings. | | Council chamber | A
- **Prompt:** Epic cinematic boss battle music, the hollow architect in The buried city, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### fifth_seat — The Fifth Seat
- **File:** `godot-world-fracture/audio/score/m24/fifth_seat.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Desert expedition | Broad orchestral strings, distant percussion, and restrained atmospheric electronics. | | City emergence | Massive cinematic brass and choir, with a gradual orchestral crescendo. | | Descent | Low strings, deep drones, and subtle rhythmic pulses. | | Residential quarter | Emotional piano and restrained strings. | | Council chamber | A
- **Prompt:** Mysterious cinematic exploration music, the fifth seat in The buried city, glassy synth textures, low strings, slow, curious, loopable

## Mission 25 — The Boundary That Refused

### army_horizon — The Army Beneath the Horizon
- **File:** `godot-world-fracture/audio/score/m25/army_horizon.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Ascendancy army reveal | Massive orchestral war theme with pounding percussion, brass, choir, and urgent strings. | | Outer defensive line | Fast, aggressive cinematic action score with changing percussion layers. | | Heavy armor assault | Deep brass, heavy drums, and powerful lowstring ostinatos. | | Aerial attack | Faster orchestral rhythm with sweepin
- **Prompt:** Mysterious cinematic exploration music, the army beneath the horizon in The buried city — the Threshold Chamber, glassy synth textures, low strings, slow, curious, loopable

### outer_approach — Hold the Outer Approach
- **File:** `godot-world-fracture/audio/score/m25/outer_approach.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Ascendancy army reveal | Massive orchestral war theme with pounding percussion, brass, choir, and urgent strings. | | Outer defensive line | Fast, aggressive cinematic action score with changing percussion layers. | | Heavy armor assault | Deep brass, heavy drums, and powerful lowstring ostinatos. | | Aerial attack | Faster orchestral rhythm with sweepin
- **Prompt:** Driving hybrid orchestral combat music, hold the outer approach in The buried city — the Threshold Chamber, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### city_under_attack — The City Under Attack
- **File:** `godot-world-fracture/audio/score/m25/city_under_attack.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Ascendancy army reveal | Massive orchestral war theme with pounding percussion, brass, choir, and urgent strings. | | Outer defensive line | Fast, aggressive cinematic action score with changing percussion layers. | | Heavy armor assault | Deep brass, heavy drums, and powerful lowstring ostinatos. | | Aerial attack | Faster orchestral rhythm with sweepin
- **Prompt:** Driving hybrid orchestral combat music, the city under attack in The buried city — the Threshold Chamber, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### vanguard — Harbinger's Vanguard
- **File:** `godot-world-fracture/audio/score/m25/vanguard.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Ascendancy army reveal | Massive orchestral war theme with pounding percussion, brass, choir, and urgent strings. | | Outer defensive line | Fast, aggressive cinematic action score with changing percussion layers. | | Heavy armor assault | Deep brass, heavy drums, and powerful lowstring ostinatos. | | Aerial attack | Faster orchestral rhythm with sweepin
- **Prompt:** Epic cinematic boss battle music, harbinger's vanguard in The buried city — the Threshold Chamber, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### threshold_descent — The Descent to the Threshold Chamber
- **File:** `godot-world-fracture/audio/score/m25/threshold_descent.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Ascendancy army reveal | Massive orchestral war theme with pounding percussion, brass, choir, and urgent strings. | | Outer defensive line | Fast, aggressive cinematic action score with changing percussion layers. | | Heavy armor assault | Deep brass, heavy drums, and powerful lowstring ostinatos. | | Aerial attack | Faster orchestral rhythm with sweepin
- **Prompt:** Cinematic tension, the descent to the threshold chamber in The buried city — the Threshold Chamber, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### harbinger_battle — Harbinger
- **File:** `godot-world-fracture/audio/score/m25/harbinger_battle.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Ascendancy army reveal | Massive orchestral war theme with pounding percussion, brass, choir, and urgent strings. | | Outer defensive line | Fast, aggressive cinematic action score with changing percussion layers. | | Heavy armor assault | Deep brass, heavy drums, and powerful lowstring ostinatos. | | Aerial attack | Faster orchestral rhythm with sweepin
- **Prompt:** Epic cinematic boss battle music, harbinger in The buried city — the Threshold Chamber, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### boundary_refuses — The Boundary Refuses
- **File:** `godot-world-fracture/audio/score/m25/boundary_refuses.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Ascendancy army reveal | Massive orchestral war theme with pounding percussion, brass, choir, and urgent strings. | | Outer defensive line | Fast, aggressive cinematic action score with changing percussion layers. | | Heavy armor assault | Deep brass, heavy drums, and powerful lowstring ostinatos. | | Aerial attack | Faster orchestral rhythm with sweepin
- **Prompt:** Dark minimal cinematic cue, the boundary refuses in The buried city — the Threshold Chamber, low drone, distant brass, near silence, slow, ominous, loopable

## Mission 26 — Where the Fifth Signal Began

### fifth_signal_began — The Signal Beneath the Water
- **File:** `godot-world-fracture/audio/score/m26/fifth_signal_began.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Arrival at Blackwater Reach | Atmospheric strings, soft woodwind textures, distant percussion, and subtle water resonance. | | Lantern Village | Warm piano, restrained strings, and gentle ambient instrumentation. | | Boat journey | Suspenseful low strings, subtle rhythmic pulses, and environmental percussion. | | Marsh ambush | Fast orchestral action, he
- **Prompt:** Mysterious cinematic exploration music, the signal beneath the water in The western marsh — Lantern Village, glassy synth textures, low strings, slow, curious, loopable

### lantern_village — Lantern Village
- **File:** `godot-world-fracture/audio/score/m26/lantern_village.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Arrival at Blackwater Reach | Atmospheric strings, soft woodwind textures, distant percussion, and subtle water resonance. | | Lantern Village | Warm piano, restrained strings, and gentle ambient instrumentation. | | Boat journey | Suspenseful low strings, subtle rhythmic pulses, and environmental percussion. | | Marsh ambush | Fast orchestral action, he
- **Prompt:** Cinematic tension, lantern village in The western marsh — Lantern Village, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### drowned_route — The Drowned Route
- **File:** `godot-world-fracture/audio/score/m26/drowned_route.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Arrival at Blackwater Reach | Atmospheric strings, soft woodwind textures, distant percussion, and subtle water resonance. | | Lantern Village | Warm piano, restrained strings, and gentle ambient instrumentation. | | Boat journey | Suspenseful low strings, subtle rhythmic pulses, and environmental percussion. | | Marsh ambush | Fast orchestral action, he
- **Prompt:** Driving hybrid orchestral combat music, the drowned route in The western marsh — Lantern Village, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### listening_post — The First Listening Post
- **File:** `godot-world-fracture/audio/score/m26/listening_post.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Arrival at Blackwater Reach | Atmospheric strings, soft woodwind textures, distant percussion, and subtle water resonance. | | Lantern Village | Warm piano, restrained strings, and gentle ambient instrumentation. | | Boat journey | Suspenseful low strings, subtle rhythmic pulses, and environmental percussion. | | Marsh ambush | Fast orchestral action, he
- **Prompt:** Mysterious cinematic exploration music, the first listening post in The western marsh — Lantern Village, glassy synth textures, low strings, slow, curious, loopable

### mirebound_listener — The Mirebound Listener
- **File:** `godot-world-fracture/audio/score/m26/mirebound_listener.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Arrival at Blackwater Reach | Atmospheric strings, soft woodwind textures, distant percussion, and subtle water resonance. | | Lantern Village | Warm piano, restrained strings, and gentle ambient instrumentation. | | Boat journey | Suspenseful low strings, subtle rhythmic pulses, and environmental percussion. | | Marsh ambush | Fast orchestral action, he
- **Prompt:** Epic cinematic boss battle music, the mirebound listener in The western marsh — Lantern Village, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### first_warning — The First Warning
- **File:** `godot-world-fracture/audio/score/m26/first_warning.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Arrival at Blackwater Reach | Atmospheric strings, soft woodwind textures, distant percussion, and subtle water resonance. | | Lantern Village | Warm piano, restrained strings, and gentle ambient instrumentation. | | Boat journey | Suspenseful low strings, subtle rhythmic pulses, and environmental percussion. | | Marsh ambush | Fast orchestral action, he
- **Prompt:** Dark minimal cinematic cue, the first warning in The western marsh — Lantern Village, low drone, distant brass, near silence, slow, ominous, loopable

## Mission 27 — The Names We Buried

### empty_records — The Empty Records
- **File:** `godot-world-fracture/audio/score/m27/empty_records.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening at Frost Spire | Restrained orchestral strings, cold atmospheric textures, and distant piano. | | First Keeper confession | Low strings and a slow fivenote motif. | | Frozen approach | Expansive cinematic percussion and tense strings. | | Research Wing combat | Fast hybrid action with aggressive strings and heavy percussion. | | Observation Galle
- **Prompt:** Mysterious cinematic exploration music, the empty records in Frost Spire — the Silent Observatory, glassy synth textures, low strings, slow, curious, loopable

### frozen_approach_return — The Frozen Approach
- **File:** `godot-world-fracture/audio/score/m27/frozen_approach_return.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening at Frost Spire | Restrained orchestral strings, cold atmospheric textures, and distant piano. | | First Keeper confession | Low strings and a slow fivenote motif. | | Frozen approach | Expansive cinematic percussion and tense strings. | | Research Wing combat | Fast hybrid action with aggressive strings and heavy percussion. | | Observation Galle
- **Prompt:** Driving hybrid orchestral combat music, the frozen approach in Frost Spire — the Silent Observatory, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### silent_observatory_return — Infiltrate the Silent Observatory
- **File:** `godot-world-fracture/audio/score/m27/silent_observatory_return.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening at Frost Spire | Restrained orchestral strings, cold atmospheric textures, and distant piano. | | First Keeper confession | Low strings and a slow fivenote motif. | | Frozen approach | Expansive cinematic percussion and tense strings. | | Research Wing combat | Fast hybrid action with aggressive strings and heavy percussion. | | Observation Galle
- **Prompt:** Mysterious cinematic exploration music, infiltrate the silent observatory in Frost Spire — the Silent Observatory, glassy synth textures, low strings, slow, curious, loopable

### archive_of_names — The Archive of Names
- **File:** `godot-world-fracture/audio/score/m27/archive_of_names.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening at Frost Spire | Restrained orchestral strings, cold atmospheric textures, and distant piano. | | First Keeper confession | Low strings and a slow fivenote motif. | | Frozen approach | Expansive cinematic percussion and tense strings. | | Research Wing combat | Fast hybrid action with aggressive strings and heavy percussion. | | Observation Galle
- **Prompt:** Mysterious cinematic exploration music, the archive of names in Frost Spire — the Silent Observatory, glassy synth textures, low strings, slow, curious, loopable

### nameless_regent — The Nameless Regent
- **File:** `godot-world-fracture/audio/score/m27/nameless_regent.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening at Frost Spire | Restrained orchestral strings, cold atmospheric textures, and distant piano. | | First Keeper confession | Low strings and a slow fivenote motif. | | Frozen approach | Expansive cinematic percussion and tense strings. | | Research Wing combat | Fast hybrid action with aggressive strings and heavy percussion. | | Observation Galle
- **Prompt:** Epic cinematic boss battle music, the nameless regent in Frost Spire — the Silent Observatory, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### keepers_confession — The Keeper's Confession
- **File:** `godot-world-fracture/audio/score/m27/keepers_confession.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening at Frost Spire | Restrained orchestral strings, cold atmospheric textures, and distant piano. | | First Keeper confession | Low strings and a slow fivenote motif. | | Frozen approach | Expansive cinematic percussion and tense strings. | | Research Wing combat | Fast hybrid action with aggressive strings and heavy percussion. | | Observation Galle
- **Prompt:** Restrained emotional cinematic underscore, the keeper's confession in Frost Spire — the Silent Observatory, soft strings and piano, slow, loopable

## Mission 28 — A Debt Paid in Light

### last_reserve — The Last Reserve
- **File:** `godot-world-fracture/audio/score/m28/last_reserve.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening at Frost Spire | Emotional low strings, restrained piano, and a slowly developing ancient motif. | | Ascendancy approach | Largescale orchestral war score with heavy percussion and brass. | | Outer camp assault | Fast action strings and aggressive percussion. | | Extraction Commander introduction | Heavy brass, metallic impacts, and industrial rh
- **Prompt:** Mysterious cinematic exploration music, the last reserve in The White Meridian, glassy synth textures, low strings, slow, curious, loopable

### northern_defense — The Northern Defense
- **File:** `godot-world-fracture/audio/score/m28/northern_defense.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening at Frost Spire | Emotional low strings, restrained piano, and a slowly developing ancient motif. | | Ascendancy approach | Largescale orchestral war score with heavy percussion and brass. | | Outer camp assault | Fast action strings and aggressive percussion. | | Extraction Commander introduction | Heavy brass, metallic impacts, and industrial rh
- **Prompt:** Driving hybrid orchestral combat music, the northern defense in The White Meridian, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### extraction_commander — The Extraction Commander
- **File:** `godot-world-fracture/audio/score/m28/extraction_commander.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening at Frost Spire | Emotional low strings, restrained piano, and a slowly developing ancient motif. | | Ascendancy approach | Largescale orchestral war score with heavy percussion and brass. | | Outer camp assault | Fast action strings and aggressive percussion. | | Extraction Commander introduction | Heavy brass, metallic impacts, and industrial rh
- **Prompt:** Epic cinematic boss battle music, the extraction commander in The White Meridian, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### lightwell — The Lightwell
- **File:** `godot-world-fracture/audio/score/m28/lightwell.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening at Frost Spire | Emotional low strings, restrained piano, and a slowly developing ancient motif. | | Ascendancy approach | Largescale orchestral war score with heavy percussion and brass. | | Outer camp assault | Fast action strings and aggressive percussion. | | Extraction Commander introduction | Heavy brass, metallic impacts, and industrial rh
- **Prompt:** Cinematic tension, the lightwell in The White Meridian, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### lightwell_guardian — The Lightwell Guardian
- **File:** `godot-world-fracture/audio/score/m28/lightwell_guardian.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening at Frost Spire | Emotional low strings, restrained piano, and a slowly developing ancient motif. | | Ascendancy approach | Largescale orchestral war score with heavy percussion and brass. | | Outer camp assault | Fast action strings and aggressive percussion. | | Extraction Commander introduction | Heavy brass, metallic impacts, and industrial rh
- **Prompt:** Epic cinematic boss battle music, the lightwell guardian in The White Meridian, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### keeper_carried — What the Keeper Carried
- **File:** `godot-world-fracture/audio/score/m28/keeper_carried.ogg`
- **Direction (your script):** | Scene | Cinematic music direction | ||| | Opening at Frost Spire | Emotional low strings, restrained piano, and a slowly developing ancient motif. | | Ascendancy approach | Largescale orchestral war score with heavy percussion and brass. | | Outer camp assault | Fast action strings and aggressive percussion. | | Extraction Commander introduction | Heavy brass, metallic impacts, and industrial rh
- **Prompt:** Restrained emotional cinematic underscore, what the keeper carried in The White Meridian, soft strings and piano, slow, loopable

## Mission 29 — The Settlement That Never Existed

### never_existed — The Road Beyond Frostveil
- **File:** `godot-world-fracture/audio/score/m29/never_existed.ogg`
- **Direction (your script):** The Road Beyond Frostveil
- **Prompt:** Grand cinematic orchestral finale, the road beyond frostveil in Beyond Frostveil — Eidolon Crossing, swelling brass and choir, wide and vast, 70 bpm, loopable

### eidolon_gate — Entering the Settlement
- **File:** `godot-world-fracture/audio/score/m29/eidolon_gate.ogg`
- **Direction (your script):** Entering the Settlement
- **Prompt:** Cinematic tension, entering the settlement in Beyond Frostveil — Eidolon Crossing, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### settlement_defenders — The Settlement Defenders
- **File:** `godot-world-fracture/audio/score/m29/settlement_defenders.ogg`
- **Direction (your script):** The Settlement Defenders
- **Prompt:** Driving hybrid orchestral combat music, the settlement defenders in Beyond Frostveil — Eidolon Crossing, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### residential_district — The Residential District
- **File:** `godot-world-fracture/audio/score/m29/residential_district.ogg`
- **Direction (your script):** The Residential District
- **Prompt:** Mysterious cinematic exploration music, the residential district in Beyond Frostveil — Eidolon Crossing, glassy synth textures, low strings, slow, curious, loopable

### last_address_warden — The Warden of the Last Address
- **File:** `godot-world-fracture/audio/score/m29/last_address_warden.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Warden of the Last Address
- **Prompt:** Epic cinematic boss battle music, the warden of the last address in Beyond Frostveil — Eidolon Crossing, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### erased_records — The Erased Records
- **File:** `godot-world-fracture/audio/score/m29/erased_records.ogg`
- **Direction (your script):** The Erased Records
- **Prompt:** Dark minimal cinematic cue, the erased records in Beyond Frostveil — Eidolon Crossing, low drone, distant brass, near silence, slow, ominous, loopable

## Mission 30 — The House of Listening

### mountain_hears — The Mountain That Hears
- **File:** `godot-world-fracture/audio/score/m30/mountain_hears.ogg`
- **Direction (your script):** The Mountain That Hears
- **Prompt:** Mysterious cinematic exploration music, the mountain that hears in The House of Listening, glassy synth textures, low strings, slow, curious, loopable

### silent_approach — The Silent Approach
- **File:** `godot-world-fracture/audio/score/m30/silent_approach.ogg`
- **Direction (your script):** The Silent Approach
- **Prompt:** Cinematic tension, the silent approach in The House of Listening, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### resonance_chamber — The Resonance Chamber
- **File:** `godot-world-fracture/audio/score/m30/resonance_chamber.ogg`
- **Direction (your script):** The Resonance Chamber
- **Prompt:** Mysterious cinematic exploration music, the resonance chamber in The House of Listening, glassy synth textures, low strings, slow, curious, loopable

### ascendancy_intrusion — The Ascendancy Intrusion
- **File:** `godot-world-fracture/audio/score/m30/ascendancy_intrusion.ogg`
- **Direction (your script):** The Ascendancy Intrusion
- **Prompt:** Driving hybrid orchestral combat music, the ascendancy intrusion in The House of Listening, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### resonance_collector — The Resonance Collector
- **File:** `godot-world-fracture/audio/score/m30/resonance_collector.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Resonance Collector
- **Prompt:** Epic cinematic boss battle music, the resonance collector in The House of Listening, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### second_message — The Second Message
- **File:** `godot-world-fracture/audio/score/m30/second_message.ogg`
- **Direction (your script):** The Second Message
- **Prompt:** Mysterious cinematic exploration music, the second message in The House of Listening, glassy synth textures, low strings, slow, curious, loopable

## Mission 31 — The Boundary That Moved

### changing_coordinates — The Changing Coordinates
- **File:** `godot-world-fracture/audio/score/m31/changing_coordinates.ogg`
- **Direction (your script):** The Changing Coordinates
- **Prompt:** Mysterious cinematic exploration music, the changing coordinates in The ice shelf — the third boundary, glassy synth textures, low strings, slow, curious, loopable

### surface_assault — Surface Assault
- **File:** `godot-world-fracture/audio/score/m31/surface_assault.ogg`
- **Direction (your script):** Surface Assault
- **Prompt:** Driving hybrid orchestral combat music, surface assault in The ice shelf — the third boundary, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### research_station — The Research Station
- **File:** `godot-world-fracture/audio/score/m31/research_station.ogg`
- **Direction (your script):** The Research Station
- **Prompt:** Mysterious cinematic exploration music, the research station in The ice shelf — the third boundary, glassy synth textures, low strings, slow, curious, loopable

### cavern_descent — Descent into the Cavern
- **File:** `godot-world-fracture/audio/score/m31/cavern_descent.ogg`
- **Direction (your script):** Descent into the Cavern
- **Prompt:** Driving hybrid orchestral combat music, descent into the cavern in The ice shelf — the third boundary, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### anchor_colossus — The Anchor Colossus
- **File:** `godot-world-fracture/audio/score/m31/anchor_colossus.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Anchor Colossus
- **Prompt:** Epic cinematic boss battle music, the anchor colossus in The ice shelf — the third boundary, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### original_agreement — Inside the Moving Boundary
- **File:** `godot-world-fracture/audio/score/m31/original_agreement.ogg`
- **Direction (your script):** Inside the Moving Boundary
- **Prompt:** Mysterious cinematic exploration music, inside the moving boundary in The ice shelf — the third boundary, glassy synth textures, low strings, slow, curious, loopable

### world_beyond — The World Beyond
- **File:** `godot-world-fracture/audio/score/m31/world_beyond.ogg`
- **Direction (your script):** The World Beyond
- **Prompt:** Grand cinematic orchestral finale, the world beyond in The ice shelf — the third boundary, swelling brass and choir, wide and vast, 70 bpm, loopable

## Mission 32 — The Signal Beneath the World

### signal_beneath — Return to Thalassia
- **File:** `godot-world-fracture/audio/score/m32/signal_beneath.ogg`
- **Direction (your script):** Return to Thalassia
- **Prompt:** Mysterious cinematic exploration music, return to thalassia in Beneath Thalassia — the Signal Cathedral, glassy synth textures, low strings, slow, curious, loopable

### harbor_investigation — Harbor Investigation
- **File:** `godot-world-fracture/audio/score/m32/harbor_investigation.ogg`
- **Direction (your script):** Harbor Investigation
- **Prompt:** Mysterious cinematic exploration music, harbor investigation in Beneath Thalassia — the Signal Cathedral, glassy synth textures, low strings, slow, curious, loopable

### abyssal_descent — The Abyssal Descent
- **File:** `godot-world-fracture/audio/score/m32/abyssal_descent.ogg`
- **Direction (your script):** The Abyssal Descent
- **Prompt:** Cinematic tension, the abyssal descent in Beneath Thalassia — the Signal Cathedral, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### deepwater_intruders — The Deepwater Intruders
- **File:** `godot-world-fracture/audio/score/m32/deepwater_intruders.ogg`
- **Direction (your script):** The Deepwater Intruders
- **Prompt:** Driving hybrid orchestral combat music, the deepwater intruders in Beneath Thalassia — the Signal Cathedral, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### abyssal_guardian — The Abyssal Guardian
- **File:** `godot-world-fracture/audio/score/m32/abyssal_guardian.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Abyssal Guardian
- **Prompt:** Epic cinematic boss battle music, the abyssal guardian in Beneath Thalassia — the Signal Cathedral, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### signal_cathedral — The Signal Cathedral
- **File:** `godot-world-fracture/audio/score/m32/signal_cathedral.ogg`
- **Direction (your script):** The Signal Cathedral
- **Prompt:** Mysterious cinematic exploration music, the signal cathedral in Beneath Thalassia — the Signal Cathedral, glassy synth textures, low strings, slow, curious, loopable

## Mission 33 — The City That Remembered

### city_remembered — Familiar Strangers
- **File:** `godot-world-fracture/audio/score/m33/city_remembered.ogg`
- **Direction (your script):** Familiar Strangers
- **Prompt:** Mysterious cinematic exploration music, familiar strangers in Neon City, glassy synth textures, low strings, slow, curious, loopable

### protect_district — Protect the Residential District
- **File:** `godot-world-fracture/audio/score/m33/protect_district.ogg`
- **Direction (your script):** Protect the Residential District
- **Prompt:** Driving hybrid orchestral combat music, protect the residential district in Neon City, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### maras_discovery — Mara's Discovery
- **File:** `godot-world-fracture/audio/score/m33/maras_discovery.ogg`
- **Direction (your script):** Mara's Discovery
- **Prompt:** Cinematic tension, mara's discovery in Neon City, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### old_transit — The Old Transit Station
- **File:** `godot-world-fracture/audio/score/m33/old_transit.ogg`
- **Direction (your script):** The Old Transit Station
- **Prompt:** Cinematic tension, the old transit station in Neon City, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### memory_breaker — The Memory Breaker
- **File:** `godot-world-fracture/audio/score/m33/memory_breaker.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Memory Breaker
- **Prompt:** Epic cinematic boss battle music, the memory breaker in Neon City, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### message_left_behind — The Message Left Behind
- **File:** `godot-world-fracture/audio/score/m33/message_left_behind.ogg`
- **Direction (your script):** The Message Left Behind
- **Prompt:** Mysterious cinematic exploration music, the message left behind in Neon City, glassy synth textures, low strings, slow, curious, loopable

## Mission 34 — The Beginning Beneath the Beginning

### beneath_beginning — Beneath the Known Chamber
- **File:** `godot-world-fracture/audio/score/m34/beneath_beginning.ogg`
- **Direction (your script):** Beneath the Known Chamber
- **Prompt:** Mysterious cinematic exploration music, beneath the known chamber in Beneath the First Seal, glassy synth textures, low strings, slow, curious, loopable

### unwritten_passage — The Descent
- **File:** `godot-world-fracture/audio/score/m34/unwritten_passage.ogg`
- **Direction (your script):** The Descent
- **Prompt:** Mysterious cinematic exploration music, the descent in Beneath the First Seal, glassy synth textures, low strings, slow, curious, loopable

### original_defenders — The Ascendancy Arrives
- **File:** `godot-world-fracture/audio/score/m34/original_defenders.ogg`
- **Direction (your script):** The Ascendancy Arrives
- **Prompt:** Driving hybrid orchestral combat music, the ascendancy arrives in Beneath the First Seal, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### original_warden — The Original Warden
- **File:** `godot-world-fracture/audio/score/m34/original_warden.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Original Warden
- **Prompt:** Epic cinematic boss battle music, the original warden in Beneath the First Seal, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### sixth_channel — The Original Connection Chamber
- **File:** `godot-world-fracture/audio/score/m34/sixth_channel.ogg`
- **Direction (your script):** The Original Connection Chamber
- **Prompt:** Mysterious cinematic exploration music, the original connection chamber in Beneath the First Seal, glassy synth textures, low strings, slow, curious, loopable

### next_warning — The Next Warning
- **File:** `godot-world-fracture/audio/score/m34/next_warning.ogg`
- **Direction (your script):** The Next Warning
- **Prompt:** Dark minimal cinematic cue, the next warning in Beneath the First Seal, low drone, distant brass, near silence, slow, ominous, loopable

## Mission 35 — Something Is Coming Through

### sky_changes — The Sky Changes
- **File:** `godot-world-fracture/audio/score/m35/sky_changes.ogg`
- **Direction (your script):** The Sky Changes
- **Prompt:** Mysterious cinematic exploration music, the sky changes in The arrival site, glassy synth textures, low strings, slow, curious, loopable

### approaching_army — Establish the Defensive Perimeter
- **File:** `godot-world-fracture/audio/score/m35/approaching_army.ogg`
- **Direction (your script):** Establish the Defensive Perimeter
- **Prompt:** Driving hybrid orchestral combat music, establish the defensive perimeter in The arrival site, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### falling_fortress — The Falling Fortress
- **File:** `godot-world-fracture/audio/score/m35/falling_fortress.ogg`
- **Direction (your script):** The Falling Fortress
- **Prompt:** Cinematic tension, the falling fortress in The arrival site, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### arrival_sentinel — The Arrival Chamber
- **File:** `godot-world-fracture/audio/score/m35/arrival_sentinel.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Arrival Chamber
- **Prompt:** Epic cinematic boss battle music, the arrival chamber in The arrival site, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### warning_spreads — The Warning Spreads
- **File:** `godot-world-fracture/audio/score/m35/warning_spreads.ogg`
- **Direction (your script):** The Warning Spreads
- **Prompt:** Dark minimal cinematic cue, the warning spreads in The arrival site, low drone, distant brass, near silence, slow, ominous, loopable

## Mission 36 — The World Holds Its Breath

### holds_breath — Three Warnings
- **File:** `godot-world-fracture/audio/score/m36/holds_breath.ogg`
- **Direction (your script):** Three Warnings
- **Prompt:** Dark minimal cinematic cue, three warnings in Aetherion, Thalassia and Frostveil, low drone, distant brass, near silence, slow, ominous, loopable

### silent_front — Aetherion: The Silent Front
- **File:** `godot-world-fracture/audio/score/m36/silent_front.ogg`
- **Direction (your script):** Aetherion: The Silent Front
- **Prompt:** Mysterious cinematic exploration music, aetherion: the silent front in Aetherion, Thalassia and Frostveil, glassy synth textures, low strings, slow, curious, loopable

### closed_city — Thalassia: The Closed City
- **File:** `godot-world-fracture/audio/score/m36/closed_city.ogg`
- **Direction (your script):** Thalassia: The Closed City
- **Prompt:** Mysterious cinematic exploration music, thalassia: the closed city in Aetherion, Thalassia and Frostveil, glassy synth textures, low strings, slow, curious, loopable

### empty_observatory — Frostveil: The Empty Observatory
- **File:** `godot-world-fracture/audio/score/m36/empty_observatory.ogg`
- **Direction (your script):** Frostveil: The Empty Observatory
- **Prompt:** Driving hybrid orchestral combat music, frostveil: the empty observatory in Aetherion, Thalassia and Frostveil, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### protocol_enforcer — The Protocol Enforcer
- **File:** `godot-world-fracture/audio/score/m36/protocol_enforcer.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Protocol Enforcer
- **Prompt:** Epic cinematic boss battle music, the protocol enforcer in Aetherion, Thalassia and Frostveil, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### unregistered_destination — The Unregistered Destination
- **File:** `godot-world-fracture/audio/score/m36/unregistered_destination.ogg`
- **Direction (your script):** The Unregistered Destination
- **Prompt:** Mysterious cinematic exploration music, the unregistered destination in Aetherion, Thalassia and Frostveil, glassy synth textures, low strings, slow, curious, loopable

## Mission 37 — The Place Between Worlds

### place_between — The Doorway Without a Door
- **File:** `godot-world-fracture/audio/score/m37/place_between.ogg`
- **Direction (your script):** The Doorway Without a Door
- **Prompt:** Mysterious cinematic exploration music, the doorway without a door in The Convergence, glassy synth textures, low strings, slow, curious, loopable

### shifting_passage — The Shifting Passage
- **File:** `godot-world-fracture/audio/score/m37/shifting_passage.ogg`
- **Direction (your script):** The Shifting Passage
- **Prompt:** Cinematic tension, the shifting passage in The Convergence, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### convergence_hunters — The Convergence Hunters
- **File:** `godot-world-fracture/audio/score/m37/convergence_hunters.ogg`
- **Direction (your script):** The Convergence Hunters
- **Prompt:** Driving hybrid orchestral combat music, the convergence hunters in The Convergence, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### convergence_keeper — The Convergence Keeper
- **File:** `godot-world-fracture/audio/score/m37/convergence_keeper.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Convergence Keeper
- **Prompt:** Epic cinematic boss battle music, the convergence keeper in The Convergence, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### listener_theme — The Chamber of Intersections
- **File:** `godot-world-fracture/audio/score/m37/listener_theme.ogg`
- **Direction (your script):** The Chamber of Intersections
- **Prompt:** Cinematic tension, the chamber of intersections in The Convergence, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### next_choice — The Next Choice
- **File:** `godot-world-fracture/audio/score/m37/next_choice.ogg`
- **Direction (your script):** The Next Choice
- **Prompt:** Restrained emotional cinematic underscore, the next choice in The Convergence, soft strings and piano, slow, loopable

## Mission 38 — The Memory NOVA Lost

### memory_nova_lost — A Voice Without a Beginning
- **File:** `godot-world-fracture/audio/score/m38/memory_nova_lost.ogg`
- **Direction (your script):** A Voice Without a Beginning
- **Prompt:** Mysterious cinematic exploration music, a voice without a beginning in The Convergence and the Unwritten Observatory, glassy synth textures, low strings, slow, curious, loopable

### rooms_never_happened — The Rooms That Never Happened
- **File:** `godot-world-fracture/audio/score/m38/rooms_never_happened.ogg`
- **Direction (your script):** The Rooms That Never Happened
- **Prompt:** Mysterious cinematic exploration music, the rooms that never happened in The Convergence and the Unwritten Observatory, glassy synth textures, low strings, slow, curious, loopable

### memory_chamber_defense — Ascendancy Intrusion
- **File:** `godot-world-fracture/audio/score/m38/memory_chamber_defense.ogg`
- **Direction (your script):** Ascendancy Intrusion
- **Prompt:** Driving hybrid orchestral combat music, ascendancy intrusion in The Convergence and the Unwritten Observatory, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### unwritten_archivist — The Archivist of Unwritten Things
- **File:** `godot-world-fracture/audio/score/m38/unwritten_archivist.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Archivist of Unwritten Things
- **Prompt:** Epic cinematic boss battle music, the archivist of unwritten things in The Convergence and the Unwritten Observatory, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### memory_without_owner — A Memory Without an Owner
- **File:** `godot-world-fracture/audio/score/m38/memory_without_owner.ogg`
- **Direction (your script):** A Memory Without an Owner
- **Prompt:** Dark minimal cinematic cue, a memory without an owner in The Convergence and the Unwritten Observatory, low drone, distant brass, near silence, slow, ominous, loopable

## Mission 39 — The Sixth Authority

### sixth_authority — A Disagreement Older Than the War
- **File:** `godot-world-fracture/audio/score/m39/sixth_authority.ogg`
- **Direction (your script):** A Disagreement Older Than the War
- **Prompt:** Mysterious cinematic exploration music, a disagreement older than the war in The Meridian Expanse — the Authority Engine, glassy synth textures, low strings, slow, curious, loopable

### meridian_expanse — The Route That Changes Its Destination
- **File:** `godot-world-fracture/audio/score/m39/meridian_expanse.ogg`
- **Direction (your script):** The Route That Changes Its Destination
- **Prompt:** Cinematic tension, the route that changes its destination in The Meridian Expanse — the Authority Engine, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### authority_trials — The Authority Engine
- **File:** `godot-world-fracture/audio/score/m39/authority_trials.ogg`
- **Direction (your script):** The Authority Engine
- **Prompt:** Mysterious cinematic exploration music, the authority engine in The Meridian Expanse — the Authority Engine, glassy synth textures, low strings, slow, curious, loopable

### engine_assault — Ascendancy Takes the Engine
- **File:** `godot-world-fracture/audio/score/m39/engine_assault.ogg`
- **Direction (your script):** Ascendancy Takes the Engine
- **Prompt:** Driving hybrid orchestral combat music, ascendancy takes the engine in The Meridian Expanse — the Authority Engine, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### authority_arbiter — The Authority Arbiter
- **File:** `godot-world-fracture/audio/score/m39/authority_arbiter.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Authority Arbiter
- **Prompt:** Epic cinematic boss battle music, the authority arbiter in The Meridian Expanse — the Authority Engine, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### authority_not_weapon — The Authority Is Not a Weapon
- **File:** `godot-world-fracture/audio/score/m39/authority_not_weapon.ogg`
- **Direction (your script):** The Authority Is Not a Weapon
- **Prompt:** Mysterious cinematic exploration music, the authority is not a weapon in The Meridian Expanse — the Authority Engine, glassy synth textures, low strings, slow, curious, loopable

## Mission 40 — The Price of an Answer

### keepers_refusal — The Keeper's Refusal
- **File:** `godot-world-fracture/audio/score/m40/keepers_refusal.ogg`
- **Direction (your script):** The Keeper's Refusal
- **Prompt:** Dark minimal cinematic cue, the keeper's refusal in Aetherion — beneath the First Seal, low drone, distant brass, near silence, slow, ominous, loopable

### front_revisited — The First Seal Front Revisited
- **File:** `godot-world-fracture/audio/score/m40/front_revisited.ogg`
- **Direction (your script):** The First Seal Front Revisited
- **Prompt:** Cinematic tension, the first seal front revisited in Aetherion — beneath the First Seal, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### reliquary_entrance — The Reliquary Entrance
- **File:** `godot-world-fracture/audio/score/m40/reliquary_entrance.ogg`
- **Direction (your script):** The Reliquary Entrance
- **Prompt:** Driving hybrid orchestral combat music, the reliquary entrance in Aetherion — beneath the First Seal, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### reliquary — The Keeper's Reliquary
- **File:** `godot-world-fracture/audio/score/m40/reliquary.ogg`
- **Direction (your script):** The Keeper's Reliquary
- **Prompt:** Mysterious cinematic exploration music, the keeper's reliquary in Aetherion — beneath the First Seal, glassy synth textures, low strings, slow, curious, loopable

### reliquary_warden — The Reliquary Warden
- **File:** `godot-world-fracture/audio/score/m40/reliquary_warden.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Reliquary Warden
- **Prompt:** Epic cinematic boss battle music, the reliquary warden in Aetherion — beneath the First Seal, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### harbinger_battle — Harbinger Arrives
- **File:** `godot-world-fracture/audio/score/m40/harbinger_battle.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** Harbinger Arrives
- **Prompt:** Epic cinematic boss battle music, harbinger arrives in Aetherion — beneath the First Seal, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### price_of_answer — The Price of an Answer
- **File:** `godot-world-fracture/audio/score/m40/price_of_answer.ogg`
- **Direction (your script):** The Price of an Answer
- **Prompt:** Dark minimal cinematic cue, the price of an answer in Aetherion — beneath the First Seal, low drone, distant brass, near silence, slow, ominous, loopable

## Mission 41 — When the World Answers

### first_public_response — The First Public Response
- **File:** `godot-world-fracture/audio/score/m41/first_public_response.ogg`
- **Direction (your script):** The First Public Response
- **Prompt:** Mysterious cinematic exploration music, the first public response in Nexus City — Haven's Reach, glassy synth textures, low strings, slow, curious, loopable

### silent_district — The Silent District
- **File:** `godot-world-fracture/audio/score/m41/silent_district.ogg`
- **Direction (your script):** The Silent District
- **Prompt:** Driving hybrid orchestral combat music, the silent district in Nexus City — Haven's Reach, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### evacuation_center — The Evacuation Center
- **File:** `godot-world-fracture/audio/score/m41/evacuation_center.ogg`
- **Direction (your script):** The Evacuation Center
- **Prompt:** Cinematic tension, the evacuation center in Nexus City — Haven's Reach, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### missing_residents — The Missing Residents
- **File:** `godot-world-fracture/audio/score/m41/missing_residents.ogg`
- **Direction (your script):** The Missing Residents
- **Prompt:** Mysterious cinematic exploration music, the missing residents in Nexus City — Haven's Reach, glassy synth textures, low strings, slow, curious, loopable

### civilian_extraction — Ascendancy Extraction
- **File:** `godot-world-fracture/audio/score/m41/civilian_extraction.ogg`
- **Direction (your script):** Ascendancy Extraction
- **Prompt:** Driving hybrid orchestral combat music, ascendancy extraction in Nexus City — Haven's Reach, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### district_anchor — The District Anchor
- **File:** `godot-world-fracture/audio/score/m41/district_anchor.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The District Anchor
- **Prompt:** Epic cinematic boss battle music, the district anchor in Nexus City — Haven's Reach, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### response_without_voice — A Response Without a Voice
- **File:** `godot-world-fracture/audio/score/m41/response_without_voice.ogg`
- **Direction (your script):** A Response Without a Voice
- **Prompt:** Mysterious cinematic exploration music, a response without a voice in Nexus City — Haven's Reach, glassy synth textures, low strings, slow, curious, loopable

## Mission 42 — The People Who Remember

### memories_not_belong — Memories That Do Not Belong
- **File:** `godot-world-fracture/audio/score/m42/memories_not_belong.ogg`
- **Direction (your script):** Memories That Do Not Belong
- **Prompt:** Mysterious cinematic exploration music, memories that do not belong in Verdant Forest — Greenhaven, glassy synth textures, low strings, slow, curious, loopable

### greenhaven — The Settlement's Testimony
- **File:** `godot-world-fracture/audio/score/m42/greenhaven.ogg`
- **Direction (your script):** The Settlement's Testimony
- **Prompt:** Cinematic tension, the settlement's testimony in Verdant Forest — Greenhaven, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### memory_trail — The Memory Trail
- **File:** `godot-world-fracture/audio/score/m42/memory_trail.ogg`
- **Direction (your script):** The Memory Trail
- **Prompt:** Mysterious cinematic exploration music, the memory trail in Verdant Forest — Greenhaven, glassy synth textures, low strings, slow, curious, loopable

### old_growth — The Old Growth Sanctuary
- **File:** `godot-world-fracture/audio/score/m42/old_growth.ogg`
- **Direction (your script):** The Old Growth Sanctuary
- **Prompt:** Cinematic tension, the old growth sanctuary in Verdant Forest — Greenhaven, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### memory_division — The Ascendancy Memory Division
- **File:** `godot-world-fracture/audio/score/m42/memory_division.ogg`
- **Direction (your script):** The Ascendancy Memory Division
- **Prompt:** Driving hybrid orchestral combat music, the ascendancy memory division in Verdant Forest — Greenhaven, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### rootbound_custodian — The Rootbound Custodian
- **File:** `godot-world-fracture/audio/score/m42/rootbound_custodian.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Rootbound Custodian
- **Prompt:** Epic cinematic boss battle music, the rootbound custodian in Verdant Forest — Greenhaven, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### forest_remembers — The Person the Forest Remembers
- **File:** `godot-world-fracture/audio/score/m42/forest_remembers.ogg`
- **Direction (your script):** The Person the Forest Remembers
- **Prompt:** Restrained emotional cinematic underscore, the person the forest remembers in Verdant Forest — Greenhaven, soft strings and piano, slow, loopable

## Mission 43 — The Voice Beneath Thalassia

### voice_beneath — Descent into the Deep
- **File:** `godot-world-fracture/audio/score/m43/voice_beneath.ogg`
- **Direction (your script):** Descent into the Deep
- **Prompt:** Mysterious cinematic exploration music, descent into the deep in Thalassia — the lower network, glassy synth textures, low strings, slow, curious, loopable

### sealed_transit — The Sealed Transit Network
- **File:** `godot-world-fracture/audio/score/m43/sealed_transit.ogg`
- **Direction (your script):** The Sealed Transit Network
- **Prompt:** Driving hybrid orchestral combat music, the sealed transit network in Thalassia — the lower network, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### lower_network — The Abandoned Lower Network
- **File:** `godot-world-fracture/audio/score/m43/lower_network.ogg`
- **Direction (your script):** The Abandoned Lower Network
- **Prompt:** Mysterious cinematic exploration music, the abandoned lower network in Thalassia — the lower network, glassy synth textures, low strings, slow, curious, loopable

### deepwater_division — The Deepwater Division
- **File:** `godot-world-fracture/audio/score/m43/deepwater_division.ogg`
- **Direction (your script):** The Deepwater Division
- **Prompt:** Driving hybrid orchestral combat music, the deepwater division in Thalassia — the lower network, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### resonance_guardian — The First Resonance Chamber
- **File:** `godot-world-fracture/audio/score/m43/resonance_guardian.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The First Resonance Chamber
- **Prompt:** Epic cinematic boss battle music, the first resonance chamber in Thalassia — the lower network, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### voice_recognizes_nova — The Voice Recognizes NOVA
- **File:** `godot-world-fracture/audio/score/m43/voice_recognizes_nova.ogg`
- **Direction (your script):** The Voice Recognizes NOVA
- **Prompt:** Mysterious cinematic exploration music, the voice recognizes nova in Thalassia — the lower network, glassy synth textures, low strings, slow, curious, loopable

## Mission 44 — The City Built Above the Truth

### buried_foundation — A City with Something Beneath It
- **File:** `godot-world-fracture/audio/score/m44/buried_foundation.ogg`
- **Direction (your script):** A City with Something Beneath It
- **Prompt:** Dark minimal cinematic cue, a city with something beneath it in Beneath Thalassia — the Buried Foundation, low drone, distant brass, near silence, slow, ominous, loopable

### foundation_descent — The Descent Route
- **File:** `godot-world-fracture/audio/score/m44/foundation_descent.ogg`
- **Direction (your script):** The Descent Route
- **Prompt:** Driving hybrid orchestral combat music, the descent route in Beneath Thalassia — the Buried Foundation, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### predates_thalassia — The Structure That Predates Thalassia
- **File:** `godot-world-fracture/audio/score/m44/predates_thalassia.ogg`
- **Direction (your script):** The Structure That Predates Thalassia
- **Prompt:** Mysterious cinematic exploration music, the structure that predates thalassia in Beneath Thalassia — the Buried Foundation, glassy synth textures, low strings, slow, curious, loopable

### city_attacked — The City Is Attacked
- **File:** `godot-world-fracture/audio/score/m44/city_attacked.ogg`
- **Direction (your script):** The City Is Attacked
- **Prompt:** Driving hybrid orchestral combat music, the city is attacked in Beneath Thalassia — the Buried Foundation, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### foundation_warden — The Foundation Warden
- **File:** `godot-world-fracture/audio/score/m44/foundation_warden.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Foundation Warden
- **Prompt:** Epic cinematic boss battle music, the foundation warden in Beneath Thalassia — the Buried Foundation, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### built_to_protect — The City Was Built to Protect It
- **File:** `godot-world-fracture/audio/score/m44/built_to_protect.ogg`
- **Direction (your script):** The City Was Built to Protect It
- **Prompt:** Mysterious cinematic exploration music, the city was built to protect it in Beneath Thalassia — the Buried Foundation, glassy synth textures, low strings, slow, curious, loopable

## Mission 45 — The Silent Deep

### silent_deep — Beyond the City Lights
- **File:** `godot-world-fracture/audio/score/m45/silent_deep.ogg`
- **Direction (your script):** The Silent Deep should feel genuinely isolated. There is no conventional ambient music during the opening exploration section. The player hears: Vehicle hull creaks. Distant whalelike calls. Pressure changes. Lowfrequency structural resonance. The occasional sound of something moving outside the vehicle.
- **Prompt:** Grand cinematic orchestral finale, beyond the city lights in The southern trench — the Silent Deep, swelling brass and choir, wide and vast, 70 bpm, loopable

### research_platform — The Abandoned Research Platform
- **File:** `godot-world-fracture/audio/score/m45/research_platform.ogg`
- **Direction (your script):** The Silent Deep should feel genuinely isolated. There is no conventional ambient music during the opening exploration section. The player hears: Vehicle hull creaks. Distant whalelike calls. Pressure changes. Lowfrequency structural resonance. The occasional sound of something moving outside the vehicle.
- **Prompt:** Mysterious cinematic exploration music, the abandoned research platform in The southern trench — the Silent Deep, glassy synth textures, low strings, slow, curious, loopable

### deep_descent — The Descent into the Silent Deep
- **File:** `godot-world-fracture/audio/score/m45/deep_descent.ogg`
- **Direction (your script):** The Silent Deep should feel genuinely isolated. There is no conventional ambient music during the opening exploration section. The player hears: Vehicle hull creaks. Distant whalelike calls. Pressure changes. Lowfrequency structural resonance. The occasional sound of something moving outside the vehicle.
- **Prompt:** Driving hybrid orchestral combat music, the descent into the silent deep in The southern trench — the Silent Deep, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### monitoring_structure — The Monitoring Structure
- **File:** `godot-world-fracture/audio/score/m45/monitoring_structure.ogg`
- **Direction (your script):** The Silent Deep should feel genuinely isolated. There is no conventional ambient music during the opening exploration section. The player hears: Vehicle hull creaks. Distant whalelike calls. Pressure changes. Lowfrequency structural resonance. The occasional sound of something moving outside the vehicle.
- **Prompt:** Mysterious cinematic exploration music, the monitoring structure in The southern trench — the Silent Deep, glassy synth textures, low strings, slow, curious, loopable

### silent_deep_guardian — The Silent Deep Guardian
- **File:** `godot-world-fracture/audio/score/m45/silent_deep_guardian.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Silent Deep should feel genuinely isolated. There is no conventional ambient music during the opening exploration section. The player hears: Vehicle hull creaks. Distant whalelike calls. Pressure changes. Lowfrequency structural resonance. The occasional sound of something moving outside the vehicle.
- **Prompt:** Epic cinematic boss battle music, the silent deep guardian in The southern trench — the Silent Deep, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### inside_connection — The Signal Inside the Connection
- **File:** `godot-world-fracture/audio/score/m45/inside_connection.ogg`
- **Direction (your script):** The Silent Deep should feel genuinely isolated. There is no conventional ambient music during the opening exploration section. The player hears: Vehicle hull creaks. Distant whalelike calls. Pressure changes. Lowfrequency structural resonance. The occasional sound of something moving outside the vehicle.
- **Prompt:** Mysterious cinematic exploration music, the signal inside the connection in The southern trench — the Silent Deep, glassy synth textures, low strings, slow, curious, loopable

## Mission 46 — The Listener's First Warning

### first_warning_46 — The First Warning
- **File:** `godot-world-fracture/audio/score/m46/first_warning_46.ogg`
- **Direction (your script):** The First Warning
- **Prompt:** Dark minimal cinematic cue, the first warning in Frostveil — the First Listening Grounds, low drone, distant brass, near silence, slow, ominous, loopable

### mountain_approach — The Mountain Approach
- **File:** `godot-world-fracture/audio/score/m46/mountain_approach.ogg`
- **Direction (your script):** The Mountain Approach
- **Prompt:** Driving hybrid orchestral combat music, the mountain approach in Frostveil — the First Listening Grounds, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### abandoned_outpost — The Abandoned Outpost
- **File:** `godot-world-fracture/audio/score/m46/abandoned_outpost.ogg`
- **Direction (your script):** The Abandoned Outpost
- **Prompt:** Mysterious cinematic exploration music, the abandoned outpost in Frostveil — the First Listening Grounds, glassy synth textures, low strings, slow, curious, loopable

### listening_chamber — The First Listening Chamber
- **File:** `godot-world-fracture/audio/score/m46/listening_chamber.ogg`
- **Direction (your script):** The First Listening Chamber
- **Prompt:** Mysterious cinematic exploration music, the first listening chamber in Frostveil — the First Listening Grounds, glassy synth textures, low strings, slow, curious, loopable

### recovery_operation — The Ascendancy Recovery Operation
- **File:** `godot-world-fracture/audio/score/m46/recovery_operation.ogg`
- **Direction (your script):** The Ascendancy Recovery Operation
- **Prompt:** Driving hybrid orchestral combat music, the ascendancy recovery operation in Frostveil — the First Listening Grounds, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### first_listener_guardian — The First Listener Guardian
- **File:** `godot-world-fracture/audio/score/m46/first_listener_guardian.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The First Listener Guardian
- **Prompt:** Epic cinematic boss battle music, the first listener guardian in Frostveil — the First Listening Grounds, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### warning_not_finished — The Warning Was Not Finished
- **File:** `godot-world-fracture/audio/score/m46/warning_not_finished.ogg`
- **Direction (your script):** The Warning Was Not Finished
- **Prompt:** Dark minimal cinematic cue, the warning was not finished in Frostveil — the First Listening Grounds, low drone, distant brass, near silence, slow, ominous, loopable

## Mission 47 — The Warning They Buried

### warning_buried — The Missing Words
- **File:** `godot-world-fracture/audio/score/m47/warning_buried.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Atmospheric strings, distant choir, restrained First Keeper motif | | White Descent | Cold orchestral textures, low percussion, winddriven ambience | | Observatory assault | Full cinematic hybrid action score, aggressive brass and driving percussion | | Memory reconstruction | Piano, soft strings, reversed textures and layered voices | | Redacted Warden 
- **Prompt:** Dark minimal cinematic cue, the missing words in Frostveil — the Sealed Memory Annex, low drone, distant brass, near silence, slow, ominous, loopable

### white_descent — The White Descent
- **File:** `godot-world-fracture/audio/score/m47/white_descent.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Atmospheric strings, distant choir, restrained First Keeper motif | | White Descent | Cold orchestral textures, low percussion, winddriven ambience | | Observatory assault | Full cinematic hybrid action score, aggressive brass and driving percussion | | Memory reconstruction | Piano, soft strings, reversed textures and layered voices | | Redacted Warden 
- **Prompt:** Cinematic tension, the white descent in Frostveil — the Sealed Memory Annex, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### observatory_assault — The Observatory Assault
- **File:** `godot-world-fracture/audio/score/m47/observatory_assault.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Atmospheric strings, distant choir, restrained First Keeper motif | | White Descent | Cold orchestral textures, low percussion, winddriven ambience | | Observatory assault | Full cinematic hybrid action score, aggressive brass and driving percussion | | Memory reconstruction | Piano, soft strings, reversed textures and layered voices | | Redacted Warden 
- **Prompt:** Driving hybrid orchestral combat music, the observatory assault in Frostveil — the Sealed Memory Annex, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### memory_annex — The Memory Annex
- **File:** `godot-world-fracture/audio/score/m47/memory_annex.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Atmospheric strings, distant choir, restrained First Keeper motif | | White Descent | Cold orchestral textures, low percussion, winddriven ambience | | Observatory assault | Full cinematic hybrid action score, aggressive brass and driving percussion | | Memory reconstruction | Piano, soft strings, reversed textures and layered voices | | Redacted Warden 
- **Prompt:** Mysterious cinematic exploration music, the memory annex in Frostveil — the Sealed Memory Annex, glassy synth textures, low strings, slow, curious, loopable

### redacted_warden — The Redacted Warden
- **File:** `godot-world-fracture/audio/score/m47/redacted_warden.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Atmospheric strings, distant choir, restrained First Keeper motif | | White Descent | Cold orchestral textures, low percussion, winddriven ambience | | Observatory assault | Full cinematic hybrid action score, aggressive brass and driving percussion | | Memory reconstruction | Piano, soft strings, reversed textures and layered voices | | Redacted Warden 
- **Prompt:** Epic cinematic boss battle music, the redacted warden in Frostveil — the Sealed Memory Annex, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### recovered_warning — The Recovered Warning
- **File:** `godot-world-fracture/audio/score/m47/recovered_warning.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Atmospheric strings, distant choir, restrained First Keeper motif | | White Descent | Cold orchestral textures, low percussion, winddriven ambience | | Observatory assault | Full cinematic hybrid action score, aggressive brass and driving percussion | | Memory reconstruction | Piano, soft strings, reversed textures and layered voices | | Redacted Warden 
- **Prompt:** Dark minimal cinematic cue, the recovered warning in Frostveil — the Sealed Memory Annex, low drone, distant brass, near silence, slow, ominous, loopable

## Mission 48 — The Voice Behind the Signal

### voice_behind_signal — A Voice with No Location
- **File:** `godot-world-fracture/audio/score/m48/voice_behind_signal.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Thalassia ambience, Listener motif and distant low strings | | Outer Boundary investigation | Mysterious orchestral pulses and restrained percussion | | Passage entry | Expansive choir, rising strings and deep cinematic bass | | Spatial traversal | Layered electronic textures, orchestral movement and environmental rhythm | | Sentinel introduction | Heavy
- **Prompt:** Mysterious cinematic exploration music, a voice with no location in Beneath the Outer Boundary Network, glassy synth textures, low strings, slow, curious, loopable

### finding_passage — Finding the Passage
- **File:** `godot-world-fracture/audio/score/m48/finding_passage.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Thalassia ambience, Listener motif and distant low strings | | Outer Boundary investigation | Mysterious orchestral pulses and restrained percussion | | Passage entry | Expansive choir, rising strings and deep cinematic bass | | Spatial traversal | Layered electronic textures, orchestral movement and environmental rhythm | | Sentinel introduction | Heavy
- **Prompt:** Cinematic tension, finding the passage in Beneath the Outer Boundary Network, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### spaces_between — The Spaces Between
- **File:** `godot-world-fracture/audio/score/m48/spaces_between.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Thalassia ambience, Listener motif and distant low strings | | Outer Boundary investigation | Mysterious orchestral pulses and restrained percussion | | Passage entry | Expansive choir, rising strings and deep cinematic bass | | Spatial traversal | Layered electronic textures, orchestral movement and environmental rhythm | | Sentinel introduction | Heavy
- **Prompt:** Mysterious cinematic exploration music, the spaces between in Beneath the Outer Boundary Network, glassy synth textures, low strings, slow, curious, loopable

### passage_sentinel — The Passage Sentinel
- **File:** `godot-world-fracture/audio/score/m48/passage_sentinel.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Thalassia ambience, Listener motif and distant low strings | | Outer Boundary investigation | Mysterious orchestral pulses and restrained percussion | | Passage entry | Expansive choir, rising strings and deep cinematic bass | | Spatial traversal | Layered electronic textures, orchestral movement and environmental rhythm | | Sentinel introduction | Heavy
- **Prompt:** Epic cinematic boss battle music, the passage sentinel in Beneath the Outer Boundary Network, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### first_conversation — The First Conversation
- **File:** `godot-world-fracture/audio/score/m48/first_conversation.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Thalassia ambience, Listener motif and distant low strings | | Outer Boundary investigation | Mysterious orchestral pulses and restrained percussion | | Passage entry | Expansive choir, rising strings and deep cinematic bass | | Spatial traversal | Layered electronic textures, orchestral movement and environmental rhythm | | Sentinel introduction | Heavy
- **Prompt:** Mysterious cinematic exploration music, the first conversation in Beneath the Outer Boundary Network, glassy synth textures, low strings, slow, curious, loopable

### passage_collapses — The Passage Collapses
- **File:** `godot-world-fracture/audio/score/m48/passage_collapses.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Thalassia ambience, Listener motif and distant low strings | | Outer Boundary investigation | Mysterious orchestral pulses and restrained percussion | | Passage entry | Expansive choir, rising strings and deep cinematic bass | | Spatial traversal | Layered electronic textures, orchestral movement and environmental rhythm | | Sentinel introduction | Heavy
- **Prompt:** Cinematic tension, the passage collapses in Beneath the Outer Boundary Network, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### novas_missing_memory — NOVA's Missing Memory
- **File:** `godot-world-fracture/audio/score/m48/novas_missing_memory.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Thalassia ambience, Listener motif and distant low strings | | Outer Boundary investigation | Mysterious orchestral pulses and restrained percussion | | Passage entry | Expansive choir, rising strings and deep cinematic bass | | Spatial traversal | Layered electronic textures, orchestral movement and environmental rhythm | | Sentinel introduction | Heavy
- **Prompt:** Mysterious cinematic exploration music, nova's missing memory in Beneath the Outer Boundary Network, glassy synth textures, low strings, slow, curious, loopable

## Mission 49 — The Memory NOVA Forgot

### nova_forgot — The Record That Should Not Exist
- **File:** `godot-world-fracture/audio/score/m49/nova_forgot.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Thalassia theme with deep underwater orchestral ambience | | District defense | Energetic hybrid action music, driving percussion and brass | | Foundation descent | Slow strings, deep resonant tones and distant choir | | Memory channel activation | Layered piano, strings and subtle rhythmic pulses | | Devourer introduction | Dark orchestral choir, low br
- **Prompt:** Mysterious cinematic exploration music, the record that should not exist in Thalassia — the foundation, glassy synth textures, low strings, slow, curious, loopable

### thalassia_pressure — Thalassia Under Pressure
- **File:** `godot-world-fracture/audio/score/m49/thalassia_pressure.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Thalassia theme with deep underwater orchestral ambience | | District defense | Energetic hybrid action music, driving percussion and brass | | Foundation descent | Slow strings, deep resonant tones and distant choir | | Memory channel activation | Layered piano, strings and subtle rhythmic pulses | | Devourer introduction | Dark orchestral choir, low br
- **Prompt:** Driving hybrid orchestral combat music, thalassia under pressure in Thalassia — the foundation, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### foundation_descent_49 — The Foundation Descent
- **File:** `godot-world-fracture/audio/score/m49/foundation_descent_49.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Thalassia theme with deep underwater orchestral ambience | | District defense | Energetic hybrid action music, driving percussion and brass | | Foundation descent | Slow strings, deep resonant tones and distant choir | | Memory channel activation | Layered piano, strings and subtle rhythmic pulses | | Devourer introduction | Dark orchestral choir, low br
- **Prompt:** Cinematic tension, the foundation descent in Thalassia — the foundation, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### protecting_memory — Protecting the Memory
- **File:** `godot-world-fracture/audio/score/m49/protecting_memory.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Thalassia theme with deep underwater orchestral ambience | | District defense | Energetic hybrid action music, driving percussion and brass | | Foundation descent | Slow strings, deep resonant tones and distant choir | | Memory channel activation | Layered piano, strings and subtle rhythmic pulses | | Devourer introduction | Dark orchestral choir, low br
- **Prompt:** Driving hybrid orchestral combat music, protecting the memory in Thalassia — the foundation, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### memory_devourer — The Memory Devourer
- **File:** `godot-world-fracture/audio/score/m49/memory_devourer.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Thalassia theme with deep underwater orchestral ambience | | District defense | Energetic hybrid action music, driving percussion and brass | | Foundation descent | Slow strings, deep resonant tones and distant choir | | Memory channel activation | Layered piano, strings and subtle rhythmic pulses | | Devourer introduction | Dark orchestral choir, low br
- **Prompt:** Epic cinematic boss battle music, the memory devourer in Thalassia — the foundation, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### recovered_memory — NOVA's Recovered Memory
- **File:** `godot-world-fracture/audio/score/m49/recovered_memory.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Thalassia theme with deep underwater orchestral ambience | | District defense | Energetic hybrid action music, driving percussion and brass | | Foundation descent | Slow strings, deep resonant tones and distant choir | | Memory channel activation | Layered piano, strings and subtle rhythmic pulses | | Devourer introduction | Dark orchestral choir, low br
- **Prompt:** Mysterious cinematic exploration music, nova's recovered memory in Thalassia — the foundation, glassy synth textures, low strings, slow, curious, loopable

## Mission 50 — The Memory Beneath the Seal

### beneath_seal — Returning to the First Seal
- **File:** `godot-world-fracture/audio/score/m50/beneath_seal.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | First Keeper motif with restrained strings and distant choir | | First Seal combat | Full cinematic war score, driving percussion and aggressive brass | | Descent | Deep orchestral ambience, low strings and resonant tones | | Memory reconstruction | Emotional strings, piano and the Fivenote motif | | Colossus introduction | Massive brass, choir and risin
- **Prompt:** Mysterious cinematic exploration music, returning to the first seal in Aetherion — beneath the First Seal, glassy synth textures, low strings, slow, curious, loopable

### secure_descent — Secure the Descent
- **File:** `godot-world-fracture/audio/score/m50/secure_descent.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | First Keeper motif with restrained strings and distant choir | | First Seal combat | Full cinematic war score, driving percussion and aggressive brass | | Descent | Deep orchestral ambience, low strings and resonant tones | | Memory reconstruction | Emotional strings, piano and the Fivenote motif | | Colossus introduction | Massive brass, choir and risin
- **Prompt:** Driving hybrid orchestral combat music, secure the descent in Aetherion — beneath the First Seal, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### original_descent — The Original Descent
- **File:** `godot-world-fracture/audio/score/m50/original_descent.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | First Keeper motif with restrained strings and distant choir | | First Seal combat | Full cinematic war score, driving percussion and aggressive brass | | Descent | Deep orchestral ambience, low strings and resonant tones | | Memory reconstruction | Emotional strings, piano and the Fivenote motif | | Colossus introduction | Massive brass, choir and risin
- **Prompt:** Cinematic tension, the original descent in Aetherion — beneath the First Seal, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### divided_memory — Reconstructing the Divided Memory
- **File:** `godot-world-fracture/audio/score/m50/divided_memory.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | First Keeper motif with restrained strings and distant choir | | First Seal combat | Full cinematic war score, driving percussion and aggressive brass | | Descent | Deep orchestral ambience, low strings and resonant tones | | Memory reconstruction | Emotional strings, piano and the Fivenote motif | | Colossus introduction | Massive brass, choir and risin
- **Prompt:** Mysterious cinematic exploration music, reconstructing the divided memory in Aetherion — beneath the First Seal, glassy synth textures, low strings, slow, curious, loopable

### mnemonic_colossus — The Mnemonic Colossus
- **File:** `godot-world-fracture/audio/score/m50/mnemonic_colossus.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening | First Keeper motif with restrained strings and distant choir | | First Seal combat | Full cinematic war score, driving percussion and aggressive brass | | Descent | Deep orchestral ambience, low strings and resonant tones | | Memory reconstruction | Emotional strings, piano and the Fivenote motif | | Colossus introduction | Massive brass, choir and risin
- **Prompt:** Epic cinematic boss battle music, the mnemonic colossus in Aetherion — beneath the First Seal, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### sixth_authority_wakes — The Sixth Authority
- **File:** `godot-world-fracture/audio/score/m50/sixth_authority_wakes.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | First Keeper motif with restrained strings and distant choir | | First Seal combat | Full cinematic war score, driving percussion and aggressive brass | | Descent | Deep orchestral ambience, low strings and resonant tones | | Memory reconstruction | Emotional strings, piano and the Fivenote motif | | Colossus introduction | Massive brass, choir and risin
- **Prompt:** Mysterious cinematic exploration music, the sixth authority in Aetherion — beneath the First Seal, glassy synth textures, low strings, slow, curious, loopable

## Mission 51 — The Right to Choose

### right_to_choose — An Agreement Without Permission
- **File:** `godot-world-fracture/audio/score/m51/right_to_choose.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Reflective First Keeper motif and low strings | | Meridian crossing | Expansive orchestral adventure score with rhythmic percussion | | Five gates | Five distinct musical variations built from the ancient motif | | First Keeper scene | Emotional strings and restrained piano | | Accord Keeper introduction | Monumental brass and choir | | Boss phases | Dyn
- **Prompt:** Mysterious cinematic exploration music, an agreement without permission in The Meridian Expanse — the Hall of Accord, glassy synth textures, low strings, slow, curious, loopable

### meridian_crossing — The Meridian Crossing
- **File:** `godot-world-fracture/audio/score/m51/meridian_crossing.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Reflective First Keeper motif and low strings | | Meridian crossing | Expansive orchestral adventure score with rhythmic percussion | | Five gates | Five distinct musical variations built from the ancient motif | | First Keeper scene | Emotional strings and restrained piano | | Accord Keeper introduction | Monumental brass and choir | | Boss phases | Dyn
- **Prompt:** Cinematic tension, the meridian crossing in The Meridian Expanse — the Hall of Accord, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### five_gates — The Five Gates
- **File:** `godot-world-fracture/audio/score/m51/five_gates.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Reflective First Keeper motif and low strings | | Meridian crossing | Expansive orchestral adventure score with rhythmic percussion | | Five gates | Five distinct musical variations built from the ancient motif | | First Keeper scene | Emotional strings and restrained piano | | Accord Keeper introduction | Monumental brass and choir | | Boss phases | Dyn
- **Prompt:** Mysterious cinematic exploration music, the five gates in The Meridian Expanse — the Hall of Accord, glassy synth textures, low strings, slow, curious, loopable

### hall_of_accord — The Hall of Accord
- **File:** `godot-world-fracture/audio/score/m51/hall_of_accord.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Reflective First Keeper motif and low strings | | Meridian crossing | Expansive orchestral adventure score with rhythmic percussion | | Five gates | Five distinct musical variations built from the ancient motif | | First Keeper scene | Emotional strings and restrained piano | | Accord Keeper introduction | Monumental brass and choir | | Boss phases | Dyn
- **Prompt:** Mysterious cinematic exploration music, the hall of accord in The Meridian Expanse — the Hall of Accord, glassy synth textures, low strings, slow, curious, loopable

### accord_keeper — The Accord Keeper
- **File:** `godot-world-fracture/audio/score/m51/accord_keeper.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Reflective First Keeper motif and low strings | | Meridian crossing | Expansive orchestral adventure score with rhythmic percussion | | Five gates | Five distinct musical variations built from the ancient motif | | First Keeper scene | Emotional strings and restrained piano | | Accord Keeper introduction | Monumental brass and choir | | Boss phases | Dyn
- **Prompt:** Epic cinematic boss battle music, the accord keeper in The Meridian Expanse — the Hall of Accord, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### world_has_vote — The World Has a Vote
- **File:** `godot-world-fracture/audio/score/m51/world_has_vote.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Reflective First Keeper motif and low strings | | Meridian crossing | Expansive orchestral adventure score with rhythmic percussion | | Five gates | Five distinct musical variations built from the ancient motif | | First Keeper scene | Emotional strings and restrained piano | | Accord Keeper introduction | Monumental brass and choir | | Boss phases | Dyn
- **Prompt:** Mysterious cinematic exploration music, the world has a vote in The Meridian Expanse — the Hall of Accord, glassy synth textures, low strings, slow, curious, loopable

## Mission 52 — The Agreement That Broke

### agreement_broke — What Happened That Day?
- **File:** `godot-world-fracture/audio/score/m52/agreement_broke.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Reflective orchestral theme with First Keeper motif | | Meridian battle | Largescale cinematic war music, aggressive percussion and brass | | Original connection exploration | Deep choir, resonant strings and ancient atmospheric tones | | Historical reconstruction | Emotional orchestral storytelling with distinct character motifs | | Accord Breaker intro
- **Prompt:** Mysterious cinematic exploration music, what happened that day? in Aetherion — the original connection, glassy synth textures, low strings, slow, curious, loopable

### battle_meridian — The Battle for the Meridian
- **File:** `godot-world-fracture/audio/score/m52/battle_meridian.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Reflective orchestral theme with First Keeper motif | | Meridian battle | Largescale cinematic war music, aggressive percussion and brass | | Original connection exploration | Deep choir, resonant strings and ancient atmospheric tones | | Historical reconstruction | Emotional orchestral storytelling with distinct character motifs | | Accord Breaker intro
- **Prompt:** Driving hybrid orchestral combat music, the battle for the meridian in Aetherion — the original connection, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### original_failure — The Original Connection
- **File:** `godot-world-fracture/audio/score/m52/original_failure.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Reflective orchestral theme with First Keeper motif | | Meridian battle | Largescale cinematic war music, aggressive percussion and brass | | Original connection exploration | Deep choir, resonant strings and ancient atmospheric tones | | Historical reconstruction | Emotional orchestral storytelling with distinct character motifs | | Accord Breaker intro
- **Prompt:** Mysterious cinematic exploration music, the original connection in Aetherion — the original connection, glassy synth textures, low strings, slow, curious, loopable

### accord_breaker — The Accord Breaker
- **File:** `godot-world-fracture/audio/score/m52/accord_breaker.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Reflective orchestral theme with First Keeper motif | | Meridian battle | Largescale cinematic war music, aggressive percussion and brass | | Original connection exploration | Deep choir, resonant strings and ancient atmospheric tones | | Historical reconstruction | Emotional orchestral storytelling with distinct character motifs | | Accord Breaker intro
- **Prompt:** Epic cinematic boss battle music, the accord breaker in Aetherion — the original connection, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### world_begins_answer — The World Begins to Answer
- **File:** `godot-world-fracture/audio/score/m52/world_begins_answer.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Reflective orchestral theme with First Keeper motif | | Meridian battle | Largescale cinematic war music, aggressive percussion and brass | | Original connection exploration | Deep choir, resonant strings and ancient atmospheric tones | | Historical reconstruction | Emotional orchestral storytelling with distinct character motifs | | Accord Breaker intro
- **Prompt:** Mysterious cinematic exploration music, the world begins to answer in Aetherion — the original connection, glassy synth textures, low strings, slow, curious, loopable

## Mission 53 — When the World Answers

### first_response — The First Response
- **File:** `godot-world-fracture/audio/score/m53/first_response.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Main campaign theme with restrained tension | | Nexus City defense | Modern cinematic action score with percussion, strings and brass | | Verdant Forest | Organic orchestral textures, woodwinds and evolving strings | | Thalassia crisis | Deep underwater ambience, low brass and pulsing orchestral rhythms | | Signal alignment | Three regional musical theme
- **Prompt:** Mysterious cinematic exploration music, the first response in Nexus City, Verdant Forest and Thalassia, glassy synth textures, low strings, slow, curious, loopable

### silent_district_53 — Nexus City: The Silent District
- **File:** `godot-world-fracture/audio/score/m53/silent_district_53.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Main campaign theme with restrained tension | | Nexus City defense | Modern cinematic action score with percussion, strings and brass | | Verdant Forest | Organic orchestral textures, woodwinds and evolving strings | | Thalassia crisis | Deep underwater ambience, low brass and pulsing orchestral rhythms | | Signal alignment | Three regional musical theme
- **Prompt:** Mysterious cinematic exploration music, nexus city: the silent district in Nexus City, Verdant Forest and Thalassia, glassy synth textures, low strings, slow, curious, loopable

### living_signal — Verdant Forest: The Living Signal
- **File:** `godot-world-fracture/audio/score/m53/living_signal.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Main campaign theme with restrained tension | | Nexus City defense | Modern cinematic action score with percussion, strings and brass | | Verdant Forest | Organic orchestral textures, woodwinds and evolving strings | | Thalassia crisis | Deep underwater ambience, low brass and pulsing orchestral rhythms | | Signal alignment | Three regional musical theme
- **Prompt:** Mysterious cinematic exploration music, verdant forest: the living signal in Nexus City, Verdant Forest and Thalassia, glassy synth textures, low strings, slow, curious, loopable

### city_that_hears — Thalassia: The City That Hears
- **File:** `godot-world-fracture/audio/score/m53/city_that_hears.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Main campaign theme with restrained tension | | Nexus City defense | Modern cinematic action score with percussion, strings and brass | | Verdant Forest | Organic orchestral textures, woodwinds and evolving strings | | Thalassia crisis | Deep underwater ambience, low brass and pulsing orchestral rhythms | | Signal alignment | Three regional musical theme
- **Prompt:** Cinematic tension, thalassia: the city that hears in Nexus City, Verdant Forest and Thalassia, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### convergence_engine — The Three Signals Converge
- **File:** `godot-world-fracture/audio/score/m53/convergence_engine.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Main campaign theme with restrained tension | | Nexus City defense | Modern cinematic action score with percussion, strings and brass | | Verdant Forest | Organic orchestral textures, woodwinds and evolving strings | | Thalassia crisis | Deep underwater ambience, low brass and pulsing orchestral rhythms | | Signal alignment | Three regional musical theme
- **Prompt:** Epic cinematic boss battle music, the three signals converge in Nexus City, Verdant Forest and Thalassia, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### not_one_voice — The World Is Not One Voice
- **File:** `godot-world-fracture/audio/score/m53/not_one_voice.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Main campaign theme with restrained tension | | Nexus City defense | Modern cinematic action score with percussion, strings and brass | | Verdant Forest | Organic orchestral textures, woodwinds and evolving strings | | Thalassia crisis | Deep underwater ambience, low brass and pulsing orchestral rhythms | | Signal alignment | Three regional musical theme
- **Prompt:** Mysterious cinematic exploration music, the world is not one voice in Nexus City, Verdant Forest and Thalassia, glassy synth textures, low strings, slow, curious, loopable

## Mission 54 — The People Left Outside

### left_outside — Outside the Protection
- **File:** `godot-world-fracture/audio/score/m54/left_outside.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Wastelands theme with low strings and restrained percussion | | Desert crossing | Cinematic adventure score with rhythmic percussion and expansive brass | | Settlement exploration | Warm acoustic textures and understated orchestral ambience | | Rebel confrontation | Tense strings and restrained low percussion | | Settlement assault | Full hybrid action s
- **Prompt:** Mysterious cinematic exploration music, outside the protection in The western Wastelands, glassy synth textures, low strings, slow, curious, loopable

### crossing_wastelands — Crossing the Wastelands
- **File:** `godot-world-fracture/audio/score/m54/crossing_wastelands.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Wastelands theme with low strings and restrained percussion | | Desert crossing | Cinematic adventure score with rhythmic percussion and expansive brass | | Settlement exploration | Warm acoustic textures and understated orchestral ambience | | Rebel confrontation | Tense strings and restrained low percussion | | Settlement assault | Full hybrid action s
- **Prompt:** Cinematic tension, crossing the wastelands in The western Wastelands, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### the_settlement — The Settlement
- **File:** `godot-world-fracture/audio/score/m54/the_settlement.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Wastelands theme with low strings and restrained percussion | | Desert crossing | Cinematic adventure score with rhythmic percussion and expansive brass | | Settlement exploration | Warm acoustic textures and understated orchestral ambience | | Rebel confrontation | Tense strings and restrained low percussion | | Settlement assault | Full hybrid action s
- **Prompt:** Cinematic tension, the settlement in The western Wastelands, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### station_assault — The Monitoring Station Assault
- **File:** `godot-world-fracture/audio/score/m54/station_assault.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Wastelands theme with low strings and restrained percussion | | Desert crossing | Cinematic adventure score with rhythmic percussion and expansive brass | | Settlement exploration | Warm acoustic textures and understated orchestral ambience | | Rebel confrontation | Tense strings and restrained low percussion | | Settlement assault | Full hybrid action s
- **Prompt:** Driving hybrid orchestral combat music, the monitoring station assault in The western Wastelands, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### exclusion_marshal — The Exclusion Marshal
- **File:** `godot-world-fracture/audio/score/m54/exclusion_marshal.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Wastelands theme with low strings and restrained percussion | | Desert crossing | Cinematic adventure score with rhythmic percussion and expansive brass | | Settlement exploration | Warm acoustic textures and understated orchestral ambience | | Rebel confrontation | Tense strings and restrained low percussion | | Settlement assault | Full hybrid action s
- **Prompt:** Epic cinematic boss battle music, the exclusion marshal in The western Wastelands, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### place_on_map — A Place on the Map
- **File:** `godot-world-fracture/audio/score/m54/place_on_map.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Wastelands theme with low strings and restrained percussion | | Desert crossing | Cinematic adventure score with rhythmic percussion and expansive brass | | Settlement exploration | Warm acoustic textures and understated orchestral ambience | | Rebel confrontation | Tense strings and restrained low percussion | | Settlement assault | Full hybrid action s
- **Prompt:** Mysterious cinematic exploration music, a place on the map in The western Wastelands, glassy synth textures, low strings, slow, curious, loopable

## Mission 55 — The False Authority

### false_authority — A Stolen Decision
- **File:** `godot-world-fracture/audio/score/m55/false_authority.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Dark Ascendancy motif blended with the campaign theme | | Blacksite infiltration | Tense orchestral strings, low percussion and restrained electronic textures | | Research laboratories | Mechanical rhythmic textures with unsettling orchestral undertones | | Experiment activation | Rising brass and layered choir | | False Arbiter introduction | Heavy cine
- **Prompt:** Mysterious cinematic exploration music, a stolen decision in Obsidian Reach — the blacksite, glassy synth textures, low strings, slow, curious, loopable

### infiltration — Infiltration
- **File:** `godot-world-fracture/audio/score/m55/infiltration.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Dark Ascendancy motif blended with the campaign theme | | Blacksite infiltration | Tense orchestral strings, low percussion and restrained electronic textures | | Research laboratories | Mechanical rhythmic textures with unsettling orchestral undertones | | Experiment activation | Rising brass and layered choir | | False Arbiter introduction | Heavy cine
- **Prompt:** Cinematic tension, infiltration in Obsidian Reach — the blacksite, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### artificial_archive — The Artificial Archive
- **File:** `godot-world-fracture/audio/score/m55/artificial_archive.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Dark Ascendancy motif blended with the campaign theme | | Blacksite infiltration | Tense orchestral strings, low percussion and restrained electronic textures | | Research laboratories | Mechanical rhythmic textures with unsettling orchestral undertones | | Experiment activation | Rising brass and layered choir | | False Arbiter introduction | Heavy cine
- **Prompt:** Mysterious cinematic exploration music, the artificial archive in Obsidian Reach — the blacksite, glassy synth textures, low strings, slow, curious, loopable

### false_arbiter — The False Arbiter
- **File:** `godot-world-fracture/audio/score/m55/false_arbiter.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Dark Ascendancy motif blended with the campaign theme | | Blacksite infiltration | Tense orchestral strings, low percussion and restrained electronic textures | | Research laboratories | Mechanical rhythmic textures with unsettling orchestral undertones | | Experiment activation | Rising brass and layered choir | | False Arbiter introduction | Heavy cine
- **Prompt:** Epic cinematic boss battle music, the false arbiter in Obsidian Reach — the blacksite, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### hidden_recording — The Hidden Recording
- **File:** `godot-world-fracture/audio/score/m55/hidden_recording.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Dark Ascendancy motif blended with the campaign theme | | Blacksite infiltration | Tense orchestral strings, low percussion and restrained electronic textures | | Research laboratories | Mechanical rhythmic textures with unsettling orchestral undertones | | Experiment activation | Rising brass and layered choir | | False Arbiter introduction | Heavy cine
- **Prompt:** Mysterious cinematic exploration music, the hidden recording in Obsidian Reach — the blacksite, glassy synth textures, low strings, slow, curious, loopable

### project_dominion — Project Dominion
- **File:** `godot-world-fracture/audio/score/m55/project_dominion.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Dark Ascendancy motif blended with the campaign theme | | Blacksite infiltration | Tense orchestral strings, low percussion and restrained electronic textures | | Research laboratories | Mechanical rhythmic textures with unsettling orchestral undertones | | Experiment activation | Rising brass and layered choir | | False Arbiter introduction | Heavy cine
- **Prompt:** Mysterious cinematic exploration music, project dominion in Obsidian Reach — the blacksite, glassy synth textures, low strings, slow, curious, loopable

## Mission 56 — The Three Dominion Sites

### dominion_sites — Three Points on the Map
- **File:** `godot-world-fracture/audio/score/m56/dominion_sites.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Project Dominion motif with low orchestral strings | | Site Alpha | Mechanical orchestral rhythm, industrial percussion | | Site Beta | Heavy brass, deep percussion and tense strings | | Site Gamma | Escalating military action score | | Siege Architect introduction | Massive brass and choir | | Boss phases | Dynamic hybrid orchestral score with escalatin
- **Prompt:** Mysterious cinematic exploration music, three points on the map in Project Dominion — Sites Alpha, Beta and Gamma, glassy synth textures, low strings, slow, curious, loopable

### archive_factory — Site Alpha — The Archive Factory
- **File:** `godot-world-fracture/audio/score/m56/archive_factory.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Project Dominion motif with low orchestral strings | | Site Alpha | Mechanical orchestral rhythm, industrial percussion | | Site Beta | Heavy brass, deep percussion and tense strings | | Site Gamma | Escalating military action score | | Siege Architect introduction | Massive brass and choir | | Boss phases | Dynamic hybrid orchestral score with escalatin
- **Prompt:** Driving hybrid orchestral combat music, site alpha — the archive factory in Project Dominion — Sites Alpha, Beta and Gamma, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### crucible — Site Beta — The Crucible
- **File:** `godot-world-fracture/audio/score/m56/crucible.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Project Dominion motif with low orchestral strings | | Site Alpha | Mechanical orchestral rhythm, industrial percussion | | Site Beta | Heavy brass, deep percussion and tense strings | | Site Gamma | Escalating military action score | | Siege Architect introduction | Massive brass and choir | | Boss phases | Dynamic hybrid orchestral score with escalatin
- **Prompt:** Driving hybrid orchestral combat music, site beta — the crucible in Project Dominion — Sites Alpha, Beta and Gamma, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### synchronization_tower — Site Gamma — The Synchronization Tower
- **File:** `godot-world-fracture/audio/score/m56/synchronization_tower.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Project Dominion motif with low orchestral strings | | Site Alpha | Mechanical orchestral rhythm, industrial percussion | | Site Beta | Heavy brass, deep percussion and tense strings | | Site Gamma | Escalating military action score | | Siege Architect introduction | Massive brass and choir | | Boss phases | Dynamic hybrid orchestral score with escalatin
- **Prompt:** Cinematic tension, site gamma — the synchronization tower in Project Dominion — Sites Alpha, Beta and Gamma, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### siege_architect — Dominion Siege Architect
- **File:** `godot-world-fracture/audio/score/m56/siege_architect.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Project Dominion motif with low orchestral strings | | Site Alpha | Mechanical orchestral rhythm, industrial percussion | | Site Beta | Heavy brass, deep percussion and tense strings | | Site Gamma | Escalating military action score | | Siege Architect introduction | Massive brass and choir | | Boss phases | Dynamic hybrid orchestral score with escalatin
- **Prompt:** Epic cinematic boss battle music, dominion siege architect in Project Dominion — Sites Alpha, Beta and Gamma, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### foundation_remains — The Foundation Remains
- **File:** `godot-world-fracture/audio/score/m56/foundation_remains.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Project Dominion motif with low orchestral strings | | Site Alpha | Mechanical orchestral rhythm, industrial percussion | | Site Beta | Heavy brass, deep percussion and tense strings | | Site Gamma | Escalating military action score | | Siege Architect introduction | Massive brass and choir | | Boss phases | Dynamic hybrid orchestral score with escalatin
- **Prompt:** Mysterious cinematic exploration music, the foundation remains in Project Dominion — Sites Alpha, Beta and Gamma, glassy synth textures, low strings, slow, curious, loopable

## Mission 57 — The City Beneath the Black Glass

### black_glass — The Sealed City
- **File:** `godot-world-fracture/audio/score/m57/black_glass.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Dark atmospheric orchestral score with low strings | | Surface exploration | Minimal piano, distant choir and subtle environmental textures | | Lower city | Suspenseful strings and restrained electronic ambience | | Memory reconstruction | Emotional orchestral themes with fragmented musical motifs | | Glassbound Sovereign introduction | Deep choir, low b
- **Prompt:** Mysterious cinematic exploration music, the sealed city in Veyra — the sealed city, glassy synth textures, low strings, slow, curious, loopable

### empty_streets — The Empty Streets
- **File:** `godot-world-fracture/audio/score/m57/empty_streets.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Dark atmospheric orchestral score with low strings | | Surface exploration | Minimal piano, distant choir and subtle environmental textures | | Lower city | Suspenseful strings and restrained electronic ambience | | Memory reconstruction | Emotional orchestral themes with fragmented musical motifs | | Glassbound Sovereign introduction | Deep choir, low b
- **Prompt:** Mysterious cinematic exploration music, the empty streets in Veyra — the sealed city, glassy synth textures, low strings, slow, curious, loopable

### lower_city — The Lower City
- **File:** `godot-world-fracture/audio/score/m57/lower_city.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Dark atmospheric orchestral score with low strings | | Surface exploration | Minimal piano, distant choir and subtle environmental textures | | Lower city | Suspenseful strings and restrained electronic ambience | | Memory reconstruction | Emotional orchestral themes with fragmented musical motifs | | Glassbound Sovereign introduction | Deep choir, low b
- **Prompt:** Driving hybrid orchestral combat music, the lower city in Veyra — the sealed city, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### veyra_remembers — The City Remembers
- **File:** `godot-world-fracture/audio/score/m57/veyra_remembers.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Dark atmospheric orchestral score with low strings | | Surface exploration | Minimal piano, distant choir and subtle environmental textures | | Lower city | Suspenseful strings and restrained electronic ambience | | Memory reconstruction | Emotional orchestral themes with fragmented musical motifs | | Glassbound Sovereign introduction | Deep choir, low b
- **Prompt:** Restrained emotional cinematic underscore, the city remembers in Veyra — the sealed city, soft strings and piano, slow, loopable

### glassbound_sovereign — The Glassbound Sovereign
- **File:** `godot-world-fracture/audio/score/m57/glassbound_sovereign.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Dark atmospheric orchestral score with low strings | | Surface exploration | Minimal piano, distant choir and subtle environmental textures | | Lower city | Suspenseful strings and restrained electronic ambience | | Memory reconstruction | Emotional orchestral themes with fragmented musical motifs | | Glassbound Sovereign introduction | Deep choir, low b
- **Prompt:** Epic cinematic boss battle music, the glassbound sovereign in Veyra — the sealed city, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### first_respondent_57 — The First Respondent
- **File:** `godot-world-fracture/audio/score/m57/first_respondent_57.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Dark atmospheric orchestral score with low strings | | Surface exploration | Minimal piano, distant choir and subtle environmental textures | | Lower city | Suspenseful strings and restrained electronic ambience | | Memory reconstruction | Emotional orchestral themes with fragmented musical motifs | | Glassbound Sovereign introduction | Deep choir, low b
- **Prompt:** Mysterious cinematic exploration music, the first respondent in Veyra — the sealed city, glassy synth textures, low strings, slow, curious, loopable

## Mission 58 — The First Respondent

### broken_horizon — The Broken Horizon
- **File:** `godot-world-fracture/audio/score/m58/broken_horizon.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Expansive orchestral exploration theme with distant choir | | Broken Meridian | Atmospheric strings, deep percussion and evolving brass | | Observation trials | Minimal music that responds to puzzle progress | | First transmission | Gentle piano, strings and restrained choir | | Warden introduction | Grand orchestral brass and percussion | | Boss combat 
- **Prompt:** Mysterious cinematic exploration music, the broken horizon in The Observatory — the Broken Meridian, glassy synth textures, low strings, slow, curious, loopable

### broken_meridian — The Broken Meridian
- **File:** `godot-world-fracture/audio/score/m58/broken_meridian.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Expansive orchestral exploration theme with distant choir | | Broken Meridian | Atmospheric strings, deep percussion and evolving brass | | Observation trials | Minimal music that responds to puzzle progress | | First transmission | Gentle piano, strings and restrained choir | | Warden introduction | Grand orchestral brass and percussion | | Boss combat 
- **Prompt:** Cinematic tension, the broken meridian in The Observatory — the Broken Meridian, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### observation_trials — The Observation Trials
- **File:** `godot-world-fracture/audio/score/m58/observation_trials.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Expansive orchestral exploration theme with distant choir | | Broken Meridian | Atmospheric strings, deep percussion and evolving brass | | Observation trials | Minimal music that responds to puzzle progress | | First transmission | Gentle piano, strings and restrained choir | | Warden introduction | Grand orchestral brass and percussion | | Boss combat 
- **Prompt:** Mysterious cinematic exploration music, the observation trials in The Observatory — the Broken Meridian, glassy synth textures, low strings, slow, curious, loopable

### original_transmission — The Original Transmission
- **File:** `godot-world-fracture/audio/score/m58/original_transmission.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Expansive orchestral exploration theme with distant choir | | Broken Meridian | Atmospheric strings, deep percussion and evolving brass | | Observation trials | Minimal music that responds to puzzle progress | | First transmission | Gentle piano, strings and restrained choir | | Warden introduction | Grand orchestral brass and percussion | | Boss combat 
- **Prompt:** Mysterious cinematic exploration music, the original transmission in The Observatory — the Broken Meridian, glassy synth textures, low strings, slow, curious, loopable

### first_response_warden — The First Response Warden
- **File:** `godot-world-fracture/audio/score/m58/first_response_warden.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Expansive orchestral exploration theme with distant choir | | Broken Meridian | Atmospheric strings, deep percussion and evolving brass | | Observation trials | Minimal music that responds to puzzle progress | | First transmission | Gentle piano, strings and restrained choir | | Warden introduction | Grand orchestral brass and percussion | | Boss combat 
- **Prompt:** Epic cinematic boss battle music, the first response warden in The Observatory — the Broken Meridian, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### novas_reaction — NOVA's Reaction
- **File:** `godot-world-fracture/audio/score/m58/novas_reaction.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Expansive orchestral exploration theme with distant choir | | Broken Meridian | Atmospheric strings, deep percussion and evolving brass | | Observation trials | Minimal music that responds to puzzle progress | | First transmission | Gentle piano, strings and restrained choir | | Warden introduction | Grand orchestral brass and percussion | | Boss combat 
- **Prompt:** Mysterious cinematic exploration music, nova's reaction in The Observatory — the Broken Meridian, glassy synth textures, low strings, slow, curious, loopable

### response_continues — The Response Continues
- **File:** `godot-world-fracture/audio/score/m58/response_continues.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Expansive orchestral exploration theme with distant choir | | Broken Meridian | Atmospheric strings, deep percussion and evolving brass | | Observation trials | Minimal music that responds to puzzle progress | | First transmission | Gentle piano, strings and restrained choir | | Warden introduction | Grand orchestral brass and percussion | | Boss combat 
- **Prompt:** Mysterious cinematic exploration music, the response continues in The Observatory — the Broken Meridian, glassy synth textures, low strings, slow, curious, loopable

## Mission 59 — The Original Accord

### original_accord — The Place Where They Agreed
- **File:** `godot-world-fracture/audio/score/m59/original_accord.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening approach | Grand ancient orchestral theme, restrained and spacious | | Five chambers | Five distinct variations of the ancient motif | | Agreement reconstruction | Strings, piano and distant choir | | Sixth entrance | Music gradually removes layers until the response is audible | | Custodian introduction | Monumental brass and deep percussion | | Boss comb
- **Prompt:** Mysterious cinematic exploration music, the place where they agreed in The Original Accord, glassy synth textures, low strings, slow, curious, loopable

### five_entrances — The Five Entrances
- **File:** `godot-world-fracture/audio/score/m59/five_entrances.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening approach | Grand ancient orchestral theme, restrained and spacious | | Five chambers | Five distinct variations of the ancient motif | | Agreement reconstruction | Strings, piano and distant choir | | Sixth entrance | Music gradually removes layers until the response is audible | | Custodian introduction | Monumental brass and deep percussion | | Boss comb
- **Prompt:** Mysterious cinematic exploration music, the five entrances in The Original Accord, glassy synth textures, low strings, slow, curious, loopable

### agreement_chamber — The Agreement Chamber
- **File:** `godot-world-fracture/audio/score/m59/agreement_chamber.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening approach | Grand ancient orchestral theme, restrained and spacious | | Five chambers | Five distinct variations of the ancient motif | | Agreement reconstruction | Strings, piano and distant choir | | Sixth entrance | Music gradually removes layers until the response is audible | | Custodian introduction | Monumental brass and deep percussion | | Boss comb
- **Prompt:** Mysterious cinematic exploration music, the agreement chamber in The Original Accord, glassy synth textures, low strings, slow, curious, loopable

### sixth_entrance — The Sixth Entrance
- **File:** `godot-world-fracture/audio/score/m59/sixth_entrance.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening approach | Grand ancient orchestral theme, restrained and spacious | | Five chambers | Five distinct variations of the ancient motif | | Agreement reconstruction | Strings, piano and distant choir | | Sixth entrance | Music gradually removes layers until the response is audible | | Custodian introduction | Monumental brass and deep percussion | | Boss comb
- **Prompt:** Cinematic tension, the sixth entrance in The Original Accord, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### accord_custodian — Accord Custodian
- **File:** `godot-world-fracture/audio/score/m59/accord_custodian.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening approach | Grand ancient orchestral theme, restrained and spacious | | Five chambers | Five distinct variations of the ancient motif | | Agreement reconstruction | Strings, piano and distant choir | | Sixth entrance | Music gradually removes layers until the response is audible | | Custodian introduction | Monumental brass and deep percussion | | Boss comb
- **Prompt:** Epic cinematic boss battle music, accord custodian in The Original Accord, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### missing_principle — The Missing Principle
- **File:** `godot-world-fracture/audio/score/m59/missing_principle.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening approach | Grand ancient orchestral theme, restrained and spacious | | Five chambers | Five distinct variations of the ancient motif | | Agreement reconstruction | Strings, piano and distant choir | | Sixth entrance | Music gradually removes layers until the response is audible | | Custodian introduction | Monumental brass and deep percussion | | Boss comb
- **Prompt:** Mysterious cinematic exploration music, the missing principle in The Original Accord, glassy synth textures, low strings, slow, curious, loopable

## Mission 60 — The Vote That Never Happened

### five_signatures — Five Signatures
- **File:** `godot-world-fracture/audio/score/m60/five_signatures.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Restrained ancient orchestral theme | | Memory Vault | Characterdriven strings and piano | | Historical reconstruction | Layered voices and slowly developing orchestral tension | | First Keeper admission | Emotional low strings, with silence after key lines | | Annex infiltration | Tense hybrid stealth score | | Annex combat | Military orchestral action 
- **Prompt:** Mysterious cinematic exploration music, five signatures in The Memory Vault and Ascendancy's annex, glassy synth textures, low strings, slow, curious, loopable

### memory_vault_60 — The Memory Vault
- **File:** `godot-world-fracture/audio/score/m60/memory_vault_60.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Restrained ancient orchestral theme | | Memory Vault | Characterdriven strings and piano | | Historical reconstruction | Layered voices and slowly developing orchestral tension | | First Keeper admission | Emotional low strings, with silence after key lines | | Annex infiltration | Tense hybrid stealth score | | Annex combat | Military orchestral action 
- **Prompt:** Mysterious cinematic exploration music, the memory vault in The Memory Vault and Ascendancy's annex, glassy synth textures, low strings, slow, curious, loopable

### emergency_authorization — The Emergency Authorization
- **File:** `godot-world-fracture/audio/score/m60/emergency_authorization.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Restrained ancient orchestral theme | | Memory Vault | Characterdriven strings and piano | | Historical reconstruction | Layered voices and slowly developing orchestral tension | | First Keeper admission | Emotional low strings, with silence after key lines | | Annex infiltration | Tense hybrid stealth score | | Annex combat | Military orchestral action 
- **Prompt:** Mysterious cinematic exploration music, the emergency authorization in The Memory Vault and Ascendancy's annex, glassy synth textures, low strings, slow, curious, loopable

### historical_annex — Ascendancy's Historical Annex
- **File:** `godot-world-fracture/audio/score/m60/historical_annex.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Restrained ancient orchestral theme | | Memory Vault | Characterdriven strings and piano | | Historical reconstruction | Layered voices and slowly developing orchestral tension | | First Keeper admission | Emotional low strings, with silence after key lines | | Annex infiltration | Tense hybrid stealth score | | Annex combat | Military orchestral action 
- **Prompt:** Driving hybrid orchestral combat music, ascendancy's historical annex in The Memory Vault and Ascendancy's annex, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### verdict_engine — The Verdict Engine
- **File:** `godot-world-fracture/audio/score/m60/verdict_engine.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Restrained ancient orchestral theme | | Memory Vault | Characterdriven strings and piano | | Historical reconstruction | Layered voices and slowly developing orchestral tension | | First Keeper admission | Emotional low strings, with silence after key lines | | Annex infiltration | Tense hybrid stealth score | | Annex combat | Military orchestral action 
- **Prompt:** Epic cinematic boss battle music, the verdict engine in The Memory Vault and Ascendancy's annex, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### permanent_decision — The Cost of a Permanent Decision
- **File:** `godot-world-fracture/audio/score/m60/permanent_decision.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Restrained ancient orchestral theme | | Memory Vault | Characterdriven strings and piano | | Historical reconstruction | Layered voices and slowly developing orchestral tension | | First Keeper admission | Emotional low strings, with silence after key lines | | Annex infiltration | Tense hybrid stealth score | | Annex combat | Military orchestral action 
- **Prompt:** Dark minimal cinematic cue, the cost of a permanent decision in The Memory Vault and Ascendancy's annex, low drone, distant brass, near silence, slow, ominous, loopable

## Mission 61 — The People Who Were Never Asked

### never_asked — An Offer Nobody Made
- **File:** `godot-world-fracture/audio/score/m61/never_asked.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Dominion broadcast | Low synthetic orchestral tension | | Settlement defense | Cinematic military action score with strong percussion | | Civilian evacuation | Emotional strings layered beneath the action | | Darian and Rhea dialogue | Restrained Wastelands acoustic motif | | Outer Wastelands | Atmospheric regional music with sparse percussion | | Relay infiltrati
- **Prompt:** Mysterious cinematic exploration music, an offer nobody made in Ashen Crossing, glassy synth textures, low strings, slow, curious, loopable

### protect_residents — Protect the Residents
- **File:** `godot-world-fracture/audio/score/m61/protect_residents.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Dominion broadcast | Low synthetic orchestral tension | | Settlement defense | Cinematic military action score with strong percussion | | Civilian evacuation | Emotional strings layered beneath the action | | Darian and Rhea dialogue | Restrained Wastelands acoustic motif | | Outer Wastelands | Atmospheric regional music with sparse percussion | | Relay infiltrati
- **Prompt:** Driving hybrid orchestral combat music, protect the residents in Ashen Crossing, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### registration_network — The Dominion Registration Network
- **File:** `godot-world-fracture/audio/score/m61/registration_network.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Dominion broadcast | Low synthetic orchestral tension | | Settlement defense | Cinematic military action score with strong percussion | | Civilian evacuation | Emotional strings layered beneath the action | | Darian and Rhea dialogue | Restrained Wastelands acoustic motif | | Outer Wastelands | Atmospheric regional music with sparse percussion | | Relay infiltrati
- **Prompt:** Mysterious cinematic exploration music, the dominion registration network in Ashen Crossing, glassy synth textures, low strings, slow, curious, loopable

### relay_complex — The Relay Complex
- **File:** `godot-world-fracture/audio/score/m61/relay_complex.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Dominion broadcast | Low synthetic orchestral tension | | Settlement defense | Cinematic military action score with strong percussion | | Civilian evacuation | Emotional strings layered beneath the action | | Darian and Rhea dialogue | Restrained Wastelands acoustic motif | | Outer Wastelands | Atmospheric regional music with sparse percussion | | Relay infiltrati
- **Prompt:** Driving hybrid orchestral combat music, the relay complex in Ashen Crossing, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### arbitration_marshal — Dominion Arbitration Marshal
- **File:** `godot-world-fracture/audio/score/m61/arbitration_marshal.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Dominion broadcast | Low synthetic orchestral tension | | Settlement defense | Cinematic military action score with strong percussion | | Civilian evacuation | Emotional strings layered beneath the action | | Darian and Rhea dialogue | Restrained Wastelands acoustic motif | | Outer Wastelands | Atmospheric regional music with sparse percussion | | Relay infiltrati
- **Prompt:** Epic cinematic boss battle music, dominion arbitration marshal in Ashen Crossing, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### different_authority — A Different Kind of Authority
- **File:** `godot-world-fracture/audio/score/m61/different_authority.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Dominion broadcast | Low synthetic orchestral tension | | Settlement defense | Cinematic military action score with strong percussion | | Civilian evacuation | Emotional strings layered beneath the action | | Darian and Rhea dialogue | Restrained Wastelands acoustic motif | | Outer Wastelands | Atmospheric regional music with sparse percussion | | Relay infiltrati
- **Prompt:** Mysterious cinematic exploration music, a different kind of authority in Ashen Crossing, glassy synth textures, low strings, slow, curious, loopable

## Mission 62 — The Chamber of Review

### chamber_of_review — The Place Beneath the Agreement
- **File:** `godot-world-fracture/audio/score/m62/chamber_of_review.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening briefing | Restrained ancient orchestral theme | | Exterior approach | Expansive cinematic exploration score | | Dominion forward base | Military percussion and aggressive brass | | Six stations | Six evolving musical variations | | Chamber intrusion | Rising strings and distorted Dominion motif | | Review Guardian introduction | Monumental choir and deep 
- **Prompt:** Mysterious cinematic exploration music, the place beneath the agreement in The heart of the original network, glassy synth textures, low strings, slow, curious, loopable

### review_approach — The Approach
- **File:** `godot-world-fracture/audio/score/m62/review_approach.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening briefing | Restrained ancient orchestral theme | | Exterior approach | Expansive cinematic exploration score | | Dominion forward base | Military percussion and aggressive brass | | Six stations | Six evolving musical variations | | Chamber intrusion | Rising strings and distorted Dominion motif | | Review Guardian introduction | Monumental choir and deep 
- **Prompt:** Cinematic tension, the approach in The heart of the original network, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### six_positions — Six Positions
- **File:** `godot-world-fracture/audio/score/m62/six_positions.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening briefing | Restrained ancient orchestral theme | | Exterior approach | Expansive cinematic exploration score | | Dominion forward base | Military percussion and aggressive brass | | Six stations | Six evolving musical variations | | Chamber intrusion | Rising strings and distorted Dominion motif | | Review Guardian introduction | Monumental choir and deep 
- **Prompt:** Mysterious cinematic exploration music, six positions in The heart of the original network, glassy synth textures, low strings, slow, curious, loopable

### review_intrusion — Ascendancy's Intrusion
- **File:** `godot-world-fracture/audio/score/m62/review_intrusion.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening briefing | Restrained ancient orchestral theme | | Exterior approach | Expansive cinematic exploration score | | Dominion forward base | Military percussion and aggressive brass | | Six stations | Six evolving musical variations | | Chamber intrusion | Rising strings and distorted Dominion motif | | Review Guardian introduction | Monumental choir and deep 
- **Prompt:** Driving hybrid orchestral combat music, ascendancy's intrusion in The heart of the original network, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### review_guardian — Review Guardian
- **File:** `godot-world-fracture/audio/score/m62/review_guardian.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening briefing | Restrained ancient orchestral theme | | Exterior approach | Expansive cinematic exploration score | | Dominion forward base | Military percussion and aggressive brass | | Six stations | Six evolving musical variations | | Chamber intrusion | Rising strings and distorted Dominion motif | | Review Guardian introduction | Monumental choir and deep 
- **Prompt:** Epic cinematic boss battle music, review guardian in The heart of the original network, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### first_question — The First Question
- **File:** `godot-world-fracture/audio/score/m62/first_question.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening briefing | Restrained ancient orchestral theme | | Exterior approach | Expansive cinematic exploration score | | Dominion forward base | Military percussion and aggressive brass | | Six stations | Six evolving musical variations | | Chamber intrusion | Rising strings and distorted Dominion motif | | Review Guardian introduction | Monumental choir and deep 
- **Prompt:** Mysterious cinematic exploration music, the first question in The heart of the original network, glassy synth textures, low strings, slow, curious, loopable

## Mission 63 — The Authority Cannot Be Owned

### authority_not_owned — A Network Under Attack
- **File:** `godot-world-fracture/audio/score/m63/authority_not_owned.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Tense orchestral network theme | | Nexus City | Modern cinematic action with urban rhythm | | Verdant Forest | Organic orchestral strings and woodwinds | | Thalassia | Deep atmospheric strings, choir and underwater ambience | | Ashen Crossing | Wastelands acoustic theme developing into orchestral action | | Return to chamber | Four regional motifs woven 
- **Prompt:** Mysterious cinematic exploration music, a network under attack in Nexus City, Verdant Forest, Thalassia and Ashen Crossing, glassy synth textures, low strings, slow, curious, loopable

### right_to_refuse — Nexus City: The Right to Refuse
- **File:** `godot-world-fracture/audio/score/m63/right_to_refuse.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Tense orchestral network theme | | Nexus City | Modern cinematic action with urban rhythm | | Verdant Forest | Organic orchestral strings and woodwinds | | Thalassia | Deep atmospheric strings, choir and underwater ambience | | Ashen Crossing | Wastelands acoustic theme developing into orchestral action | | Return to chamber | Four regional motifs woven 
- **Prompt:** Driving hybrid orchestral combat music, nexus city: the right to refuse in Nexus City, Verdant Forest, Thalassia and Ashen Crossing, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### right_to_remember — Verdant Forest: The Right to Remember
- **File:** `godot-world-fracture/audio/score/m63/right_to_remember.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Tense orchestral network theme | | Nexus City | Modern cinematic action with urban rhythm | | Verdant Forest | Organic orchestral strings and woodwinds | | Thalassia | Deep atmospheric strings, choir and underwater ambience | | Ashen Crossing | Wastelands acoustic theme developing into orchestral action | | Return to chamber | Four regional motifs woven 
- **Prompt:** Mysterious cinematic exploration music, verdant forest: the right to remember in Nexus City, Verdant Forest, Thalassia and Ashen Crossing, glassy synth textures, low strings, slow, curious, loopable

### right_to_understand — Thalassia: The Right to Understand
- **File:** `godot-world-fracture/audio/score/m63/right_to_understand.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Tense orchestral network theme | | Nexus City | Modern cinematic action with urban rhythm | | Verdant Forest | Organic orchestral strings and woodwinds | | Thalassia | Deep atmospheric strings, choir and underwater ambience | | Ashen Crossing | Wastelands acoustic theme developing into orchestral action | | Return to chamber | Four regional motifs woven 
- **Prompt:** Mysterious cinematic exploration music, thalassia: the right to understand in Nexus City, Verdant Forest, Thalassia and Ashen Crossing, glassy synth textures, low strings, slow, curious, loopable

### right_to_choose_63 — Ashen Crossing: The Right to Choose
- **File:** `godot-world-fracture/audio/score/m63/right_to_choose_63.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Tense orchestral network theme | | Nexus City | Modern cinematic action with urban rhythm | | Verdant Forest | Organic orchestral strings and woodwinds | | Thalassia | Deep atmospheric strings, choir and underwater ambience | | Ashen Crossing | Wastelands acoustic theme developing into orchestral action | | Return to chamber | Four regional motifs woven 
- **Prompt:** Driving hybrid orchestral combat music, ashen crossing: the right to choose in Nexus City, Verdant Forest, Thalassia and Ashen Crossing, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### dominion_authority_engine — Dominion Authority Engine
- **File:** `godot-world-fracture/audio/score/m63/dominion_authority_engine.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Tense orchestral network theme | | Nexus City | Modern cinematic action with urban rhythm | | Verdant Forest | Organic orchestral strings and woodwinds | | Thalassia | Deep atmospheric strings, choir and underwater ambience | | Ashen Crossing | Wastelands acoustic theme developing into orchestral action | | Return to chamber | Four regional motifs woven 
- **Prompt:** Epic cinematic boss battle music, dominion authority engine in Nexus City, Verdant Forest, Thalassia and Ashen Crossing, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### five_channels — Five Channels, One Decision
- **File:** `godot-world-fracture/audio/score/m63/five_channels.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Tense orchestral network theme | | Nexus City | Modern cinematic action with urban rhythm | | Verdant Forest | Organic orchestral strings and woodwinds | | Thalassia | Deep atmospheric strings, choir and underwater ambience | | Ashen Crossing | Wastelands acoustic theme developing into orchestral action | | Return to chamber | Four regional motifs woven 
- **Prompt:** Mysterious cinematic exploration music, five channels, one decision in Nexus City, Verdant Forest, Thalassia and Ashen Crossing, glassy synth textures, low strings, slow, curious, loopable

## Mission 64 — The Five Must Answer

### five_must_answer — The Channels Are Failing
- **File:** `godot-world-fracture/audio/score/m64/five_must_answer.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Tense fivenote orchestral motif | | Preservation site | Monumental brass and low strings | | Observation site | Atmospheric strings, piano and distant choir | | Restraint site | Percussiondriven cinematic action | | Revision site | Deep underwater ambience and emotional orchestral textures | | First Keeper's archive | Intimate character theme, slowly dev
- **Prompt:** Mysterious cinematic exploration music, the channels are failing in The five authorization sites, glassy synth textures, low strings, slow, curious, loopable

### four_records — The Four Records
- **File:** `godot-world-fracture/audio/score/m64/four_records.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Tense fivenote orchestral motif | | Preservation site | Monumental brass and low strings | | Observation site | Atmospheric strings, piano and distant choir | | Restraint site | Percussiondriven cinematic action | | Revision site | Deep underwater ambience and emotional orchestral textures | | First Keeper's archive | Intimate character theme, slowly dev
- **Prompt:** Mysterious cinematic exploration music, the four records in The five authorization sites, glassy synth textures, low strings, slow, curious, loopable

### emergency_record — The Emergency Record
- **File:** `godot-world-fracture/audio/score/m64/emergency_record.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Tense fivenote orchestral motif | | Preservation site | Monumental brass and low strings | | Observation site | Atmospheric strings, piano and distant choir | | Restraint site | Percussiondriven cinematic action | | Revision site | Deep underwater ambience and emotional orchestral textures | | First Keeper's archive | Intimate character theme, slowly dev
- **Prompt:** Mysterious cinematic exploration music, the emergency record in The five authorization sites, glassy synth textures, low strings, slow, curious, loopable

### fivefold_judgment — The Fivefold Judgment
- **File:** `godot-world-fracture/audio/score/m64/fivefold_judgment.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Tense fivenote orchestral motif | | Preservation site | Monumental brass and low strings | | Observation site | Atmospheric strings, piano and distant choir | | Restraint site | Percussiondriven cinematic action | | Revision site | Deep underwater ambience and emotional orchestral textures | | First Keeper's archive | Intimate character theme, slowly dev
- **Prompt:** Epic cinematic boss battle music, the fivefold judgment in The five authorization sites, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### record_not_verdict — A Record Is Not a Verdict
- **File:** `godot-world-fracture/audio/score/m64/record_not_verdict.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening | Tense fivenote orchestral motif | | Preservation site | Monumental brass and low strings | | Observation site | Atmospheric strings, piano and distant choir | | Restraint site | Percussiondriven cinematic action | | Revision site | Deep underwater ambience and emotional orchestral textures | | First Keeper's archive | Intimate character theme, slowly dev
- **Prompt:** Mysterious cinematic exploration music, a record is not a verdict in The five authorization sites, glassy synth textures, low strings, slow, curious, loopable

## Mission 65 — The Question Beyond the Boundary

### the_unanswered_signal — The Unanswered Signal
- **File:** `godot-world-fracture/audio/score/m65/the_unanswered_signal.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Chamber opening | Restrained strings, low choir and the unresolved sixth note | | Crossing the boundary | Spacious orchestral ambience with distant vocal textures | | Listening Bridge traversal | Gradually building strings and measured percussion | | Anchor defense | Hybrid combat percussion, brass and urgent string ostinatos | | Warden introduction | Heavy brass 
- **Prompt:** Mysterious cinematic exploration music, the unanswered signal in Original Network — Outer Boundary — The Unanswered Expanse, glassy synth textures, low strings, slow, curious, loopable

### cross_the_outer_boundary — Cross the Outer Boundary
- **File:** `godot-world-fracture/audio/score/m65/cross_the_outer_boundary.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Chamber opening | Restrained strings, low choir and the unresolved sixth note | | Crossing the boundary | Spacious orchestral ambience with distant vocal textures | | Listening Bridge traversal | Gradually building strings and measured percussion | | Anchor defense | Hybrid combat percussion, brass and urgent string ostinatos | | Warden introduction | Heavy brass 
- **Prompt:** Cinematic tension, cross the outer boundary in Original Network — Outer Boundary — The Unanswered Expanse, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### restore_the_listening_bridge — Restore the Listening Bridge
- **File:** `godot-world-fracture/audio/score/m65/restore_the_listening_bridge.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Chamber opening | Restrained strings, low choir and the unresolved sixth note | | Crossing the boundary | Spacious orchestral ambience with distant vocal textures | | Listening Bridge traversal | Gradually building strings and measured percussion | | Anchor defense | Hybrid combat percussion, brass and urgent string ostinatos | | Warden introduction | Heavy brass 
- **Prompt:** Mysterious cinematic exploration music, restore the listening bridge in Original Network — Outer Boundary — The Unanswered Expanse, glassy synth textures, low strings, slow, curious, loopable

### defeat_the_boundary_wardens — Defeat the Boundary Wardens
- **File:** `godot-world-fracture/audio/score/m65/defeat_the_boundary_wardens.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Chamber opening | Restrained strings, low choir and the unresolved sixth note | | Crossing the boundary | Spacious orchestral ambience with distant vocal textures | | Listening Bridge traversal | Gradually building strings and measured percussion | | Anchor defense | Hybrid combat percussion, brass and urgent string ostinatos | | Warden introduction | Heavy brass 
- **Prompt:** Driving hybrid orchestral combat music, defeat the boundary wardens in Original Network — Outer Boundary — The Unanswered Expanse, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### enter_the_response_chamber — Enter the Response Chamber
- **File:** `godot-world-fracture/audio/score/m65/enter_the_response_chamber.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Chamber opening | Restrained strings, low choir and the unresolved sixth note | | Crossing the boundary | Spacious orchestral ambience with distant vocal textures | | Listening Bridge traversal | Gradually building strings and measured percussion | | Anchor defense | Hybrid combat percussion, brass and urgent string ostinatos | | Warden introduction | Heavy brass 
- **Prompt:** Cinematic tension, enter the response chamber in Original Network — Outer Boundary — The Unanswered Expanse, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### the_boundary_warden_prime — The Boundary Warden Prime
- **File:** `godot-world-fracture/audio/score/m65/the_boundary_warden_prime.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Chamber opening | Restrained strings, low choir and the unresolved sixth note | | Crossing the boundary | Spacious orchestral ambience with distant vocal textures | | Listening Bridge traversal | Gradually building strings and measured percussion | | Anchor defense | Hybrid combat percussion, brass and urgent string ostinatos | | Warden introduction | Heavy brass 
- **Prompt:** Epic cinematic boss battle music, the boundary warden prime in Original Network — Outer Boundary — The Unanswered Expanse, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_first_respondent — The First Respondent
- **File:** `godot-world-fracture/audio/score/m65/the_first_respondent.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Chamber opening | Restrained strings, low choir and the unresolved sixth note | | Crossing the boundary | Spacious orchestral ambience with distant vocal textures | | Listening Bridge traversal | Gradually building strings and measured percussion | | Anchor defense | Hybrid combat percussion, brass and urgent string ostinatos | | Warden introduction | Heavy brass 
- **Prompt:** Mysterious cinematic exploration music, the first respondent in Original Network — Outer Boundary — The Unanswered Expanse, glassy synth textures, low strings, slow, curious, loopable

### the_question_beyond_the_boun — The Question Beyond the Boundary
- **File:** `godot-world-fracture/audio/score/m65/the_question_beyond_the_boun.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Chamber opening | Restrained strings, low choir and the unresolved sixth note | | Crossing the boundary | Spacious orchestral ambience with distant vocal textures | | Listening Bridge traversal | Gradually building strings and measured percussion | | Anchor defense | Hybrid combat percussion, brass and urgent string ostinatos | | Warden introduction | Heavy brass 
- **Prompt:** Grand cinematic orchestral finale, the question beyond the boundary in Original Network — Outer Boundary — The Unanswered Expanse, swelling brass and choir, wide and vast, 70 bpm, loopable

## Mission 66 — The Voices We Silenced

### a_message_with_no_sender — A Message with No Sender
- **File:** `godot-world-fracture/audio/score/m66/a_message_with_no_sender.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening transmission | Low strings, distant voices and restrained piano | | Aetherion recovery | Warm regional orchestral motif, gradually disrupted by combat percussion | | Frostveil exploration | Sparse strings, icy atmospheric textures and distant choir | | Solara settlement assault | Driving desert percussion, brass and urgent strings | | Thalassia vault | Dee
- **Prompt:** Mysterious cinematic exploration music, a message with no sender in Original Network — Echo Archive — Five Regional Memory Sites, glassy synth textures, low strings, slow, curious, loopable

### recover_the_aetherion_transm — Recover the Aetherion Transmission
- **File:** `godot-world-fracture/audio/score/m66/recover_the_aetherion_transm.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening transmission | Low strings, distant voices and restrained piano | | Aetherion recovery | Warm regional orchestral motif, gradually disrupted by combat percussion | | Frostveil exploration | Sparse strings, icy atmospheric textures and distant choir | | Solara settlement assault | Driving desert percussion, brass and urgent strings | | Thalassia vault | Dee
- **Prompt:** Mysterious cinematic exploration music, recover the aetherion transmission in Original Network — Echo Archive — Five Regional Memory Sites, glassy synth textures, low strings, slow, curious, loopable

### recover_the_frostveil_transm — Recover the Frostveil Transmission
- **File:** `godot-world-fracture/audio/score/m66/recover_the_frostveil_transm.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening transmission | Low strings, distant voices and restrained piano | | Aetherion recovery | Warm regional orchestral motif, gradually disrupted by combat percussion | | Frostveil exploration | Sparse strings, icy atmospheric textures and distant choir | | Solara settlement assault | Driving desert percussion, brass and urgent strings | | Thalassia vault | Dee
- **Prompt:** Mysterious cinematic exploration music, recover the frostveil transmission in Original Network — Echo Archive — Five Regional Memory Sites, glassy synth textures, low strings, slow, curious, loopable

### recover_the_solara_transmiss — Recover the Solara Transmission
- **File:** `godot-world-fracture/audio/score/m66/recover_the_solara_transmiss.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening transmission | Low strings, distant voices and restrained piano | | Aetherion recovery | Warm regional orchestral motif, gradually disrupted by combat percussion | | Frostveil exploration | Sparse strings, icy atmospheric textures and distant choir | | Solara settlement assault | Driving desert percussion, brass and urgent strings | | Thalassia vault | Dee
- **Prompt:** Mysterious cinematic exploration music, recover the solara transmission in Original Network — Echo Archive — Five Regional Memory Sites, glassy synth textures, low strings, slow, curious, loopable

### recover_the_thalassia_transm — Recover the Thalassia Transmission
- **File:** `godot-world-fracture/audio/score/m66/recover_the_thalassia_transm.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening transmission | Low strings, distant voices and restrained piano | | Aetherion recovery | Warm regional orchestral motif, gradually disrupted by combat percussion | | Frostveil exploration | Sparse strings, icy atmospheric textures and distant choir | | Solara settlement assault | Driving desert percussion, brass and urgent strings | | Thalassia vault | Dee
- **Prompt:** Mysterious cinematic exploration music, recover the thalassia transmission in Original Network — Echo Archive — Five Regional Memory Sites, glassy synth textures, low strings, slow, curious, loopable

### find_the_rejected_chamber — Find the Rejected Chamber
- **File:** `godot-world-fracture/audio/score/m66/find_the_rejected_chamber.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening transmission | Low strings, distant voices and restrained piano | | Aetherion recovery | Warm regional orchestral motif, gradually disrupted by combat percussion | | Frostveil exploration | Sparse strings, icy atmospheric textures and distant choir | | Solara settlement assault | Driving desert percussion, brass and urgent strings | | Thalassia vault | Dee
- **Prompt:** Mysterious cinematic exploration music, find the rejected chamber in Original Network — Echo Archive — Five Regional Memory Sites, glassy synth textures, low strings, slow, curious, loopable

### the_ascendancy_archivist — The Ascendancy Archivist
- **File:** `godot-world-fracture/audio/score/m66/the_ascendancy_archivist.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening transmission | Low strings, distant voices and restrained piano | | Aetherion recovery | Warm regional orchestral motif, gradually disrupted by combat percussion | | Frostveil exploration | Sparse strings, icy atmospheric textures and distant choir | | Solara settlement assault | Driving desert percussion, brass and urgent strings | | Thalassia vault | Dee
- **Prompt:** Epic cinematic boss battle music, the ascendancy archivist in Original Network — Echo Archive — Five Regional Memory Sites, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_recovered_truth — The Recovered Truth
- **File:** `godot-world-fracture/audio/score/m66/the_recovered_truth.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening transmission | Low strings, distant voices and restrained piano | | Aetherion recovery | Warm regional orchestral motif, gradually disrupted by combat percussion | | Frostveil exploration | Sparse strings, icy atmospheric textures and distant choir | | Solara settlement assault | Driving desert percussion, brass and urgent strings | | Thalassia vault | Dee
- **Prompt:** Mysterious cinematic exploration music, the recovered truth in Original Network — Echo Archive — Five Regional Memory Sites, glassy synth textures, low strings, slow, curious, loopable

### the_record_opens — The Record Opens
- **File:** `godot-world-fracture/audio/score/m66/the_record_opens.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening transmission | Low strings, distant voices and restrained piano | | Aetherion recovery | Warm regional orchestral motif, gradually disrupted by combat percussion | | Frostveil exploration | Sparse strings, icy atmospheric textures and distant choir | | Solara settlement assault | Driving desert percussion, brass and urgent strings | | Thalassia vault | Dee
- **Prompt:** Mysterious cinematic exploration music, the record opens in Original Network — Echo Archive — Five Regional Memory Sites, glassy synth textures, low strings, slow, curious, loopable

## Mission 67 — The Right to Choose

### the_cost_of_a_choice — The Cost of a Choice
- **File:** `godot-world-fracture/audio/score/m67/the_cost_of_a_choice.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening chamber | Restrained orchestral tension with the sixthnote motif | | Nexus City defense | Largescale urban battle score with brass, strings and aggressive percussion | | Nexus rooftop encounter | Escalating cinematic rhythm with aerial movement accents | | Verdant Forest relay | Organic orchestral textures, woodwinds and powerful percussion | | Living Rela
- **Prompt:** Dark minimal cinematic cue, the cost of a choice in Nexus City — Verdant Forest — Thalassia — Original Network, low drone, distant brass, near silence, slow, ominous, loopable

### defend_the_nexus_civic_signa — Defend the Nexus Civic Signal Tower
- **File:** `godot-world-fracture/audio/score/m67/defend_the_nexus_civic_signa.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening chamber | Restrained orchestral tension with the sixthnote motif | | Nexus City defense | Largescale urban battle score with brass, strings and aggressive percussion | | Nexus rooftop encounter | Escalating cinematic rhythm with aerial movement accents | | Verdant Forest relay | Organic orchestral textures, woodwinds and powerful percussion | | Living Rela
- **Prompt:** Driving hybrid orchestral combat music, defend the nexus civic signal tower in Nexus City — Verdant Forest — Thalassia — Original Network, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### protect_the_living_relay — Protect the Living Relay
- **File:** `godot-world-fracture/audio/score/m67/protect_the_living_relay.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening chamber | Restrained orchestral tension with the sixthnote motif | | Nexus City defense | Largescale urban battle score with brass, strings and aggressive percussion | | Nexus rooftop encounter | Escalating cinematic rhythm with aerial movement accents | | Verdant Forest relay | Organic orchestral textures, woodwinds and powerful percussion | | Living Rela
- **Prompt:** Driving hybrid orchestral combat music, protect the living relay in Nexus City — Verdant Forest — Thalassia — Original Network, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### secure_the_deepwater_exchang — Secure the Deepwater Exchange
- **File:** `godot-world-fracture/audio/score/m67/secure_the_deepwater_exchang.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening chamber | Restrained orchestral tension with the sixthnote motif | | Nexus City defense | Largescale urban battle score with brass, strings and aggressive percussion | | Nexus rooftop encounter | Escalating cinematic rhythm with aerial movement accents | | Verdant Forest relay | Organic orchestral textures, woodwinds and powerful percussion | | Living Rela
- **Prompt:** Mysterious cinematic exploration music, secure the deepwater exchange in Nexus City — Verdant Forest — Thalassia — Original Network, glassy synth textures, low strings, slow, curious, loopable

### establish_independent_region — Establish Independent Regional Communication
- **File:** `godot-world-fracture/audio/score/m67/establish_independent_region.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening chamber | Restrained orchestral tension with the sixthnote motif | | Nexus City defense | Largescale urban battle score with brass, strings and aggressive percussion | | Nexus rooftop encounter | Escalating cinematic rhythm with aerial movement accents | | Verdant Forest relay | Organic orchestral textures, woodwinds and powerful percussion | | Living Rela
- **Prompt:** Mysterious cinematic exploration music, establish independent regional communication in Nexus City — Verdant Forest — Thalassia — Original Network, glassy synth textures, low strings, slow, curious, loopable

### the_dominion_of_certainty — The Dominion of Certainty
- **File:** `godot-world-fracture/audio/score/m67/the_dominion_of_certainty.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening chamber | Restrained orchestral tension with the sixthnote motif | | Nexus City defense | Largescale urban battle score with brass, strings and aggressive percussion | | Nexus rooftop encounter | Escalating cinematic rhythm with aerial movement accents | | Verdant Forest relay | Organic orchestral textures, woodwinds and powerful percussion | | Living Rela
- **Prompt:** Epic cinematic boss battle music, the dominion of certainty in Nexus City — Verdant Forest — Thalassia — Original Network, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_regional_response — The Regional Response
- **File:** `godot-world-fracture/audio/score/m67/the_regional_response.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening chamber | Restrained orchestral tension with the sixthnote motif | | Nexus City defense | Largescale urban battle score with brass, strings and aggressive percussion | | Nexus rooftop encounter | Escalating cinematic rhythm with aerial movement accents | | Verdant Forest relay | Organic orchestral textures, woodwinds and powerful percussion | | Living Rela
- **Prompt:** Mysterious cinematic exploration music, the regional response in Nexus City — Verdant Forest — Thalassia — Original Network, glassy synth textures, low strings, slow, curious, loopable

### the_agreement_opens — The Agreement Opens
- **File:** `godot-world-fracture/audio/score/m67/the_agreement_opens.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening chamber | Restrained orchestral tension with the sixthnote motif | | Nexus City defense | Largescale urban battle score with brass, strings and aggressive percussion | | Nexus rooftop encounter | Escalating cinematic rhythm with aerial movement accents | | Verdant Forest relay | Organic orchestral textures, woodwinds and powerful percussion | | Living Rela
- **Prompt:** Mysterious cinematic exploration music, the agreement opens in Nexus City — Verdant Forest — Thalassia — Original Network, glassy synth textures, low strings, slow, curious, loopable

## Mission 68 — Beneath the Original Agreement

### the_layer_below — The Layer Below
- **File:** `godot-world-fracture/audio/score/m68/the_layer_below.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening chamber | Quiet strings, restrained piano and a fractured NOVA motif | | Substructure descent | Vast orchestral ambience, low choir and slow percussion | | Traversal hazards | Rising strings and rhythmic pulses synchronized to environmental movement | | Access pylon defense | Hybrid combat score with heavy percussion and ancient brass | | Foundation Sentin
- **Prompt:** Mysterious cinematic exploration music, the layer below in Original Network — Independent Chamber — Substructure Descent — The Foundation Engine, glassy synth textures, low strings, slow, curious, loopable

### descend_through_the_substruc — Descend Through the Substructure
- **File:** `godot-world-fracture/audio/score/m68/descend_through_the_substruc.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening chamber | Quiet strings, restrained piano and a fractured NOVA motif | | Substructure descent | Vast orchestral ambience, low choir and slow percussion | | Traversal hazards | Rising strings and rhythmic pulses synchronized to environmental movement | | Access pylon defense | Hybrid combat score with heavy percussion and ancient brass | | Foundation Sentin
- **Prompt:** Cinematic tension, descend through the substructure in Original Network — Independent Chamber — Substructure Descent — The Foundation Engine, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### restore_the_foundation_s_acc — Restore the Foundation's Access System
- **File:** `godot-world-fracture/audio/score/m68/restore_the_foundation_s_acc.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening chamber | Quiet strings, restrained piano and a fractured NOVA motif | | Substructure descent | Vast orchestral ambience, low choir and slow percussion | | Traversal hazards | Rising strings and rhythmic pulses synchronized to environmental movement | | Access pylon defense | Hybrid combat score with heavy percussion and ancient brass | | Foundation Sentin
- **Prompt:** Mysterious cinematic exploration music, restore the foundation's access system in Original Network — Independent Chamber — Substructure Descent — The Foundation Engine, glassy synth textures, low strings, slow, curious, loopable

### investigate_the_construction — Investigate the Construction Records
- **File:** `godot-world-fracture/audio/score/m68/investigate_the_construction.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening chamber | Quiet strings, restrained piano and a fractured NOVA motif | | Substructure descent | Vast orchestral ambience, low choir and slow percussion | | Traversal hazards | Rising strings and rhythmic pulses synchronized to environmental movement | | Access pylon defense | Hybrid combat score with heavy percussion and ancient brass | | Foundation Sentin
- **Prompt:** Mysterious cinematic exploration music, investigate the construction records in Original Network — Independent Chamber — Substructure Descent — The Foundation Engine, glassy synth textures, low strings, slow, curious, loopable

### enter_the_foundation_engine — Enter the Foundation Engine
- **File:** `godot-world-fracture/audio/score/m68/enter_the_foundation_engine.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening chamber | Quiet strings, restrained piano and a fractured NOVA motif | | Substructure descent | Vast orchestral ambience, low choir and slow percussion | | Traversal hazards | Rising strings and rhythmic pulses synchronized to environmental movement | | Access pylon defense | Hybrid combat score with heavy percussion and ancient brass | | Foundation Sentin
- **Prompt:** Cinematic tension, enter the foundation engine in Original Network — Independent Chamber — Substructure Descent — The Foundation Engine, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### the_foundation_sentinel — The Foundation Sentinel
- **File:** `godot-world-fracture/audio/score/m68/the_foundation_sentinel.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening chamber | Quiet strings, restrained piano and a fractured NOVA motif | | Substructure descent | Vast orchestral ambience, low choir and slow percussion | | Traversal hazards | Rising strings and rhythmic pulses synchronized to environmental movement | | Access pylon defense | Hybrid combat score with heavy percussion and ancient brass | | Foundation Sentin
- **Prompt:** Epic cinematic boss battle music, the foundation sentinel in Original Network — Independent Chamber — Substructure Descent — The Foundation Engine, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_foundation_engine_activa — The Foundation Engine Activates
- **File:** `godot-world-fracture/audio/score/m68/the_foundation_engine_activa.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening chamber | Quiet strings, restrained piano and a fractured NOVA motif | | Substructure descent | Vast orchestral ambience, low choir and slow percussion | | Traversal hazards | Rising strings and rhythmic pulses synchronized to environmental movement | | Access pylon defense | Hybrid combat score with heavy percussion and ancient brass | | Foundation Sentin
- **Prompt:** Mysterious cinematic exploration music, the foundation engine activates in Original Network — Independent Chamber — Substructure Descent — The Foundation Engine, glassy synth textures, low strings, slow, curious, loopable

### the_older_signal — The Older Signal
- **File:** `godot-world-fracture/audio/score/m68/the_older_signal.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening chamber | Quiet strings, restrained piano and a fractured NOVA motif | | Substructure descent | Vast orchestral ambience, low choir and slow percussion | | Traversal hazards | Rising strings and rhythmic pulses synchronized to environmental movement | | Access pylon defense | Hybrid combat score with heavy percussion and ancient brass | | Foundation Sentin
- **Prompt:** Mysterious cinematic exploration music, the older signal in Original Network — Independent Chamber — Substructure Descent — The Foundation Engine, glassy synth textures, low strings, slow, curious, loopable

## Mission 69 — The Signal Before the Fracture

### before_the_first_fracture — Before the First Fracture
- **File:** `godot-world-fracture/audio/score/m69/before_the_first_fracture.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Archive entrance | Quiet piano, distant strings and a restrained ancient motif | | Stable Boundary corridor | Spacious orchestral ambience and soft choir | | Disturbance corridor | Slowbuilding strings, deep percussion and the older Fracture motif | | Six Channels corridor | Fivenote motif joined by an independent sixth voice | | First Signal Vault | Vast choir, r
- **Prompt:** Mysterious cinematic exploration music, before the first fracture in Foundation Engine — Precursor Archive — The First Signal Vault, glassy synth textures, low strings, slow, curious, loopable

### reconstruct_the_first_signal — Reconstruct the First Signal
- **File:** `godot-world-fracture/audio/score/m69/reconstruct_the_first_signal.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Archive entrance | Quiet piano, distant strings and a restrained ancient motif | | Stable Boundary corridor | Spacious orchestral ambience and soft choir | | Disturbance corridor | Slowbuilding strings, deep percussion and the older Fracture motif | | Six Channels corridor | Fivenote motif joined by an independent sixth voice | | First Signal Vault | Vast choir, r
- **Prompt:** Mysterious cinematic exploration music, reconstruct the first signal in Foundation Engine — Precursor Archive — The First Signal Vault, glassy synth textures, low strings, slow, curious, loopable

### the_six_channels — The Six Channels
- **File:** `godot-world-fracture/audio/score/m69/the_six_channels.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Archive entrance | Quiet piano, distant strings and a restrained ancient motif | | Stable Boundary corridor | Spacious orchestral ambience and soft choir | | Disturbance corridor | Slowbuilding strings, deep percussion and the older Fracture motif | | Six Channels corridor | Fivenote motif joined by an independent sixth voice | | First Signal Vault | Vast choir, r
- **Prompt:** Mysterious cinematic exploration music, the six channels in Foundation Engine — Precursor Archive — The First Signal Vault, glassy synth textures, low strings, slow, curious, loopable

### enter_the_first_signal_vault — Enter the First Signal Vault
- **File:** `godot-world-fracture/audio/score/m69/enter_the_first_signal_vault.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Archive entrance | Quiet piano, distant strings and a restrained ancient motif | | Stable Boundary corridor | Spacious orchestral ambience and soft choir | | Disturbance corridor | Slowbuilding strings, deep percussion and the older Fracture motif | | Six Channels corridor | Fivenote motif joined by an independent sixth voice | | First Signal Vault | Vast choir, r
- **Prompt:** Cinematic tension, enter the first signal vault in Foundation Engine — Precursor Archive — The First Signal Vault, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### the_echo_of_the_first_signal — The Echo of the First Signal
- **File:** `godot-world-fracture/audio/score/m69/the_echo_of_the_first_signal.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Archive entrance | Quiet piano, distant strings and a restrained ancient motif | | Stable Boundary corridor | Spacious orchestral ambience and soft choir | | Disturbance corridor | Slowbuilding strings, deep percussion and the older Fracture motif | | Six Channels corridor | Fivenote motif joined by an independent sixth voice | | First Signal Vault | Vast choir, r
- **Prompt:** Epic cinematic boss battle music, the echo of the first signal in Foundation Engine — Precursor Archive — The First Signal Vault, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_first_recorded_signal — The First Recorded Signal
- **File:** `godot-world-fracture/audio/score/m69/the_first_recorded_signal.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Archive entrance | Quiet piano, distant strings and a restrained ancient motif | | Stable Boundary corridor | Spacious orchestral ambience and soft choir | | Disturbance corridor | Slowbuilding strings, deep percussion and the older Fracture motif | | Six Channels corridor | Fivenote motif joined by an independent sixth voice | | First Signal Vault | Vast choir, r
- **Prompt:** Mysterious cinematic exploration music, the first recorded signal in Foundation Engine — Precursor Archive — The First Signal Vault, glassy synth textures, low strings, slow, curious, loopable

### the_missing_beginning — The Missing Beginning
- **File:** `godot-world-fracture/audio/score/m69/the_missing_beginning.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Archive entrance | Quiet piano, distant strings and a restrained ancient motif | | Stable Boundary corridor | Spacious orchestral ambience and soft choir | | Disturbance corridor | Slowbuilding strings, deep percussion and the older Fracture motif | | Six Channels corridor | Fivenote motif joined by an independent sixth voice | | First Signal Vault | Vast choir, r
- **Prompt:** Mysterious cinematic exploration music, the missing beginning in Foundation Engine — Precursor Archive — The First Signal Vault, glassy synth textures, low strings, slow, curious, loopable

## Mission 70 — The Truth That Cannot Be Recalled

### the_memory_that_isn_t_there — The Memory that Isn't There
- **File:** `godot-world-fracture/audio/score/m70/the_memory_that_isn_t_there.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening investigation | Intimate piano, restrained strings and a fractured NOVA theme | | Memory corridor traversal | Spacious orchestral ambience and delicate electronic pulses | | Recognition puzzle | Fivenote motif with a shifting sixth note | | Chamber opening | Low choir and slowbuilding orchestral tension | | Beacon defense | Hybrid combat percussion, tense 
- **Prompt:** Mysterious cinematic exploration music, the memory that isn't there in Original Network — Precursor Archive — Memory Isolation Chamber — The Unwritten Record, glassy synth textures, low strings, slow, curious, loopable

### follow_nova_s_internal_signa — Follow NOVA's Internal Signal
- **File:** `godot-world-fracture/audio/score/m70/follow_nova_s_internal_signa.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening investigation | Intimate piano, restrained strings and a fractured NOVA theme | | Memory corridor traversal | Spacious orchestral ambience and delicate electronic pulses | | Recognition puzzle | Fivenote motif with a shifting sixth note | | Chamber opening | Low choir and slowbuilding orchestral tension | | Beacon defense | Hybrid combat percussion, tense 
- **Prompt:** Cinematic tension, follow nova's internal signal in Original Network — Precursor Archive — Memory Isolation Chamber — The Unwritten Record, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### open_the_memory_isolation_ch — Open the Memory Isolation Chamber
- **File:** `godot-world-fracture/audio/score/m70/open_the_memory_isolation_ch.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening investigation | Intimate piano, restrained strings and a fractured NOVA theme | | Memory corridor traversal | Spacious orchestral ambience and delicate electronic pulses | | Recognition puzzle | Fivenote motif with a shifting sixth note | | Chamber opening | Low choir and slowbuilding orchestral tension | | Beacon defense | Hybrid combat percussion, tense 
- **Prompt:** Mysterious cinematic exploration music, open the memory isolation chamber in Original Network — Precursor Archive — Memory Isolation Chamber — The Unwritten Record, glassy synth textures, low strings, slow, curious, loopable

### defend_the_isolated_memory — Defend the Isolated Memory
- **File:** `godot-world-fracture/audio/score/m70/defend_the_isolated_memory.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening investigation | Intimate piano, restrained strings and a fractured NOVA theme | | Memory corridor traversal | Spacious orchestral ambience and delicate electronic pulses | | Recognition puzzle | Fivenote motif with a shifting sixth note | | Chamber opening | Low choir and slowbuilding orchestral tension | | Beacon defense | Hybrid combat percussion, tense 
- **Prompt:** Driving hybrid orchestral combat music, defend the isolated memory in Original Network — Precursor Archive — Memory Isolation Chamber — The Unwritten Record, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### recover_the_unwritten_record — Recover the Unwritten Record
- **File:** `godot-world-fracture/audio/score/m70/recover_the_unwritten_record.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening investigation | Intimate piano, restrained strings and a fractured NOVA theme | | Memory corridor traversal | Spacious orchestral ambience and delicate electronic pulses | | Recognition puzzle | Fivenote motif with a shifting sixth note | | Chamber opening | Low choir and slowbuilding orchestral tension | | Beacon defense | Hybrid combat percussion, tense 
- **Prompt:** Mysterious cinematic exploration music, recover the unwritten record in Original Network — Precursor Archive — Memory Isolation Chamber — The Unwritten Record, glassy synth textures, low strings, slow, curious, loopable

### the_memory_custodian — The Memory Custodian
- **File:** `godot-world-fracture/audio/score/m70/the_memory_custodian.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening investigation | Intimate piano, restrained strings and a fractured NOVA theme | | Memory corridor traversal | Spacious orchestral ambience and delicate electronic pulses | | Recognition puzzle | Fivenote motif with a shifting sixth note | | Chamber opening | Low choir and slowbuilding orchestral tension | | Beacon defense | Hybrid combat percussion, tense 
- **Prompt:** Epic cinematic boss battle music, the memory custodian in Original Network — Precursor Archive — Memory Isolation Chamber — The Unwritten Record, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_record_that_cannot_be_re — The Record that Cannot Be Recalled
- **File:** `godot-world-fracture/audio/score/m70/the_record_that_cannot_be_re.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening investigation | Intimate piano, restrained strings and a fractured NOVA theme | | Memory corridor traversal | Spacious orchestral ambience and delicate electronic pulses | | Recognition puzzle | Fivenote motif with a shifting sixth note | | Chamber opening | Low choir and slowbuilding orchestral tension | | Beacon defense | Hybrid combat percussion, tense 
- **Prompt:** Mysterious cinematic exploration music, the record that cannot be recalled in Original Network — Precursor Archive — Memory Isolation Chamber — The Unwritten Record, glassy synth textures, low strings, slow, curious, loopable

### the_next_question — The Next Question
- **File:** `godot-world-fracture/audio/score/m70/the_next_question.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening investigation | Intimate piano, restrained strings and a fractured NOVA theme | | Memory corridor traversal | Spacious orchestral ambience and delicate electronic pulses | | Recognition puzzle | Fivenote motif with a shifting sixth note | | Chamber opening | Low choir and slowbuilding orchestral tension | | Beacon defense | Hybrid combat percussion, tense 
- **Prompt:** Mysterious cinematic exploration music, the next question in Original Network — Precursor Archive — Memory Isolation Chamber — The Unwritten Record, glassy synth textures, low strings, slow, curious, loopable

## Mission 71 — The Question That Was Never Asked

### an_incomplete_sentence — An Incomplete Sentence
- **File:** `godot-world-fracture/audio/score/m71/an_incomplete_sentence.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening record | Restrained piano and fractured NOVA theme | | Interrupted Passage | Spacious strings, distant choir and reversed atmospheric textures | | Fragment recovery | Gradually building orchestral pulses with distinct motifs for each fragment | | Question Chamber opening | Ancient fivenote motif with the sixth note withheld | | Recording defense | Hybrid c
- **Prompt:** Grand cinematic orchestral finale, an incomplete sentence in Original Network — Precursor Archive — Interrupted Passage — The Question Chamber, swelling brass and choir, wide and vast, 70 bpm, loopable

### reconstruct_the_interrupted — Reconstruct the Interrupted Passage
- **File:** `godot-world-fracture/audio/score/m71/reconstruct_the_interrupted.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening record | Restrained piano and fractured NOVA theme | | Interrupted Passage | Spacious strings, distant choir and reversed atmospheric textures | | Fragment recovery | Gradually building orchestral pulses with distinct motifs for each fragment | | Question Chamber opening | Ancient fivenote motif with the sixth note withheld | | Recording defense | Hybrid c
- **Prompt:** Mysterious cinematic exploration music, reconstruct the interrupted passage in Original Network — Precursor Archive — Interrupted Passage — The Question Chamber, glassy synth textures, low strings, slow, curious, loopable

### open_the_question_chamber — Open the Question Chamber
- **File:** `godot-world-fracture/audio/score/m71/open_the_question_chamber.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening record | Restrained piano and fractured NOVA theme | | Interrupted Passage | Spacious strings, distant choir and reversed atmospheric textures | | Fragment recovery | Gradually building orchestral pulses with distinct motifs for each fragment | | Question Chamber opening | Ancient fivenote motif with the sixth note withheld | | Recording defense | Hybrid c
- **Prompt:** Mysterious cinematic exploration music, open the question chamber in Original Network — Precursor Archive — Interrupted Passage — The Question Chamber, glassy synth textures, low strings, slow, curious, loopable

### defend_the_recovered_recordi — Defend the Recovered Recordings
- **File:** `godot-world-fracture/audio/score/m71/defend_the_recovered_recordi.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening record | Restrained piano and fractured NOVA theme | | Interrupted Passage | Spacious strings, distant choir and reversed atmospheric textures | | Fragment recovery | Gradually building orchestral pulses with distinct motifs for each fragment | | Question Chamber opening | Ancient fivenote motif with the sixth note withheld | | Recording defense | Hybrid c
- **Prompt:** Driving hybrid orchestral combat music, defend the recovered recordings in Original Network — Precursor Archive — Interrupted Passage — The Question Chamber, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_question_keeper — The Question Keeper
- **File:** `godot-world-fracture/audio/score/m71/the_question_keeper.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening record | Restrained piano and fractured NOVA theme | | Interrupted Passage | Spacious strings, distant choir and reversed atmospheric textures | | Fragment recovery | Gradually building orchestral pulses with distinct motifs for each fragment | | Question Chamber opening | Ancient fivenote motif with the sixth note withheld | | Recording defense | Hybrid c
- **Prompt:** Epic cinematic boss battle music, the question keeper in Original Network — Precursor Archive — Interrupted Passage — The Question Chamber, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_recovered_question — The Recovered Question
- **File:** `godot-world-fracture/audio/score/m71/the_recovered_question.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening record | Restrained piano and fractured NOVA theme | | Interrupted Passage | Spacious strings, distant choir and reversed atmospheric textures | | Fragment recovery | Gradually building orchestral pulses with distinct motifs for each fragment | | Question Chamber opening | Ancient fivenote motif with the sixth note withheld | | Recording defense | Hybrid c
- **Prompt:** Mysterious cinematic exploration music, the recovered question in Original Network — Precursor Archive — Interrupted Passage — The Question Chamber, glassy synth textures, low strings, slow, curious, loopable

### a_question_for_the_living — A Question for the Living
- **File:** `godot-world-fracture/audio/score/m71/a_question_for_the_living.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening record | Restrained piano and fractured NOVA theme | | Interrupted Passage | Spacious strings, distant choir and reversed atmospheric textures | | Fragment recovery | Gradually building orchestral pulses with distinct motifs for each fragment | | Question Chamber opening | Ancient fivenote motif with the sixth note withheld | | Recording defense | Hybrid c
- **Prompt:** Mysterious cinematic exploration music, a question for the living in Original Network — Precursor Archive — Interrupted Passage — The Question Chamber, glassy synth textures, low strings, slow, curious, loopable

## Mission 72 — The First Answer

### more_than_one_voice — More Than One Voice
- **File:** `godot-world-fracture/audio/score/m72/more_than_one_voice.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening transmission | Gentle strings, piano and the First Respondent theme | | Response Corridor | Spacious orchestral ambience with layered distant voices | | Recognition chamber | Restrained brass and steady strings | | Participation chamber | Warm orchestral melody and measured percussion | | Unresolved chamber | Independent melodic lines that resist synchroni
- **Prompt:** Mysterious cinematic exploration music, more than one voice in Precursor Archive — First Response Corridor — The Resonance Observatory, glassy synth textures, low strings, slow, curious, loopable

### recover_the_first_response_f — Recover the First Response Fragments
- **File:** `godot-world-fracture/audio/score/m72/recover_the_first_response_f.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening transmission | Gentle strings, piano and the First Respondent theme | | Response Corridor | Spacious orchestral ambience with layered distant voices | | Recognition chamber | Restrained brass and steady strings | | Participation chamber | Warm orchestral melody and measured percussion | | Unresolved chamber | Independent melodic lines that resist synchroni
- **Prompt:** Mysterious cinematic exploration music, recover the first response fragments in Precursor Archive — First Response Corridor — The Resonance Observatory, glassy synth textures, low strings, slow, curious, loopable

### restore_the_resonance_observ — Restore the Resonance Observatory
- **File:** `godot-world-fracture/audio/score/m72/restore_the_resonance_observ.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening transmission | Gentle strings, piano and the First Respondent theme | | Response Corridor | Spacious orchestral ambience with layered distant voices | | Recognition chamber | Restrained brass and steady strings | | Participation chamber | Warm orchestral melody and measured percussion | | Unresolved chamber | Independent melodic lines that resist synchroni
- **Prompt:** Mysterious cinematic exploration music, restore the resonance observatory in Precursor Archive — First Response Corridor — The Resonance Observatory, glassy synth textures, low strings, slow, curious, loopable

### survive_the_resonance_collap — Survive the Resonance Collapse
- **File:** `godot-world-fracture/audio/score/m72/survive_the_resonance_collap.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening transmission | Gentle strings, piano and the First Respondent theme | | Response Corridor | Spacious orchestral ambience with layered distant voices | | Recognition chamber | Restrained brass and steady strings | | Participation chamber | Warm orchestral melody and measured percussion | | Unresolved chamber | Independent melodic lines that resist synchroni
- **Prompt:** Driving hybrid orchestral combat music, survive the resonance collapse in Precursor Archive — First Response Corridor — The Resonance Observatory, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_resonance_arbiter — The Resonance Arbiter
- **File:** `godot-world-fracture/audio/score/m72/the_resonance_arbiter.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening transmission | Gentle strings, piano and the First Respondent theme | | Response Corridor | Spacious orchestral ambience with layered distant voices | | Recognition chamber | Restrained brass and steady strings | | Participation chamber | Warm orchestral melody and measured percussion | | Unresolved chamber | Independent melodic lines that resist synchroni
- **Prompt:** Epic cinematic boss battle music, the resonance arbiter in Precursor Archive — First Response Corridor — The Resonance Observatory, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_first_answer — The First Answer
- **File:** `godot-world-fracture/audio/score/m72/the_first_answer.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening transmission | Gentle strings, piano and the First Respondent theme | | Response Corridor | Spacious orchestral ambience with layered distant voices | | Recognition chamber | Restrained brass and steady strings | | Participation chamber | Warm orchestral melody and measured percussion | | Unresolved chamber | Independent melodic lines that resist synchroni
- **Prompt:** Mysterious cinematic exploration music, the first answer in Precursor Archive — First Response Corridor — The Resonance Observatory, glassy synth textures, low strings, slow, curious, loopable

### the_answer_was_changed — The Answer Was Changed
- **File:** `godot-world-fracture/audio/score/m72/the_answer_was_changed.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening transmission | Gentle strings, piano and the First Respondent theme | | Response Corridor | Spacious orchestral ambience with layered distant voices | | Recognition chamber | Restrained brass and steady strings | | Participation chamber | Warm orchestral melody and measured percussion | | Unresolved chamber | Independent melodic lines that resist synchroni
- **Prompt:** Mysterious cinematic exploration music, the answer was changed in Precursor Archive — First Response Corridor — The Resonance Observatory, glassy synth textures, low strings, slow, curious, loopable

## Mission 73 — The First Betrayal

### the_first_change — The First Change
- **File:** `godot-world-fracture/audio/score/m73/the_first_change.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening investigation | Restrained strings and a tense First Keeper motif | | Foundry exterior | Industrial orchestral ambience with low brass and rhythmic machinery | | Machinery traversal | Driving percussion synchronized to rotating structures | | Design record recovery | Ancient strings and layered signal motifs | | Foundry defense | Hybrid combat music with a
- **Prompt:** Mysterious cinematic exploration music, the first change in Precursor Archive — First Modification Record — The Severance Foundry, glassy synth textures, low strings, slow, curious, loopable

### enter_the_severance_foundry — Enter the Severance Foundry
- **File:** `godot-world-fracture/audio/score/m73/enter_the_severance_foundry.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening investigation | Restrained strings and a tense First Keeper motif | | Foundry exterior | Industrial orchestral ambience with low brass and rhythmic machinery | | Machinery traversal | Driving percussion synchronized to rotating structures | | Design record recovery | Ancient strings and layered signal motifs | | Foundry defense | Hybrid combat music with a
- **Prompt:** Cinematic tension, enter the severance foundry in Precursor Archive — First Modification Record — The Severance Foundry, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### recover_the_original_design — Recover the Original Design
- **File:** `godot-world-fracture/audio/score/m73/recover_the_original_design.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening investigation | Restrained strings and a tense First Keeper motif | | Foundry exterior | Industrial orchestral ambience with low brass and rhythmic machinery | | Machinery traversal | Driving percussion synchronized to rotating structures | | Design record recovery | Ancient strings and layered signal motifs | | Foundry defense | Hybrid combat music with a
- **Prompt:** Mysterious cinematic exploration music, recover the original design in Precursor Archive — First Modification Record — The Severance Foundry, glassy synth textures, low strings, slow, curious, loopable

### disable_the_severance_machin — Disable the Severance Machinery
- **File:** `godot-world-fracture/audio/score/m73/disable_the_severance_machin.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening investigation | Restrained strings and a tense First Keeper motif | | Foundry exterior | Industrial orchestral ambience with low brass and rhythmic machinery | | Machinery traversal | Driving percussion synchronized to rotating structures | | Design record recovery | Ancient strings and layered signal motifs | | Foundry defense | Hybrid combat music with a
- **Prompt:** Mysterious cinematic exploration music, disable the severance machinery in Precursor Archive — First Modification Record — The Severance Foundry, glassy synth textures, low strings, slow, curious, loopable

### open_the_authorization_recor — Open the Authorization Record
- **File:** `godot-world-fracture/audio/score/m73/open_the_authorization_recor.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening investigation | Restrained strings and a tense First Keeper motif | | Foundry exterior | Industrial orchestral ambience with low brass and rhythmic machinery | | Machinery traversal | Driving percussion synchronized to rotating structures | | Design record recovery | Ancient strings and layered signal motifs | | Foundry defense | Hybrid combat music with a
- **Prompt:** Mysterious cinematic exploration music, open the authorization record in Precursor Archive — First Modification Record — The Severance Foundry, glassy synth textures, low strings, slow, curious, loopable

### the_severance_executor — The Severance Executor
- **File:** `godot-world-fracture/audio/score/m73/the_severance_executor.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening investigation | Restrained strings and a tense First Keeper motif | | Foundry exterior | Industrial orchestral ambience with low brass and rhythmic machinery | | Machinery traversal | Driving percussion synchronized to rotating structures | | Design record recovery | Ancient strings and layered signal motifs | | Foundry defense | Hybrid combat music with a
- **Prompt:** Epic cinematic boss battle music, the severance executor in Precursor Archive — First Modification Record — The Severance Foundry, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_first_betrayal_revealed — The First Betrayal Revealed
- **File:** `godot-world-fracture/audio/score/m73/the_first_betrayal_revealed.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening investigation | Restrained strings and a tense First Keeper motif | | Foundry exterior | Industrial orchestral ambience with low brass and rhythmic machinery | | Machinery traversal | Driving percussion synchronized to rotating structures | | Design record recovery | Ancient strings and layered signal motifs | | Foundry defense | Hybrid combat music with a
- **Prompt:** Mysterious cinematic exploration music, the first betrayal revealed in Precursor Archive — First Modification Record — The Severance Foundry, glassy synth textures, low strings, slow, curious, loopable

### the_cost_of_certainty — The Cost of Certainty
- **File:** `godot-world-fracture/audio/score/m73/the_cost_of_certainty.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening investigation | Restrained strings and a tense First Keeper motif | | Foundry exterior | Industrial orchestral ambience with low brass and rhythmic machinery | | Machinery traversal | Driving percussion synchronized to rotating structures | | Design record recovery | Ancient strings and layered signal motifs | | Foundry defense | Hybrid combat music with a
- **Prompt:** Dark minimal cinematic cue, the cost of certainty in Precursor Archive — First Modification Record — The Severance Foundry, low drone, distant brass, near silence, slow, ominous, loopable

## Mission 74 — The Five Who Disagreed

### the_assembly_beneath_the_arc — The Assembly Beneath the Archive
- **File:** `godot-world-fracture/audio/score/m74/the_assembly_beneath_the_arc.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening chamber reveal | Ancient orchestral strings, deep choir and fivenote motif | | Platform traversal | Suspended percussion, low strings and restrained electronic pulses | | First four statements | Individual instrumental variations representing each representative | | Fifth statement | Emotional cello layered with the unresolved sixth note | | Assembly Enfor
- **Prompt:** Mysterious cinematic exploration music, the assembly beneath the archive in Precursor Archive — The Fivefold Assembly, glassy synth textures, low strings, slow, curious, loopable

### restore_the_assembly — Restore the Assembly
- **File:** `godot-world-fracture/audio/score/m74/restore_the_assembly.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening chamber reveal | Ancient orchestral strings, deep choir and fivenote motif | | Platform traversal | Suspended percussion, low strings and restrained electronic pulses | | First four statements | Individual instrumental variations representing each representative | | Fifth statement | Emotional cello layered with the unresolved sixth note | | Assembly Enfor
- **Prompt:** Mysterious cinematic exploration music, restore the assembly in Precursor Archive — The Fivefold Assembly, glassy synth textures, low strings, slow, curious, loopable

### hear_the_five — Hear the Five
- **File:** `godot-world-fracture/audio/score/m74/hear_the_five.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening chamber reveal | Ancient orchestral strings, deep choir and fivenote motif | | Platform traversal | Suspended percussion, low strings and restrained electronic pulses | | First four statements | Individual instrumental variations representing each representative | | Fifth statement | Emotional cello layered with the unresolved sixth note | | Assembly Enfor
- **Prompt:** Mysterious cinematic exploration music, hear the five in Precursor Archive — The Fivefold Assembly, glassy synth textures, low strings, slow, curious, loopable

### reconstruct_the_missing_deba — Reconstruct the Missing Debate
- **File:** `godot-world-fracture/audio/score/m74/reconstruct_the_missing_deba.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening chamber reveal | Ancient orchestral strings, deep choir and fivenote motif | | Platform traversal | Suspended percussion, low strings and restrained electronic pulses | | First four statements | Individual instrumental variations representing each representative | | Fifth statement | Emotional cello layered with the unresolved sixth note | | Assembly Enfor
- **Prompt:** Mysterious cinematic exploration music, reconstruct the missing debate in Precursor Archive — The Fivefold Assembly, glassy synth textures, low strings, slow, curious, loopable

### the_assembly_enforcer — The Assembly Enforcer
- **File:** `godot-world-fracture/audio/score/m74/the_assembly_enforcer.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening chamber reveal | Ancient orchestral strings, deep choir and fivenote motif | | Platform traversal | Suspended percussion, low strings and restrained electronic pulses | | First four statements | Individual instrumental variations representing each representative | | Fifth statement | Emotional cello layered with the unresolved sixth note | | Assembly Enfor
- **Prompt:** Epic cinematic boss battle music, the assembly enforcer in Precursor Archive — The Fivefold Assembly, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_objection — The Objection
- **File:** `godot-world-fracture/audio/score/m74/the_objection.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening chamber reveal | Ancient orchestral strings, deep choir and fivenote motif | | Platform traversal | Suspended percussion, low strings and restrained electronic pulses | | First four statements | Individual instrumental variations representing each representative | | Fifth statement | Emotional cello layered with the unresolved sixth note | | Assembly Enfor
- **Prompt:** Mysterious cinematic exploration music, the objection in Precursor Archive — The Fivefold Assembly, glassy synth textures, low strings, slow, curious, loopable

## Mission 75 — The Emergency That Changed Everything

### the_emergency_signal — The Emergency Signal
- **File:** `godot-world-fracture/audio/score/m75/the_emergency_signal.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Observatory exterior | Expansive orchestral atmosphere, distant choir and deep subbass | | Initial emergency recordings | Sparse strings with an irregular heartbeatlike percussion pattern | | Boundary surge | Full hybrid action score, urgent brass and heavy cinematic percussion | | Console defense | Escalating rhythmic strings and layered electronic pulses | | Ext
- **Prompt:** Mysterious cinematic exploration music, the emergency signal in Precursor Archive — The Collapse Observatory, glassy synth textures, low strings, slow, curious, loopable

### enter_the_observatory — Enter the Observatory
- **File:** `godot-world-fracture/audio/score/m75/enter_the_observatory.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Observatory exterior | Expansive orchestral atmosphere, distant choir and deep subbass | | Initial emergency recordings | Sparse strings with an irregular heartbeatlike percussion pattern | | Boundary surge | Full hybrid action score, urgent brass and heavy cinematic percussion | | Console defense | Escalating rhythmic strings and layered electronic pulses | | Ext
- **Prompt:** Cinematic tension, enter the observatory in Precursor Archive — The Collapse Observatory, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### reconstruct_the_emergency — Reconstruct the Emergency
- **File:** `godot-world-fracture/audio/score/m75/reconstruct_the_emergency.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Observatory exterior | Expansive orchestral atmosphere, distant choir and deep subbass | | Initial emergency recordings | Sparse strings with an irregular heartbeatlike percussion pattern | | Boundary surge | Full hybrid action score, urgent brass and heavy cinematic percussion | | Console defense | Escalating rhythmic strings and layered electronic pulses | | Ext
- **Prompt:** Mysterious cinematic exploration music, reconstruct the emergency in Precursor Archive — The Collapse Observatory, glassy synth textures, low strings, slow, curious, loopable

### survive_the_boundary_surge — Survive the Boundary Surge
- **File:** `godot-world-fracture/audio/score/m75/survive_the_boundary_surge.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Observatory exterior | Expansive orchestral atmosphere, distant choir and deep subbass | | Initial emergency recordings | Sparse strings with an irregular heartbeatlike percussion pattern | | Boundary surge | Full hybrid action score, urgent brass and heavy cinematic percussion | | Console defense | Escalating rhythmic strings and layered electronic pulses | | Ext
- **Prompt:** Driving hybrid orchestral combat music, survive the boundary surge in Precursor Archive — The Collapse Observatory, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### follow_the_signal — Follow the Signal
- **File:** `godot-world-fracture/audio/score/m75/follow_the_signal.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Observatory exterior | Expansive orchestral atmosphere, distant choir and deep subbass | | Initial emergency recordings | Sparse strings with an irregular heartbeatlike percussion pattern | | Boundary surge | Full hybrid action score, urgent brass and heavy cinematic percussion | | Console defense | Escalating rhythmic strings and layered electronic pulses | | Ext
- **Prompt:** Cinematic tension, follow the signal in Precursor Archive — The Collapse Observatory, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### the_collapse_warden — The Collapse Warden
- **File:** `godot-world-fracture/audio/score/m75/the_collapse_warden.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Observatory exterior | Expansive orchestral atmosphere, distant choir and deep subbass | | Initial emergency recordings | Sparse strings with an irregular heartbeatlike percussion pattern | | Boundary surge | Full hybrid action score, urgent brass and heavy cinematic percussion | | Console defense | Escalating rhythmic strings and layered electronic pulses | | Ext
- **Prompt:** Epic cinematic boss battle music, the collapse warden in Precursor Archive — The Collapse Observatory, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### temporary — Temporary
- **File:** `godot-world-fracture/audio/score/m75/temporary.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Observatory exterior | Expansive orchestral atmosphere, distant choir and deep subbass | | Initial emergency recordings | Sparse strings with an irregular heartbeatlike percussion pattern | | Boundary surge | Full hybrid action score, urgent brass and heavy cinematic percussion | | Console defense | Escalating rhythmic strings and layered electronic pulses | | Ext
- **Prompt:** Mysterious cinematic exploration music, temporary in Precursor Archive — The Collapse Observatory, glassy synth textures, low strings, slow, curious, loopable

## Mission 76 — The Keeper of the Sixth Channel

### the_unregistered_route — The Unregistered Route
- **File:** `godot-world-fracture/audio/score/m76/the_unregistered_route.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Unregistered bridge reveal | Ethereal choir, distant strings and a single unresolved sixth note | | Sanctuary exploration | Intimate ambient orchestration, subtle piano and ancient textures | | Keeper statements | Distinct character motifs woven into a restrained shared melody | | Preservation oath | Slow orchestral rise, low choir and warm strings | | Last Keeper
- **Prompt:** Mysterious cinematic exploration music, the unregistered route in Precursor Archive — The Unregistered Sanctuary, glassy synth textures, low strings, slow, curious, loopable

### enter_the_sanctuary — Enter the Sanctuary
- **File:** `godot-world-fracture/audio/score/m76/enter_the_sanctuary.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Unregistered bridge reveal | Ethereal choir, distant strings and a single unresolved sixth note | | Sanctuary exploration | Intimate ambient orchestration, subtle piano and ancient textures | | Keeper statements | Distinct character motifs woven into a restrained shared melody | | Preservation oath | Slow orchestral rise, low choir and warm strings | | Last Keeper
- **Prompt:** Cinematic tension, enter the sanctuary in Precursor Archive — The Unregistered Sanctuary, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### discover_the_keepers — Discover the Keepers
- **File:** `godot-world-fracture/audio/score/m76/discover_the_keepers.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Unregistered bridge reveal | Ethereal choir, distant strings and a single unresolved sixth note | | Sanctuary exploration | Intimate ambient orchestration, subtle piano and ancient textures | | Keeper statements | Distinct character motifs woven into a restrained shared melody | | Preservation oath | Slow orchestral rise, low choir and warm strings | | Last Keeper
- **Prompt:** Mysterious cinematic exploration music, discover the keepers in Precursor Archive — The Unregistered Sanctuary, glassy synth textures, low strings, slow, curious, loopable

### rebuild_the_preservation_rou — Rebuild the Preservation Route
- **File:** `godot-world-fracture/audio/score/m76/rebuild_the_preservation_rou.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Unregistered bridge reveal | Ethereal choir, distant strings and a single unresolved sixth note | | Sanctuary exploration | Intimate ambient orchestration, subtle piano and ancient textures | | Keeper statements | Distinct character motifs woven into a restrained shared melody | | Preservation oath | Slow orchestral rise, low choir and warm strings | | Last Keeper
- **Prompt:** Mysterious cinematic exploration music, rebuild the preservation route in Precursor Archive — The Unregistered Sanctuary, glassy synth textures, low strings, slow, curious, loopable

### meet_the_last_keeper — Meet the Last Keeper
- **File:** `godot-world-fracture/audio/score/m76/meet_the_last_keeper.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Unregistered bridge reveal | Ethereal choir, distant strings and a single unresolved sixth note | | Sanctuary exploration | Intimate ambient orchestration, subtle piano and ancient textures | | Keeper statements | Distinct character motifs woven into a restrained shared melody | | Preservation oath | Slow orchestral rise, low choir and warm strings | | Last Keeper
- **Prompt:** Mysterious cinematic exploration music, meet the last keeper in Precursor Archive — The Unregistered Sanctuary, glassy synth textures, low strings, slow, curious, loopable

### the_keeper_s_trial — The Keeper's Trial
- **File:** `godot-world-fracture/audio/score/m76/the_keeper_s_trial.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Unregistered bridge reveal | Ethereal choir, distant strings and a single unresolved sixth note | | Sanctuary exploration | Intimate ambient orchestration, subtle piano and ancient textures | | Keeper statements | Distinct character motifs woven into a restrained shared melody | | Preservation oath | Slow orchestral rise, low choir and warm strings | | Last Keeper
- **Prompt:** Epic cinematic boss battle music, the keeper's trial in Precursor Archive — The Unregistered Sanctuary, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_door_that_remained_open — The Door That Remained Open
- **File:** `godot-world-fracture/audio/score/m76/the_door_that_remained_open.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Unregistered bridge reveal | Ethereal choir, distant strings and a single unresolved sixth note | | Sanctuary exploration | Intimate ambient orchestration, subtle piano and ancient textures | | Keeper statements | Distinct character motifs woven into a restrained shared melody | | Preservation oath | Slow orchestral rise, low choir and warm strings | | Last Keeper
- **Prompt:** Mysterious cinematic exploration music, the door that remained open in Precursor Archive — The Unregistered Sanctuary, glassy synth textures, low strings, slow, curious, loopable

## Mission 77 — The Signal Beneath the Signal

### beneath_the_open_door — Beneath the Open Door
- **File:** `godot-world-fracture/audio/score/m77/beneath_the_open_door.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Sixthchannel opening | Restrained choir and a sustained unresolved sixth note | | Descent reveal | Deep orchestral drones, low strings and distant metallic resonance | | Foundation marker puzzles | Sparse piano, delicate strings and rhythmic electronic pulses | | Ancient recording | Wordless choir with the fivenote motif played in an unfamiliar arrangement | | Fou
- **Prompt:** Mysterious cinematic exploration music, beneath the open door in Unregistered Sanctuary — The Substrate Descent, glassy synth textures, low strings, slow, curious, loopable

### descend_through_the_substrat — Descend Through the Substrate
- **File:** `godot-world-fracture/audio/score/m77/descend_through_the_substrat.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Sixthchannel opening | Restrained choir and a sustained unresolved sixth note | | Descent reveal | Deep orchestral drones, low strings and distant metallic resonance | | Foundation marker puzzles | Sparse piano, delicate strings and rhythmic electronic pulses | | Ancient recording | Wordless choir with the fivenote motif played in an unfamiliar arrangement | | Fou
- **Prompt:** Cinematic tension, descend through the substrate in Unregistered Sanctuary — The Substrate Descent, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### activate_the_three_foundatio — Activate the Three Foundation Markers
- **File:** `godot-world-fracture/audio/score/m77/activate_the_three_foundatio.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Sixthchannel opening | Restrained choir and a sustained unresolved sixth note | | Descent reveal | Deep orchestral drones, low strings and distant metallic resonance | | Foundation marker puzzles | Sparse piano, delicate strings and rhythmic electronic pulses | | Ancient recording | Wordless choir with the fivenote motif played in an unfamiliar arrangement | | Fou
- **Prompt:** Mysterious cinematic exploration music, activate the three foundation markers in Unregistered Sanctuary — The Substrate Descent, glassy synth textures, low strings, slow, curious, loopable

### recover_the_foundation_recor — Recover the Foundation Record
- **File:** `godot-world-fracture/audio/score/m77/recover_the_foundation_recor.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Sixthchannel opening | Restrained choir and a sustained unresolved sixth note | | Descent reveal | Deep orchestral drones, low strings and distant metallic resonance | | Foundation marker puzzles | Sparse piano, delicate strings and rhythmic electronic pulses | | Ancient recording | Wordless choir with the fivenote motif played in an unfamiliar arrangement | | Fou
- **Prompt:** Mysterious cinematic exploration music, recover the foundation record in Unregistered Sanctuary — The Substrate Descent, glassy synth textures, low strings, slow, curious, loopable

### defend_the_foundation_marker — Defend the Foundation Marker
- **File:** `godot-world-fracture/audio/score/m77/defend_the_foundation_marker.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Sixthchannel opening | Restrained choir and a sustained unresolved sixth note | | Descent reveal | Deep orchestral drones, low strings and distant metallic resonance | | Foundation marker puzzles | Sparse piano, delicate strings and rhythmic electronic pulses | | Ancient recording | Wordless choir with the fivenote motif played in an unfamiliar arrangement | | Fou
- **Prompt:** Driving hybrid orchestral combat music, defend the foundation marker in Unregistered Sanctuary — The Substrate Descent, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_substrate_custodian — The Substrate Custodian
- **File:** `godot-world-fracture/audio/score/m77/the_substrate_custodian.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Sixthchannel opening | Restrained choir and a sustained unresolved sixth note | | Descent reveal | Deep orchestral drones, low strings and distant metallic resonance | | Foundation marker puzzles | Sparse piano, delicate strings and rhythmic electronic pulses | | Ancient recording | Wordless choir with the fivenote motif played in an unfamiliar arrangement | | Fou
- **Prompt:** Epic cinematic boss battle music, the substrate custodian in Unregistered Sanctuary — The Substrate Descent, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_older_principle — The Older Principle
- **File:** `godot-world-fracture/audio/score/m77/the_older_principle.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Sixthchannel opening | Restrained choir and a sustained unresolved sixth note | | Descent reveal | Deep orchestral drones, low strings and distant metallic resonance | | Foundation marker puzzles | Sparse piano, delicate strings and rhythmic electronic pulses | | Ancient recording | Wordless choir with the fivenote motif played in an unfamiliar arrangement | | Fou
- **Prompt:** Mysterious cinematic exploration music, the older principle in Unregistered Sanctuary — The Substrate Descent, glassy synth textures, low strings, slow, curious, loopable

## Mission 78 — The Voices Beyond Six

### the_seventh_pattern — The Seventh Pattern
- **File:** `godot-world-fracture/audio/score/m78/the_seventh_pattern.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Seventh pathway discovery | Gradual orchestral expansion with new notes entering the ancient motif | | Chamber reveal | Expansive choir, deep strings and distant metallic resonance | | Routing principles | Delicate piano and layered strings | | Silent Path | Nearsilent ambient score with occasional low pulses | | Broken Path | Rhythmic orchestral percussion and ri
- **Prompt:** Mysterious cinematic exploration music, the seventh pattern in Substrate Foundation — The Uncounted Chamber, glassy synth textures, low strings, slow, curious, loopable

### map_the_uncounted_pathways — Map the Uncounted Pathways
- **File:** `godot-world-fracture/audio/score/m78/map_the_uncounted_pathways.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Seventh pathway discovery | Gradual orchestral expansion with new notes entering the ancient motif | | Chamber reveal | Expansive choir, deep strings and distant metallic resonance | | Routing principles | Delicate piano and layered strings | | Silent Path | Nearsilent ambient score with occasional low pulses | | Broken Path | Rhythmic orchestral percussion and ri
- **Prompt:** Mysterious cinematic exploration music, map the uncounted pathways in Substrate Foundation — The Uncounted Chamber, glassy synth textures, low strings, slow, curious, loopable

### reconstruct_the_original_rou — Reconstruct the Original Routing System
- **File:** `godot-world-fracture/audio/score/m78/reconstruct_the_original_rou.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Seventh pathway discovery | Gradual orchestral expansion with new notes entering the ancient motif | | Chamber reveal | Expansive choir, deep strings and distant metallic resonance | | Routing principles | Delicate piano and layered strings | | Silent Path | Nearsilent ambient score with occasional low pulses | | Broken Path | Rhythmic orchestral percussion and ri
- **Prompt:** Mysterious cinematic exploration music, reconstruct the original routing system in Substrate Foundation — The Uncounted Chamber, glassy synth textures, low strings, slow, curious, loopable

### open_the_uncounted_routes — Open the Uncounted Routes
- **File:** `godot-world-fracture/audio/score/m78/open_the_uncounted_routes.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Seventh pathway discovery | Gradual orchestral expansion with new notes entering the ancient motif | | Chamber reveal | Expansive choir, deep strings and distant metallic resonance | | Routing principles | Delicate piano and layered strings | | Silent Path | Nearsilent ambient score with occasional low pulses | | Broken Path | Rhythmic orchestral percussion and ri
- **Prompt:** Mysterious cinematic exploration music, open the uncounted routes in Substrate Foundation — The Uncounted Chamber, glassy synth textures, low strings, slow, curious, loopable

### defend_the_listening_structu — Defend the Listening Structure
- **File:** `godot-world-fracture/audio/score/m78/defend_the_listening_structu.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Seventh pathway discovery | Gradual orchestral expansion with new notes entering the ancient motif | | Chamber reveal | Expansive choir, deep strings and distant metallic resonance | | Routing principles | Delicate piano and layered strings | | Silent Path | Nearsilent ambient score with occasional low pulses | | Broken Path | Rhythmic orchestral percussion and ri
- **Prompt:** Driving hybrid orchestral combat music, defend the listening structure in Substrate Foundation — The Uncounted Chamber, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_pathway_nullifier — The Pathway Nullifier
- **File:** `godot-world-fracture/audio/score/m78/the_pathway_nullifier.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Seventh pathway discovery | Gradual orchestral expansion with new notes entering the ancient motif | | Chamber reveal | Expansive choir, deep strings and distant metallic resonance | | Routing principles | Delicate piano and layered strings | | Silent Path | Nearsilent ambient score with occasional low pulses | | Broken Path | Rhythmic orchestral percussion and ri
- **Prompt:** Epic cinematic boss battle music, the pathway nullifier in Substrate Foundation — The Uncounted Chamber, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### not_six — Not Six
- **File:** `godot-world-fracture/audio/score/m78/not_six.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Seventh pathway discovery | Gradual orchestral expansion with new notes entering the ancient motif | | Chamber reveal | Expansive choir, deep strings and distant metallic resonance | | Routing principles | Delicate piano and layered strings | | Silent Path | Nearsilent ambient score with occasional low pulses | | Broken Path | Rhythmic orchestral percussion and ri
- **Prompt:** Mysterious cinematic exploration music, not six in Substrate Foundation — The Uncounted Chamber, glassy synth textures, low strings, slow, curious, loopable

## Mission 79 — The Boundary Before the Fracture

### the_gateway_opens — The Gateway Opens
- **File:** `godot-world-fracture/audio/score/m79/the_gateway_opens.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Gateway opens | Quiet ancient choir, restrained strings and a single deep note | | First Vault reveal | Expansive orchestral atmosphere, delicate piano and distant brass | | Three boundary records | Slow strings and wordless choir, each record introducing a new melodic layer | | First Boundary memory | Large cinematic orchestral arrangement with a restrained Genes
- **Prompt:** Mysterious cinematic exploration music, the gateway opens in Substrate Foundation — The First Boundary Vault, glassy synth textures, low strings, slow, curious, loopable

### explore_the_first_boundary_v — Explore the First Boundary Vault
- **File:** `godot-world-fracture/audio/score/m79/explore_the_first_boundary_v.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Gateway opens | Quiet ancient choir, restrained strings and a single deep note | | First Vault reveal | Expansive orchestral atmosphere, delicate piano and distant brass | | Three boundary records | Slow strings and wordless choir, each record introducing a new melodic layer | | First Boundary memory | Large cinematic orchestral arrangement with a restrained Genes
- **Prompt:** Mysterious cinematic exploration music, explore the first boundary vault in Substrate Foundation — The First Boundary Vault, glassy synth textures, low strings, slow, curious, loopable

### recover_the_three_boundary_r — Recover the Three Boundary Records
- **File:** `godot-world-fracture/audio/score/m79/recover_the_three_boundary_r.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Gateway opens | Quiet ancient choir, restrained strings and a single deep note | | First Vault reveal | Expansive orchestral atmosphere, delicate piano and distant brass | | Three boundary records | Slow strings and wordless choir, each record introducing a new melodic layer | | First Boundary memory | Large cinematic orchestral arrangement with a restrained Genes
- **Prompt:** Mysterious cinematic exploration music, recover the three boundary records in Substrate Foundation — The First Boundary Vault, glassy synth textures, low strings, slow, curious, loopable

### witness_the_first_boundary_m — Witness the First Boundary Memory
- **File:** `godot-world-fracture/audio/score/m79/witness_the_first_boundary_m.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Gateway opens | Quiet ancient choir, restrained strings and a single deep note | | First Vault reveal | Expansive orchestral atmosphere, delicate piano and distant brass | | Three boundary records | Slow strings and wordless choir, each record introducing a new melodic layer | | First Boundary memory | Large cinematic orchestral arrangement with a restrained Genes
- **Prompt:** Mysterious cinematic exploration music, witness the first boundary memory in Substrate Foundation — The First Boundary Vault, glassy synth textures, low strings, slow, curious, loopable

### defend_the_first_boundary_re — Defend the First Boundary Record
- **File:** `godot-world-fracture/audio/score/m79/defend_the_first_boundary_re.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Gateway opens | Quiet ancient choir, restrained strings and a single deep note | | First Vault reveal | Expansive orchestral atmosphere, delicate piano and distant brass | | Three boundary records | Slow strings and wordless choir, each record introducing a new melodic layer | | First Boundary memory | Large cinematic orchestral arrangement with a restrained Genes
- **Prompt:** Driving hybrid orchestral combat music, defend the first boundary record in Substrate Foundation — The First Boundary Vault, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_boundary_keeper — The Boundary Keeper
- **File:** `godot-world-fracture/audio/score/m79/the_boundary_keeper.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Gateway opens | Quiet ancient choir, restrained strings and a single deep note | | First Vault reveal | Expansive orchestral atmosphere, delicate piano and distant brass | | Three boundary records | Slow strings and wordless choir, each record introducing a new melodic layer | | First Boundary memory | Large cinematic orchestral arrangement with a restrained Genes
- **Prompt:** Epic cinematic boss battle music, the boundary keeper in Substrate Foundation — The First Boundary Vault, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_boundary_was_not_the_fra — The Boundary Was Not the Fracture
- **File:** `godot-world-fracture/audio/score/m79/the_boundary_was_not_the_fra.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Gateway opens | Quiet ancient choir, restrained strings and a single deep note | | First Vault reveal | Expansive orchestral atmosphere, delicate piano and distant brass | | Three boundary records | Slow strings and wordless choir, each record introducing a new melodic layer | | First Boundary memory | Large cinematic orchestral arrangement with a restrained Genes
- **Prompt:** Mysterious cinematic exploration music, the boundary was not the fracture in Substrate Foundation — The First Boundary Vault, glassy synth textures, low strings, slow, curious, loopable

## Mission 80 — The Pathways They Erased

### the_missing_routes — The Missing Routes
- **File:** `godot-world-fracture/audio/score/m80/the_missing_routes.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Missingroute discovery | Low strings, ancient choir and restrained Genesis motif | | Severed Pathways reveal | Expansive orchestral drones with distant metallic resonance | | Receiver exploration | Sparse piano and subtle electronic pulses | | Disconnection sequence | Fivenote motif played in fragments, with instruments gradually dropping out | | Receiver activati
- **Prompt:** Mysterious cinematic exploration music, the missing routes in First Boundary Vault — The Severed Pathways, glassy synth textures, low strings, slow, curious, loopable

### locate_the_first_severed_rou — Locate the First Severed Route
- **File:** `godot-world-fracture/audio/score/m80/locate_the_first_severed_rou.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Missingroute discovery | Low strings, ancient choir and restrained Genesis motif | | Severed Pathways reveal | Expansive orchestral drones with distant metallic resonance | | Receiver exploration | Sparse piano and subtle electronic pulses | | Disconnection sequence | Fivenote motif played in fragments, with instruments gradually dropping out | | Receiver activati
- **Prompt:** Mysterious cinematic exploration music, locate the first severed route in First Boundary Vault — The Severed Pathways, glassy synth textures, low strings, slow, curious, loopable

### reconstruct_the_disconnectio — Reconstruct the Disconnection Sequence
- **File:** `godot-world-fracture/audio/score/m80/reconstruct_the_disconnectio.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Missingroute discovery | Low strings, ancient choir and restrained Genesis motif | | Severed Pathways reveal | Expansive orchestral drones with distant metallic resonance | | Receiver exploration | Sparse piano and subtle electronic pulses | | Disconnection sequence | Fivenote motif played in fragments, with instruments gradually dropping out | | Receiver activati
- **Prompt:** Mysterious cinematic exploration music, reconstruct the disconnection sequence in First Boundary Vault — The Severed Pathways, glassy synth textures, low strings, slow, curious, loopable

### restore_the_severed_receiver — Restore the Severed Receiver
- **File:** `godot-world-fracture/audio/score/m80/restore_the_severed_receiver.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Missingroute discovery | Low strings, ancient choir and restrained Genesis motif | | Severed Pathways reveal | Expansive orchestral drones with distant metallic resonance | | Receiver exploration | Sparse piano and subtle electronic pulses | | Disconnection sequence | Fivenote motif played in fragments, with instruments gradually dropping out | | Receiver activati
- **Prompt:** Mysterious cinematic exploration music, restore the severed receiver in First Boundary Vault — The Severed Pathways, glassy synth textures, low strings, slow, curious, loopable

### defend_the_receiver — Defend the Receiver
- **File:** `godot-world-fracture/audio/score/m80/defend_the_receiver.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Missingroute discovery | Low strings, ancient choir and restrained Genesis motif | | Severed Pathways reveal | Expansive orchestral drones with distant metallic resonance | | Receiver exploration | Sparse piano and subtle electronic pulses | | Disconnection sequence | Fivenote motif played in fragments, with instruments gradually dropping out | | Receiver activati
- **Prompt:** Driving hybrid orchestral combat music, defend the receiver in First Boundary Vault — The Severed Pathways, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_route_executioner — The Route Executioner
- **File:** `godot-world-fracture/audio/score/m80/the_route_executioner.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Missingroute discovery | Low strings, ancient choir and restrained Genesis motif | | Severed Pathways reveal | Expansive orchestral drones with distant metallic resonance | | Receiver exploration | Sparse piano and subtle electronic pulses | | Disconnection sequence | Fivenote motif played in fragments, with instruments gradually dropping out | | Receiver activati
- **Prompt:** Epic cinematic boss battle music, the route executioner in First Boundary Vault — The Severed Pathways, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### before_the_five — Before the Five
- **File:** `godot-world-fracture/audio/score/m80/before_the_five.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Missingroute discovery | Low strings, ancient choir and restrained Genesis motif | | Severed Pathways reveal | Expansive orchestral drones with distant metallic resonance | | Receiver exploration | Sparse piano and subtle electronic pulses | | Disconnection sequence | Fivenote motif played in fragments, with instruments gradually dropping out | | Receiver activati
- **Prompt:** Mysterious cinematic exploration music, before the five in First Boundary Vault — The Severed Pathways, glassy synth textures, low strings, slow, curious, loopable

## Mission 81 — The First Attempt to Reconnect

### an_abandoned_restoration — An Abandoned Restoration
- **File:** `godot-world-fracture/audio/score/m81/an_abandoned_restoration.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Restoration signal discovery | Ancient orchestral motif with a restrained sixth note | | Engine exterior reveal | Deep brass, choir and expansive low strings | | Restoration team recordings | Reflective piano and warm strings | | Engine activation | Gradual hybrid orchestral build with mechanical percussion | | Largescale defense | Driving action score, layered pe
- **Prompt:** Mysterious cinematic exploration music, an abandoned restoration in Substrate Foundation — The Reconnection Engine, glassy synth textures, low strings, slow, curious, loopable

### reach_the_reconnection_engin — Reach the Reconnection Engine
- **File:** `godot-world-fracture/audio/score/m81/reach_the_reconnection_engin.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Restoration signal discovery | Ancient orchestral motif with a restrained sixth note | | Engine exterior reveal | Deep brass, choir and expansive low strings | | Restoration team recordings | Reflective piano and warm strings | | Engine activation | Gradual hybrid orchestral build with mechanical percussion | | Largescale defense | Driving action score, layered pe
- **Prompt:** Cinematic tension, reach the reconnection engine in Substrate Foundation — The Reconnection Engine, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### recover_the_restoration_team — Recover the Restoration Team's Record
- **File:** `godot-world-fracture/audio/score/m81/recover_the_restoration_team.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Restoration signal discovery | Ancient orchestral motif with a restrained sixth note | | Engine exterior reveal | Deep brass, choir and expansive low strings | | Restoration team recordings | Reflective piano and warm strings | | Engine activation | Gradual hybrid orchestral build with mechanical percussion | | Largescale defense | Driving action score, layered pe
- **Prompt:** Mysterious cinematic exploration music, recover the restoration team's record in Substrate Foundation — The Reconnection Engine, glassy synth textures, low strings, slow, curious, loopable

### restart_the_reconnection_eng — Restart the Reconnection Engine
- **File:** `godot-world-fracture/audio/score/m81/restart_the_reconnection_eng.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Restoration signal discovery | Ancient orchestral motif with a restrained sixth note | | Engine exterior reveal | Deep brass, choir and expansive low strings | | Restoration team recordings | Reflective piano and warm strings | | Engine activation | Gradual hybrid orchestral build with mechanical percussion | | Largescale defense | Driving action score, layered pe
- **Prompt:** Mysterious cinematic exploration music, restart the reconnection engine in Substrate Foundation — The Reconnection Engine, glassy synth textures, low strings, slow, curious, loopable

### defend_the_reconnection — Defend the Reconnection
- **File:** `godot-world-fracture/audio/score/m81/defend_the_reconnection.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Restoration signal discovery | Ancient orchestral motif with a restrained sixth note | | Engine exterior reveal | Deep brass, choir and expansive low strings | | Restoration team recordings | Reflective piano and warm strings | | Engine activation | Gradual hybrid orchestral build with mechanical percussion | | Largescale defense | Driving action score, layered pe
- **Prompt:** Driving hybrid orchestral combat music, defend the reconnection in Substrate Foundation — The Reconnection Engine, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_reconnection_sentinel — The Reconnection Sentinel
- **File:** `godot-world-fracture/audio/score/m81/the_reconnection_sentinel.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Restoration signal discovery | Ancient orchestral motif with a restrained sixth note | | Engine exterior reveal | Deep brass, choir and expansive low strings | | Restoration team recordings | Reflective piano and warm strings | | Engine activation | Gradual hybrid orchestral build with mechanical percussion | | Largescale defense | Driving action score, layered pe
- **Prompt:** Epic cinematic boss battle music, the reconnection sentinel in Substrate Foundation — The Reconnection Engine, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### it_was_already_there — It Was Already There
- **File:** `godot-world-fracture/audio/score/m81/it_was_already_there.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Restoration signal discovery | Ancient orchestral motif with a restrained sixth note | | Engine exterior reveal | Deep brass, choir and expansive low strings | | Restoration team recordings | Reflective piano and warm strings | | Engine activation | Gradual hybrid orchestral build with mechanical percussion | | Largescale defense | Driving action score, layered pe
- **Prompt:** Mysterious cinematic exploration music, it was already there in Substrate Foundation — The Reconnection Engine, glassy synth textures, low strings, slow, curious, loopable

## Mission 82 — The Ones Who Heard First

### different_answers — Different Answers
- **File:** `godot-world-fracture/audio/score/m82/different_answers.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Observatory entrance | Suspenseful low strings, distant choir and restrained electronic textures | | First station activation | Sparse piano and soft orchestral pulses | | Five witness recordings | Five distinct musical variations that never resolve together | | Sixth station activation | Sixth note enters clearly for the first time in the mission | | Observatory 
- **Prompt:** Mysterious cinematic exploration music, different answers in Substrate Foundation — The First Witness Observatory, glassy synth textures, low strings, slow, curious, loopable

### restore_the_observation_stat — Restore the Observation Stations
- **File:** `godot-world-fracture/audio/score/m82/restore_the_observation_stat.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Observatory entrance | Suspenseful low strings, distant choir and restrained electronic textures | | First station activation | Sparse piano and soft orchestral pulses | | Five witness recordings | Five distinct musical variations that never resolve together | | Sixth station activation | Sixth note enters clearly for the first time in the mission | | Observatory 
- **Prompt:** Mysterious cinematic exploration music, restore the observation stations in Substrate Foundation — The First Witness Observatory, glassy synth textures, low strings, slow, curious, loopable

### hear_the_first_witnesses — Hear the First Witnesses
- **File:** `godot-world-fracture/audio/score/m82/hear_the_first_witnesses.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Observatory entrance | Suspenseful low strings, distant choir and restrained electronic textures | | First station activation | Sparse piano and soft orchestral pulses | | Five witness recordings | Five distinct musical variations that never resolve together | | Sixth station activation | Sixth note enters clearly for the first time in the mission | | Observatory 
- **Prompt:** Mysterious cinematic exploration music, hear the first witnesses in Substrate Foundation — The First Witness Observatory, glassy synth textures, low strings, slow, curious, loopable

### reconstruct_the_sixth_observ — Reconstruct the Sixth Observation
- **File:** `godot-world-fracture/audio/score/m82/reconstruct_the_sixth_observ.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Observatory entrance | Suspenseful low strings, distant choir and restrained electronic textures | | First station activation | Sparse piano and soft orchestral pulses | | Five witness recordings | Five distinct musical variations that never resolve together | | Sixth station activation | Sixth note enters clearly for the first time in the mission | | Observatory 
- **Prompt:** Mysterious cinematic exploration music, reconstruct the sixth observation in Substrate Foundation — The First Witness Observatory, glassy synth textures, low strings, slow, curious, loopable

### survive_the_observatory_resp — Survive the Observatory Response
- **File:** `godot-world-fracture/audio/score/m82/survive_the_observatory_resp.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Observatory entrance | Suspenseful low strings, distant choir and restrained electronic textures | | First station activation | Sparse piano and soft orchestral pulses | | Five witness recordings | Five distinct musical variations that never resolve together | | Sixth station activation | Sixth note enters clearly for the first time in the mission | | Observatory 
- **Prompt:** Driving hybrid orchestral combat music, survive the observatory response in Substrate Foundation — The First Witness Observatory, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_first_witness — The First Witness
- **File:** `godot-world-fracture/audio/score/m82/the_first_witness.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Observatory entrance | Suspenseful low strings, distant choir and restrained electronic textures | | First station activation | Sparse piano and soft orchestral pulses | | Five witness recordings | Five distinct musical variations that never resolve together | | Sixth station activation | Sixth note enters clearly for the first time in the mission | | Observatory 
- **Prompt:** Epic cinematic boss battle music, the first witness in Substrate Foundation — The First Witness Observatory, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_question_in_the_signal — The Question in the Signal
- **File:** `godot-world-fracture/audio/score/m82/the_question_in_the_signal.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Observatory entrance | Suspenseful low strings, distant choir and restrained electronic textures | | First station activation | Sparse piano and soft orchestral pulses | | Five witness recordings | Five distinct musical variations that never resolve together | | Sixth station activation | Sixth note enters clearly for the first time in the mission | | Observatory 
- **Prompt:** Mysterious cinematic exploration music, the question in the signal in Substrate Foundation — The First Witness Observatory, glassy synth textures, low strings, slow, curious, loopable

## Mission 83 — The World Beyond the Boundary

### crossing_the_line — Crossing the Line
- **File:** `godot-world-fracture/audio/score/m83/crossing_the_line.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Boundary crossing | Expansive orchestral choir, distant piano and atmospheric strings | | Outer Expanse reveal | Grand cinematic orchestration with a mysterious Genesis melody | | Signal marker exploration | Sparse electronic pulses and delicate strings | | Empty settlement | Emotional piano, restrained cello and distant ambient voices | | Receiver activation | Gr
- **Prompt:** Mysterious cinematic exploration music, crossing the line in First Boundary Vault — The Outer Expanse, glassy synth textures, low strings, slow, curious, loopable

### survey_the_outer_expanse — Survey the Outer Expanse
- **File:** `godot-world-fracture/audio/score/m83/survey_the_outer_expanse.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Boundary crossing | Expansive orchestral choir, distant piano and atmospheric strings | | Outer Expanse reveal | Grand cinematic orchestration with a mysterious Genesis melody | | Signal marker exploration | Sparse electronic pulses and delicate strings | | Empty settlement | Emotional piano, restrained cello and distant ambient voices | | Receiver activation | Gr
- **Prompt:** Mysterious cinematic exploration music, survey the outer expanse in First Boundary Vault — The Outer Expanse, glassy synth textures, low strings, slow, curious, loopable

### find_the_source_of_the_trans — Find the Source of the Transmission
- **File:** `godot-world-fracture/audio/score/m83/find_the_source_of_the_trans.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Boundary crossing | Expansive orchestral choir, distant piano and atmospheric strings | | Outer Expanse reveal | Grand cinematic orchestration with a mysterious Genesis melody | | Signal marker exploration | Sparse electronic pulses and delicate strings | | Empty settlement | Emotional piano, restrained cello and distant ambient voices | | Receiver activation | Gr
- **Prompt:** Mysterious cinematic exploration music, find the source of the transmission in First Boundary Vault — The Outer Expanse, glassy synth textures, low strings, slow, curious, loopable

### investigate_the_empty_settle — Investigate the Empty Settlement
- **File:** `godot-world-fracture/audio/score/m83/investigate_the_empty_settle.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Boundary crossing | Expansive orchestral choir, distant piano and atmospheric strings | | Outer Expanse reveal | Grand cinematic orchestration with a mysterious Genesis melody | | Signal marker exploration | Sparse electronic pulses and delicate strings | | Empty settlement | Emotional piano, restrained cello and distant ambient voices | | Receiver activation | Gr
- **Prompt:** Mysterious cinematic exploration music, investigate the empty settlement in First Boundary Vault — The Outer Expanse, glassy synth textures, low strings, slow, curious, loopable

### activate_the_outer_receiver — Activate the Outer Receiver
- **File:** `godot-world-fracture/audio/score/m83/activate_the_outer_receiver.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Boundary crossing | Expansive orchestral choir, distant piano and atmospheric strings | | Outer Expanse reveal | Grand cinematic orchestration with a mysterious Genesis melody | | Signal marker exploration | Sparse electronic pulses and delicate strings | | Empty settlement | Emotional piano, restrained cello and distant ambient voices | | Receiver activation | Gr
- **Prompt:** Mysterious cinematic exploration music, activate the outer receiver in First Boundary Vault — The Outer Expanse, glassy synth textures, low strings, slow, curious, loopable

### the_expanse_guardian — The Expanse Guardian
- **File:** `godot-world-fracture/audio/score/m83/the_expanse_guardian.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Boundary crossing | Expansive orchestral choir, distant piano and atmospheric strings | | Outer Expanse reveal | Grand cinematic orchestration with a mysterious Genesis melody | | Signal marker exploration | Sparse electronic pulses and delicate strings | | Empty settlement | Emotional piano, restrained cello and distant ambient voices | | Receiver activation | Gr
- **Prompt:** Epic cinematic boss battle music, the expanse guardian in First Boundary Vault — The Outer Expanse, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### someone_answered — Someone Answered
- **File:** `godot-world-fracture/audio/score/m83/someone_answered.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Boundary crossing | Expansive orchestral choir, distant piano and atmospheric strings | | Outer Expanse reveal | Grand cinematic orchestration with a mysterious Genesis melody | | Signal marker exploration | Sparse electronic pulses and delicate strings | | Empty settlement | Emotional piano, restrained cello and distant ambient voices | | Receiver activation | Gr
- **Prompt:** Mysterious cinematic exploration music, someone answered in First Boundary Vault — The Outer Expanse, glassy synth textures, low strings, slow, curious, loopable

## Mission 84 — What Remains Connected

### the_warning — The Warning
- **File:** `godot-world-fracture/audio/score/m84/the_warning.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Seven connections reveal | Expansive orchestral strings and layered ancient motifs | | Ruin exploration | Atmospheric piano, distant choir and restrained electronic textures | | Seven connection records | Seven short variations of the same unresolved melodic idea | | Central connection activation | Rising orchestral build with layered percussion | | Connection col
- **Prompt:** Dark minimal cinematic cue, the warning in Outer Expanse — The Connected Ruins, low drone, distant brass, near silence, slow, ominous, loopable

### follow_the_active_connection — Follow the Active Connections
- **File:** `godot-world-fracture/audio/score/m84/follow_the_active_connection.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Seven connections reveal | Expansive orchestral strings and layered ancient motifs | | Ruin exploration | Atmospheric piano, distant choir and restrained electronic textures | | Seven connection records | Seven short variations of the same unresolved melodic idea | | Central connection activation | Rising orchestral build with layered percussion | | Connection col
- **Prompt:** Cinematic tension, follow the active connections in Outer Expanse — The Connected Ruins, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### discover_the_seven_connectio — Discover the Seven Connections
- **File:** `godot-world-fracture/audio/score/m84/discover_the_seven_connectio.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Seven connections reveal | Expansive orchestral strings and layered ancient motifs | | Ruin exploration | Atmospheric piano, distant choir and restrained electronic textures | | Seven connection records | Seven short variations of the same unresolved melodic idea | | Central connection activation | Rising orchestral build with layered percussion | | Connection col
- **Prompt:** Mysterious cinematic exploration music, discover the seven connections in Outer Expanse — The Connected Ruins, glassy synth textures, low strings, slow, curious, loopable

### restore_the_central_connecti — Restore the Central Connection
- **File:** `godot-world-fracture/audio/score/m84/restore_the_central_connecti.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Seven connections reveal | Expansive orchestral strings and layered ancient motifs | | Ruin exploration | Atmospheric piano, distant choir and restrained electronic textures | | Seven connection records | Seven short variations of the same unresolved melodic idea | | Central connection activation | Rising orchestral build with layered percussion | | Connection col
- **Prompt:** Mysterious cinematic exploration music, restore the central connection in Outer Expanse — The Connected Ruins, glassy synth textures, low strings, slow, curious, loopable

### survive_the_connection_colla — Survive the Connection Collapse
- **File:** `godot-world-fracture/audio/score/m84/survive_the_connection_colla.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Seven connections reveal | Expansive orchestral strings and layered ancient motifs | | Ruin exploration | Atmospheric piano, distant choir and restrained electronic textures | | Seven connection records | Seven short variations of the same unresolved melodic idea | | Central connection activation | Rising orchestral build with layered percussion | | Connection col
- **Prompt:** Driving hybrid orchestral combat music, survive the connection collapse in Outer Expanse — The Connected Ruins, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_connected_warden — The Connected Warden
- **File:** `godot-world-fracture/audio/score/m84/the_connected_warden.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Seven connections reveal | Expansive orchestral strings and layered ancient motifs | | Ruin exploration | Atmospheric piano, distant choir and restrained electronic textures | | Seven connection records | Seven short variations of the same unresolved melodic idea | | Central connection activation | Rising orchestral build with layered percussion | | Connection col
- **Prompt:** Epic cinematic boss battle music, the connected warden in Outer Expanse — The Connected Ruins, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_route_that_knows_nova — The Route That Knows NOVA
- **File:** `godot-world-fracture/audio/score/m84/the_route_that_knows_nova.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Seven connections reveal | Expansive orchestral strings and layered ancient motifs | | Ruin exploration | Atmospheric piano, distant choir and restrained electronic textures | | Seven connection records | Seven short variations of the same unresolved melodic idea | | Central connection activation | Rising orchestral build with layered percussion | | Connection col
- **Prompt:** Mysterious cinematic exploration music, the route that knows nova in Outer Expanse — The Connected Ruins, glassy synth textures, low strings, slow, curious, loopable

## Mission 85 — The Memory That Was Separated

### the_fragment — The Fragment
- **File:** `godot-world-fracture/audio/score/m85/the_fragment.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Memory fragment reveal | Quiet piano, restrained strings and a delicate sixthchannel motif | | Memory Vault entrance | Ethereal choir, low orchestral drones and ancient textures | | First memory fragment | Warm strings with a distant fivenote pattern | | Separation memory | Emotional cello and suspended orchestral harmony | | NOVA diagnostic | Distorted NOVA theme
- **Prompt:** Mysterious cinematic exploration music, the fragment in Outer Expanse — The Memory Vault, glassy synth textures, low strings, slow, curious, loopable

### enter_the_memory_vault — Enter the Memory Vault
- **File:** `godot-world-fracture/audio/score/m85/enter_the_memory_vault.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Memory fragment reveal | Quiet piano, restrained strings and a delicate sixthchannel motif | | Memory Vault entrance | Ethereal choir, low orchestral drones and ancient textures | | First memory fragment | Warm strings with a distant fivenote pattern | | Separation memory | Emotional cello and suspended orchestral harmony | | NOVA diagnostic | Distorted NOVA theme
- **Prompt:** Cinematic tension, enter the memory vault in Outer Expanse — The Memory Vault, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### reconstruct_the_separated_me — Reconstruct the Separated Memory
- **File:** `godot-world-fracture/audio/score/m85/reconstruct_the_separated_me.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Memory fragment reveal | Quiet piano, restrained strings and a delicate sixthchannel motif | | Memory Vault entrance | Ethereal choir, low orchestral drones and ancient textures | | First memory fragment | Warm strings with a distant fivenote pattern | | Separation memory | Emotional cello and suspended orchestral harmony | | NOVA diagnostic | Distorted NOVA theme
- **Prompt:** Mysterious cinematic exploration music, reconstruct the separated memory in Outer Expanse — The Memory Vault, glassy synth textures, low strings, slow, curious, loopable

### examine_nova_s_pattern — Examine NOVA's Pattern
- **File:** `godot-world-fracture/audio/score/m85/examine_nova_s_pattern.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Memory fragment reveal | Quiet piano, restrained strings and a delicate sixthchannel motif | | Memory Vault entrance | Ethereal choir, low orchestral drones and ancient textures | | First memory fragment | Warm strings with a distant fivenote pattern | | Separation memory | Emotional cello and suspended orchestral harmony | | NOVA diagnostic | Distorted NOVA theme
- **Prompt:** Mysterious cinematic exploration music, examine nova's pattern in Outer Expanse — The Memory Vault, glassy synth textures, low strings, slow, curious, loopable

### protect_the_memory_vault — Protect the Memory Vault
- **File:** `godot-world-fracture/audio/score/m85/protect_the_memory_vault.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Memory fragment reveal | Quiet piano, restrained strings and a delicate sixthchannel motif | | Memory Vault entrance | Ethereal choir, low orchestral drones and ancient textures | | First memory fragment | Warm strings with a distant fivenote pattern | | Separation memory | Emotional cello and suspended orchestral harmony | | NOVA diagnostic | Distorted NOVA theme
- **Prompt:** Driving hybrid orchestral combat music, protect the memory vault in Outer Expanse — The Memory Vault, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_memory_guardian — The Memory Guardian
- **File:** `godot-world-fracture/audio/score/m85/the_memory_guardian.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Memory fragment reveal | Quiet piano, restrained strings and a delicate sixthchannel motif | | Memory Vault entrance | Ethereal choir, low orchestral drones and ancient textures | | First memory fragment | Warm strings with a distant fivenote pattern | | Separation memory | Emotional cello and suspended orchestral harmony | | NOVA diagnostic | Distorted NOVA theme
- **Prompt:** Epic cinematic boss battle music, the memory guardian in Outer Expanse — The Memory Vault, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_unfinished_instruction — The Unfinished Instruction
- **File:** `godot-world-fracture/audio/score/m85/the_unfinished_instruction.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Memory fragment reveal | Quiet piano, restrained strings and a delicate sixthchannel motif | | Memory Vault entrance | Ethereal choir, low orchestral drones and ancient textures | | First memory fragment | Warm strings with a distant fivenote pattern | | Separation memory | Emotional cello and suspended orchestral harmony | | NOVA diagnostic | Distorted NOVA theme
- **Prompt:** Mysterious cinematic exploration music, the unfinished instruction in Outer Expanse — The Memory Vault, glassy synth textures, low strings, slow, curious, loopable

## Mission 86 — The Structure That Kept It

### a_structure_without_a_founda — A Structure Without a Foundation
- **File:** `godot-world-fracture/audio/score/m86/a_structure_without_a_founda.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Arrival | Vast atmospheric strings, low brass and a restrained ancient motif | | Outer Ring traversal | Rhythmic electronic pulses with orchestral percussion | | Anchor restoration | Three variations of the First Keeper motif | | Memory projection | Emotional strings, distant choir and sparse piano | | Warden introduction | Heavy brass, percussion and distorted fi
- **Prompt:** Mysterious cinematic exploration music, a structure without a foundation in Outer Expanse — The Preservation Structure, glassy synth textures, low strings, slow, curious, loopable

### objective_a_cross_the_outer — Objective A: Cross the Outer Ring
- **File:** `godot-world-fracture/audio/score/m86/objective_a_cross_the_outer.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Arrival | Vast atmospheric strings, low brass and a restrained ancient motif | | Outer Ring traversal | Rhythmic electronic pulses with orchestral percussion | | Anchor restoration | Three variations of the First Keeper motif | | Memory projection | Emotional strings, distant choir and sparse piano | | Warden introduction | Heavy brass, percussion and distorted fi
- **Prompt:** Cinematic tension, objective a: cross the outer ring in Outer Expanse — The Preservation Structure, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### objective_b_restore_the_thre — Objective B: Restore the Three Anchors
- **File:** `godot-world-fracture/audio/score/m86/objective_b_restore_the_thre.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Arrival | Vast atmospheric strings, low brass and a restrained ancient motif | | Outer Ring traversal | Rhythmic electronic pulses with orchestral percussion | | Anchor restoration | Three variations of the First Keeper motif | | Memory projection | Emotional strings, distant choir and sparse piano | | Warden introduction | Heavy brass, percussion and distorted fi
- **Prompt:** Mysterious cinematic exploration music, objective b: restore the three anchors in Outer Expanse — The Preservation Structure, glassy synth textures, low strings, slow, curious, loopable

### objective_c_enter_the_centra — Objective C: Enter the Central Chamber
- **File:** `godot-world-fracture/audio/score/m86/objective_c_enter_the_centra.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Arrival | Vast atmospheric strings, low brass and a restrained ancient motif | | Outer Ring traversal | Rhythmic electronic pulses with orchestral percussion | | Anchor restoration | Three variations of the First Keeper motif | | Memory projection | Emotional strings, distant choir and sparse piano | | Warden introduction | Heavy brass, percussion and distorted fi
- **Prompt:** Cinematic tension, objective c: enter the central chamber in Outer Expanse — The Preservation Structure, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### the_maintained_promise — The Maintained Promise
- **File:** `godot-world-fracture/audio/score/m86/the_maintained_promise.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Arrival | Vast atmospheric strings, low brass and a restrained ancient motif | | Outer Ring traversal | Rhythmic electronic pulses with orchestral percussion | | Anchor restoration | Three variations of the First Keeper motif | | Memory projection | Emotional strings, distant choir and sparse piano | | Warden introduction | Heavy brass, percussion and distorted fi
- **Prompt:** Mysterious cinematic exploration music, the maintained promise in Outer Expanse — The Preservation Structure, glassy synth textures, low strings, slow, curious, loopable

### the_preservation_warden — The Preservation Warden
- **File:** `godot-world-fracture/audio/score/m86/the_preservation_warden.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Arrival | Vast atmospheric strings, low brass and a restrained ancient motif | | Outer Ring traversal | Rhythmic electronic pulses with orchestral percussion | | Anchor restoration | Three variations of the First Keeper motif | | Memory projection | Emotional strings, distant choir and sparse piano | | Warden introduction | Heavy brass, percussion and distorted fi
- **Prompt:** Epic cinematic boss battle music, the preservation warden in Outer Expanse — The Preservation Structure, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_central_revelation — The Central Revelation
- **File:** `godot-world-fracture/audio/score/m86/the_central_revelation.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Arrival | Vast atmospheric strings, low brass and a restrained ancient motif | | Outer Ring traversal | Rhythmic electronic pulses with orchestral percussion | | Anchor restoration | Three variations of the First Keeper motif | | Memory projection | Emotional strings, distant choir and sparse piano | | Warden introduction | Heavy brass, percussion and distorted fi
- **Prompt:** Mysterious cinematic exploration music, the central revelation in Outer Expanse — The Preservation Structure, glassy synth textures, low strings, slow, curious, loopable

## Mission 87 — The People Who Maintained the Silence

### the_settlement_that_never_sl — The Settlement That Never Slept
- **File:** `godot-world-fracture/audio/score/m87/the_settlement_that_never_sl.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Settlement reveal | Warm atmospheric strings with distant choir | | Residential investigation | Sparse piano, subtle electronic textures and gentle ambient tones | | Maintenance Quarter | Rhythmic mechanical percussion and low strings | | Assembly Hall debate | Three contrasting variations of the ancient motif | | Underground descent | Low drones, restrained pulse
- **Prompt:** Mysterious cinematic exploration music, the settlement that never slept in Outer Expanse — The Silent Settlement, glassy synth textures, low strings, slow, curious, loopable

### objective_a_enter_the_reside — Objective A: Enter the Residential Quarter
- **File:** `godot-world-fracture/audio/score/m87/objective_a_enter_the_reside.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Settlement reveal | Warm atmospheric strings with distant choir | | Residential investigation | Sparse piano, subtle electronic textures and gentle ambient tones | | Maintenance Quarter | Rhythmic mechanical percussion and low strings | | Assembly Hall debate | Three contrasting variations of the ancient motif | | Underground descent | Low drones, restrained pulse
- **Prompt:** Cinematic tension, objective a: enter the residential quarter in Outer Expanse — The Silent Settlement, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### objective_b_restore_the_asse — Objective B: Restore the Assembly Hall
- **File:** `godot-world-fracture/audio/score/m87/objective_b_restore_the_asse.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Settlement reveal | Warm atmospheric strings with distant choir | | Residential investigation | Sparse piano, subtle electronic textures and gentle ambient tones | | Maintenance Quarter | Rhythmic mechanical percussion and low strings | | Assembly Hall debate | Three contrasting variations of the ancient motif | | Underground descent | Low drones, restrained pulse
- **Prompt:** Mysterious cinematic exploration music, objective b: restore the assembly hall in Outer Expanse — The Silent Settlement, glassy synth textures, low strings, slow, curious, loopable

### objective_c_locate_the_livin — Objective C: Locate the Living Record
- **File:** `godot-world-fracture/audio/score/m87/objective_c_locate_the_livin.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Settlement reveal | Warm atmospheric strings with distant choir | | Residential investigation | Sparse piano, subtle electronic textures and gentle ambient tones | | Maintenance Quarter | Rhythmic mechanical percussion and low strings | | Assembly Hall debate | Three contrasting variations of the ancient motif | | Underground descent | Low drones, restrained pulse
- **Prompt:** Mysterious cinematic exploration music, objective c: locate the living record in Outer Expanse — The Silent Settlement, glassy synth textures, low strings, slow, curious, loopable

### the_maintainer — The Maintainer
- **File:** `godot-world-fracture/audio/score/m87/the_maintainer.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Settlement reveal | Warm atmospheric strings with distant choir | | Residential investigation | Sparse piano, subtle electronic textures and gentle ambient tones | | Maintenance Quarter | Rhythmic mechanical percussion and low strings | | Assembly Hall debate | Three contrasting variations of the ancient motif | | Underground descent | Low drones, restrained pulse
- **Prompt:** Mysterious cinematic exploration music, the maintainer in Outer Expanse — The Silent Settlement, glassy synth textures, low strings, slow, curious, loopable

### the_silent_executor — The Silent Executor
- **File:** `godot-world-fracture/audio/score/m87/the_silent_executor.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Settlement reveal | Warm atmospheric strings with distant choir | | Residential investigation | Sparse piano, subtle electronic textures and gentle ambient tones | | Maintenance Quarter | Rhythmic mechanical percussion and low strings | | Assembly Hall debate | Three contrasting variations of the ancient motif | | Underground descent | Low drones, restrained pulse
- **Prompt:** Epic cinematic boss battle music, the silent executor in Outer Expanse — The Silent Settlement, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_recovered_record — The Recovered Record
- **File:** `godot-world-fracture/audio/score/m87/the_recovered_record.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Settlement reveal | Warm atmospheric strings with distant choir | | Residential investigation | Sparse piano, subtle electronic textures and gentle ambient tones | | Maintenance Quarter | Rhythmic mechanical percussion and low strings | | Assembly Hall debate | Three contrasting variations of the ancient motif | | Underground descent | Low drones, restrained pulse
- **Prompt:** Mysterious cinematic exploration music, the recovered record in Outer Expanse — The Silent Settlement, glassy synth textures, low strings, slow, curious, loopable

## Mission 88 — The Door That Was Never Meant to Open

### the_final_approach — The Final Approach
- **File:** `godot-world-fracture/audio/score/m88/the_final_approach.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Door reveal | Monumental low brass, sustained strings and distant choir | | Sixpylon traversal | Six musical variations that gradually combine | | Gatebound combat | Driving hybrid orchestral percussion and aggressive strings | | First door response | Music drops to sparse ambient tones and isolated notes | | Threshold Guardian introduction | Full cinematic orches
- **Prompt:** Mysterious cinematic exploration music, the final approach in Outer Expanse — The Original Access Chamber, glassy synth textures, low strings, slow, curious, loopable

### the_threshold_guardian — The Threshold Guardian
- **File:** `godot-world-fracture/audio/score/m88/the_threshold_guardian.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Door reveal | Monumental low brass, sustained strings and distant choir | | Sixpylon traversal | Six musical variations that gradually combine | | Gatebound combat | Driving hybrid orchestral percussion and aggressive strings | | First door response | Music drops to sparse ambient tones and isolated notes | | Threshold Guardian introduction | Full cinematic orches
- **Prompt:** Epic cinematic boss battle music, the threshold guardian in Outer Expanse — The Original Access Chamber, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### but_not_completely — But Not Completely
- **File:** `godot-world-fracture/audio/score/m88/but_not_completely.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Door reveal | Monumental low brass, sustained strings and distant choir | | Sixpylon traversal | Six musical variations that gradually combine | | Gatebound combat | Driving hybrid orchestral percussion and aggressive strings | | First door response | Music drops to sparse ambient tones and isolated notes | | Threshold Guardian introduction | Full cinematic orches
- **Prompt:** Grand cinematic orchestral finale, but not completely in Outer Expanse — The Original Access Chamber, swelling brass and choir, wide and vast, 70 bpm, loopable

## Mission 89 — The Signal That Answered Back

### the_signal_travels — The Signal Travels
- **File:** `godot-world-fracture/audio/score/m89/the_signal_travels.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Resonance Fields reveal | Expansive orchestral strings with distant sixnote motif | | Signal tower activation | Pulsing electronic textures and rising brass | | Relay restoration | Fivenote ancient motif gradually joined by the sixth | | First voice | Restrained choir, low piano and atmospheric strings | | Second voice interruption | Sudden drop to silence followe
- **Prompt:** Mysterious cinematic exploration music, the signal travels in Outer Expanse — The Resonance Fields, glassy synth textures, low strings, slow, curious, loopable

### locate_the_first_resonance_t — Locate the First Resonance Tower
- **File:** `godot-world-fracture/audio/score/m89/locate_the_first_resonance_t.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Resonance Fields reveal | Expansive orchestral strings with distant sixnote motif | | Signal tower activation | Pulsing electronic textures and rising brass | | Relay restoration | Fivenote ancient motif gradually joined by the sixth | | First voice | Restrained choir, low piano and atmospheric strings | | Second voice interruption | Sudden drop to silence followe
- **Prompt:** Mysterious cinematic exploration music, locate the first resonance tower in Outer Expanse — The Resonance Fields, glassy synth textures, low strings, slow, curious, loopable

### restore_the_signal_array — Restore the Signal Array
- **File:** `godot-world-fracture/audio/score/m89/restore_the_signal_array.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Resonance Fields reveal | Expansive orchestral strings with distant sixnote motif | | Signal tower activation | Pulsing electronic textures and rising brass | | Relay restoration | Fivenote ancient motif gradually joined by the sixth | | First voice | Restrained choir, low piano and atmospheric strings | | Second voice interruption | Sudden drop to silence followe
- **Prompt:** Mysterious cinematic exploration music, restore the signal array in Outer Expanse — The Resonance Fields, glassy synth textures, low strings, slow, curious, loopable

### trace_the_second_transmissio — Trace the Second Transmission
- **File:** `godot-world-fracture/audio/score/m89/trace_the_second_transmissio.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Resonance Fields reveal | Expansive orchestral strings with distant sixnote motif | | Signal tower activation | Pulsing electronic textures and rising brass | | Relay restoration | Fivenote ancient motif gradually joined by the sixth | | First voice | Restrained choir, low piano and atmospheric strings | | Second voice interruption | Sudden drop to silence followe
- **Prompt:** Mysterious cinematic exploration music, trace the second transmission in Outer Expanse — The Resonance Fields, glassy synth textures, low strings, slow, curious, loopable

### two_different_warnings — Two Different Warnings
- **File:** `godot-world-fracture/audio/score/m89/two_different_warnings.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Resonance Fields reveal | Expansive orchestral strings with distant sixnote motif | | Signal tower activation | Pulsing electronic textures and rising brass | | Relay restoration | Fivenote ancient motif gradually joined by the sixth | | First voice | Restrained choir, low piano and atmospheric strings | | Second voice interruption | Sudden drop to silence followe
- **Prompt:** Dark minimal cinematic cue, two different warnings in Outer Expanse — The Resonance Fields, low drone, distant brass, near silence, slow, ominous, loopable

### the_resonance_devourer — The Resonance Devourer
- **File:** `godot-world-fracture/audio/score/m89/the_resonance_devourer.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Resonance Fields reveal | Expansive orchestral strings with distant sixnote motif | | Signal tower activation | Pulsing electronic textures and rising brass | | Relay restoration | Fivenote ancient motif gradually joined by the sixth | | First voice | Restrained choir, low piano and atmospheric strings | | Second voice interruption | Sudden drop to silence followe
- **Prompt:** Epic cinematic boss battle music, the resonance devourer in Outer Expanse — The Resonance Fields, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_signal_s_true_message — The Signal's True Message
- **File:** `godot-world-fracture/audio/score/m89/the_signal_s_true_message.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Resonance Fields reveal | Expansive orchestral strings with distant sixnote motif | | Signal tower activation | Pulsing electronic textures and rising brass | | Relay restoration | Fivenote ancient motif gradually joined by the sixth | | First voice | Restrained choir, low piano and atmospheric strings | | Second voice interruption | Sudden drop to silence followe
- **Prompt:** Mysterious cinematic exploration music, the signal's true message in Outer Expanse — The Resonance Fields, glassy synth textures, low strings, slow, curious, loopable

## Mission 90 — The Voice That Remembered

### a_memory_that_continues — A Memory That Continues
- **File:** `godot-world-fracture/audio/score/m90/a_memory_that_continues.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Archive reveal | Emotional strings, restrained choir and delicate piano | | Memory reconstruction | Layered fivenote variations with atmospheric electronic textures | | Security activation | Rhythmic percussion and sharp orchestral accents | | Witness appearance | Sparse piano and distant vocal textures | | Broken Agreement encounter | Driving hybrid orchestral ac
- **Prompt:** Mysterious cinematic exploration music, a memory that continues in Outer Expanse — The Archive of Echoes, glassy synth textures, low strings, slow, curious, loopable

### enter_the_first_memory_hall — Enter the First Memory Hall
- **File:** `godot-world-fracture/audio/score/m90/enter_the_first_memory_hall.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Archive reveal | Emotional strings, restrained choir and delicate piano | | Memory reconstruction | Layered fivenote variations with atmospheric electronic textures | | Security activation | Rhythmic percussion and sharp orchestral accents | | Witness appearance | Sparse piano and distant vocal textures | | Broken Agreement encounter | Driving hybrid orchestral ac
- **Prompt:** Cinematic tension, enter the first memory hall in Outer Expanse — The Archive of Echoes, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### reconstruct_the_sequence — Reconstruct the Sequence
- **File:** `godot-world-fracture/audio/score/m90/reconstruct_the_sequence.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Archive reveal | Emotional strings, restrained choir and delicate piano | | Memory reconstruction | Layered fivenote variations with atmospheric electronic textures | | Security activation | Rhythmic percussion and sharp orchestral accents | | Witness appearance | Sparse piano and distant vocal textures | | Broken Agreement encounter | Driving hybrid orchestral ac
- **Prompt:** Mysterious cinematic exploration music, reconstruct the sequence in Outer Expanse — The Archive of Echoes, glassy synth textures, low strings, slow, curious, loopable

### defend_the_memory_network — Defend the Memory Network
- **File:** `godot-world-fracture/audio/score/m90/defend_the_memory_network.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Archive reveal | Emotional strings, restrained choir and delicate piano | | Memory reconstruction | Layered fivenote variations with atmospheric electronic textures | | Security activation | Rhythmic percussion and sharp orchestral accents | | Witness appearance | Sparse piano and distant vocal textures | | Broken Agreement encounter | Driving hybrid orchestral ac
- **Prompt:** Driving hybrid orchestral combat music, defend the memory network in Outer Expanse — The Archive of Echoes, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_witness — The Witness
- **File:** `godot-world-fracture/audio/score/m90/the_witness.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Archive reveal | Emotional strings, restrained choir and delicate piano | | Memory reconstruction | Layered fivenote variations with atmospheric electronic textures | | Security activation | Rhythmic percussion and sharp orchestral accents | | Witness appearance | Sparse piano and distant vocal textures | | Broken Agreement encounter | Driving hybrid orchestral ac
- **Prompt:** Mysterious cinematic exploration music, the witness in Outer Expanse — The Archive of Echoes, glassy synth textures, low strings, slow, curious, loopable

### the_echo_custodian — The Echo Custodian
- **File:** `godot-world-fracture/audio/score/m90/the_echo_custodian.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Archive reveal | Emotional strings, restrained choir and delicate piano | | Memory reconstruction | Layered fivenote variations with atmospheric electronic textures | | Security activation | Rhythmic percussion and sharp orchestral accents | | Witness appearance | Sparse piano and distant vocal textures | | Broken Agreement encounter | Driving hybrid orchestral ac
- **Prompt:** Epic cinematic boss battle music, the echo custodian in Outer Expanse — The Archive of Echoes, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_final_memory — The Final Memory
- **File:** `godot-world-fracture/audio/score/m90/the_final_memory.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Archive reveal | Emotional strings, restrained choir and delicate piano | | Memory reconstruction | Layered fivenote variations with atmospheric electronic textures | | Security activation | Rhythmic percussion and sharp orchestral accents | | Witness appearance | Sparse piano and distant vocal textures | | Broken Agreement encounter | Driving hybrid orchestral ac
- **Prompt:** Mysterious cinematic exploration music, the final memory in Outer Expanse — The Archive of Echoes, glassy synth textures, low strings, slow, curious, loopable

## Mission 91 — The Chamber They Erased

### a_place_without_a_name — A Place Without a Name
- **File:** `godot-world-fracture/audio/score/m91/a_place_without_a_name.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Erased chamber reveal | Deep atmospheric strings, distant choir and restrained brass | | Outer chamber investigation | Suspenseful piano and fragmented ancient motif | | Recording network restoration | Pulsing electronic rhythms with orchestral percussion | | First voice appearance | Controlled, cold orchestral arrangement | | Second voice interruption | Abrupt mu
- **Prompt:** Mysterious cinematic exploration music, a place without a name in Outer Expanse — The First Response Chamber, glassy synth textures, low strings, slow, curious, loopable

### search_the_outer_chamber — Search the Outer Chamber
- **File:** `godot-world-fracture/audio/score/m91/search_the_outer_chamber.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Erased chamber reveal | Deep atmospheric strings, distant choir and restrained brass | | Outer chamber investigation | Suspenseful piano and fragmented ancient motif | | Recording network restoration | Pulsing electronic rhythms with orchestral percussion | | First voice appearance | Controlled, cold orchestral arrangement | | Second voice interruption | Abrupt mu
- **Prompt:** Mysterious cinematic exploration music, search the outer chamber in Outer Expanse — The First Response Chamber, glassy synth textures, low strings, slow, curious, loopable

### restore_the_recording_networ — Restore the Recording Network
- **File:** `godot-world-fracture/audio/score/m91/restore_the_recording_networ.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Erased chamber reveal | Deep atmospheric strings, distant choir and restrained brass | | Outer chamber investigation | Suspenseful piano and fragmented ancient motif | | Recording network restoration | Pulsing electronic rhythms with orchestral percussion | | First voice appearance | Controlled, cold orchestral arrangement | | Second voice interruption | Abrupt mu
- **Prompt:** Mysterious cinematic exploration music, restore the recording network in Outer Expanse — The First Response Chamber, glassy synth textures, low strings, slow, curious, loopable

### reconstruct_the_first_respon — Reconstruct the First Response
- **File:** `godot-world-fracture/audio/score/m91/reconstruct_the_first_respon.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Erased chamber reveal | Deep atmospheric strings, distant choir and restrained brass | | Outer chamber investigation | Suspenseful piano and fragmented ancient motif | | Recording network restoration | Pulsing electronic rhythms with orchestral percussion | | First voice appearance | Controlled, cold orchestral arrangement | | Second voice interruption | Abrupt mu
- **Prompt:** Mysterious cinematic exploration music, reconstruct the first response in Outer Expanse — The First Response Chamber, glassy synth textures, low strings, slow, curious, loopable

### the_first_voice_returns — The First Voice Returns
- **File:** `godot-world-fracture/audio/score/m91/the_first_voice_returns.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Erased chamber reveal | Deep atmospheric strings, distant choir and restrained brass | | Outer chamber investigation | Suspenseful piano and fragmented ancient motif | | Recording network restoration | Pulsing electronic rhythms with orchestral percussion | | First voice appearance | Controlled, cold orchestral arrangement | | Second voice interruption | Abrupt mu
- **Prompt:** Mysterious cinematic exploration music, the first voice returns in Outer Expanse — The First Response Chamber, glassy synth textures, low strings, slow, curious, loopable

### the_erasure_engine — The Erasure Engine
- **File:** `godot-world-fracture/audio/score/m91/the_erasure_engine.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Erased chamber reveal | Deep atmospheric strings, distant choir and restrained brass | | Outer chamber investigation | Suspenseful piano and fragmented ancient motif | | Recording network restoration | Pulsing electronic rhythms with orchestral percussion | | First voice appearance | Controlled, cold orchestral arrangement | | Second voice interruption | Abrupt mu
- **Prompt:** Epic cinematic boss battle music, the erasure engine in Outer Expanse — The First Response Chamber, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_original_response — The Original Response
- **File:** `godot-world-fracture/audio/score/m91/the_original_response.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Erased chamber reveal | Deep atmospheric strings, distant choir and restrained brass | | Outer chamber investigation | Suspenseful piano and fragmented ancient motif | | Recording network restoration | Pulsing electronic rhythms with orchestral percussion | | First voice appearance | Controlled, cold orchestral arrangement | | Second voice interruption | Abrupt mu
- **Prompt:** Mysterious cinematic exploration music, the original response in Outer Expanse — The First Response Chamber, glassy synth textures, low strings, slow, curious, loopable

## Mission 92 — The Unfinished Assembly

### six_empty_places — Six Empty Places
- **File:** `godot-world-fracture/audio/score/m92/six_empty_places.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Assembly reveal | Monumental strings, low brass and distant choir | | Sixstation exploration | Six variations of the ancient motif, each with a different texture | | Record restoration | Restrained piano and layered electronic pulses | | Third voice appearance | Sparse choir with an unfamiliar threenote phrase | | Arbiter introduction | Heavy brass and cinematic p
- **Prompt:** Mysterious cinematic exploration music, six empty places in Outer Expanse — The Unfinished Assembly, glassy synth textures, low strings, slow, curious, loopable

### activate_the_six_stations — Activate the Six Stations
- **File:** `godot-world-fracture/audio/score/m92/activate_the_six_stations.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Assembly reveal | Monumental strings, low brass and distant choir | | Sixstation exploration | Six variations of the ancient motif, each with a different texture | | Record restoration | Restrained piano and layered electronic pulses | | Third voice appearance | Sparse choir with an unfamiliar threenote phrase | | Arbiter introduction | Heavy brass and cinematic p
- **Prompt:** Mysterious cinematic exploration music, activate the six stations in Outer Expanse — The Unfinished Assembly, glassy synth textures, low strings, slow, curious, loopable

### recover_the_missing_records — Recover the Missing Records
- **File:** `godot-world-fracture/audio/score/m92/recover_the_missing_records.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Assembly reveal | Monumental strings, low brass and distant choir | | Sixstation exploration | Six variations of the ancient motif, each with a different texture | | Record restoration | Restrained piano and layered electronic pulses | | Third voice appearance | Sparse choir with an unfamiliar threenote phrase | | Arbiter introduction | Heavy brass and cinematic p
- **Prompt:** Mysterious cinematic exploration music, recover the missing records in Outer Expanse — The Unfinished Assembly, glassy synth textures, low strings, slow, curious, loopable

### defend_the_assembly — Defend the Assembly
- **File:** `godot-world-fracture/audio/score/m92/defend_the_assembly.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Assembly reveal | Monumental strings, low brass and distant choir | | Sixstation exploration | Six variations of the ancient motif, each with a different texture | | Record restoration | Restrained piano and layered electronic pulses | | Third voice appearance | Sparse choir with an unfamiliar threenote phrase | | Arbiter introduction | Heavy brass and cinematic p
- **Prompt:** Driving hybrid orchestral combat music, defend the assembly in Outer Expanse — The Unfinished Assembly, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_third_voice — The Third Voice
- **File:** `godot-world-fracture/audio/score/m92/the_third_voice.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Assembly reveal | Monumental strings, low brass and distant choir | | Sixstation exploration | Six variations of the ancient motif, each with a different texture | | Record restoration | Restrained piano and layered electronic pulses | | Third voice appearance | Sparse choir with an unfamiliar threenote phrase | | Arbiter introduction | Heavy brass and cinematic p
- **Prompt:** Mysterious cinematic exploration music, the third voice in Outer Expanse — The Unfinished Assembly, glassy synth textures, low strings, slow, curious, loopable

### the_assembly_arbiter — The Assembly Arbiter
- **File:** `godot-world-fracture/audio/score/m92/the_assembly_arbiter.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Assembly reveal | Monumental strings, low brass and distant choir | | Sixstation exploration | Six variations of the ancient motif, each with a different texture | | Record restoration | Restrained piano and layered electronic pulses | | Third voice appearance | Sparse choir with an unfamiliar threenote phrase | | Arbiter introduction | Heavy brass and cinematic p
- **Prompt:** Epic cinematic boss battle music, the assembly arbiter in Outer Expanse — The Unfinished Assembly, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_missing_position — The Missing Position
- **File:** `godot-world-fracture/audio/score/m92/the_missing_position.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Assembly reveal | Monumental strings, low brass and distant choir | | Sixstation exploration | Six variations of the ancient motif, each with a different texture | | Record restoration | Restrained piano and layered electronic pulses | | Third voice appearance | Sparse choir with an unfamiliar threenote phrase | | Arbiter introduction | Heavy brass and cinematic p
- **Prompt:** Mysterious cinematic exploration music, the missing position in Outer Expanse — The Unfinished Assembly, glassy synth textures, low strings, slow, curious, loopable

## Mission 93 — The Authority Between Decisions

### the_authority_remains — The Authority Remains
- **File:** `godot-world-fracture/audio/score/m93/the_authority_remains.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Complex reveal | Grand low brass, layered strings and controlled mechanical rhythm | | Security breach | Fast orchestral percussion and aggressive strings | | Archive investigation | Suspenseful piano with restrained electronic pulses | | First voice confrontation | Cold orchestral motif with deep choir | | Mandate recovery | Gradually building strings and rhythmi
- **Prompt:** Mysterious cinematic exploration music, the authority remains in Outer Expanse — Interim Authority Complex, glassy synth textures, low strings, slow, curious, loopable

### breach_the_outer_security_ne — Breach the Outer Security Network
- **File:** `godot-world-fracture/audio/score/m93/breach_the_outer_security_ne.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Complex reveal | Grand low brass, layered strings and controlled mechanical rhythm | | Security breach | Fast orchestral percussion and aggressive strings | | Archive investigation | Suspenseful piano with restrained electronic pulses | | First voice confrontation | Cold orchestral motif with deep choir | | Mandate recovery | Gradually building strings and rhythmi
- **Prompt:** Cinematic tension, breach the outer security network in Outer Expanse — Interim Authority Complex, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### enter_the_authority_archive — Enter the Authority Archive
- **File:** `godot-world-fracture/audio/score/m93/enter_the_authority_archive.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Complex reveal | Grand low brass, layered strings and controlled mechanical rhythm | | Security breach | Fast orchestral percussion and aggressive strings | | Archive investigation | Suspenseful piano with restrained electronic pulses | | First voice confrontation | Cold orchestral motif with deep choir | | Mandate recovery | Gradually building strings and rhythmi
- **Prompt:** Cinematic tension, enter the authority archive in Outer Expanse — Interim Authority Complex, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### trace_the_amendment — Trace the Amendment
- **File:** `godot-world-fracture/audio/score/m93/trace_the_amendment.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Complex reveal | Grand low brass, layered strings and controlled mechanical rhythm | | Security breach | Fast orchestral percussion and aggressive strings | | Archive investigation | Suspenseful piano with restrained electronic pulses | | First voice confrontation | Cold orchestral motif with deep choir | | Mandate recovery | Gradually building strings and rhythmi
- **Prompt:** Mysterious cinematic exploration music, trace the amendment in Outer Expanse — Interim Authority Complex, glassy synth textures, low strings, slow, curious, loopable

### the_first_voice_defends_its — The First Voice Defends Its Decision
- **File:** `godot-world-fracture/audio/score/m93/the_first_voice_defends_its.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Complex reveal | Grand low brass, layered strings and controlled mechanical rhythm | | Security breach | Fast orchestral percussion and aggressive strings | | Archive investigation | Suspenseful piano with restrained electronic pulses | | First voice confrontation | Cold orchestral motif with deep choir | | Mandate recovery | Gradually building strings and rhythmi
- **Prompt:** Mysterious cinematic exploration music, the first voice defends its decision in Outer Expanse — Interim Authority Complex, glassy synth textures, low strings, slow, curious, loopable

### the_authority_enforcer — The Authority Enforcer
- **File:** `godot-world-fracture/audio/score/m93/the_authority_enforcer.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Complex reveal | Grand low brass, layered strings and controlled mechanical rhythm | | Security breach | Fast orchestral percussion and aggressive strings | | Archive investigation | Suspenseful piano with restrained electronic pulses | | First voice confrontation | Cold orchestral motif with deep choir | | Mandate recovery | Gradually building strings and rhythmi
- **Prompt:** Epic cinematic boss battle music, the authority enforcer in Outer Expanse — Interim Authority Complex, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_hidden_authorization — The Hidden Authorization
- **File:** `godot-world-fracture/audio/score/m93/the_hidden_authorization.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Complex reveal | Grand low brass, layered strings and controlled mechanical rhythm | | Security breach | Fast orchestral percussion and aggressive strings | | Archive investigation | Suspenseful piano with restrained electronic pulses | | First voice confrontation | Cold orchestral motif with deep choir | | Mandate recovery | Gradually building strings and rhythmi
- **Prompt:** Mysterious cinematic exploration music, the hidden authorization in Outer Expanse — Interim Authority Complex, glassy synth textures, low strings, slow, curious, loopable

## Mission 94 — The Moment the System Answered

### the_observatory — The Observatory
- **File:** `godot-world-fracture/audio/score/m94/the_observatory.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Observatory reveal | Expansive strings, deep brass and atmospheric choir | | Instrument restoration | Rhythmic electronic pulses with evolving orchestral layers | | First response record | Ancient fivenote motif, followed by the sixth note | | Signal defense | Aggressive percussion and rapid strings | | Colossus introduction | Monumental cinematic brass and powerf
- **Prompt:** Mysterious cinematic exploration music, the observatory in Outer Expanse — The Response Observatory, glassy synth textures, low strings, slow, curious, loopable

### activate_three_observation_r — Activate Three Observation Rings
- **File:** `godot-world-fracture/audio/score/m94/activate_three_observation_r.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Observatory reveal | Expansive strings, deep brass and atmospheric choir | | Instrument restoration | Rhythmic electronic pulses with evolving orchestral layers | | First response record | Ancient fivenote motif, followed by the sixth note | | Signal defense | Aggressive percussion and rapid strings | | Colossus introduction | Monumental cinematic brass and powerf
- **Prompt:** Mysterious cinematic exploration music, activate three observation rings in Outer Expanse — The Response Observatory, glassy synth textures, low strings, slow, curious, loopable

### defend_the_observatory — Defend the Observatory
- **File:** `godot-world-fracture/audio/score/m94/defend_the_observatory.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Observatory reveal | Expansive strings, deep brass and atmospheric choir | | Instrument restoration | Rhythmic electronic pulses with evolving orchestral layers | | First response record | Ancient fivenote motif, followed by the sixth note | | Signal defense | Aggressive percussion and rapid strings | | Colossus introduction | Monumental cinematic brass and powerf
- **Prompt:** Driving hybrid orchestral combat music, defend the observatory in Outer Expanse — The Response Observatory, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_record — The Record
- **File:** `godot-world-fracture/audio/score/m94/the_record.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Observatory reveal | Expansive strings, deep brass and atmospheric choir | | Instrument restoration | Rhythmic electronic pulses with evolving orchestral layers | | First response record | Ancient fivenote motif, followed by the sixth note | | Signal defense | Aggressive percussion and rapid strings | | Colossus introduction | Monumental cinematic brass and powerf
- **Prompt:** Mysterious cinematic exploration music, the record in Outer Expanse — The Response Observatory, glassy synth textures, low strings, slow, curious, loopable

### the_observatory_colossus — The Observatory Colossus
- **File:** `godot-world-fracture/audio/score/m94/the_observatory_colossus.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Observatory reveal | Expansive strings, deep brass and atmospheric choir | | Instrument restoration | Rhythmic electronic pulses with evolving orchestral layers | | First response record | Ancient fivenote motif, followed by the sixth note | | Signal defense | Aggressive percussion and rapid strings | | Colossus introduction | Monumental cinematic brass and powerf
- **Prompt:** Epic cinematic boss battle music, the observatory colossus in Outer Expanse — The Response Observatory, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_moment_the_system_answer — The Moment the System Answered
- **File:** `godot-world-fracture/audio/score/m94/the_moment_the_system_answer.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Observatory reveal | Expansive strings, deep brass and atmospheric choir | | Instrument restoration | Rhythmic electronic pulses with evolving orchestral layers | | First response record | Ancient fivenote motif, followed by the sixth note | | Signal defense | Aggressive percussion and rapid strings | | Colossus introduction | Monumental cinematic brass and powerf
- **Prompt:** Mysterious cinematic exploration music, the moment the system answered in Outer Expanse — The Response Observatory, glassy synth textures, low strings, slow, curious, loopable

## Mission 95 — The Farther Reach

### a_passage_beyond_the_map — A Passage Beyond the Map
- **File:** `godot-world-fracture/audio/score/m95/a_passage_beyond_the_map.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening observatory | Expansive strings, restrained brass and the established sixthchannel motif | | Crossing the threshold | Deep orchestral pulses, distant choir and slowly evolving electronic textures | | First landing | Heavy cinematic percussion with low brass and sharp string accents | | Settlement discovery | Atmospheric piano, restrained strings and the un
- **Prompt:** Grand cinematic orchestral finale, a passage beyond the map in Outer Expanse — The Farther Reach, swelling brass and choir, wide and vast, 70 bpm, loopable

### gameplay_sequence — Gameplay Sequence
- **File:** `godot-world-fracture/audio/score/m95/gameplay_sequence.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening observatory | Expansive strings, restrained brass and the established sixthchannel motif | | Crossing the threshold | Deep orchestral pulses, distant choir and slowly evolving electronic textures | | First landing | Heavy cinematic percussion with low brass and sharp string accents | | Settlement discovery | Atmospheric piano, restrained strings and the un
- **Prompt:** Mysterious cinematic exploration music, gameplay sequence in Outer Expanse — The Farther Reach, glassy synth textures, low strings, slow, curious, loopable

### cross_the_threshold — Cross the Threshold
- **File:** `godot-world-fracture/audio/score/m95/cross_the_threshold.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening observatory | Expansive strings, restrained brass and the established sixthchannel motif | | Crossing the threshold | Deep orchestral pulses, distant choir and slowly evolving electronic textures | | First landing | Heavy cinematic percussion with low brass and sharp string accents | | Settlement discovery | Atmospheric piano, restrained strings and the un
- **Prompt:** Driving hybrid orchestral combat music, cross the threshold in Outer Expanse — The Farther Reach, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### secure_the_landing_structure — Secure the Landing Structure
- **File:** `godot-world-fracture/audio/score/m95/secure_the_landing_structure.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening observatory | Expansive strings, restrained brass and the established sixthchannel motif | | Crossing the threshold | Deep orchestral pulses, distant choir and slowly evolving electronic textures | | First landing | Heavy cinematic percussion with low brass and sharp string accents | | Settlement discovery | Atmospheric piano, restrained strings and the un
- **Prompt:** Mysterious cinematic exploration music, secure the landing structure in Outer Expanse — The Farther Reach, glassy synth textures, low strings, slow, curious, loopable

### restore_the_navigation_platf — Restore the Navigation Platform
- **File:** `godot-world-fracture/audio/score/m95/restore_the_navigation_platf.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening observatory | Expansive strings, restrained brass and the established sixthchannel motif | | Crossing the threshold | Deep orchestral pulses, distant choir and slowly evolving electronic textures | | First landing | Heavy cinematic percussion with low brass and sharp string accents | | Settlement discovery | Atmospheric piano, restrained strings and the un
- **Prompt:** Mysterious cinematic exploration music, restore the navigation platform in Outer Expanse — The Farther Reach, glassy synth textures, low strings, slow, curious, loopable

### discover_the_silent_settleme — Discover the Silent Settlement
- **File:** `godot-world-fracture/audio/score/m95/discover_the_silent_settleme.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening observatory | Expansive strings, restrained brass and the established sixthchannel motif | | Crossing the threshold | Deep orchestral pulses, distant choir and slowly evolving electronic textures | | First landing | Heavy cinematic percussion with low brass and sharp string accents | | Settlement discovery | Atmospheric piano, restrained strings and the un
- **Prompt:** Mysterious cinematic exploration music, discover the silent settlement in Outer Expanse — The Farther Reach, glassy synth textures, low strings, slow, curious, loopable

### the_reach_sentinel_prime — The Reach Sentinel Prime
- **File:** `godot-world-fracture/audio/score/m95/the_reach_sentinel_prime.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening observatory | Expansive strings, restrained brass and the established sixthchannel motif | | Crossing the threshold | Deep orchestral pulses, distant choir and slowly evolving electronic textures | | First landing | Heavy cinematic percussion with low brass and sharp string accents | | Settlement discovery | Atmospheric piano, restrained strings and the un
- **Prompt:** Epic cinematic boss battle music, the reach sentinel prime in Outer Expanse — The Farther Reach, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_people_who_refused — The People Who Refused
- **File:** `godot-world-fracture/audio/score/m95/the_people_who_refused.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening observatory | Expansive strings, restrained brass and the established sixthchannel motif | | Crossing the threshold | Deep orchestral pulses, distant choir and slowly evolving electronic textures | | First landing | Heavy cinematic percussion with low brass and sharp string accents | | Settlement discovery | Atmospheric piano, restrained strings and the un
- **Prompt:** Dark minimal cinematic cue, the people who refused in Outer Expanse — The Farther Reach, low drone, distant brass, near silence, slow, ominous, loopable

## Mission 96 — The Silent Meridian

### the_meridian_wakes — The Meridian Wakes
- **File:** `godot-world-fracture/audio/score/m96/the_meridian_wakes.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening approach | Slow orchestral strings with distant metallic percussion | | Security infiltration | Restrained rhythmic pulses and quiet, tense electronic textures | | Isolation records | Minimal piano and layered choir, with the fivenote motif in a distant register | | Archive lockdown | Fast orchestral percussion, urgent strings and brass accents | | Custodi
- **Prompt:** Mysterious cinematic exploration music, the meridian wakes in The Farther Reach — Silent Meridian, glassy synth textures, low strings, slow, curious, loopable

### gameplay_sequence — Gameplay Sequence
- **File:** `godot-world-fracture/audio/score/m96/gameplay_sequence.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening approach | Slow orchestral strings with distant metallic percussion | | Security infiltration | Restrained rhythmic pulses and quiet, tense electronic textures | | Isolation records | Minimal piano and layered choir, with the fivenote motif in a distant register | | Archive lockdown | Fast orchestral percussion, urgent strings and brass accents | | Custodi
- **Prompt:** Mysterious cinematic exploration music, gameplay sequence in The Farther Reach — Silent Meridian, glassy synth textures, low strings, slow, curious, loopable

### enter_the_meridian — Enter the Meridian
- **File:** `godot-world-fracture/audio/score/m96/enter_the_meridian.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening approach | Slow orchestral strings with distant metallic percussion | | Security infiltration | Restrained rhythmic pulses and quiet, tense electronic textures | | Isolation records | Minimal piano and layered choir, with the fivenote motif in a distant register | | Archive lockdown | Fast orchestral percussion, urgent strings and brass accents | | Custodi
- **Prompt:** Cinematic tension, enter the meridian in The Farther Reach — Silent Meridian, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### find_the_isolation_records — Find the Isolation Records
- **File:** `godot-world-fracture/audio/score/m96/find_the_isolation_records.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening approach | Slow orchestral strings with distant metallic percussion | | Security infiltration | Restrained rhythmic pulses and quiet, tense electronic textures | | Isolation records | Minimal piano and layered choir, with the fivenote motif in a distant register | | Archive lockdown | Fast orchestral percussion, urgent strings and brass accents | | Custodi
- **Prompt:** Mysterious cinematic exploration music, find the isolation records in The Farther Reach — Silent Meridian, glassy synth textures, low strings, slow, curious, loopable

### restore_the_central_archive — Restore the Central Archive
- **File:** `godot-world-fracture/audio/score/m96/restore_the_central_archive.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening approach | Slow orchestral strings with distant metallic percussion | | Security infiltration | Restrained rhythmic pulses and quiet, tense electronic textures | | Isolation records | Minimal piano and layered choir, with the fivenote motif in a distant register | | Archive lockdown | Fast orchestral percussion, urgent strings and brass accents | | Custodi
- **Prompt:** Mysterious cinematic exploration music, restore the central archive in The Farther Reach — Silent Meridian, glassy synth textures, low strings, slow, curious, loopable

### defend_the_archive — Defend the Archive
- **File:** `godot-world-fracture/audio/score/m96/defend_the_archive.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening approach | Slow orchestral strings with distant metallic percussion | | Security infiltration | Restrained rhythmic pulses and quiet, tense electronic textures | | Isolation records | Minimal piano and layered choir, with the fivenote motif in a distant register | | Archive lockdown | Fast orchestral percussion, urgent strings and brass accents | | Custodi
- **Prompt:** Driving hybrid orchestral combat music, defend the archive in The Farther Reach — Silent Meridian, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_meridian_custodian — The Meridian Custodian
- **File:** `godot-world-fracture/audio/score/m96/the_meridian_custodian.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening approach | Slow orchestral strings with distant metallic percussion | | Security infiltration | Restrained rhythmic pulses and quiet, tense electronic textures | | Isolation records | Minimal piano and layered choir, with the fivenote motif in a distant register | | Archive lockdown | Fast orchestral percussion, urgent strings and brass accents | | Custodi
- **Prompt:** Epic cinematic boss battle music, the meridian custodian in The Farther Reach — Silent Meridian, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_missing_vote — The Missing Vote
- **File:** `godot-world-fracture/audio/score/m96/the_missing_vote.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening approach | Slow orchestral strings with distant metallic percussion | | Security infiltration | Restrained rhythmic pulses and quiet, tense electronic textures | | Isolation records | Minimal piano and layered choir, with the fivenote motif in a distant register | | Archive lockdown | Fast orchestral percussion, urgent strings and brass accents | | Custodi
- **Prompt:** Mysterious cinematic exploration music, the missing vote in The Farther Reach — Silent Meridian, glassy synth textures, low strings, slow, curious, loopable

## Mission 97 — The Unanswered Shore

### the_shore_beyond_silence — The Shore Beyond Silence
- **File:** `godot-world-fracture/audio/score/m97/the_shore_beyond_silence.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening voyage | Broad orchestral strings, distant choir and a restrained sixthchannel pulse | | Landing and camp defense | Driving cinematic percussion, aggressive brass and rapid string ostinatos | | Transmission tower discovery | Sparse piano, low strings and the ancient fivenote motif | | Expedition log investigation | Suspenseful electronic textures beneath r
- **Prompt:** Dark minimal cinematic cue, the shore beyond silence in The Farther Reach — The Unanswered Shore, low drone, distant brass, near silence, slow, ominous, loopable

### gameplay_sequence — Gameplay Sequence
- **File:** `godot-world-fracture/audio/score/m97/gameplay_sequence.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening voyage | Broad orchestral strings, distant choir and a restrained sixthchannel pulse | | Landing and camp defense | Driving cinematic percussion, aggressive brass and rapid string ostinatos | | Transmission tower discovery | Sparse piano, low strings and the ancient fivenote motif | | Expedition log investigation | Suspenseful electronic textures beneath r
- **Prompt:** Mysterious cinematic exploration music, gameplay sequence in The Farther Reach — The Unanswered Shore, glassy synth textures, low strings, slow, curious, loopable

### establish_a_forward_position — Establish a Forward Position
- **File:** `godot-world-fracture/audio/score/m97/establish_a_forward_position.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening voyage | Broad orchestral strings, distant choir and a restrained sixthchannel pulse | | Landing and camp defense | Driving cinematic percussion, aggressive brass and rapid string ostinatos | | Transmission tower discovery | Sparse piano, low strings and the ancient fivenote motif | | Expedition log investigation | Suspenseful electronic textures beneath r
- **Prompt:** Mysterious cinematic exploration music, establish a forward position in The Farther Reach — The Unanswered Shore, glassy synth textures, low strings, slow, curious, loopable

### locate_the_first_transmissio — Locate the First Transmission Tower
- **File:** `godot-world-fracture/audio/score/m97/locate_the_first_transmissio.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening voyage | Broad orchestral strings, distant choir and a restrained sixthchannel pulse | | Landing and camp defense | Driving cinematic percussion, aggressive brass and rapid string ostinatos | | Transmission tower discovery | Sparse piano, low strings and the ancient fivenote motif | | Expedition log investigation | Suspenseful electronic textures beneath r
- **Prompt:** Mysterious cinematic exploration music, locate the first transmission tower in The Farther Reach — The Unanswered Shore, glassy synth textures, low strings, slow, curious, loopable

### recover_the_expedition_logs — Recover the Expedition Logs
- **File:** `godot-world-fracture/audio/score/m97/recover_the_expedition_logs.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening voyage | Broad orchestral strings, distant choir and a restrained sixthchannel pulse | | Landing and camp defense | Driving cinematic percussion, aggressive brass and rapid string ostinatos | | Transmission tower discovery | Sparse piano, low strings and the ancient fivenote motif | | Expedition log investigation | Suspenseful electronic textures beneath r
- **Prompt:** Mysterious cinematic exploration music, recover the expedition logs in The Farther Reach — The Unanswered Shore, glassy synth textures, low strings, slow, curious, loopable

### enter_the_buried_structure — Enter the Buried Structure
- **File:** `godot-world-fracture/audio/score/m97/enter_the_buried_structure.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening voyage | Broad orchestral strings, distant choir and a restrained sixthchannel pulse | | Landing and camp defense | Driving cinematic percussion, aggressive brass and rapid string ostinatos | | Transmission tower discovery | Sparse piano, low strings and the ancient fivenote motif | | Expedition log investigation | Suspenseful electronic textures beneath r
- **Prompt:** Cinematic tension, enter the buried structure in The Farther Reach — The Unanswered Shore, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### the_shoreline_executor — The Shoreline Executor
- **File:** `godot-world-fracture/audio/score/m97/the_shoreline_executor.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Opening voyage | Broad orchestral strings, distant choir and a restrained sixthchannel pulse | | Landing and camp defense | Driving cinematic percussion, aggressive brass and rapid string ostinatos | | Transmission tower discovery | Sparse piano, low strings and the ancient fivenote motif | | Expedition log investigation | Suspenseful electronic textures beneath r
- **Prompt:** Epic cinematic boss battle music, the shoreline executor in The Farther Reach — The Unanswered Shore, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_transmission_that_was_re — The Transmission that Was Rejected
- **File:** `godot-world-fracture/audio/score/m97/the_transmission_that_was_re.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Opening voyage | Broad orchestral strings, distant choir and a restrained sixthchannel pulse | | Landing and camp defense | Driving cinematic percussion, aggressive brass and rapid string ostinatos | | Transmission tower discovery | Sparse piano, low strings and the ancient fivenote motif | | Expedition log investigation | Suspenseful electronic textures beneath r
- **Prompt:** Mysterious cinematic exploration music, the transmission that was rejected in The Farther Reach — The Unanswered Shore, glassy synth textures, low strings, slow, curious, loopable

## Mission 98 — The Archive of First Contact

### the_library_beyond_time — The Library Beyond Time
- **File:** `godot-world-fracture/audio/score/m98/the_library_beyond_time.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Archive approach | Expansive strings, restrained brass and a slowly developing ancient motif | | Entering the archive | Ethereal choir, low orchestral drones and delicate electronic textures | | Firstcontact reconstruction | Piano and layered strings with subtle fivenote variations | | Archive purge | Urgent orchestral percussion and aggressive string ostinatos | 
- **Prompt:** Grand cinematic orchestral finale, the library beyond time in The Farther Reach — Archive of First Contact, swelling brass and choir, wide and vast, 70 bpm, loopable

### gameplay_sequence — Gameplay Sequence
- **File:** `godot-world-fracture/audio/score/m98/gameplay_sequence.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Archive approach | Expansive strings, restrained brass and a slowly developing ancient motif | | Entering the archive | Ethereal choir, low orchestral drones and delicate electronic textures | | Firstcontact reconstruction | Piano and layered strings with subtle fivenote variations | | Archive purge | Urgent orchestral percussion and aggressive string ostinatos | 
- **Prompt:** Mysterious cinematic exploration music, gameplay sequence in The Farther Reach — Archive of First Contact, glassy synth textures, low strings, slow, curious, loopable

### enter_the_central_archive — Enter the Central Archive
- **File:** `godot-world-fracture/audio/score/m98/enter_the_central_archive.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Archive approach | Expansive strings, restrained brass and a slowly developing ancient motif | | Entering the archive | Ethereal choir, low orchestral drones and delicate electronic textures | | Firstcontact reconstruction | Piano and layered strings with subtle fivenote variations | | Archive purge | Urgent orchestral percussion and aggressive string ostinatos | 
- **Prompt:** Cinematic tension, enter the central archive in The Farther Reach — Archive of First Contact, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### reconstruct_the_first_contac — Reconstruct the First-contact Sequence
- **File:** `godot-world-fracture/audio/score/m98/reconstruct_the_first_contac.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Archive approach | Expansive strings, restrained brass and a slowly developing ancient motif | | Entering the archive | Ethereal choir, low orchestral drones and delicate electronic textures | | Firstcontact reconstruction | Piano and layered strings with subtle fivenote variations | | Archive purge | Urgent orchestral percussion and aggressive string ostinatos | 
- **Prompt:** Mysterious cinematic exploration music, reconstruct the first-contact sequence in The Farther Reach — Archive of First Contact, glassy synth textures, low strings, slow, curious, loopable

### open_the_restricted_record_c — Open the Restricted Record Chamber
- **File:** `godot-world-fracture/audio/score/m98/open_the_restricted_record_c.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Archive approach | Expansive strings, restrained brass and a slowly developing ancient motif | | Entering the archive | Ethereal choir, low orchestral drones and delicate electronic textures | | Firstcontact reconstruction | Piano and layered strings with subtle fivenote variations | | Archive purge | Urgent orchestral percussion and aggressive string ostinatos | 
- **Prompt:** Mysterious cinematic exploration music, open the restricted record chamber in The Farther Reach — Archive of First Contact, glassy synth textures, low strings, slow, curious, loopable

### protect_the_original_record — Protect the Original Record
- **File:** `godot-world-fracture/audio/score/m98/protect_the_original_record.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Archive approach | Expansive strings, restrained brass and a slowly developing ancient motif | | Entering the archive | Ethereal choir, low orchestral drones and delicate electronic textures | | Firstcontact reconstruction | Piano and layered strings with subtle fivenote variations | | Archive purge | Urgent orchestral percussion and aggressive string ostinatos | 
- **Prompt:** Driving hybrid orchestral combat music, protect the original record in The Farther Reach — Archive of First Contact, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_first_contact_warden — The First Contact Warden
- **File:** `godot-world-fracture/audio/score/m98/the_first_contact_warden.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Archive approach | Expansive strings, restrained brass and a slowly developing ancient motif | | Entering the archive | Ethereal choir, low orchestral drones and delicate electronic textures | | Firstcontact reconstruction | Piano and layered strings with subtle fivenote variations | | Archive purge | Urgent orchestral percussion and aggressive string ostinatos | 
- **Prompt:** Epic cinematic boss battle music, the first contact warden in The Farther Reach — Archive of First Contact, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_first_response — The First Response
- **File:** `godot-world-fracture/audio/score/m98/the_first_response.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Archive approach | Expansive strings, restrained brass and a slowly developing ancient motif | | Entering the archive | Ethereal choir, low orchestral drones and delicate electronic textures | | Firstcontact reconstruction | Piano and layered strings with subtle fivenote variations | | Archive purge | Urgent orchestral percussion and aggressive string ostinatos | 
- **Prompt:** Mysterious cinematic exploration music, the first response in The Farther Reach — Archive of First Contact, glassy synth textures, low strings, slow, curious, loopable

## Mission 99 — The Witness Gallery

### the_people_who_saw_it — The People Who Saw It
- **File:** `godot-world-fracture/audio/score/m99/the_people_who_saw_it.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Gallery entrance | Delicate strings, atmospheric piano and distant choir | | Witness chamber activation | Fivenote ancient motif, subtly altered for each witness | | Altered memory discovery | Suspenseful low strings and restrained electronic pulses | | Gallery combat | Fast orchestral percussion and sharp string accents | | Memory Tribunal introduction | Layered 
- **Prompt:** Mysterious cinematic exploration music, the people who saw it in The Farther Reach — Witness Gallery, glassy synth textures, low strings, slow, curious, loopable

### gameplay_sequence — Gameplay Sequence
- **File:** `godot-world-fracture/audio/score/m99/gameplay_sequence.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Gallery entrance | Delicate strings, atmospheric piano and distant choir | | Witness chamber activation | Fivenote ancient motif, subtly altered for each witness | | Altered memory discovery | Suspenseful low strings and restrained electronic pulses | | Gallery combat | Fast orchestral percussion and sharp string accents | | Memory Tribunal introduction | Layered 
- **Prompt:** Mysterious cinematic exploration music, gameplay sequence in The Farther Reach — Witness Gallery, glassy synth textures, low strings, slow, curious, loopable

### activate_the_witness_chamber — Activate the Witness Chambers
- **File:** `godot-world-fracture/audio/score/m99/activate_the_witness_chamber.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Gallery entrance | Delicate strings, atmospheric piano and distant choir | | Witness chamber activation | Fivenote ancient motif, subtly altered for each witness | | Altered memory discovery | Suspenseful low strings and restrained electronic pulses | | Gallery combat | Fast orchestral percussion and sharp string accents | | Memory Tribunal introduction | Layered 
- **Prompt:** Mysterious cinematic exploration music, activate the witness chambers in The Farther Reach — Witness Gallery, glassy synth textures, low strings, slow, curious, loopable

### follow_the_altered_records — Follow the Altered Records
- **File:** `godot-world-fracture/audio/score/m99/follow_the_altered_records.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Gallery entrance | Delicate strings, atmospheric piano and distant choir | | Witness chamber activation | Fivenote ancient motif, subtly altered for each witness | | Altered memory discovery | Suspenseful low strings and restrained electronic pulses | | Gallery combat | Fast orchestral percussion and sharp string accents | | Memory Tribunal introduction | Layered 
- **Prompt:** Cinematic tension, follow the altered records in The Farther Reach — Witness Gallery, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### reach_the_central_gallery — Reach the Central Gallery
- **File:** `godot-world-fracture/audio/score/m99/reach_the_central_gallery.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Gallery entrance | Delicate strings, atmospheric piano and distant choir | | Witness chamber activation | Fivenote ancient motif, subtly altered for each witness | | Altered memory discovery | Suspenseful low strings and restrained electronic pulses | | Gallery combat | Fast orchestral percussion and sharp string accents | | Memory Tribunal introduction | Layered 
- **Prompt:** Cinematic tension, reach the central gallery in The Farther Reach — Witness Gallery, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### reconstruct_the_disagreement — Reconstruct the Disagreement
- **File:** `godot-world-fracture/audio/score/m99/reconstruct_the_disagreement.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Gallery entrance | Delicate strings, atmospheric piano and distant choir | | Witness chamber activation | Fivenote ancient motif, subtly altered for each witness | | Altered memory discovery | Suspenseful low strings and restrained electronic pulses | | Gallery combat | Fast orchestral percussion and sharp string accents | | Memory Tribunal introduction | Layered 
- **Prompt:** Mysterious cinematic exploration music, reconstruct the disagreement in The Farther Reach — Witness Gallery, glassy synth textures, low strings, slow, curious, loopable

### the_memory_tribunal — The Memory Tribunal
- **File:** `godot-world-fracture/audio/score/m99/the_memory_tribunal.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** | Scene | Music direction | ||| | Gallery entrance | Delicate strings, atmospheric piano and distant choir | | Witness chamber activation | Fivenote ancient motif, subtly altered for each witness | | Altered memory discovery | Suspenseful low strings and restrained electronic pulses | | Gallery combat | Fast orchestral percussion and sharp string accents | | Memory Tribunal introduction | Layered 
- **Prompt:** Epic cinematic boss battle music, the memory tribunal in The Farther Reach — Witness Gallery, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_disagreement_was_never_r — The Disagreement Was Never Resolved
- **File:** `godot-world-fracture/audio/score/m99/the_disagreement_was_never_r.ogg`
- **Direction (your script):** | Scene | Music direction | ||| | Gallery entrance | Delicate strings, atmospheric piano and distant choir | | Witness chamber activation | Fivenote ancient motif, subtly altered for each witness | | Altered memory discovery | Suspenseful low strings and restrained electronic pulses | | Gallery combat | Fast orchestral percussion and sharp string accents | | Memory Tribunal introduction | Layered 
- **Prompt:** Mysterious cinematic exploration music, the disagreement was never resolved in The Farther Reach — Witness Gallery, glassy synth textures, low strings, slow, curious, loopable

## Mission 159 — The Seventh Horizon

### the_seventh_horizon_159 — The Seventh Horizon
- **File:** `godot-world-fracture/audio/score/m159/the_seventh_horizon_159.ogg`
- **Direction (your script):** The Seventh Horizon
- **Prompt:** Mysterious cinematic exploration music, the seventh horizon in The Seventh Horizon, glassy synth textures, low strings, slow, curious, loopable

### enter_the_seventh_horizon_159 — Enter the Seventh Horizon
- **File:** `godot-world-fracture/audio/score/m159/enter_the_seventh_horizon_159.ogg`
- **Direction (your script):** Enter the Seventh Horizon
- **Prompt:** Cinematic tension, enter the seventh horizon in The Seventh Horizon, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### enter_the_seventh_horizon_co_159 — Enter the Seventh Horizon — Combat
- **File:** `godot-world-fracture/audio/score/m159/enter_the_seventh_horizon_co_159.ogg`
- **Direction (your script):** Enter the Seventh Horizon — Combat
- **Prompt:** Driving hybrid orchestral combat music, enter the seventh horizon — combat in The Seventh Horizon, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### recover_the_original_observa_159 — Recover the original observation records
- **File:** `godot-world-fracture/audio/score/m159/recover_the_original_observa_159.ogg`
- **Direction (your script):** Recover the original observation records
- **Prompt:** Mysterious cinematic exploration music, recover the original observation records in The Seventh Horizon, glassy synth textures, low strings, slow, curious, loopable

### recover_the_seventh_observat_159 — Recover the Seventh Observation Record
- **File:** `godot-world-fracture/audio/score/m159/recover_the_seventh_observat_159.ogg`
- **Direction (your script):** Recover the Seventh Observation Record
- **Prompt:** Mysterious cinematic exploration music, recover the seventh observation record in The Seventh Horizon, glassy synth textures, low strings, slow, curious, loopable

### defend_the_seventh_archive_159 — Defend the Seventh Archive
- **File:** `godot-world-fracture/audio/score/m159/defend_the_seventh_archive_159.ogg`
- **Direction (your script):** Defend the Seventh Archive
- **Prompt:** Driving hybrid orchestral combat music, defend the seventh archive in The Seventh Horizon, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_horizon_interpreter_159 — The Horizon Interpreter
- **File:** `godot-world-fracture/audio/score/m159/the_horizon_interpreter_159.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Horizon Interpreter
- **Prompt:** Epic cinematic boss battle music, the horizon interpreter in The Seventh Horizon, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### hear_the_original_seventh_ob_159 — Hear the Original Seventh Observer
- **File:** `godot-world-fracture/audio/score/m159/hear_the_original_seventh_ob_159.ogg`
- **Direction (your script):** Hear the Original Seventh Observer
- **Prompt:** Mysterious cinematic exploration music, hear the original seventh observer in The Seventh Horizon, glassy synth textures, low strings, slow, curious, loopable

### the_seventh_horizon_aftermat_159 — The Seventh Horizon: Aftermath
- **File:** `godot-world-fracture/audio/score/m159/the_seventh_horizon_aftermat_159.ogg`
- **Direction (your script):** The Seventh Horizon: Aftermath
- **Prompt:** Restrained emotional cinematic underscore, the seventh horizon: aftermath in The Seventh Horizon, soft strings and piano, slow, loopable

## Mission 160 — Beneath the Boundary

### beneath_the_boundary_160 — Beneath the Boundary
- **File:** `godot-world-fracture/audio/score/m160/beneath_the_boundary_160.ogg`
- **Direction (your script):** Beneath the Boundary
- **Prompt:** Mysterious cinematic exploration music, beneath the boundary in Beneath the Boundary, glassy synth textures, low strings, slow, curious, loopable

### descend_into_the_foundation_160 — Descend into the Foundation
- **File:** `godot-world-fracture/audio/score/m160/descend_into_the_foundation_160.ogg`
- **Direction (your script):** Descend into the Foundation
- **Prompt:** Cinematic tension, descend into the foundation in Beneath the Boundary, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### investigate_the_forgotten_di_160 — Investigate the Forgotten District
- **File:** `godot-world-fracture/audio/score/m160/investigate_the_forgotten_di_160.ogg`
- **Direction (your script):** Investigate the Forgotten District
- **Prompt:** Mysterious cinematic exploration music, investigate the forgotten district in Beneath the Boundary, glassy synth textures, low strings, slow, curious, loopable

### restore_the_personnel_archiv_160 — Restore the Personnel Archive
- **File:** `godot-world-fracture/audio/score/m160/restore_the_personnel_archiv_160.ogg`
- **Direction (your script):** Restore the Personnel Archive
- **Prompt:** Mysterious cinematic exploration music, restore the personnel archive in Beneath the Boundary, glassy synth textures, low strings, slow, curious, loopable

### restore_the_personnel_archiv_b_160 — Restore the Personnel Archive — Combat
- **File:** `godot-world-fracture/audio/score/m160/restore_the_personnel_archiv_b_160.ogg`
- **Direction (your script):** Restore the Personnel Archive — Combat
- **Prompt:** Driving hybrid orchestral combat music, restore the personnel archive — combat in Beneath the Boundary, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### rescue_the_foundation_surviv_160 — Rescue the Foundation Survivors
- **File:** `godot-world-fracture/audio/score/m160/rescue_the_foundation_surviv_160.ogg`
- **Direction (your script):** Rescue the Foundation Survivors
- **Prompt:** Mysterious cinematic exploration music, rescue the foundation survivors in Beneath the Boundary, glassy synth textures, low strings, slow, curious, loopable

### investigate_the_foundation_s_160 — Investigate the Foundation's Core
- **File:** `godot-world-fracture/audio/score/m160/investigate_the_foundation_s_160.ogg`
- **Direction (your script):** Investigate the Foundation's Core
- **Prompt:** Mysterious cinematic exploration music, investigate the foundation's core in Beneath the Boundary, glassy synth textures, low strings, slow, curious, loopable

### the_foundation_sovereign_160 — The Foundation Sovereign
- **File:** `godot-world-fracture/audio/score/m160/the_foundation_sovereign_160.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Foundation Sovereign
- **Prompt:** Epic cinematic boss battle music, the foundation sovereign in Beneath the Boundary, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### enter_the_original_connectio_160 — Enter the Original Connection Chamber
- **File:** `godot-world-fracture/audio/score/m160/enter_the_original_connectio_160.ogg`
- **Direction (your script):** Enter the Original Connection Chamber
- **Prompt:** Cinematic tension, enter the original connection chamber in Beneath the Boundary, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### beneath_the_boundary_afterma_160 — Beneath the Boundary: Aftermath
- **File:** `godot-world-fracture/audio/score/m160/beneath_the_boundary_afterma_160.ogg`
- **Direction (your script):** Beneath the Boundary: Aftermath
- **Prompt:** Restrained emotional cinematic underscore, beneath the boundary: aftermath in Beneath the Boundary, soft strings and piano, slow, loopable

## Mission 161 — The First Custody

### the_first_custody_161 — The First Custody
- **File:** `godot-world-fracture/audio/score/m161/the_first_custody_161.ogg`
- **Direction (your script):** The First Custody
- **Prompt:** Mysterious cinematic exploration music, the first custody in The First Custody, glassy synth textures, low strings, slow, curious, loopable

### enter_the_first_custody_161 — Enter the First Custody
- **File:** `godot-world-fracture/audio/score/m161/enter_the_first_custody_161.ogg`
- **Direction (your script):** Enter the First Custody
- **Prompt:** Cinematic tension, enter the first custody in The First Custody, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### recover_the_first_six_testim_161 — Recover the First Six Testimonies
- **File:** `godot-world-fracture/audio/score/m161/recover_the_first_six_testim_161.ogg`
- **Direction (your script):** Recover the First Six Testimonies
- **Prompt:** Mysterious cinematic exploration music, recover the first six testimonies in The First Custody, glassy synth textures, low strings, slow, curious, loopable

### reconstruct_the_original_dec_161 — Reconstruct the Original Decision
- **File:** `godot-world-fracture/audio/score/m161/reconstruct_the_original_dec_161.ogg`
- **Direction (your script):** Reconstruct the Original Decision
- **Prompt:** Mysterious cinematic exploration music, reconstruct the original decision in The First Custody, glassy synth textures, low strings, slow, curious, loopable

### discover_the_first_custodian_161 — Discover the First Custodian's Last Order
- **File:** `godot-world-fracture/audio/score/m161/discover_the_first_custodian_161.ogg`
- **Direction (your script):** Discover the First Custodian's Last Order
- **Prompt:** Mysterious cinematic exploration music, discover the first custodian's last order in The First Custody, glassy synth textures, low strings, slow, curious, loopable

### defend_the_original_archive_161 — Defend the Original Archive
- **File:** `godot-world-fracture/audio/score/m161/defend_the_original_archive_161.ogg`
- **Direction (your script):** Defend the Original Archive
- **Prompt:** Driving hybrid orchestral combat music, defend the original archive in The First Custody, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_first_custodian_161 — The First Custodian
- **File:** `godot-world-fracture/audio/score/m161/the_first_custodian_161.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The First Custodian
- **Prompt:** Epic cinematic boss battle music, the first custodian in The First Custody, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### open_the_seventh_record_161 — Open the Seventh Record
- **File:** `godot-world-fracture/audio/score/m161/open_the_seventh_record_161.ogg`
- **Direction (your script):** Open the Seventh Record
- **Prompt:** Mysterious cinematic exploration music, open the seventh record in The First Custody, glassy synth textures, low strings, slow, curious, loopable

### the_first_custody_aftermath_161 — The First Custody: Aftermath
- **File:** `godot-world-fracture/audio/score/m161/the_first_custody_aftermath_161.ogg`
- **Direction (your script):** The First Custody: Aftermath
- **Prompt:** Restrained emotional cinematic underscore, the first custody: aftermath in The First Custody, soft strings and piano, slow, loopable

## Mission 162 — The One Who Remained

### the_one_who_remained_162 — The One Who Remained
- **File:** `godot-world-fracture/audio/score/m162/the_one_who_remained_162.ogg`
- **Direction (your script):** The One Who Remained
- **Prompt:** Mysterious cinematic exploration music, the one who remained in The One Who Remained, glassy synth textures, low strings, slow, curious, loopable

### reach_the_lower_connection_c_162 — Reach the Lower Connection Chamber
- **File:** `godot-world-fracture/audio/score/m162/reach_the_lower_connection_c_162.ogg`
- **Direction (your script):** Reach the Lower Connection Chamber
- **Prompt:** Cinematic tension, reach the lower connection chamber in The One Who Remained, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### restore_the_lower_preservati_162 — Restore the Lower Preservation System
- **File:** `godot-world-fracture/audio/score/m162/restore_the_lower_preservati_162.ogg`
- **Direction (your script):** Restore the Lower Preservation System
- **Prompt:** Mysterious cinematic exploration music, restore the lower preservation system in The One Who Remained, glassy synth textures, low strings, slow, curious, loopable

### investigate_the_unregistered_162 — Investigate the Unregistered Survivor
- **File:** `godot-world-fracture/audio/score/m162/investigate_the_unregistered_162.ogg`
- **Direction (your script):** Investigate the Unregistered Survivor
- **Prompt:** Mysterious cinematic exploration music, investigate the unregistered survivor in The One Who Remained, glassy synth textures, low strings, slow, curious, loopable

### recover_the_missing_custodia_162 — Recover the Missing Custodian's Route
- **File:** `godot-world-fracture/audio/score/m162/recover_the_missing_custodia_162.ogg`
- **Direction (your script):** Recover the Missing Custodian's Route
- **Prompt:** Mysterious cinematic exploration music, recover the missing custodian's route in The One Who Remained, glassy synth textures, low strings, slow, curious, loopable

### cross_the_null_passage_162 — Cross the Null Passage
- **File:** `godot-world-fracture/audio/score/m162/cross_the_null_passage_162.ogg`
- **Direction (your script):** Cross the Null Passage
- **Prompt:** Cinematic tension, cross the null passage in The One Who Remained, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### confront_the_preservation_gu_162 — Confront the Preservation Guardian
- **File:** `godot-world-fracture/audio/score/m162/confront_the_preservation_gu_162.ogg`
- **Direction (your script):** Confront the Preservation Guardian
- **Prompt:** Driving hybrid orchestral combat music, confront the preservation guardian in The One Who Remained, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### preservation_guardian_162 — Preservation Guardian
- **File:** `godot-world-fracture/audio/score/m162/preservation_guardian_162.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** Preservation Guardian
- **Prompt:** Epic cinematic boss battle music, preservation guardian in The One Who Remained, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### meet_the_last_custodian_162 — Meet the Last Custodian
- **File:** `godot-world-fracture/audio/score/m162/meet_the_last_custodian_162.ogg`
- **Direction (your script):** Meet the Last Custodian
- **Prompt:** Mysterious cinematic exploration music, meet the last custodian in The One Who Remained, glassy synth textures, low strings, slow, curious, loopable

### recover_serin_s_final_testim_162 — Recover Serin's Final Testimony
- **File:** `godot-world-fracture/audio/score/m162/recover_serin_s_final_testim_162.ogg`
- **Direction (your script):** Recover Serin's Final Testimony
- **Prompt:** Mysterious cinematic exploration music, recover serin's final testimony in The One Who Remained, glassy synth textures, low strings, slow, curious, loopable

### the_one_who_remained_afterma_162 — The One Who Remained: Aftermath
- **File:** `godot-world-fracture/audio/score/m162/the_one_who_remained_afterma_162.ogg`
- **Direction (your script):** The One Who Remained: Aftermath
- **Prompt:** Restrained emotional cinematic underscore, the one who remained: aftermath in The One Who Remained, soft strings and piano, slow, loopable

## Mission 163 — The Archive of the Living

### the_archive_of_the_living_163 — The Archive of the Living
- **File:** `godot-world-fracture/audio/score/m163/the_archive_of_the_living_163.ogg`
- **Direction (your script):** The Archive of the Living
- **Prompt:** Mysterious cinematic exploration music, the archive of the living in The Archive of the Living, glassy synth textures, low strings, slow, curious, loopable

### enter_the_archive_163 — Enter the Archive
- **File:** `godot-world-fracture/audio/score/m163/enter_the_archive_163.ogg`
- **Direction (your script):** Enter the Archive
- **Prompt:** Cinematic tension, enter the archive in The Archive of the Living, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### enter_the_archive_combat_163 — Enter the Archive — Combat
- **File:** `godot-world-fracture/audio/score/m163/enter_the_archive_combat_163.ogg`
- **Direction (your script):** Enter the Archive — Combat
- **Prompt:** Driving hybrid orchestral combat music, enter the archive — combat in The Archive of the Living, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### meet_the_archive_representat_163 — Meet the Archive Representative
- **File:** `godot-world-fracture/audio/score/m163/meet_the_archive_representat_163.ogg`
- **Direction (your script):** Meet the Archive Representative
- **Prompt:** Mysterious cinematic exploration music, meet the archive representative in The Archive of the Living, glassy synth textures, low strings, slow, curious, loopable

### restore_the_living_registry_163 — Restore the Living Registry
- **File:** `godot-world-fracture/audio/score/m163/restore_the_living_registry_163.ogg`
- **Direction (your script):** Restore the Living Registry
- **Prompt:** Mysterious cinematic exploration music, restore the living registry in The Archive of the Living, glassy synth textures, low strings, slow, curious, loopable

### investigate_the_first_city_163 — Investigate the First City
- **File:** `godot-world-fracture/audio/score/m163/investigate_the_first_city_163.ogg`
- **Direction (your script):** Investigate the First City
- **Prompt:** Mysterious cinematic exploration music, investigate the first city in The Archive of the Living, glassy synth textures, low strings, slow, curious, loopable

### stop_the_archive_suppression_163 — Stop the Archive Suppression
- **File:** `godot-world-fracture/audio/score/m163/stop_the_archive_suppression_163.ogg`
- **Direction (your script):** Stop the Archive Suppression
- **Prompt:** Driving hybrid orchestral combat music, stop the archive suppression in The Archive of the Living, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_living_archivist_163 — The Living Archivist
- **File:** `godot-world-fracture/audio/score/m163/the_living_archivist_163.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Living Archivist
- **Prompt:** Epic cinematic boss battle music, the living archivist in The Archive of the Living, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### speak_with_the_awakened_cust_163 — Speak with the Awakened Custodian
- **File:** `godot-world-fracture/audio/score/m163/speak_with_the_awakened_cust_163.ogg`
- **Direction (your script):** Speak with the Awakened Custodian
- **Prompt:** Mysterious cinematic exploration music, speak with the awakened custodian in The Archive of the Living, glassy synth textures, low strings, slow, curious, loopable

### receive_the_first_city_s_mes_163 — Receive the First City's Message
- **File:** `godot-world-fracture/audio/score/m163/receive_the_first_city_s_mes_163.ogg`
- **Direction (your script):** Receive the First City's Message
- **Prompt:** Mysterious cinematic exploration music, receive the first city's message in The Archive of the Living, glassy synth textures, low strings, slow, curious, loopable

### the_archive_of_the_living_af_163 — The Archive of the Living: Aftermath
- **File:** `godot-world-fracture/audio/score/m163/the_archive_of_the_living_af_163.ogg`
- **Direction (your script):** The Archive of the Living: Aftermath
- **Prompt:** Restrained emotional cinematic underscore, the archive of the living: aftermath in The Archive of the Living, soft strings and piano, slow, loopable

## Mission 164 — The Cities in Motion

### the_cities_in_motion_164 — The Cities in Motion
- **File:** `godot-world-fracture/audio/score/m164/the_cities_in_motion_164.ogg`
- **Direction (your script):** The Cities in Motion
- **Prompt:** Mysterious cinematic exploration music, the cities in motion in The Cities in Motion, glassy synth textures, low strings, slow, curious, loopable

### reach_the_first_city_164 — Reach the First City
- **File:** `godot-world-fracture/audio/score/m164/reach_the_first_city_164.ogg`
- **Direction (your script):** Reach the First City
- **Prompt:** Cinematic tension, reach the first city in The Cities in Motion, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### investigate_the_first_city_s_164 — Investigate the First City's Anchors
- **File:** `godot-world-fracture/audio/score/m164/investigate_the_first_city_s_164.ogg`
- **Direction (your script):** Investigate the First City's Anchors
- **Prompt:** Mysterious cinematic exploration music, investigate the first city's anchors in The Cities in Motion, glassy synth textures, low strings, slow, curious, loopable

### visit_the_second_city_asterf_164 — Visit the Second City: Asterfall
- **File:** `godot-world-fracture/audio/score/m164/visit_the_second_city_asterf_164.ogg`
- **Direction (your script):** Visit the Second City: Asterfall
- **Prompt:** Mysterious cinematic exploration music, visit the second city: asterfall in The Cities in Motion, glassy synth textures, low strings, slow, curious, loopable

### objective_3a_restore_the_mou_164 — Objective 3A — Restore the mountain stabilizers
- **File:** `godot-world-fracture/audio/score/m164/objective_3a_restore_the_mou_164.ogg`
- **Direction (your script):** Objective 3A — Restore the mountain stabilizers
- **Prompt:** Mysterious cinematic exploration music, objective 3a — restore the mountain stabilizers in The Cities in Motion, glassy synth textures, low strings, slow, curious, loopable

### objective_3b_defeat_the_ridg_164 — Objective 3B — Defeat the Ridge Breaker
- **File:** `godot-world-fracture/audio/score/m164/objective_3b_defeat_the_ridg_164.ogg`
- **Direction (your script):** Objective 3B — Defeat the Ridge Breaker
- **Prompt:** Mysterious cinematic exploration music, objective 3b — defeat the ridge breaker in The Cities in Motion, glassy synth textures, low strings, slow, curious, loopable

### visit_the_third_city_pelagor_164 — Visit the Third City: Pelagor
- **File:** `godot-world-fracture/audio/score/m164/visit_the_third_city_pelagor_164.ogg`
- **Direction (your script):** Visit the Third City: Pelagor
- **Prompt:** Mysterious cinematic exploration music, visit the third city: pelagor in The Cities in Motion, glassy synth textures, low strings, slow, curious, loopable

### objective_4a_recover_the_sur_164 — Objective 4A — Recover the survey vessel's black box
- **File:** `godot-world-fracture/audio/score/m164/objective_4a_recover_the_sur_164.ogg`
- **Direction (your script):** Objective 4A — Recover the survey vessel's black box
- **Prompt:** Mysterious cinematic exploration music, objective 4a — recover the survey vessel's black box in The Cities in Motion, glassy synth textures, low strings, slow, curious, loopable

### objective_4b_defend_pelagor__164 — Objective 4B — Defend Pelagor's central platform
- **File:** `godot-world-fracture/audio/score/m164/objective_4b_defend_pelagor__164.ogg`
- **Direction (your script):** Objective 4B — Defend Pelagor's central platform
- **Prompt:** Mysterious cinematic exploration music, objective 4b — defend pelagor's central platform in The Cities in Motion, glassy synth textures, low strings, slow, curious, loopable

### visit_the_fourth_city_veyra_164 — Visit the Fourth City: Veyra
- **File:** `godot-world-fracture/audio/score/m164/visit_the_fourth_city_veyra_164.ogg`
- **Direction (your script):** Visit the Fourth City: Veyra
- **Prompt:** Mysterious cinematic exploration music, visit the fourth city: veyra in The Cities in Motion, glassy synth textures, low strings, slow, curious, loopable

### objective_5a_recover_the_ori_164 — Objective 5A — Recover the original memory records
- **File:** `godot-world-fracture/audio/score/m164/objective_5a_recover_the_ori_164.ogg`
- **Direction (your script):** Objective 5A — Recover the original memory records
- **Prompt:** Mysterious cinematic exploration music, objective 5a — recover the original memory records in The Cities in Motion, glassy synth textures, low strings, slow, curious, loopable

### objective_5b_defeat_the_memo_164 — Objective 5B — Defeat the Memory Harvester
- **File:** `godot-world-fracture/audio/score/m164/objective_5b_defeat_the_memo_164.ogg`
- **Direction (your script):** Objective 5B — Defeat the Memory Harvester
- **Prompt:** Mysterious cinematic exploration music, objective 5b — defeat the memory harvester in The Cities in Motion, glassy synth textures, low strings, slow, curious, loopable

### reconstruct_the_four_city_ev_164 — Reconstruct the Four-City Event
- **File:** `godot-world-fracture/audio/score/m164/reconstruct_the_four_city_ev_164.ogg`
- **Direction (your script):** Reconstruct the Four-City Event
- **Prompt:** Mysterious cinematic exploration music, reconstruct the four-city event in The Cities in Motion, glassy synth textures, low strings, slow, curious, loopable

### defend_the_convergence_coord_164 — Defend the Convergence Coordinates
- **File:** `godot-world-fracture/audio/score/m164/defend_the_convergence_coord_164.ogg`
- **Direction (your script):** Defend the Convergence Coordinates
- **Prompt:** Driving hybrid orchestral combat music, defend the convergence coordinates in The Cities in Motion, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### convergence_marshal_164 — Convergence Marshal
- **File:** `godot-world-fracture/audio/score/m164/convergence_marshal_164.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** Convergence Marshal
- **Prompt:** Epic cinematic boss battle music, convergence marshal in The Cities in Motion, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_cities_in_motion_afterma_164 — The Cities in Motion: Aftermath
- **File:** `godot-world-fracture/audio/score/m164/the_cities_in_motion_afterma_164.ogg`
- **Direction (your script):** The Cities in Motion: Aftermath
- **Prompt:** Restrained emotional cinematic underscore, the cities in motion: aftermath in The Cities in Motion, soft strings and piano, slow, loopable

## Mission 165 — The Original Habitat

### the_original_habitat_165 — The Original Habitat
- **File:** `godot-world-fracture/audio/score/m165/the_original_habitat_165.ogg`
- **Direction (your script):** The Original Habitat
- **Prompt:** Mysterious cinematic exploration music, the original habitat in The Original Habitat, glassy synth textures, low strings, slow, curious, loopable

### enter_the_original_habitat_165 — Enter the Original Habitat
- **File:** `godot-world-fracture/audio/score/m165/enter_the_original_habitat_165.ogg`
- **Direction (your script):** Enter the Original Habitat
- **Prompt:** Cinematic tension, enter the original habitat in The Original Habitat, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### restore_the_six_independent__165 — Restore the Six Independent Channels
- **File:** `godot-world-fracture/audio/score/m165/restore_the_six_independent__165.ogg`
- **Direction (your script):** Restore the Six Independent Channels
- **Prompt:** Mysterious cinematic exploration music, restore the six independent channels in The Original Habitat, glassy synth textures, low strings, slow, curious, loopable

### discover_the_habitat_s_origi_165 — Discover the Habitat's Original Population
- **File:** `godot-world-fracture/audio/score/m165/discover_the_habitat_s_origi_165.ogg`
- **Direction (your script):** Discover the Habitat's Original Population
- **Prompt:** Mysterious cinematic exploration music, discover the habitat's original population in The Original Habitat, glassy synth textures, low strings, slow, curious, loopable

### recover_the_original_habitat_165 — Recover the Original Habitat's Council Record
- **File:** `godot-world-fracture/audio/score/m165/recover_the_original_habitat_165.ogg`
- **Direction (your script):** Recover the Original Habitat's Council Record
- **Prompt:** Mysterious cinematic exploration music, recover the original habitat's council record in The Original Habitat, glassy synth textures, low strings, slow, curious, loopable

### defend_the_central_chamber_165 — Defend the Central Chamber
- **File:** `godot-world-fracture/audio/score/m165/defend_the_central_chamber_165.ogg`
- **Direction (your script):** Defend the Central Chamber
- **Prompt:** Driving hybrid orchestral combat music, defend the central chamber in The Original Habitat, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_habitat_sovereign_165 — The Habitat Sovereign
- **File:** `godot-world-fracture/audio/score/m165/the_habitat_sovereign_165.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Habitat Sovereign
- **Prompt:** Epic cinematic boss battle music, the habitat sovereign in The Original Habitat, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### discover_the_missing_populat_165 — Discover the Missing Population
- **File:** `godot-world-fracture/audio/score/m165/discover_the_missing_populat_165.ogg`
- **Direction (your script):** Discover the Missing Population
- **Prompt:** Mysterious cinematic exploration music, discover the missing population in The Original Habitat, glassy synth textures, low strings, slow, curious, loopable

### the_original_habitat_afterma_165 — The Original Habitat: Aftermath
- **File:** `godot-world-fracture/audio/score/m165/the_original_habitat_afterma_165.ogg`
- **Direction (your script):** The Original Habitat: Aftermath
- **Prompt:** Restrained emotional cinematic underscore, the original habitat: aftermath in The Original Habitat, soft strings and piano, slow, loopable

## Mission 166 — The Ninth Haven

### the_ninth_haven_166 — The Ninth Haven
- **File:** `godot-world-fracture/audio/score/m166/the_ninth_haven_166.ogg`
- **Direction (your script):** The Ninth Haven
- **Prompt:** Mysterious cinematic exploration music, the ninth haven in The Ninth Haven, glassy synth textures, low strings, slow, curious, loopable

### reach_the_ninth_haven_166 — Reach the Ninth Haven
- **File:** `godot-world-fracture/audio/score/m166/reach_the_ninth_haven_166.ogg`
- **Direction (your script):** Reach the Ninth Haven
- **Prompt:** Cinematic tension, reach the ninth haven in The Ninth Haven, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### discover_why_the_haven_went__166 — Discover Why the Haven Went Silent
- **File:** `godot-world-fracture/audio/score/m166/discover_why_the_haven_went__166.ogg`
- **Direction (your script):** Discover Why the Haven Went Silent
- **Prompt:** Mysterious cinematic exploration music, discover why the haven went silent in The Ninth Haven, glassy synth textures, low strings, slow, curious, loopable

### recover_the_missing_research_166 — Recover the Missing Research Records
- **File:** `godot-world-fracture/audio/score/m166/recover_the_missing_research_166.ogg`
- **Direction (your script):** Recover the Missing Research Records
- **Prompt:** Mysterious cinematic exploration music, recover the missing research records in The Ninth Haven, glassy synth textures, low strings, slow, curious, loopable

### find_mara_voss_166 — Find Mara Voss
- **File:** `godot-world-fracture/audio/score/m166/find_mara_voss_166.ogg`
- **Direction (your script):** Find Mara Voss
- **Prompt:** Mysterious cinematic exploration music, find mara voss in The Ninth Haven, glassy synth textures, low strings, slow, curious, loopable

### investigate_the_silent_resea_166 — Investigate the Silent Research Chamber
- **File:** `godot-world-fracture/audio/score/m166/investigate_the_silent_resea_166.ogg`
- **Direction (your script):** Investigate the Silent Research Chamber
- **Prompt:** Mysterious cinematic exploration music, investigate the silent research chamber in The Ninth Haven, glassy synth textures, low strings, slow, curious, loopable

### stop_the_silent_chamber_166 — Stop the Silent Chamber
- **File:** `godot-world-fracture/audio/score/m166/stop_the_silent_chamber_166.ogg`
- **Direction (your script):** Stop the Silent Chamber
- **Prompt:** Driving hybrid orchestral combat music, stop the silent chamber in The Ninth Haven, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_silent_witness_166 — The Silent Witness
- **File:** `godot-world-fracture/audio/score/m166/the_silent_witness_166.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Silent Witness
- **Prompt:** Epic cinematic boss battle music, the silent witness in The Ninth Haven, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### discover_the_first_unobserve_166 — Discover the First Unobserved Record
- **File:** `godot-world-fracture/audio/score/m166/discover_the_first_unobserve_166.ogg`
- **Direction (your script):** Discover the First Unobserved Record
- **Prompt:** Mysterious cinematic exploration music, discover the first unobserved record in The Ninth Haven, glassy synth textures, low strings, slow, curious, loopable

### the_ninth_haven_aftermath_166 — The Ninth Haven: Aftermath
- **File:** `godot-world-fracture/audio/score/m166/the_ninth_haven_aftermath_166.ogg`
- **Direction (your script):** The Ninth Haven: Aftermath
- **Prompt:** Restrained emotional cinematic underscore, the ninth haven: aftermath in The Ninth Haven, soft strings and piano, slow, loopable

## Mission 167 — The Unseparated

### the_unseparated_167 — The Unseparated
- **File:** `godot-world-fracture/audio/score/m167/the_unseparated_167.ogg`
- **Direction (your script):** The Unseparated
- **Prompt:** Mysterious cinematic exploration music, the unseparated in The Unseparated, glassy synth textures, low strings, slow, curious, loopable

### follow_the_unseparated_signa_167 — Follow the Unseparated Signal
- **File:** `godot-world-fracture/audio/score/m167/follow_the_unseparated_signa_167.ogg`
- **Direction (your script):** Follow the Unseparated Signal
- **Prompt:** Cinematic tension, follow the unseparated signal in The Unseparated, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### enter_the_living_territory_167 — Enter the Living Territory
- **File:** `godot-world-fracture/audio/score/m167/enter_the_living_territory_167.ogg`
- **Direction (your script):** Enter the Living Territory
- **Prompt:** Cinematic tension, enter the living territory in The Unseparated, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### discover_the_unseparated_s_h_167 — Discover the Unseparated's History
- **File:** `godot-world-fracture/audio/score/m167/discover_the_unseparated_s_h_167.ogg`
- **Direction (your script):** Discover the Unseparated's History
- **Prompt:** Mysterious cinematic exploration music, discover the unseparated's history in The Unseparated, glassy synth textures, low strings, slow, curious, loopable

### recover_the_three_recognitio_167 — Recover the Three Recognition Records
- **File:** `godot-world-fracture/audio/score/m167/recover_the_three_recognitio_167.ogg`
- **Direction (your script):** Recover the Three Recognition Records
- **Prompt:** Mysterious cinematic exploration music, recover the three recognition records in The Unseparated, glassy synth textures, low strings, slow, curious, loopable

### investigate_the_missing_comm_167 — Investigate the Missing Communities
- **File:** `godot-world-fracture/audio/score/m167/investigate_the_missing_comm_167.ogg`
- **Direction (your script):** Investigate the Missing Communities
- **Prompt:** Mysterious cinematic exploration music, investigate the missing communities in The Unseparated, glassy synth textures, low strings, slow, curious, loopable

### restore_the_abandoned_observ_167 — Restore the Abandoned Observation Network
- **File:** `godot-world-fracture/audio/score/m167/restore_the_abandoned_observ_167.ogg`
- **Direction (your script):** Restore the Abandoned Observation Network
- **Prompt:** Mysterious cinematic exploration music, restore the abandoned observation network in The Unseparated, glassy synth textures, low strings, slow, curious, loopable

### defend_the_observation_netwo_167 — Defend the Observation Network
- **File:** `godot-world-fracture/audio/score/m167/defend_the_observation_netwo_167.ogg`
- **Direction (your script):** Defend the Observation Network
- **Prompt:** Driving hybrid orchestral combat music, defend the observation network in The Unseparated, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_first_recognizer_167 — The First Recognizer
- **File:** `godot-world-fracture/audio/score/m167/the_first_recognizer_167.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The First Recognizer
- **Prompt:** Epic cinematic boss battle music, the first recognizer in The Unseparated, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### discover_the_original_separa_167 — Discover the Original Separation's True Purpose
- **File:** `godot-world-fracture/audio/score/m167/discover_the_original_separa_167.ogg`
- **Direction (your script):** Discover the Original Separation's True Purpose
- **Prompt:** Mysterious cinematic exploration music, discover the original separation's true purpose in The Unseparated, glassy synth textures, low strings, slow, curious, loopable

### the_unseparated_aftermath_167 — The Unseparated: Aftermath
- **File:** `godot-world-fracture/audio/score/m167/the_unseparated_aftermath_167.ogg`
- **Direction (your script):** The Unseparated: Aftermath
- **Prompt:** Restrained emotional cinematic underscore, the unseparated: aftermath in The Unseparated, soft strings and piano, slow, loopable

## Mission 168 — The World That Separated Itself

### a_world_before_its_name_168 — A world before its name
- **File:** `godot-world-fracture/audio/score/m168/a_world_before_its_name_168.ogg`
- **Direction (your script):** A world before its name
- **Prompt:** Mysterious cinematic exploration music, a world before its name in The World That Separated Itself, glassy synth textures, low strings, slow, curious, loopable

### reach_the_first_landscape_168 — Reach the First Landscape
- **File:** `godot-world-fracture/audio/score/m168/reach_the_first_landscape_168.ogg`
- **Direction (your script):** Reach the First Landscape
- **Prompt:** Cinematic tension, reach the first landscape in The World That Separated Itself, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### recover_the_three_original_r_168 — Recover the Three Original Records
- **File:** `godot-world-fracture/audio/score/m168/recover_the_three_original_r_168.ogg`
- **Direction (your script):** Recover the Three Original Records
- **Prompt:** Mysterious cinematic exploration music, recover the three original records in The World That Separated Itself, glassy synth textures, low strings, slow, curious, loopable

### enter_the_folded_landscape_168 — Enter the Folded Landscape
- **File:** `godot-world-fracture/audio/score/m168/enter_the_folded_landscape_168.ogg`
- **Direction (your script):** Enter the Folded Landscape
- **Prompt:** Cinematic tension, enter the folded landscape in The World That Separated Itself, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### defend_the_first_settlement_168 — Defend the First Settlement
- **File:** `godot-world-fracture/audio/score/m168/defend_the_first_settlement_168.ogg`
- **Direction (your script):** Defend the First Settlement
- **Prompt:** Driving hybrid orchestral combat music, defend the first settlement in The World That Separated Itself, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_first_separation_168 — The First Separation
- **File:** `godot-world-fracture/audio/score/m168/the_first_separation_168.ogg`
- **Direction (your script):** The First Separation
- **Prompt:** Mysterious cinematic exploration music, the first separation in The World That Separated Itself, glassy synth textures, low strings, slow, curious, loopable

### the_world_rememberer_168 — The World Rememberer
- **File:** `godot-world-fracture/audio/score/m168/the_world_rememberer_168.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The World Rememberer
- **Prompt:** Epic cinematic boss battle music, the world rememberer in The World That Separated Itself, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### discover_the_first_world_s_d_168 — Discover the First World's Decision
- **File:** `godot-world-fracture/audio/score/m168/discover_the_first_world_s_d_168.ogg`
- **Direction (your script):** Discover the First World's Decision
- **Prompt:** Mysterious cinematic exploration music, discover the first world's decision in The World That Separated Itself, glassy synth textures, low strings, slow, curious, loopable

### the_first_world_speaks_168 — The First World Speaks
- **File:** `godot-world-fracture/audio/score/m168/the_first_world_speaks_168.ogg`
- **Direction (your script):** The First World Speaks
- **Prompt:** Mysterious cinematic exploration music, the first world speaks in The World That Separated Itself, glassy synth textures, low strings, slow, curious, loopable

## Mission 169 — The World Council

### the_invitation_169 — The invitation
- **File:** `godot-world-fracture/audio/score/m169/the_invitation_169.ogg`
- **Direction (your script):** The invitation
- **Prompt:** Mysterious cinematic exploration music, the invitation in The World Council, glassy synth textures, low strings, slow, curious, loopable

### cross_the_twelve_paths_169 — Cross the Twelve Paths
- **File:** `godot-world-fracture/audio/score/m169/cross_the_twelve_paths_169.ogg`
- **Direction (your script):** Cross the Twelve Paths
- **Prompt:** Cinematic tension, cross the twelve paths in The World Council, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### enter_the_council_chamber_169 — Enter the Council Chamber
- **File:** `godot-world-fracture/audio/score/m169/enter_the_council_chamber_169.ogg`
- **Direction (your script):** Enter the Council Chamber
- **Prompt:** Cinematic tension, enter the council chamber in The World Council, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### restore_the_six_silent_posit_169 — Restore the Six Silent Positions
- **File:** `godot-world-fracture/audio/score/m169/restore_the_six_silent_posit_169.ogg`
- **Direction (your script):** Restore the Six Silent Positions
- **Prompt:** Mysterious cinematic exploration music, restore the six silent positions in The World Council, glassy synth textures, low strings, slow, curious, loopable

### the_council_s_forgotten_deci_169 — The Council's Forgotten Decision
- **File:** `godot-world-fracture/audio/score/m169/the_council_s_forgotten_deci_169.ogg`
- **Direction (your script):** The Council's Forgotten Decision
- **Prompt:** Mysterious cinematic exploration music, the council's forgotten decision in The World Council, glassy synth textures, low strings, slow, curious, loopable

### stop_the_council_purge_169 — Stop the Council Purge
- **File:** `godot-world-fracture/audio/score/m169/stop_the_council_purge_169.ogg`
- **Direction (your script):** Stop the Council Purge
- **Prompt:** Driving hybrid orchestral combat music, stop the council purge in The World Council, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_unanimous_pretender_169 — The Unanimous Pretender
- **File:** `godot-world-fracture/audio/score/m169/the_unanimous_pretender_169.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Unanimous Pretender
- **Prompt:** Epic cinematic boss battle music, the unanimous pretender in The World Council, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### hear_the_twelfth_representat_169 — Hear the Twelfth Representative
- **File:** `godot-world-fracture/audio/score/m169/hear_the_twelfth_representat_169.ogg`
- **Direction (your script):** Hear the Twelfth Representative
- **Prompt:** Mysterious cinematic exploration music, hear the twelfth representative in The World Council, glassy synth textures, low strings, slow, curious, loopable

### twelve_positions_no_single_a_169 — Twelve positions, no single answer
- **File:** `godot-world-fracture/audio/score/m169/twelve_positions_no_single_a_169.ogg`
- **Direction (your script):** Twelve positions, no single answer
- **Prompt:** Mysterious cinematic exploration music, twelve positions, no single answer in The World Council, glassy synth textures, low strings, slow, curious, loopable

## Mission 170 — Beneath the First City

### something_underneath_170 — Something underneath
- **File:** `godot-world-fracture/audio/score/m170/something_underneath_170.ogg`
- **Direction (your script):** Something underneath
- **Prompt:** Mysterious cinematic exploration music, something underneath in Beneath the First City, glassy synth textures, low strings, slow, curious, loopable

### secure_the_first_city_s_east_170 — Secure the First City's Eastern District
- **File:** `godot-world-fracture/audio/score/m170/secure_the_first_city_s_east_170.ogg`
- **Direction (your script):** Secure the First City's Eastern District
- **Prompt:** Driving hybrid orchestral combat music, secure the first city's eastern district in Beneath the First City, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### descend_into_the_lower_found_170 — Descend Into the Lower Foundations
- **File:** `godot-world-fracture/audio/score/m170/descend_into_the_lower_found_170.ogg`
- **Direction (your script):** Descend Into the Lower Foundations
- **Prompt:** Cinematic tension, descend into the lower foundations in Beneath the First City, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### restore_the_six_identity_wel_170 — Restore the Six Identity Wells
- **File:** `godot-world-fracture/audio/score/m170/restore_the_six_identity_wel_170.ogg`
- **Direction (your script):** Restore the Six Identity Wells
- **Prompt:** Mysterious cinematic exploration music, restore the six identity wells in Beneath the First City, glassy synth textures, low strings, slow, curious, loopable

### find_the_missing_custodian_170 — Find the Missing Custodian
- **File:** `godot-world-fracture/audio/score/m170/find_the_missing_custodian_170.ogg`
- **Direction (your script):** Find the Missing Custodian
- **Prompt:** Mysterious cinematic exploration music, find the missing custodian in Beneath the First City, glassy synth textures, low strings, slow, curious, loopable

### stop_the_identity_harvest_170 — Stop the Identity Harvest
- **File:** `godot-world-fracture/audio/score/m170/stop_the_identity_harvest_170.ogg`
- **Direction (your script):** Stop the Identity Harvest
- **Prompt:** Driving hybrid orchestral combat music, stop the identity harvest in Beneath the First City, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_identity_sovereign_170 — The Identity Sovereign
- **File:** `godot-world-fracture/audio/score/m170/the_identity_sovereign_170.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Identity Sovereign
- **Prompt:** Epic cinematic boss battle music, the identity sovereign in Beneath the First City, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_truth_beneath_the_first__170 — The Truth Beneath the First City
- **File:** `godot-world-fracture/audio/score/m170/the_truth_beneath_the_first__170.ogg`
- **Direction (your script):** The Truth Beneath the First City
- **Prompt:** Mysterious cinematic exploration music, the truth beneath the first city in Beneath the First City, glassy synth textures, low strings, slow, curious, loopable

### the_one_who_remembers_170 — The one who remembers
- **File:** `godot-world-fracture/audio/score/m170/the_one_who_remembers_170.ogg`
- **Direction (your script):** The one who remembers
- **Prompt:** Mysterious cinematic exploration music, the one who remembers in Beneath the First City, glassy synth textures, low strings, slow, curious, loopable

## Mission 171 — The Original Divide

### before_the_separation_171 — Before the separation
- **File:** `godot-world-fracture/audio/score/m171/before_the_separation_171.ogg`
- **Direction (your script):** Before the separation
- **Prompt:** Mysterious cinematic exploration music, before the separation in The Original Divide, glassy synth textures, low strings, slow, curious, loopable

### enter_the_original_divide_171 — Enter the Original Divide
- **File:** `godot-world-fracture/audio/score/m171/enter_the_original_divide_171.ogg`
- **Direction (your script):** Enter the Original Divide
- **Prompt:** Cinematic tension, enter the original divide in The Original Divide, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### restore_the_original_observa_171 — Restore the Original Observation Array
- **File:** `godot-world-fracture/audio/score/m171/restore_the_original_observa_171.ogg`
- **Direction (your script):** Restore the Original Observation Array
- **Prompt:** Mysterious cinematic exploration music, restore the original observation array in The Original Divide, glassy synth textures, low strings, slow, curious, loopable

### cross_the_six_divisions_171 — Cross the Six Divisions
- **File:** `godot-world-fracture/audio/score/m171/cross_the_six_divisions_171.ogg`
- **Direction (your script):** Cross the Six Divisions
- **Prompt:** Cinematic tension, cross the six divisions in The Original Divide, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### discover_the_first_connectio_171 — Discover the First Connection
- **File:** `godot-world-fracture/audio/score/m171/discover_the_first_connectio_171.ogg`
- **Direction (your script):** Discover the First Connection
- **Prompt:** Mysterious cinematic exploration music, discover the first connection in The Original Divide, glassy synth textures, low strings, slow, curious, loopable

### defeat_the_divide_guardians_171 — Defeat the Divide Guardians
- **File:** `godot-world-fracture/audio/score/m171/defeat_the_divide_guardians_171.ogg`
- **Direction (your script):** Defeat the Divide Guardians
- **Prompt:** Mysterious cinematic exploration music, defeat the divide guardians in The Original Divide, glassy synth textures, low strings, slow, curious, loopable

### defeat_the_divide_guardians__171 — Defeat the Divide Guardians — Combat
- **File:** `godot-world-fracture/audio/score/m171/defeat_the_divide_guardians__171.ogg`
- **Direction (your script):** Defeat the Divide Guardians — Combat
- **Prompt:** Driving hybrid orchestral combat music, defeat the divide guardians — combat in The Original Divide, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_original_divide_guardian_171 — The Original Divide Guardian
- **File:** `godot-world-fracture/audio/score/m171/the_original_divide_guardian_171.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Original Divide Guardian
- **Prompt:** Epic cinematic boss battle music, the original divide guardian in The Original Divide, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_message_before_the_first_171 — The Message Before the First Separation
- **File:** `godot-world-fracture/audio/score/m171/the_message_before_the_first_171.ogg`
- **Direction (your script):** The Message Before the First Separation
- **Prompt:** Mysterious cinematic exploration music, the message before the first separation in The Original Divide, glassy synth textures, low strings, slow, curious, loopable

### the_first_divide_was_not_the_171 — The first divide was not the first
- **File:** `godot-world-fracture/audio/score/m171/the_first_divide_was_not_the_171.ogg`
- **Direction (your script):** The first divide was not the first
- **Prompt:** Mysterious cinematic exploration music, the first divide was not the first in The Original Divide, glassy synth textures, low strings, slow, curious, loopable

## Mission 172 — The First Rememberer

### a_face_from_before_history_172 — A face from before history
- **File:** `godot-world-fracture/audio/score/m172/a_face_from_before_history_172.ogg`
- **Direction (your script):** A face from before history
- **Prompt:** Mysterious cinematic exploration music, a face from before history in The First Rememberer, glassy synth textures, low strings, slow, curious, loopable

### reach_elder_s_crossing_172 — Reach Elder's Crossing
- **File:** `godot-world-fracture/audio/score/m172/reach_elder_s_crossing_172.ogg`
- **Direction (your script):** Reach Elder's Crossing
- **Prompt:** Cinematic tension, reach elder's crossing in The First Rememberer, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### speak_with_the_elder_172 — Speak With the Elder
- **File:** `godot-world-fracture/audio/score/m172/speak_with_the_elder_172.ogg`
- **Direction (your script):** Speak With the Elder
- **Prompt:** Mysterious cinematic exploration music, speak with the elder in The First Rememberer, glassy synth textures, low strings, slow, curious, loopable

### recover_the_seven_community__172 — Recover the Seven Community Records
- **File:** `godot-world-fracture/audio/score/m172/recover_the_seven_community__172.ogg`
- **Direction (your script):** Recover the Seven Community Records
- **Prompt:** Mysterious cinematic exploration music, recover the seven community records in The First Rememberer, glassy synth textures, low strings, slow, curious, loopable

### defend_elder_s_crossing_172 — Defend Elder's Crossing
- **File:** `godot-world-fracture/audio/score/m172/defend_elder_s_crossing_172.ogg`
- **Direction (your script):** Defend Elder's Crossing
- **Prompt:** Driving hybrid orchestral combat music, defend elder's crossing in The First Rememberer, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### enter_the_traveler_s_chamber_172 — Enter the Traveler's Chamber
- **File:** `godot-world-fracture/audio/score/m172/enter_the_traveler_s_chamber_172.ogg`
- **Direction (your script):** Enter the Traveler's Chamber
- **Prompt:** Mysterious cinematic exploration music, enter the traveler's chamber in The First Rememberer, glassy synth textures, low strings, slow, curious, loopable

### the_memory_of_the_first_reme_172 — The Memory of the First Rememberer
- **File:** `godot-world-fracture/audio/score/m172/the_memory_of_the_first_reme_172.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Memory of the First Rememberer
- **Prompt:** Epic cinematic boss battle music, the memory of the first rememberer in The First Rememberer, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_first_rememberer_s_final_172 — The First Rememberer's Final Message
- **File:** `godot-world-fracture/audio/score/m172/the_first_rememberer_s_final_172.ogg`
- **Direction (your script):** The First Rememberer's Final Message
- **Prompt:** Mysterious cinematic exploration music, the first rememberer's final message in The First Rememberer, glassy synth textures, low strings, slow, curious, loopable

### the_people_before_the_builde_172 — The people before the builders
- **File:** `godot-world-fracture/audio/score/m172/the_people_before_the_builde_172.ogg`
- **Direction (your script):** The people before the builders
- **Prompt:** Mysterious cinematic exploration music, the people before the builders in The First Rememberer, glassy synth textures, low strings, slow, curious, loopable

## Mission 173 — The First Assembly

### those_who_came_before_173 — Those who came before
- **File:** `godot-world-fracture/audio/score/m173/those_who_came_before_173.ogg`
- **Direction (your script):** Those who came before
- **Prompt:** Mysterious cinematic exploration music, those who came before in The First Assembly, glassy synth textures, low strings, slow, curious, loopable

### reach_the_assembly_grounds_173 — Reach the Assembly Grounds
- **File:** `godot-world-fracture/audio/score/m173/reach_the_assembly_grounds_173.ogg`
- **Direction (your script):** Reach the Assembly Grounds
- **Prompt:** Cinematic tension, reach the assembly grounds in The First Assembly, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### reach_the_assembly_grounds_c_173 — Reach the Assembly Grounds — Combat
- **File:** `godot-world-fracture/audio/score/m173/reach_the_assembly_grounds_c_173.ogg`
- **Direction (your script):** Reach the Assembly Grounds — Combat
- **Prompt:** Driving hybrid orchestral combat music, reach the assembly grounds — combat in The First Assembly, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### restore_the_seven_entrances_173 — Restore the seven entrances
- **File:** `godot-world-fracture/audio/score/m173/restore_the_seven_entrances_173.ogg`
- **Direction (your script):** Restore the seven entrances
- **Prompt:** Mysterious cinematic exploration music, restore the seven entrances in The First Assembly, glassy synth textures, low strings, slow, curious, loopable

### witness_the_first_assembly_173 — Witness the First Assembly
- **File:** `godot-world-fracture/audio/score/m173/witness_the_first_assembly_173.ogg`
- **Direction (your script):** Witness the First Assembly
- **Prompt:** Mysterious cinematic exploration music, witness the first assembly in The First Assembly, glassy synth textures, low strings, slow, curious, loopable

### find_the_original_observatio_173 — Find the original observation chamber
- **File:** `godot-world-fracture/audio/score/m173/find_the_original_observatio_173.ogg`
- **Direction (your script):** Find the original observation chamber
- **Prompt:** Mysterious cinematic exploration music, find the original observation chamber in The First Assembly, glassy synth textures, low strings, slow, curious, loopable

### the_unanimous_pretender_173 — The Unanimous Pretender
- **File:** `godot-world-fracture/audio/score/m173/the_unanimous_pretender_173.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Unanimous Pretender
- **Prompt:** Epic cinematic boss battle music, the unanimous pretender in The First Assembly, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### recover_the_seventh_testimon_173 — Recover the seventh testimony
- **File:** `godot-world-fracture/audio/score/m173/recover_the_seventh_testimon_173.ogg`
- **Direction (your script):** Recover the seventh testimony
- **Prompt:** Mysterious cinematic exploration music, recover the seventh testimony in The First Assembly, glassy synth textures, low strings, slow, curious, loopable

### the_missing_founder_173 — The missing founder
- **File:** `godot-world-fracture/audio/score/m173/the_missing_founder_173.ogg`
- **Direction (your script):** The missing founder
- **Prompt:** Mysterious cinematic exploration music, the missing founder in The First Assembly, glassy synth textures, low strings, slow, curious, loopable

## Mission 174 — The Founders' Departure

### the_seventh_founder_174 — The seventh founder
- **File:** `godot-world-fracture/audio/score/m174/the_seventh_founder_174.ogg`
- **Direction (your script):** The seventh founder
- **Prompt:** Mysterious cinematic exploration music, the seventh founder in The Founders' Departure, glassy synth textures, low strings, slow, curious, loopable

### follow_the_seventh_signature_174 — Follow the seventh signature
- **File:** `godot-world-fracture/audio/score/m174/follow_the_seventh_signature_174.ogg`
- **Direction (your script):** Follow the seventh signature
- **Prompt:** Cinematic tension, follow the seventh signature in The Founders' Departure, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### recover_the_departure_record_174 — Recover the departure records
- **File:** `godot-world-fracture/audio/score/m174/recover_the_departure_record_174.ogg`
- **Direction (your script):** Recover the departure records
- **Prompt:** Mysterious cinematic exploration music, recover the departure records in The Founders' Departure, glassy synth textures, low strings, slow, curious, loopable

### enter_the_founder_repository_174 — Enter the Founder Repository
- **File:** `godot-world-fracture/audio/score/m174/enter_the_founder_repository_174.ogg`
- **Direction (your script):** Enter the Founder Repository
- **Prompt:** Cinematic tension, enter the founder repository in The Founders' Departure, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### defend_the_founder_repositor_174 — Defend the Founder Repository
- **File:** `godot-world-fracture/audio/score/m174/defend_the_founder_repositor_174.ogg`
- **Direction (your script):** Defend the Founder Repository
- **Prompt:** Driving hybrid orchestral combat music, defend the founder repository in The Founders' Departure, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_departure_warden_174 — The Departure Warden
- **File:** `godot-world-fracture/audio/score/m174/the_departure_warden_174.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Departure Warden
- **Prompt:** Epic cinematic boss battle music, the departure warden in The Founders' Departure, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### discover_the_founder_s_desti_174 — Discover the founder's destination
- **File:** `godot-world-fracture/audio/score/m174/discover_the_founder_s_desti_174.ogg`
- **Direction (your script):** Discover the founder's destination
- **Prompt:** Mysterious cinematic exploration music, discover the founder's destination in The Founders' Departure, glassy synth textures, low strings, slow, curious, loopable

### the_voice_that_was_there_fir_174 — The voice that was there first
- **File:** `godot-world-fracture/audio/score/m174/the_voice_that_was_there_fir_174.ogg`
- **Direction (your script):** The voice that was there first
- **Prompt:** Mysterious cinematic exploration music, the voice that was there first in The Founders' Departure, glassy synth textures, low strings, slow, curious, loopable

## Mission 175 — The First Response

### something_answered_175 — Something answered
- **File:** `godot-world-fracture/audio/score/m175/something_answered_175.ogg`
- **Direction (your script):** Something answered
- **Prompt:** Mysterious cinematic exploration music, something answered in The First Response, glassy synth textures, low strings, slow, curious, loopable

### investigate_the_seven_pillar_175 — Investigate the seven pillars
- **File:** `godot-world-fracture/audio/score/m175/investigate_the_seven_pillar_175.ogg`
- **Direction (your script):** Investigate the seven pillars
- **Prompt:** Mysterious cinematic exploration music, investigate the seven pillars in The First Response, glassy synth textures, low strings, slow, curious, loopable

### restore_the_original_observa_175 — Restore the original observation pattern
- **File:** `godot-world-fracture/audio/score/m175/restore_the_original_observa_175.ogg`
- **Direction (your script):** Restore the original observation pattern
- **Prompt:** Mysterious cinematic exploration music, restore the original observation pattern in The First Response, glassy synth textures, low strings, slow, curious, loopable

### enter_the_first_response_cha_175 — Enter the First Response Chamber
- **File:** `godot-world-fracture/audio/score/m175/enter_the_first_response_cha_175.ogg`
- **Direction (your script):** Enter the First Response Chamber
- **Prompt:** Cinematic tension, enter the first response chamber in The First Response, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### survive_the_first_response_175 — Survive the First Response
- **File:** `godot-world-fracture/audio/score/m175/survive_the_first_response_175.ogg`
- **Direction (your script):** Survive the First Response
- **Prompt:** Driving hybrid orchestral combat music, survive the first response in The First Response, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_response_guardian_175 — The Response Guardian
- **File:** `godot-world-fracture/audio/score/m175/the_response_guardian_175.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Response Guardian
- **Prompt:** Epic cinematic boss battle music, the response guardian in The First Response, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### hear_the_seventh_founder_s_t_175 — Hear the seventh founder's testimony
- **File:** `godot-world-fracture/audio/score/m175/hear_the_seventh_founder_s_t_175.ogg`
- **Direction (your script):** Hear the seventh founder's testimony
- **Prompt:** Mysterious cinematic exploration music, hear the seventh founder's testimony in The First Response, glassy synth textures, low strings, slow, curious, loopable

### the_question_remains_175 — The question remains
- **File:** `godot-world-fracture/audio/score/m175/the_question_remains_175.ogg`
- **Direction (your script):** The question remains
- **Prompt:** Mysterious cinematic exploration music, the question remains in The First Response, glassy synth textures, low strings, slow, curious, loopable

## Mission 176 — The Unanswered Origin

### beyond_the_first_response_176 — Beyond the first response
- **File:** `godot-world-fracture/audio/score/m176/beyond_the_first_response_176.ogg`
- **Direction (your script):** Beyond the first response
- **Prompt:** Mysterious cinematic exploration music, beyond the first response in The Unanswered Origin, glassy synth textures, low strings, slow, curious, loopable

### cross_the_origin_expanse_176 — Cross the Origin Expanse
- **File:** `godot-world-fracture/audio/score/m176/cross_the_origin_expanse_176.ogg`
- **Direction (your script):** Cross the Origin Expanse
- **Prompt:** Cinematic tension, cross the origin expanse in The Unanswered Origin, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### recover_the_three_origin_rec_176 — Recover the three origin records
- **File:** `godot-world-fracture/audio/score/m176/recover_the_three_origin_rec_176.ogg`
- **Direction (your script):** Recover the three origin records
- **Prompt:** Mysterious cinematic exploration music, recover the three origin records in The Unanswered Origin, glassy synth textures, low strings, slow, curious, loopable

### enter_the_original_arrival_s_176 — Enter the Original Arrival Structure
- **File:** `godot-world-fracture/audio/score/m176/enter_the_original_arrival_s_176.ogg`
- **Direction (your script):** Enter the Original Arrival Structure
- **Prompt:** Cinematic tension, enter the original arrival structure in The Unanswered Origin, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### explore_the_memory_without_a_176 — Explore the Memory Without an Owner
- **File:** `godot-world-fracture/audio/score/m176/explore_the_memory_without_a_176.ogg`
- **Direction (your script):** Explore the Memory Without an Owner
- **Prompt:** Mysterious cinematic exploration music, explore the memory without an owner in The Unanswered Origin, glassy synth textures, low strings, slow, curious, loopable

### the_origin_custodian_176 — The Origin Custodian
- **File:** `godot-world-fracture/audio/score/m176/the_origin_custodian_176.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Origin Custodian
- **Prompt:** Epic cinematic boss battle music, the origin custodian in The Unanswered Origin, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### recover_the_original_arrival_176 — Recover the original arrival testimony
- **File:** `godot-world-fracture/audio/score/m176/recover_the_original_arrival_176.ogg`
- **Direction (your script):** Recover the original arrival testimony
- **Prompt:** Mysterious cinematic exploration music, recover the original arrival testimony in The Unanswered Origin, glassy synth textures, low strings, slow, curious, loopable

### what_was_there_before_176 — What was there before?
- **File:** `godot-world-fracture/audio/score/m176/what_was_there_before_176.ogg`
- **Direction (your script):** What was there before?
- **Prompt:** Mysterious cinematic exploration music, what was there before? in The Unanswered Origin, glassy synth textures, low strings, slow, curious, loopable

## Mission 177 — The Living Origin

### a_pulse_beneath_the_world_177 — A Pulse Beneath The World
- **File:** `godot-world-fracture/audio/score/m177/a_pulse_beneath_the_world_177.ogg`
- **Direction (your script):** A Pulse Beneath The World
- **Prompt:** Mysterious cinematic exploration music, a pulse beneath the world in The Living Origin, glassy synth textures, low strings, slow, curious, loopable

### follow_the_biological_signal_177 — Follow The Biological Signal
- **File:** `godot-world-fracture/audio/score/m177/follow_the_biological_signal_177.ogg`
- **Direction (your script):** Follow The Biological Signal
- **Prompt:** Cinematic tension, follow the biological signal in The Living Origin, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### enter_the_living_chamber_177 — Enter The Living Chamber
- **File:** `godot-world-fracture/audio/score/m177/enter_the_living_chamber_177.ogg`
- **Direction (your script):** Enter The Living Chamber
- **Prompt:** Cinematic tension, enter the living chamber in The Living Origin, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### restore_the_living_record_177 — Restore The Living Record
- **File:** `godot-world-fracture/audio/score/m177/restore_the_living_record_177.ogg`
- **Direction (your script):** Restore The Living Record
- **Prompt:** Mysterious cinematic exploration music, restore the living record in The Living Origin, glassy synth textures, low strings, slow, curious, loopable

### restore_the_living_record_co_177 — Restore The Living Record — Combat
- **File:** `godot-world-fracture/audio/score/m177/restore_the_living_record_co_177.ogg`
- **Direction (your script):** Restore The Living Record — Combat
- **Prompt:** Driving hybrid orchestral combat music, restore the living record — combat in The Living Origin, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### discover_the_first_response_177 — Discover The First Response
- **File:** `godot-world-fracture/audio/score/m177/discover_the_first_response_177.ogg`
- **Direction (your script):** Discover The First Response
- **Prompt:** Mysterious cinematic exploration music, discover the first response in The Living Origin, glassy synth textures, low strings, slow, curious, loopable

### the_sovereign_bloom_177 — The Sovereign Bloom
- **File:** `godot-world-fracture/audio/score/m177/the_sovereign_bloom_177.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Sovereign Bloom
- **Prompt:** Epic cinematic boss battle music, the sovereign bloom in The Living Origin, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### speak_with_the_living_origin_177 — Speak With The Living Origin
- **File:** `godot-world-fracture/audio/score/m177/speak_with_the_living_origin_177.ogg`
- **Direction (your script):** Speak With The Living Origin
- **Prompt:** Mysterious cinematic exploration music, speak with the living origin in The Living Origin, glassy synth textures, low strings, slow, curious, loopable

### the_settlement_that_remember_177 — The Settlement That Remembers
- **File:** `godot-world-fracture/audio/score/m177/the_settlement_that_remember_177.ogg`
- **Direction (your script):** The Settlement That Remembers
- **Prompt:** Mysterious cinematic exploration music, the settlement that remembers in The Living Origin, glassy synth textures, low strings, slow, curious, loopable

## Mission 178 — The Place Before Names

### the_road_that_was_never_buil_178 — The Road That Was Never Built
- **File:** `godot-world-fracture/audio/score/m178/the_road_that_was_never_buil_178.ogg`
- **Direction (your script):** The Road That Was Never Built
- **Prompt:** Mysterious cinematic exploration music, the road that was never built in The Place Before Names, glassy synth textures, low strings, slow, curious, loopable

### enter_the_first_gathering_pl_178 — Enter The First Gathering Place
- **File:** `godot-world-fracture/audio/score/m178/enter_the_first_gathering_pl_178.ogg`
- **Direction (your script):** Enter The First Gathering Place
- **Prompt:** Cinematic tension, enter the first gathering place in The Place Before Names, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### investigate_the_original_set_178 — Investigate The Original Settlement
- **File:** `godot-world-fracture/audio/score/m178/investigate_the_original_set_178.ogg`
- **Direction (your script):** Investigate The Original Settlement
- **Prompt:** Mysterious cinematic exploration music, investigate the original settlement in The Place Before Names, glassy synth textures, low strings, slow, curious, loopable

### meet_the_six_descendant_comm_178 — Meet The Six Descendant Communities
- **File:** `godot-world-fracture/audio/score/m178/meet_the_six_descendant_comm_178.ogg`
- **Direction (your script):** Meet The Six Descendant Communities
- **Prompt:** Mysterious cinematic exploration music, meet the six descendant communities in The Place Before Names, glassy synth textures, low strings, slow, curious, loopable

### recover_the_seventh_communit_178 — Recover The Seventh Community's Record
- **File:** `godot-world-fracture/audio/score/m178/recover_the_seventh_communit_178.ogg`
- **Direction (your script):** Recover The Seventh Community's Record
- **Prompt:** Mysterious cinematic exploration music, recover the seventh community's record in The Place Before Names, glassy synth textures, low strings, slow, curious, loopable

### defend_the_gathering_place_178 — Defend The Gathering Place
- **File:** `godot-world-fracture/audio/score/m178/defend_the_gathering_place_178.ogg`
- **Direction (your script):** Defend The Gathering Place
- **Prompt:** Driving hybrid orchestral combat music, defend the gathering place in The Place Before Names, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_accord_executor_178 — The Accord Executor
- **File:** `godot-world-fracture/audio/score/m178/the_accord_executor_178.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Accord Executor
- **Prompt:** Epic cinematic boss battle music, the accord executor in The Place Before Names, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### hear_the_seventh_founder_s_f_178 — Hear The Seventh Founder's Final Testimony
- **File:** `godot-world-fracture/audio/score/m178/hear_the_seventh_founder_s_f_178.ogg`
- **Direction (your script):** Hear The Seventh Founder's Final Testimony
- **Prompt:** Mysterious cinematic exploration music, hear the seventh founder's final testimony in The Place Before Names, glassy synth textures, low strings, slow, curious, loopable

### the_right_to_refuse_178 — The Right To Refuse
- **File:** `godot-world-fracture/audio/score/m178/the_right_to_refuse_178.ogg`
- **Direction (your script):** The Right To Refuse
- **Prompt:** Mysterious cinematic exploration music, the right to refuse in The Place Before Names, glassy synth textures, low strings, slow, curious, loopable

## Mission 179 — The Confluence of Choices

### seven_roads_no_center_179 — Seven Roads, No Center
- **File:** `godot-world-fracture/audio/score/m179/seven_roads_no_center_179.ogg`
- **Direction (your script):** Seven Roads, No Center
- **Prompt:** Mysterious cinematic exploration music, seven roads, no center in The Confluence of Choices, glassy synth textures, low strings, slow, curious, loopable

### open_the_seven_independent_e_179 — Open The Seven Independent Entrances
- **File:** `godot-world-fracture/audio/score/m179/open_the_seven_independent_e_179.ogg`
- **Direction (your script):** Open The Seven Independent Entrances
- **Prompt:** Mysterious cinematic exploration music, open the seven independent entrances in The Confluence of Choices, glassy synth textures, low strings, slow, curious, loopable

### reconstruct_the_original_agr_179 — Reconstruct The Original Agreement
- **File:** `godot-world-fracture/audio/score/m179/reconstruct_the_original_agr_179.ogg`
- **Direction (your script):** Reconstruct The Original Agreement
- **Prompt:** Mysterious cinematic exploration music, reconstruct the original agreement in The Confluence of Choices, glassy synth textures, low strings, slow, curious, loopable

### find_the_source_of_the_alter_179 — Find The Source Of The Alteration
- **File:** `godot-world-fracture/audio/score/m179/find_the_source_of_the_alter_179.ogg`
- **Direction (your script):** Find The Source Of The Alteration
- **Prompt:** Mysterious cinematic exploration music, find the source of the alteration in The Confluence of Choices, glassy synth textures, low strings, slow, curious, loopable

### defend_the_original_records_179 — Defend The Original Records
- **File:** `godot-world-fracture/audio/score/m179/defend_the_original_records_179.ogg`
- **Direction (your script):** Defend The Original Records
- **Prompt:** Driving hybrid orchestral combat music, defend the original records in The Confluence of Choices, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_confluence_warden_179 — The Confluence Warden
- **File:** `godot-world-fracture/audio/score/m179/the_confluence_warden_179.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Confluence Warden
- **Prompt:** Epic cinematic boss battle music, the confluence warden in The Confluence of Choices, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### hear_the_seventh_founder_s_t_179 — Hear The Seventh Founder's Testimony
- **File:** `godot-world-fracture/audio/score/m179/hear_the_seventh_founder_s_t_179.ogg`
- **Direction (your script):** Hear The Seventh Founder's Testimony
- **Prompt:** Mysterious cinematic exploration music, hear the seventh founder's testimony in The Confluence of Choices, glassy synth textures, low strings, slow, curious, loopable

### the_original_delegation_179 — The Original Delegation
- **File:** `godot-world-fracture/audio/score/m179/the_original_delegation_179.ogg`
- **Direction (your script):** The Original Delegation
- **Prompt:** Mysterious cinematic exploration music, the original delegation in The Confluence of Choices, glassy synth textures, low strings, slow, curious, loopable

## Mission 180 — The First Delegation

### the_people_who_kept_the_reco_180 — The People Who Kept The Record
- **File:** `godot-world-fracture/audio/score/m180/the_people_who_kept_the_reco_180.ogg`
- **Direction (your script):** The People Who Kept The Record
- **Prompt:** Mysterious cinematic exploration music, the people who kept the record in The First Delegation, glassy synth textures, low strings, slow, curious, loopable

### investigate_the_delegation_s_180 — Investigate The Delegation Settlement
- **File:** `godot-world-fracture/audio/score/m180/investigate_the_delegation_s_180.ogg`
- **Direction (your script):** Investigate The Delegation Settlement
- **Prompt:** Mysterious cinematic exploration music, investigate the delegation settlement in The First Delegation, glassy synth textures, low strings, slow, curious, loopable

### recover_the_original_delegat_180 — Recover The Original Delegation
- **File:** `godot-world-fracture/audio/score/m180/recover_the_original_delegat_180.ogg`
- **Direction (your script):** Recover The Original Delegation
- **Prompt:** Mysterious cinematic exploration music, recover the original delegation in The First Delegation, glassy synth textures, low strings, slow, curious, loopable

### trace_the_expanded_authoriza_180 — Trace The Expanded Authorization
- **File:** `godot-world-fracture/audio/score/m180/trace_the_expanded_authoriza_180.ogg`
- **Direction (your script):** Trace The Expanded Authorization
- **Prompt:** Mysterious cinematic exploration music, trace the expanded authorization in The First Delegation, glassy synth textures, low strings, slow, curious, loopable

### find_vaelor_s_personal_recor_180 — Find Vaelor's Personal Record
- **File:** `godot-world-fracture/audio/score/m180/find_vaelor_s_personal_recor_180.ogg`
- **Direction (your script):** Find Vaelor's Personal Record
- **Prompt:** Mysterious cinematic exploration music, find vaelor's personal record in The First Delegation, glassy synth textures, low strings, slow, curious, loopable

### defend_the_archive_from_the__180 — Defend The Archive From The Custodial Response
- **File:** `godot-world-fracture/audio/score/m180/defend_the_archive_from_the__180.ogg`
- **Direction (your script):** Defend The Archive From The Custodial Response
- **Prompt:** Driving hybrid orchestral combat music, defend the archive from the custodial response in The First Delegation, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### discover_what_happened_to_th_180 — Discover What Happened To The Original Custodian
- **File:** `godot-world-fracture/audio/score/m180/discover_what_happened_to_th_180.ogg`
- **Direction (your script):** Discover What Happened To The Original Custodian
- **Prompt:** Mysterious cinematic exploration music, discover what happened to the original custodian in The First Delegation, glassy synth textures, low strings, slow, curious, loopable

### the_delegation_executor_180 — The Delegation Executor
- **File:** `godot-world-fracture/audio/score/m180/the_delegation_executor_180.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Delegation Executor
- **Prompt:** Epic cinematic boss battle music, the delegation executor in The First Delegation, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### the_custodial_exchange_180 — The Custodial Exchange
- **File:** `godot-world-fracture/audio/score/m180/the_custodial_exchange_180.ogg`
- **Direction (your script):** The Custodial Exchange
- **Prompt:** Mysterious cinematic exploration music, the custodial exchange in The First Delegation, glassy synth textures, low strings, slow, curious, loopable

## Mission 181 — The First Authority

### the_chamber_that_cannot_comm_181 — The Chamber That Cannot Command
- **File:** `godot-world-fracture/audio/score/m181/the_chamber_that_cannot_comm_181.ogg`
- **Direction (your script):** The Chamber That Cannot Command
- **Prompt:** Mysterious cinematic exploration music, the chamber that cannot command in The First Authority, glassy synth textures, low strings, slow, curious, loopable

### restore_the_original_access__181 — Restore The Original Access Channels
- **File:** `godot-world-fracture/audio/score/m181/restore_the_original_access__181.ogg`
- **Direction (your script):** Restore The Original Access Channels
- **Prompt:** Mysterious cinematic exploration music, restore the original access channels in The First Authority, glassy synth textures, low strings, slow, curious, loopable

### examine_the_original_authori_181 — Examine The Original Authority Record
- **File:** `godot-world-fracture/audio/score/m181/examine_the_original_authori_181.ogg`
- **Direction (your script):** Examine The Original Authority Record
- **Prompt:** Mysterious cinematic exploration music, examine the original authority record in The First Authority, glassy synth textures, low strings, slow, curious, loopable

### reconstruct_the_secondary_cu_181 — Reconstruct The Secondary Custodian
- **File:** `godot-world-fracture/audio/score/m181/reconstruct_the_secondary_cu_181.ogg`
- **Direction (your script):** Reconstruct The Secondary Custodian
- **Prompt:** Mysterious cinematic exploration music, reconstruct the secondary custodian in The First Authority, glassy synth textures, low strings, slow, curious, loopable

### trace_morrow_s_last_transmis_181 — Trace Morrow's Last Transmission
- **File:** `godot-world-fracture/audio/score/m181/trace_morrow_s_last_transmis_181.ogg`
- **Direction (your script):** Trace Morrow's Last Transmission
- **Prompt:** Mysterious cinematic exploration music, trace morrow's last transmission in The First Authority, glassy synth textures, low strings, slow, curious, loopable

### recover_the_revocation_key_181 — Recover The Revocation Key
- **File:** `godot-world-fracture/audio/score/m181/recover_the_revocation_key_181.ogg`
- **Direction (your script):** Recover The Revocation Key
- **Prompt:** Mysterious cinematic exploration music, recover the revocation key in The First Authority, glassy synth textures, low strings, slow, curious, loopable

### the_authority_engine_181 — The Authority Engine
- **File:** `godot-world-fracture/audio/score/m181/the_authority_engine_181.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Authority Engine
- **Prompt:** Epic cinematic boss battle music, the authority engine in The First Authority, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### recover_the_last_record_of_v_181 — Recover The Last Record Of Vaelor And Morrow
- **File:** `godot-world-fracture/audio/score/m181/recover_the_last_record_of_v_181.ogg`
- **Direction (your script):** Recover The Last Record Of Vaelor And Morrow
- **Prompt:** Mysterious cinematic exploration music, recover the last record of vaelor and morrow in The First Authority, glassy synth textures, low strings, slow, curious, loopable

### the_person_behind_the_signat_181 — The Person Behind The Signature
- **File:** `godot-world-fracture/audio/score/m181/the_person_behind_the_signat_181.ogg`
- **Direction (your script):** The Person Behind The Signature
- **Prompt:** Mysterious cinematic exploration music, the person behind the signature in The First Authority, glassy synth textures, low strings, slow, curious, loopable

## Mission 182 — The Custodial Exchange

### the_place_where_authority_ch_182 — The Place Where Authority Changed Hands
- **File:** `godot-world-fracture/audio/score/m182/the_place_where_authority_ch_182.ogg`
- **Direction (your script):** The Place Where Authority Changed Hands
- **Prompt:** Mysterious cinematic exploration music, the place where authority changed hands in The Custodial Exchange, glassy synth textures, low strings, slow, curious, loopable

### enter_the_custodial_exchange_182 — Enter the Custodial Exchange
- **File:** `godot-world-fracture/audio/score/m182/enter_the_custodial_exchange_182.ogg`
- **Direction (your script):** Enter the Custodial Exchange
- **Prompt:** Cinematic tension, enter the custodial exchange in The Custodial Exchange, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### recover_the_transfer_record_182 — Recover the Transfer Record
- **File:** `godot-world-fracture/audio/score/m182/recover_the_transfer_record_182.ogg`
- **Direction (your script):** Recover the Transfer Record
- **Prompt:** Mysterious cinematic exploration music, recover the transfer record in The Custodial Exchange, glassy synth textures, low strings, slow, curious, loopable

### find_the_revocation_chamber_182 — Find the Revocation Chamber
- **File:** `godot-world-fracture/audio/score/m182/find_the_revocation_chamber_182.ogg`
- **Direction (your script):** Find the Revocation Chamber
- **Prompt:** Mysterious cinematic exploration music, find the revocation chamber in The Custodial Exchange, glassy synth textures, low strings, slow, curious, loopable

### morrow_182 — Morrow
- **File:** `godot-world-fracture/audio/score/m182/morrow_182.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** Morrow
- **Prompt:** Epic cinematic boss battle music, morrow in The Custodial Exchange, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### restore_the_original_revocat_182 — Restore the Original Revocation Request
- **File:** `godot-world-fracture/audio/score/m182/restore_the_original_revocat_182.ogg`
- **Direction (your script):** Restore the Original Revocation Request
- **Prompt:** Mysterious cinematic exploration music, restore the original revocation request in The Custodial Exchange, glassy synth textures, low strings, slow, curious, loopable

### the_responsibility_to_let_go_182 — The Responsibility to Let Go
- **File:** `godot-world-fracture/audio/score/m182/the_responsibility_to_let_go_182.ogg`
- **Direction (your script):** The Responsibility to Let Go
- **Prompt:** Mysterious cinematic exploration music, the responsibility to let go in The Custodial Exchange, glassy synth textures, low strings, slow, curious, loopable

## Mission 183 — The Witness Station

### a_signal_older_than_the_agre_183 — A Signal Older Than the Agreement
- **File:** `godot-world-fracture/audio/score/m183/a_signal_older_than_the_agre_183.ogg`
- **Direction (your script):** A Signal Older Than the Agreement
- **Prompt:** Mysterious cinematic exploration music, a signal older than the agreement in The Witness Station, glassy synth textures, low strings, slow, curious, loopable

### enter_the_witness_station_183 — Enter the Witness Station
- **File:** `godot-world-fracture/audio/score/m183/enter_the_witness_station_183.ogg`
- **Direction (your script):** Enter the Witness Station
- **Prompt:** Cinematic tension, enter the witness station in The Witness Station, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### recover_the_first_observatio_183 — Recover the First Observation Record
- **File:** `godot-world-fracture/audio/score/m183/recover_the_first_observatio_183.ogg`
- **Direction (your script):** Recover the First Observation Record
- **Prompt:** Mysterious cinematic exploration music, recover the first observation record in The Witness Station, glassy synth textures, low strings, slow, curious, loopable

### restore_the_seven_observatio_183 — Restore the Seven Observation Columns
- **File:** `godot-world-fracture/audio/score/m183/restore_the_seven_observatio_183.ogg`
- **Direction (your script):** Restore the Seven Observation Columns
- **Prompt:** Mysterious cinematic exploration music, restore the seven observation columns in The Witness Station, glassy synth textures, low strings, slow, curious, loopable

### find_the_original_witness_183 — Find the Original Witness
- **File:** `godot-world-fracture/audio/score/m183/find_the_original_witness_183.ogg`
- **Direction (your script):** Find the Original Witness
- **Prompt:** Mysterious cinematic exploration music, find the original witness in The Witness Station, glassy synth textures, low strings, slow, curious, loopable

### defend_the_witness_record_183 — The Witness Suppressor
- **File:** `godot-world-fracture/audio/score/m183/defend_the_witness_record_183.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Witness Suppressor
- **Prompt:** Epic cinematic boss battle music, the witness suppressor in The Witness Station, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### open_the_final_observation_183 — Open the Final Observation
- **File:** `godot-world-fracture/audio/score/m183/open_the_final_observation_183.ogg`
- **Direction (your script):** Open the Final Observation
- **Prompt:** Mysterious cinematic exploration music, open the final observation in The Witness Station, glassy synth textures, low strings, slow, curious, loopable

### the_thing_beyond_observation_183 — The Thing Beyond Observation
- **File:** `godot-world-fracture/audio/score/m183/the_thing_beyond_observation_183.ogg`
- **Direction (your script):** The Thing Beyond Observation
- **Prompt:** Mysterious cinematic exploration music, the thing beyond observation in The Witness Station, glassy synth textures, low strings, slow, curious, loopable

## Mission 184 — The Outer Listening Point

### beyond_the_last_recorded_pla_184 — Beyond the Last Recorded Place
- **File:** `godot-world-fracture/audio/score/m184/beyond_the_last_recorded_pla_184.ogg`
- **Direction (your script):** Beyond the Last Recorded Place
- **Prompt:** Mysterious cinematic exploration music, beyond the last recorded place in The Outer Listening Point, glassy synth textures, low strings, slow, curious, loopable

### secure_the_approach_184 — Secure the Approach
- **File:** `godot-world-fracture/audio/score/m184/secure_the_approach_184.ogg`
- **Direction (your script):** Secure the Approach
- **Prompt:** Driving hybrid orchestral combat music, secure the approach in The Outer Listening Point, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### reconstruct_the_listening_re_184 — Reconstruct the Listening Records
- **File:** `godot-world-fracture/audio/score/m184/reconstruct_the_listening_re_184.ogg`
- **Direction (your script):** Reconstruct the Listening Records
- **Prompt:** Mysterious cinematic exploration music, reconstruct the listening records in The Outer Listening Point, glassy synth textures, low strings, slow, curious, loopable

### restore_the_outer_listening__184 — Restore the Outer Listening Array
- **File:** `godot-world-fracture/audio/score/m184/restore_the_outer_listening__184.ogg`
- **Direction (your script):** Restore the Outer Listening Array
- **Prompt:** Mysterious cinematic exploration music, restore the outer listening array in The Outer Listening Point, glassy synth textures, low strings, slow, curious, loopable

### investigate_the_unsent_messa_184 — Investigate the Unsent Message
- **File:** `godot-world-fracture/audio/score/m184/investigate_the_unsent_messa_184.ogg`
- **Direction (your script):** Investigate the Unsent Message
- **Prompt:** Mysterious cinematic exploration music, investigate the unsent message in The Outer Listening Point, glassy synth textures, low strings, slow, curious, loopable

### the_listening_array_from_mer_184 — The Echo Assembler
- **File:** `godot-world-fracture/audio/score/m184/the_listening_array_from_mer_184.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Echo Assembler
- **Prompt:** Epic cinematic boss battle music, the echo assembler in The Outer Listening Point, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### receive_the_first_direct_res_184 — Receive the First Direct Response
- **File:** `godot-world-fracture/audio/score/m184/receive_the_first_direct_res_184.ogg`
- **Direction (your script):** Receive the First Direct Response
- **Prompt:** Mysterious cinematic exploration music, receive the first direct response in The Outer Listening Point, glassy synth textures, low strings, slow, curious, loopable

### the_difference_between_near__184 — The Difference Between Near and Beyond
- **File:** `godot-world-fracture/audio/score/m184/the_difference_between_near__184.ogg`
- **Direction (your script):** The Difference Between Near and Beyond
- **Prompt:** Mysterious cinematic exploration music, the difference between near and beyond in The Outer Listening Point, glassy synth textures, low strings, slow, curious, loopable

## Mission 185 — The Far Boundary

### the_distance_between_worlds_185 — The Distance Between Worlds
- **File:** `godot-world-fracture/audio/score/m185/the_distance_between_worlds_185.ogg`
- **Direction (your script):** The Distance Between Worlds
- **Prompt:** Mysterious cinematic exploration music, the distance between worlds in The Far Boundary, glassy synth textures, low strings, slow, curious, loopable

### cross_the_far_boundary_185 — Cross the Far Boundary
- **File:** `godot-world-fracture/audio/score/m185/cross_the_far_boundary_185.ogg`
- **Direction (your script):** Cross the Far Boundary
- **Prompt:** Cinematic tension, cross the far boundary in The Far Boundary, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### investigate_the_twelve_fragm_185 — Investigate the Twelve Fragments
- **File:** `godot-world-fracture/audio/score/m185/investigate_the_twelve_fragm_185.ogg`
- **Direction (your script):** Investigate the Twelve Fragments
- **Prompt:** Mysterious cinematic exploration music, investigate the twelve fragments in The Far Boundary, glassy synth textures, low strings, slow, curious, loopable

### restore_the_central_survey_p_185 — Restore the Central Survey Platform
- **File:** `godot-world-fracture/audio/score/m185/restore_the_central_survey_p_185.ogg`
- **Direction (your script):** Restore the Central Survey Platform
- **Prompt:** Mysterious cinematic exploration music, restore the central survey platform in The Far Boundary, glassy synth textures, low strings, slow, curious, loopable

### discover_the_original_purpos_185 — Discover the Original Purpose of the Far Boundary
- **File:** `godot-world-fracture/audio/score/m185/discover_the_original_purpos_185.ogg`
- **Direction (your script):** Discover the Original Purpose of the Far Boundary
- **Prompt:** Mysterious cinematic exploration music, discover the original purpose of the far boundary in The Far Boundary, glassy synth textures, low strings, slow, curious, loopable

### enter_the_transfer_archive_185 — Enter the Transfer Archive
- **File:** `godot-world-fracture/audio/score/m185/enter_the_transfer_archive_185.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** Enter the Transfer Archive
- **Prompt:** Epic cinematic boss battle music, enter the transfer archive in The Far Boundary, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### recover_the_original_transfe_185 — Recover the Original Transfer Archive
- **File:** `godot-world-fracture/audio/score/m185/recover_the_original_transfe_185.ogg`
- **Direction (your script):** Recover the Original Transfer Archive
- **Prompt:** Mysterious cinematic exploration music, recover the original transfer archive in The Far Boundary, glassy synth textures, low strings, slow, curious, loopable

### forty_seven_unanswered_choic_185 — Forty-Seven Unanswered Choices
- **File:** `godot-world-fracture/audio/score/m185/forty_seven_unanswered_choic_185.ogg`
- **Direction (your script):** Forty-Seven Unanswered Choices
- **Prompt:** Mysterious cinematic exploration music, forty-seven unanswered choices in The Far Boundary, glassy synth textures, low strings, slow, curious, loopable

## Mission 186 — The Settlement Beneath the White Garden

### the_people_who_kept_the_reco_186 — The People Who Kept the Record
- **File:** `godot-world-fracture/audio/score/m186/the_people_who_kept_the_reco_186.ogg`
- **Direction (your script):** The People Who Kept the Record
- **Prompt:** Mysterious cinematic exploration music, the people who kept the record in The Settlement Beneath the White Garden, glassy synth textures, low strings, slow, curious, loopable

### enter_the_settlement_186 — Enter the Settlement
- **File:** `godot-world-fracture/audio/score/m186/enter_the_settlement_186.ogg`
- **Direction (your script):** Enter the Settlement
- **Prompt:** Cinematic tension, enter the settlement in The Settlement Beneath the White Garden, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### examine_the_settlement_s_his_186 — Examine the Settlement's Historical Records
- **File:** `godot-world-fracture/audio/score/m186/examine_the_settlement_s_his_186.ogg`
- **Direction (your script):** Examine the Settlement's Historical Records
- **Prompt:** Mysterious cinematic exploration music, examine the settlement's historical records in The Settlement Beneath the White Garden, glassy synth textures, low strings, slow, curious, loopable

### recover_the_founders_artifac_186 — Recover the Founders' Artifact
- **File:** `godot-world-fracture/audio/score/m186/recover_the_founders_artifac_186.ogg`
- **Direction (your script):** Recover the Founders' Artifact
- **Prompt:** Mysterious cinematic exploration music, recover the founders' artifact in The Settlement Beneath the White Garden, glassy synth textures, low strings, slow, curious, loopable

### reconstruct_the_first_contac_186 — Reconstruct the First Contact Record
- **File:** `godot-world-fracture/audio/score/m186/reconstruct_the_first_contac_186.ogg`
- **Direction (your script):** Reconstruct the First Contact Record
- **Prompt:** Mysterious cinematic exploration music, reconstruct the first contact record in The Settlement Beneath the White Garden, glassy synth textures, low strings, slow, curious, loopable

### the_archive_reclamation_186 — The Archive Reclamation
- **File:** `godot-world-fracture/audio/score/m186/the_archive_reclamation_186.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Archive Reclamation
- **Prompt:** Epic cinematic boss battle music, the archive reclamation in The Settlement Beneath the White Garden, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### hear_the_original_warning_186 — Hear the Original Warning
- **File:** `godot-world-fracture/audio/score/m186/hear_the_original_warning_186.ogg`
- **Direction (your script):** Hear the Original Warning
- **Prompt:** Mysterious cinematic exploration music, hear the original warning in The Settlement Beneath the White Garden, glassy synth textures, low strings, slow, curious, loopable

### the_people_before_the_bounda_186 — The People Before the Boundary
- **File:** `godot-world-fracture/audio/score/m186/the_people_before_the_bounda_186.ogg`
- **Direction (your script):** The People Before the Boundary
- **Prompt:** Mysterious cinematic exploration music, the people before the boundary in The Settlement Beneath the White Garden, glassy synth textures, low strings, slow, curious, loopable

## Mission 187 — The Place of First Listening

### before_anyone_had_authority_187 — Before Anyone Had Authority
- **File:** `godot-world-fracture/audio/score/m187/before_anyone_had_authority_187.ogg`
- **Direction (your script):** Before Anyone Had Authority
- **Prompt:** Mysterious cinematic exploration music, before anyone had authority in The Place of First Listening, glassy synth textures, low strings, slow, curious, loopable

### restore_the_seven_gathering__187 — Restore the Seven Gathering Paths
- **File:** `godot-world-fracture/audio/score/m187/restore_the_seven_gathering__187.ogg`
- **Direction (your script):** Restore the Seven Gathering Paths
- **Prompt:** Mysterious cinematic exploration music, restore the seven gathering paths in The Place of First Listening, glassy synth textures, low strings, slow, curious, loopable

### hear_the_six_accounts_187 — Hear the Six Accounts
- **File:** `godot-world-fracture/audio/score/m187/hear_the_six_accounts_187.ogg`
- **Direction (your script):** Hear the Six Accounts
- **Prompt:** Mysterious cinematic exploration music, hear the six accounts in The Place of First Listening, glassy synth textures, low strings, slow, curious, loopable

### open_the_seventh_path_187 — Open the Seventh Path
- **File:** `godot-world-fracture/audio/score/m187/open_the_seventh_path_187.ogg`
- **Direction (your script):** Open the Seventh Path
- **Prompt:** Mysterious cinematic exploration music, open the seventh path in The Place of First Listening, glassy synth textures, low strings, slow, curious, loopable

### discover_the_original_decisi_187 — Discover the Original Decision
- **File:** `godot-world-fracture/audio/score/m187/discover_the_original_decisi_187.ogg`
- **Direction (your script):** Discover the Original Decision
- **Prompt:** Mysterious cinematic exploration music, discover the original decision in The Place of First Listening, glassy synth textures, low strings, slow, curious, loopable

### defend_the_original_decision_187 — The Assembly Judicator
- **File:** `godot-world-fracture/audio/score/m187/defend_the_original_decision_187.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Assembly Judicator
- **Prompt:** Epic cinematic boss battle music, the assembly judicator in The Place of First Listening, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### meet_the_last_original_witne_187 — Meet the Last Original Witness
- **File:** `godot-world-fracture/audio/score/m187/meet_the_last_original_witne_187.ogg`
- **Direction (your script):** Meet the Last Original Witness
- **Prompt:** Mysterious cinematic exploration music, meet the last original witness in The Place of First Listening, glassy synth textures, low strings, slow, curious, loopable

### the_warning_without_evidence_187 — The Warning Without Evidence
- **File:** `godot-world-fracture/audio/score/m187/the_warning_without_evidence_187.ogg`
- **Direction (your script):** The Warning Without Evidence
- **Prompt:** Mysterious cinematic exploration music, the warning without evidence in The Place of First Listening, glassy synth textures, low strings, slow, curious, loopable

## Mission 188 — The First Instruction Vault

### a_message_without_an_author_188 — A Message Without an Author
- **File:** `godot-world-fracture/audio/score/m188/a_message_without_an_author_188.ogg`
- **Direction (your script):** A Message Without an Author
- **Prompt:** Mysterious cinematic exploration music, a message without an author in The First Instruction Vault, glassy synth textures, low strings, slow, curious, loopable

### enter_the_sixfold_vault_188 — Enter the Sixfold Vault
- **File:** `godot-world-fracture/audio/score/m188/enter_the_sixfold_vault_188.ogg`
- **Direction (your script):** Enter the Sixfold Vault
- **Prompt:** Cinematic tension, enter the sixfold vault in The First Instruction Vault, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### reconstruct_the_first_recept_188 — Reconstruct the First Reception
- **File:** `godot-world-fracture/audio/score/m188/reconstruct_the_first_recept_188.ogg`
- **Direction (your script):** Reconstruct the First Reception
- **Prompt:** Mysterious cinematic exploration music, reconstruct the first reception in The First Instruction Vault, glassy synth textures, low strings, slow, curious, loopable

### find_the_original_instructio_188 — Find the Original Instruction
- **File:** `godot-world-fracture/audio/score/m188/find_the_original_instructio_188.ogg`
- **Direction (your script):** Find the Original Instruction
- **Prompt:** Mysterious cinematic exploration music, find the original instruction in The First Instruction Vault, glassy synth textures, low strings, slow, curious, loopable

### identify_the_first_receiver_188 — Identify the First Receiver
- **File:** `godot-world-fracture/audio/score/m188/identify_the_first_receiver_188.ogg`
- **Direction (your script):** Identify the First Receiver
- **Prompt:** Mysterious cinematic exploration music, identify the first receiver in The First Instruction Vault, glassy synth textures, low strings, slow, curious, loopable

### the_receiver_s_warden_188 — The Instruction Warden
- **File:** `godot-world-fracture/audio/score/m188/the_receiver_s_warden_188.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Instruction Warden
- **Prompt:** Epic cinematic boss battle music, the instruction warden in The First Instruction Vault, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### recover_the_amendment_s_orig_188 — Recover the Amendment's Origin
- **File:** `godot-world-fracture/audio/score/m188/recover_the_amendment_s_orig_188.ogg`
- **Direction (your script):** Recover the Amendment's Origin
- **Prompt:** Mysterious cinematic exploration music, recover the amendment's origin in The First Instruction Vault, glassy synth textures, low strings, slow, curious, loopable

### the_difference_between_a_war_188 — The Difference Between a Warning and a Command
- **File:** `godot-world-fracture/audio/score/m188/the_difference_between_a_war_188.ogg`
- **Direction (your script):** The Difference Between a Warning and a Command
- **Prompt:** Mysterious cinematic exploration music, the difference between a warning and a command in The First Instruction Vault, glassy synth textures, low strings, slow, curious, loopable

## Mission 189 — The Chamber of Unfinished Answers

### the_people_who_needed_an_ans_189 — The People Who Needed an Answer
- **File:** `godot-world-fracture/audio/score/m189/the_people_who_needed_an_ans_189.ogg`
- **Direction (your script):** The People Who Needed an Answer
- **Prompt:** Mysterious cinematic exploration music, the people who needed an answer in The Chamber of Unfinished Answers, glassy synth textures, low strings, slow, curious, loopable

### establish_contact_with_the_c_189 — Establish Contact with the Chamber's Residents
- **File:** `godot-world-fracture/audio/score/m189/establish_contact_with_the_c_189.ogg`
- **Direction (your script):** Establish Contact with the Chamber's Residents
- **Prompt:** Cinematic tension, establish contact with the chamber's residents in The Chamber of Unfinished Answers, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### recover_the_original_settlem_189 — Recover the Original Settlement Agreement
- **File:** `godot-world-fracture/audio/score/m189/recover_the_original_settlem_189.ogg`
- **Direction (your script):** Recover the Original Settlement Agreement
- **Prompt:** Mysterious cinematic exploration music, recover the original settlement agreement in The Chamber of Unfinished Answers, glassy synth textures, low strings, slow, curious, loopable

### enter_the_interpretation_win_189 — Enter the Interpretation Wing
- **File:** `godot-world-fracture/audio/score/m189/enter_the_interpretation_win_189.ogg`
- **Direction (your script):** Enter the Interpretation Wing
- **Prompt:** Cinematic tension, enter the interpretation wing in The Chamber of Unfinished Answers, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### locate_selene_arct_s_final_t_189 — Locate Selene Arct's Final Testimony
- **File:** `godot-world-fracture/audio/score/m189/locate_selene_arct_s_final_t_189.ogg`
- **Direction (your script):** Locate Selene Arct's Final Testimony
- **Prompt:** Mysterious cinematic exploration music, locate selene arct's final testimony in The Chamber of Unfinished Answers, glassy synth textures, low strings, slow, curious, loopable

### descend_into_the_lower_chamb_189 — Descend into the Lower Chamber
- **File:** `godot-world-fracture/audio/score/m189/descend_into_the_lower_chamb_189.ogg`
- **Direction (your script):** Descend into the Lower Chamber
- **Prompt:** Cinematic tension, descend into the lower chamber in The Chamber of Unfinished Answers, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### the_continuance_interpreter_189 — The Continuance Interpreter
- **File:** `godot-world-fracture/audio/score/m189/the_continuance_interpreter_189.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Continuance Interpreter
- **Prompt:** Epic cinematic boss battle music, the continuance interpreter in The Chamber of Unfinished Answers, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### hear_the_second_transmission_189 — Hear the Second Transmission
- **File:** `godot-world-fracture/audio/score/m189/hear_the_second_transmission_189.ogg`
- **Direction (your script):** Hear the Second Transmission
- **Prompt:** Mysterious cinematic exploration music, hear the second transmission in The Chamber of Unfinished Answers, glassy synth textures, low strings, slow, curious, loopable

### the_question_that_was_never__189 — The Question That Was Never Answered
- **File:** `godot-world-fracture/audio/score/m189/the_question_that_was_never__189.ogg`
- **Direction (your script):** The Question That Was Never Answered
- **Prompt:** Mysterious cinematic exploration music, the question that was never answered in The Chamber of Unfinished Answers, glassy synth textures, low strings, slow, curious, loopable

## Mission 190 — The Unrecorded Origin

### before_the_first_record_190 — Before the First Record
- **File:** `godot-world-fracture/audio/score/m190/before_the_first_record_190.ogg`
- **Direction (your script):** Before the First Record
- **Prompt:** Mysterious cinematic exploration music, before the first record in The Unrecorded Origin, glassy synth textures, low strings, slow, curious, loopable

### establish_a_landing_zone_190 — Establish a Landing Zone
- **File:** `godot-world-fracture/audio/score/m190/establish_a_landing_zone_190.ogg`
- **Direction (your script):** Establish a Landing Zone
- **Prompt:** Cinematic tension, establish a landing zone in The Unrecorded Origin, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### explore_the_first_landscape_190 — Explore the First Landscape
- **File:** `godot-world-fracture/audio/score/m190/explore_the_first_landscape_190.ogg`
- **Direction (your script):** Explore the First Landscape
- **Prompt:** Mysterious cinematic exploration music, explore the first landscape in The Unrecorded Origin, glassy synth textures, low strings, slow, curious, loopable

### find_the_first_inhabitants_190 — Find the First Inhabitants
- **File:** `godot-world-fracture/audio/score/m190/find_the_first_inhabitants_190.ogg`
- **Direction (your script):** Find the First Inhabitants
- **Prompt:** Mysterious cinematic exploration music, find the first inhabitants in The Unrecorded Origin, glassy synth textures, low strings, slow, curious, loopable

### recover_the_first_inhabitant_190 — Recover the First Inhabitant Records
- **File:** `godot-world-fracture/audio/score/m190/recover_the_first_inhabitant_190.ogg`
- **Direction (your script):** Recover the First Inhabitant Records
- **Prompt:** Mysterious cinematic exploration music, recover the first inhabitant records in The Unrecorded Origin, glassy synth textures, low strings, slow, curious, loopable

### investigate_the_first_observ_190 — Investigate the First Observation
- **File:** `godot-world-fracture/audio/score/m190/investigate_the_first_observ_190.ogg`
- **Direction (your script):** Investigate the First Observation
- **Prompt:** Mysterious cinematic exploration music, investigate the first observation in The Unrecorded Origin, glassy synth textures, low strings, slow, curious, loopable

### defend_the_living_settlement_190 — Defend the Living Settlement
- **File:** `godot-world-fracture/audio/score/m190/defend_the_living_settlement_190.ogg`
- **Direction (your script):** Defend the Living Settlement
- **Prompt:** Driving hybrid orchestral combat music, defend the living settlement in The Unrecorded Origin, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### enter_the_first_origin_chamb_190 — The Origin Custodian
- **File:** `godot-world-fracture/audio/score/m190/enter_the_first_origin_chamb_190.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Origin Custodian
- **Prompt:** Epic cinematic boss battle music, the origin custodian in The Unrecorded Origin, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### recover_the_first_account_190 — Recover the First Account
- **File:** `godot-world-fracture/audio/score/m190/recover_the_first_account_190.ogg`
- **Direction (your script):** Recover the First Account
- **Prompt:** Mysterious cinematic exploration music, recover the first account in The Unrecorded Origin, glassy synth textures, low strings, slow, curious, loopable

### the_people_before_the_resear_190 — The People Before the Researchers
- **File:** `godot-world-fracture/audio/score/m190/the_people_before_the_resear_190.ogg`
- **Direction (your script):** The People Before the Researchers
- **Prompt:** Mysterious cinematic exploration music, the people before the researchers in The Unrecorded Origin, glassy synth textures, low strings, slow, curious, loopable

## Mission 191 — The Place Before the World

### beneath_the_beginning_191 — Beneath the Beginning
- **File:** `godot-world-fracture/audio/score/m191/beneath_the_beginning_191.ogg`
- **Direction (your script):** Beneath the Beginning
- **Prompt:** Mysterious cinematic exploration music, beneath the beginning in The Place Before the World, glassy synth textures, low strings, slow, curious, loopable

### descend_beneath_the_unrecord_191 — Descend Beneath the Unrecorded Origin
- **File:** `godot-world-fracture/audio/score/m191/descend_beneath_the_unrecord_191.ogg`
- **Direction (your script):** Descend Beneath the Unrecorded Origin
- **Prompt:** Cinematic tension, descend beneath the unrecorded origin in The Place Before the World, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### recover_the_three_earliest_r_191 — Recover the Three Earliest Records
- **File:** `godot-world-fracture/audio/score/m191/recover_the_three_earliest_r_191.ogg`
- **Direction (your script):** Recover the Three Earliest Records
- **Prompt:** Mysterious cinematic exploration music, recover the three earliest records in The Place Before the World, glassy synth textures, low strings, slow, curious, loopable

### enter_the_first_presence_cha_191 — Enter the First Presence Chamber
- **File:** `godot-world-fracture/audio/score/m191/enter_the_first_presence_cha_191.ogg`
- **Direction (your script):** Enter the First Presence Chamber
- **Prompt:** Cinematic tension, enter the first presence chamber in The Place Before the World, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### witness_the_first_transforma_191 — Witness the First Transformation
- **File:** `godot-world-fracture/audio/score/m191/witness_the_first_transforma_191.ogg`
- **Direction (your script):** Witness the First Transformation
- **Prompt:** Mysterious cinematic exploration music, witness the first transformation in The Place Before the World, glassy synth textures, low strings, slow, curious, loopable

### discover_the_unfinished_reco_191 — Discover the Unfinished Record
- **File:** `godot-world-fracture/audio/score/m191/discover_the_unfinished_reco_191.ogg`
- **Direction (your script):** Discover the Unfinished Record
- **Prompt:** Mysterious cinematic exploration music, discover the unfinished record in The Place Before the World, glassy synth textures, low strings, slow, curious, loopable

### defend_the_original_witness__191 — The First Assumption
- **File:** `godot-world-fracture/audio/score/m191/defend_the_original_witness__191.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The First Assumption
- **Prompt:** Epic cinematic boss battle music, the first assumption in The Place Before the World, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### ask_the_presence_about_exter_191 — Ask the Presence About External Reference 01
- **File:** `godot-world-fracture/audio/score/m191/ask_the_presence_about_exter_191.ogg`
- **Direction (your script):** Ask the Presence About External Reference 01
- **Prompt:** Mysterious cinematic exploration music, ask the presence about external reference 01 in The Place Before the World, glassy synth textures, low strings, slow, curious, loopable

### the_beginning_remains_unfini_191 — The Beginning Remains Unfinished
- **File:** `godot-world-fracture/audio/score/m191/the_beginning_remains_unfini_191.ogg`
- **Direction (your script):** The Beginning Remains Unfinished
- **Prompt:** Mysterious cinematic exploration music, the beginning remains unfinished in The Place Before the World, glassy synth textures, low strings, slow, curious, loopable

## Mission 192 — The First Inheritance Archive

### what_was_left_behind_192 — What Was Left Behind
- **File:** `godot-world-fracture/audio/score/m192/what_was_left_behind_192.ogg`
- **Direction (your script):** What Was Left Behind
- **Prompt:** Mysterious cinematic exploration music, what was left behind in The First Inheritance Archive, glassy synth textures, low strings, slow, curious, loopable

### enter_the_inheritance_distri_192 — Enter the Inheritance District
- **File:** `godot-world-fracture/audio/score/m192/enter_the_inheritance_distri_192.ogg`
- **Direction (your script):** Enter the Inheritance District
- **Prompt:** Cinematic tension, enter the inheritance district in The First Inheritance Archive, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### recover_the_inheritance_char_192 — Recover the Inheritance Charter
- **File:** `godot-world-fracture/audio/score/m192/recover_the_inheritance_char_192.ogg`
- **Direction (your script):** Recover the Inheritance Charter
- **Prompt:** Mysterious cinematic exploration music, recover the inheritance charter in The First Inheritance Archive, glassy synth textures, low strings, slow, curious, loopable

### investigate_the_seven_inheri_192 — Investigate the Seven Inheritance Chambers
- **File:** `godot-world-fracture/audio/score/m192/investigate_the_seven_inheri_192.ogg`
- **Direction (your script):** Investigate the Seven Inheritance Chambers
- **Prompt:** Mysterious cinematic exploration music, investigate the seven inheritance chambers in The First Inheritance Archive, glassy synth textures, low strings, slow, curious, loopable

### find_the_first_inheritors_192 — Find the First Inheritors
- **File:** `godot-world-fracture/audio/score/m192/find_the_first_inheritors_192.ogg`
- **Direction (your script):** Find the First Inheritors
- **Prompt:** Mysterious cinematic exploration music, find the first inheritors in The First Inheritance Archive, glassy synth textures, low strings, slow, curious, loopable

### discover_the_broken_custody__192 — Discover the Broken Custody Line
- **File:** `godot-world-fracture/audio/score/m192/discover_the_broken_custody__192.ogg`
- **Direction (your script):** Discover the Broken Custody Line
- **Prompt:** Mysterious cinematic exploration music, discover the broken custody line in The First Inheritance Archive, glassy synth textures, low strings, slow, curious, loopable

### confront_the_inheritance_cou_192 — Confront the Inheritance Council
- **File:** `godot-world-fracture/audio/score/m192/confront_the_inheritance_cou_192.ogg`
- **Direction (your script):** Confront the Inheritance Council
- **Prompt:** Driving hybrid orchestral combat music, confront the inheritance council in The First Inheritance Archive, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_inheritance_council_s_gu_192 — The Legacy Executor
- **File:** `godot-world-fracture/audio/score/m192/the_inheritance_council_s_gu_192.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Legacy Executor
- **Prompt:** Epic cinematic boss battle music, the legacy executor in The First Inheritance Archive, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### recover_the_original_custody_192 — Recover the Original Custody Decision
- **File:** `godot-world-fracture/audio/score/m192/recover_the_original_custody_192.ogg`
- **Direction (your script):** Recover the Original Custody Decision
- **Prompt:** Mysterious cinematic exploration music, recover the original custody decision in The First Inheritance Archive, glassy synth textures, low strings, slow, curious, loopable

### the_right_to_leave_192 — The Right to Leave
- **File:** `godot-world-fracture/audio/score/m192/the_right_to_leave_192.ogg`
- **Direction (your script):** The Right to Leave
- **Prompt:** Mysterious cinematic exploration music, the right to leave in The First Inheritance Archive, glassy synth textures, low strings, slow, curious, loopable

## Mission 193 — The First Departure Site

### the_road_left_open_193 — The Road Left Open
- **File:** `godot-world-fracture/audio/score/m193/the_road_left_open_193.ogg`
- **Direction (your script):** The Road Left Open
- **Prompt:** Mysterious cinematic exploration music, the road left open in The First Departure Site, glassy synth textures, low strings, slow, curious, loopable

### enter_the_departure_site_193 — Enter The Departure Site
- **File:** `godot-world-fracture/audio/score/m193/enter_the_departure_site_193.ogg`
- **Direction (your script):** Enter The Departure Site
- **Prompt:** Cinematic tension, enter the departure site in The First Departure Site, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### recover_the_seven_departure__193 — Recover The Seven Departure Records
- **File:** `godot-world-fracture/audio/score/m193/recover_the_seven_departure__193.ogg`
- **Direction (your script):** Recover The Seven Departure Records
- **Prompt:** Mysterious cinematic exploration music, recover the seven departure records in The First Departure Site, glassy synth textures, low strings, slow, curious, loopable

### find_the_living_settlement_193 — Find The Living Settlement
- **File:** `godot-world-fracture/audio/score/m193/find_the_living_settlement_193.ogg`
- **Direction (your script):** Find The Living Settlement
- **Prompt:** Mysterious cinematic exploration music, find the living settlement in The First Departure Site, glassy synth textures, low strings, slow, curious, loopable

### earn_the_settlement_s_trust_193 — Earn The Settlement's Trust
- **File:** `godot-world-fracture/audio/score/m193/earn_the_settlement_s_trust_193.ogg`
- **Direction (your script):** Earn The Settlement's Trust
- **Prompt:** Mysterious cinematic exploration music, earn the settlement's trust in The First Departure Site, glassy synth textures, low strings, slow, curious, loopable

### earn_the_settlement_s_trust__193 — Earn The Settlement's Trust — Combat
- **File:** `godot-world-fracture/audio/score/m193/earn_the_settlement_s_trust__193.ogg`
- **Direction (your script):** Earn The Settlement's Trust — Combat
- **Prompt:** Driving hybrid orchestral combat music, earn the settlement's trust — combat in The First Departure Site, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### meet_the_first_departure_wit_193 — Meet The First Departure Witness
- **File:** `godot-world-fracture/audio/score/m193/meet_the_first_departure_wit_193.ogg`
- **Direction (your script):** Meet The First Departure Witness
- **Prompt:** Mysterious cinematic exploration music, meet the first departure witness in The First Departure Site, glassy synth textures, low strings, slow, curious, loopable

### defend_the_unfinished_accoun_193 — Departure Warden
- **File:** `godot-world-fracture/audio/score/m193/defend_the_unfinished_accoun_193.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** Departure Warden
- **Prompt:** Epic cinematic boss battle music, departure warden in The First Departure Site, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### play_the_first_arrival_accou_193 — Play The First Arrival Account
- **File:** `godot-world-fracture/audio/score/m193/play_the_first_arrival_accou_193.ogg`
- **Direction (your script):** Play The First Arrival Account
- **Prompt:** Mysterious cinematic exploration music, play the first arrival account in The First Departure Site, glassy synth textures, low strings, slow, curious, loopable

### the_right_to_continue_193 — The Right To Continue
- **File:** `godot-world-fracture/audio/score/m193/the_right_to_continue_193.ogg`
- **Direction (your script):** The Right To Continue
- **Prompt:** Mysterious cinematic exploration music, the right to continue in The First Departure Site, glassy synth textures, low strings, slow, curious, loopable

## Mission 194 — The First Witness Structure

### a_place_that_does_not_rememb_194 — A Place That Does Not Remember
- **File:** `godot-world-fracture/audio/score/m194/a_place_that_does_not_rememb_194.ogg`
- **Direction (your script):** A Place That Does Not Remember
- **Prompt:** Mysterious cinematic exploration music, a place that does not remember in The First Witness Structure, glassy synth textures, low strings, slow, curious, loopable

### access_the_first_witness_str_194 — Access The First Witness Structure
- **File:** `godot-world-fracture/audio/score/m194/access_the_first_witness_str_194.ogg`
- **Direction (your script):** Access The First Witness Structure
- **Prompt:** Mysterious cinematic exploration music, access the first witness structure in The First Witness Structure, glassy synth textures, low strings, slow, curious, loopable

### access_the_first_witness_str_b_194 — Access The First Witness Structure — Combat
- **File:** `godot-world-fracture/audio/score/m194/access_the_first_witness_str_b_194.ogg`
- **Direction (your script):** Access The First Witness Structure — Combat
- **Prompt:** Driving hybrid orchestral combat music, access the first witness structure — combat in The First Witness Structure, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### restore_the_original_observa_194 — Restore The Original Observation Records
- **File:** `godot-world-fracture/audio/score/m194/restore_the_original_observa_194.ogg`
- **Direction (your script):** Restore The Original Observation Records
- **Prompt:** Mysterious cinematic exploration music, restore the original observation records in The First Witness Structure, glassy synth textures, low strings, slow, curious, loopable

### examine_the_empty_witness_ch_194 — Examine The Empty Witness Chamber
- **File:** `godot-world-fracture/audio/score/m194/examine_the_empty_witness_ch_194.ogg`
- **Direction (your script):** Examine The Empty Witness Chamber
- **Prompt:** Mysterious cinematic exploration music, examine the empty witness chamber in The First Witness Structure, glassy synth textures, low strings, slow, curious, loopable

### follow_the_two_observation_s_194 — Follow The Two Observation Signatures
- **File:** `godot-world-fracture/audio/score/m194/follow_the_two_observation_s_194.ogg`
- **Direction (your script):** Follow The Two Observation Signatures
- **Prompt:** Cinematic tension, follow the two observation signatures in The First Witness Structure, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### investigate_the_broken_platf_194 — Investigate The Broken Platform
- **File:** `godot-world-fracture/audio/score/m194/investigate_the_broken_platf_194.ogg`
- **Direction (your script):** Investigate The Broken Platform
- **Prompt:** Mysterious cinematic exploration music, investigate the broken platform in The First Witness Structure, glassy synth textures, low strings, slow, curious, loopable

### first_witness_sentinel_194 — The First Witness Sentinel
- **File:** `godot-world-fracture/audio/score/m194/first_witness_sentinel_194.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The First Witness Sentinel
- **Prompt:** Epic cinematic boss battle music, the first witness sentinel in The First Witness Structure, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### reconstruct_witness_zero_194 — Reconstruct Witness Zero
- **File:** `godot-world-fracture/audio/score/m194/reconstruct_witness_zero_194.ogg`
- **Direction (your script):** Reconstruct Witness Zero
- **Prompt:** Mysterious cinematic exploration music, reconstruct witness zero in The First Witness Structure, glassy synth textures, low strings, slow, curious, loopable

### activate_the_second_signatur_194 — Activate The Second Signature Route
- **File:** `godot-world-fracture/audio/score/m194/activate_the_second_signatur_194.ogg`
- **Direction (your script):** Activate The Second Signature Route
- **Prompt:** Mysterious cinematic exploration music, activate the second signature route in The First Witness Structure, glassy synth textures, low strings, slow, curious, loopable

### the_one_who_moved_beyond_194 — The One Who Moved Beyond
- **File:** `godot-world-fracture/audio/score/m194/the_one_who_moved_beyond_194.ogg`
- **Direction (your script):** The One Who Moved Beyond
- **Prompt:** Mysterious cinematic exploration music, the one who moved beyond in The First Witness Structure, glassy synth textures, low strings, slow, curious, loopable

## Mission 195 — Mission 195

### beyond_the_record_195 — Beyond The Record
- **File:** `godot-world-fracture/audio/score/m195/beyond_the_record_195.ogg`
- **Direction (your script):** Beyond The Record
- **Prompt:** Mysterious cinematic exploration music, beyond the record in Mission 195, glassy synth textures, low strings, slow, curious, loopable

### cross_the_beyond_observation_195 — Cross The Beyond Observation Expanse
- **File:** `godot-world-fracture/audio/score/m195/cross_the_beyond_observation_195.ogg`
- **Direction (your script):** Cross The Beyond Observation Expanse
- **Prompt:** Cinematic tension, cross the beyond observation expanse in Mission 195, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### cross_the_beyond_observation_b_195 — Cross The Beyond Observation Expanse — Combat
- **File:** `godot-world-fracture/audio/score/m195/cross_the_beyond_observation_b_195.ogg`
- **Direction (your script):** Cross The Beyond Observation Expanse — Combat
- **Prompt:** Driving hybrid orchestral combat music, cross the beyond observation expanse — combat in Mission 195, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### investigate_the_abandoned_ob_195 — Investigate The Abandoned Observation Station
- **File:** `godot-world-fracture/audio/score/m195/investigate_the_abandoned_ob_195.ogg`
- **Direction (your script):** Investigate The Abandoned Observation Station
- **Prompt:** Mysterious cinematic exploration music, investigate the abandoned observation station in Mission 195, glassy synth textures, low strings, slow, curious, loopable

### reach_the_returning_point_195 — Reach The Returning Point
- **File:** `godot-world-fracture/audio/score/m195/reach_the_returning_point_195.ogg`
- **Direction (your script):** Reach The Returning Point
- **Prompt:** Cinematic tension, reach the returning point in Mission 195, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### restore_the_returning_point_195 — Restore The Returning Point
- **File:** `godot-world-fracture/audio/score/m195/restore_the_returning_point_195.ogg`
- **Direction (your script):** Restore The Returning Point
- **Prompt:** Mysterious cinematic exploration music, restore the returning point in Mission 195, glassy synth textures, low strings, slow, curious, loopable

### restore_the_returning_point__195 — Restore The Returning Point — Combat
- **File:** `godot-world-fracture/audio/score/m195/restore_the_returning_point__195.ogg`
- **Direction (your script):** Restore The Returning Point — Combat
- **Prompt:** Driving hybrid orchestral combat music, restore the returning point — combat in Mission 195, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### follow_the_second_presence_195 — Follow The Second Presence
- **File:** `godot-world-fracture/audio/score/m195/follow_the_second_presence_195.ogg`
- **Direction (your script):** Follow The Second Presence
- **Prompt:** Cinematic tension, follow the second presence in Mission 195, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### stop_the_interpretation_proc_195 — Stop The Interpretation Process
- **File:** `godot-world-fracture/audio/score/m195/stop_the_interpretation_proc_195.ogg`
- **Direction (your script):** Stop The Interpretation Process
- **Prompt:** Driving hybrid orchestral combat music, stop the interpretation process in Mission 195, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_interpretation_engine_195 — The Interpretation Engine
- **File:** `godot-world-fracture/audio/score/m195/the_interpretation_engine_195.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Interpretation Engine
- **Prompt:** Epic cinematic boss battle music, the interpretation engine in Mission 195, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### speak_with_the_second_presen_195 — Speak With The Second Presence
- **File:** `godot-world-fracture/audio/score/m195/speak_with_the_second_presen_195.ogg`
- **Direction (your script):** Speak With The Second Presence
- **Prompt:** Mysterious cinematic exploration music, speak with the second presence in Mission 195, glassy synth textures, low strings, slow, curious, loopable

### the_original_arrival_195 — The Original Arrival
- **File:** `godot-world-fracture/audio/score/m195/the_original_arrival_195.ogg`
- **Direction (your script):** The Original Arrival
- **Prompt:** Mysterious cinematic exploration music, the original arrival in Mission 195, glassy synth textures, low strings, slow, curious, loopable

## Mission 196 — The Original Arrival

### the_signal_that_remained_196 — The Signal That Remained
- **File:** `godot-world-fracture/audio/score/m196/the_signal_that_remained_196.ogg`
- **Direction (your script):** The Signal That Remained
- **Prompt:** Mysterious cinematic exploration music, the signal that remained in The Original Arrival, glassy synth textures, low strings, slow, curious, loopable

### enter_the_original_arrival_s_196 — Enter The Original Arrival Site
- **File:** `godot-world-fracture/audio/score/m196/enter_the_original_arrival_s_196.ogg`
- **Direction (your script):** Enter The Original Arrival Site
- **Prompt:** Cinematic tension, enter the original arrival site in The Original Arrival, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### enter_the_original_arrival_s_b_196 — Enter The Original Arrival Site — Combat
- **File:** `godot-world-fracture/audio/score/m196/enter_the_original_arrival_s_b_196.ogg`
- **Direction (your script):** Enter The Original Arrival Site — Combat
- **Prompt:** Driving hybrid orchestral combat music, enter the original arrival site — combat in The Original Arrival, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### recover_the_pre_arrival_reco_196 — Recover The Pre-Arrival Record
- **File:** `godot-world-fracture/audio/score/m196/recover_the_pre_arrival_reco_196.ogg`
- **Direction (your script):** Recover The Pre-Arrival Record
- **Prompt:** Mysterious cinematic exploration music, recover the pre-arrival record in The Original Arrival, glassy synth textures, low strings, slow, curious, loopable

### find_the_central_structure_196 — Find The Central Structure
- **File:** `godot-world-fracture/audio/score/m196/find_the_central_structure_196.ogg`
- **Direction (your script):** Find The Central Structure
- **Prompt:** Mysterious cinematic exploration music, find the central structure in The Original Arrival, glassy synth textures, low strings, slow, curious, loopable

### examine_the_original_arrival_196 — Examine The Original Arrival Chamber
- **File:** `godot-world-fracture/audio/score/m196/examine_the_original_arrival_196.ogg`
- **Direction (your script):** Examine The Original Arrival Chamber
- **Prompt:** Mysterious cinematic exploration music, examine the original arrival chamber in The Original Arrival, glassy synth textures, low strings, slow, curious, loopable

### restore_the_arrival_referenc_196 — Restore The Arrival Reference
- **File:** `godot-world-fracture/audio/score/m196/restore_the_arrival_referenc_196.ogg`
- **Direction (your script):** Restore The Arrival Reference
- **Prompt:** Mysterious cinematic exploration music, restore the arrival reference in The Original Arrival, glassy synth textures, low strings, slow, curious, loopable

### restore_the_arrival_referenc_b_196 — Restore The Arrival Reference — Combat
- **File:** `godot-world-fracture/audio/score/m196/restore_the_arrival_referenc_b_196.ogg`
- **Direction (your script):** Restore The Arrival Reference — Combat
- **Prompt:** Driving hybrid orchestral combat music, restore the arrival reference — combat in The Original Arrival, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### discover_the_original_arriva_196 — Discover The Original Arrival Testimony
- **File:** `godot-world-fracture/audio/score/m196/discover_the_original_arriva_196.ogg`
- **Direction (your script):** Discover The Original Arrival Testimony
- **Prompt:** Mysterious cinematic exploration music, discover the original arrival testimony in The Original Arrival, glassy synth textures, low strings, slow, curious, loopable

### confront_the_arrival_defense_196 — Confront The Arrival Defense System
- **File:** `godot-world-fracture/audio/score/m196/confront_the_arrival_defense_196.ogg`
- **Direction (your script):** Confront The Arrival Defense System
- **Prompt:** Driving hybrid orchestral combat music, confront the arrival defense system in The Original Arrival, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### the_arrival_warden_196 — The Arrival Warden
- **File:** `godot-world-fracture/audio/score/m196/the_arrival_warden_196.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Arrival Warden
- **Prompt:** Epic cinematic boss battle music, the arrival warden in The Original Arrival, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### speak_with_the_second_presen_196 — Speak With The Second Presence
- **File:** `godot-world-fracture/audio/score/m196/speak_with_the_second_presen_196.ogg`
- **Direction (your script):** Speak With The Second Presence
- **Prompt:** Mysterious cinematic exploration music, speak with the second presence in The Original Arrival, glassy synth textures, low strings, slow, curious, loopable

### the_record_is_not_the_event_196 — The Record Is Not The Event
- **File:** `godot-world-fracture/audio/score/m196/the_record_is_not_the_event_196.ogg`
- **Direction (your script):** The Record Is Not The Event
- **Prompt:** Mysterious cinematic exploration music, the record is not the event in The Original Arrival, glassy synth textures, low strings, slow, curious, loopable

## Mission 197 — Mission 197

### when_observation_became_inst_197 — When Observation Became Instruction
- **File:** `godot-world-fracture/audio/score/m197/when_observation_became_inst_197.ogg`
- **Direction (your script):** When Observation Became Instruction
- **Prompt:** Mysterious cinematic exploration music, when observation became instruction in Mission 197, glassy synth textures, low strings, slow, curious, loopable

### enter_the_first_interpretati_197 — Enter The First Interpretation Site
- **File:** `godot-world-fracture/audio/score/m197/enter_the_first_interpretati_197.ogg`
- **Direction (your script):** Enter The First Interpretation Site
- **Prompt:** Cinematic tension, enter the first interpretation site in Mission 197, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### enter_the_first_interpretati_b_197 — Enter The First Interpretation Site — Combat
- **File:** `godot-world-fracture/audio/score/m197/enter_the_first_interpretati_b_197.ogg`
- **Direction (your script):** Enter The First Interpretation Site — Combat
- **Prompt:** Driving hybrid orchestral combat music, enter the first interpretation site — combat in Mission 197, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### recover_the_original_interpr_197 — Recover The Original Interpretation Record
- **File:** `godot-world-fracture/audio/score/m197/recover_the_original_interpr_197.ogg`
- **Direction (your script):** Recover The Original Interpretation Record
- **Prompt:** Mysterious cinematic exploration music, recover the original interpretation record in Mission 197, glassy synth textures, low strings, slow, curious, loopable

### investigate_the_seventh_deci_197 — Investigate The Seventh Decision Platform
- **File:** `godot-world-fracture/audio/score/m197/investigate_the_seventh_deci_197.ogg`
- **Direction (your script):** Investigate The Seventh Decision Platform
- **Prompt:** Mysterious cinematic exploration music, investigate the seventh decision platform in Mission 197, glassy synth textures, low strings, slow, curious, loopable

### find_the_missing_review_auth_197 — Find The Missing Review Authorization
- **File:** `godot-world-fracture/audio/score/m197/find_the_missing_review_auth_197.ogg`
- **Direction (your script):** Find The Missing Review Authorization
- **Prompt:** Mysterious cinematic exploration music, find the missing review authorization in Mission 197, glassy synth textures, low strings, slow, curious, loopable

### defend_the_original_review_r_197 — Defend The Original Review Records
- **File:** `godot-world-fracture/audio/score/m197/defend_the_original_review_r_197.ogg`
- **Direction (your script):** Defend The Original Review Records
- **Prompt:** Driving hybrid orchestral combat music, defend the original review records in Mission 197, taiko and snare, urgent strings, brass hits, 132 bpm, loopable

### reconstruct_the_first_contin_197 — Reconstruct The First Continuation Instruction
- **File:** `godot-world-fracture/audio/score/m197/reconstruct_the_first_contin_197.ogg`
- **Direction (your script):** Reconstruct The First Continuation Instruction
- **Prompt:** Mysterious cinematic exploration music, reconstruct the first continuation instruction in Mission 197, glassy synth textures, low strings, slow, curious, loopable

### the_continuation_authority_197 — The Continuation Authority
- **File:** `godot-world-fracture/audio/score/m197/the_continuation_authority_197.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Continuation Authority
- **Prompt:** Epic cinematic boss battle music, the continuation authority in Mission 197, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### hear_the_second_presence_s_t_197 — Hear The Second Presence's Testimony
- **File:** `godot-world-fracture/audio/score/m197/hear_the_second_presence_s_t_197.ogg`
- **Direction (your script):** Hear The Second Presence's Testimony
- **Prompt:** Mysterious cinematic exploration music, hear the second presence's testimony in Mission 197, glassy synth textures, low strings, slow, curious, loopable

### the_decision_that_never_ende_197 — The Decision That Never Ended
- **File:** `godot-world-fracture/audio/score/m197/the_decision_that_never_ende_197.ogg`
- **Direction (your script):** The Decision That Never Ended
- **Prompt:** Mysterious cinematic exploration music, the decision that never ended in Mission 197, glassy synth textures, low strings, slow, curious, loopable

## Mission 198 — The External Authority Station

### a_request_without_a_sender_198 — A Request Without a Sender
- **File:** `godot-world-fracture/audio/score/m198/a_request_without_a_sender_198.ogg`
- **Direction (your script):** A Request Without a Sender
- **Prompt:** Mysterious cinematic exploration music, a request without a sender in The External Authority Station, glassy synth textures, low strings, slow, curious, loopable

### enter_the_external_authority_198 — Enter the External Authority Station
- **File:** `godot-world-fracture/audio/score/m198/enter_the_external_authority_198.ogg`
- **Direction (your script):** Enter the External Authority Station
- **Prompt:** Cinematic tension, enter the external authority station in The External Authority Station, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### recover_the_six_authorizatio_198 — Recover the Six Authorization Records
- **File:** `godot-world-fracture/audio/score/m198/recover_the_six_authorizatio_198.ogg`
- **Direction (your script):** Recover the Six Authorization Records
- **Prompt:** Mysterious cinematic exploration music, recover the six authorization records in The External Authority Station, glassy synth textures, low strings, slow, curious, loopable

### restore_the_original_verific_198 — Restore the Original Verification Process
- **File:** `godot-world-fracture/audio/score/m198/restore_the_original_verific_198.ogg`
- **Direction (your script):** Restore the Original Verification Process
- **Prompt:** Mysterious cinematic exploration music, restore the original verification process in The External Authority Station, glassy synth textures, low strings, slow, curious, loopable

### enter_the_authority_chamber_198 — Enter the Authority Chamber
- **File:** `godot-world-fracture/audio/score/m198/enter_the_authority_chamber_198.ogg`
- **Direction (your script):** Enter the Authority Chamber
- **Prompt:** Cinematic tension, enter the authority chamber in The External Authority Station, low pulse, sparse percussion, distant drones, 84 bpm, uneasy, loopable

### the_authority_architect_198 — The Authority Architect
- **File:** `godot-world-fracture/audio/score/m198/the_authority_architect_198.ogg`  (+ `_p2`, `_p3` for the boss phases)
- **Direction (your script):** The Authority Architect
- **Prompt:** Epic cinematic boss battle music, the authority architect in The External Authority Station, massive hybrid percussion, distorted brass, choir rising in later phases, 140 bpm, loopable

### recover_the_external_authori_198 — Recover the External Authority Record
- **File:** `godot-world-fracture/audio/score/m198/recover_the_external_authori_198.ogg`
- **Direction (your script):** Recover the External Authority Record
- **Prompt:** Mysterious cinematic exploration music, recover the external authority record in The External Authority Station, glassy synth textures, low strings, slow, curious, loopable

### the_route_that_was_already_t_198 — The Route That Was Already There
- **File:** `godot-world-fracture/audio/score/m198/the_route_that_was_already_t_198.ogg`
- **Direction (your script):** The Route That Was Already There
- **Prompt:** Mysterious cinematic exploration music, the route that was already there in The External Authority Station, glassy synth textures, low strings, slow, curious, loopable

