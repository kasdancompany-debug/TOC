extends Node
## Plays pooled sound effects on the SFX bus and looping music on the Music bus.
## Sounds are loaded by name from assets/audio, so any file can be replaced in place.

const SFX_PATH := "res://assets/audio/sfx/%s.wav"
const MUSIC_PATH := "res://assets/audio/music/%s.wav"
const POOL_SIZE := 20

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next: int = 0
var _last_played: Dictionary = {}
var _music: AudioStreamPlayer
var _music_name: String = ""
var _tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)


func _get_stream(path: String) -> AudioStream:
	if _streams.has(path):
		return _streams[path]
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path) as AudioStream
	_streams[path] = s
	return s


func play(sound: String, volume_db: float = 0.0, pitch_var: float = 0.06, pitch: float = 1.0) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(sound, -1000)) < 35:
		return
	_last_played[sound] = now
	var s := _get_stream(SFX_PATH % sound)
	if s == null:
		return
	var p := _pool[_next]
	_next = (_next + 1) % POOL_SIZE
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = maxf(0.1, pitch * (1.0 + randf_range(-pitch_var, pitch_var)))
	p.play()


func music(track: String, volume_db: float = -4.0) -> void:
	if track == _music_name and _music.playing:
		return
	_music_name = track
	var s := _get_stream(MUSIC_PATH % track)
	if s == null:
		_music.stop()
		return
	if s is AudioStreamWAV:
		var w := s as AudioStreamWAV
		if w.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(w.get_length() * w.mix_rate)
	if _tween:
		_tween.kill()
	_music.stream = s
	_music.volume_db = -30.0
	_music.play()
	_tween = create_tween()
	_tween.tween_property(_music, "volume_db", volume_db, 0.4)


func stop_music(fade: float = 0.4) -> void:
	_music_name = ""
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_music, "volume_db", -40.0, fade)
	_tween.tween_callback(_music.stop)
