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
