class_name CastleFacilityUI
extends CanvasLayer
## Interactive Overlays for Fortress Alabaster & Town Facilities: Inn, Shop, Blacksmith Lv 1-16, Rune Master, Detective Nyx, Cooking Showdown, Crown-Dice, Tablet of 108 Stars.

signal closed()

var castle_engine := CastleEngine.new()
var _title: Label
var _body: VBoxContainer


func _ready() -> void:
	layer = 45
	_build_ui()
	visible = false


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.02, 0.05, 0.78)
	add_child(bg)

	var frame := PanelContainer.new()
	UITheme.style_panel(frame)
	frame.set_anchors_preset(Control.PRESET_CENTER)
	frame.offset_left = -460
	frame.offset_right = 460
	frame.offset_top = -290
	frame.offset_bottom = 290
	add_child(frame)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	frame.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	_title = UITheme.make_label("Facility", 24, UITheme.TEXT_GOLD)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)

	var close_b := Button.new()
	close_b.text = "Close"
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
		"shop": _open_shop(str(meta.get("shop_id", "")))
		"tablet": _open_tablet()
		"war_room": _open_war_room()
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


func _open_blacksmith() -> void:
	_title.text = "Torin's Forge — Weapon Sharpening Lv 1-16  •  %d Potch" % GameState.potch
	for sid in GameState.get_active_party_ids():
		var sdef: Dictionary = DataRegistry.stars.get(sid, {})
		var st: Dictionary = GameState.roster_state[sid]
		var wlv := int(st.get("weapon_level", 1))
		var cost := castle_engine.get_sharpen_cost(wlv)
		var b := Button.new()
		b.text = "%s — %s Lv.%d → Lv.%d (%d Potch)" % [sdef.get("name", sid), sdef.get("weapon_name", "Weapon"), wlv, wlv + 1, cost]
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
	_title.text = "Seraphina's Rune Sanctuary"
	_body.add_child(UITheme.make_label("Attach Elemental & Combat Runes to your active party's unlocked Head / Hand slots.", 15))
	var available_runes := ["rune_fire", "rune_water", "rune_lightning", "rune_earth", "rune_wind", "rune_double_beat", "rune_fury", "rune_shield"]
	for sid in GameState.get_active_party_ids():
		var sdef: Dictionary = DataRegistry.stars.get(sid, {})
		var st: Dictionary = GameState.roster_state[sid]
		_body.add_child(UITheme.make_label("%s — Current Runes: %s" % [sdef.get("name", sid), JSON.stringify(st.get("runes", {}))], 15, UITheme.TEXT_GOLD))
		var hb := HBoxContainer.new()
		for rid in available_runes.slice(0, 4):
			var b := Button.new()
			b.text = DataRegistry.runes.get(rid, {}).get("name", rid)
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
			hb.add_child(b)
		_body.add_child(hb)


func _open_detective() -> void:
	_title.text = "Nyx's Investigation Desk — Missing Stars of Destiny"
	var hints := castle_engine.get_detective_hints(12)
	if hints.is_empty():
		_body.add_child(UITheme.make_label("All 108 Stars of Destiny have rallied beneath The Ashen Banner!", 18, UITheme.TEXT_GOLD))
		return
	for h in hints:
		_body.add_child(UITheme.make_label("★ #%03d %s (%s) — Rumored near %s:\n   \"%s\"" % [
			int(h["star_number"]), h["name"], h["constellation"], h["map_name"], h["hint"]
		], 15, UITheme.TEXT_CREAM))


func _open_cooking() -> void:
	AudioManager.play_bgm("bgm_cooking_showdown", 0.35)
	_title.text = "Rowan's Iron Skillet Cooking Showdown! (Wins: %d)" % GameState.cooking_wins
	_body.add_child(UITheme.make_label("Choose a 3-course menu to impress 3 random Fortress Alabaster Star Judges!", 15))
	var recs := DataRegistry.cooking_recipes
	var app := str(recs[0].get("id", "rec_01")) if recs.size() > 0 else "rec_01"
	var mn := str(recs[min(1, recs.size() - 1)].get("id", "rec_02")) if recs.size() > 1 else "rec_02"
	var des := str(recs[min(2, recs.size() - 1)].get("id", "rec_03")) if recs.size() > 2 else "rec_03"
	var b := Button.new()
	b.text = "Cook 3-Course Feast & Face the Judges!"
	UITheme.style_button(b)
	b.pressed.connect(func():
		AudioManager.play_sfx("sfx_cooking_sizzle")
		var res := castle_engine.run_cooking_showdown(app, mn, des)
		AudioManager.play_sfx("sfx_judge_bell")
		_body.add_child(UITheme.make_label("%s! Score: You %d vs Rival %d (+%d Potch)" % [
			"CHEF VICTORY" if res["won"] else "CLOSE DEFEAT", int(res["player_score"]), int(res["rival_score"]), int(res["reward_potch"])
		], 17, UITheme.TEXT_GOLD if res["won"] else UITheme.HP_DANGER))
		for note in res["judge_notes"]:
			_body.add_child(UITheme.make_label("  • " + str(note), 14, UITheme.TEXT_CREAM))
	)
	_body.add_child(b)


func _open_dice() -> void:
	AudioManager.play_bgm("bgm_tavern_dice", 0.35)
	_title.text = "Dante's Crown-Dice Tavern (Chinchirorin)  •  %d Potch" % GameState.potch
	var hb := HBoxContainer.new()
	for wager in [100, 500, 1500, 5000]:
		var b := Button.new()
		b.text = "Wager %d Potch" % wager
		UITheme.style_button(b)
		var w: int = wager
		b.pressed.connect(func():
			AudioManager.play_sfx("sfx_dice_roll")
			var res := castle_engine.play_crown_dice(w)
			_title.text = "Dante's Crown-Dice Tavern  •  %d Potch" % GameState.potch
			_body.add_child(UITheme.make_label(str(res.get("summary", res.get("reason", ""))), 15, UITheme.TEXT_GOLD))
		)
		hb.add_child(b)
	_body.add_child(hb)


func _open_shop(shop_id: String) -> void:
	var sh: Dictionary = DataRegistry.shops.get(shop_id, {})
	if sh.is_empty() and DataRegistry.shops.size() > 0:
		sh = DataRegistry.shops.values()[0]
	_title.text = "%s  •  %d Potch" % [sh.get("name", "Merchant Stall"), GameState.potch]
	for iid in sh.get("stock", []):
		var it: Dictionary = DataRegistry.items.get(str(iid), {})
		var price := int(it.get("price", 100))
		var b := Button.new()
		b.text = "Buy %s — %d Potch (%s)" % [it.get("name", iid), price, it.get("desc", "")]
		UITheme.style_button(b)
		b.pressed.connect(func():
			if GameState.add_potch(-price):
				GameState.add_item(str(iid), 1)
				AudioManager.play_sfx("sfx_coin")
				_open_shop(shop_id)
			else:
				AudioManager.play_sfx("sfx_error")
		)
		_body.add_child(b)


func _open_tablet() -> void:
	_title.text = "Stone Tablet of the 108 Stars (%d / 108)" % GameState.get_star_count()
	for s in DataRegistry.stars_ordered:
		var rec := GameState.recruited_stars.has(s["id"])
		_body.add_child(UITheme.make_label("#%03d %s — %s" % [
			int(s["star_number"]), s["constellation"], s["name"] if rec else "?????"
		], 14, UITheme.TEXT_GOLD if rec else UITheme.TEXT_MUTED))


func _open_war_room() -> void:
	_title.text = "Elena's War Council — Campaign Status & Skirmishes"
	_body.add_child(UITheme.make_label("Review active Tactical Army Battles and replay unlocked war campaigns:", 15))
	for wid in DataRegistry.war_battles.keys():
		var wb: Dictionary = DataRegistry.war_battles[wid]
		var b := Button.new()
		var done_tag := " [WON]" if GameState.completed_wars.has(wid) else ""
		b.text = "%s%s — %s" % [wb.get("title", wid), done_tag, wb.get("objective", "")]
		UITheme.style_button(b)
		b.pressed.connect(func():
			_close()
			SceneRouter.goto_war_battle(wid, GameState.current_map)
		)
		_body.add_child(b)
