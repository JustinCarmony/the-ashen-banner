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


const FLAG_REQUIREMENT_LABELS: Dictionary = {
	"flag_fortress_claimed": "Claim Fortress Alabaster",
	"flag_red_lantern_escape": "Complete Red Lantern Escape",
	"flag_border_skirmish": "Complete Border Skirmish",
	"flag_sunhaven_arrival": "Reach Sunhaven Port",
	"flag_corsair_treaty": "Complete Corsair Treaty",
	"flag_senate_fracture": "Complete Senate Fracture",
	"flag_emerald_bridge_open": "Open Emerald Bridge",
	"flag_abbey_cured": "Cure Highspire Abbey",
	"flag_brassgate_allied": "Ally with Brassgate",
	"flag_cinderpeak_freed": "Liberate Cinderpeak",
	"flag_frostwatch_pact": "Complete Frostwatch Pact",
	"flag_iron_pass_breached": "Breach Iron Pass",
}


static func _has_story_flag_or_progress(flag_name: String, cur_act: int) -> bool:
	if GameState.has_flag(flag_name):
		return true
	if LEGACY_FLAG_MIN_ACT.has(flag_name) and cur_act >= int(LEGACY_FLAG_MIN_ACT[flag_name]):
		return true
	return false


static func _format_flag_requirement(flag_name: String) -> String:
	if FLAG_REQUIREMENT_LABELS.has(flag_name):
		return str(FLAG_REQUIREMENT_LABELS[flag_name])
	var clean: String = flag_name.trim_prefix("flag_").replace("_", " ").strip_edges()
	if clean == "":
		return ""
	return "Complete %s" % clean.capitalize()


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
	var req_min_stars: int = int(node.get("requires_min_stars", 0))
	if req_min_stars > 0 and GameState.get_star_count() < req_min_stars:
		return false
	for req_s in node.get("requires_stars", []):
		if not GameState.recruited_stars.has(str(req_s)):
			return false
	var req_flag: Variant = node.get("requires_flag", null)
	if req_flag != null and str(req_flag) != "" and not _has_story_flag_or_progress(str(req_flag), cur_act):
		return false
	var req_item: Variant = node.get("requires_item", null)
	if req_item != null and str(req_item) != "" and not GameState.has_item(str(req_item)):
		return false
	return true


static func describe_missing_star_requirements(star_id: String) -> String:
	if GameState.recruited_stars.has(star_id):
		return ""
	var node_v: Variant = DataRegistry.star_recruitment.get(star_id, {})
	if typeof(node_v) != TYPE_DICTIONARY:
		return ""
	var node: Dictionary = node_v as Dictionary
	if node.is_empty():
		return ""
	var parts: Array[String] = []
	var cur_act: int = int(get_current_chapter_data().get("act", 0))
	var req_act: int = int(node.get("available_act", 0))
	if cur_act < req_act:
		parts.append("Act %d+" % req_act)
	var req_tier: int = int(node.get("requires_castle_tier", 0))
	if GameState.castle_tier < req_tier:
		parts.append("Fortress Tier %d" % req_tier)
	var req_min_stars: int = int(node.get("requires_min_stars", 0))
	if req_min_stars > 0 and GameState.get_star_count() < req_min_stars:
		parts.append("%d+ Stars" % req_min_stars)
	var req_stars_v: Variant = node.get("requires_stars", [])
	if typeof(req_stars_v) == TYPE_ARRAY:
		for req_s in req_stars_v as Array:
			var req_sid: String = str(req_s)
			if req_sid != "" and not GameState.recruited_stars.has(req_sid):
				var sdef_v: Variant = DataRegistry.stars.get(req_sid, {})
				var star_name: String = req_sid.capitalize()
				if typeof(sdef_v) == TYPE_DICTIONARY:
					star_name = str((sdef_v as Dictionary).get("name", star_name))
				parts.append("Recruit %s" % star_name)
	var req_item_v: Variant = node.get("requires_item", null)
	if req_item_v != null:
		var req_item: String = str(req_item_v)
		if req_item != "" and not GameState.has_item(req_item):
			var idef_v: Variant = DataRegistry.items.get(req_item, {})
			var item_name: String = req_item.replace("_", " ").capitalize()
			if typeof(idef_v) == TYPE_DICTIONARY:
				item_name = str((idef_v as Dictionary).get("name", item_name))
			parts.append("Bring %s" % item_name)
	var req_flag_v: Variant = node.get("requires_flag", null)
	if req_flag_v != null:
		var req_flag: String = str(req_flag_v)
		if req_flag != "" and not _has_story_flag_or_progress(req_flag, cur_act):
			var flag_desc: String = _format_flag_requirement(req_flag)
			if flag_desc != "":
				parts.append(flag_desc)
	if parts.is_empty():
		return ""
	return "Needs: " + " • ".join(parts)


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
