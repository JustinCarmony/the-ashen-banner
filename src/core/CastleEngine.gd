class_name CastleEngine
extends RefCounted
## Fortress Alabaster 4-Tier HQ logic: Masterwork Blacksmith Lv 1-16 & Elemental Tempering, Rune Master, Detective Nyx, Cooking Showdown, Crown-Dice.

const FORGE_HAMMERS: Array[Dictionary] = [
	{
		"id": "hammer_bronze",
		"tier": 1,
		"name": "Bronze Hammer",
		"short_name": "Bronze",
		"badge": "Tier I • Bronze Hammer",
		"max_level": 6,
		"required_castle_tier": 1,
		"required_act": 1,
		"unlock_flag": "",
		"unlock_items": ["hammer_iron"],
		"unlock_hint": "Starter Forge Hammer (Lv.1–6)",
		"lore": "Torin Ironbrow's trusted Cinderpeak bronze shaping hammer. Draws a clean battle-temper up to Weapon Lv.6.",
		"accent": Color(0.84, 0.56, 0.32, 1.0),
	},
	{
		"id": "hammer_silver",
		"tier": 2,
		"name": "Silver Hammer",
		"short_name": "Silver",
		"badge": "Tier II • Silver Hammer",
		"max_level": 10,
		"required_castle_tier": 2,
		"required_act": 2,
		"unlock_flag": "flag_hammer_silver",
		"unlock_items": ["hammer_copper", "hammer_silver", "hammer_golden"],
		"unlock_hint": "Fortress Tier 2, Act II, or Copper-Bronze / Silver Hammer",
		"lore": "Balanced with Silver-Weir alloy for crisp high-carbon folds. Raises Fortress Alabaster's forging cap to Weapon Lv.10.",
		"accent": Color(0.76, 0.86, 0.96, 1.0),
	},
	{
		"id": "hammer_gold",
		"tier": 3,
		"name": "Gold Hammer",
		"short_name": "Gold",
		"badge": "Tier III • Gold Hammer",
		"max_level": 14,
		"required_castle_tier": 3,
		"required_act": 3,
		"unlock_flag": "flag_hammer_gold",
		"unlock_items": ["hammer_silver", "hammer_golden"],
		"unlock_hint": "Fortress Tier 3, Act III, or Silver / Golden Hammer",
		"lore": "Weighted in Brassgate dwarven gold to fold mythical steel without micro-fracture. Raises the forge cap to Weapon Lv.14.",
		"accent": Color(1.0, 0.84, 0.34, 1.0),
	},
	{
		"id": "hammer_starlight",
		"tier": 4,
		"name": "Starlight Hammer",
		"short_name": "Starlight",
		"badge": "Tier IV • Starlight Hammer (Masterwork Peak)",
		"max_level": 16,
		"required_castle_tier": 4,
		"required_act": 4,
		"unlock_flag": "flag_hammer_starlight",
		"unlock_items": ["hammer_golden"],
		"unlock_hint": "Fortress Tier 4, Act IV, or Golden Mythril Hammer",
		"lore": "Quenched in celestial Starlight ore at Fortress Alabaster's radiant peak. Unlocks Masterwork Peak Weapon Lv.16!",
		"accent": Color(0.86, 0.72, 1.0, 1.0),
	},
]

const WEAPON_TEMPERS: Array[Dictionary] = [
	{
		"id": "ember",
		"name": "Ember-Tempered",
		"short_name": "Ember",
		"icon": "☀",
		"bonus_label": "+6 ATK",
		"bonuses": {"str": 6},
		"min_weapon_level": 5,
		"cost": 800,
		"color": Color(1.0, 0.42, 0.30, 1.0),
		"bg_color": Color(0.30, 0.10, 0.08, 0.96),
		"description": "Quenched in Cinderpeak ember-oil for searing strike power (+6 ATK).",
	},
	{
		"id": "frost",
		"name": "Frost-Quenched",
		"short_name": "Frost",
		"icon": "❄",
		"bonus_label": "+6 MAG",
		"bonuses": {"mag": 6},
		"min_weapon_level": 5,
		"cost": 800,
		"color": Color(0.42, 0.84, 1.0, 1.0),
		"bg_color": Color(0.08, 0.19, 0.30, 0.96),
		"description": "Cooled in Frostwatch glacial meltwater to channel rune resonance (+6 MAG).",
	},
	{
		"id": "gale",
		"name": "Gale-Honed",
		"short_name": "Gale",
		"icon": "▶",
		"bonus_label": "+6 SPD",
		"bonuses": {"spd": 6},
		"min_weapon_level": 5,
		"cost": 800,
		"color": Color(0.38, 0.92, 0.62, 1.0),
		"bg_color": Color(0.08, 0.25, 0.16, 0.96),
		"description": "Feather-balanced along a razor fuller for swift first-strike footing (+6 SPD).",
	},
	{
		"id": "ironclad",
		"name": "Ironclad-Folded",
		"short_name": "Ironclad",
		"icon": "◆",
		"bonus_label": "+6 DEF",
		"bonuses": {"def": 6},
		"min_weapon_level": 5,
		"cost": 800,
		"color": Color(0.78, 0.84, 0.92, 1.0),
		"bg_color": Color(0.16, 0.19, 0.25, 0.96),
		"description": "Double-folded Brassgate steel spine reinforced to turn heavy blows (+6 DEF).",
	},
	{
		"id": "starlight",
		"name": "Starlight-Gilded",
		"short_name": "Starlight",
		"icon": "✦",
		"bonus_label": "+4 ATK / +4 MAG / +4 LCK",
		"bonuses": {"str": 4, "mag": 4, "lck": 4},
		"min_weapon_level": 12,
		"cost": 2400,
		"color": Color(0.94, 0.80, 1.0, 1.0),
		"bg_color": Color(0.24, 0.14, 0.32, 0.96),
		"description": "Inlaid with celestial Starlight filigree at Lv.12+ (+4 ATK, +4 MAG, +4 LCK).",
	},
]

var rng: RandomNumberGenerator = RandomNumberGenerator.new()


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


func get_current_act() -> int:
	var ch: Dictionary = QuestGraphEngine.get_current_chapter_data()
	return int(ch.get("act", 0))


func get_forge_hammers() -> Array[Dictionary]:
	return FORGE_HAMMERS


func is_forge_hammer_unlocked(hammer: Dictionary) -> bool:
	var tier: int = int(hammer.get("tier", 1))
	if tier <= 1:
		return true
	var req_castle: int = int(hammer.get("required_castle_tier", tier))
	var req_act: int = int(hammer.get("required_act", tier))
	var flag_name: String = str(hammer.get("unlock_flag", ""))
	if GameState.castle_tier >= req_castle:
		return true
	if get_current_act() >= req_act:
		return true
	if flag_name != "" and GameState.has_flag(flag_name):
		return true
	var unlock_items_v: Variant = hammer.get("unlock_items", [])
	if typeof(unlock_items_v) == TYPE_ARRAY:
		for item_id_v in (unlock_items_v as Array):
			var item_id: String = str(item_id_v)
			if item_id != "" and GameState.has_item(item_id, 1):
				return true
	return false


func get_discounted_shop_price(base_price: int) -> int:
	return GameState.get_discounted_price(base_price)


func buy_item(item_id: String, base_price: int, qty: int = 1) -> Dictionary:
	if item_id.strip_edges().is_empty() or qty <= 0:
		return {"ok": false, "reason": "Invalid purchase request."}
	var disc_pct: float = GameState.get_shop_discount_pct()
	var unit_price: int = get_discounted_shop_price(base_price)
	var total_cost: int = unit_price * qty
	if not GameState.add_potch(-total_cost):
		return {
			"ok": false,
			"reason": "Need %d Potch." % total_cost,
			"cost": total_cost,
			"discount_pct": disc_pct,
		}
	GameState.add_item(item_id, qty)
	return {
		"ok": true,
		"item_id": item_id,
		"qty": qty,
		"base_price": base_price * qty,
		"unit_price": unit_price,
		"cost": total_cost,
		"discount_pct": disc_pct,
	}


func get_active_forge_hammer() -> Dictionary:
	var active: Dictionary = FORGE_HAMMERS[0]
	for hammer in FORGE_HAMMERS:
		if is_forge_hammer_unlocked(hammer):
			active = hammer
	return active


func get_next_forge_hammer() -> Dictionary:
	for hammer in FORGE_HAMMERS:
		if not is_forge_hammer_unlocked(hammer):
			return hammer
	return {}


func get_weapon_level_cap() -> int:
	var active: Dictionary = get_active_forge_hammer()
	return mini(GameState.MAX_WEAPON_LEVEL, maxi(6, int(active.get("max_level", 6))))


func get_weapon_tier_title(weapon_lv: int) -> String:
	for bt_v in DataRegistry.blacksmith_tiers:
		if typeof(bt_v) == TYPE_DICTIONARY:
			var bt: Dictionary = bt_v as Dictionary
			if int(bt.get("level", 0)) == weapon_lv:
				return str(bt.get("tier_title", "Forged Steel"))
	return "Masterwork Steel"


func get_sharpen_atk_delta(current_weapon_lv: int) -> int:
	if current_weapon_lv >= GameState.MAX_WEAPON_LEVEL:
		return 0
	return 4


func get_sharpen_cost(current_weapon_lv: int) -> int:
	if current_weapon_lv >= GameState.MAX_WEAPON_LEVEL:
		return -1
	var safe_lv: int = maxi(1, current_weapon_lv)
	for bt in DataRegistry.blacksmith_tiers:
		if int(bt.get("level", 0)) == safe_lv:
			var c: int = int(bt.get("cost_to_next", bt.get("cost", 0)))
			if c > 0:
				return c
	return 250 * (safe_lv + 1) * (safe_lv + 1)


func sharpen_weapon(star_id: String) -> Dictionary:
	if star_id.strip_edges().is_empty() or not DataRegistry.stars.has(star_id):
		return {"ok": false, "reason": "Unknown Star '%s'." % star_id}
	GameState._ensure_roster_entry(star_id)
	var st: Dictionary = GameState.roster_state[star_id]
	var cur_lv: int = maxi(1, int(st.get("weapon_level", 1)))
	if cur_lv >= GameState.MAX_WEAPON_LEVEL:
		return {"ok": false, "reason": "Weapon is already at Masterwork Peak (Lv.%d)!" % GameState.MAX_WEAPON_LEVEL}
	var max_allowed: int = get_weapon_level_cap()
	if cur_lv >= max_allowed:
		var next_h: Dictionary = get_next_forge_hammer()
		var next_name: String = str(next_h.get("name", "a stronger Forge Hammer"))
		var next_hint: String = str(next_h.get("unlock_hint", "Upgrade Fortress Alabaster"))
		return {
			"ok": false,
			"reason": "Current hammer cap is Lv.%d. Unlock %s (%s) to forge past Lv.%d." % [max_allowed, next_name, next_hint, max_allowed],
		}
	var cost: int = get_sharpen_cost(cur_lv)
	if cost < 0:
		return {"ok": false, "reason": "Weapon is already at maximum level."}
	if not GameState.add_potch(-cost):
		return {"ok": false, "reason": "Need %d Potch." % cost}
	st["weapon_level"] = cur_lv + 1
	GameState.recalculate_character_stats(star_id, false)
	var active_h: Dictionary = get_active_forge_hammer()
	return {
		"ok": true,
		"new_level": cur_lv + 1,
		"cost": cost,
		"hammer": str(active_h.get("name", "Bronze Hammer")),
	}


func upgrade_weapon(star_id: String) -> Dictionary:
	return sharpen_weapon(star_id)


func get_all_weapon_tempers() -> Array[Dictionary]:
	return WEAPON_TEMPERS


func get_weapon_temper_def(temper_id: String) -> Dictionary:
	for td in WEAPON_TEMPERS:
		if str(td.get("id", "")) == temper_id:
			return td
	return {}


func get_weapon_temper_id(star_id: String) -> String:
	if star_id == "":
		return ""
	var roster_tid: String = ""
	if GameState.roster_state.has(star_id):
		var st: Dictionary = GameState.roster_state[star_id]
		roster_tid = str(st.get("temper", ""))
	if roster_tid != "" and not get_weapon_temper_def(roster_tid).is_empty():
		return roster_tid
	var flag_v: Variant = GameState.flags.get("temper_" + star_id, "")
	if typeof(flag_v) == TYPE_STRING:
		var flag_tid: String = str(flag_v)
		if flag_tid != "" and not get_weapon_temper_def(flag_tid).is_empty():
			return flag_tid
	return ""


func get_weapon_temper_info(star_id: String) -> Dictionary:
	var tid: String = get_weapon_temper_id(star_id)
	if tid == "":
		return {}
	return get_weapon_temper_def(tid)


func get_weapon_temper_bonuses(star_id: String) -> Dictionary:
	var info: Dictionary = get_weapon_temper_info(star_id)
	if info.is_empty():
		return {}
	var b_v: Variant = info.get("bonuses", {})
	if typeof(b_v) == TYPE_DICTIONARY:
		return (b_v as Dictionary).duplicate()
	return {}


func can_temper_weapon(star_id: String, temper_id: String) -> Dictionary:
	if star_id.strip_edges().is_empty() or not DataRegistry.stars.has(star_id):
		return {"ok": false, "reason": "Unknown Star '%s'." % star_id}
	GameState._ensure_roster_entry(star_id)
	var tdef: Dictionary = get_weapon_temper_def(temper_id)
	if tdef.is_empty():
		return {"ok": false, "reason": "Unknown elemental temper '%s'." % temper_id}
	var st: Dictionary = GameState.roster_state[star_id]
	var cur_lv: int = int(st.get("weapon_level", 1))
	var req_lv: int = int(tdef.get("min_weapon_level", 5))
	var t_name: String = str(tdef.get("name", temper_id))
	if cur_lv < req_lv:
		return {"ok": false, "reason": "%s requires Weapon Lv.%d+ (currently Lv.%d)." % [t_name, req_lv, cur_lv]}
	if get_weapon_temper_id(star_id) == temper_id:
		return {"ok": false, "reason": "Weapon is already %s." % t_name}
	var cost: int = int(tdef.get("cost", 800))
	if GameState.potch < cost:
		return {"ok": false, "reason": "Need %d Potch for %s." % [cost, t_name]}
	return {"ok": true, "cost": cost, "temper": tdef}


func temper_weapon(star_id: String, temper_id: String) -> Dictionary:
	var chk: Dictionary = can_temper_weapon(star_id, temper_id)
	if not bool(chk.get("ok", false)):
		return chk
	var tdef: Dictionary = chk.get("temper", {}) as Dictionary
	var cost: int = int(chk.get("cost", 800))
	if not GameState.add_potch(-cost):
		return {"ok": false, "reason": "Need %d Potch." % cost}
	var st: Dictionary = GameState.roster_state[star_id]
	st["temper"] = temper_id
	GameState.flags.erase("temper_" + star_id)
	GameState.recalculate_character_stats(star_id, false)
	var bonuses: Dictionary = get_weapon_temper_bonuses(star_id)
	return {
		"ok": true,
		"temper_id": temper_id,
		"temper_name": str(tdef.get("name", temper_id)),
		"bonus_label": str(tdef.get("bonus_label", "")),
		"cost": cost,
		"bonuses": bonuses,
	}


func attach_rune(star_id: String, slot_name: String, rune_id: String) -> Dictionary:
	if star_id.strip_edges().is_empty() or not DataRegistry.stars.has(star_id):
		return {"ok": false, "reason": "Unknown Star '%s'." % star_id}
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


func detach_rune(star_id: String, slot_name: String) -> Dictionary:
	if star_id.strip_edges().is_empty() or not DataRegistry.stars.has(star_id):
		return {"ok": false, "reason": "Unknown Star '%s'." % star_id}
	GameState._ensure_roster_entry(star_id)
	var star_def: Dictionary = DataRegistry.stars.get(star_id, {})
	if not bool(star_def.get("rune_slots", {}).get(slot_name, false)):
		return {"ok": false, "reason": "Rune slot '%s' is sealed for %s." % [slot_name, star_def.get("name", star_id)]}
	var st: Dictionary = GameState.roster_state[star_id]
	var runes_v: Variant = st.get("runes", {})
	var runes_dict: Dictionary = runes_v as Dictionary if typeof(runes_v) == TYPE_DICTIONARY else {}
	var existing: String = str(runes_dict.get(slot_name, ""))
	if existing == "":
		return {"ok": false, "reason": "Slot '%s' is already empty." % slot_name.replace("_", " ").capitalize()}
	if existing in ["rune_seal_ember", "rune_seal_crown"]:
		return {"ok": false, "reason": "A True Covenant Seal cannot be detached."}
	runes_dict[slot_name] = ""
	st["runes"] = runes_dict
	return {"ok": true, "slot": slot_name, "removed_rune_id": existing}


func get_auto_rune_slot(star_id: String) -> String:
	if star_id.strip_edges().is_empty() or not DataRegistry.stars.has(star_id):
		return ""
	GameState._ensure_roster_entry(star_id)
	var star_def: Dictionary = DataRegistry.stars.get(star_id, {})
	var slots_def_v: Variant = star_def.get("rune_slots", {})
	var slots_def: Dictionary = slots_def_v as Dictionary if typeof(slots_def_v) == TYPE_DICTIONARY else {}
	var st: Dictionary = GameState.roster_state[star_id]
	var runes_v: Variant = st.get("runes", {})
	var runes_dict: Dictionary = runes_v as Dictionary if typeof(runes_v) == TYPE_DICTIONARY else {}
	var order: Array[String] = ["left_hand", "right_hand", "head"]
	for slot_name in order:
		if not bool(slots_def.get(slot_name, false)):
			continue
		var cur_rid: String = str(runes_dict.get(slot_name, ""))
		if cur_rid == "":
			return slot_name
	for slot_name in order:
		if not bool(slots_def.get(slot_name, false)):
			continue
		var cur_rid: String = str(runes_dict.get(slot_name, ""))
		if not (cur_rid in ["rune_seal_ember", "rune_seal_crown"]):
			return slot_name
	return ""


func get_detective_hints(limit: int = 5) -> Array[Dictionary]:
	## Detective Nyx reveals actionable hints for unrecruited Stars currently reachable!
	var hints: Array[Dictionary] = []
	if limit <= 0:
		return hints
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


# ==============================================================================
# FORTRESS ALABASTER ORCHARD & HERB GARDEN HARVEST
# ==============================================================================

const HARVEST_BATTLE_COOLDOWN: int = 3


func get_harvest_battles_count() -> int:
	var explicit_battles: int = int(GameState.flags.get("battles_won", 0))
	var milestone_battles: int = GameState.defeated_bosses.size() + GameState.completed_wars.size() + GameState.completed_duels.size()
	return maxi(explicit_battles, milestone_battles)


func has_orchard_gardener_maren() -> bool:
	return GameState.recruited_stars.has("maren_clover")


func has_orchard_botanist_florian() -> bool:
	return GameState.recruited_stars.has("florian_rose") or GameState.recruited_stars.has("florian_briar")


func _get_current_chapter_harvest_key() -> int:
	if DataRegistry.chapters.has(GameState.current_chapter):
		var ch_def: Dictionary = DataRegistry.chapters[GameState.current_chapter] as Dictionary
		return int(ch_def.get("chapter_number", GameState.current_chapter.hash()))
	return GameState.current_chapter.hash()


func can_collect_castle_harvest() -> bool:
	if not GameState.flags.has("last_harvest_battles"):
		return true
	if GameState.flags.has("last_harvest_chapter_key"):
		var last_ch_key: int = int(GameState.flags.get("last_harvest_chapter_key", -1))
		if last_ch_key != _get_current_chapter_harvest_key():
			return true
	var last_battles: int = int(GameState.flags.get("last_harvest_battles", -HARVEST_BATTLE_COOLDOWN))
	var cur_battles: int = get_harvest_battles_count()
	return (cur_battles - last_battles) >= HARVEST_BATTLE_COOLDOWN


func get_castle_harvest_status() -> Dictionary:
	var tier: int = clampi(maxi(1, GameState.castle_tier), 1, 4)
	var ready: bool = can_collect_castle_harvest()
	var cur_battles: int = get_harvest_battles_count()
	var last_battles: int = int(GameState.flags.get("last_harvest_battles", 0))
	var battles_rem: int = 0
	if not ready:
		battles_rem = maxi(1, HARVEST_BATTLE_COOLDOWN - (cur_battles - last_battles))
	return {
		"ready": ready,
		"tier": tier,
		"battles_remaining": battles_rem,
		"current_battles": cur_battles,
		"last_harvest_battles": last_battles,
		"has_maren": has_orchard_gardener_maren(),
		"has_florian": has_orchard_botanist_florian(),
		"harvest_count": int(GameState.flags.get("castle_harvest_count", 0)),
	}


func collect_castle_harvest() -> Dictionary:
	## Gathers verified herbs & cooking ingredients from Fortress Alabaster's Orchard & Herb Garden.
	## Yield scales by castle_tier (1..4) with bonus bundles when Maren Clover and/or Florian Briar are recruited.
	var status: Dictionary = get_castle_harvest_status()
	var tier: int = int(status["tier"])
	if not bool(status["ready"]):
		var rem: int = int(status["battles_remaining"])
		return {
			"ok": false,
			"tier": tier,
			"battles_remaining": rem,
			"items": [],
			"bonuses": [],
			"total_count": 0,
			"reason": "The Orchard & Herb Garden is regrowing. Win %d more battle(s) or advance to a new chapter." % rem,
		}

	var bundle: Dictionary = {}
	var ordered_ids: Array[String] = []
	var add_bundle := func(item_id: String, qty: int) -> void:
		if qty <= 0 or not DataRegistry.items.has(item_id):
			return
		if not bundle.has(item_id):
			ordered_ids.append(item_id)
			bundle[item_id] = 0
		bundle[item_id] = int(bundle[item_id]) + qty

	# Base yield scaling by Fortress Alabaster Tier (1..4)
	add_bundle.call("item_herb", 1 + tier)
	add_bundle.call("item_antidote", 1 if tier <= 2 else 2)
	add_bundle.call("ing_wheat", 1 if tier <= 2 else 2)
	add_bundle.call("ing_honey", 1 if tier <= 3 else 2)

	if tier >= 2:
		add_bundle.call("item_medicine", 1 if tier == 2 else 2)
		add_bundle.call("ing_pepper", 1 if tier <= 3 else 2)
		add_bundle.call("ing_truffle", 1)
	if tier >= 3:
		add_bundle.call("ing_saffron", 1 if tier == 3 else 2)
		add_bundle.call("ing_frostberry", 1 if tier == 3 else 2)
	if tier >= 4:
		add_bundle.call("item_mega_medicine", 1)

	# Companion botanist/gardener bonus bundles
	var bonus_notes: Array[String] = []
	if bool(status["has_maren"]):
		add_bundle.call("item_herb", 2)
		add_bundle.call("ing_honey", 1)
		add_bundle.call("ing_truffle", 1)
		if tier >= 2:
			add_bundle.call("item_medicine", 1)
		bonus_notes.append("Maren Clover's Silver Orchard Bonus")

	if bool(status["has_florian"]):
		add_bundle.call("item_antidote", 2)
		add_bundle.call("ing_saffron", 1)
		add_bundle.call("ing_frostberry", 1)
		bonus_notes.append("Florian Briar's Botanical Oil Bonus")

	var granted_items: Array[Dictionary] = []
	var summary_parts: Array[String] = []
	var total_count: int = 0
	for iid in ordered_ids:
		var qty: int = int(bundle.get(iid, 0))
		if qty <= 0:
			continue
		GameState.add_item(iid, qty)
		var idef: Dictionary = DataRegistry.items.get(iid, {})
		var iname: String = str(idef.get("name", iid))
		granted_items.append({"id": iid, "name": iname, "qty": qty})
		summary_parts.append("%s x%d" % [iname, qty])
		total_count += qty

	var cur_battles: int = get_harvest_battles_count()
	GameState.flags["last_harvest_battles"] = cur_battles
	GameState.flags["last_harvest_chapter_key"] = _get_current_chapter_harvest_key()
	GameState.flags["castle_harvest_count"] = int(GameState.flags.get("castle_harvest_count", 0)) + 1

	var summary_txt: String = "Harvested (Tier %d): %s" % [tier, ", ".join(summary_parts)]
	if not bonus_notes.is_empty():
		summary_txt += "  [%s]" % " + ".join(bonus_notes)

	return {
		"ok": true,
		"tier": tier,
		"items": granted_items,
		"bonuses": bonus_notes,
		"total_count": total_count,
		"summary": summary_txt,
	}
