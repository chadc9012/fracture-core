# World Fracture on Steam (PC)

The Steam version is the Unreal Engine 5 project in `unreal/` (owner, Nov 28: "start working on steam version with
better graphics", "dont use Godot for this version"). The phone build stays Godot.

## What is in the game for Steam
- **Steam** through Unreal's OnlineSubsystemSteam (`WorldFracture.uproject`, `Config/DefaultEngine.ini`
  `[OnlineSubsystemSteam]`): `UWFSteamSubsystem` reads the player's Steam name, sets rich presence (the Fracture
  Descent chapter being played) and unlocks achievements from the game's own events. Off Steam it does nothing.
- **Achievements** (create each in Steamworks > Stats & Achievements with exactly this API name):

  | API name | Unlocked when |
  | --- | --- |
  | WF_FIRST_STEPS | the first Fracture Descent chapter (fd-01) is finished |
  | WF_DESCENT_COMPLETE | the last chapter, The System Core (fd-18), is finished |
  | WF_FIRST_CLEAR | a story mission is cleared for the first time |
  | WF_NEW_WORLD | a world beyond the start is unlocked |
  | WF_LEVEL_10 / WF_LEVEL_25 / WF_LEVEL_50 | the operator reaches level 10 / 25 / 50 |
  | WF_FIRST_UNIQUE | any Unique Scenario boss is defeated |
  | WF_SKY_SOVEREIGN | Vyrak, the Sky Sovereign, is defeated |

- **Graphics**: Lumen global illumination and reflections, Nanite, virtual shadow maps, TSR, sky atmosphere, volumetric
  clouds and fog (`Config/DefaultEngine.ini`). Ray tracing is compiled in, so RTX / RX 6000-class cards can switch
  Lumen to hardware ray tracing.
- **SETTINGS menu** (F10 or Esc in game; `UWFGameUserSettings`, `AWFHUD`): graphics quality (Low / Medium / High / Epic /
  Cinematic), display mode (windowed / borderless / fullscreen), resolution, render scale (TSR 50-100 %), v-sync, frame
  rate limit, ray-traced lighting, auto-detect. The first launch runs Unreal's hardware benchmark and picks the preset.

## What the owner has to do on Steam (one time)
1. Join Steamworks as a partner (partner.steamgames.com) and pay the Steam Direct fee (US$100 per game) to get World
   Fracture its **App ID**.
2. Put the App ID in `Config/DefaultEngine.ini` (`SteamDevAppId=`) and in `steam/scripts/app_build.vdf` (`AppID`), and the
   Windows depot id Steamworks creates in `app_build.vdf` and `depot_windows.vdf` (480 / 481 are Valve's test app until then).
3. Create the achievements in the table above.
4. Fill in the store page (capsule art, screenshots, trailer, description) and the content survey — Steam reviews the
   store page and a build before release.

## Building and uploading (Windows PC with Unreal Engine 5.8 and Visual Studio)
1. `steam\package-windows.bat` (or pass the engine folder: `package-windows.bat "D:\Epic\UE_5.8"`) - a Shipping build in
   `steam\content\Windows\`.
2. Play it with Steam open (it shows up as Spacewar until the App ID is set).
3. `steam\upload.bat <your steam builder login>` - uploads to the **beta** branch; set it live in Steamworks.
