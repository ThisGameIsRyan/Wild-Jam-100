class_name GustEntry
extends Resource

@export var stream: AudioStream
@export var pitch_range := Vector2(0.9, 1.1)
@export var volume_range := Vector2(-6.0, 0.0)
@export var wait_range := Vector2(4.0, 12.0)  # seconds before it plays
@export var weight := 1.0   # higher = picked more often
@export var pan_range := Vector2(-0.7, 0.7)  # x = leftmost, y = rightmost
