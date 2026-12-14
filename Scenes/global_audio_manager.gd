extends Node

@onready var music: AudioStreamPlayer = $Music
@onready var wind_background: AudioStreamPlayer = $Wind_Background
@onready var gusts: AudioStreamPlayer = $Gusts

var _panner: AudioEffectPanner
var _current: AmbienceProfile
var _gust_run := 0

func _ready():
	var bus := AudioServer.get_bus_index("Gusts")
	_panner = AudioServer.get_bus_effect(bus, 0) as AudioEffectPanner

func apply_profile(profile: AmbienceProfile) -> void:
	if profile == _current:
		return
	_current = profile
	_gust_run += 1
	gusts.stop()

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
		gusts.stream = g.stream
		gusts.pitch_scale = randf_range(g.pitch_range.x, g.pitch_range.y)
		gusts.volume_db = randf_range(g.volume_range.x, g.volume_range.y)
		_panner.pan = randf_range(g.pan_range.x, g.pan_range.y)
		gusts.play()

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
