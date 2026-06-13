class_name Enemy
extends CharacterBody3D

enum Type { SHOOTER, RUNNER }

const KILL_POPUPS := ["ШМЯК!", "АННИГИЛЯЦИЯ", "УНИЧТОЖЕН", "ПРЯМО В ДУШУ", "ОТЛЕТЕЛ"]

var type := Type.SHOOTER
var shoot_t := 1.0
var is_dead := false
var aiming := false

var model: Node3D
var l_leg: Node3D
var r_leg: Node3D
var l_arm: Node3D
var r_arm: Node3D
var walk_phase := 0.0
var idle_t := 0.0

# Части тела для рэгдолла: {name, mesh, size, offset, mass}
var parts_info: Array = []


static func create(pos: Vector3, enemy_type: Type) -> Enemy:
	var e := Enemy.new()
	e.type = enemy_type
	e.position = pos
	return e


func _ready() -> void:
	collision_layer = 8
	collision_mask = 1 | 16
	# Лицом ко входу на уровень, а не спиной к игроку
	rotation.y = PI
	Game.I.register_enemy()

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.height = 1.8
	cap.radius = 0.35
	col.shape = cap
	col.position = Vector3(0, 0.9, 0)
	add_child(col)

	_build_model()


func _build_model() -> void:
	# Лоупольки из Blender: крестьянин кидает говном, рыцарь рубит
	var scene_path := "res://assets/models/peasant.glb" if type == Type.SHOOTER \
		else "res://assets/models/knight.glb"
	var inst: Node3D = (load(scene_path) as PackedScene).instantiate()
	var parts := {}
	for child in inst.get_children():
		if child is MeshInstance3D:
			parts[String(child.name)] = child

	model = Node3D.new()
	# Blender-фронт (-Y) после glTF-конвертации смотрит в +Z,
	# а look_at в Godot целится стороной -Z: разворачиваем модель
	model.rotation.y = PI
	add_child(model)

	_attach_part(parts, "Torso", null, Vector3(0, 1.14, 0), Vector3(0.54, 0.62, 0.4), Vector3.ZERO, 1.5)
	_attach_part(parts, "Head", null, Vector3(0, 1.63, 0), Vector3(0.4, 0.42, 0.4), Vector3(0, 0.04, 0), 0.6)
	l_leg = Node3D.new()
	l_leg.position = Vector3(-0.13, 0.85, 0)
	model.add_child(l_leg)
	_attach_part(parts, "LegL", l_leg, Vector3.ZERO, Vector3(0.18, 0.82, 0.22), Vector3(0, -0.4, 0), 0.45)
	r_leg = Node3D.new()
	r_leg.position = Vector3(0.13, 0.85, 0)
	model.add_child(r_leg)
	_attach_part(parts, "LegR", r_leg, Vector3.ZERO, Vector3(0.18, 0.82, 0.22), Vector3(0, -0.4, 0), 0.45)
	l_arm = Node3D.new()
	l_arm.position = Vector3(-0.33, 1.36, 0)
	model.add_child(l_arm)
	_attach_part(parts, "ArmL", l_arm, Vector3.ZERO, Vector3(0.16, 0.5, 0.16), Vector3(0, -0.23, 0), 0.35)
	r_arm = Node3D.new()
	r_arm.position = Vector3(0.33, 1.36, 0)
	model.add_child(r_arm)
	_attach_part(parts, "ArmR", r_arm, Vector3.ZERO, Vector3(0.16, 0.5, 0.16), Vector3(0, -0.23, 0), 0.35)
	inst.queue_free()


func _attach_part(parts: Dictionary, part_name: String, pivot: Node3D, pos: Vector3,
		shape_size: Vector3, shape_offset: Vector3, part_mass: float) -> void:
	if not parts.has(part_name):
		push_warning("Нет части модели: " + part_name)
		return
	var mi: MeshInstance3D = parts[part_name]
	mi.get_parent().remove_child(mi)
	var target := pivot if pivot != null else model
	target.add_child(mi)
	mi.position = pos
	mi.rotation = Vector3.ZERO
	parts_info.append({
		"name": part_name, "mesh": mi,
		"size": shape_size, "offset": shape_offset, "mass": part_mass,
	})


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	var p := Game.I.player
	if p == null or Game.I.dead or Game.I.finished or p.is_dead or not Game.I.started:
		velocity.x = 0
		velocity.z = 0
		aiming = false
		if not is_on_floor():
			velocity.y -= 16.0 * delta
		move_and_slide()
		_animate(delta)
		return

	var eye_pos := global_position + Vector3.UP * 1.5
	var target := p.global_position + Vector3.UP * 1.3
	var dist := eye_pos.distance_to(target)
	var sees := false
	if dist < 28.0:
		var ray := PhysicsRayQueryParameters3D.create(eye_pos, target, 1)
		sees = get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

	var look_target := Vector3(p.global_position.x, global_position.y, p.global_position.z)
	if type == Type.RUNNER:
		if sees and dist < 24.0:
			var dir := (p.global_position - global_position)
			dir.y = 0.0
			dir = dir.normalized()
			velocity.x = dir.x * 5.0
			velocity.z = dir.z * 5.0
			if global_position.distance_to(look_target) > 0.1:
				look_at(look_target, Vector3.UP)
			if dist < 1.4:
				Game.I.player_hit("ЗАРУБЛЕН КИБЕР-РЫЦАРЕМ", false, global_position)
		else:
			velocity.x = 0
			velocity.z = 0
	else:
		aiming = sees
		if sees:
			if global_position.distance_to(look_target) > 0.1:
				look_at(look_target, Vector3.UP)
			shoot_t -= delta
			if shoot_t <= 0.0:
				shoot_t = 1.3
				_shoot(target)

	if not is_on_floor():
		velocity.y -= 16.0 * delta
	move_and_slide()
	_animate(delta)


func _animate(delta: float) -> void:
	idle_t += delta
	var h_speed := Vector2(velocity.x, velocity.z).length()
	var swing := 0.0
	if h_speed > 0.5:
		walk_phase += delta * h_speed * 2.4
		swing = sin(walk_phase) * 0.85
		model.position.y = absf(sin(walk_phase)) * 0.06
	else:
		swing = sin(idle_t * 1.8) * 0.06
		model.position.y = 0.0
	l_leg.rotation.x = swing
	r_leg.rotation.x = -swing
	l_arm.rotation.x = -swing * 0.8
	if aiming:
		# Целится с двух рук, драматично
		r_arm.rotation.x = -PI / 2.0 + 0.1
		l_arm.rotation.x = -PI / 2.0 + 0.25
	else:
		r_arm.rotation.x = swing * 0.8


func _shoot(target: Vector3) -> void:
	var muzzle := global_position + Vector3.UP * 1.35 - global_transform.basis.z * 0.6
	var proj := Projectile.new()
	proj.vel = (target - muzzle).normalized() * 9.0
	Game.I.add_child(proj)
	proj.global_position = muzzle
	Game.I.sfx.play("pop", 0.6, -4.0)


func die(impulse: Vector3) -> void:
	if is_dead:
		return
	is_dead = true
	Game.I.enemy_killed()
	Game.I.ui.popup(KILL_POPUPS.pick_random(), Color(1.0, 0.5, 0.1))
	Game.I.sfx.play("splat", 1.0, 0.0)
	Game.I.sfx.play("pop", 1.4, -6.0)

	# РЭГДОЛЛ: части тела остаются связанными джоинтами и падают как кукла
	var corpse := Node3D.new()
	Game.I.add_child(corpse)
	var bodies := {}
	for part in parts_info:
		# Части рэгдолла: KillerProp, летящий труп убивает живых
		var rb := KillerProp.new()
		rb.kill_label = "ТРУПОМ ТОВАРИЩА"
		rb.collision_layer = 16
		rb.collision_mask = 1 | 8 | 16
		rb.mass = part["mass"]
		rb.linear_damp = 0.3
		rb.angular_damp = 1.5
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = part["size"]
		col.shape = shape
		col.position = part["offset"]
		rb.add_child(col)
		var src: MeshInstance3D = part["mesh"]
		var xform: Transform3D = src.global_transform
		src.get_parent().remove_child(src)
		rb.add_child(src)
		src.transform = Transform3D.IDENTITY
		corpse.add_child(rb)
		rb.global_transform = xform
		bodies[part["name"]] = rb

	var joint_defs := [
		["Torso", "Head", Vector3(0, 1.50, 0)],
		["Torso", "ArmL", Vector3(-0.33, 1.36, 0)],
		["Torso", "ArmR", Vector3(0.33, 1.36, 0)],
		["Torso", "LegL", Vector3(-0.13, 0.85, 0)],
		["Torso", "LegR", Vector3(0.13, 0.85, 0)],
	]
	for jd in joint_defs:
		if not bodies.has(jd[0]) or not bodies.has(jd[1]):
			continue
		var joint := PinJoint3D.new()
		corpse.add_child(joint)
		joint.global_position = to_global(jd[2])
		joint.node_a = (bodies[jd[0]] as RigidBody3D).get_path()
		joint.node_b = (bodies[jd[1]] as RigidBody3D).get_path()

	if bodies.has("Torso"):
		var torso := bodies["Torso"] as RigidBody3D
		torso.sleeping = false
		torso.apply_central_impulse(impulse * torso.mass)
		torso.angular_velocity = Vector3(randf_range(-5, 5), randf_range(-5, 5), randf_range(-5, 5))
	if bodies.has("Head"):
		(bodies["Head"] as RigidBody3D).apply_central_impulse(impulse * 0.3)
	Game.I.get_tree().create_timer(10.0).timeout.connect(corpse.queue_free)

	_confetti(global_position + Vector3.UP * 1.2)
	queue_free()


func _confetti(pos: Vector3) -> void:
	var p := GPUParticles3D.new()
	p.amount = 40
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 1.3
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0, 1, 0)
	m.spread = 75.0
	m.initial_velocity_min = 4.0
	m.initial_velocity_max = 9.0
	m.gravity = Vector3(0, -12, 0)
	m.scale_min = 0.6
	m.scale_max = 1.5
	m.color = Color(1.0, 0.4, 0.6)
	m.hue_variation_min = -0.5
	m.hue_variation_max = 0.5
	p.process_material = m
	var quad := QuadMesh.new()
	quad.size = Vector2(0.12, 0.12)
	var qm := StandardMaterial3D.new()
	qm.vertex_color_use_as_albedo = true
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = qm
	p.draw_pass_1 = quad
	Game.I.add_child(p)
	p.global_position = pos
	p.emitting = true
	Game.I.get_tree().create_timer(2.5).timeout.connect(p.queue_free)
