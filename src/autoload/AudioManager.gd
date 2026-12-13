extends Node
## Crossfading BGM player and pooled SFX manager (headless-safe).

var _bgm_a: AudioStreamPlayer
var _bgm_b: AudioStreamPlayer
var _active_bgm: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var current_bgm_id: String = ""
var bgm_volume_db: float = -4.0
var sfx_volume_db: float = -2.0
var muted: bool = false
var _headless: bool = false


func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless"
	_bgm_a = AudioStreamPlayer.new()
	_bgm_b = AudioStreamPlayer.new()
	add_child(_bgm_a)
	add_child(_bgm_b)
	_active_bgm = _bgm_a
	for i in range(8):
		var sp := AudioStreamPlayer.new()
		add_child(sp)
		_sfx_pool.append(sp)


const BGM_ALIASES := {
	"bgm_duel_theme": "bgm_duel_oath",
	"bgm_war_battle": "bgm_war_drums",
	"bgm_boss_normal": "bgm_battle_boss",
	"bgm_boss_raid": "bgm_battle_raid_vanguard",
	"bgm_boss_final": "bgm_final_boss",
}


func play_bgm(bgm_id: String, fade_seconds: float = 0.75) -> void:
	bgm_id = BGM_ALIASES.get(bgm_id, bgm_id)
	if bgm_id == "" or bgm_id == current_bgm_id:
		return
	current_bgm_id = bgm_id
	if _headless or muted:
		return
	var path := "res://assets/audio/bgm/%s.ogg" % bgm_id
	if not ResourceLoader.exists(path):
		return
	var stream = load(path)
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		stream.loop = bgm_id not in ["bgm_victory", "bgm_gameover"]
	var next_player := _bgm_b if _active_bgm == _bgm_a else _bgm_a
	var prev_player := _active_bgm
	_active_bgm = next_player
	next_player.stream = stream
	next_player.volume_db = -36.0
	next_player.play()
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(next_player, "volume_db", bgm_volume_db, fade_seconds)
	if prev_player.playing:
		tw.tween_property(prev_player, "volume_db", -40.0, fade_seconds)
		tw.chain().tween_callback(prev_player.stop)


func stop_bgm() -> void:
	current_bgm_id = ""
	if _bgm_a:
		_bgm_a.stop()
	if _bgm_b:
		_bgm_b.stop()


func play_sfx(sfx_id: String) -> void:
	if _headless or muted or sfx_id == "":
		return
	var path := "res://assets/audio/sfx/%s.ogg" % sfx_id
	if not ResourceLoader.exists(path):
		return
	var stream = load(path)
	if stream == null:
		return
	for sp in _sfx_pool:
		if not sp.playing:
			sp.stream = stream
			sp.volume_db = sfx_volume_db
			sp.play()
			return
	_sfx_pool[0].stream = stream
	_sfx_pool[0].volume_db = sfx_volume_db
	_sfx_pool[0].play()
