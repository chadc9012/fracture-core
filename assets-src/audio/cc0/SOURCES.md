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
