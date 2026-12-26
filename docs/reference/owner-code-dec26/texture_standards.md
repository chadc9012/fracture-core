# Owner's texture standards (Dec 26 09:33, pasted in chat with the three code files)

Compatibility-safe (gl_compatibility) textures on the Intel MacBook Pro: packed RGBA masks, tiled detail maps, calibrated
colour ranges, explicit import settings.

| Map role | Channels | Colour space | Import / filter rule |
|---|---|---|---|
| Albedo / base colour | RGB | sRGB (source_color) | values roughly 0.04–0.82 (no pure black / white); mipmaps ON |
| Armour / character mask | R armour, G edge wear, B trim, A AO | linear | mipmaps ON; filter_linear_mipmap |
| Normal maps | RGB tangent space (+Y up) | linear (hint_normal) | mipmaps ON; avoid heavy compression on fine weave |
| Noise / weather masks | R coarse clumps, G fine breakup | linear | seamless, repeat_enable, mipmaps ON |
| Particles (rain / snow / spray) | RGBA soft ring, streak, puff | per shader | clean / premultiplied alpha, no hard 1-px borders |

1. Bake once, tile the micro-detail: unique UVs for AO, edge wear, panel seams; tiling micro textures (cloth weave,
   asphalt aggregate, tyre tread, weather noise) layered in the shaders.
2. Consolidate samplers: pack single-channel masks into one RGBA texture; each shader samples only the maps it blends.
3. Mipmaps on for 3D/world textures; hero assets capped ~2048², props / tiles 512–1024; re-import after colour-space or
   roughness flag changes.
4. Share one seamless noise texture across puddles, vehicle mud/dust and sky/wind breakup; size ViewportTextures to need.

Traps: no baked lighting/AO in albedo when the shader applies AO (double-baking crushes dark armour); weather noise
power-of-two (512² / 1024²) so repeat and mipmaps behave.
