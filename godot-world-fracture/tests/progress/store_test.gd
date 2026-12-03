extends SceneTree
## Real-money purchases (store_catalog.gd prices and grants; iap.gd driving Google Play Billing), with a stand-in for the
## plugin's BillingClient: the store's prices replace the list prices, a Nex pack is granted only after Google confirms the
## consume, a pass only after the acknowledge, a cancelled or pending purchase pays nothing, an order never pays twice, and
## an owned pass comes back on a new install.
##   godot --headless --path godot-world-fracture --script res://tests/progress/store_test.gd
const Catalog := preload("res://scripts/progress/store_catalog.gd")
const IAP := preload("res://scripts/progress/iap.gd")
const Season := preload("res://scripts/progress/season.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")

class FakeBilling extends Node:
	signal connected
	signal disconnected
	signal connect_error(code: int, msg: String)
	signal query_product_details_response(res: Dictionary)
	signal query_purchases_response(res: Dictionary)
	signal on_purchase_updated(res: Dictionary)
	signal consume_purchase_response(res: Dictionary)
	signal acknowledge_purchase_response(res: Dictionary)
	var owned: Array = []          # purchases a query returns
	var consumed: Array = []
	var acked: Array = []
	var opened: Array = []
	func start_connection() -> void:
		connected.emit()
	func query_product_details(ids: PackedStringArray, _t: int) -> void:
		var out: Array = []
		for id in ids:
			out.append({ "product_id": id, "one_time_purchase_offer_details": { "formatted_price": "£%s" % ("7.99" if id == "season_pass_s1" else "0.89") } })
		query_product_details_response.emit({ "response_code": 0, "debug_message": "", "product_details": out })
	func query_purchases(_t: int) -> void:
		query_purchases_response.emit({ "response_code": 0, "debug_message": "", "purchases": owned })
	func purchase(id: String) -> Dictionary:
		opened.append(id)
		return { "response_code": 0, "debug_message": "" }
	func consume_purchase(token: String) -> void:
		consumed.append(token)
		consume_purchase_response.emit({ "response_code": 0, "debug_message": "", "token": token })
	func acknowledge_purchase(token: String) -> void:
		acked.append(token)
		acknowledge_purchase_response.emit({ "response_code": 0, "debug_message": "", "token": token })

var ok := true
func check(what: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	ok = ok and cond

func _purchase(id: String, order: String, state := 1, acked := false) -> Dictionary:
	return { "order_id": order, "purchase_token": "tok-" + order, "purchase_state": state, "is_acknowledged": acked, "product_ids": PackedStringArray([id]) }

func _init() -> void:
	var kept: Variant = FileAccess.get_file_as_string(Gear.PROFILE) if FileAccess.file_exists(Gear.PROFILE) else null
	Gear.profile_save({ "xp": 0, "nex": 100, "level": 1 })
	# the catalogue
	check("a pass and five Nex packs, list-priced", Catalog.pass_for("s1") == "season_pass_s1" and Catalog.NEX_PACKS.size() == 5 and Catalog.list_price("nex_500") == "$0.99")
	check("bigger packs give more Nex a dollar; the biggest is the best value", Catalog.nex_per_dollar("nex_35000") > Catalog.nex_per_dollar("nex_500") and Catalog.best_value() == "nex_35000")
	var p := { "nex": 0 }
	check("a grant pays a pack with its bonus", Catalog.grant(p, "nex_2800", "GPA.1") == "" and int(p.nex) == 2800)
	check("the same order never pays twice", Catalog.grant(p, "nex_2800", "GPA.1") == "" and int(p.nex) == 2800)
	check("a pass grant owns the season's premium track", Catalog.grant(p, "season_pass_s1", "GPA.2") == "" and Season.owned(p))
	# PREMIUM+ (owner, Dec 3): $19.99, or a $9.99 upgrade for pass owners
	var q := { "nex": 0 }
	check("before any pass: the shelf is Premium and Premium+", Catalog.season_offers(q) == ["season_pass_s1", "season_plus_s1"] and Catalog.list_price("season_plus_s1") == "$19.99")
	check("the upgrade isn't for someone without the pass", Catalog.season_block(q, "season_upgrade_s1") != "")
	Catalog.grant(q, "season_pass_s1", "GPA.20")
	check("a pass owner is offered only the upgrade", Catalog.season_offers(q) == ["season_upgrade_s1"] and Catalog.season_block(q, "season_plus_s1") != "")
	Season.state(q).xp = 3 * Season.XP_PER_RANK
	check("the upgrade: 20 ranks skipped and TRAILBLAZER", Catalog.grant(q, "season_upgrade_s1", "GPA.21") == "" and Season.has_plus(q) and Season.rank(q) == 23 and "Trailblazer" in (q.titles as Array))
	check("then nothing more to buy", Catalog.season_offers(q).is_empty())
	var q2 := { "nex": 0 }
	Season.state(q2).xp = 95 * Season.XP_PER_RANK
	Catalog.grant(q2, "season_plus_s1", "GPA.22")
	check("Premium+ owns the pass too, never past rank 100", Season.owned(q2) and Season.has_plus(q2) and Season.rank(q2) == 100)
	Season.grant_plus(q2)
	Season.state(q2).xp = 0
	Season.grant_plus(q2)
	check("its ranks come once a season", Season.rank(q2) == 0)
	# no plugin: nothing to buy, and it says so
	var bare: Node = IAP.new()
	root.add_child(bare)
	check("without Google Play nothing opens, and it says where to buy", bare.buy("nex_500") != "" and not bare.available() and bare.price("nex_500") == "$0.99")
	# with the stand-in client
	var iap: Node = IAP.new()
	root.add_child(iap)
	var fake := FakeBilling.new()
	var said: Array = []
	iap.changed.connect(func(m: String) -> void: if m != "": said.append(m))
	iap.use_client(fake)
	check("connected, the store's own prices replace the list prices (%s)" % iap.price("nex_500"), iap.available() and iap.price("nex_500") == "£0.89" and iap.price("season_pass_s1") == "£7.99")
	check("BUY opens Google Play's sheet", iap.buy("nex_6000") == "" and fake.opened == ["nex_6000"])
	fake.on_purchase_updated.emit({ "response_code": 1, "debug_message": "", "purchases": [] })
	check("cancelled: no Nex", int(Gear.profile_load().nex) == 100 and said.back() == "Purchase cancelled.")
	fake.on_purchase_updated.emit({ "response_code": 0, "debug_message": "", "purchases": [_purchase("nex_6000", "GPA.10", 2)] })
	check("pending: no Nex yet", int(Gear.profile_load().nex) == 100 and fake.consumed.is_empty())
	fake.on_purchase_updated.emit({ "response_code": 0, "debug_message": "", "purchases": [_purchase("nex_6000", "GPA.10")] })
	check("paid: consumed, then 6,000 Nex (%d)" % int(Gear.profile_load().nex), fake.consumed == ["tok-GPA.10"] and int(Gear.profile_load().nex) == 6100)
	fake.on_purchase_updated.emit({ "response_code": 0, "debug_message": "", "purchases": [_purchase("nex_6000", "GPA.10")] })
	check("the same order replayed pays nothing more", int(Gear.profile_load().nex) == 6100)
	iap.buy("season_pass_s1")
	fake.on_purchase_updated.emit({ "response_code": 0, "debug_message": "", "purchases": [_purchase("season_pass_s1", "GPA.11")] })
	check("the pass: acknowledged, then the premium track is yours", fake.acked == ["tok-GPA.11"] and Season.owned(Gear.profile_load()))
	check("and a second buy is refused", iap.buy("season_pass_s1") != "")
	check("Premium+ is refused to a pass owner; the upgrade opens", iap.buy("season_plus_s1") != "" and iap.buy("season_upgrade_s1") == "")
	fake.on_purchase_updated.emit({ "response_code": 0, "debug_message": "", "purchases": [_purchase("season_upgrade_s1", "GPA.12")] })
	check("the upgrade acknowledged, then Premium+", fake.acked.has("tok-GPA.12") and Season.has_plus(Gear.profile_load()))
	# a new install: the owned pass comes back from Google Play's records
	Gear.profile_save({ "xp": 0, "nex": 0, "level": 1 })
	var iap2: Node = IAP.new()
	root.add_child(iap2)
	var fake2 := FakeBilling.new()
	fake2.owned = [_purchase("season_pass_s1", "GPA.11", 1, true)]
	iap2.use_client(fake2)
	check("a new install restores the pass", Season.owned(Gear.profile_load()) and fake2.acked.is_empty())
	if kept == null:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Gear.PROFILE))
	else:
		FileAccess.open(Gear.PROFILE, FileAccess.WRITE).store_string(String(kept))
	print("Store test: ", ok)
	quit(0 if ok else 1)
