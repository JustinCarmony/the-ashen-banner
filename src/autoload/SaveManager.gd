extends Node
## 12-slot + autosave JSON persistence manager for The Ashen Banner.

const SAVE_DIR: String = "user://saves"
const MAX_SLOTS: int = 12
const NG_PLUS_META_PATH: String = "user://ng_plus_meta.json"
const MAX_PARTY_PREVIEW: int = 6


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)


func _is_valid_slot(slot: int) -> bool:
	return slot >= 0 and slot <= MAX_SLOTS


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
		var clean_sid: String = str(item_v).strip_edges()
		if clean_sid != "":
			out.append(clean_sid)
	return out


func _resolve_current_ng_plus_cycle() -> int:
	if GameState.flags.has("ng_plus_cycle"):
		var explicit_cycle: int = int(GameState.flags.get("ng_plus_cycle", 0))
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
			return maxi(1, int(meta_dict.get("clear_count", 1)))
	return 1


func _normalize_slot_meta(slot: int, pdict: Dictionary) -> Dictionary:
	var meta_v: Variant = pdict.get("meta", {})
	var meta: Dictionary = meta_v as Dictionary if typeof(meta_v) == TYPE_DICTIONARY else {}

	var ch_id: String = str(pdict.get("current_chapter", ""))
	var ch_def_v: Variant = DataRegistry.chapters.get(ch_id, {})
	var ch_def: Dictionary = ch_def_v as Dictionary if typeof(ch_def_v) == TYPE_DICTIONARY else {}
	var fallback_chapter: String = str(ch_def.get("title", ch_id if ch_id != "" else "Chronicle"))
	var chapter_title: String = str(meta.get("chapter_title", fallback_chapter))
	if chapter_title.strip_edges().is_empty():
		chapter_title = fallback_chapter

	var map_id: String = str(pdict.get("current_map", ""))
	var map_def_v: Variant = DataRegistry.maps.get(map_id, {})
	var map_def: Dictionary = map_def_v as Dictionary if typeof(map_def_v) == TYPE_DICTIONARY else {}
	var fallback_map: String = str(map_def.get("name", map_id if map_id != "" else "Orenthia"))
	var map_name: String = str(meta.get("map_name", fallback_map))
	if map_name.strip_edges().is_empty():
		map_name = fallback_map

	var stars_count: int = int(meta.get("stars_count", meta.get("stars", 0)))
	if stars_count == 0 and not meta.has("stars_count") and not meta.has("stars"):
		var rec_v: Variant = pdict.get("recruited_stars", {})
		if typeof(rec_v) == TYPE_DICTIONARY:
			stars_count = (rec_v as Dictionary).size()

	var castle_tier: int = int(meta.get("castle_tier", pdict.get("castle_tier", 0)))
	var playtime_sec: float = float(meta.get("playtime_seconds", pdict.get("playtime_seconds", 0.0)))
	var playtime_str: String = str(meta.get("playtime_str", ""))
	if playtime_str.strip_edges().is_empty():
		playtime_str = format_playtime_hm(playtime_sec)

	var diff_code: String = str(meta.get("difficulty", pdict.get("difficulty", "classic"))).strip_edges().to_lower()
	if not (diff_code in ["story", "classic", "tactician"]):
		diff_code = "classic"
	var diff_label: String = str(meta.get("difficulty_label", ""))
	if not (diff_label in ["Story", "Classic", "Tactician"]):
		diff_label = format_difficulty_label(diff_code)

	var ng_cycle: int = 0
	if meta.has("ng_plus_cycle"):
		ng_cycle = maxi(0, int(meta.get("ng_plus_cycle", 0)))
	else:
		var flags_v: Variant = pdict.get("flags", {})
		if typeof(flags_v) == TYPE_DICTIONARY:
			var fdict: Dictionary = flags_v as Dictionary
			if fdict.has("ng_plus_cycle") and int(fdict.get("ng_plus_cycle", 0)) > 0:
				ng_cycle = int(fdict.get("ng_plus_cycle", 0))
			elif bool(fdict.get("ng_plus_bonus_applied", false)) or (bool(fdict.get("ng_plus_unlocked", false)) and not bool(fdict.get("ng_plus_fresh_run", false))):
				ng_cycle = 1

	var party_ids: Array = []
	if meta.has("party_ids"):
		party_ids = _extract_party_ids_safe(meta.get("party_ids", []))

	return {
		"slot": slot,
		"saved_at": str(meta.get("saved_at", "")),
		"chapter_title": chapter_title,
		"map_name": map_name,
		"stars": stars_count,
		"stars_count": stars_count,
		"castle_tier": castle_tier,
		"playtime_seconds": playtime_sec,
		"playtime_str": playtime_str,
		"potch": int(meta.get("potch", pdict.get("potch", 0))),
		"party_ids": party_ids,
		"difficulty": diff_code,
		"difficulty_label": diff_label,
		"ng_plus_cycle": ng_cycle,
	}


func save_game(slot: int) -> bool:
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
	var f: FileAccess = FileAccess.open(_slot_path(slot), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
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
	GameState.deserialize(parsed as Dictionary)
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
	return _normalize_slot_meta(slot, parsed as Dictionary)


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
	if FileAccess.file_exists(path):
		return DirAccess.remove_absolute(path) == OK
	return false
