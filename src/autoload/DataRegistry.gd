extends Node
## Loads, caches, and indexes all JSON game databases from res://data/.

var stars: Dictionary = {}              # star_id -> dict
var stars_ordered: Array = []           # sorted by star_number 1..108
var star_recruitment: Dictionary = {}   # star_id -> node dict
var story_graph: Dictionary = {}        # full story_graph.json
var chapters: Dictionary = {}           # chapter_id -> dict
var endings: Dictionary = {}            # ending_id -> dict
var world_graph: Dictionary = {}        # full world_graph.json
var maps: Dictionary = {}               # map_id -> meta dict
var map_blueprints: Dictionary = {}     # map_id -> compiled tile/entity map dict
var runes: Dictionary = {}              # rune_id -> dict
var unite_attacks: Array = []           # list of unite dicts (base + extended)
var side_quests: Array = []             # 24 regional side quests
var monster_hunts: Array = []           # 12 regional elite monster hunt contracts
var items: Dictionary = {}              # item_id -> dict
var enemies: Dictionary = {}            # enemy_id -> dict
var encounters: Dictionary = {}         # zone_id -> dict
var battle_barks: Dictionary = {}       # star_barks & role_barks combat lines
var ambient_barks: Dictionary = {}      # star_id -> {default, late_war} Fortress Alabaster whispers
var act_heralds: Dictionary = {}        # act ("1".."4") -> Array of Fortress Alabaster herald whispers
var duels: Dictionary = {}              # duel_id -> dict
var war_battles: Dictionary = {}        # war_id -> dict
var castle_tiers: Array = []            # 4 tier dicts
var cooking_recipes: Array = []         # recipe dicts
var cooking_judges: Array = []          # judge dicts
var cooking_rivals: Array = []          # 6 escalating Iron Skillet rivals
var world_codex: Array = []             # 12 historical lore essays
var old_books: Array = []               # 12 collectible Old Books volumes
var region_atlas: Array = []            # Clara Meridian's 7-region political & strategic atlas
var suggestion_box: Array = []          # 48 Fortress Alabaster Suggestion Box letters
var theater_plays: Array = []           # 4 Fortress Alabaster Theater plays
var crafting_recipes: Array = []        # 18 Fortress Alabaster Workshop alchemy, armory & rune recipes
var caravan_missions: Array = []        # 12 Fortress Alabaster regional expedition & caravan dispatches
var achievements: Array = []            # 24 Hall of Embers campaign achievements & medals
var card_game: Dictionary = {}          # Banner & Crown 3x3 tabletop card game (24 cards + 6 rivals)
var shops: Dictionary = {}              # shop_id -> dict
var blacksmith_tiers: Array = []        # weapon sharpening levels 1..16
var trade_routes: Array = []            # regional trade post routes
var dialogues: Dictionary = {}          # scene_id -> dialogue dict
var loaded: bool = false


func _ready() -> void:
	load_all()


func load_all() -> void:
	stars.clear()
	stars_ordered.clear()
	star_recruitment.clear()
	chapters.clear()
	endings.clear()
	maps.clear()
	map_blueprints.clear()
	runes.clear()
	unite_attacks.clear()
	side_quests.clear()
	monster_hunts.clear()
	items.clear()
	enemies.clear()
	encounters.clear()
	battle_barks.clear()
	ambient_barks.clear()
	act_heralds.clear()
	duels.clear()
	war_battles.clear()
	castle_tiers.clear()
	cooking_recipes.clear()
	cooking_judges.clear()
	cooking_rivals.clear()
	world_codex.clear()
	old_books.clear()
	region_atlas.clear()
	suggestion_box.clear()
	theater_plays.clear()
	crafting_recipes.clear()
	caravan_missions.clear()
	achievements.clear()
	card_game.clear()
	shops.clear()
	blacksmith_tiers.clear()
	dialogues.clear()

	# 108 Stars
	var stars_doc = _read_json("res://data/characters/stars_108.json")
	for s in stars_doc.get("stars", []):
		stars[s["id"]] = s
		stars_ordered.append(s)
	stars_ordered.sort_custom(func(a, b): return int(a.get("star_number", 0)) < int(b.get("star_number", 0)))

	# Star recruitment graph
	var rec_doc = _read_json("res://data/graphs/star_recruitment_graph.json")
	for n in rec_doc.get("nodes", []):
		star_recruitment[n["star_id"]] = n

	# Story graph
	story_graph = _read_json("res://data/graphs/story_graph.json")
	for ch in story_graph.get("chapters", []):
		chapters[ch["id"]] = ch
	for ed in story_graph.get("endings", []):
		endings[ed["id"]] = ed

	# World graph
	world_graph = _read_json("res://data/graphs/world_graph.json")
	for m in world_graph.get("maps", []):
		maps[m["id"]] = m

	# Combat data
	for r in _read_json("res://data/combat/runes.json").get("runes", []):
		runes[r["id"]] = r
	unite_attacks = _read_json("res://data/combat/unite_attacks.json").get("unite_attacks", [])
	var ext_unites: Array = _read_json("res://data/combat/unite_attacks_extended.json").get("unite_attacks", [])
	unite_attacks.append_array(ext_unites)
	side_quests = _read_json("res://data/quests/side_quests.json").get("side_quests", [])
	var hunts_v: Variant = _read_json("res://data/quests/monster_hunts.json").get("hunts", [])
	if typeof(hunts_v) == TYPE_ARRAY:
		monster_hunts = hunts_v as Array
	for it in _read_json("res://data/combat/items.json").get("items", []):
		items[it["id"]] = it
	for en in _read_json("res://data/combat/enemies.json").get("enemies", []):
		enemies[en["id"]] = en
	encounters = _read_json("res://data/combat/encounters.json").get("encounters", {})
	battle_barks = _read_json("res://data/combat/battle_barks.json")

	# Duels & Army War
	for dl in _read_json("res://data/duels/duels.json").get("duels", []):
		duels[dl["id"]] = dl
	for wb in _read_json("res://data/army/war_battles.json").get("war_battles", []):
		war_battles[wb["id"]] = wb

	# Castle & Shops
	castle_tiers = _read_json("res://data/castle/castle_tiers.json").get("tiers", [])
	var cook_doc = _read_json("res://data/castle/cooking_recipes.json")
	cooking_recipes = cook_doc.get("recipes", [])
	cooking_judges = cook_doc.get("judges", [])
	cooking_rivals = _read_json("res://data/castle/cooking_rivals.json").get("rivals", [])
	world_codex = _read_json("res://data/lore/world_codex.json").get("entries", [])
	var old_books_v: Variant = _read_json("res://data/lore/old_books.json").get("books", [])
	if typeof(old_books_v) == TYPE_ARRAY:
		old_books = old_books_v as Array
	var atlas_v: Variant = _read_json("res://data/lore/region_atlas.json").get("regions", [])
	if typeof(atlas_v) == TYPE_ARRAY:
		region_atlas = atlas_v as Array
	suggestion_box = _read_json("res://data/castle/suggestion_box.json").get("letters", [])
	theater_plays = _read_json("res://data/castle/theater_plays.json").get("plays", [])
	var craft_v: Variant = _read_json("res://data/castle/crafting_recipes.json").get("recipes", [])
	if typeof(craft_v) == TYPE_ARRAY:
		crafting_recipes = craft_v as Array
	var caravan_v: Variant = _read_json("res://data/castle/caravan_missions.json").get("missions", [])
	if typeof(caravan_v) == TYPE_ARRAY:
		caravan_missions = caravan_v as Array
	var ach_v: Variant = _read_json("res://data/castle/achievements.json").get("achievements", [])
	if typeof(ach_v) == TYPE_ARRAY:
		achievements = ach_v as Array
	card_game = _read_json("res://data/castle/card_game.json")
	var amb_doc: Dictionary = _read_json("res://data/castle/ambient_barks.json")
	var amb_stars_v: Variant = amb_doc.get("star_barks", {})
	if typeof(amb_stars_v) == TYPE_DICTIONARY:
		ambient_barks = amb_stars_v as Dictionary
	var amb_heralds_v: Variant = amb_doc.get("act_heralds", {})
	if typeof(amb_heralds_v) == TYPE_DICTIONARY:
		act_heralds = amb_heralds_v as Dictionary
	var shops_doc = _read_json("res://data/castle/shops.json")
	for sh in shops_doc.get("shops", []):
		shops[sh["id"]] = sh
	blacksmith_tiers = shops_doc.get("blacksmith_curve", shops_doc.get("blacksmith_tiers", []))
	trade_routes = shops_doc.get("trade_routes", [])

	# Load all dialogue files recursively
	_load_dialogues_recursive("res://data/dialogue")
	# Load all compiled map blueprints
	_load_maps_dir("res://data/world/maps")
	loaded = true


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var txt: String = FileAccess.get_file_as_string(path)
	if txt.is_empty():
		return {}
	var parser: JSON = JSON.new()
	if parser.parse(txt) == OK:
		var parsed: Variant = parser.data
		if typeof(parsed) == TYPE_DICTIONARY:
			return parsed as Dictionary
	push_warning("DataRegistry: Expected Dictionary in %s" % path)
	return {}


func _load_dialogues_recursive(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if not fname.begins_with("."):
			var full := dir_path.path_join(fname)
			if dir.current_is_dir():
				_load_dialogues_recursive(full)
			elif fname.ends_with(".json"):
				var doc := _read_json(full)
				var scenes = doc.get("scenes", doc.get("dialogues", []))
				if typeof(scenes) == TYPE_ARRAY:
					for sc in scenes:
						if typeof(sc) == TYPE_DICTIONARY and sc.has("id"):
							dialogues[sc["id"]] = sc
				elif typeof(scenes) == TYPE_DICTIONARY:
					for k in scenes.keys():
						dialogues[k] = scenes[k]
		fname = dir.get_next()
	dir.list_dir_end()


func _load_maps_dir(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if fname.ends_with(".json"):
			var doc := _read_json(dir_path.path_join(fname))
			if doc.has("id"):
				map_blueprints[doc["id"]] = doc
		fname = dir.get_next()
	dir.list_dir_end()


func get_star(star_id: String) -> Dictionary:
	return stars.get(star_id, {})


func get_region_dossier_for_map(map_id: String) -> Dictionary:
	if map_id == "":
		return {}
	for reg_v in region_atlas:
		if typeof(reg_v) != TYPE_DICTIONARY:
			continue
		var reg: Dictionary = reg_v as Dictionary
		var mids_v: Variant = reg.get("map_ids", [])
		if typeof(mids_v) == TYPE_ARRAY:
			var mids: Array = mids_v as Array
			for mid_v in mids:
				if str(mid_v) == map_id:
					return reg
	return {}


func _extract_bark_line(entry: Dictionary, kind: String) -> String:
	if kind == "victory_quip" or kind == "victory_quips":
		var quips_v: Variant = entry.get("victory_quips", [])
		if typeof(quips_v) == TYPE_ARRAY:
			var quips: Array = quips_v as Array
			if not quips.is_empty():
				var pick_idx: int = randi() % quips.size()
				return str(quips[pick_idx])
		return str(entry.get("victory_quip", ""))
	var val_v: Variant = entry.get(kind, "")
	if typeof(val_v) == TYPE_ARRAY:
		var arr: Array = val_v as Array
		if not arr.is_empty():
			return str(arr[randi() % arr.size()])
		return ""
	return str(val_v)


func get_star_bark(star_id: String, kind: String) -> String:
	var star_barks_v: Variant = battle_barks.get("star_barks", {})
	if typeof(star_barks_v) == TYPE_DICTIONARY:
		var star_barks_dict: Dictionary = star_barks_v as Dictionary
		var entry_v: Variant = star_barks_dict.get(star_id, {})
		if typeof(entry_v) == TYPE_DICTIONARY and not (entry_v as Dictionary).is_empty():
			var star_line: String = _extract_bark_line(entry_v as Dictionary, kind)
			if star_line != "":
				return star_line

	var star_def: Dictionary = get_star(star_id)
	var role: String = str(star_def.get("role", "vanguard")).to_lower()
	var role_barks_v: Variant = battle_barks.get("role_barks", {})
	if typeof(role_barks_v) == TYPE_DICTIONARY:
		var role_barks_dict: Dictionary = role_barks_v as Dictionary
		var role_entry_v: Variant = role_barks_dict.get(role, role_barks_dict.get("vanguard", {}))
		if typeof(role_entry_v) == TYPE_DICTIONARY and not (role_entry_v as Dictionary).is_empty():
			var role_line: String = _extract_bark_line(role_entry_v as Dictionary, kind)
			if role_line != "":
				return role_line

	match kind:
		"boss_intro":
			return "Hold the line! Under the Ashen Banner, we do not yield!"
		"low_hp":
			return "Not done yet... I can still stand!"
		_:
			return "Another step toward peace along the Silver-Weir."


func get_ambient_bark(star_id: String, act: int = 1) -> String:
	if star_id == "":
		return ""
	var entry_v: Variant = ambient_barks.get(star_id, {})
	if typeof(entry_v) != TYPE_DICTIONARY:
		return ""
	var entry: Dictionary = entry_v as Dictionary
	if entry.is_empty():
		return ""
	var key: String = "late_war" if act >= 3 else "default"
	var line: String = str(entry.get(key, ""))
	if line == "" and key != "default":
		line = str(entry.get("default", ""))
	return line


func get_act_herald_barks(act: int) -> Array:
	var clamped_act: int = clampi(act, 1, 4)
	var lines_v: Variant = act_heralds.get(str(clamped_act), [])
	if typeof(lines_v) == TYPE_ARRAY:
		return (lines_v as Array).duplicate()
	return []


func get_portrait_texture(character_id: String) -> Texture2D:
	var path := "res://assets/art/portraits/portrait_%s.png" % character_id
	if ResourceLoader.exists(path):
		return load(path)
	var fallback := "res://assets/art/portraits/portrait_kaelen.png"
	if ResourceLoader.exists(fallback):
		return load(fallback)
	return null


func get_backdrop_texture(backdrop_id: String) -> Texture2D:
	var path := "res://assets/art/backdrops/%s.png" % backdrop_id
	if ResourceLoader.exists(path):
		return load(path)
	var fallback := "res://assets/art/backdrops/bg_meadow_border.png"
	if ResourceLoader.exists(fallback):
		return load(fallback)
	return null


func get_cg_texture(cg_id: String) -> Texture2D:
	var path := "res://assets/art/cgs/%s.png" % cg_id
	if ResourceLoader.exists(path):
		return load(path)
	return null
