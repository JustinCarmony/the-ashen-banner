extends Node
## High-level scene transition controller with fade overlays for The Ashen Banner.

var current_scene_name: String = "title"
var pending_context: Dictionary = {}
var _overlay_layer: CanvasLayer
var _fade_rect: ColorRect
var _transitioning: bool = false


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		_overlay_layer = CanvasLayer.new()
		_overlay_layer.layer = 100
		_fade_rect = ColorRect.new()
		_fade_rect.color = Color(0.04, 0.03, 0.06, 0.0)
		_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_overlay_layer.add_child(_fade_rect)
		add_child(_overlay_layer)


func goto_title() -> void:
	_transition("res://src/ui/TitleScene.tscn", "title", {})


func goto_map(map_id: String, spawn_id: String = "default") -> void:
	if _transitioning:
		return
	GameState.current_map = map_id
	GameState.discovered_maps[map_id] = true
	_transition("res://src/world/MapScene.tscn", "map", {"map_id": map_id, "spawn_id": spawn_id})


func goto_battle(encounter_data: Dictionary) -> void:
	_transition("res://src/battle/BattleScene.tscn", "battle", encounter_data)


func goto_raid_battle(raid_data: Dictionary) -> void:
	_transition("res://src/battle/RaidBattleScene.tscn", "raid", raid_data)


func goto_duel(duel_id: String, return_map: String = "", extra_ctx: Dictionary = {}) -> void:
	var ctx: Dictionary = {"duel_id": duel_id, "return_map": return_map}
	for k in extra_ctx.keys():
		ctx[k] = extra_ctx[k]
	_transition("res://src/battle/DuelScene.tscn", "duel", ctx)


func goto_war_battle(war_id: String, return_map: String = "", extra_ctx: Dictionary = {}) -> void:
	var ctx: Dictionary = {"war_id": war_id, "return_map": return_map}
	for k in extra_ctx.keys():
		ctx[k] = extra_ctx[k]
	_transition("res://src/battle/ArmyBattleScene.tscn", "war", ctx)


func goto_epilogue(ending_id: String) -> void:
	if _transitioning:
		return
	GameState.ending_unlocked = ending_id
	_transition("res://src/ui/EpilogueScene.tscn", "epilogue", {"ending_id": ending_id})


func _transition(scene_path: String, label: String, ctx: Dictionary) -> void:
	if _transitioning:
		return
	_transitioning = true
	pending_context = ctx
	current_scene_name = label
	if DisplayServer.get_name() == "headless" or _fade_rect == null or not is_instance_valid(_fade_rect):
		_transitioning = false
		get_tree().change_scene_to_file(scene_path)
		return
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw: Tween = create_tween()
	tw.tween_property(_fade_rect, "color:a", 1.0, 0.22)
	tw.tween_callback(func() -> void:
		get_tree().change_scene_to_file(scene_path)
	)
	tw.tween_property(_fade_rect, "color:a", 0.0, 0.25)
	tw.tween_callback(func() -> void:
		if _fade_rect != null and is_instance_valid(_fade_rect):
			_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_transitioning = false
	)
