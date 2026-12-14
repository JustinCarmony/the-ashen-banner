class_name TabletopCardGame
extends CanvasLayer
## Banner & Crown — Interactive 3x3 Tabletop Card Mini-Game for Fortress Alabaster.
## Inspired by classic JRPG tavern card games (Triple Triad & Suikoden).
## Zero orphan node leaks; strictly typed for Godot 4.7.2.

signal game_closed
signal match_finished(result: Dictionary)

const CARD_DATA_PATH: String = "res://data/castle/card_game.json"
const CARD_BANNER_EMBLEM_PATH: String = "res://assets/art/ui/icon_card_banner.png"
const DECK_SIZE: int = 5
const GRID_DIM: int = 3
const TOTAL_CELLS: int = 9

const RARITY_COLORS: Dictionary = {
	"common": Color(0.76, 0.80, 0.86, 1.0),
	"uncommon": Color(0.36, 0.88, 0.62, 1.0),
	"rare": Color(0.38, 0.78, 1.0, 1.0),
	"epic": Color(0.84, 0.50, 1.0, 1.0),
	"starlight": Color(1.0, 0.84, 0.32, 1.0),
}

const RARITY_LABELS: Dictionary = {
	"common": "Common",
	"uncommon": "Uncommon",
	"rare": "Rare",
	"epic": "Epic",
	"starlight": "Starlight",
}

const PLAYER_BG: Color = Color(0.38, 0.09, 0.14, 0.98)
const PLAYER_BORDER: Color = Color(0.95, 0.78, 0.36, 1.0)
const RIVAL_BG: Color = Color(0.11, 0.18, 0.34, 0.98)
const RIVAL_BORDER: Color = Color(0.56, 0.76, 0.98, 1.0)
const EMPTY_CELL_BG: Color = Color(0.08, 0.12, 0.11, 0.92)
const EMPTY_CELL_BORDER: Color = Color(0.42, 0.36, 0.24, 0.88)
const FLIP_GLOW_BORDER: Color = Color(1.0, 0.90, 0.40, 1.0)

# Cached data from DataRegistry / JSON fallback
var _data_loaded: bool = false
var _cards_list: Array[Dictionary] = []
var _cards_by_id: Dictionary = {}
var _rivals_list: Array[Dictionary] = []
var _rivals_by_id: Dictionary = {}

# Player custom deck selection (up to 5 owned card IDs; falls back to top 5 owned)
var _custom_deck: Array[String] = []
var _custom_deck_edited: bool = false

# Active Match State
var _active_view: String = "lobby" # "lobby" | "match" | "collection" | "rules"
var _match_active: bool = false
var _match_over: bool = false
var _current_rival: Dictionary = {}
var _player_hand: Array[Dictionary] = []
var _rival_hand: Array[Dictionary] = []
var _board: Array[Dictionary] = [] # 9 dicts: {} when empty, else {card_id, owner, card, flipped}
var _current_turn: String = "player" # "player" | "rival"
var _selected_hand_idx: int = 0
var _player_score: int = 0
var _rival_score: int = 0
var _moves_played: int = 0
var _total_flips: int = 0
var _double_flips: int = 0
var _last_callout: String = ""
var _last_log_line: String = ""
var _last_match_result: Dictionary = {}

# Pacing timers driven in _process (zero dangling SceneTreeTimers)
var _ai_think_timer: float = 0.0
var _callout_timer: float = 0.0

# UI Node References (all strictly parented to self)
var _ui_built: bool = false
var _frame: PanelContainer = null
var _header_title_lbl: Label = null
var _header_stats_lbl: Label = null
var _tab_lobby_btn: Button = null
var _tab_collection_btn: Button = null
var _tab_rules_btn: Button = null
var _close_btn: Button = null

var _lobby_view: VBoxContainer = null
var _lobby_grid: GridContainer = null
var _lobby_deck_lbl: Label = null
var _lobby_duel_buttons: Array[Button] = []
var _edit_deck_btn: Button = null
var _suppress_hand_focus_sfx: bool = false

var _match_view: VBoxContainer = null
var _score_player_lbl: Label = null
var _score_center_lbl: Label = null
var _score_rival_lbl: Label = null
var _callout_banner: PanelContainer = null
var _callout_lbl: Label = null
var _player_hand_slots: Array[Dictionary] = []
var _rival_hand_slots: Array[Dictionary] = []
var _board_cells: Array[Dictionary] = []
var _rival_portrait_rect: TextureRect = null
var _rival_name_lbl: Label = null
var _rival_quote_lbl: Label = null
var _match_log_lbl: Label = null
var _match_actions_bar: HBoxContainer = null
var _rematch_btn: Button = null
var _back_lobby_btn: Button = null

var _collection_view: VBoxContainer = null
var _collection_summary_lbl: Label = null
var _collection_grid: GridContainer = null
var _collection_auto_btn: Button = null
var _collection_toggle_buttons: Array[Button] = []

var _rules_view: VBoxContainer = null


func _exit_tree() -> void:
	_lobby_duel_buttons.clear()
	_collection_toggle_buttons.clear()


func _ready() -> void:
	layer = 48
	_ensure_data_loaded()
	_restore_custom_deck_from_state()
	_build_ui()
	visible = false


func _process(delta: float) -> void:
	if _callout_timer > 0.0:
		_callout_timer = maxf(0.0, _callout_timer - delta)
		if _callout_timer <= 0.0 and _callout_banner != null and not _match_over:
			_callout_banner.visible = false

	if _ai_think_timer > 0.0:
		_ai_think_timer -= delta
		if _ai_think_timer <= 0.0:
			_ai_think_timer = 0.0
			if _match_active and not _match_over and _current_turn == "rival":
				play_ai_turn()
			else:
				_set_header_tabs_disabled(false)


func _is_key_pressed(event: InputEvent, key_code: Key, allow_modifiers: bool = false) -> bool:
	if not (event is InputEventKey):
		return false
	var ke: InputEventKey = event as InputEventKey
	if not ke.pressed:
		return false
	if not allow_modifiers and (ke.ctrl_pressed or ke.alt_pressed or ke.meta_pressed):
		return false
	return ke.keycode == key_code or ke.physical_keycode == key_code


func _is_joy_pressed(event: InputEvent, btn: JoyButton) -> bool:
	if not (event is InputEventJoypadButton):
		return false
	var jb: InputEventJoypadButton = event as InputEventJoypadButton
	return jb.pressed and jb.button_index == btn


func _mark_input_handled() -> void:
	if is_inside_tree() and get_viewport() != null:
		get_viewport().set_input_as_handled()


func _get_focus_owner_safe() -> Control:
	if not is_inside_tree() or get_viewport() == null:
		return null
	var owner_ctrl: Control = get_viewport().gui_get_focus_owner()
	if owner_ctrl != null and is_instance_valid(owner_ctrl):
		return owner_ctrl
	return null


func _is_focus_in_board() -> bool:
	var owner_ctrl: Control = _get_focus_owner_safe()
	if owner_ctrl == null:
		return false
	for cell_w in _board_cells:
		var btn_v: Variant = cell_w.get("btn", null)
		if btn_v is Control and (btn_v as Control) == owner_ctrl:
			return true
	return false


func _is_focus_in_hand() -> bool:
	var owner_ctrl: Control = _get_focus_owner_safe()
	if owner_ctrl == null:
		return false
	for slot in _player_hand_slots:
		var btn_v: Variant = slot.get("btn", null)
		if btn_v is Control and (btn_v as Control) == owner_ctrl:
			return true
	return false


func _digit_key_to_hand_index(event: InputEvent) -> int:
	if not (event is InputEventKey):
		return -1
	var ke: InputEventKey = event as InputEventKey
	if not ke.pressed or ke.echo or ke.ctrl_pressed or ke.alt_pressed or ke.meta_pressed:
		return -1
	var code: Key = ke.keycode if ke.keycode != KEY_NONE else ke.physical_keycode
	match code:
		KEY_1, KEY_KP_1: return 0
		KEY_2, KEY_KP_2: return 1
		KEY_3, KEY_KP_3: return 2
		KEY_4, KEY_KP_4: return 3
		KEY_5, KEY_KP_5: return 4
		_: return -1


func _cycle_non_match_tab(delta: int) -> void:
	var tabs: Array[String] = ["lobby", "collection", "rules"]
	var cur_idx: int = tabs.find(_active_view)
	if cur_idx < 0:
		return
	var next_tab: String = tabs[(cur_idx + delta + tabs.size()) % tabs.size()]
	AudioManager.play_sfx("sfx_page_turn")
	_switch_view(next_tab)
	if next_tab == "lobby":
		_refresh_lobby_ui()
	elif next_tab == "collection":
		_refresh_collection_ui()
	else:
		call_deferred("_focus_rules_default")


func _input(event: InputEvent) -> void:
	if not visible or not is_inside_tree():
		return

	# Active match 1-5 quick card selection hotkeys
	if _active_view == "match" and _match_active and not _match_over and _current_turn == "player":
		var hand_key_idx: int = _digit_key_to_hand_index(event)
		if hand_key_idx >= 0:
			if hand_key_idx < _player_hand.size():
				_selected_hand_idx = hand_key_idx
				AudioManager.play_sfx("sfx_cursor")
				_refresh_hand_selection_styles()
				_wire_match_focus_neighbors()
				if not _is_focus_in_board():
					_focus_first_empty_board_cell()
			_mark_input_handled()
			return

	# Cancel / Back: return focus to hand on board, return to lobby from sub-tabs, or close cleanly
	var is_cancel: bool = (
		not event.is_echo()
		and (
			event.is_action_pressed("cancel")
			or event.is_action_pressed("ui_cancel")
			or _is_key_pressed(event, KEY_ESCAPE, true)
			or _is_key_pressed(event, KEY_BACKSPACE, true)
			or _is_joy_pressed(event, JOY_BUTTON_B)
		)
	)
	if is_cancel:
		if _active_view == "match" and _match_active and not _match_over and _is_focus_in_board():
			AudioManager.play_sfx("sfx_cancel")
			_focus_player_hand(_selected_hand_idx)
			_mark_input_handled()
			return
		if _active_view == "collection" or _active_view == "rules":
			AudioManager.play_sfx("sfx_cancel")
			_switch_view("lobby")
			_refresh_lobby_ui()
			_mark_input_handled()
			return
		close_game()
		_mark_input_handled()
		return

	# Tab cycling via LB/RB or Q/E in Lobby / Collection / Rules views
	if _active_view != "match" and not event.is_echo():
		if event.is_action_pressed("ui_page_up") or _is_key_pressed(event, KEY_Q, false) or _is_joy_pressed(event, JOY_BUTTON_LEFT_SHOULDER):
			_cycle_non_match_tab(-1)
			_mark_input_handled()
			return
		if event.is_action_pressed("ui_page_down") or _is_key_pressed(event, KEY_E, false) or _is_joy_pressed(event, JOY_BUTTON_RIGHT_SHOULDER):
			_cycle_non_match_tab(1)
			_mark_input_handled()
			return

	# Focus recovery if directional input is pressed while no control in this overlay has focus
	if (
		event.is_action_pressed("ui_up")
		or event.is_action_pressed("ui_down")
		or event.is_action_pressed("ui_left")
		or event.is_action_pressed("ui_right")
	):
		var cur_focus: Control = _get_focus_owner_safe()
		if cur_focus == null or not cur_focus.is_visible_in_tree() or not is_ancestor_of(cur_focus):
			_focus_active_view_default()
			_mark_input_handled()
			return


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not is_inside_tree():
		return
	if not event.is_echo() and (_is_joy_pressed(event, JOY_BUTTON_A) or _is_key_pressed(event, KEY_Z, false)):
		var cur_focus: Control = _get_focus_owner_safe()
		if cur_focus is BaseButton and is_ancestor_of(cur_focus):
			var bb: BaseButton = cur_focus as BaseButton
			if not bb.disabled and bb.is_visible_in_tree():
				_mark_input_handled()
				bb.pressed.emit()
				return


# =============================================================================
# STATIC HELPERS (Zero-Allocation Queries for CastleFacilityUI Quick Cards)
# =============================================================================

static func _get_autoload(autoload_name: String) -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var st: SceneTree = ml as SceneTree
		if st.root != null:
			return st.root.get_node_or_null(autoload_name)
	return null


static func _load_raw_card_game_doc() -> Dictionary:
	var dr: Node = _get_autoload("DataRegistry")
	if dr != null:
		var cg_v: Variant = dr.get("card_game")
		if typeof(cg_v) == TYPE_DICTIONARY and not (cg_v as Dictionary).is_empty():
			return cg_v as Dictionary
	if FileAccess.file_exists(CARD_DATA_PATH):
		var txt: String = FileAccess.get_file_as_string(CARD_DATA_PATH)
		if not txt.is_empty():
			var parser: JSON = JSON.new()
			if parser.parse(txt) == OK and typeof(parser.data) == TYPE_DICTIONARY:
				return parser.data as Dictionary
	return {}


static func get_beaten_rival_count() -> int:
	var doc: Dictionary = _load_raw_card_game_doc()
	var rivals_v: Variant = doc.get("rivals", [])
	if typeof(rivals_v) != TYPE_ARRAY:
		return 0
	var gs: Node = _get_autoload("GameState")
	if gs == null:
		return 0
	var count: int = 0
	var rivals_arr: Array = rivals_v as Array
	for r_v in rivals_arr:
		if typeof(r_v) == TYPE_DICTIONARY:
			var r: Dictionary = r_v as Dictionary
			var rid: String = str(r.get("id", ""))
			if rid != "" and bool(gs.call("has_flag", "flag_card_rival_" + rid + "_won")):
				count += 1
	return count


static func get_total_rival_count() -> int:
	var doc: Dictionary = _load_raw_card_game_doc()
	var rivals_v: Variant = doc.get("rivals", [])
	if typeof(rivals_v) == TYPE_ARRAY:
		return maxi(6, (rivals_v as Array).size())
	return 6


static func get_owned_card_count() -> int:
	var doc: Dictionary = _load_raw_card_game_doc()
	var cards_v: Variant = doc.get("cards", [])
	if typeof(cards_v) != TYPE_ARRAY:
		return 0
	var gs: Node = _get_autoload("GameState")
	var count: int = 0
	var cards_arr: Array = cards_v as Array
	for c_v in cards_arr:
		if typeof(c_v) == TYPE_DICTIONARY:
			var c: Dictionary = c_v as Dictionary
			var cid: String = str(c.get("id", ""))
			var flagged: bool = (gs != null and cid != "" and bool(gs.call("has_flag", "card_owned_" + cid)))
			if bool(c.get("starter", false)) or flagged:
				count += 1
	return count


static func get_total_card_count() -> int:
	var doc: Dictionary = _load_raw_card_game_doc()
	var cards_v: Variant = doc.get("cards", [])
	if typeof(cards_v) == TYPE_ARRAY:
		return maxi(24, (cards_v as Array).size())
	return 24


# =============================================================================
# DATA LOADING & COLLECTION API
# =============================================================================

func _ensure_data_loaded() -> void:
	if _data_loaded and not _cards_list.is_empty() and not _rivals_list.is_empty():
		return
	_cards_list.clear()
	_cards_by_id.clear()
	_rivals_list.clear()
	_rivals_by_id.clear()

	var doc: Dictionary = _load_raw_card_game_doc()
	var cards_v: Variant = doc.get("cards", [])
	if typeof(cards_v) == TYPE_ARRAY:
		var cards_arr: Array = cards_v as Array
		for item_v in cards_arr:
			if typeof(item_v) == TYPE_DICTIONARY:
				var cdict: Dictionary = (item_v as Dictionary).duplicate(true)
				var cid: String = str(cdict.get("id", ""))
				if cid != "":
					_cards_list.append(cdict)
					_cards_by_id[cid] = cdict

	var rivals_v: Variant = doc.get("rivals", [])
	if typeof(rivals_v) == TYPE_ARRAY:
		var rivals_arr: Array = rivals_v as Array
		for r_v in rivals_arr:
			if typeof(r_v) == TYPE_DICTIONARY:
				var rdict: Dictionary = (r_v as Dictionary).duplicate(true)
				var rid: String = str(rdict.get("id", ""))
				if rid != "":
					_rivals_list.append(rdict)
					_rivals_by_id[rid] = rdict

	_rivals_list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("rank", 0)) < int(b.get("rank", 0))
	)
	_data_loaded = true


func get_all_cards() -> Array[Dictionary]:
	_ensure_data_loaded()
	return _cards_list


func get_card_def(card_id: String) -> Dictionary:
	_ensure_data_loaded()
	var v: Variant = _cards_by_id.get(card_id, {})
	if typeof(v) == TYPE_DICTIONARY:
		return v as Dictionary
	return {}


func get_all_rivals() -> Array[Dictionary]:
	_ensure_data_loaded()
	return _rivals_list


func get_rival_def(rival_id: String) -> Dictionary:
	_ensure_data_loaded()
	var v: Variant = _rivals_by_id.get(rival_id, {})
	if typeof(v) == TYPE_DICTIONARY:
		return v as Dictionary
	return {}


func is_card_owned(card_id: String) -> bool:
	_ensure_data_loaded()
	var cdef: Dictionary = get_card_def(card_id)
	if cdef.is_empty():
		return false
	if bool(cdef.get("starter", false)):
		return true
	return GameState.has_flag("card_owned_" + card_id)


func get_owned_card_ids() -> Array[String]:
	_ensure_data_loaded()
	var owned: Array[String] = []
	for cdef in _cards_list:
		var cid: String = str(cdef.get("id", ""))
		if cid != "" and is_card_owned(cid):
			owned.append(cid)
	return owned


func is_rival_beaten(rival_id: String) -> bool:
	return GameState.has_flag("flag_card_rival_" + rival_id + "_won")


func count_beaten_rivals() -> int:
	_ensure_data_loaded()
	var count: int = 0
	for rdef in _rivals_list:
		var rid: String = str(rdef.get("id", ""))
		if rid != "" and is_rival_beaten(rid):
			count += 1
	return count


func _card_rank_sum(card_def: Dictionary) -> int:
	var ranks_v: Variant = card_def.get("ranks", {})
	if typeof(ranks_v) != TYPE_DICTIONARY:
		return 0
	var r: Dictionary = ranks_v as Dictionary
	return int(r.get("n", 1)) + int(r.get("e", 1)) + int(r.get("s", 1)) + int(r.get("w", 1))


func _save_custom_deck_to_state() -> void:
	if _custom_deck.is_empty():
		GameState.flags.erase("card_custom_deck")
		return
	var saved: Array = []
	for cid in _custom_deck:
		saved.append(cid)
	GameState.flags["card_custom_deck"] = saved


func _restore_custom_deck_from_state() -> void:
	_ensure_data_loaded()
	var raw_v: Variant = GameState.flags.get("card_custom_deck", null)
	var restored: Array[String] = []
	if typeof(raw_v) == TYPE_ARRAY:
		var raw_arr: Array = raw_v as Array
		for item_v in raw_arr:
			if typeof(item_v) == TYPE_STRING or typeof(item_v) == TYPE_STRING_NAME:
				var cid: String = str(item_v).strip_edges()
				if cid != "" and is_card_owned(cid) and not restored.has(cid):
					restored.append(cid)
					if restored.size() >= DECK_SIZE:
						break
	_custom_deck = restored
	_custom_deck_edited = not restored.is_empty()


func get_best_player_deck() -> Array[String]:
	_ensure_data_loaded()
	if not _custom_deck_edited and _custom_deck.is_empty() and GameState.flags.has("card_custom_deck"):
		_restore_custom_deck_from_state()
	# Respect a valid 5-card custom deck first
	var valid_custom: Array[String] = []
	for cid in _custom_deck:
		if is_card_owned(cid) and not valid_custom.has(cid):
			valid_custom.append(cid)
	if valid_custom.size() == DECK_SIZE:
		return valid_custom

	var owned_ids: Array[String] = get_owned_card_ids()
	owned_ids.sort_custom(func(a: String, b: String) -> bool:
		var sa: int = _card_rank_sum(get_card_def(a))
		var sb: int = _card_rank_sum(get_card_def(b))
		if sa != sb:
			return sa > sb
		return a < b
	)
	var deck: Array[String] = []
	for cid in owned_ids:
		deck.append(cid)
		if deck.size() >= DECK_SIZE:
			break
	return deck


func set_custom_deck(card_ids: Array[String]) -> bool:
	_ensure_data_loaded()
	var cleaned: Array[String] = []
	for cid in card_ids:
		if is_card_owned(cid) and not cleaned.has(cid):
			cleaned.append(cid)
		if cleaned.size() >= DECK_SIZE:
			break
	if cleaned.size() != DECK_SIZE:
		return false
	_custom_deck = cleaned
	_custom_deck_edited = true
	_save_custom_deck_to_state()
	return true


func _get_displayed_collection_deck() -> Array[String]:
	_ensure_data_loaded()
	if _custom_deck_edited or not _custom_deck.is_empty():
		var valid_custom: Array[String] = []
		for cid in _custom_deck:
			if is_card_owned(cid) and not valid_custom.has(cid):
				valid_custom.append(cid)
		return valid_custom
	return get_best_player_deck()


func _toggle_card_in_custom_deck(card_id: String) -> void:
	if not is_card_owned(card_id):
		return
	if not _custom_deck_edited and _custom_deck.is_empty():
		_custom_deck = get_best_player_deck()
	_custom_deck_edited = true
	var idx: int = _custom_deck.find(card_id)
	if idx >= 0:
		_custom_deck.remove_at(idx)
		AudioManager.play_sfx("sfx_cursor")
	else:
		if _custom_deck.size() >= DECK_SIZE:
			_custom_deck.pop_back()
		_custom_deck.append(card_id)
		AudioManager.play_sfx("sfx_confirm")
	_save_custom_deck_to_state()
	_refresh_collection_ui()
	_refresh_lobby_ui()


# =============================================================================
# CORE 3x3 MATCH ENGINE
# =============================================================================

func start_match(rival_id: String, custom_player_deck: Array[String] = []) -> Dictionary:
	_ensure_data_loaded()
	var rdef: Dictionary = get_rival_def(rival_id)
	if rdef.is_empty():
		return {"ok": false, "reason": "Unknown rival: %s" % rival_id}

	var p_deck_ids: Array[String] = []
	if custom_player_deck.size() == DECK_SIZE:
		for cid in custom_player_deck:
			if not get_card_def(cid).is_empty():
				p_deck_ids.append(cid)
	if p_deck_ids.size() < DECK_SIZE:
		p_deck_ids = get_best_player_deck()
	if p_deck_ids.size() < DECK_SIZE:
		return {"ok": false, "reason": "Player needs at least 5 owned cards."}

	var r_deck_v: Variant = rdef.get("deck", [])
	var r_deck_ids: Array[String] = []
	if typeof(r_deck_v) == TYPE_ARRAY:
		for cid_v in (r_deck_v as Array):
			var cid: String = str(cid_v)
			if not get_card_def(cid).is_empty():
				r_deck_ids.append(cid)
	while r_deck_ids.size() < DECK_SIZE and not _cards_list.is_empty():
		var fallback_c: Dictionary = _cards_list[r_deck_ids.size() % _cards_list.size()]
		r_deck_ids.append(str(fallback_c.get("id", "")))

	_current_rival = rdef.duplicate(true)
	_player_hand.clear()
	for cid in p_deck_ids:
		_player_hand.append(get_card_def(cid).duplicate(true))

	_rival_hand.clear()
	for cid in r_deck_ids:
		_rival_hand.append(get_card_def(cid).duplicate(true))

	_board.clear()
	for _i in range(TOTAL_CELLS):
		_board.append({})

	_match_active = true
	_match_over = false
	_current_turn = "player"
	_selected_hand_idx = 0
	_player_score = 0
	_rival_score = 0
	_moves_played = 0
	_total_flips = 0
	_double_flips = 0
	_ai_think_timer = 0.0
	_callout_timer = 0.0
	_last_callout = ""
	_last_match_result = {}
	_last_log_line = "Match started vs %s! Select a card from your Crimson Hand and place it on the 3x3 board." % str(_current_rival.get("name", "Rival"))

	if _ui_built:
		_switch_view("match")
		_refresh_match_ui()
		if visible:
			call_deferred("_focus_player_hand", 0)

	return {
		"ok": true,
		"rival_id": rival_id,
		"player_hand_size": _player_hand.size(),
		"rival_hand_size": _rival_hand.size(),
	}


func _cell_index(gx: int, gy: int) -> int:
	return gy * GRID_DIM + gx


func _is_valid_cell(gx: int, gy: int) -> bool:
	return gx >= 0 and gx < GRID_DIM and gy >= 0 and gy < GRID_DIM


func _get_card_rank(card_def: Dictionary, dir_key: String) -> int:
	var ranks_v: Variant = card_def.get("ranks", {})
	if typeof(ranks_v) != TYPE_DICTIONARY:
		return 1
	var r: Dictionary = ranks_v as Dictionary
	return int(r.get(dir_key, 1))


func _recompute_scores() -> void:
	var p_cnt: int = 0
	var r_cnt: int = 0
	for cell in _board:
		if cell.is_empty():
			continue
		var own: String = str(cell.get("owner", ""))
		if own == "player":
			p_cnt += 1
		elif own == "rival":
			r_cnt += 1
	_player_score = p_cnt
	_rival_score = r_cnt


func _board_filled_count() -> int:
	var filled: int = 0
	for cell in _board:
		if not cell.is_empty():
			filled += 1
	return filled


func _clear_flip_highlights() -> void:
	for i in range(_board.size()):
		if not _board[i].is_empty():
			_board[i]["flipped"] = false


func _apply_placement(owner: String, card_def: Dictionary, gx: int, gy: int) -> Dictionary:
	_clear_flip_highlights()
	var idx: int = _cell_index(gx, gy)
	_board[idx] = {
		"card_id": str(card_def.get("id", "")),
		"owner": owner,
		"card": card_def.duplicate(true),
		"flipped": false,
	}

	var flipped_coords: Array[Vector2i] = []
	var dirs: Array[Dictionary] = [
		{"dx": 0, "dy": -1, "atk": "n", "def": "s"},
		{"dx": 1, "dy": 0, "atk": "e", "def": "w"},
		{"dx": 0, "dy": 1, "atk": "s", "def": "n"},
		{"dx": -1, "dy": 0, "atk": "w", "def": "e"},
	]

	for d in dirs:
		var nx: int = gx + int(d["dx"])
		var ny: int = gy + int(d["dy"])
		if not _is_valid_cell(nx, ny):
			continue
		var nidx: int = _cell_index(nx, ny)
		var neighbor: Dictionary = _board[nidx]
		if neighbor.is_empty():
			continue
		if str(neighbor.get("owner", "")) == owner:
			continue
		var ncard_v: Variant = neighbor.get("card", {})
		if typeof(ncard_v) != TYPE_DICTIONARY:
			continue
		var ncard: Dictionary = ncard_v as Dictionary
		var placed_rank: int = _get_card_rank(card_def, str(d["atk"]))
		var adj_rank: int = _get_card_rank(ncard, str(d["def"]))
		if placed_rank > adj_rank:
			neighbor["owner"] = owner
			neighbor["flipped"] = true
			_board[nidx] = neighbor
			flipped_coords.append(Vector2i(nx, ny))

	var flip_count: int = flipped_coords.size()
	_moves_played += 1
	_total_flips += flip_count
	_recompute_scores()

	var callout: String = ""
	if flip_count >= 2:
		_double_flips += 1
		if flip_count == 2:
			callout = "★ DOUBLE FLIP! ★"
		elif flip_count == 3:
			callout = "★ TRIPLE FLIP! ★"
		else:
			callout = "★ SOVEREIGN QUAD FLIP! ★"
		_last_callout = callout
		_callout_timer = 1.8
		AudioManager.play_sfx("sfx_crit_hit")
	elif flip_count == 1:
		AudioManager.play_sfx("sfx_sword_slash")
	else:
		AudioManager.play_sfx("sfx_confirm")

	var actor_label: String = "You" if owner == "player" else str(_current_rival.get("name", "Rival"))
	var card_name: String = str(card_def.get("name", "Card"))
	if flip_count > 0:
		_last_log_line = "%s placed %s at (%d,%d) and flipped %d card%s! %s" % [
			actor_label, card_name, gx + 1, gy + 1, flip_count, ("s" if flip_count != 1 else ""), callout
		]
	else:
		_last_log_line = "%s placed %s at (%d,%d)." % [actor_label, card_name, gx + 1, gy + 1]

	var match_ended: bool = _board_filled_count() >= TOTAL_CELLS
	var end_summary: Dictionary = {}
	if match_ended:
		end_summary = _finalize_match()

	return {
		"ok": true,
		"owner": owner,
		"card_id": str(card_def.get("id", "")),
		"gx": gx,
		"gy": gy,
		"flips": flip_count,
		"flipped_coords": flipped_coords,
		"callout": callout,
		"player_score": _player_score,
		"rival_score": _rival_score,
		"match_over": match_ended,
		"end_summary": end_summary,
	}


func play_player_move(hand_idx: int, gx: int, gy: int, immediate_ai: bool = true) -> Dictionary:
	if not _match_active or _match_over:
		return {"ok": false, "reason": "No active match."}
	if _current_turn != "player":
		return {"ok": false, "reason": "Not player's turn."}
	if hand_idx < 0 or hand_idx >= _player_hand.size():
		return {"ok": false, "reason": "Invalid hand index."}
	if not _is_valid_cell(gx, gy):
		return {"ok": false, "reason": "Invalid board coordinates."}
	var idx: int = _cell_index(gx, gy)
	if not _board[idx].is_empty():
		return {"ok": false, "reason": "Cell is already occupied."}

	var card_def: Dictionary = _player_hand[hand_idx]
	_player_hand.remove_at(hand_idx)
	if _selected_hand_idx >= _player_hand.size():
		_selected_hand_idx = maxi(0, _player_hand.size() - 1)

	var res: Dictionary = _apply_placement("player", card_def, gx, gy)
	if not _match_over:
		_current_turn = "rival"
		if immediate_ai:
			var ai_res: Dictionary = play_ai_turn()
			res["ai_move"] = ai_res
			res["player_score"] = _player_score
			res["rival_score"] = _rival_score
			res["match_over"] = _match_over
			if _match_over:
				res["end_summary"] = _last_match_result
		else:
			_ai_think_timer = 0.38
			_set_header_tabs_disabled(true)

	if _ui_built:
		_set_header_tabs_disabled(false)
		_refresh_match_ui()
		if visible and _active_view == "match":
			if _match_over:
				call_deferred("_focus_match_over_default")
			elif _current_turn == "player":
				call_deferred("_focus_player_hand", _selected_hand_idx)
	return res


func play_ai_turn() -> Dictionary:
	_ai_think_timer = 0.0
	if not _match_active or _match_over or _rival_hand.is_empty():
		_set_header_tabs_disabled(false)
		return {"ok": false, "reason": "AI cannot move."}

	var ai_level: int = clampi(int(_current_rival.get("ai_level", 1)), 1, 3)
	var chosen: Dictionary = _choose_best_move("rival", _rival_hand, _player_hand, ai_level)
	if not bool(chosen.get("ok", false)):
		_set_header_tabs_disabled(false)
		return {"ok": false, "reason": "No valid AI move found."}

	var h_idx: int = int(chosen["hand_idx"])
	var gx: int = int(chosen["gx"])
	var gy: int = int(chosen["gy"])
	var card_def: Dictionary = _rival_hand[h_idx]
	_rival_hand.remove_at(h_idx)

	var res: Dictionary = _apply_placement("rival", card_def, gx, gy)
	if not _match_over:
		_current_turn = "player"

	if _ui_built:
		_set_header_tabs_disabled(false)
		_refresh_match_ui()
		if visible and _active_view == "match":
			if _match_over:
				call_deferred("_focus_match_over_default")
			elif _current_turn == "player":
				call_deferred("_focus_player_hand", _selected_hand_idx)
	return res


func _count_simulated_flips(board_state: Array[Dictionary], owner: String, card_def: Dictionary, gx: int, gy: int) -> int:
	var flips: int = 0
	var dirs: Array[Dictionary] = [
		{"dx": 0, "dy": -1, "atk": "n", "def": "s"},
		{"dx": 1, "dy": 0, "atk": "e", "def": "w"},
		{"dx": 0, "dy": 1, "atk": "s", "def": "n"},
		{"dx": -1, "dy": 0, "atk": "w", "def": "e"},
	]
	for d in dirs:
		var nx: int = gx + int(d["dx"])
		var ny: int = gy + int(d["dy"])
		if not _is_valid_cell(nx, ny):
			continue
		var neighbor: Dictionary = board_state[_cell_index(nx, ny)]
		if neighbor.is_empty():
			continue
		if str(neighbor.get("owner", "")) == owner:
			continue
		var ncard_v: Variant = neighbor.get("card", {})
		if typeof(ncard_v) != TYPE_DICTIONARY:
			continue
		if _get_card_rank(card_def, str(d["atk"])) > _get_card_rank(ncard_v as Dictionary, str(d["def"])):
			flips += 1
	return flips


func _simulate_board_after(board_state: Array[Dictionary], owner: String, card_def: Dictionary, gx: int, gy: int) -> Array[Dictionary]:
	var copy_board: Array[Dictionary] = []
	for cell in board_state:
		if cell.is_empty():
			copy_board.append({})
		else:
			copy_board.append({
				"card_id": str(cell.get("card_id", "")),
				"owner": str(cell.get("owner", "")),
				"card": cell.get("card", {}),
			})
	copy_board[_cell_index(gx, gy)] = {
		"card_id": str(card_def.get("id", "")),
		"owner": owner,
		"card": card_def,
	}
	var dirs: Array[Dictionary] = [
		{"dx": 0, "dy": -1, "atk": "n", "def": "s"},
		{"dx": 1, "dy": 0, "atk": "e", "def": "w"},
		{"dx": 0, "dy": 1, "atk": "s", "def": "n"},
		{"dx": -1, "dy": 0, "atk": "w", "def": "e"},
	]
	for d in dirs:
		var nx: int = gx + int(d["dx"])
		var ny: int = gy + int(d["dy"])
		if not _is_valid_cell(nx, ny):
			continue
		var nidx: int = _cell_index(nx, ny)
		var neighbor: Dictionary = copy_board[nidx]
		if neighbor.is_empty() or str(neighbor.get("owner", "")) == owner:
			continue
		var ncard_v: Variant = neighbor.get("card", {})
		if typeof(ncard_v) != TYPE_DICTIONARY:
			continue
		if _get_card_rank(card_def, str(d["atk"])) > _get_card_rank(ncard_v as Dictionary, str(d["def"])):
			neighbor["owner"] = owner
			copy_board[nidx] = neighbor
	return copy_board


func _evaluate_exposed_defense(board_state: Array[Dictionary], card_def: Dictionary, gx: int, gy: int) -> float:
	var dirs: Array[Dictionary] = [
		{"dx": 0, "dy": -1, "dir": "n"},
		{"dx": 1, "dy": 0, "dir": "e"},
		{"dx": 0, "dy": 1, "dir": "s"},
		{"dx": -1, "dy": 0, "dir": "w"},
	]
	var exposed_sum: float = 0.0
	var exposed_count: int = 0
	var weak_exposed: int = 0
	for d in dirs:
		var nx: int = gx + int(d["dx"])
		var ny: int = gy + int(d["dy"])
		if not _is_valid_cell(nx, ny):
			continue
		if board_state[_cell_index(nx, ny)].is_empty():
			var r_val: int = _get_card_rank(card_def, str(d["dir"]))
			exposed_sum += float(r_val)
			exposed_count += 1
			if r_val <= 3:
				weak_exposed += 1
	# Corner cells hide 2 edges; edge cells hide 1 edge
	var hidden_edges: int = 4 - exposed_count
	return exposed_sum * 0.65 + float(hidden_edges) * 1.15 - float(weak_exposed) * 0.90


func _choose_best_move(owner: String, my_hand: Array[Dictionary], opp_hand: Array[Dictionary], ai_level: int) -> Dictionary:
	var empty_cells: Array[Vector2i] = []
	for gy in range(GRID_DIM):
		for gx in range(GRID_DIM):
			if _board[_cell_index(gx, gy)].is_empty():
				empty_cells.append(Vector2i(gx, gy))
	if empty_cells.is_empty() or my_hand.is_empty():
		return {"ok": false}

	# Level 1: mostly greedy immediate captures with light randomness
	if ai_level <= 1:
		var best_flips: int = -1
		var best_moves: Array[Dictionary] = []
		var all_moves: Array[Dictionary] = []
		for h_idx in range(my_hand.size()):
			var cdef: Dictionary = my_hand[h_idx]
			for pos in empty_cells:
				var f: int = _count_simulated_flips(_board, owner, cdef, pos.x, pos.y)
				var mv: Dictionary = {"ok": true, "hand_idx": h_idx, "gx": pos.x, "gy": pos.y, "flips": f}
				all_moves.append(mv)
				if f > best_flips:
					best_flips = f
					best_moves = [mv]
				elif f == best_flips:
					best_moves.append(mv)
		if best_flips > 0 and randf() < 0.72:
			return best_moves[randi() % best_moves.size()]
		return all_moves[randi() % all_moves.size()]

	# Level 2 & 3: full tactical evaluation across every (card, cell) pair
	var opp_owner: String = "rival" if owner == "player" else "player"
	var best_score: float = -99999.0
	var best_move: Dictionary = {"ok": true, "hand_idx": 0, "gx": empty_cells[0].x, "gy": empty_cells[0].y}

	for h_idx in range(my_hand.size()):
		var cdef: Dictionary = my_hand[h_idx]
		for pos in empty_cells:
			var flips: int = _count_simulated_flips(_board, owner, cdef, pos.x, pos.y)
			var score: float = float(flips) * 11.5
			if flips >= 2:
				score += 3.5

			# Corner and edge defense heuristic
			var is_corner: bool = (pos.x == 0 or pos.x == 2) and (pos.y == 0 or pos.y == 2)
			var is_center: bool = (pos.x == 1 and pos.y == 1)
			score += _evaluate_exposed_defense(_board, cdef, pos.x, pos.y)
			if is_corner:
				score += 1.6
			elif not is_center:
				score += 0.7

			# Level 3: 1-ply counter-flip vulnerability check against opponent's remaining hand
			if ai_level >= 3 and not opp_hand.is_empty() and empty_cells.size() > 1:
				var sim_board: Array[Dictionary] = _simulate_board_after(_board, owner, cdef, pos.x, pos.y)
				var worst_counter: int = 0
				for oh_idx in range(opp_hand.size()):
					var opp_card: Dictionary = opp_hand[oh_idx]
					for opos in empty_cells:
						if opos == pos:
							continue
						var cf: int = _count_simulated_flips(sim_board, opp_owner, opp_card, opos.x, opos.y)
						if cf > worst_counter:
							worst_counter = cf
				score -= float(worst_counter) * 6.8

			score += randf() * 0.12
			if score > best_score:
				best_score = score
				best_move = {
					"ok": true,
					"hand_idx": h_idx,
					"gx": pos.x,
					"gy": pos.y,
					"score": score,
				}
	return best_move


func _finalize_match() -> Dictionary:
	_match_over = true
	_match_active = false
	_ai_think_timer = 0.0
	_recompute_scores()

	var rid: String = str(_current_rival.get("id", ""))
	var player_won: bool = _player_score > _rival_score
	var potch_awarded: int = 0
	var unlocked_card_id: String = ""
	var first_clear: bool = false

	if player_won:
		first_clear = not is_rival_beaten(rid)
		var base_potch: int = int(_current_rival.get("potch_reward", 500))
		potch_awarded = base_potch if first_clear else maxi(250, int(base_potch / 2))
		GameState.add_potch(potch_awarded)
		if rid != "":
			GameState.set_flag("flag_card_rival_" + rid + "_won", true)

		# Unlock primary reward card (or a bonus unowned card from rival's deck on rematch)
		var primary_reward: String = str(_current_rival.get("reward_card_id", ""))
		if primary_reward != "" and not get_card_def(primary_reward).is_empty():
			var already_owned: bool = is_card_owned(primary_reward)
			GameState.set_flag("card_owned_" + primary_reward, true)
			if not already_owned:
				unlocked_card_id = primary_reward
		if unlocked_card_id == "":
			var rdeck_v: Variant = _current_rival.get("deck", [])
			if typeof(rdeck_v) == TYPE_ARRAY:
				for dcid_v in (rdeck_v as Array):
					var dcid: String = str(dcid_v)
					if dcid != "" and not is_card_owned(dcid) and not get_card_def(dcid).is_empty():
						GameState.set_flag("card_owned_" + dcid, true)
						unlocked_card_id = dcid
						break

		_last_callout = "★ VICTORY! %d - %d ★  (+%d Potch)" % [_player_score, _rival_score, potch_awarded]
		if unlocked_card_id != "":
			var ucard: Dictionary = get_card_def(unlocked_card_id)
			_last_callout += "  •  Card Unlocked: %s!" % str(ucard.get("name", unlocked_card_id))
		_callout_timer = 99.0
		_last_log_line = str(_current_rival.get("win_quote", "Well played, Commander!"))
		AudioManager.play_sfx("sfx_star_recruited" if first_clear else "sfx_level_up")
	else:
		_last_callout = "DEFEAT  %d - %d  —  Regroup and Challenge Again!" % [_player_score, _rival_score]
		_callout_timer = 99.0
		_last_log_line = str(_current_rival.get("lose_quote", "Better luck next hand!"))
		AudioManager.play_sfx("sfx_debuff_down")

	_last_match_result = {
		"ok": true,
		"rival_id": rid,
		"winner": "player" if player_won else "rival",
		"player_won": player_won,
		"first_clear": first_clear,
		"player_score": _player_score,
		"rival_score": _rival_score,
		"moves": _moves_played,
		"total_flips": _total_flips,
		"double_flips": _double_flips,
		"potch_awarded": potch_awarded,
		"unlocked_card_id": unlocked_card_id,
		"beaten_rivals": count_beaten_rivals(),
		"owned_cards": get_owned_card_ids().size(),
	}
	match_finished.emit(_last_match_result)
	return _last_match_result


func simulate_full_match_for_test(rival_id: String, custom_player_deck: Array[String] = []) -> Dictionary:
	var start_res: Dictionary = start_match(rival_id, custom_player_deck)
	if not bool(start_res.get("ok", false)):
		return start_res

	var safety: int = 0
	while not _match_over and safety < 20:
		safety += 1
		if _current_turn == "player":
			var p_choice: Dictionary = _choose_best_move("player", _player_hand, _rival_hand, 3)
			if not bool(p_choice.get("ok", false)):
				break
			play_player_move(int(p_choice["hand_idx"]), int(p_choice["gx"]), int(p_choice["gy"]), true)
		else:
			play_ai_turn()

	return _last_match_result.duplicate(true)


# =============================================================================
# OVERLAY LIFECYCLE
# =============================================================================

func open_game(initial_rival_id: String = "") -> void:
	_ensure_data_loaded()
	_restore_custom_deck_from_state()
	if not _ui_built:
		_build_ui()
	visible = true
	AudioManager.play_sfx("sfx_menu_open")
	if _frame != null:
		UITheme.style_panel(_frame)
	if initial_rival_id != "" and not get_rival_def(initial_rival_id).is_empty():
		start_match(initial_rival_id)
	else:
		_switch_view("lobby")
		_refresh_lobby_ui()
		call_deferred("_focus_lobby_default")


func close_game() -> void:
	_ai_think_timer = 0.0
	_callout_timer = 0.0
	_set_header_tabs_disabled(false)
	AudioManager.play_sfx("sfx_cancel")
	visible = false
	game_closed.emit()


# =============================================================================
# UI CONSTRUCTION (Zero Orphan Nodes — Fixed Board & Hand Slots)
# =============================================================================

func _build_ui() -> void:
	if _ui_built:
		return
	_ui_built = true

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.02, 0.05, 0.86)
	add_child(bg)

	_frame = PanelContainer.new()
	UITheme.style_panel(_frame)
	_frame.set_anchors_preset(Control.PRESET_CENTER)
	_frame.offset_left = -560
	_frame.offset_right = 560
	_frame.offset_top = -335
	_frame.offset_bottom = 335
	add_child(_frame)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	_frame.add_child(root_vb)

	# --- Top Header Bar ---
	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 12)
	root_vb.add_child(top_hb)

	var header_emblem: TextureRect = TextureRect.new()
	header_emblem.custom_minimum_size = Vector2(36.0, 36.0)
	header_emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	header_emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header_emblem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	header_emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if ResourceLoader.exists(CARD_BANNER_EMBLEM_PATH):
		var emb_res: Resource = load(CARD_BANNER_EMBLEM_PATH)
		if emb_res is Texture2D:
			header_emblem.texture = emb_res as Texture2D
	top_hb.add_child(header_emblem)

	_header_title_lbl = UITheme.make_label("Banner & Crown — Tavern Duel", 20, UITheme.TEXT_GOLD)
	_header_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_title_lbl.clip_text = true
	_header_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top_hb.add_child(_header_title_lbl)

	_header_stats_lbl = UITheme.make_label("Rivals: 0/6  •  Cards: 8/24  •  0 Potch", 13, UITheme.TEXT_CREAM)
	_header_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_header_stats_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_header_stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_stats_lbl.clip_text = true
	_header_stats_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top_hb.add_child(_header_stats_lbl)

	_close_btn = Button.new()
	_close_btn.text = "Close [Esc]"
	_close_btn.custom_minimum_size = Vector2(114, 34)
	UITheme.style_button(_close_btn, UITheme.BORDER_CRIMSON)
	_close_btn.add_theme_font_size_override("font_size", 14)
	_close_btn.pressed.connect(close_game)
	top_hb.add_child(_close_btn)

	# --- Navigation Tabs ---
	var tab_hb: HBoxContainer = HBoxContainer.new()
	tab_hb.add_theme_constant_override("separation", 8)
	root_vb.add_child(tab_hb)

	_tab_lobby_btn = Button.new()
	_tab_lobby_btn.text = "⚔ Tavern Rivals (0/6)"
	UITheme.style_button(_tab_lobby_btn, UITheme.BORDER_GOLD)
	_tab_lobby_btn.add_theme_font_size_override("font_size", 14)
	_tab_lobby_btn.pressed.connect(func() -> void:
		if _ai_think_timer > 0.0:
			return
		_match_active = false
		_set_header_tabs_disabled(false)
		AudioManager.play_sfx("sfx_cursor")
		_switch_view("lobby")
		_refresh_lobby_ui()
	)
	tab_hb.add_child(_tab_lobby_btn)

	_tab_collection_btn = Button.new()
	_tab_collection_btn.text = "◈ Collection & Deck (8/24)"
	UITheme.style_button(_tab_collection_btn)
	_tab_collection_btn.add_theme_font_size_override("font_size", 14)
	_tab_collection_btn.pressed.connect(func() -> void:
		if _ai_think_timer > 0.0:
			return
		_match_active = false
		_set_header_tabs_disabled(false)
		AudioManager.play_sfx("sfx_page_turn")
		_switch_view("collection")
		_refresh_collection_ui()
	)
	tab_hb.add_child(_tab_collection_btn)

	_tab_rules_btn = Button.new()
	_tab_rules_btn.text = "◆ Rules & Combos"
	UITheme.style_button(_tab_rules_btn)
	_tab_rules_btn.add_theme_font_size_override("font_size", 14)
	_tab_rules_btn.pressed.connect(func() -> void:
		if _ai_think_timer > 0.0:
			return
		_match_active = false
		_set_header_tabs_disabled(false)
		AudioManager.play_sfx("sfx_page_turn")
		_switch_view("rules")
		call_deferred("_focus_rules_default")
	)
	tab_hb.add_child(_tab_rules_btn)

	# --- Content Stack ---
	var content_host: Control = Control.new()
	content_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.add_child(content_host)

	_build_lobby_view(content_host)
	_build_match_view(content_host)
	_build_collection_view(content_host)
	_build_rules_view(content_host)

	_switch_view("lobby")


func _build_lobby_view(parent: Control) -> void:
	_lobby_view = VBoxContainer.new()
	_lobby_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lobby_view.add_theme_constant_override("separation", 8)
	parent.add_child(_lobby_view)

	var intro: Label = UITheme.make_label(
		"Challenge 6 escalating Fortress Alabaster card rivals! Outrank adjacent edges on the 3x3 board to flip cards to your Crimson Banner, win Potch, and unlock Starlight Legend cards.",
		13, UITheme.TEXT_MUTED
	)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lobby_view.add_child(intro)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_view.add_child(scroll)

	_lobby_grid = GridContainer.new()
	_lobby_grid.columns = 2
	_lobby_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_grid.add_theme_constant_override("h_separation", 10)
	_lobby_grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_lobby_grid)

	var deck_bar: PanelContainer = PanelContainer.new()
	deck_bar.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.11, 0.08, 0.14, 0.96), UITheme.BORDER_GOLD, 6, 1))
	var dhb: HBoxContainer = HBoxContainer.new()
	dhb.add_theme_constant_override("separation", 10)
	deck_bar.add_child(dhb)
	_lobby_deck_lbl = UITheme.make_label("Active 5-Card Hand: ...", 13, UITheme.TEXT_GOLD)
	_lobby_deck_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_deck_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dhb.add_child(_lobby_deck_lbl)
	_edit_deck_btn = Button.new()
	_edit_deck_btn.text = "Customize Deck"
	UITheme.style_button(_edit_deck_btn)
	_edit_deck_btn.add_theme_font_size_override("font_size", 13)
	_edit_deck_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_switch_view("collection")
		_refresh_collection_ui()
	)
	dhb.add_child(_edit_deck_btn)
	_lobby_view.add_child(deck_bar)


func _build_card_slot_widget(parent: Node, min_size: Vector2, on_click: Callable, compact_hand: bool = false) -> Dictionary:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = min_size
	panel.clip_contents = true
	var sb: StyleBoxFlat = UITheme.make_panel_style(EMPTY_CELL_BG, EMPTY_CELL_BORDER, 6, 2)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 4 if compact_hand else 5
	sb.content_margin_bottom = 4 if compact_hand else 5
	panel.add_theme_stylebox_override("panel", sb)
	parent.add_child(panel)

	var stack: Control = Control.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.clip_contents = true
	panel.add_child(stack)

	# Compass ranks pill (N / W-E / S)
	var compass_panel: PanelContainer = PanelContainer.new()
	var csb: StyleBoxFlat = StyleBoxFlat.new()
	csb.bg_color = Color(0.05, 0.04, 0.08, 0.90)
	csb.border_color = Color(0.76, 0.62, 0.30, 0.85)
	csb.set_border_width_all(1)
	csb.set_corner_radius_all(4)
	csb.content_margin_left = 4
	csb.content_margin_right = 4
	csb.content_margin_top = 1 if compact_hand else 2
	csb.content_margin_bottom = 1 if compact_hand else 2
	compass_panel.add_theme_stylebox_override("panel", csb)
	compass_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	compass_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var compass_lbl: Label = UITheme.make_label("  5\n4   4\n  5", 10 if compact_hand else 11, UITheme.TEXT_GOLD)
	compass_lbl.add_theme_constant_override("line_spacing", -3 if compact_hand else -2)
	compass_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	compass_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	compass_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	compass_panel.add_child(compass_lbl)

	# Portrait or Relic icon
	var portrait: TextureRect = TextureRect.new()
	if compact_hand:
		portrait.custom_minimum_size = Vector2(44, 44)
		portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	else:
		portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var relic_lbl: Label = UITheme.make_label("✦", 22 if compact_hand else 24, UITheme.TEXT_GOLD)
	relic_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	relic_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if compact_hand:
		relic_lbl.custom_minimum_size = Vector2(44, 44)
		relic_lbl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		relic_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	else:
		relic_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		relic_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	relic_lbl.visible = false
	relic_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var name_lbl: Label = UITheme.make_label("Empty", 12 if compact_hand else 11, UITheme.TEXT_CREAM)
	name_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.08, 0.92))
	name_lbl.add_theme_constant_override("outline_size", 2)
	name_lbl.clip_text = true
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if compact_hand:
		var row_hb: HBoxContainer = HBoxContainer.new()
		row_hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		row_hb.add_theme_constant_override("separation", 6)
		row_hb.alignment = BoxContainer.ALIGNMENT_BEGIN
		row_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(row_hb)

		row_hb.add_child(compass_panel)
		row_hb.add_child(portrait)
		row_hb.add_child(relic_lbl)

		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		name_lbl.custom_minimum_size = Vector2(72, 44)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_lbl.clip_text = false
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.max_lines_visible = 2
		row_hb.add_child(name_lbl)
	else:
		var vb: VBoxContainer = VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.add_theme_constant_override("separation", 2)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(vb)

		var top_hb: HBoxContainer = HBoxContainer.new()
		top_hb.add_theme_constant_override("separation", 4)
		top_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		top_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(top_hb)

		top_hb.add_child(compass_panel)
		top_hb.add_child(portrait)
		top_hb.add_child(relic_lbl)

		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(name_lbl)

	var btn: Button = Button.new()
	btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn.flat = true
	btn.text = ""
	var hover_sb: StyleBoxFlat = StyleBoxFlat.new()
	hover_sb.bg_color = Color(1.0, 0.88, 0.45, 0.14)
	hover_sb.border_color = Color(1.0, 0.88, 0.45, 0.85)
	hover_sb.set_border_width_all(2)
	hover_sb.set_corner_radius_all(5)
	var empty_sb: StyleBoxFlat = StyleBoxFlat.new()
	empty_sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	btn.add_theme_stylebox_override("normal", empty_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("focus", hover_sb)
	btn.add_theme_stylebox_override("pressed", hover_sb)
	btn.add_theme_stylebox_override("disabled", empty_sb)
	if on_click.is_valid():
		btn.pressed.connect(on_click)
	stack.add_child(btn)

	return {
		"panel": panel,
		"compass_panel": compass_panel,
		"compass_lbl": compass_lbl,
		"portrait": portrait,
		"relic_lbl": relic_lbl,
		"name_lbl": name_lbl,
		"btn": btn,
		"compact_hand": compact_hand,
	}


func _build_match_view(parent: Control) -> void:
	_match_view = VBoxContainer.new()
	_match_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_match_view.add_theme_constant_override("separation", 6)
	_match_view.visible = false
	parent.add_child(_match_view)

	# --- Scoreboard Strip ---
	var score_bar: PanelContainer = PanelContainer.new()
	score_bar.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.09, 0.07, 0.13, 0.96), UITheme.BORDER_GOLD, 6, 2))
	var shb: HBoxContainer = HBoxContainer.new()
	shb.add_theme_constant_override("separation", 12)
	score_bar.add_child(shb)

	_score_player_lbl = UITheme.make_label("ASHEN BANNER (YOU): 0", 16, Color(1.0, 0.62, 0.62, 1.0))
	_score_player_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shb.add_child(_score_player_lbl)

	_score_center_lbl = UITheme.make_label("YOUR TURN — Pick a Card & Place on Grid", 15, UITheme.TEXT_GOLD)
	_score_center_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_center_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shb.add_child(_score_center_lbl)

	_score_rival_lbl = UITheme.make_label("RIVAL: 0", 16, Color(0.62, 0.80, 1.0, 1.0))
	_score_rival_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_score_rival_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shb.add_child(_score_rival_lbl)
	_match_view.add_child(score_bar)

	# --- Combo / Result Callout Banner ---
	_callout_banner = PanelContainer.new()
	_callout_banner.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.28, 0.14, 0.06, 0.98), FLIP_GLOW_BORDER, 6, 2))
	_callout_lbl = UITheme.make_label("★ DOUBLE FLIP! ★", 16, FLIP_GLOW_BORDER)
	_callout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_callout_banner.add_child(_callout_lbl)
	_callout_banner.visible = false
	_match_view.add_child(_callout_banner)

	# --- Main 3-Column Tabletop Area ---
	var arena_hb: HBoxContainer = HBoxContainer.new()
	arena_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arena_hb.add_theme_constant_override("separation", 14)
	_match_view.add_child(arena_hb)

	# Left Column: Player 5-Card Hand
	var left_vb: VBoxContainer = VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(246, 0)
	left_vb.add_theme_constant_override("separation", 4)
	arena_hb.add_child(left_vb)
	left_vb.add_child(UITheme.make_label("Your Crimson Hand", 14, Color(1.0, 0.68, 0.68, 1.0)))

	_player_hand_slots.clear()
	for i in range(DECK_SIZE):
		var cap_i: int = i
		var slot: Dictionary = _build_card_slot_widget(left_vb, Vector2(240, 68), func() -> void:
			_on_player_hand_clicked(cap_i)
		, true)
		var hbtn: Button = slot["btn"] as Button
		hbtn.focus_entered.connect(func() -> void:
			_on_player_hand_focused(cap_i)
		)
		_player_hand_slots.append(slot)

	# Center Column: 3x3 Tabletop Felt Grid
	var center_vb: VBoxContainer = VBoxContainer.new()
	center_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	center_vb.add_theme_constant_override("separation", 8)
	arena_hb.add_child(center_vb)

	var board_frame: PanelContainer = PanelContainer.new()
	board_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	board_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.07, 0.14, 0.11, 0.98), UITheme.BORDER_GOLD, 10, 3))
	center_vb.add_child(board_frame)

	var grid: GridContainer = GridContainer.new()
	grid.columns = GRID_DIM
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	board_frame.add_child(grid)

	_board_cells.clear()
	for gy in range(GRID_DIM):
		for gx in range(GRID_DIM):
			var cap_x: int = gx
			var cap_y: int = gy
			var cell_w: Dictionary = _build_card_slot_widget(grid, Vector2(132, 114), func() -> void:
				_on_board_cell_clicked(cap_x, cap_y)
			)
			_board_cells.append(cell_w)

	# Right Column: Rival Profile & Hand
	var right_vb: VBoxContainer = VBoxContainer.new()
	right_vb.custom_minimum_size = Vector2(256, 0)
	right_vb.add_theme_constant_override("separation", 4)
	arena_hb.add_child(right_vb)

	var r_head: HBoxContainer = HBoxContainer.new()
	r_head.add_theme_constant_override("separation", 8)
	right_vb.add_child(r_head)

	_rival_portrait_rect = TextureRect.new()
	_rival_portrait_rect.custom_minimum_size = Vector2(44, 44)
	_rival_portrait_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_rival_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rival_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_rival_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r_head.add_child(_rival_portrait_rect)

	var r_meta_vb: VBoxContainer = VBoxContainer.new()
	r_meta_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_head.add_child(r_meta_vb)
	_rival_name_lbl = UITheme.make_label("Rival", 14, Color(0.68, 0.84, 1.0, 1.0))
	_rival_name_lbl.clip_text = true
	_rival_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	r_meta_vb.add_child(_rival_name_lbl)
	_rival_quote_lbl = UITheme.make_label("", 11, UITheme.TEXT_MUTED)
	_rival_quote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rival_quote_lbl.max_lines_visible = 2
	_rival_quote_lbl.clip_text = true
	r_meta_vb.add_child(_rival_quote_lbl)

	_rival_hand_slots.clear()
	for _ri in range(DECK_SIZE):
		var rslot: Dictionary = _build_card_slot_widget(right_vb, Vector2(248, 62), Callable(), true)
		var rbtn: Button = rslot["btn"] as Button
		rbtn.disabled = true
		rbtn.focus_mode = Control.FOCUS_NONE
		_rival_hand_slots.append(rslot)

	# --- Bottom Action & Log Bar ---
	var foot_hb: HBoxContainer = HBoxContainer.new()
	foot_hb.add_theme_constant_override("separation", 10)
	_match_view.add_child(foot_hb)

	_match_log_lbl = UITheme.make_label("Select a card and click any empty board cell.", 13, UITheme.TEXT_CREAM)
	_match_log_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_match_log_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot_hb.add_child(_match_log_lbl)

	_match_actions_bar = HBoxContainer.new()
	_match_actions_bar.add_theme_constant_override("separation", 8)
	foot_hb.add_child(_match_actions_bar)

	_rematch_btn = Button.new()
	_rematch_btn.text = "↻ Rematch"
	UITheme.style_button(_rematch_btn, UITheme.BORDER_GOLD)
	_rematch_btn.add_theme_font_size_override("font_size", 14)
	_rematch_btn.pressed.connect(func() -> void:
		if not _current_rival.is_empty():
			start_match(str(_current_rival.get("id", "")))
	)
	_match_actions_bar.add_child(_rematch_btn)

	_back_lobby_btn = Button.new()
	_back_lobby_btn.text = "← Rivals"
	UITheme.style_button(_back_lobby_btn)
	_back_lobby_btn.add_theme_font_size_override("font_size", 14)
	_back_lobby_btn.pressed.connect(func() -> void:
		_ai_think_timer = 0.0
		_match_active = false
		_switch_view("lobby")
		_refresh_lobby_ui()
	)
	_match_actions_bar.add_child(_back_lobby_btn)


func _build_collection_view(parent: Control) -> void:
	_collection_view = VBoxContainer.new()
	_collection_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_collection_view.add_theme_constant_override("separation", 8)
	_collection_view.visible = false
	parent.add_child(_collection_view)

	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 10)
	_collection_view.add_child(top_hb)

	_collection_summary_lbl = UITheme.make_label("Owned Cards: 8/24  •  Click owned cards to toggle them into your 5-card duel hand.", 14, UITheme.TEXT_GOLD)
	_collection_summary_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(_collection_summary_lbl)

	_collection_auto_btn = Button.new()
	_collection_auto_btn.text = "★ Auto-Select Best 5"
	UITheme.style_button(_collection_auto_btn, UITheme.BORDER_GOLD)
	_collection_auto_btn.add_theme_font_size_override("font_size", 13)
	_collection_auto_btn.pressed.connect(func() -> void:
		_custom_deck_edited = false
		_custom_deck.clear()
		GameState.flags.erase("card_custom_deck")
		_custom_deck = get_best_player_deck()
		AudioManager.play_sfx("sfx_confirm")
		_refresh_collection_ui()
		_refresh_lobby_ui()
	)
	top_hb.add_child(_collection_auto_btn)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_collection_view.add_child(scroll)

	_collection_grid = GridContainer.new()
	_collection_grid.columns = 4
	_collection_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_collection_grid.add_theme_constant_override("h_separation", 8)
	_collection_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_collection_grid)


func _build_rules_view(parent: Control) -> void:
	_rules_view = VBoxContainer.new()
	_rules_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rules_view.add_theme_constant_override("separation", 10)
	_rules_view.visible = false
	parent.add_child(_rules_view)

	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.10, 0.08, 0.15, 0.96), UITheme.BORDER_GOLD, 8, 2))
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	card.add_child(vb)

	vb.add_child(UITheme.make_label("How to Play Banner & Crown (3x3 Tavern Rules)", 18, UITheme.TEXT_GOLD))
	var rules_lines: Array[String] = [
		"1. Each duelist brings a 5-card hand to the 3x3 brass-rimmed felt board. You take the opening move.",
		"2. Every card bears four directional ranks (North, East, South, West) rated 1 through 9.",
		"3. When you place a card next to an opponent's card, compare the two touching edges: if your rank is strictly higher, their card flips to your Ashen Crimson Banner!",
		"4. DOUBLE FLIP COMBO: Flipping 2 or more opponent cards in a single placement triggers a Double Flip callout and swings control of the entire board!",
		"5. Protect your weak edges against the outer wall or corners, and watch your rival's open hand to anticipate counter-flips.",
		"6. When all 9 cells are filled, the side controlling more cards wins! Beat all 6 escalating Tavern Rivals to earn Potch purses and unlock all 24 collectible cards.",
	]
	for line in rules_lines:
		var lbl: Label = UITheme.make_label(line, 14, UITheme.TEXT_CREAM)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(lbl)
	_rules_view.add_child(card)


# =============================================================================
# UI REFRESH & INTERACTION HANDLERS
# =============================================================================

func _set_header_tabs_disabled(locked: bool) -> void:
	if _tab_lobby_btn != null and is_instance_valid(_tab_lobby_btn):
		_tab_lobby_btn.disabled = locked
	if _tab_collection_btn != null and is_instance_valid(_tab_collection_btn):
		_tab_collection_btn.disabled = locked
	if _tab_rules_btn != null and is_instance_valid(_tab_rules_btn):
		_tab_rules_btn.disabled = locked


func _switch_view(view_name: String) -> void:
	_active_view = view_name
	if view_name != "match":
		_ai_think_timer = 0.0
		_set_header_tabs_disabled(false)
	if _lobby_view != null:
		_lobby_view.visible = (view_name == "lobby")
	if _match_view != null:
		_match_view.visible = (view_name == "match")
	if _collection_view != null:
		_collection_view.visible = (view_name == "collection")
	if _rules_view != null:
		_rules_view.visible = (view_name == "rules")
	_refresh_header_stats()


func _refresh_header_stats() -> void:
	if not _ui_built:
		return
	var beaten: int = count_beaten_rivals()
	var total_r: int = maxi(6, _rivals_list.size())
	var owned_c: int = get_owned_card_ids().size()
	var total_c: int = maxi(24, _cards_list.size())
	if _header_stats_lbl != null:
		_header_stats_lbl.text = "Rivals: %d/%d  •  Cards: %d/%d  •  %d Potch" % [beaten, total_r, owned_c, total_c, GameState.potch]
	if _tab_lobby_btn != null:
		_tab_lobby_btn.text = "⚔ Tavern Rivals (%d/%d)" % [beaten, total_r]
	if _tab_collection_btn != null:
		_tab_collection_btn.text = "◈ Collection & Deck (%d/%d)" % [owned_c, total_c]


func _clear_container(container: Node) -> void:
	if container == null:
		return
	for ch in container.get_children():
		ch.queue_free()


func _relic_glyph_for(card_id: String) -> String:
	match card_id:
		"card_fortress_alabaster": return "◆"
		"card_seal_ember": return "☀"
		"card_seal_crown": return "♛"
		"card_covenant_dragon": return "★"
		_: return "✦"


func _apply_card_to_slot(slot: Dictionary, card_def: Dictionary, owner: String, is_selected: bool, is_flipped: bool) -> void:
	var panel: PanelContainer = slot["panel"] as PanelContainer
	var compass_panel: PanelContainer = slot["compass_panel"] as PanelContainer
	var compass_lbl: Label = slot["compass_lbl"] as Label
	var portrait: TextureRect = slot["portrait"] as TextureRect
	var relic_lbl: Label = slot["relic_lbl"] as Label
	var name_lbl: Label = slot["name_lbl"] as Label
	var btn: Button = slot["btn"] as Button

	if card_def.is_empty():
		var empty_sb: StyleBoxFlat = UITheme.make_panel_style(EMPTY_CELL_BG, EMPTY_CELL_BORDER, 6, 2)
		empty_sb.content_margin_left = 6
		empty_sb.content_margin_right = 6
		empty_sb.content_margin_top = 5
		empty_sb.content_margin_bottom = 5
		panel.add_theme_stylebox_override("panel", empty_sb)
		compass_panel.visible = false
		portrait.visible = false
		relic_lbl.visible = true
		relic_lbl.text = "·"
		relic_lbl.add_theme_color_override("font_color", Color(0.45, 0.42, 0.34, 0.55))
		name_lbl.text = "Empty"
		name_lbl.add_theme_color_override("font_color", Color(0.55, 0.54, 0.48, 0.65))
		btn.disabled = not (_match_active and not _match_over and _current_turn == "player")
		return

	var bg_col: Color = PLAYER_BG if owner == "player" else RIVAL_BG
	var border_col: Color = PLAYER_BORDER if owner == "player" else RIVAL_BORDER
	var border_w: int = 2
	if is_flipped:
		border_col = FLIP_GLOW_BORDER
		border_w = 3
	elif is_selected:
		border_col = Color(1.0, 0.94, 0.52, 1.0)
		border_w = 3

	var is_compact_hand: bool = bool(slot.get("compact_hand", false))
	var sb: StyleBoxFlat = UITheme.make_panel_style(bg_col, border_col, 6, border_w)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 4 if is_compact_hand else 5
	sb.content_margin_bottom = 4 if is_compact_hand else 5
	panel.add_theme_stylebox_override("panel", sb)

	compass_panel.visible = true
	var rn: int = _get_card_rank(card_def, "n")
	var re: int = _get_card_rank(card_def, "e")
	var rs: int = _get_card_rank(card_def, "s")
	var rw: int = _get_card_rank(card_def, "w")
	compass_lbl.text = "  %d\n%d   %d\n  %d" % [rn, rw, re, rs]
	var rarity: String = str(card_def.get("rarity", "common"))
	var rar_col: Color = RARITY_COLORS.get(rarity, UITheme.TEXT_GOLD) as Color
	compass_lbl.add_theme_color_override("font_color", rar_col)

	var pid: String = str(card_def.get("portrait_id", ""))
	if pid != "":
		portrait.visible = true
		portrait.texture = DataRegistry.get_portrait_texture(pid)
		relic_lbl.visible = false
	else:
		portrait.visible = false
		relic_lbl.visible = true
		relic_lbl.text = _relic_glyph_for(str(card_def.get("id", "")))
		relic_lbl.add_theme_color_override("font_color", rar_col)

	name_lbl.text = str(card_def.get("name", "Card"))
	name_lbl.add_theme_color_override("font_color", UITheme.TEXT_CREAM)


func _refresh_lobby_ui() -> void:
	if not _ui_built:
		return
	_refresh_header_stats()
	_lobby_duel_buttons.clear()
	_clear_container(_lobby_grid)

	for rdef in _rivals_list:
		var rid: String = str(rdef.get("id", ""))
		var rank_num: int = int(rdef.get("rank", 1))
		var r_name: String = str(rdef.get("name", rid))
		var r_title: String = str(rdef.get("title", ""))
		var star_id: String = str(rdef.get("star_id", "dante"))
		var ai_lv: int = int(rdef.get("ai_level", 1))
		var potch_r: int = int(rdef.get("potch_reward", 500))
		var rew_cid: String = str(rdef.get("reward_card_id", ""))
		var rew_card: Dictionary = get_card_def(rew_cid)
		var rew_name: String = str(rew_card.get("name", rew_cid))
		var beaten: bool = is_rival_beaten(rid)

		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var accent: Color = UITheme.HP_GREEN if beaten else UITheme.BORDER_GOLD
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.11, 0.09, 0.16, 0.96), accent, 8, 2))
		_lobby_grid.add_child(card)

		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		var pt_frame: PanelContainer = PanelContainer.new()
		pt_frame.custom_minimum_size = Vector2(66, 66)
		pt_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.05, 0.10, 0.96), accent, 5, 2))
		var pt: TextureRect = TextureRect.new()
		pt.custom_minimum_size = Vector2(58, 58)
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pt.texture = DataRegistry.get_portrait_texture(star_id)
		pt_frame.add_child(pt)
		hb.add_child(pt_frame)

		var info_vb: VBoxContainer = VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 3)
		hb.add_child(info_vb)

		var stars_str: String = "★".repeat(clampi(ai_lv, 1, 3))
		var badge: String = "  ✓ BEATEN" if beaten else ""
		info_vb.add_child(UITheme.make_label("Rank %d • %s%s" % [rank_num, r_name, badge], 15, UITheme.HP_GREEN if beaten else UITheme.TEXT_GOLD))
		info_vb.add_child(UITheme.make_label("%s  •  AI %s" % [r_title, stars_str], 12, UITheme.TEXT_MUTED))
		info_vb.add_child(UITheme.make_label("Reward: %d Potch  +  %s" % [potch_r, rew_name], 12, UITheme.TEXT_CREAM))

		var duel_btn: Button = Button.new()
		duel_btn.text = "Rematch" if beaten else "Challenge!"
		duel_btn.custom_minimum_size = Vector2(114, 48)
		duel_btn.focus_mode = Control.FOCUS_ALL
		UITheme.style_button(duel_btn, UITheme.BORDER_GOLD if not beaten else UITheme.BORDER_CRIMSON)
		duel_btn.add_theme_font_size_override("font_size", 14)
		var cap_rid: String = rid
		duel_btn.pressed.connect(func() -> void:
			start_match(cap_rid)
		)
		hb.add_child(duel_btn)
		_lobby_duel_buttons.append(duel_btn)

	if _lobby_deck_lbl != null:
		var displayed_deck: Array[String] = _get_displayed_collection_deck()
		var deck_ids: Array[String] = get_best_player_deck()
		var names: Array[String] = []
		for cid in deck_ids:
			var cdef: Dictionary = get_card_def(cid)
			names.append(str(cdef.get("name", cid)))
		if _custom_deck_edited and displayed_deck.size() < DECK_SIZE:
			_lobby_deck_lbl.text = "Custom Hand Incomplete (%d/%d — Auto-Best 5 used on Challenge): %s" % [displayed_deck.size(), DECK_SIZE, "  |  ".join(names)]
		else:
			_lobby_deck_lbl.text = "Active 5-Card Hand: " + "  |  ".join(names)

	_wire_lobby_focus_neighbors()
	if visible and _active_view == "lobby":
		call_deferred("_focus_lobby_default")


func _refresh_match_ui() -> void:
	if not _ui_built:
		return
	_set_header_tabs_disabled(_match_active and not _match_over and (_ai_think_timer > 0.0 or _current_turn == "rival"))
	_refresh_header_stats()

	var rival_name: String = str(_current_rival.get("name", "Rival"))
	if _score_player_lbl != null:
		_score_player_lbl.text = "ASHEN BANNER (YOU): %d" % _player_score
	if _score_rival_lbl != null:
		_score_rival_lbl.text = "%s: %d" % [rival_name.to_upper(), _rival_score]
	if _score_center_lbl != null:
		if _match_over:
			_score_center_lbl.text = "MATCH COMPLETE — %s" % ("VICTORY!" if _player_score > _rival_score else "DEFEAT")
		elif _current_turn == "player":
			_score_center_lbl.text = "YOUR TURN — Select a Card & Click a Grid Cell"
		else:
			_score_center_lbl.text = "%s IS THINKING..." % rival_name.to_upper()

	if _callout_banner != null and _callout_lbl != null:
		var show_callout: bool = (_last_callout != "" and (_callout_timer > 0.0 or _match_over))
		_callout_banner.visible = show_callout
		if show_callout:
			_callout_lbl.text = _last_callout

	if _rival_portrait_rect != null:
		_rival_portrait_rect.texture = DataRegistry.get_portrait_texture(str(_current_rival.get("star_id", "dante")))
	if _rival_name_lbl != null:
		var ai_lv: int = int(_current_rival.get("ai_level", 1))
		_rival_name_lbl.text = "Rank %d %s (%s)" % [int(_current_rival.get("rank", 1)), rival_name, "★".repeat(clampi(ai_lv, 1, 3))]
	if _rival_quote_lbl != null:
		if _match_over:
			_rival_quote_lbl.text = str(_current_rival.get("win_quote" if _player_score > _rival_score else "lose_quote", ""))
		else:
			_rival_quote_lbl.text = str(_current_rival.get("intro_quote", ""))

	# Update Player Hand Slots
	for i in range(DECK_SIZE):
		var slot: Dictionary = _player_hand_slots[i]
		var panel: PanelContainer = slot["panel"] as PanelContainer
		var btn: Button = slot["btn"] as Button
		if i < _player_hand.size():
			panel.visible = true
			_apply_card_to_slot(slot, _player_hand[i], "player", (i == _selected_hand_idx and not _match_over), false)
			btn.disabled = _match_over or (_current_turn != "player")
		else:
			panel.visible = false

	# Update Rival Hand Slots
	for i in range(DECK_SIZE):
		var rslot: Dictionary = _rival_hand_slots[i]
		var rpanel: PanelContainer = rslot["panel"] as PanelContainer
		var rbtn: Button = rslot["btn"] as Button
		if i < _rival_hand.size():
			rpanel.visible = true
			_apply_card_to_slot(rslot, _rival_hand[i], "rival", false, false)
			rbtn.disabled = true
		else:
			rpanel.visible = false

	# Update 3x3 Board Cells
	var board_can_focus: bool = _match_active and not _match_over and _current_turn == "player"
	for i in range(TOTAL_CELLS):
		var cell_widget: Dictionary = _board_cells[i]
		var cell_data: Dictionary = _board[i] if i < _board.size() else {}
		var btn: Button = cell_widget["btn"] as Button
		if cell_data.is_empty():
			_apply_card_to_slot(cell_widget, {}, "", false, false)
			btn.disabled = not board_can_focus
		else:
			var c_v: Variant = cell_data.get("card", {})
			var c_dict: Dictionary = c_v as Dictionary if typeof(c_v) == TYPE_DICTIONARY else {}
			_apply_card_to_slot(cell_widget, c_dict, str(cell_data.get("owner", "player")), false, bool(cell_data.get("flipped", false)))
			# Keep occupied cells focus-traversable during player turn so 3x3 grid navigation never dead-ends
			btn.disabled = not board_can_focus

	if _match_log_lbl != null:
		_match_log_lbl.text = _last_log_line

	_wire_match_focus_neighbors()


func _refresh_collection_ui() -> void:
	if not _ui_built:
		return
	_refresh_header_stats()
	_collection_toggle_buttons.clear()
	_clear_container(_collection_grid)

	var active_deck: Array[String] = _get_displayed_collection_deck()
	var owned_count: int = get_owned_card_ids().size()
	if _collection_summary_lbl != null:
		var hint_suffix: String = "(Click any owned card to toggle in/out of your hand)"
		if active_deck.size() < DECK_SIZE:
			var needed: int = DECK_SIZE - active_deck.size()
			hint_suffix = "(Pick %d more card%s, or Auto-Select Best 5)" % [needed, "" if needed == 1 else "s"]
		_collection_summary_lbl.text = "Owned: %d / %d Cards  •  Active Hand: %d / %d %s" % [
			owned_count, _cards_list.size(), active_deck.size(), DECK_SIZE, hint_suffix
		]

	for cdef in _cards_list:
		var cid: String = str(cdef.get("id", ""))
		var owned: bool = is_card_owned(cid)
		var in_deck: bool = active_deck.has(cid)
		var rarity: String = str(cdef.get("rarity", "common"))
		var rar_col: Color = RARITY_COLORS.get(rarity, UITheme.TEXT_GOLD) as Color

		var card_panel: PanelContainer = PanelContainer.new()
		card_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bg_c: Color = Color(0.24, 0.08, 0.12, 0.96) if in_deck else (Color(0.11, 0.09, 0.16, 0.96) if owned else Color(0.06, 0.06, 0.09, 0.85))
		var bd_c: Color = FLIP_GLOW_BORDER if in_deck else (rar_col if owned else Color(0.28, 0.28, 0.34, 0.70))
		card_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(bg_c, bd_c, 6, 2 if in_deck else 1))
		_collection_grid.add_child(card_panel)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		card_panel.add_child(vb)

		var top_hb: HBoxContainer = HBoxContainer.new()
		top_hb.add_theme_constant_override("separation", 6)
		vb.add_child(top_hb)

		var rn: int = _get_card_rank(cdef, "n")
		var re: int = _get_card_rank(cdef, "e")
		var rs: int = _get_card_rank(cdef, "s")
		var rw: int = _get_card_rank(cdef, "w")
		var rank_lbl: Label = UITheme.make_label("N:%d E:%d\nS:%d W:%d" % [rn, re, rs, rw], 11, rar_col if owned else UITheme.TEXT_MUTED)
		top_hb.add_child(rank_lbl)

		var pid: String = str(cdef.get("portrait_id", ""))
		if owned and pid != "":
			var pt: TextureRect = TextureRect.new()
			pt.custom_minimum_size = Vector2(44, 44)
			pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			pt.texture = DataRegistry.get_portrait_texture(pid)
			top_hb.add_child(pt)
		else:
			var icon_l: Label = UITheme.make_label(_relic_glyph_for(cid) if owned else "?", 22, rar_col if owned else UITheme.TEXT_MUTED)
			icon_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			icon_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			top_hb.add_child(icon_l)

		var cname: String = str(cdef.get("name", cid)) if owned else "??? (Locked Card)"
		vb.add_child(UITheme.make_label(cname, 13, UITheme.TEXT_GOLD if owned else UITheme.TEXT_MUTED))

		var rar_lbl_txt: String = str(RARITY_LABELS.get(rarity, rarity.capitalize()))
		vb.add_child(UITheme.make_label("%s • %s" % [rar_lbl_txt, str(cdef.get("faction", "ashen")).capitalize()], 11, rar_col if owned else UITheme.TEXT_MUTED))

		var flav: Label = UITheme.make_label(str(cdef.get("flavor", "")) if owned else "Defeat Tavern Rivals to unlock this card.", 11, UITheme.TEXT_CREAM if owned else UITheme.TEXT_MUTED)
		flav.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(flav)

		if owned:
			var toggle_b: Button = Button.new()
			toggle_b.text = "✓ In Hand" if in_deck else "+ Put in Hand"
			toggle_b.focus_mode = Control.FOCUS_ALL
			UITheme.style_button(toggle_b, UITheme.BORDER_GOLD if in_deck else UITheme.BORDER_CRIMSON)
			toggle_b.add_theme_font_size_override("font_size", 12)
			var cap_cid: String = cid
			toggle_b.pressed.connect(func() -> void:
				_toggle_card_in_custom_deck(cap_cid)
			)
			vb.add_child(toggle_b)
			_collection_toggle_buttons.append(toggle_b)

	_wire_collection_focus_neighbors()
	if visible and _active_view == "collection":
		call_deferred("_focus_collection_default")


func _wire_header_tabs_focus(down_target: Control, up_target: Control) -> void:
	var header_btns: Array[Button] = []
	for cand in [_tab_lobby_btn, _tab_collection_btn, _tab_rules_btn, _close_btn]:
		if cand != null and is_instance_valid(cand):
			header_btns.append(cand)
	var hcount: int = header_btns.size()
	for i in range(hcount):
		var cur: Button = header_btns[i]
		var prev_b: Button = header_btns[(i - 1 + hcount) % hcount]
		var next_b: Button = header_btns[(i + 1) % hcount]
		cur.focus_neighbor_left = cur.get_path_to(prev_b)
		cur.focus_neighbor_right = cur.get_path_to(next_b)
		if down_target != null and is_instance_valid(down_target):
			cur.focus_neighbor_bottom = cur.get_path_to(down_target)
		if up_target != null and is_instance_valid(up_target):
			cur.focus_neighbor_top = cur.get_path_to(up_target)


func _wire_lobby_focus_neighbors() -> void:
	var count: int = _lobby_duel_buttons.size()
	var first_duel: Control = _lobby_duel_buttons[0] if count > 0 else _close_btn
	var bottom_target: Control = _edit_deck_btn if (_edit_deck_btn != null and is_instance_valid(_edit_deck_btn)) else first_duel
	_wire_header_tabs_focus(first_duel, bottom_target)
	if count == 0:
		return
	for i in range(count):
		var cur: Button = _lobby_duel_buttons[i]
		var col: int = i % 2
		var up_idx: int = i - 2
		var down_idx: int = i + 2
		if up_idx >= 0:
			cur.focus_neighbor_top = cur.get_path_to(_lobby_duel_buttons[up_idx])
		else:
			var top_tab: Button = _tab_lobby_btn if col == 0 else _tab_collection_btn
			if top_tab != null and is_instance_valid(top_tab):
				cur.focus_neighbor_top = cur.get_path_to(top_tab)
			else:
				cur.focus_neighbor_top = cur.get_path_to(_lobby_duel_buttons[count - 1])
		if down_idx < count:
			cur.focus_neighbor_bottom = cur.get_path_to(_lobby_duel_buttons[down_idx])
		elif _edit_deck_btn != null and is_instance_valid(_edit_deck_btn):
			cur.focus_neighbor_bottom = cur.get_path_to(_edit_deck_btn)
		else:
			cur.focus_neighbor_bottom = cur.get_path_to(_lobby_duel_buttons[col])
		if col == 0 and i + 1 < count:
			cur.focus_neighbor_right = cur.get_path_to(_lobby_duel_buttons[i + 1])
			cur.focus_neighbor_left = cur.get_path_to(_lobby_duel_buttons[i + 1])
		elif col == 1:
			cur.focus_neighbor_left = cur.get_path_to(_lobby_duel_buttons[i - 1])
			cur.focus_neighbor_right = cur.get_path_to(_lobby_duel_buttons[i - 1])
		else:
			cur.focus_neighbor_left = cur.get_path_to(cur)
			cur.focus_neighbor_right = cur.get_path_to(cur)
	if _edit_deck_btn != null and is_instance_valid(_edit_deck_btn):
		_edit_deck_btn.focus_neighbor_top = _edit_deck_btn.get_path_to(_lobby_duel_buttons[count - 1])
		_edit_deck_btn.focus_neighbor_bottom = _edit_deck_btn.get_path_to(_lobby_duel_buttons[0])
		_edit_deck_btn.focus_neighbor_left = _edit_deck_btn.get_path_to(_edit_deck_btn)
		_edit_deck_btn.focus_neighbor_right = _edit_deck_btn.get_path_to(_edit_deck_btn)


func _wire_collection_focus_neighbors() -> void:
	var count: int = _collection_toggle_buttons.size()
	var first_c: Control = _collection_toggle_buttons[0] if count > 0 else _collection_auto_btn
	var last_c: Control = _collection_toggle_buttons[count - 1] if count > 0 else _collection_auto_btn
	_wire_header_tabs_focus(_collection_auto_btn if _collection_auto_btn != null else first_c, last_c)
	if _collection_auto_btn != null and is_instance_valid(_collection_auto_btn):
		if _tab_collection_btn != null and is_instance_valid(_tab_collection_btn):
			_collection_auto_btn.focus_neighbor_top = _collection_auto_btn.get_path_to(_tab_collection_btn)
		if count > 0:
			_collection_auto_btn.focus_neighbor_bottom = _collection_auto_btn.get_path_to(_collection_toggle_buttons[0])
	var cols: int = 4
	for i in range(count):
		var cur: Button = _collection_toggle_buttons[i]
		var prev_b: Button = _collection_toggle_buttons[(i - 1 + count) % count]
		var next_b: Button = _collection_toggle_buttons[(i + 1) % count]
		cur.focus_neighbor_left = cur.get_path_to(prev_b)
		cur.focus_neighbor_right = cur.get_path_to(next_b)
		if i >= cols:
			cur.focus_neighbor_top = cur.get_path_to(_collection_toggle_buttons[i - cols])
		elif _collection_auto_btn != null and is_instance_valid(_collection_auto_btn):
			cur.focus_neighbor_top = cur.get_path_to(_collection_auto_btn)
		if i + cols < count:
			cur.focus_neighbor_bottom = cur.get_path_to(_collection_toggle_buttons[i + cols])
		else:
			cur.focus_neighbor_bottom = cur.get_path_to(_collection_toggle_buttons[i % cols])


func _wire_match_focus_neighbors() -> void:
	if _board_cells.size() < TOTAL_CELLS or _player_hand_slots.size() < DECK_SIZE:
		return
	var hand_count: int = mini(_player_hand.size(), _player_hand_slots.size())
	var clamped_sel: int = clampi(_selected_hand_idx, 0, maxi(0, hand_count - 1))
	var selected_hand_btn: Button = null
	if hand_count > 0:
		selected_hand_btn = _player_hand_slots[clamped_sel]["btn"] as Button

	# Player hand: vertical wrap-around + Right moves straight onto the 3x3 board
	for i in range(hand_count):
		var hbtn: Button = _player_hand_slots[i]["btn"] as Button
		var prev_h: Button = _player_hand_slots[(i - 1 + hand_count) % hand_count]["btn"] as Button
		var next_h: Button = _player_hand_slots[(i + 1) % hand_count]["btn"] as Button
		var target_gy: int = clampi(i, 0, GRID_DIM - 1)
		var right_cell: Button = _board_cells[_cell_index(0, target_gy)]["btn"] as Button
		hbtn.focus_neighbor_top = hbtn.get_path_to(prev_h)
		hbtn.focus_neighbor_bottom = hbtn.get_path_to(next_h)
		hbtn.focus_neighbor_left = hbtn.get_path_to(hbtn)
		hbtn.focus_neighbor_right = hbtn.get_path_to(right_cell)

	# 3x3 board grid: clean Left/Right/Up/Down wrap-around + Left from col 0 returns to selected hand card
	for gy in range(GRID_DIM):
		for gx in range(GRID_DIM):
			var cur_btn: Button = _board_cells[_cell_index(gx, gy)]["btn"] as Button
			var up_btn: Button = _board_cells[_cell_index(gx, (gy - 1 + GRID_DIM) % GRID_DIM)]["btn"] as Button
			var down_btn: Button = _board_cells[_cell_index(gx, (gy + 1) % GRID_DIM)]["btn"] as Button
			var right_btn: Button = _board_cells[_cell_index((gx + 1) % GRID_DIM, gy)]["btn"] as Button
			var left_btn: Button = _board_cells[_cell_index(gx - 1, gy)]["btn"] as Button if gx > 0 else (selected_hand_btn if selected_hand_btn != null else (_board_cells[_cell_index(GRID_DIM - 1, gy)]["btn"] as Button))
			cur_btn.focus_neighbor_top = cur_btn.get_path_to(up_btn)
			cur_btn.focus_neighbor_bottom = cur_btn.get_path_to(down_btn)
			cur_btn.focus_neighbor_right = cur_btn.get_path_to(right_btn)
			cur_btn.focus_neighbor_left = cur_btn.get_path_to(left_btn)

	# Bottom post-match / match utility buttons
	if _rematch_btn != null and _back_lobby_btn != null:
		_rematch_btn.focus_neighbor_left = _rematch_btn.get_path_to(_back_lobby_btn)
		_rematch_btn.focus_neighbor_right = _rematch_btn.get_path_to(_back_lobby_btn)
		_back_lobby_btn.focus_neighbor_left = _back_lobby_btn.get_path_to(_rematch_btn)
		_back_lobby_btn.focus_neighbor_right = _back_lobby_btn.get_path_to(_rematch_btn)
		var top_link: Control = _close_btn if _match_over else (_board_cells[_cell_index(1, 2)]["btn"] as Control)
		if top_link != null and is_instance_valid(top_link):
			_rematch_btn.focus_neighbor_top = _rematch_btn.get_path_to(top_link)
			_back_lobby_btn.focus_neighbor_top = _back_lobby_btn.get_path_to(top_link)
		if _close_btn != null and is_instance_valid(_close_btn):
			_rematch_btn.focus_neighbor_bottom = _rematch_btn.get_path_to(_close_btn)
			_back_lobby_btn.focus_neighbor_bottom = _back_lobby_btn.get_path_to(_close_btn)

	var match_primary: Control = _rematch_btn if _match_over else (selected_hand_btn if selected_hand_btn != null else _back_lobby_btn)
	_wire_header_tabs_focus(match_primary, _rematch_btn if _rematch_btn != null else match_primary)


func _refresh_hand_selection_styles() -> void:
	for i in range(DECK_SIZE):
		var slot: Dictionary = _player_hand_slots[i]
		if i < _player_hand.size():
			_apply_card_to_slot(slot, _player_hand[i], "player", (i == _selected_hand_idx and not _match_over), false)


func _focus_lobby_default() -> void:
	if not is_inside_tree() or not visible or _active_view != "lobby":
		return
	if not _lobby_duel_buttons.is_empty():
		var first_b: Button = _lobby_duel_buttons[0]
		if is_instance_valid(first_b) and first_b.is_inside_tree() and first_b.is_visible_in_tree():
			first_b.grab_focus()
			return
	if _close_btn != null and is_instance_valid(_close_btn) and _close_btn.is_inside_tree() and _close_btn.is_visible_in_tree():
		_close_btn.grab_focus()


func _focus_collection_default() -> void:
	if not is_inside_tree() or not visible or _active_view != "collection":
		return
	if not _collection_toggle_buttons.is_empty():
		var first_b: Button = _collection_toggle_buttons[0]
		if is_instance_valid(first_b) and first_b.is_inside_tree() and first_b.is_visible_in_tree():
			first_b.grab_focus()
			return
	if _collection_auto_btn != null and is_instance_valid(_collection_auto_btn) and _collection_auto_btn.is_visible_in_tree():
		_collection_auto_btn.grab_focus()


func _focus_rules_default() -> void:
	if not is_inside_tree() or not visible or _active_view != "rules":
		return
	_wire_header_tabs_focus(_close_btn, _close_btn)
	if _close_btn != null and is_instance_valid(_close_btn) and _close_btn.is_inside_tree() and _close_btn.is_visible_in_tree():
		_close_btn.grab_focus()


func _focus_player_hand(hand_idx: int) -> void:
	if not is_inside_tree() or not visible or _active_view != "match":
		return
	if _match_over:
		_focus_match_over_default()
		return
	if _player_hand.is_empty():
		return
	var clamped: int = clampi(hand_idx, 0, _player_hand.size() - 1)
	var btn: Button = _player_hand_slots[clamped]["btn"] as Button
	if is_instance_valid(btn) and btn.is_inside_tree() and btn.is_visible_in_tree() and not btn.disabled:
		_suppress_hand_focus_sfx = true
		btn.grab_focus()
		_suppress_hand_focus_sfx = false


func _focus_first_empty_board_cell() -> void:
	if not is_inside_tree() or not visible or _active_view != "match" or _match_over:
		return
	for i in range(TOTAL_CELLS):
		if i < _board.size() and _board[i].is_empty():
			var btn: Button = _board_cells[i]["btn"] as Button
			if is_instance_valid(btn) and btn.is_inside_tree() and btn.is_visible_in_tree() and not btn.disabled:
				btn.grab_focus()
				return


func _focus_match_over_default() -> void:
	if not is_inside_tree() or not visible or _active_view != "match":
		return
	if _rematch_btn != null and is_instance_valid(_rematch_btn) and _rematch_btn.is_inside_tree() and _rematch_btn.is_visible_in_tree():
		_rematch_btn.grab_focus()
	elif _back_lobby_btn != null and is_instance_valid(_back_lobby_btn) and _back_lobby_btn.is_visible_in_tree():
		_back_lobby_btn.grab_focus()


func _focus_active_view_default() -> void:
	match _active_view:
		"lobby":
			_focus_lobby_default()
		"collection":
			_focus_collection_default()
		"rules":
			_focus_rules_default()
		"match":
			if _match_over:
				_focus_match_over_default()
			else:
				_focus_player_hand(_selected_hand_idx)


func _on_player_hand_focused(hand_idx: int) -> void:
	if not _match_active or _match_over or _current_turn != "player":
		return
	if hand_idx < 0 or hand_idx >= _player_hand.size():
		return
	if _selected_hand_idx != hand_idx:
		_selected_hand_idx = hand_idx
		if not _suppress_hand_focus_sfx:
			AudioManager.play_sfx("sfx_cursor")
		_refresh_hand_selection_styles()
		_wire_match_focus_neighbors()


func _on_player_hand_clicked(hand_idx: int) -> void:
	if not _match_active or _match_over or _current_turn != "player":
		return
	if hand_idx < 0 or hand_idx >= _player_hand.size():
		return
	_selected_hand_idx = hand_idx
	AudioManager.play_sfx("sfx_cursor")
	_refresh_match_ui()
	_focus_first_empty_board_cell()


func _on_board_cell_clicked(gx: int, gy: int) -> void:
	if not _match_active or _match_over or _current_turn != "player":
		return
	if _player_hand.is_empty():
		return
	var cidx: int = _cell_index(gx, gy)
	if cidx < 0 or cidx >= _board.size() or not _board[cidx].is_empty():
		AudioManager.play_sfx("sfx_error")
		return
	var idx: int = clampi(_selected_hand_idx, 0, _player_hand.size() - 1)
	play_player_move(idx, gx, gy, false)
