extends RefCounted
## RENDER RESOLUTION (owner, Dec 26: "at least 1080p if not 4k"). The 3D scene is drawn at (window size x a render scale); the tiers
## in phone.gd lower that to 0.65-0.85 on weak devices. This setting is a FLOOR on the short side of the 3D image:
##   auto   the tier decides (as before)
##   1080p  the 3D image is at least 1080 px on its short side
##   1440p  at least 1440
##   4k     at least 2160 (a 1080p screen draws 2x and shrinks it: supersampling; a 4K screen draws native)
## It never lowers a screen that is already past the floor (a phone of 1440 px stays at 1.0). The engine's scale tops out at 2.0.
## Heavy on weak GPUs (the Intel Iris that lost its device at full 1080p drew 70 %): that is why it is opt-in.
const TARGETS := { "auto": 0, "1080p": 1080, "1440p": 1440, "4k": 2160 }
const MAX_SCALE := 2.0

## the 3D render scale to use for a window whose short side is `short_px`; 0.0 = leave the tier's scale alone
static func scale(target: String, short_px: int) -> float:
	var floor_px: int = int(TARGETS.get(target, 0))
	if floor_px <= 0 or short_px <= 0:
		return 0.0
	return clampf(maxf(1.0, float(floor_px) / float(short_px)), 1.0, MAX_SCALE)

## the 3D image's short side in pixels at that setting
static func render_short(target: String, short_px: int) -> int:
	var s := scale(target, short_px)
	return int(round(short_px * (s if s > 0.0 else 1.0)))

static func label(target: String) -> String:
	match target:
		"1080p": return "1080p or better"
		"1440p": return "1440p or better"
		"4k": return "4K (heavy)"
	return "Auto"
