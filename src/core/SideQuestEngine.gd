class_name SideQuestEngine
extends RefCounted
## Runtime Side Quest Engine for all 24 regional side quests in res://data/quests/side_quests.json.

const DONE_FLAG_PREFIX: String = "sq_done_"
const TRACKED_QUEST_FLAG: String = "sq_tracked_quest_id"


static func get_current_act() -> int:
	var ch: Dictionary = QuestGraphEngine.get_current_chapter_data()
	return int(ch.get("act", 0))


static func get_all_quests() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for q_v in DataRegistry.side_quests:
		if typeof(q_v) == TYPE_DICTIONARY:
			var q: Dictionary = q_v
			out.append(q)
	return out


static func get_quest(quest_id: String) -> Dictionary:
	for q_v in DataRegistry.side_quests:
		if typeof(q_v) == TYPE_DICTIONARY:
			var q: Dictionary = q_v
			if str(q.get("id", "")) == quest_id:
				return q
	return {}


static func get_regions() -> Array[String]:
	var out: Array[String] = []
	for q_v in DataRegistry.side_quests:
		if typeof(q_v) == TYPE_DICTIONARY:
			var q: Dictionary = q_v
			var reg: String = str(q.get("region", ""))
			if reg != "" and not out.has(reg):
				out.append(reg)
	return out


static func get_quest_status(quest_id: String) -> String:
	var q: Dictionary = get_quest(quest_id)
	if q.is_empty():
		return "locked"
	if GameState.has_flag(DONE_FLAG_PREFIX + quest_id):
		return "completed"
	var stages: Array = q.get("stages", [])
	var done_count: int = 0
	for st_v in stages:
		if typeof(st_v) == TYPE_DICTIONARY:
			var st: Dictionary = st_v
			var fl: String = str(st.get("flag", ""))
			if fl != "" and GameState.has_flag(fl):
				done_count += 1
	if stages.size() > 0 and done_count >= stages.size():
		return "completed"
	if done_count > 0:
		return "in_progress"
	var avail_act: int = int(q.get("available_act", 1))
	if get_current_act() < avail_act:
		return "locked"
	return "available"


static func get_available_quests() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cur_act: int = get_current_act()
	for q_v in DataRegistry.side_quests:
		if typeof(q_v) != TYPE_DICTIONARY:
			continue
		var q: Dictionary = q_v
		var qid: String = str(q.get("id", ""))
		if qid == "":
			continue
		var avail_act: int = int(q.get("available_act", 1))
		if cur_act >= avail_act and get_quest_status(qid) != "completed":
			out.append(q)
	return out


static func get_current_stage(quest_id: String) -> Dictionary:
	var q: Dictionary = get_quest(quest_id)
	if q.is_empty():
		return {}
	if GameState.has_flag(DONE_FLAG_PREFIX + quest_id):
		return {}
	var stages: Array = q.get("stages", [])
	var total: int = stages.size()
	for i in range(total):
		var st_v: Variant = stages[i]
		if typeof(st_v) != TYPE_DICTIONARY:
			continue
		var st: Dictionary = st_v
		var fl: String = str(st.get("flag", ""))
		if fl == "" or not GameState.has_flag(fl):
			var out: Dictionary = st.duplicate(true)
			out["stage_index"] = i
			out["total_stages"] = total
			return out
	return {}


static func get_stage_progress(quest_id: String) -> Dictionary:
	var q: Dictionary = get_quest(quest_id)
	if q.is_empty():
		return {"completed": 0, "total": 0}
	var stages: Array = q.get("stages", [])
	var total: int = stages.size()
	if GameState.has_flag(DONE_FLAG_PREFIX + quest_id):
		return {"completed": total, "total": total}
	var done_count: int = 0
	for st_v in stages:
		if typeof(st_v) == TYPE_DICTIONARY:
			var st: Dictionary = st_v
			var fl: String = str(st.get("flag", ""))
			if fl != "" and GameState.has_flag(fl):
				done_count += 1
	return {"completed": done_count, "total": total}


static func get_tracked_quest_id() -> String:
	var raw: Variant = GameState.flags.get(TRACKED_QUEST_FLAG, "")
	if raw == null:
		return ""
	var tid: String = str(raw)
	if tid == "":
		return ""
	var status: String = get_quest_status(tid)
	if get_quest(tid).is_empty() or (status != "available" and status != "in_progress"):
		return ""
	return tid


static func set_tracked_quest_id(quest_id: String) -> void:
	if quest_id == "":
		GameState.flags.erase(TRACKED_QUEST_FLAG)
		EventBus.story_flag_changed.emit(TRACKED_QUEST_FLAG, "")
		return
	if get_quest(quest_id).is_empty():
		return
	var status: String = get_quest_status(quest_id)
	if status != "available" and status != "in_progress":
		return
	GameState.set_flag(TRACKED_QUEST_FLAG, quest_id)


static func advance_stage(quest_id: String) -> Dictionary:
	var q: Dictionary = get_quest(quest_id)
	if q.is_empty():
		return {"ok": false, "reason": "not_found", "quest_id": quest_id}
	var prev_status: String = get_quest_status(quest_id)
	if prev_status == "completed":
		return {"ok": false, "reason": "already_completed", "quest_id": quest_id}
	if prev_status == "locked":
		return {"ok": false, "reason": "locked", "quest_id": quest_id}
	var stage: Dictionary = get_current_stage(quest_id)
	if stage.is_empty():
		return {"ok": false, "reason": "no_remaining_stage", "quest_id": quest_id}

	var was_newly_started: bool = (prev_status == "available")
	var completed_stage_idx: int = int(stage.get("stage_index", 0))
	var total_stages: int = maxi(1, int(stage.get("total_stages", 1)))
	var giver_id: String = str(q.get("giver_star_id", ""))
	var region_name: String = str(q.get("region", ""))

	var stage_flag: String = str(stage.get("flag", ""))
	if stage_flag != "":
		GameState.set_flag(stage_flag, true)

	var title: String = str(q.get("title", quest_id))
	var next_stage: Dictionary = get_current_stage(quest_id)

	if next_stage.is_empty():
		GameState.set_flag(DONE_FLAG_PREFIX + quest_id, true)
		if str(GameState.flags.get(TRACKED_QUEST_FLAG, "")) == quest_id:
			GameState.flags.erase(TRACKED_QUEST_FLAG)
			EventBus.story_flag_changed.emit(TRACKED_QUEST_FLAG, "")

		var reward_potch: int = int(q.get("reward_potch", 0))
		if reward_potch > 0:
			GameState.add_potch(reward_potch)

		var granted_items: Array[String] = []
		var item_names: Array[String] = []
		var reward_items_raw: Array = q.get("reward_items", [])
		for iid_v in reward_items_raw:
			var iid: String = str(iid_v)
			if iid == "":
				continue
			GameState.add_item(iid, 1)
			granted_items.append(iid)
			var it_def: Dictionary = DataRegistry.items.get(iid, {})
			if it_def.is_empty() and DataRegistry.runes.has(iid):
				it_def = DataRegistry.runes.get(iid, {})
			item_names.append(str(it_def.get("name", iid)))

		var reward_star_raw: Variant = q.get("reward_star_id", null)
		var reward_star_id: String = "" if reward_star_raw == null else str(reward_star_raw)
		var star_recruited_now: bool = false
		var star_name: String = ""
		if reward_star_id != "" and DataRegistry.stars.has(reward_star_id):
			var sdef: Dictionary = DataRegistry.stars[reward_star_id]
			star_name = str(sdef.get("name", reward_star_id))
			if not GameState.recruited_stars.has(reward_star_id):
				star_recruited_now = GameState.recruit_star(reward_star_id, true)

		var reward_parts: Array[String] = []
		if reward_potch > 0:
			reward_parts.append("+%d Potch" % reward_potch)
		if not item_names.is_empty():
			reward_parts.append(", ".join(item_names))
		if star_recruited_now:
			reward_parts.append("★ %s Joined!" % star_name)

		var banner_sub: String = "  •  ".join(reward_parts) if not reward_parts.is_empty() else "Side quest chronicle completed!"
		EventBus.notification_banner.emit("Side Quest Complete: %s!" % title, banner_sub, "quest_complete")

		return {
			"ok": true,
			"quest_id": quest_id,
			"title": title,
			"region": region_name,
			"giver_star_id": giver_id,
			"summary": str(q.get("summary", "")),
			"completed_stage": stage,
			"stage_index": completed_stage_idx,
			"stage_number": completed_stage_idx + 1,
			"total_stages": total_stages,
			"quest_completed": true,
			"auto_tracked": false,
			"next_stage": {},
			"next_map_id": "",
			"next_map_name": "",
			"reward_potch": reward_potch,
			"reward_items": granted_items,
			"reward_item_names": item_names,
			"reward_star_id": reward_star_id,
			"reward_star_name": star_name,
			"star_recruited": star_recruited_now,
			"lore_epilogue": str(q.get("lore_epilogue", "")),
		}

	var auto_tracked: bool = false
	if was_newly_started and get_tracked_quest_id() == "":
		set_tracked_quest_id(quest_id)
		auto_tracked = true

	var prog: Dictionary = get_stage_progress(quest_id)
	var next_map_id: String = str(next_stage.get("map_id", ""))
	var next_map_meta: Dictionary = DataRegistry.maps.get(next_map_id, {})
	var next_map_name: String = str(next_map_meta.get("name", next_map_id))
	var next_obj: String = str(next_stage.get("objective", ""))
	var short_obj: String = next_obj if next_obj.length() <= 92 else (next_obj.substr(0, 89) + "...")
	EventBus.notification_banner.emit(
		"Side Quest Updated: %s (%d/%d)" % [title, int(prog.get("completed", 0)), int(prog.get("total", 1))],
		"Next [%s]: %s" % [next_map_name, short_obj],
		"quest_stage"
	)

	return {
		"ok": true,
		"quest_id": quest_id,
		"title": title,
		"region": region_name,
		"giver_star_id": giver_id,
		"summary": str(q.get("summary", "")),
		"completed_stage": stage,
		"stage_index": completed_stage_idx,
		"stage_number": completed_stage_idx + 1,
		"total_stages": total_stages,
		"quest_completed": false,
		"auto_tracked": auto_tracked,
		"next_stage": next_stage,
		"next_map_id": next_map_id,
		"next_map_name": next_map_name,
		"reward_potch": 0,
		"reward_items": [],
		"reward_item_names": [],
		"reward_star_id": "",
		"reward_star_name": "",
		"star_recruited": false,
		"lore_epilogue": "",
	}


static func get_active_stages_on_map(map_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for q_v in DataRegistry.side_quests:
		if typeof(q_v) != TYPE_DICTIONARY:
			continue
		var q: Dictionary = q_v
		var qid: String = str(q.get("id", ""))
		if qid == "":
			continue
		var status: String = get_quest_status(qid)
		if status != "available" and status != "in_progress":
			continue
		var stage: Dictionary = get_current_stage(qid)
		if stage.is_empty():
			continue
		if str(stage.get("map_id", "")) == map_id:
			out.append({
				"quest_id": qid,
				"id": qid,
				"title": str(q.get("title", qid)),
				"region": str(q.get("region", "")),
				"status": status,
				"giver_star_id": str(q.get("giver_star_id", "")),
				"stage": stage,
				"stage_index": int(stage.get("stage_index", 0)),
				"total_stages": int(stage.get("total_stages", 1)),
				"map_id": map_id,
				"objective": str(stage.get("objective", "")),
				"speaker": str(stage.get("speaker", "")),
				"spoken_line": str(stage.get("spoken_line", "")),
				"flag": str(stage.get("flag", "")),
				"quest": q,
			})
	return out


static func get_tracked_quest_summary() -> Dictionary:
	var tid: String = get_tracked_quest_id()
	if tid == "":
		return {}
	var q: Dictionary = get_quest(tid)
	var stage: Dictionary = get_current_stage(tid)
	if q.is_empty() or stage.is_empty():
		return {}
	var prog: Dictionary = get_stage_progress(tid)
	var target_mid: String = str(stage.get("map_id", ""))
	var target_meta: Dictionary = DataRegistry.maps.get(target_mid, {})
	var target_mname: String = str(target_meta.get("name", target_mid))
	var stage_idx: int = int(stage.get("stage_index", 0))
	var total_st: int = maxi(1, int(stage.get("total_stages", prog.get("total", 1))))
	return {
		"quest_id": tid,
		"title": str(q.get("title", tid)),
		"region": str(q.get("region", "")),
		"giver_star_id": str(q.get("giver_star_id", "")),
		"stage_index": stage_idx,
		"stage_number": stage_idx + 1,
		"completed_stages": int(prog.get("completed", 0)),
		"total_stages": total_st,
		"target_map_id": target_mid,
		"target_map_name": target_mname,
		"objective": str(stage.get("objective", "")),
		"is_on_current_map": (target_mid == GameState.current_map),
	}


static func get_giver_portrait_texture(giver_id: String) -> Texture2D:
	if giver_id == "" or not DataRegistry.stars.has(giver_id):
		return null
	var direct_path: String = "res://assets/art/portraits/%s.png" % giver_id
	if ResourceLoader.exists(direct_path):
		return load(direct_path) as Texture2D
	var prefixed_path: String = "res://assets/art/portraits/portrait_%s.png" % giver_id
	if ResourceLoader.exists(prefixed_path):
		return load(prefixed_path) as Texture2D
	return null


static func get_giver_info(giver_id: String) -> Dictionary:
	if giver_id != "" and DataRegistry.stars.has(giver_id):
		var sdef: Dictionary = DataRegistry.stars[giver_id]
		return {
			"id": giver_id,
			"name": str(sdef.get("name", giver_id)),
			"title": str(sdef.get("title", "Star of Destiny")),
			"constellation": str(sdef.get("constellation", "")),
			"is_star": true,
		}
	return {
		"id": giver_id,
		"name": "Regional Chronicle",
		"title": "Silver-Weir Commission",
		"constellation": "",
		"is_star": false,
	}


static func get_completed_count() -> int:
	var cnt: int = 0
	for q_v in DataRegistry.side_quests:
		if typeof(q_v) == TYPE_DICTIONARY:
			var q: Dictionary = q_v
			var qid: String = str(q.get("id", ""))
			if qid != "" and get_quest_status(qid) == "completed":
				cnt += 1
	return cnt


static func get_in_progress_count() -> int:
	var cnt: int = 0
	for q_v in DataRegistry.side_quests:
		if typeof(q_v) == TYPE_DICTIONARY:
			var q: Dictionary = q_v
			var qid: String = str(q.get("id", ""))
			if qid != "" and get_quest_status(qid) == "in_progress":
				cnt += 1
	return cnt


static func format_rewards_summary(q: Dictionary) -> String:
	var parts: Array[String] = []
	var potch_val: int = int(q.get("reward_potch", 0))
	if potch_val > 0:
		parts.append("%d Potch" % potch_val)
	var item_names: Array[String] = []
	var reward_items_raw: Array = q.get("reward_items", [])
	for iid_v in reward_items_raw:
		var iid: String = str(iid_v)
		if iid == "":
			continue
		var it_def: Dictionary = DataRegistry.items.get(iid, {})
		if it_def.is_empty() and DataRegistry.runes.has(iid):
			it_def = DataRegistry.runes.get(iid, {})
		item_names.append(str(it_def.get("name", iid)))
	if not item_names.is_empty():
		parts.append(", ".join(item_names))
	var rstar_raw: Variant = q.get("reward_star_id", null)
	if rstar_raw != null and str(rstar_raw) != "":
		var rsid: String = str(rstar_raw)
		var sdef: Dictionary = DataRegistry.stars.get(rsid, {})
		var sname: String = str(sdef.get("name", rsid))
		parts.append("★ Star: %s" % sname)
	return "  •  ".join(parts) if not parts.is_empty() else "Chronicle Honor"
