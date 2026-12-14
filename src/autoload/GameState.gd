extends Node
## Canonical mutable runtime state for The Ashen Banner (party, 108 Stars, flags, inventory, castle, clock).

const MAX_PARTY_SIZE := 6
const MAX_LEVEL := 99
const MAX_WEAPON_LEVEL := 16

var game_started: bool = false
var playtime_seconds: float = 0.0
var potch: int = 500
var current_chapter: String = "ch00_prologue"
var current_map: String = "red_lantern_camp"
var player_tile: Vector2i = Vector2i(8, 8)
var castle_tier: int = 0   # 0 until Fortress Alabaster claimed, then 1..4
var army_name: String = "The Ashen Banner"

# Recruited Stars (star_id -> true) and live character progression (star_id -> state dict)
var recruited_stars: Dictionary = {}
var roster_state: Dictionary = {}
# Active 6-member battle formation: indices 0..2 = Front Row, 3..5 = Back Row (star_id or "")
var party_formation: Array[String] = ["", "", "", "", "", ""]
# Convoy / Shared Inventory: item_id -> quantity
var inventory: Dictionary = {}
# Story, world, chest, recruitment, and ending flags
var flags: Dictionary = {}
var opened_chests: Dictionary = {}
var discovered_maps: Dictionary = {}
var defeated_bosses: Dictionary = {}
var completed_duels: Dictionary = {}
var completed_wars: Dictionary = {}
var cooking_wins: int = 0
var dice_winnings: int = 0
var soren_mercy_defends: int = 0
var ending_unlocked: String = ""
var text_speed: float = 1.0
var battle_auto_mode: String = "off" # off | smart | attack
var difficulty: String = "classic"   # story | classic | tactician


func _process(delta: float) -> void:
	if game_started:
		playtime_seconds += delta


func new_game() -> void:
	game_started = true
	playtime_seconds = 0.0
	potch = 600
	current_chapter = DataRegistry.story_graph.get("start_chapter", "ch00_prologue")
	current_map = DataRegistry.world_graph.get("start_map", "red_lantern_camp")
	player_tile = Vector2i(10, 10)
	castle_tier = 0
	recruited_stars.clear()
	roster_state.clear()
	party_formation = ["", "", "", "", "", ""]
	inventory = {
		"item_herb": 6,
		"item_antidote": 3,
		"item_medicine": 2,
	}
	flags.clear()
	opened_chests.clear()
	discovered_maps = {current_map: true}
	defeated_bosses.clear()
	completed_duels.clear()
	completed_wars.clear()
	cooking_wins = 0
	dice_winnings = 0
	soren_mercy_defends = 0
	ending_unlocked = ""

	# Recruit Kaelen & Liora at Prologue start
	recruit_star("kaelen", false)
	recruit_star("liora", false)
	set_formation_slot(0, "kaelen")
	set_formation_slot(1, "liora")


func recruit_star(star_id: String, notify: bool = true) -> bool:
	if not DataRegistry.stars.has(star_id):
		return false
	if recruited_stars.has(star_id):
		return false
	recruited_stars[star_id] = true
	_ensure_roster_entry(star_id)
	var count := recruited_stars.size()
	_check_castle_tier_upgrade()
	if notify:
		var s: Dictionary = DataRegistry.stars[star_id]
		EventBus.star_recruited.emit(star_id, count)
		EventBus.notification_banner.emit(
			"%s Joined! (%d / 108)" % [s.get("name", star_id), count],
			"%s — %s" % [s.get("constellation", ""), s.get("title", "")],
			"star"
		)
	# Auto-place in party if open slot and battle playable
	var star_def: Dictionary = DataRegistry.stars[star_id]
	if star_def.get("playable_in_battle", true):
		for i in range(MAX_PARTY_SIZE):
			if party_formation[i] == "":
				party_formation[i] = star_id
				EventBus.party_changed.emit()
				break
	return true


func _ensure_roster_entry(star_id: String) -> void:
	if roster_state.has(star_id):
		return
	var s: Dictionary = DataRegistry.stars.get(star_id, {})
	var base: Dictionary = s.get("stats", {})
	var avg_lv := _get_average_party_level()
	var start_lv := clampi(max(1, avg_lv - 1), 1, MAX_LEVEL)
	var innate = s.get("innate_rune", null)
	var runes_eq := {"head": "", "right_hand": "", "left_hand": ""}
	if innate != null and str(innate) != "":
		runes_eq["right_hand"] = str(innate)
	var entry := {
		"id": star_id,
		"level": start_lv,
		"xp": 0,
		"weapon_level": clampi(1 + int(start_lv / 4), 1, MAX_WEAPON_LEVEL),
		"weapon_rune": "",
		"hp": 1,
		"max_hp": 1,
		"mp": [0, 0, 0, 0],       # 4-tier Suikoden spell charge pools!
		"max_mp": [0, 0, 0, 0],
		"runes": runes_eq,
		"equipment": {"helm": "", "armor": "", "shield": "", "accessory": ""},
		"affinity": 50,
	}
	roster_state[star_id] = entry
	recalculate_character_stats(star_id, true)


func _get_average_party_level() -> int:
	var total := 0
	var cnt := 0
	for sid in party_formation:
		if sid != "" and roster_state.has(sid):
			total += int(roster_state[sid].get("level", 1))
			cnt += 1
	return 1 if cnt == 0 else int(round(float(total) / float(cnt)))


func get_character_stats(star_id: String) -> Dictionary:
	_ensure_roster_entry(star_id)
	var s: Dictionary = DataRegistry.stars.get(star_id, {})
	var st: Dictionary = roster_state[star_id]
	var lv: int = int(st.get("level", 1))
	var base: Dictionary = s.get("stats", {})
	var gr: Dictionary = s.get("growth", {})
	var wlv: int = int(st.get("weapon_level", 1))

	var max_hp := int(base.get("hp", 45)) + int(gr.get("hp", 8)) * (lv - 1)
	var str_v := int(base.get("str", 10)) + int(gr.get("str", 2)) * (lv - 1) + wlv * 4
	var def_v := int(base.get("def", 8)) + int(gr.get("def", 2)) * (lv - 1)
	var mag_v := int(base.get("mag", 8)) + int(gr.get("mag", 2)) * (lv - 1)
	var mdef_v := int(base.get("mdef", 8)) + int(gr.get("mdef", 2)) * (lv - 1)
	var spd_v := int(base.get("spd", 10)) + int(gr.get("spd", 2)) * (lv - 1)
	var skl_v := int(base.get("skl", 10)) + int(gr.get("skl", 2)) * (lv - 1)
	var lck_v := int(base.get("lck", 10)) + int(gr.get("lck", 1)) * (lv - 1)

	# Equipment bonuses
	var eq: Dictionary = st.get("equipment", {})
	for slot_name in eq.keys():
		var item_id: String = str(eq[slot_name])
		if item_id != "" and DataRegistry.items.has(item_id):
			var it: Dictionary = DataRegistry.items[item_id]
			var bonuses: Dictionary = it.get("stats", {})
			max_hp += int(bonuses.get("hp", 0))
			str_v += int(bonuses.get("str", bonuses.get("atk", 0)))
			def_v += int(bonuses.get("def", 0))
			mag_v += int(bonuses.get("mag", 0))
			mdef_v += int(bonuses.get("mdef", 0))
			spd_v += int(bonuses.get("spd", 0))
			skl_v += int(bonuses.get("skl", 0))
			lck_v += int(bonuses.get("lck", bonuses.get("luck", 0)))

	# Torin's Elemental Weapon Tempering bonuses
	var temper_id: String = str(st.get("temper", flags.get("temper_" + star_id, "")))
	match temper_id:
		"ember":
			str_v += 6
		"frost":
			mag_v += 6
		"gale":
			spd_v += 6
		"ironclad":
			def_v += 6
		"starlight":
			str_v += 4
			mag_v += 4
			lck_v += 4

	# 4-tier Suikoden MP charges scale from MAG and level
	var mp1 := clampi(int(mag_v / 9) + int(lv / 6), 1, 9)
	var mp2 := clampi(int((mag_v - 10) / 12) + int(lv / 10), 0, 9)
	var mp3 := clampi(int((mag_v - 22) / 16) + int(lv / 16), 0, 7)
	var mp4 := clampi(int((mag_v - 38) / 22) + int(lv / 24), 0, 5)
	if star_id == "kaelen" and has_flag("flag_seal_ember_awakened"):
		mp1 = max(mp1, 4)
		mp2 = max(mp2, 3)
		mp3 = max(mp3, 2)
		mp4 = max(mp4, 1)

	return {
		"max_hp": max(20, max_hp),
		"str": max(1, str_v),
		"def": max(1, def_v),
		"mag": max(1, mag_v),
		"mdef": max(1, mdef_v),
		"spd": max(1, spd_v),
		"skl": max(1, skl_v),
		"lck": max(1, lck_v),
		"max_mp": [mp1, mp2, mp3, mp4],
	}


func recalculate_character_stats(star_id: String, full_heal: bool = false) -> void:
	var calc := get_character_stats(star_id)
	var st: Dictionary = roster_state[star_id]
	st["max_hp"] = calc["max_hp"]
	st["max_mp"] = calc["max_mp"]
	if full_heal:
		st["hp"] = calc["max_hp"]
		st["mp"] = calc["max_mp"].duplicate()
	else:
		st["hp"] = clampi(int(st.get("hp", calc["max_hp"])), 0, calc["max_hp"])
		var cur_mp: Array = st.get("mp", [0, 0, 0, 0])
		for i in range(4):
			cur_mp[i] = clampi(int(cur_mp[i]), 0, int(calc["max_mp"][i]))
		st["mp"] = cur_mp


func award_xp(star_id: String, xp_amount: int) -> int:
	_ensure_roster_entry(star_id)
	var st: Dictionary = roster_state[star_id]
	var levels_gained := 0
	# Classic Suikoden Rubber-Band XP: 1000 XP per level!
	st["xp"] = int(st.get("xp", 0)) + max(0, xp_amount)
	while int(st["xp"]) >= 1000 and int(st["level"]) < MAX_LEVEL:
		st["xp"] -= 1000
		st["level"] = int(st["level"]) + 1
		levels_gained += 1
	recalculate_character_stats(star_id, levels_gained > 0)
	return levels_gained


func heal_party_full() -> void:
	for sid in party_formation:
		if sid != "":
			recalculate_character_stats(sid, true)
	for sid in roster_state.keys():
		recalculate_character_stats(sid, true)


func set_formation_slot(slot_idx: int, star_id: String) -> bool:
	if slot_idx < 0 or slot_idx >= MAX_PARTY_SIZE:
		return false
	if star_id != "":
		if not recruited_stars.has(star_id):
			return false
		if not DataRegistry.stars.get(star_id, {}).get("playable_in_battle", true):
			return false
		# Remove from previous slot if already in party
		for i in range(MAX_PARTY_SIZE):
			if party_formation[i] == star_id:
				party_formation[i] = ""
	party_formation[slot_idx] = star_id
	EventBus.party_changed.emit()
	return true


func get_active_party_ids() -> Array[String]:
	var out: Array[String] = []
	for sid in party_formation:
		if sid != "":
			out.append(sid)
	return out


static func get_all_formation_aura_defs() -> Array:
	return [
		{
			"id": "iron_phalanx",
			"name": "Iron Phalanx",
			"icon": "🛡",
			"description": "+10% Front-Row DEF",
			"requirement": "3 Front-Row Vanguard / Lancer / Artisan",
			"bonuses": {"front_def_pct": 0.10},
		},
		{
			"id": "silver_volley",
			"name": "Silver Volley",
			"icon": "🏹",
			"description": "+10% Back-Row MAG & +5% Accuracy",
			"requirement": "3 Back-Row Archer / Mage / Healer / Strategist",
			"bonuses": {"back_mag_pct": 0.10, "back_acc_bonus": 0.05},
		},
		{
			"id": "twin_seal_resonance",
			"name": "Twin-Seal Resonance",
			"icon": "✦",
			"description": "+8% Unite Power & +5% Crit",
			"requirement": "Kaelen + (Liora or Mireille) in Party",
			"bonuses": {"unite_pct": 0.08, "crit_bonus": 0.05},
		},
		{
			"id": "balanced_banner",
			"name": "Balanced Banner",
			"icon": "⚑",
			"description": "+6% Party SPD & +4% Turn Regen",
			"requirement": "2+ Front, 2+ Back & 1+ Healer/Support/Strategist",
			"bonuses": {"all_spd_pct": 0.06, "regen_pct": 0.04},
		},
	]


static func compute_formation_auras(formation: Array) -> Array:
	var front_count: int = 0
	var back_count: int = 0
	var front_phalanx_count: int = 0
	var back_volley_count: int = 0
	var has_kaelen: bool = false
	var has_liora: bool = false
	var has_mireille: bool = false
	var has_support_role: bool = false

	var limit: int = mini(MAX_PARTY_SIZE, formation.size())
	for idx in range(limit):
		var sid: String = str(formation[idx])
		if sid == "":
			continue
		var sdef_v: Variant = DataRegistry.stars.get(sid, {})
		var sdef: Dictionary = sdef_v as Dictionary if typeof(sdef_v) == TYPE_DICTIONARY else {}
		var role: String = str(sdef.get("role", "")).to_lower()

		if sid == "kaelen":
			has_kaelen = true
		elif sid == "liora":
			has_liora = true
		elif sid == "mireille":
			has_mireille = true

		if role in ["healer", "support", "strategist"]:
			has_support_role = true

		if idx < 3:
			front_count += 1
			if role in ["vanguard", "lancer", "artisan"]:
				front_phalanx_count += 1
		else:
			back_count += 1
			if role in ["archer", "mage", "healer", "strategist"]:
				back_volley_count += 1

	var active: Array = []
	var all_defs: Array = get_all_formation_aura_defs()
	for def_v in all_defs:
		if typeof(def_v) != TYPE_DICTIONARY:
			continue
		var aura: Dictionary = (def_v as Dictionary).duplicate(true)
		var aid: String = str(aura.get("id", ""))
		var unlocked: bool = false
		if aid == "iron_phalanx":
			unlocked = (front_phalanx_count == 3)
		elif aid == "silver_volley":
			unlocked = (back_volley_count == 3)
		elif aid == "twin_seal_resonance":
			unlocked = has_kaelen and (has_liora or has_mireille)
		elif aid == "balanced_banner":
			unlocked = (front_count >= 2 and back_count >= 2 and has_support_role)
		if unlocked:
			active.append(aura)
	return active


func get_active_formation_auras() -> Array:
	return compute_formation_auras(party_formation)


static func _item_matches_equip_slot(item_def: Dictionary, eq_slot: String) -> bool:
	if str(item_def.get("category", "")) != "armor":
		return false
	var islot: String = str(item_def.get("slot", ""))
	if eq_slot == "armor":
		return islot == "body" or islot == "armor"
	return islot == eq_slot


static func _score_equipment_item(item_id: String, role: String) -> float:
	if item_id == "" or not DataRegistry.items.has(item_id):
		return -1.0
	var it_v: Variant = DataRegistry.items.get(item_id, {})
	if typeof(it_v) != TYPE_DICTIONARY:
		return -1.0
	var it: Dictionary = it_v as Dictionary
	var stats_v: Variant = it.get("stats", {})
	var stats: Dictionary = stats_v as Dictionary if typeof(stats_v) == TYPE_DICTIONARY else {}

	var hp_v: float = float(int(stats.get("hp", 0)))
	var str_v: float = float(int(stats.get("str", stats.get("atk", 0))))
	var def_v: float = float(int(stats.get("def", 0)))
	var mag_v: float = float(int(stats.get("mag", 0)))
	var mdef_v: float = float(int(stats.get("mdef", 0)))
	var spd_v: float = float(int(stats.get("spd", 0)))
	var skl_v: float = float(int(stats.get("skl", 0)))
	var lck_v: float = float(int(stats.get("lck", stats.get("luck", 0))))

	var resist_bonus: float = 0.0
	var resist_v: Variant = stats.get("resist", {})
	if typeof(resist_v) == TYPE_DICTIONARY:
		var resist_d: Dictionary = resist_v as Dictionary
		for rv in resist_d.values():
			resist_bonus += float(rv) * 4.0

	var r: String = role.to_lower()
	if r in ["vanguard", "lancer", "artisan"]:
		return str_v * 2.6 + def_v * 2.2 + hp_v * 0.35 + mdef_v * 1.0 + spd_v * 0.9 + skl_v * 0.8 + lck_v * 0.5 + mag_v * 0.4 + resist_bonus
	if r in ["mage", "healer", "support", "strategist"]:
		return mag_v * 2.8 + mdef_v * 2.2 + spd_v * 1.1 + def_v * 1.0 + hp_v * 0.25 + lck_v * 0.6 + skl_v * 0.5 + str_v * 0.2 + resist_bonus
	if r in ["striker", "archer", "specialist"]:
		return spd_v * 2.4 + str_v * 2.2 + skl_v * 1.8 + lck_v * 1.4 + def_v * 1.2 + mdef_v * 0.8 + hp_v * 0.25 + mag_v * 0.5 + resist_bonus
	return str_v * 1.6 + def_v * 1.6 + mag_v * 1.4 + mdef_v * 1.3 + spd_v * 1.4 + skl_v * 1.2 + lck_v * 0.9 + hp_v * 0.25 + resist_bonus


func equip_item(star_id: String, slot_key: String, new_item_id: String) -> bool:
	if star_id == "" or new_item_id == "" or not DataRegistry.stars.has(star_id):
		return false
	if not (slot_key in ["helm", "armor", "shield", "accessory"]):
		return false
	if not DataRegistry.items.has(new_item_id):
		return false
	var it_v: Variant = DataRegistry.items.get(new_item_id, {})
	if typeof(it_v) != TYPE_DICTIONARY or not _item_matches_equip_slot(it_v as Dictionary, slot_key):
		return false
	_ensure_roster_entry(star_id)
	if not remove_item(new_item_id, 1):
		return false
	var st: Dictionary = roster_state[star_id]
	var eq_v: Variant = st.get("equipment", {"helm": "", "armor": "", "shield": "", "accessory": ""})
	var eq: Dictionary = eq_v as Dictionary if typeof(eq_v) == TYPE_DICTIONARY else {"helm": "", "armor": "", "shield": "", "accessory": ""}
	var old_item_id: String = str(eq.get(slot_key, ""))
	if old_item_id != "":
		add_item(old_item_id, 1)
	eq[slot_key] = new_item_id
	st["equipment"] = eq
	recalculate_character_stats(star_id, false)
	return true


func unequip_item(star_id: String, slot_key: String) -> String:
	if star_id == "" or not DataRegistry.stars.has(star_id):
		return ""
	_ensure_roster_entry(star_id)
	var st: Dictionary = roster_state[star_id]
	var eq_v: Variant = st.get("equipment", {"helm": "", "armor": "", "shield": "", "accessory": ""})
	var eq: Dictionary = eq_v as Dictionary if typeof(eq_v) == TYPE_DICTIONARY else {"helm": "", "armor": "", "shield": "", "accessory": ""}
	var old_item_id: String = str(eq.get(slot_key, ""))
	if old_item_id == "":
		return ""
	eq[slot_key] = ""
	st["equipment"] = eq
	add_item(old_item_id, 1)
	recalculate_character_stats(star_id, false)
	return old_item_id


func optimize_equipment_for_star(star_id: String) -> Dictionary:
	if star_id == "" or not DataRegistry.stars.has(star_id):
		return {"changed": 0, "summary": "Unknown Star."}
	_ensure_roster_entry(star_id)
	var sdef_v: Variant = DataRegistry.stars.get(star_id, {})
	var sdef: Dictionary = sdef_v as Dictionary if typeof(sdef_v) == TYPE_DICTIONARY else {}
	var role: String = str(sdef.get("role", ""))
	var st: Dictionary = roster_state[star_id]
	var eq_v: Variant = st.get("equipment", {"helm": "", "armor": "", "shield": "", "accessory": ""})
	var eq: Dictionary = eq_v as Dictionary if typeof(eq_v) == TYPE_DICTIONARY else {"helm": "", "armor": "", "shield": "", "accessory": ""}

	var slots: Array[String] = ["helm", "armor", "shield", "accessory"]
	var changed_count: int = 0
	var changes: Array[String] = []

	for slot_key in slots:
		var cur_iid: String = str(eq.get(slot_key, ""))
		var cur_score: float = _score_equipment_item(cur_iid, role)
		var best_iid: String = ""
		var best_score: float = cur_score

		var inv_keys: Array = inventory.keys()
		inv_keys.sort()
		for inv_k_v in inv_keys:
			var cand_iid: String = str(inv_k_v)
			if int(inventory.get(cand_iid, 0)) <= 0:
				continue
			if cand_iid == cur_iid:
				continue
			var it_v: Variant = DataRegistry.items.get(cand_iid, {})
			if typeof(it_v) != TYPE_DICTIONARY:
				continue
			if not _item_matches_equip_slot(it_v as Dictionary, slot_key):
				continue
			var cand_score: float = _score_equipment_item(cand_iid, role)
			if cand_score > best_score:
				best_score = cand_score
				best_iid = cand_iid

		if best_iid != "":
			if remove_item(best_iid, 1):
				if cur_iid != "":
					add_item(cur_iid, 1)
				eq[slot_key] = best_iid
				changed_count += 1
				var best_def_v: Variant = DataRegistry.items.get(best_iid, {})
				var best_def: Dictionary = best_def_v as Dictionary if typeof(best_def_v) == TYPE_DICTIONARY else {}
				changes.append("%s → %s" % [slot_key.capitalize(), str(best_def.get("name", best_iid))])

	if changed_count > 0:
		st["equipment"] = eq
		recalculate_character_stats(star_id, false)
		return {
			"changed": changed_count,
			"summary": "Equipped %d upgrade%s: %s" % [changed_count, "" if changed_count == 1 else "s", ", ".join(changes)],
		}
	return {"changed": 0, "summary": "Already wearing optimal gear from Convoy."}


func unequip_all_for_star(star_id: String) -> int:
	if star_id == "" or not DataRegistry.stars.has(star_id):
		return 0
	_ensure_roster_entry(star_id)
	var st: Dictionary = roster_state[star_id]
	var eq_v: Variant = st.get("equipment", {"helm": "", "armor": "", "shield": "", "accessory": ""})
	var eq: Dictionary = eq_v as Dictionary if typeof(eq_v) == TYPE_DICTIONARY else {"helm": "", "armor": "", "shield": "", "accessory": ""}

	var removed_count: int = 0
	var eq_keys: Array = eq.keys()
	for slot_k_v in eq_keys:
		var slot_key: String = str(slot_k_v)
		var old_iid: String = str(eq.get(slot_key, ""))
		if old_iid != "":
			eq[slot_key] = ""
			add_item(old_iid, 1)
			removed_count += 1

	if removed_count > 0:
		st["equipment"] = eq
		recalculate_character_stats(star_id, false)
	return removed_count


func add_item(item_id: String, qty: int = 1) -> void:
	if qty <= 0:
		return
	inventory[item_id] = int(inventory.get(item_id, 0)) + qty
	EventBus.inventory_changed.emit()


func remove_item(item_id: String, qty: int = 1) -> bool:
	var cur := int(inventory.get(item_id, 0))
	if cur < qty:
		return false
	if cur == qty:
		inventory.erase(item_id)
	else:
		inventory[item_id] = cur - qty
	EventBus.inventory_changed.emit()
	return true


func has_item(item_id: String, qty: int = 1) -> bool:
	return int(inventory.get(item_id, 0)) >= qty


func add_potch(delta: int) -> bool:
	if potch + delta < 0:
		return false
	potch += delta
	EventBus.potch_changed.emit(potch)
	return true


func set_flag(flag_name: String, value: Variant = true) -> void:
	flags[flag_name] = value
	EventBus.story_flag_changed.emit(flag_name, value)
	if flag_name == "flag_fortress_claimed":
		_check_castle_tier_upgrade()


func has_flag(flag_name: String) -> bool:
	return bool(flags.get(flag_name, false))


func _check_castle_tier_upgrade() -> void:
	if not has_flag("flag_fortress_claimed"):
		return
	var cnt := recruited_stars.size()
	var target_tier := 1
	if cnt >= 85:
		target_tier = 4
	elif cnt >= 55:
		target_tier = 3
	elif cnt >= 25:
		target_tier = 2
	if target_tier > castle_tier:
		castle_tier = target_tier
		EventBus.castle_tier_upgraded.emit(castle_tier)
		EventBus.notification_banner.emit(
			"Fortress Alabaster Upgraded to Tier %d!" % castle_tier,
			"New wings, shops, and defenders rally under %s." % army_name,
			"castle"
		)


func get_star_count() -> int:
	return recruited_stars.size()


func is_all_108_stars_recruited() -> bool:
	return recruited_stars.size() >= 108


func get_difficulty_enemy_mult() -> float:
	match difficulty:
		"story":
			return 0.72
		"tactician":
			return 1.28
		_:
			return 1.0


func get_bond_bonus(star_id: String) -> float:
	if star_id == "":
		return 0.0
	if has_flag("flag_bond_" + star_id + "_max"):
		return 0.15
	if star_id == "kaelen" and has_flag("flag_bond_kaelen_willow_max"):
		return 0.15
	return 0.0


func serialize() -> Dictionary:
	return {
		"version": "1.0",
		"playtime_seconds": playtime_seconds,
		"potch": potch,
		"current_chapter": current_chapter,
		"current_map": current_map,
		"player_tile": [player_tile.x, player_tile.y],
		"castle_tier": castle_tier,
		"army_name": army_name,
		"recruited_stars": recruited_stars.duplicate(true),
		"roster_state": roster_state.duplicate(true),
		"party_formation": party_formation.duplicate(),
		"inventory": inventory.duplicate(true),
		"flags": flags.duplicate(true),
		"opened_chests": opened_chests.duplicate(true),
		"discovered_maps": discovered_maps.duplicate(true),
		"defeated_bosses": defeated_bosses.duplicate(true),
		"completed_duels": completed_duels.duplicate(true),
		"completed_wars": completed_wars.duplicate(true),
		"cooking_wins": cooking_wins,
		"dice_winnings": dice_winnings,
		"soren_mercy_defends": soren_mercy_defends,
		"ending_unlocked": ending_unlocked,
		"difficulty": difficulty,
	}


func deserialize(data: Dictionary) -> void:
	game_started = true
	playtime_seconds = float(data.get("playtime_seconds", 0.0))
	potch = int(data.get("potch", 500))
	current_chapter = str(data.get("current_chapter", "ch00_prologue"))
	current_map = str(data.get("current_map", "red_lantern_camp"))
	var pt: Array = data.get("player_tile", [10, 10])
	player_tile = Vector2i(int(pt[0]), int(pt[1]))
	castle_tier = int(data.get("castle_tier", 0))
	army_name = str(data.get("army_name", "The Ashen Banner"))
	recruited_stars = data.get("recruited_stars", {}).duplicate(true)
	roster_state = data.get("roster_state", {}).duplicate(true)
	var form: Array = data.get("party_formation", ["", "", "", "", "", ""])
	party_formation = ["", "", "", "", "", ""]
	for i in range(min(MAX_PARTY_SIZE, form.size())):
		party_formation[i] = str(form[i])
	inventory = data.get("inventory", {}).duplicate(true)
	flags = data.get("flags", {}).duplicate(true)
	opened_chests = data.get("opened_chests", {}).duplicate(true)
	discovered_maps = data.get("discovered_maps", {}).duplicate(true)
	defeated_bosses = data.get("defeated_bosses", {}).duplicate(true)
	completed_duels = data.get("completed_duels", {}).duplicate(true)
	completed_wars = data.get("completed_wars", {}).duplicate(true)
	cooking_wins = int(data.get("cooking_wins", 0))
	dice_winnings = int(data.get("dice_winnings", 0))
	soren_mercy_defends = int(data.get("soren_mercy_defends", 0))
	ending_unlocked = str(data.get("ending_unlocked", ""))
	var loaded_diff: String = str(data.get("difficulty", "classic"))
	if loaded_diff in ["story", "classic", "tactician"]:
		difficulty = loaded_diff
	else:
		difficulty = "classic"
