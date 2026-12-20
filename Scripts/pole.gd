extends StaticBody3D

func placement():
	var new_rope = get_node("Rope")

	var sign_x: int = randi_range(0, 1) * 2 - 1 if sign(position.x) == 0 else sign(position.x)
	var sign_z: int = randi_range(0, 1) * 2 - 1 if sign(position.z) == 0 else sign(position.z)

	new_rope.end_point = Vector3(2.181, 63.784, 2.181) * Vector3(sign_x, 1, sign_z)
	new_rope.start_point = position + Vector3(0, 0.9, 0)
	new_rope.end_rotation = 45 * sign(position.x) * sign(position.z)
	new_rope.start_rotation = -45 * sign(position.x) * sign(position.z)

	new_rope.update_rope()