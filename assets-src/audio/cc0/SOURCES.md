# CC0 recordings behind the game's recorded cues

`godot-world-fracture/tools/make_recorded_sfx.py` builds cues in `godot-world-fracture/audio/sfx/` from these. They stay
outside the Godot project so they never ship; only the processed cues do. Every file here is CC0 1.0 (public domain
dedication) unless its row says otherwise: no attribution is required; the authors are kept for provenance.

| File | Source | Author | Licence | Used for |
| --- | --- | --- | --- | --- |
| fs811927-explosion.wav | Freesound 811927 (via the Trackstorm project's CC0 derivative, github.com/JonathanGenier/Trackstorm assets/audio/freesound/combat/explosion.wav, its README records the source and licence) | claywh | CC0 1.0 | explosion, explosion_2/3, explosion_big, car_explode |
| fs529225-skid-gravel.wav | Freesound 529225, same route (vehicle/skid.wav: 5-9 s gravel section, looped) | UnplugTheFridge | CC0 1.0 | tyre_skid (the grit under the synthesized squeal) |
| fs816376-destruction.wav | Freesound 816376, same route (combat/destruction.wav) | harrisonlace | CC0 1.0 | explosion_big debris, car_explode metal |
| ffsl-*.wav (ak47, ar15, sks, ppsh, m45, 1911, ppq, bersa, mosin, tikka, 1917, nova, model12, cd, savage) | The Free Firearm Sound Library (opengameart.org/content/the-free-firearm-sound-library, "Prepared SFX Library.7z"): single shots cut from the near-distance takes (files C_28P, D_32P, U_14P, P_30P, G_31P, A_42P, X_39P, F_47P, M_21P, W_29P, B_24P, O_21P, K_22P, H_21P, T_27P), mono 48 kHz | Ben Jaszczak, et al. | CC0 1.0 | rifle, smg, lmg, sidearm, sniper, shotgun, heavy (x3 takes each) |
| oga-rain-loopable-1.wav, oga-rain-loopable-3.wav | Rain (loopable), opengameart.org/node/55302 (1.ogg, 3.ogg: 20 s excerpts, mono) | Ylmir | CC0 1.0 | rain |
| oga-vistula-river.wav | Sea and river wave sounds, opengameart.org/node/92680 (VistulaShort: 20 s from 1:00, mono) | RandomMind | CC0 1.0 | water |
| oga-kurt-waterfall1.wav | Stream & Waterfall, opengameart.org/content/stream-sounds (waterfall1.ogg: 20 s from 0:05, mono) | kurt | **CC-BY 3.0 — credit required**, see godot-world-fracture/audio/sfx/LICENSE-waterfall.md | waterfall |
| ffsl-*-mid-1.wav (ak47, 1911, mosin, nova, ppsh) | The Free Firearm Sound Library, the mid-distance takes (C_31P, A_34P, M_26P, O_17P, P_16P) | Ben Jaszczak, et al. | CC0 1.0 | rifle_far, lmg_far, sidearm_far, sniper_far, heavy_far, shotgun_far, smg_far |
| kenney-footstep-{concrete,grass,snow}-N.wav, kenney-punch-{medium,heavy}-N.wav, kenney-soft-heavy-0.wav | Kenney "Impact Sounds" 1.0 (kenney.nl; via github.com/lavenderdotpet/CC0-Public-Domain-Sounds kenney_impactsounds) | Kenney | CC0 1.0 | step, step_grass, step_snow, step_dirt, step_sand, punch, land |
| rd-footstep-wet-N.wav, rd-door-N.wav | "100 CC0 SFX #2" (OpenGameArt; same repository, 100-cc0-sfx-2) | rubberduck | CC0 1.0 | step_water, door |
| rd-metal-open.wav, rd-metal-close.wav, rd-metal-spring.wav | "100 CC0 wood and metal SFX" (OpenGameArt; same repository, 100-CC0-wood-metal-SFX) | rubberduck | CC0 1.0 | reload |
| bb-spring-blade-1.wav, bb-click-2.wav | "Smol Mechanisms" (May 2021; same repository; its README: public domain, CC0) | Ben Burnes | CC0 1.0 | reload |
| fs401556-engine-low.wav, fs401552-engine-idle.wav, fs401551-engine-high.wav | Freesound 401556 / 401552 / 401551 via the Trackstorm project's CC0 derivatives (vehicle/low, idle, high) | GiocoSound | CC0 1.0 | engine |
| rd-metal-hit-1.wav, rd-metal-hit-2.wav, rd-metal-hit-3.wav | "100 CC0 wood and metal SFX" (OpenGameArt; github.com/lavenderdotpet/CC0-Public-Domain-Sounds 100-CC0-wood-metal-SFX, metal_hit_01..03.ogg, mono) | rubberduck | CC0 1.0 | ladder_step (x3); rd-metal-close.wav also ladder_grab |
| ad-dog-{1,2,3,5,6}.wav | "angerdog" (github.com/lavenderdotpet/CC0-Public-Domain-Sounds, angerdog/*.ogg, mono 44.1 kHz) | (the repository's CC0 collection) | CC0 1.0 | dog_bark, dog_bark_small, dog_far (single barks cut out by tools/make_world_sfx.py) |
| bb-cat-meow-1..5.wav | "Micro Pack - Cat Meows" (same repository) | Ben Burnes | CC0 1.0 | cat_meow |
| bb-can-*.wav (flick, tap, roll-1/2, clatter-1..3, drop, crush) | "Micro Pack - Small Can" (same repository) | Ben Burnes | CC0 1.0 | can_kick, can_roll, can_land |
| bb-rustle.wav | "BB_Retail Therapy Sample Pack", Squeaky Rustling (same repository) | Ben Burnes | CC0 1.0 | bag_rustle |
| boa-growl-1..3.wav | "beast_or_animal" Growl takes (same repository) | (the repository's CC0 collection) | CC0 1.0 | big_cat_growl, dog_growl, the bear's and the gator's under-layer |
| cr-*.wav (roar-01..06, grunt-01..04, scream-01/02, cute-01..04, hurt-01..03, howl) | "80 CC0 creature SFX" 1 and 2 (same repository) | rubberduck | CC0 1.0 | bear_roar, bear_huff, gator_bellow, boar_grunt, fox_scream, big_cat_scream, monkey_chatter / _screech, raccoon_chitter, animal_hurt (re-pitched to each animal's size) |
| bfh-*.wav (glass, wood, metal, rock hits, breaks, falls) | "75 CC0 breaking / falling / hit SFX" (same repository) | rubberduck | CC0 1.0 | glass_break, bottle_clink, metal_clang, box_thud, impact_*, car_crash, car_bump, glass_tinkle |
| ki-impact*.wav | Kenney "Impact Sounds" (same repository, kenney_impactsounds) | Kenney | CC0 1.0 | box_thud, metal_clang, impact_*, rabbit_thump, shell_drop |
| wf-ric-1/2.wav, wf-flesh-1/2.wav | Warfork's CC0 assets (same repository, warfork-cc0/sounds/weapons ric1, ric2, blade_hitflsh1/2) | the Warfork team | CC0 1.0 | ricochet, impact_concrete / _metal's ricochet tails, impact_flesh |
| mud-01..06.wav | "25 CC0 mud SFX" (same repository) | rubberduck | CC0 1.0 | impact_dirt, impact_concrete's grit |
| splash-01..06.wav | "40 CC0 water / splash / slime SFX" (same repository) | rubberduck | CC0 1.0 | impact_water, splash_small |
