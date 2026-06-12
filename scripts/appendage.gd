class_name Appendage
extends Node3D

# Член на лбу: Verlet-верёвка из 6 точек. Никаких rigid body и джоинтов:
# полный контроль над физикой смешного болтания.

const POINTS := 7
const SEG_LEN := 0.23
const ITERS := 6
const GRAV := Vector3(0, -13.0, 0)
const REST_BIAS_K := 26.0   # пружина к позе "висит перед лицом"
const REL_DRAG := 0.045     # демпфирование скорости относительно игрока (за тик)

var pts: Array[Vector3] = []
var prev_pts: Array[Vector3] = []
var seg_meshes: Array[MeshInstance3D] = []
var knob: MeshInstance3D
var eye: Node3D
var telescope_mesh: MeshInstance3D
var telescope_capsule: CapsuleMesh
var skin_mat: StandardMaterial3D
var head: Node3D
var player: Player
var blink_t := 0.0
var telescoping := false
var grappling := false
var heli_active := false
var heli_angle := 0.0
var grapple_mesh: MeshInstance3D
var grapple_capsule: CapsuleMesh
var heli_mesh: MeshInstance3D


func _ready() -> void:
	# Крепление ВЫШЕ границы кадра (даже при разогнанном FOV):
	# не видно, откуда растёт, шланг просто свисает "из камеры"
	position = Vector3(0.09, 0.74, -0.40)
	head = get_parent() as Node3D
	player = head.get_parent() as Player

	skin_mat = StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.95, 0.62, 0.64)
	skin_mat.roughness = 0.65
	skin_mat.rim_enabled = true
	skin_mat.rim = 0.4
	skin_mat.emission_enabled = true
	skin_mat.emission = Color(0.95, 0.55, 0.6)
	skin_mat.emission_energy_multiplier = 0.15
	var tip_mat := StandardMaterial3D.new()
	tip_mat.albedo_color = Color(0.85, 0.45, 0.52)
	tip_mat.roughness = 0.5
	tip_mat.rim_enabled = true
	tip_mat.rim = 0.5
	tip_mat.emission_enabled = true
	tip_mat.emission = Color(0.85, 0.4, 0.5)
	tip_mat.emission_energy_multiplier = 0.2

	# Подсветка, чтобы герой шоу был виден в тёмном городе
	var headlight := OmniLight3D.new()
	headlight.position = Vector3(0, -0.3, -0.1)
	headlight.omni_range = 1.8
	headlight.light_energy = 0.8
	headlight.light_color = Color(1.0, 0.85, 0.8)
	headlight.shadow_enabled = false
	add_child(headlight)

	for i in POINTS:
		pts.append(global_position + Vector3(0, -float(i) * SEG_LEN, 0))
		prev_pts.append(pts[i])

	for i in POINTS - 1:
		var t := float(i) / float(POINTS - 2)
		var mi := MeshInstance3D.new()
		mi.top_level = true
		var cm := CapsuleMesh.new()
		cm.radius = lerpf(0.042, 0.028, t)
		cm.height = SEG_LEN + 0.05
		mi.mesh = cm
		mi.material_override = skin_mat
		add_child(mi)
		seg_meshes.append(mi)

	knob = MeshInstance3D.new()
	knob.top_level = true
	var sphere := SphereMesh.new()
	sphere.radius = 0.048
	sphere.height = 0.096
	knob.mesh = sphere
	knob.material_override = tip_mat
	add_child(knob)

	eye = Node3D.new()
	knob.add_child(eye)
	eye.position = Vector3(0, -0.015, -0.042)
	var eye_white := MeshInstance3D.new()
	var ws := SphereMesh.new()
	ws.radius = 0.02
	ws.height = 0.04
	eye_white.mesh = ws
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color.WHITE
	eye_white.material_override = wm
	eye.add_child(eye_white)
	var pupil := MeshInstance3D.new()
	var ps := SphereMesh.new()
	ps.radius = 0.01
	ps.height = 0.02
	pupil.mesh = ps
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.08, 0.08, 0.08)
	pupil.material_override = pm
	pupil.position = Vector3(0, 0, -0.015)
	eye.add_child(pupil)

	# Телескоп для ракетного прыжка (показывается вместо верёвки)
	telescope_mesh = MeshInstance3D.new()
	telescope_mesh.top_level = true
	telescope_capsule = CapsuleMesh.new()
	telescope_capsule.radius = 0.05
	telescope_mesh.mesh = telescope_capsule
	telescope_mesh.material_override = skin_mat
	telescope_mesh.visible = false
	add_child(telescope_mesh)

	# Трос крюка-кошки
	grapple_mesh = MeshInstance3D.new()
	grapple_mesh.top_level = true
	grapple_capsule = CapsuleMesh.new()
	grapple_capsule.radius = 0.04
	grapple_mesh.mesh = grapple_capsule
	grapple_mesh.material_override = skin_mat
	grapple_mesh.visible = false
	add_child(grapple_mesh)

	# Винт вертолёта
	heli_mesh = MeshInstance3D.new()
	heli_mesh.top_level = true
	var heli_cap := CapsuleMesh.new()
	heli_cap.radius = 0.045
	heli_cap.height = 1.6
	heli_mesh.mesh = heli_cap
	heli_mesh.material_override = skin_mat
	heli_mesh.visible = false
	add_child(heli_mesh)


func _physics_process(delta: float) -> void:
	if player == null:
		return
	var player_step := player.velocity * delta

	# Verlet-интеграция
	for i in range(1, POINTS):
		var vel := pts[i] - prev_pts[i]
		# Демпфируем только скорость ОТНОСИТЕЛЬНО игрока:
		# при ровном беге член висит в кадре, при рывках мотается
		var rel := vel - player_step
		vel = player_step + rel * (1.0 - REL_DRAG)
		var rest_local := Vector3(0.09 + float(i) * 0.012, 0.74 - float(i) * SEG_LEN * 0.78, -0.40 - float(i) * 0.09)
		var target := head.global_transform * rest_local
		var accel := GRAV + (target - pts[i]) * REST_BIAS_K
		prev_pts[i] = pts[i]
		pts[i] = pts[i] + vel + accel * delta * delta

	# Констрейнты расстояний, точка 0 приколочена ко лбу
	for _iter in ITERS:
		pts[0] = global_position
		for i in range(1, POINTS):
			var diff := pts[i] - pts[i - 1]
			var d := diff.length()
			if d < 0.0001:
				continue
			var corr := diff * ((d - SEG_LEN) / d)
			if i == 1:
				pts[i] -= corr
			else:
				pts[i - 1] += corr * 0.5
				pts[i] -= corr * 0.5

	if heli_active:
		heli_angle += 24.0 * delta
		var dir := Vector3(cos(heli_angle), 0.06, sin(heli_angle))
		heli_mesh.global_basis = _basis_along(dir)
		heli_mesh.global_position = head.global_transform * Vector3(0, 0.55, 0)

	_update_visuals()
	_check_self_slap(delta)


func _rope_visible() -> bool:
	return not (telescoping or grappling or heli_active)


func _update_visuals() -> void:
	var rv := _rope_visible()
	knob.visible = rv
	for m in seg_meshes:
		m.visible = rv
	grapple_mesh.visible = grappling
	heli_mesh.visible = heli_active
	if not rv:
		return
	for i in seg_meshes.size():
		var a := pts[i]
		var b := pts[i + 1]
		var mid := (a + b) * 0.5
		seg_meshes[i].global_position = mid
		seg_meshes[i].global_basis = _basis_along(b - a)
	var tip_dir := pts[POINTS - 1] - pts[POINTS - 2]
	knob.global_position = pts[POINTS - 1]
	knob.global_basis = _basis_along(tip_dir)


func _basis_along(dir: Vector3) -> Basis:
	var y := dir.normalized()
	if y.length_squared() < 0.5:
		y = Vector3.DOWN
	var x := y.cross(Vector3.UP)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	var z := x.cross(y)
	return Basis(x, y, z)


func _check_self_slap(delta: float) -> void:
	# Кончик влетел в лицо на скорости: позор
	var face := head.global_transform * Vector3(0, -0.05, -0.15)
	var tip := pts[POINTS - 1]
	if tip.distance_to(face) > 0.3:
		return
	var tip_vel := (tip - prev_pts[POINTS - 1]) / delta
	var rel_speed := (tip_vel - player.velocity).length()
	if rel_speed > 6.0:
		player.member_slap()


func _process(delta: float) -> void:
	# Иногда глаз моргает (схлопывается по Y)
	blink_t -= delta
	if blink_t <= 0.0:
		blink_t = randf_range(2.0, 5.0)
		var tw := create_tween()
		tw.tween_property(eye, "scale:y", 0.1, 0.07)
		tw.tween_property(eye, "scale:y", 1.0, 0.09)


func whip(dir: Vector3) -> void:
	for i in range(1, POINTS):
		prev_pts[i] -= dir * (0.015 + 0.02 * float(i))


func telescope(target: Vector3, whiff: bool) -> void:
	var from := global_position
	var dir := (target - from).normalized()
	var dist := (target - from).length()

	telescoping = true

	telescope_mesh.global_basis = _basis_along(dir)
	telescope_mesh.global_position = from + dir * dist * 0.5
	telescope_capsule.height = dist
	telescope_mesh.visible = true
	telescope_mesh.scale = Vector3(1.4, 0.12, 1.4)

	var tw := create_tween()
	if whiff:
		tw.tween_property(telescope_mesh, "scale", Vector3(0.8, 1.0, 0.8), 0.16) \
			.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(telescope_mesh, "scale", Vector3(1.0, 0.05, 1.0), 0.25) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		tw.tween_property(telescope_mesh, "scale", Vector3(0.9, 1.05, 0.9), 0.09) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(telescope_mesh, "scale", Vector3(1.3, 0.85, 1.3), 0.05)
		tw.tween_property(telescope_mesh, "scale", Vector3(1.0, 0.05, 1.0), 0.16) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(_end_telescope)

	# Верёвке передаём пинок, чтобы по возвращении дико мотало
	whip(dir * 2.0)


func _end_telescope() -> void:
	telescope_mesh.visible = false
	telescoping = false


func start_grapple(target: Vector3) -> void:
	grappling = true
	update_grapple(target)


func update_grapple(target: Vector3) -> void:
	var from := global_position
	var dir := (target - from).normalized()
	var dist := maxf((target - from).length(), 0.3)
	grapple_mesh.global_basis = _basis_along(dir)
	grapple_mesh.global_position = from + dir * dist * 0.5
	grapple_capsule.height = dist


func end_grapple() -> void:
	grappling = false
	whip(Vector3.UP * 1.5)


func set_heli(active: bool) -> void:
	if active and not heli_active:
		heli_angle = 0.0
	heli_active = active
