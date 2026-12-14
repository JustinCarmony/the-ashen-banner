class_name CastleEngine
extends RefCounted
## Fortress Alabaster 4-Tier HQ logic: Blacksmith Lv 1-16, Rune Master, Detective Nyx, Cooking Showdown, Crown-Dice.

var rng := RandomNumberGenerator.new()


func _init(seed_val: int = 0) -> void:
	if seed_val != 0:
		rng.seed = seed_val
	else:
		rng.randomize()


func get_current_tier_info() -> Dictionary:
	var t: int = max(1, GameState.castle_tier)
	for td in DataRegistry.castle_tiers:
		if int(td.get("tier", 1)) == t:
			return td
	return {"tier": t, "name": "Fortress Alabaster", "facilities": []}


func is_facility_unlocked(role_name: String) -> bool:
	for sid in GameState.recruited_stars.keys():
		var s: Dictionary = DataRegistry.stars.get(sid, {})
		if str(s.get("castle_role", "")) == role_name:
			return true
	return false


func get_sharpen_cost(current_weapon_lv: int) -> int:
	if current_weapon_lv >= GameState.MAX_WEAPON_LEVEL:
		return -1
	for bt in DataRegistry.blacksmith_tiers:
		if int(bt.get("level", 0)) == current_weapon_lv:
			var c: int = int(bt.get("cost_to_next", bt.get("cost", 0)))
			if c > 0:
				return c
	return 250 * (current_weapon_lv + 1) * (current_weapon_lv + 1)


func sharpen_weapon(star_id: String) -> Dictionary:
	GameState._ensure_roster_entry(star_id)
	var st: Dictionary = GameState.roster_state[star_id]
	var cur_lv := int(st.get("weapon_level", 1))
	var max_allowed := 5 + GameState.castle_tier * 3  # Tier 1->8, Tier 2->11, Tier 3->14, Tier 4->16!
	max_allowed = min(GameState.MAX_WEAPON_LEVEL, max(8, max_allowed))
	if cur_lv >= max_allowed:
		return {"ok": false, "reason": "Upgrade Fortress Alabaster or recruit more smiths to forge past Lv %d." % max_allowed}
	var cost := get_sharpen_cost(cur_lv)
	if not GameState.add_potch(-cost):
		return {"ok": false, "reason": "Need %d Potch." % cost}
	st["weapon_level"] = cur_lv + 1
	GameState.recalculate_character_stats(star_id, false)
	return {"ok": true, "new_level": cur_lv + 1, "cost": cost}


func attach_rune(star_id: String, slot_name: String, rune_id: String) -> Dictionary:
	GameState._ensure_roster_entry(star_id)
	var star_def: Dictionary = DataRegistry.stars.get(star_id, {})
	if not bool(star_def.get("rune_slots", {}).get(slot_name, false)):
		return {"ok": false, "reason": "Rune slot '%s' is sealed for %s." % [slot_name, star_def.get("name", star_id)]}
	var st: Dictionary = GameState.roster_state[star_id]
	var existing := str(st["runes"].get(slot_name, ""))
	if existing in ["rune_seal_ember", "rune_seal_crown"]:
		return {"ok": false, "reason": "A True Covenant Seal cannot be removed."}
	if rune_id != "" and not DataRegistry.runes.has(rune_id):
		return {"ok": false, "reason": "Unknown rune."}
	st["runes"][slot_name] = rune_id
	return {"ok": true, "slot": slot_name, "rune_id": rune_id}


func get_detective_hints(limit: int = 5) -> Array[Dictionary]:
	## Detective Nyx reveals actionable hints for unrecruited Stars currently reachable!
	var hints: Array[Dictionary] = []
	for s in DataRegistry.stars_ordered:
		var sid := str(s["id"])
		if GameState.recruited_stars.has(sid):
			continue
		var node: Dictionary = DataRegistry.star_recruitment.get(sid, {})
		var map_id := str(node.get("map_id", "world_overworld"))
		var map_name := str(DataRegistry.maps.get(map_id, {}).get("name", map_id))
		hints.append({
			"star_number": s["star_number"],
			"id": sid,
			"name": s["name"],
			"constellation": s["constellation"],
			"map_name": map_name,
			"hint": s.get("recruitment_hint", node.get("summary", "Rumor speaks of a worthy ally in %s." % map_name)),
		})
		if hints.size() >= limit:
			break
	return hints


func get_current_cooking_rival() -> Dictionary:
	if DataRegistry.cooking_rivals.is_empty():
		return {"rank": 1, "name": "Wandering Sous-Chef", "title": "River Cook", "target_score_min": 195, "target_score_max": 235, "reward_potch": 1000, "intro_taunt": "Show me what Fortress Alabaster eats!", "victory_quote": "By the hearth... you out-cooked me!", "defeat_quote": "Come back when your broth has soul!"}
	var idx: int = clampi(GameState.cooking_wins, 0, DataRegistry.cooking_rivals.size() - 1)
	return DataRegistry.cooking_rivals[idx]


func run_cooking_showdown(appetizer_id: String, main_id: String, dessert_id: String) -> Dictionary:
	## 3-round Iron Chef Cooking Showdown against the 6-Rival Culinary Ladder scored by 3 random Star Judges!
	var rival: Dictionary = get_current_cooking_rival()
	var judges: Array = DataRegistry.cooking_judges.duplicate(true)
	var chosen_judges: Array = []
	for _i in range(min(3, judges.size())):
		var idx := rng.randi() % judges.size()
		chosen_judges.append(judges[idx])
		judges.remove_at(idx)

	var dish_ids := [appetizer_id, main_id, dessert_id]
	var player_score := 0
	var r_min: int = int(rival.get("target_score_min", 195))
	var r_max: int = int(rival.get("target_score_max", 245))
	var rival_score := rng.randi_range(r_min, r_max)
	var judge_notes: Array[String] = []

	for j in chosen_judges:
		var j_score := 0
		var likes: Array = j.get("likes", [])
		var dislikes: Array = j.get("dislikes", [])
		for did in dish_ids:
			var rec := _find_recipe(did)
			var base_s: int = int(rec.get("base_score", 70))
			var pts: int = int(round(float(base_s) / 3.0))
			var tags: Array = rec.get("flavor_tags", [rec.get("flavor", "savory")])
			for tag in tags:
				if likes.has(tag):
					pts += 5
				elif dislikes.has(tag):
					pts = max(8, pts - 5)
			j_score += clampi(pts, 5, 35)
		j_score = clampi(j_score, 15, 100)
		player_score += j_score
		var comm: Dictionary = j.get("commentary", {})
		var reaction: String = ""
		if j_score >= 86:
			reaction = str(comm.get("love", j.get("love_line", "Magnificent!")))
		elif j_score >= 72:
			reaction = str(comm.get("like", j.get("ok_line", "Rich and satisfying.")))
		elif j_score >= 58:
			reaction = str(comm.get("neutral", j.get("ok_line", "Solid camp fare.")))
		else:
			reaction = str(comm.get("dislike", j.get("dislike_line", "Needs more seasoning...")))
		judge_notes.append("%s (%d/100): \"%s\"" % [j.get("name", "Judge"), j_score, reaction])

	var won := player_score >= rival_score
	var reward_potch := 0
	if won:
		GameState.cooking_wins += 1
		reward_potch = int(rival.get("reward_potch", 800 + GameState.cooking_wins * 250))
		GameState.add_potch(reward_potch)
	return {
		"won": won,
		"player_score": player_score,
		"rival_score": rival_score,
		"rival_name": str(rival.get("name", "Rival Chef")),
		"rival_quote": str(rival.get("victory_quote" if won else "defeat_quote", "")),
		"reward_title": str(rival.get("reward_title", "")) if won else "",
		"reward_potch": reward_potch,
		"judge_notes": judge_notes,
	}


func _find_recipe(recipe_id: String) -> Dictionary:
	for r in DataRegistry.cooking_recipes:
		if str(r.get("id", "")) == recipe_id:
			return r
	return {"base_score": 4, "flavor": "savory"}


func play_crown_dice(wager: int) -> Dictionary:
	## Classic Suikoden Chinchirorin / Crown-Dice tavern game!
	if wager <= 0 or not GameState.add_potch(-wager):
		return {"ok": false, "reason": "Insufficient Potch."}
	var p_roll := _roll_chinchirorin()
	var d_roll := _roll_chinchirorin()
	var payout := 0
	var summary := ""
	if p_roll["rank"] > d_roll["rank"]:
		var mult := int(p_roll["mult"])
		payout = wager * (1 + mult)
		GameState.add_potch(payout)
		GameState.dice_winnings += wager * mult
		summary = "VICTORY! Your %s beats Dante's %s! Won +%d Potch!" % [p_roll["label"], d_roll["label"], wager * mult]
	elif p_roll["rank"] < d_roll["rank"]:
		summary = "DEFEAT! Dante's %s beats your %s." % [d_roll["label"], p_roll["label"]]
	else:
		payout = wager
		GameState.add_potch(payout)
		summary = "DRAW! Both rolled %s — wager returned." % p_roll["label"]
	return {"ok": true, "player": p_roll, "dealer": d_roll, "payout": payout, "summary": summary}


func _roll_chinchirorin() -> Dictionary:
	for _attempt in range(3):
		var dice := [rng.randi_range(1, 6), rng.randi_range(1, 6), rng.randi_range(1, 6)]
		dice.sort()
		if dice == [1, 1, 1]:
			return {"dice": dice, "rank": 0, "mult": 2, "label": "Snake Storm (1-1-1)"}
		if dice == [1, 2, 3]:
			return {"dice": dice, "rank": 1, "mult": 2, "label": "Low Run (1-2-3)"}
		if dice == [4, 5, 6]:
			return {"dice": dice, "rank": 20, "mult": 2, "label": "Crown Run (4-5-6)"}
		if dice[0] == dice[1] and dice[1] == dice[2]:
			return {"dice": dice, "rank": 20 + dice[0], "mult": 3, "label": "Triple %ds!" % dice[0]}
		if dice[0] == dice[1]:
			return {"dice": dice, "rank": 5 + dice[2], "mult": 1, "label": "Point %d" % dice[2]}
		if dice[1] == dice[2]:
			return {"dice": dice, "rank": 5 + dice[0], "mult": 1, "label": "Point %d" % dice[0]}
	return {"dice": [1, 3, 5], "rank": 2, "mult": 1, "label": "No Point"}
