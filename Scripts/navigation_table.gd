extends Node3D

func object_interact() -> void:
	var ui = get_tree().current_scene.get_node("UI/Navigation")
	ui.visible = !ui.visible
