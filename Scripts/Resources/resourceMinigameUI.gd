class_name ResourceMinigame
extends Node3D

@export var fill_wait := 1.5 #How long in seconds to get bar to 100%
@export var weak_max: float = 30.0 #Upper bound on weak damage
@export var crit_min: float = 90.0 #Lower bound on critcal damage
@export var crit_max: float = 100.0 #Upper bound on critcal damage
@export var combo_speed_scale: float = 10

@export var weak_hit_tint : Color
@export var normal_hit_tint : Color
@export var critical_hit_tint : Color
var bar : TextureProgressBar

var charging := false
var hide_timer : Timer

var current_combo : int = 0
var combo_text: RichTextLabel

enum DamageType {WEAK, NORMAL, CRITICAL}

signal end_minigame(damage: DamageType)

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	visible = false #ensure invisble on start
	bar = get_node("SubViewport/TextureProgressBar")
	hide_timer = get_node("HideDelayTimer")
	combo_text = get_node("SubViewport/ComboText")
	
	var perfect_mark : ColorRect = get_node("SubViewport/ColorRect")
	perfect_mark.size.x = (crit_max - crit_min) * bar.scale.x
	perfect_mark.position.x = bar.size.x * bar.scale.x * (crit_min/100.0)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	combo_text.text = str(current_combo)
	if (charging):
		if (bar.value < weak_max):
			bar.tint_progress = weak_hit_tint
		elif (bar.value >= crit_min and bar.value < crit_max):
			bar.tint_progress = critical_hit_tint
		else:
			bar.tint_progress = normal_hit_tint
			
		#emit a weak signal if they go over
		if (bar.value >= bar.max_value):
			bar.tint_progress = weak_hit_tint
			charging = false
			end_minigame.emit(DamageType.WEAK)
			hide_timer.start()
			
		bar.value += delta * max(
			((100 + combo_speed_scale * current_combo) / fill_wait), bar.step)

func StartMinigame():
	visible = true
	charging = true
	bar.value = 0
	
func Trigger():
	charging = false 
	if (bar.value < weak_max):
		end_minigame.emit(DamageType.WEAK)
	elif (bar.value >= crit_min and bar.value < crit_max):
		end_minigame.emit(DamageType.CRITICAL)
	else:
		end_minigame.emit(DamageType.NORMAL)
	hide_timer.start()

#method to delay hiding the bar so there's a brief visual after the player finishes the game
func _hide():
	visible = false
