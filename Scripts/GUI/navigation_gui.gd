extends Control

@export var top_island_buttons: Array[TextureButton] = []

var island_loaded: Node3D

func move_down():
	for button in top_island_buttons:
		button.propagate_down()