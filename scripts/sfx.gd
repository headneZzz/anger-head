class_name Sfx
extends Node

const NAMES := ["boing", "boing_big", "slap", "splat", "crack", "whoosh", "pop", "trombone", "win"]

var streams := {}


func _ready() -> void:
	for n in NAMES:
		streams[n] = load("res://sfx/%s.wav" % n)


func play(sound: String, pitch := 1.0, vol_db := 0.0, variance := 0.07) -> void:
	if not streams.has(sound) or streams[sound] == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = streams[sound]
	p.pitch_scale = maxf(0.1, pitch * randf_range(1.0 - variance, 1.0 + variance))
	p.volume_db = vol_db
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
