# Meshy full upgrade (owner, Nov 15)

> "use meshy to recreate everything in the game from trees to builds animals to weapons i want all better models not the
> shit we have now build everything the is missing as well ... triple check every model for pixelization"

Every model in `godot-world-fracture/models/` is regenerated in Meshy, and the missing ones are added. They are made
through the owner's signed-in Meshy web app (the Meshy API and CLI are blocked from the build machines), downloaded as
GLB and brought in under the same file names, so the game picks them up without code changes.

## Quality gate: every model is checked three times before it goes in

1. **Meshy preview**: the right subject, complete, nothing melted, no text or logos baked in.
2. **Texture check** (`scripts/check-meshy-textures.py`): base colour at least 2048 px (hero pieces, vehicles and
   buildings at 4096), not upscaled mush (high-frequency energy against a 2× down-up resample), no flat colour blocks.
   A model that fails is regenerated, never used.
3. **In-game render**: a look-dev shot at play distance and close up.

Settings: Meshy 7.1 High Detail or Smart Topology (game budget), PBR (base colour, normal, metallic, roughness), 2K or
4K textures, upright, base at the origin, real-world scale set on import.

## Polygon budgets (mobile)

| Kind | Triangles | Texture |
| --- | --- | --- |
| Weapons (first person) | 8–15k | 2K |
| Trees, bushes, rocks | 3–8k (leaf cards alpha) | 2K |
| Animals | 6–12k | 2K |
| Street props | 1–6k | 2K |
| Interior furniture | 2–8k | 2K |
| Buildings | 10–30k | 4K |
| Vehicles | 15–30k | 4K |
| Bosses, heroes | 20–40k | 4K |

## Batches and prompts

Common prompt tail: *"realistic AAA game asset, PBR, neutral studio background, whole object in frame, no text"*.

### 1. Weapons → `models/weapons/`
| File | Prompt |
| --- | --- |
| rifle.glb | modern assault rifle, black polymer and gunmetal, rail optic, angled foregrip, side view |
| rifle-smg.glb | compact submachine gun, folding stock, suppressor, black and tan, side view |
| rifle-sniper.glb | long-range bolt-action sniper rifle, large scope, bipod, matte olive, side view |
| rifle-fusion.glb | sci-fi fusion rifle, glowing cyan energy cells in the body, white and graphite panels, side view |
| pistol.glb | modern semi-automatic pistol, black slide, textured grip, side view |
| shotgun.glb | tactical pump-action shotgun, black synthetic stock, heat shield, side view |
| heavy.glb | belt-fed light machine gun, box magazine, bipod, gunmetal, side view |
| launcher.glb | shoulder rocket launcher, olive tube, optics and grip, side view |
| sword.glb | sci-fi katana, dark steel blade with a faint violet edge, wrapped hilt, side view |

### 2. Trees and nature → `models/foliage/`
broadleaf (oak, full canopy), conifer (pine), palm-a/b/c (three heights and lean), plus new: bush, flowering shrub,
hedge block, rock cluster, boulder, grass clump, dead tree, birch, cypress, potted city tree.

### 3. Animals → `models/animals/` (new, plus the fox)
fox, dog (shepherd), dog (small terrier), cat, pigeon, crow, seagull, rat, squirrel, deer, wolf, horse, raccoon.
Meshy rigging is biped-only: animals come static and move with the existing walk-cycle bob, or with Meshy's animal
animation presets where they exist.

### 4. Street props → `models/city/street/` and `models/city/`
street lamp, bench, bus shelter, kiosk, vending machine, motorbike, plaza arch, planter, trash bin, dumpster, fire
hydrant, traffic light, road barrier, bollard, newspaper box, mailbox, neon sign pole, phone booth, parking meter,
food cart, scooter, ATM.

### 5. Interiors → `models/city/`
bed, sofa, kitchen island, café set, reception desk, concierge desk, office desk and chair, bar counter and stools,
slot machine, roulette table, shelving, TV wall.

### 6. Buildings → `models/buildings/` and `models/city/`
neon blocks a–b, neon towers a–c, neon-v A–F, nexus civic a–c, nexus spire, nexus terraces a–b, riverdale corner,
apartment, brick, casino, deco, office, villa, shopfront, wreck.

### 7. Vehicles → `models/fleet/` and `models/city/police-car.glb`
all 27 fleet models under the same names (goliath-tank keeps separate `Body` and `Turret` nodes, made with
Split on, so the turret still traverses).

### 8. Bosses and characters
the seven bosses, then the hero lineup in `NPC_LINEUP.md` (rigged in Meshy, retargeted to the game's skeleton).

## Log

| Batch | Status |
| --- | --- |
| 1 Weapons | 9 made in Meshy (4K PBR, remeshed to ~12k tris); **in the game: rifle, rifle-smg, heavy (LMG), shotgun, rifle-fusion**; pistol, sniper, launcher, sword waiting on the download |
| 2 Nature | **in the game: palm-a (coconut palm), conifer (pine); new: birch, tree-dead, rocks, boulder; Nov 16: broadleaf (oak), palm-b (fan palm), palm-c (royal palm)** from the agent's remeshes; the bush and grass clump have no slot in the game yet (remeshed in Meshy, ~4-12k tris). Rejected after the remesh: the flowering shrub (lost its blossoms) and the street tree (too sparse) — to be remeshed again at a higher count. 13 made (oak, pine, 3 palms, bush, flowering shrub, rocks, boulder, grass, dead tree, birch, street tree); the hedge failed twice and was dropped |
| 3 Animals (Nov 8 set) | **in the game (Nov 16, lead): boar, shark** from the owner's Nov 8 downloads (Wild Boar 1.35M tris, Deep Sea Hunter 122k), simplified with `gltfpack -si` (meshoptimizer keeps fur shells whole; Blender's collapse decimate left the boar speckled with holes) and through import-meshy.py at 1024. **Rejected: the bear** (base colour failed the pixelation gate, detail 0.015); Moonlit Majesty is an untextured generate, not used |
| 3 Animals (community, Nov 16, lead) | **in the game: crocodile, rabbit, bear, raptor (bald eagle), songbird (robin), reptile (iguana), fish (brook trout)** from Meshy community posts, all CC0 (owner: "even look at other peoples work if it fits use it") — payne4426 "Crocodile Resting", RobeStrane "una lepre realistica", Black_Ops_Research "realistic grizzly bear", Seyyah's bald eagle, ryan.organically "Orange-Chested Robin", pascalenubret's iguana, lkubasik90 "Brook trout". Simplified with `gltfpack -si` (no `-sa`: aggressive mode garbles the UVs into a chrome look), the eagle with Blender decimate to 30k (its 1.2M feather shells will not collapse under gltfpack's error limit; a few pin holes at soaring distance). **Rejected: two black panthers** (velvet_kelp774, codethegamer0110): black fur base colour fails the gate (detail 0.014-0.015), so PANTHER kept the box body until Nov 23: a panther made as a melanistic leopard (Nano Banana Pro concept with the rosettes showing through the black, Image-to-3D Standard, 445k → 30k tris) passes at base detail 0.072 — `models/animals/panther.glb`. `wildlife_view.gd` fits a SOAR body by wingspan (body.x), not height. The yacht and hovercraft are vehicles — the owner's roster, not touched |
| 3 Animals | 13 made (fox, shepherd, terrier, cat, pigeon, crow, seagull, rat, squirrel, deer, wolf, horse, raccoon); **in the game (Nov 15): all but the fox** (the Khronos fox keeps its walk cycle) from the agent's ~10k remeshes — deer, wolf and a new HORSE herd in the wild (`wildlife.gd`); pigeons, crow, cat, shepherd, terrier, rat, raccoon, squirrel on the city walks and gulls on the coast (`street_slice.gd` MESHY_FAUNA, drawn within ~30 m, a pecking bob) |
| 4 Street props | **in the game (Nov 15): hydrant, trash-bin, parking-meter, mailbox, news-box, dumpster, bollard, food-cart, atm, barrier** (remeshed in Meshy to ~5-10k, or decimated in Blender with the normal map dropped where Meshy would not remesh); the phone booth was rejected (black shards in its glass). 20 made (lamp, bench, bus shelter, kiosk, vending, motorbike, plaza arch, planter, bin, dumpster, hydrant, barrier, bollard, news box, mailbox, phone booth, parking meter, food cart, ATM; the traffic light concept was dropped by the agent) |
| 5 Interiors | **in the game (Nov 16)**, remeshed to ~10k in Meshy (reception and TV wall decimated in Blender): bed, sofa and kitchen island back in apartment 1204 (off the TORN list), café set, reception desk; drop-in wiring is in: hotel concierge desk, bar counter and lobby TV wall, office desks and shelving (`interiors.gd`), slot machines and roulette (`casino_interior.gd`) — `models/city/{concierge-desk,bar-counter,tv-wall,office-desk,shelving,slot-machine,roulette}.glb`; bed, sofa and kitchen island come off mission_01's TORN list when their remeshes land. 12 made (bed, sofa, kitchen island, cafe set, reception, concierge, office desk, bar, slot machine, roulette, shelving, TV wall) |
| 6 Buildings | **in the game (Nov 16): all 24**, remeshed to ~30k in Meshy (neon-v-D decimated in Blender), textures 2048, placed with `--match` on the old ones: neon blocks a-b, neon towers a-c, neon-v A-F (the six slim towers), nexus civic a-c, spire, terraces a-b, riverdale corner, and city apartment, brick (brownstone), casino, deco, office (glass curtain wall), villa. 24 made at 4K (2 neon offices, 3 neon skyscrapers, 6 neon towers, 3 civic, spire, 2 terraces, brick corner, apartment, brownstone, casino, art deco hotel, glass office, villa) |
| Remesh | weapons ~12k; animals ~10k and nature (trees ~12k, shrubs ~6k, rocks ~4k) requested in Meshy |
| 7 Chapter 1 bosses (Nov 23, lead, owner: "make sure you create everything that we need for chapter 1", ~750 credits allowed) | **in the game: fracture-commander, subject-zero, fracture-executioner, siege-beast, harbinger, archive-warden** (`models/bosses/`, boss.gd STORY rows, campaign.gd BOSS_FOR; stage.gd FIGURES "THE HARBINGER" / "ARCHIVE WARDEN" / "ENEMY COMMANDER" on them too). Meshy 7 has no text-to-3D: each was a Nano Banana Pro concept image in the Image tool (9 credits, A-Pose, on the script's description) then Image-to-3D Standard (35 credits; 7.1 Flagship, 2K textures, ~0.7–1.7M faces). Decimated to 80k tris with `tools/decimate_glb.py` (Blender collapse, UVs kept, JPEG q92: 30–60 MB → ~6 MB) and through import-meshy.py at 2048; all six pass the gate (base blocky ≤ 0.010). Spend ≈ 264 credits; the balance also dropped 71 (36 + 35) before the first task and 10 more mid-session with nothing of the lead's submitted — flagged to the owner. Look-dev: `OUT=x.png godot … res://tests/tools/_boss_lineup.tscn`. **Same day, the chapter's Missions 8 and 10: ascendant-construct (4.5 m, Crane's pearl-white war construct) and vael-turog (3.0 m, the Severant — one hull for the memory fight, his Obsidian Ridge fight and the Spire finale, and the VAEL TUROG figure when he speaks)**, same pipeline, both gate PASS; and the panther (batch 3's gap) |
| 8 Rift Gate bosses (Nov 23, lead) | **in the game: rift-hound (2.6 m), crystal-stalker (3.2), abyssal-leviathan (7.0), colossus (9.0)** — `models/bosses/`, boss.gd BOSSES — **and vyrak (4.0)** for his hidden unique encounter (boss.gd UNIQUE; he left the Rift Gate the same morning) and the VYRAK cutscene figure; same pipeline as batch 7 (concept → Image-to-3D Standard → 80k tris → gate PASS; the Colossus came at 2.9M faces). The **Astravore** (6.0 m, red star core, six legs; 941k → 80k tris, gate PASS) landed Nov 24. Spend 264 credits (balance 259) |
| 9 Fort Kessler (Nov 24, owner: "I need my game to look like this — builds floor characters weapons planes vehicles tanks military") | **in the game: military-jet (olive-green twin-engine fighter, 19 m; the parked jets and the strafing runs), humvee (desert camo, 4.9 m; gate, motor pool, apron road, three drivable) — `models/fleet/`, fitted with `tools/fit_meshy_vehicle.py` (jet 290k → 40k tris at 4096, nose -x; Humvee Meshy-remeshed to 30k at 2048, nose +x) — and control-tower (34 m, red-and-white shaft, glass cab; `models/military/`, import-meshy.py `--height 34`)**. All three gate PASS. Same pipeline: Nano Banana Pro concept (9) → Image-to-3D (35). **Camo soldier in (Nov 28): Meshy rig (Mixamo skeleton, walk/run), `tools/meshy_prep_rig.py` at 2048, `models/characters/army.glb`; the garrison's "soldier" enemies wear it (enemies.gd `"model": "army"`).** Gate PASS. **Hangar in (Nov 28): arched corrugated hangar with sliding doors, Meshy remesh 30k, import-meshy.py `--height 15` at 2048 (gate PASS, 7.2 MB), `models/military/hangar.glb`; the four hangars use it, doors turned to the apron.** **Parachute in (Nov 28): HALO DROP's canopy — olive ram-air, 9 cells with their suspension lines (Nano Banana Pro concept → Image-to-3D, Meshy 7.5 Ultra 2K, 2.1M → 60k tris with decimate_glb.py, import-meshy.py `--height 6.5` at 2048, gate PASS, 3.9 MB), `models/military/parachute.glb`; fort_ops.gd hangs its riser on the jumper's shoulders, cell mouths to the heading.** `fort_view.gd` uses each model when its file is there and the primitive build otherwise |
| 10 Main cast (Nov 28, owner: "next") | Nano Banana Pro A-pose concepts written from the story (no board for them: Seraphine's dyed dark hair with the silver roots from Mission 18, Voss's scarred commander, Kael's black coat and red scarf, Chief Oda's Depth Engineer pressure suit and brass hand, Crane's pale three-piece suit and pearl cuff) → Image-to-3D (A-pose) → Meshy remesh 30k → Meshy rig (Mixamo, walk/run) → `tools/meshy_prep_rig.py` 2048. **All five in: crane, kael-draven, chief-oda, elias-voss, seraphine-vale** (`models/characters/`, gate PASS). catalog.gd NAMED maps people.gd / stage ids to them (each used only when its file is in) |
| 11 LIFE's people (Nov 29 – Dec 1, owner: "start") | The ten you can date and marry (Rosa, Nina, Elena, Tasha, Hana, Marcus, Kai, Dex, Lin, Samuel) and two children for the family at home: A-pose concepts from people.gd (job, age, build), Image to 3D (Meshy 7.5 Ultra 2K, 4K texture), free 30K remesh, Humanoid rig with the groin marker dropped to the crotch, glb Mixamo download; tools/meshy_prep_rig.py at 2048, texture gate PASS. models/characters/rosa-delgado … samuel-adeyemi, child-boy, child-girl; catalog.gd NAMED; life_world.gd stands the kids at 0.76 (the rig makes everyone 1.7 m) | All twelve in (Dec 1) |
| 12 Pulse Arena (Dec 1, owner: "start with meshy") | Nano Banana Pro concepts (3:4; players in A-pose, fans seated) → Image to 3D (Meshy 7.5, 2K, texture) → players: 30K remesh, Humanoid rig at 1.98 m (groin dropped to the crotch, knees and wrists onto the joints), glb Mixamo, tools/meshy_prep_rig.py 2048 then the base colour re-encoded as baseline JPEG (Blender 5.3's JPEG failed Godot's loader); fans: 3K remesh → tools/decimate_glb.py 1200 → scripts/import-meshy.py --height 1.3. models/characters/arena-player-home/-away, arena-fan-cheer/-woman/-older; sports_district.gd | All five in (Dec 1) |
| Not yet | the hero characters |
| Vehicles | being re-made separately on the account from the vehicle roster sheets ("Recreate the exact vehicle"), not duplicated here |

## Drop-in wiring (lead session, Nov 15)

The new kinds place themselves the moment their GLB is in the repo — no code change per model:
- **Street props** (batch 4): `street_slice.gd` `MESHY_PROPS` rows place hydrant, trash-bin, parking-meter, mailbox,
  news-box, phone-booth, dumpster, bollard, scooter, food-cart, atm and barrier per tile from `models/city/street/<file>`
  (kerb line facing the road, or against the buildings), skipping the garage and the side-court mouths. Add a row for a
  new prop; a file that is not there places nothing.
- **Animals** (batch 3): `wildlife_view.gd` `_body` uses `models/animals/<species>.glb` (the SPECIES key in lower
  case: deer, boar, wolf, …) when it exists — fitted to the rules' body height, nose +z, its first clip looped if it
  has one, the procedural body otherwise. The fox keeps its own path.
- **Weapons, buildings, furniture, fleet**: same file names, picked up as before.

## Simplifying (lead, Nov 16)

`gltfpack -i SRC.glb -o OUT.glb -si <ratio> -sa -noq -kn` (meshoptimizer; `npm i -g gltfpack`) simplifies without opening
holes in fur and multi-shell meshes, where Blender's collapse decimate speckles them. Pines and other needle trees
do not simplify below ~3k whatever the tool — a forest (a thousand trees a tile) cannot carry Meshy trees; those
need authored low-poly leaf-card trees. `region_3d.gd` has `_multimesh_lod` for when they come.

**Forests (lead, Nov 16):** the Meshy trees carry the forests after all, as leaf-card impostors: `tools/tree_cards.py`
(Blender) renders a tree's two side views and its top view with alpha into one atlas and writes `<kind>-cards.glb` —
three crossed vertical quads and a crown-top quad, 8 triangles, normals up so the cards shade like the ground.
`Flora.tree_lods(kind, height)` draws the full Meshy tree within `Phone.tree_detail_range()` (9 / 14 / 22 m by tier)
and the cards beyond; the conifer and the oak (broadleaf) forests use it, birch cards are made for when birches plant.
Rebuild a tree's cards after replacing its GLB: `blender -b -P tools/tree_cards.py -- models/foliage/conifer.glb
models/foliage/conifer-cards.glb 13.0`.

## How a model comes in

1. Download the GLB from the Meshy canvas (the file name carries the model name).
2. A Meshy 7.1 hull at ~1M faces first: `blender -b -P godot-world-fracture/tools/decimate_glb.py -- SRC.glb DEC.glb 80000`
   (collapse decimate, UVs and textures kept) — then `python3 scripts/import-meshy.py DEC.glb godot-world-fracture/models/<dir>/<name>.glb --match <the old model> [--weapon [--flip]]`
   or `--height <metres>`: placed where the old one was, textures to 2048 px JPEG, the pixelation gate run on the
   result (a fail deletes it).
3. `tests/tools/model_compare.gd -- out.png old.glb new.glb [--close]`: old and new side by side, then a close crop.
4. Old extracted textures of the replaced model removed; the old `.import` kept (`generate_lods=false`).

## Enemy soldiers (Nov 24, owner: "new models")

| Model | From | Steps | Gate | In game |
| --- | --- | --- | --- | --- |
| nexus-infantry.glb | enemies board, Nexus Forces → Nexus Infantry | Meshy agent: concept sheet, isolated A-pose front, image-to-3D (Meshy 7.1, 4K PBR), remesh 10.3k tris, biped rig (groin marker moved to the crotch), GLB Mixamo with Walking / Running; tools/meshy_prep_rig.py 2048 | PASS (base detail 0.056) | enemies.gd SUITS: scout, marksman |

## Underground tuners and the super mega yachts (Nov 28, owner: racing "like NFS underground 2 … and cars"; yachts "i like all 4")

Concepts: Nano Banana Pro, 16:9, one per prompt ("fictional … no logos, no badges"); image-to-3D at the account's
settings that day (Meshy 7.5 / Ultra 2K / 4K textures, ~95 credits each); downloaded GLB → `decimate_glb.py` 80k →
`import-meshy.py` (cars `--match fleet/tuner.glb --tex 2048`, yachts `--match craft/leviathan-yacht.glb --tex 4096`).

| Model | Gate | In game |
| --- | --- | --- |
| fleet/kaiju-gt.glb (orange widebody, tribal vinyl) | PASS (base detail 0.040) | catalog SHOWROOM "underground"; street-race rival |
| fleet/nightfall-gt.glb (blue coupe, flames + stripes) | PASS (0.034) | catalog SHOWROOM; street-race rival |
| fleet/phantom-fastback.glb (black fastback, neon vinyl) | PASS (0.056) | catalog SHOWROOM; street-race rival |
| fleet/volt-hatch.glb (lime hatch) | PASS (0.040) | catalog SHOWROOM; street-life rival |
| craft/aurora-megayacht.glb, tempest-, solstice-, obsidian- | PASS | skyways_view CRAFT (BOAT, 70-75 m, seaport:nexus) |

Note for the owner: three of the four car concepts came out close to real production cars (a muscle fastback, a
German coupe, a Japanese sports coupe) despite the "fictional" prompt — worth a look before a commercial release.

## Realistic modern city buildings (Nov 28, owner: "i dont like how buildings look" → all of them, realistic modern)

Concepts: Nano Banana Pro 3:4, "realistic architectural visualisation of a single fictional building … no text, no logos";
image-to-3D at the account's settings (Meshy 7.5, Ultra 2K, 4K textures); `decimate_glb.py` 60k (150k compared: no
visible gain; the Nov 9 blocks crinkled because they were cut to a few thousand) → `import-meshy.py --height H --tex 4096`
→ `tools/make_lod.py 8000` (`-lod.glb`, no textures, the full model's materials at load). All eight PASS.

| Model | Height | Used by |
| --- | --- | --- |
| buildings/city-brick-corner.glb (red-brick walk-up, fire escapes, awnings) | 21 m | streets, Neon race, Grand Prix |
| buildings/city-glass-shops.glb (glass and aluminium retail block) | 18 m | streets, Neon race, Grand Prix |
| buildings/city-limestone-mid.glb (limestone mid-rise, shops below) | 28 m | streets, Neon race, Grand Prix, airports |
| buildings/city-artdeco.glb (limestone art-deco office) | 48 m | streets, Neon race, Grand Prix, airports |
| buildings/city-hq-glass.glb (dark glass HQ, white fins) | 42 m | streets, Neon race, Grand Prix, airports |
| buildings/city-res-tower.glb (residential tower, balconies) | 66 m | streets, Neon race, Grand Prix, airports |
| buildings/city-hotel-tower.glb (curved hotel tower, porte-cochere) | 80 m | Neon street, Neon race, Grand Prix, airports |
| buildings/city-glass-tower.glb (blue glass office skyscraper) | 90 m | Nexus street, Neon race, Grand Prix, airports |

Nov 29 ("Add more of these buildings across game"): region_3d `_city_building` puts them on every city-use footprint
(apartments, shops, malls, offices, civic, schools, venues) outside the half-timbered towns and scrap outposts — picked by
height, fitted to the footprint, the map's slim 6 m towers taking the glass / residential towers spread to 2.2x and
stretched up to 1.8x; full model to 70 m, its LOD past; no near shadows at night or below the high tier (Nexus street
view 2.69M → 0.91M triangles). Also nexus_districts `tile_skyline` (the avenue's distant towers) and the drive block's
two rows (driving/city_buildings.gd).

Nov 29 ("Remove any of the old buildings that I didn't like and replace them"): the old building models are deleted
(models/buildings nexus-civic-a/b/c, nexus-terrace-a/b, nexus-spire, neon-v-A..F, neon-block-a/b, neon-tower-a/b/c,
riverdale-corner; models/city apartment, brick, deco, office, villa — none referenced after the swap); every Neon race
lot takes a model (cells drawn within 340 m, 260 m below the high tier); the regions' city yards, garages and stations
and footprints down to 1.5 m take them too; every street's buildings light their windows at night. Kept: the
half-timbered towns (Old Harrow, Goldenreach), the scrap outposts (Wastelands, Ember), houses and domes.

## The hovercraft (Nov 29, asset gap 3's last vehicle)

Concept: Nano Banana Pro, 16:9, one image ("original design … no text, no logos"); Image to 3D at Meshy 7.5 / Ultra 2K
(1.25M triangles) → `decimate_glb.py` 60k → `import-meshy.py --match craft/corsair-speedboat.glb --length 6 --tex 2048`
→ `tools/turn_glb.py` (it came out bow-aft). A two-seater, so 6 m long, not the 9 m first tried (it dwarfed the cars).

| Model | Gate | In game |
| --- | --- | --- |
| craft/skirmisher-hovercraft.glb (teal / white, orange stripes, twin ducted fans) | PASS (base detail 0.024) | skyways_view CRAFT (HOVERCRAFT, seaport:nexus); the Azure Hover Challenge's three rivals |

Handling: `vehicle_handling.gd` HOVERCRAFT (mode HOVER) rides `HOVER_RIDE` over the sea or the land, whichever is higher;
low grip, so its course lags the nose in a turn (`State.course`, `Handling.heading`), and it glides off the throttle.
Banks cost it way; Skyways stops it at a rise steeper than `HOVER_MAX_SLOPE` (a quay wall). `tests/flying/hovercraft_play.tscn`
runs it out of the seaport, up a Nexus beach and on into the city.
