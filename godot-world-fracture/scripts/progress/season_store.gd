extends RefCounted
## Buying the premium season pass (season.gd) through the platform's store — Google Play Billing on Android, the App
## Store on iOS, Steam on PC. Nothing here takes money or handles card details: the platform's own purchase sheet does,
## and only its confirmed purchase should call Season.grant_pass. Not wired yet: the game has no billing plugin, and the
## owner has to create the product (PRODUCT, a one-time in-app product per season) and its price in the Play Console
## first. Until then `buy` says so and the premium track stays locked.

const PRODUCT := "season_pass_s1"
const PLAY_BILLING := "GodotGooglePlayBilling"

## true when a store this build can buy through is present (none is wired yet)
static func available() -> bool:
	return false

static func status_text() -> String:
	if OS.get_name() == "Android" and Engine.has_singleton(PLAY_BILLING):
		return "Play Billing is present; the season pass product isn't connected yet."
	return "The store isn't connected in this build yet — the premium pass goes on sale once it is."

## starts the purchase; "" when the store's sheet opened, else why not
static func buy(_p: Dictionary) -> String:
	if not available():
		return status_text()
	return status_text()
