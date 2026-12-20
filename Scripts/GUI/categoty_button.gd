extends TextureButton

@onready var child_node = get_child(0)

# Called when the node enters the scene tree for the first time.
func _ready():
	pressed.connect(_on_pressed)
	child_node.visible = false


func _on_pressed():
	child_node.visible = !child_node.visible
	for child in get_parent().get_children():
		if child == self:
			continue
		child.child_node.visible = false