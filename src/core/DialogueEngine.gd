class_name DialogueEngine
extends RefCounted
## Branching dialogue runner with speaker portraits, choices, flags, recruitments, and triggers.

var scene_id: String = ""
var scene_data: Dictionary = {}
var lines: Array = []
var index: int = 0
var finished: bool = false
var outcome: Dictionary = {}


func start_scene(p_scene_id: String) -> bool:
	scene_id = p_scene_id
	scene_data = DataRegistry.dialogues.get(p_scene_id, {})
	if scene_data.is_empty():
		finished = true
		return false
	lines = scene_data.get("lines", [])
	index = 0
	finished = lines.is_empty()
	outcome = {"choices": [], "recruited": [], "flags_set": []}
	return true


func get_current_line() -> Dictionary:
	if finished or index < 0 or index >= lines.size():
		return {}
	return lines[index]


func advance(choice_index: int = -1) -> Dictionary:
	if finished:
		return {}
	var cur := get_current_line()
	_apply_line_effects(cur)

	var choices: Array = cur.get("choices", [])
	if choices.size() > 0 and choice_index >= 0 and choice_index < choices.size():
		var ch: Dictionary = choices[choice_index]
		outcome["choices"].append(ch.get("text", ""))
		_apply_line_effects(ch)
		if ch.has("jump_to"):
			var target_idx := _find_label_index(str(ch["jump_to"]))
			if target_idx >= 0:
				index = target_idx
				return get_current_line()

	index += 1
	while index < lines.size():
		var nxt: Dictionary = lines[index]
		var req = nxt.get("require_flag", null)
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
	for fl in node.get("set_flags", []):
		GameState.set_flag(str(fl), true)
		outcome["flags_set"].append(str(fl))
	if node.has("set_flag") and str(node["set_flag"]) != "":
		GameState.set_flag(str(node["set_flag"]), true)
		outcome["flags_set"].append(str(node["set_flag"]))
	if node.has("recruit_star") and str(node["recruit_star"]) != "":
		var sid := str(node["recruit_star"])
		if GameState.recruit_star(sid, true):
			outcome["recruited"].append(sid)
	if node.has("give_item") and str(node["give_item"]) != "":
		GameState.add_item(str(node["give_item"]), int(node.get("give_qty", 1)))
	if node.has("give_potch"):
		GameState.add_potch(int(node["give_potch"]))


func _apply_scene_completion_effects() -> void:
	for fl in scene_data.get("on_complete_flags", []):
		GameState.set_flag(str(fl), true)
	for sid in scene_data.get("on_complete_recruit", []):
		if GameState.recruit_star(str(sid), true):
			outcome["recruited"].append(str(sid))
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
	for i in range(lines.size()):
		if str(lines[i].get("label", "")) == label:
			return i
	return -1
