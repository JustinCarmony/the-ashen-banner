extends Node
## Crossfading BGM player and pooled SFX manager (headless-safe) with persistent audio settings.

const SETTINGS_PATH: String = "user://audio_settings.json"
const DEFAULT_MASTER_VOLUME_DB: float = 0.0
const DEFAULT_BGM_VOLUME_DB: float = -4.0
const DEFAULT_SFX_VOLUME_DB: float = -2.0
const DEFAULT_BGM_CROSSFADE_SEC: float = 0.65
const MIN_VOLUME_DB: float = -40.0
const MAX_VOLUME_DB: float = 6.0

const BGM_ALIASES: Dictionary = {
	"bgm_duel_theme": "bgm_duel_oath",
	"bgm_duel_rivals": "bgm_duel_oath",
	"bgm_duel_honor": "bgm_duel_oath",
	"bgm_final_duel": "bgm_theme_soren",
	"bgm_boss_malakor": "bgm_malakor_theme",
	"bgm_war_battle": "bgm_war_drums",
	"bgm_war_final": "bgm_war_desperate",
	"bgm_boss_normal": "bgm_battle_boss",
	"bgm_boss_raid": "bgm_battle_raid_vanguard",
	"bgm_boss_final": "bgm_final_boss",
}

var _bgm_a: AudioStreamPlayer
var _bgm_fade_player: AudioStreamPlayer
var _bgm_b: AudioStreamPlayer
var _active_bgm: AudioStreamPlayer
var _crossfade_tween: Tween = null
var _duck_tween: Tween = null
var _crossfade_in_offset_db: float = 0.0
var _duck_offset_db: float = 0.0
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
	_bgm_fade_player = AudioStreamPlayer.new()
	_bgm_b = _bgm_fade_player
	add_child(_bgm_a)
	add_child(_bgm_fade_player)
	_active_bgm = _bgm_a
	for _i in range(8):
		var sp: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(sp)
		_sfx_pool.append(sp)
	load_audio_settings()


func _exit_tree() -> void:
	_kill_crossfade_tween()
	_kill_duck_tween()


func _kill_crossfade_tween() -> void:
	if _crossfade_tween != null and _crossfade_tween.is_valid():
		_crossfade_tween.kill()
	_crossfade_tween = null


func _kill_duck_tween() -> void:
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = null


func _set_crossfade_in_offset_db(offset_db: float) -> void:
	_crossfade_in_offset_db = offset_db
	_sync_active_bgm_volume()


func _set_duck_offset_db(offset_db: float) -> void:
	_duck_offset_db = offset_db
	_sync_active_bgm_volume()


func _sync_active_bgm_volume() -> void:
	if _active_bgm != null and is_instance_valid(_active_bgm) and _active_bgm.playing:
		_active_bgm.volume_db = clampf(bgm_volume_db + _crossfade_in_offset_db + _duck_offset_db, -60.0, MAX_VOLUME_DB)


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
	if not muted and not _is_loading_settings and current_bgm_id != "" and (_active_bgm == null or not is_instance_valid(_active_bgm) or not _active_bgm.playing):
		play_bgm(current_bgm_id, 0.3)


func _apply_audio_settings() -> void:
	if not _headless:
		var master_idx: int = AudioServer.get_bus_index("Master")
		if master_idx >= 0 and master_idx < AudioServer.bus_count:
			AudioServer.set_bus_volume_db(master_idx, master_volume_db)
			AudioServer.set_bus_mute(master_idx, muted)
	_sync_active_bgm_volume()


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


func play_bgm(bgm_id: String, fade_seconds: float = DEFAULT_BGM_CROSSFADE_SEC, loop_override: int = -1) -> void:
	bgm_id = str(BGM_ALIASES.get(bgm_id, bgm_id))
	if bgm_id == "" or (bgm_id == current_bgm_id and _active_bgm != null and is_instance_valid(_active_bgm) and _active_bgm.playing):
		return
	var path: String = "res://assets/audio/bgm/%s.ogg" % bgm_id
	if not ResourceLoader.exists(path):
		return
	var is_headless_now: bool = _headless or DisplayServer.get_name() == "headless"
	if is_headless_now:
		current_bgm_id = bgm_id
		_kill_crossfade_tween()
		_kill_duck_tween()
		_crossfade_in_offset_db = 0.0
		_duck_offset_db = 0.0
		if _bgm_a != null and is_instance_valid(_bgm_a):
			_bgm_a.stop()
		if _bgm_fade_player != null and is_instance_valid(_bgm_fade_player):
			_bgm_fade_player.stop()
		return
	current_bgm_id = bgm_id
	if muted:
		_kill_crossfade_tween()
		_kill_duck_tween()
		_crossfade_in_offset_db = 0.0
		_duck_offset_db = 0.0
		if _bgm_a != null and is_instance_valid(_bgm_a):
			_bgm_a.stop()
		if _bgm_fade_player != null and is_instance_valid(_bgm_fade_player):
			_bgm_fade_player.stop()
		return
	var stream: AudioStream = load(path) as AudioStream
	if stream == null:
		return
	var should_loop: bool = (bgm_id not in ["bgm_victory", "bgm_gameover"]) if loop_override < 0 else (loop_override > 0)
	if stream is AudioStreamOggVorbis:
		var ogg_src: AudioStreamOggVorbis = stream as AudioStreamOggVorbis
		if ogg_src.loop != should_loop:
			var ogg_dup: AudioStreamOggVorbis = ogg_src.duplicate() as AudioStreamOggVorbis
			if ogg_dup != null:
				ogg_dup.loop = should_loop
				stream = ogg_dup

	_kill_crossfade_tween()
	var next_player: AudioStreamPlayer = _bgm_fade_player if _active_bgm == _bgm_a else _bgm_a
	var prev_player: AudioStreamPlayer = _active_bgm
	if next_player == null or not is_instance_valid(next_player):
		return
	if next_player.playing:
		next_player.stop()

	_active_bgm = next_player
	next_player.stream = stream

	var safe_fade: float = maxf(0.0, fade_seconds)
	if safe_fade <= 0.001 or not is_inside_tree():
		if prev_player != null and is_instance_valid(prev_player) and prev_player.playing:
			prev_player.stop()
		_crossfade_in_offset_db = 0.0
		next_player.play()
		_sync_active_bgm_volume()
		return

	_crossfade_in_offset_db = -36.0
	next_player.volume_db = clampf(bgm_volume_db + _crossfade_in_offset_db + _duck_offset_db, -60.0, MAX_VOLUME_DB)
	next_player.play()

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_method(_set_crossfade_in_offset_db, -36.0, 0.0, safe_fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if prev_player != null and is_instance_valid(prev_player) and prev_player.playing:
		tw.tween_property(prev_player, "volume_db", -40.0, safe_fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		var out_player: AudioStreamPlayer = prev_player
		tw.chain().tween_callback(func() -> void:
			if out_player != null and is_instance_valid(out_player) and out_player != _active_bgm:
				out_player.stop()
		)
	_crossfade_tween = tw


func duck_bgm_briefly(duration_sec: float = 1.1, db_drop: float = -7.5) -> void:
	if _headless or DisplayServer.get_name() == "headless" or muted or not is_inside_tree():
		return
	if _active_bgm == null or not is_instance_valid(_active_bgm) or not _active_bgm.playing:
		return
	var safe_duration: float = clampf(duration_sec, 0.15, 6.0)
	var safe_drop: float = clampf(-absf(db_drop), -24.0, 0.0)
	var attack_sec: float = minf(0.08, safe_duration * 0.20)
	var release_sec: float = minf(0.32, safe_duration * 0.35)
	var hold_sec: float = maxf(0.05, safe_duration - attack_sec - release_sec)

	_kill_duck_tween()
	var tw: Tween = create_tween()
	tw.tween_method(_set_duck_offset_db, _duck_offset_db, safe_drop, attack_sec).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(hold_sec)
	tw.tween_method(_set_duck_offset_db, safe_drop, 0.0, release_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_duck_tween = tw


func stop_bgm() -> void:
	current_bgm_id = ""
	_kill_crossfade_tween()
	_kill_duck_tween()
	_crossfade_in_offset_db = 0.0
	_duck_offset_db = 0.0
	if _bgm_a != null and is_instance_valid(_bgm_a):
		_bgm_a.stop()
	if _bgm_fade_player != null and is_instance_valid(_bgm_fade_player):
		_bgm_fade_player.stop()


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
