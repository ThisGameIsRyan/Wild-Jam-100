extends SpineSprite3D

var turn_speed = 0.075

# Called when the node enters the scene tree for the first time.
func _ready():
	get_animation_state().set_animation("idle", true)
	
	AnimationState.start_walk.connect(_play_walk)
	AnimationState.start_idle.connect(_play_idle)
	AnimationState.start_grab.connect(_play_grab)
	AnimationState.stop_grab.connect(_stop_grab)
	AnimationState.death.connect(_play_death)

func _play_walk():
	if !AnimationState.is_pulling:
		get_animation_state().set_animation("run", true)
		return
	get_animation_state().set_animation("pull", true)

func _play_idle():
	if !AnimationState.is_pulling:
		get_animation_state().set_animation("idle", true)
		return
	get_animation_state().set_animation("pull_idle", true)

func _play_grab():
	get_animation_state().set_animation("yoink", false)
	await get_tree().create_timer(0.6).timeout
	AnimationState.is_pulling = true
	AnimationState.is_facing_left = !AnimationState.is_facing_left
	if !AnimationState.is_idle:
		_play_walk()
		return
	_play_idle()

func _stop_grab():
	AnimationState.is_facing_left = !AnimationState.is_facing_left
	if !AnimationState.is_idle:
		_play_walk()
		return
	_play_idle()

func _play_death():
	get_animation_state().set_animation("death", false)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	var target_rot = 0.0 if AnimationState.is_facing_left != AnimationState.is_pulling else -PI
	rotation.y = move_toward(rotation.y, target_rot, delta / turn_speed)
