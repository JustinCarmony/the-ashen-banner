class_name DuelEngine
extends RefCounted
## Iconic Suikoden II 1v1 Tactical Duel engine (Attack / Defend / Wild Attack + Tells + True Ending Mercy).

const DUEL_BESTIARY_BOSS_MAP: Dictionary = {
	"duel_01": "boss_red_lantern_captain",
	"duel_03": "boss_catacomb_plague_lord",
	"duel_05": "boss_malakor_vanguard",
	"duel_06": "boss_cassian_falk",
	"duel_07": "boss_soren_crown",
}

var duel_id: String = ""
var duel_data: Dictionary = {}
var player_hp: int = 100
var player_max_hp: int = 100
var player_atk: int = 24
var enemy_hp: int = 100
var enemy_max_hp: int = 100
var enemy_atk: int = 22
var round_num: int = 0
var next_enemy_stance: String = "attack"
var next_enemy_tell: String = ""
var consecutive_mercy_defends: int = 0
var mercy_threshold: int = 0
var outcome: String = "ongoing"   # ongoing | victory | defeat | mercy_true_ending
var rng := RandomNumberGenerator.new()


func _init(seed_val: int = 0) -> void:
	if seed_val != 0:
		rng.seed = seed_val
	else:
		rng.randomize()


func start_duel(p_duel_id: String) -> bool:
	if not DataRegistry.duels.has(p_duel_id):
		return false
	duel_id = p_duel_id
	duel_data = DataRegistry.duels[p_duel_id]
	var k_stats := GameState.get_character_stats("kaelen")
	player_max_hp = max(120, int(k_stats["max_hp"]) * 2)
	player_hp = player_max_hp
	player_atk = max(20, int(k_stats["str"]))
	enemy_max_hp = int(duel_data.get("hp", 180))
	enemy_hp = enemy_max_hp
	enemy_atk = int(duel_data.get("atk", 24))
	mercy_threshold = int(duel_data.get("true_ending_mercy_defends", duel_data.get("special_flags", {}).get("true_ending_mercy_defends", 0)))
	consecutive_mercy_defends = 0
	round_num = 0
	outcome = "ongoing"
	prepare_next_round()
	return true


func prepare_next_round() -> Dictionary:
	round_num += 1
	var stances := ["attack", "defend", "wild"]
	next_enemy_stance = stances[rng.randi() % stances.size()]
	var tells: Array = duel_data.get("tells", {}).get(next_enemy_stance, ["...!"])
	next_enemy_tell = str(tells[rng.randi() % tells.size()])
	return {"round": round_num, "tell": next_enemy_tell, "enemy_stance": next_enemy_stance}


func resolve_round(player_stance: String) -> Dictionary:
	if outcome != "ongoing":
		return {"outcome": outcome}

	# Check True Ending Mercy condition in Final Duel (defend 3 consecutive rounds with all 108 Stars!)
	if mercy_threshold > 0 and player_stance == "defend":
		consecutive_mercy_defends += 1
		GameState.soren_mercy_defends = consecutive_mercy_defends
		if consecutive_mercy_defends >= mercy_threshold and GameState.is_all_108_stars_recruited():
			outcome = "mercy_true_ending"
			GameState.completed_duels[duel_id] = "mercy_true_ending"
			GameState.set_flag("flag_true_ending_mercy", true)
			_record_duel_bestiary_victory()
			return {
				"round": round_num,
				"player_stance": player_stance,
				"enemy_stance": next_enemy_stance,
				"player_damage_taken": 0,
				"enemy_damage_taken": 0,
				"clash_text": "Kaelen lowers his blades a third time. Warm light erupts from the 108 Oaths—the Twin Seals shatter their ancient curse!",
				"outcome": outcome,
			}
	else:
		consecutive_mercy_defends = 0

	var p_dmg_taken := 0
	var e_dmg_taken := 0
	var clash_text := ""

	# Authentic Suikoden II Duel Triangle:
	# Attack > Wild (Wild takes 1.6x, player takes light graze)
	# Wild > Defend (Breaks guard! Defend takes 1.9x!)
	# Defend > Attack (Perfect Counter-Parry! Attacker takes 1.4x, defender takes 0!)
	if player_stance == next_enemy_stance:
		if player_stance == "defend":
			clash_text = "Both duelists circle cautiously, weapons locked in silence."
		elif player_stance == "wild":
			e_dmg_taken = int(player_atk * 1.45)
			p_dmg_taken = int(enemy_atk * 1.35)
			clash_text = "Reckless fury collides! Sparks erupt as both fighters trade brutal blows!"
		else:
			e_dmg_taken = int(player_atk * 0.85)
			p_dmg_taken = int(enemy_atk * 0.80)
			clash_text = "Steel rings against steel in an even exchange!"
	elif player_stance == "attack" and next_enemy_stance == "wild":
		e_dmg_taken = int(player_atk * 1.65)
		p_dmg_taken = int(enemy_atk * 0.25)
		clash_text = "Kaelen slips inside the wild swing and strikes cleanly!"
	elif player_stance == "wild" and next_enemy_stance == "defend":
		e_dmg_taken = int(player_atk * 1.95)
		clash_text = "GUARD BROKEN! Kaelen's desperate assault shatters the enemy's defense!"
	elif player_stance == "defend" and next_enemy_stance == "attack":
		e_dmg_taken = int(player_atk * 1.35)
		clash_text = "PERFECT COUNTER! Kaelen parries the strike and ripostes!"
	elif next_enemy_stance == "attack" and player_stance == "wild":
		p_dmg_taken = int(enemy_atk * 1.60)
		e_dmg_taken = int(player_atk * 0.25)
		clash_text = "Intercepted mid-lunge! %s punishes the reckless opening!" % duel_data.get("opponent_name", "Rival")
	elif next_enemy_stance == "wild" and player_stance == "defend":
		p_dmg_taken = int(enemy_atk * 1.85)
		clash_text = "%s's ferocious blow smashes straight through Kaelen's guard!" % duel_data.get("opponent_name", "Rival")
	elif next_enemy_stance == "defend" and player_stance == "attack":
		p_dmg_taken = int(enemy_atk * 1.30)
		clash_text = "%s parries cleanly and answers with a sharp counter!" % duel_data.get("opponent_name", "Rival")

	enemy_hp = max(0, enemy_hp - e_dmg_taken)
	player_hp = max(0, player_hp - p_dmg_taken)

	if enemy_hp <= 0:
		outcome = "victory"
		GameState.completed_duels[duel_id] = "victory"
		_record_duel_bestiary_victory()
	elif player_hp <= 0:
		outcome = "defeat"

	var result := {
		"round": round_num,
		"player_stance": player_stance,
		"enemy_stance": next_enemy_stance,
		"player_damage_taken": p_dmg_taken,
		"enemy_damage_taken": e_dmg_taken,
		"player_hp": player_hp,
		"enemy_hp": enemy_hp,
		"clash_text": clash_text,
		"outcome": outcome,
	}
	if outcome == "ongoing":
		prepare_next_round()
	return result


func _record_duel_bestiary_victory() -> void:
	var boss_ids: Array[String] = []
	var opp_id: String = str(duel_data.get("opponent_id", "")).strip_edges()
	if opp_id != "" and DataRegistry.enemies.has(opp_id):
		boss_ids.append(opp_id)
	var mapped_id: String = str(DUEL_BESTIARY_BOSS_MAP.get(duel_id, "")).strip_edges()
	if mapped_id != "" and DataRegistry.enemies.has(mapped_id) and not boss_ids.has(mapped_id):
		boss_ids.append(mapped_id)
	for bid in boss_ids:
		GameState.set_flag("defeated_enemy_" + bid, true)
		GameState.defeated_bosses[bid] = true
