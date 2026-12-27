extends RefCounted
## The buildings you can walk into off the avenue (owner's pick, Nov 11: "City interiors"; asset catalog part 2 §2,
## "Realistic buildings & interiors": hospitals, police stations, fire stations, shopping malls, hotels, nightclubs,
## restaurants, schools, office interiors, underground parking — the mall is mall_interior.gd). Each builder lays its
## rooms into an interior_view.gd with the view's kit (shell, box, cyl, light, sign, spot, people, model); `use` answers
## ENTER at its spots. All names are original. The street's doors: street_slice.gd DOORS ("interior" doors open here).

const Venues := preload("res://scripts/city/venue_interiors.gd")
const Shops := preload("res://scripts/city/shop_interiors.gd")
const Rides := preload("res://scripts/city/ride_interiors.gd")
const Hood := preload("res://scripts/city/hood.gd")
const Cave := preload("res://scripts/explore/cave_build.gd")
const Wasteland := preload("res://scripts/city/wasteland.gd")
const Undercity := preload("res://scripts/city/undercity.gd")

const DOORS := {
	"hospital": "MERIDIAN GENERAL HOSPITAL",
	"police": "POLICE · PRECINCT 7",
	"fire": "FIRE STATION 12",
	"hotel": "THE AURELIAN HOTEL",
	"nightclub": "NIGHTCLUB",
	"restaurant": "EMBER & OAK GRILL",
	"school": "NEXUS ACADEMY",
	"office": "HELIX SYSTEMS · FLOOR 31",
	"parking": "UNDERGROUND PARKING",
	"metro": "METRO · CENTRAL LINE",
	"tower": "HIGHWATCH · THE TERRACE",
	"hood": "THE LOWLINE · SOUTHSIDE",
	"wasteland": "THE EMBERLANDS",
	"undercity": "THE DEEP",
}

## the rooms you walk into from a 3D region's Street View rather than off a street slice's avenue (venue_interiors.gd;
## main.gd `_enter_venue`): Thalassia's places of entertainment
const VENUES := {
	"cinema": "PEARL CINEMA",
	"theatre": "GRAND TIDAL THEATRE",
	"palace": "THE ROYAL PALACE",
	"arcade": "REEF ARCADE",
	"bazaar": "SUNKEN MARKET",
	"conservatory": "CORAL GARDEN CONSERVATORY",
	"lab": "RESEARCH RING · LAB",
	"farm": "AQUA FARMS HALL",
	"harbour": "THALASSIA PORT TERMINAL",
	"general": "GENERAL STORE",
	"outfitter": "OUTFITTERS",
	"depot": "TRAVEL DEPOT",
	"shrine": "SHRINE HALL",
	"cafe": "CAFE",
	"ride-wheel": "TIDEWATER FERRIS WHEEL",
	"ride-carousel": "TIDEWATER CAROUSEL",
	"ride-tower": "TIDEWATER DROP TOWER",
	"ride-coaster": "TIDEWATER COASTER",
}
## the club's name by city
const CLUB := { "nexus": "PULSE", "neon": "SYNTHESIS", "coast": "TIDE" }
const CITY := { "nexus": "NEXUS CITY", "neon": "NEON CITY", "coast": "AZURE COAST" }
const MENU := [["Flame-grilled ribeye", 34], ["Smoked brisket plate", 26], ["Charred corn & chili butter", 12], ["Oak-fired flatbread", 18]]
const DRINKS := [["Neon Mule", 15], ["Fracture Fizz", 15], ["Midnight Old Fashioned", 18], ["Sparkling water", 4]]

static func title_of(kind: String, style: String) -> String:
	if kind == "hood":
		return Hood.title(style)
	if kind == "cave":
		return Cave.title(style)
	if kind == "wasteland":
		return Wasteland.title(style)
	if kind == "undercity":
		return Undercity.title(style)
	if kind == "nightclub":
		return "%s NIGHTCLUB" % String(CLUB.get(style, "PULSE"))
	if kind == "police":
		return "%s POLICE · PRECINCT 7" % String(CITY.get(style, "NEXUS CITY"))
	return String(DOORS.get(kind, VENUES.get(kind, kind.to_upper())))

static func build(v) -> void:
	v.title = title_of(v.kind, v.style)
	match v.kind:
		"hospital": _hospital(v)
		"police": _police(v)
		"fire": _fire(v)
		"hotel": _hotel(v)
		"nightclub": _nightclub(v)
		"restaurant": _restaurant(v)
		"school": _school(v)
		"office": _office(v)
		"parking": _parking(v)
		"metro": _metro(v)
		"tower": _tower(v)
		"hood": Hood.build(v)
		"wasteland": Wasteland.build(v)
		"undercity": Undercity.build(v)
		"cave": Cave.build(v)
		"cinema": Venues.cinema(v)
		"theatre": Venues.theatre(v)
		"palace": Venues.palace(v)
		"arcade": Venues.arcade(v)
		"bazaar", "conservatory", "lab", "farm", "harbour", "general", "outfitter", "depot", "shrine", "cafe": Shops.build(v)
		"ride-wheel", "ride-carousel", "ride-tower", "ride-coaster": Rides.build(v)
		_: _hospital(v)

## leaving: anything the room started (the club's music) stops
static func left(v) -> void:
	if v.kind == "nightclub":
		preload("res://scripts/audio/sound.gd").music_stop()

static func use(v, id: String) -> void:
	if String(v.kind) == "tower" and _tower_use(v, id):
		return
	if String(v.kind) == "hood" and Hood.use(v, id):
		return
	if String(v.kind) == "wasteland" and Wasteland.use(v, id):
		return
	if String(v.kind) == "undercity" and Undercity.use(v, id):
		return
	if String(v.kind) == "cave" and Cave.use(v, id):
		return
	if String(v.kind) in ["cinema", "theatre", "palace", "arcade"] and Venues.use(v, id):
		return
	if Rides.is_ride(String(v.kind)) and Rides.use(v, id):
		return
	if Shops.is_shop(String(v.kind)) and Shops.use(v, id):
		return
	match id:
		"checkup":
			if v.pay(40, "a check-up"):
				v.controls.toast("Dr. Imani Reyes: \"Pulse steady, lungs clear. Go easy on the street racing.\"")
		"pharmacy":
			v.controls.toast("Pharmacist: \"Prescriptions at the window — field kits come from the gear shops.\"")
		"er":
			v.controls.toast("Nurse Kobayashi: \"Bay three's free if you need it. Hope you don't.\"")
		"desk":
			var c = preload("res://scripts/racing/street_career.gd").load_or_fresh()
			if c.busts == 0 and c.escapes == 0:
				v.controls.toast("Sergeant Hale: \"Clean record. Keep it that way.\"")
			else:
				v.controls.toast("Sergeant Hale: \"%d bust%s and %d escape%s on file. We know the car, racer.\"" % [c.busts, "" if c.busts == 1 else "s", c.escapes, "" if c.escapes == 1 else "s"])
		"wanted":
			v.controls.toast("STREET RACING TASK FORCE — the Ghost, Vex, Nightjar. Reward for information.")
		"cells":
			v.controls.toast("A voice from the cell: \"I was only doing ninety…\"")
		"engine":
			v.controls.toast("Captain Okafor: \"Engine 12 rolls in forty seconds flat. Hands off the siren.\"")
		"pole":
			v.controls.toast("The pole's polished to a mirror. The crew comes down it in under three seconds.")
		"concierge":
			v.controls.toast("Concierge: \"The Sky Suite's taken tonight. The Gilded Bar is open until four.\"")
		"bar", "gilded":
			var i := int(v.data.get("drink", 0)) % DRINKS.size()
			v.data.drink = i + 1
			if v.pay(int(DRINKS[i][1]), String(DRINKS[i][0])):
				v.controls.toast("%s — %d Nex. Cheers." % [String(DRINKS[i][0]), int(DRINKS[i][1])])
		"elevator":
			v.controls.toast("Guests only above the lobby.")
		"dj":
			v.controls.toast("DJ Kairo nods along: \"Next one's for the racers.\"")
		"vip":
			v.controls.toast("Bouncer: \"VIP's on the list. Legends only.\"")
		"order":
			var j := int(v.data.get("meal", 0)) % MENU.size()
			v.data.meal = j + 1
			if v.pay(int(MENU[j][1]), String(MENU[j][0])):
				v.controls.toast("%s — %d Nex. Chef plates it hot off the oak fire." % [String(MENU[j][0]), int(MENU[j][1])])
		"class":
			v.controls.toast("Ms. Adeyemi: \"Today — the Fracture: causes and consequences. Take a seat.\"")
		"hoops":
			v.controls.toast("Swish!" if randf() < 0.55 else "Off the rim.")
		"lockers":
			v.controls.toast("Locker 214. Someone's left a Skyways pass in it.")
		"helix":
			v.controls.toast("Reception: \"Helix Systems — we build the city's traffic brain. Badge in, please.\"")
		"meeting":
			v.controls.toast("On the screen: Q4 — RIFT SENSOR NETWORK · 98.6% UPTIME.")
		"paystation":
			v.controls.toast("Ticket validated. First hour free.")
		"ride":
			if String(v.data.get("train", "")) != "docked":
				v.controls.toast("The next train is %d s away." % int(ceil(float(v.data.get("next_in", 0.0)))))
			elif v.pay(3, "a metro fare"):
				# the Central Line: up at the far end of the avenue from wherever you are (here: the hub)
				var south := int(v.data.get("rides", 0)) % 2 == 0
				v.data.rides = int(v.data.get("rides", 0)) + 1
				v.exit_at = Vector3(12.6, 0.18, 860.0 if south else -860.0)
				v.leave()
		"ticket":
			v.controls.toast("Central Line: NORTH END ⇄ HUB ⇄ SOUTH END · 3 Nex a ride")
		_:
			pass

# --------------------------------------------------------------------------------------------- shared pieces
static func _chair(v, at: Vector3, yaw: float, m: Material) -> void:
	var b := Basis(Vector3.UP, yaw)
	v.box(Vector3(0.48, 0.08, 0.48), at + Vector3(0, 0.45, 0), m, false)
	v.box(Vector3(0.48, 0.5, 0.08), at + b * Vector3(0, 0.72, -0.22), m, false).rotation.y = yaw
	for dx: float in [-0.2, 0.2]:
		for dz: float in [-0.2, 0.2]:
			v.box(Vector3(0.05, 0.42, 0.05), at + Vector3(dx, 0.21, dz), v.mat(Color(0.2, 0.2, 0.22), 0.4, 0.7), false)

static func _table(v, at: Vector3, size: Vector2, top: Material, h := 0.75) -> void:
	v.box(Vector3(size.x, 0.06, size.y), at + Vector3(0, h, 0), top, false)
	v.box(Vector3(0.12, h, 0.12), at + Vector3(0, h * 0.5, 0), v.mat(Color(0.15, 0.15, 0.17), 0.4, 0.6), false)
	# one box the size of the table keeps you from walking through it
	v.obstacles.append(AABB(at + Vector3(-size.x * 0.5, 0, -size.y * 0.5), Vector3(size.x, h, size.y)))

static func _desk_pc(v, at: Vector3, yaw: float, screen: Color) -> void:
	var b := Basis(Vector3.UP, yaw)
	v.box(Vector3(1.6, 0.05, 0.8), at + Vector3(0, 0.74, 0), v.mat(Color(0.85, 0.85, 0.83), 0.5), false)
	v.box(Vector3(1.5, 0.7, 0.05), at + b * Vector3(0, 0.37, -0.36), v.mat(Color(0.3, 0.3, 0.32), 0.6), false).rotation.y = yaw
	var mon = v.box(Vector3(0.62, 0.38, 0.04), at + b * Vector3(0, 1.05, -0.2), v.glow(screen, 1.4), false)
	mon.rotation.y = yaw
	v.obstacles.append(AABB(at + Vector3(-0.8, 0, -0.8), Vector3(1.6, 0.8, 1.6)))
	_chair(v, at + b * Vector3(0, 0, 0.6), yaw + PI, v.mat(Color(0.12, 0.12, 0.14), 0.6))

## an open laptop on a desk (asset catalog "Everyday civilian life": laptops): base, lid, lit screen
static func _laptop(v, at: Vector3, yaw: float, screen: Color) -> void:
	var b := Basis(Vector3.UP, yaw)
	var base = v.box(Vector3(0.34, 0.018, 0.24), at + Vector3(0, 0.01, 0), v.mat(Color(0.2, 0.2, 0.22), 0.5, 0.6), false)
	base.rotation.y = yaw
	var lid = v.box(Vector3(0.34, 0.22, 0.012), at + b * Vector3(0, 0.12, -0.12), v.mat(Color(0.2, 0.2, 0.22), 0.5, 0.6), false)
	lid.rotation.y = yaw
	lid.rotation.x = -0.25
	var scr = v.box(Vector3(0.3, 0.18, 0.004), at + b * Vector3(0, 0.12, -0.113), v.glow(screen, 1.2), false)
	scr.rotation.y = yaw
	scr.rotation.x = -0.25

## a wheelchair (hospitals): seat, back, two big wheels, two casters
static func _wheelchair(v, at: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var frame = v.mat(Color(0.2, 0.2, 0.22), 0.5, 0.7)
	var seat = v.mat(Color(0.15, 0.2, 0.3), 0.8)
	v.box(Vector3(0.5, 0.06, 0.45), at + Vector3(0, 0.5, 0), seat, false).rotation.y = yaw
	v.box(Vector3(0.5, 0.5, 0.05), at + b * Vector3(0, 0.78, 0.22), seat, false).rotation.y = yaw
	for sx in [-0.3, 0.3]:
		var w = v.cyl(0.3, 0.03, at + b * Vector3(sx, 0.3, 0.1), frame, false)
		w.rotation.z = PI * 0.5
		w.rotation.y = yaw
		var c = v.cyl(0.08, 0.03, at + b * Vector3(sx * 0.7, 0.08, -0.28), frame, false)
		c.rotation.z = PI * 0.5
		c.rotation.y = yaw
		v.box(Vector3(0.03, 0.03, 0.3), at + b * Vector3(sx, 0.62, 0.0), frame, false).rotation.y = yaw
	v.box(Vector3(0.44, 0.03, 0.2), at + b * Vector3(0, 0.12, -0.3), frame, false).rotation.y = yaw
	v.obstacles.append(AABB(at + Vector3(-0.35, 0, -0.35), Vector3(0.7, 1.0, 0.7)))

static func _plant(v, at: Vector3) -> void:
	v.cyl(0.32, 0.55, at, v.mat(Color(0.25, 0.25, 0.27), 0.6))
	var leaves = v.cyl(0.55, 1.2, at + Vector3(0, 0.55, 0), v.mat(Color(0.18, 0.42, 0.2), 0.9), false, 0.1)
	leaves.scale = Vector3(1, 1, 1)

static func _ceiling_lights(v, r: Rect2, y: float, every: float, m: Material) -> void:
	var x := r.position.x + every * 0.5
	while x < r.end.x:
		var z := r.position.y + every * 0.5
		while z < r.end.y:
			v.box(Vector3(1.2, 0.05, 0.4), Vector3(x, y - 0.03, z), m, false)
			z += every
		x += every

# --------------------------------------------------------------------------------------------- the hospital
static func _hospital(v) -> void:
	var r := Rect2(-16, -34, 32, 34)
	v.environment(Color(0.85, 0.92, 0.95), 0.45)
	v.shell(r, 4.6, v.mat(Color(0.7, 0.74, 0.74), 0.25), v.mat(Color(0.66, 0.78, 0.76), 0.85), v.mat(Color(0.95, 0.96, 0.96), 0.9))
	_ceiling_lights(v, r, 4.6, 5.0, v.glow(Color(0.95, 0.98, 1.0), 0.9))
	var teal = v.mat(Color(0.1, 0.55, 0.55), 0.5)
	var white = v.mat(Color(0.95, 0.96, 0.96), 0.4)
	# the cross and name over the reception
	v.box(Vector3(0.6, 1.8, 0.1), Vector3(0, 3.6, -11.6), v.glow(Color(0.2, 0.95, 0.5), 2.5), false)
	v.box(Vector3(1.8, 0.6, 0.1), Vector3(0, 3.6, -11.6), v.glow(Color(0.2, 0.95, 0.5), 2.5), false)
	v.box(Vector3(10, 4.6, 0.2), Vector3(0, 2.3, -11.8), v.mat(Color(0.9, 0.94, 0.93), 0.8))
	v.sign("MERIDIAN GENERAL", Vector3(0, 2.6, -11.6), 0.0, Color(0.1, 0.45, 0.45), 72, false)
	# reception desk
	v.box(Vector3(7.0, 1.1, 1.0), Vector3(0, 0.55, -8.0), teal)
	v.box(Vector3(7.2, 0.08, 1.2), Vector3(0, 1.14, -8.0), white, false)
	v.spot("checkup", "RECEPTION · CHECK-UP (40 Nex)", Vector3(0, 0, -6.6))
	# waiting chairs on the left, magazines on low tables
	for row in 3:
		for k in 5:
			_chair(v, Vector3(-13.0 + k * 1.0, 0, -4.0 - row * 2.6), PI, teal)
	v.sign("WAITING AREA", Vector3(-15.7, 3.0, -7.5), PI * 0.5, Color(0.1, 0.45, 0.45), 56, false)
	# wheelchairs parked by the waiting area and one at the doors
	for k in 3:
		_wheelchair(v, Vector3(-14.6 + k * 0.9, 0, -11.2), PI)
	_wheelchair(v, Vector3(6.0, 0, -1.8), PI * 0.5)
	# pharmacy on the right
	v.box(Vector3(1.0, 1.1, 7.0), Vector3(12.0, 0.55, -6.5), white)
	for k in 4:
		v.box(Vector3(0.5, 0.05, 6.4), Vector3(15.3, 0.9 + k * 0.55, -6.5), white, false)
		for j in 10:
			var c: Color = [Color(0.9, 0.3, 0.3), Color(0.3, 0.6, 0.95), Color(0.95, 0.85, 0.3), Color(0.4, 0.85, 0.5)][(j + k) % 4]
			v.box(Vector3(0.3, 0.3, 0.4), Vector3(15.3, 1.1 + k * 0.55, -9.2 + j * 0.6), v.mat(c, 0.6), false)
	v.sign("PHARMACY", Vector3(15.7, 3.4, -6.5), -PI * 0.5, Color(0.2, 0.95, 0.5), 64)
	v.spot("pharmacy", "PHARMACY", Vector3(10.6, 0, -6.5))
	# the nurses' station and the emergency bays at the back
	v.box(Vector3(6.0, 1.1, 2.0), Vector3(0, 0.55, -19.0), white)
	for k in 3:
		v.box(Vector3(0.5, 0.32, 0.04), Vector3(-1.6 + k * 1.6, 1.35, -19.6), v.glow(Color(0.3, 1.0, 0.6), 1.5), false)
	v.sign("EMERGENCY", Vector3(0, 3.8, -33.6), 0.0, Color(1.0, 0.3, 0.3), 80)
	var curtain = v.mat(Color(0.55, 0.75, 0.85), 0.9)
	for k in 4:
		var x := -12.0 + k * 8.0
		v.box(Vector3(1.0, 0.55, 2.1), Vector3(x, 0.45, -30.5), white)
		v.box(Vector3(0.9, 0.12, 0.5), Vector3(x, 0.78, -31.3), v.mat(Color(0.9, 0.9, 0.95), 0.9), false)
		v.box(Vector3(0.05, 2.2, 4.0), Vector3(x - 3.2, 1.3, -31.0), curtain)
		v.box(Vector3(0.6, 0.45, 0.06), Vector3(x + 1.0, 1.7, -33.5), v.glow(Color(0.2, 1.0, 0.5), 1.8), false)
		v.cyl(0.03, 1.8, Vector3(x - 0.9, 0, -29.6), v.mat(Color(0.7, 0.72, 0.75), 0.3, 0.8), false)
	v.spot("er", "EMERGENCY BAYS", Vector3(0, 0, -24.0), 3.0)
	_plant(v, Vector3(-14.5, 0, -1.5))
	_plant(v, Vector3(14.5, 0, -1.5))
	v.light(Vector3(0, 3.8, -6), Color(1, 1, 1), 0.6, 16.0)
	v.light(Vector3(0, 3.8, -26), Color(0.95, 1.0, 1.0), 0.6, 16.0)
	v.staff([[Vector3(-1.0, 0, -9.3), 0.0, "uniform-scrubs", "female"], [Vector3(1.6, 0, -9.3), 0.0, "npc-doctor", "male"],
		[Vector3(13.4, 0, -6.0), -PI * 0.5, "npc-doctor", "female"], [Vector3(1.0, 0, -20.6), 0.0, "uniform-scrubs", "male"],
		[Vector3(-4.0, 0, -27.0), 0.7, "npc-doctor", "male"], [Vector3(6.0, 0, -3.5), PI, "npc-paramedic", "female"]])
	v.people([[Vector3(-11.5, 0, -5.2), PI], [Vector3(-10.0, 0, -10.4), 2.6], [Vector3(5.0, 0, -26.0), -0.4], [Vector3(-6.0, 0, -15.0), 1.2]], 11)

# --------------------------------------------------------------------------------------------- the police station
static func _police(v) -> void:
	var r := Rect2(-15, -32, 30, 32)
	v.environment(Color(0.7, 0.75, 0.85), 0.55)
	v.shell(r, 4.4, v.mat(Color(0.32, 0.35, 0.4), 0.4), v.mat(Color(0.62, 0.65, 0.7), 0.85), v.mat(Color(0.8, 0.82, 0.85), 0.9))
	_ceiling_lights(v, r, 4.4, 5.0, v.glow(Color(0.92, 0.96, 1.0), 1.5))
	var navy = v.mat(Color(0.08, 0.12, 0.25), 0.5)
	var blue = v.glow(Color(0.2, 0.45, 1.0), 2.0)
	for zz: float in [-0.5, -31.5]:
		v.box(Vector3(29.4, 0.12, 0.05), Vector3(0, 1.2, zz + (0.3 if zz < -1.0 else -0.3)), blue, false)
	# the badge and name
	v.box(Vector3(1.2, 1.4, 0.1), Vector3(0, 3.3, -9.4), v.glow(Color(0.95, 0.8, 0.3), 1.6), false)
	v.sign(title_of("police", v.style), Vector3(0, 2.3, -9.35), 0.0, Color(0.9, 0.92, 1.0), 56, false)
	v.box(Vector3(12, 4.4, 0.2), Vector3(0, 2.2, -9.6), navy)
	# the front desk behind glass
	v.box(Vector3(8.0, 1.2, 1.0), Vector3(0, 0.6, -6.5), navy)
	v.box(Vector3(8.0, 1.4, 0.06), Vector3(0, 1.9, -6.5), v.glass(), false)
	v.spot("desk", "FRONT DESK", Vector3(0, 0, -5.2))
	# the wanted board: the street racing task force (street_career.gd's legends)
	v.box(Vector3(0.1, 2.2, 4.4), Vector3(-14.7, 1.9, -5.0), v.mat(Color(0.75, 0.68, 0.5), 0.9), false)
	for k in 3:
		v.box(Vector3(0.05, 0.9, 0.7), Vector3(-14.6, 2.1, -6.4 + k * 1.4), v.mat([Color(0.2, 0.2, 0.25), Color(0.5, 0.3, 0.3), Color(0.3, 0.35, 0.45)][k], 0.8), false)
	v.sign("MOST WANTED\nGHOST · VEX · NIGHTJAR", Vector3(-14.55, 3.2, -5.0), PI * 0.5, Color(0.85, 0.15, 0.15), 40, false)
	v.spot("wanted", "WANTED BOARD", Vector3(-13.0, 0, -5.0), 2.0)
	# the bullpen
	for row in 2:
		for k in 3:
			_desk_pc(v, Vector3(-6.0 + k * 6.0, 0, -13.0 - row * 5.0), 0.0, Color(0.3, 0.55, 1.0))
	# holding cells along the back wall
	var bars = v.mat(Color(0.5, 0.52, 0.55), 0.3, 0.9)
	for c in 3:
		var x0 := -12.0 + c * 8.0
		v.box(Vector3(0.2, 4.4, 5.0), Vector3(x0 - 3.0, 2.2, -29.0), v.mat(Color(0.55, 0.57, 0.6), 0.8))
		for b in 22:
			v.box(Vector3(0.05, 3.0, 0.05), Vector3(x0 - 2.8 + b * 0.27, 1.5, -26.5), bars, false)
		v.obstacles.append(AABB(Vector3(x0 - 3.0, 0, -26.6), Vector3(6.0, 3.0, 0.2)))
		v.box(Vector3(3.0, 0.45, 0.6), Vector3(x0, 0.22, -31.2), v.mat(Color(0.5, 0.5, 0.52), 0.8))
	v.box(Vector3(0.2, 4.4, 5.0), Vector3(13.0, 2.2, -29.0), v.mat(Color(0.55, 0.57, 0.6), 0.8))
	v.spot("cells", "HOLDING CELLS", Vector3(-4.0, 0, -24.8), 2.4)
	# evidence lockers on the right wall
	for k in 8:
		v.box(Vector3(0.6, 2.0, 0.9), Vector3(14.4, 1.0, -4.0 - k * 0.95), v.mat(Color(0.3, 0.35, 0.3), 0.5, 0.6))
	v.light(Vector3(0, 3.8, -8), Color(0.95, 0.97, 1.0), 1.0, 16.0)
	v.light(Vector3(0, 3.8, -24), Color(0.9, 0.95, 1.0), 0.9, 16.0)
	v.staff([[Vector3(0.5, 0, -7.6), 0.0, "npc-police", "male"], [Vector3(-6.0, 0, -11.6), PI, "npc-police", "female"],
		[Vector3(6.2, 0, -16.6), 2.8, "npc-police", "male"], [Vector3(-9.0, 0, -21.5), 0.4, "npc-police", "female"],
		[Vector3(9.0, 0, -3.0), -1.4, "npc-security", "male"]])
	v.people([[Vector3(-4.0, 0, -29.5), 0.0]], 13)

# --------------------------------------------------------------------------------------------- the fire station
static func _fire_truck(v, at: Vector3) -> void:
	var red = v.mat(Color(0.75, 0.06, 0.05), 0.35, 0.3)
	var chrome = v.mat(Color(0.8, 0.82, 0.85), 0.2, 0.9)
	v.box(Vector3(2.5, 2.6, 2.4), at + Vector3(0, 1.6, 4.0), red)
	v.box(Vector3(2.3, 0.9, 0.05), at + Vector3(0, 2.4, 5.21), v.glass(Color(0.2, 0.3, 0.35, 0.8)), false)
	v.box(Vector3(2.5, 2.2, 6.0), at + Vector3(0, 1.4, -0.5), red)
	v.box(Vector3(2.52, 0.12, 6.02), at + Vector3(0, 1.0, -0.5), chrome, false)
	v.box(Vector3(0.9, 0.4, 7.0), at + Vector3(0, 2.75, -0.3), chrome, false)
	for k in 9:
		v.box(Vector3(0.9, 0.06, 0.06), at + Vector3(0, 2.98, -3.6 + k * 0.8), chrome, false)
	v.box(Vector3(1.6, 0.18, 0.3), at + Vector3(0, 2.98, 4.6), v.glow(Color(1.0, 0.15, 0.1), 3.0), false)
	for z: float in [3.8, -1.2, -2.6]:
		for x: float in [-1.25, 1.25]:
			var w = v.cyl(0.55, 0.4, at + Vector3(x, 0.55, z), v.mat(Color(0.06, 0.06, 0.07), 0.9), false)
			w.rotation.z = PI * 0.5
			w.position = at + Vector3(x, 0.55, z)
	v.sign("ENGINE 12", at + Vector3(1.27, 1.6, -0.5), PI * 0.5, Color(1.0, 0.85, 0.3), 56, false)

static func _fire(v) -> void:
	var r := Rect2(-17, -32, 34, 32)
	v.environment(Color(0.85, 0.82, 0.78), 0.6)
	v.shell(r, 8.0, v.mat(Color(0.5, 0.5, 0.5), 0.6), v.mat(Color(0.55, 0.3, 0.25), 0.9), v.mat(Color(0.35, 0.35, 0.37), 0.9), 6.0)
	_ceiling_lights(v, r, 8.0, 6.0, v.glow(Color(1.0, 0.97, 0.9), 1.6))
	var yellow = v.mat(Color(0.95, 0.8, 0.1), 0.6)
	for x: float in [-7.0, 7.0]:
		for s: float in [-1.7, 1.7]:
			v.box(Vector3(0.15, 0.02, 14.0), Vector3(x + s, 0.01, -8.0), yellow, false)
		_fire_truck(v, Vector3(x, 0, -9.0))
	v.spot("engine", "ENGINE 12", Vector3(-3.6, 0, -6.0), 2.4)
	# the gear wall: lockers with helmets and coats
	for k in 10:
		var z := -2.0 - k * 1.1
		v.box(Vector3(0.6, 2.2, 1.0), Vector3(-16.4, 1.1, z), v.mat(Color(0.3, 0.32, 0.35), 0.5, 0.6))
		v.box(Vector3(0.35, 0.3, 0.35), Vector3(-16.0, 2.45, z), v.mat(Color(0.95, 0.75, 0.1), 0.4), false)
		v.box(Vector3(0.15, 1.0, 0.6), Vector3(-15.95, 1.4, z), v.mat(Color(0.75, 0.6, 0.3), 0.8), false)
	# the mezzanine with the bunks, the stairs up, the pole down
	v.box(Vector3(34, 0.3, 8), Vector3(0, 4.2, -28.0), v.mat(Color(0.4, 0.4, 0.42), 0.7), false)
	v.box(Vector3(34, 1.0, 0.08), Vector3(0, 4.85, -24.0), v.mat(Color(0.8, 0.12, 0.1), 0.4, 0.4), false)
	for k in 4:
		v.box(Vector3(2.0, 0.5, 0.9), Vector3(-12.0 + k * 4.0, 4.6, -30.5), v.mat(Color(0.25, 0.3, 0.45), 0.9), false)
	v.obstacles.append(AABB(Vector3(-17, 0, -32), Vector3(34, 4.2, 7.8)))
	v.box(Vector3(34, 4.2, 0.2), Vector3(0, 2.1, -24.1), v.mat(Color(0.48, 0.27, 0.22), 0.9), false)
	for k in 12:
		v.box(Vector3(2.0, 0.25, 0.4), Vector3(-14.5, 0.25 + k * 0.35, -12.0 - k * 0.4), v.mat(Color(0.35, 0.35, 0.37), 0.7), false)
	v.obstacles.append(AABB(Vector3(-15.5, 0, -16.8), Vector3(2.0, 4.2, 4.8)))
	v.cyl(0.08, 8.0, Vector3(13.0, 0, -22.5), v.mat(Color(0.85, 0.65, 0.25), 0.15, 1.0))
	v.cyl(0.9, 0.06, Vector3(13.0, 0.0, -22.5), v.mat(Color(0.15, 0.15, 0.15), 0.9), false)
	v.spot("pole", "THE POLE", Vector3(13.0, 0, -21.0), 2.0)
	v.sign("STATION 12 · %s FIRE RESCUE" % String(CITY.get(v.style, "NEXUS CITY")), Vector3(0, 6.6, -31.7), 0.0, Color(1.0, 0.85, 0.3), 80)
	v.light(Vector3(0, 6.5, -10), Color(1.0, 0.95, 0.88), 1.4, 22.0)
	v.light(Vector3(0, 3.5, -27), Color(1.0, 0.9, 0.8), 0.8, 12.0)
	v.staff([[Vector3(-3.2, 0, -2.5), 0.6, "npc-firefighter", "male"], [Vector3(10.0, 0, -3.0), -0.6, "npc-firefighter", "female"],
		[Vector3(-14.5, 0, -6.0), 1.6, "npc-firefighter", "male"], [Vector3(3.0, 0, -20.0), 0.0, "npc-paramedic", "male"]])

# --------------------------------------------------------------------------------------------- the hotel
static func _hotel(v) -> void:
	var r := Rect2(-18, -34, 36, 34)
	v.environment(Color(1.0, 0.88, 0.72), 0.9)
	var marble = v.mat(Color(0.9, 0.88, 0.84), 0.12, 0.05)
	var wood = v.mat(Color(0.38, 0.24, 0.15), 0.5)
	var gold = v.mat(Color(0.9, 0.7, 0.3), 0.25, 1.0)
	v.shell(r, 9.0, marble, wood, v.mat(Color(0.95, 0.92, 0.85), 0.8))
	# a gold inlay down the middle, rugs in the lounge
	v.box(Vector3(2.0, 0.02, 30.0), Vector3(0, 0.01, -16.0), v.mat(Color(0.2, 0.15, 0.12), 0.2), false)
	v.box(Vector3(0.12, 0.025, 30.0), Vector3(-1.0, 0.012, -16.0), gold, false)
	v.box(Vector3(0.12, 0.025, 30.0), Vector3(1.0, 0.012, -16.0), gold, false)
	# chandeliers
	for z: float in [-9.0, -21.0]:
		v.cyl(0.03, 2.5, Vector3(0, 6.5, z), gold, false)
		v.cyl(1.6, 0.5, Vector3(0, 6.0, z), gold, false, 1.1)
		for k in 10:
			var a := TAU * k / 10.0
			v.box(Vector3(0.18, 0.5, 0.18), Vector3(cos(a) * 1.5, 5.75, z + sin(a) * 1.5), v.glow(Color(1.0, 0.88, 0.6), 3.0), false)
		v.light(Vector3(0, 5.5, z), Color(1.0, 0.85, 0.6), 1.5, 18.0)
	# reception at the back, the name above it
	if v.model("res://models/city/concierge-desk.glb", Vector3(0, 0, -29.2), 0.0, 5.0) == null:
		v.box(Vector3(10.0, 1.15, 1.4), Vector3(0, 0.58, -29.0), v.mat(Color(0.95, 0.94, 0.9), 0.1, 0.05))
		v.box(Vector3(10.1, 0.1, 1.5), Vector3(0, 1.2, -29.0), gold, false)
	v.box(Vector3(14, 6.0, 0.3), Vector3(0, 3.0, -33.7), v.mat(Color(0.12, 0.09, 0.07), 0.4))
	v.sign("THE AURELIAN", Vector3(0, 4.6, -33.5), 0.0, Color(1.0, 0.8, 0.4), 140)
	v.spot("concierge", "CONCIERGE", Vector3(0, 0, -27.4))
	# the lounge on the left: sofas round low tables, a grand piano
	for z: float in [-8.0, -16.0]:
		v.box(Vector3(6.0, 0.02, 5.0), Vector3(-10.5, 0.012, z), v.mat(Color(0.45, 0.1, 0.12), 0.95), false)
		for s: float in [-1.0, 1.0]:
			if v.model("res://models/city/sofa.glb", Vector3(-10.5, 0, z + s * 1.8), PI if s > 0.0 else 0.0, 2.6) == null:
				v.box(Vector3(2.6, 0.8, 0.9), Vector3(-10.5, 0.4, z + s * 1.8), v.mat(Color(0.2, 0.25, 0.35), 0.9))
		v.box(Vector3(1.4, 0.4, 0.8), Vector3(-10.5, 0.2, z), wood)
	v.box(Vector3(1.6, 1.0, 2.4), Vector3(-12.0, 0.5, -24.0), v.mat(Color(0.03, 0.03, 0.03), 0.15))
	v.box(Vector3(1.5, 0.05, 0.5), Vector3(-12.0, 1.0, -22.6), v.mat(Color(0.95, 0.95, 0.95), 0.4), false)
	# the elevators on the right wall
	for k in 3:
		var z := -10.0 - k * 4.0
		v.box(Vector3(0.1, 3.2, 2.0), Vector3(17.55, 1.6, z), gold, false)
		v.box(Vector3(0.05, 0.3, 0.8), Vector3(17.5, 3.5, z), v.glow(Color(1.0, 0.75, 0.3), 2.0), false)
	v.spot("elevator", "ELEVATORS", Vector3(15.6, 0, -14.0), 2.4)
	# the Gilded Bar by the door
	if v.model("res://models/city/bar-counter.glb", Vector3(12.5, 0, -4.5), -PI * 0.5, 4.4) == null:
		v.box(Vector3(1.0, 1.1, 6.0), Vector3(12.0, 0.55, -4.5), v.mat(Color(0.1, 0.08, 0.06), 0.3))
		v.box(Vector3(1.1, 0.06, 6.1), Vector3(12.0, 1.12, -4.5), gold, false)
	# the lounge's screen on the left wall
	v.model("res://models/city/tv-wall.glb", Vector3(-17.2, 0, -12.0), PI * 0.5, 3.2, false)
	for k in 12:
		v.cyl(0.07, 0.32, Vector3(17.2, 1.5 + (k % 2) * 0.5, -7.0 + k * 0.45), v.glow([Color(0.9, 0.6, 0.2), Color(0.5, 0.8, 0.4), Color(0.8, 0.3, 0.3)][k % 3], 1.2), false)
	v.sign("THE GILDED BAR", Vector3(17.6, 3.2, -4.5), -PI * 0.5, Color(1.0, 0.8, 0.4), 60)
	v.spot("gilded", "THE GILDED BAR · A DRINK", Vector3(10.6, 0, -4.5))
	for p in [Vector3(-16.5, 0, -2.0), Vector3(16.5, 0, -32.0), Vector3(-16.5, 0, -32.0)]:
		_plant(v, p)
	v.staff([[Vector3(-1.5, 0, -30.4), 0.0, "npc-business", "female"], [Vector3(1.5, 0, -30.4), 0.0, "npc-business", "male"],
		[Vector3(13.4, 0, -4.0), -PI * 0.5, "uniform-bartender", "male"], [Vector3(-4.0, 0, -2.5), PI, "npc-security", "male"]])
	v.people([[Vector3(-8.0, 0, -12.0), 0.8], [Vector3(-13.0, 0, -20.0), -0.5], [Vector3(3.0, 0, -14.0), 2.0], [Vector3(14.6, 0, -12.0), PI * 0.5]], 19)

# --------------------------------------------------------------------------------------------- the nightclub
const FLOOR_SHADER := """
shader_type spatial;
render_mode unshaded;
uniform vec3 a : source_color = vec3(1.0, 0.1, 0.6);
uniform vec3 b : source_color = vec3(0.1, 0.8, 1.0);
void fragment() {
	vec2 cell = floor(UV * vec2(14.0, 10.0));
	float h = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	float beat = step(0.5, fract(TIME * 2.0 + h));
	float pulse = 0.5 + 0.5 * sin(TIME * 4.0 + h * 6.283);
	vec2 g = abs(fract(UV * vec2(14.0, 10.0)) - 0.5);
	float edge = smoothstep(0.46, 0.5, max(g.x, g.y));
	vec3 c = mix(a, b, beat) * (0.25 + 0.9 * pulse);
	ALBEDO = mix(c, vec3(0.02), edge);
}
"""
const WALL_SHADER := """
shader_type spatial;
render_mode unshaded;
void fragment() {
	float bars = step(0.5, fract(UV.x * 24.0));
	float h = fract(sin(floor(UV.x * 24.0) * 91.7) * 4371.3);
	float level = 0.25 + 0.7 * abs(sin(TIME * (2.0 + h * 3.0) + h * 10.0));
	float lit = step(1.0 - UV.y, level) * bars;
	vec3 c = mix(vec3(1.0, 0.1, 0.55), vec3(0.2, 0.9, 1.0), UV.y);
	ALBEDO = c * lit + vec3(0.02, 0.0, 0.04);
}
"""

static func _nightclub(v) -> void:
	var r := Rect2(-17, -32, 34, 32)
	v.environment(Color(0.35, 0.15, 0.45), 0.5, Color(0.01, 0.0, 0.02), true)
	v.shell(r, 7.0, v.mat(Color(0.05, 0.05, 0.06), 0.3, 0.2), v.mat(Color(0.06, 0.05, 0.08), 0.6), v.mat(Color(0.03, 0.03, 0.04), 0.9))
	var pink := Color(1.0, 0.15, 0.6)
	var cyan := Color(0.15, 0.85, 1.0)
	# neon trim round the room
	for zz: float in [-31.6, -0.6]:
		v.box(Vector3(33.0, 0.08, 0.05), Vector3(0, 6.6, zz), v.glow(pink, 3.0), false)
	for xx: float in [-16.6, 16.6]:
		v.box(Vector3(0.05, 0.08, 31.0), Vector3(xx, 6.6, -16.0), v.glow(cyan, 3.0), false)
	# the LED dance floor
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(14.0, 10.0)
	fl.mesh = pm
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = FLOOR_SHADER
	sm.shader = sh
	fl.material_override = sm
	fl.position = Vector3(0, 0.02, -15.0)
	v.world.add_child(fl)
	# the DJ booth on its riser, the LED wall behind
	v.box(Vector3(12.0, 1.0, 5.0), Vector3(0, 0.5, -28.5), v.mat(Color(0.08, 0.08, 0.1), 0.4, 0.5))
	v.box(Vector3(4.0, 1.1, 1.0), Vector3(0, 1.55, -27.0), v.mat(Color(0.05, 0.05, 0.06), 0.3, 0.6), false)
	for k in 6:
		v.box(Vector3(0.25, 0.04, 0.25), Vector3(-1.3 + k * 0.52, 2.12, -27.0), v.glow([pink, cyan][k % 2], 3.0), false)
	var wall := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(16.0, 5.0)
	wall.mesh = qm
	var wm := ShaderMaterial.new()
	var wsh := Shader.new()
	wsh.code = WALL_SHADER
	wm.shader = wsh
	wall.material_override = wm
	wall.position = Vector3(0, 3.8, -31.7)
	v.world.add_child(wall)
	v.sign(String(CLUB.get(v.style, "PULSE")), Vector3(0, 6.2, -31.6), 0.0, pink, 140)
	v.spot("dj", "THE DJ BOOTH", Vector3(0, 0, -24.0), 2.6)
	# the bar down the right wall, bottles lit from behind
	v.box(Vector3(1.2, 1.15, 14.0), Vector3(12.5, 0.58, -12.0), v.mat(Color(0.04, 0.04, 0.05), 0.2, 0.6))
	v.box(Vector3(1.3, 0.05, 14.1), Vector3(12.5, 1.17, -12.0), v.glow(cyan, 2.0), false)
	v.box(Vector3(0.1, 2.4, 14.0), Vector3(16.7, 2.2, -12.0), v.glow(Color(0.25, 0.1, 0.35), 1.2), false)
	for k in 28:
		v.cyl(0.07, 0.32, Vector3(16.4, 1.4 + (k % 3) * 0.7, -18.5 + (k / 3) * 1.4 + (k % 3) * 0.3), v.glow([Color(1.0, 0.7, 0.2), cyan, pink, Color(0.6, 1.0, 0.4)][k % 4], 1.6), false)
	v.spot("bar", "BAR · ORDER A DRINK", Vector3(10.8, 0, -12.0))
	# the VIP booths on the left behind a rope
	for k in 3:
		var z := -6.0 - k * 6.0
		v.box(Vector3(2.4, 1.0, 4.0), Vector3(-15.3, 0.5, z), v.mat(Color(0.3, 0.05, 0.2), 0.7))
		v.box(Vector3(1.2, 0.5, 1.6), Vector3(-13.0, 0.25, z), v.mat(Color(0.05, 0.05, 0.06), 0.2, 0.7))
		v.box(Vector3(0.05, 0.06, 4.0), Vector3(-14.1, 1.05, z), v.glow(pink, 3.0), false)
	for k in 6:
		v.cyl(0.05, 1.0, Vector3(-11.0, 0, -3.0 - k * 3.6), v.mat(Color(0.9, 0.75, 0.35), 0.2, 1.0), false)
	v.box(Vector3(0.06, 0.06, 18.0), Vector3(-11.0, 0.9, -12.0), v.mat(Color(0.6, 0.05, 0.1), 0.6), false)
	v.spot("vip", "VIP", Vector3(-9.8, 0, -12.0), 2.0)
	# lasers from the booth, swinging over the floor
	var beams: Array = []
	for k in 6:
		var beam := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.03
		cm.bottom_radius = 0.03
		cm.height = 40.0
		cm.radial_segments = 4
		beam.mesh = cm
		var bm := StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.albedo_color = Color(0.3, 1.0, 0.4, 0.55) if k % 2 == 0 else Color(1.0, 0.2, 0.7, 0.55)
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		beam.material_override = bm
		var pivot := Node3D.new()
		pivot.position = Vector3(-3.0 + k * 1.2, 6.2, -29.0)
		v.world.add_child(pivot)
		beam.position = Vector3(0, -20.0, 0)
		pivot.add_child(beam)
		beams.append(pivot)
	var lights: Array = [v.light(Vector3(-5, 5.5, -15), pink, 2.5, 14.0), v.light(Vector3(5, 5.5, -15), cyan, 2.5, 14.0)]
	var t := [0.0]
	v.animate.append(func(dt: float) -> void:
		t[0] += dt
		for i in beams.size():
			var p: Node3D = beams[i]
			p.rotation = Vector3(-1.1 + 0.35 * sin(t[0] * 0.9 + i), 0.0, 0.6 * sin(t[0] * 1.3 + i * 1.7))
		(lights[0] as OmniLight3D).light_energy = 1.5 + 1.5 * absf(sin(t[0] * 4.0))
		(lights[1] as OmniLight3D).light_energy = 1.5 + 1.5 * absf(cos(t[0] * 4.0)))
	var crowd: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 30:
		crowd.append([Vector3(rng.randf_range(-6.5, 6.5), 0, rng.randf_range(-19.5, -10.5)), rng.randf() * TAU])
	v.staff([[Vector3(0, 1.0, -27.9), 0.0, "uniform-bartender", "male"], [Vector3(14.2, 0, -10.0), -PI * 0.5, "uniform-bartender", "female"],
		[Vector3(-10.0, 0, -4.0), PI * 0.5, "npc-security", "male"]])
	for k in 5:
		crowd.append([Vector3(9.8, 0, -7.0 - k * 2.4), PI * 0.5])
	v.people(crowd, 23)
	preload("res://scripts/audio/sound.gd").music("res://audio/radio/neon-frequency-after-hours.ogg", -6.0)

# --------------------------------------------------------------------------------------------- the restaurant
static func _restaurant(v) -> void:
	var r := Rect2(-14, -28, 28, 28)
	v.environment(Color(1.0, 0.8, 0.6), 0.75)
	var oak = v.mat(Color(0.42, 0.27, 0.16), 0.55)
	var dark = v.mat(Color(0.18, 0.12, 0.08), 0.5)
	v.shell(r, 4.4, v.mat(Color(0.3, 0.19, 0.11), 0.45), v.mat(Color(0.45, 0.2, 0.15), 0.95), v.mat(Color(0.15, 0.1, 0.08), 0.9))
	# pendant lights over the tables
	var grid: Array = []
	for row in 3:
		for k in 3:
			grid.append(Vector3(-5.0 + k * 5.0, 0, -6.0 - row * 5.0))
	for at: Vector3 in grid:
		_table(v, at, Vector2(1.2, 1.2), oak)
		for s in 4:
			var a := s * PI * 0.5
			_chair(v, at + Vector3(sin(a), 0, cos(a)) * 0.95, a + PI, dark)
		v.cyl(0.01, 1.2, at + Vector3(0, 3.2, 0), dark, false)
		v.cyl(0.25, 0.3, at + Vector3(0, 2.9, 0), v.glow(Color(1.0, 0.75, 0.4), 2.5), false, 0.1)
	# booths down the left wall
	for k in 4:
		var z := -5.0 - k * 5.0
		v.box(Vector3(1.0, 1.2, 0.5), Vector3(-13.0, 0.6, z - 1.3), v.mat(Color(0.5, 0.12, 0.1), 0.8))
		v.box(Vector3(1.0, 1.2, 0.5), Vector3(-13.0, 0.6, z + 1.3), v.mat(Color(0.5, 0.12, 0.1), 0.8))
		_table(v, Vector3(-12.6, 0, z), Vector2(1.6, 1.4), oak)
	# the open kitchen at the back: a pass, the oak-fired grill, the hood
	v.box(Vector3(16.0, 1.1, 1.0), Vector3(2.0, 0.55, -22.0), v.mat(Color(0.7, 0.7, 0.72), 0.25, 0.9))
	v.box(Vector3(16.2, 0.06, 1.2), Vector3(2.0, 1.13, -22.0), v.mat(Color(0.2, 0.2, 0.2), 0.3), false)
	v.box(Vector3(5.0, 1.0, 1.4), Vector3(2.0, 0.5, -26.5), v.mat(Color(0.12, 0.12, 0.13), 0.4, 0.7))
	var fire = v.box(Vector3(4.6, 0.25, 1.1), Vector3(2.0, 1.1, -26.5), v.glow(Color(1.0, 0.45, 0.1), 4.0), false, true)
	v.box(Vector3(5.6, 1.2, 2.0), Vector3(2.0, 3.6, -26.5), v.mat(Color(0.6, 0.6, 0.62), 0.3, 0.9), false)
	var flame = v.light(Vector3(2.0, 1.8, -25.0), Color(1.0, 0.55, 0.2), 1.5, 9.0)
	var t := [0.0]
	v.animate.append(func(dt: float) -> void:
		t[0] += dt
		flame.light_energy = 1.2 + 0.5 * sin(t[0] * 13.0) * sin(t[0] * 7.3)
		fire.scale.y = 1.0 + 0.4 * absf(sin(t[0] * 9.0)))
	v.sign("EMBER & OAK", Vector3(2.0, 3.1, -25.4), 0.0, Color(1.0, 0.6, 0.25), 90)
	v.spot("order", "THE PASS · ORDER", Vector3(2.0, 0, -20.6))
	# the host stand and a bar by the door
	v.box(Vector3(0.9, 1.1, 0.6), Vector3(-3.2, 0.55, -2.4), dark)
	v.box(Vector3(1.0, 1.1, 8.0), Vector3(11.5, 0.55, -8.0), dark)
	v.spot("bar", "BAR · A DRINK", Vector3(10.2, 0, -8.0))
	v.light(Vector3(0, 3.5, -10), Color(1.0, 0.8, 0.6), 1.0, 16.0)
	v.staff([[Vector3(-3.2, 0, -3.2), PI, "uniform-bartender", "female"], [Vector3(0.5, 0, -24.0), 0.0, "npc-chef", "male"],
		[Vector3(3.5, 0, -24.2), 0.3, "npc-chef", "female"], [Vector3(12.8, 0, -7.0), -PI * 0.5, "uniform-bartender", "male"]])
	v.people([[Vector3(-5.0, 0, -7.6), PI], [Vector3(5.0, 0, -12.6), 0.4], [Vector3(-12.0, 0, -11.0), PI * 0.5]], 29)

# --------------------------------------------------------------------------------------------- the school
static func _school(v) -> void:
	var r := Rect2(-18, -40, 36, 40)
	v.environment(Color(0.95, 0.95, 0.9), 0.45)
	v.shell(r, 4.2, v.mat(Color(0.6, 0.6, 0.56), 0.3), v.mat(Color(0.75, 0.7, 0.58), 0.9), v.mat(Color(0.95, 0.95, 0.93), 0.9))
	_ceiling_lights(v, r, 4.2, 5.0, v.glow(Color(1.0, 1.0, 0.95), 0.9))
	var blue = v.mat(Color(0.15, 0.3, 0.65), 0.4, 0.6)
	# lockers down the hall
	for s: float in [-1.0, 1.0]:
		for k in 12:
			v.box(Vector3(0.5, 1.9, 0.6), Vector3(s * 4.7, 0.95, -2.0 - k * 0.65), blue)
	v.spot("lockers", "LOCKERS", Vector3(3.6, 0, -6.0), 1.6)
	v.sign("NEXUS ACADEMY", Vector3(0, 3.3, -14.2), 0.0, Color(0.15, 0.3, 0.65), 90, false)
	# the dividing wall: the classroom left, the gym right, a doorway into each
	var wall = v.mat(Color(0.85, 0.82, 0.7), 0.9)
	v.box(Vector3(14.6, 4.2, 0.2), Vector3(-10.7, 2.1, -14.5), wall)
	v.box(Vector3(14.6, 4.2, 0.2), Vector3(10.7, 2.1, -14.5), wall)
	v.box(Vector3(0.2, 4.2, 25.5), Vector3(0, 2.1, -27.25), wall)
	# the classroom: desks in rows facing the whiteboard
	for row in 4:
		for k in 4:
			var at := Vector3(-13.0 + k * 2.6, 0, -21.0 - row * 3.0)
			_table(v, at, Vector2(1.2, 0.6), v.mat(Color(0.75, 0.6, 0.4), 0.6), 0.72)
			_chair(v, at + Vector3(0, 0, 0.7), 0.0, blue)
	v.box(Vector3(7.0, 2.0, 0.08), Vector3(-9.0, 2.0, -39.7), v.mat(Color(0.97, 0.97, 0.97), 0.2), false)
	v.sign("THE FRACTURE: CAUSES & CONSEQUENCES", Vector3(-9.0, 2.4, -39.6), 0.0, Color(0.1, 0.25, 0.6), 44, false)
	_table(v, Vector3(-9.0, 0, -36.5), Vector2(2.0, 0.9), v.mat(Color(0.5, 0.35, 0.22), 0.6))
	v.spot("class", "CLASSROOM", Vector3(-9.0, 0, -18.0), 2.4)
	# the gym: a sprung floor, the court lines, two hoops, bleachers
	v.box(Vector3(17.4, 0.04, 25.0), Vector3(9.0, 0.02, -27.5), v.mat(Color(0.75, 0.55, 0.32), 0.35), false)
	var line = v.mat(Color(0.95, 0.95, 0.95), 0.6)
	v.box(Vector3(15.0, 0.05, 0.1), Vector3(9.0, 0.04, -27.5), line, false)
	v.box(Vector3(0.1, 0.05, 22.0), Vector3(2.0, 0.04, -27.5), line, false)
	v.box(Vector3(0.1, 0.05, 22.0), Vector3(16.5, 0.04, -27.5), line, false)
	for z: float in [-17.0, -38.5]:
		var s := 1.0 if z < -20.0 else -1.0
		v.cyl(0.08, 3.05, Vector3(9.0, 0, z), v.mat(Color(0.3, 0.3, 0.32), 0.4, 0.8))
		v.box(Vector3(1.8, 1.05, 0.05), Vector3(9.0, 3.5, z + s * 0.4), v.mat(Color(0.95, 0.95, 0.95, 1.0), 0.2), false)
		var hoop := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.21
		tm.outer_radius = 0.24
		hoop.mesh = tm
		hoop.material_override = v.mat(Color(1.0, 0.4, 0.1), 0.4, 0.6)
		hoop.position = Vector3(9.0, 3.05, z + s * 0.75)
		v.static_root.add_child(hoop)
	for k in 4:
		v.box(Vector3(0.9, 0.45 * (k + 1), 18.0), Vector3(17.3 - k * 0.9, 0.225 * (k + 1), -27.5), v.mat(Color(0.55, 0.4, 0.25), 0.7), false)
	v.obstacles.append(AABB(Vector3(14.2, 0, -36.5), Vector3(3.8, 2.0, 18.0)))
	v.spot("hoops", "SHOOT A HOOP", Vector3(9.0, 0, -35.0), 2.4)
	v.sign("GO CONDORS", Vector3(17.7, 3.4, -27.5), -PI * 0.5, Color(0.95, 0.75, 0.2), 90, false)
	v.light(Vector3(-9, 3.6, -27), Color(1.0, 1.0, 0.95), 0.6, 14.0)
	v.light(Vector3(9, 3.6, -27), Color(1.0, 1.0, 0.95), 0.6, 14.0)
	v.staff([[Vector3(-9.0, 0, -38.2), 0.0, "npc-business", "female"], [Vector3(9.0, 0, -22.0), PI, "npc-business", "male"]])
	v.people([[Vector3(-11.5, 0, -24.0), PI], [Vector3(2.5, 0, -8.0), -1.0], [Vector3(-2.0, 0, -11.0), 1.4],
		[Vector3(7.0, 0, -33.0), 0.3], [Vector3(11.0, 0, -30.0), 2.4], [Vector3(15.6, 0.9, -25.0), -PI * 0.5]], 31)

# --------------------------------------------------------------------------------------------- the office floor
static func _office(v) -> void:
	var r := Rect2(-18, -30, 36, 30)
	v.environment(Color(0.85, 0.9, 1.0), 0.55, Color(0.03, 0.04, 0.08))
	v.shell(r, 4.0, v.mat(Color(0.3, 0.33, 0.38), 0.95), v.mat(Color(0.9, 0.9, 0.92), 0.9), v.mat(Color(0.92, 0.93, 0.95), 0.9))
	_ceiling_lights(v, r, 4.0, 4.5, v.glow(Color(0.95, 0.98, 1.0), 1.4))
	# the window wall: the whole back is glass over the night city
	var back := r.position.y
	v.box(Vector3(35.4, 3.6, 0.05), Vector3(0, 2.0, back + 0.35), v.glass(Color(0.4, 0.5, 0.6, 0.15)), false)
	var facade := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = preload("res://scripts/city/nexus_districts.gd").FACADE_SHADER
	facade.shader = sh
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for k in 14:
		var w := rng.randf_range(14.0, 30.0)
		var h := rng.randf_range(40.0, 140.0)
		var t := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(w, h, w)
		t.mesh = bm
		t.material_override = facade
		t.position = Vector3(-120.0 + k * 18.0 + rng.randf_range(-4, 4), h * 0.5 - 100.0, back - 60.0 - rng.randf_range(0, 120.0))
		v.world.add_child(t)
	# reception and the logo
	v.box(Vector3(5.0, 1.1, 1.2), Vector3(0, 0.55, -5.5), v.mat(Color(0.95, 0.95, 0.96), 0.2))
	v.box(Vector3(8.0, 2.6, 0.15), Vector3(0, 2.4, -8.6), v.mat(Color(0.12, 0.13, 0.15), 0.4), false)
	v.sign("HELIX", Vector3(0, 2.6, -8.5), 0.0, Color(0.3, 0.85, 1.0), 120)
	v.spot("helix", "RECEPTION", Vector3(0, 0, -4.2))
	# the open plan: pods of four desks
	for pod in 6:
		var cx := -12.0 + (pod % 3) * 8.0
		var cz := -13.0 - (pod / 3) * 7.0
		for k in 4:
			var at := Vector3(cx + (-0.85 if k % 2 == 0 else 0.85), 0, cz + (-0.9 if k < 2 else 0.9))
			if v.model("res://models/city/office-desk.glb", at, PI if k < 2 else 0.0, 1.6) == null:
				_desk_pc(v, at, 0.0 if k < 2 else PI, Color(0.35, 0.75, 1.0))
			elif k % 3 != 1:
				_laptop(v, at + Vector3(0, 0.76, 0), 0.0 if k < 2 else PI, Color(0.35, 0.75, 1.0) if k % 2 == 0 else Color(0.9, 0.6, 0.3))
		_plant(v, Vector3(cx + 2.4, 0, cz))
	# the stores along the left wall
	for k in 4:
		v.model("res://models/city/shelving.glb", Vector3(-17.3, 0, -12.0 - k * 2.2), PI * 0.5, 2.0)
	# the glass meeting room in the corner
	var gl = v.glass(Color(0.6, 0.8, 0.9, 0.22))
	v.box(Vector3(0.08, 3.0, 8.0), Vector3(10.0, 1.5, -6.0), gl)
	v.box(Vector3(7.6, 3.0, 0.08), Vector3(13.8, 1.5, -10.0), gl)
	v.box(Vector3(7.6, 3.0, 0.08), Vector3(13.8, 1.5, -2.0), gl, false)
	_table(v, Vector3(13.8, 0, -6.0), Vector2(4.0, 1.6), v.mat(Color(0.15, 0.15, 0.17), 0.3))
	v.box(Vector3(0.06, 1.4, 2.4), Vector3(17.6, 1.8, -6.0), v.glow(Color(0.3, 0.7, 1.0), 1.4), false)
	v.spot("meeting", "MEETING ROOM", Vector3(9.2, 0, -6.0), 2.0)
	v.light(Vector3(0, 3.5, -10), Color(0.95, 0.97, 1.0), 1.0, 16.0)
	v.light(Vector3(0, 3.5, -24), Color(0.95, 0.97, 1.0), 0.9, 16.0)
	v.staff([[Vector3(0, 0, -6.8), 0.0, "npc-business", "female"], [Vector3(-4.0, 0, -18.6), 0.5, "npc-business", "male"]])
	v.people([[Vector3(-12.0, 0, -11.5), PI], [Vector3(4.5, 0, -14.0), -0.8],
		[Vector3(12.5, 0, -5.0), PI * 0.5], [Vector3(15.0, 0, -7.0), -PI * 0.5], [Vector3(-14.0, 0, -27.0), 0.2]], 37)

# --------------------------------------------------------------------------------------------- the underground parking
static func _parking(v) -> void:
	var r := Rect2(-20, -44, 40, 44)
	v.environment(Color(0.75, 0.8, 0.85), 0.7, Color(0.02, 0.02, 0.03))
	v.shell(r, 3.4, v.mat(Color(0.28, 0.28, 0.3), 0.85), v.mat(Color(0.5, 0.5, 0.5), 0.95), v.mat(Color(0.42, 0.42, 0.44), 0.95))
	var paint = v.mat(Color(0.9, 0.9, 0.85), 0.7)
	var yellow = v.mat(Color(0.95, 0.8, 0.1), 0.6)
	var pillar = v.mat(Color(0.55, 0.55, 0.55), 0.9)
	# fluorescent strips down the drive aisles
	for z in range(-40, -2, 6):
		v.box(Vector3(0.25, 0.06, 2.4), Vector3(0, 3.36, z), v.glow(Color(0.9, 0.97, 1.0), 2.2), false)
	# two rows of bays each side of the aisle, pillars between every three
	var cars := ["concept-gt.glb", "muscle-car-lod.glb", "street-racer-lod.glb", "security-suv.glb", "muscle-car-lod.glb", "street-racer-lod.glb"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var ci := 0
	for s: float in [-1.0, 1.0]:
		var x := s * 12.0
		for k in 14:
			var z := -4.0 - k * 2.8
			v.box(Vector3(5.4, 0.02, 0.1), Vector3(x, 0.01, z - 1.4), paint, false)
			if k % 3 == 0:
				v.box(Vector3(0.6, 3.4, 0.6), Vector3(s * 6.6, 1.7, z - 1.4), pillar)
				v.box(Vector3(0.62, 0.3, 0.62), Vector3(s * 6.6, 0.9, z - 1.4), yellow, false)
			if rng.randf() < 0.65:
				var f: String = cars[ci % cars.size()]
				ci += 1
				var yaw := PI * 0.5 if s < 0.0 else -PI * 0.5
				if v.model("res://models/fleet/" + f, Vector3(x + s * 0.4, 0, z), yaw + PI * 0.5, 4.4) == null:
					v.box(Vector3(4.2, 1.4, 1.9), Vector3(x, 0.7, z), v.mat(Color(0.3, 0.3, 0.35), 0.4, 0.5))
	# the aisle arrows, the bay numbers on the pillars, the level signs
	for z in range(-38, -4, 10):
		v.box(Vector3(0.5, 0.02, 2.0), Vector3(-2.0, 0.015, z), paint, false)
		v.box(Vector3(0.5, 0.02, 2.0), Vector3(2.0, 0.015, z + 5.0), paint, false)
	v.sign("P2", Vector3(0, 2.5, -43.6), 0.0, Color(1.0, 0.85, 0.2), 200, false)
	v.box(Vector3(2.2, 0.6, 0.06), Vector3(0, 2.9, -0.5), v.glow(Color(0.2, 1.0, 0.4), 2.0), false)
	v.sign("EXIT", Vector3(0, 2.9, -0.55), PI, Color(0.95, 1.0, 0.95), 80)
	# the ramp up at the back right, the pay station by the door
	v.box(Vector3(6.0, 3.4, 10.0), Vector3(16.5, 1.7, -38.5), v.mat(Color(0.4, 0.4, 0.42), 0.9))
	v.box(Vector3(0.8, 1.6, 0.6), Vector3(-4.0, 0.8, -1.5), v.mat(Color(0.15, 0.3, 0.6), 0.4, 0.5))
	v.box(Vector3(0.5, 0.35, 0.05), Vector3(-4.0, 1.3, -1.82), v.glow(Color(0.4, 0.8, 1.0), 1.6), false)
	v.spot("paystation", "PAY STATION", Vector3(-4.0, 0, -2.8), 1.8)
	v.light(Vector3(0, 3.0, -10), Color(0.9, 0.95, 1.0), 0.9, 14.0)
	v.light(Vector3(0, 3.0, -30), Color(0.9, 0.95, 1.0), 0.9, 14.0)
	v.staff([[Vector3(-5.2, 0, -2.4), PI * 0.5, "npc-security", "male"]])
	v.people([[Vector3(-3.0, 0, -18.0), 0.3], [Vector3(8.0, 0, -26.0), -1.4]], 41)
	# rats along the back wall and down the far side, minding their own business (owner, Dec 25)
	preload("res://scripts/city/rats.gd").add(v, Vector3(-19.6, 0, -43.4), Vector3(10.0, 0, -43.4), 2)
	preload("res://scripts/city/rats.gd").add(v, Vector3(-19.6, 0, -6.0), Vector3(-19.6, 0, -40.0), 1)

# --------------------------------------------------------------------------------------------- the metro
## the Central Line platform under the hub: tiled walls, columns, benches and ticket machines, the route map, the yellow
## line at the edge, and a three-car train that runs in out of the tunnel, stands with its doors open, and runs on.
## ENTER at the edge while it stands rides it to the far end of the avenue (3 Nex)
static func _metro(v) -> void:
	var r := Rect2(-9, -60, 18, 60)
	v.environment(Color(0.85, 0.9, 0.95), 0.3, Color(0.01, 0.01, 0.02))
	var tile = v.mat(Color(0.7, 0.74, 0.76), 0.3)
	v.shell(r, 5.0, v.mat(Color(0.5, 0.5, 0.52), 0.6), tile, v.mat(Color(0.3, 0.31, 0.33), 0.9))
	_ceiling_lights(v, Rect2(-8, -59, 10, 58), 5.0, 4.0, v.glow(Color(0.95, 0.98, 1.0), 1.0))
	var blue := Color(0.15, 0.55, 1.0)
	# the track bed on the right, the platform edge with its yellow line; an unseen rail keeps you off the drop
	v.box(Vector3(6.4, 0.1, 59.4), Vector3(5.6, -0.04, -30.0), v.mat(Color(0.08, 0.08, 0.09), 0.9), false)
	for rx: float in [4.6, 6.6]:
		v.box(Vector3(0.12, 0.12, 59.4), Vector3(rx, 0.03, -30.0), v.mat(Color(0.6, 0.6, 0.62), 0.3, 0.9), false)
	v.box(Vector3(0.5, 0.03, 59.4), Vector3(2.15, 0.015, -30.0), v.mat(Color(1.0, 0.85, 0.1), 0.6), false)
	v.obstacles.append(AABB(Vector3(2.5, 0, -60), Vector3(0.2, 2.0, 60)))
	# tunnel mouths in the end walls over the track
	for zz: float in [-59.8, -0.2]:
		v.box(Vector3(5.8, 4.2, 0.1), Vector3(5.8, 2.1, zz), v.mat(Color(0.0, 0.0, 0.0), 1.0), false)
	# the platform: columns, benches, ticket machines, the route map and the line's name
	for z in range(-52, -4, 12):
		v.box(Vector3(0.6, 5.0, 0.6), Vector3(-2.0, 2.5, z), tile)
		v.box(Vector3(0.62, 0.3, 0.62), Vector3(-2.0, 2.6, z), v.glow(blue, 2.0), false)
		v.box(Vector3(0.5, 0.45, 1.8), Vector3(-7.8, 0.23, z - 6.0), v.mat(Color(0.3, 0.32, 0.35), 0.4, 0.7))
	for k in 2:
		v.box(Vector3(0.7, 1.7, 0.6), Vector3(-8.4, 0.85, -6.0 - k * 1.2), v.mat(Color(0.15, 0.3, 0.6), 0.4, 0.4))
		v.box(Vector3(0.05, 0.4, 0.4), Vector3(-8.05, 1.3, -6.0 - k * 1.2), v.glow(Color(0.5, 0.85, 1.0), 1.6), false)
	v.spot("ticket", "TICKET MACHINES", Vector3(-7.0, 0, -6.6), 1.8)
	v.box(Vector3(0.06, 1.6, 6.0), Vector3(-8.8, 2.6, -24.0), v.mat(Color(0.96, 0.96, 0.96), 0.4), false)
	v.box(Vector3(0.07, 0.08, 5.4), Vector3(-8.75, 2.6, -24.0), v.glow(blue, 2.0), false)
	v.sign("NORTH END · HUB · SOUTH END", Vector3(-8.7, 3.0, -24.0), PI * 0.5, blue, 40, false)
	v.sign("CENTRAL LINE", Vector3(-8.7, 4.0, -40.0), PI * 0.5, blue, 110)
	var board = v.sign("", Vector3(0.5, 4.2, -30.0), -PI * 0.5, Color(1.0, 0.75, 0.2), 56)
	v.spot("ride", "RIDE THE TRAIN (3 Nex)", Vector3(1.6, 0, -30.0), 3.0)
	# the train: three cars on one node, run along the track
	var train := Node3D.new()
	v.world.add_child(train)
	var silver = v.mat(Color(0.78, 0.8, 0.83), 0.3, 0.8)
	var win = v.glow(Color(0.85, 0.92, 1.0), 0.9)
	for c in 3:
		var cz := -c * 18.5
		for part in [[Vector3(3.0, 3.4, 18.0), Vector3(0, 1.9, cz), silver], [Vector3(3.02, 0.9, 16.0), Vector3(0, 2.4, cz), win],
				[Vector3(3.04, 0.25, 18.02), Vector3(0, 1.1, cz), v.glow(blue, 2.0)]]:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = part[0]
			mi.mesh = bm
			mi.material_override = part[2]
			mi.position = part[1]
			train.add_child(mi)
	train.position = Vector3(5.6, 0, 200.0)
	var dock_z := -10.0      # the lead car's middle when it stands at the platform
	v.data.train = "away"
	v.data.next_in = 6.0
	var st := { "phase": "away", "t": 6.0, "z": 200.0 }
	v.animate.append(func(dt: float) -> void:
		st.t -= dt
		match String(st.phase):
			"away":
				train.position.z = 200.0
				if st.t <= 0.0:
					st.phase = "in"
					st.z = 60.0
			"in":
				# in from the south tunnel (+z), braking to the stop
				var left: float = float(st.z) - dock_z
				st.z = float(st.z) - maxf(1.5, minf(18.0, left * 1.2)) * dt
				if float(st.z) <= dock_z + 0.05:
					st.z = dock_z
					st.phase = "docked"
					st.t = 9.0
			"docked":
				if st.t <= 0.0:
					st.phase = "out"
					st.t = 0.0
			"out":
				st.t += dt
				st.z = dock_z - 0.5 * minf(st.t, 6.0) * minf(st.t, 6.0) * 2.0 - maxf(0.0, st.t - 6.0) * 24.0
				if float(st.z) < -160.0:
					st.phase = "away"
					st.t = 14.0
		train.position.z = float(st.z) if String(st.phase) != "away" else 200.0
		v.data.train = String(st.phase)
		v.data.next_in = float(st.t) if String(st.phase) == "away" else 0.0
		board.text = "NEXT TRAIN  %s" % ("NOW BOARDING" if String(st.phase) == "docked" else ("ARRIVING" if String(st.phase) == "in" else ("DEPARTED" if String(st.phase) == "out" else "%d s" % int(ceil(float(st.t)))))))
	v.light(Vector3(-3, 4.2, -12), Color(0.95, 0.98, 1.0), 0.8, 16.0)
	v.light(Vector3(-3, 4.2, -42), Color(0.95, 0.98, 1.0), 0.8, 16.0)
	v.staff([[Vector3(-6.0, 0, -9.0), 0.6, "npc-police", "female"]])
	# rats down on the track bed between the rails, and one along the platform's back wall (owner, Dec 25)
	preload("res://scripts/city/rats.gd").add(v, Vector3(5.6, 0.02, -56.0), Vector3(5.6, 0.02, -4.0), 3)
	preload("res://scripts/city/rats.gd").add(v, Vector3(-8.6, 0, -50.0), Vector3(-8.6, 0, -20.0), 1)
	v.people([[Vector3(-4.0, 0, -14.0), 0.8], [Vector3(-1.0, 0, -28.0), -PI * 0.5], [Vector3(-5.5, 0, -36.0), 1.6], [Vector3(-0.5, 0, -46.0), -1.2]], 43)

# --------------------------------------------------------------------------------------------- HIGHWATCH
## HIGHWATCH (owner, Dec 1: a Destiny-style hub; Dec 2: "the tower can look better … compare destinys tower to my tower and
## fix the difference", with original names). Laid out the way that kind of hub works: an OPEN-AIR TERRACE on top of the
## Spearhead Command citadel, high over Nexus City at golden hour, with THE FRACTURE (a vast broken shard, lit from inside
## its cracks, a ring of debris turning round it) hanging in the sky over the skyline. You come up the ELEVATOR at the
## front by the DEAD DROP and the LOCKER terminals; the COURTYARD in the middle (a tree, benches, a ball to kick about);
## the BAZAAR down the left under an awning (the WEAPONSMITH, the ARMORER, the CIPHER DECODER); the HANGAR on the right
## (MAGS DELGADO, the HANGAR's vendor, by a parked hover bike and a car); SPEARHEAD COMMAND at the back rail over the city
## (COMMANDER IDRIS OKAFOR at the holo-table); the KILLBOX's PITMASTER on the right balcony; the BOUNTY BOARD; and on
## weekends THE PEDDLER in the back-left corner. ENTER at a counter opens its screen (front/vendor_screen.gd).
const TOWER_SPOTS := {
	# id: [vendor stands at, faces (yaw), spot (where you stand), sign / banner at]
	"vanguard": [Vector3(0, 0, -66.0), 0.0, Vector3(0, 0, -56.5)],
	"crucible": [Vector3(33.0, 0, -56.0), -PI * 0.5, Vector3(29.0, 0, -56.0)],
	"gunsmith": [Vector3(-33.0, 0, -22.0), PI * 0.5, Vector3(-28.5, 0, -22.0)],
	"armorer": [Vector3(-33.0, 0, -34.0), PI * 0.5, Vector3(-28.5, 0, -34.0)],
	"decoder": [Vector3(-33.0, 0, -46.0), PI * 0.5, Vector3(-28.5, 0, -46.0)],
	"street": [Vector3(31.0, 0, -26.0), -PI * 0.5, Vector3(26.5, 0, -26.0)],
	"peddler": [Vector3(-34.0, 0, -63.0), PI * 0.25, Vector3(-30.5, 0, -59.5)],
}

static func _tower(v) -> void:
	var Vendors = load("res://scripts/progress/vendors.gd")
	var r := Rect2(-40, -70, 80, 70)
	# golden hour, open sky
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.1, 0.18, 0.36)
	sm.sky_horizon_color = Color(0.98, 0.62, 0.38)
	sm.ground_horizon_color = Color(0.55, 0.38, 0.32)
	sm.ground_bottom_color = Color(0.06, 0.07, 0.1)
	sm.sun_angle_max = 30.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.6, 0.78)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.06
	env.fog_enabled = true
	env.fog_light_color = Color(0.62, 0.42, 0.42)
	env.fog_density = 0.0004
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	v.world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-14, -35, 0)
	sun.light_color = Color(1.0, 0.78, 0.55)
	sun.light_energy = 1.3
	sun.shadow_enabled = false
	v.world.add_child(sun)
	v.cam_far = 2500.0
	v.room = Rect2(r.position + Vector2(1.0, 1.0), r.size - Vector2(2.0, 2.0))
	v.spawn = Vector3(0, 0, -7.0)
	var stone = v.mat(Color(0.62, 0.58, 0.52), 0.85)
	var pale = v.mat(Color(0.78, 0.74, 0.66), 0.8)
	var dark = v.mat(Color(0.2, 0.21, 0.23), 0.6, 0.3)
	var trim = v.mat(Color(0.82, 0.66, 0.36), 0.35, 0.8)
	# the terrace: paving, a darker inlaid path, the parapet rail all round (an obstacle), the wall and elevator at the front
	v.box(Vector3(r.size.x, 1.0, r.size.y), Vector3(0, -0.5, r.get_center().y), stone, false)
	v.box(Vector3(4.0, 0.03, 54.0), Vector3(0, 0.02, -32.0), v.mat(Color(0.45, 0.42, 0.38), 0.7), false)
	for k in 9:
		v.box(Vector3(r.size.x - 2.0, 0.02, 0.12), Vector3(0, 0.025, -6.0 - k * 7.0), v.mat(Color(0.5, 0.46, 0.4), 0.8), false)
	for side in [[Vector3(0.6, 1.1, r.size.y), Vector3(r.position.x + 0.3, 0.55, r.get_center().y)], [Vector3(0.6, 1.1, r.size.y), Vector3(r.end.x - 0.3, 0.55, r.get_center().y)],
			[Vector3(r.size.x, 1.1, 0.6), Vector3(0, 0.55, r.position.y + 0.3)]]:
		v.box(side[0], side[1], pale)
		v.box(Vector3(side[0].x + 0.1, 0.08, side[0].z + 0.1), side[1] + Vector3(0, 0.6, 0), trim, false)
	# the front: the citadel's upper wall with the elevator doors
	v.box(Vector3(r.size.x, 9.0, 1.0), Vector3(0, 4.5, -0.5), pale)
	v.box(Vector3(4.0, 3.2, 0.1), Vector3(0, 1.6, -1.05), v.glow(Color(0.95, 0.85, 0.65), 0.9), false)
	v.box(Vector3(5.0, 0.3, 0.3), Vector3(0, 3.4, -1.1), trim, false)
	v.sign("ELEVATOR · THE AVENUE", Vector3(0, 4.2, -1.1), 0.0, Color(1.0, 0.92, 0.75), 48, true)
	v.sign("HIGHWATCH", Vector3(0, 7.2, -1.1), 0.0, Color(0.96, 0.82, 0.4), 150, true)
	v.spot("exit", "ELEVATOR · BACK TO THE STREET", Vector3(0, 0, -2.6), 2.0)
	# the Dead Drop and the Locker terminals by the elevator
	_kiosk(v, Vector3(-9.0, 0, -4.0), Color(1.0, 0.78, 0.4), "DEAD DROP", "postmaster")
	_kiosk(v, Vector3(9.0, 0, -4.0), Color(0.45, 0.7, 1.0), "LOCKER", "vault")
	_kiosk(v, Vector3(16.0, 0, -4.0), Color(0.45, 0.7, 1.0), "LOCKER", "vault2")
	# the bounty board: a lit board on two posts by the courtyard
	v.box(Vector3(5.0, 3.0, 0.2), Vector3(-14.0, 2.6, -14.0), dark, false)
	v.box(Vector3(4.6, 2.6, 0.05), Vector3(-14.0, 2.6, -13.88), v.glow(Color(0.35, 0.8, 0.45), 0.7), false)
	for x in [-16.3, -11.7]:
		v.cyl(0.12, 4.2, Vector3(x, 0, -14.0), trim)
	v.sign("BOUNTY BOARD", Vector3(-14.0, 4.5, -13.85), 0.0, Color(0.55, 0.95, 0.6), 64, true)
	v.spot("bounties", "BOUNTY BOARD", Vector3(-14.0, 0, -11.6), 2.2)
	# the courtyard: a round planter with its tree, benches, lamps, the ball
	v.cyl(4.0, 0.7, Vector3(0, 0, -32.0), pale)
	v.cyl(3.6, 0.72, Vector3(0, 0, -32.0), v.mat(Color(0.25, 0.2, 0.14), 1.0), false)
	v.cyl(0.45, 6.0, Vector3(0, 0.7, -32.0), v.mat(Color(0.35, 0.26, 0.18), 0.9))
	var leaf = v.mat(Color(0.86, 0.55, 0.32), 0.9)
	for k in 7:
		var a := TAU * k / 7.0
		var crown := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 2.4
		sph.height = 3.6
		crown.mesh = sph
		crown.material_override = leaf
		crown.position = Vector3(cos(a) * 1.9, 6.6 + (k % 2) * 0.8, -32.0 + sin(a) * 1.9)
		v.static_root.add_child(crown)
	for k in 6:
		var a := TAU * k / 6.0 + 0.5
		var at := Vector3(cos(a) * 7.5, 0, -32.0 + sin(a) * 7.5)
		var bench: MeshInstance3D = v.box(Vector3(2.4, 0.45, 0.7), at + Vector3(0, 0.25, 0), v.mat(Color(0.45, 0.32, 0.2), 0.8), false)
		bench.rotation.y = -a + PI * 0.5
	for lp in [Vector3(-10, 0, -22), Vector3(10, 0, -22), Vector3(-10, 0, -44), Vector3(10, 0, -44)]:
		v.cyl(0.09, 4.0, lp, dark)
		v.box(Vector3(0.5, 0.5, 0.5), lp + Vector3(0, 4.2, 0), v.glow(Color(1.0, 0.85, 0.6), 1.6), false)
		v.light(lp + Vector3(0, 4.0, 0), Color(1.0, 0.82, 0.55), 0.8, 10.0)
	_ball(v, Vector3(5.0, 0, -22.0))
	# the bazaar down the left: an awning on posts over three stalls
	v.box(Vector3(9.0, 0.25, 34.0), Vector3(-34.5, 5.2, -34.0), v.mat(Color(0.55, 0.22, 0.18), 0.9), false)
	for z in [-17.0, -28.0, -40.0, -51.0]:
		v.cyl(0.25, 5.2, Vector3(-30.3, 0, z), trim)
	v.sign("THE BAZAAR", Vector3(-30.2, 5.7, -34.0), PI * 0.5, Color(1.0, 0.85, 0.55), 80, true)
	# the hangar on the right: a roof and back wall over a parked hover bike and a car
	v.box(Vector3(14.0, 0.4, 24.0), Vector3(32.0, 7.0, -28.0), dark, false)
	v.box(Vector3(0.5, 7.0, 24.0), Vector3(38.8, 3.5, -28.0), pale)
	for z in [-16.5, -39.5]:
		v.box(Vector3(14.0, 7.0, 0.5), Vector3(32.0, 3.5, z), pale)
	v.model("res://models/fleet/aether-hoverbike.glb", Vector3(31.5, 0, -19.5), PI * 0.5, 3.4)
	v.model("res://models/fleet/armored-muscle.glb", Vector3(32.0, 0, -35.0), PI * 0.5, 5.0)
	v.sign("HANGAR", Vector3(25.2, 6.2, -28.0), -PI * 0.5, Color(0.98, 0.86, 0.2), 110, true)
	v.light(Vector3(30.0, 6.0, -28.0), Color(1.0, 0.92, 0.8), 1.2, 16.0)
	# Spearhead Command at the back rail: a raised dais, the holo-table, banners
	v.box(Vector3(22.0, 0.5, 9.0), Vector3(0, 0.25, -64.5), pale, false)
	v.cyl(2.2, 1.0, Vector3(0, 0.5, -61.0), dark)
	var holo := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 2.0
	hm.bottom_radius = 2.0
	hm.height = 0.05
	holo.mesh = hm
	holo.material_override = v.glow(Color(0.45, 0.75, 1.0), 1.4)
	holo.position = Vector3(0, 1.55, -61.0)
	v.static_root.add_child(holo)
	# the holo-globe turning over the table, and Spearhead Command's banners on the rail
	var globe := MeshInstance3D.new()
	var gs := SphereMesh.new()
	gs.radius = 1.3
	gs.height = 2.6
	globe.mesh = gs
	var gm: StandardMaterial3D = v.glow(Color(0.45, 0.75, 1.0), 0.9).duplicate()
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color.a = 0.45
	globe.material_override = gm
	globe.position = Vector3(0, 3.1, -61.0)
	v.world.add_child(globe)
	v.animate.append(func(dt: float) -> void: globe.rotation.y += dt * 0.4)
	v.light(Vector3(0, 3.0, -61.0), Color(0.45, 0.75, 1.0), 1.4, 10.0)
	for bx in [-9.0, -5.0, 5.0, 9.0]:
		v.cyl(0.14, 9.0, Vector3(bx, 0.5, -68.2), trim)
		v.box(Vector3(2.2, 6.0, 0.08), Vector3(bx, 6.0, -68.1), v.mat(Color(0.12, 0.22, 0.42), 0.8), false)
		v.box(Vector3(0.6, 0.6, 0.1), Vector3(bx, 6.8, -68.0), v.glow(Color(0.96, 0.82, 0.4), 1.4), false)
	# the Killbox's balcony on the right, at the back
	v.box(Vector3(10.0, 0.5, 10.0), Vector3(33.0, 0.25, -56.0), dark, false)
	# the vendors: a counter, their banner pole (role on it big, the person small), the person, the spot
	for id in TOWER_SPOTS:
		var e: Array = TOWER_SPOTS[id]
		var vd: Dictionary = Vendors.VENDORS.get(id, Vendors.PEDDLER if id == "peddler" else Vendors.DECODER)
		var col: Color = vd.color
		var at: Vector3 = e[0]
		var yaw: float = e[1]
		var front: Vector3 = e[2]
		var f := (front - at).normalized()
		var side := Vector3(f.z, 0, -f.x)
		var counter_at := at + f * 1.6
		var cs := Vector3(absf(side.x) * 4.0 + absf(f.x) * 0.9, 1.05, absf(side.z) * 4.0 + absf(f.z) * 0.9)
		v.box(cs, counter_at + Vector3(0, 0.52 + (0.5 if id == "vanguard" else 0.0), 0), v.mat(Color(0.16, 0.17, 0.19), 0.4, 0.5), id != "vanguard")
		v.box(Vector3(cs.x + 0.05, 0.06, cs.z + 0.05), counter_at + Vector3(0, 1.08 + (0.5 if id == "vanguard" else 0.0), 0), v.glow(col, 1.6), false)
		var pole := at - f * 1.4 + side * 2.4
		v.cyl(0.12, 7.5, pole, trim)
		v.box(Vector3(absf(f.z) * 0.06 + absf(f.x) * 1.6, 4.6, absf(f.x) * 0.06 + absf(f.z) * 1.6), pole + Vector3(0, 4.6, 0) - side * 0.85,
			v.mat(Color(col.r * 0.55, col.g * 0.55, col.b * 0.55), 0.8), false)
		v.sign(String(vd.title), at + Vector3(0, 3.9 + (0.5 if id == "vanguard" else 0.0), 0) - f * 0.4, yaw, col, 72, true)
		v.sign(String(vd.name), at + Vector3(0, 3.35 + (0.5 if id == "vanguard" else 0.0), 0) - f * 0.4, yaw, Color(0.95, 0.95, 0.97), 34, true)
		v.light(at + f * 3.0 + Vector3(0, 3.0, 0), Color(1.0, 0.95, 0.88), 0.9, 7.0)
		if id == "peddler" and not Vendors.peddler_here():
			continue      # gone till Friday
		v.spot("v_" + id, "%s · %s" % [String(vd.title), String(vd.name)], front, 2.2)
	var staff := []
	var looks := { "vanguard": "npc-business", "crucible": "npc-security", "gunsmith": "uniform-mechanic", "armorer": "npc-hivis",
		"decoder": "npc-doctor", "street": "npc-street", "peddler": "npc-crop-jeans" }
	var bodies := { "vanguard": "male", "crucible": "female", "gunsmith": "female", "armorer": "male", "decoder": "female", "street": "female", "peddler": "male" }
	for id in TOWER_SPOTS:
		if id == "peddler" and not Vendors.peddler_here():
			continue
		var e: Array = TOWER_SPOTS[id]
		staff.append([e[0] + Vector3(0, 0.5 if id == "vanguard" else 0.0, 0), e[1], looks[id], bodies[id]])
	v.staff(staff)
	# the city far below and the Fracture in the sky
	_skyline(v)
	_fracture(v)
	# people about the place
	v.people([[Vector3(-5.0, 0, -15.0), 0.8], [Vector3(4.5, 0, -12.0), -0.6], [Vector3(-8.5, 0, -27.0), 2.2], [Vector3(8.0, 0, -38.0), -2.4],
		[Vector3(-20.0, 0, -30.0), 1.6], [Vector3(18.0, 0, -12.0), -1.2], [Vector3(2.0, 0, -48.0), 3.0], [Vector3(-12.0, 0, -52.0), 0.4],
		[Vector3(14.0, 0, -50.0), -0.9], [Vector3(-24.0, 0, -18.0), 1.9], [Vector3(22.0, 0, -44.0), -2.0]], 41)

## a kiosk: a lit pillar with a screen and its name, and its spot
static func _kiosk(v, at: Vector3, col: Color, label: String, id: String) -> void:
	v.box(Vector3(1.2, 2.2, 0.9), at + Vector3(0, 1.1, 0), v.mat(Color(0.2, 0.21, 0.24), 0.5, 0.5))
	v.box(Vector3(0.9, 0.7, 0.05), at + Vector3(0, 1.6, 0.47), v.glow(col, 1.3), false)
	v.box(Vector3(1.3, 0.08, 1.0), at + Vector3(0, 2.25, 0), v.glow(col, 1.6), false)
	v.sign(label, at + Vector3(0, 2.8, 0.5), 0.0, col, 56, true)
	v.spot(id, label, at + Vector3(0, 0, 2.0), 1.8)

## the ball in the courtyard: walk into it and it rolls off the way you were going, slows, bounces off the planter and the rail
static func _ball(v, at: Vector3) -> void:
	var b := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.35
	sph.height = 0.7
	b.mesh = sph
	b.material_override = v.mat(Color(0.95, 0.95, 0.92), 0.5)
	b.position = at + Vector3(0, 0.35, 0)
	v.world.add_child(b)
	b.name = "Ball"
	var vel := [Vector3.ZERO]
	v.animate.append(func(dt: float) -> void:
		if v.operator == null:
			return
		var me: Vector3 = v.operator.position
		var d := Vector2(b.position.x - me.x, b.position.z - me.z)
		if d.length() < 0.85:
			var push := d.normalized() if d.length() > 0.01 else Vector2(0, -1)
			vel[0] = Vector3(push.x, 0, push.y) * 9.0
		var p: Vector3 = b.position + vel[0] * dt
		var room: Rect2 = v.room
		if p.x < room.position.x + 0.4 or p.x > room.end.x - 0.4:
			vel[0].x = -vel[0].x * 0.7
			p.x = clampf(p.x, room.position.x + 0.4, room.end.x - 0.4)
		if p.z < room.position.y + 0.4 or p.z > room.end.y - 2.0:
			vel[0].z = -vel[0].z * 0.7
			p.z = clampf(p.z, room.position.y + 0.4, room.end.y - 2.0)
		var c := Vector2(p.x, p.z + 32.0)
		if c.length() < 4.35:
			var n := c.normalized()
			var v2 := Vector2(vel[0].x, vel[0].z)
			v2 = v2 - 2.0 * v2.dot(n) * n
			vel[0] = Vector3(v2.x, 0, v2.y) * 0.7
			p = Vector3(n.x * 4.36, p.y, n.y * 4.36 - 32.0)
		var sp: float = vel[0].length()
		if sp > 0.01:
			b.rotate(Vector3(vel[0].z, 0, -vel[0].x).normalized(), sp * dt / 0.35)
		vel[0] *= maxf(0.0, 1.0 - 1.4 * dt)
		b.position = p)

## Nexus City below: towers round the terrace out to the horizon, their windows lit, far beneath the rail
static func _skyline(v) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	mm.mesh = bm
	var n := 260
	mm.instance_count = n
	for i in n:
		var a := rng.randf() * TAU
		var dist := rng.randf_range(110.0, 520.0)
		var w := rng.randf_range(14.0, 34.0)
		# tops below the rail close in, a few far spires rising over the horizon
		var top := rng.randf_range(-60.0, -8.0) if dist < 300.0 else rng.randf_range(-30.0, 25.0)
		var h := top + 220.0
		var pos := Vector3(cos(a) * dist, top - h * 0.5, -35.0 + sin(a) * dist)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(w, h, w * rng.randf_range(0.7, 1.3))), pos))
		var t := rng.randf_range(0.1, 0.2)
		mm.set_instance_color(i, Color(t * 0.9, t * 0.95, t * 1.2))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.7
	m.emission_enabled = true
	m.emission = Color(0.55, 0.7, 1.0)
	m.emission_energy_multiplier = 0.18
	mi.material_override = m
	v.world.add_child(mi)

## THE FRACTURE: a vast broken shard over the city, its cracks lit from inside, a ring of debris turning round it
static func _fracture(v) -> void:
	var root := Node3D.new()
	root.position = Vector3(-120.0, 240.0, -620.0)
	v.world.add_child(root)
	var rock := StandardMaterial3D.new()
	rock.albedo_color = Color(0.09, 0.07, 0.12)
	rock.roughness = 0.9
	rock.disable_fog = true
	rock.rim_enabled = true
	rock.rim = 0.6
	rock.rim_tint = 0.8
	var vein := StandardMaterial3D.new()
	vein.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vein.albedo_color = Color(1.0, 0.45, 0.9) * 2.2
	vein.disable_fog = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for k in 7:
		var piece := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(rng.randf_range(40, 70), rng.randf_range(90, 150), rng.randf_range(40, 70))
		piece.mesh = pm
		piece.material_override = rock
		piece.position = Vector3(rng.randf_range(-35, 35), rng.randf_range(-30, 30), rng.randf_range(-20, 20))
		piece.rotation = Vector3(rng.randf_range(-0.6, 0.6) + (PI if k % 2 == 1 else 0.0), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))
		root.add_child(piece)
		var crack := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(7.0, pm.size.y * 0.95, pm.size.z * 0.75)
		crack.mesh = cm
		crack.material_override = vein
		crack.position = piece.position
		crack.rotation = piece.rotation
		root.add_child(crack)
	var core := MeshInstance3D.new()
	var cs := SphereMesh.new()
	cs.radius = 22.0
	cs.height = 44.0
	core.mesh = cs
	core.material_override = vein
	root.add_child(core)
	var ring := Node3D.new()
	root.add_child(ring)
	ring.rotation = Vector3(0.45, 0, 0.2)
	for k in 46:
		var a := TAU * k / 46.0
		var shard := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(rng.randf_range(4, 11), rng.randf_range(3, 8), rng.randf_range(4, 11))
		shard.mesh = bm
		shard.material_override = rock
		shard.position = Vector3(cos(a), rng.randf_range(-0.05, 0.05), sin(a)) * rng.randf_range(150, 175)
		shard.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, 0)
		ring.add_child(shard)
	v.animate.append(func(dt: float) -> void:
		ring.rotation.y += dt * 0.02
		root.rotation.y += dt * 0.004)

static func _tower_use(v, id: String) -> bool:
	var Vendors = load("res://scripts/progress/vendors.gd")
	var Gear = load("res://scripts/gear/gear_store.gd")
	if id.begins_with("v_") or id == "bounties":
		var s: Node = load("res://scripts/front/vendor_screen.gd").open(v.get_tree(), "bounties" if id == "bounties" else id.substr(2))
		v.controls.visible = false
		s.closed.connect(func():
			v.profile = Gear.profile_load()      # what was bought or turned in
			v.controls.visible = true)
		return true
	match id:
		"postmaster":
			var g: Dictionary = Gear.load_save()
			var waiting := (g.get("postmaster", []) as Array).size()
			if waiting == 0:
				v.controls.toast("Dead Drop: nothing waiting for you.")
				return true
			var n: int = Vendors.postmaster_collect(g)
			Gear.save(g)
			v.controls.toast("Dead Drop: %d of %d handed over%s" % [n, waiting, "." if n == waiting else " — the rest won't fit in your bag."])
			return true
		"vault", "vault2":
			var m: Node = load("res://scripts/front/character_menu.gd").open(v.get_tree())
			m.call_deferred("show_tab", "LOCKER")
			return true
	return false
