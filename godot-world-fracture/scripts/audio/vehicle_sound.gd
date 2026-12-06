extends RefCounted
## The rules for the engine's extra voices (owner list Dec 5, "Sound: tyres and engines ..."), pure so they can be tested:
## when the exhaust pops and when a turbo blows off. The loops themselves (engine note by gear and rpm, tyres, skid, tank
## treads) are driven from street_slice.gd.

## an exhaust pop: a hard upshift under power, or the throttle snapped shut at high revs
static func backfire(shifted: bool, rpm: float, throttle: float, last_throttle: float) -> bool:
	if shifted and throttle > 0.7 and rpm > 0.55:
		return true
	return last_throttle > 0.8 and throttle < 0.1 and rpm > 0.75

## a turbo's blow-off: the throttle lifted from full after at least 1.2 s of pulling, at speed
static func blowoff(last_throttle: float, throttle: float, speed_k: float, pull_s: float) -> bool:
	return last_throttle > 0.8 and throttle < 0.15 and pull_s >= 1.2 and speed_k > 0.35
