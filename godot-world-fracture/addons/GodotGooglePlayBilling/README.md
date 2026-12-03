# GodotGooglePlayBilling 3.3.0 (vendored)

Google Play Billing for Godot 4.2+ — https://github.com/godot-sdk-integrations/godot-google-play-billing (MIT, see LICENSE),
tag 3.3.0 (Billing Library 9.1.0). Only the GDScript side is kept here: `BillingClient.gd`, the export plugin and
`plugin.cfg`. The two AARs (`bin/debug/GodotGooglePlayBilling-debug.aar`, `bin/release/GodotGooglePlayBilling-release.aar`)
are built from the same tag by the APK workflow (.github/workflows/godot-world-fracture.yml) and are gitignored.
The game drives it from scripts/progress/iap.gd. The Android export uses the gradle build for it.
