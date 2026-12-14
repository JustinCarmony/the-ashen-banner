class_name DialogueEngine
extends RefCounted
## Branching dialogue runner with speaker portraits, choices, flags, recruitments, and triggers.

var scene_id: String = ""
var scene_data: Dictionary = {}
var lines: Array = []
var index: int = 0
var finished: bool = false
var outcome: Dictionary = {"choices": [], "recruited": [], "flags_set": []}


func _ensure_outcome() -> void:
	if not outcome.has("choices") or typeof(outcome["choices"]) != TYPE_ARRAY:
		outcome["choices"] = []
	if not outcome.has("recruited") or typeof(outcome["recruited"]) != TYPE_ARRAY:
		outcome["recruited"] = []
	if not outcome.has("flags_set") or typeof(outcome["flags_set"]) != TYPE_ARRAY:
		outcome["flags_set"] = []


func start_scene(p_scene_id: String) -> bool:
	scene_id = p_scene_id
	lines = []
	index = 0
	outcome = {"choices": [], "recruited": [], "flags_set": []}
	var raw_scene: Variant = DataRegistry.dialogues.get(p_scene_id, null)
	if typeof(raw_scene) != TYPE_DICTIONARY:
		scene_data = {}
		finished = true
		return false
	scene_data = raw_scene as Dictionary
	if scene_data.is_empty():
		finished = true
		return false
	var raw_lines: Variant = scene_data.get("lines", [])
	if typeof(raw_lines) == TYPE_ARRAY:
		lines = raw_lines as Array
	else:
		lines = []
	finished = lines.is_empty()
	return true


func get_current_line() -> Dictionary:
	if finished or index < 0 or index >= lines.size():
		return {}
	var entry: Variant = lines[index]
	if typeof(entry) != TYPE_DICTIONARY:
		return {}
	return entry as Dictionary


func advance(choice_index: int = -1) -> Dictionary:
	if finished:
		return {}
	if lines.is_empty() or index < 0 or index >= lines.size():
		finished = true
		return {}
	_ensure_outcome()
	var cur: Dictionary = get_current_line()
	_apply_line_effects(cur)

	var raw_choices: Variant = cur.get("choices", [])
	var choices: Array = raw_choices as Array if typeof(raw_choices) == TYPE_ARRAY else []
	if choices.size() > 0 and choice_index >= 0 and choice_index < choices.size():
		var ch_v: Variant = choices[choice_index]
		if typeof(ch_v) == TYPE_DICTIONARY:
			var ch: Dictionary = ch_v as Dictionary
			var ch_arr: Array = outcome["choices"] as Array
			ch_arr.append(str(ch.get("text", "")))
			_apply_line_effects(ch)
			if ch.has("jump_to") and ch["jump_to"] != null:
				var jump_label: String = str(ch["jump_to"])
				if jump_label != "":
					var target_idx: int = _find_label_index(jump_label)
					if target_idx >= 0:
						index = target_idx
						return get_current_line()

	index += 1
	while index < lines.size():
		var nxt_v: Variant = lines[index]
		if typeof(nxt_v) != TYPE_DICTIONARY:
			index += 1
			continue
		var nxt: Dictionary = nxt_v as Dictionary
		var req: Variant = nxt.get("require_flag", null)
		if req != null and str(req) != "" and not GameState.has_flag(str(req)):
			index += 1
			continue
		break

	if index >= lines.size():
		finished = true
		_apply_scene_completion_effects()
		return {}
	return get_current_line()


func _apply_line_effects(node: Dictionary) -> void:
	_ensure_outcome()
	var raw_flags: Variant = node.get("set_flags", [])
	if typeof(raw_flags) == TYPE_ARRAY:
		for fl in (raw_flags as Array):
			var fl_s: String = str(fl)
			if fl_s != "":
				GameState.set_flag(fl_s, true)
				(outcome["flags_set"] as Array).append(fl_s)
	if node.has("set_flag") and node["set_flag"] != null and str(node["set_flag"]) != "":
		var sf_s: String = str(node["set_flag"])
		GameState.set_flag(sf_s, true)
		(outcome["flags_set"] as Array).append(sf_s)
	if node.has("recruit_star") and node["recruit_star"] != null and str(node["recruit_star"]) != "":
		var sid: String = str(node["recruit_star"])
		if GameState.recruit_star(sid, true):
			(outcome["recruited"] as Array).append(sid)
	if node.has("give_item") and node["give_item"] != null and str(node["give_item"]) != "":
		GameState.add_item(str(node["give_item"]), int(node.get("give_qty", 1)))
	if node.has("give_potch"):
		GameState.add_potch(int(node["give_potch"]))


func _apply_scene_completion_effects() -> void:
	_ensure_outcome()
	var comp_flags: Variant = scene_data.get("on_complete_flags", [])
	if typeof(comp_flags) == TYPE_ARRAY:
		for fl in (comp_flags as Array):
			var fl_s: String = str(fl)
			if fl_s != "":
				GameState.set_flag(fl_s, true)
	var comp_rec: Variant = scene_data.get("on_complete_recruit", [])
	if typeof(comp_rec) == TYPE_ARRAY:
		for sid in (comp_rec as Array):
			var sid_s: String = str(sid)
			if sid_s != "" and GameState.recruit_star(sid_s, true):
				(outcome["recruited"] as Array).append(sid_s)
	if scene_data.has("trigger_duel"):
		outcome["trigger_duel"] = str(scene_data["trigger_duel"])
	if scene_data.has("trigger_war"):
		outcome["trigger_war"] = str(scene_data["trigger_war"])
	if scene_data.has("trigger_boss"):
		outcome["trigger_boss"] = str(scene_data["trigger_boss"])
	if scene_data.has("trigger_raid"):
		outcome["trigger_raid"] = scene_data["trigger_raid"]
	if scene_data.has("advance_chapter") and bool(scene_data["advance_chapter"]):
		outcome["next_chapter"] = QuestGraphEngine.complete_current_chapter()


func _find_label_index(label: String) -> int:
	if label == "":
		return -1
	for i in range(lines.size()):
		var entry: Variant = lines[i]
		if typeof(entry) == TYPE_DICTIONARY and str((entry as Dictionary).get("label", "")) == label:
			return i
	return -1
