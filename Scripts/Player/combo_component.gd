class_name ComboComponent
extends Node3D
#maintains the players combo, player will handle logic for using the combo

@export var max_combo : int = 999999 #negative means NO maximum, but rn b/c of the way it's being displayed max is 6 characters
@export var combo_decay_delay_max: float = 5.0 #how long until the combo decays
@export var normal_time_increase: float = 2.5 #how much time a normal hit adds to your combo timer

var current_combo: int
var combo_decay_timer: Timer
var perfect_streak := 0
var combo_timer_bar: ProgressBar

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	combo_decay_timer = get_node("ComboDecay")
	combo_decay_timer.one_shot = true
	combo_decay_timer.wait_time = combo_decay_delay_max
	combo_timer_bar = get_node("SubViewport/ProgressBar")

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if (not combo_decay_timer.is_stopped()):
		combo_timer_bar.visible = true
		combo_timer_bar.value = (combo_decay_timer.time_left / combo_decay_delay_max) * 100
	
func process_input(damage: ResourceMinigame.DamageType):
	match (damage):
		ResourceMinigame.DamageType.WEAK:
			perfect_streak = 0
			combo_decay_timer.stop()
			combo_decay_timer.timeout.emit()
		ResourceMinigame.DamageType.NORMAL:
			perfect_streak = 0
			if (not combo_decay_timer.is_stopped()):
				combo_decay_timer.start(min(combo_decay_delay_max, combo_decay_timer.time_left + normal_time_increase))
		ResourceMinigame.DamageType.CRITICAL:
			perfect_streak += 1
			_increase_combo()

func _increase_combo():
	combo_decay_timer.start(combo_decay_delay_max)
	current_combo += 1 + (int(current_combo / 3.0)) #explicit cast so it stops warning me, OBVIOUSLY I'M DOING INT DIVISION ON PURPOSE GAH
	if (max_combo >= 0):
		current_combo = min(current_combo, max_combo)

func _set_combo(amt: int):
	current_combo = amt
	if (max_combo >= 0):
		current_combo = min(max_combo, current_combo)

func _on_combo_timeout():
	_set_combo(0)
	combo_timer_bar.visible = false
