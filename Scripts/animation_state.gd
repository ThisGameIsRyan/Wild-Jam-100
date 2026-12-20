extends Node

var is_pulling = false
var is_idle = true
var is_facing_left = true

signal start_walk
signal start_idle
signal start_grab
signal stop_grab
signal death