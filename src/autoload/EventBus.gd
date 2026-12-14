extends Node
## Global decoupled signal hub for The Ashen Banner.

signal story_flag_changed(flag_name: String, value: Variant)
signal chapter_advanced(chapter_id: String)
signal star_recruited(star_id: String, total_recruited: int)
signal castle_tier_upgraded(new_tier: int)
signal party_changed()
signal inventory_changed()
signal potch_changed(new_amount: int)
signal map_change_requested(target_map: String, spawn_id: String)
signal dialogue_requested(scene_id: String, context: Dictionary)
signal dialogue_finished(scene_id: String, outcome: Dictionary)
signal battle_requested(encounter_data: Dictionary)
signal battle_finished(result: Dictionary)
signal raid_battle_requested(raid_data: Dictionary)
signal raid_battle_finished(result: Dictionary)
signal duel_requested(duel_id: String)
signal duel_finished(duel_id: String, result: Dictionary)
signal war_battle_requested(war_id: String)
signal war_battle_finished(war_id: String, result: Dictionary)
signal shop_requested(shop_id: String)
signal minigame_requested(minigame_id: String, context: Dictionary)
signal notification_banner(title: String, subtitle: String, icon_type: String)
signal ending_triggered(ending_id: String)


func _ready() -> void:
	GamepadBinder.bind_defaults()
