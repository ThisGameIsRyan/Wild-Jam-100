extends TextureButton

@export var connections: Array[TextureButton] = []
@export var down_button: TextureButton
@export var is_start = false

@onready var arrow = $Arrow
@onready var nav = get_parent().get_parent()

var is_next_island: bool = false

var paths_indices: Array[int]
var paths_distances: Array[int]
var trailing_connections: Array[TextureButton]
var wave_positions: Array[int]
var wave_strengths: Array[int]

var max_distance_to_end = 15
var distance_to_end = max_distance_to_end

var offset := Vector2(25.0, 25.0)

# Called when the node enters the scene tree for the first time.
func _ready():
	var distance_progress_bar = get_tree().current_scene.get_node("UI/DistanceProgressBar")

	distance_progress_bar.max_value = max_distance_to_end

	arrow.visible = is_start
	modulate.a = 1.0 if is_start else 0.0

	pressed.connect(_on_pressed)

	if is_start:
		find_next_path()

func _on_pressed():
	var current_scene = get_tree().current_scene
	var burner = current_scene.get_node("ObjectContainer/Burner")
	if !is_next_island or burner.next_island_distance > 0.0:
		return

	for button in trailing_connections:
		if not button.arrow.visible:
			continue
		var connection_index: int = button.connections.find(self)
		var slot: int = button.paths_indices.find(connection_index)
		if slot >= 0:
			current_scene.is_balloon_moving = true

			burner.next_island_distance = button.paths_distances[slot] / 2.0
			burner.distance_to_wave = button.wave_positions[slot] / 2.0
			burner.wave_strength = button.wave_strengths[slot]

			if burner.island_loaded != null:
				burner.island_loaded.queue_free()
				burner.island_loaded = null

			current_scene.get_node("ObjectContainer/Lift").object_interact()
		break
	
	for button in nav.get_node("HBoxContainer4").get_children():
		button.is_next_island = false

	arrow.visible = true
	nav.move_down()

	for i in down_button.paths_indices:
		down_button.connections[i].is_next_island = true


func find_next_path() -> void:
	if connections.is_empty() or not paths_indices.is_empty() or distance_to_end < 0:
		return

	if distance_to_end == 0:
		add_final_path()
	else:
		add_random_paths()

	if paths_indices.is_empty():
		return

	for i in paths_indices:
		connections[i].modulate = Color.WHITE
		if arrow.visible:
			connections[i].is_next_island = true
		connections[i].distance_to_end = distance_to_end - 1
		if not connections[i].trailing_connections.has(self):
			connections[i].trailing_connections.append(self)
		connections[i].find_next_path()
	queue_redraw()

func add_random_paths() -> void:
	var valid: Array[int] = []
	for i in connections.size():
		if not would_cross(connections[i]):
			valid.append(i)

	if valid.is_empty():
		return

	for n in randi_range(1, valid.size()):
		var index: int = valid.pick_random()
		if not paths_indices.has(index):
			paths_indices.append(index)

			var distance = int(roundf(randfn(1334.0, 200.0) if index == 0 else randfn(1886.5, 200.0)))
			paths_distances.append(distance)

			wave_positions.append(int(distance / 8.0 * 7.0))
			wave_strengths.append(int((max_distance_to_end - distance_to_end) / 3.0) + 1)

func add_final_path() -> void:
	var row := connections[0].get_parent()
	var center := row.get_child(int(row.get_child_count() / 2.0))
	var index := connections.find(center)
	if index == -1:
		return

	var straight := center.get_index() == get_index()
	paths_indices.append(index)

	var distance = int(roundf(randfn(1334.0, 200.0) if index == 0 else randfn(1886.5, 200.0)))
	paths_distances.append(distance)

	wave_positions.append(int(distance / 8.0 * 7.0))
	wave_strengths.append(5)

func would_cross(target: TextureButton) -> bool:
	var from := get_index()
	var to := target.get_index()

	for other in get_parent().get_children():
		if other == self:
			continue
		for i in other.paths_indices:
			var other_from: int = other.get_index()
			var other_to: int = other.connections[i].get_index()
			if (from - other_from) * (to - other_to) < 0:
				return true
	return false

func propagate_down() -> void:
	if down_button == null:
		return
	
	down_button.propagate_down()
	down_button.modulate = modulate
	down_button.arrow.visible = arrow.visible
	down_button.paths_indices = paths_indices.duplicate()
	down_button.paths_distances = paths_distances.duplicate()
	down_button.wave_positions = wave_positions.duplicate()
	down_button.wave_strengths = wave_strengths.duplicate()
	down_button.distance_to_end = distance_to_end

	down_button.trailing_connections.clear()
	for button in trailing_connections:
		if button.down_button != null:
			down_button.trailing_connections.append(button.down_button)
	
	if connections.is_empty():
		trailing_connections.clear()
		modulate.a = 0.0
		if down_button.modulate.a > 0.0:
			down_button.find_next_path.call_deferred()
	
	down_button.queue_redraw()

func _draw() -> void:
	for i in range(1, get_child_count()):
		get_child(i).visible = false

	for i in paths_indices.size():
		var end: Vector2 = connections[paths_indices[i]].global_position - global_position + offset
		draw_line(offset, end, Color.BLACK, 2.0, true)

		var label: Label = get_child(i + 1)
		label.text = str(paths_distances[i], "m")
		label.reset_size()
		label.position = (offset + end - label.size) / 2.0
		label.visible = true
