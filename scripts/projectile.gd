class_name Projectile
extends Area3D

var vel := Vector3.ZERO
var life := 6.0
var deflected := false

var poop: Node3D
var light: OmniLight3D


func _ready() -> void:
	collision_layer = 32
	collision_mask = 1 | 2
	monitoring = true

	var col := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.22
	col.shape = s
	add_child(col)

	poop = (load("res://assets/models/poop.glb") as PackedScene).instantiate()
	poop.scale = Vector3.ONE * 1.25
	poop.position = Vector3(0, -0.12, 0)
	add_child(poop)

	light = OmniLight3D.new()
	light.light_color = Color(0.85, 0.55, 0.2)
	light.omni_range = 2.5
	light.light_energy = 0.8
	add_child(light)

	body_entered.connect(_on_body)


func deflect(dir: Vector3) -> void:
	if deflected:
		return
	deflected = true
	vel = dir.normalized() * 18.0
	life = 5.0
	# Отбитое говно становится ЗОЛОТЫМ и летит во врагов, игроку не вредит
	collision_mask = 1 | 8
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.8, 0.2)
	gold.metallic = 0.9
	gold.roughness = 0.25
	gold.emission_enabled = true
	gold.emission = Color(1.0, 0.75, 0.15)
	gold.emission_energy_multiplier = 1.5
	for child in poop.get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).material_override = gold
	light.light_color = Color(1.0, 0.8, 0.2)
	light.light_energy = 1.4


func _physics_process(delta: float) -> void:
	global_position += vel * delta
	poop.rotate_y(delta * 7.0)
	life -= delta
	if life <= 0.0:
		queue_free()


func _on_body(body: Node) -> void:
	if deflected and body is Enemy:
		(body as Enemy).die(vel * 1.2 + Vector3.UP * 4.0)
		Game.I.ui.popup("СВОИМ ЖЕ ГОВНОМ!", Color(1.0, 0.8, 0.2))
		Game.I.sfx.play("pop", 1.6)
		queue_free()
		return
	if body is Player:
		Game.I.player_hit("ГОВНО ПОПАЛО В ЦЕЛЬ", false, global_position)
		queue_free()
	else:
		queue_free()
