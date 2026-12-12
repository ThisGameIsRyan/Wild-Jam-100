extends Node3D

@export var shadow_size: float = 0.2
@onready var decal = $Decal

# Called when the node enters the scene tree for the first time.
func _ready():
	decal.scale = Vector3.ONE * shadow_size


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass
