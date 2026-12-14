extends Node
## Canonical mutable runtime state for The Ashen Banner (party, 108 Stars, flags, inventory, castle, clock).

const MAX_PARTY_SIZE := 6
const MAX_FORMATION_PRESETS: int = 3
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
# 3 saved 6-slot party formation presets (each entry is [] when empty or a 6-element Array of star_ids)
var formation_presets: Array = [[], [], []]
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
	army_name = "The Ashen Banner"
	text_speed = 1.0
	battle_auto_mode = "off"
	recruited_stars.clear()
	roster_state.clear()
	party_formation = ["", "", "", "", "", ""]
	formation_presets = [[], [], []]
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
	if star_id != "balthazar_appraise":
		var rec_node_v: Variant = DataRegistry.star_recruitment.get(star_id, null)
		if typeof(rec_node_v) == TYPE_DICTIONARY:
			var rec_node: Dictionary = rec_node_v as Dictionary
			if str(rec_node.get("method", "")) == "item_delivery":
				var req_item_v: Variant = rec_node.get("requires_item", null)
				if req_item_v != null:
					var req_item: String = str(req_item_v)
					if req_item != "" and has_item(req_item):
						remove_item(req_item, 1)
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
	# Auto-place in party with smart Front/Back row slotting if open slot and battle playable
	var star_def: Dictionary = DataRegistry.stars[star_id]
	if star_def.get("playable_in_battle", true):
		_auto_place_recruited_star(star_id, star_def)
	return true


func _auto_place_recruited_star(star_id: String, star_def: Dictionary) -> void:
	if party_formation.has(star_id):
		return
	var open_front: int = -1
	for fi in range(3):
		if party_formation[fi] == "":
			open_front = fi
			break
	var open_back: int = -1
	for bi in range(3, MAX_PARTY_SIZE):
		if party_formation[bi] == "":
			open_back = bi
			break
	if open_front == -1 and open_back == -1:
		return

	var rng: String = str(star_def.get("weapon_range", "S")).to_upper()
	var role: String = str(star_def.get("role", "")).to_lower()
	var prefers_back: bool = (rng == "L") or (role in ["healer", "mage", "strategist", "archer"])

	if prefers_back:
		if open_back != -1:
			party_formation[open_back] = star_id
		else:
			party_formation[open_front] = star_id
	elif rng == "S":
		if open_front != -1:
			party_formation[open_front] = star_id
		else:
			# Front row (0..2) is full and back row (3..5) has space: swap an L/M-range frontliner
			# (preferring L-range / caster / strategist, then any M-range hero, scanning 2..0)
			# into Back Row so the S-range recruit can actually melee attack from Front Row!
			var swap_idx: int = -1
			for fi in range(2, -1, -1):
				var fsid: String = party_formation[fi]
				var fdef_v: Variant = DataRegistry.stars.get(fsid, {})
				var fdef: Dictionary = fdef_v as Dictionary if typeof(fdef_v) == TYPE_DICTIONARY else {}
				var frng: String = str(fdef.get("weapon_range", "S")).to_upper()
				var frole: String = str(fdef.get("role", "")).to_lower()
				if frng == "L" or (frng == "M" and frole in ["healer", "mage", "strategist", "archer"]):
					swap_idx = fi
					break
			if swap_idx == -1:
				for fi in range(2, -1, -1):
					var fsid: String = party_formation[fi]
					var fdef_v: Variant = DataRegistry.stars.get(fsid, {})
					var fdef: Dictionary = fdef_v as Dictionary if typeof(fdef_v) == TYPE_DICTIONARY else {}
					if str(fdef.get("weapon_range", "S")).to_upper() == "M":
						swap_idx = fi
						break
			if swap_idx != -1:
				party_formation[open_back] = party_formation[swap_idx]
				party_formation[swap_idx] = star_id
			else:
				party_formation[open_back] = star_id
	else:
		if open_front != -1:
			party_formation[open_front] = star_id
		else:
			party_formation[open_back] = star_id
	EventBus.party_changed.emit()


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

	# Fortress Alabaster Rest Morale Temporary HP Bonus (applied via Inn / Bathhouse rest)
	var raw_rest_hp: Variant = st.get("rest_temp_hp", 0)
	var rest_temp_hp: int = 0
	if typeof(raw_rest_hp) == TYPE_INT:
		rest_temp_hp = maxi(0, raw_rest_hp as int)
	elif typeof(raw_rest_hp) == TYPE_FLOAT:
		var rest_f: float = raw_rest_hp as float
		if not is_nan(rest_f) and not is_inf(rest_f):
			rest_temp_hp = maxi(0, int(rest_f))
	if rest_temp_hp > 0:
		max_hp += rest_temp_hp

	# 4-tier Suikoden MP charges scale from MAG and level
	var mp1 := clampi(int(mag_v / 9) + int(lv / 6), 1, 9)
	var mp2 := clampi(int((mag_v - 10) / 12) + int(lv / 10), 0, 9)
	var mp3 := clampi(int((mag_v - 22) / 16) + int(lv / 16), 0, 7)
	var mp4 := clampi(int((mag_v - 38) / 22) + int(lv / 24), 0, 5)
	if star_id == "kaelen" and (has_flag("flag_seal_of_ember_awakened") or has_flag("flag_seal_ember_awakened")):
		mp1 = maxi(mp1, 4)
		mp2 = maxi(mp2, 3)
		mp3 = maxi(mp3, 2)
		mp4 = maxi(mp4, 1)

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
	var base_xp: int = maxi(0, xp_amount)
	var xp_bonus_pct: float = float(get_castle_morale_bonuses().get("xp_bonus_pct", 0.0))
	var final_xp: int = base_xp
	if base_xp > 0 and xp_bonus_pct > 0.0:
		final_xp = int(round(float(base_xp) * (1.0 + xp_bonus_pct)))
	# Classic Suikoden Rubber-Band XP: 1000 XP per level!
	st["xp"] = int(st.get("xp", 0)) + final_xp
	while int(st["xp"]) >= 1000 and int(st["level"]) < MAX_LEVEL:
		st["xp"] -= 1000
		st["level"] = int(st["level"]) + 1
		levels_gained += 1
	recalculate_character_stats(star_id, levels_gained > 0)
	return levels_gained


func award_party_xp(xp_amount: int) -> Dictionary:
	var gained: Dictionary = {}
	for sid in get_active_party_ids():
		gained[sid] = award_xp(sid, xp_amount)
	return gained


func get_castle_morale_bonuses() -> Dictionary:
	var bonuses: Dictionary = {
		"army_atk_bonus": 0,
		"army_def_bonus": 0,
		"shop_discount_pct": 0.0,
		"rest_temp_hp_bonus": 0,
		"xp_bonus_pct": 0.0,
	}
	if castle_tier <= 0:
		return bonuses
	var matched: Dictionary = {}
	var highest_tier: int = 0
	var highest_entry: Dictionary = {}
	for td_v in DataRegistry.castle_tiers:
		if typeof(td_v) != TYPE_DICTIONARY:
			continue
		var td: Dictionary = td_v as Dictionary
		var t_num: int = int(td.get("tier", 0))
		if t_num > highest_tier:
			highest_tier = t_num
			highest_entry = td
		if t_num == castle_tier:
			matched = td
			break
	if matched.is_empty() and not highest_entry.is_empty():
		matched = highest_entry
	var mb_v: Variant = matched.get("morale_bonuses", {})
	if typeof(mb_v) == TYPE_DICTIONARY:
		var mb: Dictionary = mb_v as Dictionary
		bonuses["army_atk_bonus"] = int(mb.get("army_atk_bonus", 0))
		bonuses["army_def_bonus"] = int(mb.get("army_def_bonus", 0))
		bonuses["shop_discount_pct"] = clampf(float(mb.get("shop_discount_pct", 0.0)), 0.0, 0.5)
		bonuses["rest_temp_hp_bonus"] = maxi(0, int(mb.get("rest_temp_hp_bonus", mb.get("rest_temp_hp", 0))))
		bonuses["xp_bonus_pct"] = maxf(0.0, float(mb.get("xp_bonus_pct", 0.0)))
	return bonuses


func get_shop_discount_pct() -> float:
	return float(get_castle_morale_bonuses().get("shop_discount_pct", 0.0))


func get_discounted_price(base_price: int) -> int:
	if base_price <= 0:
		return base_price
	var disc: float = get_shop_discount_pct()
	if disc <= 0.0:
		return base_price
	return maxi(1, int(round(float(base_price) * (1.0 - disc))))


func apply_rest_morale_bonus() -> int:
	var temp_hp: int = int(get_castle_morale_bonuses().get("rest_temp_hp_bonus", 0))
	for sid in party_formation:
		if sid != "":
			_ensure_roster_entry(sid)
			roster_state[sid]["rest_temp_hp"] = temp_hp
	for sid in roster_state.keys():
		var st_v: Variant = roster_state.get(sid, {})
		if typeof(st_v) == TYPE_DICTIONARY:
			(st_v as Dictionary)["rest_temp_hp"] = temp_hp
	heal_party_full()
	return temp_hp


func is_star_on_dispatch(star_id: String) -> bool:
	if star_id == "":
		return false
	return has_flag("dispatch_star_busy_" + star_id)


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
		if is_star_on_dispatch(star_id):
			return false
		if not DataRegistry.stars.get(star_id, {}).get("playable_in_battle", true):
			return false
		# Swap with displaced ally if already in party so no active ally is silently dropped
		var prev_idx: int = -1
		for i in range(MAX_PARTY_SIZE):
			if party_formation[i] == star_id:
				prev_idx = i
				break
		if prev_idx != -1:
			if prev_idx == slot_idx:
				return true
			var displaced: String = party_formation[slot_idx]
			party_formation[prev_idx] = displaced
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
			"icon": "◆",
			"description": "+10% Front-Row DEF",
			"requirement": "3 Front-Row Vanguard / Lancer / Artisan",
			"bonuses": {"front_def_pct": 0.10},
		},
		{
			"id": "silver_volley",
			"name": "Silver Volley",
			"icon": "⚔",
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


func get_formation_preset_count(slot_idx: int) -> int:
	if slot_idx < 0 or slot_idx >= MAX_FORMATION_PRESETS or slot_idx >= formation_presets.size():
		return 0
	var preset_v: Variant = formation_presets[slot_idx]
	if typeof(preset_v) != TYPE_ARRAY:
		return 0
	var preset_arr: Array = preset_v as Array
	var count: int = 0
	for sid_v in preset_arr:
		if str(sid_v) != "":
			count += 1
	return count


func save_formation_preset(slot_idx: int) -> bool:
	if slot_idx < 0 or slot_idx >= MAX_FORMATION_PRESETS:
		return false
	while formation_presets.size() < MAX_FORMATION_PRESETS:
		formation_presets.append([])
	var snapshot: Array = ["", "", "", "", "", ""]
	for i in range(mini(MAX_PARTY_SIZE, party_formation.size())):
		snapshot[i] = str(party_formation[i])
	formation_presets[slot_idx] = snapshot
	return true


func load_formation_preset(slot_idx: int) -> Dictionary:
	if slot_idx < 0 or slot_idx >= MAX_FORMATION_PRESETS or slot_idx >= formation_presets.size():
		return {"ok": false, "loaded_count": 0, "preset_idx": slot_idx}
	var preset_v: Variant = formation_presets[slot_idx]
	if typeof(preset_v) != TYPE_ARRAY:
		return {"ok": false, "loaded_count": 0, "preset_idx": slot_idx}
	var preset_arr: Array = preset_v as Array
	if preset_arr.is_empty():
		return {"ok": false, "loaded_count": 0, "preset_idx": slot_idx}

	var new_form: Array[String] = ["", "", "", "", "", ""]
	var seen: Dictionary = {}
	var loaded_count: int = 0
	var limit: int = mini(MAX_PARTY_SIZE, preset_arr.size())
	for i in range(limit):
		var sid: String = str(preset_arr[i])
		if sid == "" or seen.has(sid):
			continue
		if not recruited_stars.has(sid) or not DataRegistry.stars.has(sid):
			continue
		if is_star_on_dispatch(sid):
			continue
		var sdef_v: Variant = DataRegistry.stars.get(sid, {})
		var sdef: Dictionary = sdef_v as Dictionary if typeof(sdef_v) == TYPE_DICTIONARY else {}
		if not bool(sdef.get("playable_in_battle", true)):
			continue
		seen[sid] = true
		new_form[i] = sid
		loaded_count += 1

	if loaded_count == 0:
		return {"ok": false, "loaded_count": 0, "preset_idx": slot_idx}

	party_formation = new_form
	EventBus.party_changed.emit()
	return {"ok": true, "loaded_count": loaded_count, "preset_idx": slot_idx}


func _compute_star_combat_power(star_id: String) -> float:
	_ensure_roster_entry(star_id)
	var st_v: Variant = roster_state.get(star_id, {})
	var st: Dictionary = st_v as Dictionary if typeof(st_v) == TYPE_DICTIONARY else {}
	var calc: Dictionary = get_character_stats(star_id)
	var lv: int = int(st.get("level", 1))
	var wlv: int = int(st.get("weapon_level", 1))
	var max_hp: float = float(int(calc.get("max_hp", 40)))
	var str_v: float = float(int(calc.get("str", 10)))
	var def_v: float = float(int(calc.get("def", 8)))
	var mag_v: float = float(int(calc.get("mag", 8)))
	var mdef_v: float = float(int(calc.get("mdef", 8)))
	var spd_v: float = float(int(calc.get("spd", 10)))
	var skl_v: float = float(int(calc.get("skl", 10)))
	var lck_v: float = float(int(calc.get("lck", 10)))
	return (
		float(lv) * 25.0
		+ float(wlv) * 8.0
		+ max_hp * 0.35
		+ str_v * 1.4
		+ mag_v * 1.4
		+ def_v * 1.1
		+ mdef_v * 1.0
		+ spd_v * 1.1
		+ skl_v * 0.8
		+ lck_v * 0.5
	)


func auto_sort_optimal_party() -> Dictionary:
	var candidates: Array[Dictionary] = []
	var candidate_map: Dictionary = {}
	for s_v in DataRegistry.stars_ordered:
		if typeof(s_v) != TYPE_DICTIONARY:
			continue
		var sdef: Dictionary = s_v as Dictionary
		var sid: String = str(sdef.get("id", ""))
		if sid == "" or not recruited_stars.has(sid):
			continue
		if is_star_on_dispatch(sid):
			continue
		if not bool(sdef.get("playable_in_battle", true)):
			continue
		var entry: Dictionary = {
			"id": sid,
			"role": str(sdef.get("role", "")).to_lower(),
			"range": str(sdef.get("weapon_range", "S")).to_upper(),
			"power": _compute_star_combat_power(sid),
		}
		candidates.append(entry)
		candidate_map[sid] = entry

	if candidates.is_empty():
		return {
			"ok": false,
			"formation": party_formation.duplicate(),
			"active_auras": get_active_formation_auras(),
		}

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: float = float(a.get("power", 0.0))
		var pb: float = float(b.get("power", 0.0))
		if not is_equal_approx(pa, pb):
			return pa > pb
		return str(a.get("id", "")) < str(b.get("id", ""))
	)

	var total_target: int = mini(MAX_PARTY_SIZE, candidates.size())
	var target_front: int = 3
	var target_back: int = 3
	if total_target == 5:
		target_front = 3
		target_back = 2
	elif total_target == 4:
		target_front = 2
		target_back = 2
	elif total_target == 3:
		target_front = 2
		target_back = 1
	elif total_target == 2:
		target_front = 2
		target_back = 0
	elif total_target == 1:
		target_front = 1
		target_back = 0

	var front: Array[String] = []
	var back: Array[String] = []
	var used: Dictionary = {}
	var has_support: bool = false

	# 1. Prioritize Kaelen in Front Row (slot 0)
	var has_kaelen: bool = candidate_map.has("kaelen")
	if has_kaelen and front.size() < target_front:
		front.append("kaelen")
		used["kaelen"] = true

	# 2. Aim for Twin-Seal Resonance & Balanced Banner support anchor
	if has_kaelen and target_back > 0 and candidate_map.has("mireille") and not used.has("mireille"):
		back.append("mireille")
		used["mireille"] = true
		has_support = true
	elif has_kaelen and candidate_map.has("liora") and not used.has("liora") and front.size() < target_front:
		front.append("liora")
		used["liora"] = true

	# Ensure at least 1 Healer / Strategist / Support for Balanced Banner
	if not has_support and target_back > 0 and back.size() < target_back:
		for c in candidates:
			var cid: String = str(c["id"])
			if used.has(cid):
				continue
			var role: String = str(c["role"])
			var rng: String = str(c["range"])
			if role in ["healer", "strategist"] and rng in ["L", "M"]:
				back.append(cid)
				used[cid] = true
				has_support = true
				break
	if not has_support and target_back > 0 and back.size() < target_back:
		for c in candidates:
			var cid: String = str(c["id"])
			if used.has(cid):
				continue
			var role: String = str(c["role"])
			var rng: String = str(c["range"])
			if role in ["healer", "strategist", "support"] and rng in ["L", "M"]:
				back.append(cid)
				used[cid] = true
				has_support = true
				break

	# 3. Fill Front Row (slots 0..2): S/M Vanguards, Lancers, Artisans first (triggers Iron Phalanx)
	for c in candidates:
		if front.size() >= target_front:
			break
		var cid: String = str(c["id"])
		if used.has(cid):
			continue
		var role: String = str(c["role"])
		var rng: String = str(c["range"])
		if role in ["vanguard", "lancer", "artisan"] and rng in ["S", "M"]:
			front.append(cid)
			used[cid] = true

	# 4. Fill Back Row (slots 3..5): L/M Healers, Mages, Archers, Strategists first (triggers Silver Volley)
	for c in candidates:
		if back.size() >= target_back:
			break
		var cid: String = str(c["id"])
		if used.has(cid):
			continue
		var role: String = str(c["role"])
		var rng: String = str(c["range"])
		if role in ["healer", "mage", "archer", "strategist"] and rng in ["L", "M"]:
			back.append(cid)
			used[cid] = true

	# 5. Front Row fallbacks: S range first, then M range non-casters, then any remaining
	for c in candidates:
		if front.size() >= target_front:
			break
		var cid: String = str(c["id"])
		if used.has(cid):
			continue
		if str(c["range"]) == "S":
			front.append(cid)
			used[cid] = true
	for c in candidates:
		if front.size() >= target_front:
			break
		var cid: String = str(c["id"])
		if used.has(cid):
			continue
		if str(c["range"]) == "M":
			front.append(cid)
			used[cid] = true

	# 6. Back Row fallbacks: L range first, then M range
	for c in candidates:
		if back.size() >= target_back:
			break
		var cid: String = str(c["id"])
		if used.has(cid):
			continue
		if str(c["range"]) == "L":
			back.append(cid)
			used[cid] = true
	for c in candidates:
		if back.size() >= target_back:
			break
		var cid: String = str(c["id"])
		if used.has(cid):
			continue
		if str(c["range"]) == "M":
			back.append(cid)
			used[cid] = true

	# 7. Final fill if any target slot still open
	for c in candidates:
		if front.size() + back.size() >= total_target:
			break
		var cid: String = str(c["id"])
		if used.has(cid):
			continue
		if front.size() < target_front:
			front.append(cid)
			used[cid] = true
		elif back.size() < target_back:
			back.append(cid)
			used[cid] = true

	var new_form: Array[String] = ["", "", "", "", "", ""]
	for f_idx in range(mini(3, front.size())):
		new_form[f_idx] = front[f_idx]
	for b_idx in range(mini(3, back.size())):
		new_form[3 + b_idx] = back[b_idx]

	party_formation = new_form
	EventBus.party_changed.emit()
	var active_auras: Array = get_active_formation_auras()
	return {
		"ok": true,
		"formation": party_formation.duplicate(),
		"active_auras": active_auras,
	}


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
	var v: Variant = flags.get(flag_name, false)
	match typeof(v):
		TYPE_BOOL:
			return v as bool
		TYPE_INT:
			return (v as int) != 0
		TYPE_FLOAT:
			return (v as float) != 0.0
		TYPE_STRING:
			return not (v as String).is_empty()
		_:
			return false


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
		"formation_presets": formation_presets.duplicate(true),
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
		"battle_auto_mode": battle_auto_mode,
		"text_speed": text_speed,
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
	if get_active_party_ids().is_empty() and not recruited_stars.is_empty():
		var fill_idx: int = 0
		if recruited_stars.has("kaelen"):
			party_formation[fill_idx] = "kaelen"
			fill_idx += 1
		for sid_k in recruited_stars.keys():
			if fill_idx >= MAX_PARTY_SIZE:
				break
			var sid_s: String = str(sid_k).strip_edges()
			if sid_s == "" or party_formation.has(sid_s):
				continue
			var sdef_v: Variant = DataRegistry.stars.get(sid_s, {})
			var sdef: Dictionary = sdef_v as Dictionary if typeof(sdef_v) == TYPE_DICTIONARY else {}
			var playable_v: Variant = sdef.get("playable_in_battle", true)
			if typeof(playable_v) == TYPE_BOOL and not (playable_v as bool):
				continue
			party_formation[fill_idx] = sid_s
			fill_idx += 1
	formation_presets = [[], [], []]
	var raw_presets_v: Variant = data.get("formation_presets", null)
	if typeof(raw_presets_v) == TYPE_ARRAY:
		var raw_presets: Array = raw_presets_v as Array
		for p_idx in range(mini(MAX_FORMATION_PRESETS, raw_presets.size())):
			var slot_v: Variant = raw_presets[p_idx]
			if typeof(slot_v) == TYPE_ARRAY:
				var src_arr: Array = slot_v as Array
				if src_arr.is_empty():
					formation_presets[p_idx] = []
				else:
					var cleaned: Array = ["", "", "", "", "", ""]
					for s_idx in range(mini(MAX_PARTY_SIZE, src_arr.size())):
						cleaned[s_idx] = str(src_arr[s_idx])
					formation_presets[p_idx] = cleaned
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
	var loaded_auto: String = str(data.get("battle_auto_mode", "off")).strip_edges().to_lower()
	if loaded_auto in ["off", "smart", "attack"]:
		battle_auto_mode = loaded_auto
	else:
		battle_auto_mode = "off"
	var raw_ts: Variant = data.get("text_speed", 1.0)
	if typeof(raw_ts) == TYPE_FLOAT or typeof(raw_ts) == TYPE_INT:
		var ts_f: float = float(raw_ts)
		if not is_nan(ts_f) and not is_inf(ts_f):
			text_speed = clampf(ts_f, 0.5, 3.0)
		else:
			text_speed = 1.0
	else:
		text_speed = 1.0
