class_name AmbienceProfile
extends Resource

@export var music_tracks: Array[AudioStream] = []  # [0] plays on level start
@export var music_volume_db := -6.0

@export var loop: AudioStream
@export var gusts: Array[GustEntry] = []
@export var loop_volume_db := -10.0
@export_range(1, 8) var gust_overlap := 1
