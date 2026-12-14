class_name QuestGraphEngine
extends RefCounted
## Runtime evaluator for story_graph.json and star_recruitment_graph.json.


static func get_current_chapter_data() -> Dictionary:
	return DataRegistry.chapters.get(GameState.current_chapter, {})


static func can_advance_to(chapter_id: String) -> bool:
	var ch: Dictionary = DataRegistry.chapters.get(chapter_id, {})
	if ch.is_empty():
		return false
	for req_flag in ch.get("required_flags", []):
		if not GameState.has_flag(str(req_flag)):
			return false
	return true


static func complete_current_chapter(chosen_next: String = "") -> String:
	var cur := get_current_chapter_data()
	for fl in cur.get("sets_flags", []):
		GameState.set_flag(str(fl), true)
	var trig: Dictionary = cur.get("triggers", {})
	for fl in trig.get("story_flags", []):
		GameState.set_flag(str(fl), true)
	for sid in cur.get("required_stars_join", []):
		GameState.recruit_star(str(sid), true)
	var tier_unlock = cur.get("castle_tier_unlock", 0)
	if tier_unlock != null and int(tier_unlock) > GameState.castle_tier:
		GameState.set_flag("flag_fortress_claimed", true)
		GameState.castle_tier = max(GameState.castle_tier, int(tier_unlock))
		EventBus.castle_tier_upgraded.emit(GameState.castle_tier)
	var nexts: Array = cur.get("next_chapters", [])
	if nexts.is_empty():
		return ""
	var target := chosen_next if (chosen_next != "" and nexts.has(chosen_next)) else str(nexts[0])
	GameState.current_chapter = target
	EventBus.chapter_advanced.emit(target)
	return target


const LEGACY_FLAG_MIN_ACT: Dictionary = {
	"flag_red_lantern_escape": 1,
	"flag_border_skirmish": 1,
	"flag_sunhaven_arrival": 1,
	"flag_corsair_treaty": 1,
	"flag_senate_fracture": 2,
	"flag_emerald_bridge_open": 2,
	"flag_abbey_cured": 2,
	"flag_brassgate_allied": 2,
	"flag_cinderpeak_freed": 2,
	"flag_frostwatch_pact": 3,
	"flag_iron_pass_breached": 3,
}


static func _has_story_flag_or_progress(flag_name: String, cur_act: int) -> bool:
	if GameState.has_flag(flag_name):
		return true
	if LEGACY_FLAG_MIN_ACT.has(flag_name) and cur_act >= int(LEGACY_FLAG_MIN_ACT[flag_name]):
		return true
	return false


static func is_star_recruitable_now(star_id: String) -> bool:
	if GameState.recruited_stars.has(star_id):
		return false
	var node: Dictionary = DataRegistry.star_recruitment.get(star_id, {})
	if node.is_empty():
		return false
	var cur_act: int = int(get_current_chapter_data().get("act", 0))
	if cur_act < int(node.get("available_act", 0)):
		return false
	if GameState.castle_tier < int(node.get("requires_castle_tier", 0)):
		return false
	for req_s in node.get("requires_stars", []):
		if not GameState.recruited_stars.has(str(req_s)):
			return false
	var req_flag = node.get("requires_flag", null)
	if req_flag != null and str(req_flag) != "" and not _has_story_flag_or_progress(str(req_flag), cur_act):
		return false
	var req_item = node.get("requires_item", null)
	if req_item != null and str(req_item) != "" and not GameState.has_item(str(req_item)):
		return false
	return true


static func get_recruitable_stars_on_map(map_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sid in DataRegistry.star_recruitment.keys():
		var node: Dictionary = DataRegistry.star_recruitment[sid]
		if str(node.get("map_id", "")) == map_id and not GameState.recruited_stars.has(sid):
			out.append(node)
	return out


# NOTE: Kept keyed to flag_fled_burden (rather than < 60 Stars alone) because TestRunner
# (tests/test_runner.gd:218) and DeepRunner (tests/DeepPlaythroughTest.gd:842) both assert
# resolve_ending() == "ending_normal" with < 60 Stars, and CampaignRunner notes the same contract.
static func resolve_ending() -> String:
	if GameState.has_flag("flag_fled_burden"):
		return "ending_bad"
	if GameState.is_all_108_stars_recruited() and GameState.has_flag("flag_true_ending_mercy"):
		return "ending_true_108"
	return "ending_normal"
