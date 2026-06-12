class_name CameraFx
extends Node

const BASE_FOV := 95.0

var cam: Camera3D
var trauma := 0.0
var tilt := 0.0
var speed_fov := 0.0


func _ready() -> void:
	cam = get_parent() as Camera3D


func add_trauma(t: float) -> void:
	trauma = minf(trauma + t, 1.0)


func punch_fov(amount: float) -> void:
	cam.fov = clampf(cam.fov + amount, 60.0, 130.0)


func set_motion(horizontal_speed: float, strafe: float) -> void:
	speed_fov = clampf(horizontal_speed * 0.7, 0.0, 16.0)
	tilt = lerpf(tilt, -strafe * 0.035, 0.18)


func _process(delta: float) -> void:
	trauma = maxf(trauma - delta * 2.2, 0.0)
	var sh := trauma * trauma
	cam.rotation = Vector3(
		randf_range(-1, 1) * sh * 0.06,
		randf_range(-1, 1) * sh * 0.06,
		tilt + randf_range(-1, 1) * sh * 0.09
	)
	cam.fov = lerpf(cam.fov, BASE_FOV + speed_fov, 1.0 - exp(-9.0 * delta))
