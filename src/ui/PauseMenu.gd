class_name PauseMenu
extends CanvasLayer
## Full Suikoden II-style JRPG Pause Menu:
## 6-Slot Party Formation Picker, Equipment Manager with Stat Diffs, Unite Attacks & Runes Compendium,
## Chronicle & Objectives, Side Quests Journal (24), 108 Stars Tablet with Portraits & Nyx Hints, Convoy Inventory, World Map Fast Travel, 12-Slot Save/Load, Settings.

signal closed()
signal side_quest_advanced(quest_id: String, result: Dictionary)

const STAT_KEYS: Array[String] = ["hp", "str", "def", "mag", "mdef", "spd", "skl", "lck"]
const STAT_LABELS: Dictionary = {
	"hp": "HP",
	"str": "STR",
	"def": "DEF",
	"mag": "MAG",
	"mdef": "MDEF",
	"spd": "SPD",
	"skl": "SKL",
	"lck": "LCK",
}
const EQUIP_SLOTS: Array[Array] = [
	["helm", "Helm"],
	["armor", "Armor"],
	["shield", "Shield"],
	["accessory", "Accessory"],
]

const BONDS_DIR_PATH: String = "res://data/dialogue/bonds"
const FALLBACK_BOND_PATHS: Array[String] = [
	"res://data/dialogue/bonds/core_18_bonds.json",
	"res://data/dialogue/bonds/heaven_19_36_bonds.json",
]

var _root: Control
var _frame: PanelContainer
var _scroll: ScrollContainer
var _content: VBoxContainer
var _title_lbl: Label
var _nav_summary_lbl: Label
var _title_btn: Button
var _close_btn: Button
var _nav_buttons: Dictionary = {}
var _tab_order: Array[String] = []
var _tab_callbacks: Dictionary = {}
var _active_tab: String = "party"
var _suppress_clear_refocus: bool = false
var _cached_bond_ids: Array[String] = []
var _bond_ids_loaded: bool = false

# Sub-state for tabs
var _formation_range_filter: String = "ALL"
var _formation_feedback_text: String = ""
var _formation_feedback_color: Color = UITheme.HP_GREEN
var _equip_star_id: String = ""
var _equip_slot_open: String = ""
var _equip_show_all_stars: bool = false
var _equip_feedback_text: String = ""
var _equip_feedback_color: Color = UITheme.HP_GREEN
var _compendium_mode: String = "unites"   # unites | party_runes | all_runes
var _combat_ref_expanded: bool = true
var _sq_status_filter: String = "all"     # all | in_progress | available | completed
var _sq_region_filter: String = "ALL"     # ALL | region name
var _stars_filter: String = "all"         # all | recruited | missing
var _items_filter: String = "all"         # all | consumable | armor | other
var _items_feedback_text: String = ""
var _items_feedback_color: Color = UITheme.HP_GREEN
var _heal_target_id: String = ""
var _save_feedback_text: String = ""


func _ready() -> void:
	layer = 40
	UITheme.load_window_theme()
	_build_ui()
	visible = false


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.02, 0.05, 0.82)
	_root.add_child(bg)

	_frame = PanelContainer.new()
	UITheme.style_panel(_frame)
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame.offset_left = 40
	_frame.offset_right = -40
	_frame.offset_top = 16
	_frame.offset_bottom = -16
	_root.add_child(_frame)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	_frame.add_child(hb)

	# Left Nav Column
	var nav: VBoxContainer = VBoxContainer.new()
	nav.custom_minimum_size = Vector2(236, 0)
	nav.add_theme_constant_override("separation", 3)
	hb.add_child(nav)
	nav.add_child(UITheme.make_label("THE ASHEN BANNER", 18, UITheme.TEXT_GOLD))

	var sq_total: int = DataRegistry.side_quests.size() if DataRegistry.side_quests.size() > 0 else 24
	var nav_defs: Array[Array] = [
		["party", "Party & Formation", _show_party],
		["equipment", "Equipment", _show_equipment],
		["compendium", "Unites & Runes", _show_unite_and_runes],
		["chronicle", "Chronicle & Goals", _show_chronicle],
		["side_quests", "Side Quests (%d)" % sq_total, _show_side_quests],
		["stars", "108 Stars Tablet", _show_stars],
		["items", "Convoy Inventory", _show_items],
		["world_map", "World Map Travel", _show_world_map],
		["save", "Save / Load (12)", _show_save],
		["settings", "Settings", _show_settings],
	]
	_tab_order.clear()
	_tab_callbacks.clear()
	for item_def in nav_defs:
		var tab_key: String = str(item_def[0])
		var tab_lbl: String = str(item_def[1])
		var tab_cb: Callable = item_def[2] as Callable
		_tab_order.append(tab_key)
		_tab_callbacks[tab_key] = tab_cb
		var b: Button = Button.new()
		b.text = tab_lbl
		b.custom_minimum_size = Vector2(0, 32)
		_style_compact_nav_button(b, UITheme.BORDER_GOLD, 14, 10, 4)
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_cursor")
			_switch_tab(tab_key, false)
		)
		nav.add_child(b)
		_nav_buttons[tab_key] = b

	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nav.add_child(spacer)

	var nav_hint: Label = UITheme.make_label("[Q/E] or [L1/R1]: Switch Tabs", 11, Color(0.76, 0.86, 0.96, 0.92))
	nav_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nav.add_child(nav_hint)

	_nav_summary_lbl = UITheme.make_label("", 12, UITheme.TEXT_MUTED)
	_nav_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nav.add_child(_nav_summary_lbl)

	var footer_hb: HBoxContainer = HBoxContainer.new()
	footer_hb.add_theme_constant_override("separation", 6)
	nav.add_child(footer_hb)

	_title_btn = Button.new()
	_title_btn.text = "Title"
	_title_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_btn.custom_minimum_size = Vector2(96, 34)
	_style_compact_nav_button(_title_btn, UITheme.BORDER_CRIMSON, 13, 8, 5)
	_title_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_confirm")
		close_menu(true)
		SceneRouter.goto_title()
	)
	footer_hb.add_child(_title_btn)

	_close_btn = Button.new()
	_close_btn.text = "Close [Esc]"
	_close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_close_btn.custom_minimum_size = Vector2(96, 34)
	_style_compact_nav_button(_close_btn, UITheme.BORDER_CRIMSON, 13, 8, 5)
	_close_btn.pressed.connect(close_menu)
	footer_hb.add_child(_close_btn)

	# Right Content Pane
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 10)
	hb.add_child(right_vb)
	_title_lbl = UITheme.make_label("Party Formation", 23, UITheme.TEXT_GOLD)
	right_vb.add_child(_title_lbl)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(_scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 8)
	_scroll.add_child(_content)

	_wire_nav_focus_chain()


func _wire_nav_focus_chain() -> void:
	var nav_list: Array[Button] = []
	for tab_key in _tab_order:
		var btn_v: Variant = _nav_buttons.get(tab_key, null)
		if btn_v is Button:
			var b: Button = btn_v as Button
			if is_instance_valid(b):
				nav_list.append(b)
	var count: int = nav_list.size()
	if count == 0:
		return
	for i in range(count):
		var cur: Button = nav_list[i]
		if i > 0:
			cur.focus_neighbor_top = cur.get_path_to(nav_list[i - 1])
		elif _close_btn != null and is_instance_valid(_close_btn):
			cur.focus_neighbor_top = cur.get_path_to(_close_btn)
		if i < count - 1:
			cur.focus_neighbor_bottom = cur.get_path_to(nav_list[i + 1])
		elif _title_btn != null and is_instance_valid(_title_btn):
			cur.focus_neighbor_bottom = cur.get_path_to(_title_btn)
	var first_nav: Button = nav_list[0]
	var last_nav: Button = nav_list[count - 1]
	if _title_btn != null and is_instance_valid(_title_btn):
		_title_btn.focus_neighbor_top = _title_btn.get_path_to(last_nav)
		_title_btn.focus_neighbor_bottom = _title_btn.get_path_to(first_nav)
		if _close_btn != null and is_instance_valid(_close_btn):
			_title_btn.focus_neighbor_right = _title_btn.get_path_to(_close_btn)
			_title_btn.focus_neighbor_left = _title_btn.get_path_to(_close_btn)
	if _close_btn != null and is_instance_valid(_close_btn):
		_close_btn.focus_neighbor_top = _close_btn.get_path_to(last_nav)
		_close_btn.focus_neighbor_bottom = _close_btn.get_path_to(first_nav)
		if _title_btn != null and is_instance_valid(_title_btn):
			_close_btn.focus_neighbor_left = _close_btn.get_path_to(_title_btn)


func _handle_menu_input(event: InputEvent) -> bool:
	if not visible or not is_inside_tree():
		return false
	var is_prev: bool = false
	var is_next: bool = false
	if event.is_action_pressed("ui_page_up"):
		is_prev = true
	elif event.is_action_pressed("ui_page_down"):
		is_next = true
	elif event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_Q or ke.physical_keycode == KEY_Q:
				is_prev = true
			elif ke.keycode == KEY_E or ke.physical_keycode == KEY_E:
				is_next = true
	elif event is InputEventJoypadButton:
		var jb: InputEventJoypadButton = event as InputEventJoypadButton
		if jb.pressed:
			if jb.button_index == JOY_BUTTON_LEFT_SHOULDER:
				is_prev = true
			elif jb.button_index == JOY_BUTTON_RIGHT_SHOULDER:
				is_next = true

	if is_prev:
		_cycle_tab(-1)
		get_viewport().set_input_as_handled()
		return true
	if is_next:
		_cycle_tab(1)
		get_viewport().set_input_as_handled()
		return true
	var is_cancel: bool = event.is_action_pressed("cancel") or event.is_action_pressed("ui_cancel")
	if not is_cancel and event is InputEventKey:
		var ke_esc: InputEventKey = event as InputEventKey
		if ke_esc.pressed and not ke_esc.echo and (ke_esc.keycode == KEY_ESCAPE or ke_esc.physical_keycode == KEY_ESCAPE):
			is_cancel = true
	if is_cancel:
		close_menu()
		get_viewport().set_input_as_handled()
		return true
	if (
		event.is_action_pressed("ui_up")
		or event.is_action_pressed("ui_down")
		or event.is_action_pressed("ui_left")
		or event.is_action_pressed("ui_right")
	):
		var vp: Viewport = get_viewport()
		if vp != null:
			var cur: Control = vp.gui_get_focus_owner()
			if cur == null or not is_instance_valid(cur) or not cur.is_visible_in_tree():
				_apply_focus_active_nav()
				vp.set_input_as_handled()
				return true
	return false


func _input(event: InputEvent) -> void:
	_handle_menu_input(event)


func _unhandled_input(event: InputEvent) -> void:
	_handle_menu_input(event)


func _switch_tab(tab_key: String, focus_nav: bool = false) -> void:
	if tab_key != "party":
		_formation_feedback_text = ""
	if tab_key != "equipment":
		_equip_feedback_text = ""
	if tab_key != "items":
		_items_feedback_text = ""
	if tab_key != "save":
		_save_feedback_text = ""
	_set_active_nav(tab_key)
	if _scroll != null:
		_scroll.scroll_vertical = 0
	if _tab_callbacks.has(tab_key):
		var cb: Callable = _tab_callbacks[tab_key] as Callable
		_suppress_clear_refocus = true
		cb.call()
		_suppress_clear_refocus = false
	if focus_nav:
		_focus_active_nav()
	else:
		call_deferred("_ensure_focus_valid")


func _cycle_tab(delta: int) -> void:
	if _tab_order.is_empty():
		return
	var idx: int = _tab_order.find(_active_tab)
	if idx < 0:
		idx = 0
	var next_idx: int = (idx + delta + _tab_order.size()) % _tab_order.size()
	AudioManager.play_sfx("sfx_cursor")
	_switch_tab(_tab_order[next_idx], true)


func _focus_active_nav() -> void:
	if not visible or not is_inside_tree():
		return
	call_deferred("_apply_focus_active_nav")


func _apply_focus_active_nav() -> void:
	if not visible or not is_inside_tree() or is_queued_for_deletion():
		return
	var btn_v: Variant = _nav_buttons.get(_active_tab, null)
	if btn_v is Button:
		var btn: Button = btn_v as Button
		if is_instance_valid(btn) and not btn.is_queued_for_deletion() and btn.visible and not btn.disabled and btn.is_inside_tree():
			btn.grab_focus()
			return
	if _close_btn != null and is_instance_valid(_close_btn) and _close_btn.is_inside_tree() and _close_btn.visible:
		_close_btn.grab_focus()


func _find_first_focusable_control(node: Node) -> Control:
	if node == null:
		return null
	for child in node.get_children():
		if child.is_queued_for_deletion():
			continue
		if child is BaseButton:
			var bb: BaseButton = child as BaseButton
			if bb.visible and not bb.disabled and bb.focus_mode != Control.FOCUS_NONE:
				return bb
		elif child is Slider:
			var sl: Slider = child as Slider
			if sl.visible and sl.editable and sl.focus_mode != Control.FOCUS_NONE:
				return sl
		var nested: Control = _find_first_focusable_control(child)
		if nested != null:
			return nested
	return null


func _ensure_focus_valid() -> void:
	if not visible or not is_inside_tree():
		return
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var cur: Control = vp.gui_get_focus_owner()
	if cur != null and is_instance_valid(cur) and not cur.is_queued_for_deletion() and cur.is_visible_in_tree():
		return
	var first_c: Control = _find_first_focusable_control(_content)
	if first_c != null:
		first_c.grab_focus()
		return
	_focus_active_nav()


func _style_compact_nav_button(btn: Button, accent: Color = UITheme.BORDER_GOLD, font_sz: int = 14, pad_x: int = 10, pad_y: int = 4) -> void:
	UITheme.style_button(btn, accent)
	btn.add_theme_font_size_override("font_size", font_sz)
	for state_name in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBox = btn.get_theme_stylebox(state_name)
		if sb is StyleBoxFlat:
			var flat: StyleBoxFlat = sb as StyleBoxFlat
			flat.content_margin_left = pad_x
			flat.content_margin_right = pad_x
			flat.content_margin_top = pad_y
			flat.content_margin_bottom = pad_y


func _apply_window_theme() -> void:
	if _frame != null:
		UITheme.style_panel(_frame)
	if _title_btn != null:
		_style_compact_nav_button(_title_btn, UITheme.BORDER_CRIMSON, 13, 8, 5)
	if _close_btn != null:
		_style_compact_nav_button(_close_btn, UITheme.BORDER_CRIMSON, 13, 8, 5)
	_set_active_nav(_active_tab)


func open_menu() -> void:
	AudioManager.play_sfx("sfx_menu_open")
	_bond_ids_loaded = false
	_apply_window_theme()
	visible = true
	_equip_slot_open = ""
	_equip_feedback_text = ""
	_items_feedback_text = ""
	_formation_feedback_text = ""
	_save_feedback_text = ""
	_refresh_nav_summary()
	_switch_tab("party", true)


func close_menu(silent: bool = false) -> void:
	if not silent:
		AudioManager.play_sfx("sfx_cancel")
	visible = false
	closed.emit()


func _set_active_nav(tab_key: String) -> void:
	_active_tab = tab_key
	for k_v in _nav_buttons.keys():
		var k: String = str(k_v)
		var btn: Button = _nav_buttons[k] as Button
		if k == tab_key:
			_style_compact_nav_button(btn, Color(1.0, 0.90, 0.50, 1.0), 14, 10, 4)
			btn.add_theme_color_override("font_color", UITheme.TEXT_GOLD)
		else:
			_style_compact_nav_button(btn, UITheme.BORDER_GOLD, 14, 10, 4)


func _refresh_nav_summary() -> void:
	if _nav_summary_lbl == null:
		return
	var sq_total: int = DataRegistry.side_quests.size()
	var sq_done: int = SideQuestEngine.get_completed_count()
	_nav_summary_lbl.text = "Stars: %d / 108\nQuests: %d / %d\nCastle: Tier %d\nPotch: %d\nTime: %s" % [
		GameState.get_star_count(),
		sq_done,
		sq_total,
		GameState.castle_tier,
		GameState.potch,
		_format_playtime(GameState.playtime_seconds),
	]


func _disable_subtree_buttons(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node is BaseButton:
		var btn: BaseButton = node as BaseButton
		btn.disabled = true
		btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.focus_mode = Control.FOCUS_NONE
		for conn: Dictionary in btn.pressed.get_connections():
			var cb: Callable = conn.get("callable", Callable())
			if cb.is_valid() and btn.pressed.is_connected(cb):
				btn.pressed.disconnect(cb)
	for child in node.get_children():
		_disable_subtree_buttons(child)


func _clear() -> void:
	for c in _content.get_children():
		_disable_subtree_buttons(c)
		if c is Control:
			(c as Control).visible = false
		c.queue_free()
	if not _suppress_clear_refocus and visible:
		call_deferred("_ensure_focus_valid")


func _format_playtime(seconds: float) -> String:
	var total: int = maxi(0, int(seconds))
	var hrs: int = int(total / 3600)
	var mins: int = int((total % 3600) / 60)
	var secs: int = total % 60
	return "%02d:%02d:%02d" % [hrs, mins, secs]


func _load_portrait_texture_safe(star_id: String) -> Texture2D:
	var clean_id: String = star_id.strip_edges()
	if clean_id != "":
		var direct_path: String = "res://assets/art/portraits/portrait_%s.png" % clean_id
		if ResourceLoader.exists(direct_path):
			var res: Resource = load(direct_path)
			if res is Texture2D:
				return res as Texture2D
		return DataRegistry.get_portrait_texture(clean_id)
	return null


func _make_portrait(star_id: String, sz: int = 56, silhouette: bool = false) -> TextureRect:
	var pt: TextureRect = TextureRect.new()
	pt.custom_minimum_size = Vector2(sz, sz)
	pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pt.texture = _load_portrait_texture_safe(star_id)
	if silhouette:
		pt.modulate = Color(0.16, 0.14, 0.22, 0.78)
	return pt


func _make_mini_portrait_badge(star_id: String, sz: int = 30) -> PanelContainer:
	var frame: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.09, 0.16, 0.96)
	sb.border_color = UITheme.BORDER_GOLD
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 1
	sb.content_margin_right = 1
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	frame.add_theme_stylebox_override("panel", sb)
	frame.custom_minimum_size = Vector2(sz + 2, sz + 2)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var sdef_v: Variant = DataRegistry.stars.get(star_id, {})
	var sdef: Dictionary = sdef_v as Dictionary if typeof(sdef_v) == TYPE_DICTIONARY else {}
	var star_name: String = str(sdef.get("name", star_id))
	frame.tooltip_text = star_name

	var tex: Texture2D = _load_portrait_texture_safe(star_id)
	if tex != null:
		var pt: TextureRect = TextureRect.new()
		pt.custom_minimum_size = Vector2(sz, sz)
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pt.texture = tex
		frame.add_child(pt)
	else:
		var initial: String = star_name.substr(0, 1).to_upper() if not star_name.is_empty() else "?"
		var fallback_lbl: Label = UITheme.make_label(initial, 12, UITheme.TEXT_GOLD)
		fallback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fallback_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		fallback_lbl.custom_minimum_size = Vector2(sz, sz)
		frame.add_child(fallback_lbl)
	return frame


func _difficulty_badge_color(diff_label: String) -> Color:
	match diff_label.strip_edges().to_lower():
		"story":
			return UITheme.HP_GREEN
		"tactician":
			return Color(1.0, 0.44, 0.38, 1.0)
		_:
			return UITheme.BORDER_GOLD


func _is_star_bonded(star_id: String) -> bool:
	if star_id == "":
		return false
	if GameState.get_bond_bonus(star_id) > 0.0:
		return true
	if (
		GameState.has_flag("flag_bond_" + star_id + "_max")
		or GameState.has_flag("played_bond_bond_" + star_id)
		or GameState.has_flag("played_scene_bond_" + star_id)
	):
		return true
	if star_id == "kaelen" and (
		GameState.has_flag("flag_bond_kaelen_willow_max")
		or GameState.has_flag("played_bond_bond_kaelen_willow")
		or GameState.has_flag("played_scene_bond_kaelen_willow")
	):
		return true
	return false


func _count_compatible_unites_for_star(star_id: String, active_ids: Array[String]) -> int:
	if star_id == "" or active_ids.is_empty():
		return 0
	var count: int = 0
	for u_v in DataRegistry.unite_attacks:
		if typeof(u_v) != TYPE_DICTIONARY:
			continue
		var u: Dictionary = u_v as Dictionary
		var reqs_v: Variant = u.get("required_stars", [])
		if typeof(reqs_v) != TYPE_ARRAY:
			continue
		var reqs: Array = reqs_v as Array
		if reqs.is_empty():
			continue
		var includes_star: bool = false
		var all_active: bool = true
		for rs_v in reqs:
			var rsid: String = str(rs_v)
			if rsid == star_id:
				includes_star = true
			if not active_ids.has(rsid):
				all_active = false
				break
		if includes_star and all_active:
			count += 1
	return count


func _collect_field_hp_healers() -> Dictionary:
	var single_healers: Array = []
	var party_healers: Array = []
	var full_healers: Array = []

	for iid_v in GameState.inventory.keys():
		var iid: String = str(iid_v)
		var qty: int = int(GameState.inventory.get(iid, 0))
		if qty <= 0:
			continue
		var it_v: Variant = DataRegistry.items.get(iid, {})
		if typeof(it_v) != TYPE_DICTIONARY:
			continue
		var it: Dictionary = it_v as Dictionary
		if str(it.get("category", "")) != "consumable":
			continue
		if not bool(it.get("usable_in_field", false)):
			continue
		var eff_v: Variant = it.get("effect", {})
		if typeof(eff_v) != TYPE_DICTIONARY:
			continue
		var eff: Dictionary = eff_v as Dictionary
		var etype: String = str(eff.get("type", ""))
		var target: String = str(eff.get("target", "single_ally"))
		var buy_price: int = int(it.get("buy_price", 0))
		var item_name: String = str(it.get("name", iid))

		if etype == "heal_hp":
			var amt: int = int(eff.get("amount", 0))
			if amt <= 0:
				continue
			var entry: Dictionary = {
				"id": iid,
				"name": item_name,
				"amount": amt,
				"buy_price": buy_price,
				"target": target,
				"is_full": false,
			}
			if target == "all_allies":
				party_healers.append(entry)
			else:
				single_healers.append(entry)
		elif etype == "full_heal_and_cleanse":
			full_healers.append({
				"id": iid,
				"name": item_name,
				"amount": 999999,
				"buy_price": buy_price,
				"target": target,
				"is_full": true,
			})

	var sort_by_power: Callable = func(a: Dictionary, b: Dictionary) -> bool:
		var aa: int = int(a.get("amount", 0))
		var ba: int = int(b.get("amount", 0))
		if aa != ba:
			return aa < ba
		var ap: int = int(a.get("buy_price", 0))
		var bp: int = int(b.get("buy_price", 0))
		if ap != bp:
			return ap < bp
		return str(a.get("id", "")) < str(b.get("id", ""))

	single_healers.sort_custom(sort_by_power)
	party_healers.sort_custom(sort_by_power)
	full_healers.sort_custom(sort_by_power)

	return {
		"single": single_healers,
		"party": party_healers,
		"full": full_healers,
	}


func field_heal_party_smart() -> Dictionary:
	var active_ids: Array[String] = GameState.get_active_party_ids()
	var wounded_any: bool = false
	var ko_count: int = 0
	for sid in active_ids:
		GameState._ensure_roster_entry(sid)
		var st: Dictionary = GameState.roster_state[sid]
		var calc: Dictionary = GameState.get_character_stats(sid)
		var max_hp: int = int(calc.get("max_hp", st.get("max_hp", 1)))
		st["max_hp"] = max_hp
		var cur_hp: int = int(st.get("hp", max_hp))
		if cur_hp <= 0:
			ko_count += 1
		elif cur_hp < max_hp:
			wounded_any = true

	if not wounded_any:
		if ko_count > 0:
			var ally_word: String = "ally is" if ko_count == 1 else "allies are"
			return {
				"healed_hp": 0,
				"allies_healed": 0,
				"items_used": 0,
				"summary": "%d %s KO'd — Revive KO'd allies with a Revival Herb or at an Inn!" % [ko_count, ally_word],
			}
		return {
			"healed_hp": 0,
			"allies_healed": 0,
			"items_used": 0,
			"summary": "Party already at full HP!",
		}

	var initial_healers: Dictionary = _collect_field_hp_healers()
	var has_any_healer: bool = (
		not (initial_healers["single"] as Array).is_empty()
		or not (initial_healers["party"] as Array).is_empty()
		or not (initial_healers["full"] as Array).is_empty()
	)
	if not has_any_healer:
		return {
			"healed_hp": 0,
			"allies_healed": 0,
			"items_used": 0,
			"summary": "No healing items in Bag.",
		}

	var total_healed_hp: int = 0
	var items_used: int = 0
	var allies_healed_map: Dictionary = {}
	var used_item_counts: Dictionary = {}
	var used_item_names: Dictionary = {}

	for _step: int in range(200):
		var wounded: Array = []
		for sid in active_ids:
			var st: Dictionary = GameState.roster_state[sid]
			var max_hp: int = int(st.get("max_hp", 1))
			var cur_hp: int = int(st.get("hp", max_hp))
			if cur_hp > 0 and cur_hp < max_hp:
				wounded.append({
					"id": sid,
					"missing": max_hp - cur_hp,
				})
		if wounded.is_empty():
			break

		var healers: Dictionary = _collect_field_hp_healers()
		var singles: Array = healers["single"] as Array
		var parties: Array = healers["party"] as Array
		var fulls: Array = healers["full"] as Array
		if singles.is_empty() and parties.is_empty() and fulls.is_empty():
			break

		# 1. Check if a party-wide restorative is genuinely efficient (3+ wounded & strong total value, or no single-target healers remain)
		var picked_party: Dictionary = {}
		if not parties.is_empty():
			if singles.is_empty():
				picked_party = parties[0] as Dictionary
			elif wounded.size() >= 3:
				for p_v in parties:
					var p_item: Dictionary = p_v as Dictionary
					var p_amt: int = int(p_item.get("amount", 0))
					var eff_total: int = 0
					for w_v in wounded:
						var wd: Dictionary = w_v as Dictionary
						eff_total += mini(int(wd.get("missing", 0)), p_amt)
					if float(eff_total) >= float(p_amt) * 2.5:
						picked_party = p_item
						break

		if not picked_party.is_empty():
			var pid: String = str(picked_party.get("id", ""))
			var pamt: int = int(picked_party.get("amount", 0))
			if not GameState.remove_item(pid, 1):
				break
			var step_healed: int = 0
			for w_v in wounded:
				var wd: Dictionary = w_v as Dictionary
				var wsid: String = str(wd.get("id", ""))
				var wst: Dictionary = GameState.roster_state[wsid]
				var wmax: int = int(wst.get("max_hp", 1))
				var wcur: int = int(wst.get("hp", wmax))
				var wnew: int = mini(wmax, wcur + pamt)
				var gain: int = wnew - wcur
				if gain > 0:
					wst["hp"] = wnew
					step_healed += gain
					allies_healed_map[wsid] = true
			total_healed_hp += step_healed
			items_used += 1
			used_item_counts[pid] = int(used_item_counts.get(pid, 0)) + 1
			used_item_names[pid] = str(picked_party.get("name", pid))
			continue

		# 2. Pick the most-wounded living ally and match the lowest-power item without wasting high-tier consumables
		wounded.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var ma: int = int(a.get("missing", 0))
			var mb: int = int(b.get("missing", 0))
			if ma != mb:
				return ma > mb
			return str(a.get("id", "")) < str(b.get("id", ""))
		)
		var target_w: Dictionary = wounded[0] as Dictionary
		var target_sid: String = str(target_w.get("id", ""))
		var missing_hp: int = int(target_w.get("missing", 0))

		var chosen_item: Dictionary = {}
		if not singles.is_empty():
			# Prefer lowest-power single-target healer whose heal covers the wound without big overheal (>= 65% utilized)
			for s_v in singles:
				var s_item: Dictionary = s_v as Dictionary
				var samt: int = int(s_item.get("amount", 0))
				if samt >= missing_hp and float(missing_hp) >= float(samt) * 0.65:
					chosen_item = s_item
					break
			# Otherwise choose the largest non-elixir healer whose power <= missing_hp (or at least 65% utilized)
			if chosen_item.is_empty():
				for idx: int in range(singles.size() - 1, -1, -1):
					var s_item: Dictionary = singles[idx] as Dictionary
					var samt: int = int(s_item.get("amount", 0))
					if float(missing_hp) >= float(samt) * 0.65:
						chosen_item = s_item
						break
			# Fallback for light scratches: always use the cheapest/lowest-power herb!
			if chosen_item.is_empty():
				chosen_item = singles[0] as Dictionary
		elif not fulls.is_empty():
			# Last resort only when no lower-tier single/party healers remain
			chosen_item = fulls[0] as Dictionary
		else:
			break

		var cid: String = str(chosen_item.get("id", ""))
		if not GameState.remove_item(cid, 1):
			break
		var tst: Dictionary = GameState.roster_state[target_sid]
		var tmax: int = int(tst.get("max_hp", 1))
		var tcur: int = int(tst.get("hp", tmax))
		var tnew: int = tmax if bool(chosen_item.get("is_full", false)) else mini(tmax, tcur + int(chosen_item.get("amount", 0)))
		var tgain: int = tnew - tcur
		if tgain > 0:
			tst["hp"] = tnew
			total_healed_hp += tgain
			allies_healed_map[target_sid] = true
		items_used += 1
		used_item_counts[cid] = int(used_item_counts.get(cid, 0)) + 1
		used_item_names[cid] = str(chosen_item.get("name", cid))

	var allies_healed: int = allies_healed_map.size()
	if items_used == 0 or total_healed_hp == 0:
		return {
			"healed_hp": 0,
			"allies_healed": 0,
			"items_used": 0,
			"summary": "No healing items in Bag.",
		}

	var breakdown_parts: Array[String] = []
	var used_keys: Array = used_item_counts.keys()
	used_keys.sort()
	for uk_v in used_keys:
		var uk: String = str(uk_v)
		breakdown_parts.append("%d× %s" % [int(used_item_counts.get(uk, 0)), str(used_item_names.get(uk, uk))])

	var ally_word: String = "ally" if allies_healed == 1 else "allies"
	var item_word: String = "item" if items_used == 1 else "items"
	var summary_txt: String = "✦ Field Heal: +%d HP across %d %s (%d %s: %s)." % [
		total_healed_hp,
		allies_healed,
		ally_word,
		items_used,
		item_word,
		", ".join(breakdown_parts),
	]
	return {
		"healed_hp": total_healed_hp,
		"allies_healed": allies_healed,
		"items_used": items_used,
		"summary": summary_txt,
	}


func _hp_color(cur_hp: int, max_hp: int) -> Color:
	var ratio: float = float(cur_hp) / float(maxi(1, max_hp))
	if ratio <= 0.25:
		return UITheme.HP_DANGER
	if ratio <= 0.55:
		return UITheme.HP_WARN
	return UITheme.HP_GREEN


func _get_recruited_playable_stars() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s_v in DataRegistry.stars_ordered:
		var sdef: Dictionary = s_v
		var sid: String = str(sdef.get("id", ""))
		if GameState.recruited_stars.has(sid) and bool(sdef.get("playable_in_battle", true)):
			out.append(sdef)
	return out


func _slot_label(slot_idx: int) -> String:
	return ("Front %d" % (slot_idx + 1)) if slot_idx < 3 else ("Back %d" % (slot_idx - 2))


# ==============================================================================
# TAB 1: INTERACTIVE 6-SLOT PARTY FORMATION MANAGER
# ==============================================================================

func _show_party() -> void:
	_clear()
	_refresh_nav_summary()
	var playable_cnt: int = _get_recruited_playable_stars().size()
	_title_lbl.text = "Party Formation (Front 1–3 / Back 4–6)  •  %d Combat Stars Ready" % playable_cnt

	_content.add_child(UITheme.make_label(
		"Click any slot to assign or swap from your recruited Stars!  Range [S]: Front only  •  [M]: Front or Back  •  [L]: Any row from Back.",
		13, UITheme.TEXT_MUTED
	))

	# Active Formation Synergy Auras Banner
	var active_auras: Array = GameState.get_active_formation_auras()
	var active_aura_ids: Dictionary = {}
	for aura_v in active_auras:
		if typeof(aura_v) == TYPE_DICTIONARY:
			var a_dict: Dictionary = aura_v as Dictionary
			active_aura_ids[str(a_dict.get("id", ""))] = true
	var all_aura_defs: Array = GameState.get_all_formation_aura_defs()

	var aura_banner := PanelContainer.new()
	var banner_border: Color = Color(1.0, 0.88, 0.42, 1.0) if not active_auras.is_empty() else Color(0.45, 0.40, 0.54, 0.85)
	UITheme.style_panel(aura_banner, banner_border)
	var aura_vb := VBoxContainer.new()
	aura_vb.add_theme_constant_override("separation", 6)
	aura_banner.add_child(aura_vb)

	var aura_hdr_txt: String = "✦ FORMATION SYNERGY AURAS  •  %d / %d Active" % [active_auras.size(), all_aura_defs.size()]
	aura_vb.add_child(UITheme.make_label(
		aura_hdr_txt,
		15, UITheme.TEXT_GOLD if not active_auras.is_empty() else UITheme.TEXT_MUTED
	))

	var aura_grid := GridContainer.new()
	aura_grid.columns = 2
	aura_grid.add_theme_constant_override("h_separation", 8)
	aura_grid.add_theme_constant_override("v_separation", 6)
	aura_vb.add_child(aura_grid)

	for def_v in all_aura_defs:
		if typeof(def_v) != TYPE_DICTIONARY:
			continue
		var adef: Dictionary = def_v as Dictionary
		var aid: String = str(adef.get("id", ""))
		var is_active: bool = active_aura_ids.has(aid)
		var a_card := PanelContainer.new()
		a_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var card_border: Color = Color(1.0, 0.88, 0.42, 1.0) if is_active else Color(0.36, 0.34, 0.44, 0.72)
		UITheme.style_panel(a_card, card_border)
		var ac_vb := VBoxContainer.new()
		ac_vb.add_theme_constant_override("separation", 2)
		a_card.add_child(ac_vb)

		var badge_str: String = "  [ACTIVE]" if is_active else ""
		var title_lbl: Label = UITheme.make_label(
			"%s %s%s" % [str(adef.get("icon", "✦")), str(adef.get("name", aid)), badge_str],
			14, Color(1.0, 0.92, 0.48, 1.0) if is_active else UITheme.TEXT_MUTED
		)
		ac_vb.add_child(title_lbl)

		if is_active:
			var desc_lbl: Label = UITheme.make_label(str(adef.get("description", "")), 13, UITheme.HP_GREEN)
			desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ac_vb.add_child(desc_lbl)
		else:
			var hint_lbl: Label = UITheme.make_label(
				"%s  •  Unlock: %s" % [str(adef.get("description", "")), str(adef.get("requirement", ""))],
				12, Color(0.64, 0.62, 0.72, 0.90)
			)
			hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ac_vb.add_child(hint_lbl)
		aura_grid.add_child(a_card)

	_content.add_child(aura_banner)

	# Squad Presets (I / II / III), 1-Click Field Heal & Auto-Build Balanced Squad Bar
	_append_squad_presets_bar()

	var ce_party: CastleEngine = CastleEngine.new()
	var active_party_ids: Array[String] = GameState.get_active_party_ids()

	var row_headers: Array[Array] = [
		["FRONT ROW (Vanguard — Slots 1 to 3)", 0, 3],
		["BACK ROW (Support & Ranged — Slots 4 to 6)", 3, 6],
	]
	for rh in row_headers:
		_content.add_child(UITheme.make_label(str(rh[0]), 15, UITheme.TEXT_GOLD))
		var start_i: int = int(rh[1])
		var end_i: int = int(rh[2])
		for i in range(start_i, end_i):
			var slot_idx: int = i
			var sid: String = GameState.party_formation[slot_idx]
			var row_lbl: String = _slot_label(slot_idx)
			var card := PanelContainer.new()
			UITheme.style_panel(card, UITheme.BORDER_GOLD if sid != "" else Color(0.42, 0.38, 0.48, 0.8))
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 12)
			card.add_child(hb)

			if sid != "":
				GameState._ensure_roster_entry(sid)
				var sdef: Dictionary = DataRegistry.stars.get(sid, {})
				var st: Dictionary = GameState.roster_state[sid]
				var calc: Dictionary = GameState.get_character_stats(sid)
				var cur_hp: int = int(st.get("hp", calc["max_hp"]))
				var max_hp: int = int(calc["max_hp"])
				var cur_mp: Array = st.get("mp", [0, 0, 0, 0])
				var rng_str: String = str(sdef.get("weapon_range", "S"))
				var wpn_lv: int = int(st.get("weapon_level", 1))
				var temper_info: Dictionary = ce_party.get_weapon_temper_info(sid)
				var star_num: int = int(sdef.get("star_number", 0))
				var constellation: String = str(sdef.get("constellation", ""))
				var star_title: String = str(sdef.get("title", ""))
				var is_bonded: bool = _is_star_bonded(sid)
				var unite_cnt: int = _count_compatible_unites_for_star(sid, active_party_ids)

				hb.add_child(_make_portrait(sid, 58, false))

				var info_vb := VBoxContainer.new()
				info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				info_vb.add_theme_constant_override("separation", 3)
				hb.add_child(info_vb)

				var role_lbl: String = str(sdef.get("role", "")).capitalize()
				var head_txt: String = "[%s] %s  Lv.%d  •  %s  •  %s Lv.%d [%s]" % [
					row_lbl,
					str(sdef.get("name", sid)),
					int(st.get("level", 1)),
					role_lbl if role_lbl != "" else "Hero",
					str(sdef.get("weapon_name", "Weapon")),
					wpn_lv,
					rng_str,
				]
				var head_lbl: Label = UITheme.make_label(head_txt, 15, UITheme.TEXT_GOLD)
				head_lbl.clip_text = true
				head_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				info_vb.add_child(head_lbl)

				var stat_hb := HBoxContainer.new()
				stat_hb.add_theme_constant_override("separation", 12)
				info_vb.add_child(stat_hb)
				stat_hb.add_child(UITheme.make_label("HP %d/%d" % [cur_hp, max_hp], 14, _hp_color(cur_hp, max_hp)))
				var stat_detail_lbl: Label = UITheme.make_label(
					"STR %d  DEF %d  MAG %d  SPD %d  |  Rune MP %d/%d/%d/%d" % [
						int(calc["str"]), int(calc["def"]), int(calc["mag"]), int(calc["spd"]),
						int(cur_mp[0]) if cur_mp.size() > 0 else 0,
						int(cur_mp[1]) if cur_mp.size() > 1 else 0,
						int(cur_mp[2]) if cur_mp.size() > 2 else 0,
						int(cur_mp[3]) if cur_mp.size() > 3 else 0,
					],
					13, UITheme.TEXT_CREAM
				)
				stat_detail_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				stat_detail_lbl.clip_text = true
				stat_detail_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				stat_hb.add_child(stat_detail_lbl)

				# Compact Star Bio & Bond Quick-Peek Strip
				var bio_hb: HBoxContainer = HBoxContainer.new()
				bio_hb.add_theme_constant_override("separation", 6)
				info_vb.add_child(bio_hb)

				var bio_text: String = "#%03d %s" % [star_num, constellation if constellation != "" else "Star of Destiny"]
				if star_title != "":
					bio_text += " — %s" % star_title
				var bio_lbl: Label = UITheme.make_label(bio_text, 12, Color(0.74, 0.86, 0.98, 0.95))
				bio_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				bio_lbl.clip_text = true
				bio_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				bio_lbl.tooltip_text = bio_text
				bio_hb.add_child(bio_lbl)

				var bond_pill: PanelContainer = _make_legend_pill(
					"★ Bonded" if is_bonded else "Unbonded",
					UITheme.TEXT_GOLD if is_bonded else Color(0.54, 0.52, 0.62, 1.0)
				)
				bio_hb.add_child(bond_pill)

				var wpn_tag: String = "Wpn Lv.%d" % wpn_lv
				var wpn_col: Color = Color(0.68, 0.78, 0.92, 1.0)
				if not temper_info.is_empty():
					var t_icon: String = str(temper_info.get("icon", "✦"))
					var t_name: String = str(temper_info.get("name", "")).split(" ")[0]
					wpn_tag = "Wpn Lv.%d %s %s" % [wpn_lv, t_icon, t_name]
					wpn_col = Color(1.0, 0.68, 0.34, 1.0)
				bio_hb.add_child(_make_legend_pill(wpn_tag, wpn_col))

				var unite_tag: String = "⚔ %d Unite%s" % [unite_cnt, "" if unite_cnt == 1 else "s"]
				bio_hb.add_child(_make_legend_pill(
					unite_tag,
					UITheme.HP_GREEN if unite_cnt > 0 else Color(0.50, 0.48, 0.58, 1.0)
				))

				var btn_box := HBoxContainer.new()
				btn_box.add_theme_constant_override("separation", 6)
				hb.add_child(btn_box)

				var pick_b := Button.new()
				pick_b.text = "Swap Star"
				UITheme.style_button(pick_b)
				pick_b.pressed.connect(func():
					AudioManager.play_sfx("sfx_cursor")
					_show_formation_picker(slot_idx)
				)
				btn_box.add_child(pick_b)

				var equip_b := Button.new()
				equip_b.text = "Equip"
				UITheme.style_button(equip_b)
				equip_b.pressed.connect(func():
					AudioManager.play_sfx("sfx_cursor")
					_equip_star_id = sid
					_equip_slot_open = ""
					_set_active_nav("equipment")
					_show_equipment()
				)
				btn_box.add_child(equip_b)
			else:
				var empty_lbl := UITheme.make_label("[%s] — Empty Slot — Click Assign to add a Star of Destiny" % row_lbl, 15, UITheme.TEXT_MUTED)
				empty_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				hb.add_child(empty_lbl)

				var add_b := Button.new()
				add_b.text = "+ Assign Star"
				UITheme.style_button(add_b)
				add_b.pressed.connect(func():
					AudioManager.play_sfx("sfx_cursor")
					_show_formation_picker(slot_idx)
				)
				hb.add_child(add_b)

			_content.add_child(card)


func _show_formation_picker(slot_idx: int) -> void:
	_clear()
	var current_sid: String = GameState.party_formation[slot_idx]
	var cur_name: String = str(DataRegistry.stars.get(current_sid, {}).get("name", "Empty")) if current_sid != "" else "Empty"
	_title_lbl.text = "Select Star for %s (Currently: %s)" % [_slot_label(slot_idx), cur_name]

	# Top action + range filter row
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 8)
	_content.add_child(top_hb)

	var back_b := Button.new()
	back_b.text = "← Back to Formation"
	UITheme.style_button(back_b)
	back_b.pressed.connect(func():
		AudioManager.play_sfx("sfx_cancel")
		_show_party()
	)
	top_hb.add_child(back_b)

	if current_sid != "" and GameState.get_active_party_ids().size() > 1:
		var clr_b := Button.new()
		clr_b.text = "Clear Slot"
		UITheme.style_button(clr_b, UITheme.BORDER_CRIMSON)
		clr_b.pressed.connect(func():
			AudioManager.play_sfx("sfx_cancel")
			GameState.set_formation_slot(slot_idx, "")
			_show_party()
		)
		top_hb.add_child(clr_b)

	var spc := Control.new()
	spc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(spc)

	for rkey in ["ALL", "S", "M", "L"]:
		var rk: String = rkey
		var fb := Button.new()
		fb.text = "All Ranges" if rk == "ALL" else "Range %s" % rk
		UITheme.style_button(fb, Color(1.0, 0.90, 0.45) if _formation_range_filter == rk else UITheme.BORDER_GOLD)
		fb.pressed.connect(func():
			AudioManager.play_sfx("sfx_cursor")
			_formation_range_filter = rk
			_show_formation_picker(slot_idx)
		)
		top_hb.add_child(fb)

	var playable: Array[Dictionary] = _get_recruited_playable_stars()
	var shown_count: int = 0
	for sdef in playable:
		var sid: String = str(sdef.get("id", ""))
		var rng_str: String = str(sdef.get("weapon_range", "S"))
		if _formation_range_filter != "ALL" and rng_str != _formation_range_filter:
			continue
		shown_count += 1
		GameState._ensure_roster_entry(sid)
		var st: Dictionary = GameState.roster_state[sid]
		var calc: Dictionary = GameState.get_character_stats(sid)

		var existing_slot: int = -1
		for idx in range(GameState.MAX_PARTY_SIZE):
			if GameState.party_formation[idx] == sid:
				existing_slot = idx
				break

		var on_dispatch: bool = GameState.has_flag("dispatch_star_busy_" + sid)
		var card := PanelContainer.new()
		var border_col: Color = Color(0.98, 0.85, 0.42) if existing_slot == slot_idx else (Color(0.56, 0.44, 0.28, 0.85) if on_dispatch else (Color(0.45, 0.78, 0.95) if existing_slot >= 0 else UITheme.BORDER_GOLD))
		UITheme.style_panel(card, border_col)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		hb.add_child(_make_portrait(sid, 48, false))

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 2)
		hb.add_child(vb)

		var tag: String = ""
		if on_dispatch:
			tag = "  [ON DISPATCH]"
		elif existing_slot == slot_idx:
			tag = "  [CURRENT]"
		elif existing_slot >= 0:
			tag = "  [IN %s]" % _slot_label(existing_slot).to_upper()

		vb.add_child(UITheme.make_label(
			"%s — Lv.%d  •  Range [%s]  •  %s%s" % [
				str(sdef.get("name", sid)),
				int(st.get("level", 1)),
				rng_str,
				str(sdef.get("title", "")),
				tag,
			],
			15, UITheme.TEXT_MUTED if on_dispatch else (UITheme.TEXT_GOLD if existing_slot >= 0 else UITheme.TEXT_CREAM)
		))
		vb.add_child(UITheme.make_label(
			"HP %d/%d  |  STR %d  DEF %d  MAG %d  SPD %d  |  Wpn Lv.%d" % [
				int(st.get("hp", calc["max_hp"])), int(calc["max_hp"]),
				int(calc["str"]), int(calc["def"]), int(calc["mag"]), int(calc["spd"]),
				int(st.get("weapon_level", 1)),
			],
			13, UITheme.TEXT_MUTED
		))

		var choose_b := Button.new()
		if on_dispatch:
			choose_b.text = "On Dispatch"
			choose_b.disabled = true
			choose_b.tooltip_text = "This Star is currently away on a Caravan Dispatch mission."
		elif existing_slot == slot_idx:
			choose_b.text = "Selected"
			choose_b.disabled = true
		elif existing_slot >= 0:
			choose_b.text = "Swap In"
		else:
			choose_b.text = "Assign"
		UITheme.style_button(choose_b, Color(0.42, 0.36, 0.28, 0.85) if on_dispatch else UITheme.BORDER_GOLD)
		var picked_sid: String = sid
		var old_slot: int = existing_slot
		choose_b.pressed.connect(func():
			if GameState.has_flag("dispatch_star_busy_" + picked_sid):
				AudioManager.play_sfx("sfx_error")
				return
			AudioManager.play_sfx("sfx_confirm")
			_assign_or_swap_formation(slot_idx, picked_sid, old_slot)
			_show_party()
		)
		hb.add_child(choose_b)
		_content.add_child(card)

	if shown_count == 0:
		_content.add_child(UITheme.make_label("No recruited battle-playable Stars match Range '%s'." % _formation_range_filter, 15, UITheme.TEXT_MUTED))


func _assign_or_swap_formation(target_slot: int, picked_sid: String, old_slot: int) -> void:
	if picked_sid != "" and GameState.has_flag("dispatch_star_busy_" + picked_sid):
		return
	var displaced_sid: String = GameState.party_formation[target_slot]
	if old_slot >= 0 and old_slot != target_slot and displaced_sid != "":
		# Clean swap between two party slots!
		GameState.party_formation[old_slot] = displaced_sid
		GameState.party_formation[target_slot] = picked_sid
		EventBus.party_changed.emit()
	else:
		GameState.set_formation_slot(target_slot, picked_sid)


func _preset_star_summary(slot_idx: int) -> String:
	if slot_idx < 0 or slot_idx >= GameState.formation_presets.size():
		return "Empty preset slot"
	var p_v: Variant = GameState.formation_presets[slot_idx]
	if typeof(p_v) != TYPE_ARRAY:
		return "Empty preset slot"
	var p_arr: Array = p_v as Array
	var names: Array[String] = []
	for sid_v in p_arr:
		var sid: String = str(sid_v)
		if sid == "":
			continue
		var sdef_v: Variant = DataRegistry.stars.get(sid, {})
		var sdef: Dictionary = sdef_v as Dictionary if typeof(sdef_v) == TYPE_DICTIONARY else {}
		names.append(str(sdef.get("name", sid)).split(" ")[0])
	if names.is_empty():
		return "Empty preset slot"
	return ", ".join(names)


func _append_squad_presets_bar() -> void:
	var presets_panel: PanelContainer = PanelContainer.new()
	UITheme.style_panel(presets_panel, UITheme.BORDER_GOLD)
	var p_vb: VBoxContainer = VBoxContainer.new()
	p_vb.add_theme_constant_override("separation", 6)
	presets_panel.add_child(p_vb)

	var hdr_hb: HBoxContainer = HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 8)
	p_vb.add_child(hdr_hb)

	var hdr_lbl: Label = UITheme.make_label("⚑ SQUAD PRESETS & QUICK-SORT", 14, UITheme.TEXT_GOLD)
	hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_lbl.clip_text = true
	hdr_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hdr_hb.add_child(hdr_lbl)

	var heal_b: Button = Button.new()
	heal_b.name = "FieldHealPartyBtn"
	heal_b.text = "✦ Field Heal Party"
	heal_b.tooltip_text = "Smartly heals living wounded party members using the lowest-tier healing items in your Bag."
	_style_compact_nav_button(heal_b, UITheme.HP_GREEN, 14, 10, 5)
	heal_b.add_theme_color_override("font_color", Color(0.64, 0.98, 0.72, 1.0))
	heal_b.pressed.connect(func() -> void:
		var res: Dictionary = field_heal_party_smart()
		var used_n: int = int(res.get("items_used", 0))
		var sum_txt: String = str(res.get("summary", ""))
		if used_n > 0:
			AudioManager.play_sfx("sfx_magic_heal")
			_formation_feedback_color = UITheme.HP_GREEN
		elif sum_txt.contains("full HP"):
			AudioManager.play_sfx("sfx_cursor")
			_formation_feedback_color = UITheme.TEXT_GOLD
		else:
			AudioManager.play_sfx("sfx_cancel")
			_formation_feedback_color = UITheme.HP_WARN
		_formation_feedback_text = sum_txt
		_show_party()
	)
	hdr_hb.add_child(heal_b)

	var auto_b: Button = Button.new()
	auto_b.text = "★ Auto-Build Balanced Squad"
	auto_b.custom_minimum_size = Vector2(238, 34)
	auto_b.tooltip_text = "Automatically builds an optimal 3-Front / 3-Back party maximizing Synergy Auras."
	_style_compact_nav_button(auto_b, Color(1.0, 0.88, 0.42, 1.0), 13, 14, 5)
	auto_b.add_theme_color_override("font_color", UITheme.TEXT_GOLD)
	auto_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_confirm")
		var res: Dictionary = GameState.auto_sort_optimal_party()
		if bool(res.get("ok", false)):
			var auras_v: Variant = res.get("active_auras", [])
			var auras_arr: Array = auras_v as Array if typeof(auras_v) == TYPE_ARRAY else []
			var aura_names: Array[String] = []
			for a_v in auras_arr:
				if typeof(a_v) == TYPE_DICTIONARY:
					var ad: Dictionary = a_v as Dictionary
					aura_names.append(str(ad.get("name", "")))
			var aura_note: String = "  •  Active Auras: %s" % ", ".join(aura_names) if not aura_names.is_empty() else ""
			_formation_feedback_text = "★ Auto-built balanced squad (%d Stars)%s" % [GameState.get_active_party_ids().size(), aura_note]
			_formation_feedback_color = UITheme.HP_GREEN
		else:
			_formation_feedback_text = "No combat-ready Stars available to auto-sort."
			_formation_feedback_color = UITheme.TEXT_MUTED
		_show_party()
	)
	hdr_hb.add_child(auto_b)

	var preset_grid: GridContainer = GridContainer.new()
	preset_grid.columns = 3
	preset_grid.add_theme_constant_override("h_separation", 8)
	preset_grid.add_theme_constant_override("v_separation", 6)
	p_vb.add_child(preset_grid)

	var romans: Array[String] = ["I", "II", "III"]
	for idx in range(3):
		var slot_idx: int = idx
		var roman: String = romans[slot_idx]
		var saved_cnt: int = GameState.get_formation_preset_count(slot_idx)
		var summary_names: String = _preset_star_summary(slot_idx)

		var slot_card: PanelContainer = PanelContainer.new()
		slot_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var card_border: Color = Color(0.54, 0.78, 0.98, 0.92) if saved_cnt > 0 else Color(0.36, 0.34, 0.44, 0.75)
		UITheme.style_panel(slot_card, card_border)
		slot_card.tooltip_text = "Preset %s (%d/6 Stars): %s" % [roman, saved_cnt, summary_names]

		var card_hb: HBoxContainer = HBoxContainer.new()
		card_hb.add_theme_constant_override("separation", 6)
		slot_card.add_child(card_hb)

		var lbl_vb: VBoxContainer = VBoxContainer.new()
		lbl_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_vb.add_theme_constant_override("separation", 1)
		card_hb.add_child(lbl_vb)

		lbl_vb.add_child(UITheme.make_label(
			"Preset %s" % roman,
			13, UITheme.TEXT_GOLD if saved_cnt > 0 else UITheme.TEXT_CREAM
		))
		var status_txt: String = "%d / 6 Stars" % saved_cnt if saved_cnt > 0 else "Empty"
		lbl_vb.add_child(UITheme.make_label(
			status_txt,
			12, UITheme.HP_GREEN if saved_cnt > 0 else UITheme.TEXT_MUTED
		))

		var save_b: Button = Button.new()
		save_b.text = "Save"
		save_b.tooltip_text = "Save current formation to Preset %s" % roman
		UITheme.style_button(save_b)
		save_b.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_confirm")
			if GameState.save_formation_preset(slot_idx):
				var new_cnt: int = GameState.get_formation_preset_count(slot_idx)
				_formation_feedback_text = "Saved Preset %s (%d / 6 Stars)." % [roman, new_cnt]
				_formation_feedback_color = UITheme.TEXT_GOLD
			else:
				_formation_feedback_text = "Could not save Preset %s." % roman
				_formation_feedback_color = UITheme.HP_DANGER
			_show_party()
		)
		card_hb.add_child(save_b)

		var load_b: Button = Button.new()
		load_b.text = "Load"
		load_b.disabled = (saved_cnt == 0)
		load_b.tooltip_text = ("Load Preset %s: %s" % [roman, summary_names]) if saved_cnt > 0 else ("Preset %s is empty" % roman)
		UITheme.style_button(load_b, Color(0.54, 0.78, 0.98, 1.0) if saved_cnt > 0 else UITheme.BORDER_GOLD)
		load_b.pressed.connect(func() -> void:
			var res: Dictionary = GameState.load_formation_preset(slot_idx)
			if bool(res.get("ok", false)):
				AudioManager.play_sfx("sfx_confirm")
				var loaded_n: int = int(res.get("loaded_count", 0))
				var aura_cnt: int = GameState.get_active_formation_auras().size()
				_formation_feedback_text = "Loaded Preset %s (%d Stars)  •  %d Synergy Aura%s active." % [
					roman, loaded_n, aura_cnt, "" if aura_cnt == 1 else "s"
				]
				_formation_feedback_color = UITheme.HP_GREEN
			else:
				AudioManager.play_sfx("sfx_cancel")
				_formation_feedback_text = "Preset %s has no available battle Stars." % roman
				_formation_feedback_color = UITheme.HP_WARN
			_show_party()
		)
		card_hb.add_child(load_b)

		preset_grid.add_child(slot_card)

	if _formation_feedback_text != "":
		var fb_lbl: Label = UITheme.make_label(_formation_feedback_text, 13, _formation_feedback_color)
		fb_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		p_vb.add_child(fb_lbl)

	_content.add_child(presets_panel)


# ==============================================================================
# TAB 2: EQUIPMENT MANAGER WITH LIVE STAT-DIFF PREVIEWS
# ==============================================================================

func _item_matches_equip_slot(item_def: Dictionary, eq_slot: String) -> bool:
	if str(item_def.get("category", "")) != "armor":
		return false
	var islot: String = str(item_def.get("slot", ""))
	if eq_slot == "armor":
		return islot == "body" or islot == "armor"
	return islot == eq_slot


func _get_item_stat_value(stats_dict: Dictionary, stat_key: String) -> int:
	if stat_key == "str":
		return int(stats_dict.get("str", stats_dict.get("atk", 0)))
	if stat_key == "lck":
		return int(stats_dict.get("lck", stats_dict.get("luck", 0)))
	return int(stats_dict.get(stat_key, 0))


func _format_stat_bonuses(stats_dict: Dictionary) -> String:
	var parts: Array[String] = []
	for k in STAT_KEYS:
		var v: int = _get_item_stat_value(stats_dict, k)
		if v != 0:
			var sign_s: String = "+" if v > 0 else ""
			parts.append("%s %s%d" % [str(STAT_LABELS.get(k, k.to_upper())), sign_s, v])
	return ", ".join(parts) if not parts.is_empty() else "No stat bonuses"


func _compute_equip_diff(cur_item_id: String, cand_item_id: String) -> Dictionary:
	var cur_stats: Dictionary = DataRegistry.items.get(cur_item_id, {}).get("stats", {}) if cur_item_id != "" else {}
	var cand_stats: Dictionary = DataRegistry.items.get(cand_item_id, {}).get("stats", {}) if cand_item_id != "" else {}
	var diffs: Dictionary = {}
	for k in STAT_KEYS:
		var d: int = _get_item_stat_value(cand_stats, k) - _get_item_stat_value(cur_stats, k)
		if d != 0:
			diffs[k] = d
	return diffs


func _show_equipment() -> void:
	_clear()
	_refresh_nav_summary()
	_title_lbl.text = "Equipment Manager — Helm, Armor, Shield & Accessory"

	var candidates: Array[String] = []
	if _equip_show_all_stars:
		for sdef in _get_recruited_playable_stars():
			candidates.append(str(sdef["id"]))
	else:
		candidates = GameState.get_active_party_ids()

	if candidates.is_empty():
		_content.add_child(UITheme.make_label("No active party members available.", 16, UITheme.TEXT_MUTED))
		return

	if _equip_star_id == "" or not candidates.has(_equip_star_id):
		_equip_star_id = candidates[0]

	# Party member selector strip
	var sel_bar := HBoxContainer.new()
	sel_bar.add_theme_constant_override("separation", 6)
	_content.add_child(sel_bar)

	var toggle_all := Button.new()
	toggle_all.text = "Showing: All Stars" if _equip_show_all_stars else "Showing: Active Party"
	UITheme.style_button(toggle_all)
	toggle_all.pressed.connect(func():
		AudioManager.play_sfx("sfx_cursor")
		_equip_show_all_stars = not _equip_show_all_stars
		_equip_slot_open = ""
		_equip_feedback_text = ""
		_show_equipment()
	)
	sel_bar.add_child(toggle_all)

	var char_grid := GridContainer.new()
	char_grid.columns = 6
	char_grid.add_theme_constant_override("h_separation", 6)
	char_grid.add_theme_constant_override("v_separation", 6)
	_content.add_child(char_grid)

	for sid in candidates:
		var s_id: String = sid
		var sname: String = str(DataRegistry.stars.get(s_id, {}).get("name", s_id))
		var short_name: String = sname.split(" ")[0]
		var cb := Button.new()
		cb.text = short_name
		var is_sel: bool = (s_id == _equip_star_id)
		UITheme.style_button(cb, Color(1.0, 0.90, 0.45) if is_sel else UITheme.BORDER_GOLD)
		if is_sel:
			cb.add_theme_color_override("font_color", UITheme.TEXT_GOLD)
		cb.pressed.connect(func():
			AudioManager.play_sfx("sfx_cursor")
			_equip_star_id = s_id
			_equip_slot_open = ""
			_equip_feedback_text = ""
			_show_equipment()
		)
		char_grid.add_child(cb)

	# Selected character header & current stats
	GameState._ensure_roster_entry(_equip_star_id)
	var sdef: Dictionary = DataRegistry.stars.get(_equip_star_id, {})
	var st: Dictionary = GameState.roster_state[_equip_star_id]
	var calc: Dictionary = GameState.get_character_stats(_equip_star_id)
	var eq: Dictionary = st.get("equipment", {"helm": "", "armor": "", "shield": "", "accessory": ""})

	var hero_card := PanelContainer.new()
	UITheme.style_panel(hero_card, UITheme.BORDER_GOLD)
	var hero_hb := HBoxContainer.new()
	hero_hb.add_theme_constant_override("separation", 14)
	hero_card.add_child(hero_hb)
	hero_hb.add_child(_make_portrait(_equip_star_id, 68, false))

	var hero_vb := VBoxContainer.new()
	hero_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_vb.add_theme_constant_override("separation", 4)
	hero_hb.add_child(hero_vb)
	var ce_eq: CastleEngine = CastleEngine.new()
	var temper_info: Dictionary = ce_eq.get_weapon_temper_info(_equip_star_id)
	var temper_suffix: String = ""
	if not temper_info.is_empty():
		temper_suffix = "  •  %s %s (%s)" % [
			str(temper_info.get("icon", "✦")),
			str(temper_info.get("name", "")),
			str(temper_info.get("bonus_label", "")),
		]
	var hero_title_lbl := UITheme.make_label(
		"%s  Lv.%d  —  %s (Lv.%d, Range %s)%s" % [
			str(sdef.get("name", _equip_star_id)),
			int(st.get("level", 1)),
			str(sdef.get("weapon_name", "Weapon")),
			int(st.get("weapon_level", 1)),
			str(sdef.get("weapon_range", "S")),
			temper_suffix,
		],
		17, UITheme.TEXT_GOLD
	)
	hero_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hero_vb.add_child(hero_title_lbl)
	var hero_stat_lbl := UITheme.make_label(
		"Max HP %d  •  STR %d  •  DEF %d  •  MAG %d  •  MDEF %d  •  SPD %d  •  SKL %d  •  LCK %d" % [
			int(calc["max_hp"]), int(calc["str"]), int(calc["def"]), int(calc["mag"]),
			int(calc["mdef"]), int(calc["spd"]), int(calc["skl"]), int(calc["lck"]),
		],
		13, UITheme.TEXT_CREAM
	)
	hero_stat_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_stat_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hero_vb.add_child(hero_stat_lbl)

	# One-Click Quick-Equip QoL Buttons (Optimize Gear & Unequip All)
	var qol_vb := VBoxContainer.new()
	qol_vb.add_theme_constant_override("separation", 6)
	qol_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_hb.add_child(qol_vb)

	var opt_b := Button.new()
	opt_b.text = "★ Optimize Gear"
	UITheme.style_button(opt_b, Color(1.0, 0.88, 0.42, 1.0))
	opt_b.add_theme_color_override("font_color", UITheme.TEXT_GOLD)
	opt_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_confirm")
		var res: Dictionary = GameState.optimize_equipment_for_star(_equip_star_id)
		var changed_n: int = int(res.get("changed", 0))
		_equip_feedback_text = "★ %s" % str(res.get("summary", ""))
		_equip_feedback_color = UITheme.HP_GREEN if changed_n > 0 else UITheme.TEXT_GOLD
		_equip_slot_open = ""
		_show_equipment()
	)
	qol_vb.add_child(opt_b)

	var has_any_equipped: bool = false
	for eq_slot_pair in EQUIP_SLOTS:
		if str(eq.get(str(eq_slot_pair[0]), "")) != "":
			has_any_equipped = true
			break

	var unall_b := Button.new()
	unall_b.text = "Unequip All"
	UITheme.style_button(unall_b, UITheme.BORDER_CRIMSON)
	unall_b.disabled = not has_any_equipped
	unall_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_confirm")
		var removed_n: int = GameState.unequip_all_for_star(_equip_star_id)
		if removed_n > 0:
			_equip_feedback_text = "Returned %d equipped item%s to Convoy Inventory." % [removed_n, "" if removed_n == 1 else "s"]
			_equip_feedback_color = Color(0.80, 0.88, 1.0, 1.0)
		else:
			_equip_feedback_text = "No equipped items to remove."
			_equip_feedback_color = UITheme.TEXT_MUTED
		_equip_slot_open = ""
		_show_equipment()
	)
	qol_vb.add_child(unall_b)

	_content.add_child(hero_card)

	if _equip_feedback_text != "":
		var toast_panel := PanelContainer.new()
		UITheme.style_panel(toast_panel, _equip_feedback_color)
		var toast_lbl: Label = UITheme.make_label(_equip_feedback_text, 13, _equip_feedback_color)
		toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		toast_panel.add_child(toast_lbl)
		_content.add_child(toast_panel)

	# 4 Equipment Slots
	for pair in EQUIP_SLOTS:
		var slot_key: String = str(pair[0])
		var slot_title: String = str(pair[1])
		var cur_iid: String = str(eq.get(slot_key, ""))
		var cur_item: Dictionary = DataRegistry.items.get(cur_iid, {}) if cur_iid != "" else {}
		var is_open: bool = (_equip_slot_open == slot_key)

		var slot_card := PanelContainer.new()
		UITheme.style_panel(slot_card, Color(1.0, 0.88, 0.42) if is_open else UITheme.BORDER_GOLD)
		var slot_vb := VBoxContainer.new()
		slot_vb.add_theme_constant_override("separation", 6)
		slot_card.add_child(slot_vb)

		var row_hb := HBoxContainer.new()
		row_hb.add_theme_constant_override("separation", 10)
		slot_vb.add_child(row_hb)

		var lbl_vb := VBoxContainer.new()
		lbl_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_hb.add_child(lbl_vb)

		if cur_iid != "":
			lbl_vb.add_child(UITheme.make_label(
				"[%s]  %s  (%s)" % [slot_title, str(cur_item.get("name", cur_iid)), _format_stat_bonuses(cur_item.get("stats", {}))],
				15, UITheme.TEXT_CREAM
			))
		else:
			lbl_vb.add_child(UITheme.make_label("[%s]  — Unequipped —" % slot_title, 15, UITheme.TEXT_MUTED))

		var change_b := Button.new()
		change_b.text = "Close" if is_open else "Change"
		UITheme.style_button(change_b)
		var sk: String = slot_key
		change_b.pressed.connect(func():
			AudioManager.play_sfx("sfx_cursor")
			_equip_slot_open = "" if _equip_slot_open == sk else sk
			_show_equipment()
		)
		row_hb.add_child(change_b)

		if cur_iid != "":
			var un_b := Button.new()
			un_b.text = "Unequip"
			UITheme.style_button(un_b, UITheme.BORDER_CRIMSON)
			un_b.pressed.connect(func():
				AudioManager.play_sfx("sfx_cancel")
				_unequip_slot(_equip_star_id, sk)
				_show_equipment()
			)
			row_hb.add_child(un_b)

		# Expanded Convoy Equipment Picker with Live Stat-Diff Previews
		if is_open:
			var matching_ids: Array[String] = []
			for inv_iid_v in GameState.inventory.keys():
				var inv_iid: String = str(inv_iid_v)
				if int(GameState.inventory.get(inv_iid, 0)) <= 0:
					continue
				var it_def: Dictionary = DataRegistry.items.get(inv_iid, {})
				if _item_matches_equip_slot(it_def, slot_key):
					matching_ids.append(inv_iid)
			matching_ids.sort()

			if matching_ids.is_empty():
				slot_vb.add_child(UITheme.make_label("   No %s equipment currently in Convoy Inventory." % slot_title, 13, UITheme.TEXT_MUTED))
			else:
				for cand_iid in matching_ids:
					var c_iid: String = cand_iid
					var cand_def: Dictionary = DataRegistry.items.get(c_iid, {})
					var qty: int = int(GameState.inventory.get(c_iid, 0))
					var diffs: Dictionary = _compute_equip_diff(cur_iid, c_iid)

					var cand_hb := HBoxContainer.new()
					cand_hb.add_theme_constant_override("separation", 10)
					slot_vb.add_child(cand_hb)

					var c_info := VBoxContainer.new()
					c_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					cand_hb.add_child(c_info)
					c_info.add_child(UITheme.make_label(
						"  • %s (x%d)  —  %s" % [str(cand_def.get("name", c_iid)), qty, _format_stat_bonuses(cand_def.get("stats", {}))],
						14, UITheme.TEXT_CREAM
					))

					# Live stat-diff preview row
					var diff_hb := HBoxContainer.new()
					diff_hb.add_theme_constant_override("separation", 10)
					c_info.add_child(diff_hb)
					if diffs.is_empty():
						diff_hb.add_child(UITheme.make_label("      Diff: No stat change", 13, UITheme.TEXT_MUTED))
					else:
						diff_hb.add_child(UITheme.make_label("      Diff:", 13, UITheme.TEXT_MUTED))
						for dk in STAT_KEYS:
							if not diffs.has(dk):
								continue
							var dv: int = int(diffs[dk])
							var dcol: Color = UITheme.HP_GREEN if dv > 0 else UITheme.HP_DANGER
							var dsign: String = "+" if dv > 0 else ""
							diff_hb.add_child(UITheme.make_label("%s %s%d" % [str(STAT_LABELS.get(dk, dk.to_upper())), dsign, dv], 13, dcol))

					var eq_b := Button.new()
					eq_b.text = "Equip"
					UITheme.style_button(eq_b)
					eq_b.pressed.connect(func():
						AudioManager.play_sfx("sfx_confirm")
						_equip_item_to_slot(_equip_star_id, sk, c_iid)
						_equip_slot_open = ""
						_show_equipment()
					)
					cand_hb.add_child(eq_b)

		_content.add_child(slot_card)


func _equip_item_to_slot(star_id: String, slot_key: String, new_item_id: String) -> void:
	GameState.equip_item(star_id, slot_key, new_item_id)


func _unequip_slot(star_id: String, slot_key: String) -> void:
	GameState.unequip_item(star_id, slot_key)


# ==============================================================================
# TAB 3: UNITE ATTACKS (30) & RUNES COMPENDIUM
# ==============================================================================

func _show_unite_and_runes() -> void:
	_clear()
	_refresh_nav_summary()
	_title_lbl.text = "Unite Attacks & Runes Compendium"

	# Sub-tab bar
	var sub_hb := HBoxContainer.new()
	sub_hb.add_theme_constant_override("separation", 8)
	_content.add_child(sub_hb)

	var modes: Array[Array] = [
		["unites", "Unite Attacks (%d)" % DataRegistry.unite_attacks.size()],
		["party_runes", "Party Runes & 4-Tier Spells"],
		["all_runes", "Rune Compendium (%d)" % DataRegistry.runes.size()],
	]
	for m in modes:
		var mk: String = str(m[0])
		var ml: String = str(m[1])
		var mb := Button.new()
		mb.text = ml
		UITheme.style_button(mb, Color(1.0, 0.90, 0.45) if _compendium_mode == mk else UITheme.BORDER_GOLD)
		if _compendium_mode == mk:
			mb.add_theme_color_override("font_color", UITheme.TEXT_GOLD)
		mb.pressed.connect(func():
			AudioManager.play_sfx("sfx_cursor")
			_compendium_mode = mk
			_show_unite_and_runes()
		)
		sub_hb.add_child(mb)

	# Sleek Collapsible Combat Reference Strip (Elemental Affinity & Status Pill Legend)
	_append_combat_reference_strip()

	if _compendium_mode == "unites":
		_render_unite_compendium()
	elif _compendium_mode == "party_runes":
		_render_party_runes()
	else:
		_render_all_runes_compendium()


func _render_unite_compendium() -> void:
	var active_ids: Array[String] = GameState.get_active_party_ids()
	var ready_list: Array[Dictionary] = []
	var other_list: Array[Dictionary] = []

	for u_v in DataRegistry.unite_attacks:
		var u: Dictionary = u_v
		var reqs: Array = u.get("required_stars", [])
		var all_active: bool = reqs.size() > 0
		for rs_v in reqs:
			if not active_ids.has(str(rs_v)):
				all_active = false
				break
		if all_active:
			ready_list.append(u)
		else:
			other_list.append(u)

	_content.add_child(UITheme.make_label(
		"Ready with Current 6-Person Formation: %d / %d Unite Attacks" % [ready_list.size(), DataRegistry.unite_attacks.size()],
		16, UITheme.HP_GREEN if ready_list.size() > 0 else UITheme.TEXT_MUTED
	))

	var ordered: Array[Dictionary] = []
	ordered.append_array(ready_list)
	ordered.append_array(other_list)

	for idx in range(ordered.size()):
		var u: Dictionary = ordered[idx]
		var is_ready: bool = idx < ready_list.size()
		var card := PanelContainer.new()
		UITheme.style_panel(card, UITheme.HP_GREEN if is_ready else Color(0.45, 0.40, 0.52, 0.85))
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 3)
		card.add_child(vb)

		var badge: String = "[READY!] " if is_ready else ""
		var unbal: String = "  •  Unbalances Users" if bool(u.get("unbalances_users", false)) else ""
		vb.add_child(UITheme.make_label(
			"%s%s  —  x%.2f %s (%s)%s" % [
				badge,
				str(u.get("name", u.get("id", "Unite"))),
				float(u.get("damage_multiplier", 1.8)),
				str(u.get("element", "physical")).capitalize(),
				str(u.get("target_mode", "single")).capitalize(),
				unbal,
			],
			16, UITheme.TEXT_GOLD if is_ready else UITheme.TEXT_CREAM
		))

		var req_parts: Array[String] = []
		for rs_v in u.get("required_stars", []):
			var rsid: String = str(rs_v)
			var rname: String = str(DataRegistry.stars.get(rsid, {}).get("name", rsid))
			if active_ids.has(rsid):
				req_parts.append("✓ %s (Active)" % rname)
			elif GameState.recruited_stars.has(rsid):
				req_parts.append("○ %s (Recruited)" % rname)
			else:
				req_parts.append("✗ %s" % rname)
		vb.add_child(UITheme.make_label("Stars: " + "  +  ".join(req_parts), 13, UITheme.HP_GREEN if is_ready else UITheme.TEXT_MUTED))

		var desc: String = str(u.get("description", ""))
		if desc != "":
			var dlbl := UITheme.make_label(desc, 13, UITheme.TEXT_CREAM)
			dlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vb.add_child(dlbl)

		var dlg: String = str(u.get("dialogue", ""))
		if dlg != "":
			var qlbl := UITheme.make_label("\"%s\"" % dlg, 12, UITheme.TEXT_MUTED)
			qlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vb.add_child(qlbl)

		_content.add_child(card)


func _render_party_runes() -> void:
	var active_ids: Array[String] = GameState.get_active_party_ids()
	if active_ids.is_empty():
		_content.add_child(UITheme.make_label("No active party members.", 15, UITheme.TEXT_MUTED))
		return

	for sid in active_ids:
		GameState._ensure_roster_entry(sid)
		var sdef: Dictionary = DataRegistry.stars.get(sid, {})
		var st: Dictionary = GameState.roster_state[sid]
		var calc: Dictionary = GameState.get_character_stats(sid)
		var cur_mp: Array = st.get("mp", [0, 0, 0, 0])
		var max_mp: Array = calc.get("max_mp", [0, 0, 0, 0])
		var rune_slots_unlocked: Dictionary = sdef.get("rune_slots", {})
		var eq_runes: Dictionary = st.get("runes", {})

		var card := PanelContainer.new()
		UITheme.style_panel(card, UITheme.BORDER_GOLD)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		card.add_child(vb)

		var head_hb := HBoxContainer.new()
		head_hb.add_theme_constant_override("separation", 12)
		vb.add_child(head_hb)
		head_hb.add_child(_make_portrait(sid, 52, false))

		var hvb := VBoxContainer.new()
		hvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head_hb.add_child(hvb)
		hvb.add_child(UITheme.make_label("%s  Lv.%d  (MAG %d)" % [str(sdef.get("name", sid)), int(st.get("level", 1)), int(calc["mag"])], 16, UITheme.TEXT_GOLD))
		hvb.add_child(UITheme.make_label(
			"4-Tier Rune Spell Charges:  Lv.1 [%d/%d]   Lv.2 [%d/%d]   Lv.3 [%d/%d]   Lv.4 [%d/%d]" % [
				int(cur_mp[0]), int(max_mp[0]),
				int(cur_mp[1]), int(max_mp[1]),
				int(cur_mp[2]), int(max_mp[2]),
				int(cur_mp[3]), int(max_mp[3]),
			],
			13, Color(0.55, 0.85, 1.0)
		))

		for slot_pair in [["head", "Head"], ["right_hand", "Right Hand"], ["left_hand", "Left Hand"]]:
			var sk: String = str(slot_pair[0])
			var sl: String = str(slot_pair[1])
			var unlocked: bool = bool(rune_slots_unlocked.get(sk, false))
			var rid: String = str(eq_runes.get(sk, ""))
			if rid != "" and DataRegistry.runes.has(rid):
				var rdef: Dictionary = DataRegistry.runes[rid]
				_append_rune_detail(vb, "[%s] %s" % [sl, str(rdef.get("name", rid))], rdef)
			elif unlocked:
				vb.add_child(UITheme.make_label("  [%s] — Open Slot (Visit Rune Master to attach)" % sl, 13, UITheme.TEXT_MUTED))
			else:
				vb.add_child(UITheme.make_label("  [%s] — Sealed" % sl, 13, Color(0.48, 0.45, 0.50)))

		_content.add_child(card)


func _render_all_runes_compendium() -> void:
	var rune_ids: Array = DataRegistry.runes.keys()
	rune_ids.sort()
	for rid_v in rune_ids:
		var rid: String = str(rid_v)
		var rdef: Dictionary = DataRegistry.runes[rid]
		var card := PanelContainer.new()
		var is_true: bool = str(rdef.get("category", "")) == "true_rune"
		UITheme.style_panel(card, Color(1.0, 0.82, 0.30) if is_true else UITheme.BORDER_GOLD)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		card.add_child(vb)
		_append_rune_detail(vb, str(rdef.get("name", rid)), rdef)
		_content.add_child(card)


func _append_rune_detail(parent: VBoxContainer, heading: String, rdef: Dictionary) -> void:
	var elem: String = str(rdef.get("element", "neutral")).capitalize()
	var cat: String = str(rdef.get("category", "magic")).replace("_", " ").capitalize()
	parent.add_child(UITheme.make_label("  ✦ %s  (%s • %s)" % [heading, cat, elem], 14, UITheme.TEXT_GOLD))
	var rdesc: String = str(rdef.get("description", ""))
	if rdesc != "":
		var dl := UITheme.make_label("    " + rdesc, 13, UITheme.TEXT_CREAM)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		parent.add_child(dl)
	var spells: Array = rdef.get("spells", [])
	for sp_v in spells:
		var sp: Dictionary = sp_v
		var tier_n: int = int(sp.get("tier", 1))
		var sp_name: String = str(sp.get("name", "Spell"))
		var sp_tgt: String = str(sp.get("target", "single")).replace("_", " ").capitalize()
		var sp_desc: String = str(sp.get("description", ""))
		var slbl := UITheme.make_label("      Lv.%d %s [%s] — %s" % [tier_n, sp_name, sp_tgt, sp_desc], 12, Color(0.84, 0.90, 0.98))
		slbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		parent.add_child(slbl)


func _make_legend_pill(tag_text: String, accent: Color) -> PanelContainer:
	var pill: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = accent.darkened(0.68)
	sb.border_color = accent
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	pill.add_theme_stylebox_override("panel", sb)
	var plbl: Label = UITheme.make_label(tag_text, 11, accent.lightened(0.28))
	plbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill.add_child(plbl)
	return pill


func _append_combat_reference_strip() -> void:
	var ref_panel: PanelContainer = PanelContainer.new()
	UITheme.style_panel(ref_panel, Color(0.54, 0.78, 0.98, 0.92))
	var ref_vb: VBoxContainer = VBoxContainer.new()
	ref_vb.add_theme_constant_override("separation", 6)
	ref_panel.add_child(ref_vb)

	var hdr_hb: HBoxContainer = HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 8)
	ref_vb.add_child(hdr_hb)

	var hdr_lbl: Label = UITheme.make_label(
		"⚔ COMBAT REFERENCE  •  Elemental Affinity & Status Pill Legend",
		14, UITheme.TEXT_GOLD
	)
	hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_hb.add_child(hdr_lbl)

	var toggle_b: Button = Button.new()
	toggle_b.text = "▾ Hide Reference" if _combat_ref_expanded else "▸ Show Reference"
	UITheme.style_button(toggle_b, Color(0.54, 0.78, 0.98, 0.95))
	toggle_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_cursor")
		_combat_ref_expanded = not _combat_ref_expanded
		_show_unite_and_runes()
	)
	hdr_hb.add_child(toggle_b)

	if _combat_ref_expanded:
		var elem_lbl: Label = UITheme.make_label(
			"Elemental Affinity:  Weakness = 1.45× DMG  ·  Resistance = 0.60× DMG  ·  Defend vs Boss Telegraph = 65% Mitigation!",
			13, Color(0.76, 0.92, 1.0, 1.0)
		)
		elem_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ref_vb.add_child(elem_lbl)

		var pill_grid: GridContainer = GridContainer.new()
		pill_grid.columns = 4
		pill_grid.add_theme_constant_override("h_separation", 8)
		pill_grid.add_theme_constant_override("v_separation", 5)
		ref_vb.add_child(pill_grid)

		var legend_entries: Array[Dictionary] = [
			{"tag": "CHARGE!", "col": Color(1.0, 0.36, 0.18, 1.0), "desc": "Boss Ultimate next turn"},
			{"tag": "ATK+", "col": Color(1.0, 0.62, 0.24, 1.0), "desc": "Attack / Enrage Up"},
			{"tag": "DEF+", "col": Color(0.36, 0.74, 1.0, 1.0), "desc": "Defense / Guard Up"},
			{"tag": "SHLD", "col": Color(0.42, 0.94, 0.96, 1.0), "desc": "Barrier"},
			{"tag": "REGEN", "col": Color(0.32, 0.92, 0.50, 1.0), "desc": "Turn HP Regen"},
			{"tag": "PSN / BRN", "col": Color(0.76, 0.36, 0.94, 1.0), "desc": "7% DoT"},
			{"tag": "STUN", "col": Color(1.0, 0.86, 0.24, 1.0), "desc": "Skips Turn"},
			{"tag": "UNBAL", "col": Color(0.96, 0.58, 0.34, 1.0), "desc": "Unbalanced after Unite"},
		]
		for entry in legend_entries:
			var item_hb: HBoxContainer = HBoxContainer.new()
			item_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			item_hb.add_theme_constant_override("separation", 5)
			var tag_s: String = str(entry.get("tag", ""))
			var accent_c: Color = entry.get("col", Color(0.8, 0.8, 0.9, 1.0)) as Color
			var desc_s: String = str(entry.get("desc", ""))
			if tag_s == "PSN / BRN":
				item_hb.add_child(_make_legend_pill("PSN", Color(0.76, 0.36, 0.94, 1.0)))
				item_hb.add_child(_make_legend_pill("BRN", Color(1.0, 0.42, 0.22, 1.0)))
			else:
				item_hb.add_child(_make_legend_pill(tag_s, accent_c))
			var d_lbl: Label = UITheme.make_label(desc_s, 12, UITheme.TEXT_CREAM)
			d_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			item_hb.add_child(d_lbl)
			pill_grid.add_child(item_hb)

	_content.add_child(ref_panel)


# ==============================================================================
# TAB 4: CHRONICLE & STORY OBJECTIVES
# ==============================================================================

func _show_chronicle() -> void:
	_clear()
	_refresh_nav_summary()
	_title_lbl.text = "Chronicle of %s — Story & Fortress Progress" % GameState.army_name

	# Current Act / Chapter / Objective Card
	var ch: Dictionary = QuestGraphEngine.get_current_chapter_data()
	var act_num: int = int(ch.get("act", 0))
	var ch_title: String = str(ch.get("title", GameState.current_chapter))
	var ch_obj: String = str(ch.get("objective", "Explore Orenthia and unite the 108 Stars of Destiny."))
	var pmap_id: String = str(ch.get("primary_map", ch.get("location_map", "")))
	var pmap_name: String = str(DataRegistry.maps.get(pmap_id, {}).get("name", pmap_id))

	var story_card := PanelContainer.new()
	UITheme.style_panel(story_card, UITheme.BORDER_GOLD)
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 5)
	story_card.add_child(svb)
	svb.add_child(UITheme.make_label("CURRENT STORY OBJECTIVE  —  Act %d: %s" % [act_num, ch_title], 17, UITheme.TEXT_GOLD))
	var obj_lbl := UITheme.make_label(ch_obj, 15, UITheme.TEXT_CREAM)
	obj_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	svb.add_child(obj_lbl)
	if pmap_name != "":
		svb.add_child(UITheme.make_label("Key Destination: %s   •   Current Location: %s" % [
			pmap_name,
			str(DataRegistry.maps.get(GameState.current_map, {}).get("name", GameState.current_map)),
		], 13, Color(0.62, 0.88, 1.0)))
	svb.add_child(UITheme.make_label(
		"Playtime: %s   •   Treasury: %d Potch   •   Maps Explored: %d / %d" % [
			_format_playtime(GameState.playtime_seconds),
			GameState.potch,
			GameState.discovered_maps.size(),
			DataRegistry.maps.size(),
		],
		13, UITheme.TEXT_MUTED
	))
	_content.add_child(story_card)

	# Fortress Alabaster Tier Progress Card
	var star_cnt: int = GameState.get_star_count()
	var tier: int = GameState.castle_tier
	var tier_info: Dictionary = {}
	for td_v in DataRegistry.castle_tiers:
		var td: Dictionary = td_v
		if int(td.get("tier", 0)) == maxi(1, tier):
			tier_info = td
			break

	var next_threshold: int = 25
	var next_label: String = "Tier 2 (Rising Keep)"
	if tier == 0:
		next_threshold = 1
		next_label = "Claim Fortress Alabaster (Story Milestone)"
	elif tier == 1:
		next_threshold = 25
		next_label = "Tier 2 (Rising Keep)"
	elif tier == 2:
		next_threshold = 55
		next_label = "Tier 3 (Grand Citadel)"
	elif tier == 3:
		next_threshold = 85
		next_label = "Tier 4 (Radiant Bastion)"
	else:
		next_threshold = 108
		next_label = "All 108 Stars of Destiny"

	var castle_card := PanelContainer.new()
	UITheme.style_panel(castle_card, UITheme.BORDER_GOLD)
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override("separation", 6)
	castle_card.add_child(cvb)

	var tier_name: String = "Unclaimed" if tier == 0 else ("Tier %d — %s" % [tier, str(tier_info.get("name", "Fortress Alabaster"))])
	cvb.add_child(UITheme.make_label("FORTRESS ALABASTER: %s" % tier_name, 17, UITheme.TEXT_GOLD))
	if tier > 0 and str(tier_info.get("description", "")) != "":
		var cdesc := UITheme.make_label(str(tier_info.get("description", "")), 13, UITheme.TEXT_CREAM)
		cdesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cvb.add_child(cdesc)

	var pbar := ProgressBar.new()
	pbar.custom_minimum_size = Vector2(0, 22)
	pbar.min_value = 0.0
	pbar.max_value = float(next_threshold)
	pbar.value = float(mini(star_cnt, next_threshold))
	var stars_pb_bg := StyleBoxFlat.new()
	stars_pb_bg.bg_color = Color(0.06, 0.05, 0.10, 0.96)
	stars_pb_bg.border_color = Color(0.46, 0.38, 0.24, 0.90)
	stars_pb_bg.set_border_width_all(1)
	stars_pb_bg.set_corner_radius_all(4)
	var stars_pb_fill := StyleBoxFlat.new()
	stars_pb_fill.bg_color = UITheme.HP_GREEN if star_cnt >= next_threshold else UITheme.BORDER_GOLD
	stars_pb_fill.set_corner_radius_all(3)
	pbar.add_theme_stylebox_override("background", stars_pb_bg)
	pbar.add_theme_stylebox_override("fill", stars_pb_fill)
	pbar.add_theme_color_override("font_color", UITheme.TEXT_CREAM)
	pbar.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.08, 0.95))
	pbar.add_theme_constant_override("outline_size", 3)
	cvb.add_child(pbar)

	var prog_txt: String = "Stars Progress: %d / %d toward %s" % [star_cnt, next_threshold, next_label]
	if star_cnt >= 108:
		prog_txt = "★ COMPLETE! All 108 Stars of Destiny stand beneath The Ashen Banner! ★"
	cvb.add_child(UITheme.make_label(prog_txt, 14, UITheme.HP_GREEN if star_cnt >= next_threshold else UITheme.TEXT_GOLD))

	var morale: Dictionary = tier_info.get("morale_bonuses", {})
	if tier > 0 and not morale.is_empty():
		cvb.add_child(UITheme.make_label(
			"Active Fortress Morale Bonuses:  Army ATK +%d  •  Army DEF +%d  •  Shop Discount %d%%  •  XP Bonus +%d%%" % [
				int(morale.get("army_atk_bonus", 0)),
				int(morale.get("army_def_bonus", 0)),
				int(round(float(morale.get("shop_discount_pct", 0.0)) * 100.0)),
				int(round(float(morale.get("xp_bonus_pct", 0.0)) * 100.0)),
			],
			13, Color(0.75, 0.94, 0.78)
		))
	_content.add_child(castle_card)

	# Campaign Battles, Duels, Wars, and Castle Records
	var rec_card := PanelContainer.new()
	UITheme.style_panel(rec_card, UITheme.BORDER_GOLD)
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 6)
	rec_card.add_child(rvb)
	rvb.add_child(UITheme.make_label("WAR CHRONICLE & DEEDS", 17, UITheme.TEXT_GOLD))

	# Completed Duels
	var duel_names: Array[String] = []
	for did_v in GameState.completed_duels.keys():
		var did: String = str(did_v)
		var ddef: Dictionary = DataRegistry.duels.get(did, {})
		duel_names.append(str(ddef.get("title", ddef.get("opponent_name", did))))
	var duel_lbl := UITheme.make_label(
		"1v1 Duels Completed (%d / %d):  %s" % [
			GameState.completed_duels.size(),
			DataRegistry.duels.size(),
			", ".join(duel_names) if not duel_names.is_empty() else "None yet",
		],
		14, UITheme.TEXT_CREAM
	)
	duel_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	duel_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rvb.add_child(duel_lbl)

	# Completed War Battles
	var war_names: Array[String] = []
	for wid_v in GameState.completed_wars.keys():
		var wid: String = str(wid_v)
		var wdef: Dictionary = DataRegistry.war_battles.get(wid, {})
		war_names.append(str(wdef.get("name", wdef.get("title", wid))))
	var war_lbl := UITheme.make_label(
		"Army War Campaigns Won (%d / %d):  %s" % [
			GameState.completed_wars.size(),
			DataRegistry.war_battles.size(),
			", ".join(war_names) if not war_names.is_empty() else "None yet",
		],
		14, UITheme.TEXT_CREAM
	)
	war_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	war_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rvb.add_child(war_lbl)

	# Defeated Bosses
	var boss_names: Array[String] = []
	for bid_v in GameState.defeated_bosses.keys():
		var bid: String = str(bid_v)
		var bdef: Dictionary = DataRegistry.enemies.get(bid, {})
		boss_names.append(str(bdef.get("name", bid)))
	var boss_lbl := UITheme.make_label(
		"Defeated Bosses (%d):  %s" % [
			GameState.defeated_bosses.size(),
			", ".join(boss_names) if not boss_names.is_empty() else "None yet",
		],
		14, UITheme.TEXT_CREAM
	)
	boss_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boss_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rvb.add_child(boss_lbl)

	# Minigames & Records
	rvb.add_child(UITheme.make_label(
		"Castle Pastimes:  Iron Skillet Cooking Wins: %d   •   Crown-Dice Net Winnings: %d Potch" % [
			GameState.cooking_wins,
			GameState.dice_winnings,
		],
		14, UITheme.TEXT_MUTED
	))
	_content.add_child(rec_card)

	# Campaign Mastery & 100% Completionist Tracker Card
	_content.add_child(_build_campaign_mastery_card())


func _get_core_bond_ids() -> Array[String]:
	return _get_all_bond_ids()


func _discover_bond_data_paths() -> Array[String]:
	var paths: Array[String] = []
	var seen: Dictionary = {}
	var dir: DirAccess = DirAccess.open(BONDS_DIR_PATH)
	if dir != null:
		dir.list_dir_begin()
		var fname: String = dir.get_next()
		while fname != "":
			if not dir.current_is_dir() and fname.ends_with(".json"):
				var full_path: String = BONDS_DIR_PATH + "/" + fname
				if not seen.has(full_path):
					seen[full_path] = true
					paths.append(full_path)
			fname = dir.get_next()
		dir.list_dir_end()
	for fallback_path in FALLBACK_BOND_PATHS:
		if not seen.has(fallback_path) and FileAccess.file_exists(fallback_path):
			seen[fallback_path] = true
			paths.append(fallback_path)
	paths.sort()
	return paths


func _get_bond_scene_star_number(sc: Dictionary) -> int:
	var explicit_num: int = int(sc.get("star_number", 0))
	if explicit_num > 0:
		return explicit_num
	var sid: String = str(sc.get("star_id", sc.get("companion_id", sc.get("character_id", ""))))
	if sid == "":
		var req_v: Variant = sc.get("required_stars", [])
		if typeof(req_v) == TYPE_ARRAY:
			for r_v in (req_v as Array):
				var rsid: String = str(r_v)
				if rsid != "" and rsid != "kaelen":
					sid = rsid
					break
	if sid != "" and DataRegistry.stars.has(sid):
		var sdef: Dictionary = DataRegistry.stars[sid] as Dictionary
		var reg_num: int = int(sdef.get("star_number", 999))
		if reg_num > 0:
			return reg_num
	return 999


func _get_all_bond_ids(force_reload: bool = false) -> Array[String]:
	if _bond_ids_loaded and not force_reload:
		return _cached_bond_ids
	_bond_ids_loaded = true
	_cached_bond_ids.clear()
	var seen: Dictionary = {}
	var collected: Array[Dictionary] = []
	var bond_paths: Array[String] = _discover_bond_data_paths()
	for bond_path in bond_paths:
		if not FileAccess.file_exists(bond_path):
			continue
		var raw_txt: String = FileAccess.get_file_as_string(bond_path)
		if raw_txt.is_empty():
			continue
		var parser: JSON = JSON.new()
		if parser.parse(raw_txt) != OK:
			continue
		var parsed: Variant = parser.data
		var raw_list: Array = []
		if typeof(parsed) == TYPE_ARRAY:
			raw_list = parsed as Array
		elif typeof(parsed) == TYPE_DICTIONARY:
			var pdict: Dictionary = parsed as Dictionary
			var list_v: Variant = pdict.get("scenes", pdict.get("bonds", pdict.get("dialogues", [])))
			if typeof(list_v) == TYPE_ARRAY:
				raw_list = list_v as Array
			elif typeof(list_v) == TYPE_DICTIONARY:
				var ldict: Dictionary = list_v as Dictionary
				for k_v in ldict.keys():
					var item_v: Variant = ldict[k_v]
					if typeof(item_v) == TYPE_DICTIONARY:
						var sc_copy: Dictionary = (item_v as Dictionary).duplicate(true)
						if not sc_copy.has("id") and not sc_copy.has("scene_id"):
							sc_copy["id"] = str(k_v)
						raw_list.append(sc_copy)
		for sc_v in raw_list:
			if typeof(sc_v) == TYPE_DICTIONARY:
				var sc: Dictionary = sc_v as Dictionary
				var bid: String = str(sc.get("id", sc.get("scene_id", "")))
				if bid != "" and not seen.has(bid):
					seen[bid] = true
					collected.append({"id": bid, "star_number": _get_bond_scene_star_number(sc)})
	for dlg_id_v in DataRegistry.dialogues.keys():
		var dlg_id: String = str(dlg_id_v)
		if seen.has(dlg_id):
			continue
		var sc_v: Variant = DataRegistry.dialogues[dlg_id]
		if typeof(sc_v) != TYPE_DICTIONARY:
			continue
		var sc: Dictionary = sc_v as Dictionary
		var cat: String = str(sc.get("category", "")).to_lower()
		if dlg_id.begins_with("bond_") or dlg_id.begins_with("h2h_") or cat in ["bond", "bonds", "heart_to_heart", "companion_bond"]:
			var canonical_id: String = str(sc.get("id", sc.get("scene_id", dlg_id)))
			if canonical_id == "":
				canonical_id = dlg_id
			if not seen.has(canonical_id):
				seen[canonical_id] = true
				seen[dlg_id] = true
				collected.append({"id": canonical_id, "star_number": _get_bond_scene_star_number(sc)})
	collected.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var na: int = int(a.get("star_number", 999))
		var nb: int = int(b.get("star_number", 999))
		if na != nb:
			return na < nb
		return str(a.get("id", "")) < str(b.get("id", ""))
	)
	for entry in collected:
		_cached_bond_ids.append(str(entry.get("id", "")))
	return _cached_bond_ids


func _is_truthy_flag_value(val: Variant) -> bool:
	match typeof(val):
		TYPE_BOOL:
			return val as bool
		TYPE_INT:
			return int(val) != 0
		TYPE_FLOAT:
			return float(val) != 0.0
		TYPE_STRING:
			return not str(val).is_empty()
		_:
			return val != null


func _count_puzzles_solved() -> int:
	var solved: Dictionary = {}
	for fk_v in GameState.flags.keys():
		var fk: String = str(fk_v)
		if fk.begins_with("flag_puzzle_") and fk.ends_with("_solved") and _is_truthy_flag_value(GameState.flags.get(fk, false)):
			solved[fk] = true
	return mini(11, solved.size())


func _count_monument_plaques_read() -> int:
	var read_ids: Dictionary = {}
	for fk_v in GameState.flags.keys():
		var fk: String = str(fk_v)
		if fk.begins_with("read_plaque_") and _is_truthy_flag_value(GameState.flags.get(fk, false)):
			read_ids[fk.trim_prefix("read_plaque_")] = true
		elif fk.begins_with("flag_plaque_") and _is_truthy_flag_value(GameState.flags.get(fk, false)):
			read_ids[fk.trim_prefix("flag_plaque_")] = true
	return mini(14, read_ids.size())


func _count_companion_bonds_forged() -> int:
	var bond_ids: Array[String] = _get_all_bond_ids()
	var cnt: int = 0
	for bid in bond_ids:
		if GameState.has_flag("played_bond_" + bid) or GameState.has_flag("played_scene_" + bid) or GameState.has_flag("flag_" + bid + "_max"):
			cnt += 1
	return cnt


func _count_bestiary_logged() -> int:
	var cnt: int = 0
	for eid_v in DataRegistry.enemies.keys():
		var eid: String = str(eid_v)
		if GameState.defeated_bosses.has(eid) or GameState.has_flag("defeated_enemy_" + eid) or GameState.has_flag("bestiary_" + eid):
			cnt += 1
	return cnt


func _count_suggestion_box_read(max_total: int = 48) -> int:
	var read_ids: Dictionary = {}
	for fk_v in GameState.flags.keys():
		var fk: String = str(fk_v)
		if fk.begins_with("flag_letter_read_") and _is_truthy_flag_value(GameState.flags.get(fk, false)):
			read_ids[fk.trim_prefix("flag_letter_read_")] = true
	return mini(max_total, read_ids.size())


func _count_anglers_log_caught() -> int:
	var caught_ids: Dictionary = {}
	for fk_v in GameState.flags.keys():
		var fk: String = str(fk_v)
		if fk.begins_with("fish_caught_") and _is_truthy_flag_value(GameState.flags.get(fk, false)):
			caught_ids[fk.trim_prefix("fish_caught_")] = true
	return mini(16, caught_ids.size())


func _count_arena_boss_trials() -> int:
	var cnt: int = 0
	for trial_idx in range(1, 5):
		if GameState.has_flag("flag_arena_trial_%d" % trial_idx):
			cnt += 1
	return cnt


func _count_fortress_theater_plays(max_total: int = 4) -> int:
	var cleared_ids: Dictionary = {}
	for fk_v in GameState.flags.keys():
		var fk: String = str(fk_v)
		if fk.begins_with("flag_theater_cleared_") and _is_truthy_flag_value(GameState.flags.get(fk, false)):
			var pid: String = fk.trim_prefix("flag_theater_cleared_")
			if pid != "":
				cleared_ids[pid] = true
	return mini(max_total, cleared_ids.size())


func _format_difficulty_display() -> String:
	match GameState.difficulty:
		"story": return "Story"
		"tactician": return "Tactician"
		_: return "Classic"


func get_campaign_mastery_summary() -> Dictionary:
	var stars_done: int = mini(108, GameState.get_star_count())
	var stars_tot: int = 108
	var sq_tot: int = 24 if DataRegistry.side_quests.is_empty() else DataRegistry.side_quests.size()
	var sq_done: int = mini(sq_tot, SideQuestEngine.get_completed_count())
	var puzzles_done: int = _count_puzzles_solved()
	var puzzles_tot: int = 11
	var plaques_done: int = _count_monument_plaques_read()
	var plaques_tot: int = 14
	var cooking_done: int = mini(GameState.cooking_wins, 6)
	var cooking_tot: int = 6
	var all_bond_ids: Array[String] = _get_all_bond_ids()
	var bonds_tot: int = 36 if all_bond_ids.is_empty() else all_bond_ids.size()
	var bonds_done: int = mini(bonds_tot, _count_companion_bonds_forged())
	var bestiary_tot: int = 78 if DataRegistry.enemies.is_empty() else DataRegistry.enemies.size()
	var bestiary_done: int = mini(bestiary_tot, _count_bestiary_logged())
	var letters_tot: int = 48 if DataRegistry.suggestion_box.is_empty() else DataRegistry.suggestion_box.size()
	var letters_done: int = _count_suggestion_box_read(letters_tot)
	var fish_tot: int = 16
	var fish_done: int = _count_anglers_log_caught()
	var arena_tot: int = 4
	var arena_done: int = _count_arena_boss_trials()
	var theater_tot: int = 4 if DataRegistry.theater_plays.is_empty() else DataRegistry.theater_plays.size()
	var theater_done: int = _count_fortress_theater_plays(theater_tot)
	var books_tot: int = CastleFacilityUI.get_old_books_total()
	var books_done: int = mini(books_tot, CastleFacilityUI.count_unlocked_old_books())
	var bounties_tot: int = maxi(12, DataRegistry.monster_hunts.size())
	var bounties_done: int = mini(bounties_tot, CastleFacilityUI.count_cleared_bounties())
	var workshop_tot: int = maxi(18, DataRegistry.crafting_recipes.size())
	var workshop_done: int = mini(workshop_tot, CastleFacilityUI.count_crafted_recipes())
	var dispatches_tot: int = maxi(12, DataRegistry.caravan_missions.size())
	var dispatches_done: int = mini(dispatches_tot, CastleFacilityUI.count_cleared_dispatches())
	var card_rivals_tot: int = TabletopCardGame.get_total_rival_count()
	var card_rivals_done: int = mini(card_rivals_tot, TabletopCardGame.get_beaten_rival_count())

	var total_pts: int = (
		stars_done + sq_done + puzzles_done + plaques_done + cooking_done
		+ bonds_done + bestiary_done + letters_done + fish_done + arena_done
		+ theater_done + books_done + bounties_done + workshop_done + dispatches_done
		+ card_rivals_done
	)
	var max_pts: int = (
		stars_tot + sq_tot + puzzles_tot + plaques_tot + cooking_tot
		+ bonds_tot + bestiary_tot + letters_tot + fish_tot + arena_tot
		+ theater_tot + books_tot + bounties_tot + workshop_tot + dispatches_tot
		+ card_rivals_tot
	)
	var pct: float = (float(total_pts) / float(maxi(1, max_pts))) * 100.0

	var pillars_done: int = 0
	if stars_done >= stars_tot: pillars_done += 1
	if sq_done >= sq_tot: pillars_done += 1
	if puzzles_done >= puzzles_tot: pillars_done += 1
	if plaques_done >= plaques_tot: pillars_done += 1
	if cooking_done >= cooking_tot: pillars_done += 1
	if bonds_done >= bonds_tot: pillars_done += 1
	if bestiary_done >= bestiary_tot: pillars_done += 1
	if letters_done >= letters_tot: pillars_done += 1
	if fish_done >= fish_tot: pillars_done += 1
	if arena_done >= arena_tot: pillars_done += 1
	if theater_done >= theater_tot: pillars_done += 1
	if books_done >= books_tot: pillars_done += 1
	if bounties_done >= bounties_tot: pillars_done += 1
	if workshop_done >= workshop_tot: pillars_done += 1
	if dispatches_done >= dispatches_tot: pillars_done += 1
	if card_rivals_done >= card_rivals_tot: pillars_done += 1

	return {
		"stars_done": stars_done, "stars_tot": stars_tot,
		"sq_done": sq_done, "sq_tot": sq_tot,
		"puzzles_done": puzzles_done, "puzzles_tot": puzzles_tot,
		"plaques_done": plaques_done, "plaques_tot": plaques_tot,
		"cooking_done": cooking_done, "cooking_tot": cooking_tot,
		"bonds_done": bonds_done, "bonds_tot": bonds_tot,
		"bestiary_done": bestiary_done, "bestiary_tot": bestiary_tot,
		"letters_done": letters_done, "letters_tot": letters_tot,
		"fish_done": fish_done, "fish_tot": fish_tot,
		"arena_done": arena_done, "arena_tot": arena_tot,
		"theater_done": theater_done, "theater_tot": theater_tot,
		"books_done": books_done, "books_tot": books_tot,
		"bounties_done": bounties_done, "bounties_tot": bounties_tot,
		"workshop_done": workshop_done, "workshop_tot": workshop_tot,
		"dispatches_done": dispatches_done, "dispatches_tot": dispatches_tot,
		"card_rivals_done": card_rivals_done, "card_rivals_tot": card_rivals_tot,
		"total_pts": total_pts,
		"max_pts": max_pts,
		"percent": pct,
		"pillars_done": pillars_done,
		"pillars_tot": 16,
	}


func _build_campaign_mastery_card() -> PanelContainer:
	var summary: Dictionary = get_campaign_mastery_summary()
	var stars_done: int = int(summary["stars_done"])
	var stars_tot: int = int(summary["stars_tot"])
	var sq_done: int = int(summary["sq_done"])
	var sq_tot: int = int(summary["sq_tot"])
	var puzzles_done: int = int(summary["puzzles_done"])
	var puzzles_tot: int = int(summary["puzzles_tot"])
	var plaques_done: int = int(summary["plaques_done"])
	var plaques_tot: int = int(summary["plaques_tot"])
	var cooking_done: int = int(summary["cooking_done"])
	var cooking_tot: int = int(summary["cooking_tot"])
	var bonds_done: int = int(summary["bonds_done"])
	var bonds_tot: int = int(summary["bonds_tot"])
	var bestiary_done: int = int(summary["bestiary_done"])
	var bestiary_tot: int = int(summary["bestiary_tot"])
	var letters_done: int = int(summary["letters_done"])
	var letters_tot: int = int(summary["letters_tot"])
	var fish_done: int = int(summary["fish_done"])
	var fish_tot: int = int(summary["fish_tot"])
	var arena_done: int = int(summary["arena_done"])
	var arena_tot: int = int(summary["arena_tot"])
	var theater_done: int = int(summary["theater_done"])
	var theater_tot: int = int(summary["theater_tot"])
	var books_done: int = int(summary["books_done"])
	var books_tot: int = int(summary["books_tot"])
	var bounties_done: int = int(summary["bounties_done"])
	var bounties_tot: int = int(summary["bounties_tot"])
	var workshop_done: int = int(summary["workshop_done"])
	var workshop_tot: int = int(summary["workshop_tot"])
	var dispatches_done: int = int(summary["dispatches_done"])
	var dispatches_tot: int = int(summary["dispatches_tot"])
	var card_rivals_done: int = int(summary["card_rivals_done"])
	var card_rivals_tot: int = int(summary["card_rivals_tot"])
	var pillars_done: int = int(summary["pillars_done"])
	var pillars_tot: int = int(summary["pillars_tot"])
	var pct: float = float(summary["percent"])
	var diff_txt: String = _format_difficulty_display()

	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.11, 0.09, 0.16, 0.96), UITheme.BORDER_GOLD, 6, 2))
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	card.add_child(vb)

	var head_hb: HBoxContainer = HBoxContainer.new()
	head_hb.add_theme_constant_override("separation", 10)
	var h_lbl: Label = UITheme.make_label("★ CAMPAIGN MASTERY & 100% TRACKER (16 PILLARS)", 17, UITheme.TEXT_GOLD)
	h_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_hb.add_child(h_lbl)
	head_hb.add_child(UITheme.make_label("Overall Mastery: %.1f%%" % pct, 15, UITheme.HP_GREEN if pct >= 99.9 else UITheme.TEXT_GOLD))
	vb.add_child(head_hb)

	var pbar: ProgressBar = ProgressBar.new()
	pbar.custom_minimum_size = Vector2(0, 20)
	pbar.min_value = 0.0
	pbar.max_value = 100.0
	pbar.value = clampf(pct, 0.0, 100.0)
	var mast_pb_bg: StyleBoxFlat = StyleBoxFlat.new()
	mast_pb_bg.bg_color = Color(0.06, 0.05, 0.10, 0.96)
	mast_pb_bg.border_color = Color(0.46, 0.38, 0.24, 0.90)
	mast_pb_bg.set_border_width_all(1)
	mast_pb_bg.set_corner_radius_all(4)
	var mast_pb_fill: StyleBoxFlat = StyleBoxFlat.new()
	mast_pb_fill.bg_color = UITheme.HP_GREEN if pct >= 99.9 else UITheme.BORDER_GOLD
	mast_pb_fill.set_corner_radius_all(3)
	pbar.add_theme_stylebox_override("background", mast_pb_bg)
	pbar.add_theme_stylebox_override("fill", mast_pb_fill)
	pbar.add_theme_color_override("font_color", UITheme.TEXT_CREAM)
	pbar.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.08, 0.95))
	pbar.add_theme_constant_override("outline_size", 3)
	vb.add_child(pbar)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 6)
	vb.add_child(grid)

	var diff_col: Color = UITheme.HP_GREEN if GameState.difficulty == "story" else (Color(1.0, 0.48, 0.42, 1.0) if GameState.difficulty == "tactician" else UITheme.TEXT_GOLD)
	var rows: Array[Dictionary] = [
		{"label": "Stars Recruited: %d / %d" % [stars_done, stars_tot], "complete": stars_done >= stars_tot, "color": UITheme.TEXT_CREAM},
		{"label": "Side Quests Completed: %d / %d" % [sq_done, sq_tot], "complete": sq_done >= sq_tot, "color": UITheme.TEXT_CREAM},
		{"label": "Dungeon Rune Puzzles Solved: %d / %d" % [puzzles_done, puzzles_tot], "complete": puzzles_done >= puzzles_tot, "color": UITheme.TEXT_CREAM},
		{"label": "Monument Plaques Read: %d / %d" % [plaques_done, plaques_tot], "complete": plaques_done >= plaques_tot, "color": UITheme.TEXT_CREAM},
		{"label": "Cooking Rivals Defeated: %d / %d" % [cooking_done, cooking_tot], "complete": cooking_done >= cooking_tot, "color": UITheme.TEXT_CREAM},
		{"label": "Companion Bonds Forged: %d / %d" % [bonds_done, bonds_tot], "complete": bonds_done >= bonds_tot, "color": UITheme.TEXT_CREAM},
		{"label": "Bestiary Logged: %d / %d" % [bestiary_done, bestiary_tot], "complete": bestiary_done >= bestiary_tot, "color": UITheme.TEXT_CREAM},
		{"label": "Suggestion Box Read: %d / %d" % [letters_done, letters_tot], "complete": letters_done >= letters_tot, "color": UITheme.TEXT_CREAM},
		{"label": "Angler's Log Caught: %d / %d" % [fish_done, fish_tot], "complete": fish_done >= fish_tot, "color": UITheme.TEXT_CREAM},
		{"label": "Arena Boss Trials: %d / %d" % [arena_done, arena_tot], "complete": arena_done >= arena_tot, "color": UITheme.TEXT_CREAM},
		{"label": "Fortress Theater Plays: %d / %d" % [theater_done, theater_tot], "complete": theater_done >= theater_tot, "color": UITheme.TEXT_CREAM},
		{"label": "Old Books Collected: %d / %d" % [books_done, books_tot], "complete": books_done >= books_tot, "color": UITheme.TEXT_CREAM},
		{"label": "Bounty Board Cleared: %d / %d" % [bounties_done, bounties_tot], "complete": bounties_done >= bounties_tot, "color": UITheme.TEXT_CREAM},
		{"label": "Workshop Recipes Crafted: %d / %d" % [workshop_done, workshop_tot], "complete": workshop_done >= workshop_tot, "color": UITheme.TEXT_CREAM},
		{"label": "Fortress Dispatches Cleared: %d / %d" % [dispatches_done, dispatches_tot], "complete": dispatches_done >= dispatches_tot, "color": UITheme.TEXT_CREAM},
		{"label": "Banner & Crown Rivals: %d / %d" % [card_rivals_done, card_rivals_tot], "complete": card_rivals_done >= card_rivals_tot, "color": UITheme.TEXT_CREAM},
		{"label": "Mastery Pillars Cleared: %d / %d" % [pillars_done, pillars_tot], "complete": pillars_done >= pillars_tot, "color": UITheme.TEXT_GOLD},
		{"label": "Difficulty: %s" % diff_txt, "complete": false, "color": diff_col},
	]
	for r_info in rows:
		var is_done: bool = bool(r_info["complete"])
		var r_col: Color = UITheme.HP_GREEN if is_done else (r_info["color"] as Color)
		var prefix: String = "✓ " if is_done else "◆ "
		var cell: PanelContainer = PanelContainer.new()
		var cell_sb: StyleBoxFlat = UITheme.make_panel_style(
			Color(0.14, 0.12, 0.20, 0.92),
			UITheme.HP_GREEN if is_done else Color(0.36, 0.33, 0.46, 0.90),
			5,
			1
		)
		cell_sb.content_margin_left = 10
		cell_sb.content_margin_right = 10
		cell_sb.content_margin_top = 6
		cell_sb.content_margin_bottom = 6
		cell.add_theme_stylebox_override("panel", cell_sb)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_child(UITheme.make_label(prefix + str(r_info["label"]), 14, r_col))
		grid.add_child(cell)

	return card


# ==============================================================================
# TAB 4B: SIDE QUESTS JOURNAL (24 REGIONAL QUESTS)
# ==============================================================================

func _sq_sort_rank(qid: String, tracked_id: String, status: String) -> int:
	if qid == tracked_id:
		return 0
	if status == "in_progress":
		return 1
	if status == "available":
		return 2
	if status == "completed":
		return 3
	return 4


func _advance_side_quest_from_menu(quest_id: String) -> void:
	var res: Dictionary = SideQuestEngine.advance_stage(quest_id)
	if bool(res.get("ok", false)):
		if bool(res.get("quest_completed", false)):
			AudioManager.play_sfx("sfx_level_up")
		else:
			AudioManager.play_sfx("sfx_save_chime")
		side_quest_advanced.emit(quest_id, res)
		_show_side_quests()


func _show_side_quests() -> void:
	_clear()
	_refresh_nav_summary()

	var all_quests: Array[Dictionary] = SideQuestEngine.get_all_quests()
	var total_q: int = all_quests.size()
	var cur_act: int = SideQuestEngine.get_current_act()
	var tracked_id: String = SideQuestEngine.get_tracked_quest_id()
	var cnt_active: int = 0
	var cnt_avail: int = 0
	var cnt_done: int = 0

	for q in all_quests:
		var qid: String = str(q.get("id", ""))
		var st: String = SideQuestEngine.get_quest_status(qid)
		if st == "in_progress":
			cnt_active += 1
		elif st == "available":
			cnt_avail += 1
		elif st == "completed":
			cnt_done += 1

	_title_lbl.text = "Side Quests Journal (%d / %d Completed)  •  Act %d" % [cnt_done, total_q, cur_act]

	# Current Map Side Quest Helper Banner
	var here_stages: Array[Dictionary] = SideQuestEngine.get_active_stages_on_map(GameState.current_map)
	var cur_map_name: String = str(DataRegistry.maps.get(GameState.current_map, {}).get("name", GameState.current_map))
	if not here_stages.is_empty():
		var here_card := PanelContainer.new()
		UITheme.style_panel(here_card, Color(0.32, 0.90, 1.0, 1.0))
		var hvb := VBoxContainer.new()
		hvb.add_theme_constant_override("separation", 5)
		here_card.add_child(hvb)
		hvb.add_child(UITheme.make_label(
			"! ACTIVE OBJECTIVES ON THIS MAP (%s) — %d Ready" % [cur_map_name, here_stages.size()],
			15, Color(0.45, 0.94, 1.0)
		))
		for hs in here_stages:
			var hqid: String = str(hs.get("quest_id", ""))
			var htitle: String = str(hs.get("title", hqid))
			var hidx: int = int(hs.get("stage_index", 0))
			var htot: int = int(hs.get("total_stages", 1))
			var hobj: String = str(hs.get("objective", ""))
			var row_hb := HBoxContainer.new()
			row_hb.add_theme_constant_override("separation", 8)
			hvb.add_child(row_hb)
			var hlbl := UITheme.make_label("▸ %s (Stage %d/%d): %s" % [htitle, hidx + 1, htot, hobj], 13, UITheme.TEXT_CREAM)
			hlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			row_hb.add_child(hlbl)
			var adv_b := Button.new()
			adv_b.text = "Advance Objective"
			UITheme.style_button(adv_b, Color(0.32, 0.90, 1.0, 1.0))
			adv_b.pressed.connect(func():
				_advance_side_quest_from_menu(hqid)
			)
			row_hb.add_child(adv_b)
		_content.add_child(here_card)

	# Tracked Quest Spotlight Card
	if tracked_id != "":
		var tq: Dictionary = SideQuestEngine.get_quest(tracked_id)
		var tstage: Dictionary = SideQuestEngine.get_current_stage(tracked_id)
		if not tq.is_empty() and not tstage.is_empty():
			var tmap_id: String = str(tstage.get("map_id", ""))
			var tmap_name: String = str(DataRegistry.maps.get(tmap_id, {}).get("name", tmap_id))
			var tprog: Dictionary = SideQuestEngine.get_stage_progress(tracked_id)
			var tcard := PanelContainer.new()
			UITheme.style_panel(tcard, UITheme.TEXT_GOLD)
			var tvb := VBoxContainer.new()
			tvb.add_theme_constant_override("separation", 4)
			tcard.add_child(tvb)
			var thb := HBoxContainer.new()
			thb.add_theme_constant_override("separation", 8)
			tvb.add_child(thb)
			var thead := UITheme.make_label(
				"★ TRACKED QUEST: %s  (%d/%d)  •  Destination: %s" % [
					str(tq.get("title", tracked_id)),
					int(tprog.get("completed", 0)),
					int(tprog.get("total", 1)),
					tmap_name,
				],
				15, UITheme.TEXT_GOLD
			)
			thead.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			thb.add_child(thead)
			var untrack_b := Button.new()
			untrack_b.text = "Untrack"
			UITheme.style_button(untrack_b, UITheme.BORDER_CRIMSON)
			untrack_b.pressed.connect(func():
				AudioManager.play_sfx("sfx_cancel")
				SideQuestEngine.set_tracked_quest_id("")
				_show_side_quests()
			)
			thb.add_child(untrack_b)
			var tobj_lbl := UITheme.make_label("Current Objective: %s" % str(tstage.get("objective", "")), 13, UITheme.TEXT_CREAM)
			tobj_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			tvb.add_child(tobj_lbl)
			_content.add_child(tcard)

	# Status Filter Row
	var sbar := HBoxContainer.new()
	sbar.add_theme_constant_override("separation", 8)
	_content.add_child(sbar)
	var status_defs: Array[Array] = [
		["all", "All (%d)" % total_q],
		["in_progress", "Active (%d)" % cnt_active],
		["available", "Available (%d)" % cnt_avail],
		["completed", "Completed (%d)" % cnt_done],
	]
	for sdef_pair in status_defs:
		var sk: String = str(sdef_pair[0])
		var sl: String = str(sdef_pair[1])
		var sb := Button.new()
		sb.text = sl
		var is_sel: bool = (_sq_status_filter == sk)
		UITheme.style_button(sb, Color(1.0, 0.90, 0.45) if is_sel else UITheme.BORDER_GOLD)
		if is_sel:
			sb.add_theme_color_override("font_color", UITheme.TEXT_GOLD)
		sb.pressed.connect(func():
			AudioManager.play_sfx("sfx_cursor")
			_sq_status_filter = sk
			_show_side_quests()
		)
		sbar.add_child(sb)

	# Region Filter Grid
	var reg_grid := GridContainer.new()
	reg_grid.columns = 5
	reg_grid.add_theme_constant_override("h_separation", 6)
	reg_grid.add_theme_constant_override("v_separation", 5)
	_content.add_child(reg_grid)

	var region_choices: Array[String] = ["ALL"]
	region_choices.append_array(SideQuestEngine.get_regions())
	for reg_name in region_choices:
		var rkey: String = reg_name
		var rb := Button.new()
		rb.text = "All Regions" if rkey == "ALL" else rkey
		var is_rsel: bool = (_sq_region_filter == rkey)
		UITheme.style_button(rb, Color(0.35, 0.90, 1.0) if is_rsel else Color(0.50, 0.46, 0.56))
		rb.add_theme_font_size_override("font_size", 13)
		if is_rsel:
			rb.add_theme_color_override("font_color", Color(0.55, 0.95, 1.0))
		rb.pressed.connect(func():
			AudioManager.play_sfx("sfx_cursor")
			_sq_region_filter = rkey
			_show_side_quests()
		)
		reg_grid.add_child(rb)

	# Collect and sort filtered quests
	var filtered: Array[Dictionary] = []
	for q in all_quests:
		var qid: String = str(q.get("id", ""))
		var qreg: String = str(q.get("region", ""))
		var qstatus: String = SideQuestEngine.get_quest_status(qid)
		if _sq_region_filter != "ALL" and qreg != _sq_region_filter:
			continue
		if _sq_status_filter == "in_progress" and qstatus != "in_progress":
			continue
		if _sq_status_filter == "available" and qstatus != "available":
			continue
		if _sq_status_filter == "completed" and qstatus != "completed":
			continue
		filtered.append(q)

	filtered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var aid: String = str(a.get("id", ""))
		var bid: String = str(b.get("id", ""))
		var ar: int = _sq_sort_rank(aid, tracked_id, SideQuestEngine.get_quest_status(aid))
		var br: int = _sq_sort_rank(bid, tracked_id, SideQuestEngine.get_quest_status(bid))
		if ar != br:
			return ar < br
		return aid < bid
	)

	if filtered.is_empty():
		_content.add_child(UITheme.make_label("No side quests match the selected status and region filters.", 15, UITheme.TEXT_MUTED))
		return

	# Render each Side Quest Card
	for q in filtered:
		var qid: String = str(q.get("id", ""))
		var qtitle: String = str(q.get("title", qid))
		var qreg: String = str(q.get("region", ""))
		var qact: int = int(q.get("available_act", 1))
		var qstatus: String = SideQuestEngine.get_quest_status(qid)
		var is_tracked: bool = (qid == tracked_id)
		var cur_stage: Dictionary = SideQuestEngine.get_current_stage(qid)
		var prog: Dictionary = SideQuestEngine.get_stage_progress(qid)
		var done_n: int = int(prog.get("completed", 0))
		var total_n: int = int(prog.get("total", 0))
		var dest_mid: String = str(cur_stage.get("map_id", ""))
		var dest_name: String = str(DataRegistry.maps.get(dest_mid, {}).get("name", dest_mid)) if dest_mid != "" else ""
		var is_on_this_map: bool = (qstatus == "available" or qstatus == "in_progress") and dest_mid == GameState.current_map

		var border_col: Color = Color(0.32, 0.30, 0.38, 0.85)
		if is_tracked or is_on_this_map:
			border_col = Color(0.35, 0.90, 1.0, 1.0)
		elif qstatus == "completed":
			border_col = UITheme.HP_GREEN
		elif qstatus == "in_progress":
			border_col = Color(1.0, 0.86, 0.38, 1.0)
		elif qstatus == "available":
			border_col = UITheme.BORDER_GOLD

		var card := PanelContainer.new()
		UITheme.style_panel(card, border_col)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 5)
		card.add_child(vb)

		# Header row with giver portrait, title, status badge, and interactive buttons
		var head_hb := HBoxContainer.new()
		head_hb.add_theme_constant_override("separation", 10)
		vb.add_child(head_hb)

		var giver_id: String = str(q.get("giver_star_id", ""))
		if giver_id != "":
			head_hb.add_child(_make_portrait(giver_id, 46, qstatus == "locked"))

		var hinfo := VBoxContainer.new()
		hinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hinfo.add_theme_constant_override("separation", 2)
		head_hb.add_child(hinfo)

		var badge: String = ""
		var title_col: Color = UITheme.TEXT_GOLD
		if qstatus == "completed":
			badge = "[COMPLETED %d/%d] " % [done_n, total_n]
			title_col = UITheme.HP_GREEN
		elif qstatus == "in_progress":
			badge = "[ACTIVE %d/%d] " % [done_n, total_n]
			title_col = Color(0.45, 0.94, 1.0)
		elif qstatus == "available":
			badge = "[AVAILABLE] "
			title_col = UITheme.TEXT_GOLD
		else:
			badge = "[LOCKED — Act %d] " % qact
			title_col = UITheme.TEXT_MUTED

		var extra_tags: String = ""
		if is_tracked:
			extra_tags += "  ★ TRACKED"
		if is_on_this_map:
			extra_tags += "  [! ON THIS MAP]"

		var title_lbl: Label = UITheme.make_label("%s%s%s" % [badge, qtitle, extra_tags], 16, title_col)
		title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hinfo.add_child(title_lbl)

		var giver_name: String = str(DataRegistry.stars.get(giver_id, {}).get("name", giver_id))
		var giver_map_id: String = str(q.get("giver_map", ""))
		var giver_map_name: String = str(DataRegistry.maps.get(giver_map_id, {}).get("name", giver_map_id))
		var meta_lbl: Label = UITheme.make_label(
			"Region: %s  •  Act %d+  •  Patron: %s (%s)" % [qreg, qact, giver_name, giver_map_name],
			12, UITheme.TEXT_MUTED
		)
		meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hinfo.add_child(meta_lbl)

		# Interactive action buttons
		if qstatus == "available" or qstatus == "in_progress":
			var act_hb := HBoxContainer.new()
			act_hb.add_theme_constant_override("separation", 6)
			head_hb.add_child(act_hb)

			var track_b := Button.new()
			track_b.text = "Tracking ✓" if is_tracked else "Track"
			UITheme.style_button(track_b, Color(0.35, 0.90, 1.0) if is_tracked else UITheme.BORDER_GOLD)
			track_b.add_theme_font_size_override("font_size", 14)
			var t_qid: String = qid
			var was_tracked: bool = is_tracked
			track_b.pressed.connect(func():
				AudioManager.play_sfx("sfx_cursor")
				SideQuestEngine.set_tracked_quest_id("" if was_tracked else t_qid)
				_show_side_quests()
			)
			act_hb.add_child(track_b)

			if is_on_this_map:
				var adv_b := Button.new()
				adv_b.text = "Advance Current Map Objective"
				UITheme.style_button(adv_b, Color(0.35, 0.90, 1.0))
				adv_b.add_theme_font_size_override("font_size", 14)
				adv_b.pressed.connect(func():
					_advance_side_quest_from_menu(t_qid)
				)
				act_hb.add_child(adv_b)
			elif dest_mid != "":
				var dest_meta: Dictionary = DataRegistry.maps.get(dest_mid, {})
				var can_travel: bool = bool(dest_meta.get("fast_travel", false)) and (GameState.discovered_maps.has(dest_mid) or GameState.recruited_stars.has("orion"))
				if can_travel:
					var tr_b := Button.new()
					tr_b.text = "Travel →"
					UITheme.style_button(tr_b, UITheme.HP_GREEN)
					tr_b.add_theme_font_size_override("font_size", 14)
					var go_mid: String = dest_mid
					tr_b.pressed.connect(func():
						AudioManager.play_sfx("sfx_confirm")
						SideQuestEngine.set_tracked_quest_id(t_qid)
						close_menu(true)
						SceneRouter.goto_map(go_mid, "default")
					)
					act_hb.add_child(tr_b)
				else:
					var via_txt: String = _resolve_side_quest_travel_hint(dest_mid)
					if via_txt != "":
						var via_lbl: Label = UITheme.make_label(via_txt, 12, UITheme.TEXT_MUTED)
						via_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
						act_hb.add_child(via_lbl)

		# Summary
		var sum_lbl := UITheme.make_label(str(q.get("summary", "")), 13, UITheme.TEXT_CREAM if qstatus != "locked" else UITheme.TEXT_MUTED)
		sum_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(sum_lbl)

		# Current Destination Map highlight
		if qstatus != "completed" and dest_name != "":
			var here_suffix: String = "  [YOU ARE HERE — Seek the cyan ! marker or click Advance]" if is_on_this_map else ""
			var dest_lbl := UITheme.make_label(
				"Current Destination: %s%s" % [dest_name, here_suffix],
				13, Color(0.45, 0.94, 1.0) if qstatus != "locked" else UITheme.TEXT_MUTED
			)
			dest_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vb.add_child(dest_lbl)

		# Stage Checklist
		var stages: Array = q.get("stages", [])
		var active_idx: int = int(cur_stage.get("stage_index", -1))
		for idx in range(stages.size()):
			var st_dict: Dictionary = stages[idx]
			var st_flag: String = str(st_dict.get("flag", ""))
			var st_mid: String = str(st_dict.get("map_id", ""))
			var st_mname: String = str(DataRegistry.maps.get(st_mid, {}).get("name", st_mid))
			var st_obj: String = str(st_dict.get("objective", ""))
			var st_done: bool = (qstatus == "completed") or (st_flag != "" and GameState.has_flag(st_flag))
			var st_is_cur: bool = (not st_done) and (qstatus != "locked") and (idx == active_idx)
			var prefix: String = "✓" if st_done else ("▸" if st_is_cur else "○")
			var st_col: Color = UITheme.HP_GREEN if st_done else (Color(0.52, 0.94, 1.0) if st_is_cur else UITheme.TEXT_MUTED)
			var st_lbl := UITheme.make_label("  %s Stage %d [%s]: %s" % [prefix, idx + 1, st_mname, st_obj], 12, st_col)
			st_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vb.add_child(st_lbl)

		# Reward Preview
		var rew_lbl := UITheme.make_label("Rewards: %s" % SideQuestEngine.format_rewards_summary(q), 13, UITheme.TEXT_GOLD)
		rew_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(rew_lbl)

		# Lore Epilogue on completion
		if qstatus == "completed":
			var epi: String = str(q.get("lore_epilogue", ""))
			if epi != "":
				var elbl := UITheme.make_label("Epilogue: \"%s\"" % epi, 12, Color(0.86, 0.92, 0.84))
				elbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				vb.add_child(elbl)

		_content.add_child(card)


func _resolve_side_quest_travel_hint(dest_mid: String) -> String:
	if dest_mid == "":
		return ""
	if dest_mid.begins_with("fortress_") and dest_mid != "fortress_courtyard":
		return "Via Fortress Alabaster Courtyard"
	var dest_meta: Dictionary = DataRegistry.maps.get(dest_mid, {})
	var is_ft_map: bool = bool(dest_meta.get("fast_travel", false))
	var conns_v: Variant = dest_meta.get("connections", [])
	var candidate_ids: Array[String] = []
	if typeof(conns_v) == TYPE_ARRAY:
		for c_v in (conns_v as Array):
			if typeof(c_v) == TYPE_DICTIONARY:
				var tid: String = str((c_v as Dictionary).get("target_map", ""))
				if tid != "" and tid != "world_overworld" and not candidate_ids.has(tid):
					candidate_ids.append(tid)
	if candidate_ids.is_empty():
		var bp: Dictionary = DataRegistry.map_blueprints.get(dest_mid, {})
		var portals_v: Variant = bp.get("portals", [])
		if typeof(portals_v) == TYPE_ARRAY:
			for p_v in (portals_v as Array):
				if typeof(p_v) == TYPE_DICTIONARY:
					var ptid: String = str((p_v as Dictionary).get("target_map", ""))
					if ptid != "" and ptid != "world_overworld" and not candidate_ids.has(ptid):
						candidate_ids.append(ptid)
	var best_hub_id: String = ""
	for cid: String in candidate_ids:
		var cmeta: Dictionary = DataRegistry.maps.get(cid, {})
		if bool(cmeta.get("fast_travel", false)) and GameState.discovered_maps.has(cid):
			best_hub_id = cid
			break
	if best_hub_id == "":
		for cid: String in candidate_ids:
			var cmeta: Dictionary = DataRegistry.maps.get(cid, {})
			if bool(cmeta.get("fast_travel", false)):
				best_hub_id = cid
				break
	if best_hub_id == "" and not candidate_ids.is_empty():
		best_hub_id = candidate_ids[0]
	if best_hub_id != "":
		var hub_name: String = str(DataRegistry.maps.get(best_hub_id, {}).get("name", best_hub_id))
		return "Reach via %s" % hub_name
	if is_ft_map:
		return "Explore region to unlock Fast Travel"
	var reg_name: String = str(dest_meta.get("region", ""))
	if reg_name != "":
		return "Reach via %s" % reg_name
	return "Reach on foot"


# ==============================================================================
# TAB 5: 108 STARS TABLET WITH PORTRAIT THUMBNAILS & NYX HINTS
# ==============================================================================

func _show_stars() -> void:
	_clear()
	_refresh_nav_summary()
	var rec_cnt: int = GameState.get_star_count()
	var miss_cnt: int = maxi(0, DataRegistry.stars_ordered.size() - rec_cnt)
	_title_lbl.text = "Stone Tablet of the 108 Stars (%d / 108 Recruited)" % rec_cnt

	# Filter Bar
	var fbar := HBoxContainer.new()
	fbar.add_theme_constant_override("separation", 8)
	_content.add_child(fbar)
	for fdef in [
		["all", "All (%d)" % DataRegistry.stars_ordered.size()],
		["recruited", "Recruited (%d)" % rec_cnt],
		["missing", "Missing + Hints (%d)" % miss_cnt],
	]:
		var fk: String = str(fdef[0])
		var fl: String = str(fdef[1])
		var fb := Button.new()
		fb.text = fl
		fb.custom_minimum_size = Vector2(146, 34)
		_style_compact_nav_button(fb, Color(1.0, 0.90, 0.45) if _stars_filter == fk else UITheme.BORDER_GOLD, 14, 14, 5)
		if _stars_filter == fk:
			fb.add_theme_color_override("font_color", UITheme.TEXT_GOLD)
		fb.pressed.connect(func():
			AudioManager.play_sfx("sfx_cursor")
			_stars_filter = fk
			_show_stars()
		)
		fbar.add_child(fb)

	var shown: int = 0
	for s_v in DataRegistry.stars_ordered:
		var s: Dictionary = s_v
		var sid: String = str(s.get("id", ""))
		var rec: bool = GameState.recruited_stars.has(sid)
		if _stars_filter == "recruited" and not rec:
			continue
		if _stars_filter == "missing" and rec:
			continue
		shown += 1

		var card := PanelContainer.new()
		var can_rec_now: bool = (not rec) and QuestGraphEngine.is_star_recruitable_now(sid)
		var border_col: Color = UITheme.BORDER_GOLD if rec else (Color(0.45, 0.85, 1.0) if can_rec_now else Color(0.32, 0.30, 0.38, 0.85))
		UITheme.style_panel(card, border_col)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		card.add_child(hb)
		hb.add_child(_make_portrait(sid, 48, not rec))

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 2)
		hb.add_child(vb)

		var star_num: int = int(s.get("star_number", 0))
		var constell: String = str(s.get("constellation", ""))
		if rec:
			var wing_id: String = str(s.get("castle_wing", ""))
			var wing_name: String = str(DataRegistry.maps.get(wing_id, {}).get("name", wing_id))
			var lv_str: String = ""
			if GameState.roster_state.has(sid):
				lv_str = "  •  Lv.%d" % int(GameState.roster_state[sid].get("level", 1))
			vb.add_child(UITheme.make_label(
				"#%03d  %s  —  %s%s" % [star_num, str(s.get("name", sid)), str(s.get("title", "")), lv_str],
				15, UITheme.TEXT_GOLD
			))
			vb.add_child(UITheme.make_label(
				"%s  •  Role: %s  •  Wing: %s  •  %s" % [
					constell,
					str(s.get("castle_role", "ally")).capitalize(),
					wing_name,
					"Battle Unit [%s]" % str(s.get("weapon_range", "S")) if bool(s.get("playable_in_battle", true)) else "Castle Support",
				],
				13, UITheme.TEXT_CREAM
			))
		else:
			var rnode: Dictionary = DataRegistry.star_recruitment.get(sid, {})
			var loc_id: String = str(rnode.get("map_id", ""))
			var loc_name: String = str(DataRegistry.maps.get(loc_id, {}).get("name", loc_id)) if loc_id != "" else "Across Orenthia"
			var ready_tag: String = "  [RECRUITABLE NOW!]" if can_rec_now else ""
			vb.add_child(UITheme.make_label(
				"#%03d  [%s]  ??? (Unrecruited)%s" % [star_num, constell, ready_tag],
				15, Color(0.55, 0.88, 1.0) if can_rec_now else UITheme.TEXT_MUTED
			))
			var nyx_hint: String = str(s.get("recruitment_hint", rnode.get("summary", "Seek rumors across Orenthia.")))
			var hlbl := UITheme.make_label("Nyx's Lead (%s): \"%s\"" % [loc_name, nyx_hint], 13, UITheme.TEXT_CREAM if can_rec_now else UITheme.TEXT_MUTED)
			hlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vb.add_child(hlbl)
			var missing_req: String = QuestGraphEngine.describe_missing_star_requirements(sid).strip_edges()
			if missing_req != "":
				var req_text: String = missing_req if (missing_req.begins_with("Requires:") or missing_req.begins_with("Needs:")) else ("Requires: %s" % missing_req)
				var req_lbl: Label = UITheme.make_label(req_text, 12, Color(0.98, 0.78, 0.44))
				req_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				vb.add_child(req_lbl)

		_content.add_child(card)

	if shown == 0:
		_content.add_child(UITheme.make_label("No Stars match the current filter!", 15, UITheme.TEXT_GOLD))


# ==============================================================================
# TAB 6: SHARED CONVOY INVENTORY
# ==============================================================================

func _get_item_heal_amount(it: Dictionary) -> int:
	if int(it.get("heal_hp", 0)) > 0:
		return int(it.get("heal_hp", 0))
	var eff_v: Variant = it.get("effect", {})
	if typeof(eff_v) != TYPE_DICTIONARY:
		return 0
	var eff: Dictionary = eff_v as Dictionary
	var etype: String = str(eff.get("type", ""))
	if etype in ["heal_hp", "heal_all"]:
		return int(eff.get("amount", 0))
	if etype in ["revive", "revive_all"]:
		var flat_amt: int = int(eff.get("amount", 0))
		if flat_amt > 0:
			return flat_amt
		var hp_pct: float = float(eff.get("hp_pct", 0.0))
		if hp_pct > 0.0:
			var ref_max: int = 100
			if _heal_target_id != "" and GameState.roster_state.has(_heal_target_id):
				ref_max = maxi(1, int(GameState.roster_state[_heal_target_id].get("max_hp", 100)))
			return maxi(1, int(float(ref_max) * hp_pct))
	if etype == "full_heal_and_cleanse":
		if _heal_target_id != "" and GameState.roster_state.has(_heal_target_id):
			return maxi(1, int(GameState.roster_state[_heal_target_id].get("max_hp", 999)))
		return 999
	return 0


func _show_items() -> void:
	_clear()
	_refresh_nav_summary()
	_title_lbl.text = "Shared Convoy Inventory  •  %d Potch" % GameState.potch

	# Filter + Heal Target Bar
	var fbar := HBoxContainer.new()
	fbar.add_theme_constant_override("separation", 8)
	_content.add_child(fbar)
	for pair in [["all", "All"], ["consumable", "Consumables"], ["armor", "Equipment"], ["other", "Materials & Key"]]:
		var fk: String = str(pair[0])
		var fl: String = str(pair[1])
		var fb := Button.new()
		fb.text = fl
		UITheme.style_button(fb, Color(1.0, 0.90, 0.45) if _items_filter == fk else UITheme.BORDER_GOLD)
		fb.pressed.connect(func():
			AudioManager.play_sfx("sfx_cursor")
			_items_filter = fk
			_items_feedback_text = ""
			_show_items()
		)
		fbar.add_child(fb)

	# Active party healing target selector
	var active_ids: Array[String] = GameState.get_active_party_ids()
	if not active_ids.is_empty():
		if _heal_target_id == "" or not active_ids.has(_heal_target_id):
			_heal_target_id = active_ids[0]
		var tgt_box := VBoxContainer.new()
		tgt_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tgt_box.add_theme_constant_override("separation", 4)
		_content.add_child(tgt_box)
		tgt_box.add_child(UITheme.make_label("Use Target:", 14, UITheme.TEXT_GOLD))
		var tgt_grid := GridContainer.new()
		tgt_grid.columns = 3
		tgt_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tgt_grid.add_theme_constant_override("h_separation", 6)
		tgt_grid.add_theme_constant_override("v_separation", 6)
		tgt_box.add_child(tgt_grid)
		for aid in active_ids:
			var a_id: String = aid
			GameState._ensure_roster_entry(a_id)
			var st: Dictionary = GameState.roster_state[a_id]
			var sname: String = str(DataRegistry.stars.get(a_id, {}).get("name", a_id)).split(" ")[0]
			var tb := Button.new()
			var cur_hp_val: int = int(st.get("hp", 1))
			var max_hp_val: int = int(st.get("max_hp", 1))
			tb.text = "%s (KO 0/%d)" % [sname, max_hp_val] if cur_hp_val <= 0 else "%s (%d/%d)" % [sname, cur_hp_val, max_hp_val]
			tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tb.clip_text = true
			tb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			UITheme.style_button(tb, Color(1.0, 0.90, 0.45) if _heal_target_id == a_id else UITheme.BORDER_GOLD)
			tb.add_theme_font_size_override("font_size", 13)
			tb.pressed.connect(func():
				AudioManager.play_sfx("sfx_cursor")
				_heal_target_id = a_id
				_items_feedback_text = ""
				_show_items()
			)
			tgt_grid.add_child(tb)

	if _items_feedback_text != "":
		var item_toast := PanelContainer.new()
		item_toast.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.style_panel(item_toast, _items_feedback_color)
		var item_toast_lbl: Label = UITheme.make_label(_items_feedback_text, 13, _items_feedback_color)
		item_toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item_toast.add_child(item_toast_lbl)
		_content.add_child(item_toast)

	var keys: Array = GameState.inventory.keys()
	keys.sort()
	var shown: int = 0
	for iid_v in keys:
		var iid: String = str(iid_v)
		var qty: int = int(GameState.inventory.get(iid, 0))
		if qty <= 0:
			continue
		var it: Dictionary = DataRegistry.items.get(iid, {})
		var is_rune_item: bool = false
		if it.is_empty():
			var rdef: Dictionary = DataRegistry.runes.get(iid, {})
			if not rdef.is_empty():
				it = rdef
				is_rune_item = true
		var cat: String = "rune" if is_rune_item else str(it.get("category", "consumable"))
		if _items_filter == "consumable" and cat != "consumable":
			continue
		if _items_filter == "armor" and cat != "armor":
			continue
		if _items_filter == "other" and (cat == "consumable" or cat == "armor"):
			continue
		shown += 1

		var desc: String = str(it.get("description", it.get("desc", "")))
		var item_name: String = ("✦ [Rune] %s" % str(it.get("name", iid))) if is_rune_item else str(it.get("name", iid))
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.style_panel(card)
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var item_txt: String = "%s  x%d  —  %s" % [item_name, qty, desc] if desc != "" else "%s  x%d" % [item_name, qty]
		var lbl := UITheme.make_label(item_txt, 14, UITheme.TEXT_CREAM)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(lbl)

		var heal_amt: int = _get_item_heal_amount(it)
		if heal_amt > 0 and _heal_target_id != "" and bool(it.get("usable_in_field", true)):
			var eff: Dictionary = it.get("effect", {}) if typeof(it.get("effect", {})) == TYPE_DICTIONARY else {}
			var etype: String = str(eff.get("type", ""))
			var hp_pct: float = float(eff.get("hp_pct", 0.0))
			var is_revive: bool = etype == "revive"
			var is_revive_all: bool = etype == "revive_all"
			var is_full_heal: bool = etype == "full_heal_and_cleanse"
			var is_party_heal: bool = (not is_revive and not is_revive_all and not is_full_heal) and (str(eff.get("target", "")) == "all_allies" or etype == "heal_all")
			var use_b := Button.new()
			if is_revive:
				var pct_i: int = int(round(hp_pct * 100.0)) if hp_pct > 0.0 else 0
				use_b.text = "Revive (%d%% HP)" % pct_i if pct_i > 0 else "Revive (+%d HP)" % heal_amt
			elif is_revive_all:
				var pct_all_i: int = int(round(hp_pct * 100.0)) if hp_pct > 0.0 else 50
				use_b.text = "Revive All (%d%%)" % pct_all_i
			elif is_full_heal:
				use_b.text = "Full Heal"
			elif is_party_heal:
				use_b.text = "Heal Party (+%d)" % heal_amt
			else:
				use_b.text = "Heal (+%d HP)" % heal_amt
			UITheme.style_button(use_b)
			use_b.add_theme_font_size_override("font_size", 13)
			use_b.custom_minimum_size = Vector2(164.0 if (is_party_heal or is_revive or is_revive_all) else 148.0, 34.0)
			var use_iid: String = iid
			use_b.pressed.connect(func():
				var tgt_name: String = str(DataRegistry.stars.get(_heal_target_id, {}).get("name", _heal_target_id)).split(" ")[0]
				if is_revive:
					GameState._ensure_roster_entry(_heal_target_id)
					var tst: Dictionary = GameState.roster_state[_heal_target_id]
					var cur_hp: int = int(tst.get("hp", 0))
					var max_hp: int = maxi(1, int(tst.get("max_hp", 1)))
					if cur_hp > 0:
						AudioManager.play_sfx("sfx_error")
						_items_feedback_text = "%s is not KO'd!" % tgt_name
						_items_feedback_color = UITheme.HP_DANGER
						_show_items()
						return
					if GameState.remove_item(use_iid, 1):
						AudioManager.play_sfx("sfx_magic_heal")
						var rev_hp: int = mini(max_hp, maxi(1, int(float(max_hp) * hp_pct))) if hp_pct > 0.0 else mini(max_hp, maxi(1, heal_amt))
						tst["hp"] = rev_hp
						_items_feedback_text = "Revived %s with %d/%d HP!" % [tgt_name, rev_hp, max_hp]
						_items_feedback_color = UITheme.HP_GREEN
						_show_items()
				elif is_revive_all:
					var ko_ids: Array[String] = []
					for pid: String in GameState.get_active_party_ids():
						GameState._ensure_roster_entry(pid)
						var pst: Dictionary = GameState.roster_state[pid]
						if int(pst.get("hp", 0)) <= 0:
							ko_ids.append(pid)
					if ko_ids.is_empty():
						AudioManager.play_sfx("sfx_error")
						_items_feedback_text = "No KO'd allies in the active party!"
						_items_feedback_color = UITheme.HP_DANGER
						_show_items()
						return
					if GameState.remove_item(use_iid, 1):
						AudioManager.play_sfx("sfx_magic_heal")
						for kpid: String in ko_ids:
							var kpst: Dictionary = GameState.roster_state[kpid]
							var kmax: int = maxi(1, int(kpst.get("max_hp", 1)))
							var krev: int = mini(kmax, maxi(1, int(float(kmax) * hp_pct))) if hp_pct > 0.0 else mini(kmax, maxi(1, heal_amt))
							kpst["hp"] = krev
						_items_feedback_text = "Revived %d fallen %s!" % [ko_ids.size(), "ally" if ko_ids.size() == 1 else "allies"]
						_items_feedback_color = UITheme.HP_GREEN
						_show_items()
				elif is_full_heal:
					GameState._ensure_roster_entry(_heal_target_id)
					var tst: Dictionary = GameState.roster_state[_heal_target_id]
					var cur_hp: int = int(tst.get("hp", 0))
					var max_hp: int = maxi(1, int(tst.get("max_hp", 1)))
					if cur_hp <= 0:
						AudioManager.play_sfx("sfx_error")
						_items_feedback_text = "%s is KO'd — revive with a Revival Herb first!" % tgt_name
						_items_feedback_color = UITheme.HP_DANGER
						_show_items()
						return
					var has_ailments: bool = false
					var st_val: Variant = tst.get("statuses", [])
					if st_val is Array and not (st_val as Array).is_empty():
						has_ailments = true
					elif st_val is Dictionary and not (st_val as Dictionary).is_empty():
						has_ailments = true
					if cur_hp >= max_hp and not has_ailments:
						AudioManager.play_sfx("sfx_error")
						_items_feedback_text = "%s is already at full HP!" % tgt_name
						_items_feedback_color = UITheme.TEXT_GOLD
						_show_items()
						return
					if GameState.remove_item(use_iid, 1):
						AudioManager.play_sfx("sfx_potion_drink")
						tst["hp"] = max_hp
						if st_val is Array:
							(st_val as Array).clear()
						elif st_val is Dictionary:
							(st_val as Dictionary).clear()
						_items_feedback_text = "Fully restored %s (%d/%d HP) and cleansed ailments!" % [tgt_name, max_hp, max_hp]
						_items_feedback_color = UITheme.HP_GREEN
						_show_items()
				elif is_party_heal:
					var wounded_ids: Array[String] = []
					var ko_cnt: int = 0
					for pid: String in GameState.get_active_party_ids():
						GameState._ensure_roster_entry(pid)
						var pst: Dictionary = GameState.roster_state[pid]
						var php: int = int(pst.get("hp", 0))
						var pmax: int = maxi(1, int(pst.get("max_hp", 1)))
						if php <= 0:
							ko_cnt += 1
						elif php < pmax:
							wounded_ids.append(pid)
					if wounded_ids.is_empty():
						AudioManager.play_sfx("sfx_error")
						if ko_cnt > 0:
							_items_feedback_text = "Living allies are at full HP (%d KO'd — use a Revival Herb!)." % ko_cnt
						else:
							_items_feedback_text = "Party is already at full HP!"
						_items_feedback_color = UITheme.TEXT_GOLD
						_show_items()
						return
					if GameState.remove_item(use_iid, 1):
						AudioManager.play_sfx("sfx_potion_drink")
						for wpid: String in wounded_ids:
							var wpst: Dictionary = GameState.roster_state[wpid]
							wpst["hp"] = mini(int(wpst["max_hp"]), int(wpst["hp"]) + heal_amt)
						_items_feedback_text = "Restored up to +%d HP to %d wounded %s!" % [heal_amt, wounded_ids.size(), "ally" if wounded_ids.size() == 1 else "allies"]
						_items_feedback_color = UITheme.HP_GREEN
						_show_items()
				elif _heal_target_id != "":
					GameState._ensure_roster_entry(_heal_target_id)
					var tst: Dictionary = GameState.roster_state[_heal_target_id]
					var cur_hp: int = int(tst.get("hp", 0))
					var max_hp: int = maxi(1, int(tst.get("max_hp", 1)))
					if cur_hp <= 0:
						AudioManager.play_sfx("sfx_error")
						_items_feedback_text = "%s is KO'd — use a Revival Herb instead!" % tgt_name
						_items_feedback_color = UITheme.HP_DANGER
						_show_items()
						return
					if cur_hp >= max_hp:
						AudioManager.play_sfx("sfx_error")
						_items_feedback_text = "%s is already at full HP!" % tgt_name
						_items_feedback_color = UITheme.TEXT_GOLD
						_show_items()
						return
					if GameState.remove_item(use_iid, 1):
						AudioManager.play_sfx("sfx_potion_drink")
						var new_hp: int = mini(max_hp, cur_hp + heal_amt)
						tst["hp"] = new_hp
						_items_feedback_text = "Healed %s (+%d HP -> %d/%d)!" % [tgt_name, new_hp - cur_hp, new_hp, max_hp]
						_items_feedback_color = UITheme.HP_GREEN
						_show_items()
			)
			row.add_child(use_b)
		elif cat == "armor":
			var eq_jump := Button.new()
			eq_jump.text = "Equip Tab →"
			UITheme.style_button(eq_jump)
			eq_jump.pressed.connect(func():
				AudioManager.play_sfx("sfx_cursor")
				_set_active_nav("equipment")
				_show_equipment()
			)
			row.add_child(eq_jump)

		_content.add_child(card)

	if shown == 0:
		_content.add_child(UITheme.make_label("No items in this category.", 15, UITheme.TEXT_MUTED))


# ==============================================================================
# TAB 7: WORLD MAP & FAST TRAVEL
# ==============================================================================

func _show_world_map() -> void:
	_clear()
	_refresh_nav_summary()
	_title_lbl.text = "Map of Orenthia & Vaelor — Fast Travel"

	var map_img := TextureRect.new()
	map_img.custom_minimum_size = Vector2(720, 290)
	map_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	map_img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	map_img.texture = DataRegistry.get_cg_texture("cg_world_map")
	_content.add_child(map_img)

	var orion_note: String = "  (Orion's Blinking Mirror unlocked ALL destinations!)" if GameState.recruited_stars.has("orion") else ""
	var map_sub_lbl := UITheme.make_label("Select any discovered destination to travel instantly.%s  ★ Unrecruited Stars  •  ! Side Quests." % orion_note, 13, UITheme.TEXT_MUTED)
	map_sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(map_sub_lbl)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	_content.add_child(grid)

	for mid_v in DataRegistry.maps.keys():
		var mid: String = str(mid_v)
		var m: Dictionary = DataRegistry.maps[mid]
		if not bool(m.get("fast_travel", false)):
			continue
		var disc: bool = GameState.discovered_maps.has(mid) or GameState.recruited_stars.has("orion")
		var waiting_stars: int = QuestGraphEngine.get_recruitable_stars_on_map(mid).size()
		var waiting_quests: int = SideQuestEngine.get_active_stages_on_map(mid).size()
		var is_here: bool = (mid == GameState.current_map)

		var label_txt: String = str(m.get("name", mid))
		if is_here:
			label_txt += " [HERE]"
		elif disc:
			if waiting_stars > 0:
				label_txt += "  ★%d" % waiting_stars
			if waiting_quests > 0:
				label_txt += "  !%d" % waiting_quests

		var b := Button.new()
		b.text = label_txt
		b.disabled = (not disc) or is_here
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UITheme.style_button(b, UITheme.HP_GREEN if is_here else UITheme.BORDER_GOLD)
		b.add_theme_font_size_override("font_size", 14)
		var target_mid: String = mid
		b.pressed.connect(func():
			AudioManager.play_sfx("sfx_confirm")
			close_menu(true)
			SceneRouter.goto_map(target_mid, "default")
		)
		grid.add_child(b)


# ==============================================================================
# TAB 8: 12-SLOT SAVE & LOAD CHRONICLE
# ==============================================================================

func _show_save() -> void:
	_clear()
	_refresh_nav_summary()
	_title_lbl.text = "Save & Load Chronicle (Autosave + 12 Slots)"

	if _save_feedback_text != "":
		var fb_card: PanelContainer = PanelContainer.new()
		var fb_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.08, 0.18, 0.12, 0.96), UITheme.HP_GREEN, 6, 2)
		fb_sb.content_margin_left = 12
		fb_sb.content_margin_right = 12
		fb_sb.content_margin_top = 6
		fb_sb.content_margin_bottom = 6
		fb_card.add_theme_stylebox_override("panel", fb_sb)
		var fb_lbl: Label = UITheme.make_label(_save_feedback_text, 14, UITheme.HP_GREEN)
		fb_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb_card.add_child(fb_lbl)
		_content.add_child(fb_card)

	var saves_by_slot: Dictionary = {}
	for meta in SaveManager.list_save_slots():
		saves_by_slot[int(meta.get("slot", -1))] = meta

	# Slot 0: Autosave (Load only)
	_add_save_slot_row(0, saves_by_slot.get(0, {}) as Dictionary, false)

	# Slots 1..12: Save & Load
	for slot: int in range(1, SaveManager.MAX_SLOTS + 1):
		_add_save_slot_row(slot, saves_by_slot.get(slot, {}) as Dictionary, true)


func _add_save_slot_row(slot: int, meta: Dictionary, can_save: bool) -> void:
	var has_data: bool = not meta.is_empty()
	var ng_cycle: int = int(meta.get("ng_plus_cycle", 0)) if has_data else 0
	var card_border: Color = Color(1.0, 0.86, 0.36, 1.0) if (has_data and ng_cycle >= 1) else (UITheme.BORDER_GOLD if has_data else Color(0.34, 0.31, 0.40, 0.85))
	var card: PanelContainer = PanelContainer.new()
	UITheme.style_panel(card, card_border)
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	card.add_child(hb)

	var slot_name: String = "AUTOSAVE" if slot == 0 else ("SLOT %02d" % slot)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 4)
	hb.add_child(vb)

	if has_data:
		var head_hb: HBoxContainer = HBoxContainer.new()
		head_hb.add_theme_constant_override("separation", 6)
		vb.add_child(head_hb)

		var title_lbl: Label = UITheme.make_label(
			"[%s]  %s  —  %s" % [
				slot_name,
				str(meta.get("chapter_title", "Chronicle")),
				str(meta.get("map_name", "Orenthia")),
			],
			14, UITheme.TEXT_GOLD
		)
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.clip_text = true
		title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		head_hb.add_child(title_lbl)

		var diff_label: String = str(meta.get("difficulty_label", SaveManager.format_difficulty_label(str(meta.get("difficulty", "classic")))))
		head_hb.add_child(_make_legend_pill(diff_label, _difficulty_badge_color(diff_label)))

		if ng_cycle >= 1:
			var ng_txt: String = "♛ NG+" if ng_cycle == 1 else "♛ NG+%d" % ng_cycle
			head_hb.add_child(_make_legend_pill(ng_txt, Color(1.0, 0.86, 0.34, 1.0)))

		var body_hb: HBoxContainer = HBoxContainer.new()
		body_hb.add_theme_constant_override("separation", 10)
		vb.add_child(body_hb)

		var party_v: Variant = meta.get("party_ids", [])
		var party_ids: Array = party_v as Array if typeof(party_v) == TYPE_ARRAY else []
		var portraits_hb: HBoxContainer = HBoxContainer.new()
		portraits_hb.name = "PartyPortraitStrip_%02d" % slot
		portraits_hb.add_theme_constant_override("separation", 4)
		body_hb.add_child(portraits_hb)

		if party_ids.is_empty():
			var legacy_lbl: Label = UITheme.make_label("(Legacy Save)", 11, UITheme.TEXT_MUTED)
			legacy_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			portraits_hb.add_child(legacy_lbl)
		else:
			var shown_p: int = 0
			for sid_v in party_ids:
				if shown_p >= 6:
					break
				var sid: String = str(sid_v).strip_edges()
				if sid == "":
					continue
				portraits_hb.add_child(_make_mini_portrait_badge(sid, 30))
				shown_p += 1

		var stars_count: int = int(meta.get("stars_count", meta.get("stars", 0)))
		var castle_tier: int = int(meta.get("castle_tier", 0))
		var playtime_str: String = str(meta.get("playtime_str", ""))
		if playtime_str.strip_edges().is_empty():
			playtime_str = SaveManager.format_playtime_hm(float(meta.get("playtime_seconds", 0.0)))
		var saved_at: String = str(meta.get("saved_at", ""))
		var stats_txt: String = "Stars %d/108  •  Fortress T%d  •  %d Potch  •  %s" % [
			stars_count,
			castle_tier,
			int(meta.get("potch", 0)),
			playtime_str,
		]
		if saved_at != "":
			stats_txt += "  •  %s" % saved_at
		var stats_lbl: Label = UITheme.make_label(stats_txt, 12, UITheme.TEXT_CREAM)
		stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stats_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		stats_lbl.clip_text = true
		stats_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		body_hb.add_child(stats_lbl)
	else:
		vb.add_child(UITheme.make_label("[%s]  — Empty Chronicle Slot —" % slot_name, 14, UITheme.TEXT_MUTED))

	var btn_hb: HBoxContainer = HBoxContainer.new()
	btn_hb.add_theme_constant_override("separation", 6)
	btn_hb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(btn_hb)

	var sl: int = slot
	if can_save:
		var save_b: Button = Button.new()
		save_b.text = "Overwrite" if has_data else "Save"
		_style_compact_nav_button(save_b, UITheme.BORDER_GOLD, 14, 10, 5)
		save_b.pressed.connect(func() -> void:
			if SaveManager.save_game(sl):
				_save_feedback_text = "✓ Saved to Slot %02d!" % sl
				_show_save()
		)
		btn_hb.add_child(save_b)

	var load_b: Button = Button.new()
	load_b.text = "Load"
	load_b.disabled = not has_data
	_style_compact_nav_button(load_b, Color(0.45, 0.82, 1.0), 14, 10, 5)
	load_b.pressed.connect(func() -> void:
		if SaveManager.load_game(sl):
			AudioManager.play_sfx("sfx_confirm")
			close_menu(true)
			SceneRouter.goto_map(GameState.current_map, "load")
	)
	btn_hb.add_child(load_b)

	_content.add_child(card)


# ==============================================================================
# TAB 9: SETTINGS (TEXT SPEED, AUDIO MUTE / VOLUME, BATTLE AUTO-MODE)
# ==============================================================================

func _is_fullscreen_display_mode() -> bool:
	if DisplayServer.get_name() == "headless":
		return GameState.flags.get("ui_display_fullscreen", false) == true
	var wmode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	return wmode == DisplayServer.WINDOW_MODE_FULLSCREEN or wmode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


func _set_fullscreen_display_mode(enable_fullscreen: bool) -> void:
	GameState.flags["ui_display_fullscreen"] = enable_fullscreen
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if enable_fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		)


func _show_settings() -> void:
	_clear()
	_refresh_nav_summary()
	_title_lbl.text = "System Settings"

	# Display Mode Card (Windowed <-> Fullscreen toggle for desktop / macOS)
	var is_fs: bool = _is_fullscreen_display_mode()
	var disp_card: PanelContainer = PanelContainer.new()
	disp_card.name = "DisplayModeCard"
	UITheme.style_panel(disp_card)
	var disp_vb: VBoxContainer = VBoxContainer.new()
	disp_vb.add_theme_constant_override("separation", 8)
	disp_card.add_child(disp_vb)
	disp_vb.add_child(UITheme.make_label(
		"Display Mode (Current: %s)" % ("Fullscreen" if is_fs else "Windowed"),
		16,
		UITheme.TEXT_GOLD
	))
	var disp_hb: HBoxContainer = HBoxContainer.new()
	disp_hb.add_theme_constant_override("separation", 8)
	disp_vb.add_child(disp_hb)
	for dmode_pair in [["Windowed", false], ["Fullscreen", true]]:
		var dmlbl: String = str(dmode_pair[0])
		var dm_fs: bool = bool(dmode_pair[1])
		var is_cur_dm: bool = (is_fs == dm_fs)
		var dmb: Button = Button.new()
		dmb.name = "DisplayModeBtn_%s" % ("Fullscreen" if dm_fs else "Windowed")
		dmb.text = ("✓ " if is_cur_dm else "") + dmlbl
		dmb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.style_button(dmb, Color(1.0, 0.90, 0.45) if is_cur_dm else UITheme.BORDER_GOLD)
		dmb.add_theme_font_size_override("font_size", 15)
		if is_cur_dm:
			dmb.add_theme_color_override("font_color", UITheme.TEXT_GOLD)
		var cap_fs: bool = dm_fs
		dmb.pressed.connect(func() -> void:
			_set_fullscreen_display_mode(cap_fs)
			AudioManager.play_sfx("sfx_confirm")
			_show_settings()
		)
		disp_hb.add_child(dmb)
	var disp_hint: Label = UITheme.make_label(
		"Switch cleanly between Windowed and Fullscreen display modes at any time.",
		12,
		UITheme.TEXT_MUTED
	)
	disp_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	disp_vb.add_child(disp_hint)
	_content.add_child(disp_card)

	# Window Theme Selector Card (Classic Suikoden II Frame & Palette Customization)
	var active_theme: Dictionary = UITheme.get_active_window_theme()
	var theme_card: PanelContainer = PanelContainer.new()
	UITheme.style_panel(theme_card)
	var wvb: VBoxContainer = VBoxContainer.new()
	wvb.add_theme_constant_override("separation", 8)
	theme_card.add_child(wvb)
	wvb.add_child(UITheme.make_label(
		"Window Theme (Current: %s — %s)" % [
			str(active_theme.get("name", "Alabaster Classic")),
			str(active_theme.get("subtitle", "Deep Slate & Antique Gold")),
		],
		16,
		UITheme.TEXT_GOLD
	))
	var theme_grid: GridContainer = GridContainer.new()
	theme_grid.columns = 2
	theme_grid.add_theme_constant_override("h_separation", 10)
	theme_grid.add_theme_constant_override("v_separation", 8)
	wvb.add_child(theme_grid)

	var all_themes: Array = UITheme.get_window_themes()
	for t_v in all_themes:
		if typeof(t_v) != TYPE_DICTIONARY:
			continue
		var tdef: Dictionary = t_v as Dictionary
		var tid: String = str(tdef.get("id", ""))
		var tname: String = str(tdef.get("name", tid))
		var tsub: String = str(tdef.get("subtitle", ""))
		var t_bg: Color = tdef.get("bg_dark", UITheme.BG_DARK) as Color
		var t_border: Color = tdef.get("border", UITheme.BORDER_GOLD) as Color
		var is_cur_theme: bool = (UITheme.current_theme_id == tid)

		var row_card: PanelContainer = PanelContainer.new()
		row_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(t_bg, t_border, 6, 3 if is_cur_theme else 2))
		var row_hb: HBoxContainer = HBoxContainer.new()
		row_hb.add_theme_constant_override("separation", 10)
		row_card.add_child(row_hb)

		# Dual-color frame swatch (border outer + bg inner)
		var sw_outer: ColorRect = ColorRect.new()
		sw_outer.custom_minimum_size = Vector2(34, 34)
		sw_outer.color = t_border
		var sw_inner: ColorRect = ColorRect.new()
		sw_inner.color = t_bg
		sw_inner.set_anchors_preset(Control.PRESET_FULL_RECT)
		sw_inner.offset_left = 4
		sw_inner.offset_right = -4
		sw_inner.offset_top = 4
		sw_inner.offset_bottom = -4
		sw_outer.add_child(sw_inner)
		row_hb.add_child(sw_outer)

		var lbl_vb: VBoxContainer = VBoxContainer.new()
		lbl_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_vb.add_theme_constant_override("separation", 2)
		row_hb.add_child(lbl_vb)
		lbl_vb.add_child(UITheme.make_label(
			("✓ " if is_cur_theme else "") + tname,
			14,
			UITheme.TEXT_GOLD if is_cur_theme else UITheme.TEXT_CREAM
		))
		lbl_vb.add_child(UITheme.make_label(tsub, 12, UITheme.TEXT_MUTED))

		var pick_t: Button = Button.new()
		pick_t.text = "Active" if is_cur_theme else "Apply"
		pick_t.disabled = is_cur_theme
		UITheme.style_button(pick_t, t_border)
		pick_t.add_theme_font_size_override("font_size", 13)
		var cap_tid: String = tid
		pick_t.pressed.connect(func() -> void:
			if UITheme.set_window_theme(cap_tid):
				AudioManager.play_sfx("sfx_confirm")
				_apply_window_theme()
				_show_settings()
		)
		row_hb.add_child(pick_t)
		theme_grid.add_child(row_card)
	_content.add_child(theme_card)

	# Difficulty Mode Card
	var diff_card := PanelContainer.new()
	UITheme.style_panel(diff_card)
	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 8)
	diff_card.add_child(dvb)
	dvb.add_child(UITheme.make_label("Combat Difficulty (Current: %s)" % GameState.difficulty.capitalize(), 16, UITheme.TEXT_GOLD))
	var dhb := HBoxContainer.new()
	dhb.add_theme_constant_override("separation", 8)
	dvb.add_child(dhb)
	for dpair in [["Story (0.72x)", "story"], ["Classic Suikoden (1.0x)", "classic"], ["Tactician Hard (1.28x)", "tactician"]]:
		var dlbl: String = str(dpair[0])
		var dcode: String = str(dpair[1])
		var db := Button.new()
		db.text = dlbl
		var d_active: bool = (GameState.difficulty == dcode)
		UITheme.style_button(db, Color(1.0, 0.90, 0.45) if d_active else UITheme.BORDER_GOLD)
		if d_active:
			db.add_theme_color_override("font_color", UITheme.TEXT_GOLD)
		db.pressed.connect(func():
			GameState.difficulty = dcode
			AudioManager.play_sfx("sfx_confirm")
			_show_settings()
		)
		dhb.add_child(db)
	_content.add_child(diff_card)

	# Auto-Battle Tactic Selector Card
	var cur_tactic: int = CombatEngine.get_auto_tactic_mode()
	var tactic_card: PanelContainer = PanelContainer.new()
	tactic_card.name = "AutoBattleTacticCard"
	UITheme.style_panel(tactic_card)
	var tact_vb: VBoxContainer = VBoxContainer.new()
	tact_vb.add_theme_constant_override("separation", 8)
	tactic_card.add_child(tact_vb)
	tact_vb.add_child(UITheme.make_label(
		"⚔ Auto-Battle Tactic (Current: %s)" % CombatEngine.get_auto_tactic_label(cur_tactic),
		16,
		UITheme.TEXT_GOLD
	))
	var tactic_descs: Array[String] = [
		"Guards telegraphed boss ultimates, heals critically wounded allies (<45% HP), and mixes attacks & runes sensibly.",
		"Unleashes available Unite Attacks first, targets enemy elemental weaknesses with strongest Runes, then high-STR strikes.",
		"Spends 0 Rune MP — purely physical attacks plus Defend against telegraphed boss ultimates to save MP for bosses.",
		"Prioritizes revives and healing/cleanse/shield/regen whenever any ally is <75% HP; wounded casters defend while vanguard guards.",
	]
	var tactic_accents: Array[Color] = [
		Color(1.0, 0.90, 0.45, 1.0),
		Color(1.0, 0.44, 0.34, 1.0),
		Color(0.46, 0.84, 1.0, 1.0),
		Color(0.38, 0.94, 0.56, 1.0),
	]
	var tact_hb: HBoxContainer = HBoxContainer.new()
	tact_hb.add_theme_constant_override("separation", 8)
	tact_vb.add_child(tact_hb)
	for t_idx in range(CombatEngine.AUTO_TACTIC_NAMES.size()):
		var t_name: String = CombatEngine.AUTO_TACTIC_NAMES[t_idx]
		var t_desc: String = tactic_descs[t_idx]
		var t_accent: Color = tactic_accents[t_idx]
		var t_active: bool = (cur_tactic == t_idx)
		var tb: Button = Button.new()
		tb.name = "AutoTacticBtn_%d" % t_idx
		tb.text = ("✓ " if t_active else "") + t_name
		tb.tooltip_text = t_desc
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.style_button(tb, t_accent if t_active else UITheme.BORDER_GOLD)
		if t_active:
			tb.add_theme_color_override("font_color", t_accent.lightened(0.22))
		var cap_tactic: int = t_idx
		tb.pressed.connect(func() -> void:
			CombatEngine.set_auto_tactic_mode(cap_tactic)
			AudioManager.play_sfx("sfx_confirm")
			_show_settings()
		)
		tact_hb.add_child(tb)
	var tact_desc_lbl: Label = UITheme.make_label(
		"%s  •  Also cycle live in battle via [T] or top-bar button." % tactic_descs[cur_tactic],
		12,
		UITheme.TEXT_MUTED
	)
	tact_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tact_vb.add_child(tact_desc_lbl)
	_content.add_child(tactic_card)

	# Dialogue Text Speed Selector Card
	var cur_speed: int = DialogueBox.get_text_speed_mode()
	var speed_card: PanelContainer = PanelContainer.new()
	speed_card.name = "DialogueSpeedCard"
	UITheme.style_panel(speed_card)
	var tvb: VBoxContainer = VBoxContainer.new()
	tvb.add_theme_constant_override("separation", 8)
	speed_card.add_child(tvb)
	var speed_labels: Array[String] = [
		"Classic",
		"Fast (2.2×)",
		"Instant",
	]
	var speed_descs: Array[String] = [
		"Traditional PS1 typewriter cadence with crisp character voice blips.",
		"Brisk narrative pacing at 2.2× typewriter cadence for swift reading.",
		"Immediate full-line display with zero typewriter delay.",
	]
	var speed_accents: Array[Color] = [
		Color(1.0, 0.90, 0.45, 1.0),
		Color(0.46, 0.84, 1.0, 1.0),
		Color(0.38, 0.94, 0.56, 1.0),
	]
	tvb.add_child(UITheme.make_label(
		"✦ Dialogue Text Speed (Current: %s)" % speed_labels[cur_speed],
		16,
		UITheme.TEXT_GOLD
	))
	var thb: HBoxContainer = HBoxContainer.new()
	thb.add_theme_constant_override("separation", 8)
	tvb.add_child(thb)
	for s_idx: int in range(speed_labels.size()):
		var s_name: String = speed_labels[s_idx]
		var s_desc: String = speed_descs[s_idx]
		var s_accent: Color = speed_accents[s_idx]
		var s_active: bool = (cur_speed == s_idx)
		var sb_btn: Button = Button.new()
		sb_btn.name = "DialogueSpeedBtn_%d" % s_idx
		sb_btn.text = ("✓ " if s_active else "") + s_name
		sb_btn.tooltip_text = s_desc
		sb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.style_button(sb_btn, s_accent if s_active else UITheme.BORDER_GOLD)
		if s_active:
			sb_btn.add_theme_color_override("font_color", s_accent.lightened(0.22))
		var cap_speed: int = s_idx
		sb_btn.pressed.connect(func() -> void:
			GameState.flags[DialogueBox.TEXT_SPEED_FLAG_KEY] = cap_speed
			GameState.text_speed = 1.0
			AudioManager.play_sfx("sfx_cursor")
			_show_settings()
		)
		thb.add_child(sb_btn)
	var speed_desc_lbl: Label = UITheme.make_label(
		"%s  •  Also cycle live in cutscenes via the Speed pill." % speed_descs[cur_speed],
		12,
		UITheme.TEXT_MUTED
	)
	speed_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tvb.add_child(speed_desc_lbl)
	_content.add_child(speed_card)

	# Audio Settings Card
	var aud_card := PanelContainer.new()
	UITheme.style_panel(aud_card)
	var avb := VBoxContainer.new()
	avb.add_theme_constant_override("separation", 10)
	aud_card.add_child(avb)
	avb.add_child(UITheme.make_label("Audio Controls", 16, UITheme.TEXT_GOLD))

	var mute_b := Button.new()
	mute_b.text = "Audio Status: MUTED (Click to Unmute)" if AudioManager.muted else "Audio Status: ON (Click to Mute)"
	UITheme.style_button(mute_b, UITheme.BORDER_CRIMSON if AudioManager.muted else UITheme.HP_GREEN)
	mute_b.pressed.connect(func():
		AudioManager.set_muted(not AudioManager.muted)
		if not AudioManager.muted:
			AudioManager.play_sfx("sfx_confirm")
		_show_settings()
	)
	avb.add_child(mute_b)

	# BGM Volume Slider
	var bgm_hb := HBoxContainer.new()
	bgm_hb.add_theme_constant_override("separation", 12)
	avb.add_child(bgm_hb)
	var bgm_lbl := UITheme.make_label("BGM Volume: %.0f dB" % AudioManager.bgm_volume_db, 14, UITheme.TEXT_CREAM)
	bgm_lbl.custom_minimum_size = Vector2(180, 0)
	bgm_hb.add_child(bgm_lbl)
	var bgm_slider := HSlider.new()
	bgm_slider.min_value = -24.0
	bgm_slider.max_value = 0.0
	bgm_slider.step = 1.0
	bgm_slider.value = clampf(AudioManager.bgm_volume_db, -24.0, 0.0)
	bgm_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bgm_slider.value_changed.connect(func(val: float):
		AudioManager.set_bgm_volume_db(val)
		bgm_lbl.text = "BGM Volume: %.0f dB" % AudioManager.bgm_volume_db
	)
	bgm_hb.add_child(bgm_slider)

	# SFX Volume Slider
	var sfx_hb := HBoxContainer.new()
	sfx_hb.add_theme_constant_override("separation", 12)
	avb.add_child(sfx_hb)
	var sfx_lbl := UITheme.make_label("SFX Volume: %.0f dB" % AudioManager.sfx_volume_db, 14, UITheme.TEXT_CREAM)
	sfx_lbl.custom_minimum_size = Vector2(180, 0)
	sfx_hb.add_child(sfx_lbl)
	var sfx_slider := HSlider.new()
	sfx_slider.min_value = -24.0
	sfx_slider.max_value = 0.0
	sfx_slider.step = 1.0
	sfx_slider.value = clampf(AudioManager.sfx_volume_db, -24.0, 0.0)
	sfx_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sfx_slider.value_changed.connect(func(val: float):
		AudioManager.sfx_volume_db = val
		sfx_lbl.text = "SFX Volume: %.0f dB" % val
		AudioManager.play_sfx("sfx_cursor")
	)
	sfx_hb.add_child(sfx_slider)
	_content.add_child(aud_card)

	# Battle Auto-Mode Card
	var auto_card := PanelContainer.new()
	UITheme.style_panel(auto_card)
	var bvb := VBoxContainer.new()
	bvb.add_theme_constant_override("separation", 8)
	auto_card.add_child(bvb)
	bvb.add_child(UITheme.make_label("Default Battle Auto-Mode (Current: %s)" % GameState.battle_auto_mode.capitalize(), 16, UITheme.TEXT_GOLD))
	var bhb := HBoxContainer.new()
	bhb.add_theme_constant_override("separation", 8)
	bvb.add_child(bhb)
	for pair in [["Manual (Off)", "off"], ["Smart Tactics", "smart"], ["Free Will (Attack)", "attack"]]:
		var albl: String = str(pair[0])
		var amode: String = str(pair[1])
		var ab := Button.new()
		ab.text = albl
		var is_cur: bool = (GameState.battle_auto_mode == amode)
		UITheme.style_button(ab, Color(1.0, 0.90, 0.45) if is_cur else UITheme.BORDER_GOLD)
		if is_cur:
			ab.add_theme_color_override("font_color", UITheme.TEXT_GOLD)
		ab.pressed.connect(func():
			GameState.battle_auto_mode = amode
			AudioManager.play_sfx("sfx_confirm")
			_show_settings()
		)
		bhb.add_child(ab)
	_content.add_child(auto_card)
