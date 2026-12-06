<<<<<<< HEAD
# World references, Dec 6 (owner: "use these images while creating world")

Eighteen concept pictures from the owner, Dec 6 11:13. Every session building or reworking a place in the world looks
at the matching picture here first, and the shot it ends with should read as the same place. They set the look only:
**no real names or brands** go in the game. Some pictures show real or Destiny names on signs (Omolon, SUROS, Carlyle,
Colony, the Destiny ghost glyph, "Ember Peaks" UI text): we use our own invented names in their place.

| # | Picture | What it is | Where it goes in the game | What to take from it |
|---|---|---|---|---|
| 01 | city-intersection | sunlit downtown crossing | Nexus / Neon avenue (street_slice.gd, infrastructure.gd) | four-way crossing with zebra stripes and kerb ramps, traffic lights on mast arms, street-name blades, shopfronts with lit signs at street level, a bus lane, parked cars and bikes at the kerb, busy walks, glass towers behind |
| 02 | back-alley-night | wet brick alley | the alleys off the avenue, the hood (hood.gd) | fire escapes, wires overhead, wall lamps, dumpsters, bins and bags, graffiti and posters, puddles only after rain (weather row), a lit noodle bar and laundromat sign at the end |
| 03 | dirt-trail-coast-bridge | forest dirt trail above the sea | Veridan / coastal lands, the roads row (road_grammar.gd) | rutted dirt road with gravel shoulders and tyre tracks, pines, a steel truss bridge over a river, cliffs and surf, a town in the valley |
| 04 | coastal-interchange | elevated highway over the water | the regions' highways, the roads row | multi-lane deck with jersey barriers, lane paint, light masts, a curving flyover interchange on piers, palms at the shore, the city skyline across the bay, traffic |
| 05 | cliff-military-outpost | sci-fi fortress on a cliff | Fort Kessler (fort_view.gd), dungeon/strike sites | stacked armoured blocks, glowing energy conduits, a landing pad with lit markings, a docked gunship, turrets, fog in the gorge |
| 06 | jungle-ruins-glyph-monoliths | overgrown arch and glowing monoliths | Veridan ruins, dungeon gateways (dungeon_entrances.gd), cave mouths (cave_mouths.gd) | moss and hanging vines on stone, carved glyphs glowing cyan, waterfalls into a chasm, light shafts, a broken planet in the sky |
| 07 | ring-city-highway | a ring-station city on the coast | the Fracture's skyline, HIGHWATCH, the planet look | a giant orbital ring over a spire city, a beam of light up the middle, a dirt road with barriers and lit bollards, lava hills beside sea and jungle |
| 08 | monolith-coast-spire | towering monoliths and a spire over the sea | the lands' landmarks, Thalassia's surface | huge weathered monoliths, a lattice spire, ships overhead, golden light through haze, a ruined village on green cliffs |
| 09 | desert-military-base-night | desert base at dusk | Fort Kessler / the Wastelands bunker | perimeter wall with razor wire and turrets, floodlit towers, a radar dish, arched hangars with jets, armoured trucks, warm lamps against a purple sky |
| 10 | boardwalk-pier-beach | beach town boardwalk | the coast cities (coastal_promenade_layout.gd, beaches.gd) | wide sand with umbrellas, palm-lined boardwalk, shops and a seafood restaurant, a pier with a ferris wheel and coaster, beach traffic |
| 11 | marina | yacht harbour | the docks / Neon City waterfront, boats | wooden finger piers with pilings, moored yachts and sailboats, a waterfront promenade with café umbrellas and palms, a bridge in the haze |
| 12 | coastal-airport | airport on the shore | Nexus / Neon City International (airport) | runway along the sea wall with numbers and edge stripes, taxiway lines, the terminal with jet bridges, the control tower, cargo hangars, the city beyond |
| 13 | port-beach-bike-path | beach with a bike path and port cranes | the coast cities | a winding boardwalk and bike path through dune planting, palms and billboards, container cranes and ships at the port end |
| 14 | art-deco-beachfront | pastel deco hotels on the beach | Neon City's beach / Palm Hollow's palette | pastel art-deco hotels with vertical name signs (invented names only), palms, lifeguard tower, sea grass in the dunes, jet skis offshore |
| 15 | tropical-cove | palm cove with boulders | island beaches (beaches.gd) | white sand, leaning palms, dark boulders in clear turquoise shallows, jungle behind |
| 16 | shore-water-shader | shoreline water study | the ocean / shore shader | depth colour from turquoise to deep blue, caustics on the sand, foam lines, sun glitter |
| 17 | boat-jetski-shallows | speedboat and jet ski on clear water | boats and water activities | clear shallows over sand, boat shadows on the bottom, wake foam |
| 18 | lava-badlands | lava fields at dusk | Ember (the lands, Cinderwell Vents) | black rock spires and ledges, glowing lava cracks, smoke and embers, a purple storm sky |
=======
# World references (owner, Dec 6 2026: "use images as reference while creating world")

The owner sent these with two Godot road guides. Use them for anything that builds the world.

- **city-intersection-day.jpg:** a four-way junction in low sun.
  - zebra crosswalks on every arm, double yellow centre lines, stop bars
  - rounded kerbs with corner radii, wide pale sidewalks
  - traffic lights on mast arms, green street-name signs
  - shopfronts, buses, parked vans, crowds
- **alley-night-wet.jpg:** a night alley.
  - cracked, patched asphalt with puddles mirroring sodium lamps
  - brick and stucco walls, fire escapes, overhead cables
  - dumpsters, bins, graffiti, posters, neon shop signs
- **dirt-trail-truss-bridge-coast.jpg:** a gravel road and a muddy trail with tyre ruts through pines and grass.
  - a steel truss bridge on piers over a river valley
  - a coast road on cliffs, a town and mountains beyond
- **coastal-highway-interchange.jpg:** a divided highway on viaducts over turquoise water.
  - concrete parapets, white lane dashes, a yellow inside edge line
  - tall twin-arm street lamps, curving ramp loops on round piers
  - palms and a skyline on the beach, a bike path below
- **scifi-cliff-base-night.jpg, desert-military-base-dusk.jpg:** fortified bases.
  - lit pads, floodlights, barriers, turrets, hangars
- **jungle-ruins-waterfalls.jpg, coast-monoliths-spire-golden.jpg, ember-peaks-ring-city-dirt-road.jpg:** the Fracture world.
  - mossy monoliths with glowing runes, waterfalls, a broken moon
  - the ring city and spire, rutted dirt roads with blue beacon posts
- **guide-*.md:** the owner's starter scripts.
  - road segment data per kind, with width, lanes, grip and surface tag
  - a Path3D ribbon builder with crosswalks and bridge rails
  - a surface sampler for grip, mud and audio
  - a terrain flattener for roads, and an intersection signal controller

The shared road kit (scripts/world/road_kit.gd) follows the road references.
>>>>>>> road-kit
