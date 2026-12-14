extends Node3D

@export var ambience: AmbienceProfile

func _ready():
	GlobalAudioPlayer.apply_profile(ambience)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
