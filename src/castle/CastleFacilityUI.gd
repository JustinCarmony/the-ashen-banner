class_name CastleFacilityUI
extends CanvasLayer
## Interactive Overlays for Fortress Alabaster & Town Facilities:
## Inn, Shop, Regional Trade Post, Blacksmith Lv 1-16, Rune Master, Detective Nyx, Cooking Showdown, Crown-Dice, Bathhouse, Castle Library (CG Gallery, 78-Entry Bestiary, World Codex, 18 Companion Bonds, 40-Track Music Hall), War Room, Tablet of 108 Stars.

signal closed()
signal campfire_scene_requested(scene_id: String)

const CHAPTER_CAMPFIRE_SCENES: Dictionary = {
	"ch00_prologue": "dlg_ch00_prologue_campfire",
	"ch01_willow_pact": "dlg_ch01_willow_pact_campfire",
	"ch02_sunken_seals": "dlg_ch02_sunken_seals_campfire",
	"ch03_sunhaven_betrayal": "dlg_ch03_sunhaven_betrayal_campfire",
	"ch04_the_ashen_banner": "dlg_ch04_the_ashen_banner_campfire",
	"ch05_senate_of_vipers": "dlg_ch05_senate_of_vipers_campfire",
	"ch06_mist_of_mirefen": "dlg_ch06_mist_of_mirefen_campfire",
	"ch07_bell_of_highspire": "dlg_ch07_bell_of_highspire_campfire",
	"ch08_iron_and_ember": "dlg_ch08_iron_and_ember_campfire",
	"ch09_crown_of_blood": "dlg_ch09_crown_of_blood_campfire",
	"ch10_scourge_of_malakor": "dlg_ch10_campfire_council",
	"ch16_eve_of_ironcrown": "dlg_ch16_stargazers_vigil",
}

const FOUNDING_MEMORY_IDS: Array[String] = [
	"recruit_kaelen",
	"recruit_liora",
]

var castle_engine: CastleEngine = CastleEngine.new()
var _title: Label
var _body: VBoxContainer
var _cook_app: String = ""
var _cook_main: String = ""
var _cook_des: String = ""
var _library_tab: String = "cg"
var _bestiary_filter: String = "all"
var _music_filter: String = "all"
var _audio_manifest_tracks: Array[Dictionary] = []
var _audio_manifest_loaded: bool = false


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
		"bestiary": _open_gallery("bestiary")
		"music_hall": _open_gallery("music")
		"trade", "trade_post": _open_trade_post()
		"shop": _open_shop(str(meta.get("shop_id", "")))
		"tablet": _open_tablet()
		"war_room": _open_war_room()
		"arena": _open_arena()
		_: _open_inn()


func _open_inn() -> void:
	_clear()
	_title.text = "Inn & Rest Quarters  •  %d Potch" % GameState.potch
	_body.add_child(UITheme.make_label("Rest to restore all allies' HP and 4-tier Rune Spell charges, and autosave your chronicle.", 16))
	var cur_cf: String = _get_current_chapter_campfire_id()
	var has_unplayed_cf: bool = cur_cf != "" and not GameState.has_flag("played_scene_" + cur_cf)
	var b: Button = Button.new()
	b.text = "Rest & Full Heal (Free at Fortress Alabaster / 50 Potch elsewhere)" + ("  •  🔥 Chapter Hearthside Talk Ready!" if has_unplayed_cf else "")
	UITheme.style_button(b, UITheme.BORDER_GOLD if has_unplayed_cf else UITheme.BORDER_CRIMSON)
	b.pressed.connect(func() -> void:
		var cost: int = 0 if GameState.current_map.begins_with("fortress_") else 50
		if GameState.add_potch(-cost):
			GameState.heal_party_full()
			SaveManager.save_game(0)
			AudioManager.play_sfx("sfx_magic_heal")
			var cf_id: String = _get_current_chapter_campfire_id()
			if cf_id != "" and not GameState.has_flag("played_scene_" + cf_id) and DataRegistry.dialogues.has(cf_id):
				visible = false
				campfire_scene_requested.emit(cf_id)
				return
			_title.text = "Inn & Rest Quarters  •  %d Potch" % GameState.potch
			_body.add_child(UITheme.make_label("✓ All allies restored to peak strength! Chronicle autosaved.", 16, UITheme.HP_GREEN))
	)
	_body.add_child(b)

	if cur_cf != "" and DataRegistry.dialogues.has(cur_cf):
		var sc_cf: Dictionary = DataRegistry.dialogues[cur_cf]
		var b_cf: Button = Button.new()
		var cf_tag: String = "NEW! " if not GameState.has_flag("played_scene_" + cur_cf) else "Replay: "
		b_cf.text = "🔥 Hearthside Talk (%s%s)" % [cf_tag, str(sc_cf.get("title", cur_cf))]
		UITheme.style_button(b_cf, UITheme.BORDER_GOLD)
		var target_cf: String = cur_cf
		b_cf.pressed.connect(func() -> void:
			visible = false
			campfire_scene_requested.emit(target_cf)
		)
		_body.add_child(b_cf)

	var b_memories: Button = Button.new()
	b_memories.text = "🔥 Hearthside Chronicle — Replay Unlocked Campfires & Vigils"
	UITheme.style_button(b_memories)
	b_memories.pressed.connect(_open_hearthside_archive)
	_body.add_child(b_memories)

	var b_trade: Button = Button.new()
	b_trade.text = "⚖ Regional Trade Post — Live Buy-Low / Sell-High Caravan Exchange"
	UITheme.style_button(b_trade, UITheme.BORDER_GOLD)
	b_trade.pressed.connect(_open_trade_post)
	_body.add_child(b_trade)

	if GameState.current_map.begins_with("fortress_"):
		var b_bath: Button = Button.new()
		b_bath.text = "Visit Master Orlov's Cedar Bathhouse"
		UITheme.style_button(b_bath)
		b_bath.pressed.connect(_open_bathhouse)
		_body.add_child(b_bath)
		var b_arena: Button = Button.new()
		b_arena.text = "Visit Garrick's Training Yard — Duel Arena & Superboss Trials"
		UITheme.style_button(b_arena, UITheme.BORDER_GOLD)
		b_arena.pressed.connect(_open_arena)
		_body.add_child(b_arena)
		var b_gal: Button = Button.new()
		b_gal.text = "Visit Castle Library — CG Gallery, Bestiary (78), Codex, Bonds & Music Hall"
		UITheme.style_button(b_gal)
		b_gal.pressed.connect(func() -> void: _open_gallery("cg"))
		_body.add_child(b_gal)


func _get_current_chapter_campfire_id() -> String:
	var cf_id: String = str(CHAPTER_CAMPFIRE_SCENES.get(GameState.current_chapter, ""))
	if cf_id != "" and DataRegistry.dialogues.has(cf_id):
		return cf_id
	return ""


func _is_campfire_scene_unlocked(chapter_id: String, scene_id: String) -> bool:
	if GameState.has_flag("played_scene_" + scene_id) or GameState.has_flag("ng_plus_unlocked"):
		return true
	var cur_ch: Dictionary = QuestGraphEngine.get_current_chapter_data()
	var req_ch: Dictionary = DataRegistry.chapters.get(chapter_id, {})
	return int(cur_ch.get("chapter_number", 0)) >= int(req_ch.get("chapter_number", 0))


func _open_hearthside_archive() -> void:
	_clear()
	_title.text = "Hearthside Chronicle — Chapter Campfires & Vigils"
	var back_b: Button = Button.new()
	back_b.text = "← Back to Inn"
	UITheme.style_button(back_b)
	back_b.pressed.connect(_open_inn)
	_body.add_child(back_b)
	_body.add_child(UITheme.make_label("Quiet campfire talks, war councils, and vigils unlocked across your campaign:", 14, UITheme.TEXT_GOLD))

	for ch_id_v in CHAPTER_CAMPFIRE_SCENES.keys():
		var ch_id: String = str(ch_id_v)
		var cf_id: String = str(CHAPTER_CAMPFIRE_SCENES[ch_id])
		if not DataRegistry.dialogues.has(cf_id):
			continue
		var sc: Dictionary = DataRegistry.dialogues[cf_id]
		var ch_meta: Dictionary = DataRegistry.chapters.get(ch_id, {})
		var ch_num: int = int(ch_meta.get("chapter_number", 0))
		var unlocked: bool = _is_campfire_scene_unlocked(ch_id, cf_id)
		var viewed: bool = GameState.has_flag("played_scene_" + cf_id)
		var btn: Button = Button.new()
		var badge: String = " [VIEWED ✓]" if viewed else (" [READY]" if unlocked else " [Unlocks Ch.%d]" % ch_num)
		btn.text = "🔥 Ch.%02d — %s%s" % [ch_num, str(sc.get("title", cf_id)), badge]
		btn.disabled = not unlocked
		UITheme.style_button(btn, UITheme.BORDER_GOLD if unlocked else UITheme.BORDER_CRIMSON)
		var cap_cf: String = cf_id
		btn.pressed.connect(func() -> void:
			visible = false
			campfire_scene_requested.emit(cap_cf)
		)
		_body.add_child(btn)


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
	var rival: Dictionary = castle_engine.get_current_cooking_rival()
	_title.text = "Rowan's Iron Skillet Showdown! (Wins: %d / 6)" % GameState.cooking_wins
	var r_card := PanelContainer.new()
	UITheme.style_panel(r_card, UITheme.BORDER_CRIMSON)
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 3)
	r_card.add_child(rvb)
	rvb.add_child(UITheme.make_label("Rank %d Challenger: %s — %s (%d Potch Prize)" % [
		int(rival.get("rank", 1)), str(rival.get("name", "Rival Chef")), str(rival.get("title", "")), int(rival.get("reward_potch", 1000))
	], 16, UITheme.TEXT_GOLD))
	var r_taunt := UITheme.make_label("\"%s\"" % str(rival.get("intro_taunt", "Let's cook!")), 14, UITheme.TEXT_CREAM)
	r_taunt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rvb.add_child(r_taunt)
	_body.add_child(r_card)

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
		var title_tag: String = " • Title Earned: %s" % str(res.get("reward_title", "")) if str(res.get("reward_title", "")) != "" else ""
		_body.add_child(UITheme.make_label("%s vs %s! Score: You %d vs %d (+%d Potch)%s" % [
			"CHEF VICTORY" if res["won"] else "CLOSE DEFEAT", str(res.get("rival_name", "Rival")),
			int(res["player_score"]), int(res["rival_score"]), int(res["reward_potch"]), title_tag
		], 17, UITheme.TEXT_GOLD if res["won"] else UITheme.HP_DANGER))
		if str(res.get("rival_quote", "")) != "":
			var rq := UITheme.make_label("%s: \"%s\"" % [str(res.get("rival_name", "Rival")), str(res["rival_quote"])], 14, Color(0.95, 0.85, 0.72))
			rq.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_body.add_child(rq)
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


func _open_gallery(tab: String = "") -> void:
	if tab != "":
		_library_tab = tab
	_clear()
	_title.text = "Fortress Alabaster Library — Archives, Bestiary & Music Hall"

	var bond_scenes: Array[Dictionary] = _load_companion_bond_scenes()
	var tracks: Array[Dictionary] = _get_audio_manifest_tracks()
	var enemy_count: int = DataRegistry.enemies.size()
	var bond_count: int = maxi(18, bond_scenes.size()) if bond_scenes.is_empty() else bond_scenes.size()
	var track_count: int = maxi(40, tracks.size()) if tracks.is_empty() else tracks.size()

	var tab_bar: HBoxContainer = HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 6)
	var tabs: Array[Dictionary] = [
		{"id": "cg", "label": "CG Gallery"},
		{"id": "bestiary", "label": "Bestiary (%d)" % enemy_count},
		{"id": "codex", "label": "World Codex"},
		{"id": "bonds", "label": "Companion Bonds (%d)" % bond_count},
		{"id": "music", "label": "Music Hall (%d)" % track_count},
	]
	for t_info in tabs:
		var tid: String = str(t_info["id"])
		var btn: Button = Button.new()
		btn.text = str(t_info["label"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var is_active: bool = (_library_tab == tid)
		UITheme.style_button(btn, UITheme.BORDER_GOLD if is_active else UITheme.BORDER_CRIMSON)
		btn.add_theme_font_size_override("font_size", 14)
		var pick_tid: String = tid
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_page_turn")
			_open_gallery(pick_tid)
		)
		tab_bar.add_child(btn)
	_body.add_child(tab_bar)

	match _library_tab:
		"bestiary":
			_render_library_bestiary_tab()
		"codex":
			_render_library_codex_tab()
		"bonds":
			_render_library_bonds_tab(bond_scenes)
		"music":
			_render_library_music_tab(tracks)
		_:
			_render_library_cg_tab()


func _render_library_cg_tab() -> void:
	_body.add_child(UITheme.make_label("Key Story Illustrations (Nano Banana 3) — Click any painting to inspect full-size.", 15, UITheme.TEXT_GOLD))
	var cgs: Array[Dictionary] = [
		{"id": "cg_title_banner", "title": "The Ashen Banner"},
		{"id": "cg_red_lantern_leap", "title": "Night of the Red Lanterns"},
		{"id": "cg_twin_seals", "title": "Awakening of the Twin Covenant Seals"},
		{"id": "cg_raising_banner", "title": "Raising the Ashen Banner"},
		{"id": "cg_night_raid_vanguard", "title": "Night Raid of the Iron Vanguard"},
		{"id": "cg_soren_coronation", "title": "Soren's Iron Coronation"},
		{"id": "cg_siege_ironcrown", "title": "The Siege of Ironcrown"},
		{"id": "cg_final_duel", "title": "The Final Oath at Willow Shrine"},
		{"id": "cg_world_map", "title": "Map of the Silver-Weir Basin"},
		{"id": "cg_ending_true_108", "title": "True Ending: Where 108 Stars Gather"},
		{"id": "cg_ending_normal", "title": "Ending: Dawn Over Orenthia"},
		{"id": "cg_ending_bad", "title": "Ending: The Burden Abandoned"},
	]
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for entry in cgs:
		var cid: String = str(entry["id"])
		var ctitle: String = str(entry["title"])
		var tex: Texture2D = DataRegistry.get_cg_texture(cid)
		if tex == null:
			continue
		var card: PanelContainer = PanelContainer.new()
		UITheme.style_panel(card, UITheme.BORDER_GOLD)
		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		card.add_child(vb)
		var tr: TextureRect = TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2(420, 236)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		vb.add_child(tr)
		var row: HBoxContainer = HBoxContainer.new()
		var lbl: Label = UITheme.make_label(ctitle, 14, UITheme.TEXT_GOLD)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)
		var view_b: Button = Button.new()
		view_b.text = "Inspect"
		UITheme.style_button(view_b)
		view_b.add_theme_font_size_override("font_size", 13)
		var target_cid: String = cid
		var target_title: String = ctitle
		view_b.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_page_turn")
			_open_cg_fullscreen(target_cid, target_title)
		)
		row.add_child(view_b)
		vb.add_child(row)
		grid.add_child(card)
	_body.add_child(grid)


func _open_cg_fullscreen(cg_id: String, cg_title: String) -> void:
	_clear()
	_title.text = "CG Gallery — %s" % cg_title
	var back_b: Button = Button.new()
	back_b.text = "← Back to CG Gallery"
	UITheme.style_button(back_b)
	back_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_open_gallery("cg")
	)
	_body.add_child(back_b)
	var tex: Texture2D = DataRegistry.get_cg_texture(cg_id)
	if tex != null:
		var tr: TextureRect = TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2(920, 500)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_body.add_child(tr)


func _is_enemy_defeated(enemy_id: String) -> bool:
	return GameState.defeated_bosses.has(enemy_id) or GameState.has_flag("defeated_enemy_" + enemy_id) or GameState.has_flag("bestiary_" + enemy_id)


func _render_library_bestiary_tab() -> void:
	var all_enemies: Array[Dictionary] = []
	var boss_total: int = 0
	var defeated_total: int = 0
	var defeated_bosses_cnt: int = 0
	for e_v in DataRegistry.enemies.values():
		if typeof(e_v) != TYPE_DICTIONARY:
			continue
		var ed: Dictionary = e_v
		all_enemies.append(ed)
		var eid: String = str(ed.get("id", ""))
		var is_b: bool = bool(ed.get("is_boss", false))
		var is_def: bool = _is_enemy_defeated(eid)
		if is_b:
			boss_total += 1
		if is_def:
			defeated_total += 1
			if is_b:
				defeated_bosses_cnt += 1

	all_enemies.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var act_a: int = int(a.get("act", 0))
		var act_b: int = int(b.get("act", 0))
		if act_a != act_b:
			return act_a < act_b
		var lv_a: int = int(a.get("level", 1))
		var lv_b: int = int(b.get("level", 1))
		if lv_a != lv_b:
			return lv_a < lv_b
		var ba: int = 1 if bool(a.get("is_boss", false)) else 0
		var bb: int = 1 if bool(b.get("is_boss", false)) else 0
		if ba != bb:
			return ba < bb
		return str(a.get("name", "")) < str(b.get("name", ""))
	)

	_body.add_child(UITheme.make_label(
		"Orenthian Bestiary (%d Entries)  •  Vanquished: %d  •  Bosses Defeated: %d / %d" % [
			all_enemies.size(), defeated_total, defeated_bosses_cnt, boss_total
		],
		15,
		UITheme.TEXT_GOLD
	))

	var fbar: HBoxContainer = HBoxContainer.new()
	fbar.add_theme_constant_override("separation", 6)
	var filters: Array[Dictionary] = [
		{"id": "all", "label": "All (%d)" % all_enemies.size()},
		{"id": "bosses", "label": "Bosses (%d)" % boss_total},
		{"id": "defeated", "label": "Defeated (%d)" % defeated_total},
		{"id": "act0_1", "label": "Act 0–1"},
		{"id": "act2", "label": "Act 2"},
		{"id": "act3_4", "label": "Act 3–4"},
	]
	for fi in filters:
		var fid: String = str(fi["id"])
		var fb: Button = Button.new()
		fb.text = str(fi["label"])
		UITheme.style_button(fb, UITheme.BORDER_GOLD if _bestiary_filter == fid else UITheme.BORDER_CRIMSON)
		fb.add_theme_font_size_override("font_size", 13)
		var pick_f: String = fid
		fb.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_cursor")
			_bestiary_filter = pick_f
			_open_gallery("bestiary")
		)
		fbar.add_child(fb)
	_body.add_child(fbar)

	var shown: int = 0
	for ed in all_enemies:
		var eid: String = str(ed.get("id", ""))
		var is_b: bool = bool(ed.get("is_boss", false))
		var act: int = int(ed.get("act", 0))
		var is_def: bool = _is_enemy_defeated(eid)
		if _bestiary_filter == "bosses" and not is_b:
			continue
		if _bestiary_filter == "defeated" and not is_def:
			continue
		if _bestiary_filter == "act0_1" and act > 1:
			continue
		if _bestiary_filter == "act2" and act != 2:
			continue
		if _bestiary_filter == "act3_4" and act < 3:
			continue

		shown += 1
		var card: PanelContainer = PanelContainer.new()
		var border_col: Color = UITheme.BORDER_GOLD if is_def else (UITheme.BORDER_CRIMSON if is_b else Color(0.36, 0.34, 0.44, 0.95))
		var bg_col: Color = Color(0.15, 0.13, 0.19, 0.96) if is_def else UITheme.BG_CARD
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(bg_col, border_col, 6, 2))

		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		card.add_child(hb)

		var sp_frame: PanelContainer = PanelContainer.new()
		sp_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.07, 0.06, 0.10, 0.95), border_col, 4, 1))
		sp_frame.custom_minimum_size = Vector2(76, 76)
		hb.add_child(sp_frame)

		var sp_tr: TextureRect = TextureRect.new()
		sp_tr.custom_minimum_size = Vector2(64, 64)
		sp_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sp_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sp_tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var sp_path: String = "res://assets/art/sprites/enemies/%s.png" % eid
		if ResourceLoader.exists(sp_path):
			sp_tr.texture = load(sp_path) as Texture2D
		sp_frame.add_child(sp_tr)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 3)
		hb.add_child(info)

		var boss_tag: String = "[BOSS] " if is_b else ""
		var def_tag: String = "  ★ VANQUISHED" if is_def else ""
		var head_col: Color = UITheme.TEXT_GOLD if is_def else (Color(1.0, 0.56, 0.48, 1.0) if is_b else UITheme.TEXT_CREAM)
		info.add_child(UITheme.make_label(
			"%s%s  —  Lv.%d  (Act %d)%s" % [boss_tag, str(ed.get("name", eid)), int(ed.get("level", 1)), act, def_tag],
			16,
			head_col
		))

		var st: Dictionary = ed.get("stats", {})
		info.add_child(UITheme.make_label(
			"HP %d  •  ATK %d  •  DEF %d  •  MAG %d  •  SPD %d   |   Rewards: %d XP, %d Potch" % [
				int(st.get("hp", 0)),
				int(st.get("atk", 0)),
				int(st.get("def", 0)),
				int(st.get("mag", 0)),
				int(st.get("spd", 0)),
				int(ed.get("xp", 0)),
				int(ed.get("potch", 0)),
			],
			13,
			UITheme.TEXT_CREAM
		))

		var weak_str: String = _join_elements(ed.get("weaknesses", []))
		var res_str: String = _join_elements(ed.get("resistances", []))
		var imm_str: String = _join_elements(ed.get("immunities", []))
		var elem_line: String = "Weak: %s   •   Resist: %s" % [weak_str, res_str]
		if imm_str != "None":
			elem_line += "   •   Immune: %s" % imm_str
		info.add_child(UITheme.make_label(elem_line, 12, Color(0.68, 0.86, 0.98, 1.0)))

		var desc_lbl: Label = UITheme.make_label(str(ed.get("description", "")), 13, UITheme.TEXT_MUTED)
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(desc_lbl)

		_body.add_child(card)

	if shown == 0:
		_body.add_child(UITheme.make_label("No bestiary entries match this filter yet. Defeat foes and bosses across Orenthia to highlight them here!", 15, UITheme.TEXT_MUTED))


func _join_elements(arr_v: Variant) -> String:
	if typeof(arr_v) != TYPE_ARRAY:
		return "None"
	var arr: Array = arr_v
	if arr.is_empty():
		return "None"
	var parts: Array[String] = []
	for item_v in arr:
		parts.append(str(item_v).capitalize())
	return ", ".join(parts)


func _render_library_codex_tab() -> void:
	var star_cnt: int = GameState.get_star_count()
	var tier_num: int = clampi(maxi(1, GameState.castle_tier), 1, 4)
	var tier_info: Dictionary = castle_engine.get_current_tier_info()
	var tier_name: String = str(tier_info.get("name", "Fortress Alabaster"))
	var cur_act: int = int(QuestGraphEngine.get_current_chapter_data().get("act", 0))
	_body.add_child(UITheme.make_label(
		"Julian Quill's Historical Archives (%d Scrolls)  •  Fortress Tier %d (%s)  •  %d / 108 Stars" % [
			DataRegistry.world_codex.size(), tier_num, tier_name, star_cnt
		],
		15, UITheme.TEXT_GOLD
	))

	var entries: Array = DataRegistry.world_codex
	if entries.is_empty():
		_body.add_child(UITheme.make_label("Archive scrolls are being catalogued.", 14, UITheme.TEXT_MUTED))
		return
	for e_v in entries:
		var e: Dictionary = e_v
		var req_act: int = int(e.get("unlock_act", 0))
		var unlocked: bool = cur_act >= req_act or GameState.recruited_stars.has("julian_quill") or GameState.has_flag("ng_plus_unlocked")
		var card: PanelContainer = PanelContainer.new()
		UITheme.style_panel(card, UITheme.BORDER_GOLD if unlocked else Color(0.35, 0.33, 0.42, 0.9))
		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 5)
		card.add_child(vb)
		var tag: String = "" if unlocked else " [Unlocks Act %d or Recruit Historian Julian Quill]" % req_act
		vb.add_child(UITheme.make_label("%s%s" % [str(e.get("title", "Scroll")), tag], 17, UITheme.TEXT_GOLD if unlocked else UITheme.TEXT_MUTED))
		vb.add_child(UITheme.make_label("Category: %s  •  Author: %s" % [str(e.get("category", "History")).capitalize(), str(e.get("author", "Julian Quill"))], 12, Color(0.68, 0.86, 0.98, 1.0)))
		var body_lbl: Label = UITheme.make_label(str(e.get("body", "")) if unlocked else "Sealed in the Fortress Alabaster stacks until the campaign reaches Act %d." % req_act, 14, UITheme.TEXT_CREAM if unlocked else UITheme.TEXT_MUTED)
		body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(body_lbl)
		_body.add_child(card)


func _load_companion_bond_scenes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen: Dictionary = {}
	var bond_path: String = "res://data/dialogue/bonds/core_18_bonds.json"
	if FileAccess.file_exists(bond_path):
		var raw_txt: String = FileAccess.get_file_as_string(bond_path)
		if not raw_txt.is_empty():
			var parsed: Variant = JSON.parse_string(raw_txt)
			var raw_list: Array = []
			if typeof(parsed) == TYPE_ARRAY:
				raw_list = parsed
			elif typeof(parsed) == TYPE_DICTIONARY:
				var pdict: Dictionary = parsed
				var list_v: Variant = pdict.get("scenes", pdict.get("bonds", pdict.get("dialogues", [])))
				if typeof(list_v) == TYPE_ARRAY:
					raw_list = list_v
				elif typeof(list_v) == TYPE_DICTIONARY:
					var ldict: Dictionary = list_v
					for k_v in ldict.keys():
						var item_v: Variant = ldict[k_v]
						if typeof(item_v) == TYPE_DICTIONARY:
							var sc: Dictionary = (item_v as Dictionary).duplicate(true)
							if not sc.has("id"):
								sc["id"] = str(k_v)
							raw_list.append(sc)
			for sc_v in raw_list:
				if typeof(sc_v) == TYPE_DICTIONARY:
					var sc: Dictionary = sc_v
					var sid: String = str(sc.get("id", "bond_%02d" % (out.size() + 1)))
					if not seen.has(sid):
						seen[sid] = true
						out.append(sc)

	# Also pick up any bond scenes loaded into DataRegistry.dialogues
	for dlg_id_v in DataRegistry.dialogues.keys():
		var dlg_id: String = str(dlg_id_v)
		if seen.has(dlg_id):
			continue
		var sc_v: Variant = DataRegistry.dialogues[dlg_id]
		if typeof(sc_v) != TYPE_DICTIONARY:
			continue
		var sc: Dictionary = sc_v
		var cat: String = str(sc.get("category", "")).to_lower()
		if dlg_id.begins_with("bond_") or dlg_id.begins_with("h2h_") or cat in ["bond", "bonds", "heart_to_heart", "companion_bond"]:
			seen[dlg_id] = true
			out.append(sc)

	return out


func _get_bond_required_stars(sc: Dictionary) -> Array[String]:
	var req: Array[String] = []
	var seen: Dictionary = {}
	for key_name in ["required_stars", "stars", "participants", "character_ids"]:
		var arr_v: Variant = sc.get(key_name, [])
		if typeof(arr_v) == TYPE_ARRAY:
			for s_v in (arr_v as Array):
				var sid: String = str(s_v)
				if sid != "" and not seen.has(sid):
					seen[sid] = true
					req.append(sid)
	for single_key in ["star_id", "companion_id", "character_id"]:
		var sid: String = str(sc.get(single_key, ""))
		if sid != "" and not seen.has(sid):
			seen[sid] = true
			req.append(sid)
	return req


func _is_bond_unlocked(sc: Dictionary) -> bool:
	var bid: String = str(sc.get("id", ""))
	if bid != "" and (GameState.has_flag("played_bond_" + bid) or GameState.has_flag("played_scene_" + bid) or GameState.has_flag("unlocked_" + bid)):
		return true
	var min_tier: int = int(sc.get("min_castle_tier", 0))
	if min_tier > 1 and GameState.castle_tier < min_tier:
		return false
	var req_stars: Array[String] = _get_bond_required_stars(sc)
	for sid in req_stars:
		if not GameState.recruited_stars.has(sid):
			return false
	return true


func _render_library_bonds_tab(bond_scenes: Array[Dictionary]) -> void:
	# Founding Star Memories (Origin recruitment oaths of Kaelen & Liora)
	_body.add_child(UITheme.make_label(
		"Founding Star Memories — Origin Oaths of The Ashen Banner (2 Scenes)",
		16,
		UITheme.TEXT_GOLD
	))
	for f_idx in range(FOUNDING_MEMORY_IDS.size()):
		var fid: String = FOUNDING_MEMORY_IDS[f_idx]
		if not DataRegistry.dialogues.has(fid):
			continue
		var fsc: Dictionary = DataRegistry.dialogues[fid]
		var star_id: String = str(fsc.get("star_id", "kaelen" if fid == "recruit_kaelen" else "liora"))
		var sdef: Dictionary = DataRegistry.stars.get(star_id, {})
		var viewed_f: bool = GameState.has_flag("played_bond_" + fid) or GameState.has_flag("played_scene_" + fid)

		var fcard: PanelContainer = PanelContainer.new()
		UITheme.style_panel(fcard, UITheme.BORDER_GOLD)
		var fhb: HBoxContainer = HBoxContainer.new()
		fhb.add_theme_constant_override("separation", 12)
		fcard.add_child(fhb)

		var fpt: TextureRect = TextureRect.new()
		fpt.custom_minimum_size = Vector2(56, 56)
		fpt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fpt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fpt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		fpt.texture = DataRegistry.get_portrait_texture(star_id)
		fhb.add_child(fpt)

		var finfo: VBoxContainer = VBoxContainer.new()
		finfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		finfo.add_theme_constant_override("separation", 3)
		fhb.add_child(finfo)

		var ftag: String = "  [VIEWED ✓]" if viewed_f else "  [FOUNDING MEMORY]"
		finfo.add_child(UITheme.make_label("★ %s%s" % [str(fsc.get("title", fid)), ftag], 16, UITheme.TEXT_GOLD))
		finfo.add_child(UITheme.make_label(
			"Origin Oath: %s (%s) — Replay how the Twin Covenants first ignited The Ashen Banner." % [
				str(sdef.get("name", star_id.capitalize())),
				str(sdef.get("constellation", "Founding Star")),
			],
			13,
			UITheme.TEXT_CREAM
		))

		var fread_b: Button = Button.new()
		fread_b.text = "Replay Memory" if viewed_f else "Read Founding Memory"
		UITheme.style_button(fread_b, UITheme.BORDER_GOLD)
		fread_b.add_theme_font_size_override("font_size", 14)
		var cap_fsc: Dictionary = fsc
		fread_b.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_page_turn")
			_open_bond_reader(cap_fsc)
		)
		fhb.add_child(fread_b)
		_body.add_child(fcard)

	if bond_scenes.is_empty():
		_body.add_child(UITheme.make_label("Companion Heart-to-Heart Bonds (18 Scenes)", 16, UITheme.TEXT_GOLD))
		var empty_lbl: Label = UITheme.make_label(
			"Heart-to-Heart Bond archives (data/dialogue/bonds/core_18_bonds.json) will populate here automatically as you bond with Kaelen's 18 core companions across Fortress Alabaster.",
			14,
			UITheme.TEXT_MUTED
		)
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(empty_lbl)
	else:
		var unlocked_cnt: int = 0
		for sc in bond_scenes:
			if _is_bond_unlocked(sc):
				unlocked_cnt += 1
		_body.add_child(UITheme.make_label(
			"Companion Heart-to-Heart Bonds — %d / %d Unlocked  (Recruit companions to read & replay their quiet moments)" % [
				unlocked_cnt, bond_scenes.size()
			],
			15,
			UITheme.TEXT_GOLD
		))

		for i in range(bond_scenes.size()):
			var sc: Dictionary = bond_scenes[i]
			var bid: String = str(sc.get("id", "bond_%02d" % (i + 1)))
			var title: String = str(sc.get("title", bid.replace("_", " ").capitalize()))
			var req_stars: Array[String] = _get_bond_required_stars(sc)
			var unlocked: bool = _is_bond_unlocked(sc)
			var viewed: bool = GameState.has_flag("played_bond_" + bid) or GameState.has_flag("played_scene_" + bid)

			var card: PanelContainer = PanelContainer.new()
			UITheme.style_panel(card, UITheme.BORDER_GOLD if unlocked else Color(0.35, 0.33, 0.40, 0.9))
			var hb: HBoxContainer = HBoxContainer.new()
			hb.add_theme_constant_override("separation", 12)
			card.add_child(hb)

			var portrait_sid: String = req_stars[0] if not req_stars.is_empty() else "kaelen"
			var pt: TextureRect = TextureRect.new()
			pt.custom_minimum_size = Vector2(56, 56)
			pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			pt.texture = DataRegistry.get_portrait_texture(portrait_sid)
			hb.add_child(pt)

			var info: VBoxContainer = VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_theme_constant_override("separation", 3)
			hb.add_child(info)

			var status_txt: String = "  [★ BOND MAXED]" if GameState.has_flag("flag_" + bid + "_max") else ("  [VIEWED ✓]" if viewed else ("  [UNLOCKED]" if unlocked else "  [LOCKED]"))
			var status_col: Color = UITheme.TEXT_GOLD if unlocked else UITheme.TEXT_MUTED
			info.add_child(UITheme.make_label("#%02d  %s%s" % [i + 1, title, status_txt], 16, status_col))

			var star_names: Array[String] = []
			var missing_names: Array[String] = []
			for sid in req_stars:
				var sdef: Dictionary = DataRegistry.stars.get(sid, {})
				var nm: String = str(sdef.get("name", sid.capitalize()))
				star_names.append(nm)
				if not GameState.recruited_stars.has(sid):
					missing_names.append(nm)
			var wing_id: String = str(sc.get("wing", ""))
			var wing_txt: String = ("  •  Location: " + _map_display_name(wing_id)) if wing_id != "" else ""
			var sub_txt: String = "Featuring: %s%s" % [(", ".join(star_names) if not star_names.is_empty() else "Kaelen & Companions"), wing_txt]
			if not unlocked and not missing_names.is_empty():
				sub_txt += "  •  Recruit: %s" % ", ".join(missing_names)
			info.add_child(UITheme.make_label(sub_txt, 13, UITheme.TEXT_CREAM if unlocked else UITheme.TEXT_MUTED))

			var summary_txt: String = str(sc.get("summary", sc.get("subtitle", sc.get("description", ""))))
			if summary_txt != "":
				var slbl: Label = UITheme.make_label(summary_txt, 12, UITheme.TEXT_MUTED)
				slbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				info.add_child(slbl)

			var read_b: Button = Button.new()
			read_b.text = "Replay Scene" if viewed else ("Read Bond" if unlocked else "Locked")
			read_b.disabled = not unlocked
			UITheme.style_button(read_b, UITheme.BORDER_GOLD if unlocked else UITheme.BORDER_CRIMSON)
			read_b.add_theme_font_size_override("font_size", 14)
			var chosen_sc: Dictionary = sc
			read_b.pressed.connect(func() -> void:
				AudioManager.play_sfx("sfx_page_turn")
				_open_bond_reader(chosen_sc)
			)
			hb.add_child(read_b)
			_body.add_child(card)

	# Hearthside Memories (Chapter Campfires, War Council & Stargazer's Vigil)
	_body.add_child(UITheme.make_label(
		"Hearthside Memories — Chapter Campfires, Council & Vigils (%d Scenes)" % CHAPTER_CAMPFIRE_SCENES.size(),
		15,
		UITheme.TEXT_GOLD
	))
	for ch_id_v in CHAPTER_CAMPFIRE_SCENES.keys():
		var ch_id: String = str(ch_id_v)
		var cf_id: String = str(CHAPTER_CAMPFIRE_SCENES[ch_id])
		if not DataRegistry.dialogues.has(cf_id):
			continue
		var csc: Dictionary = DataRegistry.dialogues[cf_id]
		var ch_meta: Dictionary = DataRegistry.chapters.get(ch_id, {})
		var ch_num: int = int(ch_meta.get("chapter_number", 0))
		var cf_unlocked: bool = _is_campfire_scene_unlocked(ch_id, cf_id)
		var cf_viewed: bool = GameState.has_flag("played_scene_" + cf_id) or GameState.has_flag("played_bond_" + cf_id)

		var ccard: PanelContainer = PanelContainer.new()
		UITheme.style_panel(ccard, UITheme.BORDER_GOLD if cf_unlocked else Color(0.35, 0.33, 0.40, 0.9))
		var chb: HBoxContainer = HBoxContainer.new()
		chb.add_theme_constant_override("separation", 12)
		ccard.add_child(chb)

		var cinfo: VBoxContainer = VBoxContainer.new()
		cinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cinfo.add_theme_constant_override("separation", 2)
		chb.add_child(cinfo)
		var cstatus: String = "  [VIEWED ✓]" if cf_viewed else ("  [UNLOCKED]" if cf_unlocked else "  [LOCKED — Ch.%d]" % ch_num)
		cinfo.add_child(UITheme.make_label("🔥 Ch.%02d — %s%s" % [ch_num, str(csc.get("title", cf_id)), cstatus], 15, UITheme.TEXT_GOLD if cf_unlocked else UITheme.TEXT_MUTED))
		cinfo.add_child(UITheme.make_label("Chapter: %s" % str(ch_meta.get("title", ch_id)), 12, UITheme.TEXT_CREAM if cf_unlocked else UITheme.TEXT_MUTED))

		var cread_b: Button = Button.new()
		cread_b.text = "Replay Hearthside" if cf_viewed else ("Read Hearthside" if cf_unlocked else "Locked")
		cread_b.disabled = not cf_unlocked
		UITheme.style_button(cread_b, UITheme.BORDER_GOLD if cf_unlocked else UITheme.BORDER_CRIMSON)
		cread_b.add_theme_font_size_override("font_size", 13)
		var cap_csc: Dictionary = csc
		cread_b.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_page_turn")
			_open_bond_reader(cap_csc)
		)
		chb.add_child(cread_b)
		_body.add_child(ccard)


func _open_bond_reader(sc: Dictionary) -> void:
	_clear()
	var bid: String = str(sc.get("id", "bond"))
	var title: String = str(sc.get("title", bid))
	GameState.set_flag("played_bond_" + bid, true)
	_title.text = "Companion Bond — %s" % title

	var scene_bgm: String = str(sc.get("bgm", ""))
	if scene_bgm != "":
		AudioManager.play_bgm(scene_bgm, 0.45)

	var top_bar: HBoxContainer = HBoxContainer.new()
	var back_b: Button = Button.new()
	back_b.text = "← Back to Companion Bonds"
	UITheme.style_button(back_b)
	back_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_open_gallery("bonds")
	)
	top_bar.add_child(back_b)
	_body.add_child(top_bar)

	var lines_v: Variant = sc.get("lines", sc.get("dialogue", []))
	var lines: Array = lines_v if typeof(lines_v) == TYPE_ARRAY else []
	if lines.is_empty():
		_body.add_child(UITheme.make_label("(No dialogue lines recorded in this scene.)", 14, UITheme.TEXT_MUTED))
		return

	for ln_v in lines:
		if typeof(ln_v) != TYPE_DICTIONARY:
			continue
		var ln: Dictionary = ln_v
		var req_flag: String = str(ln.get("require_flag", ""))
		if req_flag != "" and not GameState.has_flag(req_flag):
			continue
		var sp_id: String = str(ln.get("speaker_id", ""))
		var sp_name: String = str(ln.get("speaker", sp_id.capitalize()))
		var txt: String = str(ln.get("text", ""))

		var card: PanelContainer = PanelContainer.new()
		var is_narr: bool = (sp_id == "narrator" or sp_name.to_lower() == "narrator" or sp_id == "")
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_CARD, Color(0.36, 0.34, 0.44, 0.9) if is_narr else UITheme.BORDER_GOLD, 6, 1))
		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		if not is_narr and sp_id != "":
			var pt: TextureRect = TextureRect.new()
			pt.custom_minimum_size = Vector2(54, 54)
			pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			pt.texture = DataRegistry.get_portrait_texture(sp_id)
			hb.add_child(pt)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 2)
		hb.add_child(vb)
		if sp_name != "":
			vb.add_child(UITheme.make_label(sp_name, 14, UITheme.TEXT_MUTED if is_narr else UITheme.TEXT_GOLD))
		var rtl: RichTextLabel = RichTextLabel.new()
		rtl.bbcode_enabled = true
		rtl.fit_content = true
		rtl.scroll_active = false
		rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rtl.add_theme_font_size_override("normal_font_size", 15)
		rtl.add_theme_font_size_override("italics_font_size", 15)
		rtl.add_theme_color_override("default_color", UITheme.TEXT_CREAM)
		rtl.text = txt
		vb.add_child(rtl)
		_body.add_child(card)

		var choices_v: Variant = ln.get("choices", [])
		if typeof(choices_v) == TYPE_ARRAY and not (choices_v as Array).is_empty():
			var choices_arr: Array = choices_v
			var any_branch_chosen: bool = false
			var all_branch_flags: Array[String] = []
			for ch_v in choices_arr:
				if typeof(ch_v) != TYPE_DICTIONARY:
					continue
				var ch_d: Dictionary = ch_v
				var single_sf: String = str(ch_d.get("set_flag", ""))
				if single_sf != "":
					all_branch_flags.append(single_sf)
					if GameState.has_flag(single_sf):
						any_branch_chosen = true
				var sflags_v: Variant = ch_d.get("set_flags", [])
				if typeof(sflags_v) == TYPE_ARRAY:
					for sf_v in (sflags_v as Array):
						var sfs: String = str(sf_v)
						if sfs != "":
							all_branch_flags.append(sfs)
							if GameState.has_flag(sfs):
								any_branch_chosen = true

			var ch_box: VBoxContainer = VBoxContainer.new()
			ch_box.add_theme_constant_override("separation", 5)
			ch_box.add_child(UITheme.make_label(
				"Choose Kaelen's Response (you may switch replies on replay):" if any_branch_chosen else "Choose Kaelen's Response:",
				13,
				UITheme.TEXT_GOLD
			))
			for ch_v in choices_arr:
				if typeof(ch_v) != TYPE_DICTIONARY:
					continue
				var ch_d: Dictionary = ch_v
				var ch_text: String = str(ch_d.get("text", "..."))
				var is_picked: bool = false
				var single_ck: String = str(ch_d.get("set_flag", ""))
				if single_ck != "" and GameState.has_flag(single_ck):
					is_picked = true
				var sflags_v: Variant = ch_d.get("set_flags", [])
				if typeof(sflags_v) == TYPE_ARRAY:
					for sf_v in (sflags_v as Array):
						if GameState.has_flag(str(sf_v)):
							is_picked = true
				var cb: Button = Button.new()
				cb.text = ("★ " if is_picked else "▸ ") + ch_text
				UITheme.style_button(cb, UITheme.BORDER_GOLD if is_picked else UITheme.BORDER_CRIMSON)
				cb.add_theme_font_size_override("font_size", 14)
				var cap_ch: Dictionary = ch_d
				var cap_all_flags: Array[String] = all_branch_flags.duplicate()
				var cap_sc: Dictionary = sc
				cb.pressed.connect(func() -> void:
					for bf in cap_all_flags:
						GameState.flags.erase(bf)
					var single_f: String = str(cap_ch.get("set_flag", ""))
					if single_f != "":
						GameState.set_flag(single_f, true)
					var multi_v: Variant = cap_ch.get("set_flags", [])
					if typeof(multi_v) == TYPE_ARRAY:
						for mf_v in (multi_v as Array):
							var mfs: String = str(mf_v)
							if mfs != "":
								GameState.set_flag(mfs, true)
					AudioManager.play_sfx("sfx_save_chime")
					_open_bond_reader(cap_sc)
				)
				ch_box.add_child(cb)
			_body.add_child(ch_box)
			if not any_branch_chosen:
				return


func _get_audio_manifest_tracks() -> Array[Dictionary]:
	if _audio_manifest_loaded:
		return _audio_manifest_tracks
	_audio_manifest_loaded = true
	_audio_manifest_tracks.clear()
	var seen: Dictionary = {}

	var manifest_path: String = "res://data/audio/manifest.json"
	if FileAccess.file_exists(manifest_path):
		var raw_txt: String = FileAccess.get_file_as_string(manifest_path)
		if not raw_txt.is_empty():
			var parsed: Variant = JSON.parse_string(raw_txt)
			if typeof(parsed) == TYPE_DICTIONARY:
				var mdict: Dictionary = parsed
				var bgm_v: Variant = mdict.get("bgm", {})
				if typeof(bgm_v) == TYPE_DICTIONARY:
					var bgm_dict: Dictionary = bgm_v
					for tid_v in bgm_dict.keys():
						var tid: String = str(tid_v)
						var info_v: Variant = bgm_dict[tid]
						if typeof(info_v) == TYPE_DICTIONARY:
							var info: Dictionary = (info_v as Dictionary).duplicate(true)
							info["id"] = str(info.get("id", tid))
							_audio_manifest_tracks.append(info)
							seen[info["id"]] = true

	# Fallback discovery from res://assets/audio/bgm/ for any tracks outside manifest
	var dir: DirAccess = DirAccess.open("res://assets/audio/bgm")
	if dir != null:
		dir.list_dir_begin()
		var fname: String = dir.get_next()
		while fname != "":
			if not dir.current_is_dir() and fname.ends_with(".ogg"):
				var tid: String = fname.trim_suffix(".ogg")
				if not seen.has(tid):
					seen[tid] = true
					_audio_manifest_tracks.append({
						"id": tid,
						"title": tid.trim_prefix("bgm_").replace("_", " ").capitalize(),
						"category": "bgm",
						"key": "",
						"bpm": 0,
						"meter": "",
						"duration": 0.0,
					})
			fname = dir.get_next()
		dir.list_dir_end()

	return _audio_manifest_tracks


func _restore_current_map_bgm() -> void:
	var cur_map: String = GameState.current_map
	var mmeta: Dictionary = DataRegistry.maps.get(cur_map, {})
	var bgm_id: String = str(mmeta.get("bgm", "bgm_town_peaceful"))
	if cur_map.begins_with("fortress_"):
		var t: int = clampi(maxi(1, GameState.castle_tier), 1, 4)
		bgm_id = "bgm_castle_t%d" % t
	AudioManager.play_bgm(bgm_id, 0.4)


func _render_library_music_tab(tracks: Array[Dictionary]) -> void:
	var now_id: String = AudioManager.current_bgm_id
	var now_title: String = now_id
	for tr_d in tracks:
		if str(tr_d.get("id", "")) == now_id:
			now_title = str(tr_d.get("title", now_id))
			break

	var now_bar: HBoxContainer = HBoxContainer.new()
	now_bar.add_theme_constant_override("separation", 10)
	var now_lbl: Label = UITheme.make_label("♪ Now Playing: %s" % (now_title if now_title != "" else "Silence"), 15, UITheme.TEXT_GOLD)
	now_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	now_bar.add_child(now_lbl)
	var restore_b: Button = Button.new()
	restore_b.text = "Restore Area Music"
	UITheme.style_button(restore_b)
	restore_b.add_theme_font_size_override("font_size", 13)
	restore_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_confirm")
		_restore_current_map_bgm()
		_open_gallery("music")
	)
	now_bar.add_child(restore_b)
	_body.add_child(now_bar)

	var fbar: HBoxContainer = HBoxContainer.new()
	fbar.add_theme_constant_override("separation", 6)
	var filters: Array[Dictionary] = [
		{"id": "all", "label": "All Tracks (%d)" % tracks.size()},
		{"id": "town_castle", "label": "Castle & Towns"},
		{"id": "battle_war", "label": "Battle & War"},
		{"id": "story_char", "label": "Story & Themes"},
		{"id": "dungeon_field", "label": "Field & Dungeon"},
	]
	for fi in filters:
		var fid: String = str(fi["id"])
		var fb: Button = Button.new()
		fb.text = str(fi["label"])
		UITheme.style_button(fb, UITheme.BORDER_GOLD if _music_filter == fid else UITheme.BORDER_CRIMSON)
		fb.add_theme_font_size_override("font_size", 13)
		var pick_f: String = fid
		fb.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_cursor")
			_music_filter = pick_f
			_open_gallery("music")
		)
		fbar.add_child(fb)
	_body.add_child(fbar)

	var idx_num: int = 0
	for tr_d in tracks:
		idx_num += 1
		var tid: String = str(tr_d.get("id", ""))
		var cat: String = str(tr_d.get("category", "bgm")).to_lower()
		if _music_filter == "town_castle" and not (cat in ["castle", "town", "minigame", "title"]):
			continue
		if _music_filter == "battle_war" and not (cat in ["battle", "duel", "war", "fanfare"]):
			continue
		if _music_filter == "story_char" and not (cat in ["story", "character", "ending", "sacred"]):
			continue
		if _music_filter == "dungeon_field" and not (cat in ["dungeon", "field", "overworld"]):
			continue

		var is_playing: bool = (AudioManager.current_bgm_id == tid)
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(
			Color(0.16, 0.13, 0.21, 0.96) if is_playing else UITheme.BG_CARD,
			UITheme.BORDER_GOLD if is_playing else Color(0.36, 0.34, 0.44, 0.9),
			5,
			2 if is_playing else 1
		))
		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		var meta_vb: VBoxContainer = VBoxContainer.new()
		meta_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		meta_vb.add_theme_constant_override("separation", 2)
		hb.add_child(meta_vb)

		var ttitle: String = str(tr_d.get("title", tid))
		meta_vb.add_child(UITheme.make_label(
			"%02d. %s  [%s]" % [idx_num, ttitle, cat.capitalize()],
			15,
			UITheme.TEXT_GOLD if is_playing else UITheme.TEXT_CREAM
		))

		var key_s: String = str(tr_d.get("key", ""))
		var bpm_i: int = int(tr_d.get("bpm", 0))
		var meter_s: String = str(tr_d.get("meter", ""))
		var dur_f: float = float(tr_d.get("duration", 0.0))
		var sub_bits: Array[String] = []
		if key_s != "":
			sub_bits.append(key_s)
		if bpm_i > 0:
			sub_bits.append("%d BPM" % bpm_i)
		if meter_s != "":
			sub_bits.append(meter_s)
		if dur_f > 0.0:
			sub_bits.append("%.1fs loop" % dur_f)
		if not sub_bits.is_empty():
			meta_vb.add_child(UITheme.make_label("  •  ".join(sub_bits), 12, UITheme.TEXT_MUTED))

		var play_b: Button = Button.new()
		play_b.text = "♪ Playing" if is_playing else "▶ Play"
		UITheme.style_button(play_b, UITheme.BORDER_GOLD if is_playing else UITheme.BORDER_CRIMSON)
		play_b.add_theme_font_size_override("font_size", 14)
		var target_tid: String = tid
		play_b.pressed.connect(func() -> void:
			AudioManager.play_bgm(target_tid, 0.35)
			_open_gallery("music")
		)
		hb.add_child(play_b)
		_body.add_child(card)


func _is_trade_hub_match(current_map_id: String, route_map_id: String) -> bool:
	if current_map_id == route_map_id:
		return true
	if route_map_id == "fortress_market_wing" and current_map_id.begins_with("fortress_"):
		return true
	if route_map_id == "sunhaven_port" and current_map_id == "sunhaven_docks":
		return true
	return false


func _get_trade_quote(route: Dictionary, cur_map: String) -> Dictionary:
	var gid: String = str(route.get("good_id", ""))
	var item_def: Dictionary = DataRegistry.items.get(gid, {})
	var gname: String = str(item_def.get("name", gid.replace("trade_", "").capitalize()))
	var desc: String = str(item_def.get("description", ""))
	var base_price: int = maxi(100, int(item_def.get("buy_price", 500)))
	var buy_low_at: String = str(route.get("buy_low_at", ""))
	var sell_high_at: String = str(route.get("sell_high_at", ""))
	var profit_mult: float = maxf(1.25, float(route.get("profit_mult", 1.75)))

	var status: String = "standard"
	var buy_p: int = base_price
	var sell_p: int = int(round(float(base_price) * 0.80))

	if _is_trade_hub_match(cur_map, buy_low_at):
		status = "buy_low"
		buy_p = maxi(50, int(round(float(base_price) * 0.78)))
		sell_p = maxi(40, int(round(float(base_price) * 0.62)))
	elif _is_trade_hub_match(cur_map, sell_high_at):
		status = "sell_high"
		sell_p = maxi(base_price, int(round(float(base_price) * profit_mult)))
		buy_p = maxi(sell_p + 25, int(round(float(base_price) * (profit_mult + 0.18))))
	else:
		# Deterministic gentle regional spread so every town feels alive (always sell < buy)
		var h: int = absi((cur_map + ":" + gid).hash()) % 19
		var spread: float = 0.92 + float(h) * 0.01 # 0.92..1.10
		buy_p = maxi(60, int(round(float(base_price) * spread)))
		sell_p = maxi(45, mini(buy_p - 10, int(round(float(buy_p) * 0.80))))

	return {
		"good_id": gid,
		"name": gname,
		"desc": desc,
		"base_price": base_price,
		"buy_price": buy_p,
		"sell_price": sell_p,
		"status": status,
		"buy_low_at": buy_low_at,
		"sell_high_at": sell_high_at,
		"profit_mult": profit_mult,
	}


func _map_display_name(mid: String) -> String:
	var m: Dictionary = DataRegistry.maps.get(mid, {})
	if not m.is_empty():
		return str(m.get("name", mid))
	return mid.replace("_", " ").capitalize()


func _open_trade_post() -> void:
	_clear()
	var cur_map: String = GameState.current_map
	var cur_map_name: String = _map_display_name(cur_map)
	_title.text = "Regional Trade Post (%s)  •  %d Potch" % [cur_map_name, GameState.potch]

	var quotes: Array[Dictionary] = []
	var local_buys: Array[String] = []
	var local_sells: Array[String] = []
	var cargo_qty: int = 0
	var cargo_value: int = 0
	var high_demand_value: int = 0
	var high_demand_qty: int = 0

	for r_v in DataRegistry.trade_routes:
		if typeof(r_v) != TYPE_DICTIONARY:
			continue
		var q: Dictionary = _get_trade_quote(r_v as Dictionary, cur_map)
		quotes.append(q)
		var gid: String = str(q["good_id"])
		var owned: int = int(GameState.inventory.get(gid, 0))
		cargo_qty += owned
		cargo_value += owned * int(q["sell_price"])
		if str(q["status"]) == "buy_low":
			local_buys.append(str(q["name"]))
		elif str(q["status"]) == "sell_high":
			local_sells.append(str(q["name"]))
			if owned > 0:
				high_demand_qty += owned
				high_demand_value += owned * int(q["sell_price"])

	var digest: PanelContainer = PanelContainer.new()
	UITheme.style_panel(digest, UITheme.BORDER_GOLD)
	var dvb: VBoxContainer = VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 4)
	digest.add_child(dvb)
	dvb.add_child(UITheme.make_label(
		"Caravan Ledger — Buy local surplus low, haul across Orenthia, and sell where demand peaks!",
		14,
		UITheme.TEXT_GOLD
	))
	var buy_txt: String = ", ".join(local_buys) if not local_buys.is_empty() else "None right here (check Sunhaven, Orenthia, Brassgate, Mirefen, Frostwatch, Highspire, Cedarvale, or Fortress Alabaster)"
	var sell_txt: String = ", ".join(local_sells) if not local_sells.is_empty() else "Standard regional rates here"
	var l1: Label = UITheme.make_label("★ Local Surplus (Buy Low): %s" % buy_txt, 13, UITheme.HP_GREEN)
	l1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dvb.add_child(l1)
	var l2: Label = UITheme.make_label("💰 Peak Demand (Sell High): %s" % sell_txt, 13, UITheme.TEXT_GOLD)
	l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dvb.add_child(l2)
	dvb.add_child(UITheme.make_label(
		"Convoy Trade Cargo: %d crates  •  Current Local Resale Value: %d Potch" % [cargo_qty, cargo_value],
		13,
		UITheme.TEXT_CREAM
	))
	_body.add_child(digest)

	if high_demand_qty > 0:
		var sell_all_hot: Button = Button.new()
		sell_all_hot.text = "💰 Sell All Peak-Demand Cargo Here (%d crates → +%d Potch)" % [high_demand_qty, high_demand_value]
		UITheme.style_button(sell_all_hot, UITheme.BORDER_GOLD)
		var captured_quotes: Array[Dictionary] = quotes
		sell_all_hot.pressed.connect(func() -> void:
			var earned: int = 0
			for cq in captured_quotes:
				if str(cq["status"]) == "sell_high":
					var cg: String = str(cq["good_id"])
					var qty: int = int(GameState.inventory.get(cg, 0))
					if qty > 0 and GameState.remove_item(cg, qty):
						earned += qty * int(cq["sell_price"])
			if earned > 0:
				GameState.add_potch(earned)
				AudioManager.play_sfx("sfx_coin")
			_open_trade_post()
		)
		_body.add_child(sell_all_hot)

	for q in quotes:
		var gid: String = str(q["good_id"])
		var gname: String = str(q["name"])
		var desc: String = str(q["desc"])
		var buy_p: int = int(q["buy_price"])
		var sell_p: int = int(q["sell_price"])
		var status: String = str(q["status"])
		var owned: int = int(GameState.inventory.get(gid, 0))
		var buy_map_nm: String = _map_display_name(str(q["buy_low_at"]))
		var sell_map_nm: String = _map_display_name(str(q["sell_high_at"]))

		var badge: String = "[STANDARD]"
		var badge_col: Color = UITheme.TEXT_CREAM
		var border_col: Color = Color(0.36, 0.34, 0.44, 0.92)
		if status == "buy_low":
			badge = "[★ BUY LOW — SURPLUS]"
			badge_col = UITheme.HP_GREEN
			border_col = UITheme.HP_GREEN
		elif status == "sell_high":
			badge = "[💰 SELL HIGH — PEAK DEMAND!]"
			badge_col = UITheme.TEXT_GOLD
			border_col = UITheme.BORDER_GOLD

		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_CARD, border_col, 6, 2))
		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		card.add_child(vb)

		var head_row: HBoxContainer = HBoxContainer.new()
		var name_lbl: Label = UITheme.make_label("%s  %s" % [gname, badge], 16, badge_col)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head_row.add_child(name_lbl)
		head_row.add_child(UITheme.make_label("Owned: %d   |   Buy: %d P   •   Sell: %d P" % [owned, buy_p, sell_p], 14, UITheme.TEXT_GOLD))
		vb.add_child(head_row)

		var route_lbl: Label = UITheme.make_label(
			"%s\nRoute Intel: Buy Low at %s  →  Sell High at %s (×%.2f value)" % [desc, buy_map_nm, sell_map_nm, float(q["profit_mult"])],
			12,
			UITheme.TEXT_MUTED
		)
		route_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(route_lbl)

		var btn_row: HBoxContainer = HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 6)

		var b_buy1: Button = Button.new()
		b_buy1.text = "Buy x1 (%d P)" % buy_p
		b_buy1.disabled = GameState.potch < buy_p
		UITheme.style_button(b_buy1, UITheme.HP_GREEN if status == "buy_low" else UITheme.BORDER_CRIMSON)
		b_buy1.add_theme_font_size_override("font_size", 13)
		var cap_gid: String = gid
		var cap_buy: int = buy_p
		var cap_sell: int = sell_p
		b_buy1.pressed.connect(func() -> void:
			if GameState.add_potch(-cap_buy):
				GameState.add_item(cap_gid, 1)
				AudioManager.play_sfx("sfx_coin")
				_open_trade_post()
			else:
				AudioManager.play_sfx("sfx_error")
		)
		btn_row.add_child(b_buy1)

		var b_buy5: Button = Button.new()
		b_buy5.text = "Buy x5 (%d P)" % (buy_p * 5)
		b_buy5.disabled = GameState.potch < buy_p * 5
		UITheme.style_button(b_buy5, UITheme.HP_GREEN if status == "buy_low" else UITheme.BORDER_CRIMSON)
		b_buy5.add_theme_font_size_override("font_size", 13)
		b_buy5.pressed.connect(func() -> void:
			if GameState.add_potch(-(cap_buy * 5)):
				GameState.add_item(cap_gid, 5)
				AudioManager.play_sfx("sfx_coin")
				_open_trade_post()
			else:
				AudioManager.play_sfx("sfx_error")
		)
		btn_row.add_child(b_buy5)

		var b_sell1: Button = Button.new()
		b_sell1.text = "Sell x1 (+%d P)" % sell_p
		b_sell1.disabled = owned < 1
		UITheme.style_button(b_sell1, UITheme.BORDER_GOLD if status == "sell_high" else UITheme.BORDER_CRIMSON)
		b_sell1.add_theme_font_size_override("font_size", 13)
		b_sell1.pressed.connect(func() -> void:
			if GameState.remove_item(cap_gid, 1):
				GameState.add_potch(cap_sell)
				AudioManager.play_sfx("sfx_coin")
				_open_trade_post()
			else:
				AudioManager.play_sfx("sfx_error")
		)
		btn_row.add_child(b_sell1)

		var b_sell_all: Button = Button.new()
		b_sell_all.text = "Sell All (+%d P)" % (owned * sell_p)
		b_sell_all.disabled = owned < 1
		UITheme.style_button(b_sell_all, UITheme.BORDER_GOLD if status == "sell_high" else UITheme.BORDER_CRIMSON)
		b_sell_all.add_theme_font_size_override("font_size", 13)
		var cap_owned: int = owned
		b_sell_all.pressed.connect(func() -> void:
			if cap_owned > 0 and GameState.remove_item(cap_gid, cap_owned):
				GameState.add_potch(cap_owned * cap_sell)
				AudioManager.play_sfx("sfx_coin")
				_open_trade_post()
			else:
				AudioManager.play_sfx("sfx_error")
		)
		btn_row.add_child(b_sell_all)

		vb.add_child(btn_row)
		_body.add_child(card)


func _open_shop(shop_id: String) -> void:
	_clear()
	var sh: Dictionary = DataRegistry.shops.get(shop_id, {})
	if sh.is_empty() and DataRegistry.shops.size() > 0:
		sh = DataRegistry.shops.values()[0]
	_title.text = "%s  •  %d Potch" % [sh.get("name", "Merchant Stall"), GameState.potch]

	var b_trade: Button = Button.new()
	b_trade.text = "⚖ Open Regional Trade Post — Buy Low / Sell High (10 Orenthian Trade Goods)"
	UITheme.style_button(b_trade, UITheme.BORDER_GOLD)
	b_trade.pressed.connect(_open_trade_post)
	_body.add_child(b_trade)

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
