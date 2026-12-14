extends Node

@onready var music: AudioStreamPlayer = $Music
@onready var wind_background: AudioStreamPlayer = $Wind_Background
@onready var gusts: AudioStreamPlayer = $Gusts

var _panner: AudioEffectPanner
var _current: AmbienceProfile
var _gust_run := 0

var _music_tween: Tween

func _ready():
	gusts.stream = AudioStreamPolyphonic.new()
	
	var bus := AudioServer.get_bus_index("Gusts")
	_panner = AudioServer.get_bus_effect(bus, 0) as AudioEffectPanner

func apply_profile(profile: AmbienceProfile) -> void:
	
	if profile == _current:
		return
	_current = profile
	
	if profile == null or profile.music_tracks.is_empty():
		music.stop()
	else:
		play_music_track(0)
		
	_gust_run += 1
	gusts.stop()
	(gusts.stream as AudioStreamPolyphonic).polyphony = profile.gust_overlap if profile else 1
	
	gusts.max_polyphony = profile.gust_overlap if profile else 1

	if profile == null or profile.loop == null:
		wind_background.stop()
	elif wind_background.stream != profile.loop:
		wind_background.stream = profile.loop
		wind_background.play()

	if profile and not profile.gusts.is_empty():
		_gust_loop(_gust_run, profile.gusts)

func _gust_loop(run: int, list: Array[GustEntry]) -> void:
	while run == _gust_run:
		var g := _pick_weighted(list)
		await get_tree().create_timer(randf_range(g.wait_range.x, g.wait_range.y)).timeout
		if run != _gust_run:
			return
		if _panner:
			_panner.pan = randf_range(g.pan_range.x, g.pan_range.y)
		if not gusts.playing:
			gusts.play()
		var pb := gusts.get_stream_playback() as AudioStreamPlaybackPolyphonic
		pb.play_stream(g.stream, 0.0,
			randf_range(g.volume_range.x, g.volume_range.y),
			randf_range(g.pitch_range.x, g.pitch_range.y))

func _pick_weighted(list: Array[GustEntry]) -> GustEntry:
	var total := 0.0
	for g in list:
		total += g.weight
	var r := randf() * total
	for g in list:
		r -= g.weight
		if r <= 0.0:
			return g
	return list.back()


func play_music_track(index: int, fade := 1.0) -> void:
	if _current == null or index >= _current.music_tracks.size():
		return
	var stream: AudioStream = _current.music_tracks[index]
	if music.stream == stream and music.playing:
		return
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween()
	if music.playing:
		_music_tween.tween_property(music, "volume_db", -40.0, fade)
	_music_tween.tween_callback(_swap_music.bind(stream))
	_music_tween.tween_property(music, "volume_db", _current.music_volume_db, fade)

func _swap_music(stream: AudioStream) -> void:
	music.stream = stream
	music.volume_db = -40.0
	music.play()
