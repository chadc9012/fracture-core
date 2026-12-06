extends RefCounted
## One RoadSegmentData (the owner's road_segment_data.gd) per road kind, set to the owner's own design guidelines
## (docs/reference/world-dec6/guide-road-segments-spline-builder-surface-sampler.md, "Design Guidelines by Drivable
## Type"): highways 14-22 m wide and banked 3-6 deg on sweeping curves, ramps 7-9 m, city streets 8-12 m with crosswalks
## near intersections, alleys 3.5-5 m, dirt roads and trails with lower grip (0.55-0.85) and mud gain, bridges with rails.
## Each road's material is the road kit's surface (scripts/world/road_kit.gd) reading the owner's builder's UV
## (u 0..1 across, v = distance / road width).
##   var data := RoadPresets.make(RoadSegmentData.RoadKind.RAMP_ON_OFF)

const RoadKit := preload("res://scripts/world/road_kit.gd")

## kind -> [id, surface tag, width, shoulder, lanes, bank deg, grip, top speed, mud gain, crosswalks, spacing, rails, kit style]
const KINDS := {
	RoadSegmentData.RoadKind.CITY_STREET: ["city_street_01", "asphalt", 10.0, 1.5, 2, 0.0, 1.0, 1.0, 0.0, true, 55.0, false, "city"],
	RoadSegmentData.RoadKind.HIGHWAY: ["highway_01", "asphalt", 18.0, 2.5, 4, 4.0, 1.0, 1.0, 0.0, false, 55.0, false, "highway"],
	RoadSegmentData.RoadKind.RAMP_ON_OFF: ["ramp_01", "asphalt", 8.0, 1.5, 1, 3.0, 1.0, 1.0, 0.0, false, 55.0, true, "highway"],
	RoadSegmentData.RoadKind.ALLEYWAY: ["alley_01", "asphalt", 4.5, 0.3, 1, 0.0, 0.95, 0.9, 0.0, false, 55.0, false, "rural"],
	RoadSegmentData.RoadKind.DIRT_ROAD: ["dirt_road_01", "dirt", 6.0, 1.0, 1, 0.0, 0.72, 0.88, 0.45, false, 55.0, false, "dirt"],
	RoadSegmentData.RoadKind.TRAIL: ["trail_01", "dirt", 3.0, 0.5, 1, 0.0, 0.58, 0.8, 0.8, false, 55.0, false, "dirt"],
	RoadSegmentData.RoadKind.BRIDGE: ["bridge_01", "metal", 12.0, 1.0, 2, 0.0, 1.0, 1.0, 0.0, false, 55.0, true, "highway"],
}

static func make(kind: int, width := 0.0) -> RoadSegmentData:
	var k: Array = KINDS[kind]
	var d := RoadSegmentData.new()
	d.id = String(k[0])
	d.road_kind = kind
	d.surface_tag = String(k[1])
	d.road_width = width if width > 0.0 else float(k[2])
	d.shoulder_width = float(k[3])
	d.lane_count = int(k[4])
	d.bank_angle_deg = float(k[5])
	d.grip_multiplier = float(k[6])
	d.top_speed_multiplier = float(k[7])
	d.mud_gain_multiplier = float(k[8])
	d.has_crosswalks = bool(k[9])
	d.crosswalk_spacing = float(k[10])
	d.has_bridge_rails = bool(k[11])
	var style := String(k[12])
	var lanes: int = d.lane_count if style == "highway" else maxi(1, d.lane_count / 2)
	d.road_material = RoadKit.material(style, { "half_width": d.road_width * 0.5, "lanes": lanes, "unit_uv": true, "along": d.road_width })
	var cw := StandardMaterial3D.new()
	cw.albedo_color = Color(0.9, 0.9, 0.87)
	cw.roughness = 0.55
	d.crosswalk_material = cw
	return d
