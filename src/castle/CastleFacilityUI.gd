class_name CastleFacilityUI
extends CanvasLayer
## Interactive Overlays for Fortress Alabaster & Town Facilities:
## Inn, Shop, Blacksmith Lv 1-16, Rune Master, Detective Nyx, Interactive 3-Course Cooking Showdown, Crown-Dice, Bathhouse, Bestiary & CG Gallery, War Room, Tablet of 108 Stars.

signal closed()

var castle_engine := CastleEngine.new()
var _title: Label
var _body: VBoxContainer
var _cook_app: String = ""
var _cook_main: String = ""
var _cook_des: String = ""


func _ready() -> void:
	layer = 45
	_build_ui()
	visible = false


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.02, 0.05, 0.80)
	add_child(bg)

	var frame := PanelContainer.new()
	UITheme.style_panel(frame)
	frame.set_anchors_preset(Control.PRESET_CENTER)
	frame.offset_left = -500
	frame.offset_right = 500
	frame.offset_top = -310
	frame.offset_bottom = 310
	add_child(frame)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	frame.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	_title = UITheme.make_label("Facility", 23, UITheme.TEXT_GOLD)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)

	var close_b := Button.new()
	close_b.text = "Close [Esc]"
	UITheme.style_button(close_b, UITheme.BORDER_CRIMSON)
	close_b.pressed.connect(_close)
	top.add_child(close_b)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	scroll.add_child(_body)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("cancel"):
		_close()
		get_viewport().set_input_as_handled()


func _close() -> void:
	AudioManager.play_sfx("sfx_cancel")
	visible = false
	closed.emit()


func _clear() -> void:
	for c in _body.get_children():
		c.queue_free()


func open_facility(ftype: String, meta: Dictionary = {}) -> void:
	AudioManager.play_sfx("sfx_menu_open")
	visible = true
	_clear()
	match ftype:
		"inn": _open_inn()
		"blacksmith": _open_blacksmith()
		"rune_master": _open_rune_master()
		"detective": _open_detective()
		"cooking": _open_cooking()
		"dice": _open_dice()
		"bathhouse": _open_bathhouse()
		"gallery": _open_gallery()
		"shop": _open_shop(str(meta.get("shop_id", "")))
		"tablet": _open_tablet()
		"war_room": _open_war_room()
		"arena": _open_arena()
		_: _open_inn()


func _open_inn() -> void:
	_title.text = "Inn & Rest Quarters  •  %d Potch" % GameState.potch
	_body.add_child(UITheme.make_label("Rest to restore all allies' HP and 4-tier Rune Spell charges, and autosave your chronicle.", 16))
	var b := Button.new()
	b.text = "Rest & Full Heal (Free at Fortress Alabaster / 50 Potch elsewhere)"
	UITheme.style_button(b)
	b.pressed.connect(func():
		var cost := 0 if GameState.current_map.begins_with("fortress_") else 50
		if GameState.add_potch(-cost):
			GameState.heal_party_full()
			SaveManager.save_game(0)
			AudioManager.play_sfx("sfx_magic_heal")
			_body.add_child(UITheme.make_label("✓ All allies restored to peak strength! Chronicle autosaved.", 16, UITheme.HP_GREEN))
	)
	_body.add_child(b)

	if GameState.current_map.begins_with("fortress_"):
		var b_bath := Button.new()
		b_bath.text = "Visit Master Orlov's Cedar Bathhouse"
		UITheme.style_button(b_bath)
		b_bath.pressed.connect(_open_bathhouse)
		_body.add_child(b_bath)
		var b_arena := Button.new()
		b_arena.text = "Visit Garrick's Training Yard — Duel Arena & Superboss Trials"
		UITheme.style_button(b_arena, UITheme.BORDER_GOLD)
		b_arena.pressed.connect(_open_arena)
		_body.add_child(b_arena)
		var b_gal := Button.new()
		b_gal.text = "Visit Castle Library — Bestiary & CG Gallery"
		UITheme.style_button(b_gal)
		b_gal.pressed.connect(_open_gallery)
		_body.add_child(b_gal)


func _open_blacksmith() -> void:
	_clear()
	_title.text = "Torin's Forge — Weapon Sharpening Lv 1-16  •  %d Potch" % GameState.potch
	var max_lv: int = min(GameState.MAX_WEAPON_LEVEL, max(8, 5 + GameState.castle_tier * 3))
	_body.add_child(UITheme.make_label("Current Forge Cap: Weapon Lv.%d (Upgrade Fortress Alabaster Tiers 1→4 to unlock Lv.16!)" % max_lv, 14, UITheme.TEXT_MUTED))
	for sid in GameState.get_active_party_ids():
		var sdef: Dictionary = DataRegistry.stars.get(sid, {})
		var st: Dictionary = GameState.roster_state[sid]
		var wlv := int(st.get("weapon_level", 1))
		var cost := castle_engine.get_sharpen_cost(wlv)
		var b := Button.new()
		b.text = "%s — %s Lv.%d → Lv.%d (+4 STR | %d Potch)" % [sdef.get("name", sid), sdef.get("weapon_name", "Weapon"), wlv, wlv + 1, cost]
		b.disabled = wlv >= max_lv
		UITheme.style_button(b)
		b.pressed.connect(func():
			var res := castle_engine.sharpen_weapon(sid)
			if res.get("ok", false):
				AudioManager.play_sfx("sfx_anvil_hammer")
				_open_blacksmith()
			else:
				AudioManager.play_sfx("sfx_error")
				_body.add_child(UITheme.make_label(str(res.get("reason", "Cannot sharpen")), 14, UITheme.HP_DANGER))
		)
		_body.add_child(b)


func _open_rune_master() -> void:
	_clear()
	_title.text = "Seraphina's Rune Sanctuary"
	_body.add_child(UITheme.make_label("Attach Elemental, True & Combat Runes to unlocked Head / Hand slots.", 15))
	var available_runes := ["rune_fire", "rune_water", "rune_lightning", "rune_earth", "rune_wind", "rune_light", "rune_double_beat", "rune_fury", "rune_shield", "rune_gale", "rune_drain", "rune_resurrection"]
	for sid in GameState.get_active_party_ids():
		var sdef: Dictionary = DataRegistry.stars.get(sid, {})
		var st: Dictionary = GameState.roster_state[sid]
		_body.add_child(UITheme.make_label("%s — Runes: %s" % [sdef.get("name", sid), JSON.stringify(st.get("runes", {}))], 15, UITheme.TEXT_GOLD))
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		for rid in available_runes:
			if not DataRegistry.runes.has(rid):
				continue
			var b := Button.new()
			b.text = DataRegistry.runes[rid].get("name", rid)
			UITheme.style_button(b)
			b.pressed.connect(func():
				var res := castle_engine.attach_rune(sid, "left_hand", rid)
				if not res.get("ok", false):
					res = castle_engine.attach_rune(sid, "head", rid)
				if res.get("ok", false):
					AudioManager.play_sfx("sfx_rune_cast")
					_open_rune_master()
				else:
					AudioManager.play_sfx("sfx_error")
			)
			grid.add_child(b)
		_body.add_child(grid)


func _open_detective() -> void:
	_clear()
	_title.text = "Nyx's Investigation Desk — Missing Stars of Destiny"
	var hints := castle_engine.get_detective_hints(14)
	if hints.is_empty():
		_body.add_child(UITheme.make_label("★ All 108 Stars of Destiny have rallied beneath The Ashen Banner! ★", 18, UITheme.TEXT_GOLD))
		return
	for h in hints:
		var card := PanelContainer.new()
		UITheme.style_panel(card)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		card.add_child(hb)
		var pt := TextureRect.new()
		pt.custom_minimum_size = Vector2(52, 52)
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pt.texture = DataRegistry.get_portrait_texture(str(h["id"]))
		hb.add_child(pt)
		hb.add_child(UITheme.make_label("#%03d %s (%s) — %s\n\"%s\"" % [
			int(h["star_number"]), h["name"], h["constellation"], h["map_name"], h["hint"]
		], 14, UITheme.TEXT_CREAM))
		_body.add_child(card)


func _open_cooking() -> void:
	_clear()
	AudioManager.play_bgm("bgm_cooking_showdown", 0.35)
	_title.text = "Rowan's Iron Skillet Cooking Showdown! (Wins: %d)" % GameState.cooking_wins
	_body.add_child(UITheme.make_label("Select your 3-Course Menu (Appetizer + Main + Dessert) and face 3 Star Judges!", 15, UITheme.TEXT_GOLD))

	var apps: Array = []
	var mains: Array = []
	var desserts: Array = []
	for r in DataRegistry.cooking_recipes:
		var c := str(r.get("course", "main")).to_lower()
		if c == "appetizer":
			apps.append(r)
		elif c == "dessert":
			desserts.append(r)
		else:
			mains.append(r)
	if _cook_app == "" and apps.size() > 0:
		_cook_app = str(apps[0]["id"])
	if _cook_main == "" and mains.size() > 0:
		_cook_main = str(mains[0]["id"])
	if _cook_des == "" and desserts.size() > 0:
		_cook_des = str(desserts[0]["id"])

	_add_course_selector("1. Appetizer", apps, _cook_app, func(rid): _cook_app = rid; _open_cooking())
	_add_course_selector("2. Main Course", mains, _cook_main, func(rid): _cook_main = rid; _open_cooking())
	_add_course_selector("3. Dessert", desserts, _cook_des, func(rid): _cook_des = rid; _open_cooking())

	var cook_b := Button.new()
	cook_b.text = "🔥 FIRE THE SKILLETS — Present 3-Course Feast to Judges! 🔥"
	UITheme.style_button(cook_b, UITheme.BORDER_GOLD)
	cook_b.pressed.connect(func():
		AudioManager.play_sfx("sfx_cooking_sizzle")
		var res := castle_engine.run_cooking_showdown(_cook_app, _cook_main, _cook_des)
		AudioManager.play_sfx("sfx_judge_bell")
		_body.add_child(UITheme.make_label("%s! Score: You %d vs Rival %d (+%d Potch)" % [
			"CHEF VICTORY" if res["won"] else "CLOSE DEFEAT", int(res["player_score"]), int(res["rival_score"]), int(res["reward_potch"])
		], 18, UITheme.TEXT_GOLD if res["won"] else UITheme.HP_DANGER))
		for note in res["judge_notes"]:
			_body.add_child(UITheme.make_label("  • " + str(note), 14, UITheme.TEXT_CREAM))
	)
	_body.add_child(cook_b)


func _add_course_selector(label_txt: String, list: Array, selected_id: String, on_pick: Callable) -> void:
	_body.add_child(UITheme.make_label(label_txt, 15, UITheme.TEXT_GOLD))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 5)
	for r in list.slice(0, 6):
		var rid := str(r["id"])
		var b := Button.new()
		var mark := "★ " if rid == selected_id else ""
		b.text = "%s%s [%s]" % [mark, r.get("name", rid), str(r.get("flavor", "savory")).capitalize()]
		UITheme.style_button(b, UITheme.BORDER_GOLD if rid == selected_id else UITheme.BORDER_CRIMSON)
		b.pressed.connect(func(): on_pick.call(rid))
		grid.add_child(b)
	_body.add_child(grid)


func _open_dice() -> void:
	_clear()
	AudioManager.play_bgm("bgm_tavern_dice", 0.35)
	_title.text = "Dante's Crown-Dice Tavern (Chinchirorin)  •  %d Potch" % GameState.potch
	_body.add_child(UITheme.make_label("Classic 3-Dice Tavern Rules: Triples (3x), 4-5-6 Crown Run (2x), Paired Point beats lower point, 1-2-3 loses 2x!", 14, UITheme.TEXT_MUTED))
	var faces := ["", "⚀", "⚁", "⚂", "⚃", "⚄", "⚅"]
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	for wager in [100, 500, 1500, 5000]:
		var b := Button.new()
		b.text = "Wager %d Potch" % wager
		UITheme.style_button(b)
		var w: int = wager
		b.pressed.connect(func():
			AudioManager.play_sfx("sfx_dice_roll")
			var res := castle_engine.play_crown_dice(w)
			_title.text = "Dante's Crown-Dice Tavern  •  %d Potch" % GameState.potch
			if res.get("ok", false):
				var pd: Array = res["player"]["dice"]
				var dd: Array = res["dealer"]["dice"]
				var p_str := "%s%s%s" % [faces[pd[0]], faces[pd[1]], faces[pd[2]]]
				var d_str := "%s%s%s" % [faces[dd[0]], faces[dd[1]], faces[dd[2]]]
				_body.add_child(UITheme.make_label("You %s vs Dante %s — %s" % [p_str, d_str, res["summary"]], 16, UITheme.TEXT_GOLD))
			else:
				_body.add_child(UITheme.make_label(str(res.get("reason", "Cannot wager")), 15, UITheme.HP_DANGER))
		)
		hb.add_child(b)
	_body.add_child(hb)


func _open_bathhouse() -> void:
	_clear()
	_title.text = "Master Orlov's Cedar Hot Springs Bathhouse"
	GameState.heal_party_full()
	AudioManager.play_sfx("sfx_magic_water")
	_body.add_child(UITheme.make_label("Steam curls across warm river-heated cedar tubs. Your party's exhaustion melts away (Full HP & Rune Charges restored!).", 16, UITheme.TEXT_CREAM))
	for i in range(1, 11):
		var bid := "banter_bathhouse_%02d" % i
		if DataRegistry.dialogues.has(bid):
			var sc: Dictionary = DataRegistry.dialogues[bid]
			var b := Button.new()
			b.text = "♨ Listen In: %s" % sc.get("title", bid)
			UITheme.style_button(b)
			b.pressed.connect(func():
				_clear()
				_body.add_child(UITheme.make_label(str(sc.get("title", "")), 20, UITheme.TEXT_GOLD))
				for ln in sc.get("lines", []):
					_body.add_child(UITheme.make_label("%s: \"%s\"" % [ln.get("speaker", ""), ln.get("text", "")], 15, UITheme.TEXT_CREAM))
				var bk := Button.new()
				bk.text = "← Back to Bathhouse"
				UITheme.style_button(bk)
				bk.pressed.connect(_open_bathhouse)
				_body.add_child(bk)
			)
			_body.add_child(b)


func _open_gallery() -> void:
	_clear()
	_title.text = "Fortress Alabaster Library — Illustrated CG Gallery & Bestiary"
	_body.add_child(UITheme.make_label("Key Story Paintings (Nano Banana 3) & Defeated Bosses (%d / 20):" % GameState.defeated_bosses.size(), 15, UITheme.TEXT_GOLD))
	var cgs := ["cg_title_banner", "cg_red_lantern_leap", "cg_twin_seals", "cg_raising_banner", "cg_night_raid_vanguard", "cg_soren_coronation", "cg_siege_ironcrown", "cg_final_duel", "cg_world_map", "cg_ending_true_108"]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for cid in cgs:
		var tex := DataRegistry.get_cg_texture(cid)
		if tex == null:
			continue
		var vb := VBoxContainer.new()
		var tr := TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2(420, 236)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		vb.add_child(tr)
		vb.add_child(UITheme.make_label(cid.replace("cg_", "").replace("_", " ").capitalize(), 14, UITheme.TEXT_GOLD))
		grid.add_child(vb)
	_body.add_child(grid)


func _open_shop(shop_id: String) -> void:
	_clear()
	var sh: Dictionary = DataRegistry.shops.get(shop_id, {})
	if sh.is_empty() and DataRegistry.shops.size() > 0:
		sh = DataRegistry.shops.values()[0]
	_title.text = "%s  •  %d Potch" % [sh.get("name", "Merchant Stall"), GameState.potch]
	var entries: Array = sh.get("inventory", sh.get("stock", sh.get("items", [])))
	for entry in entries:
		var iid: String = ""
		var is_rune := false
		if typeof(entry) == TYPE_DICTIONARY:
			if int(entry.get("min_castle_tier", 0)) > GameState.castle_tier and GameState.castle_tier > 0:
				continue
			if entry.has("rune_id") and str(entry["rune_id"]) != "":
				iid = str(entry["rune_id"])
				is_rune = true
			else:
				iid = str(entry.get("item_id", ""))
		else:
			iid = str(entry)
		if iid == "":
			continue
		var data_obj: Dictionary = DataRegistry.runes.get(iid, {}) if is_rune else DataRegistry.items.get(iid, {})
		var price := int(data_obj.get("buy_price", data_obj.get("price", 150)))
		var b := Button.new()
		b.text = "Buy %s — %d Potch (%s)" % [data_obj.get("name", iid), price, data_obj.get("description", data_obj.get("desc", ""))]
		UITheme.style_button(b)
		var buy_id: String = iid
		var buy_price: int = price
		b.pressed.connect(func():
			if GameState.add_potch(-buy_price):
				GameState.add_item(buy_id, 1)
				AudioManager.play_sfx("sfx_coin")
				_open_shop(shop_id)
			else:
				AudioManager.play_sfx("sfx_error")
		)
		_body.add_child(b)


func _open_tablet() -> void:
	_clear()
	_title.text = "Stone Tablet of the 108 Stars (%d / 108)" % GameState.get_star_count()
	for s in DataRegistry.stars_ordered:
		var rec := GameState.recruited_stars.has(s["id"])
		_body.add_child(UITheme.make_label("#%03d %s — %s (%s)" % [
			int(s["star_number"]), s["constellation"], s["name"] if rec else "?????", s.get("castle_role", "")
		], 14, UITheme.TEXT_GOLD if rec else UITheme.TEXT_MUTED))


func _open_war_room() -> void:
	_clear()
	_title.text = "Elena's War Council — All 8 Tactical Army Campaigns"
	_body.add_child(UITheme.make_label("Command Orenthia's coalition across 8 major grid-based War Battles:", 15))
	for wid in DataRegistry.war_battles.keys():
		var wb: Dictionary = DataRegistry.war_battles[wid]
		var b := Button.new()
		var done_tag := " [VICTORY]" if GameState.completed_wars.has(wid) else ""
		b.text = "%s%s — %s" % [wb.get("name", wb.get("title", wid)), done_tag, wb.get("subtitle", wb.get("objective", ""))]
		UITheme.style_button(b)
		b.pressed.connect(func():
			_close()
			SceneRouter.goto_war_battle(wid, GameState.current_map)
		)
		_body.add_child(b)


func _open_arena() -> void:
	_clear()
	_title.text = "Garrick's Training Yard — 1v1 Duel Sparring & Superboss Trials"
	_body.add_child(UITheme.make_label("Test your 6-member squad, 18-hero Night Raid teams, and 1v1 Duel reflexes!", 15, UITheme.TEXT_GOLD))

	var b_raid := Button.new()
	b_raid.text = "⚔ Challenge 3-Party (18-Hero) Night Raid: Prince Malakor's Iron Vanguard"
	UITheme.style_button(b_raid, UITheme.BORDER_CRIMSON)
	b_raid.pressed.connect(func():
		_close()
		SceneRouter.goto_raid_battle({"return_map": GameState.current_map, "boss_ids": ["boss_malakor_vanguard"]})
	)
	_body.add_child(b_raid)

	var b_dragon := Button.new()
	b_dragon.text = "🐉 Superboss Trial (Lv.60): Ashen Sky Dragon (38,000 HP)"
	UITheme.style_button(b_dragon, UITheme.BORDER_CRIMSON)
	b_dragon.pressed.connect(func():
		_close()
		SceneRouter.goto_battle({
			"enemies": ["boss_covenant_dragon"],
			"is_boss": true,
			"return_map": GameState.current_map,
			"backdrop": "bg_vault_of_covenants",
			"bgm": "bgm_final_boss",
		})
	)
	_body.add_child(b_dragon)

	_body.add_child(UITheme.make_label("1v1 Tactical Duel Sparring:", 16, UITheme.TEXT_GOLD))
	for did in ["duel_01", "duel_02", "duel_03", "duel_04", "duel_05", "duel_06", "duel_07"]:
		if not DataRegistry.duels.has(did):
			continue
		var dd: Dictionary = DataRegistry.duels[did]
		var tag := " [WON]" if GameState.completed_duels.has(did) else ""
		var bd := Button.new()
		bd.text = "Duel: %s vs. %s%s" % [dd.get("title", did), dd.get("opponent_name", ""), tag]
		UITheme.style_button(bd)
		var target_did: String = did
		bd.pressed.connect(func():
			_close()
			SceneRouter.goto_duel(target_did, GameState.current_map)
		)
		_body.add_child(bd)
