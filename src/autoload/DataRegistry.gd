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
var duels: Dictionary = {}              # duel_id -> dict
var war_battles: Dictionary = {}        # war_id -> dict
var castle_tiers: Array = []            # 4 tier dicts
var cooking_recipes: Array = []         # recipe dicts
var cooking_judges: Array = []          # judge dicts
var cooking_rivals: Array = []          # 6 escalating Iron Skillet rivals
var world_codex: Array = []             # 12 historical lore essays
var old_books: Array = []               # 12 collectible Old Books volumes
var suggestion_box: Array = []          # 48 Fortress Alabaster Suggestion Box letters
var theater_plays: Array = []           # 4 Fortress Alabaster Theater plays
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
	duels.clear()
	war_battles.clear()
	castle_tiers.clear()
	cooking_recipes.clear()
	cooking_judges.clear()
	cooking_rivals.clear()
	world_codex.clear()
	old_books.clear()
	suggestion_box.clear()
	theater_plays.clear()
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
	suggestion_box = _read_json("res://data/castle/suggestion_box.json").get("letters", [])
	theater_plays = _read_json("res://data/castle/theater_plays.json").get("plays", [])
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
	var txt := FileAccess.get_file_as_string(path)
	if txt.is_empty():
		return {}
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed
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
