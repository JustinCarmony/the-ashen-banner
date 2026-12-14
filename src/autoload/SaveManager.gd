extends Node
## 12-slot + autosave JSON persistence manager for The Ashen Banner.

const SAVE_DIR: String = "user://saves"
const MAX_SLOTS: int = 12
const NG_PLUS_META_PATH: String = "user://ng_plus_meta.json"
const MAX_PARTY_PREVIEW: int = 6
const STATE_SIGNATURE_KEYS: Array[String] = [
	"version",
	"current_chapter",
	"current_map",
	"recruited_stars",
	"roster_state",
	"party_formation",
	"inventory",
	"flags",
	"potch",
	"playtime_seconds",
	"castle_tier",
]
const VALID_TEMPER_IDS: Array[String] = ["ember", "frost", "gale", "ironclad", "starlight"]
const VALID_AUTO_MODES: Array[String] = ["off", "smart", "attack"]
const KNOWN_INT_FLAG_KEYS: Array[String] = [
	"battles_won",
	"ng_plus_cycle",
	"dice_jackpots_won",
	"castle_harvest_count",
	"auto_tactic_mode",
	"dialogue_text_speed",
	"fortress_atmosphere_mode",
]
const KNOWN_INT_FLAG_PREFIXES: Array[String] = [
	"dispatch_",
	"theater_best_",
	"last_harvest_",
]


func _is_known_int_flag(fk: String) -> bool:
	if fk in KNOWN_INT_FLAG_KEYS:
		return true
	for pfx in KNOWN_INT_FLAG_PREFIXES:
		if fk.begins_with(pfx):
			return true
	return false


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)


func _is_valid_slot(slot: int) -> bool:
	return slot >= 0 and slot <= MAX_SLOTS


func _safe_int(val: Variant, fallback: int = 0) -> int:
	match typeof(val):
		TYPE_INT:
			return val as int
		TYPE_FLOAT:
			var f: float = val as float
			if is_nan(f) or is_inf(f):
				return fallback
			return int(f)
		TYPE_BOOL:
			return 1 if (val as bool) else 0
		TYPE_STRING:
			var s: String = (val as String).strip_edges()
			if s.is_valid_int():
				return s.to_int()
			if s.is_valid_float():
				var sf: float = s.to_float()
				if not is_nan(sf) and not is_inf(sf):
					return int(sf)
			return fallback
		_:
			return fallback


func _safe_float(val: Variant, fallback: float = 0.0) -> float:
	match typeof(val):
		TYPE_FLOAT:
			var f: float = val as float
			if is_nan(f) or is_inf(f):
				return fallback
			return f
		TYPE_INT:
			return float(val as int)
		TYPE_BOOL:
			return 1.0 if (val as bool) else 0.0
		TYPE_STRING:
			var s: String = (val as String).strip_edges()
			if s.is_valid_float():
				var sf: float = s.to_float()
				if not is_nan(sf) and not is_inf(sf):
					return sf
			return fallback
		_:
			return fallback


func _safe_bool(val: Variant, fallback: bool = false) -> bool:
	match typeof(val):
		TYPE_BOOL:
			return val as bool
		TYPE_INT:
			return (val as int) != 0
		TYPE_FLOAT:
			var f: float = val as float
			if is_nan(f):
				return fallback
			return f != 0.0
		_:
			return fallback


func _safe_str(val: Variant, fallback: String = "") -> String:
	match typeof(val):
		TYPE_STRING:
			return val as String
		TYPE_STRING_NAME:
			return String(val as StringName)
		_:
			return fallback


func _has_valid_save_state(pdict: Dictionary) -> bool:
	for k in STATE_SIGNATURE_KEYS:
		if pdict.has(k):
			return true
	return false


func _sanitize_bool_dict(raw_v: Variant) -> Dictionary:
	var out: Dictionary = {}
	if typeof(raw_v) != TYPE_DICTIONARY:
		return out
	var src: Dictionary = raw_v as Dictionary
	for k_v in src.keys():
		var k: String = _safe_str(k_v, "").strip_edges()
		if k == "":
			continue
		if _safe_bool(src[k_v], false):
			out[k] = true
	return out


func _sanitize_outcome_dict(raw_v: Variant) -> Dictionary:
	var out: Dictionary = {}
	if typeof(raw_v) != TYPE_DICTIONARY:
		return out
	var src: Dictionary = raw_v as Dictionary
	for k_v in src.keys():
		var k: String = _safe_str(k_v, "").strip_edges()
		if k == "":
			continue
		var v: Variant = src[k_v]
		var vt: int = typeof(v)
		if vt == TYPE_BOOL or vt == TYPE_INT or vt == TYPE_STRING:
			out[k] = v
		elif vt == TYPE_FLOAT:
			var f: float = v as float
			if not is_nan(f) and not is_inf(f):
				if is_equal_approx(f, round(f)) and absf(f) <= 9007199254740991.0:
					out[k] = int(round(f))
				else:
					out[k] = f
	return out


func _sanitize_roster_state(raw_v: Variant) -> Dictionary:
	var out: Dictionary = {}
	if typeof(raw_v) != TYPE_DICTIONARY:
		return out
	var src: Dictionary = raw_v as Dictionary
	for sid_v in src.keys():
		var sid: String = _safe_str(sid_v, "").strip_edges()
		if sid == "":
			continue
		var entry_v: Variant = src[sid_v]
		if typeof(entry_v) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = (entry_v as Dictionary).duplicate(true)
		entry["id"] = sid
		entry["level"] = clampi(_safe_int(entry.get("level", 1), 1), 1, GameState.MAX_LEVEL)
		entry["xp"] = maxi(0, _safe_int(entry.get("xp", 0), 0))
		entry["weapon_level"] = clampi(_safe_int(entry.get("weapon_level", 1), 1), 1, GameState.MAX_WEAPON_LEVEL)
		entry["weapon_rune"] = _safe_str(entry.get("weapon_rune", ""), "").strip_edges()
		entry["affinity"] = clampi(_safe_int(entry.get("affinity", 50), 50), 0, 100)
		if entry.has("rest_temp_hp"):
			entry["rest_temp_hp"] = maxi(0, _safe_int(entry.get("rest_temp_hp", 0), 0))
		entry["hp"] = maxi(0, _safe_int(entry.get("hp", 1), 1))
		entry["max_hp"] = maxi(1, _safe_int(entry.get("max_hp", 1), 1))
		var mp_clean: Array = [0, 0, 0, 0]
		var mp_v: Variant = entry.get("mp", null)
		if typeof(mp_v) == TYPE_ARRAY:
			var mp_arr: Array = mp_v as Array
			for i in range(mini(4, mp_arr.size())):
				mp_clean[i] = maxi(0, _safe_int(mp_arr[i], 0))
		entry["mp"] = mp_clean
		var max_mp_clean: Array = [0, 0, 0, 0]
		var max_mp_v: Variant = entry.get("max_mp", null)
		if typeof(max_mp_v) == TYPE_ARRAY:
			var max_mp_arr: Array = max_mp_v as Array
			for i in range(mini(4, max_mp_arr.size())):
				max_mp_clean[i] = maxi(0, _safe_int(max_mp_arr[i], 0))
		entry["max_mp"] = max_mp_clean
		var clean_runes: Dictionary = {"head": "", "right_hand": "", "left_hand": ""}
		var runes_v: Variant = entry.get("runes", null)
		if typeof(runes_v) == TYPE_DICTIONARY:
			var rdict: Dictionary = runes_v as Dictionary
			for rslot in ["head", "right_hand", "left_hand"]:
				clean_runes[rslot] = _safe_str(rdict.get(rslot, ""), "").strip_edges()
		entry["runes"] = clean_runes
		var clean_eq: Dictionary = {"helm": "", "armor": "", "shield": "", "accessory": ""}
		var eq_v: Variant = entry.get("equipment", null)
		if typeof(eq_v) == TYPE_DICTIONARY:
			var edict: Dictionary = eq_v as Dictionary
			for eslot in ["helm", "armor", "shield", "accessory"]:
				clean_eq[eslot] = _safe_str(edict.get(eslot, ""), "").strip_edges()
		entry["equipment"] = clean_eq
		if entry.has("temper"):
			var t_str: String = _safe_str(entry.get("temper", ""), "").strip_edges().to_lower()
			if t_str in VALID_TEMPER_IDS:
				entry["temper"] = t_str
			else:
				entry.erase("temper")
		out[sid] = entry
	return out


func _sanitize_save_payload(pdict: Dictionary) -> Dictionary:
	var raw_playtime: Variant = pdict.get("playtime_seconds", pdict.get("playtime_sec", 0.0))
	var playtime_clean: float = maxf(0.0, _safe_float(raw_playtime, 0.0))

	var potch_clean: int = 500
	if pdict.has("potch"):
		potch_clean = maxi(0, _safe_int(pdict.get("potch", 0), 0))

	var cur_chapter: String = _safe_str(pdict.get("current_chapter", "ch00_prologue"), "ch00_prologue").strip_edges()
	if cur_chapter.is_empty():
		cur_chapter = "ch00_prologue"

	var cur_map: String = _safe_str(pdict.get("current_map", "red_lantern_camp"), "red_lantern_camp").strip_edges()
	if cur_map.is_empty():
		cur_map = "red_lantern_camp"

	var pt_clean: Array = [10, 10]
	var pt_v: Variant = pdict.get("player_tile", null)
	if typeof(pt_v) == TYPE_ARRAY:
		var pt_arr: Array = pt_v as Array
		if pt_arr.size() >= 2:
			pt_clean = [_safe_int(pt_arr[0], 10), _safe_int(pt_arr[1], 10)]

	var castle_tier_clean: int = clampi(_safe_int(pdict.get("castle_tier", 0), 0), 0, 4)
	var army_name_clean: String = _safe_str(pdict.get("army_name", "The Ashen Banner"), "The Ashen Banner").strip_edges()
	if army_name_clean.is_empty():
		army_name_clean = "The Ashen Banner"

	var recruited_clean: Dictionary = _sanitize_bool_dict(pdict.get("recruited_stars", {}))
	var roster_clean: Dictionary = _sanitize_roster_state(pdict.get("roster_state", {}))

	var form_clean: Array = ["", "", "", "", "", ""]
	var form_v: Variant = pdict.get("party_formation", null)
	if typeof(form_v) == TYPE_ARRAY:
		var form_arr: Array = form_v as Array
		for i in range(mini(GameState.MAX_PARTY_SIZE, form_arr.size())):
			form_clean[i] = _safe_str(form_arr[i], "").strip_edges()
	var has_party_member: bool = false
	for sid_f in form_clean:
		if str(sid_f) != "":
			has_party_member = true
			break
	if not has_party_member and not recruited_clean.is_empty():
		var fill_idx: int = 0
		if recruited_clean.has("kaelen"):
			form_clean[fill_idx] = "kaelen"
			fill_idx += 1
		for sid_r in recruited_clean.keys():
			if fill_idx >= GameState.MAX_PARTY_SIZE:
				break
			var sid_str: String = str(sid_r).strip_edges()
			if sid_str == "" or form_clean.has(sid_str):
				continue
			var sdef_v: Variant = DataRegistry.stars.get(sid_str, {})
			var sdef: Dictionary = sdef_v as Dictionary if typeof(sdef_v) == TYPE_DICTIONARY else {}
			var playable_v: Variant = sdef.get("playable_in_battle", true)
			if typeof(playable_v) == TYPE_BOOL and not (playable_v as bool):
				continue
			form_clean[fill_idx] = sid_str
			fill_idx += 1

	var presets_clean: Array = [[], [], []]
	var raw_presets_v: Variant = pdict.get("formation_presets", null)
	if typeof(raw_presets_v) == TYPE_ARRAY:
		var raw_presets: Array = raw_presets_v as Array
		for p_idx in range(mini(GameState.MAX_FORMATION_PRESETS, raw_presets.size())):
			var slot_v: Variant = raw_presets[p_idx]
			if typeof(slot_v) == TYPE_ARRAY:
				var src_arr: Array = slot_v as Array
				if not src_arr.is_empty():
					var cleaned_slot: Array = ["", "", "", "", "", ""]
					for s_idx in range(mini(GameState.MAX_PARTY_SIZE, src_arr.size())):
						cleaned_slot[s_idx] = _safe_str(src_arr[s_idx], "").strip_edges()
					presets_clean[p_idx] = cleaned_slot

	var inv_clean: Dictionary = {}
	var inv_v: Variant = pdict.get("inventory", null)
	if typeof(inv_v) == TYPE_DICTIONARY:
		var inv_src: Dictionary = inv_v as Dictionary
		for iid_v in inv_src.keys():
			var iid: String = _safe_str(iid_v, "").strip_edges()
			if iid == "":
				continue
			var qty: int = _safe_int(inv_src[iid_v], 0)
			if qty > 0:
				inv_clean[iid] = qty

	# Strict flag hygiene: allow ONLY bool, int, finite float values (coercing known integer keys from JSON float -> int),
	# the validated pinned HUD side-quest ID (sq_tracked_quest_id), persisted Banner & Crown custom deck (card_custom_deck),
	# and legacy temper_* strings (migrated into roster_state when present, or preserved when roster_state is absent).
	var flags_clean: Dictionary = {}
	var flags_v: Variant = pdict.get("flags", null)
	if typeof(flags_v) == TYPE_DICTIONARY:
		var flags_src: Dictionary = flags_v as Dictionary
		for fk_v in flags_src.keys():
			var fk: String = _safe_str(fk_v, "").strip_edges()
			if fk == "":
				continue
			var fv: Variant = flags_src[fk_v]
			var ft: int = typeof(fv)
			if ft == TYPE_BOOL or ft == TYPE_INT:
				flags_clean[fk] = fv
			elif ft == TYPE_FLOAT:
				var ff: float = fv as float
				if not is_nan(ff) and not is_inf(ff):
					if _is_known_int_flag(fk) and absf(ff) <= 9007199254740991.0:
						flags_clean[fk] = int(round(ff))
					elif not fk.begins_with("fish_best_cm_") and is_equal_approx(ff, round(ff)) and absf(ff) <= 9007199254740991.0:
						flags_clean[fk] = int(round(ff))
					else:
						flags_clean[fk] = ff
			elif ft == TYPE_STRING and fk == "sq_tracked_quest_id":
				var qid: String = (fv as String).strip_edges()
				if qid != "" and _is_valid_side_quest_id(qid):
					flags_clean[fk] = qid
			elif ft == TYPE_ARRAY and fk == "card_custom_deck":
				var deck_clean: Array = []
				var raw_deck: Array = fv as Array
				for cid_v in raw_deck:
					var cid: String = _safe_str(cid_v, "").strip_edges()
					if cid != "" and not deck_clean.has(cid):
						deck_clean.append(cid)
						if deck_clean.size() >= 5:
							break
				if not deck_clean.is_empty():
					flags_clean[fk] = deck_clean
			elif ft == TYPE_STRING and fk.begins_with("temper_"):
				var t_sid: String = fk.substr("temper_".length())
				var t_val: String = (fv as String).strip_edges().to_lower()
				if t_sid != "" and t_val in VALID_TEMPER_IDS:
					if roster_clean.has(t_sid):
						var rst: Dictionary = roster_clean[t_sid] as Dictionary
						if _safe_str(rst.get("temper", ""), "") == "":
							rst["temper"] = t_val
					else:
						flags_clean[fk] = t_val

	var diff_clean: String = _safe_str(pdict.get("difficulty", "classic"), "classic").strip_edges().to_lower()
	if not (diff_clean in ["story", "classic", "tactician"]):
		diff_clean = "classic"

	var auto_clean: String = _safe_str(pdict.get("battle_auto_mode", "off"), "off").strip_edges().to_lower()
	if not (auto_clean in VALID_AUTO_MODES):
		auto_clean = "off"

	var text_speed_clean: float = clampf(_safe_float(pdict.get("text_speed", 1.0), 1.0), 0.5, 3.0)

	return {
		"version": _safe_str(pdict.get("version", "1.0"), "1.0"),
		"playtime_seconds": playtime_clean,
		"potch": potch_clean,
		"current_chapter": cur_chapter,
		"current_map": cur_map,
		"player_tile": pt_clean,
		"castle_tier": castle_tier_clean,
		"army_name": army_name_clean,
		"recruited_stars": recruited_clean,
		"roster_state": roster_clean,
		"party_formation": form_clean,
		"formation_presets": presets_clean,
		"inventory": inv_clean,
		"flags": flags_clean,
		"opened_chests": _sanitize_bool_dict(pdict.get("opened_chests", {})),
		"discovered_maps": _sanitize_bool_dict(pdict.get("discovered_maps", {})),
		"defeated_bosses": _sanitize_bool_dict(pdict.get("defeated_bosses", {})),
		"completed_duels": _sanitize_outcome_dict(pdict.get("completed_duels", {})),
		"completed_wars": _sanitize_outcome_dict(pdict.get("completed_wars", {})),
		"cooking_wins": maxi(0, _safe_int(pdict.get("cooking_wins", 0), 0)),
		"dice_winnings": _safe_int(pdict.get("dice_winnings", 0), 0),
		"soren_mercy_defends": maxi(0, _safe_int(pdict.get("soren_mercy_defends", 0), 0)),
		"ending_unlocked": _safe_str(pdict.get("ending_unlocked", ""), "").strip_edges(),
		"difficulty": diff_clean,
		"battle_auto_mode": auto_clean,
		"text_speed": text_speed_clean,
	}


func _is_valid_side_quest_id(qid: String) -> bool:
	if qid == "":
		return false
	if DataRegistry.side_quests.is_empty():
		return true
	for q_v in DataRegistry.side_quests:
		if typeof(q_v) == TYPE_DICTIONARY and str((q_v as Dictionary).get("id", "")) == qid:
			return true
	return false


func _parse_json_dict(raw_txt: String) -> Variant:
	if raw_txt.strip_edges().is_empty():
		return null
	var parser: JSON = JSON.new()
	if parser.parse(raw_txt) != OK:
		return null
	if typeof(parser.data) != TYPE_DICTIONARY:
		return null
	return parser.data as Dictionary


func _slot_path(slot: int) -> String:
	if slot == 0:
		return SAVE_DIR.path_join("autosave.json")
	return SAVE_DIR.path_join("slot_%02d.json" % slot)


func format_playtime_hm(seconds: float) -> String:
	var total_sec: int = maxi(0, int(seconds))
	var hrs: int = int(total_sec / 3600)
	var mins: int = int((total_sec % 3600) / 60)
	return "%02d:%02d" % [hrs, mins]


func format_difficulty_label(diff_code: String) -> String:
	match diff_code.strip_edges().to_lower():
		"story":
			return "Story"
		"tactician":
			return "Tactician"
		_:
			return "Classic"


func _get_active_party_ids_clamped() -> Array:
	var out: Array = []
	var active_ids: Array[String] = GameState.get_active_party_ids()
	for sid in active_ids:
		if out.size() >= MAX_PARTY_PREVIEW:
			break
		var clean_sid: String = sid.strip_edges()
		if clean_sid != "":
			out.append(clean_sid)
	return out


func _extract_party_ids_safe(raw_val: Variant) -> Array:
	var out: Array = []
	if typeof(raw_val) != TYPE_ARRAY:
		return out
	var arr: Array = raw_val as Array
	for item_v in arr:
		if out.size() >= MAX_PARTY_PREVIEW:
			break
		var clean_sid: String = _safe_str(item_v, "").strip_edges()
		if clean_sid != "":
			out.append(clean_sid)
	return out


func _resolve_current_ng_plus_cycle() -> int:
	if GameState.flags.has("ng_plus_cycle"):
		var explicit_cycle: int = _safe_int(GameState.flags.get("ng_plus_cycle", 0), 0)
		if explicit_cycle > 0:
			return explicit_cycle
	var is_ng_plus_run: bool = (
		GameState.has_flag("ng_plus_bonus_applied")
		or (GameState.has_flag("ng_plus_unlocked") and not GameState.has_flag("ng_plus_fresh_run"))
	)
	if not is_ng_plus_run:
		return 0
	if FileAccess.file_exists(NG_PLUS_META_PATH):
		var parsed: Variant = _parse_json_dict(FileAccess.get_file_as_string(NG_PLUS_META_PATH))
		if typeof(parsed) == TYPE_DICTIONARY:
			var meta_dict: Dictionary = parsed as Dictionary
			return maxi(1, _safe_int(meta_dict.get("clear_count", 1), 1))
	return 1


func _normalize_slot_meta(slot: int, pdict: Dictionary) -> Dictionary:
	var meta_v: Variant = pdict.get("meta", {})
	var meta: Dictionary = meta_v as Dictionary if typeof(meta_v) == TYPE_DICTIONARY else {}

	var ch_id: String = _safe_str(pdict.get("current_chapter", ""), "").strip_edges()
	var ch_def_v: Variant = DataRegistry.chapters.get(ch_id, {})
	var ch_def: Dictionary = ch_def_v as Dictionary if typeof(ch_def_v) == TYPE_DICTIONARY else {}
	var fallback_chapter: String = _safe_str(ch_def.get("title", ch_id if ch_id != "" else "Chronicle"), "Chronicle")
	var chapter_title: String = _safe_str(meta.get("chapter_title", fallback_chapter), fallback_chapter)
	if chapter_title.strip_edges().is_empty():
		chapter_title = fallback_chapter

	var map_id: String = _safe_str(pdict.get("current_map", ""), "").strip_edges()
	var map_def_v: Variant = DataRegistry.maps.get(map_id, {})
	var map_def: Dictionary = map_def_v as Dictionary if typeof(map_def_v) == TYPE_DICTIONARY else {}
	var fallback_map: String = _safe_str(map_def.get("name", map_id if map_id != "" else "Orenthia"), "Orenthia")
	var map_name: String = _safe_str(meta.get("map_name", fallback_map), fallback_map)
	if map_name.strip_edges().is_empty():
		map_name = fallback_map

	var stars_count: int = maxi(0, _safe_int(meta.get("stars_count", meta.get("stars", 0)), 0))
	if stars_count == 0 and not meta.has("stars_count") and not meta.has("stars"):
		var rec_v: Variant = pdict.get("recruited_stars", {})
		if typeof(rec_v) == TYPE_DICTIONARY:
			stars_count = (rec_v as Dictionary).size()

	var castle_tier: int = clampi(_safe_int(meta.get("castle_tier", pdict.get("castle_tier", 0)), 0), 0, 4)
	var raw_playtime_v: Variant = meta.get(
		"playtime_seconds",
		meta.get("playtime_sec", pdict.get("playtime_seconds", pdict.get("playtime_sec", 0.0)))
	)
	var playtime_sec: float = maxf(0.0, _safe_float(raw_playtime_v, 0.0))
	var playtime_str: String = _safe_str(meta.get("playtime_str", ""), "")
	if playtime_str.strip_edges().is_empty():
		playtime_str = format_playtime_hm(playtime_sec)

	var diff_code: String = _safe_str(meta.get("difficulty", pdict.get("difficulty", "classic")), "classic").strip_edges().to_lower()
	if not (diff_code in ["story", "classic", "tactician"]):
		diff_code = "classic"
	var diff_label: String = _safe_str(meta.get("difficulty_label", ""), "")
	if not (diff_label in ["Story", "Classic", "Tactician"]):
		diff_label = format_difficulty_label(diff_code)

	var ng_cycle: int = 0
	if meta.has("ng_plus_cycle"):
		ng_cycle = maxi(0, _safe_int(meta.get("ng_plus_cycle", 0), 0))
	else:
		var flags_v: Variant = pdict.get("flags", {})
		if typeof(flags_v) == TYPE_DICTIONARY:
			var fdict: Dictionary = flags_v as Dictionary
			var flag_cycle: int = _safe_int(fdict.get("ng_plus_cycle", 0), 0)
			if fdict.has("ng_plus_cycle") and flag_cycle > 0:
				ng_cycle = flag_cycle
			elif _safe_bool(fdict.get("ng_plus_bonus_applied", false), false) or (
				_safe_bool(fdict.get("ng_plus_unlocked", false), false)
				and not _safe_bool(fdict.get("ng_plus_fresh_run", false), false)
			):
				ng_cycle = 1

	var party_ids: Array = []
	if meta.has("party_ids"):
		party_ids = _extract_party_ids_safe(meta.get("party_ids", []))
	elif pdict.has("party_formation"):
		party_ids = _extract_party_ids_safe(pdict.get("party_formation", []))

	var potch_val: int = maxi(0, _safe_int(meta.get("potch", pdict.get("potch", 0)), 0))

	return {
		"slot": slot,
		"saved_at": _safe_str(meta.get("saved_at", ""), ""),
		"chapter_title": chapter_title,
		"map_name": map_name,
		"stars": stars_count,
		"stars_count": stars_count,
		"castle_tier": castle_tier,
		"playtime_seconds": playtime_sec,
		"playtime_str": playtime_str,
		"potch": potch_val,
		"party_ids": party_ids,
		"difficulty": diff_code,
		"difficulty_label": diff_label,
		"ng_plus_cycle": ng_cycle,
	}


func save_game(slot: int, silent: bool = false) -> bool:
	if not _is_valid_slot(slot):
		return false
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var payload: Dictionary = GameState.serialize()
	var map_meta_v: Variant = DataRegistry.maps.get(GameState.current_map, {})
	var map_meta: Dictionary = map_meta_v as Dictionary if typeof(map_meta_v) == TYPE_DICTIONARY else {}
	var ch_meta_v: Variant = DataRegistry.chapters.get(GameState.current_chapter, {})
	var ch_meta: Dictionary = ch_meta_v as Dictionary if typeof(ch_meta_v) == TYPE_DICTIONARY else {}
	var stars_count: int = GameState.get_star_count()
	var diff_code: String = GameState.difficulty.strip_edges().to_lower()
	if not (diff_code in ["story", "classic", "tactician"]):
		diff_code = "classic"
	var ng_cycle: int = _resolve_current_ng_plus_cycle()
	payload["meta"] = {
		"slot": slot,
		"saved_at": Time.get_datetime_string_from_system(false, true),
		"chapter_title": str(ch_meta.get("title", GameState.current_chapter)),
		"map_name": str(map_meta.get("name", GameState.current_map)),
		"stars": stars_count,
		"stars_count": stars_count,
		"castle_tier": GameState.castle_tier,
		"playtime_seconds": GameState.playtime_seconds,
		"playtime_str": format_playtime_hm(GameState.playtime_seconds),
		"potch": GameState.potch,
		"party_ids": _get_active_party_ids_clamped(),
		"difficulty": diff_code,
		"difficulty_label": format_difficulty_label(diff_code),
		"ng_plus_cycle": ng_cycle,
	}
	var target_path: String = _slot_path(slot)
	var tmp_path: String = target_path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.flush()
	f.close()
	var rename_err: Error = DirAccess.rename_absolute(tmp_path, target_path)
	if rename_err != OK:
		if FileAccess.file_exists(target_path):
			DirAccess.remove_absolute(target_path)
			rename_err = DirAccess.rename_absolute(tmp_path, target_path)
		if rename_err != OK:
			if FileAccess.file_exists(tmp_path):
				DirAccess.remove_absolute(tmp_path)
			return false
	if not silent:
		AudioManager.play_sfx("sfx_save_chime")
	return true


func load_game(slot: int) -> bool:
	if not _is_valid_slot(slot):
		return false
	var path: String = _slot_path(slot)
	if not FileAccess.file_exists(path):
		return false
	var txt: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = _parse_json_dict(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var pdict: Dictionary = parsed as Dictionary
	if not _has_valid_save_state(pdict):
		return false
	var sanitized: Dictionary = _sanitize_save_payload(pdict)
	GameState.deserialize(sanitized)
	return true


func get_slot_summary(slot: int) -> Dictionary:
	if not _is_valid_slot(slot):
		return {}
	var path: String = _slot_path(slot)
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = _parse_json_dict(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var pdict: Dictionary = parsed as Dictionary
	if not _has_valid_save_state(pdict):
		return {}
	return _normalize_slot_meta(slot, pdict)


func list_saves() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for slot: int in range(0, MAX_SLOTS + 1):
		var summary: Dictionary = get_slot_summary(slot)
		if not summary.is_empty():
			result.append(summary)
	return result


func list_save_slots() -> Array[Dictionary]:
	return list_saves()


func has_any_save() -> bool:
	return list_saves().size() > 0


func delete_save(slot: int) -> bool:
	if not _is_valid_slot(slot):
		return false
	var path: String = _slot_path(slot)
	var tmp_path: String = path + ".tmp"
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(tmp_path)
	if FileAccess.file_exists(path):
		return DirAccess.remove_absolute(path) == OK
	return false
