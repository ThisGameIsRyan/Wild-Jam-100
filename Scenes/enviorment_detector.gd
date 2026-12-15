extends Node3D

# --- Shore detection ---
@export var rings := 3                 # number of circles around the player
@export var ring_spacing := 3.0        # meters between circles
@export var points_per_ring := 6       # points on the first circle; outer circles get more
@export var ray_height := 10.0
@export var ray_depth := 60.0
@export_range(1.0, 50.0, 0.5) var max_height := 3   # waves go silent this high above the water
@export_range(0.0, 5.0, 0.1) var height_offset := 0.5   # height above the water that still counts as full volume
@export var smoothing := 3.0
@export_flags_3d_physics var ray_mask := 0b100   # layer 3
@export var debug_draw := true

# --- Waves ---
@export var wave_sounds: Array[AudioStream] = []
@export var wave_wait := Vector2(1.5, 4.0)       # seconds between waves
@export var wave_pitch := Vector2(0.9, 1.1)
@export var wave_volume := Vector2(-6.0, 0.0)
@export_range(1, 16) var wave_overlap := 4       # max waves at once

@onready var waves: AudioStreamPlayer3D = $Waves

@export var use_3d_falloff := true      # Godot's distance attenuation
@export_range(0.0, 1.0, 0.05) var water_amount_strength := 1.0
@export var use_height := true    

@export var fade_in_speed := 1.5    # how fast waves get louder (per second)
@export var fade_out_speed := 0.5   # how fast they get quieter: 0.5 = about 2 s from full to silent

var _target_vol := 0.0
var _current_vol := 0.0

var _imm := ImmediateMesh.new()
var _debug_mesh: MeshInstance3D
var _debug_rays: Array = []
var _timer := 0.0
var _wave_timer := 0.0
var _target_pos := Vector3.ZERO
var _target_db := -80.0
var _has_water := false

func _ready():
	waves.top_level = true
	var poly := AudioStreamPolyphonic.new()
	poly.polyphony = wave_overlap
	waves.stream = poly
	waves.play()

	_debug_mesh = MeshInstance3D.new()
	_debug_mesh.mesh = _imm
	_debug_mesh.top_level = true
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.no_depth_test = true
	_debug_mesh.material_override = mat
	add_child(_debug_mesh)

func _physics_process(delta):
	waves.attenuation_model = (AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		if use_3d_falloff else AudioStreamPlayer3D.ATTENUATION_DISABLED)
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.2
		_sample()
		_debug_mesh.visible = debug_draw
		if debug_draw:
			_draw_debug()
	waves.global_position = waves.global_position.lerp(_target_pos, delta * smoothing)
	var speed := fade_in_speed if _target_vol > _current_vol else fade_out_speed
	_current_vol = move_toward(_current_vol, _target_vol, speed * delta)
	waves.volume_db = linear_to_db(maxf(_current_vol, 0.0001))

	if not _has_water:
		_wave_timer = 0.0
	_wave_timer -= delta
	if _wave_timer <= 0.0 and _has_water:
		_wave_timer = randf_range(wave_wait.x, wave_wait.y)
		_play_wave()

func _circle_points() -> Array[Vector3]:
	var pts: Array[Vector3] = [Vector3.ZERO]   # center point
	for r in range(1, rings + 1):
		var count := points_per_ring * r
		for i in count:
			var angle := TAU * i / count
			pts.append(Vector3(cos(angle), 0, sin(angle)) * r * ring_spacing)
	return pts

func _play_wave():
	if wave_sounds.is_empty() or not _has_water:
		return
	var pb := waves.get_stream_playback() as AudioStreamPlaybackPolyphonic
	if pb == null:
		return
	pb.play_stream(wave_sounds.pick_random(), 0.0,
		randf_range(wave_volume.x, wave_volume.y),
		randf_range(wave_pitch.x, wave_pitch.y),
		AudioServer.PLAYBACK_TYPE_DEFAULT, waves.bus)

func _sample():
	var space := get_world_3d().direct_space_state
	var player := get_parent() as CollisionObject3D
	var points := _circle_points()
	var water_sum := Vector3.ZERO
	var water_count := 0
	_debug_rays.clear()

	for offset in points:
		var p := global_position + offset
		var from := p + Vector3.UP * ray_height
		var to := p + Vector3.DOWN * ray_depth
		var q := PhysicsRayQueryParameters3D.create(from, to, ray_mask)
		if player:
			q.exclude = [player.get_rid()]
		var hit := space.intersect_ray(q)
		if hit and hit.collider.is_in_group("water"):
			water_sum += hit.position
			water_count += 1
			_debug_rays.append([from, hit.position, Color.BLUE])
		elif hit:
			_debug_rays.append([from, hit.position, Color.GREEN])
		else:
			_debug_rays.append([from, to, Color.RED])

	_has_water = water_count > 0
	if not _has_water:
		_target_vol = 0.0
		return

	_target_pos = water_sum / water_count
	var ratio := float(water_count) / points.size()
	var water_factor := lerpf(1.0, ratio, water_amount_strength)
	var height_above := maxf(global_position.y - _target_pos.y - height_offset, 0.0)
	var height_factor := clampf(1.0 - height_above / max_height, 0.0, 1.0) if use_height else 1.0
	_target_vol = water_factor * height_factor
	
func _draw_debug():
	_imm.clear_surfaces()
	_imm.surface_begin(Mesh.PRIMITIVE_LINES)
	for r in _debug_rays:
		_imm.surface_set_color(r[2])
		_imm.surface_add_vertex(r[0])
		_imm.surface_set_color(r[2])
		_imm.surface_add_vertex(r[1])
	if _has_water:
		for axis in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
			_imm.surface_set_color(Color.YELLOW)
			_imm.surface_add_vertex(_target_pos - axis)
			_imm.surface_set_color(Color.YELLOW)
			_imm.surface_add_vertex(_target_pos + axis)
	_imm.surface_end()
