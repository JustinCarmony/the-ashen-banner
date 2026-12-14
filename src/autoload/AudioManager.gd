extends Node
## Crossfading BGM player and pooled SFX manager (headless-safe) with persistent audio settings.

const SETTINGS_PATH: String = "user://audio_settings.json"
const DEFAULT_MASTER_VOLUME_DB: float = 0.0
const DEFAULT_BGM_VOLUME_DB: float = -4.0
const DEFAULT_SFX_VOLUME_DB: float = -2.0
const MIN_VOLUME_DB: float = -40.0
const MAX_VOLUME_DB: float = 6.0

const BGM_ALIASES: Dictionary = {
	"bgm_duel_theme": "bgm_duel_oath",
	"bgm_duel_rivals": "bgm_duel_oath",
	"bgm_duel_honor": "bgm_duel_oath",
	"bgm_final_duel": "bgm_final_boss",
	"bgm_boss_malakor": "bgm_malakor_theme",
	"bgm_war_battle": "bgm_war_drums",
	"bgm_war_final": "bgm_war_desperate",
	"bgm_boss_normal": "bgm_battle_boss",
	"bgm_boss_raid": "bgm_battle_raid_vanguard",
	"bgm_boss_final": "bgm_final_boss",
}

var _bgm_a: AudioStreamPlayer
var _bgm_b: AudioStreamPlayer
var _active_bgm: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var current_bgm_id: String = ""
var _is_loading_settings: bool = false
var _headless: bool = false

var master_volume_db: float = DEFAULT_MASTER_VOLUME_DB:
	set = set_master_volume_db
var bgm_volume_db: float = DEFAULT_BGM_VOLUME_DB:
	set = set_bgm_volume_db
var sfx_volume_db: float = DEFAULT_SFX_VOLUME_DB:
	set = set_sfx_volume_db
var muted: bool = false:
	set = set_muted


func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless"
	_bgm_a = AudioStreamPlayer.new()
	_bgm_b = AudioStreamPlayer.new()
	add_child(_bgm_a)
	add_child(_bgm_b)
	_active_bgm = _bgm_a
	for _i in range(8):
		var sp: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(sp)
		_sfx_pool.append(sp)
	load_audio_settings()


func set_master_volume_db(value: float) -> void:
	master_volume_db = clampf(value, MIN_VOLUME_DB, MAX_VOLUME_DB)
	_apply_audio_settings()
	if not _is_loading_settings:
		save_audio_settings()


func set_bgm_volume_db(value: float) -> void:
	bgm_volume_db = clampf(value, MIN_VOLUME_DB, MAX_VOLUME_DB)
	_apply_audio_settings()
	if not _is_loading_settings:
		save_audio_settings()


func set_sfx_volume_db(value: float) -> void:
	sfx_volume_db = clampf(value, MIN_VOLUME_DB, MAX_VOLUME_DB)
	_apply_audio_settings()
	if not _is_loading_settings:
		save_audio_settings()


func set_muted(value: bool) -> void:
	muted = value
	_apply_audio_settings()
	if not _is_loading_settings:
		save_audio_settings()


func _apply_audio_settings() -> void:
	if not _headless:
		var master_idx: int = AudioServer.get_bus_index("Master")
		if master_idx >= 0 and master_idx < AudioServer.bus_count:
			AudioServer.set_bus_volume_db(master_idx, master_volume_db)
			AudioServer.set_bus_mute(master_idx, muted)
	if _active_bgm != null and is_instance_valid(_active_bgm) and _active_bgm.playing:
		_active_bgm.volume_db = bgm_volume_db


func save_audio_settings(path: String = SETTINGS_PATH) -> bool:
	var payload: Dictionary = {
		"master_volume_db": master_volume_db,
		"bgm_volume_db": bgm_volume_db,
		"sfx_volume_db": sfx_volume_db,
		"muted": muted,
	}
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload, "  "))
	f.close()
	return true


func load_audio_settings(path: String = SETTINGS_PATH) -> bool:
	_is_loading_settings = true
	master_volume_db = DEFAULT_MASTER_VOLUME_DB
	bgm_volume_db = DEFAULT_BGM_VOLUME_DB
	sfx_volume_db = DEFAULT_SFX_VOLUME_DB
	muted = false

	var loaded_ok: bool = false
	if FileAccess.file_exists(path):
		var raw: String = FileAccess.get_file_as_string(path)
		if not raw.is_empty():
			var parser: JSON = JSON.new()
			if parser.parse(raw) == OK and typeof(parser.data) == TYPE_DICTIONARY:
				var data: Dictionary = parser.data as Dictionary
				var m_v: Variant = data.get("master_volume_db", DEFAULT_MASTER_VOLUME_DB)
				if typeof(m_v) == TYPE_FLOAT or typeof(m_v) == TYPE_INT:
					master_volume_db = clampf(float(m_v), MIN_VOLUME_DB, MAX_VOLUME_DB)
				var b_v: Variant = data.get("bgm_volume_db", DEFAULT_BGM_VOLUME_DB)
				if typeof(b_v) == TYPE_FLOAT or typeof(b_v) == TYPE_INT:
					bgm_volume_db = clampf(float(b_v), MIN_VOLUME_DB, MAX_VOLUME_DB)
				var s_v: Variant = data.get("sfx_volume_db", DEFAULT_SFX_VOLUME_DB)
				if typeof(s_v) == TYPE_FLOAT or typeof(s_v) == TYPE_INT:
					sfx_volume_db = clampf(float(s_v), MIN_VOLUME_DB, MAX_VOLUME_DB)
				var mute_v: Variant = data.get("muted", false)
				if typeof(mute_v) == TYPE_BOOL:
					muted = bool(mute_v)
				loaded_ok = true

	_apply_audio_settings()
	_is_loading_settings = false
	return loaded_ok


func play_bgm(bgm_id: String, fade_seconds: float = 0.75) -> void:
	bgm_id = str(BGM_ALIASES.get(bgm_id, bgm_id))
	if bgm_id == "" or bgm_id == current_bgm_id:
		return
	current_bgm_id = bgm_id
	if _headless or muted:
		return
	var path: String = "res://assets/audio/bgm/%s.ogg" % bgm_id
	if not ResourceLoader.exists(path):
		return
	var stream: AudioStream = load(path) as AudioStream
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		var ogg: AudioStreamOggVorbis = stream as AudioStreamOggVorbis
		ogg.loop = bgm_id not in ["bgm_victory", "bgm_gameover"]
	var next_player: AudioStreamPlayer = _bgm_b if _active_bgm == _bgm_a else _bgm_a
	var prev_player: AudioStreamPlayer = _active_bgm
	_active_bgm = next_player
	next_player.stream = stream
	next_player.volume_db = -36.0
	next_player.play()
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(next_player, "volume_db", bgm_volume_db, fade_seconds)
	if prev_player.playing:
		tw.tween_property(prev_player, "volume_db", -40.0, fade_seconds)
		tw.chain().tween_callback(prev_player.stop)


func stop_bgm() -> void:
	current_bgm_id = ""
	if _bgm_a != null:
		_bgm_a.stop()
	if _bgm_b != null:
		_bgm_b.stop()


func play_sfx(sfx_id: String, volume_offset_db: float = 0.0) -> void:
	if _headless or muted or sfx_id == "":
		return
	var path: String = "res://assets/audio/sfx/%s.ogg" % sfx_id
	if not ResourceLoader.exists(path):
		return
	var stream: AudioStream = load(path) as AudioStream
	if stream == null:
		return
	var target_db: float = clampf(sfx_volume_db + volume_offset_db, -60.0, MAX_VOLUME_DB)
	for sp in _sfx_pool:
		if not sp.playing:
			sp.stream = stream
			sp.volume_db = target_db
			sp.play()
			return
	_sfx_pool[0].stream = stream
	_sfx_pool[0].volume_db = target_db
	_sfx_pool[0].play()
