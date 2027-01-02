extends Node
## The character menu (front/character_menu.gd): opened from the on-foot controls it pauses the game, shows all four
## tabs, equips a weapon from the bag, restyles the hair and puts on owned clothes; closed, the game runs again, the saves
## hold the changes, a view's own gear copy is refreshed in place, the gun in hand is the new one and the body wears the
## new hair. OUT=dir/prefix also saves a picture of each tab (run under xvfb with a renderer).
##   godot --headless --path godot-world-fracture res://tests/front/character_menu_play.tscn
const Gear := preload("res://scripts/gear/gear_store.gd")
const Store := preload("res://scripts/character/character_store.gd")
const Catalog := preload("res://scripts/character/catalog.gd")
const Player := preload("res://scripts/player/operator_player.gd")
const Gunplay := preload("res://scripts/combat/gunplay.gd")
const Controls := preload("res://scripts/player/touch_controls.gd")
const Menu := preload("res://scripts/front/character_menu.gd")
const Strikes := preload("res://scripts/combat/strikes.gd")
const Progression := preload("res://scripts/progress/progression.gd")
const FILES := ["user://inventory.json", "user://profile.json", "user://character.json", "user://subclass.json", "user://grenades.json"]

var ok := true
var gear: Dictionary = {}       # a view's own copy, as street_slice / arrival_view hold it

func check(what: String, cond: bool) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	ok = ok and cond

func _ready() -> void:
	var kept := {}
	for f in FILES:
		kept[f] = FileAccess.get_file_as_string(f) if FileAccess.file_exists(f) else null
	# a bag with two primaries
	var g := Gear.fresh()
	var n := 0
	while Gear.in_slot(g, "primary").size() < 2 and n < 400:
		var dropped := Gear.roll_drop(g, "elite", randf(), 120.0, n)
		if not dropped.is_empty() and dropped.slot == "primary":
			Gear.decrypt(g, String(dropped.id))     # drops arrive as engrams; the rest stay sealed for the ENGRAMS check
		n += 1
	Gear.save(g)
	Store.save_look(Store.clean({ "frame": "nyx", "body": "female", "face": "f-nyx" }, true))
	gear = Gear.load_save()
	# the scene: a body with the camera, guns from the gear, the controls
	var world := Node3D.new()
	add_child(world)
	var cam := Camera3D.new()
	world.add_child(cam)
	var op: Node3D = Player.new()
	op.civilian = true
	world.add_child(op)
	op.build()
	op.attach_camera(cam)
	var gp: Node3D = Gunplay.new()
	world.add_child(gp)
	gp.setup(op, [] as Array[AABB])
	gp.set_loadout(Gear.loadout(gear))
	var controls: Control = Controls.new()
	add_child(controls)
	await get_tree().process_frame
	check("the controls carry the GEAR button", controls.character_button != null)
	controls.open_character()
	await get_tree().process_frame
	var m: Node = get_tree().root.get_node_or_null("CharacterMenu")
	check("GEAR opens the character menu", m != null)
	if m == null:
		_done(kept)
		return
	check("offline it pauses the game", get_tree().paused)
	check("CHARACTER shows the operator in armour (civ %s)" % m.civ, not m.civ)
	for t in Menu.TABS:
		m.show_tab(t)
		await get_tree().process_frame
		check("%s lists something (%d rows)" % [t, m._list.get_child_count()], m._list.get_child_count() > 0)
		if OS.has_environment("OUT"):
			for i in 4:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s_%s.png" % [OS.get_environment("OUT"), t.to_lower()])
	# equip the primary that isn't worn
	m.show_tab("CHARACTER")
	m.slot = "primary"
	m.picking = true
	m._refresh()
	check("a slot's bag pops up", m._picker.visible and m._picker.get_child_count() > 0)
	# Destiny's appearance (owner, Jan 2: "Make the armor editable and character like destiny"): an armour slot's bag has
	# the APPEARANCE picker (the looks any set with the piece has), the helmet's also SHOW HELMET
	check("a weapon slot has no appearance row", m._picker.find_child("AppearancePick", true, false) == null)
	m.slot = "gauntlets"
	m._refresh()
	var ap := m._picker.find_child("AppearancePick", true, false) as OptionButton
	check("an armour slot has the APPEARANCE picker with the looks (%d)" % (ap.item_count if ap else 0), ap != null and ap.item_count >= 16)
	if ap:
		ap.select(3)
		ap.item_selected.emit(3)
		check("picking a look saves it on the slot", String(m.gear.get("transmog", {}).get("gauntlets", "")) != "")
		m._refresh()
		ap = m._picker.find_child("AppearancePick", true, false) as OptionButton
		ap.select(0)
		ap.item_selected.emit(0)
		check("and the worn piece's own look puts it back", not m.gear.get("transmog", {}).has("gauntlets"))
	m.slot = "helmet"
	m._refresh()
	var sh := m._picker.find_child("ShowHelmet", true, false) as CheckButton
	check("the helmet has SHOW HELMET", sh != null)
	if sh:
		sh.button_pressed = false
		check("turning it off is saved", bool(m.gear.get("helmet_off", false)))
		m._refresh()
		(m._picker.find_child("ShowHelmet", true, false) as CheckButton).button_pressed = true
		check("and on again", not m.gear.has("helmet_off"))
	m.slot = "primary"
	m._refresh()
	# the hover card (owner's spec, Dec 25): name, rarity, power and perks by the cursor, inside the screen, never in the way
	var tip_on := String(Gear.in_slot(m.gear, "primary")[0].id)
	m.show_tip(tip_on)
	check("a hovered piece's tooltip shows its name and its perks", m.tip.visible and m._tip_text.text.contains(String(m._item(tip_on).name)) and m._tip_text.text.contains(" — "))
	var vr := m.get_viewport().get_visible_rect()
	check("inside the screen, and the mouse goes through it", vr.encloses(Rect2(m.tip.position, m.tip.get_combined_minimum_size())) and m.tip.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	m.hide_tip()
	check("and goes when the mouse leaves", not m.tip.visible)
	m.inspect_id = String(Gear.in_slot(m.gear, "primary")[0].id)
	m._refresh()
	await get_tree().process_frame
	if OS.has_environment("OUT"):
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_inspect.png" % OS.get_environment("OUT"))
	var other := ""
	for it: Dictionary in Gear.in_slot(m.gear, "primary"):
		if it.id != m.gear.equipped.get("primary", ""):
			other = String(it.id)
	Gear.equip(m.gear, other)
	m._gear_saved()
	var name_of := String(Gear.worn(m.gear, "primary").get("name", ""))
	# Destiny's inventory: the old primary to the vault from its card, back to the bag from the VAULT tab, dismantled
	var old := ""
	for it: Dictionary in Gear.in_slot(m.gear, "primary"):
		if it.id != other:
			old = String(it.id)
	m.inspect_id = old
	m._refresh()
	_press(m._picker, "LOCKER")
	check("LOCKER on its card stows it", String(Gear.find_any(Gear.load_save(), old).get("where", "")) == "vault")
	m.show_tab("LOCKER")
	await get_tree().process_frame
	check("the LOCKER tab shows it", _find(m._list, "Test") != null or _count_cards(m._list) >= 1)
	if OS.has_environment("OUT"):
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_vault.png" % OS.get_environment("OUT"))
	m.inspect_id = old
	m._refresh()
	check("inspecting it from the locker opens its card", m._picker.visible)
	_press(m._picker, "TO THE BAG")
	check("TO THE BAG brings it back", String(Gear.find_any(Gear.load_save(), old).get("where", "")) == "bag")
	m.inspect_id = old
	m._refresh()
	var nex0 := int(m.profile.get("nex", 0))
	_press(m._picker, "DISMANTLE")
	_press(m._picker, "SURE?")
	check("DISMANTLE (twice) breaks it down for Nex (%d → %d)" % [nex0, int(m.profile.get("nex", 0))], Gear.find_any(Gear.load_save(), old).is_empty() and int(m.profile.get("nex", 0)) > nex0)
	# a mod in the new primary from its card, and the Dampener in the chest
	Gear.unlock_mod(m.gear, "backup_mag")
	Gear.unlock_mod(m.gear, "dampener")
	m.show_tab("CHARACTER")
	m.inspect_id = other
	m._refresh()
	await get_tree().process_frame
	_press(m._picker, "CHANGE")
	await get_tree().process_frame
	check("CHANGE lists the mods that fit", m.modding and _find(m._picker, "Deep Magazine") != null)
	if OS.has_environment("OUT"):
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_mods.png" % OS.get_environment("OUT"))
	_press(m._picker, "Deep Magazine")
	check("tapping one slots it", String(Gear.find_any(Gear.load_save(), other).item.get("mod", "")) == "backup_mag")
	m.slot_mod(String(m.gear.equipped.chest), "dampener")
	m.show_tab("LOCKER")
	m.vault_filter = "collections"
	m._refresh()
	await get_tree().process_frame
	check("LOCKER → COLLECTIONS lists what you've owned (%d rows)" % m._list.get_child_count(), m._list.get_child_count() >= 6)
	if OS.has_environment("OUT"):
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_collections.png" % OS.get_environment("OUT"))
	m.vault_filter = "all"
	m.show_tab("INVENTORY")
	await get_tree().process_frame
	check("INVENTORY lists currencies, materials, the bag and the Dead Drop (%d rows)" % m._list.get_child_count(), m._list.get_child_count() >= 12)
	if OS.has_environment("OUT"):
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_inventory.png" % OS.get_environment("OUT"))
	# ENGRAMS: a sealed drop decrypted from its card, with the reveal
	if Gear.sealed(m.gear).is_empty():
		Gear.roll_drop(m.gear, "boss", 0.0, 140.0, 777)
		m._gear_saved()
	var eng: Dictionary = Gear.sealed(m.gear)[0]
	m.show_tab("INVENTORY")
	await get_tree().process_frame
	check("INVENTORY shows the cipher as its rarity (%s)" % Gear.engram_name(eng), m._list.find_child("Cipher_" + String(eng.id), true, false) != null)
	(m._list.find_child("Cipher_" + String(eng.id), true, false) as Button).pressed.emit()
	await get_tree().process_frame
	var opened: Dictionary = Gear.find_any(Gear.load_save(), String(eng.id))
	check("tapping it decrypts it into the bag or the Dead Drop (%s)" % opened.get("where", "?"), not opened.is_empty() and not Gear.is_sealed(opened.item) and String(opened.where) in ["bag", "postmaster"])
	check("the reveal plays", m.get_node_or_null("Reveal") != null)
	await get_tree().create_timer(1.6, true, false, true).timeout
	check("and shows the piece's name", String((m.get_node("Reveal").find_child("Name", true, false) as Label).text) == String(opened.item.name).to_upper())
	if OS.has_environment("OUT"):
		get_viewport().get_texture().get_image().save_png("%s_reveal.png" % OS.get_environment("OUT"))
	m.close_reveal()
	# armour stats on CHARACTER, and on an armour piece's card
	m.show_tab("CHARACTER")
	await get_tree().process_frame
	check("CHARACTER shows the six armour stats with tiers", m._list.find_child("ArmourStats", true, false) != null and m._list.find_child("ArmourStats", true, false).get_child_count() == 6)
	m.inspect_id = String(m.gear.equipped.chest)
	m._refresh()
	var stat_head := false
	for l in m._picker.find_children("*", "Label", true, false):
		if String((l as Label).text).begins_with("STATS · TOTAL"):
			stat_head = true
	check("an armour piece's card shows its stats", stat_head)
	# a relic armour piece's card shows its perk (Jan 1)
	var relic := Gear.exotic_piece(Gear.exotic_armor("bulwark-heart"))
	relic.id = "relic-test"
	relic.power = 150
	relic.level = 1
	(m.gear.items as Array).append(relic)
	m.inspect_id = "relic-test"
	m._refresh()
	var perk := m._picker.find_child("RelicPerk", true, false) as Label
	check("a relic armour piece's card shows its perk", perk != null and perk.text.contains("Stonewall"))
	# a rank-30 weapon's card: its rank and REFORGE (mastery.gd, Jan 2)
	var rg := { "id": "rank-test", "name": "Rank Test Rifle", "slot": "primary", "frame": "AUTO", "element": "BALLISTIC", "rarity": "legendary", "power": 150, "level": 1, "rxp": 13500 }
	(m.gear.items as Array).append(rg)
	m.inspect_id = "rank-test"
	m.profile.nex = int(m.profile.get("nex", 0)) + 6000
	m._refresh()
	var rl := m._picker.find_child("RankLine", true, false) as Label
	var rf := m._picker.find_child("Reforge", true, false) as Button
	check("a weapon's card shows its rank: %s" % (rl.text if rl else "none"), rl != null and rl.text.begins_with("RANK 30 / 30") and rf != null)
	if rf:
		rf.pressed.emit()
	check("REFORGE takes it back to rank 0, reforged once (%s)" % m.reforge_said, int(rg.get("reforged", 0)) == 1 and int(rg.rxp) == 0)
	(m.gear.items as Array).erase(rg)
	if OS.has_environment("OUT"):
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_relic.png" % OS.get_environment("OUT"))
	(m.gear.items as Array).erase(relic)
	# a weapon's ornaments (Jan 1 22:02): ▶ to one, BUY with Nex, worn
	m.inspect_id = String(m.gear.equipped.primary)
	m._refresh()
	await get_tree().process_frame      # (the last card, a weapon's with its own ornament row, freed first)
	check("the primary's card has an ORNAMENT row", m._picker.find_child("OrnNext", true, false) != null)
	m.profile.nex = int(m.profile.get("nex", 0)) + 5000
	(m._picker.find_child("OrnNext", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	var ob := m._picker.find_child("OrnBuy", true, false) as Button
	var onl := m._picker.find_child("OrnName", true, false) as Label
	check("an unowned ornament shows BUY (%s; card %s)" % [onl.text if onl else "no name", m.inspect_id], ob != null)
	if ob:
		var nx := int(m.profile.nex)
		ob.pressed.emit()
		await get_tree().process_frame
		var worn_orn := String(Gear.find_any(m.gear, String(m.gear.equipped.primary)).item.get("orn", ""))
		check("bought and worn (%s, %d → %d Nex)" % [worn_orn, nx, int(m.profile.nex)], worn_orn != "" and int(m.profile.nex) < nx and Gear.ornament_owned(Gear.profile_load(), worn_orn))
		if OS.has_environment("OUT"):
			for i in 4:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s_ornament.png" % OS.get_environment("OUT"))
		Gear.set_ornament(m.gear, String(m.gear.equipped.primary), "")
	m.inspect_id = String(m.gear.equipped.chest)
	m._refresh()
	if OS.has_environment("OUT"):
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_armour.png" % OS.get_environment("OUT"))
	m.inspect_id = ""
	# SUBCLASS: Arc, the Bulwark, Arc Chain
	m._refresh()
	(m._list.find_child("DisciplineRow", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	check("DISCIPLINE opens its sheet with the three lights", m.subclassing and m._picker.find_child("Light_arc", true, false) != null)
	(m._picker.find_child("Light_frost", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	check("FROST is a fourth light, with its own super", m._picker.find_child("Light_frost", true, false) != null and preload("res://scripts/combat/subclass.gd").load_choice("nyx").id == "frost")
	if OS.has_environment("OUT"):
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_frost.png" % OS.get_environment("OUT"))
	(m._picker.find_child("Light_arc", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	(m._picker.find_child("Class_bulwark", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	(m._picker.find_child("Grenade_arc-chain", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	var picked: Dictionary = preload("res://scripts/combat/subclass.gd").load_choice("nyx")
	check("the pick is saved (%s)" % str(picked), picked.id == "arc" and picked.class_ability == "bulwark")
	# ASPECTS & FRAGMENTS: Livewire with Overcharge (four slots), then two sparks
	(m._picker.find_child("Facet_livewire", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	(m._picker.find_child("Facet_overcharge", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	for f in ["spark_haste", "spark_focus"]:
		(m._picker.find_child("Shard_" + f, true, false) as Button).pressed.emit()
		await get_tree().process_frame
	if OS.has_environment("OUT"):
		for sc in m._picker.find_children("*", "ScrollContainer", true, false):
			(sc as ScrollContainer).scroll_vertical = 520
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_aspects.png" % OS.get_environment("OUT"))
	picked = preload("res://scripts/combat/subclass.gd").load_choice("nyx")
	check("aspects and fragments are saved (%s / %s)" % [str(picked.aspects), str(picked.fragments)],
		picked.aspects == ["livewire", "overcharge"] and picked.fragments == ["spark_haste", "spark_focus"])
	if OS.has_environment("OUT"):
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_subclass.png" % OS.get_environment("OUT"))
	# LOADOUTS: save this build, switch light, put the loadout back on
	m.subclassing = false
	m._refresh()
	(m._list.find_child("LoadoutsRow", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	(m._picker.find_child("Save_0", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	check("SAVE keeps the build in slot 1 (%s)" % str(Gear.load_save().get("loadouts", [{}])[0].get("name", "")), not (Gear.load_save().loadouts[0] as Dictionary).is_empty())
	m.pick_subclass("solar")
	m.loadouting = true
	m._refresh()
	await get_tree().process_frame
	(m._picker.find_child("Loadout_0", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	var back_on: Dictionary = preload("res://scripts/combat/subclass.gd").load_choice("nyx")
	check("putting it on brings back Volt with its aspects and fragments (%s)" % str(back_on), back_on.id == "arc" and back_on.aspects == ["livewire", "overcharge"] and back_on.fragments == ["spark_haste", "spark_focus"])
	if OS.has_environment("OUT"):
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_loadouts.png" % OS.get_environment("OUT"))
	m.loadouting = false
	# TRIUMPHS & SEALS: the decrypt counted; a finished triumph claimed; a whole seal → a title worn under the name
	var T := preload("res://scripts/progress/triumphs.gd")
	check("decrypting counted toward Decrypted (%d)" % T.progress(Gear.profile_load(), m.gear, "decrypted"), T.progress(Gear.profile_load(), m.gear, "decrypted") >= 1)
	for id in T.seal("vanguard").triumphs:
		var tt: Dictionary = T.TRIUMPHS[id]
		T.records(m.profile).counts[tt.kind] = int(tt.target)
	m._refresh()
	(m._list.find_child("HonorsRow", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	(m._picker.find_child("Seal_vanguard", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	var nex_t := int(m.profile.nex)
	(m._picker.find_child("Claim_hundreds_fall", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	check("CLAIM pays the triumph (%d → %d Nex)" % [nex_t, int(m.profile.nex)], int(m.profile.nex) == nex_t + 1500 and T.is_claimed(Gear.profile_load(), "hundreds_fall"))
	if OS.has_environment("OUT"):
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_triumphs.png" % OS.get_environment("OUT"))
	for id in ["steady_hand", "champions_bane", "giant_slayer", "strike_team"]:
		(m._picker.find_child("Claim_" + id, true, false) as Button).pressed.emit()
		await get_tree().process_frame
	check("the whole seal: the title SPEARHEAD is yours", "Spearhead" in (Gear.profile_load().get("titles", []) as Array))
	m.seal_open = ""
	m._refresh()
	(m._picker.find_child("Title_Spearhead", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	check("worn under the name (%s)" % m._sub.text, m._sub.text.begins_with("◆ SPEARHEAD"))
	if OS.has_environment("OUT"):
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_seals.png" % OS.get_environment("OUT"))
	m.triumphing = false
	# SEASON PASS: ranks from XP, the free track, the premium track behind the store
	var SP := preload("res://scripts/progress/season.gd")
	SP.state(m.profile).xp = 12 * SP.XP_PER_RANK + 300
	m._refresh()
	(m._list.find_child("SeasonRow", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	var nex_s := int(m.profile.nex)
	(m._picker.find_child("free_1", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	check("a free reward claimed (%d → %d Nex)" % [nex_s, int(m.profile.nex)], int(m.profile.nex) == nex_s + 200 and SP.claimed(Gear.profile_load(), 1, "free"))
	check("premium locked without the pass", (m._picker.find_child("paid_1", true, false) as Button).disabled)
	(m._picker.find_child("BuyPass", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	check("off Android, buying points to Google Play and unlocks nothing (%s)" % m._said, not SP.owned(m.profile) and m._said.contains("Google Play"))
	check("the pass shows its price", (m._picker.find_child("BuyPass", true, false) as Button).text.contains("$9.99"))
	check("and PREMIUM+ beside it at $19.99", (m._picker.find_child("BuyPlus", true, false) as Button).text.contains("$19.99"))
	if OS.has_environment("OUT"):
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_passoffers.png" % OS.get_environment("OUT"))
	SP.grant_pass(m.profile)
	m._refresh()
	await get_tree().process_frame
	check("a pass owner sees the upgrade, not Premium+", m._picker.find_child("BuyUpgrade", true, false) != null and m._picker.find_child("BuyPlus", true, false) == null)
	await get_tree().process_frame
	(m._picker.find_child("ClaimAll", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	check("with the pass, CLAIM ALL takes both tracks to rank 12", SP.waiting(Gear.profile_load()) == 0 and SP.claimed(Gear.profile_load(), 12, "paid"))
	if OS.has_environment("OUT"):
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_season.png" % OS.get_environment("OUT"))
	# the season artifact (Jan 1): rank 12 = three perk points; a first-column pick, a locked fourth column
	check("the artifact sits on the season sheet", m._picker.find_child("ArtifactGrid", true, false) != null)
	(m._picker.find_child("Art_rifle_tuning", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	check("a first-column perk picked and saved", Gear.profile_load().season.get("artifact", []).has("rifle_tuning"))
	(m._picker.find_child("Art_hard_shell", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	check("the fourth column stays shut with one pick before it (%s)" % m._art_said, not Gear.profile_load().season.get("artifact", []).has("hard_shell"))
	if OS.has_environment("OUT"):
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_artifact.png" % OS.get_environment("OUT"))
	# emblems, transmats, consumables (Jan 2, collections.gd) on the same sheet
	m.profile.nex = int(m.profile.get("nex", 0)) + 5000
	m._refresh()
	await get_tree().process_frame
	check("the sheet carries EMBLEM, TRANSMAT and CONSUMABLES rows", m._picker.find_child("ColNext_emblem", true, false) != null and m._picker.find_child("ColNext_transmat", true, false) != null and m._picker.find_child("ConsBuy_field-ration", true, false) != null)
	(m._picker.find_child("ColNext_emblem", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	var buy_e := m._picker.find_child("ColBuy_emblem", true, false) as Button
	check("a shop emblem shows BUY", buy_e != null)
	if buy_e:
		buy_e.pressed.emit()
		await get_tree().process_frame
	check("bought and worn: %s" % m._col_said, String(Gear.profile_load().get("emblem", "")) != "" and String(Gear.profile_load().get("emblem", "")) != "fracture-line")
	(m._picker.find_child("ConsBuy_field-ration", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	(m._picker.find_child("ConsUse_field-ration", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	check("a Field Ration bought and used: %s" % m._col_said, int((Gear.profile_load().get("boosts", {}) as Dictionary).get("xp", 0)) > int(Time.get_unix_time_from_system()))
	var crow := m._picker.find_child("CompanionRow", true, false) as Button
	check("the sheet shows the companion (%s)" % (crow.text.get_slice("\n", 0) if crow else "none"), crow != null and crow.text.begins_with("YOUNG VANGUARD HOUND") and crow.text.find("EVOLVES AT RANK 10") >= 0)
	if crow:
		crow.pressed.emit()
		await get_tree().process_frame
		check("a tap moves to the next opened companion (%s)" % m._col_said, String(Gear.profile_load().get("companion", "hound")) != "hound")
	# the foundry (Jan 2): a basic blueprint BUILD with its parts, RUSH, CLAIM
	for k in ["alloy_plate", "circuit_braid"]:
		var gp2: Dictionary = m.gear
		if not (gp2.get("parts") is Dictionary):
			gp2.parts = {}
		gp2.parts[k] = 50
	m._refresh()
	await get_tree().process_frame
	var fb := m._picker.find_child("FndBuild_bp-special-synth", true, false) as Button
	check("the foundry lists the Special Ammo Synth with BUILD", fb != null and not fb.disabled)
	if fb:
		fb.pressed.emit()
		await get_tree().process_frame
	var rush := m._picker.find_child("FndRush_0", true, false) as Button
	check("building: it's on the clock with RUSH (%s)" % m._col_said, rush != null and (Gear.load_save().get("foundry", []) as Array).size() == 1)
	if rush:
		rush.pressed.emit()
		await get_tree().process_frame
	var claim := m._picker.find_child("FndClaim_0", true, false) as Button
	check("rushed: CLAIM", claim != null)
	var syn0 := int((Gear.profile_load().get("consumables", {}) as Dictionary).get("special-synth", 0))
	if claim:
		claim.pressed.emit()
		await get_tree().process_frame
	check("claimed into the consumables (%s)" % m._col_said, int((Gear.profile_load().get("consumables", {}) as Dictionary).get("special-synth", 0)) == syn0 + 1)
	# Fault Mods (Jan 2): an unveiled one listed with REROLL, and ATTACH on a weapon card of its type
	var Rv := load("res://scripts/gear/rivens.gd")
	var fm: Dictionary = Rv.grant(m.gear, 77, "AUTO")
	Rv.unveil(fm)
	m.gear.parts.fracture_shard = 10
	m._refresh()
	await get_tree().process_frame
	var rr := m._picker.find_child("FaultReroll_" + String(fm.id), true, false) as Button
	check("the sheet lists the Fault Mod with REROLL", rr != null)
	if rr:
		rr.pressed.emit()
		await get_tree().process_frame
	check("rerolled for 2 shards (%s)" % m._col_said, int(Gear.load_save().parts.get("fracture_shard", 0)) == 8)
	# the strike armory: buy one at its level, upgrade it, swap it into a slot
	check("the sheet carries the Supply Pod and the armory", m._picker.find_child("StrikeSlot_0", true, false) != null and m._picker.find_child("StrikeBuy_sky_lance", true, false) != null)
	m.profile.xp = maxi(int(m.profile.get("xp", 0)), Progression.total_for_level(12))
	m.profile.nex = int(m.profile.get("nex", 0)) + 10000
	m._refresh()
	await get_tree().process_frame
	(m._picker.find_child("StrikeBuy_sky_lance", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	check("BUY takes the Sky Lance into a slot (%s)" % m._col_said, Strikes.owns(Gear.profile_load(), "sky_lance") and m._picker.find_child("StrikeSlot_1", true, false) != null)
	var up := m._picker.find_child("StrikeUp_sky_lance", true, false) as Button
	check("an owned strike shows its next mark", up != null and up.text.begins_with("Mk II"))
	if up:
		up.pressed.emit()
		await get_tree().process_frame
	check("upgraded and kept (%s)" % m._col_said, Strikes.mark(Gear.profile_load(), "sky_lance") == 1)
	if OS.has_environment("OUT"):
		var sc := m._picker.find_child("ColNext_emblem", true, false) as Control
		var scroll := sc.get_parent()
		while scroll and not (scroll is ScrollContainer):
			scroll = scroll.get_parent()
		if scroll:
			(scroll as ScrollContainer).ensure_control_visible(sc)
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_collections.png" % OS.get_environment("OUT"))
	m.seasoning = false
	# NEX STORE: five packs with prices; off Android they point to Google Play and pay nothing
	m._refresh()
	(m._list.find_child("NexStoreRow", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	var nex_b := int(m.profile.nex)
	check("the NEX STORE lists five packs with prices", m._picker.find_child("Buy_nex_35000", true, false) != null and (m._picker.find_child("Buy_nex_500", true, false) as Button).text == "$0.99")
	(m._picker.find_child("Buy_nex_500", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	check("off Android a pack pays nothing", int(m.profile.nex) == nex_b and m._said.contains("Google Play"))
	if OS.has_environment("OUT"):
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_nexstore.png" % OS.get_environment("OUT"))
	m.nex_store = false
	m.show_tab("CHARACTER")
	# a new hair and a pair of glasses
	var hairs: Array = Catalog.hair_for("female").map(func(h: Dictionary) -> String: return String(h.id))
	var new_hair := String(hairs[3]) if String(m.look.hair) != String(hairs[3]) else String(hairs[4])
	m.look.hair = new_hair
	m._look_saved()
	var glasses := ""
	for it: Dictionary in preload("res://scripts/character/wardrobe.gd").ITEMS:
		if it.kind == "eyes" and int(it.price) == 0:
			glasses = String(it.id)
	if glasses != "":
		m.look.eyes = glasses
		m._look_saved()
	m.show_tab("LOOK")
	check("the menu shows the new hair on its operator", String(m._model.rig.look.hair) == new_hair)
	# GTA's saved outfits: save what's on, change, put the saved one back on
	m.show_tab("OUTFITS")
	var was_outfit := String(m.look.outfit)
	m.save_current()
	check("SAVE WHAT I'M WEARING keeps an outfit", (m.look.get("saved_outfits", []) as Array).size() == 1)
	for it: Dictionary in preload("res://scripts/character/wardrobe.gd").ITEMS:
		if it.kind == "outfit" and int(it.price) == 0 and String(it.id) != was_outfit:
			preload("res://scripts/character/wardrobe.gd").put_on(m.look, String(it.id))
			break
	m._look_saved()
	m.wear_saved(0)
	check("the saved outfit goes back on in one tap (%s)" % m.look.outfit, String(m.look.outfit) == was_outfit)
	if OS.has_environment("OUT"):
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_saved.png" % OS.get_environment("OUT"))
	m.close_menu()
	await get_tree().process_frame
	await get_tree().process_frame
	check("closed, the game runs again", not get_tree().paused)
	check("the gear save holds the new primary", String(Gear.load_save().equipped.get("primary", "")) == other)
	check("the view's own gear copy was refreshed in place", String(gear.equipped.get("primary", "")) == other)
	check("the gun in hand is the new one (%s)" % gp.gun().label, String(gp.gun().label) == name_of)
	check("with its Deep Magazine (%d rounds, %d without)" % [gp.gun().mag_max(), int(gp.gun().def().mag)], gp.gun().mag_max() > int(gp.gun().def().mag) and gp.gun().mod == "backup_mag")
	check("and the chest's Dampener in the feats", is_equal_approx(float(gp.feats.get("taken", 1.0)), 0.9 * (1.0 - 0.012 * float(Gear.stat_totals(Gear.load_save()).resilience) / 10.0)))
	var kit_ids: Array = gp.close.abilities.kit().map(func(a: Dictionary) -> String: return String(a.id))
	check("the abilities run the new subclass (%s)" % str(kit_ids), kit_ids == ["bulwark", "arc_surge", "resonance"])
	check("Overcharge widens the Resonance Blast (%.1f m)" % float(gp.close.abilities.kit()[2].radius), is_equal_approx(float(gp.close.abilities.kit()[2].radius), 14.0))
	check("Livewire and Volt Lens charge the super faster (%.3f)" % float(gp.feats.get("super", 1.0)), float(gp.feats.get("super", 1.0)) >= 1.15 * 1.1 - 0.001)
	check("and throw its grenade (%s)" % gp.grenades.pouch.kind, String(gp.grenades.pouch.kind) == "arc-chain")
	check("Stride sets the body's speed (%.3f)" % op.speed_mult, is_equal_approx(op.speed_mult, float(gp.feats.get("speed", 1.0))))
	check("the look save holds the new hair", String(Store.load_look().hair) == new_hair)
	check("the body in the view wears it", String(op.rig.look.hair) == new_hair)
	if glasses != "":
		check("and the glasses (%s)" % op.rig.look.get("accessory", ""), String(op.rig.look.get("accessory", "")) == glasses)
	check("the body is still the player's (in the group, camera kept)", op.is_in_group("operator_body") and op.cam == cam)
	# Destiny's SWAP (owner, Dec 3: "gun load out should be like destiny"): held, it draws the heavy (no wheel over three
	# guns); a quick tap still steps to the next weapon
	controls._swap_down("touch")
	controls._swap_at -= 1000
	controls._process(0.016)
	var heavy_i := -1
	for i in gp.guns.size():
		if gp.guns[i].ammo == "heavy":
			heavy_i = i
	check("held SWAP draws the heavy (%s, no wheel)" % gp.gun().frame, heavy_i >= 0 and int(gp.current) == heavy_i and (controls._wheel == null or not controls._wheel.visible))
	controls._swap_up("touch")
	check("and time runs on", is_equal_approx(Engine.time_scale, 1.0))
	controls._swap_down("touch")
	controls._swap_up("touch")
	check("a quick tap still steps to the next weapon", controls.take_next())
	_done(kept)

## presses the first button under `root` whose text starts with `prefix`
func _press(root: Node, prefix: String) -> void:
	var b := _find(root, prefix)
	if b:
		b.pressed.emit()
	else:
		print("     (no button %s)" % prefix)

func _find(root: Node, prefix: String) -> Button:
	for n in root.find_children("*", "Button", true, false):
		if (n as Button).text.begins_with(prefix) and not _going(n, root) and not (n as Button).disabled:
			return n
	return null

## a node on its way out (it or a parent up to `root` queued for deletion: the card the last refresh replaced)
func _going(n: Node, root: Node) -> bool:
	while n and n != root:
		if n.is_queued_for_deletion():
			return true
		n = n.get_parent()
	return false

func _count_cards(root: Node) -> int:
	var n := 0
	for g in root.find_children("*", "GridContainer", true, false):
		if not g.is_queued_for_deletion():
			n += g.get_child_count()
	return n

func _done(kept: Dictionary) -> void:
	for f in FILES:
		if kept[f] == null:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
		else:
			var fw := FileAccess.open(f, FileAccess.WRITE)
			fw.store_string(String(kept[f]))
	print("character menu play: ", ok)
	get_tree().quit(0 if ok else 1)
