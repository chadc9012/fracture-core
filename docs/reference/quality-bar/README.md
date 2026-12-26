# The quality bar (owner, Dec 25 18:40: "should have this or better quality always better")

Every look change is judged against these pictures, side by side with a render from the game at the same framing.
Look only: our own invented names in-game, whatever text the picture shows.

| # | file | what it sets |
|---|------|--------------|
| 01 | 01-nexus-race-golden-hour.jpg | the Nexus avenue in a race, chase camera: low golden sun down the street with a bright hazy sky at the end, one side of the canyon in sun and the other in cool shadow, mid-ground towers fading into warm haze but keeping their edges; damp asphalt with dark wet patches and puddle glints, worn lane paint; limestone and brick facades with balconies, AC units, awnings, ground-floor shops and a café terrace; the elevated rail with a cyan light strip; glowing bollards; a clean racing HUD — big position number and lap / time top-left, a round minimap and a dial speedometer with a big digital km/h bottom-right, the event name small at the bottom |

## Where the game stands (renders from tests/tools/_bar_shot.tscn, the cloud's software OpenGL — the Mac's GPU differs)

- game-01-golden.png / game-01-midday.png (Dec 25): the owner's light values in (sun 2.2 warm off-white, sky ambient
  0.55 / 0.45, ACES 0.95, depth fog from 60–80 m, glow threshold 1.3); golden hour backlit down the avenue with the warm
  haze. Still short of 01: the far sky clips white; facades lack 01's balconies, AC units and awnings; the road is dry
  (no wet patches yet — the weather step); traffic cars are rough Meshy models; no racing HUD on this view.
