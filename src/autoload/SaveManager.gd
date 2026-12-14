extends Node
## 12-slot + autosave JSON persistence manager for The Ashen Banner.

const SAVE_DIR := "user://saves"
const MAX_SLOTS := 12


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


func save_game(slot: int) -> bool:
	if not _is_valid_slot(slot):
		return false
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var payload: Dictionary = GameState.serialize()
	var map_meta: Dictionary = DataRegistry.maps.get(GameState.current_map, {})
	payload["meta"] = {
		"slot": slot,
		"saved_at": Time.get_datetime_string_from_system(false, true),
		"chapter_title": DataRegistry.chapters.get(GameState.current_chapter, {}).get("title", GameState.current_chapter),
		"map_name": map_meta.get("name", GameState.current_map),
		"stars": GameState.get_star_count(),
		"castle_tier": GameState.castle_tier,
		"playtime_seconds": GameState.playtime_seconds,
		"potch": GameState.potch,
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


func list_saves() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for slot in range(0, MAX_SLOTS + 1):
		var path: String = _slot_path(slot)
		if FileAccess.file_exists(path):
			var parsed: Variant = _parse_json_dict(FileAccess.get_file_as_string(path))
			if typeof(parsed) == TYPE_DICTIONARY:
				var pdict: Dictionary = parsed as Dictionary
				var meta_v: Variant = pdict.get("meta", {"slot": slot})
				if typeof(meta_v) == TYPE_DICTIONARY:
					result.append(meta_v as Dictionary)
				else:
					result.append({"slot": slot})
	return result


func has_any_save() -> bool:
	return list_saves().size() > 0


func delete_save(slot: int) -> bool:
	if not _is_valid_slot(slot):
		return false
	var path: String = _slot_path(slot)
	if FileAccess.file_exists(path):
		return DirAccess.remove_absolute(path) == OK
	return false
