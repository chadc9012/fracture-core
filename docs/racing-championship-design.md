# Racing Championship — owner's design (Dec 5, 2026)

Source: the owner's shared ChatGPT chat (https://chatgpt.com/share/6b14d431-51a8-83ea-bb89-0cd00cc26160), which the owner asked us
to use to "design races in game". Copied here so sessions don't need the link. The figures are design targets from that chat. None of them
has been measured in game. Check what scripts/racing/ (race.gd, track.gd, track_pack.gd, street_route.gd, street_career.gd,
skate_race.gd) and scripts/flying/air_race.gd already do before building anything. Use original names only (Dec 2 00:11 rule).

## Four disciplines, 24 races

### Street (traffic, police on illegal races, slipstream, damage, shortcuts, weather/night)
| # | Race | Location | Format | Length | Field | Difficulty |
|---|---|---|---|---|---|---|
| 1 | Neon Rush | Neon City | closed night circuit | 4.8 km, 3 laps, 12–22 m wide | 12 | Medium–Hard |
| 2 | Skyline Showdown | Neon City | elevated-highway sprint | 7.2 km | 16 | Hard |
| 3 | Nexus Grand Prix | Nexus City | professional circuit, pit lane | 5.6 km, 5 laps | 16 | Hard |
| 4 | Midnight Run | Neon City | illegal underground sprint, night only | 6.1 km | 10 | Hard |
| 5 | Coastal Pursuit | Nexus Coast | highway sprint | 10.4 km | 12 | Medium |
| 6 | Mountain King | Ember Peaks | mountain sprint | 12.5 km | 10 | Expert |

Routes:
- **Neon Rush.** P1 Neon Plaza start, P2 financial boulevard, P3 underground tunnel entrance, P4 waterfront tunnel exit, P5 shopping-district hairpin, P6 skyscraper chicane, P7 elevated expressway, P8 back to Neon Plaza. Shortcut: a parking garage from P5 to P7 that is shorter but has tighter turns. Signature: the final waterfront corner narrows. Casual mode has heavy traffic; ranked mode has controlled traffic.
- **Skyline Showdown.** Start at the downtown interchange. P1 downtown expressway; P2 three-level interchange, where drivers choose the safer main highway or the faster short elevated ramp; P3 financial-district bridge; P4 construction corridor; P5 high-rise elevated section; P6 airport approach. Finish on the waterfront.
- **Nexus Grand Prix.** Start straight, Civic Plaza hairpin, commercial boulevard, technical hotel-district section, long waterfront straight, marina hairpin, stadium curve, then the pit straight and finish. It has starting lights, grandstands (Civic Plaza, stadium straight), team garages, qualifying and performance rules. There is no civilian traffic. This is the legal pro series.
- **Midnight Run.** Industrial meetup, P1 warehouse entrance, P2 parking-garage spiral, P3 service tunnel, P4 freight yard (shortcut through the loading yard), P5 narrow warehouse streets, P6 flood-channel crossing, P7 hidden exit road, then a secret finish. Players get in by reputation invite. Police response scales with race activity; ranked mode uses a controlled version.
- **Coastal Pursuit.** Beach boulevard, P1 coastal highway, P2 cliffside curve, P3 ocean bridge, P4 lighthouse hairpin, P5 cliff tunnel, P6 marina interchange, then the Nexus waterfront finish. The challenge is high-speed drafting followed by technical cliff bends.
- **Mountain King.** Mountain village, P1 forest approach, P2 first hairpin, P3 upper pass, P4 cliffside tunnel, P5 narrow bridge, P6 high-altitude switchbacks, P7 final downhill, then the summit overlook finish. Braking and control matter more than top speed.

### Off-road (mud/sand/snow/gravel, suspension and traction, destructible obstacles, alternate routes, hazards, classes)
| Race | Location | Format |
|---|---|---|
| Sandstorm Rally | Solara Desert | desert rally |
| Canyon Breaker | Solara Canyon | canyon sprint |
| Verdant Trail | Verdant Forest | jungle rally |
| Wasteland Survival | Wastelands | endurance |
| Frostbite Run | Frostveil | snow rally |
| Ember Climb | Ember Peaks | mountain climb |

### Water (waves, boat damage, wake turbulence, narrow passages, floating obstacles, boat handling)
| Race | Location | Format |
|---|---|---|
| Azure Velocity | Azure Isles | island circuit |
| Thalassia Run | Thalassia | underwater-city approach course |
| Open Water Fury | Azure Isles | offshore endurance |
| Neon Coastline | Neon City waterfront | coastal sprint |
| Storm Chasers | open ocean | extreme-weather race |
| Harbor Grand Prix | Nexus Harbor | technical harbor circuit |

### Air (flight checkpoints, altitude limits, aerodynamics, turbulence, tight turns between structures)
| Race | Location | Format |
|---|---|---|
| Neon Flightline | Neon City | urban checkpoint race |
| Sky Sovereign | Solara | canyon air race |
| Azure Skyrun | Azure Isles | island aerial circuit |
| Frostwind | Frostveil | mountain flight |
| Stormbreak | open ocean | storm navigation |
| Fracture Velocity | Shattered Expanse | high-risk aerial race |

## Championships (six races each, season points, exclusive vehicles and cosmetics)
World Street Championship · Off-Road Masters · Ocean Masters · Sky Legends.

## Hidden and special races (found through exploration, NPCs, rumours, world events)
- The Black Circuit: illegal high-stakes street race.
- Ghost Driver: beat a very fast hidden opponent.
- No Brakes: finish without braking.
- Last Vehicle Standing: multi-round elimination.
- Fracture Run: an unstable-reality course.
- Midnight Invitational: underground championship.
- Cross-Continent Rally: multi-region.
- Impossible Ascent: extreme mountain climb.

## Shared framework
- **Race types:** Circuit, Sprint, Time Trial, Elimination.
- **Modes:** Solo vs AI, multiplayer matchmaking, private races, ranked.
- **Vehicle classes:** Street, Sport, Super, Hyper.
- **Conditions:** day, night, rain, dynamic weather.
- **Every race has:**
  - a marked starting grid with a countdown
  - visible directional checkpoint gates
  - barriers or terrain as boundaries
  - wrong-way detection
  - reset to the last checkpoint
  - live positions and timing
  - AI that overtakes, brakes, drafts and makes mistakes
  - collision damage
  - defined shortcut segments
  - class restrictions
  - finish validation
  - rewards in money, reputation and unlocks
  - personal, regional and global leaderboards
  - replays and ghosts of your personal best
- **Extras:** custom race creation, spectator mode, race betting with in-game currency, and rival drivers who remember past wins and losses.
- **World integration:** racing flags and event markers, underground contacts, pro organisations, public championship boards, NPC competitors, daily and weekly events, friend challenges.
- **Progression:** street reputation ranks Rookie Driver, Street Contender, Professional Racer, Elite Driver, Underground Legend. Ranks unlock invitations, championships, vehicles and customisation.
- **Rewards:** cars, boats, aircraft, body kits, paint, performance parts, outfits and helmets, titles, trophies, garages, and secret vehicles from hidden races.
- **Intent:** racing should be a full second progression path that a player can follow without the combat campaign.

## Build order from the chat
1. Street tracks: geometry, checkpoints, grids, barriers, shortcuts.
2. Off-road tracks.
3. Water tracks.
4. Air tracks.
5. Framework: timing, AI, matchmaking, classes, rewards, progression.

Do not hand-build vehicle models (standing owner rule).

## Built so far (phase 1, Dec 5–6): the World Street Championship
- **Tracks.** The six street tracks are `wsc-*` in track_pack.gd `SERIES`. Their layouts come from tools/make_street_series.py and are written to data/street_series.json. Each matches the design's route order, length (±2%) and named checkpoints.
- **Sprints.** The four sprints are real point-to-point roads (track.gd `open()`): the start line sits after a run-up, and the finish arch is at the far end.
- **What each route passes** (series_dress.gd):
  - Neon Rush: tunnel, plaza, waterfront, towers.
  - Skyline Showdown: interchange decks, cable-stayed bridge, construction cranes, airport.
  - Nexus Grand Prix: pit lane, garages, grandstands with crowds.
  - Midnight Run: warehouses, parking garage, freight yard, flood channel.
  - Coastal Pursuit: beach, cliffs, ocean bridge, lighthouse, cliff tunnel.
  - Mountain King: the village, the forest, slopes baked to the road, a gorge under the bridge, the summit overlook.
- **The season** (street_championship.gd):
  - six rounds in order, scored 25-18-15-12-10-8-6-4-2-1
  - standings shown at the finish
  - the top three are paid 50k / 25k / 12k Nex, and the winner gets the title "World Street Champion"
  - each round also counts on the existing street rep ladder (street_career.gd), not a second ladder
- **Grids.** The design's field size, capped by device: 11 rivals on a computer, 7 on a mid phone, 5 on a low one.
- **Where to play.** Game Modes → Races → WORLD STREET CHAMPIONSHIP.
- **Not yet:**
  - the shortcuts and route choices (Neon Rush's garage, Skyline's interchange ramp, Midnight Run's loading yard)
  - police on Midnight Run, traffic, weather variations
  - the off-road, water and air series, the hidden races, multiplayer and ranked modes
- **Name clash.** Track Pack 01 already has a "Nexus Grand Prix" (18 km) and a "Neon Midnight Run", so two Grand Prix buttons share a name. This is the owner's call.
