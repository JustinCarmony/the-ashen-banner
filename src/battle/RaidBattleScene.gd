extends Control
## Iconic 3-Party (18-Hero) Night Raid Boss Battle Scene (Prince Malakor's Iron Vanguard!)
## Features 3 live Squad Tabs, Prince Malakor's 128x128 pixel boss sprite, painted Nano Banana
## portraits for the active 6-hero squad, manual Unite Attacks with cinematic cut-in banner,
## floating damage/crit/heal popups, and Boss Phase transition banners.

var engine: CombatEngine = CombatEngine.new()
var _return_map: String = "fortress_courtyard"
var _busy: bool = false
var _in_end_screen: bool = false
var _headless: bool = false
var _in_unite_menu: bool = false

var _squad_alive_cache: Dictionary = {}   # squad_idx -> int
var _triggered_phases: Dictionary = {}    # phase_idx -> bool
var _visual_hp: Dictionary = {}           # uid -> int
var _popup_offsets: Dictionary = {}       # key -> int

var _arena: Control
var _fx_layer: Control
var _boss_box: VBoxContainer
var _boss_sprite: TextureRect
var _boss_base_pos: Vector2 = Vector2(118.0, 178.0)
var _boss_name_lbl: Label
var _boss_phase_lbl: Label
var _boss_bar: ProgressBar
var _boss_hp_lbl: Label

var _squad_tabs_row: HBoxContainer
var _hero_grid: GridContainer
var _hero_cards: Dictionary = {}          # uid -> {card, portrait, hp_bar, hp_lbl, base_pos, name, id, max_hp}

var _log_lbl: RichTextLabel
var _actions: HBoxContainer
var _unite_bar: HBoxContainer

var _unite_overlay: Control
var _unite_strip: PanelContainer
var _unite_portraits_box: HBoxContainer
var _unite_name_lbl: Label
var _unite_callout_lbl: Label

var _phase_overlay: Control
var _phase_panel: PanelContainer
var _phase_title_lbl: Label
var _phase_text_lbl: Label

var _boss_idle_tween: Tween = null


func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless"
	var ctx: Dictionary = SceneRouter.pending_context
	_return_map = str(ctx.get("return_map", GameState.current_map))
	var squads: Array = ctx.get("squads", _build_default_three_squads())
	var boss_ids: Array = ctx.get("boss_ids", ["boss_malakor_vanguard"])
	AudioManager.play_bgm("bgm_battle_raid_vanguard", 0.3)
	engine.start_raid_battle(squads, boss_ids)

	for i in range(engine.raid_squads.size()):
		var sq: Array = engine.raid_squads[i]
		_squad_alive_cache[i] = sq.size()
	_triggered_phases[0] = true

	_build_ui()
	_refresh_all()
	_show_main_actions()

	# Show Phase I opening warlord taunt in log
	var boss: Dictionary = _get_primary_boss()
	var phases: Array = boss.get("phases", [])
	if phases.size() > 0:
		var p0: Dictionary = phases[0]
		var dlg: String = str(p0.get("dialogue", ""))
		if dlg != "":
			engine.battle_log.append(dlg)
			_refresh_log()


func _unhandled_input(event: InputEvent) -> void:
	if _busy or _in_end_screen:
		return
	if event is InputEventKey:
		var kev: InputEventKey = event
		if kev.pressed and not kev.echo:
			if _in_unite_menu and (kev.keycode == KEY_ESCAPE or kev.is_action_pressed("cancel")):
				AudioManager.play_sfx("sfx_cancel")
				_show_main_actions()
				get_viewport().set_input_as_handled()


func _build_default_three_squads() -> Array:
	var playable: Array[String] = []
	for sid_var in GameState.recruited_stars.keys():
		var sid: String = str(sid_var)
		if bool(DataRegistry.stars.get(sid, {}).get("playable_in_battle", true)):
			playable.append(sid)
	var sq: Array = [[], [], []]
	var max_n: int = mini(18, playable.size())
	for i in range(max_n):
		var bucket: int = int(i / 6)
		var arr: Array = sq[bucket]
		arr.append(playable[i])
	if (sq[0] as Array).is_empty():
		sq[0] = GameState.get_active_party_ids()
	var out: Array = []
	for s_var in sq:
		var s: Array = s_var
		if s.size() > 0:
			out.append(s)
	return out


func _build_ui() -> void:
	var bg: TextureRect = TextureRect.new()
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var cg_tex: Texture2D = DataRegistry.get_cg_texture("cg_night_raid_vanguard")
	bg.texture = cg_tex if cg_tex != null else DataRegistry.get_backdrop_texture("bg_red_lantern_night")
	add_child(bg)

	var shade: ColorRect = ColorRect.new()
	shade.set_anchors_preset(PRESET_FULL_RECT)
	shade.color = Color(0.05, 0.02, 0.06, 0.56)
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(shade)

	# Top Panel: Boss HP Bar + 3 Squad Tabs
	var top: PanelContainer = PanelContainer.new()
	top.add_theme_stylebox_override("panel", _make_compact_style(UITheme.BG_DARK, UITheme.BORDER_CRIMSON, 6, 2, 16, 10))
	top.set_anchors_preset(PRESET_TOP_WIDE)
	top.offset_left = 24
	top.offset_right = -24
	top.offset_top = 12
	top.offset_bottom = 148
	add_child(top)

	var tvb: VBoxContainer = VBoxContainer.new()
	tvb.add_theme_constant_override("separation", 6)
	top.add_child(tvb)

	var header_hb: HBoxContainer = HBoxContainer.new()
	header_hb.add_theme_constant_override("separation", 12)
	tvb.add_child(header_hb)

	_boss_name_lbl = _make_outlined_label("PRINCE MALAKOR & THE IRON VANGUARD", 21, UITheme.TEXT_GOLD, 4)
	_boss_name_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	header_hb.add_child(_boss_name_lbl)

	_boss_hp_lbl = _make_outlined_label("HP 0 / 0", 17, Color(1.0, 0.72, 0.70, 1.0), 3)
	header_hb.add_child(_boss_hp_lbl)

	_boss_bar = _make_hp_bar(100, 100, true)
	_boss_bar.custom_minimum_size = Vector2(0, 20)
	tvb.add_child(_boss_bar)

	_squad_tabs_row = HBoxContainer.new()
	_squad_tabs_row.add_theme_constant_override("separation", 10)
	tvb.add_child(_squad_tabs_row)

	# Arena Layer (Boss on Left, Active 6-Hero Squad on Right)
	_arena = Control.new()
	_arena.set_anchors_preset(PRESET_FULL_RECT)
	_arena.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_arena)

	_build_boss_stage()

	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.add_theme_stylebox_override("panel", _make_compact_style(Color(0.08, 0.06, 0.12, 0.80), UITheme.BORDER_GOLD, 8, 2, 12, 10))
	right_panel.position = Vector2(540.0, 162.0)
	right_panel.size = Vector2(716.0, 336.0)
	_arena.add_child(right_panel)

	var right_vb: VBoxContainer = VBoxContainer.new()
	right_vb.add_theme_constant_override("separation", 6)
	right_panel.add_child(right_vb)

	var squad_hdr: Label = UITheme.make_label("ACTIVE RAID SQUAD  (FRONT ROW  |  BACK ROW)", 13, UITheme.TEXT_GOLD)
	squad_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right_vb.add_child(squad_hdr)

	_hero_grid = GridContainer.new()
	_hero_grid.columns = 2
	_hero_grid.size_flags_vertical = SIZE_EXPAND_FILL
	_hero_grid.add_theme_constant_override("h_separation", 10)
	_hero_grid.add_theme_constant_override("v_separation", 8)
	right_vb.add_child(_hero_grid)

	# Floating FX Layer
	_fx_layer = Control.new()
	_fx_layer.set_anchors_preset(PRESET_FULL_RECT)
	_fx_layer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_fx_layer)

	# Bottom Panel: Log + Raid Command Buttons
	var bot: PanelContainer = PanelContainer.new()
	bot.add_theme_stylebox_override("panel", _make_compact_style(UITheme.BG_DARK, UITheme.BORDER_GOLD, 6, 2, 16, 10))
	bot.set_anchors_preset(PRESET_BOTTOM_WIDE)
	bot.offset_left = 24
	bot.offset_right = -24
	bot.offset_top = -208
	bot.offset_bottom = -14
	add_child(bot)

	var bvb: VBoxContainer = VBoxContainer.new()
	bvb.add_theme_constant_override("separation", 8)
	bot.add_child(bvb)

	_log_lbl = RichTextLabel.new()
	_log_lbl.bbcode_enabled = true
	_log_lbl.scroll_following = true
	_log_lbl.size_flags_vertical = SIZE_EXPAND_FILL
	_log_lbl.add_theme_font_size_override("normal_font_size", 15)
	_log_lbl.add_theme_color_override("default_color", UITheme.TEXT_CREAM)
	bvb.add_child(_log_lbl)

	_actions = HBoxContainer.new()
	_actions.add_theme_constant_override("separation", 10)
	bvb.add_child(_actions)

	_unite_bar = HBoxContainer.new()
	_unite_bar.add_theme_constant_override("separation", 8)
	_unite_bar.visible = false
	bvb.add_child(_unite_bar)

	_build_unite_overlay()
	_build_phase_overlay()


func _build_boss_stage() -> void:
	_boss_box = VBoxContainer.new()
	_boss_box.position = _boss_base_pos
	_boss_box.size = Vector2(360.0, 310.0)
	_boss_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_boss_box.add_theme_constant_override("separation", 4)
	_arena.add_child(_boss_box)

	var boss: Dictionary = _get_primary_boss()
	var boss_id: String = str(boss.get("id", "boss_malakor_vanguard"))

	var wrap: Control = Control.new()
	wrap.custom_minimum_size = Vector2(240.0, 236.0)
	_boss_box.add_child(wrap)

	var aura: Panel = Panel.new()
	aura.size = Vector2(204.0, 32.0)
	aura.position = Vector2(18.0, 198.0)
	var aura_sb: StyleBoxFlat = StyleBoxFlat.new()
	aura_sb.bg_color = Color(0.55, 0.08, 0.12, 0.48)
	aura_sb.border_color = Color(0.95, 0.28, 0.30, 0.65)
	aura_sb.set_border_width_all(2)
	aura_sb.set_corner_radius_all(16)
	aura.add_theme_stylebox_override("panel", aura_sb)
	wrap.add_child(aura)

	_boss_sprite = TextureRect.new()
	var sp_path: String = "res://assets/art/sprites/enemies/%s.png" % boss_id
	if ResourceLoader.exists(sp_path):
		_boss_sprite.texture = load(sp_path)
	elif ResourceLoader.exists("res://assets/art/sprites/enemies/boss_malakor_vanguard.png"):
		_boss_sprite.texture = load("res://assets/art/sprites/enemies/boss_malakor_vanguard.png")
	_boss_sprite.position = Vector2(10.0, 4.0)
	_boss_sprite.size = Vector2(220.0, 220.0)
	_boss_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_boss_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_boss_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wrap.add_child(_boss_sprite)

	_boss_phase_lbl = _make_outlined_label("Phase I — The Iron Vanguard Wall", 15, Color(1.0, 0.68, 0.52, 1.0), 4)
	_boss_phase_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(_boss_phase_lbl)

	if not _headless:
		_boss_idle_tween = create_tween()
		_boss_idle_tween.set_loops()
		_boss_idle_tween.tween_property(_boss_sprite, "position:y", 0.0, 0.95).set_trans(Tween.TRANS_SINE)
		_boss_idle_tween.tween_property(_boss_sprite, "position:y", 8.0, 0.95).set_trans(Tween.TRANS_SINE)


func _build_unite_overlay() -> void:
	_unite_overlay = Control.new()
	_unite_overlay.set_anchors_preset(PRESET_FULL_RECT)
	_unite_overlay.mouse_filter = MOUSE_FILTER_IGNORE
	_unite_overlay.visible = false
	add_child(_unite_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.01, 0.02, 0.48)
	dim.mouse_filter = MOUSE_FILTER_IGNORE
	_unite_overlay.add_child(dim)

	_unite_strip = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.32, 0.05, 0.09, 0.97)
	sb.border_color = UITheme.BORDER_GOLD
	sb.border_width_top = 4
	sb.border_width_bottom = 4
	sb.content_margin_left = 36
	sb.content_margin_right = 36
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	_unite_strip.add_theme_stylebox_override("panel", sb)
	_unite_strip.size = Vector2(1280, 156)
	_unite_strip.position = Vector2(-1280, 232)
	_unite_overlay.add_child(_unite_strip)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 24)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_unite_strip.add_child(hb)

	_unite_portraits_box = HBoxContainer.new()
	_unite_portraits_box.add_theme_constant_override("separation", 10)
	hb.add_child(_unite_portraits_box)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.size_flags_horizontal = SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 4)
	hb.add_child(vb)

	vb.add_child(_make_outlined_label("★  RAID UNITE ASSAULT  ★", 15, Color(1.0, 0.88, 0.46, 1.0), 3))
	_unite_name_lbl = _make_outlined_label("", 32, Color(1.0, 0.92, 0.56, 1.0), 5)
	vb.add_child(_unite_name_lbl)
	_unite_callout_lbl = _make_outlined_label("", 17, UITheme.TEXT_CREAM, 3)
	_unite_callout_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_unite_callout_lbl)


func _build_phase_overlay() -> void:
	_phase_overlay = Control.new()
	_phase_overlay.set_anchors_preset(PRESET_FULL_RECT)
	_phase_overlay.mouse_filter = MOUSE_FILTER_IGNORE
	_phase_overlay.visible = false
	add_child(_phase_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(PRESET_FULL_RECT)
	dim.color = Color(0.12, 0.01, 0.03, 0.46)
	dim.mouse_filter = MOUSE_FILTER_IGNORE
	_phase_overlay.add_child(dim)

	_phase_panel = PanelContainer.new()
	var sb: StyleBoxFlat = _make_compact_style(Color(0.20, 0.03, 0.06, 0.97), Color(0.95, 0.30, 0.28, 1.0), 8, 4, 28, 16)
	_phase_panel.add_theme_stylebox_override("panel", sb)
	_phase_panel.set_anchors_preset(PRESET_CENTER)
	_phase_panel.offset_left = -470
	_phase_panel.offset_right = 470
	_phase_panel.offset_top = -90
	_phase_panel.offset_bottom = 60
	_phase_overlay.add_child(_phase_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 6)
	_phase_panel.add_child(vb)

	_phase_title_lbl = _make_outlined_label("⚠  PHASE TRANSITION  ⚠", 19, Color(1.0, 0.45, 0.40, 1.0), 4)
	_phase_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_phase_title_lbl)

	_phase_text_lbl = _make_outlined_label("", 22, UITheme.TEXT_GOLD, 4)
	_phase_text_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phase_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_phase_text_lbl)


func _show_main_actions() -> void:
	_in_unite_menu = false
	_unite_bar.visible = false
	_actions.visible = true
	for c in _actions.get_children():
		c.queue_free()

	var b_smart: Button = Button.new()
	b_smart.text = "Smart Tactical Volley"
	b_smart.size_flags_horizontal = SIZE_EXPAND_FILL
	UITheme.style_button(b_smart, UITheme.BORDER_GOLD)
	b_smart.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_confirm")
		_execute_round_mode("smart", {})
	)
	_actions.add_child(b_smart)

	var b_all: Button = Button.new()
	b_all.text = "All-Out Assault!"
	b_all.size_flags_horizontal = SIZE_EXPAND_FILL
	UITheme.style_button(b_all, UITheme.BORDER_CRIMSON)
	b_all.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_confirm")
		_execute_round_mode("attack", {})
	)
	_actions.add_child(b_all)

	var unites: Array[Dictionary] = engine.get_available_unites()
	var b_unite: Button = Button.new()
	b_unite.size_flags_horizontal = SIZE_EXPAND_FILL
	if unites.is_empty():
		b_unite.text = "Unite Attack (None Ready)"
		b_unite.disabled = true
		UITheme.style_button(b_unite, UITheme.BORDER_GOLD)
	else:
		b_unite.text = "★ Unite Attack! (%d)" % unites.size()
		UITheme.style_button(b_unite, Color(0.95, 0.65, 0.22, 1.0))
		b_unite.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_confirm")
			_open_unite_selector(unites)
		)
	_actions.add_child(b_unite)

	var has_next_squad: bool = engine.current_raid_squad + 1 < engine.raid_squads.size()
	var b_rot: Button = Button.new()
	b_rot.text = "Rotate Squad %d In" % (engine.current_raid_squad + 2) if has_next_squad else "Final Squad Deployed"
	b_rot.size_flags_horizontal = SIZE_EXPAND_FILL
	b_rot.disabled = not has_next_squad
	UITheme.style_button(b_rot, UITheme.BORDER_GOLD)
	b_rot.pressed.connect(func() -> void: _rotate_squad_manually())
	_actions.add_child(b_rot)

	b_smart.call_deferred("grab_focus")


func _open_unite_selector(unites: Array[Dictionary]) -> void:
	_in_unite_menu = true
	_actions.visible = false
	_unite_bar.visible = true
	for c in _unite_bar.get_children():
		c.queue_free()

	var first_btn: Button = null
	var shown: int = mini(4, unites.size())
	for i in range(shown):
		var u: Dictionary = unites[i]
		var mult: float = float(u.get("damage_multiplier", u.get("multiplier", 1.8)))
		var b: Button = Button.new()
		b.text = "★ %s (x%.1f)" % [str(u["name"]), mult]
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		UITheme.style_button(b, UITheme.BORDER_CRIMSON)
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_confirm")
			_execute_round_mode("unite", u)
		)
		_unite_bar.add_child(b)
		if first_btn == null:
			first_btn = b

	var back_b: Button = Button.new()
	back_b.text = "← Back (Esc)"
	UITheme.style_button(back_b, UITheme.BORDER_GOLD)
	back_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_cancel")
		_show_main_actions()
	)
	_unite_bar.add_child(back_b)

	if first_btn != null:
		first_btn.call_deferred("grab_focus")


func _rotate_squad_manually() -> void:
	if _busy or _in_end_screen:
		return
	_squad_alive_cache[engine.current_raid_squad] = _count_active_alive()
	if engine.advance_raid_squad():
		_busy = true
		AudioManager.play_sfx("sfx_war_horn")
		_refresh_all()
		if not _headless:
			await _play_phase_banner("SQUAD ROTATION", "Squad %d charges through the smoke to relieve the vanguard!" % (engine.current_raid_squad + 1))
		_busy = false
		_show_main_actions()


func _execute_round_mode(mode: String, unite_dict: Dictionary) -> void:
	if _busy or _in_end_screen:
		return
	_busy = true
	_in_unite_menu = false
	_actions.visible = false
	_unite_bar.visible = false

	# Snapshot visual HP before CombatEngine mutates state
	_visual_hp.clear()
	_popup_offsets.clear()
	for a in engine.allies:
		_visual_hp[str(a["uid"])] = int(a["hp"])
	for e in engine.enemies:
		_visual_hp[str(e["uid"])] = int(e["hp"])

	var prev_squad: int = engine.current_raid_squad
	var cmds: Array[Dictionary] = engine.build_auto_commands("attack" if mode == "attack" else "smart")

	if mode == "unite" and not unite_dict.is_empty():
		var boss: Dictionary = _get_primary_boss()
		var boss_uid: String = str(boss.get("uid", ""))
		var req_stars: Array = unite_dict.get("required_stars", [])
		var lead_uid: String = ""
		if req_stars.size() > 0:
			var first_star: String = str(req_stars[0])
			for a in engine.allies:
				if str(a["id"]) == first_star and bool(a["alive"]):
					lead_uid = str(a["uid"])
					break
		if lead_uid == "" and engine.allies.size() > 0:
			lead_uid = str(engine.allies[0]["uid"])
		var replaced: bool = false
		for i in range(cmds.size()):
			if str(cmds[i].get("actor_uid", "")) == lead_uid:
				cmds[i] = {"actor_uid": lead_uid, "type": "unite", "unite": unite_dict, "target_uid": boss_uid}
				replaced = true
				break
		if not replaced and lead_uid != "":
			cmds.push_front({"actor_uid": lead_uid, "type": "unite", "unite": unite_dict, "target_uid": boss_uid})

	var events: Array[Dictionary] = engine.execute_round(cmds)

	# If squad auto-rotated during round, cache previous squad as 0 alive
	if engine.current_raid_squad != prev_squad:
		_squad_alive_cache[prev_squad] = 0
	_squad_alive_cache[engine.current_raid_squad] = _count_active_alive()

	await _play_raid_events(events)
	await _check_and_play_boss_phase_banners()

	_refresh_all()
	_busy = false

	var out: String = engine.get_battle_outcome()
	if out == "victory":
		_in_end_screen = true
		engine.apply_rewards_and_sync_state()
		GameState.set_flag("flag_malakor_raid_won", true)
		AudioManager.play_bgm("bgm_victory", 0.25)
		_actions.visible = true
		for c in _actions.get_children():
			c.queue_free()
		var cont: Button = Button.new()
		cont.text = "Malakor's Vanguard Shattered! Advance to Final Duel →"
		cont.size_flags_horizontal = SIZE_EXPAND_FILL
		UITheme.style_button(cont, UITheme.BORDER_GOLD)
		cont.pressed.connect(func() -> void: SceneRouter.goto_duel("duel_05", _return_map))
		_actions.add_child(cont)
		cont.call_deferred("grab_focus")
	elif out == "defeat":
		_in_end_screen = true
		AudioManager.play_bgm("bgm_gameover", 0.25)
		_actions.visible = true
		for c in _actions.get_children():
			c.queue_free()
		var retry: Button = Button.new()
		retry.text = "Regroup & Retry Night Raid"
		retry.size_flags_horizontal = SIZE_EXPAND_FILL
		UITheme.style_button(retry, UITheme.BORDER_CRIMSON)
		retry.pressed.connect(func() -> void:
			GameState.heal_party_full()
			SceneRouter.goto_map(_return_map, "return")
		)
		_actions.add_child(retry)
		retry.call_deferred("grab_focus")
	else:
		_show_main_actions()


func _play_raid_events(events: Array[Dictionary]) -> void:
	var boss: Dictionary = _get_primary_boss()
	var boss_uid: String = str(boss.get("uid", ""))
	var boss_name: String = str(boss.get("name", "Boss"))

	for ev in events:
		var ev_type: String = str(ev.get("type", ""))
		var txt: String = str(ev.get("text", ""))
		var target_uid: String = str(ev.get("target_uid", ""))
		var target_name: String = str(ev.get("target", ""))
		var actor_name: String = str(ev.get("actor", ""))
		var amount: int = int(ev.get("amount", 0))
		var hits_boss: bool = (target_uid == boss_uid and boss_uid != "") or (target_name == boss_name)
		var hero_card_info: Dictionary = _find_hero_card(target_uid, target_name)
		var actor_card_info: Dictionary = _find_hero_card("", actor_name)

		_refresh_log()

		match ev_type:
			"unite_banner":
				AudioManager.play_sfx("sfx_unite_activate")
				if not _headless:
					await _play_unite_cutin(str(ev.get("name", "Unite Attack")), txt)
			"boss_phase":
				AudioManager.play_sfx("sfx_war_horn")
				_shake_arena(12.0, 0.36)
				if not _headless:
					await _play_phase_banner("%s — PHASE SHIFT" % boss_name.to_upper(), txt)
			"raid_rotate":
				AudioManager.play_sfx("sfx_war_horn")
				if not _headless:
					await _play_phase_banner("REINFORCEMENTS ARRIVE!", txt)
			"crit":
				AudioManager.play_sfx("sfx_crit_hit")
				_animate_raid_lunge(actor_name == boss_name, actor_card_info)
				if hits_boss:
					_animate_boss_hit(Color(2.4, 2.0, 0.7, 1.0))
					_spawn_popup_at(_boss_box.position + Vector2(120.0, 26.0), "CRIT! -%d" % amount, Color(1.0, 0.86, 0.22, 1.0), 29, true, "boss")
					_update_visual_boss_hp(-amount)
				else:
					_animate_hero_hit(hero_card_info, Color(1.8, 0.35, 0.35, 1.0))
					_spawn_popup_over_hero(hero_card_info, "CRIT! -%d" % amount, Color(1.0, 0.36, 0.28, 1.0), 24, true)
				_shake_arena(12.0, 0.26)
				if not _headless:
					await get_tree().create_timer(0.18).timeout
			"unite_hit":
				AudioManager.play_sfx("sfx_heavy_strike")
				_animate_boss_hit(Color(2.5, 2.0, 0.8, 1.0))
				_spawn_popup_at(_boss_box.position + Vector2(120.0, 18.0), "UNITE -%d!" % amount, Color(1.0, 0.78, 0.26, 1.0), 30, true, "boss")
				_update_visual_boss_hp(-amount)
				_shake_arena(14.0, 0.30)
				if not _headless:
					await get_tree().create_timer(0.24).timeout
			"attack":
				AudioManager.play_sfx("sfx_sword_slash")
				_animate_raid_lunge(actor_name == boss_name, actor_card_info)
				if hits_boss:
					_animate_boss_hit(Color(2.1, 2.1, 2.1, 1.0))
					_spawn_popup_at(_boss_box.position + Vector2(120.0, 32.0), "-%d" % amount, Color(1.0, 0.96, 0.90, 1.0), 23, false, "boss")
					_update_visual_boss_hp(-amount)
				else:
					_animate_hero_hit(hero_card_info, Color(1.6, 0.35, 0.35, 1.0))
					_spawn_popup_over_hero(hero_card_info, "-%d" % amount, Color(1.0, 0.40, 0.36, 1.0), 21, false)
					_shake_arena(5.5, 0.16)
				if not _headless:
					await get_tree().create_timer(0.14).timeout
			"magic":
				AudioManager.play_sfx("sfx_rune_cast")
				_animate_raid_lunge(actor_name == boss_name, actor_card_info)
				if hits_boss:
					_animate_boss_hit(Color(0.7, 2.2, 2.5, 1.0))
					_spawn_popup_at(_boss_box.position + Vector2(120.0, 28.0), "-%d" % amount, Color(0.38, 0.92, 1.0, 1.0), 24, false, "boss")
					_update_visual_boss_hp(-amount)
				else:
					_animate_hero_hit(hero_card_info, Color(0.6, 1.6, 2.2, 1.0))
					_spawn_popup_over_hero(hero_card_info, "-%d" % amount, Color(0.45, 0.90, 1.0, 1.0), 21, false)
					_shake_arena(7.0, 0.18)
				if not _headless:
					await get_tree().create_timer(0.14).timeout
			"heal":
				AudioManager.play_sfx("sfx_magic_heal")
				_animate_hero_hit(hero_card_info, Color(0.55, 1.8, 0.75, 1.0))
				_spawn_popup_over_hero(hero_card_info, "+%d" % amount, Color(0.32, 0.96, 0.48, 1.0), 21, false)
				if not _headless:
					await get_tree().create_timer(0.12).timeout
			"miss":
				AudioManager.play_sfx("sfx_miss_whoosh")
				if hits_boss:
					_spawn_popup_at(_boss_box.position + Vector2(120.0, 36.0), "MISS", Color(0.76, 0.76, 0.80, 0.95), 19, false, "boss")
				else:
					_spawn_popup_over_hero(hero_card_info, "MISS", Color(0.76, 0.76, 0.80, 0.95), 18, false)
				if not _headless:
					await get_tree().create_timer(0.10).timeout

	if not _headless:
		await get_tree().create_timer(0.22).timeout


func _check_and_play_boss_phase_banners() -> void:
	var boss: Dictionary = _get_primary_boss()
	if boss.is_empty() or not bool(boss.get("alive", false)):
		return
	var phases: Array = boss.get("phases", [])
	if phases.is_empty():
		return
	var hp_pct: float = float(int(boss["hp"])) / float(maxi(1, int(boss["max_hp"])))
	for pi in range(1, phases.size()):
		if _triggered_phases.has(pi):
			continue
		var ph: Dictionary = phases[pi]
		var thresh: float = float(ph.get("hp_threshold_pct", ph.get("hp_threshold", 0.5)))
		if hp_pct <= thresh:
			_triggered_phases[pi] = true
			var ph_name: String = str(ph.get("name", "Phase %d" % (pi + 1)))
			var dlg: String = str(ph.get("dialogue", "%s unleashes full fury!" % str(boss["name"])))
			engine.battle_log.append(dlg)
			_boss_phase_lbl.text = ph_name
			AudioManager.play_sfx("sfx_war_horn")
			_shake_arena(12.0, 0.36)
			if not _headless:
				await _play_phase_banner("⚠  %s  ⚠" % ph_name.to_upper(), dlg)


func _play_unite_cutin(unite_name: String, fallback_text: String) -> void:
	for c in _unite_portraits_box.get_children():
		c.queue_free()

	var found_unite: Dictionary = {}
	for u_var in DataRegistry.unite_attacks:
		var u: Dictionary = u_var
		if str(u.get("name", "")) == unite_name:
			found_unite = u
			break

	var req_stars: Array = found_unite.get("required_stars", [])
	for sid_var in req_stars:
		var sid: String = str(sid_var)
		var frame: PanelContainer = PanelContainer.new()
		frame.add_theme_stylebox_override("panel", _make_compact_style(Color(0.08, 0.06, 0.11, 1.0), UITheme.BORDER_GOLD, 6, 3, 3, 3))
		var pt: TextureRect = TextureRect.new()
		pt.custom_minimum_size = Vector2(96, 96)
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pt.texture = DataRegistry.get_portrait_texture(sid)
		frame.add_child(pt)
		_unite_portraits_box.add_child(frame)

	_unite_name_lbl.text = unite_name.to_upper()
	_unite_callout_lbl.text = str(found_unite.get("dialogue", found_unite.get("callout", fallback_text)))

	_unite_overlay.visible = true
	_unite_strip.position = Vector2(-1280.0, 232.0)
	var tw_in: Tween = create_tween()
	tw_in.tween_property(_unite_strip, "position:x", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw_in.finished
	_shake_arena(9.0, 0.22)
	await get_tree().create_timer(0.95).timeout
	var tw_out: Tween = create_tween()
	tw_out.tween_property(_unite_strip, "position:x", 1280.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await tw_out.finished
	_unite_overlay.visible = false


func _play_phase_banner(title_text: String, body_text: String) -> void:
	_phase_title_lbl.text = title_text
	_phase_text_lbl.text = body_text
	_phase_overlay.visible = true
	_phase_overlay.modulate.a = 0.0
	_phase_panel.scale = Vector2(0.92, 0.92)
	_phase_panel.pivot_offset = _phase_panel.size * 0.5

	var tw_in: Tween = create_tween()
	tw_in.set_parallel(true)
	tw_in.tween_property(_phase_overlay, "modulate:a", 1.0, 0.20)
	tw_in.tween_property(_phase_panel, "scale", Vector2(1.0, 1.0), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw_in.finished
	await get_tree().create_timer(1.10).timeout
	var tw_out: Tween = create_tween()
	tw_out.tween_property(_phase_overlay, "modulate:a", 0.0, 0.22)
	await tw_out.finished
	_phase_overlay.visible = false


func _refresh_all() -> void:
	var boss: Dictionary = _get_primary_boss()
	var b_hp: int = int(boss.get("hp", 0))
	var b_max: int = maxi(1, int(boss.get("max_hp", 1)))
	_boss_name_lbl.text = "NIGHT RAID — %s" % str(boss.get("name", "Boss")).to_upper()
	_boss_hp_lbl.text = "HP  %d / %d" % [b_hp, b_max]
	_boss_bar.max_value = b_max
	_boss_bar.value = b_hp

	# Update phase subtitle
	var phases: Array = boss.get("phases", [])
	var hp_pct: float = float(b_hp) / float(b_max)
	var active_phase_name: String = "Phase I — Iron Vanguard"
	for pi in range(phases.size()):
		var ph: Dictionary = phases[pi]
		var thresh: float = float(ph.get("hp_threshold_pct", ph.get("hp_threshold", 1.0)))
		if hp_pct <= thresh or pi == 0:
			active_phase_name = str(ph.get("name", active_phase_name))
	_boss_phase_lbl.text = active_phase_name

	if b_hp <= 0 and _boss_sprite != null:
		_boss_sprite.modulate = Color(0.45, 0.35, 0.40, 0.45)

	_refresh_squad_tabs()
	_refresh_hero_cards()
	_refresh_log()


func _refresh_squad_tabs() -> void:
	for c in _squad_tabs_row.get_children():
		c.queue_free()

	_squad_alive_cache[engine.current_raid_squad] = _count_active_alive()
	var squad_titles: Array[String] = ["SQUAD 1 • VANGUARD", "SQUAD 2 • FLANK", "SQUAD 3 • RESERVE"]
	var total_tabs: int = maxi(3, engine.raid_squads.size())
	for idx in range(total_tabs):
		var exists: bool = idx < engine.raid_squads.size()
		var total_members: int = (engine.raid_squads[idx] as Array).size() if exists else 0
		var alive_cnt: int = int(_squad_alive_cache.get(idx, total_members)) if exists else 0
		var is_active: bool = exists and idx == engine.current_raid_squad
		var is_past: bool = exists and idx < engine.current_raid_squad

		var status_str: String = "EMPTY"
		var bdr: Color = Color(0.32, 0.30, 0.36, 0.7)
		var bg: Color = Color(0.08, 0.07, 0.11, 0.75)
		var col: Color = UITheme.TEXT_MUTED
		if is_active:
			status_str = "ACTIVE  •  %d/%d Alive" % [alive_cnt, total_members]
			bdr = Color(1.0, 0.88, 0.42, 1.0)
			bg = Color(0.28, 0.10, 0.14, 0.96)
			col = UITheme.TEXT_GOLD
		elif is_past:
			status_str = ("FALLEN  •  0/%d" % total_members) if alive_cnt == 0 else ("RELIEVED  •  %d/%d Alive" % [alive_cnt, total_members])
			bdr = UITheme.BORDER_CRIMSON
			bg = Color(0.14, 0.06, 0.08, 0.82)
			col = Color(0.85, 0.56, 0.56)
		elif exists:
			status_str = "STANDBY  •  %d/%d Ready" % [alive_cnt, total_members]
			bdr = UITheme.BORDER_GOLD
			bg = Color(0.11, 0.10, 0.16, 0.90)
			col = UITheme.TEXT_CREAM

		var tab: PanelContainer = PanelContainer.new()
		tab.size_flags_horizontal = SIZE_EXPAND_FILL
		tab.add_theme_stylebox_override("panel", _make_compact_style(bg, bdr, 5, 2 if is_active else 1, 10, 5))
		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		tab.add_child(hb)

		var label_title: String = squad_titles[idx] if idx < squad_titles.size() else ("SQUAD %d" % (idx + 1))
		var t_lbl: Label = UITheme.make_label(label_title, 13, col)
		t_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
		hb.add_child(t_lbl)
		var st_lbl: Label = UITheme.make_label(status_str, 13, col)
		hb.add_child(st_lbl)
		_squad_tabs_row.add_child(tab)


func _refresh_hero_cards() -> void:
	for c in _hero_grid.get_children():
		c.queue_free()
	_hero_cards.clear()

	# Arrange 2 columns x 3 rows: Left = Front (slots 0,1,2), Right = Back (slots 3,4,5)
	var ordered: Array[Dictionary] = []
	for r in range(3):
		if r < engine.allies.size():
			ordered.append(engine.allies[r])
		if r + 3 < engine.allies.size():
			ordered.append(engine.allies[r + 3])

	for a in ordered:
		var uid: String = str(a["uid"])
		var alive: bool = bool(a["alive"])
		var hp_val: int = int(a["hp"])
		var max_hp_val: int = maxi(1, int(a["max_hp"]))
		var hp_ratio: float = float(hp_val) / float(max_hp_val)

		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = SIZE_EXPAND_FILL
		card.size_flags_vertical = SIZE_EXPAND_FILL
		var bdr: Color = UITheme.BORDER_GOLD if alive else UITheme.BORDER_CRIMSON
		card.add_theme_stylebox_override("panel", _make_compact_style(UITheme.BG_CARD, bdr, 6, 2, 8, 6))

		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		var pt_frame: PanelContainer = PanelContainer.new()
		pt_frame.add_theme_stylebox_override("panel", _make_compact_style(Color(0.06, 0.05, 0.09, 1.0), bdr, 4, 2, 2, 2))
		hb.add_child(pt_frame)

		var pt: TextureRect = TextureRect.new()
		pt.custom_minimum_size = Vector2(58, 58)
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pt.texture = DataRegistry.get_portrait_texture(str(a["id"]))
		if not alive:
			pt.modulate = Color(0.42, 0.36, 0.42, 0.55)
		pt_frame.add_child(pt)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.size_flags_horizontal = SIZE_EXPAND_FILL
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 3)
		hb.add_child(vb)

		var row_ch: String = str(a["row"]).left(1).to_upper()
		vb.add_child(UITheme.make_label("%s [%s/%s]" % [str(a["name"]), row_ch, str(a["range"])], 14, UITheme.TEXT_GOLD if alive else UITheme.TEXT_MUTED))

		var hp_bar: ProgressBar = _make_hp_bar(max_hp_val, hp_val, false)
		hp_bar.custom_minimum_size = Vector2(0, 8)
		vb.add_child(hp_bar)

		var hp_col: Color = UITheme.HP_GREEN if hp_ratio > 0.45 else (UITheme.HP_WARN if hp_ratio > 0.22 else UITheme.HP_DANGER)
		var hp_lbl: Label = UITheme.make_label("HP %d/%d   MP %d/%d/%d/%d" % [
			hp_val, max_hp_val, int(a["mp"][0]), int(a["mp"][1]), int(a["mp"][2]), int(a["mp"][3])
		], 12, hp_col if alive else UITheme.HP_DANGER)
		vb.add_child(hp_lbl)

		_hero_grid.add_child(card)
		_hero_cards[uid] = {
			"card": card,
			"portrait": pt,
			"hp_bar": hp_bar,
			"hp_lbl": hp_lbl,
			"name": str(a["name"]),
			"id": str(a["id"]),
			"max_hp": max_hp_val,
		}


func _refresh_log() -> void:
	var start_idx: int = maxi(0, engine.battle_log.size() - 4)
	_log_lbl.text = "\n".join(engine.battle_log.slice(start_idx))


func _update_visual_boss_hp(delta: int) -> void:
	var boss: Dictionary = _get_primary_boss()
	if boss.is_empty():
		return
	var uid: String = str(boss["uid"])
	var max_hp_val: int = maxi(1, int(boss["max_hp"]))
	var cur: int = clampi(int(_visual_hp.get(uid, max_hp_val)) + delta, 0, max_hp_val)
	_visual_hp[uid] = cur
	_boss_bar.value = cur
	_boss_hp_lbl.text = "HP  %d / %d" % [cur, max_hp_val]


func _animate_raid_lunge(is_boss_actor: bool, hero_info: Dictionary) -> void:
	if _headless:
		return
	if is_boss_actor and _boss_box != null:
		var tw: Tween = create_tween()
		tw.tween_property(_boss_box, "position:x", _boss_base_pos.x + 48.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_boss_box, "position:x", _boss_base_pos.x, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif not hero_info.is_empty():
		var pt: Control = hero_info["portrait"]
		if is_instance_valid(pt):
			var tw: Tween = create_tween()
			tw.tween_property(pt, "modulate", Color(1.5, 1.4, 0.9, 1.0), 0.08)
			tw.tween_property(pt, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.12)


func _animate_boss_hit(flash_col: Color) -> void:
	if _headless or _boss_sprite == null or _boss_box == null:
		return
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(_boss_box, "position:x", _boss_base_pos.x - 22.0, 0.06)
	tw.tween_property(_boss_sprite, "modulate", flash_col, 0.06)
	tw.chain().set_parallel(true)
	tw.tween_property(_boss_box, "position:x", _boss_base_pos.x, 0.14).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_boss_sprite, "modulate", Color(1.6, 0.35, 0.35, 1.0), 0.08)
	tw.chain().tween_property(_boss_sprite, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.10)


func _animate_hero_hit(hero_info: Dictionary, flash_col: Color) -> void:
	if _headless or hero_info.is_empty():
		return
	var card: Control = hero_info["card"]
	if not is_instance_valid(card):
		return
	var tw: Tween = create_tween()
	tw.tween_property(card, "modulate", flash_col, 0.07)
	tw.tween_property(card, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.16)


func _spawn_popup_over_hero(hero_info: Dictionary, text: String, col: Color, font_size: int, is_big: bool) -> void:
	if hero_info.is_empty():
		return
	var card: Control = hero_info["card"]
	if not is_instance_valid(card):
		return
	var pos: Vector2 = card.global_position + Vector2(card.size.x * 0.5 - 90.0, -4.0)
	_spawn_popup_at(pos, text, col, font_size, is_big, str(hero_info["id"]))


func _spawn_popup_at(base_pos: Vector2, text: String, col: Color, font_size: int, is_big: bool, key: String) -> void:
	var stagger: int = int(_popup_offsets.get(key, 0))
	_popup_offsets[key] = (stagger + 1) % 3
	var start_pos: Vector2 = base_pos + Vector2(float((stagger - 1) * 26), float(stagger * -12))

	var lbl: Label = _make_outlined_label(text, font_size, col, 6 if is_big else 5)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = MOUSE_FILTER_IGNORE
	lbl.size = Vector2(200.0, 42.0)
	lbl.position = start_pos
	lbl.pivot_offset = Vector2(100.0, 21.0)
	_fx_layer.add_child(lbl)

	if _headless:
		lbl.queue_free()
		return

	var tw: Tween = create_tween()
	if is_big:
		lbl.scale = Vector2(1.45, 1.45)
		tw.tween_property(lbl, "scale", Vector2(1.0, 1.0), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", start_pos.y - (64.0 if is_big else 46.0), 0.82).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.34).set_delay(0.48)
	tw.chain().tween_callback(lbl.queue_free)


func _shake_arena(magnitude: float, duration: float) -> void:
	if _headless or _arena == null:
		return
	var tw: Tween = create_tween()
	var steps: int = 6
	var step_t: float = duration / float(steps)
	for i in range(steps):
		var decay: float = 1.0 - float(i) / float(steps)
		var sx: float = (magnitude if (i % 2 == 0) else -magnitude) * decay
		var sy: float = (magnitude * 0.45 if (i % 3 == 0) else -magnitude * 0.35) * decay
		tw.tween_property(_arena, "position", Vector2(sx, sy), step_t)
	tw.tween_property(_arena, "position", Vector2.ZERO, step_t)


func _find_hero_card(uid: String, hname: String) -> Dictionary:
	if uid != "" and _hero_cards.has(uid):
		return _hero_cards[uid]
	if hname != "":
		for k in _hero_cards.keys():
			var info: Dictionary = _hero_cards[k]
			if str(info["name"]) == hname:
				return info
	return {}


func _get_primary_boss() -> Dictionary:
	if engine.enemies.size() > 0:
		return engine.enemies[0]
	return {}


func _count_active_alive() -> int:
	var cnt: int = 0
	for a in engine.allies:
		if bool(a["alive"]):
			cnt += 1
	return cnt


func _make_outlined_label(text: String, size: int, col: Color, outline: int = 4) -> Label:
	var lbl: Label = UITheme.make_label(text, size, col)
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.06, 0.98))
	lbl.add_theme_constant_override("outline_size", outline)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.72))
	lbl.add_theme_constant_override("shadow_offset_x", 2)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	return lbl


func _make_hp_bar(max_val: int, cur_val: int, is_boss: bool) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = maxi(1, max_val)
	bar.value = clampi(cur_val, 0, maxi(1, max_val))
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.06, 0.11, 0.94)
	bg.border_color = UITheme.BORDER_GOLD if is_boss else Color(0.45, 0.38, 0.25, 0.85)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(3)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	var pct: float = float(cur_val) / float(maxi(1, max_val))
	if is_boss:
		fill.bg_color = Color(0.86, 0.16, 0.22, 1.0)
	else:
		fill.bg_color = UITheme.HP_GREEN if pct > 0.45 else (UITheme.HP_WARN if pct > 0.22 else UITheme.HP_DANGER)
	fill.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	return bar


func _make_compact_style(bg: Color, border: Color, radius: int, border_w: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb
