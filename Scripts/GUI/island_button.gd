extends TextureButton

@export var connections: Array[TextureButton] = []
@export var down_button: TextureButton
@export var is_start = false

@onready var arrow = $Arrow

var is_next_island: bool = false

var paths_indices: Array[int]

# Called when the node enters the scene tree for the first time.
func _ready():
	arrow.visible = is_start
	modulate.a = 1.0 if is_start else 0.0

	pressed.connect(_on_pressed)

	if is_start:
		find_next_path()

func _on_pressed():
	if !is_next_island:
		return
	
	var nav = get_parent().get_parent()

	for button in nav.get_node("HBoxContainer4").get_children():
		button.is_next_island = false

	arrow.visible = true
	nav.move_down()

	for i in down_button.paths_indices:
		down_button.connections[i].is_next_island = true


func find_next_path():
	if connections.is_empty() or not paths_indices.is_empty():
		return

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

	for i in paths_indices:
		connections[i].modulate = Color.WHITE
		if arrow.visible:
			connections[i].is_next_island = true
		connections[i].find_next_path()
	queue_redraw()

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

func propagate_down():
	if down_button == null:
		return
	down_button.propagate_down()
	down_button.modulate = modulate
	down_button.arrow.visible = arrow.visible
	down_button.paths_indices = paths_indices.duplicate()
	if connections.is_empty():
		modulate.a = 0.0
		if down_button.modulate.a > 0.0:
			down_button.find_next_path.call_deferred()
	down_button.queue_redraw()

func _draw() -> void:
	var offset := Vector2(25.0, 25.0)

	for i in paths_indices:
		draw_line(Vector2.ZERO + offset, connections[i].global_position - global_position + offset, Color.BLACK, 1.0, true)
