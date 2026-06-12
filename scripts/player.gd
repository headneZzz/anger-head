class_name Player
extends CharacterBody3D

const SPEED := 9.0
const GROUND_ACCEL := 70.0
const AIR_ACCEL := 28.0
const JUMP := 6.2
const GRAVITY := 16.0
const MOUSE_SENS := 0.0022
const POGO_FORCE := 17.0
const POGO_RANGE := 4.5
const ATTACK_CD := 0.45
const POGO_CD := 0.55
const TORNADO_CD := 4.0
const TORNADO_RADIUS := 4.5
const HOOK_CD := 1.2
const HOOK_RANGE := 38.0
const HOOK_SPEED := 24.0

var head: Node3D
var cam: Camera3D
var fx: CameraFx
var appendage: Appendage

var attack_cd := 0.0
var pogo_cd := 0.0
var tornado_cd := 0.0
var hook_cd := 0.0
var stun := 0.0
var slap_rearm := 0.0
var coyote := 0.0
var invuln := 0.0
var spinning := 0.0
var hooked := false
var hook_point := Vector3.ZERO
var hook_t := 0.0
var heli_snd_t := 0.0
var air_pogo_charge := true
var is_dead := false
var strafe_input := 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 16

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.height = 1.8
	cap.radius = 0.35
	col.shape = cap
	col.position = Vector3(0, 0.9, 0)
	add_child(col)

	head = Node3D.new()
	head.position = Vector3(0, 1.55, 0)
	add_child(head)

	cam = Camera3D.new()
	cam.fov = CameraFx.BASE_FOV
	cam.near = 0.05
	head.add_child(cam)
	cam.make_current()

	fx = CameraFx.new()
	cam.add_child(fx)

	appendage = Appendage.new()
	head.add_child(appendage)


func _unhandled_input(event: InputEvent) -> void:
	if is_dead or Game.I.finished or not Game.I.started:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENS)
		head.rotation.x = clampf(head.rotation.x - event.relative.y * MOUSE_SENS, -1.45, 1.45)


func _physics_process(delta: float) -> void:
	if not Game.I.started:
		return
	if is_dead or Game.I.finished:
		velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 30.0 * delta)
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
		move_and_slide()
		return

	attack_cd = maxf(attack_cd - delta, 0.0)
	pogo_cd = maxf(pogo_cd - delta, 0.0)
	tornado_cd = maxf(tornado_cd - delta, 0.0)
	hook_cd = maxf(hook_cd - delta, 0.0)
	stun = maxf(stun - delta, 0.0)
	slap_rearm = maxf(slap_rearm - delta, 0.0)
	invuln = maxf(invuln - delta, 0.0)

	# Торнадо: докручиваем оборот
	if spinning > 0.0:
		var step := TAU * delta / 0.45
		rotation.y += step
		spinning -= step

	if hooked:
		_hook_move(delta)
		_update_hud()
		return

	var input_2d := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	strafe_input = input_2d.x
	var wish := (transform.basis * Vector3(input_2d.x, 0, input_2d.y))
	wish.y = 0.0
	if wish.length() > 0.01:
		wish = wish.normalized()

	var accel := GROUND_ACCEL if is_on_floor() else AIR_ACCEL
	var speed_mult := 0.4 if stun > 0.0 else 1.0
	velocity.x = move_toward(velocity.x, wish.x * SPEED * speed_mult, accel * delta)
	velocity.z = move_toward(velocity.z, wish.z * SPEED * speed_mult, accel * delta)

	if is_on_floor():
		coyote = 0.12
		air_pogo_charge = true
	else:
		coyote = maxf(coyote - delta, 0.0)
		velocity.y -= GRAVITY * delta

	if Input.is_action_just_pressed("jump") and coyote > 0.0:
		velocity.y = JUMP
		coyote = 0.0

	# Вертолёт: зажат прыжок в воздухе при падении
	if not is_on_floor() and Input.is_action_pressed("jump") and velocity.y < -0.5 and stun <= 0.0:
		velocity.y = maxf(velocity.y, -1.8)
		appendage.set_heli(true)
		heli_snd_t -= delta
		if heli_snd_t <= 0.0:
			heli_snd_t = 0.22
			Game.I.sfx.play("whoosh", 1.6, -12.0)
	else:
		appendage.set_heli(false)

	if Input.is_action_just_pressed("attack"):
		_try_attack()
	if Input.is_action_just_pressed("pogo"):
		_try_pogo()
	if Input.is_action_just_pressed("tornado"):
		_try_tornado()
	if Input.is_action_just_pressed("hook"):
		_try_hook()

	move_and_slide()
	_update_hud()


func _update_hud() -> void:
	var h_speed := Vector2(velocity.x, velocity.z).length()
	fx.set_motion(h_speed, strafe_input)
	Game.I.fisheye_target = 0.10 + clampf(h_speed * 0.014, 0.0, 0.22) + (0.18 if hooked else 0.0)
	if Game.I.ui:
		Game.I.ui.set_pogo_ready(pogo_cd <= 0.0 and (is_on_floor() or air_pogo_charge) and stun <= 0.0)
		Game.I.ui.set_abilities(tornado_cd <= 0.0, hook_cd <= 0.0 and not hooked)


func _try_attack() -> void:
	if attack_cd > 0.0 or stun > 0.0:
		return
	attack_cd = ATTACK_CD
	var fwd := -cam.global_transform.basis.z
	appendage.whip(fwd)
	Game.I.sfx.play("whoosh", 1.1)
	await get_tree().create_timer(0.1).timeout
	if is_dead or not is_inside_tree():
		return
	_attack_hit(fwd)


func _attack_hit(fwd: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	# Бокс во весь рост: чтобы шлепок доставал и низкие столы, и головы
	var hitbox := BoxShape3D.new()
	hitbox.size = Vector3(1.5, 2.2, 2.2)
	query.shape = hitbox
	query.transform = Transform3D(cam.global_basis, cam.global_position + fwd * 1.6 + Vector3.DOWN * 0.4)
	query.collision_mask = 8 | 16 | 32
	query.collide_with_areas = true
	var hits := space.intersect_shape(query, 12)
	var hit_something := false
	for h in hits:
		var c: Object = h["collider"]
		if c is Enemy:
			(c as Enemy).die(fwd * 14.0 + Vector3.UP * 5.0)
			hit_something = true
		elif c is Projectile:
			(c as Projectile).deflect(fwd)
			Game.I.ui.popup("ВЕРНУЛ ГОВНО!", Color(1.0, 0.8, 0.2))
			Game.I.sfx.play("boing", 1.6)
			hit_something = true
		elif c is Door:
			(c as Door).hit(fwd * 26.0)
			hit_something = true
		elif c is RigidBody3D:
			var rb := c as RigidBody3D
			rb.freeze = false
			rb.sleeping = false
			# Запускаем с фиксированной скоростью: и стол, и машина летят сочно
			rb.linear_velocity = fwd * 15.0 + Vector3.UP * 5.0
			rb.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
			Game.I.ui.popup("БДЫЩ!", Color(1.0, 0.8, 0.2))
			Game.I.sfx.play("crack", 1.3, -4.0)
			hit_something = true
	if hit_something:
		fx.add_trauma(0.45)
		Game.I.hitstop()


func _try_pogo() -> void:
	if pogo_cd > 0.0 or stun > 0.0:
		return
	if not is_on_floor() and not air_pogo_charge:
		return
	var fwd := -cam.global_transform.basis.z
	var from := cam.global_position
	var ray := PhysicsRayQueryParameters3D.create(from, from + fwd * POGO_RANGE, 1 | 8 | 16)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		# Холостой пшик: член грустно вытянулся в пустоту
		pogo_cd = 0.3
		appendage.telescope(from + fwd * POGO_RANGE * 0.6, true)
		Game.I.sfx.play("whoosh", 0.7, -6.0)
		return

	pogo_cd = POGO_CD
	var bounce := POGO_FORCE
	var c: Object = hit["collider"]
	if c is Enemy:
		(c as Enemy).die(fwd * 10.0 + Vector3.DOWN * 6.0)
		bounce *= 1.35
		Game.I.ui.popup("ПОГО-ФАТАЛИТИ!", Color(1.0, 0.3, 0.9))
		Game.I.sfx.play("splat", 1.0, 0.0)
	elif not is_on_floor():
		air_pogo_charge = false

	appendage.telescope(hit["position"], false)
	velocity = -fwd * bounce
	velocity.y = maxf(velocity.y, 7.5)
	Game.I.sfx.play("boing_big", clampf(bounce / POGO_FORCE, 0.9, 1.4))
	fx.add_trauma(0.4)
	fx.punch_fov(8.0)
	Game.I.fisheye_punch(0.25)


func _try_tornado() -> void:
	if tornado_cd > 0.0 or stun > 0.0:
		return
	tornado_cd = TORNADO_CD
	spinning = TAU
	appendage.whip(transform.basis.x * 3.0 + Vector3.UP * 0.8)
	Game.I.sfx.play("whoosh", 0.8, 2.0)
	Game.I.sfx.play("boing_big", 1.25, -4.0)
	Game.I.ui.popup("ТОРНАДО!", Color(0.5, 0.9, 1.0))
	fx.add_trauma(0.5)
	fx.punch_fov(10.0)
	Game.I.fisheye_punch(0.3)

	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = TORNADO_RADIUS
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * 1.2)
	query.collision_mask = 8 | 16 | 32
	query.collide_with_areas = true
	var hits := space.intersect_shape(query, 16)
	var killed := false
	for h in hits:
		var c: Object = h["collider"]
		if not c is Node3D:
			continue
		var radial: Vector3 = (c as Node3D).global_position - global_position
		radial.y = 0.0
		radial = radial.normalized() if radial.length() > 0.01 else Vector3.FORWARD
		if c is Enemy:
			(c as Enemy).die(radial * 16.0 + Vector3.UP * 7.0)
			killed = true
		elif c is Projectile:
			(c as Projectile).deflect(radial + Vector3.UP * 0.1)
			Game.I.ui.popup("ВЕРНУЛ ГОВНО!", Color(1.0, 0.8, 0.2))
		elif c is Door:
			(c as Door).hit(radial * 30.0)
		elif c is RigidBody3D:
			var rb := c as RigidBody3D
			rb.freeze = false
			rb.sleeping = false
			rb.linear_velocity = radial * 13.0 + Vector3.UP * 6.0
			rb.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))
	if killed:
		Game.I.hitstop(0.09)


func _try_hook() -> void:
	if hook_cd > 0.0 or stun > 0.0 or hooked:
		return
	var fwd := -cam.global_transform.basis.z
	var from := cam.global_position
	var ray := PhysicsRayQueryParameters3D.create(from, from + fwd * HOOK_RANGE, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		hook_cd = 0.4
		Game.I.sfx.play("whoosh", 0.6, -6.0)
		return
	hooked = true
	hook_point = hit["position"]
	hook_t = 0.0
	air_pogo_charge = true
	appendage.start_grapple(hook_point)
	Game.I.sfx.play("whoosh", 1.4)
	Game.I.sfx.play("boing", 1.3, -4.0)
	fx.punch_fov(6.0)
	Game.I.fisheye_punch(0.2)


func _hook_move(delta: float) -> void:
	hook_t += delta
	appendage.update_grapple(hook_point)
	var to := hook_point - cam.global_position
	if to.length() < 1.7 or hook_t > 2.5 or stun > 0.0 or Input.is_action_just_pressed("jump"):
		_end_hook(true)
		return
	velocity = to.normalized() * HOOK_SPEED
	move_and_slide()


func _end_hook(boost: bool) -> void:
	hooked = false
	hook_cd = HOOK_CD
	appendage.end_grapple()
	if boost:
		velocity = velocity * 0.55 + Vector3.UP * 4.5
	Game.I.sfx.play("pop", 1.1, -4.0)


func member_slap() -> void:
	if slap_rearm > 0.0 or is_dead or Game.I.finished or hooked:
		return
	if attack_cd > ATTACK_CD - 0.3:
		return  # это наш собственный замах, не самошлёп
	slap_rearm = 2.5
	stun = 0.45
	Game.I.sfx.play("slap", 1.0, 2.0)
	fx.add_trauma(0.65)
	Game.I.ui.self_slap_flash()


func on_death() -> void:
	is_dead = true
	if hooked:
		_end_hook(false)
	appendage.set_heli(false)
	appendage.whip(Vector3.UP * 2.0)  # член в панике взлетает
	fx.add_trauma(0.8)
