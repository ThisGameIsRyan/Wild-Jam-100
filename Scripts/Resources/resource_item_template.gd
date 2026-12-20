extends RigidBody3D

@export var item_name: String = ""
@export var start_texture: Texture

func _ready() -> void:
    if start_texture != null:
        get_node("Sprite3D").texture = start_texture