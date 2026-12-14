class_name CastleFacilityUI
extends CanvasLayer
## Interactive Overlays for Fortress Alabaster & Town Facilities:
## Inn, Shop, Regional Trade Post, Blacksmith Lv 1-16, Fortress Workshop & Synthesis (Alchemy / Armory / Rune Synthesis), Fortress Dispatches (12 Regional Expeditions), Rune Master, Detective Nyx, Cooking Showdown, Crown-Dice, Bathhouse, Fortress Theater, Fortress Bounty Board (12 Elite Monster Hunts), Castle Library (CG Gallery, 78-Entry Bestiary, World Codex, 12 Old Books, 36 Heaven Star Bonds, 40-Track Music Hall), War Room, 4-Tier Boss Rush Arena, Tablet of 108 Stars.

signal closed()
signal campfire_scene_requested(scene_id: String)

const CHAPTER_CAMPFIRE_SCENES: Dictionary = {
	"ch00_prologue": "dlg_ch00_prologue_campfire",
	"ch01_willow_pact": "dlg_ch01_willow_pact_campfire",
	"ch02_sunken_seals": "dlg_ch02_sunken_seals_campfire",
	"ch03_sunhaven_betrayal": "dlg_ch03_sunhaven_betrayal_campfire",
	"ch04_the_ashen_banner": "dlg_ch04_the_ashen_banner_campfire",
	"ch05_senate_of_vipers": "dlg_ch05_senate_of_vipers_campfire",
	"ch06_mist_of_mirefen": "dlg_ch06_mist_of_mirefen_campfire",
	"ch07_bell_of_highspire": "dlg_ch07_bell_of_highspire_campfire",
	"ch08_iron_and_ember": "dlg_ch08_iron_and_ember_campfire",
	"ch09_crown_of_blood": "dlg_ch09_crown_of_blood_campfire",
	"ch10_scourge_of_malakor": "dlg_ch10_campfire_council",
	"ch16_eve_of_ironcrown": "dlg_ch16_stargazers_vigil",
}

const FOUNDING_MEMORY_IDS: Array[String] = [
	"recruit_kaelen",
	"recruit_liora",
]

const BONDS_DIR_PATH: String = "res://data/dialogue/bonds"
const TabletopCardGameScript = preload("res://src/castle/TabletopCardGame.gd")
const BOND_DATA_PATHS: Array[String] = [
	"res://data/dialogue/bonds/core_18_bonds.json",
	"res://data/dialogue/bonds/heaven_19_36_bonds.json",
]

const ARENA_BOSS_TRIALS: Array[Dictionary] = [
	{
		"tier": 1,
		"id": "arena_trial_1",
		"flag": "flag_arena_trial_1",
		"claimed_flag": "flag_arena_trial_1_claimed",
		"tier_label": "Tier I • Bronze Trial",
		"title": "Bronze Trial — Border Vanguard",
		"short_name": "Bronze",
		"subtitle": "The Reliquary Warden & Sunhaven Aqueduct Hydra",
		"enemies": ["boss_reliquary_warden", "boss_aqueduct_hydra"],
		"recommended_level": 15,
		"prize_potch": 2500,
		"prize_rune": "",
		"prize_flag": "",
		"prize_label": "2,500 Potch",
		"trophy": "◆",
		"backdrop": "bg_sunken_reliquary",
		"bgm": "bgm_battle_boss",
		"accent": Color(0.84, 0.56, 0.30, 1.0),
	},
	{
		"tier": 2,
		"id": "arena_trial_2",
		"flag": "flag_arena_trial_2",
		"claimed_flag": "flag_arena_trial_2_claimed",
		"tier_label": "Tier II • Silver Trial",
		"title": "Silver Trial — Senate & Marsh Champions",
		"short_name": "Silver",
		"subtitle": "Grand Inquisitor Krell & Mirefen Bog Leviathan",
		"enemies": ["boss_undercroft_inquisitor", "boss_marsh_leviathan"],
		"recommended_level": 28,
		"prize_potch": 6000,
		"prize_rune": "rune_double_beat",
		"prize_flag": "",
		"prize_label": "6,000 Potch + Double-Beat Rune (Rare Rune)",
		"trophy": "◈",
		"backdrop": "bg_mirefen_marsh",
		"bgm": "bgm_battle_boss",
		"accent": Color(0.76, 0.85, 0.94, 1.0),
	},
	{
		"tier": 3,
		"id": "arena_trial_3",
		"flag": "flag_arena_trial_3",
		"claimed_flag": "flag_arena_trial_3_claimed",
		"tier_label": "Tier III • Gold Trial",
		"title": "Gold Trial — Northern Titans",
		"short_name": "Gold",
		"subtitle": "Cinderpeak Forge Colossus & The Glacier Archon",
		"enemies": ["boss_foundry_colossus", "boss_glacier_archon"],
		"recommended_level": 48,
		"prize_potch": 15000,
		"prize_rune": "rune_thunder",
		"prize_flag": "",
		"prize_label": "15,000 Potch + Thunder Rune (High-Tier Rune)",
		"trophy": "★",
		"backdrop": "bg_frostwatch_glacier",
		"bgm": "bgm_battle_boss",
		"accent": Color(1.0, 0.84, 0.34, 1.0),
	},
	{
		"tier": 4,
		"id": "arena_trial_4",
		"flag": "flag_arena_trial_4",
		"claimed_flag": "flag_arena_trial_4_claimed",
		"tier_label": "Tier IV • Sovereign Trial",
		"title": "Sovereign Trial — The Covenant Dragon",
		"short_name": "Sovereign",
		"subtitle": "Ashen Sky Dragon (Lv.60 Superboss)",
		"enemies": ["boss_covenant_dragon"],
		"recommended_level": 60,
		"prize_potch": 50000,
		"prize_rune": "",
		"prize_flag": "flag_sovereign_champion_banner",
		"prize_label": "50,000 Potch + Sovereign Champion Banner",
		"trophy": "♛",
		"backdrop": "bg_vault_of_covenants",
		"bgm": "bgm_superboss_dragon",
		"accent": Color(0.96, 0.34, 0.44, 1.0),
	},
]

const LIBRARY_CG_ENTRIES: Array[Dictionary] = [
	{"id": "cg_title_banner", "title": "The Ashen Banner", "unlock_act": 0},
	{"id": "cg_red_lantern_leap", "title": "Night of the Red Lanterns", "unlock_act": 0},
	{"id": "cg_twin_seals", "title": "Awakening of the Twin Covenant Seals", "unlock_act": 1},
	{"id": "cg_raising_banner", "title": "Raising the Ashen Banner", "unlock_act": 1},
	{"id": "cg_night_raid_vanguard", "title": "Night Raid of the Iron Vanguard", "unlock_act": 3, "unlock_flag": "flag_night_raid_completed"},
	{"id": "cg_soren_coronation", "title": "Soren's Iron Coronation", "unlock_act": 2, "unlock_flag": "flag_soren_crowned_emperor"},
	{"id": "cg_siege_ironcrown", "title": "The Siege of Ironcrown", "unlock_act": 4, "unlock_flag": "flag_war_08_completed"},
	{"id": "cg_final_duel", "title": "The Final Oath at Willow Shrine", "unlock_act": 4, "unlock_flag": "flag_duel_07_resolved"},
	{"id": "cg_world_map", "title": "Map of the Silver-Weir Basin", "unlock_act": 0},
	{"id": "cg_ending_true_108", "title": "True Ending: Where 108 Stars Gather", "unlock_ending": "ending_true_108"},
	{"id": "cg_ending_normal", "title": "Ending: Dawn Over Orenthia", "unlock_ending": "ending_normal"},
	{"id": "cg_ending_bad", "title": "Ending: The Burden Abandoned", "unlock_ending": "ending_bad"},
]

const FACILITY_EMBLEMS: Dictionary = {
	"card_game": "res://assets/art/ui/icon_card_banner.png",
	"fishing": "res://assets/art/ui/icon_fishing_koi.png",
	"suggestion_box": "res://assets/art/ui/icon_suggestion_letter.png",
	"theater": "res://assets/art/ui/icon_theater_masks.png",
	"blacksmith": "res://assets/art/ui/icon_forge_hammer.png",
	"bounty_board": "res://assets/art/ui/icon_bounty_skull.png",
	"crafting": "res://assets/art/ui/icon_alchemy_flask.png",
	"medals": "res://assets/art/ui/icon_medal_starlight.png",
}

const CHINCHIRORIN_RIVALS: Array = [
	{
		"id": "pip",
		"name": "Dockhand Pip",
		"title": "Friendly Novice",
		"portrait": "pippin_oar",
		"min_wager": 100,
		"max_wager": 500,
		"wagers": [100, 250, 500],
		"accent": Color(0.46, 0.86, 0.64, 1.0),
		"quote": "Go easy on me, Captain — first bowl's warm from the harbor hearth!",
	},
	{
		"id": "bram",
		"name": "Quartermaster Bram",
		"title": "Veteran Roller",
		"portrait": "arthur_quarter",
		"min_wager": 500,
		"max_wager": 2000,
		"wagers": [500, 1000, 2000],
		"accent": Color(0.95, 0.76, 0.36, 1.0),
		"quote": "Three casts, steady wrist — let's hear those ivory bones clatter on oak!",
	},
	{
		"id": "seraphina",
		"name": "High-Roller Seraphina",
		"title": "Champion Shark",
		"portrait": "seraphina",
		"min_wager": 2000,
		"max_wager": 5000,
		"wagers": [2000, 3500, 5000],
		"accent": Color(0.86, 0.48, 1.0, 1.0),
		"quote": "High stakes only, Commander. Beat my bowl and claim the High-Roller Crown.",
	},
]

const MUSIC_LINER_NOTES: Dictionary = {
	"bgm_title": "Solo French horn, bowed cello, and harp arpeggios introduce Kaelen's Ashen Banner leitmotif against distant battlefield embers.",
	"bgm_prologue_lanterns": "Delicate 3/4 acoustic lute, wooden flute, and muted strings evoke the final quiet festival before the border war ignites.",
	"bgm_overworld": "Bright Celtic fiddle, marching snare, and brass countermelody carry the company across Orenthia's sunlit roads.",
	"bgm_overworld_war": "Driving minor-key strings, war drums, and low trombones underscore a realm fractured by Vaelor's advance.",
	"bgm_castle_t1": "Sparse chamber harp and wistful oboe echo through the weathered marble arches of newly claimed Fortress Alabaster.",
	"bgm_castle_t2": "Warm clarinet, plucked lute, and steady hand-drums bloom as masons, smiths, and early Stars awaken the keep.",
	"bgm_castle_t3": "Jubilant strings, tambourine, and brass flourishes celebrate a thriving river citadel bustling with markets and laughter.",
	"bgm_castle_t4": "Full symphony orchestra, triumphant horns, and chiming bells crown Fortress Alabaster with all 108 Stars united.",
	"bgm_town_peaceful": "Pastoral acoustic guitar, pastoral flute, and warm accordion paint the unhurried rhythm of village hearths.",
	"bgm_port_sunhaven": "Breezy 6/8 mandolin, concertina, and gull-bright tin whistle dance along Sunhaven's sunlit harbor piers.",
	"bgm_senate_city": "Stately harpsichord, pizzicato strings, and measured bassoon trace the whispered intrigues of the Marble Senate.",
	"bgm_highland_frost": "Airy B-Dorian wind-flute, crystalline celesta, and sweeping cello drift across Silverfrost's windswept passes.",
	"bgm_abbey_choir": "Reverent modal choir, pipe organ pedals, and tolling sanctuary bells guard the ancient First Seal.",
	"bgm_tavern_dice": "Lively 6/8 fiddle, clapping bodhran, and clinking percussion fuel late-night Chinchirorin bowls in Dante's Tavern.",
	"bgm_cooking_showdown": "Frantic xylophone, brass stabs, and sizzling cymbal crashes score Hai Yo's iron-skillet culinary duels.",
	"bgm_dungeon_ruins": "Hollow stone marimba, low bass clarinet, and echoing harp drips descend into the flooded Reliquary vaults.",
	"bgm_dungeon_cavern": "Smoldering Phrygian bowed bass, anvil chimes, and taut timpani rumble beneath volcanic obsidian caverns.",
	"bgm_dungeon_marsh": "Haunting Eb-Dorian alto flute, misty tremolo strings, and muted chimes wind through the Ashfen fog.",
	"bgm_imperial_palace": "Imperious pipe organ, iron-shod snare cadence, and searing brass proclaim Vaelor's gilded throne hall.",
	"bgm_battle_normal": "Razor-sharp fiddle ostinato, snare rolls, and heroic horn calls drive standard 6-hero skirmishes across the frontier.",
	"bgm_battle_boss": "Relentless double-time strings, choir accents, and blazing trumpets clash against Vaelor's deadliest warlords.",
	"bgm_battle_raid_vanguard": "Pounding war taiko, urgent brass fanfares, and twin-party unison motifs surge through multi-party raid assaults.",
	"bgm_duel_oath": "Tense shakuhachi breath, solitary taiko beats, and piercing solo violin frame one-on-one duels of honor.",
	"bgm_war_drums": "Rolling kettle drums, field fifes, and sweeping brass chords command battalions across the tactical war grid.",
	"bgm_war_desperate": "Furious minor brass, urgent choral stabs, and thunderous percussion rally the line at the darkest siege breach.",
	"bgm_theme_soren": "Noble yet conflicted solo cello and muted French horn mirror Soren's torn loyalty between brotherhood and empire.",
	"bgm_theme_liora": "Tender 3/4 piano, soaring violin, and golden harp embody Liora's steadfast vow beneath the Willow Shrine.",
	"bgm_tragedy": "Weeping solo oboe, spare piano chords, and hushed strings linger in the quiet aftermath of irreparable loss.",
	"bgm_hope_reunion": "Luminous strings, swelling horn harmonies, and warm chimes lift the dawn as separated comrades reunite.",
	"bgm_final_boss": "Apocalyptic full choir, organ thunder, and dual-rune brass motifs collide in the Eclipse of the Twin Seals.",
	"bgm_victory": "Exuberant trumpet fanfare, sparkling glockenspiel, and brisk strings salute every hard-won battlefield triumph.",
	"bgm_gameover": "Somber lone horn and fading string harmonics lower the crimson banner in quiet elegy.",
	"bgm_true_ending": "Radiant D-major strings, interwoven character leitmotifs, and soaring choir unite all 108 Stars in peace.",
	"bgm_epilogue_108": "Nostalgic 3/4 music-box celesta, acoustic guitar, and warm orchestra turn the final pages of the Roll Call.",
	"bgm_willow_shrine_memory": "Gossamer harp, solitary bamboo flute, and bittersweet string harmonies recall Kaelen, Soren, and Liora's childhood oath.",
	"bgm_malakor_theme": "Brooding low brass, jagged harpsichord runs, and sinister cello herald Prince Malakor's ruthless ambition.",
	"bgm_elena_war_room": "Crisp pizzicato strings, methodical woodwinds, and subtle snare ticks chart Elena's midnight strategic councils.",
	"bgm_cinderpeak_forge": "Rhythmic hammer-on-anvil percussion, gritty fiddle, and Dorian brass glow with Cinderpeak's molten steel.",
	"bgm_sunhaven_tavern": "Rollicking 6/8 lute, warm accordion, and foot-stomping bass welcome sailors and wanderers to Sunhaven's lanterns.",
	"bgm_superboss_dragon": "Blistering 164-BPM string runs, sky-splitting brass, and thunderous choir challenge the mythic Ashen Dragon.",
}

const LIBRARY_TAB_ORDER: Array[String] = [
	"cg",
	"bestiary",
	"codex",
	"books",
	"bonds",
	"music",
	"medals",
]

var castle_engine: CastleEngine = CastleEngine.new()
var _frame: PanelContainer
var _title_emblem: TextureRect = null
var _title: Label
var _scroll: ScrollContainer = null
var _body: VBoxContainer
var _close_btn: Button
var _in_library: bool = false
var _library_tab_buttons: Dictionary = {}
var _suppress_clear_refocus: bool = false
var _dice_rival_id: String = "pip"
var _dice_win_streak: int = 0
var _dice_last_round: Dictionary = {}
var _dice_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _music_auto_cycle: bool = false
var _music_auto_timer: float = 0.0
var _cook_app: String = ""
var _cook_main: String = ""
var _cook_des: String = ""
var _cook_rival_box: VBoxContainer = null
var _cook_result_box: VBoxContainer = null
var _cook_reveal_token: int = 0
var _cook_skip_reveal: bool = false
var _detective_status_filter: String = "unrecruited" # unrecruited | recruited | all
var _detective_region_filter: String = "ALL"
var _library_tab: String = "cg"
var _selected_book_id: String = ""
var _book_page_idx: int = 0
var _bestiary_filter: String = "all"
var _music_filter: String = "all"
var _medals_filter: String = "all" # all | earned | locked
var _letter_filter: String = "all" # all | unread | comedy | hearth | tactics | clue | heartbreak
var _selected_letter_id: String = ""
var _audio_manifest_tracks: Array[Dictionary] = []
var _audio_manifest_loaded: bool = false
var _blacksmith_feedback: String = ""
var _blacksmith_feedback_color: Color = UITheme.TEXT_GOLD
var _shop_feedback: String = ""
var _shop_feedback_color: Color = UITheme.TEXT_GOLD
var _harvest_feedback: String = ""
var _harvest_feedback_color: Color = UITheme.HP_GREEN
var _theater_mode: String = "lobby" # lobby | casting | performance | review
var _theater_play_id: String = ""
var _theater_cast: Dictionary = {} # role_id -> star_id
var _theater_picking_role: String = ""
var _theater_beat_idx: int = 0
var _theater_reactions: Array[Dictionary] = []
var _theater_last_result: Dictionary = {}
var _bounty_filter: String = "all" # all | available | unclaimed | cleared
var _bounty_feedback: Array[String] = []
var _crafting_filter: String = "all" # all | apothecary | armory | rune_synthesis
var _crafting_feedback: String = ""
var _crafting_feedback_color: Color = UITheme.HP_GREEN
var _rune_master_feedback: String = ""
var _rune_master_feedback_color: Color = UITheme.TEXT_GOLD
var _rune_target_slot_by_star: Dictionary = {}
var _dispatch_filter: String = "all" # all | ready | active | available | cleared
var _dispatch_picking_mission: String = ""
var _dispatch_draft_squad: Array[String] = []
var _dispatch_feedback: String = ""
var _dispatch_feedback_color: Color = UITheme.HP_GREEN
var _dispatch_last_report: String = ""
var _unite_codex_filter: String = "all" # all | in_party | recruited | bonded
var _unite_codex_feedback: String = ""
var _unite_codex_feedback_color: Color = UITheme.HP_GREEN
var _unite_codex_return_to: String = "" # "" | arena | library
var _card_game_ui: TabletopCardGameScript = null
var _card_game_return_to: String = "" # "" | dice | inn
var _atlas_return_to: String = "" # "" | war_room | library


func _ready() -> void:
	layer = 45
	_dice_rng.randomize()
	_build_ui()
	visible = false


func _process(delta: float) -> void:
	if visible and _library_tab == "music" and _music_auto_cycle:
		_music_auto_timer -= delta
		if _music_auto_timer <= 0.0:
			_step_music_track(1)


func _exit_tree() -> void:
	_music_auto_cycle = false
	_music_auto_timer = 0.0
	_cook_reveal_token += 1


static func get_facility_emblem_paths() -> Dictionary:
	return FACILITY_EMBLEMS.duplicate()


static func get_chinchirorin_rivals() -> Array:
	return CHINCHIRORIN_RIVALS.duplicate(true)


static func evaluate_chinchirorin_hand(dice: Array) -> Dictionary:
	if dice.size() < 3:
		return {
			"rank": 0,
			"name": "No Hand (Reroll)",
			"mult": 1,
			"point": 0,
			"is_bust": false,
			"is_storm": false,
			"is_triple": false,
		}
	var sorted_dice: Array[int] = [int(dice[0]), int(dice[1]), int(dice[2])]
	sorted_dice.sort()
	var a: int = sorted_dice[0]
	var b: int = sorted_dice[1]
	var c: int = sorted_dice[2]

	if a == 1 and b == 1 and c == 1:
		return {
			"rank": 100,
			"name": "Triple Ones Grand Jackpot (1-1-1)",
			"mult": 5,
			"point": 0,
			"is_bust": false,
			"is_storm": false,
			"is_triple": true,
		}
	if a == b and b == c:
		return {
			"rank": 80 + a,
			"name": "Triple %ds (%d-%d-%d)" % [a, a, a, a],
			"mult": 3,
			"point": a,
			"is_bust": false,
			"is_storm": false,
			"is_triple": true,
		}
	if a == 4 and b == 5 and c == 6:
		return {
			"rank": 70,
			"name": "Storm 4-5-6",
			"mult": 2,
			"point": 0,
			"is_bust": false,
			"is_storm": true,
			"is_triple": false,
		}
	if a == 1 and b == 2 and c == 3:
		return {
			"rank": -10,
			"name": "Bust 1-2-3",
			"mult": 2,
			"point": 0,
			"is_bust": true,
			"is_storm": false,
			"is_triple": false,
		}
	if a == b:
		return {
			"rank": 10 + c,
			"name": "Point %d" % c,
			"mult": 1,
			"point": c,
			"is_bust": false,
			"is_storm": false,
			"is_triple": false,
		}
	if b == c:
		return {
			"rank": 10 + a,
			"name": "Point %d" % a,
			"mult": 1,
			"point": a,
			"is_bust": false,
			"is_storm": false,
			"is_triple": false,
		}
	return {
		"rank": 0,
		"name": "No Hand (Reroll)",
		"mult": 1,
		"point": 0,
		"is_bust": false,
		"is_storm": false,
		"is_triple": false,
	}


static func get_music_liner_note(track_id: String, category: String = "", title: String = "") -> String:
	if MUSIC_LINER_NOTES.has(track_id):
		return str(MUSIC_LINER_NOTES[track_id])
	var cat_l: String = category.to_lower()
	match cat_l:
		"castle":
			return "Warm chamber strings and ceremonial brass celebrating the growing hearth of Fortress Alabaster."
		"town":
			return "Acoustic lute, woodwinds, and rustic rhythm capturing everyday life across Orenthia's settlements."
		"battle", "duel":
			return "Driving strings, martial percussion, and blazing brass motifs scored for decisive clashes of steel."
		"war":
			return "Thunderous war drums and sweeping orchestral horns commanding banners across the field."
		"dungeon", "field":
			return "Atmospheric modal woodwinds and shadowy low strings charting Orenthia's wilds and forgotten ruins."
		"story", "character", "ending", "sacred":
			return "Expressive solo melodies and intimate harmonies weaving the bonds and sacrifices of the 108 Stars."
		"minigame":
			return "Spirited tavern percussion and playful folk phrasing accompanying Fortress Alabaster's pastimes."
		_:
			return "Orchestral leitmotif arranged for %s in The Ashen Banner original soundtrack." % (title if title != "" else track_id)


func _make_emblem_icon(path: String, size_px: int = 36) -> TextureRect:
	var tr: TextureRect = TextureRect.new()
	tr.custom_minimum_size = Vector2(float(size_px), float(size_px))
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if path != "" and ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is Texture2D:
			tr.texture = res as Texture2D
	return tr


func _set_header_emblem(emblem_key: String) -> void:
	if _title_emblem == null:
		return
	var path: String = str(FACILITY_EMBLEMS.get(emblem_key, ""))
	if path != "" and ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is Texture2D:
			_title_emblem.texture = res as Texture2D
			_title_emblem.visible = true
			return
	_title_emblem.texture = null
	_title_emblem.visible = false


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.02, 0.05, 0.80)
	add_child(bg)

	_frame = PanelContainer.new()
	UITheme.style_panel(_frame)
	_frame.anchor_left = 0.05
	_frame.anchor_right = 0.95
	_frame.anchor_top = 0.05
	_frame.anchor_bottom = 0.95
	_frame.offset_left = 0
	_frame.offset_right = 0
	_frame.offset_top = 0
	_frame.offset_bottom = 0
	add_child(_frame)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_frame.add_child(vb)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	vb.add_child(top)
	_title_emblem = _make_emblem_icon("", 34)
	_title_emblem.visible = false
	top.add_child(_title_emblem)
	_title = UITheme.make_label("Facility", 22, UITheme.TEXT_GOLD)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.clip_text = true
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(_title)

	_close_btn = Button.new()
	_close_btn.text = "Close [Esc]"
	_close_btn.custom_minimum_size = Vector2(128, 40)
	UITheme.style_button(_close_btn, UITheme.BORDER_CRIMSON)
	_close_btn.pressed.connect(_close)
	top.add_child(_close_btn)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	_scroll.add_child(_body)


func _handle_facility_input(event: InputEvent) -> bool:
	if not visible or not is_inside_tree():
		return false
	if _card_game_ui != null and is_instance_valid(_card_game_ui) and _card_game_ui.visible:
		return false
	if _in_library:
		var is_prev_tab: bool = false
		var is_next_tab: bool = false
		if event.is_action_pressed("ui_page_up"):
			is_prev_tab = true
		elif event.is_action_pressed("ui_page_down"):
			is_next_tab = true
		elif event is InputEventKey:
			var ke_tab: InputEventKey = event as InputEventKey
			if ke_tab.pressed and not ke_tab.echo:
				if ke_tab.keycode == KEY_Q or ke_tab.physical_keycode == KEY_Q:
					is_prev_tab = true
				elif ke_tab.keycode == KEY_E or ke_tab.physical_keycode == KEY_E:
					is_next_tab = true
		elif event is InputEventJoypadButton:
			var jb_tab: InputEventJoypadButton = event as InputEventJoypadButton
			if jb_tab.pressed:
				if jb_tab.button_index == JOY_BUTTON_LEFT_SHOULDER:
					is_prev_tab = true
				elif jb_tab.button_index == JOY_BUTTON_RIGHT_SHOULDER:
					is_next_tab = true
		if is_prev_tab:
			_cycle_library_tab(-1)
			get_viewport().set_input_as_handled()
			return true
		if is_next_tab:
			_cycle_library_tab(1)
			get_viewport().set_input_as_handled()
			return true
	if not _in_library and _scroll != null and is_instance_valid(_scroll):
		if event.is_action_pressed("ui_page_up"):
			_scroll.scroll_vertical = maxi(0, _scroll.scroll_vertical - 240)
			get_viewport().set_input_as_handled()
			return true
		if event.is_action_pressed("ui_page_down"):
			_scroll.scroll_vertical = maxi(0, _scroll.scroll_vertical + 240)
			get_viewport().set_input_as_handled()
			return true
	var is_cancel: bool = event.is_action_pressed("cancel") or event.is_action_pressed("ui_cancel")
	if not is_cancel and event is InputEventKey:
		var ke_esc: InputEventKey = event as InputEventKey
		if ke_esc.pressed and not ke_esc.echo and (ke_esc.keycode == KEY_ESCAPE or ke_esc.physical_keycode == KEY_ESCAPE):
			is_cancel = true
	if is_cancel:
		_close()
		get_viewport().set_input_as_handled()
		return true
	if (
		event.is_action_pressed("ui_up")
		or event.is_action_pressed("ui_down")
		or event.is_action_pressed("ui_left")
		or event.is_action_pressed("ui_right")
	):
		var vp: Viewport = get_viewport()
		if vp != null:
			var cur: Control = vp.gui_get_focus_owner()
			var has_body_focus: bool = (
				cur != null
				and is_instance_valid(cur)
				and not cur.is_queued_for_deletion()
				and cur.is_visible_in_tree()
				and _body != null
				and _body.is_ancestor_of(cur)
			)
			if (
				not has_body_focus
				and _scroll != null
				and is_instance_valid(_scroll)
				and _find_first_enabled_button(_body) == null
				and (event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"))
			):
				var delta_y: int = 90 if event.is_action_pressed("ui_down") else -90
				_scroll.scroll_vertical = maxi(0, _scroll.scroll_vertical + delta_y)
				vp.set_input_as_handled()
				return true
			if cur == null or not is_instance_valid(cur) or not cur.is_visible_in_tree():
				_apply_focus_first_control()
				vp.set_input_as_handled()
				return true
	return false


func _input(event: InputEvent) -> void:
	_handle_facility_input(event)


func _unhandled_input(event: InputEvent) -> void:
	_handle_facility_input(event)


func _cycle_library_tab(delta: int) -> void:
	if not visible or not _in_library or LIBRARY_TAB_ORDER.is_empty():
		return
	var cur_tab: String = "medals" if _library_tab == "achievements" else _library_tab
	var idx: int = LIBRARY_TAB_ORDER.find(cur_tab)
	if idx < 0:
		idx = 0
	var next_idx: int = (idx + delta + LIBRARY_TAB_ORDER.size()) % LIBRARY_TAB_ORDER.size()
	var next_tab: String = LIBRARY_TAB_ORDER[next_idx]
	AudioManager.play_sfx("sfx_page_turn")
	if next_tab == "books":
		_selected_book_id = ""
		_book_page_idx = 0
	if _scroll != null and is_instance_valid(_scroll):
		_scroll.scroll_vertical = 0
	_suppress_clear_refocus = true
	_open_gallery(next_tab)
	_suppress_clear_refocus = false
	call_deferred("_apply_focus_active_library_tab")


func _apply_focus_active_library_tab() -> void:
	if not visible or not is_inside_tree() or is_queued_for_deletion() or not _in_library:
		return
	if _card_game_ui != null and is_instance_valid(_card_game_ui) and _card_game_ui.visible:
		return
	var cur_tab: String = "medals" if _library_tab == "achievements" else _library_tab
	var btn_v: Variant = _library_tab_buttons.get(cur_tab, null)
	if btn_v is Button:
		var btn: Button = btn_v as Button
		if is_instance_valid(btn) and not btn.is_queued_for_deletion() and btn.is_inside_tree() and btn.visible and not btn.disabled:
			btn.grab_focus()
			return
	_apply_focus_first_control()


func _close() -> void:
	_cook_reveal_token += 1
	_music_auto_cycle = false
	_music_auto_timer = 0.0
	_in_library = false
	_library_tab_buttons.clear()
	if _card_game_ui != null and is_instance_valid(_card_game_ui):
		_card_game_ui.visible = false
	AudioManager.play_sfx("sfx_cancel")
	visible = false
	closed.emit()


func _disable_subtree_buttons(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node is BaseButton:
		var btn: BaseButton = node as BaseButton
		btn.disabled = true
		btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.focus_mode = Control.FOCUS_NONE
		for conn: Dictionary in btn.pressed.get_connections():
			var cb: Callable = conn.get("callable", Callable())
			if cb.is_valid() and btn.pressed.is_connected(cb):
				btn.pressed.disconnect(cb)
	for child in node.get_children():
		_disable_subtree_buttons(child)


func _clear() -> void:
	_cook_reveal_token += 1
	_cook_rival_box = null
	_cook_result_box = null
	_in_library = false
	_library_tab_buttons.clear()
	_set_header_emblem("")
	for c in _body.get_children():
		_disable_subtree_buttons(c)
		if c is Control:
			(c as Control).visible = false
		c.queue_free()
	if not _suppress_clear_refocus and visible and is_inside_tree():
		call_deferred("_ensure_focus_valid")


func _ensure_focus_valid() -> void:
	if not visible or not is_inside_tree() or is_queued_for_deletion():
		return
	if _card_game_ui != null and is_instance_valid(_card_game_ui) and _card_game_ui.visible:
		return
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var cur: Control = vp.gui_get_focus_owner()
	if cur != null and is_instance_valid(cur) and not cur.is_queued_for_deletion() and cur.is_visible_in_tree():
		return
	_apply_focus_first_control()


func _apply_focus_first_control() -> void:
	if not visible or not is_inside_tree() or is_queued_for_deletion():
		return
	if _card_game_ui != null and is_instance_valid(_card_game_ui) and _card_game_ui.visible:
		return
	if _in_library:
		var cur_tab: String = "medals" if _library_tab == "achievements" else _library_tab
		var tab_btn_v: Variant = _library_tab_buttons.get(cur_tab, null)
		if tab_btn_v is Button:
			var tab_btn: Button = tab_btn_v as Button
			if is_instance_valid(tab_btn) and not tab_btn.is_queued_for_deletion() and tab_btn.is_inside_tree() and tab_btn.visible and not tab_btn.disabled:
				tab_btn.grab_focus()
				return
	var first_btn: Button = _find_first_enabled_button(_body)
	if first_btn != null and is_instance_valid(first_btn) and not first_btn.is_queued_for_deletion() and first_btn.is_inside_tree():
		first_btn.grab_focus()
		return
	if _close_btn != null and is_instance_valid(_close_btn) and not _close_btn.is_queued_for_deletion() and _close_btn.is_inside_tree() and _close_btn.visible and not _close_btn.disabled:
		_close_btn.grab_focus()


func _focus_first_control() -> void:
	if not visible or not is_inside_tree():
		return
	call_deferred("_apply_focus_first_control")


func _find_first_enabled_button(node: Node) -> Button:
	if node == null:
		return null
	for child in node.get_children():
		if child.is_queued_for_deletion():
			continue
		if child is Button:
			var b: Button = child as Button
			if b.visible and not b.disabled and b.focus_mode != Control.FOCUS_NONE:
				return b
		var nested: Button = _find_first_enabled_button(child)
		if nested != null:
			return nested
	return null


func open_facility(ftype: String, meta: Dictionary = {}) -> void:
	AudioManager.play_sfx("sfx_menu_open")
	if _frame != null:
		UITheme.style_panel(_frame)
	if _close_btn != null:
		UITheme.style_button(_close_btn, UITheme.BORDER_CRIMSON)
	if _scroll != null and is_instance_valid(_scroll):
		_scroll.scroll_vertical = 0
	_harvest_feedback = ""
	visible = true
	_suppress_clear_refocus = true
	_clear()
	match ftype:
		"inn": _open_inn()
		"blacksmith":
			_blacksmith_feedback = ""
			_open_blacksmith()
		"crafting", "workshop", "alchemy":
			_crafting_feedback = ""
			var req_craft_cat: String = str(meta.get("category", ""))
			if req_craft_cat in ["all", "apothecary", "armory", "rune_synthesis"]:
				_crafting_filter = req_craft_cat
			elif ftype == "alchemy":
				_crafting_filter = "apothecary"
			else:
				_crafting_filter = "all"
			_open_crafting()
		"rune_master", "rune_shop":
			_rune_master_feedback = ""
			_open_rune_master()
		"detective": _open_detective()
		"cooking": _open_cooking()
		"dice": _open_dice()
		"bathhouse": _open_bathhouse()
		"orchard", "garden": _open_orchard()
		"gallery":
			_selected_book_id = ""
			_book_page_idx = 0
			_open_gallery()
		"bestiary": _open_gallery("bestiary")
		"music_hall": _open_gallery("music")
		"old_books", "books":
			_selected_book_id = ""
			_book_page_idx = 0
			_open_gallery("books")
		"achievements", "medals":
			_medals_filter = "all"
			_open_gallery("medals")
		"trade", "trade_post": _open_trade_post()
		"dispatches", "missions", "caravans":
			_dispatch_filter = "all"
			_dispatch_picking_mission = ""
			_dispatch_draft_squad.clear()
			_dispatch_feedback = ""
			_dispatch_last_report = ""
			_open_dispatches()
		"shop":
			_shop_feedback = ""
			_open_shop(str(meta.get("shop_id", "")))
		"tablet": _open_tablet()
		"war_room": _open_war_room()
		"atlas", "region_atlas":
			_atlas_return_to = str(meta.get("return_to", ""))
			_open_region_atlas()
		"arena": _open_arena()
		"unite_codex", "unites", "synergy":
			var req_u_filter: String = str(meta.get("filter", "all"))
			if req_u_filter in ["all", "in_party", "recruited", "bonded"]:
				_unite_codex_filter = req_u_filter
			else:
				_unite_codex_filter = "all"
			_unite_codex_feedback = ""
			_unite_codex_return_to = str(meta.get("return_to", ""))
			_open_unite_codex()
		"bounty_board", "hunts":
			_bounty_feedback.clear()
			_bounty_filter = "all"
			_open_bounty_board()
		"suggestion_box": _open_suggestion_box()
		"theater": _open_theater()
		"card_game", "banner_and_crown":
			_open_card_game("", str(meta.get("rival_id", "")))
		_: _open_inn()
	_suppress_clear_refocus = false
	_focus_first_control()


func _is_active_party_fully_rested() -> bool:
	var active_ids: Array[String] = GameState.get_active_party_ids()
	if active_ids.is_empty():
		return false
	var expected_temp_hp: int = int(GameState.get_castle_morale_bonuses().get("rest_temp_hp_bonus", 0))
	for sid: String in active_ids:
		GameState._ensure_roster_entry(sid)
		var st: Dictionary = GameState.roster_state[sid]
		var calc: Dictionary = GameState.get_character_stats(sid)
		var max_hp: int = int(calc.get("max_hp", st.get("max_hp", 1)))
		var cur_hp: int = int(st.get("hp", max_hp))
		if cur_hp <= 0 or cur_hp < max_hp:
			return false
		var cur_mp_v: Variant = st.get("mp", [0, 0, 0, 0])
		var max_mp_v: Variant = calc.get("max_mp", st.get("max_mp", [0, 0, 0, 0]))
		if cur_mp_v is Array and max_mp_v is Array:
			var cur_mp: Array = cur_mp_v as Array
			var max_mp: Array = max_mp_v as Array
			for t: int in range(mini(cur_mp.size(), max_mp.size())):
				if int(cur_mp[t]) < int(max_mp[t]):
					return false
		var statuses_v: Variant = st.get("statuses", [])
		if statuses_v is Array and not (statuses_v as Array).is_empty():
			return false
		elif statuses_v is Dictionary and not (statuses_v as Dictionary).is_empty():
			return false
		if expected_temp_hp > 0 and int(st.get("rest_temp_hp", 0)) < expected_temp_hp:
			return false
	return true


func _open_inn() -> void:
	_clear()
	_title.text = "Inn & Rest Quarters  •  %d Potch" % GameState.potch
	_body.add_child(UITheme.make_label("Rest to restore all allies' HP and 4-tier Rune Spell charges, and autosave your chronicle.", 16))
	var cur_cf: String = _get_current_chapter_campfire_id()
	var has_unplayed_cf: bool = cur_cf != "" and not GameState.has_flag("played_scene_" + cur_cf)
	var b: Button = Button.new()
	b.text = "Rest & Full Heal (Free at Fortress Alabaster / 50 Potch elsewhere)" + ("  •  ☀ Chapter Hearthside Talk Ready!" if has_unplayed_cf else "")
	UITheme.style_button(b, UITheme.BORDER_GOLD if has_unplayed_cf else UITheme.BORDER_CRIMSON)
	var rest_status_banner: PanelContainer = PanelContainer.new()
	rest_status_banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rest_status_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.08, 0.17, 0.12, 0.96), UITheme.HP_GREEN, 5, 2)
	rest_status_sb.content_margin_left = 12
	rest_status_sb.content_margin_right = 12
	rest_status_sb.content_margin_top = 7
	rest_status_sb.content_margin_bottom = 7
	rest_status_banner.add_theme_stylebox_override("panel", rest_status_sb)
	var rest_status_lbl: Label = UITheme.make_label("", 15, UITheme.HP_GREEN)
	rest_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rest_status_banner.add_child(rest_status_lbl)
	rest_status_banner.visible = false
	b.pressed.connect(func() -> void:
		if not visible:
			return
		var cost: int = 0 if GameState.current_map.begins_with("fortress_") else 50
		if cost > 0 and GameState.potch < cost:
			AudioManager.play_sfx("sfx_error")
			rest_status_lbl.add_theme_color_override("font_color", UITheme.HP_DANGER)
			rest_status_sb.border_color = UITheme.HP_DANGER
			rest_status_lbl.text = "Not enough Potch (%d Potch required to rest outside Fortress Alabaster)." % cost
			rest_status_banner.visible = true
			return
		if cost > 0 and _is_active_party_fully_rested():
			AudioManager.play_sfx("sfx_cursor")
			rest_status_lbl.add_theme_color_override("font_color", UITheme.TEXT_GOLD)
			rest_status_sb.border_color = UITheme.BORDER_GOLD
			rest_status_lbl.text = "Party is already fully rested!"
			rest_status_banner.visible = true
			return
		if GameState.add_potch(-cost):
			var temp_hp: int = GameState.apply_rest_morale_bonus()
			SaveManager.save_game(0, true)
			AudioManager.play_sfx("sfx_magic_heal")
			var cf_id: String = _get_current_chapter_campfire_id()
			if cf_id != "" and not GameState.has_flag("played_scene_" + cf_id) and DataRegistry.dialogues.has(cf_id):
				visible = false
				campfire_scene_requested.emit(cf_id)
				return
			_title.text = "Inn & Rest Quarters  •  %d Potch" % GameState.potch
			var bonus_txt: String = " (+%d Fortress Morale Temp HP!)" % temp_hp if temp_hp > 0 else ""
			rest_status_lbl.add_theme_color_override("font_color", UITheme.HP_GREEN)
			rest_status_sb.border_color = UITheme.HP_GREEN
			rest_status_lbl.text = "✓ All allies restored to peak strength!%s Chronicle autosaved." % bonus_txt
			rest_status_banner.visible = true
		else:
			AudioManager.play_sfx("sfx_error")
			rest_status_lbl.add_theme_color_override("font_color", UITheme.HP_DANGER)
			rest_status_sb.border_color = UITheme.HP_DANGER
			rest_status_lbl.text = "Not enough Potch (%d Potch required to rest outside Fortress Alabaster)." % cost
			rest_status_banner.visible = true
	)
	_body.add_child(b)
	_body.add_child(rest_status_banner)

	if cur_cf != "" and DataRegistry.dialogues.has(cur_cf):
		var sc_cf: Dictionary = DataRegistry.dialogues[cur_cf]
		var b_cf: Button = Button.new()
		var cf_tag: String = "NEW! " if not GameState.has_flag("played_scene_" + cur_cf) else "Replay: "
		b_cf.text = "☀ Hearthside Talk (%s%s)" % [cf_tag, str(sc_cf.get("title", cur_cf))]
		UITheme.style_button(b_cf, UITheme.BORDER_GOLD)
		var target_cf: String = cur_cf
		b_cf.pressed.connect(func() -> void:
			visible = false
			campfire_scene_requested.emit(target_cf)
		)
		_body.add_child(b_cf)

	var b_memories: Button = Button.new()
	b_memories.text = "☀ Hearthside Chronicle — Replay Unlocked Campfires & Vigils"
	UITheme.style_button(b_memories)
	b_memories.pressed.connect(_open_hearthside_archive)
	_body.add_child(b_memories)

	var b_trade: Button = Button.new()
	b_trade.text = "⚖ Regional Trade Post — Live Buy-Low / Sell-High Caravan Exchange"
	UITheme.style_button(b_trade, UITheme.BORDER_GOLD)
	b_trade.pressed.connect(_open_trade_post)
	_body.add_child(b_trade)

	if GameState.current_map.begins_with("fortress_"):
		_body.add_child(_build_card_game_quick_card("inn"))
		_body.add_child(_build_crafting_quick_card("all"))
		_body.add_child(_build_dispatches_quick_card())
		_body.add_child(_build_bounty_board_quick_card())
		_body.add_child(_build_theater_quick_card())
		_body.add_child(_build_orchard_harvest_card(func() -> void: _open_inn()))
		var b_bath: Button = Button.new()
		b_bath.text = "Visit Master Orlov's Cedar Bathhouse"
		UITheme.style_button(b_bath)
		b_bath.pressed.connect(_open_bathhouse)
		_body.add_child(b_bath)
		var b_arena: Button = Button.new()
		b_arena.text = "Visit Garrick's Training Arena — 4-Tier Boss Rush Gauntlet (%d/4) & Duels" % _count_arena_trials_cleared()
		UITheme.style_button(b_arena, UITheme.BORDER_GOLD)
		b_arena.pressed.connect(_open_arena)
		_body.add_child(b_arena)
		var bond_cnt: int = _load_companion_bond_scenes().size()
		var bond_lbl_n: int = bond_cnt if bond_cnt > 0 else 36
		var b_gal: Button = Button.new()
		b_gal.text = "Visit Castle Library — CG Gallery, Bestiary (78), Codex, Old Books (%d/%d), %d Bonds, Music Hall & Hall of Embers (%d/%d)" % [
			count_unlocked_old_books(), get_old_books_total(), bond_lbl_n, count_unlocked_achievements(), get_achievements_total()
		]
		UITheme.style_button(b_gal)
		b_gal.pressed.connect(func() -> void: _open_gallery("cg"))
		_body.add_child(b_gal)
		var unlocked_letters: Array[Dictionary] = get_unlocked_letters()
		var unread_letters: int = count_unread_letters()
		var total_letters: int = get_suggestion_box_letters().size()
		var b_sbox: Button = Button.new()
		b_sbox.text = "❖ Open Fortress Suggestion Box — %d / %d Letters Unlocked (%d Unread!)" % [unlocked_letters.size(), total_letters, unread_letters]
		UITheme.style_button(b_sbox, UITheme.BORDER_GOLD if unread_letters > 0 else UITheme.BORDER_CRIMSON)
		b_sbox.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_page_turn")
			_open_suggestion_box()
		)
		_body.add_child(b_sbox)


func _get_current_chapter_campfire_id() -> String:
	var cf_id: String = str(CHAPTER_CAMPFIRE_SCENES.get(GameState.current_chapter, ""))
	if cf_id != "" and DataRegistry.dialogues.has(cf_id):
		return cf_id
	return ""


func _is_campfire_scene_unlocked(chapter_id: String, scene_id: String) -> bool:
	if GameState.has_flag("played_scene_" + scene_id) or GameState.has_flag("ng_plus_unlocked"):
		return true
	var cur_ch: Dictionary = QuestGraphEngine.get_current_chapter_data()
	var req_ch: Dictionary = DataRegistry.chapters.get(chapter_id, {})
	return int(cur_ch.get("chapter_number", 0)) >= int(req_ch.get("chapter_number", 0))


func _open_hearthside_archive() -> void:
	_clear()
	_title.text = "Hearthside Chronicle — Chapter Campfires & Vigils"
	var back_b: Button = Button.new()
	back_b.text = "← Back to Inn"
	UITheme.style_button(back_b)
	back_b.pressed.connect(_open_inn)
	_body.add_child(back_b)
	_body.add_child(UITheme.make_label("Quiet campfire talks, war councils, and vigils unlocked across your campaign:", 14, UITheme.TEXT_GOLD))

	for ch_id_v in CHAPTER_CAMPFIRE_SCENES.keys():
		var ch_id: String = str(ch_id_v)
		var cf_id: String = str(CHAPTER_CAMPFIRE_SCENES[ch_id])
		if not DataRegistry.dialogues.has(cf_id):
			continue
		var sc: Dictionary = DataRegistry.dialogues[cf_id]
		var ch_meta: Dictionary = DataRegistry.chapters.get(ch_id, {})
		var ch_num: int = int(ch_meta.get("chapter_number", 0))
		var unlocked: bool = _is_campfire_scene_unlocked(ch_id, cf_id)
		var viewed: bool = GameState.has_flag("played_scene_" + cf_id)
		var btn: Button = Button.new()
		var badge: String = " [VIEWED ✓]" if viewed else (" [READY]" if unlocked else " [Unlocks Ch.%d]" % ch_num)
		btn.text = "☀ Ch.%02d — %s%s" % [ch_num, str(sc.get("title", cf_id)), badge]
		btn.disabled = not unlocked
		UITheme.style_button(btn, UITheme.BORDER_GOLD if unlocked else UITheme.BORDER_CRIMSON)
		var cap_cf: String = cf_id
		btn.pressed.connect(func() -> void:
			visible = false
			campfire_scene_requested.emit(cap_cf)
		)
		_body.add_child(btn)


func _resolve_temper_element_key(tdef: Dictionary) -> String:
	var explicit_elem: String = str(tdef.get("element", "")).strip_edges()
	if explicit_elem != "":
		var norm: String = UITheme.normalize_element_key(explicit_elem)
		if norm != "":
			return norm
	var tid: String = str(tdef.get("id", "")).strip_edges().to_lower()
	match tid:
		"ember":
			return "fire"
		"frost":
			return "ice"
		"gale":
			return "wind"
		"ironclad":
			return "earth"
		"starlight":
			return "radiant"
		_:
			return UITheme.normalize_element_key(tid)


func _open_blacksmith() -> void:
	_clear()
	_set_header_emblem("blacksmith")
	_title.text = "Torin Ironbrow's Masterwork Forge  •  %d Potch" % GameState.potch

	var active_hammer: Dictionary = castle_engine.get_active_forge_hammer()
	var next_hammer: Dictionary = castle_engine.get_next_forge_hammer()
	var max_lv: int = castle_engine.get_weapon_level_cap()
	var hammer_accent: Color = active_hammer.get("accent", UITheme.BORDER_GOLD) as Color
	var hammer_badge_txt: String = str(active_hammer.get("badge", "Tier I • Bronze Hammer"))
	var hammer_lore: String = str(active_hammer.get("lore", ""))

	# Torin Ironbrow Portrait & Active Masterwork Hammer Header Card
	var head_card: PanelContainer = PanelContainer.new()
	head_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.12, 0.09, 0.14, 0.96), hammer_accent, 6, 2))
	var head_hb: HBoxContainer = HBoxContainer.new()
	head_hb.add_theme_constant_override("separation", 12)
	head_card.add_child(head_hb)

	var torin_frame: PanelContainer = PanelContainer.new()
	torin_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.05, 0.09, 0.96), hammer_accent, 5, 2))
	torin_frame.custom_minimum_size = Vector2(74, 74)
	var torin_pt: TextureRect = TextureRect.new()
	torin_pt.custom_minimum_size = Vector2(66, 66)
	torin_pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	torin_pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	torin_pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	torin_pt.texture = DataRegistry.get_portrait_texture("torin")
	torin_frame.add_child(torin_pt)
	head_hb.add_child(torin_frame)

	var head_vb: VBoxContainer = VBoxContainer.new()
	head_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_vb.add_theme_constant_override("separation", 5)
	head_hb.add_child(head_vb)

	var title_row: HBoxContainer = HBoxContainer.new()
	title_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_theme_constant_override("separation", 8)
	title_row.add_child(_make_emblem_icon(str(FACILITY_EMBLEMS["blacksmith"]), 28))
	var smith_lbl: Label = UITheme.make_label("Master Smith Torin Ironbrow — Master Forge", 15, UITheme.TEXT_GOLD)
	smith_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	smith_lbl.clip_text = true
	smith_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_row.add_child(smith_lbl)

	var active_pill: PanelContainer = PanelContainer.new()
	var active_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.16, 0.12, 0.08, 0.98), hammer_accent, 5, 2)
	active_sb.content_margin_left = 10
	active_sb.content_margin_right = 10
	active_sb.content_margin_top = 3
	active_sb.content_margin_bottom = 3
	active_pill.add_theme_stylebox_override("panel", active_sb)
	var hammer_badge_disp: String = hammer_badge_txt.replace(" (Masterwork Peak)", "")
	active_pill.add_child(UITheme.make_label("⚔ %s" % hammer_badge_disp, 12, hammer_accent))
	title_row.add_child(active_pill)
	head_vb.add_child(title_row)

	var lore_lbl: Label = UITheme.make_label(hammer_lore, 12, UITheme.TEXT_CREAM)
	lore_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lore_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head_vb.add_child(lore_lbl)

	# 4-Hammer Progression Tier Strip
	var tier_row: HFlowContainer = HFlowContainer.new()
	tier_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tier_row.add_theme_constant_override("h_separation", 6)
	tier_row.add_theme_constant_override("v_separation", 4)
	var active_hid: String = str(active_hammer.get("id", "hammer_bronze"))
	for h_dict in castle_engine.get_forge_hammers():
		var hid: String = str(h_dict.get("id", ""))
		var unlocked: bool = castle_engine.is_forge_hammer_unlocked(h_dict)
		var is_cur: bool = (hid == active_hid)
		var h_acc: Color = h_dict.get("accent", UITheme.BORDER_GOLD) as Color
		var h_cap: int = int(h_dict.get("max_level", 6))
		var h_short: String = str(h_dict.get("short_name", "Hammer"))
		var pill: PanelContainer = PanelContainer.new()
		var psb: StyleBoxFlat = UITheme.make_panel_style(
			Color(0.20, 0.16, 0.12, 0.98) if is_cur else (Color(0.12, 0.11, 0.16, 0.94) if unlocked else Color(0.07, 0.06, 0.10, 0.85)),
			h_acc if is_cur else (Color(h_acc.r, h_acc.g, h_acc.b, 0.65) if unlocked else Color(0.32, 0.30, 0.38, 0.70)),
			4,
			2 if is_cur else 1
		)
		psb.content_margin_left = 7
		psb.content_margin_right = 7
		psb.content_margin_top = 2
		psb.content_margin_bottom = 2
		pill.add_theme_stylebox_override("panel", psb)
		var prefix: String = "★ " if is_cur else ("✓ " if unlocked else "× ")
		pill.add_child(UITheme.make_label("%s%s (Lv.%d)" % [prefix, h_short, h_cap], 11, h_acc if unlocked else UITheme.TEXT_MUTED))
		tier_row.add_child(pill)
	head_vb.add_child(tier_row)

	var hammer_foot_lbl: Label = null
	if next_hammer.is_empty():
		hammer_foot_lbl = UITheme.make_label("★ MASTERWORK PEAK ACTIVE — Starlight Hammer unlocks Weapon Lv.16 across Fortress Alabaster!", 12, UITheme.TEXT_GOLD)
	else:
		hammer_foot_lbl = UITheme.make_label(
			"Next Forge Hammer: %s (Cap Lv.%d) — Unlocks via %s" % [
				str(next_hammer.get("name", "Next Hammer")),
				int(next_hammer.get("max_level", 16)),
				str(next_hammer.get("unlock_hint", "Fortress Upgrade")),
			],
			12, UITheme.TEXT_MUTED
		)
	hammer_foot_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hammer_foot_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head_vb.add_child(hammer_foot_lbl)
	_body.add_child(head_card)
	_body.add_child(_build_crafting_quick_card("armory"))

	if _blacksmith_feedback != "":
		var fb_card: PanelContainer = PanelContainer.new()
		var fb_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.11, 0.09, 0.15, 0.96), _blacksmith_feedback_color, 5, 2)
		fb_sb.content_margin_left = 10
		fb_sb.content_margin_right = 10
		fb_sb.content_margin_top = 5
		fb_sb.content_margin_bottom = 5
		fb_card.add_theme_stylebox_override("panel", fb_sb)
		fb_card.add_child(UITheme.make_label(_blacksmith_feedback, 13, _blacksmith_feedback_color))
		_body.add_child(fb_card)

	var all_tempers: Array[Dictionary] = castle_engine.get_all_weapon_tempers()

	for sid in GameState.get_active_party_ids():
		GameState._ensure_roster_entry(sid)
		var sdef: Dictionary = DataRegistry.stars.get(sid, {})
		var st: Dictionary = GameState.roster_state[sid]
		var calc: Dictionary = GameState.get_character_stats(sid)
		var hero_name: String = str(sdef.get("name", sid))
		var weapon_name: String = str(sdef.get("weapon_name", "Weapon"))
		var wlv: int = int(st.get("weapon_level", 1))
		var cost: int = castle_engine.get_sharpen_cost(wlv)
		var atk_delta: int = castle_engine.get_sharpen_atk_delta(wlv)
		var cur_tier_title: String = castle_engine.get_weapon_tier_title(wlv)
		var next_tier_title: String = castle_engine.get_weapon_tier_title(wlv + 1) if wlv < GameState.MAX_WEAPON_LEVEL else cur_tier_title
		var temper_info: Dictionary = castle_engine.get_weapon_temper_info(sid)
		var temper_id: String = str(temper_info.get("id", ""))
		# GameState.get_character_stats(sid) already includes weapon temper STR bonuses.
		var cur_atk: int = int(calc.get("str", 1))
		var next_atk: int = cur_atk + atk_delta

		var card_border: Color = (temper_info.get("color", UITheme.BORDER_GOLD) as Color) if not temper_info.is_empty() else UITheme.BORDER_GOLD
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.10, 0.08, 0.14, 0.96), card_border, 6, 2))
		var card_vb: VBoxContainer = VBoxContainer.new()
		card_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_vb.add_theme_constant_override("separation", 7)
		card.add_child(card_vb)

		var top_hb: HBoxContainer = HBoxContainer.new()
		top_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_hb.add_theme_constant_override("separation", 10)
		card_vb.add_child(top_hb)

		var pt_frame: PanelContainer = PanelContainer.new()
		pt_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.05, 0.09, 0.96), card_border, 4, 1))
		pt_frame.custom_minimum_size = Vector2(60, 60)
		pt_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var pt: TextureRect = TextureRect.new()
		pt.custom_minimum_size = Vector2(52, 52)
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pt.texture = DataRegistry.get_portrait_texture(sid)
		pt_frame.add_child(pt)
		top_hb.add_child(pt_frame)

		var info_vb: VBoxContainer = VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 4)
		top_hb.add_child(info_vb)

		var name_row: HBoxContainer = HBoxContainer.new()
		name_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_row.add_theme_constant_override("separation", 6)
		var w_lbl: Label = UITheme.make_label("%s — %s (%s)" % [hero_name, weapon_name, cur_tier_title], 14, UITheme.TEXT_GOLD)
		w_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		w_lbl.clip_text = true
		w_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_row.add_child(w_lbl)

		if not temper_info.is_empty():
			var t_col: Color = temper_info.get("color", UITheme.TEXT_GOLD) as Color
			var t_bg: Color = temper_info.get("bg_color", Color(0.18, 0.14, 0.22, 0.96)) as Color
			var t_pill: PanelContainer = PanelContainer.new()
			var t_sb: StyleBoxFlat = UITheme.make_panel_style(t_bg, t_col, 4, 2)
			t_sb.content_margin_left = 6
			t_sb.content_margin_right = 6
			t_sb.content_margin_top = 2
			t_sb.content_margin_bottom = 2
			t_pill.add_theme_stylebox_override("panel", t_sb)
			var t_pill_hb: HBoxContainer = HBoxContainer.new()
			t_pill_hb.add_theme_constant_override("separation", 4)
			var active_t_elem: String = _resolve_temper_element_key(temper_info)
			var active_t_crest: TextureRect = UITheme.make_element_icon_rect(active_t_elem, 18)
			if active_t_crest != null:
				t_pill_hb.add_child(active_t_crest)
			var active_t_short: String = str(temper_info.get("short_name", temper_info.get("name", "")))
			var active_t_bonus: String = "+4 All" if temper_id == "starlight" else str(temper_info.get("bonus_label", ""))
			t_pill_hb.add_child(UITheme.make_label(
				"%s (%s)" % [active_t_short, active_t_bonus] if active_t_crest != null else "%s %s (%s)" % [str(temper_info.get("icon", "✦")), active_t_short, active_t_bonus],
				11,
				t_col
			))
			t_pill.add_child(t_pill_hb)
			name_row.add_child(t_pill)
		info_vb.add_child(name_row)

		# Weapon Level Progress Bar (Lv X / 16)
		var bar_row: HBoxContainer = HBoxContainer.new()
		bar_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar_row.add_theme_constant_override("separation", 8)
		var wbar: ProgressBar = ProgressBar.new()
		wbar.custom_minimum_size = Vector2(180, 16)
		wbar.min_value = 0.0
		wbar.max_value = float(GameState.MAX_WEAPON_LEVEL)
		wbar.value = float(wlv)
		wbar.show_percentage = false
		var wbar_bg: StyleBoxFlat = StyleBoxFlat.new()
		wbar_bg.bg_color = Color(0.06, 0.05, 0.10, 0.96)
		wbar_bg.border_color = Color(0.36, 0.32, 0.44, 0.90)
		wbar_bg.set_border_width_all(1)
		wbar_bg.set_corner_radius_all(4)
		var wbar_fill: StyleBoxFlat = StyleBoxFlat.new()
		wbar_fill.bg_color = UITheme.TEXT_GOLD if wlv >= GameState.MAX_WEAPON_LEVEL else hammer_accent
		wbar_fill.set_corner_radius_all(3)
		wbar.add_theme_stylebox_override("background", wbar_bg)
		wbar.add_theme_stylebox_override("fill", wbar_fill)
		bar_row.add_child(wbar)

		var lv_txt: String = "Lv %d / %d" % [wlv, GameState.MAX_WEAPON_LEVEL]
		if max_lv < GameState.MAX_WEAPON_LEVEL:
			lv_txt += "  (Cap Lv.%d)" % max_lv
		bar_row.add_child(UITheme.make_label(lv_txt, 13, UITheme.TEXT_GOLD if wlv >= GameState.MAX_WEAPON_LEVEL else UITheme.TEXT_CREAM))
		info_vb.add_child(bar_row)

		# Exact Next-Level ATK Preview & Potch Cost
		var atk_preview_lbl: Label = null
		if wlv >= GameState.MAX_WEAPON_LEVEL:
			atk_preview_lbl = UITheme.make_label("★ MASTERWORK PEAK (Lv.16 / 16)  •  Total ATK: %d" % cur_atk, 12, UITheme.TEXT_GOLD)
		elif wlv >= max_lv:
			var req_h_name: String = str(next_hammer.get("name", "a higher Forge Hammer"))
			atk_preview_lbl = UITheme.make_label(
				"Current ATK: %d  •  Hammer Cap Reached (Lv.%d) — Unlock %s to forge Lv.%d" % [cur_atk, max_lv, req_h_name, wlv + 1],
				12, Color(1.0, 0.78, 0.42, 1.0)
			)
		else:
			var can_afford: bool = GameState.potch >= cost
			atk_preview_lbl = UITheme.make_label(
				"Next: ATK %d → %d (+%d ATK)  •  %s  •  %dP" % [cur_atk, next_atk, atk_delta, next_tier_title, cost],
				12, UITheme.HP_GREEN if can_afford else Color(1.0, 0.56, 0.52, 1.0)
			)
		atk_preview_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		atk_preview_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_vb.add_child(atk_preview_lbl)

		var sharpen_b: Button = Button.new()
		sharpen_b.custom_minimum_size = Vector2(146, 52)
		sharpen_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if wlv >= GameState.MAX_WEAPON_LEVEL:
			sharpen_b.text = "★ MAX Lv.16"
			sharpen_b.disabled = true
			UITheme.style_button(sharpen_b, UITheme.BORDER_GOLD)
		elif wlv >= max_lv:
			sharpen_b.text = "× Cap Lv.%d" % max_lv
			sharpen_b.disabled = true
			UITheme.style_button(sharpen_b, Color(0.45, 0.40, 0.50, 0.90))
		else:
			sharpen_b.text = "⚔ Sharpen → Lv.%d\n%dP" % [wlv + 1, cost]
			UITheme.style_button(sharpen_b, UITheme.BORDER_GOLD if GameState.potch >= cost else UITheme.BORDER_CRIMSON)
			var cap_sid: String = sid
			var cap_hero: String = hero_name
			var cap_wpn: String = weapon_name
			sharpen_b.pressed.connect(func() -> void:
				var res: Dictionary = castle_engine.sharpen_weapon(cap_sid)
				if bool(res.get("ok", false)):
					AudioManager.play_sfx("sfx_anvil_hammer")
					_blacksmith_feedback = "⚔ Forged %s's %s to Lv.%d (+4 ATK) using %s!" % [
						cap_hero, cap_wpn, int(res.get("new_level", 1)), str(res.get("hammer", "Forge Hammer"))
					]
					_blacksmith_feedback_color = UITheme.HP_GREEN
				else:
					AudioManager.play_sfx("sfx_error")
					_blacksmith_feedback = str(res.get("reason", "Cannot sharpen weapon."))
					_blacksmith_feedback_color = UITheme.HP_DANGER
				_open_blacksmith()
			)
		sharpen_b.add_theme_font_size_override("font_size", 13)
		for sb_st in ["normal", "hover", "focus", "pressed", "disabled"]:
			var sh_sb: StyleBox = sharpen_b.get_theme_stylebox(sb_st)
			if sh_sb is StyleBoxFlat:
				var sh_flat: StyleBoxFlat = (sh_sb as StyleBoxFlat).duplicate() as StyleBoxFlat
				sh_flat.content_margin_left = 8
				sh_flat.content_margin_right = 8
				sh_flat.content_margin_top = 5
				sh_flat.content_margin_bottom = 5
				sharpen_b.add_theme_stylebox_override(sb_st, sh_flat)
		top_hb.add_child(sharpen_b)

		# Elemental Weapon Tempering Strip (5 Infusions)
		var sep: HSeparator = HSeparator.new()
		card_vb.add_child(sep)

		var temper_hdr: Label = null
		if wlv < 5:
			temper_hdr = UITheme.make_label(
				"Elemental Weapon Tempering: Unlocks at Weapon Lv.5 (Currently Lv.%d) — 800P | Starlight at Lv.12+ (2,400P)" % wlv,
				12, UITheme.TEXT_MUTED
			)
		else:
			temper_hdr = UITheme.make_label(
				"Elemental Weapon Tempering (Lv.5+ • 800P  |  Starlight Lv.12+ • 2,400P):",
				12, UITheme.TEXT_GOLD
			)
		temper_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		temper_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card_vb.add_child(temper_hdr)

		var tgrid: GridContainer = GridContainer.new()
		tgrid.columns = 5
		tgrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tgrid.add_theme_constant_override("h_separation", 4)
		tgrid.add_theme_constant_override("v_separation", 4)
		for tdef in all_tempers:
			var tid: String = str(tdef.get("id", ""))
			var t_short: String = str(tdef.get("short_name", tid))
			var t_name: String = str(tdef.get("name", tid))
			var t_icon: String = str(tdef.get("icon", "✦"))
			var t_bonus: String = str(tdef.get("bonus_label", ""))
			var t_bonus_short: String = "+4 All" if tid == "starlight" else t_bonus
			var t_req: int = int(tdef.get("min_weapon_level", 5))
			var t_cost: int = int(tdef.get("cost", 800))
			var t_col: Color = tdef.get("color", UITheme.TEXT_GOLD) as Color
			var t_elem: String = _resolve_temper_element_key(tdef)
			var is_active: bool = (tid == temper_id)
			var lv_locked: bool = (wlv < t_req)

			var t_cell: HBoxContainer = HBoxContainer.new()
			t_cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			t_cell.add_theme_constant_override("separation", 3)
			var t_crest: TextureRect = UITheme.make_element_icon_rect(t_elem, 22)
			if t_crest != null:
				if lv_locked and not is_active:
					t_crest.modulate = Color(0.65, 0.65, 0.72, 0.85)
				t_cell.add_child(t_crest)

			var tb: Button = Button.new()
			tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tb.clip_text = true
			tb.tooltip_text = "%s (%s) — Weapon Lv.%d+ • %d Potch" % [t_name, t_bonus, t_req, t_cost]
			var label_prefix: String = "" if t_crest != null else (t_icon + " ")
			if is_active:
				tb.text = "✓ %s%s\n%s" % [label_prefix, t_short, t_bonus_short]
				tb.disabled = true
				UITheme.style_button(tb, t_col)
				tb.add_theme_color_override("font_disabled_color", t_col)
			elif lv_locked:
				tb.text = "%s%s\nLv.%d+ • %dP" % [label_prefix, t_short, t_req, t_cost]
				tb.disabled = true
				UITheme.style_button(tb, Color(0.34, 0.32, 0.42, 0.80))
			else:
				tb.text = "%s%s\n%s • %dP" % [label_prefix, t_short, t_bonus_short, t_cost]
				UITheme.style_button(tb, t_col if GameState.potch >= t_cost else UITheme.BORDER_CRIMSON)
				tb.add_theme_color_override("font_color", t_col)
				var cap_sid_t: String = sid
				var cap_tid: String = tid
				var cap_hero_t: String = hero_name
				var cap_wpn_t: String = weapon_name
				var cap_tname: String = t_name
				var cap_tcol: Color = t_col
				tb.pressed.connect(func() -> void:
					var tres: Dictionary = castle_engine.temper_weapon(cap_sid_t, cap_tid)
					if bool(tres.get("ok", false)):
						AudioManager.play_sfx("sfx_anvil_hammer")
						_blacksmith_feedback = "✦ Tempered %s's %s — %s (%s)!" % [
							cap_hero_t, cap_wpn_t, cap_tname, str(tres.get("bonus_label", ""))
						]
						_blacksmith_feedback_color = cap_tcol
					else:
						AudioManager.play_sfx("sfx_error")
						_blacksmith_feedback = str(tres.get("reason", "Cannot temper weapon."))
						_blacksmith_feedback_color = UITheme.HP_DANGER
					_open_blacksmith()
				)
			tb.add_theme_font_size_override("font_size", 11)
			for tb_st in ["normal", "hover", "focus", "pressed", "disabled"]:
				var t_sb_item: StyleBox = tb.get_theme_stylebox(tb_st)
				if t_sb_item is StyleBoxFlat:
					var t_flat: StyleBoxFlat = (t_sb_item as StyleBoxFlat).duplicate() as StyleBoxFlat
					t_flat.content_margin_left = 5
					t_flat.content_margin_right = 5
					t_flat.content_margin_top = 4
					t_flat.content_margin_bottom = 4
					tb.add_theme_stylebox_override(tb_st, t_flat)
			t_cell.add_child(tb)
			tgrid.add_child(t_cell)
		card_vb.add_child(tgrid)

		_body.add_child(card)


func _format_hero_runes_line(runes_dict: Dictionary) -> String:
	var slot_keys: Array[String] = ["head", "right_hand", "left_hand"]
	var slot_labels: Array[String] = ["Head", "R-Hand", "L-Hand"]
	var parts: Array[String] = []
	for i in range(slot_keys.size()):
		var rid: String = str(runes_dict.get(slot_keys[i], ""))
		var rname: String = "Empty"
		if rid != "":
			var rdef_v: Variant = DataRegistry.runes.get(rid, {})
			if typeof(rdef_v) == TYPE_DICTIONARY and not (rdef_v as Dictionary).is_empty():
				rname = str((rdef_v as Dictionary).get("name", rid))
			else:
				rname = rid.replace("rune_", "").replace("_", " ").capitalize()
		parts.append("%s: %s" % [slot_labels[i], rname])
	return "  •  ".join(parts)


func _open_rune_master() -> void:
	_clear()
	_title.text = "Seraphina's Rune Sanctuary  •  %d Potch" % GameState.potch
	_body.add_child(UITheme.make_label("Attach Elemental, True & Combat Runes to unlocked Head / Hand slots.", 15))
	_body.add_child(_build_crafting_quick_card("rune_synthesis"))
	if _rune_master_feedback != "":
		var rfb_card: PanelContainer = PanelContainer.new()
		var rfb_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.11, 0.09, 0.16, 0.96), _rune_master_feedback_color, 5, 2)
		rfb_sb.content_margin_left = 10
		rfb_sb.content_margin_right = 10
		rfb_sb.content_margin_top = 5
		rfb_sb.content_margin_bottom = 5
		rfb_card.add_theme_stylebox_override("panel", rfb_sb)
		rfb_card.add_child(UITheme.make_label(_rune_master_feedback, 13, _rune_master_feedback_color))
		_body.add_child(rfb_card)

	var available_runes: Array[String] = [
		"rune_fire", "rune_water", "rune_lightning", "rune_earth", "rune_wind", "rune_light",
		"rune_double_beat", "rune_fury", "rune_shield", "rune_gale", "rune_drain", "rune_resurrection",
	]
	for bonus_rune in ["rune_thunder", "rune_blink", "rune_rage", "rune_flowing", "rune_blue_gate", "rune_killer", "rune_exertion", "rune_cyclone"]:
		if (GameState.has_item(bonus_rune, 1) or GameState.has_flag("flag_rune_owned_" + bonus_rune)) and not available_runes.has(bonus_rune):
			available_runes.append(bonus_rune)
	var all_rune_keys: Array = DataRegistry.runes.keys()
	all_rune_keys.sort()
	for rk_v in all_rune_keys:
		var rk: String = str(rk_v)
		if rk in ["rune_seal_ember", "rune_seal_crown"]:
			continue
		if (GameState.has_item(rk, 1) or GameState.has_flag("flag_rune_owned_" + rk)) and not available_runes.has(rk):
			available_runes.append(rk)

	for sid in GameState.get_active_party_ids():
		GameState._ensure_roster_entry(sid)
		var sdef_v: Variant = DataRegistry.stars.get(sid, {})
		var sdef: Dictionary = sdef_v as Dictionary if typeof(sdef_v) == TYPE_DICTIONARY else {}
		var st_v: Variant = GameState.roster_state.get(sid, {})
		var st: Dictionary = st_v as Dictionary if typeof(st_v) == TYPE_DICTIONARY else {}
		var sname: String = str(sdef.get("name", sid))
		var runes_v: Variant = st.get("runes", {})
		var runes_dict: Dictionary = runes_v as Dictionary if typeof(runes_v) == TYPE_DICTIONARY else {}
		var slots_def_v: Variant = sdef.get("rune_slots", {})
		var slots_def: Dictionary = slots_def_v as Dictionary if typeof(slots_def_v) == TYPE_DICTIONARY else {}

		# Resolve active target slot: respect player selection if editable, else auto-pick first empty unlocked slot
		var chosen_slot: String = str(_rune_target_slot_by_star.get(sid, ""))
		var chosen_valid: bool = false
		if chosen_slot in ["head", "right_hand", "left_hand"]:
			if bool(slots_def.get(chosen_slot, false)):
				var existing_in_chosen: String = str(runes_dict.get(chosen_slot, ""))
				if not (existing_in_chosen in ["rune_seal_ember", "rune_seal_crown"]):
					chosen_valid = true
		if not chosen_valid:
			chosen_slot = castle_engine.get_auto_rune_slot(sid)
			_rune_target_slot_by_star[sid] = chosen_slot

		var hero_card: PanelContainer = PanelContainer.new()
		hero_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var hc_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.09, 0.08, 0.14, 0.94), Color(0.54, 0.44, 0.28, 0.85), 6, 1)
		hc_sb.content_margin_left = 8
		hc_sb.content_margin_right = 8
		hc_sb.content_margin_top = 6
		hc_sb.content_margin_bottom = 6
		hero_card.add_theme_stylebox_override("panel", hc_sb)
		var hero_vb: VBoxContainer = VBoxContainer.new()
		hero_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hero_vb.add_theme_constant_override("separation", 5)
		hero_card.add_child(hero_vb)

		var target_pretty: String = chosen_slot.replace("_", " ").capitalize() if chosen_slot != "" else "No Editable Slot"
		var hero_runes_lbl: Label = UITheme.make_label("%s  •  Target Slot: %s  (%s)" % [sname, target_pretty, _format_hero_runes_line(runes_dict)], 13, UITheme.TEXT_GOLD)
		hero_runes_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hero_runes_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hero_vb.add_child(hero_runes_lbl)

		# Interactive Slot Selector Pills (Head / Right Hand / Left Hand) + Detach Action
		var slot_bar: HBoxContainer = HBoxContainer.new()
		slot_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_bar.add_theme_constant_override("separation", 6)
		hero_vb.add_child(slot_bar)

		var slot_order: Array[String] = ["head", "right_hand", "left_hand"]
		var slot_titles: Dictionary = {"head": "Head", "right_hand": "R-Hand", "left_hand": "L-Hand"}
		for sk in slot_order:
			var is_unlocked: bool = bool(slots_def.get(sk, false))
			var cur_rid: String = str(runes_dict.get(sk, ""))
			var is_true_seal: bool = cur_rid in ["rune_seal_ember", "rune_seal_crown"]
			var cur_rname: String = "Empty"
			if cur_rid != "":
				var cur_rdef_v: Variant = DataRegistry.runes.get(cur_rid, {})
				if typeof(cur_rdef_v) == TYPE_DICTIONARY and not (cur_rdef_v as Dictionary).is_empty():
					cur_rname = str((cur_rdef_v as Dictionary).get("name", cur_rid))
				else:
					cur_rname = cur_rid.replace("rune_", "").replace("_", " ").capitalize()
			var sb_btn: Button = Button.new()
			sb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sb_btn.clip_text = true
			sb_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			var is_sel: bool = (sk == chosen_slot)
			var stitle: String = str(slot_titles.get(sk, sk))
			if not is_unlocked:
				sb_btn.text = "%s: Sealed" % stitle
				sb_btn.disabled = true
				UITheme.style_button(sb_btn, Color(0.32, 0.30, 0.38, 0.75))
			elif is_true_seal:
				sb_btn.text = "%s: [SEAL] %s" % [stitle, cur_rname]
				sb_btn.disabled = true
				UITheme.style_button(sb_btn, Color(0.86, 0.68, 0.24, 0.90))
			else:
				var sel_mark: String = "★ " if is_sel else ""
				sb_btn.text = "%s%s: %s" % [sel_mark, stitle, cur_rname]
				UITheme.style_button(sb_btn, UITheme.BORDER_GOLD if is_sel else Color(0.42, 0.50, 0.66, 0.92))
				var cap_sid_s: String = sid
				var cap_sk: String = sk
				sb_btn.pressed.connect(func() -> void:
					AudioManager.play_sfx("sfx_cursor")
					_rune_target_slot_by_star[cap_sid_s] = cap_sk
					_open_rune_master()
				)
			sb_btn.add_theme_font_size_override("font_size", 12)
			slot_bar.add_child(sb_btn)

		var detach_btn: Button = Button.new()
		detach_btn.custom_minimum_size = Vector2(106, 0)
		detach_btn.clip_text = true
		detach_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var selected_cur_rid: String = str(runes_dict.get(chosen_slot, "")) if chosen_slot != "" else ""
		var can_detach: bool = (chosen_slot != "" and selected_cur_rid != "" and not (selected_cur_rid in ["rune_seal_ember", "rune_seal_crown"]))
		detach_btn.text = "× Detach"
		detach_btn.disabled = not can_detach
		UITheme.style_button(detach_btn, UITheme.BORDER_CRIMSON if can_detach else Color(0.32, 0.30, 0.38, 0.75))
		detach_btn.add_theme_font_size_override("font_size", 12)
		if can_detach:
			var cap_sid_d: String = sid
			var cap_slot_d: String = chosen_slot
			var cap_sname_d: String = sname
			detach_btn.pressed.connect(func() -> void:
				var dres: Dictionary = castle_engine.detach_rune(cap_sid_d, cap_slot_d)
				if bool(dres.get("ok", false)):
					AudioManager.play_sfx("sfx_cancel")
					var rem_id: String = str(dres.get("removed_rune_id", ""))
					var rem_def_v: Variant = DataRegistry.runes.get(rem_id, {})
					var rem_name: String = str((rem_def_v as Dictionary).get("name", rem_id)) if typeof(rem_def_v) == TYPE_DICTIONARY else rem_id
					_rune_master_feedback = "Detached %s from %s (%s)." % [rem_name, cap_sname_d, cap_slot_d.replace("_", " ").capitalize()]
					_rune_master_feedback_color = UITheme.TEXT_GOLD
				else:
					AudioManager.play_sfx("sfx_error")
					_rune_master_feedback = str(dres.get("reason", "Could not detach rune."))
					_rune_master_feedback_color = UITheme.HP_DANGER
				_open_rune_master()
			)
		slot_bar.add_child(detach_btn)

		var grid: GridContainer = GridContainer.new()
		grid.columns = 4
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		for rid in available_runes:
			if not DataRegistry.runes.has(rid):
				continue
			var rdef_v: Variant = DataRegistry.runes.get(rid, {})
			var rdef: Dictionary = rdef_v as Dictionary if typeof(rdef_v) == TYPE_DICTIONARY else {}
			var rname: String = str(rdef.get("name", rid))
			var rune_elem: String = str(rdef.get("element", ""))
			var is_synth_owned: bool = GameState.has_flag("flag_rune_owned_" + rid) or GameState.has_item(rid, 1)
			var rune_card: PanelContainer = PanelContainer.new()
			rune_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var rc_sb: StyleBoxFlat = UITheme.make_panel_style(
				Color(0.11, 0.09, 0.16, 0.94),
				Color(0.68, 0.50, 0.98, 0.85) if is_synth_owned else Color(0.46, 0.40, 0.30, 0.75),
				5,
				1
			)
			rc_sb.content_margin_left = 6
			rc_sb.content_margin_right = 6
			rc_sb.content_margin_top = 4
			rc_sb.content_margin_bottom = 4
			rune_card.add_theme_stylebox_override("panel", rc_sb)
			var rc_hb: HBoxContainer = HBoxContainer.new()
			rc_hb.add_theme_constant_override("separation", 6)
			rune_card.add_child(rc_hb)
			if UITheme.get_element_icon(rune_elem) != null:
				var elem_crest: TextureRect = UITheme.make_element_icon_rect(rune_elem, 22)
				if elem_crest != null:
					rc_hb.add_child(elem_crest)
			var b: Button = Button.new()
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.clip_text = true
			b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			b.text = ("✦ " + rname) if is_synth_owned else rname
			b.disabled = (chosen_slot == "")
			UITheme.style_button(b, Color(0.68, 0.50, 0.98, 1.0) if is_synth_owned else UITheme.BORDER_GOLD)
			b.add_theme_font_size_override("font_size", 13)
			var cap_sid_r: String = sid
			var cap_rid: String = rid
			var cap_rname: String = rname
			var cap_sname: String = sname
			var cap_slot_r: String = chosen_slot
			b.pressed.connect(func() -> void:
				var target_s: String = cap_slot_r if cap_slot_r != "" else castle_engine.get_auto_rune_slot(cap_sid_r)
				var res: Dictionary = castle_engine.attach_rune(cap_sid_r, target_s, cap_rid)
				if bool(res.get("ok", false)):
					AudioManager.play_sfx("sfx_rune_cast")
					var used_slot: String = str(res.get("slot", target_s))
					var next_auto: String = castle_engine.get_auto_rune_slot(cap_sid_r)
					if next_auto != "":
						_rune_target_slot_by_star[cap_sid_r] = next_auto
					_rune_master_feedback = "✦ Attached %s to %s (%s)." % [cap_rname, cap_sname, used_slot.replace("_", " ").capitalize()]
					_rune_master_feedback_color = UITheme.HP_GREEN
					_open_rune_master()
				else:
					AudioManager.play_sfx("sfx_error")
					_rune_master_feedback = str(res.get("reason", "Could not attach rune."))
					_rune_master_feedback_color = UITheme.HP_DANGER
					_open_rune_master()
			)
			rc_hb.add_child(b)
			grid.add_child(rune_card)
		hero_vb.add_child(grid)
		_body.add_child(hero_card)


func _get_star_region_name(map_id: String) -> String:
	var mmeta: Dictionary = DataRegistry.maps.get(map_id, {})
	var reg: String = str(mmeta.get("region", ""))
	if reg == "":
		return "Silver-Weir Basin"
	return reg


func _get_caseboard_regions() -> Array[String]:
	var seen: Dictionary = {}
	var regions: Array[String] = []
	for s_v in DataRegistry.stars_ordered:
		if typeof(s_v) != TYPE_DICTIONARY:
			continue
		var s: Dictionary = s_v
		var sid: String = str(s.get("id", ""))
		var node: Dictionary = DataRegistry.star_recruitment.get(sid, {})
		var map_id: String = str(node.get("map_id", "world_overworld"))
		var reg: String = _get_star_region_name(map_id)
		if not seen.has(reg):
			seen[reg] = true
			regions.append(reg)
	regions.sort()
	return regions


func _open_detective() -> void:
	_clear()
	var total_stars: int = maxi(108, DataRegistry.stars_ordered.size())
	var rec_cnt: int = GameState.get_star_count()
	var unrec_cnt: int = maxi(0, total_stars - rec_cnt)
	_title.text = "Detective Nyx Veil's Investigation Caseboard  •  %d / %d Stars" % [rec_cnt, total_stars]

	# Caseboard Investigator Header & Pre-Ch.16 PONR Advisory
	var head_card: PanelContainer = PanelContainer.new()
	head_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.11, 0.08, 0.14, 0.96), UITheme.BORDER_CRIMSON, 6, 2))
	var head_hb: HBoxContainer = HBoxContainer.new()
	head_hb.add_theme_constant_override("separation", 12)
	head_card.add_child(head_hb)

	var nyx_pt: TextureRect = TextureRect.new()
	nyx_pt.custom_minimum_size = Vector2(62, 62)
	nyx_pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	nyx_pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	nyx_pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	nyx_pt.texture = DataRegistry.get_portrait_texture("nyx")
	head_hb.add_child(nyx_pt)

	var head_vb: VBoxContainer = VBoxContainer.new()
	head_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_vb.add_theme_constant_override("separation", 4)
	head_hb.add_child(head_vb)

	if unrec_cnt == 0:
		head_vb.add_child(UITheme.make_label("★ CASE CLOSED — All 108 Stars of Destiny Have Rallied Beneath The Ashen Banner! ★", 16, UITheme.TEXT_GOLD))
		head_vb.add_child(UITheme.make_label("Nyx Veil: \"Not a single dossier left pinned to the board, Commander. History is yours to write.\"", 13, UITheme.TEXT_CREAM))
	else:
		head_vb.add_child(UITheme.make_label("Missing Stars Caseboard  •  %d Unrecruited Leads Remaining" % unrec_cnt, 16, UITheme.TEXT_GOLD))
		var ponr_lbl: Label = UITheme.make_label(
			"⚠ PRE-CH.16 POINT OF NO RETURN: Unite all 108 Stars before beginning Chapter 16 (Eve of Ironcrown) to unlock the True 108-Star Ending!",
			13,
			Color(1.0, 0.48, 0.44, 1.0)
		)
		ponr_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		head_vb.add_child(ponr_lbl)
	_body.add_child(head_card)
	_body.add_child(_build_crafting_quick_card("armory"))

	# Status Filter Bar: Unrecruited Only | Recruited | All Stars
	var status_bar: HBoxContainer = HBoxContainer.new()
	status_bar.add_theme_constant_override("separation", 8)
	var status_defs: Array[Dictionary] = [
		{"id": "unrecruited", "label": "Unrecruited Only (%d)" % unrec_cnt},
		{"id": "recruited", "label": "Recruited (%d)" % rec_cnt},
		{"id": "all", "label": "All Stars (%d)" % total_stars},
	]
	for s_info in status_defs:
		var sid_key: String = str(s_info["id"])
		var sb: Button = Button.new()
		sb.text = str(s_info["label"])
		var is_sel: bool = (_detective_status_filter == sid_key)
		UITheme.style_button(sb, UITheme.BORDER_GOLD if is_sel else UITheme.BORDER_CRIMSON)
		sb.add_theme_font_size_override("font_size", 14)
		if is_sel:
			sb.add_theme_color_override("font_color", UITheme.TEXT_GOLD)
		var pick_st: String = sid_key
		sb.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_cursor")
			_detective_status_filter = pick_st
			_open_detective()
		)
		status_bar.add_child(sb)
	_body.add_child(status_bar)

	# Region Filter Grid: All Regions + Every Orenthian / Vaelorian Region
	var reg_grid: GridContainer = GridContainer.new()
	reg_grid.columns = 5
	reg_grid.add_theme_constant_override("h_separation", 6)
	reg_grid.add_theme_constant_override("v_separation", 5)
	var region_choices: Array[String] = ["ALL"]
	region_choices.append_array(_get_caseboard_regions())
	for reg_name in region_choices:
		var rkey: String = reg_name
		var rb: Button = Button.new()
		rb.text = "All Regions" if rkey == "ALL" else rkey
		var is_rsel: bool = (_detective_region_filter == rkey)
		UITheme.style_button(rb, Color(0.38, 0.88, 1.0, 1.0) if is_rsel else Color(0.42, 0.38, 0.50, 0.92))
		rb.add_theme_font_size_override("font_size", 12)
		if is_rsel:
			rb.add_theme_color_override("font_color", Color(0.62, 0.94, 1.0, 1.0))
		rb.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_cursor")
			_detective_region_filter = rkey
			_open_detective()
		)
		reg_grid.add_child(rb)
	_body.add_child(reg_grid)

	# Render Filtered Dossier Cards
	var shown: int = 0
	for s_v in DataRegistry.stars_ordered:
		if typeof(s_v) != TYPE_DICTIONARY:
			continue
		var s: Dictionary = s_v
		var sid: String = str(s.get("id", ""))
		var rec: bool = GameState.recruited_stars.has(sid)
		if _detective_status_filter == "unrecruited" and rec:
			continue
		if _detective_status_filter == "recruited" and not rec:
			continue

		var node: Dictionary = DataRegistry.star_recruitment.get(sid, {})
		var map_id: String = str(node.get("map_id", "world_overworld"))
		var map_name: String = _map_display_name(map_id)
		var region_name: String = _get_star_region_name(map_id)
		if _detective_region_filter != "ALL" and region_name != _detective_region_filter:
			continue

		shown += 1
		var star_num: int = int(s.get("star_number", 0))
		var star_name: String = str(s.get("name", sid))
		var constell: String = str(s.get("constellation", ""))
		var avail_act: int = int(node.get("available_act", 0))
		var can_rec_now: bool = (not rec) and QuestGraphEngine.is_star_recruitable_now(sid)
		var hint_txt: String = str(s.get("recruitment_hint", node.get("summary", "Rumor speaks of a worthy ally in %s." % map_name)))

		var card: PanelContainer = PanelContainer.new()
		var border_col: Color = UITheme.BORDER_GOLD if rec else (Color(0.45, 0.86, 1.0, 1.0) if can_rec_now else UITheme.BORDER_CRIMSON)
		var bg_col: Color = Color(0.14, 0.12, 0.18, 0.96) if rec else Color(0.09, 0.08, 0.13, 0.96)
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(bg_col, border_col, 6, 2))

		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		card.add_child(hb)

		var pt_frame: PanelContainer = PanelContainer.new()
		pt_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.05, 0.05, 0.08, 0.96), border_col, 4, 1))
		pt_frame.custom_minimum_size = Vector2(60, 60)
		hb.add_child(pt_frame)

		var pt: TextureRect = TextureRect.new()
		pt.custom_minimum_size = Vector2(52, 52)
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pt.texture = DataRegistry.get_portrait_texture(sid)
		if not rec:
			pt.modulate = Color(0.08, 0.08, 0.12)
		pt_frame.add_child(pt)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 3)
		hb.add_child(vb)

		var top_row: HBoxContainer = HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 8)
		vb.add_child(top_row)

		if rec:
			var name_lbl: Label = UITheme.make_label("#%03d  %s  (%s)  —  ✓ RECRUITED" % [star_num, star_name, constell], 15, UITheme.TEXT_GOLD)
			name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			top_row.add_child(name_lbl)
			vb.add_child(UITheme.make_label(
				"Origin: %s  •  Region: %s  •  Fortress Role: %s" % [map_name, region_name, str(s.get("castle_role", "ally")).capitalize()],
				13, UITheme.TEXT_CREAM
			))
		else:
			var ready_tag: String = "  [RECRUITABLE NOW!]" if can_rec_now else "  [Act %d+]" % avail_act
			var name_lbl: Label = UITheme.make_label("#%03d  %s  (%s)%s" % [star_num, star_name, constell, ready_tag], 15, Color(0.62, 0.92, 1.0, 1.0) if can_rec_now else UITheme.TEXT_CREAM)
			name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			top_row.add_child(name_lbl)

			# Crisp crimson PRE-CH.16 PONR warning badge
			var ponr_badge: PanelContainer = PanelContainer.new()
			var ponr_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.42, 0.07, 0.10, 0.98), Color(0.95, 0.24, 0.26, 1.0), 4, 1)
			ponr_sb.content_margin_left = 8
			ponr_sb.content_margin_right = 8
			ponr_sb.content_margin_top = 2
			ponr_sb.content_margin_bottom = 2
			ponr_badge.add_theme_stylebox_override("panel", ponr_sb)
			ponr_badge.add_child(UITheme.make_label("⚠ PRE-CH.16 PONR", 11, Color(1.0, 0.86, 0.84, 1.0)))
			top_row.add_child(ponr_badge)

			vb.add_child(UITheme.make_label(
				"Target Map: %s  •  Region: %s" % [map_name, region_name],
				13, UITheme.TEXT_GOLD
			))
			var clue_lbl: Label = UITheme.make_label("Nyx's Clue: \"%s\"" % hint_txt, 13, UITheme.TEXT_CREAM)
			clue_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			clue_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vb.add_child(clue_lbl)
			var req_txt: String = QuestGraphEngine.describe_missing_star_requirements(sid).strip_edges()
			if req_txt != "":
				var req_lbl: Label = UITheme.make_label(req_txt, 12, Color(1.0, 0.80, 0.36, 1.0))
				req_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				req_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				vb.add_child(req_lbl)

		_body.add_child(card)

	if shown == 0:
		_body.add_child(UITheme.make_label("No dossiers match this Caseboard filter.", 15, UITheme.TEXT_MUTED))


func _cooking_rival_accent(rank: int) -> Color:
	match rank:
		1: return Color(0.86, 0.34, 0.28, 1.0)
		2: return Color(0.32, 0.78, 0.56, 1.0)
		3: return Color(0.94, 0.78, 0.36, 1.0)
		4: return Color(0.96, 0.48, 0.22, 1.0)
		5: return Color(0.36, 0.74, 0.96, 1.0)
		_: return Color(0.96, 0.82, 0.38, 1.0)


func _cooking_rival_emblem(rank: int) -> String:
	match rank:
		1: return "◈"
		2: return "✦"
		3: return "◆"
		4: return "☀"
		5: return "☾"
		_: return "♛"


func _parse_judge_note(note: String) -> Dictionary:
	var j_name: String = "Judge"
	var j_score: int = 70
	var j_quote: String = note
	var lp: int = note.find(" (")
	var rp: int = note.find("/100):")
	if lp > 0 and rp > lp:
		j_name = note.substr(0, lp).strip_edges()
		j_score = int(note.substr(lp + 2, rp - (lp + 2)).strip_edges())
		var rest: String = note.substr(rp + 6).strip_edges()
		if rest.begins_with("\"") and rest.ends_with("\"") and rest.length() >= 2:
			rest = rest.substr(1, rest.length() - 2)
		j_quote = rest
	var star_id: String = "kaelen"
	for j_v in DataRegistry.cooking_judges:
		if typeof(j_v) == TYPE_DICTIONARY:
			var jd: Dictionary = j_v
			if str(jd.get("name", "")) == j_name:
				star_id = str(jd.get("star_id", "kaelen"))
				break
	return {
		"name": j_name,
		"star_id": star_id,
		"score": clampi(j_score, 0, 100),
		"quote": j_quote,
	}


func _build_judge_tasting_card(judge_num: int, jdata: Dictionary) -> PanelContainer:
	var j_name: String = str(jdata.get("name", "Judge"))
	var j_sid: String = str(jdata.get("star_id", "kaelen"))
	var j_score: int = int(jdata.get("score", 70))
	var j_quote: String = str(jdata.get("quote", ""))

	var score_col: Color = UITheme.TEXT_GOLD if j_score >= 86 else (UITheme.HP_GREEN if j_score >= 72 else (UITheme.TEXT_CREAM if j_score >= 58 else UITheme.HP_DANGER))
	var verdict: String = "EXQUISITE!" if j_score >= 86 else ("SAVORY!" if j_score >= 72 else ("SOLID" if j_score >= 58 else "TOUGH CRITIQUE"))

	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.13, 0.11, 0.17, 0.96), score_col, 6, 2))
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	card.add_child(hb)

	var pt: TextureRect = TextureRect.new()
	pt.custom_minimum_size = Vector2(56, 56)
	pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pt.texture = DataRegistry.get_portrait_texture(j_sid)
	hb.add_child(pt)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 3)
	hb.add_child(vb)
	vb.add_child(UITheme.make_label("Judge %d — %s" % [judge_num, j_name], 15, UITheme.TEXT_GOLD))
	var qlbl: Label = UITheme.make_label("\"%s\"" % j_quote, 13, UITheme.TEXT_CREAM)
	qlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(qlbl)

	var score_pill: PanelContainer = PanelContainer.new()
	score_pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.08, 0.07, 0.11, 0.98), score_col, 5, 2))
	score_pill.custom_minimum_size = Vector2(118, 0)
	var svb: VBoxContainer = VBoxContainer.new()
	svb.alignment = BoxContainer.ALIGNMENT_CENTER
	score_pill.add_child(svb)
	var slbl: Label = UITheme.make_label("%d / 100" % j_score, 18, score_col)
	slbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	svb.add_child(slbl)
	var vlbl: Label = UITheme.make_label(verdict, 11, UITheme.TEXT_MUTED)
	vlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	svb.add_child(vlbl)
	hb.add_child(score_pill)
	return card


func _append_cooking_scoreboard(container: VBoxContainer, res: Dictionary) -> void:
	var won: bool = bool(res.get("won", false))
	var rival_name: String = str(res.get("rival_name", "Rival Chef"))
	var p_score: int = int(res.get("player_score", 0))
	var r_score: int = int(res.get("rival_score", 0))
	var potch_won: int = int(res.get("reward_potch", 0))
	var reward_title: String = str(res.get("reward_title", ""))
	var rival_quote: String = str(res.get("rival_quote", ""))
	var defeated_capped: int = mini(GameState.cooking_wins, 6)

	var board: PanelContainer = PanelContainer.new()
	board.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color(0.17, 0.13, 0.07, 0.98) if won else Color(0.18, 0.08, 0.10, 0.98),
		UITheme.BORDER_GOLD if won else UITheme.HP_DANGER,
		7,
		2
	))
	var bvb: VBoxContainer = VBoxContainer.new()
	bvb.add_theme_constant_override("separation", 6)
	board.add_child(bvb)

	bvb.add_child(UITheme.make_label(
		"★ CHEF VICTORY — FORTRESS ALABASTER TRIUMPHS!" if won else "◆ CLOSE DEFEAT — THE RIVAL CLAIMS THIS ROUND!",
		18,
		UITheme.TEXT_GOLD if won else UITheme.HP_DANGER
	))
	bvb.add_child(UITheme.make_label(
		"Final Scoreboard:  Rowan & Kaelen  %d pts   vs.   %s  %d pts   •   Rivals Defeated: %d / 6" % [
			p_score, rival_name, r_score, defeated_capped
		],
		15,
		UITheme.TEXT_CREAM
	))
	if won:
		var prize_txt: String = "Prize Awarded: +%d Potch" % potch_won
		if reward_title != "":
			prize_txt += "   •   ★ Trophy & Title Unlocked: %s!" % reward_title
		bvb.add_child(UITheme.make_label(prize_txt, 14, UITheme.HP_GREEN))
	if rival_quote != "":
		var rq: Label = UITheme.make_label("%s: \"%s\"" % [rival_name, rival_quote], 13, Color(0.95, 0.87, 0.74, 1.0))
		rq.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bvb.add_child(rq)

	var next_b: Button = Button.new()
	next_b.text = "Prepare Next Culinary Showdown →" if won else "Rematch Challenger →"
	UITheme.style_button(next_b, UITheme.BORDER_GOLD)
	next_b.pressed.connect(_open_cooking)
	bvb.add_child(next_b)

	container.add_child(board)
	_title.text = "Rowan's Iron Skillet Showdown  •  Rivals Defeated: %d / 6" % defeated_capped


func _run_cooking_reveal_sequence(res: Dictionary, cook_btn: Button) -> void:
	_cook_reveal_token += 1
	var my_token: int = _cook_reveal_token
	_cook_skip_reveal = false

	if _cook_result_box != null and is_instance_valid(_cook_result_box):
		_cook_result_box.queue_free()
	_cook_result_box = VBoxContainer.new()
	_cook_result_box.add_theme_constant_override("separation", 8)
	_body.add_child(_cook_result_box)

	var notes_v: Variant = res.get("judge_notes", [])
	var notes: Array = notes_v if typeof(notes_v) == TYPE_ARRAY else []
	var parsed_judges: Array[Dictionary] = []
	for note_v in notes:
		parsed_judges.append(_parse_judge_note(str(note_v)))

	var fast_mode: bool = (DisplayServer.get_name() == "headless") or (not is_inside_tree())

	var header_hb: HBoxContainer = HBoxContainer.new()
	header_hb.add_theme_constant_override("separation", 10)
	var status_lbl: Label = UITheme.make_label(
		"✦ 3-Judge Tasting Results" if fast_mode else "✦ Sizzling on the Hearth... Presenting Your 3-Course Feast to the Judges!",
		16,
		UITheme.TEXT_GOLD
	)
	status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_hb.add_child(status_lbl)

	var ticker_lbl: Label = UITheme.make_label("Running Score: 0 pts", 15, UITheme.TEXT_CREAM)
	header_hb.add_child(ticker_lbl)

	var skip_b: Button = null
	if not fast_mode:
		skip_b = Button.new()
		skip_b.text = "Skip Reveal »"
		UITheme.style_button(skip_b)
		skip_b.add_theme_font_size_override("font_size", 12)
		skip_b.pressed.connect(func() -> void: _cook_skip_reveal = true)
		header_hb.add_child(skip_b)
	_cook_result_box.add_child(header_hb)

	if fast_mode:
		var running: int = 0
		for idx in range(parsed_judges.size()):
			var jd: Dictionary = parsed_judges[idx]
			running += int(jd.get("score", 0))
			_cook_result_box.add_child(_build_judge_tasting_card(idx + 1, jd))
		ticker_lbl.text = "Total Score: %d pts" % running
		AudioManager.play_sfx("sfx_judge_bell")
		_append_cooking_scoreboard(_cook_result_box, res)
		_populate_cooking_rival_header()
		if is_instance_valid(cook_btn):
			var next_r_fast: Dictionary = castle_engine.get_current_cooking_rival()
			cook_btn.text = "✦ FIRE THE SKILLETS — Challenge %s! ✦" % str(next_r_fast.get("name", "Next Challenger"))
			cook_btn.disabled = false
		return

	cook_btn.disabled = true
	await get_tree().create_timer(0.40).timeout
	if my_token != _cook_reveal_token or not is_instance_valid(_cook_result_box):
		return

	var running_live: int = 0
	for idx in range(parsed_judges.size()):
		var jd: Dictionary = parsed_judges[idx]
		status_lbl.text = "✦ Tasting Course %d of %d — %s weighs the verdict..." % [idx + 1, parsed_judges.size(), str(jd.get("name", "Judge"))]
		AudioManager.play_sfx("sfx_judge_bell")
		running_live += int(jd.get("score", 0))
		ticker_lbl.text = "Running Score: %d pts" % running_live
		_cook_result_box.add_child(_build_judge_tasting_card(idx + 1, jd))
		if not _cook_skip_reveal:
			await get_tree().create_timer(0.55).timeout
			if my_token != _cook_reveal_token or not is_instance_valid(_cook_result_box):
				return

	if skip_b != null and is_instance_valid(skip_b):
		skip_b.visible = false
	status_lbl.text = "✦ All 3 Judges Have Scored Your Feast!"
	ticker_lbl.text = "Total Score: %d pts" % int(res.get("player_score", running_live))
	AudioManager.play_sfx("sfx_level_up" if bool(res.get("won", false)) else "sfx_judge_bell")
	_append_cooking_scoreboard(_cook_result_box, res)
	_populate_cooking_rival_header()
	if is_instance_valid(cook_btn):
		var next_r_live: Dictionary = castle_engine.get_current_cooking_rival()
		cook_btn.text = "✦ FIRE THE SKILLETS — Challenge %s! ✦" % str(next_r_live.get("name", "Next Challenger"))
		cook_btn.disabled = false


func _populate_cooking_rival_header() -> void:
	if _cook_rival_box == null or not is_instance_valid(_cook_rival_box):
		return
	for ch in _cook_rival_box.get_children():
		ch.queue_free()
	var rival: Dictionary = castle_engine.get_current_cooking_rival()
	var rival_rank: int = int(rival.get("rank", 1))
	var defeated_capped: int = mini(GameState.cooking_wins, 6)
	var rival_accent: Color = _cooking_rival_accent(rival_rank)
	_title.text = "Rowan's Iron Skillet Showdown  •  Rivals Defeated: %d / 6" % defeated_capped

	# Grandmaster Banner when all 6 rivals are conquered
	if defeated_capped >= 6:
		var gm_card: PanelContainer = PanelContainer.new()
		gm_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.20, 0.15, 0.05, 0.96), UITheme.BORDER_GOLD, 6, 2))
		gm_card.add_child(UITheme.make_label(
			"★ IRON SKILLET GRANDMASTER — All 6 Culinary Rivals Defeated! (Exhibition Wins: %d)" % GameState.cooking_wins,
			15,
			UITheme.TEXT_GOLD
		))
		_cook_rival_box.add_child(gm_card)

	# Rival Challenger Dossier Card (Portrait/Crest Badge, Title, Signature Dish, Progression)
	var r_card: PanelContainer = PanelContainer.new()
	r_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.13, 0.09, 0.14, 0.96), rival_accent, 6, 2))
	var rhb: HBoxContainer = HBoxContainer.new()
	rhb.add_theme_constant_override("separation", 14)
	r_card.add_child(rhb)

	# Rival Portrait or Styled Culinary Crest Badge
	var rival_id: String = str(rival.get("id", "rival_01"))
	var rival_portrait_path: String = "res://assets/art/portraits/portrait_%s.png" % rival_id
	var badge_frame: PanelContainer = PanelContainer.new()
	badge_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.08, 0.06, 0.11, 0.98), rival_accent, 8, 2))
	badge_frame.custom_minimum_size = Vector2(92, 92)
	if ResourceLoader.exists(rival_portrait_path):
		var rpt: TextureRect = TextureRect.new()
		rpt.custom_minimum_size = Vector2(78, 78)
		rpt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rpt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rpt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		rpt.texture = load(rival_portrait_path) as Texture2D
		badge_frame.add_child(rpt)
	else:
		var bvb: VBoxContainer = VBoxContainer.new()
		bvb.alignment = BoxContainer.ALIGNMENT_CENTER
		bvb.add_theme_constant_override("separation", 2)
		var emb_lbl: Label = UITheme.make_label(_cooking_rival_emblem(rival_rank), 28, rival_accent)
		emb_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bvb.add_child(emb_lbl)
		var rk_lbl: Label = UITheme.make_label("RANK %d / 6" % rival_rank, 12, UITheme.TEXT_GOLD)
		rk_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bvb.add_child(rk_lbl)
		var chef_lbl: Label = UITheme.make_label("CHALLENGER", 10, UITheme.TEXT_MUTED)
		chef_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bvb.add_child(chef_lbl)
		badge_frame.add_child(bvb)
	rhb.add_child(badge_frame)

	var rvb: VBoxContainer = VBoxContainer.new()
	rvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rvb.add_theme_constant_override("separation", 4)
	rhb.add_child(rvb)

	var head_row: HBoxContainer = HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 8)
	var name_lbl: Label = UITheme.make_label(
		"Rank %d Challenger: %s — %s" % [rival_rank, str(rival.get("name", "Rival Chef")), str(rival.get("title", ""))],
		16,
		UITheme.TEXT_GOLD
	)
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_child(name_lbl)

	var prog_pill: PanelContainer = PanelContainer.new()
	var prog_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.20, 0.14, 0.06, 0.96), UITheme.BORDER_GOLD, 4, 1)
	prog_sb.content_margin_left = 8
	prog_sb.content_margin_right = 8
	prog_sb.content_margin_top = 2
	prog_sb.content_margin_bottom = 2
	prog_pill.add_theme_stylebox_override("panel", prog_sb)
	prog_pill.add_child(UITheme.make_label("Rivals Defeated: %d / 6" % defeated_capped, 12, UITheme.TEXT_GOLD))
	head_row.add_child(prog_pill)
	rvb.add_child(head_row)

	var faction_s: String = str(rival.get("faction", "Silver-Weir Culinary Guild"))
	var prize_s: String = "Prize: %d Potch" % int(rival.get("reward_potch", 1000))
	var r_title_rew: String = str(rival.get("reward_title", ""))
	if r_title_rew != "":
		prize_s += "  •  Trophy Title: %s" % r_title_rew
	rvb.add_child(UITheme.make_label("Guild: %s  •  %s" % [faction_s, prize_s], 12, Color(0.72, 0.88, 0.98, 1.0)))

	var sig_dish: String = str(rival.get("signature_menu", rival.get("signature_dish", "Chef's Seasonal Tasting Course")))
	var sig_lbl: Label = UITheme.make_label("Signature Dish Lineup: %s" % sig_dish, 13, Color(1.0, 0.86, 0.56, 1.0))
	sig_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rvb.add_child(sig_lbl)

	var r_taunt: Label = UITheme.make_label("\"%s\"" % str(rival.get("intro_taunt", "Let's cook!")), 13, UITheme.TEXT_CREAM)
	r_taunt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rvb.add_child(r_taunt)
	_cook_rival_box.add_child(r_card)


func _open_cooking() -> void:
	_clear()
	AudioManager.play_bgm("bgm_cooking_showdown", 0.35)
	_cook_rival_box = VBoxContainer.new()
	_cook_rival_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cook_rival_box.add_theme_constant_override("separation", 6)
	_body.add_child(_cook_rival_box)
	_populate_cooking_rival_header()

	var apps: Array = []
	var mains: Array = []
	var desserts: Array = []
	for r_v in DataRegistry.cooking_recipes:
		if typeof(r_v) != TYPE_DICTIONARY:
			continue
		var r: Dictionary = r_v
		var c: String = str(r.get("course", "main")).to_lower()
		if c == "appetizer":
			apps.append(r)
		elif c == "dessert":
			desserts.append(r)
		else:
			mains.append(r)
	if _cook_app == "" and apps.size() > 0:
		var first_a: Dictionary = apps[0]
		_cook_app = str(first_a.get("id", ""))
	if _cook_main == "" and mains.size() > 0:
		var first_m: Dictionary = mains[0]
		_cook_main = str(first_m.get("id", ""))
	if _cook_des == "" and desserts.size() > 0:
		var first_d: Dictionary = desserts[0]
		_cook_des = str(first_d.get("id", ""))

	_add_course_selector("1. Appetizer", apps, _cook_app, func(rid: String) -> void: _cook_app = rid; _open_cooking())
	_add_course_selector("2. Main Course", mains, _cook_main, func(rid: String) -> void: _cook_main = rid; _open_cooking())
	_add_course_selector("3. Dessert", desserts, _cook_des, func(rid: String) -> void: _cook_des = rid; _open_cooking())

	var cook_b: Button = Button.new()
	cook_b.text = "✦ FIRE THE SKILLETS — Present 3-Course Feast to Judges! ✦"
	UITheme.style_button(cook_b, UITheme.BORDER_GOLD)
	cook_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_cooking_sizzle")
		var res: Dictionary = castle_engine.run_cooking_showdown(_cook_app, _cook_main, _cook_des)
		_run_cooking_reveal_sequence(res, cook_b)
	)
	_body.add_child(cook_b)


func _add_course_selector(label_txt: String, list: Array, selected_id: String, on_pick: Callable) -> void:
	var course_box: VBoxContainer = VBoxContainer.new()
	course_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	course_box.add_theme_constant_override("separation", 3)

	var sel_summary: String = ""
	for r_sel_v in list:
		if typeof(r_sel_v) != TYPE_DICTIONARY:
			continue
		var r_sel: Dictionary = r_sel_v as Dictionary
		if str(r_sel.get("id", "")) == selected_id:
			var sf_tags_v: Variant = r_sel.get("flavor_tags", [])
			var sf_txt: String = str(r_sel.get("flavor", "savory")).capitalize()
			if typeof(sf_tags_v) == TYPE_ARRAY and not (sf_tags_v as Array).is_empty():
				var sf_parts: Array[String] = []
				for sft_v in (sf_tags_v as Array):
					sf_parts.append(str(sft_v).capitalize())
				sf_txt = "/".join(sf_parts)
			sel_summary = "  •  Selected: %s [%s]" % [str(r_sel.get("name", selected_id)), sf_txt]
			break

	var hdr_lbl: Label = UITheme.make_label("%s (%d)%s" % [label_txt, list.size(), sel_summary], 13, UITheme.TEXT_GOLD)
	hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_lbl.clip_text = true
	hdr_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	course_box.add_child(hdr_lbl)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 4)
	for r_v in list:
		if typeof(r_v) != TYPE_DICTIONARY:
			continue
		var r: Dictionary = r_v as Dictionary
		var rid: String = str(r.get("id", ""))
		var b: Button = Button.new()
		var mark: String = "★ " if rid == selected_id else ""
		var ftags_v: Variant = r.get("flavor_tags", [])
		var flavor_txt: String = str(r.get("flavor", "savory")).capitalize()
		if typeof(ftags_v) == TYPE_ARRAY and not (ftags_v as Array).is_empty():
			var fparts: Array[String] = []
			for ft_v in (ftags_v as Array):
				fparts.append(str(ft_v).capitalize())
			flavor_txt = "/".join(fparts)
		var rname: String = str(r.get("name", rid))
		b.text = "%s%s" % [mark, rname]
		var rdesc: String = str(r.get("description", ""))
		b.tooltip_text = "%s [%s] — %s" % [rname, flavor_txt, rdesc] if rdesc != "" else "%s [%s]" % [rname, flavor_txt]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 30)
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UITheme.style_button(b, UITheme.BORDER_GOLD if rid == selected_id else UITheme.BORDER_CRIMSON)
		for st_name: String in ["normal", "hover", "focus", "pressed", "disabled"]:
			var sb: StyleBox = b.get_theme_stylebox(st_name)
			if sb is StyleBoxFlat:
				var compact_sb: StyleBoxFlat = (sb as StyleBoxFlat).duplicate() as StyleBoxFlat
				compact_sb.content_margin_left = 8
				compact_sb.content_margin_right = 8
				compact_sb.content_margin_top = 4
				compact_sb.content_margin_bottom = 4
				b.add_theme_stylebox_override(st_name, compact_sb)
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_cursor")
			on_pick.call(rid)
		)
		grid.add_child(b)
	course_box.add_child(grid)
	_body.add_child(course_box)


func _get_chinchirorin_rival(rival_id: String) -> Dictionary:
	for r_v in CHINCHIRORIN_RIVALS:
		if typeof(r_v) == TYPE_DICTIONARY:
			var rd: Dictionary = r_v as Dictionary
			if str(rd.get("id", "")) == rival_id:
				return rd
	return CHINCHIRORIN_RIVALS[0] as Dictionary


func _roll_chinchirorin_bowl() -> Dictionary:
	var final_dice: Array[int] = [1, 3, 5]
	var final_eval: Dictionary = evaluate_chinchirorin_hand(final_dice)
	var attempts_used: int = 0
	for attempt in range(1, 4):
		attempts_used = attempt
		var rolled: Array[int] = [
			_dice_rng.randi_range(1, 6),
			_dice_rng.randi_range(1, 6),
			_dice_rng.randi_range(1, 6),
		]
		var ev: Dictionary = evaluate_chinchirorin_hand(rolled)
		final_dice = rolled
		final_eval = ev
		if int(ev.get("rank", 0)) != 0:
			break
	return {
		"dice": final_dice,
		"eval": final_eval,
		"attempts": attempts_used,
	}


func _chinchirorin_hand_color(ev: Dictionary) -> Color:
	var rank: int = int(ev.get("rank", 0))
	if rank >= 100:
		return Color(1.0, 0.88, 0.36, 1.0)
	if bool(ev.get("is_triple", false)):
		return Color(1.0, 0.74, 0.30, 1.0)
	if bool(ev.get("is_storm", false)):
		return Color(0.42, 0.94, 0.74, 1.0)
	if bool(ev.get("is_bust", false)):
		return UITheme.HP_DANGER
	if rank > 0:
		return UITheme.TEXT_CREAM
	return UITheme.TEXT_MUTED


func _play_chinchirorin_round(rival_id: String, wager: int) -> Dictionary:
	var rival: Dictionary = _get_chinchirorin_rival(rival_id)
	var min_w: int = int(rival.get("min_wager", 100))
	var max_w: int = int(rival.get("max_wager", 500))
	if wager < min_w or wager > max_w:
		return {"ok": false, "reason": "Wager must be between %d and %d Potch for %s." % [min_w, max_w, str(rival.get("name", "Rival"))]}
	if GameState.potch < wager:
		return {"ok": false, "reason": "Insufficient Potch for a %d Potch wager!" % wager}

	var p_roll: Dictionary = _roll_chinchirorin_bowl()
	var r_roll: Dictionary = _roll_chinchirorin_bowl()
	var p_eval: Dictionary = p_roll["eval"] as Dictionary
	var r_eval: Dictionary = r_roll["eval"] as Dictionary
	var p_rank: int = int(p_eval.get("rank", 0))
	var r_rank: int = int(r_eval.get("rank", 0))
	var r_name: String = str(rival.get("name", "Rival"))

	var outcome: String = "draw"
	var net_delta: int = 0
	var mult_used: int = 1
	var jackpot_hit: bool = false
	var summary: String = ""

	if p_rank > r_rank:
		outcome = "win"
		mult_used = maxi(int(p_eval.get("mult", 1)), 2 if bool(r_eval.get("is_bust", false)) else 1)
		net_delta = wager * mult_used
		GameState.add_potch(net_delta)
		GameState.dice_winnings += net_delta
		_dice_win_streak += 1
		if bool(p_eval.get("is_triple", false)) or bool(p_eval.get("is_storm", false)):
			jackpot_hit = true
			var prev_jp: int = int(GameState.flags.get("dice_jackpots_won", 0))
			GameState.set_flag("dice_jackpots_won", prev_jp + 1)
		if str(rival.get("id", "")) == "seraphina":
			GameState.set_flag("dice_high_roller_beaten", true)
		var jp_tag: String = "  ★ JACKPOT!" if jackpot_hit else ""
		summary = "VICTORY (%dx)! Your %s beats %s's %s — Won +%d Potch!%s" % [
			mult_used, str(p_eval.get("name", "")), r_name, str(r_eval.get("name", "")), net_delta, jp_tag
		]
		AudioManager.play_sfx("sfx_crit_hit" if jackpot_hit else "sfx_confirm")
	elif p_rank < r_rank:
		outcome = "loss"
		mult_used = maxi(int(r_eval.get("mult", 1)), 2 if bool(p_eval.get("is_bust", false)) else 1)
		var raw_loss: int = wager * mult_used
		var actual_loss: int = mini(GameState.potch, raw_loss)
		net_delta = -actual_loss
		GameState.add_potch(-actual_loss)
		_dice_win_streak = 0
		summary = "DEFEAT (%dx)! %s's %s beats your %s — Lost %d Potch." % [
			mult_used, r_name, str(r_eval.get("name", "")), str(p_eval.get("name", "")), actual_loss
		]
		AudioManager.play_sfx("sfx_cancel")
	else:
		outcome = "draw"
		net_delta = 0
		summary = "DRAW! Both rolled %s — %d Potch wager returned." % [str(p_eval.get("name", "")), wager]
		AudioManager.play_sfx("sfx_cursor")

	return {
		"ok": true,
		"rival_id": str(rival.get("id", "")),
		"rival_name": r_name,
		"wager": wager,
		"outcome": outcome,
		"mult": mult_used,
		"net_delta": net_delta,
		"jackpot_hit": jackpot_hit,
		"player": p_roll,
		"rival": r_roll,
		"summary": summary,
	}


func _build_dice_tray_panel(owner_label: String, owner_col: Color, dice_arr: Array, hand_eval: Dictionary, attempts: int) -> PanelContainer:
	var pip_layouts: Dictionary = {
		2: [2, 6],
		3: [2, 4, 6],
		4: [0, 2, 6, 8],
		5: [0, 2, 4, 6, 8],
		6: [0, 2, 3, 5, 6, 8],
	}
	var tray: PanelContainer = PanelContainer.new()
	tray.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h_col: Color = _chinchirorin_hand_color(hand_eval) if not hand_eval.is_empty() else owner_col
	var tsb: StyleBoxFlat = UITheme.make_panel_style(Color(0.11, 0.07, 0.04, 0.94), h_col, 8, 2)
	tsb.content_margin_left = 10
	tsb.content_margin_right = 10
	tsb.content_margin_top = 8
	tsb.content_margin_bottom = 8
	tray.add_theme_stylebox_override("panel", tsb)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	tray.add_child(vb)

	var head_lbl: Label = UITheme.make_label(owner_label, 13, owner_col)
	head_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(head_lbl)

	var dice_hb: HBoxContainer = HBoxContainer.new()
	dice_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	dice_hb.add_theme_constant_override("separation", 10)
	vb.add_child(dice_hb)

	for i in range(3):
		var die_tile: PanelContainer = PanelContainer.new()
		die_tile.custom_minimum_size = Vector2(54, 54)
		var is_rolled: bool = (i < dice_arr.size())
		var dsb: StyleBoxFlat = UITheme.make_panel_style(
			Color(0.96, 0.92, 0.82, 0.98) if is_rolled else Color(0.18, 0.13, 0.09, 0.90),
			h_col if is_rolled else Color(0.42, 0.32, 0.22, 0.85),
			8,
			2
		)
		dsb.content_margin_left = 7
		dsb.content_margin_right = 7
		dsb.content_margin_top = 7
		dsb.content_margin_bottom = 7
		die_tile.add_theme_stylebox_override("panel", dsb)
		if not is_rolled:
			var die_lbl: Label = UITheme.make_label("?", 26, UITheme.TEXT_MUTED)
			die_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			die_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			die_tile.add_child(die_lbl)
		else:
			var v: int = clampi(int(dice_arr[i]), 1, 6)
			if v == 1:
				var ace_center: CenterContainer = CenterContainer.new()
				ace_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				ace_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
				var ace_pip: Panel = Panel.new()
				ace_pip.custom_minimum_size = Vector2(16, 16)
				var ace_sb: StyleBoxFlat = StyleBoxFlat.new()
				ace_sb.bg_color = Color(0.76, 0.12, 0.14, 1.0)
				ace_sb.border_color = Color(0.46, 0.06, 0.08, 1.0)
				ace_sb.set_border_width_all(1)
				ace_sb.set_corner_radius_all(8)
				ace_pip.add_theme_stylebox_override("panel", ace_sb)
				ace_center.add_child(ace_pip)
				die_tile.add_child(ace_center)
			else:
				var pip_center: CenterContainer = CenterContainer.new()
				pip_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				pip_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
				var pip_grid: GridContainer = GridContainer.new()
				pip_grid.columns = 3
				pip_grid.add_theme_constant_override("h_separation", 4)
				pip_grid.add_theme_constant_override("v_separation", 4)
				var active_cells: Array = pip_layouts.get(v, []) as Array
				var pip_sb: StyleBoxFlat = StyleBoxFlat.new()
				pip_sb.bg_color = Color(0.11, 0.09, 0.13, 1.0)
				pip_sb.set_corner_radius_all(5)
				for cell_idx in range(9):
					if active_cells.has(cell_idx):
						var pip_dot: Panel = Panel.new()
						pip_dot.custom_minimum_size = Vector2(9, 9)
						pip_dot.add_theme_stylebox_override("panel", pip_sb)
						pip_grid.add_child(pip_dot)
					else:
						var spacer: Control = Control.new()
						spacer.custom_minimum_size = Vector2(9, 9)
						pip_grid.add_child(spacer)
				pip_center.add_child(pip_grid)
				die_tile.add_child(pip_center)
		dice_hb.add_child(die_tile)

	var callout_txt: String = "Ready to roll..."
	if not hand_eval.is_empty():
		var mult_i: int = int(hand_eval.get("mult", 1))
		var mult_s: String = (" [%dx]" % mult_i) if mult_i > 1 else ""
		var att_s: String = (" · Roll %d/3" % attempts) if attempts > 0 else ""
		callout_txt = "%s%s%s" % [str(hand_eval.get("name", "No Hand")), mult_s, att_s]
	var call_lbl: Label = UITheme.make_label(callout_txt, 13, h_col)
	call_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	call_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(call_lbl)
	return tray


func _open_minigame_dice() -> void:
	_open_dice()


func _open_dice() -> void:
	_clear()
	_set_header_emblem("card_game")
	AudioManager.play_bgm("bgm_tavern_dice", 0.35)
	var cur_rival: Dictionary = _get_chinchirorin_rival(_dice_rival_id)
	var jackpots_won: int = int(GameState.flags.get("dice_jackpots_won", 0))
	var high_roller_beaten: bool = GameState.has_flag("dice_high_roller_beaten")
	_title.text = "Dante's Crown-Dice Tavern (Chinchirorin)  •  %d Potch" % GameState.potch

	# Rules & Live Tally Strip
	var stats_card: PanelContainer = PanelContainer.new()
	stats_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.14, 0.09, 0.06, 0.96), UITheme.BORDER_GOLD, 7, 2))
	var stats_vb: VBoxContainer = VBoxContainer.new()
	stats_vb.add_theme_constant_override("separation", 4)
	stats_card.add_child(stats_vb)
	var rules_lbl: Label = UITheme.make_label(
		"Suikoden Chinchirorin Bowl: Triple 1s = 5x Grand Jackpot  •  Triples = 3x  •  Storm 4-5-6 = 2x  •  Pair+Point = 1x  •  Bust 1-2-3 = Pay 2x  •  Up to 3 casts per hand!",
		12,
		UITheme.TEXT_CREAM
	)
	rules_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_vb.add_child(rules_lbl)

	var tally_hb: HBoxContainer = HBoxContainer.new()
	tally_hb.add_theme_constant_override("separation", 14)
	stats_vb.add_child(tally_hb)
	tally_hb.add_child(UITheme.make_label("◈ Purse: %d Potch" % GameState.potch, 13, UITheme.TEXT_GOLD))
	tally_hb.add_child(UITheme.make_label("✦ Win Streak: %d" % _dice_win_streak, 13, Color(1.0, 0.72, 0.32, 1.0) if _dice_win_streak > 0 else UITheme.TEXT_MUTED))
	tally_hb.add_child(UITheme.make_label("★ Jackpots Won: %d" % jackpots_won, 13, Color(0.96, 0.84, 0.36, 1.0)))
	tally_hb.add_child(UITheme.make_label(
		"♛ High-Roller Crown: EARNED" if high_roller_beaten else "♛ High-Roller Crown: Beat Seraphina",
		13,
		UITheme.HP_GREEN if high_roller_beaten else UITheme.TEXT_MUTED
	))
	_body.add_child(stats_card)

	# 3 Escalating Tavern Rivals Selector Row
	var rivals_hb: HBoxContainer = HBoxContainer.new()
	rivals_hb.add_theme_constant_override("separation", 8)
	_body.add_child(rivals_hb)
	for r_v in CHINCHIRORIN_RIVALS:
		var r: Dictionary = r_v as Dictionary
		var rid: String = str(r.get("id", "pip"))
		var rname: String = str(r.get("name", rid))
		var rtitle: String = str(r.get("title", ""))
		var rmin: int = int(r.get("min_wager", 100))
		var rmax: int = int(r.get("max_wager", 500))
		var racc: Color = r.get("accent", UITheme.BORDER_GOLD) as Color
		var is_sel: bool = (rid == _dice_rival_id)
		var r_card: PanelContainer = PanelContainer.new()
		r_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(
			Color(0.22, 0.14, 0.08, 0.98) if is_sel else Color(0.11, 0.08, 0.07, 0.92),
			racc if is_sel else Color(0.38, 0.32, 0.28, 0.85),
			7,
			2 if is_sel else 1
		))
		var r_hb: HBoxContainer = HBoxContainer.new()
		r_hb.add_theme_constant_override("separation", 8)
		r_card.add_child(r_hb)

		var pt: TextureRect = TextureRect.new()
		pt.custom_minimum_size = Vector2(46, 46)
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pt.texture = DataRegistry.get_portrait_texture(str(r.get("portrait", "dante")))
		r_hb.add_child(pt)

		var r_vb: VBoxContainer = VBoxContainer.new()
		r_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r_vb.add_theme_constant_override("separation", 2)
		r_hb.add_child(r_vb)
		var crown_s: String = " ★" if (rid == "seraphina" and high_roller_beaten) else ""
		r_vb.add_child(UITheme.make_label("%s%s" % [rname, crown_s], 13, racc if is_sel else UITheme.TEXT_CREAM))
		r_vb.add_child(UITheme.make_label("%s · %d–%d Potch" % [rtitle, rmin, rmax], 11, UITheme.TEXT_MUTED))

		var pick_b: Button = Button.new()
		pick_b.text = "Active" if is_sel else "Challenge"
		pick_b.disabled = is_sel
		UITheme.style_button(pick_b, racc if is_sel else UITheme.BORDER_CRIMSON)
		pick_b.add_theme_font_size_override("font_size", 11)
		var cap_rid: String = rid
		pick_b.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_cursor")
			_dice_rival_id = cap_rid
			_dice_last_round = {}
			_open_dice()
		)
		r_vb.add_child(pick_b)
		rivals_hb.add_child(r_card)

	# Styled Carved-Oak Wooden Dice Bowl
	var bowl_panel: PanelContainer = PanelContainer.new()
	var bowl_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.20, 0.12, 0.06, 0.98), UITheme.BORDER_GOLD, 14, 3)
	bowl_sb.content_margin_left = 14
	bowl_sb.content_margin_right = 14
	bowl_sb.content_margin_top = 12
	bowl_sb.content_margin_bottom = 12
	bowl_panel.add_theme_stylebox_override("panel", bowl_sb)
	var bowl_vb: VBoxContainer = VBoxContainer.new()
	bowl_vb.add_theme_constant_override("separation", 10)
	bowl_panel.add_child(bowl_vb)

	var bowl_hdr: HBoxContainer = HBoxContainer.new()
	bowl_hdr.add_theme_constant_override("separation", 8)
	bowl_vb.add_child(bowl_hdr)
	var r_acc_cur: Color = cur_rival.get("accent", UITheme.BORDER_GOLD) as Color
	var bowl_title: Label = UITheme.make_label(
		"◆ Carved-Oak Chinchirorin Bowl  —  vs %s (%s)" % [str(cur_rival.get("name", "Rival")), str(cur_rival.get("title", ""))],
		15,
		r_acc_cur
	)
	bowl_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bowl_hdr.add_child(bowl_title)
	bowl_vb.add_child(UITheme.make_label("\"%s\"" % str(cur_rival.get("quote", "")), 12, Color(0.92, 0.85, 0.72, 0.94)))

	var p_dice: Array = []
	var p_eval: Dictionary = {}
	var p_att: int = 0
	var r_dice: Array = []
	var r_eval: Dictionary = {}
	var r_att: int = 0
	if bool(_dice_last_round.get("ok", false)) and str(_dice_last_round.get("rival_id", "")) == _dice_rival_id:
		var pr: Dictionary = _dice_last_round.get("player", {}) as Dictionary
		var rr: Dictionary = _dice_last_round.get("rival", {}) as Dictionary
		p_dice = pr.get("dice", []) as Array
		p_eval = pr.get("eval", {}) as Dictionary
		p_att = int(pr.get("attempts", 0))
		r_dice = rr.get("dice", []) as Array
		r_eval = rr.get("eval", {}) as Dictionary
		r_att = int(rr.get("attempts", 0))

	var trays_hb: HBoxContainer = HBoxContainer.new()
	trays_hb.add_theme_constant_override("separation", 10)
	bowl_vb.add_child(trays_hb)
	trays_hb.add_child(_build_dice_tray_panel("YOUR ROLL (Crimson Banner)", UITheme.TEXT_GOLD, p_dice, p_eval, p_att))
	var vs_lbl: Label = UITheme.make_label("VS", 18, UITheme.BORDER_GOLD)
	vs_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	trays_hb.add_child(vs_lbl)
	trays_hb.add_child(_build_dice_tray_panel("%s's ROLL" % str(cur_rival.get("name", "Rival")).to_upper(), r_acc_cur, r_dice, r_eval, r_att))

	# Outcome Callout Banner inside the Wooden Bowl
	if not _dice_last_round.is_empty():
		var out_str: String = str(_dice_last_round.get("outcome", ""))
		var out_col: Color = UITheme.HP_GREEN if out_str == "win" else (UITheme.HP_DANGER if out_str == "loss" else UITheme.TEXT_GOLD)
		if not bool(_dice_last_round.get("ok", false)):
			out_col = UITheme.HP_DANGER
		var out_msg: String = str(_dice_last_round.get("summary", _dice_last_round.get("reason", "")))
		var out_panel: PanelContainer = PanelContainer.new()
		out_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.09, 0.06, 0.05, 0.96), out_col, 6, 2))
		var out_lbl: Label = UITheme.make_label(out_msg, 14, out_col)
		out_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		out_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		out_panel.add_child(out_lbl)
		bowl_vb.add_child(out_panel)

	# Wager Action Buttons for Selected Rival
	var wager_hb: HBoxContainer = HBoxContainer.new()
	wager_hb.add_theme_constant_override("separation", 8)
	bowl_vb.add_child(wager_hb)
	var rival_wagers: Array = cur_rival.get("wagers", [100, 250, 500]) as Array
	for w_v in rival_wagers:
		var w_amt: int = int(w_v)
		var b: Button = Button.new()
		b.text = "◆ Roll for %d Potch" % w_amt
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = (GameState.potch < w_amt)
		UITheme.style_button(b, r_acc_cur if not b.disabled else Color(0.32, 0.28, 0.28, 0.85))
		var cap_w: int = w_amt
		var cap_id: String = _dice_rival_id
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_dice_roll")
			_dice_last_round = _play_chinchirorin_round(cap_id, cap_w)
			_open_dice()
		)
		wager_hb.add_child(b)
	_body.add_child(bowl_panel)

	_body.add_child(_build_card_game_quick_card("dice"))
	_body.add_child(_build_suggestion_box_quick_card())
	_body.add_child(_build_bounty_board_quick_card())
	if _is_fortress_theater_available():
		_body.add_child(_build_theater_quick_card())


func _ensure_card_game_ui() -> TabletopCardGameScript:
	if _card_game_ui == null or not is_instance_valid(_card_game_ui):
		_card_game_ui = TabletopCardGameScript.new()
		_card_game_ui.layer = layer + 3
		_card_game_ui.game_closed.connect(_on_card_game_closed)
		add_child(_card_game_ui)
	return _card_game_ui


func _open_card_game(return_to: String = "", rival_id: String = "") -> void:
	_card_game_return_to = return_to
	var cg: TabletopCardGameScript = _ensure_card_game_ui()
	cg.open_game(rival_id)


func _on_card_game_closed() -> void:
	if not visible:
		return
	if _card_game_return_to == "dice":
		_open_dice()
		_focus_first_control()
	elif _card_game_return_to == "inn":
		_open_inn()
		_focus_first_control()
	else:
		_close()


func _build_card_game_quick_card(return_to: String = "dice") -> PanelContainer:
	var beaten: int = TabletopCardGameScript.get_beaten_rival_count()
	var total_rivals: int = TabletopCardGameScript.get_total_rival_count()
	var owned_cards: int = TabletopCardGameScript.get_owned_card_count()
	var total_cards: int = TabletopCardGameScript.get_total_card_count()

	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color(0.24, 0.08, 0.12, 0.96),
		UITheme.BORDER_GOLD,
		8,
		2
	))
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	card.add_child(hb)

	var pt_frame: PanelContainer = PanelContainer.new()
	pt_frame.custom_minimum_size = Vector2(64, 64)
	pt_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color(0.11, 0.04, 0.07, 0.98),
		UITheme.BORDER_GOLD,
		6,
		2
	))
	var pt: TextureRect = TextureRect.new()
	pt.custom_minimum_size = Vector2(56, 56)
	pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pt.texture = DataRegistry.get_portrait_texture("dante")
	pt_frame.add_child(pt)
	hb.add_child(pt_frame)

	var info_vb: VBoxContainer = VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 3)
	hb.add_child(info_vb)

	var title_hb: HBoxContainer = HBoxContainer.new()
	title_hb.add_theme_constant_override("separation", 8)
	info_vb.add_child(title_hb)
	title_hb.add_child(_make_emblem_icon(str(FACILITY_EMBLEMS["card_game"]), 26))
	title_hb.add_child(UITheme.make_label(
		"◆ Banner & Crown (Card Duel · %d/%d Rivals)" % [beaten, total_rivals],
		15,
		UITheme.TEXT_GOLD
	))
	var sub_lbl: Label = UITheme.make_label(
		"3x3 Tabletop Card Duel — Flip adjacent rival cards by N/E/S/W ranks, score Double Flips, win Potch purses, and collect all %d/%d Starlight cards!" % [owned_cards, total_cards],
		12,
		UITheme.TEXT_CREAM
	)
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_vb.add_child(sub_lbl)

	var open_b: Button = Button.new()
	open_b.text = "◆ Play Cards"
	open_b.custom_minimum_size = Vector2(168, 46)
	UITheme.style_button(open_b, UITheme.BORDER_GOLD)
	open_b.add_theme_font_size_override("font_size", 15)
	var cap_ret: String = return_to
	open_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_open_card_game(cap_ret)
	)
	hb.add_child(open_b)
	return card


func _is_bathhouse_banter_unlocked(bid: String, sc: Dictionary) -> bool:
	if GameState.has_flag("played_scene_" + bid) or GameState.has_flag("played_bathhouse_" + bid) or GameState.has_flag("ng_plus_unlocked"):
		return true
	var min_tier: int = int(sc.get("min_castle_tier", 0))
	if min_tier > 1 and GameState.castle_tier < min_tier:
		return false
	var req_v: Variant = sc.get("required_stars", [])
	if typeof(req_v) == TYPE_ARRAY:
		for s_v in (req_v as Array):
			var sid: String = str(s_v)
			if sid != "" and not GameState.recruited_stars.has(sid):
				return false
	return true


func _is_bathhouse_banter_played(bid: String) -> bool:
	return GameState.has_flag("played_scene_" + bid) or GameState.has_flag("played_bathhouse_" + bid)


func _open_bathhouse() -> void:
	_clear()
	_title.text = "Master Orlov's Cedar Hot Springs Bathhouse"
	var bath_temp_hp: int = GameState.apply_rest_morale_bonus()
	AudioManager.play_sfx("sfx_magic_water")

	# Warm Cedar-Steam Ambient Header Card
	var steam_card: PanelContainer = PanelContainer.new()
	steam_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.24, 0.14, 0.09, 0.96), Color(0.88, 0.64, 0.34, 0.98), 8, 2))
	var steam_outer: VBoxContainer = VBoxContainer.new()
	steam_outer.add_theme_constant_override("separation", 8)
	steam_card.add_child(steam_outer)

	var mist_strip: ColorRect = ColorRect.new()
	mist_strip.custom_minimum_size = Vector2(0, 5)
	mist_strip.color = Color(0.98, 0.92, 0.80, 0.28)
	steam_outer.add_child(mist_strip)

	var shb: HBoxContainer = HBoxContainer.new()
	shb.add_theme_constant_override("separation", 14)
	steam_outer.add_child(shb)

	var orlov_pt: TextureRect = TextureRect.new()
	orlov_pt.custom_minimum_size = Vector2(64, 64)
	orlov_pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	orlov_pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	orlov_pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	orlov_pt.texture = DataRegistry.get_portrait_texture("orlov_bath")
	shb.add_child(orlov_pt)

	var svb: VBoxContainer = VBoxContainer.new()
	svb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svb.add_theme_constant_override("separation", 4)
	shb.add_child(svb)

	var bath_bonus_suffix: String = " (+%d Fortress Morale Temp HP!)" % bath_temp_hp if bath_temp_hp > 0 else ""
	svb.add_child(UITheme.make_label("✦ Warm Cedar-Steam Springs — Party Fully Restored!%s" % bath_bonus_suffix, 17, Color(1.0, 0.88, 0.62, 1.0)))
	var steam_desc: Label = UITheme.make_label(
		"Fragrant red-cedar steam rises over the river-heated mineral basins. Your active party's HP and all 4-tier Rune Spell charges have been completely restored.",
		13,
		Color(0.96, 0.91, 0.82, 1.0)
	)
	steam_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	svb.add_child(steam_desc)
	_body.add_child(steam_card)

	# Quick-Access Orchard & Herb Garden Harvest Card (Docks & Garden Wing)
	_body.add_child(_build_orchard_harvest_card(func() -> void: _open_bathhouse()))

	var unlocked_list: Array[Dictionary] = []
	var locked_list: Array[Dictionary] = []
	var new_count: int = 0
	for i in range(1, 11):
		var bid: String = "banter_bathhouse_%02d" % i
		if not DataRegistry.dialogues.has(bid):
			continue
		var sc: Dictionary = DataRegistry.dialogues[bid]
		var entry: Dictionary = {"id": bid, "index": i, "scene": sc}
		if _is_bathhouse_banter_unlocked(bid, sc):
			unlocked_list.append(entry)
			if not _is_bathhouse_banter_played(bid):
				new_count += 1
		else:
			locked_list.append(entry)

	var summary_txt: String = "✦ Bathhouse Banter Episodes — %d / 10 Unlocked" % unlocked_list.size()
	if new_count > 0:
		summary_txt += "   •   ★ %d NEW!" % new_count
	_body.add_child(UITheme.make_label(summary_txt, 15, Color(1.0, 0.85, 0.52, 1.0)))

	if unlocked_list.is_empty():
		_body.add_child(UITheme.make_label(
			"Soak in the mineral steam! Recruit more companions and expand Fortress Alabaster to overhear all 10 bathhouse banter scenes.",
			13,
			Color(0.86, 0.78, 0.68, 1.0)
		))

	for u_entry in unlocked_list:
		var bid: String = str(u_entry["id"])
		var idx_n: int = int(u_entry["index"])
		var sc: Dictionary = u_entry["scene"]
		var is_played: bool = _is_bathhouse_banter_played(bid)
		var is_new: bool = not is_played
		var sc_title: String = str(sc.get("title", bid))

		var bcard: PanelContainer = PanelContainer.new()
		bcard.add_theme_stylebox_override("panel", UITheme.make_panel_style(
			Color(0.22, 0.14, 0.10, 0.96) if is_new else Color(0.16, 0.11, 0.09, 0.92),
			Color(1.0, 0.84, 0.36, 1.0) if is_new else Color(0.68, 0.48, 0.28, 0.90),
			6,
			2 if is_new else 1
		))
		var bhb: HBoxContainer = HBoxContainer.new()
		bhb.add_theme_constant_override("separation", 10)
		bcard.add_child(bhb)

		var req_v: Variant = sc.get("required_stars", [])
		var cast_names: Array[String] = []
		var lead_sid: String = "orlov_bath"
		if typeof(req_v) == TYPE_ARRAY and not (req_v as Array).is_empty():
			lead_sid = str((req_v as Array)[0])
			for r_v in (req_v as Array):
				var rsid: String = str(r_v)
				var sdef: Dictionary = DataRegistry.stars.get(rsid, {})
				cast_names.append(str(sdef.get("name", rsid.capitalize())))

		var pt: TextureRect = TextureRect.new()
		pt.custom_minimum_size = Vector2(48, 48)
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pt.texture = DataRegistry.get_portrait_texture(lead_sid)
		bhb.add_child(pt)

		var info_vb: VBoxContainer = VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 2)
		bhb.add_child(info_vb)

		var title_row: HBoxContainer = HBoxContainer.new()
		title_row.add_theme_constant_override("separation", 8)
		info_vb.add_child(title_row)
		title_row.add_child(UITheme.make_label("#%02d  %s" % [idx_n, sc_title], 15, Color(1.0, 0.90, 0.64, 1.0) if is_new else UITheme.TEXT_CREAM))
		if is_new:
			var new_pill: PanelContainer = PanelContainer.new()
			var np_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.68, 0.22, 0.10, 0.98), Color(1.0, 0.86, 0.36, 1.0), 4, 1)
			np_sb.content_margin_left = 7
			np_sb.content_margin_right = 7
			np_sb.content_margin_top = 1
			np_sb.content_margin_bottom = 1
			new_pill.add_theme_stylebox_override("panel", np_sb)
			new_pill.add_child(UITheme.make_label("NEW!", 11, Color(1.0, 0.95, 0.72, 1.0)))
			title_row.add_child(new_pill)
		else:
			title_row.add_child(UITheme.make_label("[VIEWED ✓]", 12, UITheme.HP_GREEN))

		if not cast_names.is_empty():
			info_vb.add_child(UITheme.make_label("Featuring: %s" % ", ".join(cast_names), 12, Color(0.88, 0.78, 0.66, 1.0)))

		var listen_b: Button = Button.new()
		listen_b.text = "✦ Listen In" if is_new else "✦ Replay"
		UITheme.style_button(listen_b, UITheme.BORDER_GOLD if is_new else Color(0.68, 0.48, 0.28, 0.95))
		listen_b.add_theme_font_size_override("font_size", 14)
		var cap_bid: String = bid
		var cap_sc: Dictionary = sc
		listen_b.pressed.connect(func() -> void:
			_open_bathhouse_banter_reader(cap_bid, cap_sc)
		)
		bhb.add_child(listen_b)
		_body.add_child(bcard)

	if not locked_list.is_empty():
		_body.add_child(UITheme.make_label("Locked Bathhouse Banter (%d Remaining)" % locked_list.size(), 14, UITheme.TEXT_MUTED))
		for l_entry in locked_list:
			var idx_n: int = int(l_entry["index"])
			var sc: Dictionary = l_entry["scene"]
			var sc_title: String = str(sc.get("title", str(l_entry["id"])))
			var req_v: Variant = sc.get("required_stars", [])
			var missing_names: Array[String] = []
			if typeof(req_v) == TYPE_ARRAY:
				for r_v in (req_v as Array):
					var rsid: String = str(r_v)
					if not GameState.recruited_stars.has(rsid):
						var sdef: Dictionary = DataRegistry.stars.get(rsid, {})
						missing_names.append(str(sdef.get("name", rsid.capitalize())))
			var min_t: int = int(sc.get("min_castle_tier", 0))
			var req_bits: Array[String] = []
			if min_t > 1 and GameState.castle_tier < min_t:
				req_bits.append("Fortress Tier %d" % min_t)
			if not missing_names.is_empty():
				req_bits.append("Recruit: %s" % ", ".join(missing_names))
			var lcard: PanelContainer = PanelContainer.new()
			lcard.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.12, 0.09, 0.09, 0.80), Color(0.38, 0.30, 0.26, 0.85), 5, 1))
			var lvb: VBoxContainer = VBoxContainer.new()
			lvb.add_theme_constant_override("separation", 2)
			lcard.add_child(lvb)
			lvb.add_child(UITheme.make_label("#%02d  %s  [LOCKED]" % [idx_n, sc_title], 14, UITheme.TEXT_MUTED))
			if not req_bits.is_empty():
				lvb.add_child(UITheme.make_label("Unlock: %s" % "  •  ".join(req_bits), 12, Color(0.68, 0.62, 0.58, 0.90)))
			_body.add_child(lcard)


func _open_bathhouse_banter_reader(bid: String, sc: Dictionary) -> void:
	GameState.set_flag("played_scene_" + bid, true)
	GameState.set_flag("played_bathhouse_" + bid, true)
	AudioManager.play_sfx("sfx_page_turn")
	_clear()
	_title.text = "✦ Bathhouse Banter — %s" % str(sc.get("title", bid))

	var bk_top: Button = Button.new()
	bk_top.text = "← Back to Cedar Bathhouse"
	UITheme.style_button(bk_top, Color(0.88, 0.64, 0.34, 0.98))
	bk_top.pressed.connect(_open_bathhouse)
	_body.add_child(bk_top)

	var lines_v: Variant = sc.get("lines", [])
	var lines: Array = lines_v if typeof(lines_v) == TYPE_ARRAY else []
	for ln_v in lines:
		if typeof(ln_v) != TYPE_DICTIONARY:
			continue
		var ln: Dictionary = ln_v
		var sp_id: String = str(ln.get("speaker_id", ""))
		var sp_name: String = str(ln.get("speaker", ""))
		var txt: String = str(ln.get("text", ""))
		var is_narr: bool = (sp_id == "" or sp_id == "narrator" or sp_name.to_lower() == "narrator")

		var lcard: PanelContainer = PanelContainer.new()
		lcard.add_theme_stylebox_override("panel", UITheme.make_panel_style(
			Color(0.20, 0.13, 0.10, 0.95) if not is_narr else Color(0.15, 0.11, 0.09, 0.90),
			Color(0.86, 0.62, 0.34, 0.92) if not is_narr else Color(0.52, 0.40, 0.30, 0.80),
			6,
			1
		))
		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		lcard.add_child(hb)

		if not is_narr:
			var pt: TextureRect = TextureRect.new()
			pt.custom_minimum_size = Vector2(50, 50)
			pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			pt.texture = DataRegistry.get_portrait_texture(sp_id)
			hb.add_child(pt)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 2)
		hb.add_child(vb)
		if sp_name != "":
			vb.add_child(UITheme.make_label(sp_name, 14, Color(1.0, 0.86, 0.56, 1.0) if not is_narr else UITheme.TEXT_MUTED))
		var tlbl: Label = UITheme.make_label(txt if is_narr else "\"%s\"" % txt, 14, UITheme.TEXT_CREAM)
		tlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(tlbl)
		_body.add_child(lcard)

	var bk_bot: Button = Button.new()
	bk_bot.text = "← Back to Cedar Bathhouse"
	UITheme.style_button(bk_bot, Color(0.88, 0.64, 0.34, 0.98))
	bk_bot.pressed.connect(_open_bathhouse)
	_body.add_child(bk_bot)
	_focus_first_control()


func _is_cg_unlocked(entry: Dictionary) -> bool:
	var cid: String = str(entry.get("id", ""))
	if GameState.has_flag("ng_plus_unlocked") or GameState.has_flag("viewed_cg_" + cid):
		return true
	if entry.has("unlock_ending"):
		var req_end: String = str(entry.get("unlock_ending", ""))
		return req_end != "" and GameState.ending_unlocked == req_end
	if entry.has("unlock_flag"):
		var req_flag: String = str(entry.get("unlock_flag", ""))
		return req_flag != "" and GameState.has_flag(req_flag)
	var cur_act: int = int(QuestGraphEngine.get_current_chapter_data().get("act", 0))
	var req_act: int = int(entry.get("unlock_act", 0))
	return cur_act >= req_act


func _count_unlocked_cgs() -> int:
	var cnt: int = 0
	for entry in LIBRARY_CG_ENTRIES:
		if _is_cg_unlocked(entry):
			cnt += 1
	return cnt


func _count_defeated_bestiary() -> int:
	var cnt: int = 0
	for e_v in DataRegistry.enemies.values():
		if typeof(e_v) != TYPE_DICTIONARY:
			continue
		var ed: Dictionary = e_v
		if _is_enemy_defeated(str(ed.get("id", ""))):
			cnt += 1
	return cnt


func _count_unlocked_codex() -> int:
	var cur_act: int = int(QuestGraphEngine.get_current_chapter_data().get("act", 0))
	var cnt: int = 0
	for e_v in DataRegistry.world_codex:
		if typeof(e_v) != TYPE_DICTIONARY:
			continue
		var e: Dictionary = e_v
		var req_act: int = int(e.get("unlock_act", 0))
		if cur_act >= req_act or GameState.recruited_stars.has("julian_quill") or GameState.has_flag("ng_plus_unlocked"):
			cnt += 1
	return cnt


func _build_orchard_harvest_card(refresh_cb: Callable) -> PanelContainer:
	var st: Dictionary = castle_engine.get_castle_harvest_status()
	var tier: int = int(st.get("tier", 1))
	var ready: bool = bool(st.get("ready", false))
	var rem: int = int(st.get("battles_remaining", 0))
	var has_maren: bool = bool(st.get("has_maren", false))
	var has_florian: bool = bool(st.get("has_florian", false))

	var card: PanelContainer = PanelContainer.new()
	var border_col: Color = Color(0.38, 0.84, 0.52, 1.0) if ready else Color(0.45, 0.48, 0.42, 0.88)
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.09, 0.15, 0.11, 0.95), border_col, 7, 2))
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 10)
	vb.add_child(top_hb)

	var info_vb: VBoxContainer = VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 3)
	top_hb.add_child(info_vb)

	info_vb.add_child(UITheme.make_label(
		"✦ Orchard & Herb Garden  •  Fortress Tier %d Yield" % tier,
		16,
		Color(0.62, 0.96, 0.68, 1.0) if ready else UITheme.TEXT_GOLD
	))

	var status_txt: String = "Fresh medicinal herbs & culinary ingredients are ripe and ready to gather!" if ready else (
		"Beds are regrowing — win %d more battle(s) or begin a new chapter to harvest again." % rem
	)
	var status_lbl: Label = UITheme.make_label(status_txt, 13, UITheme.TEXT_CREAM if ready else UITheme.TEXT_MUTED)
	status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_vb.add_child(status_lbl)

	var maren_tag: String = "✓ Maren Clover (+Herbs & Truffles)" if has_maren else "○ Maren Clover (Unrecruited)"
	var florian_tag: String = "✓ Florian Briar (+Saffron & Frostberries)" if has_florian else "○ Florian Briar (Unrecruited)"
	info_vb.add_child(UITheme.make_label(
		"Garden Stewards: %s   •   %s" % [maren_tag, florian_tag],
		12,
		Color(0.76, 0.92, 0.78, 0.95) if (has_maren or has_florian) else UITheme.TEXT_MUTED
	))

	var harvest_b: Button = Button.new()
	harvest_b.custom_minimum_size = Vector2(210, 44)
	if ready:
		harvest_b.text = "✦ Gather Harvest"
		UITheme.style_button(harvest_b, Color(0.38, 0.86, 0.54, 1.0))
	else:
		harvest_b.text = "• Regrowing (%d Battles)" % rem
		harvest_b.disabled = true
		UITheme.style_button(harvest_b, Color(0.42, 0.44, 0.42, 0.85))
	harvest_b.pressed.connect(func() -> void:
		var res: Dictionary = castle_engine.collect_castle_harvest()
		if bool(res.get("ok", false)):
			AudioManager.play_sfx("sfx_confirm")
			_harvest_feedback = "✓ " + str(res.get("summary", "Harvest gathered!"))
			_harvest_feedback_color = UITheme.HP_GREEN
		else:
			AudioManager.play_sfx("sfx_error")
			_harvest_feedback = str(res.get("reason", "Harvest not ready yet."))
			_harvest_feedback_color = UITheme.HP_WARN
		if refresh_cb.is_valid():
			refresh_cb.call()
	)
	top_hb.add_child(harvest_b)

	if _harvest_feedback != "":
		var fb_lbl: Label = UITheme.make_label(_harvest_feedback, 13, _harvest_feedback_color)
		fb_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(fb_lbl)

	return card


func _open_orchard() -> void:
	_clear()
	_title.text = "Fortress Alabaster — Orchard & Herb Garden"
	_body.add_child(_build_orchard_harvest_card(func() -> void: _open_orchard()))
	var bath_b: Button = Button.new()
	bath_b.text = "Visit Master Orlov's Cedar Bathhouse"
	UITheme.style_button(bath_b)
	bath_b.pressed.connect(_open_bathhouse)
	_body.add_child(bath_b)


func _count_forged_bonds(bond_scenes: Array[Dictionary]) -> int:
	var cnt: int = 0
	for sc in bond_scenes:
		var bid: String = str(sc.get("id", sc.get("scene_id", "")))
		if bid != "" and (GameState.has_flag("played_bond_" + bid) or GameState.has_flag("played_scene_" + bid) or GameState.has_flag("flag_" + bid + "_max")):
			cnt += 1
	return cnt


func _open_gallery(tab: String = "") -> void:
	if tab != "":
		var norm_tab: String = "medals" if tab == "achievements" else tab
		if norm_tab != "books":
			_selected_book_id = ""
			_book_page_idx = 0
		if norm_tab != "music":
			_music_auto_cycle = false
			_music_auto_timer = 0.0
		_library_tab = norm_tab
	if _library_tab == "achievements":
		_library_tab = "medals"
	_clear()
	_in_library = true
	if _library_tab == "medals":
		_set_header_emblem("medals")
	else:
		_set_header_emblem("suggestion_box")
	_title.text = "Fortress Alabaster Library & Archives"

	var bond_scenes: Array[Dictionary] = _load_companion_bond_scenes()
	var tracks: Array[Dictionary] = _get_audio_manifest_tracks()

	var cg_unlocked: int = _count_unlocked_cgs()
	var cg_total: int = LIBRARY_CG_ENTRIES.size()
	var enemy_logged: int = _count_defeated_bestiary()
	var enemy_total: int = maxi(78, DataRegistry.enemies.size()) if DataRegistry.enemies.is_empty() else DataRegistry.enemies.size()
	var codex_unlocked: int = _count_unlocked_codex()
	var codex_total: int = maxi(12, DataRegistry.world_codex.size()) if DataRegistry.world_codex.is_empty() else DataRegistry.world_codex.size()
	var books_unlocked: int = count_unlocked_old_books()
	var books_total: int = get_old_books_total()
	var bond_forged: int = _count_forged_bonds(bond_scenes)
	var bond_total: int = maxi(36, bond_scenes.size()) if bond_scenes.is_empty() else bond_scenes.size()
	var track_count: int = maxi(40, tracks.size()) if tracks.is_empty() else tracks.size()
	var medals_earned: int = count_unlocked_achievements()
	var medals_total: int = get_achievements_total()

	var tab_bar: GridContainer = GridContainer.new()
	tab_bar.columns = 4
	tab_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_bar.add_theme_constant_override("h_separation", 5)
	tab_bar.add_theme_constant_override("v_separation", 5)
	var tabs: Array[Dictionary] = [
		{"id": "cg", "label": "CG Gallery (%d/%d)" % [cg_unlocked, cg_total]},
		{"id": "bestiary", "label": "Bestiary (%d/%d)" % [enemy_logged, enemy_total]},
		{"id": "codex", "label": "World Codex (%d/%d)" % [codex_unlocked, codex_total]},
		{"id": "books", "label": "◈ Old Books (%d/%d)" % [books_unlocked, books_total]},
		{"id": "bonds", "label": "Bonds (%d/%d)" % [bond_forged, bond_total]},
		{"id": "music", "label": "Music Hall (%d)" % track_count},
		{"id": "medals", "label": "★ Hall of Embers (%d/%d)" % [medals_earned, medals_total]},
	]
	for t_info in tabs:
		var tid: String = str(t_info["id"])
		var btn: Button = Button.new()
		btn.text = str(t_info["label"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var is_active: bool = (_library_tab == tid)
		UITheme.style_button(btn, UITheme.BORDER_GOLD if is_active else UITheme.BORDER_CRIMSON)
		btn.add_theme_font_size_override("font_size", 12)
		var pick_tid: String = tid
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_page_turn")
			if pick_tid == "books":
				_selected_book_id = ""
				_book_page_idx = 0
			_suppress_clear_refocus = true
			_open_gallery(pick_tid)
			_suppress_clear_refocus = false
			call_deferred("_apply_focus_active_library_tab")
		)
		tab_bar.add_child(btn)
		_library_tab_buttons[tid] = btn
	_body.add_child(tab_bar)

	# Compact 1-row quick-launch bar so every Library tab (especially Music Hall) stays cleanly above the fold!
	var lib_unlocked_letters: Array[Dictionary] = get_unlocked_letters()
	var lib_unread_letters: int = count_unread_letters()
	var lib_total_letters: int = get_suggestion_box_letters().size()
	var quick_bar: HBoxContainer = HBoxContainer.new()
	quick_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quick_bar.add_theme_constant_override("separation", 6)
	_body.add_child(quick_bar)

	var b_lib_sbox: Button = Button.new()
	b_lib_sbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var unread_suffix: String = " (%d New)" % lib_unread_letters if lib_unread_letters > 0 else ""
	b_lib_sbox.text = "❖ Suggestion Box %d/%d%s" % [lib_unlocked_letters.size(), lib_total_letters, unread_suffix]
	UITheme.style_button(b_lib_sbox, UITheme.BORDER_GOLD if lib_unread_letters > 0 else Color(0.56, 0.34, 0.28, 0.96))
	b_lib_sbox.add_theme_font_size_override("font_size", 12)
	b_lib_sbox.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_open_suggestion_box()
	)
	quick_bar.add_child(b_lib_sbox)

	var b_lib_unite: Button = Button.new()
	b_lib_unite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_lib_unite.text = "⚔ Unite Attack Codex"
	UITheme.style_button(b_lib_unite, UITheme.BORDER_GOLD)
	b_lib_unite.add_theme_font_size_override("font_size", 12)
	b_lib_unite.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_unite_codex_filter = "all"
		_unite_codex_feedback = ""
		_unite_codex_return_to = "library"
		_open_unite_codex()
	)
	quick_bar.add_child(b_lib_unite)

	var b_lib_atlas: Button = Button.new()
	b_lib_atlas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_lib_atlas.text = "◈ Cartographer's Atlas"
	UITheme.style_button(b_lib_atlas, Color(0.42, 0.80, 0.96, 1.0))
	b_lib_atlas.add_theme_font_size_override("font_size", 12)
	b_lib_atlas.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_atlas_return_to = "library"
		_open_region_atlas()
	)
	quick_bar.add_child(b_lib_atlas)

	if _is_fortress_theater_available():
		var b_lib_theater: Button = Button.new()
		b_lib_theater.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_lib_theater.text = "✦ Fortress Theater"
		UITheme.style_button(b_lib_theater, Color(0.92, 0.62, 0.98, 1.0))
		b_lib_theater.add_theme_font_size_override("font_size", 12)
		b_lib_theater.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_page_turn")
			_open_theater()
		)
		quick_bar.add_child(b_lib_theater)

	# Keep the Angler's Log & Hall of Embers mastery emblem ribbon on the primary Library/CG overview tab
	if _library_tab == "cg":
		var fish_caught_cnt: int = _count_caught_fish_static()
		var lib_mastery_card: PanelContainer = PanelContainer.new()
		lib_mastery_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.08, 0.12, 0.17, 0.94), Color(0.36, 0.78, 0.92, 0.90), 6, 1))
		var lm_hb: HBoxContainer = HBoxContainer.new()
		lm_hb.add_theme_constant_override("separation", 10)
		lib_mastery_card.add_child(lm_hb)
		lm_hb.add_child(_make_emblem_icon(str(FACILITY_EMBLEMS["fishing"]), 26))
		var fish_lbl: Label = UITheme.make_label(
			"Silver-Weir Angler's Log: %d / 16 Species Caught" % fish_caught_cnt,
			13,
			Color(0.56, 0.94, 1.0, 1.0)
		)
		fish_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lm_hb.add_child(fish_lbl)
		lm_hb.add_child(_make_emblem_icon(str(FACILITY_EMBLEMS["medals"]), 26))
		lm_hb.add_child(UITheme.make_label(
			"Hall of Embers: %d / %d Medals" % [medals_earned, medals_total],
			13,
			UITheme.TEXT_GOLD
		))
		_body.add_child(lib_mastery_card)

	match _library_tab:
		"bestiary":
			_render_library_bestiary_tab()
		"codex":
			_render_library_codex_tab()
		"books":
			_render_library_books_tab()
		"bonds":
			_render_library_bonds_tab(bond_scenes)
		"music":
			_render_library_music_tab(tracks)
		"medals", "achievements":
			_render_library_medals_tab()
		_:
			_render_library_cg_tab()


func _render_library_cg_tab() -> void:
	_body.add_child(UITheme.make_label(
		"Key Story Illustrations (%d / %d Unlocked) — Click any painting to inspect full-size." % [_count_unlocked_cgs(), LIBRARY_CG_ENTRIES.size()],
		15,
		UITheme.TEXT_GOLD
	))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for entry in LIBRARY_CG_ENTRIES:
		var cid: String = str(entry["id"])
		var ctitle: String = str(entry["title"])
		var tex: Texture2D = DataRegistry.get_cg_texture(cid)
		if tex == null:
			continue
		var is_unl: bool = _is_cg_unlocked(entry)
		var card: PanelContainer = PanelContainer.new()
		UITheme.style_panel(card, UITheme.BORDER_GOLD if is_unl else Color(0.38, 0.34, 0.44, 0.90))
		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		card.add_child(vb)
		var tr: TextureRect = TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2(420, 236)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		if not is_unl:
			tr.modulate = Color(0.08, 0.07, 0.12, 0.88)
		vb.add_child(tr)
		var row: HBoxContainer = HBoxContainer.new()
		var badge: String = "  ✓" if is_unl else ""
		var lbl: Label = UITheme.make_label((ctitle + badge) if is_unl else "Sealed Story Illustration", 14, UITheme.TEXT_GOLD if is_unl else UITheme.TEXT_MUTED)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.clip_text = true
		lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(lbl)
		var view_b: Button = Button.new()
		view_b.text = "Inspect" if is_unl else "Locked"
		view_b.disabled = not is_unl
		UITheme.style_button(view_b, UITheme.BORDER_GOLD if is_unl else Color(0.36, 0.34, 0.42, 0.85))
		view_b.add_theme_font_size_override("font_size", 13)
		var target_cid: String = cid
		var target_title: String = ctitle
		view_b.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_page_turn")
			_open_cg_fullscreen(target_cid, target_title)
		)
		row.add_child(view_b)
		vb.add_child(row)
		grid.add_child(card)
	_body.add_child(grid)


func _open_cg_fullscreen(cg_id: String, cg_title: String) -> void:
	GameState.set_flag("viewed_cg_" + cg_id, true)
	_clear()
	_title.text = "CG Gallery — %s" % cg_title
	var back_b: Button = Button.new()
	back_b.text = "← Back to CG Gallery"
	UITheme.style_button(back_b)
	back_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_open_gallery("cg")
	)
	_body.add_child(back_b)
	var tex: Texture2D = DataRegistry.get_cg_texture(cg_id)
	if tex != null:
		var tr: TextureRect = TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2(920, 500)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_body.add_child(tr)


func _is_enemy_defeated(enemy_id: String) -> bool:
	return GameState.defeated_bosses.has(enemy_id) or GameState.has_flag("defeated_enemy_" + enemy_id) or GameState.has_flag("bestiary_" + enemy_id)


func _render_library_bestiary_tab() -> void:
	var all_enemies: Array[Dictionary] = []
	var boss_total: int = 0
	var defeated_total: int = 0
	var defeated_bosses_cnt: int = 0
	for e_v in DataRegistry.enemies.values():
		if typeof(e_v) != TYPE_DICTIONARY:
			continue
		var ed: Dictionary = e_v
		all_enemies.append(ed)
		var eid: String = str(ed.get("id", ""))
		var is_b: bool = bool(ed.get("is_boss", false))
		var is_def: bool = _is_enemy_defeated(eid)
		if is_b:
			boss_total += 1
		if is_def:
			defeated_total += 1
			if is_b:
				defeated_bosses_cnt += 1

	all_enemies.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var act_a: int = int(a.get("act", 0))
		var act_b: int = int(b.get("act", 0))
		if act_a != act_b:
			return act_a < act_b
		var lv_a: int = int(a.get("level", 1))
		var lv_b: int = int(b.get("level", 1))
		if lv_a != lv_b:
			return lv_a < lv_b
		var ba: int = 1 if bool(a.get("is_boss", false)) else 0
		var bb: int = 1 if bool(b.get("is_boss", false)) else 0
		if ba != bb:
			return ba < bb
		return str(a.get("name", "")) < str(b.get("name", ""))
	)

	_body.add_child(UITheme.make_label(
		"Orenthian Bestiary (%d Entries)  •  Vanquished: %d  •  Bosses Defeated: %d / %d" % [
			all_enemies.size(), defeated_total, defeated_bosses_cnt, boss_total
		],
		15,
		UITheme.TEXT_GOLD
	))

	var fbar: HBoxContainer = HBoxContainer.new()
	fbar.add_theme_constant_override("separation", 6)
	var filters: Array[Dictionary] = [
		{"id": "all", "label": "All (%d)" % all_enemies.size()},
		{"id": "bosses", "label": "Bosses (%d)" % boss_total},
		{"id": "defeated", "label": "Defeated (%d)" % defeated_total},
		{"id": "act0_1", "label": "Act 0–1"},
		{"id": "act2", "label": "Act 2"},
		{"id": "act3_4", "label": "Act 3–4"},
	]
	for fi in filters:
		var fid: String = str(fi["id"])
		var fb: Button = Button.new()
		fb.text = str(fi["label"])
		UITheme.style_button(fb, UITheme.BORDER_GOLD if _bestiary_filter == fid else UITheme.BORDER_CRIMSON)
		fb.add_theme_font_size_override("font_size", 13)
		var pick_f: String = fid
		fb.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_cursor")
			_bestiary_filter = pick_f
			_open_gallery("bestiary")
		)
		fbar.add_child(fb)
	_body.add_child(fbar)

	var shown: int = 0
	for ed in all_enemies:
		var eid: String = str(ed.get("id", ""))
		var is_b: bool = bool(ed.get("is_boss", false))
		var act: int = int(ed.get("act", 0))
		var is_def: bool = _is_enemy_defeated(eid)
		if _bestiary_filter == "bosses" and not is_b:
			continue
		if _bestiary_filter == "defeated" and not is_def:
			continue
		if _bestiary_filter == "act0_1" and act > 1:
			continue
		if _bestiary_filter == "act2" and act != 2:
			continue
		if _bestiary_filter == "act3_4" and act < 3:
			continue

		shown += 1
		var card: PanelContainer = PanelContainer.new()
		var border_col: Color = UITheme.BORDER_GOLD if is_def else (UITheme.BORDER_CRIMSON if is_b else Color(0.36, 0.34, 0.44, 0.95))
		var bg_col: Color = Color(0.15, 0.13, 0.19, 0.96) if is_def else UITheme.BG_CARD
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(bg_col, border_col, 6, 2))

		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		card.add_child(hb)

		var sp_frame: PanelContainer = PanelContainer.new()
		sp_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.07, 0.06, 0.10, 0.95), border_col, 4, 1))
		sp_frame.custom_minimum_size = Vector2(76, 76)
		hb.add_child(sp_frame)

		var sp_tr: TextureRect = TextureRect.new()
		sp_tr.custom_minimum_size = Vector2(64, 64)
		sp_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sp_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sp_tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var sp_path: String = "res://assets/art/sprites/enemies/%s.png" % eid
		if ResourceLoader.exists(sp_path):
			sp_tr.texture = load(sp_path) as Texture2D
		sp_frame.add_child(sp_tr)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 3)
		hb.add_child(info)

		var boss_tag: String = "[BOSS] " if is_b else ""
		var def_tag: String = "  ★ VANQUISHED" if is_def else ""
		var head_col: Color = UITheme.TEXT_GOLD if is_def else (Color(1.0, 0.56, 0.48, 1.0) if is_b else UITheme.TEXT_CREAM)
		info.add_child(UITheme.make_label(
			"%s%s  —  Lv.%d  (Act %d)%s" % [boss_tag, str(ed.get("name", eid)), int(ed.get("level", 1)), act, def_tag],
			16,
			head_col
		))

		var st: Dictionary = ed.get("stats", {})
		info.add_child(UITheme.make_label(
			"HP %d  •  ATK %d  •  DEF %d  •  MAG %d  •  SPD %d   |   Rewards: %d XP, %d Potch" % [
				int(st.get("hp", 0)),
				int(st.get("atk", 0)),
				int(st.get("def", 0)),
				int(st.get("mag", 0)),
				int(st.get("spd", 0)),
				int(ed.get("xp", 0)),
				int(ed.get("potch", 0)),
			],
			13,
			UITheme.TEXT_CREAM
		))

		var elem_row: HFlowContainer = HFlowContainer.new()
		elem_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		elem_row.add_theme_constant_override("h_separation", 10)
		elem_row.add_theme_constant_override("v_separation", 4)
		elem_row.add_child(_build_bestiary_element_group("Weak:", ed.get("weaknesses", []), Color(1.0, 0.66, 0.34, 1.0), not is_def))
		elem_row.add_child(UITheme.make_label("•", 12, UITheme.TEXT_MUTED))
		elem_row.add_child(_build_bestiary_element_group("Resist:", ed.get("resistances", []), Color(0.54, 0.84, 1.0, 1.0), not is_def))
		var imm_str: String = _join_elements(ed.get("immunities", []))
		if imm_str != "None":
			elem_row.add_child(UITheme.make_label("•", 12, UITheme.TEXT_MUTED))
			elem_row.add_child(UITheme.make_label("Immune: %s" % imm_str, 12, Color(0.84, 0.72, 1.0, 1.0)))
		info.add_child(elem_row)

		var desc_lbl: Label = UITheme.make_label(str(ed.get("description", "")), 13, UITheme.TEXT_MUTED)
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(desc_lbl)

		_body.add_child(card)

	if shown == 0:
		_body.add_child(UITheme.make_label("No bestiary entries match this filter yet. Defeat foes and bosses across Orenthia to highlight them here!", 15, UITheme.TEXT_MUTED))


func _build_bestiary_element_group(prefix_label: String, elems_v: Variant, accent_col: Color, dimmed: bool) -> HBoxContainer:
	var group: HBoxContainer = HBoxContainer.new()
	group.add_theme_constant_override("separation", 5)
	group.alignment = BoxContainer.ALIGNMENT_BEGIN
	group.add_child(UITheme.make_label(prefix_label, 12, accent_col if not dimmed else Color(accent_col.r, accent_col.g, accent_col.b, 0.75)))
	if typeof(elems_v) != TYPE_ARRAY or (elems_v as Array).is_empty():
		group.add_child(UITheme.make_label("None", 12, UITheme.TEXT_MUTED))
		return group
	var arr: Array = elems_v as Array
	var added: int = 0
	for item_v in arr:
		var raw_s: String = str(item_v).strip_edges()
		if raw_s == "":
			continue
		var badge: HBoxContainer = HBoxContainer.new()
		badge.add_theme_constant_override("separation", 3)
		badge.alignment = BoxContainer.ALIGNMENT_CENTER
		var crest: TextureRect = UITheme.make_element_icon_rect(raw_s, 18)
		if crest != null:
			if dimmed:
				crest.modulate = Color(0.78, 0.78, 0.84, 0.85)
			badge.add_child(crest)
		badge.add_child(UITheme.make_label(raw_s.capitalize(), 12, Color(0.86, 0.92, 0.98, 1.0) if not dimmed else UITheme.TEXT_MUTED))
		group.add_child(badge)
		added += 1
	if added == 0:
		group.add_child(UITheme.make_label("None", 12, UITheme.TEXT_MUTED))
	return group


func _join_elements(arr_v: Variant) -> String:
	if typeof(arr_v) != TYPE_ARRAY:
		return "None"
	var arr: Array = arr_v
	if arr.is_empty():
		return "None"
	var parts: Array[String] = []
	for item_v in arr:
		parts.append(str(item_v).capitalize())
	return ", ".join(parts)


func _render_library_codex_tab() -> void:
	var star_cnt: int = GameState.get_star_count()
	var tier_num: int = clampi(maxi(1, GameState.castle_tier), 1, 4)
	var tier_info: Dictionary = castle_engine.get_current_tier_info()
	var tier_name: String = str(tier_info.get("name", "Fortress Alabaster"))
	var cur_act: int = int(QuestGraphEngine.get_current_chapter_data().get("act", 0))
	_body.add_child(UITheme.make_label(
		"Julian Quill's Historical Archives (%d Scrolls)  •  Fortress Tier %d (%s)  •  %d / 108 Stars" % [
			DataRegistry.world_codex.size(), tier_num, tier_name, star_cnt
		],
		15, UITheme.TEXT_GOLD
	))

	var entries: Array = DataRegistry.world_codex
	if entries.is_empty():
		_body.add_child(UITheme.make_label("Archive scrolls are being catalogued.", 14, UITheme.TEXT_MUTED))
		return
	for e_v in entries:
		var e: Dictionary = e_v
		var req_act: int = int(e.get("unlock_act", 0))
		var unlocked: bool = cur_act >= req_act or GameState.recruited_stars.has("julian_quill") or GameState.has_flag("ng_plus_unlocked")
		var card: PanelContainer = PanelContainer.new()
		UITheme.style_panel(card, UITheme.BORDER_GOLD if unlocked else Color(0.35, 0.33, 0.42, 0.9))
		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 5)
		card.add_child(vb)
		var tag: String = "" if unlocked else " [Unlocks Act %d or Recruit Historian Julian Quill]" % req_act
		vb.add_child(UITheme.make_label("%s%s" % [str(e.get("title", "Scroll")), tag], 17, UITheme.TEXT_GOLD if unlocked else UITheme.TEXT_MUTED))
		vb.add_child(UITheme.make_label("Category: %s  •  Author: %s" % [str(e.get("category", "History")).capitalize(), str(e.get("author", "Julian Quill"))], 12, Color(0.68, 0.86, 0.98, 1.0)))
		var body_lbl: Label = UITheme.make_label(str(e.get("body", "")) if unlocked else "Sealed in the Fortress Alabaster stacks until the campaign reaches Act %d." % req_act, 14, UITheme.TEXT_CREAM if unlocked else UITheme.TEXT_MUTED)
		body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(body_lbl)
		_body.add_child(card)


static func _get_chapter_order_index(chapter_id: String) -> int:
	if chapter_id == "":
		return -1
	var ch_list_v: Variant = DataRegistry.story_graph.get("chapters", [])
	if typeof(ch_list_v) == TYPE_ARRAY:
		var ch_list: Array = ch_list_v as Array
		for i in range(ch_list.size()):
			var entry_v: Variant = ch_list[i]
			if typeof(entry_v) == TYPE_DICTIONARY:
				var entry: Dictionary = entry_v as Dictionary
				if str(entry.get("id", "")) == chapter_id:
					return i
	if chapter_id.begins_with("ch"):
		var parts: PackedStringArray = chapter_id.split("_")
		if parts.size() > 0:
			var digits: String = parts[0].trim_prefix("ch")
			if digits.is_valid_int():
				return int(digits)
	return -1


static func _format_volume_roman(vol: int) -> String:
	const ROMANS: Array[String] = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII"]
	if vol >= 1 and vol <= ROMANS.size():
		return ROMANS[vol - 1]
	return str(vol)


static func get_old_books_total() -> int:
	return 12 if DataRegistry.old_books.is_empty() else DataRegistry.old_books.size()


static func get_old_book_by_id(book_id: String) -> Dictionary:
	for b_v in DataRegistry.old_books:
		if typeof(b_v) == TYPE_DICTIONARY:
			var b: Dictionary = b_v as Dictionary
			if str(b.get("id", "")) == book_id:
				return b
	return {}


static func is_old_book_unlocked(book: Dictionary) -> bool:
	if book.is_empty():
		return false
	if GameState.has_flag("ng_plus_unlocked"):
		return true
	var bid: String = str(book.get("id", ""))
	if bid != "" and GameState.has_flag("flag_old_book_" + bid):
		return true
	var cond_v: Variant = book.get("unlock_condition", {})
	if typeof(cond_v) != TYPE_DICTIONARY:
		return false
	var cond: Dictionary = cond_v as Dictionary
	var ctype: String = str(cond.get("type", "")).to_lower()
	var cval: Variant = cond.get("value", "")
	match ctype:
		"visited_map":
			var mid: String = str(cval)
			return mid != "" and (GameState.discovered_maps.has(mid) or GameState.current_map == mid)
		"chapter_reached":
			var req_ch: String = str(cval)
			var req_idx: int = _get_chapter_order_index(req_ch)
			var cur_idx: int = _get_chapter_order_index(GameState.current_chapter)
			return req_idx >= 0 and cur_idx >= req_idx
		"boss_defeated":
			var boss_id: String = str(cval)
			return boss_id != "" and (
				GameState.defeated_bosses.has(boss_id)
				or GameState.has_flag("defeated_enemy_" + boss_id)
				or GameState.has_flag("bestiary_" + boss_id)
			)
		"puzzle_solved":
			var pflag: String = str(cval)
			if pflag == "":
				return false
			if GameState.has_flag(pflag):
				return true
			if not pflag.begins_with("flag_puzzle_"):
				return GameState.has_flag("flag_puzzle_" + pflag + "_solved")
			return false
		"stars_count":
			return GameState.get_star_count() >= int(cval)
		"plaque_read":
			var pl_id: String = str(cval)
			return pl_id != "" and (GameState.has_flag("read_plaque_" + pl_id) or GameState.has_flag("flag_plaque_" + pl_id))
		"flag":
			var fl_id: String = str(cval)
			return fl_id != "" and GameState.has_flag(fl_id)
		"always":
			return true
		_:
			return false


static func count_unlocked_old_books() -> int:
	var cnt: int = 0
	for b_v in DataRegistry.old_books:
		if typeof(b_v) == TYPE_DICTIONARY and is_old_book_unlocked(b_v as Dictionary):
			cnt += 1
	return cnt


func open_old_book_reader(book_id: String, page_idx: int = 0) -> bool:
	var book: Dictionary = get_old_book_by_id(book_id)
	if book.is_empty() or not is_old_book_unlocked(book):
		return false
	var pages_v: Variant = book.get("pages", [])
	var page_count: int = (pages_v as Array).size() if typeof(pages_v) == TYPE_ARRAY else 0
	_selected_book_id = book_id
	_book_page_idx = clampi(page_idx, 0, maxi(0, page_count - 1))
	GameState.set_flag("flag_old_book_read_" + book_id, true)
	AudioManager.play_sfx("sfx_page_turn")
	_open_gallery("books")
	return true


func turn_old_book_page(delta: int) -> int:
	if _selected_book_id == "":
		return -1
	var book: Dictionary = get_old_book_by_id(_selected_book_id)
	if book.is_empty():
		return -1
	var pages_v: Variant = book.get("pages", [])
	var page_count: int = (pages_v as Array).size() if typeof(pages_v) == TYPE_ARRAY else 0
	if page_count <= 0:
		return -1
	var next_idx: int = clampi(_book_page_idx + delta, 0, page_count - 1)
	if next_idx != _book_page_idx:
		_book_page_idx = next_idx
		AudioManager.play_sfx("sfx_page_turn")
		_open_gallery("books")
	return _book_page_idx


func _render_library_books_tab() -> void:
	if _selected_book_id != "":
		var sel_book: Dictionary = get_old_book_by_id(_selected_book_id)
		if not sel_book.is_empty() and is_old_book_unlocked(sel_book):
			_render_old_book_reader(sel_book)
			return
		_selected_book_id = ""
		_book_page_idx = 0

	var books: Array = DataRegistry.old_books
	var unlocked_cnt: int = count_unlocked_old_books()
	var total_cnt: int = get_old_books_total()

	var hdr_card: PanelContainer = PanelContainer.new()
	hdr_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.14, 0.09, 0.11, 0.96), UITheme.BORDER_GOLD, 6, 2))
	var hdr_vb: VBoxContainer = VBoxContainer.new()
	hdr_vb.add_theme_constant_override("separation", 4)
	hdr_card.add_child(hdr_vb)
	hdr_vb.add_child(UITheme.make_label(
		"◈ Old Books Shelf (%d / %d Volumes Collected)  •  Curated by Historian Julian Quill & Brother Yves Bellringer" % [unlocked_cnt, total_cnt],
		15,
		UITheme.TEXT_GOLD
	))
	var sub_lbl: Label = UITheme.make_label(
		"Leather-bound regional chronicles, ballads, and private diaries gathered across Orenthia & Vaelor. Open any recovered volume to read its multi-page folio.",
		13,
		UITheme.TEXT_CREAM
	)
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr_vb.add_child(sub_lbl)
	_body.add_child(hdr_card)

	if books.is_empty():
		_body.add_child(UITheme.make_label("Julian Quill is still unpacking the leather-bound crates.", 14, UITheme.TEXT_MUTED))
		return

	var shelf_grid: GridContainer = GridContainer.new()
	shelf_grid.columns = 2
	shelf_grid.add_theme_constant_override("h_separation", 10)
	shelf_grid.add_theme_constant_override("v_separation", 10)
	_body.add_child(shelf_grid)

	for b_v in books:
		if typeof(b_v) != TYPE_DICTIONARY:
			continue
		var book: Dictionary = b_v as Dictionary
		var bid: String = str(book.get("id", ""))
		var vol_num: int = int(book.get("volume", 0))
		var vol_rom: String = str(book.get("volume_roman", _format_volume_roman(vol_num)))
		var btitle: String = str(book.get("title", "Old Book"))
		var bauthor: String = str(book.get("author", "Unknown Scribe"))
		var bregion: String = str(book.get("region", "Orenthia"))
		var bhint: String = str(book.get("unlock_hint", "Explore Orenthia and Vaelor to uncover this volume."))
		var pages_v: Variant = book.get("pages", [])
		var page_cnt: int = (pages_v as Array).size() if typeof(pages_v) == TYPE_ARRAY else 3
		var unlocked: bool = is_old_book_unlocked(book)
		var already_read: bool = GameState.has_flag("flag_old_book_read_" + bid)

		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bg_col: Color = Color(0.18, 0.11, 0.12, 0.96) if unlocked else Color(0.10, 0.09, 0.14, 0.90)
		var border_col: Color = UITheme.BORDER_GOLD if unlocked else Color(0.36, 0.34, 0.44, 0.85)
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(bg_col, border_col, 6, 2 if unlocked else 1))

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		# Leather-bound book spine badge
		var spine: PanelContainer = PanelContainer.new()
		spine.custom_minimum_size = Vector2(58, 84)
		var spine_bg: Color = Color(0.42, 0.12, 0.16, 0.98) if unlocked else Color(0.17, 0.16, 0.22, 0.95)
		var spine_border: Color = Color(0.96, 0.82, 0.44, 1.0) if unlocked else Color(0.38, 0.36, 0.44, 0.85)
		spine.add_theme_stylebox_override("panel", UITheme.make_panel_style(spine_bg, spine_border, 4, 2))
		var spine_vb: VBoxContainer = VBoxContainer.new()
		spine_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		spine_vb.add_theme_constant_override("separation", 2)
		spine.add_child(spine_vb)
		var vol_lbl: Label = UITheme.make_label("VOL.", 11, UITheme.TEXT_GOLD if unlocked else UITheme.TEXT_MUTED)
		vol_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		spine_vb.add_child(vol_lbl)
		var rom_lbl: Label = UITheme.make_label(vol_rom, 17, UITheme.TEXT_GOLD if unlocked else UITheme.TEXT_MUTED)
		rom_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		spine_vb.add_child(rom_lbl)
		row.add_child(spine)

		var info_vb: VBoxContainer = VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 4)
		row.add_child(info_vb)

		if unlocked:
			var read_tag: String = "  ✓ Read" if already_read else ""
			var t_lbl: Label = UITheme.make_label(btitle + read_tag, 14, UITheme.TEXT_GOLD)
			t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info_vb.add_child(t_lbl)

			var author_disp: String = bauthor if bauthor.begins_with("Collected by ") else ("By %s" % bauthor)
			var meta_lbl: Label = UITheme.make_label("%s  •  %s  •  %d Pages" % [author_disp, bregion, page_cnt], 12, Color(0.72, 0.88, 0.98, 1.0))
			meta_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info_vb.add_child(meta_lbl)

			var read_b: Button = Button.new()
			read_b.text = "◈ Read Volume (%d Pages)" % page_cnt
			UITheme.style_button(read_b, UITheme.BORDER_GOLD)
			read_b.add_theme_font_size_override("font_size", 12)
			var cap_bid: String = bid
			read_b.pressed.connect(func() -> void:
				open_old_book_reader(cap_bid, 0)
			)
			info_vb.add_child(read_b)
		else:
			var lock_lbl: Label = UITheme.make_label("Old Book Vol. %s — Unrecovered Volume" % vol_rom, 14, UITheme.TEXT_MUTED)
			lock_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info_vb.add_child(lock_lbl)

			info_vb.add_child(UITheme.make_label("Region: %s" % bregion, 12, Color(0.62, 0.72, 0.84, 0.90)))

			var hint_lbl: Label = UITheme.make_label(bhint, 12, Color(0.84, 0.79, 0.68, 0.92))
			hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info_vb.add_child(hint_lbl)

		shelf_grid.add_child(card)


func _render_old_book_reader(book: Dictionary) -> void:
	var bid: String = str(book.get("id", ""))
	var vol_num: int = int(book.get("volume", 1))
	var vol_rom: String = str(book.get("volume_roman", _format_volume_roman(vol_num)))
	var btitle: String = str(book.get("title", "Old Book"))
	var bauthor: String = str(book.get("author", "Unknown Scribe"))
	var bregion: String = str(book.get("region", "Orenthia"))
	var pages_v: Variant = book.get("pages", [])
	var pages: Array = (pages_v as Array) if typeof(pages_v) == TYPE_ARRAY else []
	var page_total: int = maxi(1, pages.size())
	_book_page_idx = clampi(_book_page_idx, 0, page_total - 1)
	var page_text: String = str(pages[_book_page_idx]) if not pages.is_empty() else ""
	GameState.set_flag("flag_old_book_read_" + bid, true)

	# Top navigation bar
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	var back_b: Button = Button.new()
	back_b.text = "← Back to Old Books Shelf (%d/%d)" % [count_unlocked_old_books(), get_old_books_total()]
	UITheme.style_button(back_b, UITheme.BORDER_GOLD)
	back_b.add_theme_font_size_override("font_size", 13)
	back_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_selected_book_id = ""
		_book_page_idx = 0
		_open_gallery("books")
	)
	top_bar.add_child(back_b)

	var top_spc: Control = Control.new()
	top_spc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(top_spc)

	top_bar.add_child(UITheme.make_label("Volume %s of XII  •  Page %d / %d" % [vol_rom, _book_page_idx + 1, page_total], 14, UITheme.TEXT_GOLD))
	_body.add_child(top_bar)

	# Antique leather-and-vellum Book Reader card
	var reader_card: PanelContainer = PanelContainer.new()
	var reader_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.15, 0.11, 0.09, 0.97), UITheme.BORDER_GOLD, 8, 2)
	reader_sb.content_margin_left = 22
	reader_sb.content_margin_right = 22
	reader_sb.content_margin_top = 18
	reader_sb.content_margin_bottom = 18
	reader_card.add_theme_stylebox_override("panel", reader_sb)

	var rvb: VBoxContainer = VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 12)
	reader_card.add_child(rvb)

	var title_hb: HBoxContainer = HBoxContainer.new()
	title_hb.add_theme_constant_override("separation", 10)
	var t_lbl: Label = UITheme.make_label("◈ " + btitle, 19, UITheme.TEXT_GOLD)
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_hb.add_child(t_lbl)
	title_hb.add_child(UITheme.make_label("Page %d / %d" % [_book_page_idx + 1, page_total], 14, Color(0.96, 0.86, 0.56, 1.0)))
	rvb.add_child(title_hb)

	rvb.add_child(UITheme.make_label("Author: %s   •   Region: %s" % [bauthor, bregion], 13, Color(0.74, 0.88, 0.98, 1.0)))

	var div_line: ColorRect = ColorRect.new()
	div_line.custom_minimum_size = Vector2(0, 2)
	div_line.color = Color(0.85, 0.70, 0.34, 0.55)
	rvb.add_child(div_line)

	# Folio page prose with BBCode italics ([i]...[/i])
	var page_panel: PanelContainer = PanelContainer.new()
	var page_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.11, 0.09, 0.08, 0.94), Color(0.62, 0.50, 0.28, 0.80), 6, 1)
	page_sb.content_margin_left = 18
	page_sb.content_margin_right = 18
	page_sb.content_margin_top = 16
	page_sb.content_margin_bottom = 16
	page_panel.add_theme_stylebox_override("panel", page_sb)
	page_panel.custom_minimum_size = Vector2(0, 170)

	var rtb: RichTextLabel = RichTextLabel.new()
	rtb.bbcode_enabled = true
	rtb.fit_content = true
	rtb.scroll_active = false
	rtb.selection_enabled = false
	rtb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rtb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rtb.add_theme_font_size_override("normal_font_size", 16)
	rtb.add_theme_font_size_override("italics_font_size", 16)
	rtb.add_theme_color_override("default_color", UITheme.TEXT_CREAM)
	rtb.text = page_text
	page_panel.add_child(rtb)
	rvb.add_child(page_panel)

	# Pagination controls
	var nav_hb: HBoxContainer = HBoxContainer.new()
	nav_hb.add_theme_constant_override("separation", 12)

	var prev_b: Button = Button.new()
	prev_b.text = "← Previous Page"
	prev_b.disabled = (_book_page_idx <= 0)
	UITheme.style_button(prev_b, UITheme.BORDER_GOLD)
	prev_b.pressed.connect(func() -> void:
		turn_old_book_page(-1)
	)
	nav_hb.add_child(prev_b)

	var page_mid: Label = UITheme.make_label("—  Page %d / %d  —" % [_book_page_idx + 1, page_total], 15, UITheme.TEXT_GOLD)
	page_mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_mid.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nav_hb.add_child(page_mid)

	var next_b: Button = Button.new()
	next_b.text = "Next Page →"
	next_b.disabled = (_book_page_idx >= page_total - 1)
	UITheme.style_button(next_b, UITheme.BORDER_GOLD)
	next_b.pressed.connect(func() -> void:
		turn_old_book_page(1)
	)
	nav_hb.add_child(next_b)
	rvb.add_child(nav_hb)

	var colophon: Label = UITheme.make_label(
		"Catalogued by Historian Julian Quill & Novice Yves Bellringer  •  Fortress Alabaster Library",
		12,
		UITheme.TEXT_MUTED
	)
	colophon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rvb.add_child(colophon)

	_body.add_child(reader_card)


func _get_bond_star_id(sc: Dictionary) -> String:
	var direct_sid: String = str(sc.get("star_id", sc.get("companion_id", sc.get("character_id", ""))))
	if direct_sid != "":
		return direct_sid
	var req_stars: Array[String] = _get_bond_required_stars(sc)
	for sid in req_stars:
		if sid != "kaelen":
			return sid
	return req_stars[0] if not req_stars.is_empty() else "kaelen"


func _get_bond_star_number(sc: Dictionary) -> int:
	var explicit_num: int = int(sc.get("star_number", 0))
	if explicit_num > 0:
		return explicit_num
	var sid: String = _get_bond_star_id(sc)
	var sdef: Dictionary = DataRegistry.stars.get(sid, {})
	var reg_num: int = int(sdef.get("star_number", 999))
	return reg_num if reg_num > 0 else 999


func _is_bond_maxed(sc: Dictionary) -> bool:
	var bid: String = str(sc.get("id", ""))
	var sid: String = _get_bond_star_id(sc)
	if bid != "" and GameState.has_flag("flag_" + bid + "_max"):
		return true
	if sid != "" and GameState.has_flag("flag_bond_" + sid + "_max"):
		return true
	return false


func _discover_bond_data_paths() -> Array[String]:
	var paths: Array[String] = []
	var seen: Dictionary = {}
	var dir: DirAccess = DirAccess.open(BONDS_DIR_PATH)
	if dir != null:
		dir.list_dir_begin()
		var fname: String = dir.get_next()
		while fname != "":
			if not dir.current_is_dir() and fname.ends_with(".json"):
				var full_path: String = BONDS_DIR_PATH + "/" + fname
				if not seen.has(full_path):
					seen[full_path] = true
					paths.append(full_path)
			fname = dir.get_next()
		dir.list_dir_end()
	for fallback_path in BOND_DATA_PATHS:
		if not seen.has(fallback_path) and FileAccess.file_exists(fallback_path):
			seen[fallback_path] = true
			paths.append(fallback_path)
	paths.sort()
	return paths


func _load_companion_bond_scenes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen: Dictionary = {}
	var bond_paths: Array[String] = _discover_bond_data_paths()
	for bond_path in bond_paths:
		if not FileAccess.file_exists(bond_path):
			continue
		var raw_txt: String = FileAccess.get_file_as_string(bond_path)
		if raw_txt.is_empty():
			continue
		var parser: JSON = JSON.new()
		if parser.parse(raw_txt) != OK:
			continue
		var parsed: Variant = parser.data
		var raw_list: Array = []
		if typeof(parsed) == TYPE_ARRAY:
			raw_list = parsed as Array
		elif typeof(parsed) == TYPE_DICTIONARY:
			var pdict: Dictionary = parsed as Dictionary
			var list_v: Variant = pdict.get("scenes", pdict.get("bonds", pdict.get("dialogues", [])))
			if typeof(list_v) == TYPE_ARRAY:
				raw_list = list_v as Array
			elif typeof(list_v) == TYPE_DICTIONARY:
				var ldict: Dictionary = list_v as Dictionary
				for k_v in ldict.keys():
					var item_v: Variant = ldict[k_v]
					if typeof(item_v) == TYPE_DICTIONARY:
						var sc_copy: Dictionary = (item_v as Dictionary).duplicate(true)
						if not sc_copy.has("id") and not sc_copy.has("scene_id"):
							sc_copy["id"] = str(k_v)
						raw_list.append(sc_copy)
		for sc_v in raw_list:
			if typeof(sc_v) == TYPE_DICTIONARY:
				var sc_raw: Dictionary = sc_v as Dictionary
				var sid: String = str(sc_raw.get("id", sc_raw.get("scene_id", "")))
				if sid == "":
					sid = "bond_%02d" % (out.size() + 1)
				if not seen.has(sid):
					seen[sid] = true
					var sc: Dictionary = sc_raw
					if not sc_raw.has("id"):
						sc = sc_raw.duplicate(true)
						sc["id"] = sid
					out.append(sc)

	# Also pick up any bond scenes loaded into DataRegistry.dialogues
	for dlg_id_v in DataRegistry.dialogues.keys():
		var dlg_id: String = str(dlg_id_v)
		if seen.has(dlg_id):
			continue
		var sc_v: Variant = DataRegistry.dialogues[dlg_id]
		if typeof(sc_v) != TYPE_DICTIONARY:
			continue
		var sc_raw: Dictionary = sc_v as Dictionary
		var cat: String = str(sc_raw.get("category", "")).to_lower()
		if dlg_id.begins_with("bond_") or dlg_id.begins_with("h2h_") or cat in ["bond", "bonds", "heart_to_heart", "companion_bond"]:
			var canonical_id: String = str(sc_raw.get("id", sc_raw.get("scene_id", dlg_id)))
			if canonical_id == "":
				canonical_id = dlg_id
			if seen.has(canonical_id):
				continue
			seen[canonical_id] = true
			seen[dlg_id] = true
			var sc: Dictionary = sc_raw
			if not sc_raw.has("id"):
				sc = sc_raw.duplicate(true)
				sc["id"] = canonical_id
			out.append(sc)

	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var na: int = _get_bond_star_number(a)
		var nb: int = _get_bond_star_number(b)
		if na != nb:
			return na < nb
		var ia: String = str(a.get("id", a.get("scene_id", "")))
		var ib: String = str(b.get("id", b.get("scene_id", "")))
		return ia < ib
	)
	return out


func _get_bond_required_stars(sc: Dictionary) -> Array[String]:
	var req: Array[String] = []
	var seen: Dictionary = {}
	for key_name in ["required_stars", "stars", "participants", "character_ids"]:
		var arr_v: Variant = sc.get(key_name, [])
		if typeof(arr_v) == TYPE_ARRAY:
			for s_v in (arr_v as Array):
				var sid: String = str(s_v)
				if sid != "" and not seen.has(sid):
					seen[sid] = true
					req.append(sid)
	for single_key in ["star_id", "companion_id", "character_id"]:
		var sid: String = str(sc.get(single_key, ""))
		if sid != "" and not seen.has(sid):
			seen[sid] = true
			req.append(sid)
	return req


func _is_bond_unlocked(sc: Dictionary) -> bool:
	var bid: String = str(sc.get("id", ""))
	if bid != "" and (GameState.has_flag("played_bond_" + bid) or GameState.has_flag("played_scene_" + bid) or GameState.has_flag("unlocked_" + bid)):
		return true
	var min_tier: int = int(sc.get("min_castle_tier", 0))
	if min_tier > 1 and GameState.castle_tier < min_tier:
		return false
	var req_stars: Array[String] = _get_bond_required_stars(sc)
	for sid in req_stars:
		if not GameState.recruited_stars.has(sid):
			return false
	return true


func _render_library_bonds_tab(bond_scenes: Array[Dictionary]) -> void:
	# Founding Star Memories (Origin recruitment oaths of Kaelen & Liora)
	_body.add_child(UITheme.make_label(
		"Founding Star Memories — Origin Oaths of The Ashen Banner (2 Scenes)",
		16,
		UITheme.TEXT_GOLD
	))
	for f_idx in range(FOUNDING_MEMORY_IDS.size()):
		var fid: String = FOUNDING_MEMORY_IDS[f_idx]
		if not DataRegistry.dialogues.has(fid):
			continue
		var fsc: Dictionary = DataRegistry.dialogues[fid]
		var star_id: String = str(fsc.get("star_id", "kaelen" if fid == "recruit_kaelen" else "liora"))
		var sdef: Dictionary = DataRegistry.stars.get(star_id, {})
		var viewed_f: bool = GameState.has_flag("played_bond_" + fid) or GameState.has_flag("played_scene_" + fid)

		var fcard: PanelContainer = PanelContainer.new()
		UITheme.style_panel(fcard, UITheme.BORDER_GOLD)
		var fhb: HBoxContainer = HBoxContainer.new()
		fhb.add_theme_constant_override("separation", 12)
		fcard.add_child(fhb)

		var fpt: TextureRect = TextureRect.new()
		fpt.custom_minimum_size = Vector2(56, 56)
		fpt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fpt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fpt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		fpt.texture = DataRegistry.get_portrait_texture(star_id)
		fhb.add_child(fpt)

		var finfo: VBoxContainer = VBoxContainer.new()
		finfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		finfo.add_theme_constant_override("separation", 3)
		fhb.add_child(finfo)

		var ftag: String = "  [VIEWED ✓]" if viewed_f else "  [FOUNDING MEMORY]"
		finfo.add_child(UITheme.make_label("★ %s%s" % [str(fsc.get("title", fid)), ftag], 16, UITheme.TEXT_GOLD))
		finfo.add_child(UITheme.make_label(
			"Origin Oath: %s (%s) — Replay how the Twin Covenants first ignited The Ashen Banner." % [
				str(sdef.get("name", star_id.capitalize())),
				str(sdef.get("constellation", "Founding Star")),
			],
			13,
			UITheme.TEXT_CREAM
		))

		var fread_b: Button = Button.new()
		fread_b.text = "Replay Memory" if viewed_f else "Read Founding Memory"
		UITheme.style_button(fread_b, UITheme.BORDER_GOLD)
		fread_b.add_theme_font_size_override("font_size", 14)
		var cap_fsc: Dictionary = fsc
		fread_b.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_page_turn")
			_open_bond_reader(cap_fsc)
		)
		fhb.add_child(fread_b)
		_body.add_child(fcard)

	if bond_scenes.is_empty():
		_body.add_child(UITheme.make_label("Companion Bonds (0/36) — Stars of Destiny Heart-to-Heart Archive", 16, UITheme.TEXT_GOLD))
		var empty_lbl: Label = UITheme.make_label(
			"Heart-to-Heart Bond archives in res://data/dialogue/bonds/ will populate here automatically as you bond with the Stars of Destiny across Fortress Alabaster.",
			14,
			UITheme.TEXT_MUTED
		)
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(empty_lbl)
	else:
		var unlocked_cnt: int = 0
		var forged_cnt: int = _count_forged_bonds(bond_scenes)
		var core_18_list: Array[Dictionary] = []
		var heaven_19_36_list: Array[Dictionary] = []
		var earth_37_108_list: Array[Dictionary] = []
		for sc in bond_scenes:
			if _is_bond_unlocked(sc):
				unlocked_cnt += 1
			var snum: int = _get_bond_star_number(sc)
			if snum <= 18:
				core_18_list.append(sc)
			elif snum <= 36:
				heaven_19_36_list.append(sc)
			else:
				earth_37_108_list.append(sc)

		_body.add_child(UITheme.make_label(
			"Companion Bonds (%d/%d) — Stars of Destiny  •  %d / %d Unlocked  (Forged Bonds grant +15%% Unite Synergy!)" % [
				forged_cnt, bond_scenes.size(), unlocked_cnt, bond_scenes.size()
			],
			15,
			UITheme.TEXT_GOLD
		))

		if not core_18_list.is_empty():
			var core_forged: int = _count_forged_bonds(core_18_list)
			var core_hdr: PanelContainer = PanelContainer.new()
			core_hdr.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.16, 0.12, 0.08, 0.96), UITheme.BORDER_GOLD, 5, 1))
			core_hdr.add_child(UITheme.make_label(
				"★ Core 1–18 — Founding Circle (Heaven Stars #1–#18)  •  %d / %d Forged" % [core_forged, core_18_list.size()],
				15,
				UITheme.TEXT_GOLD
			))
			_body.add_child(core_hdr)
			for i in range(core_18_list.size()):
				_render_bond_scene_card(core_18_list[i], i + 1)

		if not heaven_19_36_list.is_empty():
			var h19_forged: int = _count_forged_bonds(heaven_19_36_list)
			var h19_hdr: PanelContainer = PanelContainer.new()
			h19_hdr.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.12, 0.11, 0.20, 0.96), Color(0.54, 0.84, 1.0, 1.0), 5, 1))
			h19_hdr.add_child(UITheme.make_label(
				"✦ Heaven 19–36 — Lords, Blades & Oracles (Heaven Stars #19–#36)  •  %d / %d Forged" % [h19_forged, heaven_19_36_list.size()],
				15,
				Color(0.74, 0.92, 1.0, 1.0)
			))
			_body.add_child(h19_hdr)
			for i in range(heaven_19_36_list.size()):
				_render_bond_scene_card(heaven_19_36_list[i], 19 + i)

		if not earth_37_108_list.is_empty():
			var e37_forged: int = _count_forged_bonds(earth_37_108_list)
			var e37_hdr: PanelContainer = PanelContainer.new()
			e37_hdr.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.09, 0.16, 0.13, 0.96), Color(0.42, 0.86, 0.58, 1.0), 5, 1))
			e37_hdr.add_child(UITheme.make_label(
				"❖ Earth 37–108 — Stars of the Earth (Earth Stars #37–#108)  •  %d / %d Forged" % [e37_forged, earth_37_108_list.size()],
				15,
				Color(0.64, 0.96, 0.74, 1.0)
			))
			_body.add_child(e37_hdr)
			for i in range(earth_37_108_list.size()):
				_render_bond_scene_card(earth_37_108_list[i], 37 + i)

	# Hearthside Memories (Chapter Campfires, War Council & Stargazer's Vigil)
	_body.add_child(UITheme.make_label(
		"Hearthside Memories — Chapter Campfires, Council & Vigils (%d Scenes)" % CHAPTER_CAMPFIRE_SCENES.size(),
		15,
		UITheme.TEXT_GOLD
	))
	for ch_id_v in CHAPTER_CAMPFIRE_SCENES.keys():
		var ch_id: String = str(ch_id_v)
		var cf_id: String = str(CHAPTER_CAMPFIRE_SCENES[ch_id])
		if not DataRegistry.dialogues.has(cf_id):
			continue
		var csc: Dictionary = DataRegistry.dialogues[cf_id]
		var ch_meta: Dictionary = DataRegistry.chapters.get(ch_id, {})
		var ch_num: int = int(ch_meta.get("chapter_number", 0))
		var cf_unlocked: bool = _is_campfire_scene_unlocked(ch_id, cf_id)
		var cf_viewed: bool = GameState.has_flag("played_scene_" + cf_id) or GameState.has_flag("played_bond_" + cf_id)

		var ccard: PanelContainer = PanelContainer.new()
		UITheme.style_panel(ccard, UITheme.BORDER_GOLD if cf_unlocked else Color(0.35, 0.33, 0.40, 0.9))
		var chb: HBoxContainer = HBoxContainer.new()
		chb.add_theme_constant_override("separation", 12)
		ccard.add_child(chb)

		var cinfo: VBoxContainer = VBoxContainer.new()
		cinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cinfo.add_theme_constant_override("separation", 2)
		chb.add_child(cinfo)
		var cstatus: String = "  [VIEWED ✓]" if cf_viewed else ("  [UNLOCKED]" if cf_unlocked else "  [LOCKED — Ch.%d]" % ch_num)
		cinfo.add_child(UITheme.make_label("☀ Ch.%02d — %s%s" % [ch_num, str(csc.get("title", cf_id)), cstatus], 15, UITheme.TEXT_GOLD if cf_unlocked else UITheme.TEXT_MUTED))
		cinfo.add_child(UITheme.make_label("Chapter: %s" % str(ch_meta.get("title", ch_id)), 12, UITheme.TEXT_CREAM if cf_unlocked else UITheme.TEXT_MUTED))

		var cread_b: Button = Button.new()
		cread_b.text = "Replay Hearthside" if cf_viewed else ("Read Hearthside" if cf_unlocked else "Locked")
		cread_b.disabled = not cf_unlocked
		UITheme.style_button(cread_b, UITheme.BORDER_GOLD if cf_unlocked else UITheme.BORDER_CRIMSON)
		cread_b.add_theme_font_size_override("font_size", 13)
		var cap_csc: Dictionary = csc
		cread_b.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_page_turn")
			_open_bond_reader(cap_csc)
		)
		chb.add_child(cread_b)
		_body.add_child(ccard)


func _render_bond_scene_card(sc: Dictionary, fallback_num: int) -> void:
	var bid: String = str(sc.get("id", "bond_%02d" % fallback_num))
	var title: String = str(sc.get("title", bid.replace("_", " ").capitalize()))
	var req_stars: Array[String] = _get_bond_required_stars(sc)
	var unlocked: bool = _is_bond_unlocked(sc)
	var viewed: bool = GameState.has_flag("played_bond_" + bid) or GameState.has_flag("played_scene_" + bid)
	var maxed: bool = _is_bond_maxed(sc)
	var star_num: int = _get_bond_star_number(sc)
	if star_num >= 999:
		star_num = fallback_num

	var card: PanelContainer = PanelContainer.new()
	UITheme.style_panel(card, UITheme.BORDER_GOLD if unlocked else Color(0.35, 0.33, 0.40, 0.9))
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	card.add_child(hb)

	var portrait_sid: String = _get_bond_star_id(sc)
	var pt: TextureRect = TextureRect.new()
	pt.custom_minimum_size = Vector2(56, 56)
	pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pt.texture = DataRegistry.get_portrait_texture(portrait_sid)
	hb.add_child(pt)

	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 3)
	hb.add_child(info)

	var status_txt: String = "  [★ BOND MAXED • +15%% UNITE]" if maxed else ("  [VIEWED ✓]" if viewed else ("  [UNLOCKED]" if unlocked else "  [LOCKED]"))
	var status_col: Color = UITheme.TEXT_GOLD if unlocked else UITheme.TEXT_MUTED
	info.add_child(UITheme.make_label("#%02d  %s%s" % [star_num, title, status_txt], 16, status_col))

	var star_names: Array[String] = []
	var missing_names: Array[String] = []
	for sid in req_stars:
		var sdef: Dictionary = DataRegistry.stars.get(sid, {})
		var nm: String = str(sdef.get("name", sid.capitalize()))
		star_names.append(nm)
		if not GameState.recruited_stars.has(sid):
			missing_names.append(nm)
	var loc_name: String = str(sc.get("location", ""))
	if loc_name == "":
		var wing_id: String = str(sc.get("wing", ""))
		if wing_id != "":
			loc_name = _map_display_name(wing_id)
	var loc_txt: String = ("  •  Location: " + loc_name) if loc_name != "" else ""
	var sub_txt: String = "Featuring: %s%s" % [(", ".join(star_names) if not star_names.is_empty() else "Kaelen & Companions"), loc_txt]
	if not unlocked and not missing_names.is_empty():
		sub_txt += "  •  Recruit: %s" % ", ".join(missing_names)
	info.add_child(UITheme.make_label(sub_txt, 13, UITheme.TEXT_CREAM if unlocked else UITheme.TEXT_MUTED))

	var summary_txt: String = str(sc.get("summary", sc.get("subtitle", sc.get("description", ""))))
	if summary_txt != "":
		var slbl: Label = UITheme.make_label(summary_txt, 12, UITheme.TEXT_MUTED)
		slbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(slbl)

	var read_b: Button = Button.new()
	read_b.text = "Replay Scene" if viewed else ("Read Bond" if unlocked else "Locked")
	read_b.disabled = not unlocked
	UITheme.style_button(read_b, UITheme.BORDER_GOLD if unlocked else UITheme.BORDER_CRIMSON)
	read_b.add_theme_font_size_override("font_size", 14)
	var chosen_sc: Dictionary = sc
	read_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_open_bond_reader(chosen_sc)
	)
	hb.add_child(read_b)
	_body.add_child(card)


func _open_bond_reader(sc: Dictionary) -> void:
	_clear()
	var bid: String = str(sc.get("id", "bond"))
	var title: String = str(sc.get("title", bid))
	GameState.set_flag("played_bond_" + bid, true)
	_title.text = "Companion Bond — %s" % title

	var scene_bgm: String = str(sc.get("bgm", ""))
	if scene_bgm != "":
		AudioManager.play_bgm(scene_bgm, 0.45)

	var top_bar: HBoxContainer = HBoxContainer.new()
	var back_b: Button = Button.new()
	back_b.text = "← Back to Companion Bonds"
	UITheme.style_button(back_b)
	back_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_open_gallery("bonds")
	)
	top_bar.add_child(back_b)
	_body.add_child(top_bar)

	var lines_v: Variant = sc.get("lines", sc.get("dialogue", []))
	var lines: Array = lines_v if typeof(lines_v) == TYPE_ARRAY else []
	if lines.is_empty():
		_body.add_child(UITheme.make_label("(No dialogue lines recorded in this scene.)", 14, UITheme.TEXT_MUTED))
		return

	for ln_v in lines:
		if typeof(ln_v) != TYPE_DICTIONARY:
			continue
		var ln: Dictionary = ln_v
		var req_flag: String = str(ln.get("require_flag", ""))
		if req_flag != "" and not GameState.has_flag(req_flag):
			continue
		var sp_id: String = str(ln.get("speaker_id", ""))
		var sp_name: String = str(ln.get("speaker", sp_id.capitalize()))
		var txt: String = str(ln.get("text", ""))

		var card: PanelContainer = PanelContainer.new()
		var is_narr: bool = (sp_id == "narrator" or sp_name.to_lower() == "narrator" or sp_id == "")
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_CARD, Color(0.36, 0.34, 0.44, 0.9) if is_narr else UITheme.BORDER_GOLD, 6, 1))
		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		if not is_narr and sp_id != "":
			var pt: TextureRect = TextureRect.new()
			pt.custom_minimum_size = Vector2(54, 54)
			pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			pt.texture = DataRegistry.get_portrait_texture(sp_id)
			hb.add_child(pt)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 2)
		hb.add_child(vb)
		if sp_name != "":
			vb.add_child(UITheme.make_label(sp_name, 14, UITheme.TEXT_MUTED if is_narr else UITheme.TEXT_GOLD))
		var rtl: RichTextLabel = RichTextLabel.new()
		rtl.bbcode_enabled = true
		rtl.fit_content = true
		rtl.scroll_active = false
		rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rtl.add_theme_font_size_override("normal_font_size", 15)
		rtl.add_theme_font_size_override("italics_font_size", 15)
		rtl.add_theme_color_override("default_color", UITheme.TEXT_CREAM)
		rtl.text = txt
		vb.add_child(rtl)
		_body.add_child(card)

		var choices_v: Variant = ln.get("choices", [])
		if typeof(choices_v) == TYPE_ARRAY and not (choices_v as Array).is_empty():
			var choices_arr: Array = choices_v
			var any_branch_chosen: bool = false
			var all_branch_flags: Array[String] = []
			for ch_v in choices_arr:
				if typeof(ch_v) != TYPE_DICTIONARY:
					continue
				var ch_d: Dictionary = ch_v
				var single_sf: String = str(ch_d.get("set_flag", ""))
				if single_sf != "":
					all_branch_flags.append(single_sf)
					if GameState.has_flag(single_sf):
						any_branch_chosen = true
				var sflags_v: Variant = ch_d.get("set_flags", [])
				if typeof(sflags_v) == TYPE_ARRAY:
					for sf_v in (sflags_v as Array):
						var sfs: String = str(sf_v)
						if sfs != "":
							all_branch_flags.append(sfs)
							if GameState.has_flag(sfs):
								any_branch_chosen = true

			var ch_box: VBoxContainer = VBoxContainer.new()
			ch_box.add_theme_constant_override("separation", 5)
			ch_box.add_child(UITheme.make_label(
				"Choose Kaelen's Response (you may switch replies on replay):" if any_branch_chosen else "Choose Kaelen's Response:",
				13,
				UITheme.TEXT_GOLD
			))
			for ch_v in choices_arr:
				if typeof(ch_v) != TYPE_DICTIONARY:
					continue
				var ch_d: Dictionary = ch_v
				var ch_text: String = str(ch_d.get("text", "..."))
				var is_picked: bool = false
				var sflags_v: Variant = ch_d.get("set_flags", [])
				if typeof(sflags_v) == TYPE_ARRAY and not (sflags_v as Array).is_empty():
					for sf_v in (sflags_v as Array):
						if GameState.has_flag(str(sf_v)):
							is_picked = true
				else:
					var single_ck: String = str(ch_d.get("set_flag", ""))
					if single_ck != "" and GameState.has_flag(single_ck):
						is_picked = true
				var cb: Button = Button.new()
				cb.text = ("★ " if is_picked else "▸ ") + ch_text
				UITheme.style_button(cb, UITheme.BORDER_GOLD if is_picked else UITheme.BORDER_CRIMSON)
				cb.add_theme_font_size_override("font_size", 14)
				var cap_ch: Dictionary = ch_d
				var cap_all_flags: Array[String] = all_branch_flags.duplicate()
				var cap_sc: Dictionary = sc
				cb.pressed.connect(func() -> void:
					for bf in cap_all_flags:
						GameState.flags.erase(bf)
					var single_f: String = str(cap_ch.get("set_flag", ""))
					if single_f != "":
						GameState.set_flag(single_f, true)
					var multi_v: Variant = cap_ch.get("set_flags", [])
					if typeof(multi_v) == TYPE_ARRAY:
						for mf_v in (multi_v as Array):
							var mfs: String = str(mf_v)
							if mfs != "":
								GameState.set_flag(mfs, true)
					AudioManager.play_sfx("sfx_save_chime")
					_open_bond_reader(cap_sc)
				)
				ch_box.add_child(cb)
			_body.add_child(ch_box)
			if not any_branch_chosen:
				return


func _get_audio_manifest_tracks() -> Array[Dictionary]:
	if _audio_manifest_loaded:
		return _audio_manifest_tracks
	_audio_manifest_loaded = true
	_audio_manifest_tracks.clear()
	var seen: Dictionary = {}

	var manifest_path: String = "res://data/audio/manifest.json"
	if FileAccess.file_exists(manifest_path):
		var raw_txt: String = FileAccess.get_file_as_string(manifest_path)
		if not raw_txt.is_empty():
			var parser: JSON = JSON.new()
			if parser.parse(raw_txt) == OK:
				var parsed: Variant = parser.data
				if typeof(parsed) == TYPE_DICTIONARY:
					var mdict: Dictionary = parsed as Dictionary
					var bgm_v: Variant = mdict.get("bgm", {})
					if typeof(bgm_v) == TYPE_DICTIONARY:
						var bgm_dict: Dictionary = bgm_v as Dictionary
						for tid_v in bgm_dict.keys():
							var tid: String = str(tid_v)
							var info_v: Variant = bgm_dict[tid]
							if typeof(info_v) == TYPE_DICTIONARY:
								var info: Dictionary = (info_v as Dictionary).duplicate(true)
								info["id"] = str(info.get("id", tid))
								_audio_manifest_tracks.append(info)
								seen[info["id"]] = true

	# Fallback discovery from res://assets/audio/bgm/ for any tracks outside manifest
	var dir: DirAccess = DirAccess.open("res://assets/audio/bgm")
	if dir != null:
		dir.list_dir_begin()
		var fname: String = dir.get_next()
		while fname != "":
			if not dir.current_is_dir() and (fname.ends_with(".ogg") or fname.ends_with(".ogg.import")):
				var tid: String = fname.trim_suffix(".ogg.import").trim_suffix(".ogg")
				if not seen.has(tid):
					seen[tid] = true
					_audio_manifest_tracks.append({
						"id": tid,
						"title": tid.trim_prefix("bgm_").replace("_", " ").capitalize(),
						"category": "bgm",
						"key": "",
						"bpm": 0,
						"meter": "",
						"duration": 0.0,
					})
			fname = dir.get_next()
		dir.list_dir_end()

	return _audio_manifest_tracks


func _restore_current_map_bgm() -> void:
	var cur_map: String = GameState.current_map
	var mmeta: Dictionary = DataRegistry.maps.get(cur_map, {})
	var bgm_id: String = str(mmeta.get("bgm", "bgm_town_peaceful"))
	if cur_map.begins_with("fortress_"):
		var t: int = clampi(maxi(1, GameState.castle_tier), 1, 4)
		bgm_id = "bgm_castle_t%d" % t
	AudioManager.play_bgm(bgm_id, 0.4)


func _get_filtered_music_tracks(tracks: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for tr_d in tracks:
		var cat: String = str(tr_d.get("category", "bgm")).to_lower()
		if _music_filter == "town_castle" and not (cat in ["castle", "town", "minigame", "title"]):
			continue
		if _music_filter == "battle_war" and not (cat in ["battle", "duel", "war", "fanfare"]):
			continue
		if _music_filter == "story_char" and not (cat in ["story", "character", "ending", "sacred"]):
			continue
		if _music_filter == "dungeon_field" and not (cat in ["dungeon", "field", "overworld"]):
			continue
		out.append(tr_d)
	return out


func _get_track_cycle_duration(tr_d: Dictionary) -> float:
	var dur_f: float = float(tr_d.get("duration", 30.0))
	if dur_f <= 1.0:
		return 30.0
	return clampf(dur_f, 12.0, 45.0)


func _step_music_track(delta: int) -> void:
	var all_tracks: Array[Dictionary] = _get_audio_manifest_tracks()
	var pool: Array[Dictionary] = _get_filtered_music_tracks(all_tracks)
	if pool.is_empty():
		pool = all_tracks
	if pool.is_empty():
		return
	var now_id: String = AudioManager.current_bgm_id
	var cur_idx: int = -1
	for i in range(pool.size()):
		if str(pool[i].get("id", "")) == now_id:
			cur_idx = i
			break
	var next_idx: int = 0
	if cur_idx < 0:
		next_idx = 0 if delta >= 0 else pool.size() - 1
	else:
		next_idx = (cur_idx + delta) % pool.size()
		if next_idx < 0:
			next_idx += pool.size()
	var next_tr: Dictionary = pool[next_idx]
	var next_id: String = str(next_tr.get("id", ""))
	if next_id != "":
		AudioManager.play_bgm(next_id, 0.35)
		if _music_auto_cycle:
			_music_auto_timer = _get_track_cycle_duration(next_tr)
	if visible and _library_tab == "music":
		_open_gallery("music")


func _render_library_music_tab(tracks: Array[Dictionary]) -> void:
	var now_id: String = AudioManager.current_bgm_id
	var now_title: String = now_id
	var now_cat: String = ""
	var now_dur: float = 30.0
	for tr_d in tracks:
		if str(tr_d.get("id", "")) == now_id:
			now_title = str(tr_d.get("title", now_id))
			now_cat = str(tr_d.get("category", ""))
			now_dur = _get_track_cycle_duration(tr_d)
			break

	var now_card: PanelContainer = PanelContainer.new()
	now_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.14, 0.11, 0.20, 0.96), UITheme.BORDER_GOLD, 7, 2))
	var now_vb: VBoxContainer = VBoxContainer.new()
	now_vb.add_theme_constant_override("separation", 6)
	now_card.add_child(now_vb)

	var now_bar: HBoxContainer = HBoxContainer.new()
	now_bar.add_theme_constant_override("separation", 8)
	now_vb.add_child(now_bar)
	var now_lbl: Label = UITheme.make_label("♪ Now Playing: %s" % (now_title if now_title != "" else "Silence"), 15, UITheme.TEXT_GOLD)
	now_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	now_bar.add_child(now_lbl)

	var prev_b: Button = Button.new()
	prev_b.text = "« Prev"
	UITheme.style_button(prev_b)
	prev_b.add_theme_font_size_override("font_size", 13)
	prev_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_cursor")
		_step_music_track(-1)
	)
	now_bar.add_child(prev_b)

	var next_b: Button = Button.new()
	next_b.text = "Next »"
	UITheme.style_button(next_b)
	next_b.add_theme_font_size_override("font_size", 13)
	next_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_cursor")
		_step_music_track(1)
	)
	now_bar.add_child(next_b)

	var cycle_b: Button = Button.new()
	cycle_b.text = "↩ Auto-Cycle: ON" if _music_auto_cycle else "↩ Auto-Cycle: OFF"
	UITheme.style_button(cycle_b, UITheme.BORDER_GOLD if _music_auto_cycle else UITheme.BORDER_CRIMSON)
	cycle_b.add_theme_font_size_override("font_size", 13)
	var cap_dur: float = now_dur
	cycle_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_confirm")
		_music_auto_cycle = not _music_auto_cycle
		_music_auto_timer = cap_dur if _music_auto_cycle else 0.0
		_open_gallery("music")
	)
	now_bar.add_child(cycle_b)

	var restore_b: Button = Button.new()
	restore_b.text = "Restore Area Music"
	UITheme.style_button(restore_b)
	restore_b.add_theme_font_size_override("font_size", 13)
	restore_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_confirm")
		_music_auto_cycle = false
		_music_auto_timer = 0.0
		_restore_current_map_bgm()
		_open_gallery("music")
	)
	now_bar.add_child(restore_b)

	var now_note_txt: String = get_music_liner_note(now_id, now_cat, now_title) if now_id != "" else "Select any track below or enable Auto-Cycle to tour all 40 orchestral themes of The Ashen Banner."
	var now_note_lbl: Label = UITheme.make_label("♪ Liner Note: %s" % now_note_txt, 12, Color(0.90, 0.86, 0.78, 0.96))
	now_note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	now_vb.add_child(now_note_lbl)
	_body.add_child(now_card)

	var fbar: HBoxContainer = HBoxContainer.new()
	fbar.add_theme_constant_override("separation", 6)
	var filters: Array[Dictionary] = [
		{"id": "all", "label": "All Tracks (%d)" % tracks.size()},
		{"id": "town_castle", "label": "Castle & Towns"},
		{"id": "battle_war", "label": "Battle & War"},
		{"id": "story_char", "label": "Story & Themes"},
		{"id": "dungeon_field", "label": "Field & Dungeon"},
	]
	for fi in filters:
		var fid: String = str(fi["id"])
		var fb: Button = Button.new()
		fb.text = str(fi["label"])
		UITheme.style_button(fb, UITheme.BORDER_GOLD if _music_filter == fid else UITheme.BORDER_CRIMSON)
		fb.add_theme_font_size_override("font_size", 13)
		var pick_f: String = fid
		fb.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_cursor")
			_music_filter = pick_f
			_open_gallery("music")
		)
		fbar.add_child(fb)
	_body.add_child(fbar)

	var idx_num: int = 0
	for tr_d in tracks:
		idx_num += 1
		var tid: String = str(tr_d.get("id", ""))
		var cat: String = str(tr_d.get("category", "bgm")).to_lower()
		if _music_filter == "town_castle" and not (cat in ["castle", "town", "minigame", "title"]):
			continue
		if _music_filter == "battle_war" and not (cat in ["battle", "duel", "war", "fanfare"]):
			continue
		if _music_filter == "story_char" and not (cat in ["story", "character", "ending", "sacred"]):
			continue
		if _music_filter == "dungeon_field" and not (cat in ["dungeon", "field", "overworld"]):
			continue

		var is_playing: bool = (AudioManager.current_bgm_id == tid)
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(
			Color(0.16, 0.13, 0.21, 0.96) if is_playing else UITheme.BG_CARD,
			UITheme.BORDER_GOLD if is_playing else Color(0.36, 0.34, 0.44, 0.9),
			5,
			2 if is_playing else 1
		))
		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		var meta_vb: VBoxContainer = VBoxContainer.new()
		meta_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		meta_vb.add_theme_constant_override("separation", 2)
		hb.add_child(meta_vb)

		var ttitle: String = str(tr_d.get("title", tid))
		meta_vb.add_child(UITheme.make_label(
			"%02d. %s  [%s]" % [idx_num, ttitle, cat.capitalize()],
			15,
			UITheme.TEXT_GOLD if is_playing else UITheme.TEXT_CREAM
		))

		var key_s: String = str(tr_d.get("key", ""))
		var bpm_i: int = int(tr_d.get("bpm", 0))
		var meter_s: String = str(tr_d.get("meter", ""))
		var dur_f: float = float(tr_d.get("duration", 0.0))
		var sub_bits: Array[String] = []
		if key_s != "":
			sub_bits.append(key_s)
		if bpm_i > 0:
			sub_bits.append("%d BPM" % bpm_i)
		if meter_s != "":
			sub_bits.append(meter_s)
		if dur_f > 0.0:
			sub_bits.append("%.1fs loop" % dur_f)
		if not sub_bits.is_empty():
			meta_vb.add_child(UITheme.make_label("  •  ".join(sub_bits), 12, UITheme.TEXT_MUTED))

		var liner_lbl: Label = UITheme.make_label(
			get_music_liner_note(tid, cat, ttitle),
			11,
			Color(0.84, 0.81, 0.74, 0.92) if is_playing else Color(0.72, 0.70, 0.76, 0.88)
		)
		liner_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		meta_vb.add_child(liner_lbl)

		var play_b: Button = Button.new()
		play_b.text = "♪ Playing" if is_playing else "▶ Play"
		UITheme.style_button(play_b, UITheme.BORDER_GOLD if is_playing else UITheme.BORDER_CRIMSON)
		play_b.add_theme_font_size_override("font_size", 14)
		var target_tid: String = tid
		var target_dur: float = _get_track_cycle_duration(tr_d)
		play_b.pressed.connect(func() -> void:
			AudioManager.play_bgm(target_tid, 0.35)
			if _music_auto_cycle:
				_music_auto_timer = target_dur
			_open_gallery("music")
		)
		hb.add_child(play_b)
		_body.add_child(card)


func _is_trade_hub_match(current_map_id: String, route_map_id: String) -> bool:
	if current_map_id == route_map_id:
		return true
	if route_map_id == "fortress_market_wing" and current_map_id.begins_with("fortress_"):
		return true
	if route_map_id == "sunhaven_port" and current_map_id == "sunhaven_docks":
		return true
	return false


func _get_trade_quote(route: Dictionary, cur_map: String) -> Dictionary:
	var gid: String = str(route.get("good_id", ""))
	var item_def: Dictionary = DataRegistry.items.get(gid, {})
	var gname: String = str(item_def.get("name", gid.replace("trade_", "").capitalize()))
	var desc: String = str(item_def.get("description", ""))
	var base_price: int = maxi(100, int(item_def.get("buy_price", 500)))
	var buy_low_at: String = str(route.get("buy_low_at", ""))
	var sell_high_at: String = str(route.get("sell_high_at", ""))
	var profit_mult: float = maxf(1.25, float(route.get("profit_mult", 1.75)))

	var status: String = "standard"
	var buy_p: int = base_price
	var sell_p: int = int(round(float(base_price) * 0.80))

	if _is_trade_hub_match(cur_map, buy_low_at):
		status = "buy_low"
		buy_p = maxi(50, int(round(float(base_price) * 0.78)))
		sell_p = maxi(40, int(round(float(base_price) * 0.62)))
	elif _is_trade_hub_match(cur_map, sell_high_at):
		status = "sell_high"
		sell_p = maxi(base_price, int(round(float(base_price) * profit_mult)))
		buy_p = maxi(sell_p + 25, int(round(float(base_price) * (profit_mult + 0.18))))
	else:
		# Deterministic gentle regional spread so every town feels alive (always sell < buy)
		var h: int = absi((cur_map + ":" + gid).hash()) % 19
		var spread: float = 0.92 + float(h) * 0.01 # 0.92..1.10
		buy_p = maxi(60, int(round(float(base_price) * spread)))
		sell_p = maxi(45, mini(buy_p - 10, int(round(float(buy_p) * 0.80))))

	return {
		"good_id": gid,
		"name": gname,
		"desc": desc,
		"base_price": base_price,
		"buy_price": buy_p,
		"sell_price": sell_p,
		"status": status,
		"buy_low_at": buy_low_at,
		"sell_high_at": sell_high_at,
		"profit_mult": profit_mult,
	}


func _map_display_name(mid: String) -> String:
	var m: Dictionary = DataRegistry.maps.get(mid, {})
	if not m.is_empty():
		return str(m.get("name", mid))
	return mid.replace("_", " ").capitalize()


func _open_trade_post() -> void:
	_clear()
	var cur_map: String = GameState.current_map
	var cur_map_name: String = _map_display_name(cur_map)
	_title.text = "Regional Trade Post (%s)  •  %d Potch" % [cur_map_name, GameState.potch]

	var quotes: Array[Dictionary] = []
	var local_buys: Array[String] = []
	var local_sells: Array[String] = []
	var cargo_qty: int = 0
	var cargo_value: int = 0
	var high_demand_value: int = 0
	var high_demand_qty: int = 0

	for r_v in DataRegistry.trade_routes:
		if typeof(r_v) != TYPE_DICTIONARY:
			continue
		var q: Dictionary = _get_trade_quote(r_v as Dictionary, cur_map)
		quotes.append(q)
		var gid: String = str(q["good_id"])
		var owned: int = int(GameState.inventory.get(gid, 0))
		cargo_qty += owned
		cargo_value += owned * int(q["sell_price"])
		if str(q["status"]) == "buy_low":
			local_buys.append(str(q["name"]))
		elif str(q["status"]) == "sell_high":
			local_sells.append(str(q["name"]))
			if owned > 0:
				high_demand_qty += owned
				high_demand_value += owned * int(q["sell_price"])

	var digest: PanelContainer = PanelContainer.new()
	UITheme.style_panel(digest, UITheme.BORDER_GOLD)
	var dvb: VBoxContainer = VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 4)
	digest.add_child(dvb)
	dvb.add_child(UITheme.make_label(
		"Caravan Ledger — Buy local surplus low, haul across Orenthia, and sell where demand peaks!",
		14,
		UITheme.TEXT_GOLD
	))
	var buy_txt: String = ", ".join(local_buys) if not local_buys.is_empty() else "None right here (check Sunhaven, Orenthia, Brassgate, Mirefen, Frostwatch, Highspire, Cedarvale, or Fortress Alabaster)"
	var sell_txt: String = ", ".join(local_sells) if not local_sells.is_empty() else "Standard regional rates here"
	var l1: Label = UITheme.make_label("★ Local Surplus (Buy Low): %s" % buy_txt, 13, UITheme.HP_GREEN)
	l1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dvb.add_child(l1)
	var l2: Label = UITheme.make_label("◈ Peak Demand (Sell High): %s" % sell_txt, 13, UITheme.TEXT_GOLD)
	l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dvb.add_child(l2)
	dvb.add_child(UITheme.make_label(
		"Convoy Trade Cargo: %d crates  •  Current Local Resale Value: %d Potch" % [cargo_qty, cargo_value],
		13,
		UITheme.TEXT_CREAM
	))
	_body.add_child(digest)
	_body.add_child(_build_dispatches_quick_card())

	if high_demand_qty > 0:
		var sell_all_hot: Button = Button.new()
		sell_all_hot.text = "◈ Sell All Peak-Demand Cargo Here (%d crates → +%d Potch)" % [high_demand_qty, high_demand_value]
		UITheme.style_button(sell_all_hot, UITheme.BORDER_GOLD)
		var captured_quotes: Array[Dictionary] = quotes
		sell_all_hot.pressed.connect(func() -> void:
			var earned: int = 0
			for cq in captured_quotes:
				if str(cq["status"]) == "sell_high":
					var cg: String = str(cq["good_id"])
					var qty: int = int(GameState.inventory.get(cg, 0))
					if qty > 0 and GameState.remove_item(cg, qty):
						earned += qty * int(cq["sell_price"])
			if earned > 0:
				GameState.add_potch(earned)
				AudioManager.play_sfx("sfx_coin")
			_open_trade_post()
		)
		_body.add_child(sell_all_hot)

	for q in quotes:
		var gid: String = str(q["good_id"])
		var gname: String = str(q["name"])
		var desc: String = str(q["desc"])
		var buy_p: int = int(q["buy_price"])
		var sell_p: int = int(q["sell_price"])
		var status: String = str(q["status"])
		var owned: int = int(GameState.inventory.get(gid, 0))
		var buy_map_nm: String = _map_display_name(str(q["buy_low_at"]))
		var sell_map_nm: String = _map_display_name(str(q["sell_high_at"]))

		var badge: String = "[STANDARD]"
		var badge_col: Color = UITheme.TEXT_CREAM
		var border_col: Color = Color(0.36, 0.34, 0.44, 0.92)
		if status == "buy_low":
			badge = "[★ BUY LOW — SURPLUS]"
			badge_col = UITheme.HP_GREEN
			border_col = UITheme.HP_GREEN
		elif status == "sell_high":
			badge = "[◈ SELL HIGH — PEAK DEMAND!]"
			badge_col = UITheme.TEXT_GOLD
			border_col = UITheme.BORDER_GOLD

		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.BG_CARD, border_col, 6, 2))
		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		card.add_child(vb)

		var head_row: HBoxContainer = HBoxContainer.new()
		var name_lbl: Label = UITheme.make_label("%s  %s" % [gname, badge], 16, badge_col)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head_row.add_child(name_lbl)
		head_row.add_child(UITheme.make_label("Owned: %d   |   Buy: %d P   •   Sell: %d P" % [owned, buy_p, sell_p], 14, UITheme.TEXT_GOLD))
		vb.add_child(head_row)

		var route_lbl: Label = UITheme.make_label(
			"%s\nRoute Intel: Buy Low at %s  →  Sell High at %s (×%.2f value)" % [desc, buy_map_nm, sell_map_nm, float(q["profit_mult"])],
			12,
			UITheme.TEXT_MUTED
		)
		route_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(route_lbl)

		var btn_row: HBoxContainer = HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 6)

		var b_buy1: Button = Button.new()
		b_buy1.text = "Buy x1 (%d P)" % buy_p
		b_buy1.disabled = GameState.potch < buy_p
		UITheme.style_button(b_buy1, UITheme.HP_GREEN if status == "buy_low" else UITheme.BORDER_CRIMSON)
		b_buy1.add_theme_font_size_override("font_size", 13)
		var cap_gid: String = gid
		var cap_buy: int = buy_p
		var cap_sell: int = sell_p
		b_buy1.pressed.connect(func() -> void:
			if GameState.add_potch(-cap_buy):
				GameState.add_item(cap_gid, 1)
				AudioManager.play_sfx("sfx_coin")
				_open_trade_post()
			else:
				AudioManager.play_sfx("sfx_error")
		)
		btn_row.add_child(b_buy1)

		var b_buy5: Button = Button.new()
		b_buy5.text = "Buy x5 (%d P)" % (buy_p * 5)
		b_buy5.disabled = GameState.potch < buy_p * 5
		UITheme.style_button(b_buy5, UITheme.HP_GREEN if status == "buy_low" else UITheme.BORDER_CRIMSON)
		b_buy5.add_theme_font_size_override("font_size", 13)
		b_buy5.pressed.connect(func() -> void:
			if GameState.add_potch(-(cap_buy * 5)):
				GameState.add_item(cap_gid, 5)
				AudioManager.play_sfx("sfx_coin")
				_open_trade_post()
			else:
				AudioManager.play_sfx("sfx_error")
		)
		btn_row.add_child(b_buy5)

		var b_sell1: Button = Button.new()
		b_sell1.text = "Sell x1 (+%d P)" % sell_p
		b_sell1.disabled = owned < 1
		UITheme.style_button(b_sell1, UITheme.BORDER_GOLD if status == "sell_high" else UITheme.BORDER_CRIMSON)
		b_sell1.add_theme_font_size_override("font_size", 13)
		b_sell1.pressed.connect(func() -> void:
			if GameState.remove_item(cap_gid, 1):
				GameState.add_potch(cap_sell)
				AudioManager.play_sfx("sfx_coin")
				_open_trade_post()
			else:
				AudioManager.play_sfx("sfx_error")
		)
		btn_row.add_child(b_sell1)

		var b_sell_all: Button = Button.new()
		b_sell_all.text = "Sell All (+%d P)" % (owned * sell_p)
		b_sell_all.disabled = owned < 1
		UITheme.style_button(b_sell_all, UITheme.BORDER_GOLD if status == "sell_high" else UITheme.BORDER_CRIMSON)
		b_sell_all.add_theme_font_size_override("font_size", 13)
		var cap_owned: int = owned
		b_sell_all.pressed.connect(func() -> void:
			if cap_owned > 0 and GameState.remove_item(cap_gid, cap_owned):
				GameState.add_potch(cap_owned * cap_sell)
				AudioManager.play_sfx("sfx_coin")
				_open_trade_post()
			else:
				AudioManager.play_sfx("sfx_error")
		)
		btn_row.add_child(b_sell_all)

		vb.add_child(btn_row)
		_body.add_child(card)


func _open_shop(shop_id: String) -> void:
	_clear()
	var sh: Dictionary = DataRegistry.shops.get(shop_id, {})
	if sh.is_empty() and DataRegistry.shops.size() > 0:
		sh = DataRegistry.shops.values()[0]
	var disc_pct: float = GameState.get_shop_discount_pct()
	var disc_int: int = int(round(disc_pct * 100.0))
	var disc_tag: String = "  •  Fortress Morale -%d%% Discount" % disc_int if disc_int > 0 else ""
	_title.text = "%s  •  %d Potch%s" % [sh.get("name", "Merchant Stall"), GameState.potch, disc_tag]

	var b_trade: Button = Button.new()
	b_trade.text = "⚖ Open Regional Trade Post — Buy Low / Sell High (10 Orenthian Trade Goods)"
	b_trade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_trade.clip_text = true
	b_trade.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UITheme.style_button(b_trade, UITheme.BORDER_GOLD)
	b_trade.pressed.connect(_open_trade_post)
	_body.add_child(b_trade)

	var shop_status_banner: PanelContainer = PanelContainer.new()
	shop_status_banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var shop_status_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.11, 0.09, 0.15, 0.96), _shop_feedback_color, 5, 2)
	shop_status_sb.content_margin_left = 12
	shop_status_sb.content_margin_right = 12
	shop_status_sb.content_margin_top = 6
	shop_status_sb.content_margin_bottom = 6
	shop_status_banner.add_theme_stylebox_override("panel", shop_status_sb)
	var shop_status_lbl: Label = UITheme.make_label(_shop_feedback, 14, _shop_feedback_color)
	shop_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shop_status_banner.add_child(shop_status_lbl)
	shop_status_banner.visible = _shop_feedback != ""
	_body.add_child(shop_status_banner)

	var entries: Array = sh.get("inventory", sh.get("stock", sh.get("items", [])))
	for entry in entries:
		var iid: String = ""
		var is_rune := false
		if typeof(entry) == TYPE_DICTIONARY:
			if int(entry.get("min_castle_tier", 0)) > GameState.castle_tier:
				continue
			if entry.has("rune_id") and str(entry["rune_id"]) != "":
				iid = str(entry["rune_id"])
				is_rune = true
			else:
				iid = str(entry.get("item_id", ""))
		else:
			iid = str(entry)
		if iid == "":
			continue
		var data_obj: Dictionary = DataRegistry.runes.get(iid, {}) if is_rune else DataRegistry.items.get(iid, {})
		var base_price: int = int(data_obj.get("buy_price", data_obj.get("price", 150)))
		var final_price: int = castle_engine.get_discounted_shop_price(base_price)
		var price_txt: String = "%d Potch (was %d, -%d%%)" % [final_price, base_price, disc_int] if (disc_int > 0 and final_price < base_price) else "%d Potch" % final_price
		var item_display_name: String = str(data_obj.get("name", iid))
		var b := Button.new()
		b.text = "Buy %s — %s (%s)" % [item_display_name, price_txt, data_obj.get("description", data_obj.get("desc", ""))]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UITheme.style_button(b)
		var buy_id: String = iid
		var cap_base_price: int = base_price
		var cap_final_price: int = final_price
		var cap_item_name: String = item_display_name
		b.pressed.connect(func():
			var buy_res: Dictionary = castle_engine.buy_item(buy_id, cap_base_price, 1)
			if bool(buy_res.get("ok", false)):
				AudioManager.play_sfx("sfx_coin")
				_shop_feedback = "Purchased %s for %d Potch!" % [cap_item_name, cap_final_price]
				_shop_feedback_color = UITheme.HP_GREEN
				_open_shop(shop_id)
			else:
				AudioManager.play_sfx("sfx_error")
				_shop_feedback = "Not enough Potch for %s! (Need %dP, have %dP)" % [cap_item_name, cap_final_price, GameState.potch]
				_shop_feedback_color = UITheme.HP_DANGER
				shop_status_lbl.text = _shop_feedback
				shop_status_lbl.add_theme_color_override("font_color", _shop_feedback_color)
				shop_status_sb.border_color = _shop_feedback_color
				shop_status_banner.visible = true
		)
		_body.add_child(b)


func _open_tablet() -> void:
	_clear()
	_title.text = "Stone Tablet of the 108 Stars (%d / 108)" % GameState.get_star_count()
	for s in DataRegistry.stars_ordered:
		var rec := GameState.recruited_stars.has(s["id"])
		_body.add_child(UITheme.make_label("#%03d %s — %s (%s)" % [
			int(s["star_number"]), s["constellation"], s["name"] if rec else "?????", s.get("castle_role", "")
		], 14, UITheme.TEXT_GOLD if rec else UITheme.TEXT_MUTED))


func is_war_battle_victorious(war_id: String) -> bool:
	if war_id == "":
		return false
	if GameState.completed_wars.has(war_id):
		return true
	if GameState.has_flag("flag_" + war_id + "_won"):
		return true
	if GameState.has_flag("flag_war_" + war_id + "_won"):
		return true
	if GameState.has_flag("flag_" + war_id + "_completed"):
		return true
	return false


func _format_war_act_label(act_num: int) -> String:
	match act_num:
		1:
			return "ACT I"
		2:
			return "ACT II"
		3:
			return "ACT III"
		4:
			return "ACT IV"
		_:
			return "ACT %d" % act_num


func _find_war_unit_name(units_v: Variant, target_uid: String, fallback_name: String) -> String:
	if target_uid != "" and typeof(units_v) == TYPE_ARRAY:
		var unit_arr: Array = units_v as Array
		for u_v in unit_arr:
			if typeof(u_v) == TYPE_DICTIONARY:
				var u: Dictionary = u_v as Dictionary
				if str(u.get("id", "")) == target_uid:
					var uname: String = str(u.get("name", "")).strip_edges()
					if uname != "":
						return uname
	return fallback_name


func _format_war_victory_condition(wb: Dictionary) -> String:
	var vc_v: Variant = wb.get("victory_condition", {})
	var vc: Dictionary = vc_v as Dictionary if typeof(vc_v) == TYPE_DICTIONARY else {}
	var vtype: String = str(vc.get("type", "defeat_commander"))
	var target_uid: String = str(vc.get("target_unit", ""))
	var target_name: String = _find_war_unit_name(wb.get("enemy_units", []), target_uid, "Enemy Commander")
	var cap_txt: String = ""
	var cap_v: Variant = vc.get("capture_tile", [])
	if typeof(cap_v) == TYPE_ARRAY:
		var cap_arr: Array = cap_v as Array
		if cap_arr.size() >= 2:
			cap_txt = "(%d, %d)" % [int(cap_arr[0]), int(cap_arr[1])]
	match vtype:
		"defeat_commander_or_capture":
			if cap_txt != "":
				return "Defeat %s OR capture fort %s" % [target_name, cap_txt]
			return "Defeat %s or capture objective fort" % target_name
		"capture_fort_or_defeat_commander":
			if cap_txt != "":
				return "Capture fort %s OR defeat %s" % [cap_txt, target_name]
			return "Capture objective fort or defeat %s" % target_name
		"survive_turns_or_defeat_commander":
			var turns_needed: int = int(vc.get("survive_turns", wb.get("survive_turns", 6)))
			return "Hold line %d turns OR defeat %s" % [turns_needed, target_name]
		_:
			return "Defeat %s" % target_name


func _format_war_defeat_condition(wb: Dictionary) -> String:
	var dc_v: Variant = wb.get("defeat_condition", {})
	var dc: Dictionary = dc_v as Dictionary if typeof(dc_v) == TYPE_DICTIONARY else {}
	var dtype: String = str(dc.get("type", "commander_defeated"))
	var target_uid: String = str(dc.get("target_unit", ""))
	var target_name: String = _find_war_unit_name(wb.get("player_units", []), target_uid, "Kaelen's Vanguard")
	if dtype == "commander_defeated":
		return "%s falls or all allies routed" % target_name
	return "All allied battalions routed"


func get_war_replay_entries() -> Array[Dictionary]:
	var keys: Array[String] = []
	for wid_v in DataRegistry.war_battles.keys():
		keys.append(str(wid_v))
	keys.sort()

	var entries: Array[Dictionary] = []
	for wid in keys:
		var wb_v: Variant = DataRegistry.war_battles.get(wid, {})
		var wb: Dictionary = wb_v as Dictionary if typeof(wb_v) == TYPE_DICTIONARY else {}
		var p_units_v: Variant = wb.get("player_units", [])
		var e_units_v: Variant = wb.get("enemy_units", [])
		var p_count: int = (p_units_v as Array).size() if typeof(p_units_v) == TYPE_ARRAY else 0
		var e_count: int = (e_units_v as Array).size() if typeof(e_units_v) == TYPE_ARRAY else 0
		entries.append({
			"id": wid,
			"title": str(wb.get("name", wb.get("title", wid))),
			"subtitle": str(wb.get("subtitle", wb.get("objective", ""))),
			"act": int(wb.get("act", 1)),
			"act_label": _format_war_act_label(int(wb.get("act", 1))),
			"victory_condition": _format_war_victory_condition(wb),
			"defeat_condition": _format_war_defeat_condition(wb),
			"player_battalions": p_count,
			"enemy_battalions": e_count,
			"total_battalions": p_count + e_count,
			"victorious": is_war_battle_victorious(wid),
		})
	return entries


func _launch_sand_table_replay(war_id: String) -> void:
	_close()
	var replay_ctx: Dictionary = {
		"advance_chapter": false,
		"sand_table_replay": true,
		"is_replay": true,
	}
	SceneRouter.goto_war_battle(war_id, "fortress_great_hall", replay_ctx)


func _open_war_room() -> void:
	_clear()
	var entries: Array[Dictionary] = get_war_replay_entries()
	var won_count: int = 0
	for entry in entries:
		if bool(entry.get("victorious", false)):
			won_count += 1
	_title.text = "Elena Maris's Sand-Table War Replay Archive  •  %d / %d Victorious" % [won_count, entries.size()]

	# Elena Maris Sand-Table Header Card
	var head_card: PanelContainer = PanelContainer.new()
	head_card.name = "SandTableArchiveHeader"
	head_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.12, 0.09, 0.14, 0.96), UITheme.BORDER_GOLD, 6, 2))
	var head_hb: HBoxContainer = HBoxContainer.new()
	head_hb.add_theme_constant_override("separation", 14)
	head_card.add_child(head_hb)

	var elena_frame: PanelContainer = PanelContainer.new()
	elena_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.05, 0.09, 0.96), UITheme.BORDER_GOLD, 5, 2))
	elena_frame.custom_minimum_size = Vector2(74, 74)
	var elena_pt: TextureRect = TextureRect.new()
	elena_pt.custom_minimum_size = Vector2(66, 66)
	elena_pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	elena_pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	elena_pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	elena_pt.texture = DataRegistry.get_portrait_texture("elena")
	elena_frame.add_child(elena_pt)
	head_hb.add_child(elena_frame)

	var head_vb: VBoxContainer = VBoxContainer.new()
	head_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_vb.add_theme_constant_override("separation", 5)
	head_hb.add_child(head_vb)

	head_vb.add_child(UITheme.make_label(
		"Elena Maris's Sand-Table War Replay Archive  •  All %d Tactical Army Campaigns" % entries.size(),
		16,
		UITheme.TEXT_GOLD
	))
	var elena_quote: Label = UITheme.make_label(
		"Elena Maris: \"Every river crossing, ambush, and siege is carved in cedar upon this sand-table. Replay any campaign freely—drills return to the Great Hall without altering chapter progression.\"",
		13,
		UITheme.TEXT_CREAM
	)
	elena_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head_vb.add_child(elena_quote)

	var trophy_strip: HBoxContainer = HBoxContainer.new()
	trophy_strip.add_theme_constant_override("separation", 6)
	for idx in range(entries.size()):
		var ent: Dictionary = entries[idx]
		var won: bool = bool(ent.get("victorious", false))
		var pill: PanelContainer = PanelContainer.new()
		var psb: StyleBoxFlat = UITheme.make_panel_style(
			Color(0.22, 0.16, 0.06, 0.98) if won else Color(0.08, 0.07, 0.12, 0.88),
			UITheme.BORDER_GOLD if won else Color(0.34, 0.32, 0.42, 0.80),
			4,
			2 if won else 1
		)
		psb.content_margin_left = 7
		psb.content_margin_right = 7
		psb.content_margin_top = 2
		psb.content_margin_bottom = 2
		pill.add_theme_stylebox_override("panel", psb)
		var pill_txt: String = "★ W%d ✓" % (idx + 1) if won else "○ W%d" % (idx + 1)
		pill.add_child(UITheme.make_label(pill_txt, 11, UITheme.TEXT_GOLD if won else UITheme.TEXT_MUTED))
		trophy_strip.add_child(pill)
	head_vb.add_child(trophy_strip)
	_body.add_child(head_card)

	# Compact 1-row quick-launch bar so Tactical Army Campaigns & War #1 stay cleanly above the fold!
	var wr_unlocked_letters: Array[Dictionary] = get_unlocked_letters()
	var wr_unread_letters: int = count_unread_letters()
	var wr_total_letters: int = get_suggestion_box_letters().size()
	var wr_bounty_cleared: int = count_cleared_bounties()
	var wr_bounty_total: int = maxi(12, get_monster_hunts().size())
	var wr_bounty_unclaimed: int = count_unclaimed_bounties()
	var wr_disp_cleared: int = count_cleared_dispatches()
	var wr_disp_total: int = get_caravan_missions().size()
	var wr_disp_ready: int = count_ready_dispatches()

	var wr_quick_bar: HBoxContainer = HBoxContainer.new()
	wr_quick_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wr_quick_bar.add_theme_constant_override("separation", 6)
	_body.add_child(wr_quick_bar)

	var b_wr_sbox: Button = Button.new()
	b_wr_sbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_wr_sbox.clip_text = true
	b_wr_sbox.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var wr_unread_suffix: String = " (%d New)" % wr_unread_letters if wr_unread_letters > 0 else ""
	b_wr_sbox.text = "❖ Suggestion Box %d/%d%s" % [wr_unlocked_letters.size(), wr_total_letters, wr_unread_suffix]
	UITheme.style_button(b_wr_sbox, UITheme.BORDER_GOLD if wr_unread_letters > 0 else Color(0.56, 0.34, 0.28, 0.96))
	b_wr_sbox.add_theme_font_size_override("font_size", 12)
	b_wr_sbox.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_open_suggestion_box()
	)
	wr_quick_bar.add_child(b_wr_sbox)

	var b_wr_atlas: Button = Button.new()
	b_wr_atlas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_wr_atlas.clip_text = true
	b_wr_atlas.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b_wr_atlas.text = "◈ Cartographer's Atlas"
	UITheme.style_button(b_wr_atlas, Color(0.42, 0.80, 0.96, 1.0))
	b_wr_atlas.add_theme_font_size_override("font_size", 12)
	b_wr_atlas.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_atlas_return_to = "war_room"
		_open_region_atlas()
	)
	wr_quick_bar.add_child(b_wr_atlas)

	var b_wr_bounty: Button = Button.new()
	b_wr_bounty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_wr_bounty.clip_text = true
	b_wr_bounty.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var wr_bounty_suffix: String = " (★%d)" % wr_bounty_unclaimed if wr_bounty_unclaimed > 0 else ""
	b_wr_bounty.text = "⚔ Bounty Board %d/%d%s" % [wr_bounty_cleared, wr_bounty_total, wr_bounty_suffix]
	UITheme.style_button(b_wr_bounty, UITheme.BORDER_GOLD if wr_bounty_unclaimed > 0 else Color(0.92, 0.62, 0.26, 1.0))
	b_wr_bounty.add_theme_font_size_override("font_size", 12)
	b_wr_bounty.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_bounty_feedback.clear()
		_open_bounty_board()
	)
	wr_quick_bar.add_child(b_wr_bounty)

	var b_wr_disp: Button = Button.new()
	b_wr_disp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_wr_disp.clip_text = true
	b_wr_disp.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var wr_disp_suffix: String = " (★%d)" % wr_disp_ready if wr_disp_ready > 0 else ""
	b_wr_disp.text = "⚑ Dispatches %d/%d%s" % [wr_disp_cleared, wr_disp_total, wr_disp_suffix]
	UITheme.style_button(b_wr_disp, UITheme.HP_GREEN if wr_disp_ready > 0 else Color(0.96, 0.78, 0.36, 1.0))
	b_wr_disp.add_theme_font_size_override("font_size", 12)
	b_wr_disp.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_dispatch_picking_mission = ""
		_dispatch_draft_squad.clear()
		_dispatch_feedback = ""
		_dispatch_last_report = ""
		_open_dispatches()
	)
	wr_quick_bar.add_child(b_wr_disp)

	_body.add_child(UITheme.make_label("Tactical Army Campaigns — Select a Campaign to Replay on the Sand-Table:", 15, UITheme.TEXT_GOLD))

	for idx in range(entries.size()):
		var entry: Dictionary = entries[idx]
		var wid: String = str(entry.get("id", ""))
		var title_txt: String = str(entry.get("title", wid))
		var subtitle_txt: String = str(entry.get("subtitle", ""))
		var act_lbl: String = str(entry.get("act_label", "ACT I"))
		var vc_txt: String = str(entry.get("victory_condition", ""))
		var dc_txt: String = str(entry.get("defeat_condition", ""))
		var p_bat: int = int(entry.get("player_battalions", 0))
		var e_bat: int = int(entry.get("enemy_battalions", 0))
		var tot_bat: int = int(entry.get("total_battalions", 0))
		var victorious: bool = bool(entry.get("victorious", false))

		var card: PanelContainer = PanelContainer.new()
		card.name = "WarReplayCard_" + wid
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(
			Color(0.15, 0.12, 0.09, 0.96) if victorious else Color(0.10, 0.08, 0.14, 0.96),
			UITheme.BORDER_GOLD if victorious else UITheme.BORDER_CRIMSON,
			6,
			2
		))
		var row_hb: HBoxContainer = HBoxContainer.new()
		row_hb.add_theme_constant_override("separation", 12)
		card.add_child(row_hb)

		# Left Act + Campaign Emblem Tile
		var emblem: PanelContainer = PanelContainer.new()
		emblem.add_theme_stylebox_override("panel", UITheme.make_panel_style(
			Color(0.22, 0.16, 0.06, 0.96) if victorious else Color(0.14, 0.08, 0.12, 0.96),
			UITheme.BORDER_GOLD if victorious else UITheme.BORDER_CRIMSON,
			6,
			2
		))
		emblem.custom_minimum_size = Vector2(78, 78)
		var emb_vb: VBoxContainer = VBoxContainer.new()
		emb_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		emb_vb.add_theme_constant_override("separation", 2)
		var act_badge: Label = UITheme.make_label(act_lbl, 12, UITheme.TEXT_GOLD)
		act_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		emb_vb.add_child(act_badge)
		var icon_lbl: Label = UITheme.make_label("★" if victorious else "⚔", 24, UITheme.TEXT_GOLD if victorious else UITheme.TEXT_CREAM)
		icon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		emb_vb.add_child(icon_lbl)
		var num_lbl: Label = UITheme.make_label("#%02d" % (idx + 1), 11, UITheme.HP_GREEN if victorious else UITheme.TEXT_MUTED)
		num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		emb_vb.add_child(num_lbl)
		emblem.add_child(emb_vb)
		row_hb.add_child(emblem)

		# Middle Campaign Details
		var info_vb: VBoxContainer = VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 3)
		row_hb.add_child(info_vb)

		var title_hb: HBoxContainer = HBoxContainer.new()
		title_hb.add_theme_constant_override("separation", 8)
		var name_lbl: Label = UITheme.make_label("%s  •  %s" % [act_lbl, title_txt], 15, UITheme.TEXT_GOLD)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_hb.add_child(name_lbl)

		var trophy_pill: PanelContainer = PanelContainer.new()
		var t_sb: StyleBoxFlat = UITheme.make_panel_style(
			Color(0.20, 0.16, 0.05, 0.98) if victorious else Color(0.10, 0.09, 0.14, 0.90),
			UITheme.BORDER_GOLD if victorious else Color(0.42, 0.38, 0.48, 0.85),
			4,
			2 if victorious else 1
		)
		t_sb.content_margin_left = 8
		t_sb.content_margin_right = 8
		t_sb.content_margin_top = 2
		t_sb.content_margin_bottom = 2
		trophy_pill.add_theme_stylebox_override("panel", t_sb)
		trophy_pill.add_child(UITheme.make_label(
			"★ ✓ VICTORIOUS" if victorious else "○ UNCONQUERED",
			11,
			UITheme.HP_GREEN if victorious else UITheme.TEXT_MUTED
		))
		title_hb.add_child(trophy_pill)
		info_vb.add_child(title_hb)

		if subtitle_txt != "":
			var sub_lbl: Label = UITheme.make_label(subtitle_txt, 12, UITheme.TEXT_CREAM)
			sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info_vb.add_child(sub_lbl)

		var vc_lbl: Label = UITheme.make_label("Victory: %s" % vc_txt, 12, Color(0.76, 0.92, 0.78, 1.0))
		vc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_vb.add_child(vc_lbl)

		var dc_lbl: Label = UITheme.make_label("Defeat: %s  •  Battalions: %d Allied vs %d Enemy (%d Total)" % [
			dc_txt, p_bat, e_bat, tot_bat
		], 12, Color(0.96, 0.78, 0.72, 1.0))
		dc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_vb.add_child(dc_lbl)

		# Right Replay Button
		var replay_btn: Button = Button.new()
		replay_btn.name = "ReplaySandTableBtn_" + wid
		replay_btn.text = "⚔ Replay on Sand-Table"
		replay_btn.custom_minimum_size = Vector2(204, 52)
		UITheme.style_button(replay_btn, UITheme.BORDER_GOLD if victorious else UITheme.BORDER_CRIMSON)
		var cap_wid: String = wid
		replay_btn.pressed.connect(func() -> void:
			_launch_sand_table_replay(cap_wid)
		)
		row_hb.add_child(replay_btn)

		_body.add_child(card)


func _count_arena_trials_cleared() -> int:
	var cleared: int = 0
	for trial in ARENA_BOSS_TRIALS:
		var tflag: String = str(trial.get("flag", ""))
		if tflag != "" and GameState.has_flag(tflag):
			cleared += 1
	return cleared


func _get_active_party_avg_level() -> int:
	var active_ids: Array[String] = GameState.get_active_party_ids()
	if active_ids.is_empty():
		return 1
	var total_lv: int = 0
	for sid in active_ids:
		GameState._ensure_roster_entry(sid)
		var st: Dictionary = GameState.roster_state.get(sid, {})
		total_lv += int(st.get("level", 1))
	return maxi(1, int(round(float(total_lv) / float(active_ids.size()))))


func _claim_pending_arena_rewards() -> Array[String]:
	var newly_claimed: Array[String] = []
	for trial in ARENA_BOSS_TRIALS:
		var tflag: String = str(trial.get("flag", ""))
		var cflag: String = str(trial.get("claimed_flag", ""))
		if tflag == "" or cflag == "":
			continue
		if GameState.has_flag(tflag) and not GameState.has_flag(cflag):
			GameState.set_flag(cflag, true)
			var potch_rew: int = int(trial.get("prize_potch", 0))
			if potch_rew > 0:
				GameState.add_potch(potch_rew)
			var rune_rew: String = str(trial.get("prize_rune", ""))
			if rune_rew != "":
				GameState.add_item(rune_rew, 1)
			var extra_flag: String = str(trial.get("prize_flag", ""))
			if extra_flag != "":
				GameState.set_flag(extra_flag, true)
			var t_title: String = str(trial.get("title", "Arena Trial"))
			var p_lbl: String = str(trial.get("prize_label", ""))
			newly_claimed.append("%s %s — Claimed %s!" % [str(trial.get("trophy", "★")), t_title, p_lbl])
			EventBus.notification_banner.emit("Arena Trophy Earned!", "%s • %s" % [t_title, p_lbl], "castle")
	if not newly_claimed.is_empty():
		AudioManager.play_sfx("sfx_level_up")
	return newly_claimed


func _open_arena() -> void:
	_clear()
	var claimed_notes: Array[String] = _claim_pending_arena_rewards()
	var trials_cleared: int = _count_arena_trials_cleared()
	var total_trials: int = ARENA_BOSS_TRIALS.size()
	var avg_lv: int = _get_active_party_avg_level()

	_title.text = "Garrick's Training Arena — Boss Rush Gauntlet  •  Trials Cleared: %d / %d" % [trials_cleared, total_trials]

	# Celebratory banner if newly victorious rewards were just claimed
	if not claimed_notes.is_empty():
		var rew_card: PanelContainer = PanelContainer.new()
		rew_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.20, 0.15, 0.05, 0.98), UITheme.BORDER_GOLD, 6, 2))
		var rvb: VBoxContainer = VBoxContainer.new()
		rvb.add_theme_constant_override("separation", 4)
		rew_card.add_child(rvb)
		rvb.add_child(UITheme.make_label("★ GARRICK'S ARENA PRIZE PURSE AWARDED!", 16, UITheme.TEXT_GOLD))
		for note in claimed_notes:
			rvb.add_child(UITheme.make_label("  ✓ " + note, 14, UITheme.HP_GREEN))
		_body.add_child(rew_card)

	# Arena Header & Persistent Trophy Case Card
	var head_card: PanelContainer = PanelContainer.new()
	head_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.13, 0.09, 0.14, 0.96), UITheme.BORDER_GOLD, 6, 2))
	var head_hb: HBoxContainer = HBoxContainer.new()
	head_hb.add_theme_constant_override("separation", 14)
	head_card.add_child(head_hb)

	var garrick_pt: TextureRect = TextureRect.new()
	garrick_pt.custom_minimum_size = Vector2(64, 64)
	garrick_pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	garrick_pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	garrick_pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	garrick_pt.texture = DataRegistry.get_portrait_texture("garrick")
	head_hb.add_child(garrick_pt)

	var head_vb: VBoxContainer = VBoxContainer.new()
	head_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_vb.add_theme_constant_override("separation", 4)
	head_hb.add_child(head_vb)

	head_vb.add_child(UITheme.make_label(
		"4-Tier Boss Rush Gauntlet  •  Trials Cleared: %d / %d  •  Active Party Avg Lv.%d" % [trials_cleared, total_trials, avg_lv],
		16,
		UITheme.TEXT_GOLD
	))
	var garrick_quote: String = "\"Step into the ring, kid! Conquer all four Boss Rush Trials to claim Potch, Rare Runes, and the Sovereign Champion Banner!\""
	if trials_cleared >= total_trials:
		garrick_quote = "\"BWAHAHA! Four for four — Sovereign Champion of Fortress Alabaster! Even the Covenant Dragon bowed to your banner!\""
	var q_lbl: Label = UITheme.make_label("Garrick Thorne: " + garrick_quote, 13, UITheme.TEXT_CREAM)
	q_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head_vb.add_child(q_lbl)

	# Trophy Icon Strip (Bronze / Silver / Gold / Sovereign)
	var trophy_row: HBoxContainer = HBoxContainer.new()
	trophy_row.add_theme_constant_override("separation", 8)
	for trial in ARENA_BOSS_TRIALS:
		var t_cleared: bool = GameState.has_flag(str(trial.get("flag", "")))
		var t_acc: Color = trial.get("accent", UITheme.BORDER_GOLD) as Color
		var pill: PanelContainer = PanelContainer.new()
		var psb: StyleBoxFlat = UITheme.make_panel_style(
			Color(0.20, 0.15, 0.08, 0.96) if t_cleared else Color(0.08, 0.07, 0.11, 0.88),
			t_acc if t_cleared else Color(0.32, 0.30, 0.38, 0.80),
			4,
			2 if t_cleared else 1
		)
		psb.content_margin_left = 8
		psb.content_margin_right = 8
		psb.content_margin_top = 3
		psb.content_margin_bottom = 3
		pill.add_theme_stylebox_override("panel", psb)
		var badge_txt: String = "%s %s ✓" % [str(trial.get("trophy", "★")), str(trial.get("short_name", "Trial"))] if t_cleared else "○ %s" % str(trial.get("short_name", "Trial"))
		pill.add_child(UITheme.make_label(badge_txt, 12, t_acc if t_cleared else UITheme.TEXT_MUTED))
		trophy_row.add_child(pill)
	if GameState.has_flag("flag_sovereign_champion_banner") or GameState.has_flag("flag_arena_trial_4"):
		var champ_pill: PanelContainer = PanelContainer.new()
		var csb: StyleBoxFlat = UITheme.make_panel_style(Color(0.36, 0.08, 0.12, 0.98), UITheme.BORDER_GOLD, 4, 2)
		csb.content_margin_left = 8
		csb.content_margin_right = 8
		csb.content_margin_top = 3
		csb.content_margin_bottom = 3
		champ_pill.add_theme_stylebox_override("panel", csb)
		champ_pill.add_child(UITheme.make_label("⚑ SOVEREIGN CHAMPION BANNER", 12, UITheme.TEXT_GOLD))
		trophy_row.add_child(champ_pill)
	head_vb.add_child(trophy_row)
	_body.add_child(head_card)
	# Compact 1-row quick-launch bar so all 4 Boss Rush trials sit cleanly above the fold
	var arena_quick_bar: HBoxContainer = HBoxContainer.new()
	arena_quick_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arena_quick_bar.add_theme_constant_override("separation", 6)
	_body.add_child(arena_quick_bar)

	var b_ar_unite: Button = Button.new()
	b_ar_unite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_ar_unite.clip_text = true
	b_ar_unite.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b_ar_unite.text = "✦ Unite Codex (%d)" % DataRegistry.unite_attacks.size()
	UITheme.style_button(b_ar_unite, Color(1.0, 0.82, 0.32, 1.0))
	b_ar_unite.add_theme_font_size_override("font_size", 13)
	b_ar_unite.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_unite_codex_filter = "all"
		_unite_codex_feedback = ""
		_unite_codex_return_to = "arena"
		_open_unite_codex()
	)
	arena_quick_bar.add_child(b_ar_unite)

	var b_ar_craft: Button = Button.new()
	b_ar_craft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_ar_craft.clip_text = true
	b_ar_craft.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b_ar_craft.text = "⚔ Workshop & Synthesis"
	UITheme.style_button(b_ar_craft, _crafting_category_color("armory"))
	b_ar_craft.add_theme_font_size_override("font_size", 13)
	b_ar_craft.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_crafting_feedback = ""
		_crafting_filter = "armory"
		_open_crafting()
	)
	arena_quick_bar.add_child(b_ar_craft)

	var b_ar_bounty: Button = Button.new()
	b_ar_bounty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_ar_bounty.clip_text = true
	b_ar_bounty.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var ar_unclaimed_bounties: int = count_unclaimed_bounties()
	b_ar_bounty.text = "⚔ Bounty Board (★%d)" % ar_unclaimed_bounties if ar_unclaimed_bounties > 0 else "⚔ Bounty Board"
	UITheme.style_button(b_ar_bounty, UITheme.BORDER_GOLD if ar_unclaimed_bounties > 0 else Color(0.92, 0.62, 0.26, 1.0))
	b_ar_bounty.add_theme_font_size_override("font_size", 13)
	b_ar_bounty.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_bounty_feedback.clear()
		_open_bounty_board()
	)
	arena_quick_bar.add_child(b_ar_bounty)

	# 4-Tier Boss Rush Gauntlet Ladder Cards
	for trial in ARENA_BOSS_TRIALS:
		var t_flag: String = str(trial.get("flag", ""))
		var c_flag: String = str(trial.get("claimed_flag", ""))
		var t_cleared: bool = GameState.has_flag(t_flag)
		var t_claimed: bool = GameState.has_flag(c_flag)
		var rec_lv: int = int(trial.get("recommended_level", 15))
		var t_acc: Color = trial.get("accent", UITheme.BORDER_GOLD) as Color
		var enemies_v: Variant = trial.get("enemies", [])
		var enemy_list: Array = enemies_v if typeof(enemies_v) == TYPE_ARRAY else []

		var boss_bits: Array[String] = []
		for eid_v in enemy_list:
			var eid: String = str(eid_v)
			var edef: Dictionary = DataRegistry.enemies.get(eid, {})
			var ename: String = str(edef.get("name", eid))
			var estats: Dictionary = edef.get("stats", {})
			var ehp: int = int(estats.get("hp", 0))
			if ehp > 0:
				boss_bits.append("%s (%d HP)" % [ename, ehp])
			else:
				boss_bits.append(ename)

		var tcard: PanelContainer = PanelContainer.new()
		tcard.add_theme_stylebox_override("panel", UITheme.make_panel_style(
			Color(0.16, 0.13, 0.10, 0.96) if t_cleared else Color(0.10, 0.08, 0.14, 0.96),
			t_acc,
			6,
			2
		))
		var thb: HBoxContainer = HBoxContainer.new()
		thb.add_theme_constant_override("separation", 12)
		tcard.add_child(thb)

		var badge_box: PanelContainer = PanelContainer.new()
		badge_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.07, 0.06, 0.10, 0.96), t_acc, 6, 2))
		badge_box.custom_minimum_size = Vector2(82, 76)
		var bvb: VBoxContainer = VBoxContainer.new()
		bvb.alignment = BoxContainer.ALIGNMENT_CENTER
		var t_icon: Label = UITheme.make_label(str(trial.get("trophy", "★")), 26, t_acc if t_cleared else Color(0.55, 0.52, 0.60, 0.72))
		t_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bvb.add_child(t_icon)
		var t_st_lbl: Label = UITheme.make_label("CLEARED" if t_cleared else "TIER %d" % int(trial.get("tier", 1)), 12, UITheme.HP_GREEN if t_cleared else t_acc)
		t_st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bvb.add_child(t_st_lbl)
		badge_box.add_child(bvb)
		thb.add_child(badge_box)

		var info_vb: VBoxContainer = VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 3)
		thb.add_child(info_vb)

		var clear_tag: String = "  [✓ CLEARED • TROPHY EARNED]" if t_cleared else ""
		info_vb.add_child(UITheme.make_label("%s%s" % [str(trial.get("title", "Trial")), clear_tag], 16, t_acc if t_cleared else UITheme.TEXT_GOLD))
		info_vb.add_child(UITheme.make_label("Foes: %s" % "  +  ".join(boss_bits), 13, UITheme.TEXT_CREAM))

		# Safe level recommendation check vs active party average level
		var lv_advice: String = ""
		var lv_col: Color = UITheme.HP_GREEN
		if avg_lv >= rec_lv:
			lv_advice = "✓ Party Ready (Avg Lv.%d vs Recommended Lv.%d)" % [avg_lv, rec_lv]
			lv_col = UITheme.HP_GREEN
		elif avg_lv >= rec_lv - 5:
			lv_advice = "⚠ Challenging Fight (Avg Lv.%d vs Recommended Lv.%d)" % [avg_lv, rec_lv]
			lv_col = Color(1.0, 0.80, 0.36, 1.0)
		else:
			lv_advice = "⚠ High Danger — Level Up First! (Avg Lv.%d vs Recommended Lv.%d)" % [avg_lv, rec_lv]
			lv_col = Color(1.0, 0.46, 0.42, 1.0)
		info_vb.add_child(UITheme.make_label(lv_advice, 12, lv_col))

		var prize_suffix: String = "  [CLAIMED ✓]" if t_claimed else "  (First-Clear Bonus)"
		info_vb.add_child(UITheme.make_label("Prize: %s%s" % [str(trial.get("prize_label", "")), prize_suffix], 13, UITheme.HP_GREEN if t_claimed else Color(1.0, 0.90, 0.56, 1.0)))

		var fight_b: Button = Button.new()
		fight_b.text = "⚔ Rematch" if t_cleared else "⚔ Enter Trial"
		UITheme.style_button(fight_b, t_acc)
		fight_b.add_theme_font_size_override("font_size", 14)
		var cap_enemies: Array = enemy_list.duplicate()
		var cap_flag: String = t_flag
		var cap_bg: String = str(trial.get("backdrop", "bg_vault_of_covenants"))
		var cap_bgm: String = str(trial.get("bgm", "bgm_battle_boss"))
		fight_b.pressed.connect(func() -> void:
			_close()
			SceneRouter.goto_battle({
				"enemies": cap_enemies,
				"is_boss": true,
				"victory_flag": cap_flag,
				"return_map": GameState.current_map,
				"backdrop": cap_bg,
				"bgm": cap_bgm,
			})
		)
		thb.add_child(fight_b)
		_body.add_child(tcard)

	# 3-Party Night Raid Exhibition (Gated behind Ch.11 completion / Ch.12+; always launches in exhibition sparring mode)
	var cur_ch_data_arena: Dictionary = QuestGraphEngine.get_current_chapter_data()
	var cur_ch_num_arena: int = int(cur_ch_data_arena.get("chapter_number", 0))
	var night_raid_unlocked: bool = (
		GameState.has_flag("flag_night_raid_completed")
		or GameState.has_flag("flag_malakor_raid_won")
		or GameState.defeated_bosses.has("boss_malakor_vanguard")
		or cur_ch_num_arena >= 12
	)
	_body.add_child(UITheme.make_label("Special 3-Party (18-Hero) Raid Exhibition:", 15, UITheme.TEXT_GOLD))
	var b_raid: Button = Button.new()
	b_raid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_raid.clip_text = true
	b_raid.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if night_raid_unlocked:
		b_raid.text = "⚔ Challenge 3-Party (18-Hero) Night Raid Exhibition: Prince Malakor's Iron Vanguard"
		UITheme.style_button(b_raid, UITheme.BORDER_CRIMSON)
		b_raid.pressed.connect(func() -> void:
			_close()
			SceneRouter.goto_raid_battle({
				"return_map": "fortress_courtyard",
				"boss_ids": ["boss_malakor_vanguard"],
				"exhibition": true,
				"sparring": true,
			})
		)
	else:
		b_raid.text = "× [LOCKED] 3-Party Night Raid Exhibition — Complete Ch.11 Night Raid (or reach Ch.12+) to unlock"
		b_raid.disabled = true
		UITheme.style_button(b_raid, Color(0.32, 0.30, 0.38, 0.80))
	b_raid.add_theme_font_size_override("font_size", 13)
	_body.add_child(b_raid)

	# 1v1 Tactical Duel Sparring (duel_01 always unlocked; duel_02..07 gated by progression; always exhibition sparring)
	_body.add_child(UITheme.make_label("1v1 Tactical Duel Sparring (Exhibition Mode — No Story Side Effects):", 15, UITheme.TEXT_GOLD))
	var duel_gate_chapters: Dictionary = {
		"duel_01": 0,
		"duel_02": 3,
		"duel_03": 7,
		"duel_04": 9,
		"duel_05": 11,
		"duel_06": 13,
		"duel_07": 18,
	}
	var duel_extra_flags: Dictionary = {
		"duel_04": ["flag_duel_04_parley_completed"],
		"duel_05": ["flag_night_raid_completed", "flag_malakor_defeated"],
		"duel_06": ["flag_duel_06_cassian_honored"],
		"duel_07": ["flag_duel_07_resolved", "flag_duel_07_curse_shattered"],
	}
	for did in ["duel_01", "duel_02", "duel_03", "duel_04", "duel_05", "duel_06", "duel_07"]:
		if not DataRegistry.duels.has(did):
			continue
		var dd: Dictionary = DataRegistry.duels[did]
		var req_ch_num: int = int(duel_gate_chapters.get(did, 1))
		var duel_unlocked: bool = (did == "duel_01") or GameState.completed_duels.has(did) or GameState.has_flag("flag_" + did + "_won") or (cur_ch_num_arena > req_ch_num)
		if not duel_unlocked and duel_extra_flags.has(did):
			for ef_v in (duel_extra_flags[did] as Array):
				if GameState.has_flag(str(ef_v)):
					duel_unlocked = true
					break
		var bd: Button = Button.new()
		bd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bd.clip_text = true
		bd.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if duel_unlocked:
			var tag: String = " [WON]" if GameState.completed_duels.has(did) else ""
			bd.text = "⚔ Sparring Duel: %s vs. %s%s" % [str(dd.get("title", did)), str(dd.get("opponent_name", "")), tag]
			UITheme.style_button(bd)
			var target_did: String = did
			bd.pressed.connect(func() -> void:
				_close()
				SceneRouter.goto_duel(target_did, "fortress_courtyard", {
					"exhibition": true,
					"sparring": true,
					"return_map": "fortress_courtyard",
				})
			)
		else:
			bd.text = "× [LOCKED] Duel: %s — Complete Ch.%d story duel (or pass Ch.%d) to unlock sparring" % [str(dd.get("title", did)), req_ch_num, req_ch_num]
			bd.disabled = true
			UITheme.style_button(bd, Color(0.32, 0.30, 0.38, 0.80))
		bd.add_theme_font_size_override("font_size", 13)
		_body.add_child(bd)


# ==============================================================================
# Fortress Alabaster Suggestion Box — Wax-Seal Letter Reader UI
# ==============================================================================

func get_suggestion_box_letters() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item_v in DataRegistry.suggestion_box:
		if typeof(item_v) == TYPE_DICTIONARY:
			out.append(item_v as Dictionary)
	return out


func is_letter_read(letter_id: String) -> bool:
	if letter_id == "":
		return false
	return GameState.has_flag("flag_letter_read_" + letter_id)


func is_letter_unlocked(letter: Dictionary) -> bool:
	var lid: String = str(letter.get("id", ""))
	if lid != "" and is_letter_read(lid):
		return true

	var cur_ch_data: Dictionary = QuestGraphEngine.get_current_chapter_data()
	var cur_ch_num: int = int(cur_ch_data.get("chapter_number", 0))
	var min_ch_id: String = str(letter.get("min_chapter", ""))
	if min_ch_id != "":
		var req_ch_data: Dictionary = DataRegistry.chapters.get(min_ch_id, {})
		var req_ch_num: int = int(req_ch_data.get("chapter_number", 0))
		if cur_ch_num < req_ch_num:
			return false

	var req_v: Variant = letter.get("required_stars", [])
	if typeof(req_v) == TYPE_ARRAY:
		var req_arr: Array = req_v as Array
		for sid_v in req_arr:
			var sid: String = str(sid_v)
			if sid != "" and not GameState.recruited_stars.has(sid):
				return false
	return true


func get_unlocked_letters() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for letter in get_suggestion_box_letters():
		if is_letter_unlocked(letter):
			out.append(letter)
	return out


func count_unread_letters() -> int:
	var unread: int = 0
	for letter in get_unlocked_letters():
		var lid: String = str(letter.get("id", ""))
		if not is_letter_read(lid):
			unread += 1
	return unread


func acknowledge_letter(letter_id: String) -> bool:
	if letter_id == "":
		return false
	GameState.set_flag("flag_letter_read_" + letter_id, true)
	AudioManager.play_sfx("sfx_confirm")
	return true


func _letter_category_color(cat: String) -> Color:
	match cat.to_lower():
		"comedy": return Color(0.96, 0.72, 0.24, 1.0)
		"hearth": return Color(0.36, 0.78, 0.50, 1.0)
		"tactics": return Color(0.34, 0.70, 0.96, 1.0)
		"clue": return Color(0.72, 0.52, 0.96, 1.0)
		"heartbreak": return Color(0.88, 0.30, 0.38, 1.0)
		_: return UITheme.TEXT_GOLD


func _letter_category_badge_bg(cat: String) -> Color:
	match cat.to_lower():
		"comedy": return Color(0.36, 0.24, 0.06, 0.96)
		"hearth": return Color(0.11, 0.28, 0.16, 0.96)
		"tactics": return Color(0.10, 0.22, 0.34, 0.96)
		"clue": return Color(0.24, 0.14, 0.36, 0.96)
		"heartbreak": return Color(0.36, 0.09, 0.14, 0.96)
		_: return Color(0.22, 0.18, 0.14, 0.96)


func _letter_category_label(cat: String) -> String:
	match cat.to_lower():
		"comedy": return "COMEDY"
		"hearth": return "HEARTH"
		"tactics": return "TACTICS"
		"clue": return "CLUE"
		"heartbreak": return "HEARTBREAK"
		_: return cat.to_upper()


func _build_suggestion_box_quick_card() -> PanelContainer:
	var unlocked_letters: Array[Dictionary] = get_unlocked_letters()
	var unread_letters: int = count_unread_letters()
	var total_letters: int = maxi(48, get_suggestion_box_letters().size())

	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color(0.20, 0.12, 0.08, 0.96),
		UITheme.BORDER_GOLD if unread_letters > 0 else Color(0.76, 0.34, 0.24, 0.95),
		8,
		2
	))
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	card.add_child(hb)

	var emb_frame: PanelContainer = PanelContainer.new()
	emb_frame.custom_minimum_size = Vector2(56, 56)
	emb_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color(0.11, 0.06, 0.04, 0.98),
		UITheme.BORDER_GOLD,
		6,
		2
	))
	emb_frame.add_child(_make_emblem_icon(str(FACILITY_EMBLEMS["suggestion_box"]), 44))
	hb.add_child(emb_frame)

	var info_vb: VBoxContainer = VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 3)
	hb.add_child(info_vb)

	info_vb.add_child(UITheme.make_label(
		"❖ Fortress Suggestion Box (%d/%d Letters · %d Unread)" % [unlocked_letters.size(), total_letters, unread_letters],
		15,
		UITheme.TEXT_GOLD
	))
	var sub_lbl: Label = UITheme.make_label(
		"Check wax-sealed notes dropped by your Stars in the tavern hall — comedy, hearthside warmth, tactics, clues, and quiet confessions.",
		12,
		UITheme.TEXT_CREAM
	)
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_vb.add_child(sub_lbl)

	var open_b: Button = Button.new()
	open_b.text = "❖ Open Letters"
	open_b.custom_minimum_size = Vector2(168, 46)
	UITheme.style_button(open_b, UITheme.BORDER_GOLD if unread_letters > 0 else UITheme.BORDER_CRIMSON)
	open_b.add_theme_font_size_override("font_size", 14)
	open_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_open_suggestion_box()
	)
	hb.add_child(open_b)
	return card


func _open_suggestion_box() -> void:
	_clear()
	_set_header_emblem("suggestion_box")
	var all_letters: Array[Dictionary] = get_suggestion_box_letters()
	var unlocked_letters: Array[Dictionary] = get_unlocked_letters()
	var total_cnt: int = all_letters.size()
	var unlocked_cnt: int = unlocked_letters.size()
	var unread_cnt: int = count_unread_letters()

	_title.text = "Fortress Suggestion Box — %d / %d Letters Unlocked (%d Unread!)" % [
		unlocked_cnt, total_cnt, unread_cnt
	]

	# Wooden Box Header Banner
	var hdr_card: PanelContainer = PanelContainer.new()
	hdr_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.20, 0.12, 0.08, 0.96), Color(0.76, 0.22, 0.22, 1.0), 8, 2))
	var hdr_hb: HBoxContainer = HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 12)
	hdr_card.add_child(hdr_hb)
	hdr_hb.add_child(_make_emblem_icon(str(FACILITY_EMBLEMS["suggestion_box"]), 44))
	var hdr_vb: VBoxContainer = VBoxContainer.new()
	hdr_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_vb.add_theme_constant_override("separation", 4)
	hdr_hb.add_child(hdr_vb)
	hdr_vb.add_child(UITheme.make_label(
		"❖ Wooden Suggestion Box of Fortress Alabaster  •  %d / %d Unlocked  •  %d Unread" % [unlocked_cnt, total_cnt, unread_cnt],
		16,
		UITheme.TEXT_GOLD
	))
	var hdr_desc: Label = UITheme.make_label(
		"Signed and anonymous letters dropped by the 108 Stars of Destiny as the Silver-Weir war unfolds. Break each wax seal, read the note, and stamp Kaelen's reply!",
		13,
		UITheme.TEXT_CREAM
	)
	hdr_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr_vb.add_child(hdr_desc)
	_body.add_child(hdr_card)

	# Category counts among unlocked letters
	var cnt_comedy: int = 0
	var cnt_hearth: int = 0
	var cnt_tactics: int = 0
	var cnt_clue: int = 0
	var cnt_heartbreak: int = 0
	for ul in unlocked_letters:
		var ucat: String = str(ul.get("category", "")).to_lower()
		match ucat:
			"comedy": cnt_comedy += 1
			"hearth": cnt_hearth += 1
			"tactics": cnt_tactics += 1
			"clue": cnt_clue += 1
			"heartbreak": cnt_heartbreak += 1

	# Filter Pills Bar: All | Unread | Comedy | Hearth | Tactics | Clues | Heartbreak
	var fbar: HBoxContainer = HBoxContainer.new()
	fbar.add_theme_constant_override("separation", 6)
	var filter_defs: Array[Dictionary] = [
		{"id": "all", "label": "All (%d)" % unlocked_cnt},
		{"id": "unread", "label": "Unread (%d)" % unread_cnt},
		{"id": "comedy", "label": "Comedy (%d)" % cnt_comedy},
		{"id": "hearth", "label": "Hearth (%d)" % cnt_hearth},
		{"id": "tactics", "label": "Tactics (%d)" % cnt_tactics},
		{"id": "clue", "label": "Clues (%d)" % cnt_clue},
		{"id": "heartbreak", "label": "Heartbreak (%d)" % cnt_heartbreak},
	]
	for fdef in filter_defs:
		var fid: String = str(fdef["id"])
		var fb: Button = Button.new()
		fb.text = str(fdef["label"])
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var is_sel: bool = (_letter_filter == fid)
		UITheme.style_button(fb, UITheme.BORDER_GOLD if is_sel else UITheme.BORDER_CRIMSON)
		fb.add_theme_font_size_override("font_size", 12)
		if is_sel:
			fb.add_theme_color_override("font_color", UITheme.TEXT_GOLD)
		var pick_f: String = fid
		fb.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_cursor")
			_letter_filter = pick_f
			_open_suggestion_box()
		)
		fbar.add_child(fb)
	_body.add_child(fbar)

	# Build filtered list
	var filtered: Array[Dictionary] = []
	for ul in unlocked_letters:
		var ul_id: String = str(ul.get("id", ""))
		var ul_cat: String = str(ul.get("category", "")).to_lower()
		if _letter_filter == "unread" and is_letter_read(ul_id):
			continue
		elif _letter_filter in ["comedy", "hearth", "tactics", "clue", "heartbreak"] and ul_cat != _letter_filter:
			continue
		filtered.append(ul)

	if unlocked_letters.is_empty():
		var empty_card: PanelContainer = PanelContainer.new()
		empty_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.95, 0.90, 0.79, 0.98), Color(0.58, 0.14, 0.16, 1.0), 8, 2))
		var evb: VBoxContainer = VBoxContainer.new()
		evb.add_theme_constant_override("separation", 6)
		empty_card.add_child(evb)
		evb.add_child(UITheme.make_label("❖ The Suggestion Box Is Empty (For Now!)", 18, Color(0.22, 0.12, 0.08, 1.0)))
		var edesc: Label = UITheme.make_label(
			"Once Fortress Alabaster is claimed in Chapter 4 and companions rally to The Ashen Banner, your Stars will begin tucking signed and anonymous notes beneath the lid.",
			14,
			Color(0.26, 0.18, 0.12, 1.0)
		)
		edesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		evb.add_child(edesc)
		_body.add_child(empty_card)
		return

	if filtered.is_empty():
		var none_msg: String = "All unlocked letters have been stamped and acknowledged! Switch to 'All' to re-read Kaelen's replies." if _letter_filter == "unread" else "No unlocked letters match this category filter yet."
		_body.add_child(UITheme.make_label(none_msg, 15, UITheme.TEXT_MUTED))
	else:
		# Resolve active selected letter
		var active_idx: int = -1
		for idx in range(filtered.size()):
			var fl: Dictionary = filtered[idx]
			if str(fl.get("id", "")) == _selected_letter_id:
				active_idx = idx
				break
		if active_idx < 0:
			active_idx = 0
			for idx in range(filtered.size()):
				var fl: Dictionary = filtered[idx]
				if not is_letter_read(str(fl.get("id", ""))):
					active_idx = idx
					break
			_selected_letter_id = str(filtered[active_idx].get("id", ""))

		var active_letter: Dictionary = filtered[active_idx]
		_body.add_child(_build_parchment_letter_viewer(active_letter, filtered, active_idx))

		# Scrollable Inbox of Envelopes
		_body.add_child(UITheme.make_label(
			"Wooden Box Inbox — %d Letter%s Shown (Click any envelope to break the seal)" % [filtered.size(), "" if filtered.size() == 1 else "s"],
			14,
			UITheme.TEXT_GOLD
		))
		for idx in range(filtered.size()):
			var fl: Dictionary = filtered[idx]
			var is_active: bool = (idx == active_idx)
			_body.add_child(_build_letter_inbox_card(fl, is_active))

	var locked_cnt: int = maxi(0, total_cnt - unlocked_cnt)
	if locked_cnt > 0:
		_body.add_child(UITheme.make_label(
			"× %d more letter%s will arrive in the Suggestion Box as your campaign advances and new Stars join Fortress Alabaster." % [
				locked_cnt, "" if locked_cnt == 1 else "s"
			],
			13,
			UITheme.TEXT_MUTED
		))


func _build_parchment_letter_viewer(letter: Dictionary, filtered: Array[Dictionary], active_idx: int) -> PanelContainer:
	var lid: String = str(letter.get("id", ""))
	var ltitle: String = str(letter.get("title", "Untitled Letter"))
	var sender_id: String = str(letter.get("sender_id", "kaelen"))
	var sender_display: String = str(letter.get("sender_display", "Unknown Companion"))
	var is_anon: bool = bool(letter.get("anonymous", false))
	var cat: String = str(letter.get("category", "hearth")).to_lower()
	var body_txt: String = str(letter.get("body", ""))
	var reply_note: String = str(letter.get("kaelen_reply_note", ""))
	var min_ch_id: String = str(letter.get("min_chapter", ""))
	var ch_meta: Dictionary = DataRegistry.chapters.get(min_ch_id, {})
	var ch_num: int = int(ch_meta.get("chapter_number", 4))
	var ch_title: String = str(ch_meta.get("title", min_ch_id))
	var read_done: bool = is_letter_read(lid)

	# Antique Parchment + Crimson Wax-Seal Border
	var parch: PanelContainer = PanelContainer.new()
	var parch_sb: StyleBoxFlat = UITheme.make_panel_style(
		Color(0.95, 0.90, 0.79, 0.99),
		Color(0.60, 0.14, 0.16, 1.0) if not read_done else Color(0.72, 0.50, 0.18, 1.0),
		8,
		3
	)
	parch_sb.content_margin_left = 18
	parch_sb.content_margin_right = 18
	parch_sb.content_margin_top = 14
	parch_sb.content_margin_bottom = 14
	parch.add_theme_stylebox_override("panel", parch_sb)

	var pvb: VBoxContainer = VBoxContainer.new()
	pvb.add_theme_constant_override("separation", 10)
	parch.add_child(pvb)

	# Top Header: Portrait (or "?" silhouette) + Title/Sender/Category + Wax Seal Crest
	var head_hb: HBoxContainer = HBoxContainer.new()
	head_hb.add_theme_constant_override("separation", 14)
	pvb.add_child(head_hb)

	var portrait_frame: PanelContainer = PanelContainer.new()
	portrait_frame.custom_minimum_size = Vector2(74, 74)
	portrait_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color(0.09, 0.08, 0.13, 0.98) if is_anon else Color(0.22, 0.15, 0.10, 0.98),
		Color(0.60, 0.14, 0.16, 1.0) if is_anon else Color(0.76, 0.54, 0.20, 1.0),
		6,
		2
	))
	if is_anon:
		var q_box: CenterContainer = CenterContainer.new()
		q_box.custom_minimum_size = Vector2(66, 66)
		var q_lbl: Label = UITheme.make_label("?", 38, UITheme.TEXT_GOLD)
		q_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		q_box.add_child(q_lbl)
		portrait_frame.add_child(q_box)
	else:
		var pt: TextureRect = TextureRect.new()
		pt.custom_minimum_size = Vector2(66, 66)
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pt.texture = DataRegistry.get_portrait_texture(sender_id)
		portrait_frame.add_child(pt)
	head_hb.add_child(portrait_frame)

	var meta_vb: VBoxContainer = VBoxContainer.new()
	meta_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_vb.add_theme_constant_override("separation", 4)
	head_hb.add_child(meta_vb)

	var title_lbl: Label = UITheme.make_label(ltitle, 19, Color(0.18, 0.10, 0.06, 1.0))
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	meta_vb.add_child(title_lbl)

	var from_suffix: String = "  [ANONYMOUS SEAL]" if is_anon else ""
	meta_vb.add_child(UITheme.make_label(
		"From: %s%s" % [sender_display, from_suffix],
		14,
		Color(0.36, 0.22, 0.14, 1.0)
	))

	var badge_row: HBoxContainer = HBoxContainer.new()
	badge_row.add_theme_constant_override("separation", 8)
	meta_vb.add_child(badge_row)

	var cat_pill: PanelContainer = PanelContainer.new()
	var cat_sb: StyleBoxFlat = UITheme.make_panel_style(_letter_category_badge_bg(cat), _letter_category_color(cat), 4, 1)
	cat_sb.content_margin_left = 8
	cat_sb.content_margin_right = 8
	cat_sb.content_margin_top = 2
	cat_sb.content_margin_bottom = 2
	cat_pill.add_theme_stylebox_override("panel", cat_sb)
	cat_pill.add_child(UITheme.make_label(_letter_category_label(cat), 11, _letter_category_color(cat)))
	badge_row.add_child(cat_pill)

	badge_row.add_child(UITheme.make_label(
		"Ch.%02d — %s" % [ch_num, ch_title],
		12,
		Color(0.42, 0.30, 0.20, 1.0)
	))

	# Wax Seal Crest Medallion
	var seal_box: PanelContainer = PanelContainer.new()
	seal_box.custom_minimum_size = Vector2(120, 62)
	var seal_sb: StyleBoxFlat = UITheme.make_panel_style(
		Color(0.56, 0.10, 0.14, 0.98) if not read_done else Color(0.32, 0.16, 0.08, 0.98),
		Color(0.96, 0.78, 0.34, 1.0),
		24,
		2
	)
	seal_sb.content_margin_left = 10
	seal_sb.content_margin_right = 10
	seal_sb.content_margin_top = 6
	seal_sb.content_margin_bottom = 6
	seal_box.add_theme_stylebox_override("panel", seal_sb)
	var seal_vb: VBoxContainer = VBoxContainer.new()
	seal_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	seal_vb.add_theme_constant_override("separation", 1)
	seal_box.add_child(seal_vb)
	var s_top: Label = UITheme.make_label("★ STAMPED ✓" if read_done else "● WAX SEAL", 12, Color(1.0, 0.90, 0.54, 1.0))
	s_top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seal_vb.add_child(s_top)
	var s_bot: Label = UITheme.make_label("ACKNOWLEDGED" if read_done else "UNREAD LETTER", 11, Color(0.98, 0.88, 0.78, 1.0))
	s_bot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seal_vb.add_child(s_bot)
	head_hb.add_child(seal_box)

	# Sepia Ink Rule
	var rule: ColorRect = ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color(0.58, 0.44, 0.30, 0.55)
	pvb.add_child(rule)

	# Full Letter Prose (BBCode enabled, dark sepia ink on warm parchment)
	var body_rtl: RichTextLabel = RichTextLabel.new()
	body_rtl.bbcode_enabled = true
	body_rtl.fit_content = true
	body_rtl.scroll_active = false
	body_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_rtl.add_theme_font_size_override("normal_font_size", 15)
	body_rtl.add_theme_font_size_override("italics_font_size", 15)
	body_rtl.add_theme_font_size_override("bold_font_size", 15)
	body_rtl.add_theme_color_override("default_color", Color(0.18, 0.12, 0.08, 1.0))
	body_rtl.text = body_txt
	pvb.add_child(body_rtl)

	# Stamp & Acknowledge Button OR Kaelen's Margin Reply Note
	if not read_done:
		var ack_b: Button = Button.new()
		ack_b.text = "● Stamp & Acknowledge Letter (Break Wax Seal & Write Margin Note)"
		UITheme.style_button(ack_b, UITheme.BORDER_GOLD)
		ack_b.add_theme_font_size_override("font_size", 15)
		var cap_lid: String = lid
		ack_b.pressed.connect(func() -> void:
			acknowledge_letter(cap_lid)
			_open_suggestion_box()
		)
		pvb.add_child(ack_b)
	else:
		var reply_card: PanelContainer = PanelContainer.new()
		var reply_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.88, 0.81, 0.67, 0.98), Color(0.58, 0.36, 0.16, 0.95), 6, 2)
		reply_sb.content_margin_left = 12
		reply_sb.content_margin_right = 12
		reply_sb.content_margin_top = 8
		reply_sb.content_margin_bottom = 8
		reply_card.add_theme_stylebox_override("panel", reply_sb)
		var rvb: VBoxContainer = VBoxContainer.new()
		rvb.add_theme_constant_override("separation", 3)
		reply_card.add_child(rvb)
		rvb.add_child(UITheme.make_label("✦ Kaelen's Margin Note  •  Stamped & Acknowledged ✓", 13, Color(0.46, 0.14, 0.12, 1.0)))
		var r_rtl: RichTextLabel = RichTextLabel.new()
		r_rtl.bbcode_enabled = true
		r_rtl.fit_content = true
		r_rtl.scroll_active = false
		r_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r_rtl.add_theme_font_size_override("normal_font_size", 14)
		r_rtl.add_theme_font_size_override("italics_font_size", 14)
		r_rtl.add_theme_color_override("default_color", Color(0.20, 0.13, 0.08, 1.0))
		r_rtl.text = "\"%s\"" % reply_note
		rvb.add_child(r_rtl)
		pvb.add_child(reply_card)

	# Prev / Next Letter Controls
	if filtered.size() > 1:
		var nav_row: HBoxContainer = HBoxContainer.new()
		nav_row.add_theme_constant_override("separation", 8)
		var prev_idx: int = (active_idx - 1 + filtered.size()) % filtered.size()
		var next_idx: int = (active_idx + 1) % filtered.size()
		var prev_id: String = str(filtered[prev_idx].get("id", ""))
		var next_id: String = str(filtered[next_idx].get("id", ""))

		var prev_b: Button = Button.new()
		prev_b.text = "← Previous Letter"
		UITheme.style_button(prev_b)
		prev_b.add_theme_font_size_override("font_size", 13)
		prev_b.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_page_turn")
			_selected_letter_id = prev_id
			_open_suggestion_box()
		)
		nav_row.add_child(prev_b)

		var pos_lbl: Label = UITheme.make_label("Letter %d of %d" % [active_idx + 1, filtered.size()], 13, Color(0.36, 0.24, 0.14, 1.0))
		pos_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pos_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nav_row.add_child(pos_lbl)

		var next_b: Button = Button.new()
		next_b.text = "Next Letter →"
		UITheme.style_button(next_b)
		next_b.add_theme_font_size_override("font_size", 13)
		next_b.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_page_turn")
			_selected_letter_id = next_id
			_open_suggestion_box()
		)
		nav_row.add_child(next_b)
		pvb.add_child(nav_row)

	return parch


func _build_letter_inbox_card(letter: Dictionary, is_active: bool) -> PanelContainer:
	var lid: String = str(letter.get("id", ""))
	var ltitle: String = str(letter.get("title", lid))
	var sender_id: String = str(letter.get("sender_id", "kaelen"))
	var sender_display: String = str(letter.get("sender_display", "Unknown"))
	var is_anon: bool = bool(letter.get("anonymous", false))
	var cat: String = str(letter.get("category", "hearth")).to_lower()
	var read_done: bool = is_letter_read(lid)

	var card: PanelContainer = PanelContainer.new()
	var border_col: Color = UITheme.BORDER_GOLD if is_active else (Color(0.76, 0.24, 0.26, 0.95) if not read_done else Color(0.38, 0.34, 0.42, 0.88))
	var bg_col: Color = Color(0.20, 0.15, 0.12, 0.98) if is_active else (Color(0.15, 0.11, 0.13, 0.95) if not read_done else Color(0.10, 0.09, 0.13, 0.90))
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(bg_col, border_col, 6, 2 if is_active else 1))

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	card.add_child(hb)

	# Small portrait or "?" silhouette
	var mini_frame: PanelContainer = PanelContainer.new()
	mini_frame.custom_minimum_size = Vector2(44, 44)
	mini_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color(0.08, 0.07, 0.12, 0.98),
		border_col,
		4,
		1
	))
	if is_anon:
		var mq_box: CenterContainer = CenterContainer.new()
		mq_box.custom_minimum_size = Vector2(38, 38)
		var mq_lbl: Label = UITheme.make_label("?", 22, UITheme.TEXT_GOLD)
		mq_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mq_box.add_child(mq_lbl)
		mini_frame.add_child(mq_box)
	else:
		var mpt: TextureRect = TextureRect.new()
		mpt.custom_minimum_size = Vector2(38, 38)
		mpt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mpt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mpt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		mpt.texture = DataRegistry.get_portrait_texture(sender_id)
		mini_frame.add_child(mpt)
	hb.add_child(mini_frame)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 2)
	hb.add_child(vb)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	vb.add_child(top_row)
	var status_prefix: String = "✓ " if read_done else "● NEW! "
	var t_col: Color = UITheme.TEXT_GOLD if is_active else (Color(1.0, 0.88, 0.62, 1.0) if not read_done else UITheme.TEXT_CREAM)
	var t_lbl: Label = UITheme.make_label(status_prefix + ltitle, 14, t_col)
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(t_lbl)

	var c_pill: PanelContainer = PanelContainer.new()
	var c_sb: StyleBoxFlat = UITheme.make_panel_style(_letter_category_badge_bg(cat), _letter_category_color(cat), 4, 1)
	c_sb.content_margin_left = 6
	c_sb.content_margin_right = 6
	c_sb.content_margin_top = 1
	c_sb.content_margin_bottom = 1
	c_pill.add_theme_stylebox_override("panel", c_sb)
	c_pill.add_child(UITheme.make_label(_letter_category_label(cat), 11, _letter_category_color(cat)))
	top_row.add_child(c_pill)

	vb.add_child(UITheme.make_label(
		"From: %s%s" % [sender_display, "  (Anonymous)" if is_anon else ""],
		12,
		UITheme.TEXT_MUTED
	))

	var open_b: Button = Button.new()
	open_b.text = "Reading" if is_active else ("Re-read" if read_done else "Open Seal")
	open_b.disabled = is_active
	UITheme.style_button(open_b, UITheme.BORDER_GOLD if not read_done else UITheme.BORDER_CRIMSON)
	open_b.add_theme_font_size_override("font_size", 13)
	var cap_id: String = lid
	open_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_selected_letter_id = cap_id
		_open_suggestion_box()
	)
	hb.add_child(open_b)
	return card


# ==============================================================================
# Fortress Alabaster Theater — Lysandre Lute & Orpheus Strings' Grand Stage
# ==============================================================================

const THEATER_VARIANT_OVERRIDES: Dictionary = {
	"kaelen": "heroic",
	"liora": "heroic",
	"aeliana": "heroic",
	"roderick": "heroic",
	"cedric": "heroic",
	"lucian": "heroic",
	"fenris": "heroic",
	"brennan": "heroic",
	"elena": "deadpan",
	"seraphina": "deadpan",
	"nyx": "deadpan",
	"marcus_valerius": "deadpan",
	"garrick": "boisterous",
	"torin": "boisterous",
	"vesper": "boisterous",
	"rowan": "boisterous",
	"dante": "boisterous",
	"isolde": "boisterous",
	"calista_solano": "boisterous",
	"ulfgar": "boisterous",
	"durin": "boisterous",
	"vex_sparrow": "boisterous",
	"lysandre_bard": "boisterous",
	"orion": "gentle",
	"mireille": "gentle",
	"magdalena": "gentle",
	"talia": "gentle",
	"orpheus_cello": "gentle",
}


func _is_fortress_theater_available() -> bool:
	return GameState.current_map.begins_with("fortress_") or GameState.has_flag("flag_fortress_claimed") or GameState.castle_tier >= 1


func get_theater_plays() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p_v in DataRegistry.theater_plays:
		if typeof(p_v) == TYPE_DICTIONARY:
			out.append(p_v as Dictionary)
	return out


func get_theater_play(play_id: String) -> Dictionary:
	for play in get_theater_plays():
		if str(play.get("id", "")) == play_id:
			return play
	return {}


func count_staged_theater_plays() -> int:
	var staged: int = 0
	for play in get_theater_plays():
		var pid: String = str(play.get("id", ""))
		if pid != "" and GameState.has_flag("flag_theater_cleared_" + pid):
			staged += 1
	return staged


func get_theater_best_score(play_id: String) -> int:
	if play_id == "":
		return 0
	return int(GameState.flags.get("theater_best_" + play_id, 0))


func _get_theater_highest_score() -> int:
	var hi: int = 0
	for play in get_theater_plays():
		var pid: String = str(play.get("id", ""))
		var sc: int = get_theater_best_score(pid)
		if sc > hi:
			hi = sc
	return hi


func _build_theater_quick_card() -> PanelContainer:
	var plays: Array[Dictionary] = get_theater_plays()
	var total_plays: int = maxi(4, plays.size())
	var staged_cnt: int = count_staged_theater_plays()
	var top_score: int = _get_theater_highest_score()

	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color(0.24, 0.06, 0.10, 0.96),
		UITheme.BORDER_GOLD,
		8,
		2
	))
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	card.add_child(hb)

	var pt_frame: PanelContainer = PanelContainer.new()
	pt_frame.custom_minimum_size = Vector2(64, 64)
	pt_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color(0.11, 0.03, 0.06, 0.98),
		UITheme.BORDER_GOLD,
		6,
		2
	))
	var pt: TextureRect = TextureRect.new()
	pt.custom_minimum_size = Vector2(56, 56)
	pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pt.texture = DataRegistry.get_portrait_texture("lysandre_bard")
	pt_frame.add_child(pt)
	hb.add_child(pt_frame)

	var info_vb: VBoxContainer = VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 3)
	hb.add_child(info_vb)

	var score_suffix: String = ("  •  Top Review: %d/100" % top_score) if top_score > 0 else "  •  Opening Night Ready!"
	var th_title_hb: HBoxContainer = HBoxContainer.new()
	th_title_hb.add_theme_constant_override("separation", 8)
	info_vb.add_child(th_title_hb)
	th_title_hb.add_child(_make_emblem_icon(str(FACILITY_EMBLEMS["theater"]), 26))
	th_title_hb.add_child(UITheme.make_label(
		"✦ Fortress Theater — Plays Staged: %d / %d%s" % [staged_cnt, total_plays, score_suffix],
		15,
		UITheme.TEXT_GOLD
	))
	var sub_lbl: Label = UITheme.make_label(
		"Cast ANY of your 108 Stars into Lysandre Lute & Orpheus Strings' 4 plays! Watch heroes deliver lines in their own personality archetype and earn Box Office Potch.",
		12,
		UITheme.TEXT_CREAM
	)
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_vb.add_child(sub_lbl)

	var open_b: Button = Button.new()
	open_b.text = "✦ Stage a Play"
	open_b.custom_minimum_size = Vector2(168, 46)
	UITheme.style_button(open_b, UITheme.BORDER_GOLD)
	open_b.add_theme_font_size_override("font_size", 15)
	open_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_open_theater("lobby")
	)
	hb.add_child(open_b)
	return card


func get_actor_delivery_variant(star_id: String) -> String:
	if THEATER_VARIANT_OVERRIDES.has(star_id):
		return str(THEATER_VARIANT_OVERRIDES[star_id])

	var sdef: Dictionary = DataRegistry.stars.get(star_id, {})
	var role: String = str(sdef.get("role", "vanguard")).to_lower()
	var text_blob: String = (str(sdef.get("title", "")) + " " + str(sdef.get("bio", ""))).to_lower()

	for kw in ["boisterous", "mercenary", "brawl", "cheeky", "corsair", "pirate", "flamboyant", "rooftop", "gambler", "loud", "tavern", "reckless", "thief", "rogue", "swagger"]:
		if text_blob.find(kw) != -1:
			return "boisterous"
	for kw in ["dry", "stoic", "tactical", "lecturer", "enigmatic", "cold", "calculating", "scholar", "detective", "cynical", "aloof", "archivist", "inquisitor", "spy"]:
		if text_blob.find(kw) != -1:
			return "deadpan"
	for kw in ["gentle", "shy", "absentminded", "dreamy", "kind", "apothecary", "quiet", "soft", "poetic", "timid", "compassion", "cellist", "lullaby", "nun", "orphan"]:
		if text_blob.find(kw) != -1:
			return "gentle"

	match role:
		"strategist", "specialist", "mage":
			return "deadpan"
		"striker", "artisan":
			return "boisterous"
		"healer", "support":
			return "gentle"
		_:
			return "heroic"


func _theater_variant_badge(variant: String) -> String:
	match variant:
		"heroic": return "⚔ HEROIC"
		"deadpan": return "☾ DEADPAN"
		"boisterous": return "☀ BOISTEROUS"
		"gentle": return "✦ GENTLE"
		_: return variant.to_upper()


func _theater_variant_color(variant: String) -> Color:
	match variant:
		"heroic": return Color(0.98, 0.80, 0.34, 1.0)
		"deadpan": return Color(0.56, 0.84, 0.98, 1.0)
		"boisterous": return Color(1.0, 0.48, 0.32, 1.0)
		"gentle": return Color(0.68, 0.94, 0.76, 1.0)
		_: return UITheme.TEXT_GOLD


func _theater_genre_color(genre: String) -> Color:
	var g: String = genre.to_lower()
	if g.find("romantic") != -1:
		return Color(0.98, 0.56, 0.72, 1.0)
	if g.find("war") != -1 or g.find("heroic") != -1:
		return Color(0.98, 0.66, 0.30, 1.0)
	if g.find("comedy") != -1 or g.find("slapstick") != -1:
		return Color(0.50, 0.92, 0.62, 1.0)
	return Color(0.76, 0.66, 1.0, 1.0)


func _get_theater_recruited_star_ids() -> Array[String]:
	var out: Array[String] = []
	for s_v in DataRegistry.stars_ordered:
		if typeof(s_v) != TYPE_DICTIONARY:
			continue
		var s: Dictionary = s_v as Dictionary
		var sid: String = str(s.get("id", ""))
		if sid != "" and GameState.recruited_stars.has(sid):
			out.append(sid)
	if out.is_empty():
		for sid_v in GameState.recruited_stars.keys():
			out.append(str(sid_v))
	if out.is_empty():
		out.append("kaelen")
	return out


func _find_play_role(play: Dictionary, role_id: String) -> Dictionary:
	var roles_v: Variant = play.get("roles", [])
	if typeof(roles_v) == TYPE_ARRAY:
		for r_v in (roles_v as Array):
			if typeof(r_v) == TYPE_DICTIONARY:
				var rd: Dictionary = r_v as Dictionary
				if str(rd.get("role_id", "")) == role_id:
					return rd
	return {}


func _is_ideal_role_fit(role_def: Dictionary, star_id: String) -> bool:
	var sdef: Dictionary = DataRegistry.stars.get(star_id, {})
	var star_role: String = str(sdef.get("role", "")).to_lower()
	var ideals_v: Variant = role_def.get("ideal_roles", [])
	if typeof(ideals_v) == TYPE_ARRAY:
		for ir_v in (ideals_v as Array):
			if str(ir_v).to_lower() == star_role:
				return true
	return false


func _ensure_default_cast_for_play(play: Dictionary) -> void:
	var recruited: Array[String] = _get_theater_recruited_star_ids()
	if recruited.is_empty():
		return
	var roles_v: Variant = play.get("roles", [])
	if typeof(roles_v) != TYPE_ARRAY:
		return
	var roles: Array = roles_v as Array
	var used: Dictionary = {}
	for r_v in roles:
		if typeof(r_v) != TYPE_DICTIONARY:
			continue
		var rd: Dictionary = r_v as Dictionary
		var rid: String = str(rd.get("role_id", ""))
		var existing: String = str(_theater_cast.get(rid, ""))
		if existing != "" and GameState.recruited_stars.has(existing):
			used[existing] = true
		else:
			_theater_cast.erase(rid)

	var cursor: int = 0
	for r_v in roles:
		if typeof(r_v) != TYPE_DICTIONARY:
			continue
		var rd: Dictionary = r_v as Dictionary
		var rid: String = str(rd.get("role_id", ""))
		if _theater_cast.has(rid):
			continue
		var chosen: String = ""
		for sid in recruited:
			if not used.has(sid):
				chosen = sid
				break
		if chosen == "":
			chosen = recruited[cursor % recruited.size()]
		_theater_cast[rid] = chosen
		used[chosen] = true
		cursor += 1


func generate_random_dream_cast(play: Dictionary) -> Dictionary:
	var recruited: Array[String] = _get_theater_recruited_star_ids()
	var pool: Array[String] = recruited.duplicate()
	pool.shuffle()
	var cast_out: Dictionary = {}
	var roles_v: Variant = play.get("roles", [])
	if typeof(roles_v) != TYPE_ARRAY or pool.is_empty():
		return cast_out
	var roles: Array = roles_v as Array
	for idx in range(roles.size()):
		if typeof(roles[idx]) != TYPE_DICTIONARY:
			continue
		var rd: Dictionary = roles[idx] as Dictionary
		var rid: String = str(rd.get("role_id", ""))
		cast_out[rid] = pool[idx % pool.size()]
	return cast_out


func resolve_theater_line(beat: Dictionary, star_id: String, play: Dictionary = {}) -> Dictionary:
	var sdef: Dictionary = DataRegistry.stars.get(star_id, {})
	var actor_name: String = str(sdef.get("name", star_id.capitalize()))
	var variant: String = get_actor_delivery_variant(star_id)
	var variants_v: Variant = beat.get("variants", {})
	var raw_text: String = ""
	if typeof(variants_v) == TYPE_DICTIONARY:
		var vdict: Dictionary = variants_v as Dictionary
		raw_text = str(vdict.get(variant, vdict.get("heroic", "")))
	var formatted: String = raw_text.replace("{ACTOR}", actor_name)

	var role_id: String = str(beat.get("role_id", ""))
	var role_def: Dictionary = _find_play_role(play, role_id)
	var ideal_fit: bool = _is_ideal_role_fit(role_def, star_id) if not role_def.is_empty() else true
	var genre_low: String = str(play.get("genre", "")).to_lower()

	var reaction_type: String = "applause"
	if genre_low.find("comedy") != -1 or genre_low.find("slapstick") != -1:
		if variant in ["boisterous", "deadpan"] or not ideal_fit:
			reaction_type = "laughter"
		elif variant == "gentle":
			reaction_type = "applause"
		else:
			reaction_type = "laughter"
	elif genre_low.find("romantic") != -1 or genre_low.find("tragedy") != -1 or genre_low.find("mythic") != -1:
		if variant == "gentle":
			reaction_type = "tears"
		elif variant in ["boisterous", "deadpan"]:
			reaction_type = "laughter"
		else:
			reaction_type = "applause" if ideal_fit else "tears"
	else:
		if variant == "heroic":
			reaction_type = "applause"
		elif variant in ["boisterous", "deadpan"]:
			reaction_type = "laughter"
		else:
			reaction_type = "tears"

	var reaction_label: String = "★ Applause"
	var reaction_note: String = ""
	match reaction_type:
		"laughter":
			reaction_label = "✦ Roars of Laughter"
			if variant == "deadpan":
				reaction_note = "The gallery loses it at %s's razor-dry timing — even Elena hides a grin!" % actor_name
			elif variant == "boisterous":
				reaction_note = "%s's booming improvisation shakes the lantern rafters — the mercenaries pound the benches!" % actor_name
			else:
				reaction_note = "Unexpected comedic gold from %s! The Fortress hall erupts into delighted laughter!" % actor_name
		"tears":
			reaction_label = "☾ Standing Tears"
			reaction_note = "Orpheus draws a single trembling cello note as %s's heartfelt delivery leaves the front row wiping tears." % actor_name
		_:
			reaction_label = "★ Applause"
			reaction_note = "A wave of crisp applause rolls across Fortress Alabaster — %s commands the spotlight!" % actor_name

	return {
		"star_id": star_id,
		"actor_name": actor_name,
		"role_id": role_id,
		"role_name": str(role_def.get("role_name", role_id)),
		"variant": variant,
		"ideal_fit": ideal_fit,
		"text": formatted,
		"reaction_type": reaction_type,
		"reaction_label": reaction_label,
		"reaction_note": reaction_note,
	}


func evaluate_theater_performance(play: Dictionary, cast_map: Dictionary) -> Dictionary:
	var pid: String = str(play.get("id", ""))
	var roles_v: Variant = play.get("roles", [])
	var roles: Array = roles_v as Array if typeof(roles_v) == TYPE_ARRAY else []

	var affinity_pts: int = 0
	var ideal_matches: int = 0
	var wildcard_cnt: int = 0
	var distinct_variants: Dictionary = {}
	var distinct_actors: Dictionary = {}
	var total_level: int = 0
	var total_affinity: int = 0
	var bonded_stars: int = 0
	var cast_count: int = 0

	for r_v in roles:
		if typeof(r_v) != TYPE_DICTIONARY:
			continue
		var rd: Dictionary = r_v as Dictionary
		var rid: String = str(rd.get("role_id", ""))
		var sid: String = str(cast_map.get(rid, "kaelen"))
		if sid == "":
			sid = "kaelen"
		cast_count += 1
		distinct_actors[sid] = true

		var variant: String = get_actor_delivery_variant(sid)
		distinct_variants[variant] = true

		if _is_ideal_role_fit(rd, sid):
			affinity_pts += 10
			ideal_matches += 1
		else:
			affinity_pts += 4
			wildcard_cnt += 1

		GameState._ensure_roster_entry(sid)
		var st: Dictionary = GameState.roster_state.get(sid, {})
		total_level += int(st.get("level", 1))
		total_affinity += int(st.get("affinity", 50))
		if GameState.get_bond_bonus(sid) > 0.0:
			bonded_stars += 1

	affinity_pts = clampi(affinity_pts, 0, 40)

	# Comedic contrast & ensemble variety (0..25 pts)
	var var_cnt: int = distinct_variants.size()
	var variety_pts: int = 6
	if var_cnt >= 4:
		variety_pts = 21
	elif var_cnt == 3:
		variety_pts = 17
	elif var_cnt == 2:
		variety_pts = 12
	var contrast_pts: int = 4 if (wildcard_cnt >= 1 and ideal_matches >= 1) else (3 if wildcard_cnt >= 2 else 1)
	var ensemble_pts: int = clampi(variety_pts + contrast_pts, 0, 25)

	# Star level & bond charisma (0..25 pts)
	var avg_lv: float = float(total_level) / float(maxi(1, cast_count))
	var avg_aff: float = float(total_affinity) / float(maxi(1, cast_count))
	var lv_pts: int = clampi(int(round(avg_lv * 0.30)) + 4, 4, 15)
	var bond_pts: int = clampi(int(round((avg_aff - 40.0) / 10.0)) + bonded_stars * 3, 2, 10)
	var charisma_pts: int = clampi(lv_pts + bond_pts, 0, 25)

	# Directors' polish & unique ensemble (0..10 pts)
	var unique_pts: int = 4 if distinct_actors.size() >= 4 else (2 if distinct_actors.size() >= 2 else 1)
	var dir_pts: int = 0
	if GameState.recruited_stars.has("lysandre_bard"):
		dir_pts += 3
	if GameState.recruited_stars.has("orpheus_cello"):
		dir_pts += 3
	var polish_pts: int = clampi(unique_pts + dir_pts, 0, 10)

	var score: int = clampi(affinity_pts + ensemble_pts + charisma_pts + polish_pts, 0, 100)

	# Tally audience reactions across all 8 beats
	var applause_cnt: int = 0
	var laughter_cnt: int = 0
	var tears_cnt: int = 0
	var beats_v: Variant = play.get("script_beats", [])
	var resolved_beats: Array[Dictionary] = []
	if typeof(beats_v) == TYPE_ARRAY:
		for b_v in (beats_v as Array):
			if typeof(b_v) != TYPE_DICTIONARY:
				continue
			var bd: Dictionary = b_v as Dictionary
			var b_rid: String = str(bd.get("role_id", ""))
			var b_sid: String = str(cast_map.get(b_rid, "kaelen"))
			var line_res: Dictionary = resolve_theater_line(bd, b_sid, play)
			resolved_beats.append(line_res)
			var rtype: String = str(line_res.get("reaction_type", "applause"))
			match rtype:
				"laughter": laughter_cnt += 1
				"tears": tears_cnt += 1
				_: applause_cnt += 1

	var headline: String = "DELIGHTFULLY CHAOTIC!"
	var critic_quote: String = "Lysandre declares: 'Nobody followed the stage blocking, yet the rafters are still shaking with cheers!'"
	if score >= 95:
		headline = "IMMORTAL MASTERPIECE!"
		critic_quote = "Lysandre weeps gold-dusted tears while Orpheus plays a triple encore — Orenthia will speak of tonight for a century!"
	elif score >= 85:
		headline = "STANDING OVATION!"
		critic_quote = "The entire Fortress Alabaster garrison leaps to its feet, tossing garlands and Potch onto the apron!"
	elif score >= 70:
		headline = "CROWD-PLEASING HIT!"
		critic_quote = "Brilliant chemistry and unforgettable comic beats — tickets for tomorrow's matinee already sold out!"
	elif score < 50:
		headline = "SO BAD IT'S LEGENDARY!"
		critic_quote = "Three props collapsed and someone read the wrong act, yet the tavern crowd demands an encore anyway!"

	var base_potch: int = int(play.get("ticket_base_potch", 600))
	var first_premiere: bool = not GameState.has_flag("flag_theater_cleared_" + pid)
	var premiere_bonus: int = 250 if first_premiere else 0
	var payout: int = int(round(float(base_potch) * (0.55 + float(score) / 100.0))) + premiere_bonus
	var prev_best: int = get_theater_best_score(pid)

	return {
		"play_id": pid,
		"title": str(play.get("title", pid)),
		"score": score,
		"prev_best": prev_best,
		"is_new_record": score > prev_best,
		"first_premiere": first_premiere,
		"premiere_bonus": premiere_bonus,
		"payout": payout,
		"headline": headline,
		"critic_quote": critic_quote,
		"breakdown": {
			"affinity": affinity_pts,
			"ideal_matches": ideal_matches,
			"wildcard_cnt": wildcard_cnt,
			"ensemble": ensemble_pts,
			"distinct_variants": var_cnt,
			"charisma": charisma_pts,
			"bonded_stars": bonded_stars,
			"polish": polish_pts,
		},
		"reactions": {
			"applause": applause_cnt,
			"laughter": laughter_cnt,
			"tears": tears_cnt,
		},
		"resolved_beats": resolved_beats,
		"cast": cast_map.duplicate(true),
	}


func complete_theater_performance(play: Dictionary, cast_map: Dictionary) -> Dictionary:
	var result: Dictionary = evaluate_theater_performance(play, cast_map)
	var pid: String = str(result.get("play_id", ""))
	var score: int = int(result.get("score", 0))
	var payout: int = int(result.get("payout", 0))
	var prev_best: int = int(result.get("prev_best", 0))
	var new_best: int = maxi(prev_best, score)

	if payout > 0:
		GameState.add_potch(payout)
	if pid != "":
		GameState.set_flag("flag_theater_cleared_" + pid, true)
		GameState.set_flag("theater_best_" + pid, new_best)
	result["best_score"] = new_best
	return result


func _open_theater(mode: String = "lobby") -> void:
	_theater_mode = mode
	_clear()
	_set_header_emblem("theater")
	var plays: Array[Dictionary] = get_theater_plays()
	var staged_cnt: int = count_staged_theater_plays()
	var total_plays: int = maxi(4, plays.size())
	_title.text = "✦ Fortress Alabaster Theater  •  Plays Staged: %d / %d  •  %d Potch" % [staged_cnt, total_plays, GameState.potch]

	if _theater_mode == "casting":
		var play: Dictionary = get_theater_play(_theater_play_id)
		if play.is_empty() and not plays.is_empty():
			play = plays[0]
			_theater_play_id = str(play.get("id", ""))
		if not play.is_empty():
			_render_theater_casting(play)
			return
	elif _theater_mode == "performance":
		var play: Dictionary = get_theater_play(_theater_play_id)
		if not play.is_empty():
			_render_theater_performance(play)
			return
	elif _theater_mode == "review":
		var play: Dictionary = get_theater_play(_theater_play_id)
		if not play.is_empty():
			_render_theater_review(play)
			return

	_render_theater_lobby()


func _render_theater_lobby() -> void:
	var plays: Array[Dictionary] = get_theater_plays()
	var staged_cnt: int = count_staged_theater_plays()
	var total_plays: int = maxi(4, plays.size())
	var has_lysandre: bool = GameState.recruited_stars.has("lysandre_bard")
	var has_orpheus: bool = GameState.recruited_stars.has("orpheus_cello")

	# Velvet Curtain Header Banner hosted by Lysandre Lute & Orpheus Strings
	var hdr: PanelContainer = PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color(0.24, 0.05, 0.09, 0.98),
		UITheme.BORDER_GOLD,
		8,
		2
	))
	var hdr_hb: HBoxContainer = HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 12)
	hdr.add_child(hdr_hb)

	var lys_frame: PanelContainer = PanelContainer.new()
	lys_frame.custom_minimum_size = Vector2(68, 68)
	lys_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.10, 0.03, 0.06, 0.98), UITheme.BORDER_GOLD, 6, 2))
	var lys_pt: TextureRect = TextureRect.new()
	lys_pt.custom_minimum_size = Vector2(60, 60)
	lys_pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lys_pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lys_pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	lys_pt.texture = DataRegistry.get_portrait_texture("lysandre_bard")
	lys_frame.add_child(lys_pt)
	hdr_hb.add_child(lys_frame)

	var hdr_vb: VBoxContainer = VBoxContainer.new()
	hdr_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_vb.add_theme_constant_override("separation", 4)
	hdr_hb.add_child(hdr_vb)

	var stage_title_hb: HBoxContainer = HBoxContainer.new()
	stage_title_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_title_hb.add_theme_constant_override("separation", 8)
	hdr_vb.add_child(stage_title_hb)
	stage_title_hb.add_child(_make_emblem_icon(str(FACILITY_EMBLEMS["theater"]), 30))
	var stage_title_lbl: Label = UITheme.make_label(
		"✦ Grand Velvet Stage of Fortress Alabaster  •  Plays Staged: %d / %d" % [staged_cnt, total_plays],
		16,
		UITheme.TEXT_GOLD
	)
	stage_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_title_lbl.clip_text = true
	stage_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	stage_title_hb.add_child(stage_title_lbl)
	var dir_desc: Label = UITheme.make_label(
		"Directed by Lysandre Lute & Maestro Orpheus Strings! Cast ANY recruited Star into any role — every hero performs in their own archetype (Heroic, Deadpan, Boisterous, or Gentle)!",
		13,
		UITheme.TEXT_CREAM
	)
	dir_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dir_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr_vb.add_child(dir_desc)

	var lys_tag: String = "✓ Lysandre Lute (+3 Polish)" if has_lysandre else "○ Lysandre Lute (Guest Director)"
	var orp_tag: String = "✓ Orpheus Strings (+3 Polish)" if has_orpheus else "○ Orpheus Strings (Guest Cellist)"
	var troupe_lbl: Label = UITheme.make_label(
		"Directors' Troupe: %s   •   %s   •   Recruited Cast Pool: %d Stars" % [lys_tag, orp_tag, GameState.get_star_count()],
		12,
		Color(0.96, 0.84, 0.62, 0.95)
	)
	troupe_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	troupe_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr_vb.add_child(troupe_lbl)

	var orp_frame: PanelContainer = PanelContainer.new()
	orp_frame.custom_minimum_size = Vector2(68, 68)
	orp_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.10, 0.03, 0.06, 0.98), UITheme.BORDER_GOLD, 6, 2))
	var orp_pt: TextureRect = TextureRect.new()
	orp_pt.custom_minimum_size = Vector2(60, 60)
	orp_pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	orp_pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	orp_pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	orp_pt.texture = DataRegistry.get_portrait_texture("orpheus_cello")
	orp_frame.add_child(orp_pt)
	hdr_hb.add_child(orp_frame)
	_body.add_child(hdr)

	if plays.is_empty():
		_body.add_child(UITheme.make_label("Play scripts are currently being copied backstage.", 15, UITheme.TEXT_MUTED))
		return

	_body.add_child(UITheme.make_label("Season Playbill — Select a Play to Cast & Stage:", 15, UITheme.TEXT_GOLD))

	for play in plays:
		var pid: String = str(play.get("id", ""))
		var ptitle: String = str(play.get("title", pid))
		var pgenre: String = str(play.get("genre", "Drama"))
		var psummary: String = str(play.get("summary", ""))
		var base_potch: int = int(play.get("ticket_base_potch", 600))
		var cleared: bool = GameState.has_flag("flag_theater_cleared_" + pid)
		var best_sc: int = get_theater_best_score(pid)
		var gcol: Color = _theater_genre_color(pgenre)

		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(
			Color(0.16, 0.09, 0.13, 0.96) if cleared else Color(0.11, 0.08, 0.14, 0.96),
			UITheme.BORDER_GOLD if cleared else gcol,
			8,
			2
		))
		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		card.add_child(hb)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		hb.add_child(info)

		var top_row: HBoxContainer = HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 8)
		var t_lbl: Label = UITheme.make_label(ptitle, 17, UITheme.TEXT_GOLD)
		t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_row.add_child(t_lbl)

		var g_pill: PanelContainer = PanelContainer.new()
		var g_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.14, 0.08, 0.14, 0.96), gcol, 4, 1)
		g_sb.content_margin_left = 8
		g_sb.content_margin_right = 8
		g_sb.content_margin_top = 2
		g_sb.content_margin_bottom = 2
		g_pill.add_theme_stylebox_override("panel", g_sb)
		g_pill.add_child(UITheme.make_label(pgenre.to_upper(), 11, gcol))
		top_row.add_child(g_pill)

		var st_pill: PanelContainer = PanelContainer.new()
		var st_col: Color = UITheme.HP_GREEN if cleared else Color(0.96, 0.78, 0.36, 1.0)
		var st_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.08, 0.12, 0.10, 0.96) if cleared else Color(0.18, 0.11, 0.08, 0.96), st_col, 4, 1)
		st_sb.content_margin_left = 8
		st_sb.content_margin_right = 8
		st_sb.content_margin_top = 2
		st_sb.content_margin_bottom = 2
		st_pill.add_theme_stylebox_override("panel", st_sb)
		var st_txt: String = "✓ Best: %d/100" % best_sc if cleared else "★ PREMIERE (+250P)"
		st_pill.add_child(UITheme.make_label(st_txt, 11, st_col))
		top_row.add_child(st_pill)
		info.add_child(top_row)

		var sum_lbl: Label = UITheme.make_label(psummary, 13, UITheme.TEXT_CREAM)
		sum_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(sum_lbl)

		var role_names: Array[String] = []
		var roles_v: Variant = play.get("roles", [])
		if typeof(roles_v) == TYPE_ARRAY:
			for r_v in (roles_v as Array):
				if typeof(r_v) == TYPE_DICTIONARY:
					role_names.append(str((r_v as Dictionary).get("role_name", "")))
		var roles_lbl: Label = UITheme.make_label(
			"4 Cast Roles: %s   •   Base Box Office: %d Potch" % ["  |  ".join(role_names), base_potch],
			12,
			UITheme.TEXT_MUTED
		)
		roles_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		roles_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(roles_lbl)

		var stage_b: Button = Button.new()
		stage_b.text = "✦ Recast & Stage" if cleared else "✦ Cast Play"
		stage_b.custom_minimum_size = Vector2(160, 52)
		UITheme.style_button(stage_b, UITheme.BORDER_GOLD if not cleared else gcol)
		stage_b.add_theme_font_size_override("font_size", 14)
		var cap_pid: String = pid
		stage_b.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_confirm")
			_theater_play_id = cap_pid
			_theater_picking_role = ""
			_theater_cast.clear()
			var picked_play: Dictionary = get_theater_play(cap_pid)
			_ensure_default_cast_for_play(picked_play)
			_open_theater("casting")
		)
		hb.add_child(stage_b)
		_body.add_child(card)


func _render_theater_casting(play: Dictionary) -> void:
	_ensure_default_cast_for_play(play)
	var pid: String = str(play.get("id", ""))
	var ptitle: String = str(play.get("title", pid))
	var pgenre: String = str(play.get("genre", "Drama"))
	var best_sc: int = get_theater_best_score(pid)

	# Top Control Bar
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)

	var back_b: Button = Button.new()
	back_b.text = "← Back to Playbill"
	UITheme.style_button(back_b)
	back_b.add_theme_font_size_override("font_size", 14)
	back_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_theater_picking_role = ""
		_open_theater("lobby")
	)
	top_bar.add_child(back_b)

	var rand_b: Button = Button.new()
	rand_b.text = "✦ Random Dream Cast"
	UITheme.style_button(rand_b, Color(0.86, 0.56, 0.98, 1.0))
	rand_b.add_theme_font_size_override("font_size", 14)
	var cap_play_r: Dictionary = play
	rand_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_dice_roll")
		_theater_cast = generate_random_dream_cast(cap_play_r)
		_theater_picking_role = ""
		_open_theater("casting")
	)
	top_bar.add_child(rand_b)

	var raise_b: Button = Button.new()
	raise_b.text = "▶ Raise the Curtain!"
	raise_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(raise_b, UITheme.BORDER_GOLD)
	raise_b.add_theme_font_size_override("font_size", 16)
	var cap_play_go: Dictionary = play
	raise_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_confirm")
		var bgm_id: String = str(cap_play_go.get("bgm", ""))
		if bgm_id != "":
			AudioManager.play_bgm(bgm_id, 0.45)
		_theater_picking_role = ""
		_theater_beat_idx = 0
		_theater_reactions.clear()
		_theater_last_result.clear()
		_open_theater("performance")
	)
	top_bar.add_child(raise_b)
	_body.add_child(top_bar)

	# Play Banner
	var pcard: PanelContainer = PanelContainer.new()
	pcard.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.20, 0.06, 0.10, 0.96), _theater_genre_color(pgenre), 8, 2))
	var pvb: VBoxContainer = VBoxContainer.new()
	pvb.add_theme_constant_override("separation", 3)
	pcard.add_child(pvb)
	var best_txt: String = ("  •  Best: %d/100" % best_sc) if best_sc > 0 else "  •  Opening Premiere"
	pvb.add_child(UITheme.make_label("Casting Stage: \"%s\"  (%s)%s" % [ptitle, pgenre, best_txt], 17, UITheme.TEXT_GOLD))
	var psum: Label = UITheme.make_label(
		str(play.get("summary", "")) + "  Tip: Match Ideal Roles for high Critics' Affinity, OR mix contrasting archetypes for hilarious Comedic Contrast bonuses!",
		12,
		UITheme.TEXT_CREAM
	)
	psum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pvb.add_child(psum)
	_body.add_child(pcard)

	# 4 Role Casting Cards
	var roles_v: Variant = play.get("roles", [])
	var roles: Array = roles_v as Array if typeof(roles_v) == TYPE_ARRAY else []
	for r_v in roles:
		if typeof(r_v) != TYPE_DICTIONARY:
			continue
		var rd: Dictionary = r_v as Dictionary
		var rid: String = str(rd.get("role_id", ""))
		var rname: String = str(rd.get("role_name", rid))
		var sid: String = str(_theater_cast.get(rid, "kaelen"))
		var sdef: Dictionary = DataRegistry.stars.get(sid, {})
		var actor_name: String = str(sdef.get("name", sid.capitalize()))
		var actor_role: String = str(sdef.get("role", "vanguard")).capitalize()
		var variant: String = get_actor_delivery_variant(sid)
		var vcol: Color = _theater_variant_color(variant)
		var ideal_fit: bool = _is_ideal_role_fit(rd, sid)
		var is_picking: bool = (_theater_picking_role == rid)

		var ideal_strs: Array[String] = []
		var ideals_v: Variant = rd.get("ideal_roles", [])
		if typeof(ideals_v) == TYPE_ARRAY:
			for ir_v in (ideals_v as Array):
				ideal_strs.append(str(ir_v).capitalize())

		var rcard: PanelContainer = PanelContainer.new()
		rcard.add_theme_stylebox_override("panel", UITheme.make_panel_style(
			Color(0.18, 0.12, 0.18, 0.98) if is_picking else Color(0.11, 0.09, 0.15, 0.96),
			UITheme.BORDER_GOLD if is_picking else (UITheme.HP_GREEN if ideal_fit else vcol),
			6,
			2
		))
		var rhb: HBoxContainer = HBoxContainer.new()
		rhb.add_theme_constant_override("separation", 12)
		rcard.add_child(rhb)

		var pt_box: PanelContainer = PanelContainer.new()
		pt_box.custom_minimum_size = Vector2(62, 62)
		pt_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.05, 0.09, 0.96), vcol, 5, 2))
		var pt: TextureRect = TextureRect.new()
		pt.custom_minimum_size = Vector2(54, 54)
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pt.texture = DataRegistry.get_portrait_texture(sid)
		pt_box.add_child(pt)
		rhb.add_child(pt_box)

		var rinfo: VBoxContainer = VBoxContainer.new()
		rinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rinfo.add_theme_constant_override("separation", 3)
		rhb.add_child(rinfo)

		rinfo.add_child(UITheme.make_label("Role: %s" % rname, 15, UITheme.TEXT_GOLD))
		var fit_tag: String = "★ IDEAL ROLE FIT (+10)" if ideal_fit else "◆ WILDCARD CONTRAST!"
		var fit_col: Color = UITheme.HP_GREEN if ideal_fit else Color(0.98, 0.74, 0.44, 1.0)
		rinfo.add_child(UITheme.make_label(
			"Cast: %s (%s)  •  Style: %s  •  %s" % [actor_name, actor_role, _theater_variant_badge(variant), fit_tag],
			13,
			fit_col
		))
		rinfo.add_child(UITheme.make_label(
			"Ideal Archetypes: %s" % ", ".join(ideal_strs),
			11,
			UITheme.TEXT_MUTED
		))

		var pick_b: Button = Button.new()
		pick_b.text = "▲ Close Picker" if is_picking else "Change Actor"
		pick_b.custom_minimum_size = Vector2(142, 44)
		UITheme.style_button(pick_b, UITheme.BORDER_GOLD if is_picking else UITheme.BORDER_CRIMSON)
		pick_b.add_theme_font_size_override("font_size", 13)
		var cap_rid: String = rid
		pick_b.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_cursor")
			_theater_picking_role = "" if _theater_picking_role == cap_rid else cap_rid
			_open_theater("casting")
		)
		rhb.add_child(pick_b)
		_body.add_child(rcard)

		# Inline Star Roster Picker when active for this role
		if is_picking:
			var picker_card: PanelContainer = PanelContainer.new()
			picker_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.08, 0.07, 0.12, 0.98), UITheme.BORDER_GOLD, 6, 1))
			var p_vb: VBoxContainer = VBoxContainer.new()
			p_vb.add_theme_constant_override("separation", 6)
			picker_card.add_child(p_vb)
			var recruited: Array[String] = _get_theater_recruited_star_ids()
			p_vb.add_child(UITheme.make_label(
				"Select ANY Recruited Star for %s (%d Available):" % [rname, recruited.size()],
				13,
				UITheme.TEXT_GOLD
			))
			var pgrid: GridContainer = GridContainer.new()
			pgrid.columns = 3
			pgrid.add_theme_constant_override("h_separation", 6)
			pgrid.add_theme_constant_override("v_separation", 6)
			for cand_id in recruited:
				var cdef: Dictionary = DataRegistry.stars.get(cand_id, {})
				var cname: String = str(cdef.get("name", cand_id.capitalize()))
				var crole: String = str(cdef.get("role", "vanguard")).capitalize()
				var cvar: String = get_actor_delivery_variant(cand_id)
				var cfit: bool = _is_ideal_role_fit(rd, cand_id)
				var is_cur_actor: bool = (cand_id == sid)
				var cb: Button = Button.new()
				cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var fit_icon: String = "★ " if cfit else ""
				cb.text = "%s%s\n%s • %s" % [fit_icon, cname, crole, _theater_variant_badge(cvar)]
				UITheme.style_button(cb, UITheme.BORDER_GOLD if is_cur_actor else (_theater_variant_color(cvar) if cfit else UITheme.BORDER_CRIMSON))
				cb.add_theme_font_size_override("font_size", 12)
				if is_cur_actor:
					cb.add_theme_color_override("font_color", UITheme.TEXT_GOLD)
				var cap_cand: String = cand_id
				var cap_target_rid: String = rid
				cb.pressed.connect(func() -> void:
					AudioManager.play_sfx("sfx_confirm")
					_theater_cast[cap_target_rid] = cap_cand
					_theater_picking_role = ""
					_open_theater("casting")
				)
				pgrid.add_child(cb)
			p_vb.add_child(pgrid)
			_body.add_child(picker_card)


func _theater_pick_partner_id(play: Dictionary, beat_idx: int, speaker_role_id: String) -> String:
	var beats_v: Variant = play.get("script_beats", [])
	if typeof(beats_v) == TYPE_ARRAY:
		var beats: Array = beats_v as Array
		if beat_idx + 1 < beats.size() and typeof(beats[beat_idx + 1]) == TYPE_DICTIONARY:
			var next_rid: String = str((beats[beat_idx + 1] as Dictionary).get("role_id", ""))
			if next_rid != "" and next_rid != speaker_role_id and _theater_cast.has(next_rid):
				return str(_theater_cast[next_rid])
		if beat_idx - 1 >= 0 and typeof(beats[beat_idx - 1]) == TYPE_DICTIONARY:
			var prev_rid: String = str((beats[beat_idx - 1] as Dictionary).get("role_id", ""))
			if prev_rid != "" and prev_rid != speaker_role_id and _theater_cast.has(prev_rid):
				return str(_theater_cast[prev_rid])
	for rid_v in _theater_cast.keys():
		var rid: String = str(rid_v)
		if rid != speaker_role_id:
			return str(_theater_cast[rid])
	return str(_theater_cast.get(speaker_role_id, "kaelen"))


func _theater_build_stage_portrait(star_id: String, role_name: String, variant: String, is_speaking: bool) -> PanelContainer:
	var sdef: Dictionary = DataRegistry.stars.get(star_id, {})
	var actor_name: String = str(sdef.get("name", star_id.capitalize()))
	var vcol: Color = _theater_variant_color(variant)

	var frame: PanelContainer = PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color(0.18, 0.08, 0.12, 0.98) if is_speaking else Color(0.08, 0.05, 0.09, 0.88),
		UITheme.BORDER_GOLD if is_speaking else Color(0.42, 0.24, 0.28, 0.85),
		8,
		3 if is_speaking else 1
	))
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	frame.add_child(hb)

	var pt_wrap: PanelContainer = PanelContainer.new()
	pt_wrap.custom_minimum_size = Vector2(88, 88)
	pt_wrap.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color(0.06, 0.03, 0.06, 0.98),
		UITheme.BORDER_GOLD if is_speaking else Color(0.36, 0.28, 0.36, 0.80),
		6,
		2
	))
	var pt: TextureRect = TextureRect.new()
	pt.custom_minimum_size = Vector2(80, 80)
	pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pt.texture = DataRegistry.get_portrait_texture(star_id)
	pt.modulate = Color(1.0, 1.0, 1.0, 1.0) if is_speaking else Color(0.72, 0.68, 0.76, 0.92)
	pt_wrap.add_child(pt)
	hb.add_child(pt_wrap)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 3)
	hb.add_child(vb)

	var spot_lbl: Label = UITheme.make_label(
		"★ SPOTLIGHT — SPEAKING" if is_speaking else "ON STAGE — LISTENING",
		11,
		UITheme.TEXT_GOLD if is_speaking else UITheme.TEXT_MUTED
	)
	vb.add_child(spot_lbl)
	vb.add_child(UITheme.make_label(actor_name, 16, UITheme.TEXT_GOLD if is_speaking else UITheme.TEXT_CREAM))
	var rlbl: Label = UITheme.make_label("as %s" % role_name, 12, UITheme.TEXT_CREAM if is_speaking else UITheme.TEXT_MUTED)
	rlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(rlbl)
	vb.add_child(UITheme.make_label(_theater_variant_badge(variant), 11, vcol))
	return frame


func _render_theater_performance(play: Dictionary) -> void:
	var beats_v: Variant = play.get("script_beats", [])
	var beats: Array = beats_v as Array if typeof(beats_v) == TYPE_ARRAY else []
	if beats.is_empty():
		_theater_last_result = complete_theater_performance(play, _theater_cast)
		_open_theater("review")
		return

	_theater_beat_idx = clampi(_theater_beat_idx, 0, beats.size() - 1)
	var beat: Dictionary = beats[_theater_beat_idx] as Dictionary
	var speaker_rid: String = str(beat.get("role_id", ""))
	var speaker_sid: String = str(_theater_cast.get(speaker_rid, "kaelen"))
	var line_info: Dictionary = resolve_theater_line(beat, speaker_sid, play)

	# Record this beat's audience reaction once
	if _theater_reactions.size() <= _theater_beat_idx:
		_theater_reactions.append(line_info)

	var app_cnt: int = 0
	var laugh_cnt: int = 0
	var tear_cnt: int = 0
	for rec in _theater_reactions:
		var rtype: String = str(rec.get("reaction_type", "applause"))
		match rtype:
			"laughter": laugh_cnt += 1
			"tears": tear_cnt += 1
			_: app_cnt += 1

	# Crimson Curtain Proscenium Stage Container
	var stage: PanelContainer = PanelContainer.new()
	var stage_sb: StyleBoxFlat = UITheme.make_panel_style(
		Color(0.14, 0.04, 0.07, 0.99),
		Color(0.88, 0.68, 0.28, 1.0),
		10,
		3
	)
	stage_sb.content_margin_left = 18
	stage_sb.content_margin_right = 18
	stage_sb.content_margin_top = 14
	stage_sb.content_margin_bottom = 14
	stage.add_theme_stylebox_override("panel", stage_sb)

	var svb: VBoxContainer = VBoxContainer.new()
	svb.add_theme_constant_override("separation", 10)
	stage.add_child(svb)

	# Velvet Valance Header Strip
	var valance: PanelContainer = PanelContainer.new()
	valance.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.36, 0.05, 0.09, 0.98), UITheme.BORDER_GOLD, 6, 1))
	var vhb: HBoxContainer = HBoxContainer.new()
	vhb.add_theme_constant_override("separation", 10)
	valance.add_child(vhb)
	var play_lbl: Label = UITheme.make_label(
		"✦ \"%s\"  —  Act Beat %d / %d" % [str(play.get("title", "")), _theater_beat_idx + 1, beats.size()],
		16,
		UITheme.TEXT_GOLD
	)
	play_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vhb.add_child(play_lbl)
	vhb.add_child(UITheme.make_label(
		"★ Applause: %d   •   ✦ Laughs: %d   •   ☾ Tears: %d" % [app_cnt, laugh_cnt, tear_cnt],
		14,
		UITheme.TEXT_CREAM
	))
	svb.add_child(valance)

	# Dual Portraits on Stage (Speaker + Partner)
	var partner_sid: String = _theater_pick_partner_id(play, _theater_beat_idx, speaker_rid)
	var partner_rname: String = "Fellow Player"
	var roles_v: Variant = play.get("roles", [])
	if typeof(roles_v) == TYPE_ARRAY:
		for r_v in (roles_v as Array):
			if typeof(r_v) == TYPE_DICTIONARY:
				var rd: Dictionary = r_v as Dictionary
				var rid: String = str(rd.get("role_id", ""))
				if rid != speaker_rid and str(_theater_cast.get(rid, "")) == partner_sid:
					partner_rname = str(rd.get("role_name", rid))
					break

	var dual_row: HBoxContainer = HBoxContainer.new()
	dual_row.add_theme_constant_override("separation", 12)
	var speaker_box: PanelContainer = _theater_build_stage_portrait(
		speaker_sid,
		str(line_info.get("role_name", speaker_rid)),
		str(line_info.get("variant", "heroic")),
		true
	)
	var partner_box: PanelContainer = _theater_build_stage_portrait(
		partner_sid,
		partner_rname,
		get_actor_delivery_variant(partner_sid),
		false
	)
	if _theater_beat_idx % 2 == 0:
		dual_row.add_child(speaker_box)
		dual_row.add_child(partner_box)
	else:
		dual_row.add_child(partner_box)
		dual_row.add_child(speaker_box)
	svb.add_child(dual_row)

	# Script Performance Box (BBCode RichTextLabel)
	var script_box: PanelContainer = PanelContainer.new()
	var script_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.07, 0.05, 0.10, 0.98), UITheme.BORDER_GOLD, 8, 2)
	script_sb.content_margin_left = 16
	script_sb.content_margin_right = 16
	script_sb.content_margin_top = 12
	script_sb.content_margin_bottom = 12
	script_box.add_theme_stylebox_override("panel", script_sb)
	var sc_vb: VBoxContainer = VBoxContainer.new()
	sc_vb.add_theme_constant_override("separation", 6)
	script_box.add_child(sc_vb)

	sc_vb.add_child(UITheme.make_label(
		"%s  (%s)  —  %s Delivery:" % [
			str(line_info.get("role_name", "")),
			str(line_info.get("actor_name", "")),
			_theater_variant_badge(str(line_info.get("variant", "heroic"))),
		],
		14,
		_theater_variant_color(str(line_info.get("variant", "heroic")))
	))

	var rtl: RichTextLabel = RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.scroll_active = false
	rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rtl.add_theme_font_size_override("normal_font_size", 16)
	rtl.add_theme_font_size_override("italics_font_size", 15)
	rtl.add_theme_font_size_override("bold_font_size", 16)
	rtl.add_theme_color_override("default_color", UITheme.TEXT_CREAM)
	rtl.text = str(line_info.get("text", ""))
	sc_vb.add_child(rtl)
	svb.add_child(script_box)

	# Live Fortress Audience Reaction Banner
	var rtype: String = str(line_info.get("reaction_type", "applause"))
	var rcol: Color = Color(0.98, 0.80, 0.34, 1.0)
	if rtype == "laughter":
		rcol = Color(0.46, 0.94, 0.62, 1.0)
	elif rtype == "tears":
		rcol = Color(0.60, 0.84, 1.0, 1.0)
	var react_card: PanelContainer = PanelContainer.new()
	react_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.11, 0.08, 0.14, 0.96), rcol, 6, 1))
	var react_hb: HBoxContainer = HBoxContainer.new()
	react_hb.add_theme_constant_override("separation", 10)
	react_card.add_child(react_hb)
	react_hb.add_child(UITheme.make_label("Audience: " + str(line_info.get("reaction_label", "★ Applause")), 14, rcol))
	var rnote_lbl: Label = UITheme.make_label(str(line_info.get("reaction_note", "")), 13, UITheme.TEXT_CREAM)
	rnote_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rnote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	react_hb.add_child(rnote_lbl)
	svb.add_child(react_card)

	# Performance Controls
	var ctrl_row: HBoxContainer = HBoxContainer.new()
	ctrl_row.add_theme_constant_override("separation", 10)
	var is_last_beat: bool = (_theater_beat_idx >= beats.size() - 1)

	var next_b: Button = Button.new()
	next_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next_b.text = "✦ Final Curtain & Critics' Review →" if is_last_beat else "Next Line (%d / %d) →" % [_theater_beat_idx + 2, beats.size()]
	UITheme.style_button(next_b, UITheme.BORDER_GOLD)
	next_b.add_theme_font_size_override("font_size", 16)
	var cap_play_n: Dictionary = play
	next_b.pressed.connect(func() -> void:
		if is_last_beat:
			AudioManager.play_sfx("sfx_judge_bell")
			AudioManager.play_sfx("sfx_confirm")
			_theater_last_result = complete_theater_performance(cap_play_n, _theater_cast)
			_open_theater("review")
		else:
			AudioManager.play_sfx("sfx_page_turn")
			_theater_beat_idx += 1
			_open_theater("performance")
	)
	ctrl_row.add_child(next_b)

	if not is_last_beat:
		var skip_b: Button = Button.new()
		skip_b.text = "» Curtain Call"
		UITheme.style_button(skip_b, UITheme.BORDER_CRIMSON)
		skip_b.add_theme_font_size_override("font_size", 14)
		var cap_play_s: Dictionary = play
		skip_b.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_confirm")
			_theater_last_result = complete_theater_performance(cap_play_s, _theater_cast)
			_open_theater("review")
		)
		ctrl_row.add_child(skip_b)
	svb.add_child(ctrl_row)

	_body.add_child(stage)


func _render_theater_review(play: Dictionary) -> void:
	var res: Dictionary = _theater_last_result
	if res.is_empty():
		res = evaluate_theater_performance(play, _theater_cast)

	var score: int = int(res.get("score", 0))
	var payout: int = int(res.get("payout", 0))
	var headline: String = str(res.get("headline", "STANDING OVATION!"))
	var quote: String = str(res.get("critic_quote", ""))
	var is_new_rec: bool = bool(res.get("is_new_record", false))
	var first_prem: bool = bool(res.get("first_premiere", false))
	var bd: Dictionary = res.get("breakdown", {}) as Dictionary
	var react: Dictionary = res.get("reactions", {}) as Dictionary

	# Golden Curtain Call Critics' Review Card
	var rev_card: PanelContainer = PanelContainer.new()
	var rev_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.20, 0.06, 0.09, 0.98), UITheme.BORDER_GOLD, 10, 3)
	rev_sb.content_margin_left = 18
	rev_sb.content_margin_right = 18
	rev_sb.content_margin_top = 14
	rev_sb.content_margin_bottom = 14
	rev_card.add_theme_stylebox_override("panel", rev_sb)

	var rvb: VBoxContainer = VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 10)
	rev_card.add_child(rvb)

	var rec_tag: String = "  ★ NEW RECORD!" if is_new_rec else ""
	rvb.add_child(UITheme.make_label(
		"✦ CURTAIN CALL — \"%s\"%s" % [str(play.get("title", "")), rec_tag],
		19,
		UITheme.TEXT_GOLD
	))

	# Score & Box Office Row
	var stat_hb: HBoxContainer = HBoxContainer.new()
	stat_hb.add_theme_constant_override("separation", 14)
	rvb.add_child(stat_hb)

	var score_box: PanelContainer = PanelContainer.new()
	score_box.custom_minimum_size = Vector2(220, 92)
	score_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.11, 0.04, 0.08, 0.98), UITheme.BORDER_GOLD, 8, 2))
	var sc_vb: VBoxContainer = VBoxContainer.new()
	sc_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	var sc_big: Label = UITheme.make_label("%d / 100" % score, 32, UITheme.TEXT_GOLD)
	sc_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sc_vb.add_child(sc_big)
	var sc_sub: Label = UITheme.make_label("CRITICS' SCORE", 12, UITheme.TEXT_CREAM)
	sc_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sc_vb.add_child(sc_sub)
	score_box.add_child(sc_vb)
	stat_hb.add_child(score_box)

	var detail_vb: VBoxContainer = VBoxContainer.new()
	detail_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_vb.add_theme_constant_override("separation", 4)
	stat_hb.add_child(detail_vb)

	detail_vb.add_child(UITheme.make_label("★ %s" % headline, 18, Color(1.0, 0.88, 0.44, 1.0)))
	var q_lbl: Label = UITheme.make_label(quote, 13, UITheme.TEXT_CREAM)
	q_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_vb.add_child(q_lbl)
	var prem_txt: String = "  (Includes +250P Opening Premiere Bonus!)" if first_prem else ""
	detail_vb.add_child(UITheme.make_label(
		"◈ Box Office Payout: +%d Potch%s  •  Treasury: %d Potch" % [payout, prem_txt, GameState.potch],
		14,
		UITheme.HP_GREEN
	))
	detail_vb.add_child(UITheme.make_label(
		"Audience Reactions:  ★ Applause: %d   •   ✦ Roars of Laughter: %d   •   ☾ Standing Tears: %d" % [
			int(react.get("applause", 0)),
			int(react.get("laughter", 0)),
			int(react.get("tears", 0)),
		],
		13,
		Color(0.84, 0.90, 1.0, 1.0)
	))

	# Score Breakdown Card
	var bd_card: PanelContainer = PanelContainer.new()
	bd_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.09, 0.07, 0.13, 0.96), Color(0.56, 0.44, 0.24, 0.95), 6, 1))
	var bd_vb: VBoxContainer = VBoxContainer.new()
	bd_vb.add_theme_constant_override("separation", 3)
	bd_card.add_child(bd_vb)
	bd_vb.add_child(UITheme.make_label("Critics' Scorecard Breakdown:", 13, UITheme.TEXT_GOLD))
	bd_vb.add_child(UITheme.make_label(
		"• Ideal-Role Casting Affinity: %d / 40  (%d Ideal Fits, %d Wildcard Twists)" % [
			int(bd.get("affinity", 0)), int(bd.get("ideal_matches", 0)), int(bd.get("wildcard_cnt", 0))
		],
		12,
		UITheme.TEXT_CREAM
	))
	bd_vb.add_child(UITheme.make_label(
		"• Comedic Contrast & Ensemble Variety: %d / 25  (%d Distinct Delivery Styles)" % [
			int(bd.get("ensemble", 0)), int(bd.get("distinct_variants", 1))
		],
		12,
		UITheme.TEXT_CREAM
	))
	bd_vb.add_child(UITheme.make_label(
		"• Star Level & Bond Charisma: %d / 25  (%d Max-Bonded Stars)" % [
			int(bd.get("charisma", 0)), int(bd.get("bonded_stars", 0))
		],
		12,
		UITheme.TEXT_CREAM
	))
	bd_vb.add_child(UITheme.make_label(
		"• Directors' Polish & Unique Cast: %d / 10" % int(bd.get("polish", 0)),
		12,
		UITheme.TEXT_CREAM
	))
	rvb.add_child(bd_card)

	# Full Cast Credits Strip
	var cast_row: HBoxContainer = HBoxContainer.new()
	cast_row.add_theme_constant_override("separation", 8)
	var roles_v: Variant = play.get("roles", [])
	if typeof(roles_v) == TYPE_ARRAY:
		for r_v in (roles_v as Array):
			if typeof(r_v) != TYPE_DICTIONARY:
				continue
			var rd: Dictionary = r_v as Dictionary
			var rid: String = str(rd.get("role_id", ""))
			var sid: String = str(_theater_cast.get(rid, "kaelen"))
			var sdef: Dictionary = DataRegistry.stars.get(sid, {})
			var cname: String = str(sdef.get("name", sid.capitalize()))
			var cvar: String = get_actor_delivery_variant(sid)
			var mini: PanelContainer = PanelContainer.new()
			mini.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			mini.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.11, 0.08, 0.14, 0.95), _theater_variant_color(cvar), 5, 1))
			var mvb: VBoxContainer = VBoxContainer.new()
			mvb.add_theme_constant_override("separation", 2)
			mini.add_child(mvb)
			var mpt: TextureRect = TextureRect.new()
			mpt.custom_minimum_size = Vector2(44, 44)
			mpt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			mpt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			mpt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			mpt.texture = DataRegistry.get_portrait_texture(sid)
			mvb.add_child(mpt)
			mvb.add_child(UITheme.make_label(cname, 12, UITheme.TEXT_GOLD))
			var mr_lbl: Label = UITheme.make_label(str(rd.get("role_name", rid)), 10, UITheme.TEXT_MUTED)
			mr_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			mvb.add_child(mr_lbl)
			mvb.add_child(UITheme.make_label(_theater_variant_badge(cvar), 10, _theater_variant_color(cvar)))
			cast_row.add_child(mini)
	rvb.add_child(cast_row)

	# Curtain Call Action Buttons
	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)

	var recast_b: Button = Button.new()
	recast_b.text = "✦ Recast & Stage Again"
	recast_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(recast_b, UITheme.BORDER_GOLD)
	recast_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_open_theater("casting")
	)
	btn_row.add_child(recast_b)

	var encore_b: Button = Button.new()
	encore_b.text = "✦ Random Dream Cast Encore"
	encore_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(encore_b, Color(0.86, 0.56, 0.98, 1.0))
	var cap_play_e: Dictionary = play
	encore_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_dice_roll")
		_theater_cast = generate_random_dream_cast(cap_play_e)
		_theater_beat_idx = 0
		_theater_reactions.clear()
		_theater_last_result.clear()
		_open_theater("performance")
	)
	btn_row.add_child(encore_b)

	var lobby_b: Button = Button.new()
	lobby_b.text = "← Playbill (%d / 4 Staged)" % count_staged_theater_plays()
	lobby_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(lobby_b)
	lobby_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_open_theater("lobby")
	)
	btn_row.add_child(lobby_b)
	rvb.add_child(btn_row)

	_body.add_child(rev_card)


# ==============================================================================
# Fortress Alabaster Bounty Board — 12 Elite Regional Monster Hunts
# ==============================================================================

static func get_monster_hunts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item_v in DataRegistry.monster_hunts:
		if typeof(item_v) == TYPE_DICTIONARY:
			out.append(item_v as Dictionary)
	return out


static func is_bounty_cleared(hunt_id: String) -> bool:
	if hunt_id == "":
		return false
	return GameState.has_flag("flag_bounty_cleared_" + hunt_id)


static func is_bounty_claimed(hunt_id: String) -> bool:
	if hunt_id == "":
		return false
	return GameState.has_flag("flag_bounty_claimed_" + hunt_id)


static func is_bounty_unlocked(hunt: Dictionary) -> bool:
	var hid: String = str(hunt.get("id", ""))
	if is_bounty_cleared(hid) or GameState.has_flag("ng_plus_unlocked"):
		return true
	var min_ch: String = str(hunt.get("min_chapter", ""))
	if min_ch == "":
		return true
	var cur_idx: int = _get_chapter_order_index(GameState.current_chapter)
	var req_idx: int = _get_chapter_order_index(min_ch)
	if req_idx >= 0 and cur_idx < req_idx:
		return false
	return true


static func count_cleared_bounties() -> int:
	var cleared: int = 0
	for hunt in get_monster_hunts():
		var hid: String = str(hunt.get("id", ""))
		if is_bounty_cleared(hid):
			cleared += 1
	return cleared


static func count_unclaimed_bounties() -> int:
	var unclaimed: int = 0
	for hunt in get_monster_hunts():
		var hid: String = str(hunt.get("id", ""))
		if is_bounty_cleared(hid) and not is_bounty_claimed(hid):
			unclaimed += 1
	return unclaimed


static func _resolve_bounty_reward_name(reward_item_id: String) -> String:
	if reward_item_id == "":
		return ""
	if DataRegistry.items.has(reward_item_id):
		var it: Dictionary = DataRegistry.items[reward_item_id] as Dictionary
		return str(it.get("name", reward_item_id))
	if DataRegistry.runes.has(reward_item_id):
		var rn: Dictionary = DataRegistry.runes[reward_item_id] as Dictionary
		return str(rn.get("name", reward_item_id))
	return reward_item_id


static func _format_bounty_potch(amount: int) -> String:
	var s: String = str(amount)
	if s.length() <= 3:
		return s
	var parts: Array[String] = []
	var idx: int = s.length()
	while idx > 0:
		var start: int = maxi(0, idx - 3)
		parts.push_front(s.substr(start, idx - start))
		idx = start
	return ",".join(parts)


static func _claim_single_bounty_internal(hunt: Dictionary) -> String:
	var hid: String = str(hunt.get("id", ""))
	if hid == "":
		return ""
	if not is_bounty_cleared(hid) or is_bounty_claimed(hid):
		return ""
	GameState.set_flag("flag_bounty_claimed_" + hid, true)
	var potch_rew: int = int(hunt.get("potch_reward", 0))
	if potch_rew > 0:
		GameState.add_potch(potch_rew)
	var item_id: String = str(hunt.get("reward_item_id", ""))
	if item_id != "":
		GameState.add_item(item_id, 1)
	var rank_str: String = str(hunt.get("rank", "D"))
	var h_title: String = str(hunt.get("title", hid))
	var reward_bits: Array[String] = []
	if potch_rew > 0:
		reward_bits.append("%s Potch" % _format_bounty_potch(potch_rew))
	if item_id != "":
		reward_bits.append(_resolve_bounty_reward_name(item_id))
	var prize_txt: String = " + ".join(reward_bits)
	EventBus.notification_banner.emit("Bounty Reward Claimed!", "[Rank %s] %s • %s" % [rank_str, h_title, prize_txt], "castle")
	return "[Rank %s] %s — Claimed %s!" % [rank_str, h_title, prize_txt]


static func claim_bounty_reward(hunt_id: String) -> String:
	if hunt_id == "":
		return ""
	for hunt in get_monster_hunts():
		if str(hunt.get("id", "")) == hunt_id:
			var note: String = _claim_single_bounty_internal(hunt)
			if note != "":
				AudioManager.play_sfx("sfx_level_up")
			return note
	return ""


static func claim_bounty_rewards() -> Array:
	var newly_claimed: Array = []
	for hunt in get_monster_hunts():
		var note: String = _claim_single_bounty_internal(hunt)
		if note != "":
			newly_claimed.append(note)
	if not newly_claimed.is_empty():
		AudioManager.play_sfx("sfx_level_up")
	return newly_claimed


func _bounty_rank_color(rank_str: String) -> Color:
	match rank_str.to_upper():
		"D": return Color(0.78, 0.58, 0.36, 1.0)
		"C": return Color(0.38, 0.82, 0.54, 1.0)
		"B": return Color(0.42, 0.78, 0.98, 1.0)
		"A": return Color(0.78, 0.54, 0.98, 1.0)
		"S": return Color(1.0, 0.84, 0.30, 1.0)
		"SS": return Color(0.98, 0.34, 0.44, 1.0)
		_: return UITheme.TEXT_GOLD


func _bounty_rank_bg(rank_str: String) -> Color:
	match rank_str.to_upper():
		"D": return Color(0.20, 0.14, 0.08, 0.98)
		"C": return Color(0.09, 0.22, 0.14, 0.98)
		"B": return Color(0.08, 0.18, 0.28, 0.98)
		"A": return Color(0.20, 0.10, 0.28, 0.98)
		"S": return Color(0.26, 0.20, 0.06, 0.98)
		"SS": return Color(0.32, 0.07, 0.12, 0.98)
		_: return Color(0.14, 0.11, 0.18, 0.98)


func _format_bounty_enemy_lineup(enemy_ids: Array) -> String:
	var counts: Dictionary = {}
	var order: Array[String] = []
	for eid_v in enemy_ids:
		var eid: String = str(eid_v)
		if not counts.has(eid):
			counts[eid] = 0
			order.append(eid)
		counts[eid] = int(counts[eid]) + 1
	var parts: Array[String] = []
	for eid in order:
		var cnt: int = int(counts[eid])
		var edef: Dictionary = DataRegistry.enemies.get(eid, {}) as Dictionary
		var ename: String = str(edef.get("name", eid))
		var elv: int = int(edef.get("level", 0))
		var prefix: String = "%d× " % cnt if cnt > 1 else ""
		if elv > 0:
			parts.append("%s%s (Lv.%d)" % [prefix, ename, elv])
		else:
			parts.append("%s%s" % [prefix, ename])
	return "  +  ".join(parts)


func _build_bounty_board_quick_card() -> PanelContainer:
	var total_hunts: int = maxi(12, get_monster_hunts().size())
	var cleared_cnt: int = count_cleared_bounties()
	var unclaimed_cnt: int = count_unclaimed_bounties()

	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color(0.20, 0.11, 0.08, 0.96),
		UITheme.BORDER_GOLD if unclaimed_cnt > 0 else Color(0.92, 0.62, 0.26, 1.0),
		8,
		2
	))
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	card.add_child(hb)

	var pt_frame: PanelContainer = PanelContainer.new()
	pt_frame.custom_minimum_size = Vector2(64, 64)
	pt_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(
		Color(0.10, 0.06, 0.06, 0.98),
		UITheme.BORDER_GOLD,
		6,
		2
	))
	var pt: TextureRect = TextureRect.new()
	pt.custom_minimum_size = Vector2(56, 56)
	pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pt.texture = DataRegistry.get_portrait_texture("garrick")
	pt_frame.add_child(pt)
	hb.add_child(pt_frame)

	var info_vb: VBoxContainer = VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 3)
	hb.add_child(info_vb)

	var unclaimed_suffix: String = ("  •  ★ %d Reward%s Ready!" % [unclaimed_cnt, "" if unclaimed_cnt == 1 else "s"]) if unclaimed_cnt > 0 else ""
	var bb_title_hb: HBoxContainer = HBoxContainer.new()
	bb_title_hb.add_theme_constant_override("separation", 8)
	info_vb.add_child(bb_title_hb)
	bb_title_hb.add_child(_make_emblem_icon(str(FACILITY_EMBLEMS["bounty_board"]), 26))
	bb_title_hb.add_child(UITheme.make_label(
		"⚔ Fortress Bounty Board (%d/%d)%s" % [cleared_cnt, total_hunts, unclaimed_suffix],
		15,
		UITheme.TEXT_GOLD
	))
	var sub_lbl: Label = UITheme.make_label(
		"Take on 12 escalating regional Elite Monster Hunts (Rank D to Rank SS, Lv.8–58) posted by your Stars for generous Potch, rare Accessories, and high-tier Runes!",
		12,
		UITheme.TEXT_CREAM
	)
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_vb.add_child(sub_lbl)

	var open_b: Button = Button.new()
	open_b.text = "★ Claim Bounties" if unclaimed_cnt > 0 else "⚔ Bounty Board"
	open_b.custom_minimum_size = Vector2(168, 46)
	UITheme.style_button(open_b, UITheme.BORDER_GOLD)
	open_b.add_theme_font_size_override("font_size", 15)
	open_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_bounty_feedback.clear()
		_open_bounty_board()
	)
	hb.add_child(open_b)
	return card


func _open_bounty_board() -> void:
	_clear()
	_set_header_emblem("bounty_board")
	var hunts: Array[Dictionary] = get_monster_hunts()
	var total_hunts: int = hunts.size()
	var cleared_cnt: int = count_cleared_bounties()
	var unclaimed_cnt: int = count_unclaimed_bounties()
	var avg_lv: int = _get_active_party_avg_level()

	_title.text = "⚔ Fortress Bounty Board (%d/%d)  •  %s Potch" % [cleared_cnt, total_hunts, _format_bounty_potch(GameState.potch)]

	# Recently Claimed Reward Feedback Banner
	if not _bounty_feedback.is_empty():
		var fb_card: PanelContainer = PanelContainer.new()
		fb_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.20, 0.15, 0.05, 0.98), UITheme.BORDER_GOLD, 6, 2))
		var fb_vb: VBoxContainer = VBoxContainer.new()
		fb_vb.add_theme_constant_override("separation", 4)
		fb_card.add_child(fb_vb)
		fb_vb.add_child(UITheme.make_label("★ BOUNTY REWARD PURSE AWARDED!", 15, UITheme.TEXT_GOLD))
		for note in _bounty_feedback:
			fb_vb.add_child(UITheme.make_label("  ✓ " + note, 13, UITheme.HP_GREEN))
		_body.add_child(fb_card)

	# Unclaimed Bounty Rewards Action Banner
	if unclaimed_cnt > 0:
		var claim_card: PanelContainer = PanelContainer.new()
		claim_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.24, 0.16, 0.06, 0.98), UITheme.BORDER_GOLD, 6, 2))
		var claim_hb: HBoxContainer = HBoxContainer.new()
		claim_hb.add_theme_constant_override("separation", 12)
		claim_card.add_child(claim_hb)
		var claim_lbl: Label = UITheme.make_label(
			"★ %d Cleared Bounty Contract%s Ready for Payout!" % [unclaimed_cnt, "" if unclaimed_cnt == 1 else "s"],
			15,
			UITheme.TEXT_GOLD
		)
		claim_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		claim_hb.add_child(claim_lbl)
		var claim_all_b: Button = Button.new()
		claim_all_b.text = "★ Claim All Bounty Rewards (%d)" % unclaimed_cnt
		UITheme.style_button(claim_all_b, UITheme.BORDER_GOLD)
		claim_all_b.pressed.connect(func() -> void:
			var notes: Array = claim_bounty_rewards()
			_bounty_feedback.clear()
			for n_v in notes:
				_bounty_feedback.append(str(n_v))
			_open_bounty_board()
		)
		claim_hb.add_child(claim_all_b)
		_body.add_child(claim_card)

	# Header Overview Card with Rank Crest Progress Strip
	var head_card: PanelContainer = PanelContainer.new()
	head_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.13, 0.09, 0.14, 0.96), UITheme.BORDER_GOLD, 6, 2))
	var head_hb: HBoxContainer = HBoxContainer.new()
	head_hb.add_theme_constant_override("separation", 12)
	head_card.add_child(head_hb)

	var board_pt: TextureRect = TextureRect.new()
	board_pt.custom_minimum_size = Vector2(64, 64)
	board_pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	board_pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	board_pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	board_pt.texture = DataRegistry.get_portrait_texture("garrick")
	head_hb.add_child(board_pt)

	var head_vb: VBoxContainer = VBoxContainer.new()
	head_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_vb.add_theme_constant_override("separation", 4)
	head_hb.add_child(head_vb)

	var head_title_hb: HBoxContainer = HBoxContainer.new()
	head_title_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_title_hb.add_theme_constant_override("separation", 8)
	head_vb.add_child(head_title_hb)
	head_title_hb.add_child(_make_emblem_icon(str(FACILITY_EMBLEMS["bounty_board"]), 28))
	var bounty_banner_lbl: Label = UITheme.make_label(
		"Fortress Alabaster Elite Monster Hunts  •  Cleared: %d / %d  •  Active Party Avg Lv.%d" % [cleared_cnt, total_hunts, avg_lv],
		15,
		UITheme.TEXT_GOLD
	)
	bounty_banner_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bounty_banner_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head_title_hb.add_child(bounty_banner_lbl)
	var intro_lbl: Label = UITheme.make_label(
		"Regional bounties posted by Garrick Thorne, Brennan Oakhart, Talia Wren, Vesper Vane, Isolde Frost, Fenris Ashenpaw, and Nyx Veil. Hunt targets directly from the board and claim first-clear Potch & rare gear!",
		12,
		UITheme.TEXT_CREAM
	)
	intro_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head_vb.add_child(intro_lbl)

	# Rank Progression Pills (D / C / B / A / S / SS)
	var rank_row: HBoxContainer = HBoxContainer.new()
	rank_row.add_theme_constant_override("separation", 6)
	for rk in ["D", "C", "B", "A", "S", "SS"]:
		var rk_total: int = 0
		var rk_done: int = 0
		for h in hunts:
			if str(h.get("rank", "")).to_upper() == rk:
				rk_total += 1
				if is_bounty_cleared(str(h.get("id", ""))):
					rk_done += 1
		var rk_col: Color = _bounty_rank_color(rk)
		var rk_full: bool = rk_total > 0 and rk_done >= rk_total
		var pill: PanelContainer = PanelContainer.new()
		var psb: StyleBoxFlat = UITheme.make_panel_style(
			_bounty_rank_bg(rk) if rk_done > 0 else Color(0.08, 0.07, 0.11, 0.88),
			rk_col if rk_done > 0 else Color(0.32, 0.30, 0.38, 0.80),
			4,
			2 if rk_full else 1
		)
		psb.content_margin_left = 8
		psb.content_margin_right = 8
		psb.content_margin_top = 3
		psb.content_margin_bottom = 3
		pill.add_theme_stylebox_override("panel", psb)
		var mark: String = " ✓" if rk_full else ""
		pill.add_child(UITheme.make_label("Rank %s: %d/%d%s" % [rk, rk_done, rk_total, mark], 11, rk_col if rk_done > 0 else UITheme.TEXT_MUTED))
		rank_row.add_child(pill)
	head_vb.add_child(rank_row)

	var arena_btn: Button = Button.new()
	arena_btn.text = "← Training Arena"
	UITheme.style_button(arena_btn)
	arena_btn.pressed.connect(_open_arena)
	head_hb.add_child(arena_btn)
	_body.add_child(head_card)
	_body.add_child(_build_crafting_quick_card("armory"))

	# Filter Tabs
	var filter_row: HBoxContainer = HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 6)
	var avail_cnt: int = 0
	for h in hunts:
		if is_bounty_unlocked(h) and not is_bounty_cleared(str(h.get("id", ""))):
			avail_cnt += 1
	var filter_defs: Array[Dictionary] = [
		{"id": "all", "label": "All Contracts (%d)" % total_hunts},
		{"id": "available", "label": "Active / Open (%d)" % avail_cnt},
		{"id": "unclaimed", "label": "Unclaimed (%d)" % unclaimed_cnt},
		{"id": "cleared", "label": "Cleared (%d)" % cleared_cnt},
	]
	for fd in filter_defs:
		var fid: String = str(fd.get("id", "all"))
		var fb: Button = Button.new()
		fb.text = str(fd.get("label", fid))
		var is_sel: bool = (_bounty_filter == fid)
		UITheme.style_button(fb, UITheme.BORDER_GOLD if is_sel else Color(0.40, 0.36, 0.48, 0.90))
		fb.add_theme_font_size_override("font_size", 12)
		var cap_fid: String = fid
		fb.pressed.connect(func() -> void:
			_bounty_filter = cap_fid
			_open_bounty_board()
		)
		filter_row.add_child(fb)
	_body.add_child(filter_row)

	# Render Contract Cards
	var shown_count: int = 0
	for hunt in hunts:
		var hid: String = str(hunt.get("id", ""))
		var h_cleared: bool = is_bounty_cleared(hid)
		var h_claimed: bool = is_bounty_claimed(hid)
		var h_unlocked: bool = is_bounty_unlocked(hunt)

		if _bounty_filter == "available" and (not h_unlocked or h_cleared):
			continue
		if _bounty_filter == "unclaimed" and (not h_cleared or h_claimed):
			continue
		if _bounty_filter == "cleared" and not h_cleared:
			continue
		shown_count += 1

		var rank_str: String = str(hunt.get("rank", "D")).to_upper()
		var rank_col: Color = _bounty_rank_color(rank_str)
		var rank_bg: Color = _bounty_rank_bg(rank_str)
		var h_title: String = str(hunt.get("title", hid))
		var poster_id: String = str(hunt.get("poster_star_id", "garrick"))
		var poster_name: String = str(hunt.get("poster_name", "Garrick Thorne"))
		var region_name: String = str(hunt.get("region", "Silver-Weir Basin"))
		var map_id: String = str(hunt.get("map_id", ""))
		var map_meta: Dictionary = DataRegistry.maps.get(map_id, {}) as Dictionary
		var map_name: String = str(map_meta.get("name", map_id))
		var rec_lv: int = int(hunt.get("recommended_level", 10))
		var min_ch: String = str(hunt.get("min_chapter", ""))
		var ch_meta: Dictionary = DataRegistry.chapters.get(min_ch, {}) as Dictionary
		var req_ch_num: int = int(ch_meta.get("chapter_number", 0))
		var req_ch_title: String = str(ch_meta.get("title", min_ch))
		var enemies_v: Variant = hunt.get("enemies", [])
		var enemy_list: Array = enemies_v as Array if typeof(enemies_v) == TYPE_ARRAY else []
		var potch_rew: int = int(hunt.get("potch_reward", 0))
		var reward_item_id: String = str(hunt.get("reward_item_id", ""))
		var reward_item_name: String = _resolve_bounty_reward_name(reward_item_id)
		var briefing_txt: String = str(hunt.get("briefing", ""))
		var victory_txt: String = str(hunt.get("victory_note", ""))
		var cap_bg: String = str(hunt.get("backdrop", "bg_meadow_border"))
		var cap_bgm: String = str(hunt.get("bgm", "bgm_battle_boss"))

		var card: PanelContainer = PanelContainer.new()
		var card_bg: Color = Color(0.16, 0.13, 0.09, 0.96) if h_cleared else (Color(0.10, 0.08, 0.14, 0.96) if h_unlocked else Color(0.07, 0.06, 0.10, 0.88))
		var card_border: Color = UITheme.BORDER_GOLD if (h_cleared and not h_claimed) else (rank_col if h_unlocked else Color(0.34, 0.32, 0.40, 0.85))
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(card_bg, card_border, 6, 2))
		var card_hb: HBoxContainer = HBoxContainer.new()
		card_hb.add_theme_constant_override("separation", 12)
		card.add_child(card_hb)

		# Left Column: Rank Crest + Poster Portrait
		var left_vb: VBoxContainer = VBoxContainer.new()
		left_vb.add_theme_constant_override("separation", 6)
		left_vb.custom_minimum_size = Vector2(82, 0)
		card_hb.add_child(left_vb)

		var crest_box: PanelContainer = PanelContainer.new()
		crest_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(rank_bg, rank_col, 6, 2))
		var crest_vb: VBoxContainer = VBoxContainer.new()
		crest_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		crest_vb.add_theme_constant_override("separation", 0)
		var rk_lbl: Label = UITheme.make_label("RANK %s" % rank_str, 13, rank_col)
		rk_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		crest_vb.add_child(rk_lbl)
		var st_lbl: Label = UITheme.make_label(
			"✓ CLEARED" if h_cleared else ("ACTIVE" if h_unlocked else "LOCKED"),
			11,
			UITheme.HP_GREEN if h_cleared else (rank_col if h_unlocked else UITheme.TEXT_MUTED)
		)
		st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		crest_vb.add_child(st_lbl)
		crest_box.add_child(crest_vb)
		left_vb.add_child(crest_box)

		var pt_frame: PanelContainer = PanelContainer.new()
		pt_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.05, 0.09, 0.96), rank_col, 5, 1))
		pt_frame.custom_minimum_size = Vector2(74, 74)
		var poster_pt: TextureRect = TextureRect.new()
		poster_pt.custom_minimum_size = Vector2(66, 66)
		poster_pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		poster_pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		poster_pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		poster_pt.texture = DataRegistry.get_portrait_texture(poster_id)
		pt_frame.add_child(poster_pt)
		left_vb.add_child(pt_frame)

		var p_name_lbl: Label = UITheme.make_label(poster_name, 11, UITheme.TEXT_CREAM)
		p_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		left_vb.add_child(p_name_lbl)

		# Center Column: Contract Details
		var info_vb: VBoxContainer = VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 4)
		card_hb.add_child(info_vb)

		var title_suffix: String = ""
		if h_cleared and h_claimed:
			title_suffix = "  [✓ CLEARED]"
		elif h_cleared:
			title_suffix = "  [✓ CLEARED • REWARD READY]"
		elif not h_unlocked:
			title_suffix = "  [× Ch.%02d]" % req_ch_num
		info_vb.add_child(UITheme.make_label("%s%s" % [h_title, title_suffix], 16, UITheme.HP_GREEN if h_cleared else (UITheme.TEXT_GOLD if h_unlocked else UITheme.TEXT_MUTED)))

		# Region + Location + Party Level Readiness Badge
		var meta_row: HBoxContainer = HBoxContainer.new()
		meta_row.add_theme_constant_override("separation", 10)
		meta_row.add_child(UITheme.make_label("◈ %s — %s" % [region_name, map_name], 12, Color(0.84, 0.88, 0.96, 1.0)))
		meta_row.add_child(UITheme.make_label("•", 12, UITheme.TEXT_MUTED))
		var lv_advice: String = ""
		var lv_col: Color = UITheme.HP_GREEN
		if avg_lv >= rec_lv:
			lv_advice = "✓ Party Ready (Avg Lv.%d vs Rec Lv.%d)" % [avg_lv, rec_lv]
			lv_col = UITheme.HP_GREEN
		elif avg_lv >= rec_lv - 5:
			lv_advice = "⚠ Challenging (Avg Lv.%d vs Rec Lv.%d)" % [avg_lv, rec_lv]
			lv_col = Color(1.0, 0.80, 0.36, 1.0)
		else:
			lv_advice = "⚠ High Danger (Avg Lv.%d vs Rec Lv.%d)" % [avg_lv, rec_lv]
			lv_col = Color(1.0, 0.46, 0.42, 1.0)
		meta_row.add_child(UITheme.make_label(lv_advice, 12, lv_col))
		info_vb.add_child(meta_row)

		# Briefing Prose (BBCode enabled)
		var brief_rtl: RichTextLabel = RichTextLabel.new()
		brief_rtl.bbcode_enabled = true
		brief_rtl.fit_content = true
		brief_rtl.scroll_active = false
		brief_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		brief_rtl.add_theme_font_size_override("normal_font_size", 13)
		brief_rtl.add_theme_font_size_override("italics_font_size", 13)
		brief_rtl.add_theme_font_size_override("bold_font_size", 13)
		brief_rtl.add_theme_color_override("default_color", UITheme.TEXT_CREAM if h_unlocked else UITheme.TEXT_MUTED)
		brief_rtl.text = briefing_txt
		info_vb.add_child(brief_rtl)

		# Enemy Lineup (resolved via DataRegistry.enemies)
		var lineup_str: String = _format_bounty_enemy_lineup(enemy_list)
		var lineup_lbl: Label = UITheme.make_label("Targets: %s" % lineup_str, 12, Color(1.0, 0.78, 0.66, 1.0))
		lineup_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_vb.add_child(lineup_lbl)

		# First-Clear Reward Preview
		var reward_parts: Array[String] = []
		if potch_rew > 0:
			reward_parts.append("%s Potch" % _format_bounty_potch(potch_rew))
		if reward_item_name != "":
			reward_parts.append(reward_item_name)
		var rew_status: String = "  [✓ CLAIMED]" if h_claimed else ("  [★ UNCLAIMED!]" if h_cleared else "  (First-Clear Reward)")
		var rew_col: Color = UITheme.HP_GREEN if h_claimed else (UITheme.TEXT_GOLD if h_cleared else Color(1.0, 0.90, 0.56, 1.0))
		info_vb.add_child(UITheme.make_label("Bounty: %s%s" % [" + ".join(reward_parts), rew_status], 13, rew_col))

		# Victory Note once cleared
		if h_cleared and victory_txt != "":
			var v_card: PanelContainer = PanelContainer.new()
			var v_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.08, 0.14, 0.10, 0.92), Color(0.36, 0.74, 0.46, 0.85), 4, 1)
			v_sb.content_margin_left = 8
			v_sb.content_margin_right = 8
			v_sb.content_margin_top = 4
			v_sb.content_margin_bottom = 4
			v_card.add_theme_stylebox_override("panel", v_sb)
			var v_rtl: RichTextLabel = RichTextLabel.new()
			v_rtl.bbcode_enabled = true
			v_rtl.fit_content = true
			v_rtl.scroll_active = false
			v_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v_rtl.add_theme_font_size_override("normal_font_size", 12)
			v_rtl.add_theme_font_size_override("italics_font_size", 12)
			v_rtl.add_theme_color_override("default_color", Color(0.84, 0.96, 0.86, 1.0))
			v_rtl.text = victory_txt
			v_card.add_child(v_rtl)
			info_vb.add_child(v_card)

		# Right Column: Action Buttons (Claim Bounty Reward / Hunt Now!)
		var act_vb: VBoxContainer = VBoxContainer.new()
		act_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		act_vb.add_theme_constant_override("separation", 6)
		act_vb.custom_minimum_size = Vector2(168, 0)
		card_hb.add_child(act_vb)

		if h_cleared and not h_claimed:
			var claim_b: Button = Button.new()
			claim_b.text = "★ Claim Bounty Reward"
			claim_b.custom_minimum_size = Vector2(164, 42)
			UITheme.style_button(claim_b, UITheme.BORDER_GOLD)
			claim_b.add_theme_font_size_override("font_size", 13)
			var cap_hid_c: String = hid
			claim_b.pressed.connect(func() -> void:
				var note: String = claim_bounty_reward(cap_hid_c)
				if note != "":
					_bounty_feedback = [note]
				_open_bounty_board()
			)
			act_vb.add_child(claim_b)

		var hunt_b: Button = Button.new()
		hunt_b.custom_minimum_size = Vector2(164, 44)
		hunt_b.clip_text = true
		hunt_b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if not h_unlocked:
			hunt_b.text = "× Ch.%02d: %s" % [req_ch_num, req_ch_title]
			hunt_b.disabled = true
			UITheme.style_button(hunt_b, Color(0.36, 0.34, 0.42, 0.85))
			hunt_b.add_theme_font_size_override("font_size", 11)
		else:
			hunt_b.text = "⚔ Rematch" if h_cleared else "⚔ Hunt Now!"
			UITheme.style_button(hunt_b, rank_col)
			hunt_b.add_theme_font_size_override("font_size", 14)
			var cap_enemies: Array = enemy_list.duplicate()
			var cap_hid: String = hid
			var cap_b_bg: String = cap_bg
			var cap_b_bgm: String = cap_bgm
			hunt_b.pressed.connect(func() -> void:
				_close()
				SceneRouter.goto_battle({
					"enemies": cap_enemies,
					"is_boss": true,
					"victory_flag": "flag_bounty_cleared_" + cap_hid,
					"return_map": GameState.current_map,
					"backdrop": cap_b_bg,
					"bgm": cap_b_bgm,
				})
			)
		act_vb.add_child(hunt_b)

		_body.add_child(card)

	if shown_count == 0:
		_body.add_child(UITheme.make_label("No bounty contracts match this filter yet.", 14, UITheme.TEXT_MUTED))


# ==============================================================================
# FORTRESS WORKSHOP & SYNTHESIS (18 ALCHEMY, ARMORY & RUNE SYNTHESIS RECIPES)
# ==============================================================================

static func get_crafting_recipes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r_v in DataRegistry.crafting_recipes:
		if typeof(r_v) == TYPE_DICTIONARY:
			out.append(r_v as Dictionary)
	return out


static func find_crafting_recipe(recipe_id: String) -> Dictionary:
	if recipe_id == "":
		return {}
	for r in get_crafting_recipes():
		if str(r.get("id", "")) == recipe_id:
			return r
	return {}


static func _aggregate_recipe_ingredients(recipe: Dictionary) -> Dictionary:
	var totals: Dictionary = {}
	var ings_v: Variant = recipe.get("ingredients", [])
	if typeof(ings_v) != TYPE_ARRAY:
		return totals
	var ings: Array = ings_v as Array
	for entry_v in ings:
		if typeof(entry_v) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_v as Dictionary
		var iid: String = str(entry.get("item_id", ""))
		var qty: int = int(entry.get("qty", 0))
		if iid == "" or qty <= 0:
			continue
		totals[iid] = int(totals.get(iid, 0)) + qty
	return totals


static func is_recipe_crafted(recipe_id: String) -> bool:
	if recipe_id == "":
		return false
	return GameState.has_flag("flag_crafted_" + recipe_id)


static func count_crafted_recipes() -> int:
	var cnt: int = 0
	for r in get_crafting_recipes():
		var rid: String = str(r.get("id", ""))
		if rid != "" and GameState.has_flag("flag_crafted_" + rid):
			cnt += 1
	return cnt


static func _resolve_crafting_output_name(output_type: String, output_id: String) -> String:
	if output_type == "rune":
		var rdef_v: Variant = DataRegistry.runes.get(output_id, {})
		if typeof(rdef_v) == TYPE_DICTIONARY:
			return str((rdef_v as Dictionary).get("name", output_id))
		return output_id
	var idef_v: Variant = DataRegistry.items.get(output_id, {})
	if typeof(idef_v) == TYPE_DICTIONARY:
		return str((idef_v as Dictionary).get("name", output_id))
	return output_id


static func can_craft_recipe(recipe: Dictionary) -> bool:
	if recipe.is_empty():
		return false
	var min_tier: int = maxi(0, int(recipe.get("min_castle_tier", 1)))
	if GameState.castle_tier < min_tier:
		return false
	var potch_cost: int = maxi(0, int(recipe.get("potch_cost", 0)))
	if GameState.potch < potch_cost:
		return false
	var out_type: String = str(recipe.get("output_type", "item"))
	var out_id: String = str(recipe.get("output_id", ""))
	if out_id == "":
		return false
	if out_type == "rune":
		if not DataRegistry.runes.has(out_id):
			return false
	elif out_type == "item":
		if not DataRegistry.items.has(out_id):
			return false
	else:
		return false

	var req_ings: Dictionary = _aggregate_recipe_ingredients(recipe)
	for iid_v in req_ings.keys():
		var iid: String = str(iid_v)
		var req_qty: int = int(req_ings[iid])
		if not DataRegistry.items.has(iid):
			return false
		if not GameState.has_item(iid, req_qty):
			return false
	return true


static func execute_craft_recipe(recipe_id: String) -> Dictionary:
	var recipe: Dictionary = find_crafting_recipe(recipe_id)
	if recipe.is_empty():
		return {"ok": false, "reason": "Unknown crafting recipe: %s" % recipe_id}

	var r_name: String = str(recipe.get("name", recipe_id))
	var cat: String = str(recipe.get("category", "apothecary"))
	var min_tier: int = maxi(0, int(recipe.get("min_castle_tier", 1)))
	var potch_cost: int = maxi(0, int(recipe.get("potch_cost", 0)))
	var out_type: String = str(recipe.get("output_type", "item"))
	var out_id: String = str(recipe.get("output_id", ""))
	var out_qty: int = maxi(1, int(recipe.get("output_qty", 1)))

	# Validate every requirement BEFORE mutating any state (strictly atomic!)
	if GameState.castle_tier < min_tier:
		return {
			"ok": false,
			"reason": "Requires Fortress Alabaster Tier %d (Currently Tier %d)." % [min_tier, GameState.castle_tier],
		}
	if GameState.potch < potch_cost:
		return {
			"ok": false,
			"reason": "Need %d Potch (Currently %d Potch)." % [potch_cost, GameState.potch],
		}
	if out_id == "" or (out_type == "rune" and not DataRegistry.runes.has(out_id)) or (out_type != "rune" and not DataRegistry.items.has(out_id)):
		return {"ok": false, "reason": "Invalid recipe output: %s" % out_id}

	var req_ings: Dictionary = _aggregate_recipe_ingredients(recipe)
	var missing_parts: Array[String] = []
	for iid_v in req_ings.keys():
		var iid: String = str(iid_v)
		var req_qty: int = int(req_ings[iid])
		var have_qty: int = int(GameState.inventory.get(iid, 0))
		if have_qty < req_qty:
			var idef_v: Variant = DataRegistry.items.get(iid, {})
			var iname: String = str((idef_v as Dictionary).get("name", iid)) if typeof(idef_v) == TYPE_DICTIONARY else iid
			missing_parts.append("%s (%d/%d)" % [iname, have_qty, req_qty])
	if not missing_parts.is_empty():
		return {
			"ok": false,
			"reason": "Short ingredients: %s." % ", ".join(missing_parts),
		}

	# Commit atomically: deduct Potch + all ingredients, then grant output & flags
	if potch_cost > 0:
		GameState.add_potch(-potch_cost)
	for iid_v in req_ings.keys():
		var iid: String = str(iid_v)
		var req_qty: int = int(req_ings[iid])
		GameState.remove_item(iid, req_qty)

	var out_name: String = _resolve_crafting_output_name(out_type, out_id)
	var toast_msg: String = ""
	if out_type == "rune":
		GameState.add_item(out_id, out_qty)
		GameState.set_flag("flag_rune_owned_" + out_id, true)
		toast_msg = "✦ Synthesized %s! Now ready to attach at Seraphina's Rune Sanctuary." % out_name
	else:
		GameState.add_item(out_id, out_qty)
		toast_msg = "⚔ Crafted %s ×%d! Added to Fortress Convoy." % [out_name, out_qty]

	GameState.set_flag("flag_crafted_" + recipe_id, true)

	match cat:
		"armory":
			AudioManager.play_sfx("sfx_anvil_hammer")
		"rune_synthesis":
			AudioManager.play_sfx("sfx_rune_cast")
		"apothecary":
			AudioManager.play_sfx("sfx_magic_heal")
		_:
			AudioManager.play_sfx("sfx_anvil_hammer")

	return {
		"ok": true,
		"recipe_id": recipe_id,
		"name": r_name,
		"category": cat,
		"output_type": out_type,
		"output_id": out_id,
		"output_name": out_name,
		"output_qty": out_qty,
		"potch_spent": potch_cost,
		"message": toast_msg,
	}


func _crafting_category_label(cat: String) -> String:
	match cat:
		"apothecary": return "APOTHECARY"
		"armory": return "ARMORY"
		"rune_synthesis": return "RUNE SYNTHESIS"
		_: return "WORKSHOP"


func _crafting_category_color(cat: String) -> Color:
	match cat:
		"apothecary": return Color(0.36, 0.86, 0.56, 1.0)
		"armory": return Color(0.96, 0.74, 0.34, 1.0)
		"rune_synthesis": return Color(0.74, 0.54, 0.98, 1.0)
		_: return UITheme.TEXT_GOLD


func _crafting_category_bg(cat: String) -> Color:
	match cat:
		"apothecary": return Color(0.08, 0.20, 0.14, 0.98)
		"armory": return Color(0.22, 0.14, 0.07, 0.98)
		"rune_synthesis": return Color(0.16, 0.09, 0.25, 0.98)
		_: return Color(0.14, 0.11, 0.18, 0.98)


func _format_crafting_output_stats(recipe: Dictionary) -> String:
	var out_type: String = str(recipe.get("output_type", "item"))
	var out_id: String = str(recipe.get("output_id", ""))
	var out_qty: int = maxi(1, int(recipe.get("output_qty", 1)))
	if out_type == "rune":
		var rdef_v: Variant = DataRegistry.runes.get(out_id, {})
		if typeof(rdef_v) != TYPE_DICTIONARY:
			return "Rune Crystal"
		var rdef: Dictionary = rdef_v as Dictionary
		var r_cat: String = str(rdef.get("category", "rune")).replace("_", " ").capitalize()
		var r_elem: String = str(rdef.get("element", "arcane")).capitalize()
		var spells_v: Variant = rdef.get("spells", [])
		var spell_cnt: int = (spells_v as Array).size() if typeof(spells_v) == TYPE_ARRAY else 0
		var r_desc: String = str(rdef.get("description", ""))
		var spell_txt: String = ("%d Spells" % spell_cnt) if spell_cnt > 0 else "Passive / Weapon Effect"
		return "✦ %s (%s • %s) — %s" % [str(rdef.get("name", out_id)), r_cat, r_elem + " • " + spell_txt, r_desc]

	var idef_v: Variant = DataRegistry.items.get(out_id, {})
	if typeof(idef_v) != TYPE_DICTIONARY:
		return "Item ×%d" % out_qty
	var idef: Dictionary = idef_v as Dictionary
	var iname: String = str(idef.get("name", out_id))
	var icat: String = str(idef.get("category", ""))
	var retail: int = int(idef.get("buy_price", 0)) * out_qty
	if icat == "armor":
		var slot_lbl: String = str(idef.get("slot", "gear")).capitalize()
		var stats_v: Variant = idef.get("stats", {})
		var stat_parts: Array[String] = []
		if typeof(stats_v) == TYPE_DICTIONARY:
			var stats: Dictionary = stats_v as Dictionary
			for k_pair in [
				["def", "DEF"], ["mdef", "MDEF"], ["atk", "ATK"], ["str", "STR"],
				["mag", "MAG"], ["spd", "SPD"], ["luck", "LCK"], ["hp", "HP"],
			]:
				var skey: String = str(k_pair[0])
				var slbl: String = str(k_pair[1])
				var sval: int = int(stats.get(skey, 0))
				if sval != 0:
					stat_parts.append("+%d %s" % [sval, slbl])
			var resist_v: Variant = stats.get("resist", {})
			if typeof(resist_v) == TYPE_DICTIONARY:
				var resist_d: Dictionary = resist_v as Dictionary
				for rk_v in resist_d.keys():
					var pct: int = int(round(float(resist_d[rk_v]) * 100.0))
					if pct > 0:
						stat_parts.append("+%d%% %s Res" % [pct, str(rk_v).capitalize()])
		var stats_txt: String = " • ".join(stat_parts) if not stat_parts.is_empty() else str(idef.get("description", ""))
		return "◆ %s (%s • Retail %dP) — %s" % [iname, slot_lbl, retail, stats_txt]

	var desc_txt: String = str(idef.get("description", ""))
	return "✦ %s ×%d (Retail %dP) — %s" % [iname, out_qty, retail, desc_txt]


func _build_crafting_quick_card(default_filter: String = "all") -> PanelContainer:
	var recipes: Array[Dictionary] = get_crafting_recipes()
	var total_cnt: int = recipes.size()
	var crafted_cnt: int = count_crafted_recipes()
	var ready_cnt: int = 0
	for r in recipes:
		if can_craft_recipe(r):
			ready_cnt += 1

	var accent_col: Color = _crafting_category_color(default_filter) if default_filter != "all" else Color(0.76, 0.58, 0.96, 1.0)
	var bg_col: Color = Color(0.14, 0.10, 0.20, 0.96) if default_filter == "rune_synthesis" else (Color(0.18, 0.12, 0.08, 0.96) if default_filter == "armory" else Color(0.10, 0.15, 0.16, 0.96))

	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(bg_col, accent_col, 8, 2))
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	card.add_child(hb)

	var portrait_id: String = "soraya_alchemy"
	if default_filter == "armory":
		portrait_id = "halvard_armor"
	elif default_filter == "rune_synthesis":
		portrait_id = "seraphina"

	var pt_frame: PanelContainer = PanelContainer.new()
	pt_frame.custom_minimum_size = Vector2(64, 64)
	pt_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.07, 0.06, 0.11, 0.98), accent_col, 6, 2))
	var pt: TextureRect = TextureRect.new()
	pt.custom_minimum_size = Vector2(56, 56)
	pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pt.texture = DataRegistry.get_portrait_texture(portrait_id)
	pt_frame.add_child(pt)
	hb.add_child(pt_frame)

	var info_vb: VBoxContainer = VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 3)
	hb.add_child(info_vb)

	var ready_tag: String = ("  •  ✦ %d Ready!" % ready_cnt) if ready_cnt > 0 else ""
	var title_txt: String = "⚔ Workshop & Synthesis (%d/%d)%s" % [crafted_cnt, total_cnt, ready_tag]
	var cr_title_hb: HBoxContainer = HBoxContainer.new()
	cr_title_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cr_title_hb.add_theme_constant_override("separation", 8)
	info_vb.add_child(cr_title_hb)
	cr_title_hb.add_child(_make_emblem_icon(str(FACILITY_EMBLEMS["crafting"]), 24))
	var cr_title_lbl: Label = UITheme.make_label(title_txt, 14, UITheme.TEXT_GOLD)
	cr_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cr_title_lbl.clip_text = true
	cr_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cr_title_hb.add_child(cr_title_lbl)

	var sub_txt: String = "Distill potent Apothecary elixirs with Soraya Al-Mansur & Mireille Halstead, forge masterwork Armory gear with Torin Ironbrow & Halvard Rivet, and synthesize rare Runes with Seraphina Dusk."
	if default_filter == "armory":
		sub_txt = "Forge high-tier Silver-Scale Mail, Brassgate Bulwark, Cinderpeak Forgeplate, Alabaster Greathelm, Warlord's Armband, and Ashen Sovereign Mail — plus Apothecary & Rune Synthesis!"
	elif default_filter == "rune_synthesis":
		sub_txt = "Synthesize attachable Drain, Blinking, Resurrection, Double-Beat, Thunder, and Fury Runes directly from regional trade crystals & scrolls — immediately attachable here!"
	var sub_lbl: Label = UITheme.make_label(sub_txt, 12, UITheme.TEXT_CREAM)
	sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_vb.add_child(sub_lbl)

	var open_b: Button = Button.new()
	open_b.text = "✦ Rune Synthesis" if default_filter == "rune_synthesis" else "⚔ Workshop"
	open_b.custom_minimum_size = Vector2(142, 44)
	open_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.style_button(open_b, accent_col)
	open_b.add_theme_font_size_override("font_size", 13)
	var cap_filter: String = default_filter
	open_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_crafting_feedback = ""
		_crafting_filter = cap_filter
		_open_crafting()
	)
	hb.add_child(open_b)
	return card


func _open_workshop() -> void:
	_open_crafting()


func _open_crafting() -> void:
	_clear()
	_set_header_emblem("crafting")
	var recipes: Array[Dictionary] = get_crafting_recipes()
	var total_cnt: int = recipes.size()
	var crafted_cnt: int = count_crafted_recipes()
	var apoth_cnt: int = 0
	var armory_cnt: int = 0
	var rune_cnt: int = 0
	for r in recipes:
		var rcat: String = str(r.get("category", ""))
		if rcat == "apothecary":
			apoth_cnt += 1
		elif rcat == "armory":
			armory_cnt += 1
		elif rcat == "rune_synthesis":
			rune_cnt += 1

	_title.text = "⚔ Fortress Workshop & Synthesis (%d/%d)  •  Tier %d  •  %d Potch" % [crafted_cnt, total_cnt, GameState.castle_tier, GameState.potch]

	# Master Artisan Trio Header Card (Soraya Al-Mansur, Torin Ironbrow, Seraphina Dusk)
	var head_card: PanelContainer = PanelContainer.new()
	head_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.11, 0.09, 0.16, 0.96), UITheme.BORDER_GOLD, 6, 2))
	var head_hb: HBoxContainer = HBoxContainer.new()
	head_hb.add_theme_constant_override("separation", 12)
	head_card.add_child(head_hb)

	var trio_hb: HBoxContainer = HBoxContainer.new()
	trio_hb.add_theme_constant_override("separation", 6)
	for trio_entry in [
		{"id": "soraya_alchemy", "col": Color(0.36, 0.86, 0.56, 1.0)},
		{"id": "torin", "col": Color(0.96, 0.74, 0.34, 1.0)},
		{"id": "seraphina", "col": Color(0.74, 0.54, 0.98, 1.0)},
	]:
		var tid: String = str(trio_entry["id"])
		var tcol: Color = trio_entry["col"] as Color
		var pf: PanelContainer = PanelContainer.new()
		pf.custom_minimum_size = Vector2(58, 58)
		pf.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.05, 0.10, 0.98), tcol, 5, 2))
		var ptr: TextureRect = TextureRect.new()
		ptr.custom_minimum_size = Vector2(50, 50)
		ptr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ptr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ptr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		ptr.texture = DataRegistry.get_portrait_texture(tid)
		pf.add_child(ptr)
		trio_hb.add_child(pf)
	head_hb.add_child(trio_hb)

	var head_vb: VBoxContainer = VBoxContainer.new()
	head_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_vb.add_theme_constant_override("separation", 4)
	head_hb.add_child(head_vb)

	var craft_title_hb: HBoxContainer = HBoxContainer.new()
	craft_title_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	craft_title_hb.add_theme_constant_override("separation", 8)
	head_vb.add_child(craft_title_hb)
	craft_title_hb.add_child(_make_emblem_icon(str(FACILITY_EMBLEMS["crafting"]), 28))
	var craft_banner_lbl: Label = UITheme.make_label(
		"Fortress Alabaster Master Artisans  •  Fortress Tier %d  •  %d / %d Recipes Crafted" % [GameState.castle_tier, crafted_cnt, total_cnt],
		15,
		UITheme.TEXT_GOLD
	)
	craft_banner_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	craft_banner_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	craft_title_hb.add_child(craft_banner_lbl)
	var intro_lbl: Label = UITheme.make_label(
		"Combine gathered herbs, cooking ingredients, whetstones, scrolls, and trade goods with Potch to craft Apothecary tonics, Armory armor, and attachable Runes.",
		12,
		UITheme.TEXT_CREAM
	)
	intro_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head_vb.add_child(intro_lbl)

	var nav_vb: VBoxContainer = VBoxContainer.new()
	nav_vb.add_theme_constant_override("separation", 5)
	var forge_btn: Button = Button.new()
	forge_btn.text = "← Torin's Forge"
	UITheme.style_button(forge_btn, Color(0.96, 0.74, 0.34, 1.0))
	forge_btn.add_theme_font_size_override("font_size", 12)
	forge_btn.pressed.connect(func() -> void:
		_blacksmith_feedback = ""
		_open_blacksmith()
	)
	nav_vb.add_child(forge_btn)
	var rune_btn: Button = Button.new()
	rune_btn.text = "→ Rune Sanctuary"
	UITheme.style_button(rune_btn, Color(0.74, 0.54, 0.98, 1.0))
	rune_btn.add_theme_font_size_override("font_size", 12)
	rune_btn.pressed.connect(func() -> void:
		_rune_master_feedback = ""
		_open_rune_master()
	)
	nav_vb.add_child(rune_btn)
	head_hb.add_child(nav_vb)
	_body.add_child(head_card)

	# Inline Toast Confirmation Banner
	if _crafting_feedback != "":
		var fb_card: PanelContainer = PanelContainer.new()
		var fb_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.10, 0.14, 0.12, 0.98), _crafting_feedback_color, 6, 2)
		fb_sb.content_margin_left = 12
		fb_sb.content_margin_right = 12
		fb_sb.content_margin_top = 6
		fb_sb.content_margin_bottom = 6
		fb_card.add_theme_stylebox_override("panel", fb_sb)
		var fb_lbl: Label = UITheme.make_label(_crafting_feedback, 14, _crafting_feedback_color)
		fb_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fb_card.add_child(fb_lbl)
		_body.add_child(fb_card)

	# Filter Tabs: All (18) / Apothecary (6) / Armory (6) / Rune Synthesis (6)
	var filter_row: HBoxContainer = HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 6)
	var filter_defs: Array[Dictionary] = [
		{"id": "all", "label": "All (%d)" % total_cnt, "col": UITheme.BORDER_GOLD},
		{"id": "apothecary", "label": "Apothecary (%d)" % apoth_cnt, "col": _crafting_category_color("apothecary")},
		{"id": "armory", "label": "Armory (%d)" % armory_cnt, "col": _crafting_category_color("armory")},
		{"id": "rune_synthesis", "label": "Rune Synthesis (%d)" % rune_cnt, "col": _crafting_category_color("rune_synthesis")},
	]
	for fd in filter_defs:
		var fid: String = str(fd.get("id", "all"))
		var fcol: Color = fd.get("col", UITheme.BORDER_GOLD) as Color
		var is_sel: bool = (_crafting_filter == fid)
		var fb: Button = Button.new()
		fb.text = str(fd.get("label", fid))
		UITheme.style_button(fb, fcol if is_sel else Color(0.38, 0.35, 0.46, 0.90))
		fb.add_theme_font_size_override("font_size", 13)
		if is_sel:
			fb.add_theme_color_override("font_color", fcol)
		var cap_fid: String = fid
		fb.pressed.connect(func() -> void:
			_crafting_filter = cap_fid
			_open_crafting()
		)
		filter_row.add_child(fb)
	_body.add_child(filter_row)

	# Render Recipe Cards
	var shown_cnt: int = 0
	for recipe in recipes:
		var rid: String = str(recipe.get("id", ""))
		var rcat: String = str(recipe.get("category", "apothecary"))
		if _crafting_filter != "all" and rcat != _crafting_filter:
			continue
		shown_cnt += 1

		var rname: String = str(recipe.get("name", rid))
		var artisan_id: String = str(recipe.get("artisan_star_id", "soraya_alchemy"))
		var artisan_name: String = str(recipe.get("artisan_name", "Master Artisan"))
		var min_tier: int = maxi(0, int(recipe.get("min_castle_tier", 1)))
		var potch_cost: int = maxi(0, int(recipe.get("potch_cost", 0)))
		var out_type: String = str(recipe.get("output_type", "item"))
		var out_id: String = str(recipe.get("output_id", ""))
		var out_qty: int = maxi(1, int(recipe.get("output_qty", 1)))
		var desc_txt: String = str(recipe.get("description", ""))

		var cat_col: Color = _crafting_category_color(rcat)
		var cat_bg: Color = _crafting_category_bg(rcat)
		var tier_ok: bool = GameState.castle_tier >= min_tier
		var potch_ok: bool = GameState.potch >= potch_cost
		var craftable: bool = can_craft_recipe(recipe)
		var crafted_before: bool = is_recipe_crafted(rid)

		var card: PanelContainer = PanelContainer.new()
		var card_bg: Color = Color(0.11, 0.13, 0.15, 0.97) if craftable else Color(0.09, 0.08, 0.13, 0.93)
		var card_border: Color = cat_col if craftable else Color(0.35, 0.33, 0.42, 0.85)
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(card_bg, card_border, 6, 2))
		var card_hb: HBoxContainer = HBoxContainer.new()
		card_hb.add_theme_constant_override("separation", 12)
		card.add_child(card_hb)

		# Left Column: Category Crest + Artisan Portrait
		var left_vb: VBoxContainer = VBoxContainer.new()
		left_vb.add_theme_constant_override("separation", 5)
		left_vb.custom_minimum_size = Vector2(90, 0)
		card_hb.add_child(left_vb)

		var cat_pill: PanelContainer = PanelContainer.new()
		var cat_sb: StyleBoxFlat = UITheme.make_panel_style(cat_bg, cat_col, 4, 1)
		cat_sb.content_margin_left = 4
		cat_sb.content_margin_right = 4
		cat_sb.content_margin_top = 2
		cat_sb.content_margin_bottom = 2
		cat_pill.add_theme_stylebox_override("panel", cat_sb)
		var cat_lbl: Label = UITheme.make_label(_crafting_category_label(rcat), 11, cat_col)
		cat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cat_pill.add_child(cat_lbl)
		left_vb.add_child(cat_pill)

		var art_frame: PanelContainer = PanelContainer.new()
		art_frame.custom_minimum_size = Vector2(68, 68)
		art_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.05, 0.09, 0.96), cat_col, 5, 1))
		var art_pt: TextureRect = TextureRect.new()
		art_pt.custom_minimum_size = Vector2(60, 60)
		art_pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art_pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art_pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		art_pt.texture = DataRegistry.get_portrait_texture(artisan_id)
		art_frame.add_child(art_pt)
		left_vb.add_child(art_frame)

		var art_lbl: Label = UITheme.make_label(artisan_name, 11, UITheme.TEXT_CREAM)
		art_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		art_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		left_vb.add_child(art_lbl)

		# Center Column: Output Stats, Description, Tier/Potch & Live Ingredients
		var info_vb: VBoxContainer = VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 4)
		card_hb.add_child(info_vb)

		var title_hb: HBoxContainer = HBoxContainer.new()
		title_hb.add_theme_constant_override("separation", 8)
		var crafted_badge: String = "  [✓ CRAFTED]" if crafted_before else ""
		var name_lbl: Label = UITheme.make_label("%s%s" % [rname, crafted_badge], 15, UITheme.TEXT_GOLD if craftable else UITheme.TEXT_CREAM)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_hb.add_child(name_lbl)

		var out_name: String = _resolve_crafting_output_name(out_type, out_id)
		var yield_txt: String = ("✦ %s" % out_name) if out_type == "rune" else ("%s ×%d" % [out_name, out_qty])
		title_hb.add_child(UITheme.make_label(yield_txt, 12, cat_col))
		info_vb.add_child(title_hb)

		var stats_lbl: Label = UITheme.make_label(_format_crafting_output_stats(recipe), 12, Color(0.86, 0.92, 0.98, 1.0))
		stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_vb.add_child(stats_lbl)

		var desc_lbl: Label = UITheme.make_label(desc_txt, 12, UITheme.TEXT_MUTED)
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_vb.add_child(desc_lbl)

		# Requirements Meta Strip: Castle Tier + Potch Cost
		var req_row: HBoxContainer = HBoxContainer.new()
		req_row.add_theme_constant_override("separation", 12)
		var tier_txt: String = ("✓ Castle Tier %d+" % min_tier) if tier_ok else ("× Requires Castle Tier %d (Now Tier %d)" % [min_tier, GameState.castle_tier])
		req_row.add_child(UITheme.make_label(tier_txt, 12, UITheme.HP_GREEN if tier_ok else UITheme.HP_DANGER))
		var potch_txt: String = "Potch: %d / %d" % [GameState.potch, potch_cost]
		req_row.add_child(UITheme.make_label(potch_txt, 12, UITheme.HP_GREEN if potch_ok else UITheme.HP_DANGER))
		info_vb.add_child(req_row)

		# Live Ingredient Chips (Emerald if owned >= required, Crimson if short)
		var ing_flow: HFlowContainer = HFlowContainer.new()
		ing_flow.add_theme_constant_override("h_separation", 6)
		ing_flow.add_theme_constant_override("v_separation", 4)
		var req_ings: Dictionary = _aggregate_recipe_ingredients(recipe)
		for iid_v in req_ings.keys():
			var iid: String = str(iid_v)
			var req_qty: int = int(req_ings[iid])
			var have_qty: int = int(GameState.inventory.get(iid, 0))
			var have_enough: bool = have_qty >= req_qty
			var idef_v: Variant = DataRegistry.items.get(iid, {})
			var iname: String = str((idef_v as Dictionary).get("name", iid)) if typeof(idef_v) == TYPE_DICTIONARY else iid
			var chip_col: Color = UITheme.HP_GREEN if have_enough else UITheme.HP_DANGER
			var chip_bg: Color = Color(0.08, 0.18, 0.11, 0.94) if have_enough else Color(0.22, 0.08, 0.10, 0.94)
			var chip: PanelContainer = PanelContainer.new()
			var csb: StyleBoxFlat = UITheme.make_panel_style(chip_bg, chip_col, 4, 1)
			csb.content_margin_left = 7
			csb.content_margin_right = 7
			csb.content_margin_top = 2
			csb.content_margin_bottom = 2
			chip.add_theme_stylebox_override("panel", csb)
			chip.add_child(UITheme.make_label("%s %d / %d" % [iname, have_qty, req_qty], 11, chip_col))
			ing_flow.add_child(chip)
		info_vb.add_child(ing_flow)

		# Right Column: 1-Click Craft / Synthesize Button
		var act_vb: VBoxContainer = VBoxContainer.new()
		act_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		act_vb.add_theme_constant_override("separation", 6)
		act_vb.custom_minimum_size = Vector2(174, 0)
		card_hb.add_child(act_vb)

		var craft_b: Button = Button.new()
		craft_b.custom_minimum_size = Vector2(170, 50)
		if craftable:
			craft_b.text = ("✦ Synthesize\n%d Potch" % potch_cost) if out_type == "rune" else ("⚔ Craft\n%d Potch" % potch_cost)
			UITheme.style_button(craft_b, cat_col)
			craft_b.add_theme_font_size_override("font_size", 13)
			var cap_rid: String = rid
			craft_b.pressed.connect(func() -> void:
				var res: Dictionary = execute_craft_recipe(cap_rid)
				if bool(res.get("ok", false)):
					_crafting_feedback = str(res.get("message", "Crafted!"))
					_crafting_feedback_color = UITheme.HP_GREEN
				else:
					AudioManager.play_sfx("sfx_error")
					_crafting_feedback = str(res.get("reason", "Cannot craft recipe."))
					_crafting_feedback_color = UITheme.HP_DANGER
				_open_crafting()
			)
		else:
			if not tier_ok:
				craft_b.text = "× Castle Tier %d" % min_tier
			elif not potch_ok:
				craft_b.text = "Need %d Potch" % potch_cost
			else:
				craft_b.text = "Short Reagents"
			craft_b.disabled = true
			UITheme.style_button(craft_b, Color(0.36, 0.34, 0.44, 0.85))
			craft_b.add_theme_font_size_override("font_size", 12)
		act_vb.add_child(craft_b)

		if out_type == "rune" and (GameState.has_flag("flag_rune_owned_" + out_id) or GameState.has_item(out_id, 1)):
			var attach_b: Button = Button.new()
			attach_b.text = "→ Attach Rune"
			attach_b.custom_minimum_size = Vector2(170, 30)
			UITheme.style_button(attach_b, Color(0.74, 0.54, 0.98, 1.0))
			attach_b.add_theme_font_size_override("font_size", 11)
			attach_b.pressed.connect(func() -> void:
				_rune_master_feedback = ""
				_open_rune_master()
			)
			act_vb.add_child(attach_b)

		_body.add_child(card)

	if shown_cnt == 0:
		_body.add_child(UITheme.make_label("No workshop recipes match this category.", 14, UITheme.TEXT_MUTED))


# ==============================================================================
# FORTRESS ALABASTER REGIONAL EXPEDITION & CARAVAN DISPATCHES (12 MISSIONS)
# ==============================================================================

const DISPATCH_AFFINITY_BONUS_RATE: float = 0.35


static func get_caravan_missions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m_v in DataRegistry.caravan_missions:
		if typeof(m_v) == TYPE_DICTIONARY:
			out.append(m_v as Dictionary)
	return out


static func find_caravan_mission(mission_id: String) -> Dictionary:
	if mission_id == "":
		return {}
	for m in get_caravan_missions():
		if str(m.get("id", "")) == mission_id:
			return m
	return {}


static func _get_dispatch_mission_index(mission_id: String) -> int:
	var missions: Array[Dictionary] = get_caravan_missions()
	for i in range(missions.size()):
		if str(missions[i].get("id", "")) == mission_id:
			return i + 1
	return 0


static func get_dispatch_battles_count() -> int:
	var explicit_battles: int = int(GameState.flags.get("battles_won", 0))
	var milestone_battles: int = GameState.defeated_bosses.size() + GameState.completed_wars.size() + GameState.completed_duels.size()
	return maxi(explicit_battles, milestone_battles)


static func is_dispatch_active(mission_id: String) -> bool:
	if mission_id == "":
		return false
	return int(GameState.flags.get("dispatch_active_" + mission_id, 0)) == 1


static func is_dispatch_cleared(mission_id: String) -> bool:
	if mission_id == "":
		return false
	return GameState.has_flag("flag_dispatch_cleared_" + mission_id)


static func is_dispatch_ready(mission_id: String) -> bool:
	var mission: Dictionary = find_caravan_mission(mission_id)
	if mission.is_empty():
		return false
	if not is_dispatch_active(mission_id):
		return false
	var start_b: int = int(GameState.flags.get("dispatch_start_battles_" + mission_id, 0))
	var cur_b: int = get_dispatch_battles_count()
	var req_b: int = maxi(1, int(mission.get("battles_required", 2)))
	return (cur_b - start_b) >= req_b


static func count_cleared_dispatches() -> int:
	var cnt: int = 0
	for m in get_caravan_missions():
		var mid: String = str(m.get("id", ""))
		if mid != "" and is_dispatch_cleared(mid):
			cnt += 1
	return cnt


static func count_active_dispatches() -> int:
	var cnt: int = 0
	for m in get_caravan_missions():
		var mid: String = str(m.get("id", ""))
		if mid != "" and is_dispatch_active(mid):
			cnt += 1
	return cnt


static func count_ready_dispatches() -> int:
	var cnt: int = 0
	for m in get_caravan_missions():
		var mid: String = str(m.get("id", ""))
		if mid != "" and is_dispatch_ready(mid):
			cnt += 1
	return cnt


static func get_idle_dispatch_star_ids() -> Array[String]:
	var active_party: Dictionary = {}
	for pid in GameState.party_formation:
		if pid != "":
			active_party[pid] = true
	var out: Array[String] = []
	for s_v in DataRegistry.stars_ordered:
		if typeof(s_v) != TYPE_DICTIONARY:
			continue
		var sdef: Dictionary = s_v as Dictionary
		var sid: String = str(sdef.get("id", ""))
		if sid == "" or not GameState.recruited_stars.has(sid):
			continue
		if active_party.has(sid):
			continue
		if int(GameState.flags.get("dispatch_star_busy_" + sid, 0)) > 0:
			continue
		out.append(sid)
	return out


static func get_assigned_dispatch_squad(mission_id: String) -> Array[String]:
	var midx: int = _get_dispatch_mission_index(mission_id)
	var out: Array[String] = []
	if midx <= 0 or not is_dispatch_active(mission_id):
		return out
	for s_v in DataRegistry.stars_ordered:
		if typeof(s_v) != TYPE_DICTIONARY:
			continue
		var sid: String = str((s_v as Dictionary).get("id", ""))
		if sid != "" and int(GameState.flags.get("dispatch_star_busy_" + sid, 0)) == midx:
			out.append(sid)
	return out


static func _get_mission_preferred_roles(mission: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var pref_v: Variant = mission.get("preferred_roles", [])
	if typeof(pref_v) != TYPE_ARRAY:
		return out
	for r_v in (pref_v as Array):
		var role_s: String = str(r_v).strip_edges().to_lower()
		if role_s != "" and not out.has(role_s):
			out.append(role_s)
	return out


static func _has_dispatch_affinity(mission: Dictionary, squad_ids: Array) -> bool:
	var pref_roles: Array[String] = _get_mission_preferred_roles(mission)
	if pref_roles.is_empty() or squad_ids.is_empty():
		return false
	var squad_size: int = maxi(1, int(mission.get("squad_size", 2)))
	var covered_roles: Dictionary = {}
	var matched_members: int = 0
	for sid_v in squad_ids:
		var sid: String = str(sid_v)
		var sdef: Dictionary = DataRegistry.get_star(sid)
		var srole: String = str(sdef.get("role", "")).strip_edges().to_lower()
		if srole != "" and pref_roles.has(srole):
			covered_roles[srole] = true
			matched_members += 1
	var req_distinct: int = mini(pref_roles.size(), squad_size)
	return covered_roles.size() >= req_distinct or matched_members >= squad_size


static func auto_assign_dispatch_squad(mission_id: String) -> Array[String]:
	var mission: Dictionary = find_caravan_mission(mission_id)
	if mission.is_empty():
		return []
	var squad_size: int = maxi(1, int(mission.get("squad_size", 2)))
	var idle_ids: Array[String] = get_idle_dispatch_star_ids()
	if idle_ids.size() < squad_size:
		return []
	var pref_roles: Array[String] = _get_mission_preferred_roles(mission)
	var chosen: Array[String] = []
	var chosen_set: Dictionary = {}

	# Pass 1: Cover each distinct preferred role first for guaranteed +35% Affinity when possible
	for role_req in pref_roles:
		if chosen.size() >= squad_size:
			break
		for sid in idle_ids:
			if chosen_set.has(sid):
				continue
			var sdef: Dictionary = DataRegistry.get_star(sid)
			var srole: String = str(sdef.get("role", "")).strip_edges().to_lower()
			if srole == role_req:
				chosen.append(sid)
				chosen_set[sid] = true
				break

	# Pass 2: Prefer any additional idle Stars matching preferred_roles
	if chosen.size() < squad_size:
		for sid in idle_ids:
			if chosen.size() >= squad_size:
				break
			if chosen_set.has(sid):
				continue
			var sdef: Dictionary = DataRegistry.get_star(sid)
			var srole: String = str(sdef.get("role", "")).strip_edges().to_lower()
			if pref_roles.has(srole):
				chosen.append(sid)
				chosen_set[sid] = true

	# Pass 3: Fill remaining slots from remaining idle recruited Stars
	if chosen.size() < squad_size:
		for sid in idle_ids:
			if chosen.size() >= squad_size:
				break
			if chosen_set.has(sid):
				continue
			chosen.append(sid)
			chosen_set[sid] = true

	return chosen


static func get_dispatch_progress(mission_id: String) -> Dictionary:
	var mission: Dictionary = find_caravan_mission(mission_id)
	var req_b: int = maxi(1, int(mission.get("battles_required", 2)))
	var active: bool = is_dispatch_active(mission_id)
	var cleared: bool = is_dispatch_cleared(mission_id)
	var done_b: int = 0
	var ready: bool = false
	var affinity: bool = false
	if active:
		var start_b: int = int(GameState.flags.get("dispatch_start_battles_" + mission_id, 0))
		var cur_b: int = get_dispatch_battles_count()
		done_b = clampi(cur_b - start_b, 0, req_b)
		ready = (cur_b - start_b) >= req_b
		affinity = int(GameState.flags.get("dispatch_affinity_" + mission_id, 0)) == 1
	return {
		"active": active,
		"ready": ready,
		"cleared": cleared,
		"done_battles": done_b,
		"req_battles": req_b,
		"affinity": affinity,
		"squad": get_assigned_dispatch_squad(mission_id),
	}


static func start_dispatch_mission(mission_id: String, squad_ids: Array) -> Dictionary:
	var mission: Dictionary = find_caravan_mission(mission_id)
	if mission.is_empty():
		return {"ok": false, "reason": "Unknown dispatch mission: %s" % mission_id}

	var title: String = str(mission.get("title", mission_id))
	var min_tier: int = maxi(1, int(mission.get("min_castle_tier", 1)))
	var squad_size: int = maxi(1, int(mission.get("squad_size", 2)))
	var req_b: int = maxi(1, int(mission.get("battles_required", 2)))

	if GameState.castle_tier < min_tier:
		return {
			"ok": false,
			"reason": "Requires Fortress Alabaster Tier %d (Currently Tier %d)." % [min_tier, GameState.castle_tier],
		}
	if is_dispatch_active(mission_id):
		return {"ok": false, "reason": "%s is already underway." % title}

	var active_party: Dictionary = {}
	for pid in GameState.party_formation:
		if pid != "":
			active_party[pid] = true

	var clean_squad: Array[String] = []
	var seen: Dictionary = {}
	for sid_v in squad_ids:
		var sid: String = str(sid_v).strip_edges()
		if sid == "" or seen.has(sid):
			continue
		if not GameState.recruited_stars.has(sid):
			return {"ok": false, "reason": "Star '%s' has not been recruited." % sid}
		if active_party.has(sid):
			var pdef: Dictionary = DataRegistry.get_star(sid)
			return {"ok": false, "reason": "%s is currently in your active battle party." % str(pdef.get("name", sid))}
		if int(GameState.flags.get("dispatch_star_busy_" + sid, 0)) > 0:
			var bdef: Dictionary = DataRegistry.get_star(sid)
			return {"ok": false, "reason": "%s is already out on another dispatch." % str(bdef.get("name", sid))}
		seen[sid] = true
		clean_squad.append(sid)

	if clean_squad.size() != squad_size:
		return {
			"ok": false,
			"reason": "Select exactly %d idle recruited Stars (got %d)." % [squad_size, clean_squad.size()],
		}

	var cur_battles: int = get_dispatch_battles_count()
	var affinity: bool = _has_dispatch_affinity(mission, clean_squad)
	var midx: int = _get_dispatch_mission_index(mission_id)

	# Persist ONLY integer/boolean flags in GameState.flags (no raw String values!)
	GameState.flags["dispatch_active_" + mission_id] = 1
	GameState.flags["dispatch_start_battles_" + mission_id] = cur_battles
	GameState.flags["dispatch_affinity_" + mission_id] = 1 if affinity else 0
	for sid in clean_squad:
		GameState.flags["dispatch_star_busy_" + sid] = midx

	var squad_names: Array[String] = []
	for sid in clean_squad:
		squad_names.append(str(DataRegistry.get_star(sid).get("name", sid)))
	var aff_note: String = "  ★ +35% Affinity Bonus Active!" if affinity else ""
	var msg: String = "⚑ Dispatched %s on %s! Complete %d battles to collect spoils.%s" % [
		", ".join(squad_names), title, req_b, aff_note
	]

	AudioManager.play_sfx("sfx_confirm")
	EventBus.notification_banner.emit("Expedition Dispatched!", "%s • %s" % [title, ", ".join(squad_names)], "castle")

	return {
		"ok": true,
		"mission_id": mission_id,
		"title": title,
		"squad": clean_squad,
		"affinity": affinity,
		"start_battles": cur_battles,
		"battles_required": req_b,
		"message": msg,
	}


static func collect_dispatch_mission(mission_id: String) -> Dictionary:
	var mission: Dictionary = find_caravan_mission(mission_id)
	if mission.is_empty():
		return {"ok": false, "reason": "Unknown dispatch mission: %s" % mission_id}
	if not is_dispatch_active(mission_id):
		return {"ok": false, "reason": "Dispatch is not currently active."}

	var start_b: int = int(GameState.flags.get("dispatch_start_battles_" + mission_id, 0))
	var cur_b: int = get_dispatch_battles_count()
	var req_b: int = maxi(1, int(mission.get("battles_required", 2)))
	var done_b: int = maxi(0, cur_b - start_b)
	if done_b < req_b:
		return {
			"ok": false,
			"reason": "Expedition still underway (%d / %d battles won)." % [done_b, req_b],
		}

	var title: String = str(mission.get("title", mission_id))
	var base_potch: int = maxi(0, int(mission.get("potch_reward", 0)))
	var has_affinity: bool = int(GameState.flags.get("dispatch_affinity_" + mission_id, 0)) == 1
	var bonus_potch: int = int(round(float(base_potch) * DISPATCH_AFFINITY_BONUS_RATE)) if has_affinity else 0
	var total_potch: int = base_potch + bonus_potch
	var success_report: String = str(mission.get("success_report", "Expedition completed cleanly."))

	if total_potch > 0:
		GameState.add_potch(total_potch)

	var granted_items: Array[Dictionary] = []
	var item_labels: Array[String] = []
	var reward_items_v: Variant = mission.get("reward_items", [])
	if typeof(reward_items_v) == TYPE_ARRAY:
		for ri_v in (reward_items_v as Array):
			if typeof(ri_v) != TYPE_DICTIONARY:
				continue
			var ri: Dictionary = ri_v as Dictionary
			var iid: String = str(ri.get("item_id", ""))
			var qty: int = maxi(1, int(ri.get("qty", 1)))
			if iid == "":
				continue
			GameState.add_item(iid, qty)
			var idef_v: Variant = DataRegistry.items.get(iid, {})
			var iname: String = str((idef_v as Dictionary).get("name", iid)) if typeof(idef_v) == TYPE_DICTIONARY else iid
			granted_items.append({"item_id": iid, "name": iname, "qty": qty})
			item_labels.append("%s ×%d" % [iname, qty])

	# Clear active dispatch & free assigned Stars cleanly (int/bool flags only)
	GameState.flags["dispatch_active_" + mission_id] = 0
	GameState.flags["dispatch_affinity_" + mission_id] = 0
	GameState.set_flag("flag_dispatch_cleared_" + mission_id, true)

	var midx: int = _get_dispatch_mission_index(mission_id)
	if midx > 0:
		var busy_keys: Array[String] = []
		for fk_v in GameState.flags.keys():
			var fk: String = str(fk_v)
			if fk.begins_with("dispatch_star_busy_") and int(GameState.flags.get(fk, 0)) == midx:
				busy_keys.append(fk)
		for bk in busy_keys:
			GameState.flags.erase(bk)

	AudioManager.play_sfx("sfx_chest_open")
	AudioManager.play_sfx("sfx_coin")

	var potch_str: String = ("+%d Potch (+%d Affinity Bonus!)" % [total_potch, bonus_potch]) if has_affinity else ("+%d Potch" % total_potch)
	var spoils_str: String = potch_str
	if not item_labels.is_empty():
		spoils_str += "  •  " + ", ".join(item_labels)
	var msg: String = "★ Collected %s Spoils: %s" % [title, spoils_str]

	EventBus.notification_banner.emit("Dispatch Spoils Collected!", "%s — %s" % [title, spoils_str], "castle")

	return {
		"ok": true,
		"mission_id": mission_id,
		"title": title,
		"base_potch": base_potch,
		"affinity": has_affinity,
		"affinity_bonus_potch": bonus_potch,
		"total_potch": total_potch,
		"reward_items": granted_items,
		"success_report": success_report,
		"message": msg,
	}


func _dispatch_tier_color(tier: int) -> Color:
	match tier:
		1: return Color(0.42, 0.88, 0.56, 1.0)
		2: return Color(0.46, 0.78, 0.98, 1.0)
		3: return Color(0.98, 0.76, 0.34, 1.0)
		_: return Color(0.84, 0.56, 0.98, 1.0)


func _dispatch_tier_bg(tier: int) -> Color:
	match tier:
		1: return Color(0.08, 0.20, 0.12, 0.94)
		2: return Color(0.08, 0.16, 0.24, 0.94)
		3: return Color(0.22, 0.15, 0.06, 0.94)
		_: return Color(0.18, 0.10, 0.24, 0.94)


func _build_dispatches_quick_card() -> PanelContainer:
	var missions: Array[Dictionary] = get_caravan_missions()
	var total_cnt: int = missions.size()
	var cleared_cnt: int = count_cleared_dispatches()
	var active_cnt: int = count_active_dispatches()
	var ready_cnt: int = count_ready_dispatches()
	var idle_cnt: int = get_idle_dispatch_star_ids().size()

	var accent_col: Color = UITheme.HP_GREEN if ready_cnt > 0 else Color(0.96, 0.78, 0.36, 1.0)
	var bg_col: Color = Color(0.09, 0.16, 0.12, 0.96) if ready_cnt > 0 else Color(0.14, 0.11, 0.16, 0.96)

	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(bg_col, accent_col, 8, 2))
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	card.add_child(hb)

	var pt_frame: PanelContainer = PanelContainer.new()
	pt_frame.custom_minimum_size = Vector2(64, 64)
	pt_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.07, 0.06, 0.11, 0.98), accent_col, 6, 2))
	var pt: TextureRect = TextureRect.new()
	pt.custom_minimum_size = Vector2(56, 56)
	pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pt.texture = DataRegistry.get_portrait_texture("arthur_quarter")
	pt_frame.add_child(pt)
	hb.add_child(pt_frame)

	var info_vb: VBoxContainer = VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 3)
	hb.add_child(info_vb)

	var status_tag: String = ""
	if ready_cnt > 0:
		status_tag = "  •  ★ %d Ready to Collect!" % ready_cnt
	elif active_cnt > 0:
		status_tag = "  •  ⚑ %d Underway" % active_cnt
	info_vb.add_child(UITheme.make_label(
		"⚑ Fortress Dispatches — Regional Caravans (%d/%d Cleared)%s" % [cleared_cnt, total_cnt, status_tag],
		15,
		UITheme.HP_GREEN if ready_cnt > 0 else UITheme.TEXT_GOLD
	))

	var sub_lbl: Label = UITheme.make_label(
		"Quartermaster Arthur Tally & Vaultkeeper Gideon Ledger coordinate %d regional expeditions. Send idle recruited Stars (%d available) matching Preferred Roles for +35%% Affinity Potch & rare supplies!" % [total_cnt, idle_cnt],
		12,
		UITheme.TEXT_CREAM
	)
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_vb.add_child(sub_lbl)

	var open_b: Button = Button.new()
	open_b.text = ("★ Collect (%d)" % ready_cnt) if ready_cnt > 0 else "⚑ Open Dispatches"
	open_b.custom_minimum_size = Vector2(174, 46)
	UITheme.style_button(open_b, accent_col)
	open_b.add_theme_font_size_override("font_size", 14)
	open_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_dispatch_picking_mission = ""
		_dispatch_draft_squad.clear()
		_dispatch_feedback = ""
		_dispatch_last_report = ""
		_open_dispatches()
	)
	hb.add_child(open_b)
	return card


func _open_dispatches() -> void:
	if _dispatch_picking_mission != "":
		var pick_m: Dictionary = find_caravan_mission(_dispatch_picking_mission)
		if not pick_m.is_empty():
			_render_dispatch_squad_picker(pick_m)
			return
		_dispatch_picking_mission = ""

	_clear()
	var missions: Array[Dictionary] = get_caravan_missions()
	var total_cnt: int = missions.size()
	var cleared_cnt: int = count_cleared_dispatches()
	var active_cnt: int = count_active_dispatches()
	var ready_cnt: int = count_ready_dispatches()
	var available_cnt: int = 0
	for m_cnt in missions:
		var m_cid: String = str(m_cnt.get("id", ""))
		var m_cprog: Dictionary = get_dispatch_progress(m_cid)
		var m_cmin_tier: int = maxi(1, int(m_cnt.get("min_castle_tier", 1)))
		if not bool(m_cprog.get("active", false)) and GameState.castle_tier >= m_cmin_tier:
			available_cnt += 1
	var idle_stars: Array[String] = get_idle_dispatch_star_ids()
	var cur_battles: int = get_dispatch_battles_count()

	_title.text = "⚑ Fortress Dispatches (%d/%d Cleared)  •  Tier %d  •  %d Potch" % [cleared_cnt, total_cnt, GameState.castle_tier, GameState.potch]

	# Quartermaster Arthur Tally & Vaultkeeper Gideon Ledger Command Banner
	var head_card: PanelContainer = PanelContainer.new()
	head_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.11, 0.09, 0.16, 0.96), UITheme.BORDER_GOLD, 6, 2))
	var head_hb: HBoxContainer = HBoxContainer.new()
	head_hb.add_theme_constant_override("separation", 12)
	head_card.add_child(head_hb)

	var duo_hb: HBoxContainer = HBoxContainer.new()
	duo_hb.add_theme_constant_override("separation", 6)
	for host_entry in [
		{"id": "arthur_quarter", "col": Color(0.42, 0.88, 0.56, 1.0)},
		{"id": "gideon_vault", "col": Color(0.98, 0.78, 0.36, 1.0)},
	]:
		var hid: String = str(host_entry["id"])
		var hcol: Color = host_entry["col"] as Color
		var pf: PanelContainer = PanelContainer.new()
		pf.custom_minimum_size = Vector2(60, 60)
		pf.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.05, 0.10, 0.98), hcol, 5, 2))
		var ptr: TextureRect = TextureRect.new()
		ptr.custom_minimum_size = Vector2(52, 52)
		ptr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ptr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ptr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		ptr.texture = DataRegistry.get_portrait_texture(hid)
		pf.add_child(ptr)
		duo_hb.add_child(pf)
	head_hb.add_child(duo_hb)

	var head_vb: VBoxContainer = VBoxContainer.new()
	head_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_vb.add_theme_constant_override("separation", 4)
	head_hb.add_child(head_vb)

	head_vb.add_child(UITheme.make_label(
		"Arthur Tally & Gideon Ledger — Regional Caravan & Recon Desk  •  %d Idle Stars Ready" % idle_stars.size(),
		15,
		UITheme.TEXT_GOLD
	))
	var sub_intro: Label = UITheme.make_label(
		"Deploy idle recruited Stars across Orenthia & Vaelor. Progress advances automatically as you win battles (Total Battles Won: %d). Match all Preferred Roles for a +35%% Affinity Potch Bonus!" % cur_battles,
		12,
		UITheme.TEXT_CREAM
	)
	sub_intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head_vb.add_child(sub_intro)

	var nav_vb: VBoxContainer = VBoxContainer.new()
	nav_vb.add_theme_constant_override("separation", 5)
	var trade_b: Button = Button.new()
	trade_b.text = "← Trade Post"
	UITheme.style_button(trade_b, UITheme.BORDER_GOLD)
	trade_b.add_theme_font_size_override("font_size", 12)
	trade_b.pressed.connect(_open_trade_post)
	nav_vb.add_child(trade_b)
	var war_b: Button = Button.new()
	war_b.text = "→ War Council"
	UITheme.style_button(war_b, Color(0.84, 0.56, 0.98, 1.0))
	war_b.add_theme_font_size_override("font_size", 12)
	war_b.pressed.connect(_open_war_room)
	nav_vb.add_child(war_b)
	head_hb.add_child(nav_vb)
	_body.add_child(head_card)

	# Inline Feedback / Expedition Report Banner
	if _dispatch_feedback != "":
		var fb_card: PanelContainer = PanelContainer.new()
		var fb_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.09, 0.14, 0.12, 0.98), _dispatch_feedback_color, 6, 2)
		fb_sb.content_margin_left = 12
		fb_sb.content_margin_right = 12
		fb_sb.content_margin_top = 8
		fb_sb.content_margin_bottom = 8
		fb_card.add_theme_stylebox_override("panel", fb_sb)
		var fb_vb: VBoxContainer = VBoxContainer.new()
		fb_vb.add_theme_constant_override("separation", 4)
		fb_card.add_child(fb_vb)
		var fb_lbl: Label = UITheme.make_label(_dispatch_feedback, 14, _dispatch_feedback_color)
		fb_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fb_vb.add_child(fb_lbl)
		if _dispatch_last_report != "":
			var rep_lbl: Label = UITheme.make_label("◈ Field Report: " + _dispatch_last_report, 12, UITheme.TEXT_CREAM)
			rep_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			fb_vb.add_child(rep_lbl)
		_body.add_child(fb_card)

	# Filter Tabs
	var filter_row: HBoxContainer = HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 6)
	var filter_defs: Array[Dictionary] = [
		{"id": "all", "label": "All (%d)" % total_cnt, "col": UITheme.BORDER_GOLD},
		{"id": "ready", "label": "Ready (%d)" % ready_cnt, "col": UITheme.HP_GREEN},
		{"id": "active", "label": "Active (%d)" % active_cnt, "col": Color(0.46, 0.78, 0.98, 1.0)},
		{"id": "available", "label": "Available (%d)" % available_cnt, "col": Color(0.98, 0.76, 0.34, 1.0)},
		{"id": "cleared", "label": "Cleared (%d)" % cleared_cnt, "col": Color(0.84, 0.56, 0.98, 1.0)},
	]
	for fd in filter_defs:
		var fid: String = str(fd.get("id", "all"))
		var fcol: Color = fd.get("col", UITheme.BORDER_GOLD) as Color
		var is_sel: bool = (_dispatch_filter == fid)
		var fb: Button = Button.new()
		fb.text = str(fd.get("label", fid))
		UITheme.style_button(fb, fcol if is_sel else Color(0.38, 0.35, 0.46, 0.90))
		fb.add_theme_font_size_override("font_size", 13)
		if is_sel:
			fb.add_theme_color_override("font_color", fcol)
		var cap_fid: String = fid
		fb.pressed.connect(func() -> void:
			_dispatch_filter = cap_fid
			_open_dispatches()
		)
		filter_row.add_child(fb)
	_body.add_child(filter_row)

	# Mission Cards
	var shown_cnt: int = 0
	for mission in missions:
		var mid: String = str(mission.get("id", ""))
		var m_title: String = str(mission.get("title", mid))
		var m_region: String = str(mission.get("region", "Silver-Weir Basin"))
		var host_id: String = str(mission.get("host_star_id", "arthur_quarter"))
		var host_name: String = str(mission.get("host_name", "Quartermaster Arthur Tally"))
		var min_tier: int = maxi(1, int(mission.get("min_castle_tier", 1)))
		var req_b: int = maxi(1, int(mission.get("battles_required", 2)))
		var squad_size: int = maxi(1, int(mission.get("squad_size", 2)))
		var base_potch: int = maxi(0, int(mission.get("potch_reward", 0)))
		var bonus_potch: int = int(round(float(base_potch) * DISPATCH_AFFINITY_BONUS_RATE))
		var briefing: String = str(mission.get("briefing", ""))
		var pref_roles: Array[String] = _get_mission_preferred_roles(mission)

		var prog: Dictionary = get_dispatch_progress(mid)
		var is_active: bool = bool(prog.get("active", false))
		var is_ready: bool = bool(prog.get("ready", false))
		var is_cleared: bool = bool(prog.get("cleared", false))
		var done_b: int = int(prog.get("done_battles", 0))
		var has_aff: bool = bool(prog.get("affinity", false))
		var assigned_squad_v: Variant = prog.get("squad", [])
		var assigned_squad: Array = assigned_squad_v as Array if typeof(assigned_squad_v) == TYPE_ARRAY else []
		var tier_ok: bool = GameState.castle_tier >= min_tier

		if _dispatch_filter == "ready" and not is_ready:
			continue
		if _dispatch_filter == "active" and not is_active:
			continue
		if _dispatch_filter == "available" and (is_active or not tier_ok):
			continue
		if _dispatch_filter == "cleared" and not is_cleared:
			continue
		shown_cnt += 1

		var tier_col: Color = _dispatch_tier_color(min_tier)
		var tier_bg: Color = _dispatch_tier_bg(min_tier)
		var card_border: Color = UITheme.HP_GREEN if is_ready else (Color(0.46, 0.78, 0.98, 1.0) if is_active else (tier_col if tier_ok else Color(0.35, 0.33, 0.42, 0.85)))
		var card_bg: Color = Color(0.09, 0.16, 0.12, 0.98) if is_ready else (Color(0.09, 0.12, 0.18, 0.97) if is_active else Color(0.10, 0.09, 0.14, 0.95))

		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(card_bg, card_border, 6, 2))
		var card_hb: HBoxContainer = HBoxContainer.new()
		card_hb.add_theme_constant_override("separation", 12)
		card.add_child(card_hb)

		# Left Column: Tier Pill + Host Portrait
		var left_vb: VBoxContainer = VBoxContainer.new()
		left_vb.add_theme_constant_override("separation", 5)
		left_vb.custom_minimum_size = Vector2(96, 0)
		card_hb.add_child(left_vb)

		var tier_pill: PanelContainer = PanelContainer.new()
		var tsb: StyleBoxFlat = UITheme.make_panel_style(tier_bg, tier_col, 4, 1)
		tsb.content_margin_left = 4
		tsb.content_margin_right = 4
		tsb.content_margin_top = 2
		tsb.content_margin_bottom = 2
		tier_pill.add_theme_stylebox_override("panel", tsb)
		var tlbl: Label = UITheme.make_label("TIER %d" % min_tier, 12, tier_col)
		tlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tier_pill.add_child(tlbl)
		left_vb.add_child(tier_pill)

		var h_frame: PanelContainer = PanelContainer.new()
		h_frame.custom_minimum_size = Vector2(68, 68)
		h_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.05, 0.09, 0.96), tier_col, 5, 1))
		var h_pt: TextureRect = TextureRect.new()
		h_pt.custom_minimum_size = Vector2(60, 60)
		h_pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		h_pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		h_pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		h_pt.texture = DataRegistry.get_portrait_texture(host_id)
		h_frame.add_child(h_pt)
		left_vb.add_child(h_frame)

		var h_lbl: Label = UITheme.make_label(host_name.replace("Quartermaster ", "").replace("Vaultkeeper ", ""), 12, UITheme.TEXT_CREAM)
		h_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		left_vb.add_child(h_lbl)

		# Center Column: Mission Info, Roles, Rewards & Live Progress Bar
		var info_vb: VBoxContainer = VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 4)
		card_hb.add_child(info_vb)

		var title_hb: HBoxContainer = HBoxContainer.new()
		title_hb.add_theme_constant_override("separation", 8)
		var state_badge: String = ""
		if is_ready:
			state_badge = "  [★ SPOILS READY]"
		elif is_active:
			state_badge = "  [⚑ ACTIVE]"
		elif is_cleared:
			state_badge = "  [✓ CLEARED]"
		var name_lbl: Label = UITheme.make_label("%s%s" % [m_title, state_badge], 15, UITheme.HP_GREEN if is_ready else (UITheme.TEXT_GOLD if tier_ok else UITheme.TEXT_MUTED))
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_hb.add_child(name_lbl)
		title_hb.add_child(UITheme.make_label("◈ %s" % m_region, 12, tier_col))
		info_vb.add_child(title_hb)

		var brief_lbl: Label = UITheme.make_label(briefing, 12, UITheme.TEXT_CREAM)
		brief_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_vb.add_child(brief_lbl)

		var role_caps: Array[String] = []
		for pr in pref_roles:
			role_caps.append(pr.capitalize())
		var req_line: Label = UITheme.make_label(
			"Squad: %d Idle Stars  •  Duration: %d Battles  •  Preferred Roles: %s (+35%% Affinity = +%d Potch)" % [
				squad_size, req_b, " + ".join(role_caps), bonus_potch
			],
			12,
			Color(0.86, 0.92, 0.98, 1.0)
		)
		req_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_vb.add_child(req_line)

		# Rewards Strip (Potch + Reward Item Chips)
		var rew_flow: HFlowContainer = HFlowContainer.new()
		rew_flow.add_theme_constant_override("h_separation", 6)
		rew_flow.add_theme_constant_override("v_separation", 4)

		var potch_chip: PanelContainer = PanelContainer.new()
		var pcsb: StyleBoxFlat = UITheme.make_panel_style(Color(0.20, 0.16, 0.06, 0.94), UITheme.BORDER_GOLD, 4, 1)
		pcsb.content_margin_left = 10
		pcsb.content_margin_right = 10
		pcsb.content_margin_top = 2
		pcsb.content_margin_bottom = 2
		potch_chip.add_theme_stylebox_override("panel", pcsb)
		var potch_chip_txt: String = "◈ %d Potch (+%d Affinity)" % [base_potch, bonus_potch]
		potch_chip.add_child(UITheme.make_label(potch_chip_txt, 12, UITheme.TEXT_GOLD))
		rew_flow.add_child(potch_chip)

		var rew_items_v: Variant = mission.get("reward_items", [])
		if typeof(rew_items_v) == TYPE_ARRAY:
			for ri_v in (rew_items_v as Array):
				if typeof(ri_v) != TYPE_DICTIONARY:
					continue
				var ri: Dictionary = ri_v as Dictionary
				var iid: String = str(ri.get("item_id", ""))
				var qty: int = maxi(1, int(ri.get("qty", 1)))
				var idef_v: Variant = DataRegistry.items.get(iid, {})
				var iname: String = str((idef_v as Dictionary).get("name", iid)) if typeof(idef_v) == TYPE_DICTIONARY else iid
				var ichip: PanelContainer = PanelContainer.new()
				var icsb: StyleBoxFlat = UITheme.make_panel_style(Color(0.11, 0.14, 0.20, 0.94), Color(0.54, 0.78, 0.96, 1.0), 4, 1)
				icsb.content_margin_left = 10
				icsb.content_margin_right = 10
				icsb.content_margin_top = 2
				icsb.content_margin_bottom = 2
				ichip.add_theme_stylebox_override("panel", icsb)
				ichip.add_child(UITheme.make_label("%s ×%d" % [iname, qty], 12, Color(0.82, 0.92, 1.0, 1.0)))
				rew_flow.add_child(ichip)
		info_vb.add_child(rew_flow)

		# Live Progress Bar & Deployed Squad Row when Active
		if is_active:
			var sq_names: Array[String] = []
			for sid_v in assigned_squad:
				var sid_s: String = str(sid_v)
				sq_names.append(str(DataRegistry.get_star(sid_s).get("name", sid_s)))
			var sq_str: String = ", ".join(sq_names) if not sq_names.is_empty() else "Expedition Squad"
			var aff_str: String = "  •  ★ +35% Affinity Bonus Active!" if has_aff else ""
			info_vb.add_child(UITheme.make_label(
				"Deployed Squad: %s%s" % [sq_str, aff_str],
				12,
				UITheme.HP_GREEN if has_aff else Color(0.76, 0.88, 0.98, 1.0)
			))

			var prog_hb: HBoxContainer = HBoxContainer.new()
			prog_hb.add_theme_constant_override("separation", 10)
			var pbar: ProgressBar = ProgressBar.new()
			pbar.custom_minimum_size = Vector2(240, 16)
			pbar.min_value = 0.0
			pbar.max_value = float(req_b)
			pbar.value = float(done_b)
			pbar.show_percentage = false
			var pbg: StyleBoxFlat = StyleBoxFlat.new()
			pbg.bg_color = Color(0.06, 0.05, 0.10, 0.96)
			pbg.border_color = Color(0.36, 0.34, 0.46, 0.90)
			pbg.set_border_width_all(1)
			pbg.set_corner_radius_all(4)
			var pfill: StyleBoxFlat = StyleBoxFlat.new()
			pfill.bg_color = UITheme.HP_GREEN if is_ready else Color(0.42, 0.76, 0.98, 1.0)
			pfill.set_corner_radius_all(3)
			pbar.add_theme_stylebox_override("background", pbg)
			pbar.add_theme_stylebox_override("fill", pfill)
			prog_hb.add_child(pbar)
			prog_hb.add_child(UITheme.make_label(
				"Battles Won: %d / %d" % [done_b, req_b],
				12,
				UITheme.HP_GREEN if is_ready else UITheme.TEXT_GOLD
			))
			info_vb.add_child(prog_hb)

		# Right Column: Action Buttons
		var act_vb: VBoxContainer = VBoxContainer.new()
		act_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		act_vb.add_theme_constant_override("separation", 6)
		act_vb.custom_minimum_size = Vector2(194, 0)
		card_hb.add_child(act_vb)

		var cap_mid: String = mid
		if is_ready:
			var col_b: Button = Button.new()
			col_b.text = "★ Collect Expedition Spoils!"
			col_b.custom_minimum_size = Vector2(190, 52)
			UITheme.style_button(col_b, UITheme.HP_GREEN)
			col_b.add_theme_font_size_override("font_size", 13)
			col_b.pressed.connect(func() -> void:
				var res: Dictionary = collect_dispatch_mission(cap_mid)
				if bool(res.get("ok", false)):
					_dispatch_feedback = str(res.get("message", "Collected!"))
					_dispatch_feedback_color = UITheme.HP_GREEN
					_dispatch_last_report = str(res.get("success_report", ""))
				else:
					AudioManager.play_sfx("sfx_error")
					_dispatch_feedback = str(res.get("reason", "Cannot collect spoils."))
					_dispatch_feedback_color = UITheme.HP_DANGER
					_dispatch_last_report = ""
				_open_dispatches()
			)
			act_vb.add_child(col_b)
		elif is_active:
			var wait_b: Button = Button.new()
			wait_b.text = "• Underway\nBattles Won: %d / %d" % [done_b, req_b]
			wait_b.custom_minimum_size = Vector2(190, 52)
			wait_b.disabled = true
			UITheme.style_button(wait_b, Color(0.40, 0.56, 0.76, 0.85))
			wait_b.add_theme_font_size_override("font_size", 12)
			act_vb.add_child(wait_b)
		elif not tier_ok:
			var lock_b: Button = Button.new()
			lock_b.text = "× Castle Tier %d\n(Now Tier %d)" % [min_tier, GameState.castle_tier]
			lock_b.custom_minimum_size = Vector2(190, 52)
			lock_b.disabled = true
			UITheme.style_button(lock_b, Color(0.36, 0.34, 0.44, 0.85))
			lock_b.add_theme_font_size_override("font_size", 12)
			act_vb.add_child(lock_b)
		else:
			var auto_squad: Array[String] = auto_assign_dispatch_squad(mid)
			var can_auto: bool = auto_squad.size() == squad_size
			var auto_aff: bool = _has_dispatch_affinity(mission, auto_squad) if can_auto else false

			var auto_b: Button = Button.new()
			auto_b.custom_minimum_size = Vector2(190, 44)
			if can_auto:
				auto_b.text = "★ Auto-Assign Best Squad\n(%s)" % ("+35% Affinity!" if auto_aff else "%d Idle Stars" % squad_size)
				UITheme.style_button(auto_b, UITheme.BORDER_GOLD if auto_aff else tier_col)
				auto_b.add_theme_font_size_override("font_size", 12)
				auto_b.pressed.connect(func() -> void:
					var best: Array[String] = auto_assign_dispatch_squad(cap_mid)
					var res: Dictionary = start_dispatch_mission(cap_mid, best)
					if bool(res.get("ok", false)):
						_dispatch_feedback = str(res.get("message", "Dispatched!"))
						_dispatch_feedback_color = UITheme.TEXT_GOLD
						_dispatch_last_report = ""
					else:
						AudioManager.play_sfx("sfx_error")
						_dispatch_feedback = str(res.get("reason", "Cannot launch dispatch."))
						_dispatch_feedback_color = UITheme.HP_DANGER
						_dispatch_last_report = ""
					_open_dispatches()
				)
			else:
				auto_b.text = "Need %d Idle Stars\n(Have %d)" % [squad_size, idle_stars.size()]
				auto_b.disabled = true
				UITheme.style_button(auto_b, Color(0.36, 0.34, 0.44, 0.85))
				auto_b.add_theme_font_size_override("font_size", 12)
			act_vb.add_child(auto_b)

			var pick_b: Button = Button.new()
			pick_b.text = "◆ Pick Custom Squad"
			pick_b.custom_minimum_size = Vector2(190, 32)
			pick_b.disabled = not can_auto
			UITheme.style_button(pick_b, Color(0.54, 0.78, 0.96, 1.0) if can_auto else Color(0.34, 0.32, 0.42, 0.80))
			pick_b.add_theme_font_size_override("font_size", 12)
			pick_b.pressed.connect(func() -> void:
				AudioManager.play_sfx("sfx_cursor")
				_dispatch_picking_mission = cap_mid
				_dispatch_draft_squad.clear()
				_open_dispatches()
			)
			act_vb.add_child(pick_b)

		_body.add_child(card)

	if shown_cnt == 0:
		_body.add_child(UITheme.make_label("No fortress dispatches match this filter.", 14, UITheme.TEXT_MUTED))


func _render_dispatch_squad_picker(mission: Dictionary) -> void:
	_clear()
	var mid: String = str(mission.get("id", ""))
	var m_title: String = str(mission.get("title", mid))
	var squad_size: int = maxi(1, int(mission.get("squad_size", 2)))
	var req_b: int = maxi(1, int(mission.get("battles_required", 2)))
	var base_potch: int = maxi(0, int(mission.get("potch_reward", 0)))
	var bonus_potch: int = int(round(float(base_potch) * DISPATCH_AFFINITY_BONUS_RATE))
	var pref_roles: Array[String] = _get_mission_preferred_roles(mission)
	var idle_ids: Array[String] = get_idle_dispatch_star_ids()

	# Clean any stale draft selections that are no longer idle
	var valid_draft: Array[String] = []
	for sid in _dispatch_draft_squad:
		if idle_ids.has(sid) and not valid_draft.has(sid) and valid_draft.size() < squad_size:
			valid_draft.append(sid)
	_dispatch_draft_squad = valid_draft

	var has_aff: bool = _has_dispatch_affinity(mission, _dispatch_draft_squad)
	var ready_launch: bool = _dispatch_draft_squad.size() == squad_size

	_title.text = "◆ Assign Squad — %s (%d / %d Selected)" % [m_title, _dispatch_draft_squad.size(), squad_size]

	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	var back_b: Button = Button.new()
	back_b.text = "← Back to Dispatches"
	UITheme.style_button(back_b)
	back_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_cancel")
		_dispatch_picking_mission = ""
		_dispatch_draft_squad.clear()
		_open_dispatches()
	)
	top_bar.add_child(back_b)

	var fill_b: Button = Button.new()
	fill_b.text = "★ Auto-Assign Best Squad"
	UITheme.style_button(fill_b, UITheme.BORDER_GOLD)
	fill_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_cursor")
		_dispatch_draft_squad = auto_assign_dispatch_squad(mid)
		_open_dispatches()
	)
	top_bar.add_child(fill_b)

	var clr_b: Button = Button.new()
	clr_b.text = "Clear"
	UITheme.style_button(clr_b, UITheme.BORDER_CRIMSON)
	clr_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_cancel")
		_dispatch_draft_squad.clear()
		_open_dispatches()
	)
	top_bar.add_child(clr_b)

	var spc: Control = Control.new()
	spc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(spc)

	var launch_b: Button = Button.new()
	launch_b.text = "⚑ Launch Expedition!" if ready_launch else "Pick %d More Star(s)" % (squad_size - _dispatch_draft_squad.size())
	launch_b.disabled = not ready_launch
	UITheme.style_button(launch_b, UITheme.HP_GREEN if ready_launch else Color(0.36, 0.34, 0.44, 0.85))
	launch_b.pressed.connect(func() -> void:
		var chosen_copy: Array[String] = _dispatch_draft_squad.duplicate()
		var res: Dictionary = start_dispatch_mission(mid, chosen_copy)
		_dispatch_picking_mission = ""
		_dispatch_draft_squad.clear()
		if bool(res.get("ok", false)):
			_dispatch_feedback = str(res.get("message", "Dispatched!"))
			_dispatch_feedback_color = UITheme.TEXT_GOLD
			_dispatch_last_report = ""
		else:
			AudioManager.play_sfx("sfx_error")
			_dispatch_feedback = str(res.get("reason", "Cannot launch dispatch."))
			_dispatch_feedback_color = UITheme.HP_DANGER
			_dispatch_last_report = ""
		_open_dispatches()
	)
	top_bar.add_child(launch_b)
	_body.add_child(top_bar)

	# Briefing & Affinity Preview Card
	var role_caps: Array[String] = []
	for pr in pref_roles:
		role_caps.append(pr.capitalize())
	var info_card: PanelContainer = PanelContainer.new()
	info_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.11, 0.09, 0.16, 0.96), UITheme.HP_GREEN if has_aff else UITheme.BORDER_GOLD, 6, 2))
	var ivb: VBoxContainer = VBoxContainer.new()
	ivb.add_theme_constant_override("separation", 4)
	info_card.add_child(ivb)
	ivb.add_child(UITheme.make_label(
		"%s  •  Duration: %d Battles  •  Preferred Roles: %s" % [m_title, req_b, " + ".join(role_caps)],
		14, UITheme.TEXT_GOLD
	))
	var aff_lbl: Label = UITheme.make_label(
		("★ +35%% AFFINITY BONUS READY! Projected Potch: %d (+%d Bonus)" % [base_potch + bonus_potch, bonus_potch]) if has_aff else ("Include %s idle Stars to unlock +35%% Affinity (+%d Bonus Potch)." % [" + ".join(role_caps), bonus_potch]),
		13,
		UITheme.HP_GREEN if has_aff else UITheme.TEXT_CREAM
	)
	aff_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ivb.add_child(aff_lbl)
	_body.add_child(info_card)

	# Sort idle Stars so Preferred-Role Stars appear at the top
	var sorted_idle: Array[String] = []
	for sid in idle_ids:
		var srole: String = str(DataRegistry.get_star(sid).get("role", "")).to_lower()
		if pref_roles.has(srole):
			sorted_idle.append(sid)
	for sid in idle_ids:
		if not sorted_idle.has(sid):
			sorted_idle.append(sid)

	if sorted_idle.is_empty():
		_body.add_child(UITheme.make_label("No idle recruited Stars are currently available outside your active battle party.", 14, UITheme.TEXT_MUTED))
		return

	for sid in sorted_idle:
		var sdef: Dictionary = DataRegistry.get_star(sid)
		var sname: String = str(sdef.get("name", sid))
		var stitle: String = str(sdef.get("title", ""))
		var srole: String = str(sdef.get("role", "support")).to_lower()
		var is_pref: bool = pref_roles.has(srole)
		var is_sel: bool = _dispatch_draft_squad.has(sid)

		var scard: PanelContainer = PanelContainer.new()
		var sborder: Color = UITheme.HP_GREEN if is_sel else (UITheme.BORDER_GOLD if is_pref else Color(0.36, 0.34, 0.44, 0.85))
		scard.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.10, 0.14, 0.12, 0.96) if is_sel else Color(0.10, 0.09, 0.14, 0.94), sborder, 5, 2 if is_sel else 1))
		var shb: HBoxContainer = HBoxContainer.new()
		shb.add_theme_constant_override("separation", 10)
		scard.add_child(shb)

		var pt: TextureRect = TextureRect.new()
		pt.custom_minimum_size = Vector2(46, 46)
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pt.texture = DataRegistry.get_portrait_texture(sid)
		shb.add_child(pt)

		var svb: VBoxContainer = VBoxContainer.new()
		svb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		svb.add_theme_constant_override("separation", 2)
		shb.add_child(svb)

		var pref_tag: String = "  [★ PREFERRED ROLE]" if is_pref else ""
		svb.add_child(UITheme.make_label(
			"%s — %s%s" % [sname, srole.capitalize(), pref_tag],
			14,
			UITheme.HP_GREEN if is_sel else (UITheme.TEXT_GOLD if is_pref else UITheme.TEXT_CREAM)
		))
		svb.add_child(UITheme.make_label(stitle, 12, UITheme.TEXT_MUTED))

		var tog_b: Button = Button.new()
		tog_b.custom_minimum_size = Vector2(126, 36)
		if is_sel:
			tog_b.text = "✓ Selected"
			UITheme.style_button(tog_b, UITheme.HP_GREEN)
		else:
			tog_b.text = "+ Select"
			tog_b.disabled = _dispatch_draft_squad.size() >= squad_size
			UITheme.style_button(tog_b, UITheme.BORDER_GOLD if is_pref else Color(0.45, 0.42, 0.56, 0.90))
		var cap_sid: String = sid
		tog_b.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_cursor")
			if _dispatch_draft_squad.has(cap_sid):
				_dispatch_draft_squad.erase(cap_sid)
			elif _dispatch_draft_squad.size() < squad_size:
				_dispatch_draft_squad.append(cap_sid)
			_open_dispatches()
		)
		shb.add_child(tog_b)
		_body.add_child(scard)


# ==============================================================================
# HALL OF EMBERS — 24 CAMPAIGN ACHIEVEMENTS & MEDALS
# ==============================================================================

const HALL_OF_EMBERS_ACHIEVEMENT_IDS: Array[String] = [
	"ach_red_lantern_leap",
	"ach_raise_banner",
	"ach_night_raid_victory",
	"ach_shatter_covenant",
	"ach_true_ending_108",
	"ach_tactician_victory",
	"ach_heaven_36",
	"ach_stars_108",
	"ach_bonds_18",
	"ach_bonds_108",
	"ach_arena_sovereign",
	"ach_bounty_legend_12",
	"ach_war_commander_8",
	"ach_duelist_master_7",
	"ach_iron_skillet_6",
	"ach_master_angler_16",
	"ach_rune_delver_11",
	"ach_stone_chronicler_14",
	"ach_old_books_12",
	"ach_suggestion_box_48",
	"ach_standing_ovation_4",
	"ach_master_crafter_18",
	"ach_guild_dispatcher_12",
	"ach_starlight_forgemaster",
]


static func get_achievements() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for a_v in DataRegistry.achievements:
		if typeof(a_v) == TYPE_DICTIONARY:
			out.append(a_v as Dictionary)
	return out


static func get_achievements_total() -> int:
	return 24 if DataRegistry.achievements.is_empty() else DataRegistry.achievements.size()


static func _is_truthy_achievement_flag(val: Variant) -> bool:
	match typeof(val):
		TYPE_BOOL:
			return val as bool
		TYPE_INT:
			return int(val) != 0
		TYPE_FLOAT:
			return float(val) != 0.0
		TYPE_STRING:
			return not str(val).is_empty()
		_:
			return val != null


static func _count_heaven_stars_recruited() -> int:
	var cnt: int = 0
	for s_v in DataRegistry.stars_ordered:
		if typeof(s_v) != TYPE_DICTIONARY:
			continue
		var s: Dictionary = s_v as Dictionary
		var tier_s: String = str(s.get("tier", "")).to_lower()
		var snum: int = int(s.get("star_number", 999))
		if tier_s == "heaven" or snum <= 36:
			var sid: String = str(s.get("id", ""))
			if sid != "" and GameState.recruited_stars.has(sid):
				cnt += 1
	return mini(36, cnt)


static func _count_forged_star_bonds_all() -> int:
	var cnt: int = 0
	for s_v in DataRegistry.stars_ordered:
		if typeof(s_v) != TYPE_DICTIONARY:
			continue
		var s: Dictionary = s_v as Dictionary
		var sid: String = str(s.get("id", ""))
		if sid == "":
			continue
		var has_bond: bool = (
			GameState.get_bond_bonus(sid) > 0.0
			or GameState.has_flag("flag_bond_" + sid + "_max")
			or GameState.has_flag("played_bond_bond_" + sid)
			or GameState.has_flag("played_scene_bond_" + sid)
			or (sid == "kaelen" and (
				GameState.has_flag("flag_bond_kaelen_willow_max")
				or GameState.has_flag("played_bond_bond_kaelen_willow")
				or GameState.has_flag("played_scene_bond_kaelen_willow")
			))
		)
		if has_bond:
			cnt += 1
	return mini(108, cnt)


static func _count_cleared_arena_trials_static() -> int:
	var cleared: int = 0
	for trial_idx in range(1, 5):
		if GameState.has_flag("flag_arena_trial_%d" % trial_idx):
			cleared += 1
	return cleared


static func _count_won_wars_static() -> int:
	var won: Dictionary = {}
	for i in range(1, 9):
		var wid: String = "war_%02d" % i
		if GameState.completed_wars.has(wid) or GameState.has_flag("flag_" + wid + "_completed"):
			won[wid] = true
	for k_v in GameState.completed_wars.keys():
		var wk: String = str(k_v)
		if wk != "" and _is_truthy_achievement_flag(GameState.completed_wars.get(wk, false)):
			won[wk] = true
	return mini(8, won.size())


static func _count_won_duels_static() -> int:
	var won: Dictionary = {}
	for i in range(1, 8):
		var did: String = "duel_%02d" % i
		var is_won: bool = (
			GameState.completed_duels.has(did)
			or GameState.has_flag("flag_" + did + "_won")
			or GameState.has_flag("flag_" + did + "_completed")
			or GameState.has_flag("flag_" + did + "_resolved")
		)
		if not is_won:
			if did == "duel_04" and GameState.has_flag("flag_duel_04_parley_completed"):
				is_won = true
			elif did == "duel_06" and GameState.has_flag("flag_duel_06_cassian_honored"):
				is_won = true
			elif did == "duel_07" and GameState.has_flag("flag_duel_07_curse_shattered"):
				is_won = true
		if is_won:
			won[did] = true
	for k_v in GameState.completed_duels.keys():
		var dk: String = str(k_v)
		if dk != "" and _is_truthy_achievement_flag(GameState.completed_duels.get(dk, false)):
			won[dk] = true
	return mini(7, won.size())


static func _count_caught_fish_static() -> int:
	var caught: Dictionary = {}
	for fk_v in GameState.flags.keys():
		var fk: String = str(fk_v)
		if fk.begins_with("fish_caught_") and _is_truthy_achievement_flag(GameState.flags.get(fk, false)):
			var fid: String = fk.trim_prefix("fish_caught_")
			if fid != "":
				caught[fid] = true
	return mini(16, caught.size())


static func _count_solved_puzzles_static() -> int:
	var solved: Dictionary = {}
	for fk_v in GameState.flags.keys():
		var fk: String = str(fk_v)
		if fk.begins_with("flag_puzzle_") and fk.ends_with("_solved") and _is_truthy_achievement_flag(GameState.flags.get(fk, false)):
			solved[fk] = true
	return mini(11, solved.size())


static func _count_read_plaques_static() -> int:
	var plaques: Dictionary = {}
	for fk_v in GameState.flags.keys():
		var fk: String = str(fk_v)
		if fk.begins_with("read_plaque_") and _is_truthy_achievement_flag(GameState.flags.get(fk, false)):
			plaques[fk.trim_prefix("read_plaque_")] = true
		elif fk.begins_with("flag_plaque_") and _is_truthy_achievement_flag(GameState.flags.get(fk, false)):
			plaques[fk.trim_prefix("flag_plaque_")] = true
	return mini(14, plaques.size())


static func _count_read_letters_static() -> int:
	var letters: Dictionary = {}
	for fk_v in GameState.flags.keys():
		var fk: String = str(fk_v)
		if fk.begins_with("flag_letter_read_") and _is_truthy_achievement_flag(GameState.flags.get(fk, false)):
			var lid: String = fk.trim_prefix("flag_letter_read_")
			if lid != "":
				letters[lid] = true
	return mini(48, letters.size())


static func _count_cleared_theater_static() -> int:
	var plays: Dictionary = {}
	if not DataRegistry.theater_plays.is_empty():
		for p_v in DataRegistry.theater_plays:
			if typeof(p_v) != TYPE_DICTIONARY:
				continue
			var pid: String = str((p_v as Dictionary).get("id", ""))
			if pid != "" and GameState.has_flag("flag_theater_cleared_" + pid):
				plays[pid] = true
	for fk_v in GameState.flags.keys():
		var fk: String = str(fk_v)
		if fk.begins_with("flag_theater_cleared_") and _is_truthy_achievement_flag(GameState.flags.get(fk, false)):
			var pid2: String = fk.trim_prefix("flag_theater_cleared_")
			if pid2 != "":
				plays[pid2] = true
	return mini(4, plays.size())


static func _has_lv16_tempered_weapon() -> bool:
	for sid_v in GameState.roster_state.keys():
		var sid: String = str(sid_v)
		var st_v: Variant = GameState.roster_state.get(sid, {})
		if typeof(st_v) != TYPE_DICTIONARY:
			continue
		var st: Dictionary = st_v as Dictionary
		var wlv: int = int(st.get("weapon_level", 1))
		if wlv >= GameState.MAX_WEAPON_LEVEL:
			var temper_val: String = str(st.get("temper", GameState.flags.get("temper_" + sid, ""))).strip_edges()
			if temper_val != "":
				return true
	return false


static func _get_forge_peak_progress_text() -> String:
	var best_lv: int = 1
	var best_tempered: bool = false
	for sid_v in GameState.roster_state.keys():
		var sid: String = str(sid_v)
		var st_v: Variant = GameState.roster_state.get(sid, {})
		if typeof(st_v) != TYPE_DICTIONARY:
			continue
		var st: Dictionary = st_v as Dictionary
		var wlv: int = int(st.get("weapon_level", 1))
		var has_t: bool = str(st.get("temper", GameState.flags.get("temper_" + sid, ""))).strip_edges() != ""
		if wlv >= GameState.MAX_WEAPON_LEVEL and has_t:
			return "Lv.16 / 16 • Tempered ✓"
		if wlv > best_lv or (wlv == best_lv and has_t and not best_tempered):
			best_lv = wlv
			best_tempered = has_t
	return "Highest Weapon: Lv.%d / 16 (%s)" % [best_lv, "Tempered" if best_tempered else "Untempered"]


static func is_achievement_unlocked(ach_id: String) -> bool:
	var cur_ch_idx: int = _get_chapter_order_index(GameState.current_chapter)
	match ach_id:
		# Story & Endings (6)
		"ach_red_lantern_leap":
			return (
				GameState.has_flag("flag_leapt_red_lantern_gorge")
				or GameState.has_flag("flag_red_lantern_escape")
				or GameState.has_flag("flag_prologue_massacre_witnessed")
				or GameState.has_flag("flag_willow_pact_sworn")
				or cur_ch_idx >= 1
			)
		"ach_raise_banner":
			return (
				GameState.castle_tier >= 1
				or GameState.has_flag("flag_fortress_claimed")
				or GameState.has_flag("flag_fortress_alabaster_claimed")
				or GameState.has_flag("flag_castle_tier_1_unlocked")
				or cur_ch_idx >= 5
			)
		"ach_night_raid_victory":
			return (
				GameState.has_flag("flag_night_raid_completed")
				or GameState.has_flag("flag_malakor_raid_won")
				or GameState.has_flag("flag_malakor_defeated")
				or GameState.defeated_bosses.has("boss_malakor_vanguard")
				or cur_ch_idx >= 12
			)
		"ach_shatter_covenant":
			return (
				GameState.has_flag("flag_covenant_shade_defeated")
				or GameState.defeated_bosses.has("boss_covenant_shade")
				or cur_ch_idx >= 19
			)
		"ach_true_ending_108":
			if GameState.ending_unlocked == "ending_true_108" or GameState.has_flag("flag_ending_true_108_unlocked"):
				return true
			var spared_soren: bool = (
				GameState.has_flag("flag_true_ending_mercy")
				or GameState.has_flag("flag_duel_07_curse_shattered")
				or GameState.soren_mercy_defends >= 3
			)
			var finished_campaign: bool = (
				GameState.has_flag("flag_game_completed")
				or GameState.has_flag("flag_covenant_shade_defeated")
				or GameState.defeated_bosses.has("boss_covenant_shade")
				or cur_ch_idx >= 19
			)
			return GameState.is_all_108_stars_recruited() and spared_soren and finished_campaign
		"ach_tactician_victory":
			if GameState.has_flag("flag_tactician_victory"):
				return true
			var is_tact: bool = str(GameState.difficulty).to_lower() == "tactician"
			var campaign_cleared: bool = (
				GameState.has_flag("flag_game_completed")
				or GameState.ending_unlocked != ""
				or GameState.has_flag("flag_covenant_shade_defeated")
				or GameState.defeated_bosses.has("boss_covenant_shade")
				or cur_ch_idx >= 19
			)
			return is_tact and campaign_cleared

		# Stars & Bonds (4)
		"ach_heaven_36":
			return _count_heaven_stars_recruited() >= 36
		"ach_stars_108":
			return GameState.get_star_count() >= 108
		"ach_bonds_18":
			return _count_forged_star_bonds_all() >= 18
		"ach_bonds_108":
			return _count_forged_star_bonds_all() >= 108

		# Combat, War & Duels (4)
		"ach_arena_sovereign":
			return _count_cleared_arena_trials_static() >= 4 or GameState.has_flag("flag_sovereign_champion_banner")
		"ach_bounty_legend_12":
			return count_cleared_bounties() >= 12
		"ach_war_commander_8":
			return _count_won_wars_static() >= 8
		"ach_duelist_master_7":
			return _count_won_duels_static() >= 7

		# Castle Craft & Exploration (10)
		"ach_iron_skillet_6":
			return GameState.cooking_wins >= 6
		"ach_master_angler_16":
			return _count_caught_fish_static() >= 16
		"ach_rune_delver_11":
			return _count_solved_puzzles_static() >= 11
		"ach_stone_chronicler_14":
			return _count_read_plaques_static() >= 14
		"ach_old_books_12":
			return count_unlocked_old_books() >= 12
		"ach_suggestion_box_48":
			return _count_read_letters_static() >= 48
		"ach_standing_ovation_4":
			return _count_cleared_theater_static() >= 4
		"ach_master_crafter_18":
			return count_crafted_recipes() >= 18
		"ach_guild_dispatcher_12":
			return count_cleared_dispatches() >= 12
		"ach_starlight_forgemaster":
			return _has_lv16_tempered_weapon()

		_:
			return false


static func evaluate_all_achievements() -> Dictionary:
	var results: Dictionary = {}
	var achs: Array[Dictionary] = get_achievements()
	if not achs.is_empty():
		for a_def in achs:
			var aid: String = str(a_def.get("id", ""))
			if aid != "":
				results[aid] = is_achievement_unlocked(aid)
	else:
		for aid in HALL_OF_EMBERS_ACHIEVEMENT_IDS:
			results[aid] = is_achievement_unlocked(aid)
	return results


static func count_unlocked_achievements() -> int:
	var eval_map: Dictionary = evaluate_all_achievements()
	var cnt: int = 0
	for k_v in eval_map.keys():
		if bool(eval_map.get(k_v, false)):
			cnt += 1
	return cnt


static func get_achievement_progress_text(ach_id: String) -> String:
	match ach_id:
		"ach_red_lantern_leap":
			return "Completed" if is_achievement_unlocked(ach_id) else "Prologue Pending"
		"ach_raise_banner":
			return "Fortress Tier %d" % GameState.castle_tier if is_achievement_unlocked(ach_id) else "Fortress Unclaimed"
		"ach_night_raid_victory":
			return "Iron Vanguard Broken" if is_achievement_unlocked(ach_id) else "Chapter 11 Raid Pending"
		"ach_shatter_covenant":
			return "Covenant Vanquished" if is_achievement_unlocked(ach_id) else "Vault of Covenants Pending"
		"ach_true_ending_108":
			return "True Ending Achieved" if is_achievement_unlocked(ach_id) else "Stars: %d / 108" % GameState.get_star_count()
		"ach_tactician_victory":
			return "Tactician Cleared" if is_achievement_unlocked(ach_id) else "Difficulty: %s" % str(GameState.difficulty).capitalize()
		"ach_heaven_36":
			return "%d / 36 Heaven Stars" % _count_heaven_stars_recruited()
		"ach_stars_108":
			return "%d / 108 Stars" % mini(108, GameState.get_star_count())
		"ach_bonds_18":
			return "%d / 18 Bonds" % mini(18, _count_forged_star_bonds_all())
		"ach_bonds_108":
			return "%d / 108 Bonds" % _count_forged_star_bonds_all()
		"ach_arena_sovereign":
			return "%d / 4 Arena Trials" % _count_cleared_arena_trials_static()
		"ach_bounty_legend_12":
			return "%d / 12 Hunts Cleared" % mini(12, count_cleared_bounties())
		"ach_war_commander_8":
			return "%d / 8 War Battles" % _count_won_wars_static()
		"ach_duelist_master_7":
			return "%d / 7 Honor Duels" % _count_won_duels_static()
		"ach_iron_skillet_6":
			return "%d / 6 Rivals Defeated" % mini(6, maxi(0, GameState.cooking_wins))
		"ach_master_angler_16":
			return "%d / 16 Species Caught" % _count_caught_fish_static()
		"ach_rune_delver_11":
			return "%d / 11 Puzzles Solved" % _count_solved_puzzles_static()
		"ach_stone_chronicler_14":
			return "%d / 14 Plaques Read" % _count_read_plaques_static()
		"ach_old_books_12":
			return "%d / 12 Volumes Unlocked" % mini(12, count_unlocked_old_books())
		"ach_suggestion_box_48":
			return "%d / 48 Letters Read" % _count_read_letters_static()
		"ach_standing_ovation_4":
			return "%d / 4 Plays Staged" % _count_cleared_theater_static()
		"ach_master_crafter_18":
			return "%d / 18 Recipes Crafted" % mini(18, count_crafted_recipes())
		"ach_guild_dispatcher_12":
			return "%d / 12 Dispatches Cleared" % mini(12, count_cleared_dispatches())
		"ach_starlight_forgemaster":
			return _get_forge_peak_progress_text()
		_:
			return ""


static func _get_medal_tier_style(tier: String) -> Dictionary:
	match tier.to_lower():
		"bronze":
			return {
				"label": "BRONZE",
				"icon": "◆",
				"accent": Color(0.86, 0.56, 0.30, 1.0),
				"bg": Color(0.20, 0.12, 0.08, 0.96),
			}
		"silver":
			return {
				"label": "SILVER",
				"icon": "◈",
				"accent": Color(0.78, 0.87, 0.98, 1.0),
				"bg": Color(0.11, 0.15, 0.22, 0.96),
			}
		"gold":
			return {
				"label": "GOLD",
				"icon": "★",
				"accent": Color(1.0, 0.84, 0.32, 1.0),
				"bg": Color(0.24, 0.18, 0.06, 0.96),
			}
		"starlight":
			return {
				"label": "STARLIGHT",
				"icon": "✦",
				"accent": Color(0.88, 0.72, 1.0, 1.0),
				"bg": Color(0.20, 0.11, 0.28, 0.96),
			}
		_:
			return {
				"label": "MEDAL",
				"icon": "★",
				"accent": UITheme.BORDER_GOLD,
				"bg": Color(0.14, 0.11, 0.18, 0.96),
			}


func _render_library_medals_tab() -> void:
	var achs: Array[Dictionary] = get_achievements()
	var eval_map: Dictionary = evaluate_all_achievements()
	var total_medals: int = achs.size()
	var earned_medals: int = 0

	var tier_earned: Dictionary = {"bronze": 0, "silver": 0, "gold": 0, "starlight": 0}
	var tier_total: Dictionary = {"bronze": 0, "silver": 0, "gold": 0, "starlight": 0}
	for a_def in achs:
		var aid: String = str(a_def.get("id", ""))
		var tier_k: String = str(a_def.get("tier", "bronze")).to_lower()
		if tier_total.has(tier_k):
			tier_total[tier_k] = int(tier_total[tier_k]) + 1
		if bool(eval_map.get(aid, false)):
			earned_medals += 1
			if tier_earned.has(tier_k):
				tier_earned[tier_k] = int(tier_earned[tier_k]) + 1
	var locked_medals: int = maxi(0, total_medals - earned_medals)
	var pct: float = (float(earned_medals) / float(maxi(1, total_medals))) * 100.0

	# Hall of Embers Banner Summary Card
	var head_card: PanelContainer = PanelContainer.new()
	head_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.12, 0.09, 0.17, 0.96), UITheme.BORDER_GOLD, 7, 2))
	var head_vb: VBoxContainer = VBoxContainer.new()
	head_vb.add_theme_constant_override("separation", 6)
	head_card.add_child(head_vb)

	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 10)
	head_vb.add_child(top_hb)

	top_hb.add_child(_make_emblem_icon(str(FACILITY_EMBLEMS["medals"]), 34))
	var h_title: Label = UITheme.make_label("★ HALL OF EMBERS — CAMPAIGN ACHIEVEMENTS & MEDALS", 16, UITheme.TEXT_GOLD)
	h_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(h_title)

	var count_lbl: Label = UITheme.make_label(
		"%d / %d Earned (%.0f%%)" % [earned_medals, total_medals, pct],
		15,
		UITheme.HP_GREEN if earned_medals >= total_medals and total_medals > 0 else UITheme.TEXT_GOLD
	)
	top_hb.add_child(count_lbl)

	# 16-Pillar Mastery Card Header Strip (with Starlight Medal & Silver-Weir Koi emblems)
	var mastery_card: PanelContainer = PanelContainer.new()
	mastery_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.09, 0.08, 0.14, 0.94), Color(0.84, 0.68, 0.98, 0.90), 6, 1))
	var mc_hb: HBoxContainer = HBoxContainer.new()
	mc_hb.add_theme_constant_override("separation", 10)
	mastery_card.add_child(mc_hb)
	mc_hb.add_child(_make_emblem_icon(str(FACILITY_EMBLEMS["medals"]), 26))
	var mc_lbl: Label = UITheme.make_label(
		"16-Pillar Campaign Mastery Ledger  •  Stars: %d/108  •  Medals: %d/%d  •  Bounties: %d/12  •  Theater: %d/4  •  Cards: %d/%d" % [
			GameState.get_star_count(),
			earned_medals,
			total_medals,
			count_cleared_bounties(),
			count_staged_theater_plays(),
			TabletopCardGameScript.get_beaten_rival_count(),
			TabletopCardGameScript.get_total_rival_count(),
		],
		12,
		UITheme.TEXT_CREAM
	)
	mc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mc_hb.add_child(mc_lbl)
	mc_hb.add_child(_make_emblem_icon(str(FACILITY_EMBLEMS["fishing"]), 24))
	mc_hb.add_child(UITheme.make_label("Angler: %d/16" % _count_caught_fish_static(), 12, Color(0.56, 0.94, 1.0, 1.0)))
	head_vb.add_child(mastery_card)

	var pbar: ProgressBar = ProgressBar.new()
	pbar.custom_minimum_size = Vector2(0, 14)
	pbar.min_value = 0.0
	pbar.max_value = float(maxi(1, total_medals))
	pbar.value = float(earned_medals)
	pbar.show_percentage = false
	var pb_bg: StyleBoxFlat = StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.06, 0.05, 0.10, 0.96)
	pb_bg.border_color = Color(0.46, 0.38, 0.24, 0.90)
	pb_bg.set_border_width_all(1)
	pb_bg.set_corner_radius_all(4)
	var pb_fill: StyleBoxFlat = StyleBoxFlat.new()
	pb_fill.bg_color = Color(0.88, 0.72, 1.0, 1.0) if earned_medals >= total_medals and total_medals > 0 else UITheme.BORDER_GOLD
	pb_fill.set_corner_radius_all(3)
	pbar.add_theme_stylebox_override("background", pb_bg)
	pbar.add_theme_stylebox_override("fill", pb_fill)
	head_vb.add_child(pbar)

	# 4-Tier Breakdown Row
	var tier_hb: HBoxContainer = HBoxContainer.new()
	tier_hb.add_theme_constant_override("separation", 8)
	head_vb.add_child(tier_hb)
	var tier_order: Array[String] = ["bronze", "silver", "gold", "starlight"]
	for tk in tier_order:
		var tstyle: Dictionary = _get_medal_tier_style(tk)
		var t_acc: Color = tstyle.get("accent", UITheme.BORDER_GOLD) as Color
		var t_bg: Color = tstyle.get("bg", Color(0.12, 0.10, 0.16, 0.95)) as Color
		var t_e: int = int(tier_earned.get(tk, 0))
		var t_t: int = int(tier_total.get(tk, 0))
		var pill: PanelContainer = PanelContainer.new()
		pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var psb: StyleBoxFlat = UITheme.make_panel_style(t_bg, t_acc, 5, 2 if (t_e >= t_t and t_t > 0) else 1)
		psb.content_margin_left = 8
		psb.content_margin_right = 8
		psb.content_margin_top = 4
		psb.content_margin_bottom = 4
		pill.add_theme_stylebox_override("panel", psb)
		var plbl: Label = UITheme.make_label(
			"%s %s: %d / %d" % [str(tstyle.get("icon", "★")), str(tstyle.get("label", tk.to_upper())), t_e, t_t],
			12,
			t_acc
		)
		plbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pill.add_child(plbl)
		tier_hb.add_child(pill)

	_body.add_child(head_card)

	# Filter Pills (All / Earned / Locked)
	var fbar: HBoxContainer = HBoxContainer.new()
	fbar.add_theme_constant_override("separation", 8)
	var filter_defs: Array[Dictionary] = [
		{"id": "all", "label": "All (%d)" % total_medals},
		{"id": "earned", "label": "✓ Earned (%d)" % earned_medals},
		{"id": "locked", "label": "× Locked (%d)" % locked_medals},
	]
	for fdef in filter_defs:
		var fid: String = str(fdef["id"])
		var fb: Button = Button.new()
		fb.text = str(fdef["label"])
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var is_cur_f: bool = (_medals_filter == fid)
		UITheme.style_button(fb, UITheme.BORDER_GOLD if is_cur_f else UITheme.BORDER_CRIMSON)
		fb.add_theme_font_size_override("font_size", 13)
		var pick_fid: String = fid
		fb.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_cursor")
			_medals_filter = pick_fid
			_open_gallery("medals")
		)
		fbar.add_child(fb)
	_body.add_child(fbar)

	if achs.is_empty():
		_body.add_child(UITheme.make_label("No campaign medals are catalogued yet.", 14, UITheme.TEXT_MUTED))
		return

	# Group medals by category in canonical order
	var categories: Array[String] = []
	var by_category: Dictionary = {}
	for a_def in achs:
		var aid: String = str(a_def.get("id", ""))
		var unlocked: bool = bool(eval_map.get(aid, false))
		if _medals_filter == "earned" and not unlocked:
			continue
		if _medals_filter == "locked" and unlocked:
			continue
		var cat: String = str(a_def.get("category", "Campaign"))
		if not by_category.has(cat):
			categories.append(cat)
			by_category[cat] = []
		var cat_list: Array = by_category[cat] as Array
		cat_list.append(a_def)

	if categories.is_empty():
		var empty_msg: String = "No medals earned yet — advance the story, recruit Stars, and master Fortress Alabaster to light the Hall of Embers!" if _medals_filter == "earned" else "Every single Hall of Embers medal has been earned! Your legend is complete!"
		_body.add_child(UITheme.make_label(empty_msg, 14, UITheme.TEXT_GOLD if _medals_filter == "locked" else UITheme.TEXT_MUTED))
		return

	for cat in categories:
		var cat_list: Array = by_category[cat] as Array
		var cat_earned: int = 0
		for c_v in cat_list:
			var c_d: Dictionary = c_v as Dictionary
			if bool(eval_map.get(str(c_d.get("id", "")), false)):
				cat_earned += 1
		_body.add_child(UITheme.make_label("✦ %s (%d / %d)" % [cat.to_upper(), cat_earned, cat_list.size()], 14, UITheme.TEXT_GOLD))

		var grid: GridContainer = GridContainer.new()
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)

		for m_v in cat_list:
			var m: Dictionary = m_v as Dictionary
			var mid: String = str(m.get("id", ""))
			var mtitle: String = str(m.get("title", mid))
			var mtier: String = str(m.get("tier", "bronze")).to_lower()
			var micon: String = str(m.get("icon", "★"))
			var mdesc: String = str(m.get("description", ""))
			var mhint: String = str(m.get("hint", ""))
			var unlocked: bool = bool(eval_map.get(mid, false))
			var prog_txt: String = get_achievement_progress_text(mid)

			var tstyle: Dictionary = _get_medal_tier_style(mtier)
			var t_acc: Color = tstyle.get("accent", UITheme.BORDER_GOLD) as Color
			var t_bg: Color = tstyle.get("bg", Color(0.14, 0.11, 0.18, 0.96)) as Color
			var t_lbl_str: String = str(tstyle.get("label", mtier.to_upper()))
			var t_icon: String = str(tstyle.get("icon", "★"))

			var card: PanelContainer = PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var card_bg: Color = Color(0.13, 0.11, 0.18, 0.97) if unlocked else Color(0.08, 0.07, 0.12, 0.92)
			var card_border: Color = t_acc if unlocked else Color(0.32, 0.30, 0.40, 0.85)
			card.add_theme_stylebox_override("panel", UITheme.make_panel_style(card_bg, card_border, 6, 2 if unlocked else 1))

			var cvb: VBoxContainer = VBoxContainer.new()
			cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cvb.add_theme_constant_override("separation", 5)
			card.add_child(cvb)

			var title_row: HBoxContainer = HBoxContainer.new()
			title_row.add_theme_constant_override("separation", 6)
			cvb.add_child(title_row)

			var name_lbl: Label = UITheme.make_label("%s %s" % [micon, mtitle], 14, t_acc if unlocked else UITheme.TEXT_CREAM)
			name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			title_row.add_child(name_lbl)

			var tier_pill: PanelContainer = PanelContainer.new()
			var tpsb: StyleBoxFlat = UITheme.make_panel_style(t_bg if unlocked else Color(0.10, 0.09, 0.14, 0.90), t_acc if unlocked else Color(t_acc.r, t_acc.g, t_acc.b, 0.50), 4, 1)
			tpsb.content_margin_left = 6
			tpsb.content_margin_right = 6
			tpsb.content_margin_top = 2
			tpsb.content_margin_bottom = 2
			tier_pill.add_theme_stylebox_override("panel", tpsb)
			tier_pill.add_child(UITheme.make_label("%s %s" % [t_icon, t_lbl_str], 11, t_acc))
			title_row.add_child(tier_pill)

			var status_pill: PanelContainer = PanelContainer.new()
			var s_col: Color = UITheme.HP_GREEN if unlocked else UITheme.TEXT_MUTED
			var spsb: StyleBoxFlat = UITheme.make_panel_style(Color(0.08, 0.22, 0.12, 0.96) if unlocked else Color(0.09, 0.08, 0.13, 0.90), s_col, 4, 1)
			spsb.content_margin_left = 6
			spsb.content_margin_right = 6
			spsb.content_margin_top = 2
			spsb.content_margin_bottom = 2
			status_pill.add_theme_stylebox_override("panel", spsb)
			status_pill.add_child(UITheme.make_label("✓ EARNED" if unlocked else "× LOCKED", 11, s_col))
			title_row.add_child(status_pill)

			var desc_lbl: Label = UITheme.make_label(mdesc, 12, UITheme.TEXT_CREAM if unlocked else Color(0.76, 0.74, 0.82, 0.92))
			desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cvb.add_child(desc_lbl)

			var foot_txt: String = "✓ %s" % prog_txt if unlocked else ("Progress: %s  •  Hint: %s" % [prog_txt, mhint] if prog_txt != "" else "Hint: %s" % mhint)
			var foot_lbl: Label = UITheme.make_label(foot_txt, 11, UITheme.TEXT_GOLD if unlocked else UITheme.TEXT_MUTED)
			foot_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cvb.add_child(foot_lbl)

			grid.add_child(card)

		_body.add_child(grid)


# ─────────────────────────────────────────────────────────────────────────────
#  ✦ UNITE ATTACK CODEX & 1-CLICK SQUAD SYNERGY PLANNER (60 UNITES)
# ─────────────────────────────────────────────────────────────────────────────

func _get_unite_required_stars(unite: Dictionary) -> Array[String]:
	var req_ids: Array[String] = []
	var reqs_v: Variant = unite.get("required_stars", [])
	if typeof(reqs_v) != TYPE_ARRAY:
		return req_ids
	for rs_v in (reqs_v as Array):
		var sid: String = str(rs_v)
		if sid != "" and not req_ids.has(sid):
			req_ids.append(sid)
	return req_ids


func get_unite_bond_bonus_pct(unite: Dictionary) -> int:
	var req_ids: Array[String] = _get_unite_required_stars(unite)
	var total_bonus: float = 0.0
	for sid in req_ids:
		total_bonus += GameState.get_bond_bonus(sid)
	return int(round(total_bonus * 100.0))


func get_unite_status(unite: Dictionary, active_ids: Array[String] = []) -> Dictionary:
	var party_ids: Array[String] = active_ids if not active_ids.is_empty() else GameState.get_active_party_ids()
	var req_ids: Array[String] = _get_unite_required_stars(unite)
	var recruited_cnt: int = 0
	var in_party_cnt: int = 0
	var playable_cnt: int = 0
	var missing_stars: Array[String] = []
	var total_bond: float = 0.0

	for sid in req_ids:
		var sdef_v: Variant = DataRegistry.stars.get(sid, {})
		var sdef: Dictionary = sdef_v as Dictionary if typeof(sdef_v) == TYPE_DICTIONARY else {}
		var is_rec: bool = GameState.recruited_stars.has(sid)
		var is_play: bool = (not sdef.is_empty()) and bool(sdef.get("playable_in_battle", true))
		if is_rec and is_play:
			recruited_cnt += 1
			playable_cnt += 1
		else:
			missing_stars.append(sid)
		if party_ids.has(sid):
			in_party_cnt += 1
		total_bond += GameState.get_bond_bonus(sid)

	var req_total: int = req_ids.size()
	var all_recruited: bool = req_total > 0 and recruited_cnt == req_total and playable_cnt == req_total
	var ready_in_party: bool = all_recruited and in_party_cnt == req_total
	var bond_pct: int = int(round(total_bond * 100.0))

	return {
		"required_stars": req_ids,
		"recruited_count": recruited_cnt,
		"in_party_count": in_party_cnt,
		"total_required": req_total,
		"all_recruited": all_recruited,
		"ready_in_party": ready_in_party,
		"bond_bonus_pct": bond_pct,
		"has_bond": bond_pct > 0,
		"missing_stars": missing_stars,
	}


func get_filtered_unite_attacks(filter_id: String = "all") -> Array[Dictionary]:
	var active_ids: Array[String] = GameState.get_active_party_ids()
	var tier_in_party: Array[Dictionary] = []
	var tier_recruited: Array[Dictionary] = []
	var tier_other: Array[Dictionary] = []

	for u_v in DataRegistry.unite_attacks:
		if typeof(u_v) != TYPE_DICTIONARY:
			continue
		var u: Dictionary = u_v as Dictionary
		var st: Dictionary = get_unite_status(u, active_ids)
		var ready_in_party: bool = bool(st.get("ready_in_party", false))
		var all_recruited: bool = bool(st.get("all_recruited", false))
		var has_bond: bool = bool(st.get("has_bond", false))

		var include_u: bool = true
		if filter_id == "in_party":
			include_u = ready_in_party
		elif filter_id == "recruited":
			include_u = all_recruited
		elif filter_id == "bonded":
			include_u = has_bond

		if not include_u:
			continue

		if ready_in_party:
			tier_in_party.append(u)
		elif all_recruited:
			tier_recruited.append(u)
		else:
			tier_other.append(u)

	var out: Array[Dictionary] = []
	out.append_array(tier_in_party)
	out.append_array(tier_recruited)
	out.append_array(tier_other)
	return out


func _star_prefers_front_row(star_id: String) -> bool:
	var sdef_v: Variant = DataRegistry.stars.get(star_id, {})
	var sdef: Dictionary = sdef_v as Dictionary if typeof(sdef_v) == TYPE_DICTIONARY else {}
	var wr: String = str(sdef.get("weapon_range", "S")).to_upper()
	if wr == "S":
		return true
	if wr == "L":
		return false
	var role: String = str(sdef.get("role", "")).to_lower()
	return role in ["vanguard", "lancer", "artisan", "striker"]


func _place_star_into_rows(star_id: String, front: Array[String], back: Array[String], prefer_front: bool) -> void:
	if prefer_front:
		if front.size() < 3:
			front.append(star_id)
		elif back.size() < 3:
			back.append(star_id)
	else:
		if back.size() < 3:
			back.append(star_id)
		elif front.size() < 3:
			front.append(star_id)


func load_unite_squad_into_party(unite_id: String) -> Dictionary:
	var target_unite: Dictionary = {}
	for u_v in DataRegistry.unite_attacks:
		if typeof(u_v) != TYPE_DICTIONARY:
			continue
		var u: Dictionary = u_v as Dictionary
		if str(u.get("id", "")) == unite_id:
			target_unite = u
			break

	if target_unite.is_empty():
		return {
			"ok": false,
			"unite_id": unite_id,
			"reason": "Unknown Unite Attack: %s" % unite_id,
			"missing_stars": [],
			"formation": GameState.party_formation.duplicate(),
		}

	var uname: String = str(target_unite.get("name", unite_id))
	var req_ids: Array[String] = _get_unite_required_stars(target_unite)
	if req_ids.is_empty() or req_ids.size() > GameState.MAX_PARTY_SIZE:
		return {
			"ok": false,
			"unite_id": unite_id,
			"unite_name": uname,
			"reason": "Invalid Unite Attack participant roster.",
			"missing_stars": [],
			"formation": GameState.party_formation.duplicate(),
		}

	var missing_ids: Array[String] = []
	var missing_names: Array[String] = []
	var busy_names: Array[String] = []
	for sid in req_ids:
		var sdef_v: Variant = DataRegistry.stars.get(sid, {})
		var sdef: Dictionary = sdef_v as Dictionary if typeof(sdef_v) == TYPE_DICTIONARY else {}
		var is_rec: bool = GameState.recruited_stars.has(sid)
		var is_play: bool = (not sdef.is_empty()) and bool(sdef.get("playable_in_battle", true))
		if not is_rec or not is_play:
			missing_ids.append(sid)
			missing_names.append(str(sdef.get("name", sid)))
		elif GameState.is_star_on_dispatch(sid):
			busy_names.append(str(sdef.get("name", sid)))

	if not missing_ids.is_empty():
		return {
			"ok": false,
			"unite_id": unite_id,
			"unite_name": uname,
			"reason": "Cannot load %s — recruit missing Stars first: %s" % [uname, ", ".join(missing_names)],
			"missing_stars": missing_ids,
			"formation": GameState.party_formation.duplicate(),
		}

	if not busy_names.is_empty():
		return {
			"ok": false,
			"unite_id": unite_id,
			"unite_name": uname,
			"reason": "Cannot load %s — currently on Caravan Dispatch: %s" % [uname, ", ".join(busy_names)],
			"missing_stars": [],
			"formation": GameState.party_formation.duplicate(),
		}

	# Assemble up to 6 members: required Unite Stars first, then Kaelen & current active party members
	var selected: Array[String] = []
	var req_lookup: Dictionary = {}
	for sid in req_ids:
		selected.append(sid)
		req_lookup[sid] = true

	var filler_candidates: Array[String] = []
	if GameState.recruited_stars.has("kaelen") and not req_lookup.has("kaelen") and not GameState.is_star_on_dispatch("kaelen"):
		var kdef_v: Variant = DataRegistry.stars.get("kaelen", {})
		var kdef: Dictionary = kdef_v as Dictionary if typeof(kdef_v) == TYPE_DICTIONARY else {}
		if not kdef.is_empty() and bool(kdef.get("playable_in_battle", true)):
			filler_candidates.append("kaelen")

	var current_party: Array[String] = GameState.get_active_party_ids()
	for cur_sid in current_party:
		if cur_sid == "" or req_lookup.has(cur_sid) or filler_candidates.has(cur_sid):
			continue
		if not GameState.recruited_stars.has(cur_sid) or GameState.is_star_on_dispatch(cur_sid):
			continue
		var cdef_v: Variant = DataRegistry.stars.get(cur_sid, {})
		var cdef: Dictionary = cdef_v as Dictionary if typeof(cdef_v) == TYPE_DICTIONARY else {}
		if not cdef.is_empty() and bool(cdef.get("playable_in_battle", true)):
			filler_candidates.append(cur_sid)

	for f_sid in filler_candidates:
		if selected.size() >= GameState.MAX_PARTY_SIZE:
			break
		selected.append(f_sid)

	# Range-smart row placement:
	# S-range -> Front Row (0..2), L-range -> Back Row (3..5), M-range fills flexibly.
	# Required Unite Stars get priority over filler members for their ideal row.
	var req_s: Array[String] = []
	var req_l: Array[String] = []
	var req_m: Array[String] = []
	var fill_s: Array[String] = []
	var fill_l: Array[String] = []
	var fill_m: Array[String] = []

	for sid in selected:
		var sdef_v: Variant = DataRegistry.stars.get(sid, {})
		var sdef: Dictionary = sdef_v as Dictionary if typeof(sdef_v) == TYPE_DICTIONARY else {}
		var wr: String = str(sdef.get("weapon_range", "S")).to_upper()
		var is_req: bool = req_lookup.has(sid)
		if wr == "S":
			if is_req:
				req_s.append(sid)
			else:
				fill_s.append(sid)
		elif wr == "L":
			if is_req:
				req_l.append(sid)
			else:
				fill_l.append(sid)
		else:
			if is_req:
				req_m.append(sid)
			else:
				fill_m.append(sid)

	var front: Array[String] = []
	var back: Array[String] = []

	for sid in req_s:
		_place_star_into_rows(sid, front, back, true)
	for sid in req_l:
		_place_star_into_rows(sid, front, back, false)
	for sid in fill_s:
		_place_star_into_rows(sid, front, back, true)
	for sid in fill_l:
		_place_star_into_rows(sid, front, back, false)
	for sid in req_m:
		_place_star_into_rows(sid, front, back, _star_prefers_front_row(sid))
	for sid in fill_m:
		_place_star_into_rows(sid, front, back, _star_prefers_front_row(sid))

	var new_formation: Array[String] = ["", "", "", "", "", ""]
	for i in range(mini(3, front.size())):
		new_formation[i] = front[i]
	for j in range(mini(3, back.size())):
		new_formation[3 + j] = back[j]

	for slot_i in range(GameState.MAX_PARTY_SIZE):
		var sid: String = new_formation[slot_i]
		GameState.party_formation[slot_i] = sid
		if sid != "":
			GameState._ensure_roster_entry(sid)

	EventBus.party_changed.emit()
	AudioManager.play_sfx("sfx_confirm")

	return {
		"ok": true,
		"unite_id": unite_id,
		"unite_name": uname,
		"required_stars": req_ids,
		"front_row": front,
		"back_row": back,
		"formation": GameState.party_formation.duplicate(),
		"bond_bonus_pct": get_unite_bond_bonus_pct(target_unite),
		"auras": GameState.get_active_formation_auras(),
	}


func _format_unite_multiplier(mult: float) -> String:
	var rounded_100: int = int(round(mult * 100.0))
	if rounded_100 % 10 == 0:
		return "x%.1f" % mult
	return "x%.2f" % mult


func _format_unite_target_scope(unite: Dictionary) -> String:
	var tmode: String = str(unite.get("target_mode", unite.get("target", "single"))).to_lower()
	var base_scope: String = "Single"
	if tmode in ["all", "all_enemies"]:
		base_scope = "All Enemies"
	elif tmode in ["row", "row_enemy"]:
		base_scope = "Enemy Row"
	elif tmode in ["all_allies", "party_heal", "heal"]:
		base_scope = "Party Heal"

	var has_party_heal: bool = int(unite.get("party_heal", 0)) > 0
	if not has_party_heal:
		var bef_v: Variant = unite.get("bonus_effects", [])
		if typeof(bef_v) == TYPE_ARRAY:
			for b_v in (bef_v as Array):
				if typeof(b_v) != TYPE_DICTIONARY:
					continue
				var bd: Dictionary = b_v as Dictionary
				if str(bd.get("type", "")) == "heal" and str(bd.get("target", "")) == "all_allies":
					has_party_heal = true
					break

	if has_party_heal and base_scope != "Party Heal":
		return "%s + Party Heal" % base_scope
	return base_scope


func _unite_element_color(elem: String) -> Color:
	match elem.to_lower():
		"fire": return Color(1.0, 0.56, 0.28, 1.0)
		"water": return Color(0.42, 0.80, 1.0, 1.0)
		"wind": return Color(0.56, 0.96, 0.72, 1.0)
		"earth": return Color(0.86, 0.68, 0.40, 1.0)
		"lightning": return Color(1.0, 0.90, 0.36, 1.0)
		"light": return Color(1.0, 0.96, 0.74, 1.0)
		"dark": return Color(0.80, 0.56, 0.98, 1.0)
		_: return Color(0.88, 0.82, 0.74, 1.0)


func _build_unite_codex_quick_card(return_to: String = "") -> PanelContainer:
	var active_ids: Array[String] = GameState.get_active_party_ids()
	var total_cnt: int = DataRegistry.unite_attacks.size()
	var ready_party_cnt: int = 0
	var recruited_ready_cnt: int = 0
	var bonded_cnt: int = 0

	for u_v in DataRegistry.unite_attacks:
		if typeof(u_v) != TYPE_DICTIONARY:
			continue
		var st: Dictionary = get_unite_status(u_v as Dictionary, active_ids)
		if bool(st.get("ready_in_party", false)):
			ready_party_cnt += 1
		if bool(st.get("all_recruited", false)):
			recruited_ready_cnt += 1
		if bool(st.get("has_bond", false)):
			bonded_cnt += 1

	var accent_col: Color = Color(1.0, 0.82, 0.32, 1.0)
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.14, 0.10, 0.18, 0.97), accent_col, 8, 2))
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	card.add_child(hb)

	var pt_frame: PanelContainer = PanelContainer.new()
	pt_frame.custom_minimum_size = Vector2(64, 64)
	pt_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.07, 0.06, 0.11, 0.98), accent_col, 6, 2))
	var pt: TextureRect = TextureRect.new()
	pt.custom_minimum_size = Vector2(56, 56)
	pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pt.texture = DataRegistry.get_portrait_texture("elena" if return_to == "library" else "kaelen")
	pt_frame.add_child(pt)
	hb.add_child(pt_frame)

	var info_vb: VBoxContainer = VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 3)
	hb.add_child(info_vb)

	var title_txt: String = "✦ Unite Attack Codex & Synergy Planner (%d Unites)" % total_cnt
	info_vb.add_child(UITheme.make_label(title_txt, 15, UITheme.TEXT_GOLD))

	var stats_txt: String = "Active in Party: %d  •  Recruited & Loadable: %d/%d  •  ★ Bonded Synergy: %d — Browse all %d Unites & load squads in 1 click!" % [
		ready_party_cnt, recruited_ready_cnt, total_cnt, bonded_cnt, total_cnt
	]
	var sub_lbl: Label = UITheme.make_label(stats_txt, 12, UITheme.TEXT_CREAM)
	sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_vb.add_child(sub_lbl)

	var open_b: Button = Button.new()
	open_b.text = "✦ Unite Codex (%d)" % total_cnt
	open_b.custom_minimum_size = Vector2(182, 46)
	UITheme.style_button(open_b, accent_col)
	open_b.add_theme_font_size_override("font_size", 13)
	var cap_return: String = return_to
	open_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_unite_codex_filter = "all"
		_unite_codex_feedback = ""
		_unite_codex_return_to = cap_return
		_open_unite_codex()
	)
	hb.add_child(open_b)
	return card


func _make_unite_pill(text: String, accent: Color, bg: Color) -> PanelContainer:
	var pill: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = UITheme.make_panel_style(bg, accent, 4, 1)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	pill.add_theme_stylebox_override("panel", sb)
	pill.add_child(UITheme.make_label(text, 11, accent))
	return pill


func _open_unite_codex() -> void:
	_clear()
	var total_unites: int = DataRegistry.unite_attacks.size()
	_title.text = "✦ Unite Attack Codex & Synergy Planner (%d Unites)" % total_unites

	var active_ids: Array[String] = GameState.get_active_party_ids()
	var cnt_in_party: int = 0
	var cnt_recruited: int = 0
	var cnt_bonded: int = 0
	for u_v in DataRegistry.unite_attacks:
		if typeof(u_v) != TYPE_DICTIONARY:
			continue
		var st: Dictionary = get_unite_status(u_v as Dictionary, active_ids)
		if bool(st.get("ready_in_party", false)):
			cnt_in_party += 1
		if bool(st.get("all_recruited", false)):
			cnt_recruited += 1
		if bool(st.get("has_bond", false)):
			cnt_bonded += 1

	# Optional Back Navigation Button when entered from Arena or Library
	if _unite_codex_return_to != "":
		var back_btn: Button = Button.new()
		back_btn.text = "← Back to Garrick's Training Arena" if _unite_codex_return_to == "arena" else "← Back to Fortress Alabaster Library"
		UITheme.style_button(back_btn)
		var cap_ret: String = _unite_codex_return_to
		back_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_page_turn")
			if cap_ret == "arena":
				_open_arena()
			else:
				_open_gallery()
		)
		_body.add_child(back_btn)

	# Current Party Formation & Active Synergy Summary Card
	var form_card: PanelContainer = PanelContainer.new()
	form_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.11, 0.09, 0.16, 0.96), UITheme.BORDER_GOLD, 6, 2))
	var fvb: VBoxContainer = VBoxContainer.new()
	fvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fvb.add_theme_constant_override("separation", 4)
	form_card.add_child(fvb)

	var front_names: Array[String] = []
	var back_names: Array[String] = []
	for idx in range(GameState.MAX_PARTY_SIZE):
		var sid: String = GameState.party_formation[idx]
		var slot_txt: String = "—"
		if sid != "":
			var sdef_v: Variant = DataRegistry.stars.get(sid, {})
			var sdef: Dictionary = sdef_v as Dictionary if typeof(sdef_v) == TYPE_DICTIONARY else {}
			var sname: String = str(sdef.get("name", sid))
			var wr: String = str(sdef.get("weapon_range", "S")).to_upper()
			slot_txt = "%s [%s]" % [sname, wr]
		if idx < 3:
			front_names.append(slot_txt)
		else:
			back_names.append(slot_txt)

	fvb.add_child(UITheme.make_label(
		"Current Battle Formation  •  %d/%d Unites Ready Now  •  %d/%d Recruited & Loadable  •  %d Bonded" % [
			cnt_in_party, total_unites, cnt_recruited, total_unites, cnt_bonded
		],
		14, UITheme.TEXT_GOLD
	))
	var row_summary: Label = UITheme.make_label(
		"Front Row (0-2): %s   |   Back Row (3-5): %s" % [" · ".join(front_names), " · ".join(back_names)],
		12, UITheme.TEXT_CREAM
	)
	row_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_summary.custom_minimum_size = Vector2(200, 0)
	row_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fvb.add_child(row_summary)

	var active_auras: Array = GameState.get_active_formation_auras()
	if not active_auras.is_empty():
		var aura_bits: Array[String] = []
		for a_v in active_auras:
			if typeof(a_v) == TYPE_DICTIONARY:
				var ad: Dictionary = a_v as Dictionary
				aura_bits.append("%s %s (%s)" % [str(ad.get("icon", "✦")), str(ad.get("name", "")), str(ad.get("description", ""))])
		var aura_lbl: Label = UITheme.make_label("Active Formation Auras: " + "  •  ".join(aura_bits), 12, Color(0.56, 0.94, 1.0, 1.0))
		aura_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		aura_lbl.custom_minimum_size = Vector2(200, 0)
		aura_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fvb.add_child(aura_lbl)
	_body.add_child(form_card)

	# Feedback Banner after 1-Click Squad Load
	if _unite_codex_feedback != "":
		var fb_card: PanelContainer = PanelContainer.new()
		var fb_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.09, 0.15, 0.12, 0.96), _unite_codex_feedback_color, 6, 2)
		fb_sb.content_margin_left = 10
		fb_sb.content_margin_right = 10
		fb_sb.content_margin_top = 6
		fb_sb.content_margin_bottom = 6
		fb_card.add_theme_stylebox_override("panel", fb_sb)
		var fb_lbl: Label = UITheme.make_label(_unite_codex_feedback, 13, _unite_codex_feedback_color)
		fb_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fb_card.add_child(fb_lbl)
		_body.add_child(fb_card)

	# 4 Filter Pills: All (60) / Ready in Party / Recruited Stars Ready / Bonded Synergy
	var filter_row: HBoxContainer = HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 6)
	var filter_defs: Array[Dictionary] = [
		{"id": "all", "label": "All (%d)" % total_unites},
		{"id": "in_party", "label": "Ready in Party (%d)" % cnt_in_party},
		{"id": "recruited", "label": "Recruited Stars Ready (%d)" % cnt_recruited},
		{"id": "bonded", "label": "★ Bonded Synergy (%d)" % cnt_bonded},
	]
	for fdef in filter_defs:
		var fid: String = str(fdef["id"])
		var fbtn: Button = Button.new()
		fbtn.text = str(fdef["label"])
		fbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fbtn.clip_text = true
		fbtn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UITheme.style_button(fbtn, UITheme.BORDER_GOLD if _unite_codex_filter == fid else UITheme.BORDER_CRIMSON)
		fbtn.add_theme_font_size_override("font_size", 12)
		var cap_fid: String = fid
		fbtn.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_cursor")
			_unite_codex_filter = cap_fid
			_open_unite_codex()
		)
		filter_row.add_child(fbtn)
	_body.add_child(filter_row)

	var filtered: Array[Dictionary] = get_filtered_unite_attacks(_unite_codex_filter)
	if filtered.is_empty():
		var empty_txt: String = "No Unite Attacks match this filter yet."
		if _unite_codex_filter == "in_party":
			empty_txt = "No Unite Attacks are ready in your current 6-person formation. Switch to 'Recruited Stars Ready' to 1-click load a squad!"
		elif _unite_codex_filter == "recruited":
			empty_txt = "Recruit more Stars of Destiny across Orenthia & Vaelor to unlock loadable Unite Squads!"
		elif _unite_codex_filter == "bonded":
			empty_txt = "No Bonded Synergy Unites yet — view Companion Bond scenes in the Castle Library to earn +15% Bond Synergy per Star!"
		var empty_lbl: Label = UITheme.make_label(empty_txt, 14, UITheme.TEXT_MUTED)
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(empty_lbl)
		return

	# Render Each Unite Attack Card
	for u in filtered:
		var uid: String = str(u.get("id", ""))
		var uname: String = str(u.get("name", uid))
		var st: Dictionary = get_unite_status(u, active_ids)
		var req_ids: Array[String] = _get_unite_required_stars(u)
		var all_recruited: bool = bool(st.get("all_recruited", false))
		var ready_in_party: bool = bool(st.get("ready_in_party", false))
		var rec_cnt: int = int(st.get("recruited_count", 0))
		var req_tot: int = int(st.get("total_required", req_ids.size()))
		var bond_pct: int = int(st.get("bond_bonus_pct", 0))

		var base_mult: float = float(u.get("damage_multiplier", u.get("multiplier", 1.8)))
		var eff_mult: float = base_mult * (1.0 + float(bond_pct) / 100.0)
		var mult_txt: String = _format_unite_multiplier(base_mult)
		if bond_pct > 0:
			mult_txt = "%s → %s" % [_format_unite_multiplier(base_mult), _format_unite_multiplier(eff_mult)]
		var scope_txt: String = _format_unite_target_scope(u)
		var elem_str: String = str(u.get("element", "physical"))
		var elem_col: Color = _unite_element_color(elem_str)
		var unbalances: bool = bool(u.get("unbalances_users", u.get("unbalances_caster", false)))
		var callout_txt: String = str(u.get("dialogue", u.get("callout", "")))
		var desc_txt: String = str(u.get("description", ""))

		var border_col: Color = UITheme.HP_GREEN if ready_in_party else (UITheme.BORDER_GOLD if all_recruited else Color(0.42, 0.38, 0.50, 0.88))
		var bg_col: Color = Color(0.10, 0.14, 0.12, 0.96) if ready_in_party else (Color(0.12, 0.10, 0.16, 0.96) if all_recruited else Color(0.08, 0.07, 0.12, 0.92))

		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(bg_col, border_col, 7, 2 if (ready_in_party or all_recruited) else 1))
		var cvb: VBoxContainer = VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 6)
		card.add_child(cvb)

		# Row 1: Unite Title, Status/Bond Badges, and 1-Click Load Squad Button
		var head_row: HBoxContainer = HBoxContainer.new()
		head_row.add_theme_constant_override("separation", 8)
		cvb.add_child(head_row)

		var title_lbl: Label = UITheme.make_label("✦ %s" % uname, 16, UITheme.TEXT_GOLD if (ready_in_party or all_recruited) else UITheme.TEXT_CREAM)
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head_row.add_child(title_lbl)

		if bond_pct > 0:
			head_row.add_child(_make_unite_pill("★ BOND SYNERGY +%d%%" % bond_pct, Color(1.0, 0.90, 0.42, 1.0), Color(0.24, 0.17, 0.05, 0.98)))

		if ready_in_party:
			head_row.add_child(_make_unite_pill("✓ READY IN PARTY", UITheme.HP_GREEN, Color(0.07, 0.22, 0.12, 0.96)))
		elif all_recruited:
			head_row.add_child(_make_unite_pill("★ STARS RECRUITED", UITheme.TEXT_GOLD, Color(0.20, 0.15, 0.06, 0.96)))
		else:
			head_row.add_child(_make_unite_pill("× %d/%d RECRUITED" % [rec_cnt, req_tot], UITheme.TEXT_MUTED, Color(0.10, 0.09, 0.14, 0.92)))

		var load_btn: Button = Button.new()
		load_btn.custom_minimum_size = Vector2(216, 34)
		load_btn.clip_text = true
		load_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if all_recruited:
			load_btn.text = "★ Load Squad into Party" if not ready_in_party else "★ Load Squad into Party ✓"
			load_btn.disabled = false
			UITheme.style_button(load_btn, UITheme.BORDER_GOLD if not ready_in_party else UITheme.HP_GREEN)
			var cap_uid: String = uid
			load_btn.pressed.connect(func() -> void:
				var res: Dictionary = load_unite_squad_into_party(cap_uid)
				if bool(res.get("ok", false)):
					var f_arr: Array = res.get("front_row", []) as Array
					var b_arr: Array = res.get("back_row", []) as Array
					var f_txt: Array[String] = []
					for fsid_v in f_arr:
						var fsid: String = str(fsid_v)
						var fsdef: Dictionary = DataRegistry.stars.get(fsid, {})
						f_txt.append("%s[%s]" % [str(fsdef.get("name", fsid)), str(fsdef.get("weapon_range", "S"))])
					var b_txt: Array[String] = []
					for bsid_v in b_arr:
						var bsid: String = str(bsid_v)
						var bsdef: Dictionary = DataRegistry.stars.get(bsid, {})
						b_txt.append("%s[%s]" % [str(bsdef.get("name", bsid)), str(bsdef.get("weapon_range", "L"))])
					_unite_codex_feedback = "★ Loaded %s Squad! Front: %s  |  Back: %s" % [
						str(res.get("unite_name", cap_uid)),
						", ".join(f_txt) if not f_txt.is_empty() else "—",
						", ".join(b_txt) if not b_txt.is_empty() else "—",
					]
					_unite_codex_feedback_color = UITheme.HP_GREEN
				else:
					AudioManager.play_sfx("sfx_error")
					_unite_codex_feedback = str(res.get("reason", "Could not load Unite Squad."))
					_unite_codex_feedback_color = UITheme.HP_DANGER
				_open_unite_codex()
			)
		else:
			load_btn.text = "× Recruit Stars (%d/%d)" % [rec_cnt, req_tot]
			load_btn.disabled = true
			UITheme.style_button(load_btn, Color(0.34, 0.32, 0.42, 0.85))
		load_btn.add_theme_font_size_override("font_size", 12)
		head_row.add_child(load_btn)

		# Row 2: Tactical Stat Pills (Multiplier, Scope, Element, Unbalance Warning)
		var stats_row: HBoxContainer = HBoxContainer.new()
		stats_row.add_theme_constant_override("separation", 6)
		cvb.add_child(stats_row)

		stats_row.add_child(_make_unite_pill("⚔ Power %s" % mult_txt, UITheme.TEXT_GOLD, Color(0.16, 0.12, 0.08, 0.94)))
		stats_row.add_child(_make_unite_pill("◎ %s" % scope_txt, Color(0.56, 0.94, 1.0, 1.0), Color(0.08, 0.16, 0.22, 0.94)))
		stats_row.add_child(_make_unite_pill("✦ %s" % elem_str.capitalize(), elem_col, Color(0.12, 0.10, 0.18, 0.94)))
		if unbalances:
			stats_row.add_child(_make_unite_pill("⚠ UNBALANCES USERS", Color(1.0, 0.62, 0.36, 1.0), Color(0.26, 0.11, 0.08, 0.96)))

		# Row 3: Participating Stars (48x48 Painted Portraits, Canonical Names, Range & Recruitment Status)
		var stars_row: HBoxContainer = HBoxContainer.new()
		stars_row.add_theme_constant_override("separation", 8)
		cvb.add_child(stars_row)

		for sid in req_ids:
			var sdef_v: Variant = DataRegistry.stars.get(sid, {})
			var sdef: Dictionary = sdef_v as Dictionary if typeof(sdef_v) == TYPE_DICTIONARY else {}
			var sname: String = str(sdef.get("name", sid))
			var wr: String = str(sdef.get("weapon_range", "S")).to_upper()
			var s_in_party: bool = active_ids.has(sid)
			var s_recruited: bool = GameState.recruited_stars.has(sid)
			var s_bond_pct: int = int(round(GameState.get_bond_bonus(sid) * 100.0))

			var s_border: Color = UITheme.HP_GREEN if s_in_party else (UITheme.BORDER_GOLD if s_recruited else Color(0.36, 0.34, 0.44, 0.85))
			var chip: PanelContainer = PanelContainer.new()
			chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var csb: StyleBoxFlat = UITheme.make_panel_style(Color(0.08, 0.07, 0.13, 0.94), s_border, 5, 1)
			csb.content_margin_left = 6
			csb.content_margin_right = 8
			csb.content_margin_top = 5
			csb.content_margin_bottom = 5
			chip.add_theme_stylebox_override("panel", csb)

			var chb: HBoxContainer = HBoxContainer.new()
			chb.add_theme_constant_override("separation", 8)
			chip.add_child(chb)

			var pt_box: PanelContainer = PanelContainer.new()
			pt_box.custom_minimum_size = Vector2(52, 52)
			var ptsb: StyleBoxFlat = UITheme.make_panel_style(Color(0.05, 0.04, 0.08, 0.98), s_border, 4, 1)
			ptsb.content_margin_left = 2
			ptsb.content_margin_right = 2
			ptsb.content_margin_top = 2
			ptsb.content_margin_bottom = 2
			pt_box.add_theme_stylebox_override("panel", ptsb)
			var pt: TextureRect = TextureRect.new()
			pt.custom_minimum_size = Vector2(48, 48)
			pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			pt.texture = DataRegistry.get_portrait_texture(sid)
			if not s_recruited:
				pt.modulate = Color(0.55, 0.55, 0.62, 0.85)
			pt_box.add_child(pt)
			chb.add_child(pt_box)

			var svb: VBoxContainer = VBoxContainer.new()
			svb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			svb.alignment = BoxContainer.ALIGNMENT_CENTER
			svb.add_theme_constant_override("separation", 2)
			chb.add_child(svb)

			svb.add_child(UITheme.make_label("%s [%s]" % [sname, wr], 12, UITheme.TEXT_GOLD if s_recruited else UITheme.TEXT_MUTED))
			var status_txt: String = "✓ In Party" if s_in_party else ("★ Recruited" if s_recruited else "× Unrecruited")
			if s_bond_pct > 0:
				status_txt += " · ★ +%d%%" % s_bond_pct
			svb.add_child(UITheme.make_label(status_txt, 11, UITheme.HP_GREEN if s_in_party else (UITheme.TEXT_CREAM if s_recruited else UITheme.TEXT_MUTED)))

			stars_row.add_child(chip)

		# Row 4: Description & Spoken Callout Quote
		if desc_txt != "":
			var dlbl: Label = UITheme.make_label(desc_txt, 12, UITheme.TEXT_CREAM)
			dlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cvb.add_child(dlbl)

		if callout_txt != "":
			var qlbl: Label = UITheme.make_label("\"%s\"" % callout_txt, 12, Color(0.92, 0.85, 0.66, 0.94))
			qlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cvb.add_child(qlbl)

		_body.add_child(card)


# =============================================================================
# CLARA MERIDIAN'S 7-REGION POLITICAL & STRATEGIC ATLAS
# =============================================================================

func _is_atlas_hub_unlocked(target_id: String) -> bool:
	if target_id == "" or not DataRegistry.maps.has(target_id):
		return false
	if target_id == "world_overworld":
		return true
	if GameState.discovered_maps.has(target_id):
		return true
	if target_id == "fortress_courtyard" and (GameState.castle_tier >= 1 or GameState.has_flag("flag_fortress_claimed") or GameState.has_flag("flag_fortress_alabaster_claimed")):
		return true
	var ow_meta_v: Variant = DataRegistry.maps.get("world_overworld", {})
	if typeof(ow_meta_v) == TYPE_DICTIONARY:
		var ow_meta: Dictionary = ow_meta_v as Dictionary
		var conns_v: Variant = ow_meta.get("connections", [])
		if typeof(conns_v) == TYPE_ARRAY:
			for c_v in (conns_v as Array):
				if typeof(c_v) != TYPE_DICTIONARY:
					continue
				var c: Dictionary = c_v as Dictionary
				if str(c.get("target_map", "")) == target_id:
					var uflag_v: Variant = c.get("unlock_flag", null)
					if uflag_v == null or str(uflag_v) == "" or GameState.has_flag(str(uflag_v)):
						return true
	return false


func get_region_atlas_metrics(dossier: Dictionary) -> Dictionary:
	var map_ids: Array[String] = []
	var map_set: Dictionary = {}
	var mids_v: Variant = dossier.get("map_ids", [])
	if typeof(mids_v) == TYPE_ARRAY:
		for mid_v in (mids_v as Array):
			var mid: String = str(mid_v)
			if mid != "" and not map_set.has(mid):
				map_set[mid] = true
				map_ids.append(mid)

	var stars_recruited: int = 0
	var stars_total: int = 0
	for sid_v in DataRegistry.star_recruitment.keys():
		var sid: String = str(sid_v)
		var node_v: Variant = DataRegistry.star_recruitment.get(sid, {})
		if typeof(node_v) != TYPE_DICTIONARY:
			continue
		var node: Dictionary = node_v as Dictionary
		if map_set.has(str(node.get("map_id", ""))):
			stars_total += 1
			if GameState.recruited_stars.has(sid):
				stars_recruited += 1

	var quests_cleared: int = 0
	var quests_total: int = 0
	for q_v in DataRegistry.side_quests:
		if typeof(q_v) != TYPE_DICTIONARY:
			continue
		var q: Dictionary = q_v as Dictionary
		var qid: String = str(q.get("id", ""))
		if qid == "":
			continue
		var q_map: String = str(q.get("giver_map", ""))
		var stages_v: Variant = q.get("stages", [])
		if typeof(stages_v) == TYPE_ARRAY and not (stages_v as Array).is_empty():
			var st0_v: Variant = (stages_v as Array)[0]
			if typeof(st0_v) == TYPE_DICTIONARY:
				var s0_map: String = str((st0_v as Dictionary).get("map_id", ""))
				if s0_map != "":
					q_map = s0_map
		if map_set.has(q_map):
			quests_total += 1
			if SideQuestEngine.get_quest_status(qid) == "completed":
				quests_cleared += 1

	var puzzles_solved: int = 0
	var puzzles_total: int = 0
	var all_hubs: Array[String] = []
	var unlocked_hubs: Array[String] = []
	for mid in map_ids:
		var m_v: Variant = DataRegistry.maps.get(mid, {})
		if typeof(m_v) == TYPE_DICTIONARY:
			var m_meta: Dictionary = m_v as Dictionary
			if bool(m_meta.get("fast_travel", false)):
				all_hubs.append(mid)
				if _is_atlas_hub_unlocked(mid):
					unlocked_hubs.append(mid)
		var bp_v: Variant = DataRegistry.map_blueprints.get(mid, {})
		if typeof(bp_v) == TYPE_DICTIONARY:
			var bp: Dictionary = bp_v as Dictionary
			var pzs_v: Variant = bp.get("puzzles", [])
			if typeof(pzs_v) == TYPE_ARRAY:
				for pz_v in (pzs_v as Array):
					if typeof(pz_v) != TYPE_DICTIONARY:
						continue
					var pz: Dictionary = pz_v as Dictionary
					var pz_id: String = str(pz.get("id", "puzzle_" + mid))
					var pz_flag: String = str(pz.get("flag", "flag_" + pz_id + "_solved"))
					puzzles_total += 1
					if GameState.has_flag(pz_flag):
						puzzles_solved += 1

	# Match live trade routes touching this region
	var trade_exports: Array[String] = []
	var trade_imports: Array[String] = []
	for tr_v in DataRegistry.trade_routes:
		if typeof(tr_v) != TYPE_DICTIONARY:
			continue
		var tr: Dictionary = tr_v as Dictionary
		var gid: String = str(tr.get("good_id", ""))
		var buy_at: String = str(tr.get("buy_low_at", ""))
		var sell_at: String = str(tr.get("sell_high_at", ""))
		var mult: float = float(tr.get("profit_mult", 1.5))
		var g_item_v: Variant = DataRegistry.items.get(gid, {})
		var g_name: String = str((g_item_v as Dictionary).get("name", gid)) if typeof(g_item_v) == TYPE_DICTIONARY else gid
		var buy_m_v: Variant = DataRegistry.maps.get(buy_at, {})
		var buy_name: String = str((buy_m_v as Dictionary).get("name", buy_at)) if typeof(buy_m_v) == TYPE_DICTIONARY else buy_at
		var sell_m_v: Variant = DataRegistry.maps.get(sell_at, {})
		var sell_name: String = str((sell_m_v as Dictionary).get("name", sell_at)) if typeof(sell_m_v) == TYPE_DICTIONARY else sell_at
		if map_set.has(buy_at):
			trade_exports.append("Buy %s -> Sell at %s (%.2fx)" % [g_name, sell_name, mult])
		if map_set.has(sell_at):
			trade_imports.append("Sell %s from %s Here (%.2fx)" % [g_name, buy_name, mult])

	return {
		"map_count": map_ids.size(),
		"stars_recruited": stars_recruited,
		"stars_total": stars_total,
		"quests_cleared": quests_cleared,
		"quests_total": quests_total,
		"puzzles_solved": puzzles_solved,
		"puzzles_total": puzzles_total,
		"all_hubs": all_hubs,
		"unlocked_hubs": unlocked_hubs,
		"trade_exports": trade_exports,
		"trade_imports": trade_imports,
	}


func _make_atlas_progress_bar(label_txt: String, done: int, total: int, fill_col: Color) -> VBoxContainer:
	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 3)

	var is_complete: bool = (total > 0 and done >= total)
	var status_str: String = "%s: %d / %d%s" % [label_txt, done, total, " ✓" if is_complete else ""]
	if total == 0:
		status_str = "%s: Sanctuary (0)" % label_txt
	var lbl: Label = UITheme.make_label(status_str, 11, UITheme.HP_GREEN if is_complete else UITheme.TEXT_CREAM)
	vb.add_child(lbl)

	var bar: ProgressBar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 10)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.show_percentage = false
	bar.min_value = 0.0
	bar.max_value = float(maxi(1, total))
	bar.value = float(total) if total == 0 else float(clampi(done, 0, total))

	var bg_sb: StyleBoxFlat = StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.06, 0.05, 0.10, 0.94)
	bg_sb.border_color = Color(0.32, 0.30, 0.42, 0.85)
	bg_sb.set_border_width_all(1)
	bg_sb.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", bg_sb)

	var fill_sb: StyleBoxFlat = StyleBoxFlat.new()
	fill_sb.bg_color = UITheme.HP_GREEN if is_complete else (Color(0.36, 0.44, 0.56, 0.65) if total == 0 else fill_col)
	fill_sb.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("fill", fill_sb)
	vb.add_child(bar)
	return vb


func _build_region_atlas_quick_card(return_to: String = "") -> PanelContainer:
	var total_regions: int = DataRegistry.region_atlas.size()
	var total_stars_rec: int = 0
	var total_stars_all: int = 0
	var total_quests_clr: int = 0
	var total_quests_all: int = 0
	var total_puzzles_slv: int = 0
	var total_puzzles_all: int = 0

	for reg_v in DataRegistry.region_atlas:
		if typeof(reg_v) != TYPE_DICTIONARY:
			continue
		var m: Dictionary = get_region_atlas_metrics(reg_v as Dictionary)
		total_stars_rec += int(m.get("stars_recruited", 0))
		total_stars_all += int(m.get("stars_total", 0))
		total_quests_clr += int(m.get("quests_cleared", 0))
		total_quests_all += int(m.get("quests_total", 0))
		total_puzzles_slv += int(m.get("puzzles_solved", 0))
		total_puzzles_all += int(m.get("puzzles_total", 0))

	var accent_col: Color = Color(0.45, 0.86, 0.96, 1.0)
	var card: PanelContainer = PanelContainer.new()
	card.name = "CartographerAtlasQuickCard"
	card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.10, 0.12, 0.18, 0.97), accent_col, 8, 2))
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	card.add_child(hb)

	var pt_frame: PanelContainer = PanelContainer.new()
	pt_frame.custom_minimum_size = Vector2(64, 64)
	pt_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.05, 0.10, 0.98), accent_col, 6, 2))
	var pt: TextureRect = TextureRect.new()
	pt.custom_minimum_size = Vector2(56, 56)
	pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pt.texture = DataRegistry.get_portrait_texture("clara_chart")
	pt_frame.add_child(pt)
	hb.add_child(pt_frame)

	var info_vb: VBoxContainer = VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 3)
	hb.add_child(info_vb)

	info_vb.add_child(UITheme.make_label(
		"◈ Cartographer's Atlas — Clara Meridian's %d-Region Political & Strategic Dossiers" % total_regions,
		15,
		UITheme.TEXT_GOLD
	))
	var sub_lbl: Label = UITheme.make_label(
		"★ Stars: %d/%d  •  ! Side Quests: %d/%d  •  ◆ Puzzles: %d/%d — Inspect faction control, Trade Arbitrage tips & 1-click regional fast-travel!" % [
			total_stars_rec, total_stars_all, total_quests_clr, total_quests_all, total_puzzles_slv, total_puzzles_all
		],
		12,
		UITheme.TEXT_CREAM
	)
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_vb.add_child(sub_lbl)

	var open_b: Button = Button.new()
	open_b.name = "OpenCartographerAtlasBtn"
	open_b.text = "◈ Cartographer's Atlas"
	open_b.custom_minimum_size = Vector2(204, 46)
	UITheme.style_button(open_b, UITheme.BORDER_GOLD)
	open_b.add_theme_font_size_override("font_size", 13)
	var cap_ret: String = return_to
	open_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("sfx_page_turn")
		_atlas_return_to = cap_ret
		_open_region_atlas()
	)
	hb.add_child(open_b)
	return card


func _open_region_atlas() -> void:
	_clear()
	var regions: Array = DataRegistry.region_atlas
	_title.text = "◈ Cartographer's Atlas — Clara Meridian's %d-Region Political Survey" % regions.size()

	if _atlas_return_to == "war_room":
		var back_wr: Button = Button.new()
		back_wr.text = "← Back to Elena's War Council"
		UITheme.style_button(back_wr, UITheme.BORDER_GOLD)
		back_wr.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_page_turn")
			_open_war_room()
		)
		_body.add_child(back_wr)
	elif _atlas_return_to == "library":
		var back_lib: Button = Button.new()
		back_lib.text = "← Back to Fortress Library"
		UITheme.style_button(back_lib, UITheme.BORDER_GOLD)
		back_lib.pressed.connect(func() -> void:
			AudioManager.play_sfx("sfx_page_turn")
			_open_gallery(_library_tab)
		)
		_body.add_child(back_lib)

	# Compute basin-wide totals
	var sum_maps: int = 0
	var sum_stars_rec: int = 0
	var sum_stars_all: int = 0
	var sum_quests_clr: int = 0
	var sum_quests_all: int = 0
	var sum_puzzles_slv: int = 0
	var sum_puzzles_all: int = 0
	var metrics_list: Array[Dictionary] = []

	for reg_v in regions:
		if typeof(reg_v) != TYPE_DICTIONARY:
			metrics_list.append({})
			continue
		var m: Dictionary = get_region_atlas_metrics(reg_v as Dictionary)
		metrics_list.append(m)
		sum_maps += int(m.get("map_count", 0))
		sum_stars_rec += int(m.get("stars_recruited", 0))
		sum_stars_all += int(m.get("stars_total", 0))
		sum_quests_clr += int(m.get("quests_cleared", 0))
		sum_quests_all += int(m.get("quests_total", 0))
		sum_puzzles_slv += int(m.get("puzzles_solved", 0))
		sum_puzzles_all += int(m.get("puzzles_total", 0))

	# Clara Meridian Header Card
	var head_card: PanelContainer = PanelContainer.new()
	head_card.name = "CartographerAtlasHeader"
	head_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.10, 0.11, 0.17, 0.97), UITheme.BORDER_GOLD, 8, 2))
	var head_hb: HBoxContainer = HBoxContainer.new()
	head_hb.add_theme_constant_override("separation", 14)
	head_card.add_child(head_hb)

	var clara_frame: PanelContainer = PanelContainer.new()
	clara_frame.custom_minimum_size = Vector2(78, 78)
	clara_frame.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.06, 0.05, 0.10, 0.98), UITheme.BORDER_GOLD, 6, 2))
	var clara_pt: TextureRect = TextureRect.new()
	clara_pt.name = "ClaraAtlasPortrait"
	clara_pt.custom_minimum_size = Vector2(70, 70)
	clara_pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	clara_pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	clara_pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	clara_pt.texture = DataRegistry.get_portrait_texture("clara_chart")
	clara_frame.add_child(clara_pt)
	head_hb.add_child(clara_frame)

	var head_vb: VBoxContainer = VBoxContainer.new()
	head_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_vb.add_theme_constant_override("separation", 5)
	head_hb.add_child(head_vb)

	head_vb.add_child(UITheme.make_label(
		"Clara Meridian (#60 — Earthly Compass Star)  •  Grand Atlas of the Two Realms",
		16,
		UITheme.TEXT_GOLD
	))
	var clara_quote: Label = UITheme.make_label(
		"Clara Meridian: \"Senate maps leave half the Silver-Weir blank and guess at the rest. Every pass, trade ledger, and ruin vault across all seven regions is charted right here—pick any unlocked hub to march at once!\"",
		13,
		UITheme.TEXT_CREAM
	)
	clara_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head_vb.add_child(clara_quote)

	var summary_strip: HBoxContainer = HBoxContainer.new()
	summary_strip.add_theme_constant_override("separation", 8)
	summary_strip.add_child(_make_unite_pill("◈ %d Regions (%d Maps)" % [regions.size(), sum_maps], Color(0.55, 0.88, 0.98, 1.0), Color(0.08, 0.16, 0.24, 0.94)))
	summary_strip.add_child(_make_unite_pill("★ Stars: %d / %d" % [sum_stars_rec, sum_stars_all], UITheme.TEXT_GOLD, Color(0.20, 0.15, 0.06, 0.94)))
	summary_strip.add_child(_make_unite_pill("! Side Quests: %d / %d" % [sum_quests_clr, sum_quests_all], Color(0.45, 0.94, 1.0, 1.0), Color(0.07, 0.18, 0.24, 0.94)))
	summary_strip.add_child(_make_unite_pill("◆ Puzzles: %d / %d" % [sum_puzzles_slv, sum_puzzles_all], UITheme.HP_GREEN, Color(0.08, 0.18, 0.12, 0.94)))
	head_vb.add_child(summary_strip)
	_body.add_child(head_card)

	var eff_cur_map: String = "fortress_courtyard" if GameState.current_map.begins_with("fortress_") else GameState.current_map

	# Render all 7 regional dossiers
	for idx in range(regions.size()):
		var reg_v: Variant = regions[idx]
		if typeof(reg_v) != TYPE_DICTIONARY:
			continue
		var reg: Dictionary = reg_v as Dictionary
		var metrics: Dictionary = metrics_list[idx]
		var rid: String = str(reg.get("id", "region_%d" % idx))
		var rname: String = str(reg.get("name", rid))
		var rfaction: String = str(reg.get("faction_control", ""))
		var rclimate: String = str(reg.get("climate", ""))
		var rtrade: String = str(reg.get("trade_specialty", ""))
		var rsummary: String = str(reg.get("strategic_summary", ""))
		var rnote: String = str(reg.get("traveler_note", ""))
		var rlandmarks_v: Variant = reg.get("notable_landmarks", [])
		var rlandmarks: Array[String] = []
		if typeof(rlandmarks_v) == TYPE_ARRAY:
			for lm_v in (rlandmarks_v as Array):
				rlandmarks.append(str(lm_v))

		var sr: int = int(metrics.get("stars_recruited", 0))
		var st: int = int(metrics.get("stars_total", 0))
		var qc: int = int(metrics.get("quests_cleared", 0))
		var qt: int = int(metrics.get("quests_total", 0))
		var ps: int = int(metrics.get("puzzles_solved", 0))
		var pt_cnt: int = int(metrics.get("puzzles_total", 0))
		var m_cnt: int = int(metrics.get("map_count", 0))
		var all_done: bool = (sr >= st and qc >= qt and ps >= pt_cnt)

		var card: PanelContainer = PanelContainer.new()
		card.name = "AtlasRegionCard_" + rid
		var c_border: Color = UITheme.HP_GREEN if all_done else UITheme.BORDER_GOLD
		var c_bg: Color = Color(0.09, 0.15, 0.12, 0.96) if all_done else Color(0.11, 0.09, 0.15, 0.96)
		var card_sb: StyleBoxFlat = UITheme.make_panel_style(c_bg, c_border, 8, 2)
		card_sb.content_margin_left = 14
		card_sb.content_margin_right = 14
		card_sb.content_margin_top = 10
		card_sb.content_margin_bottom = 10
		card.add_theme_stylebox_override("panel", card_sb)

		var cvb: VBoxContainer = VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 7)
		card.add_child(cvb)

		# Row 1: Region Title & Political Control
		var title_hb: HBoxContainer = HBoxContainer.new()
		title_hb.add_theme_constant_override("separation", 8)
		var name_lbl: Label = UITheme.make_label("%d. %s" % [idx + 1, rname], 16, UITheme.TEXT_GOLD)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_hb.add_child(name_lbl)
		title_hb.add_child(_make_unite_pill("%d Maps" % m_cnt, Color(0.68, 0.88, 0.98, 1.0), Color(0.08, 0.14, 0.22, 0.92)))
		if all_done:
			title_hb.add_child(_make_unite_pill("✓ REGION MASTERED", UITheme.HP_GREEN, Color(0.08, 0.22, 0.12, 0.96)))
		cvb.add_child(title_hb)

		var meta_lbl: Label = UITheme.make_label("⚑ %s   •   ☀ %s" % [rfaction, rclimate], 12, Color(0.74, 0.88, 0.96, 1.0))
		meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cvb.add_child(meta_lbl)

		# Row 2: Live Per-Region Completion Bars (Stars, Side Quests, Dungeon Puzzles)
		var bars_hb: HBoxContainer = HBoxContainer.new()
		bars_hb.add_theme_constant_override("separation", 12)
		bars_hb.add_child(_make_atlas_progress_bar("★ Stars Recruited", sr, st, Color(0.95, 0.78, 0.28, 1.0)))
		bars_hb.add_child(_make_atlas_progress_bar("! Side Quests", qc, qt, Color(0.32, 0.86, 0.96, 1.0)))
		bars_hb.add_child(_make_atlas_progress_bar("◆ Dungeon Puzzles", ps, pt_cnt, Color(0.42, 0.84, 0.52, 1.0)))
		cvb.add_child(bars_hb)

		# Row 3: Strategic Summary & Clara's Margin Note
		var sum_rtl: RichTextLabel = RichTextLabel.new()
		sum_rtl.bbcode_enabled = true
		sum_rtl.fit_content = true
		sum_rtl.scroll_active = false
		sum_rtl.add_theme_font_size_override("normal_font_size", 12)
		sum_rtl.add_theme_font_size_override("italics_font_size", 12)
		sum_rtl.add_theme_color_override("default_color", UITheme.TEXT_CREAM)
		sum_rtl.text = "%s\n%s" % [rsummary, rnote]
		cvb.add_child(sum_rtl)

		if not rlandmarks.is_empty():
			var lm_lbl: Label = UITheme.make_label("◆ Notable Landmarks: %s" % "  •  ".join(rlandmarks), 11, UITheme.TEXT_MUTED)
			lm_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cvb.add_child(lm_lbl)

		# Row 4: Trade Arbitrage Box
		var trade_box: PanelContainer = PanelContainer.new()
		var trade_sb: StyleBoxFlat = UITheme.make_panel_style(Color(0.08, 0.07, 0.11, 0.94), Color(0.76, 0.62, 0.28, 0.82), 5, 1)
		trade_sb.content_margin_left = 10
		trade_sb.content_margin_right = 10
		trade_sb.content_margin_top = 6
		trade_sb.content_margin_bottom = 6
		trade_box.add_theme_stylebox_override("panel", trade_sb)
		var trade_vb: VBoxContainer = VBoxContainer.new()
		trade_vb.add_theme_constant_override("separation", 3)
		trade_box.add_child(trade_vb)

		var spec_lbl: Label = UITheme.make_label("⚖ Trade Arbitrage & Specialty: %s" % rtrade, 12, Color(0.98, 0.86, 0.50, 1.0))
		spec_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		trade_vb.add_child(spec_lbl)

		var exports_v: Variant = metrics.get("trade_exports", [])
		var imports_v: Variant = metrics.get("trade_imports", [])
		var tip_parts: Array[String] = []
		if typeof(exports_v) == TYPE_ARRAY:
			for ex_v in (exports_v as Array):
				tip_parts.append("Export: %s" % str(ex_v))
		if typeof(imports_v) == TYPE_ARRAY:
			for im_v in (imports_v as Array):
				tip_parts.append("Import: %s" % str(im_v))
		if not tip_parts.is_empty():
			var tips_lbl: Label = UITheme.make_label(" • ".join(tip_parts), 11, Color(0.80, 0.94, 0.82, 1.0))
			tips_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			trade_vb.add_child(tips_lbl)
		cvb.add_child(trade_box)

		# Row 5: 1-Click "Travel to Region" Fast-Travel Buttons for Unlocked Hubs
		var travel_hb: HBoxContainer = HBoxContainer.new()
		travel_hb.add_theme_constant_override("separation", 8)
		var unlocked_hubs_v: Variant = metrics.get("unlocked_hubs", [])
		var unlocked_hubs: Array[String] = []
		if typeof(unlocked_hubs_v) == TYPE_ARRAY:
			for uh_v in (unlocked_hubs_v as Array):
				unlocked_hubs.append(str(uh_v))

		if unlocked_hubs.is_empty():
			var lock_btn: Button = Button.new()
			lock_btn.text = "× Travel to Region (Explore Hub on Foot or via Overworld to Unlock)"
			lock_btn.disabled = true
			UITheme.style_button(lock_btn, UITheme.BORDER_CRIMSON)
			lock_btn.add_theme_font_size_override("font_size", 12)
			travel_hb.add_child(lock_btn)
		else:
			for hub_id in unlocked_hubs:
				var hm_v: Variant = DataRegistry.maps.get(hub_id, {})
				var hname: String = str((hm_v as Dictionary).get("name", hub_id)) if typeof(hm_v) == TYPE_DICTIONARY else hub_id
				hname = hname.replace("Fortress Alabaster — Courtyard", "Fortress Alabaster")
				var t_btn: Button = Button.new()
				t_btn.name = "AtlasTravelBtn_" + hub_id
				var is_here: bool = (hub_id == eff_cur_map)
				t_btn.text = ("● Currently at %s" % hname) if is_here else ("✦ Travel to %s" % hname)
				t_btn.disabled = is_here
				UITheme.style_button(t_btn, UITheme.BORDER_GOLD if not is_here else Color(0.45, 0.72, 0.82, 0.9))
				t_btn.add_theme_font_size_override("font_size", 12)
				var cap_hub: String = hub_id
				t_btn.pressed.connect(func() -> void:
					AudioManager.play_sfx("sfx_door_open")
					_close()
					SceneRouter.goto_map(cap_hub, "default")
				)
				travel_hb.add_child(t_btn)
		cvb.add_child(travel_hb)

		_body.add_child(card)
