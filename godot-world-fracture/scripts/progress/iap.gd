extends Node
## Real-money purchases through Google Play Billing (owner, Dec 2: the premium pass's price and Nex for real money; the
## products and their list prices are store_catalog.gd). One node under the tree's root ("IAP", `IAP.get_for(tree)`).
## It drives the GodotGooglePlayBilling plugin's BillingClient (godot-sdk-integrations, Godot 4.2+; installed under
## addons/GodotGooglePlayBilling with the Android export's gradle build on): connect → query the catalogue's products (the
## store's localized prices replace the list prices) → `buy(id)` opens Google Play's own purchase sheet → on a PURCHASED
## update a Nex pack is consumed and a pass acknowledged, and only when Google Play confirms that is the item granted
## (store_catalog.gd `grant`, once per order). At connect it also asks for purchases still owned or unconsumed, so a pass
## comes back on a new install and a pack paid for but never consumed is finished. Nothing here sees card details.
## Without the plugin (desktop, web, a build without it) `available` is false and `buy` says why. Tests hand in a fake
## client (`use_client`).
## NB: the grant runs on the device; a server check of the purchase token (Google Play Developer API) is the step to add
## before money matters at scale.

signal changed(message: String)

const Catalog := preload("res://scripts/progress/store_catalog.gd")
const Gear := preload("res://scripts/gear/gear_store.gd")
const PURCHASED := 1          # BillingClient.PurchaseState.PURCHASED
const PENDING := 2            # BillingClient.PurchaseState.PENDING
const OK := 0                 # BillingClient.BillingResponseCode.OK
const USER_CANCELED := 1
const ITEM_ALREADY_OWNED := 7
const INAPP := 0              # BillingClient.ProductType.INAPP

var client: Object = null
var ready_to_buy := false
var prices := {}              # product id → the store's formatted price
var _tokens := {}             # purchase token → {product, order}: waiting for the consume / acknowledge

static func get_for(tree: SceneTree) -> Node:
	var n := tree.root.get_node_or_null("IAP")
	if n:
		return n
	n = load("res://scripts/progress/iap.gd").new()
	n.name = "IAP"
	tree.root.add_child(n)
	return n

## the plugin's BillingClient script, when the addon is installed
static func billing_script() -> Script:
	for c in ProjectSettings.get_global_class_list():
		if String(c.get("class", "")) == "BillingClient":
			return load(String(c.path))
	return null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if client == null and OS.get_name() == "Android":
		var s := billing_script()
		if s:
			use_client(s.new())

## wires a BillingClient (or a test's stand-in with the same signals and methods) and connects
func use_client(c: Object) -> void:
	client = c
	if c is Node and not (c as Node).is_inside_tree():
		add_child(c)
	c.connected.connect(_on_connected)
	c.disconnected.connect(func() -> void: ready_to_buy = false)
	c.connect_error.connect(func(code: int, msg: String) -> void:
		ready_to_buy = false
		changed.emit("The store couldn't connect (%d): %s" % [code, msg]))
	c.query_product_details_response.connect(_on_details)
	c.query_purchases_response.connect(_on_purchases)
	c.on_purchase_updated.connect(_on_purchase_updated)
	c.consume_purchase_response.connect(_on_finished)
	c.acknowledge_purchase_response.connect(_on_finished)
	c.start_connection()

func available() -> bool:
	return client != null and ready_to_buy

func status_text() -> String:
	if client == null:
		return "Real-money purchases are in the Android app from Google Play."
	if not ready_to_buy:
		return "Connecting to Google Play…"
	return ""

## what a product costs: the store's price when it has one, else the list price
func price(id: String) -> String:
	return String(prices.get(id, Catalog.list_price(id)))

## opens Google Play's purchase sheet; "" when it opened, else why not
func buy(id: String) -> String:
	if not Catalog.PRODUCTS.has(id):
		return "Unknown product."
	if not available():
		return status_text()
	var blocked := Catalog.season_block(Gear.profile_load(), id)
	if blocked != "":
		return blocked
	var r: Variant = client.purchase(id)
	if r is Dictionary and int((r as Dictionary).get("response_code", OK)) == ITEM_ALREADY_OWNED:
		client.query_purchases(INAPP)        # bought before (another install): restore it
		return "You already own that — restoring it."
	if r is Dictionary and int((r as Dictionary).get("response_code", OK)) != OK:
		return "Google Play couldn't open the purchase (%s)." % String((r as Dictionary).get("debug_message", ""))
	return ""

func _on_connected() -> void:
	ready_to_buy = true
	client.query_product_details(PackedStringArray(Catalog.PRODUCTS.keys()), INAPP)
	client.query_purchases(INAPP)
	changed.emit("")

func _on_details(res: Dictionary) -> void:
	if int(res.get("response_code", -1)) != OK:
		return
	for d in res.get("product_details", []):
		if d is Dictionary:
			var id := String(d.get("product_id", d.get("productId", "")))
			var fp := _find_price(d)
			if id != "" and fp != "":
				prices[id] = fp
	changed.emit("")

## the plugin's product details are Google's ProductDetails as a dictionary; the one-time offer's formatted price sits a
## level or two down, so look for it by name
static func _find_price(d: Variant) -> String:
	if d is Dictionary:
		for k in d:
			if String(k) in ["formatted_price", "formattedPrice"] and String(d[k]) != "":
				return String(d[k])
		for k in d:
			var f := _find_price(d[k])
			if f != "":
				return f
	elif d is Array:
		for v in d:
			var f := _find_price(v)
			if f != "":
				return f
	return ""

func _on_purchases(res: Dictionary) -> void:
	if int(res.get("response_code", -1)) == OK:
		for pu in res.get("purchases", []):
			_handle(pu, true)

func _on_purchase_updated(res: Dictionary) -> void:
	var code := int(res.get("response_code", -1))
	if code == USER_CANCELED:
		changed.emit("Purchase cancelled.")
		return
	if code != OK:
		changed.emit("The purchase didn't go through (%s)." % String(res.get("debug_message", code)))
		return
	for pu in res.get("purchases", []):
		_handle(pu, false)

## a purchase Google Play reports: a pending one waits; a paid pack is consumed, a paid pass acknowledged (or, restored and
## already acknowledged, granted at once); the grant follows Google's confirmation
func _handle(pu: Variant, restoring: bool) -> void:
	if not (pu is Dictionary):
		return
	var state := int(pu.get("purchase_state", 0))
	var token := String(pu.get("purchase_token", ""))
	var order := String(pu.get("order_id", ""))
	for pid in pu.get("product_ids", []):
		var id := String(pid)
		if not Catalog.PRODUCTS.has(id):
			continue
		if state == PENDING:
			changed.emit("%s is pending with Google Play; it arrives once the payment clears." % String(Catalog.PRODUCTS[id].name))
			continue
		if state != PURCHASED or token == "":
			continue
		if Catalog.is_consumable(id):
			_tokens[token] = { "product": id, "order": order if order != "" else token }
			client.consume_purchase(token)
		elif bool(pu.get("is_acknowledged", false)):
			_grant(id, order if order != "" else token, restoring)
		else:
			_tokens[token] = { "product": id, "order": order if order != "" else token }
			client.acknowledge_purchase(token)

func _on_finished(res: Dictionary) -> void:
	var token := String(res.get("token", ""))
	var t: Dictionary = _tokens.get(token, {})
	_tokens.erase(token)
	if t.is_empty():
		return
	if int(res.get("response_code", -1)) != OK:
		changed.emit("Google Play didn't confirm the purchase yet; it's retried next time the store connects.")
		return
	_grant(String(t.product), String(t.order), false)

func _grant(id: String, order: String, quiet: bool) -> void:
	var p := Gear.profile_load()
	var was := Catalog.owned_order(p, order)
	var why := Catalog.grant(p, id, order)
	if why != "":
		changed.emit(why)
		return
	if was:
		return
	Gear.profile_save(p)
	var prod: Dictionary = Catalog.PRODUCTS[id]
	var kind := String(prod.kind)
	var msg := "+%d Nex — thank you!" % Catalog.nex_of(id)
	if kind == "pass":
		msg = "Premium Season Pass unlocked — claim the premium track in the SEASON PASS."
	elif kind in ["plus", "upgrade"]:
		msg = "Premium+ unlocked: 20 ranks skipped and the title TRAILBLAZER — claim the premium track in the SEASON PASS."
	changed.emit("" if quiet and kind != "nex" else msg)
