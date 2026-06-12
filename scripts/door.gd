class_name Door
extends KillerProp

var busted := false


static func create(pos: Vector3, rot_y: float, color: Color) -> Door:
	var d := Door.new()
	d.kill_label = "ДВЕРЬЮ"
	d.position = pos
	d.rotation.y = rot_y
	d.freeze = true
	d.mass = 14.0
	d.collision_layer = 16
	d.collision_mask = 1 | 2 | 8 | 16

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.15, 2.2, 0.09)
	col.shape = box
	d.add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.15, 2.2, 0.09)
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.7
	mi.material_override = mat
	d.add_child(mi)

	var handle := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 0.05
	hs.height = 0.1
	handle.mesh = hs
	var hm := StandardMaterial3D.new()
	hm.albedo_color = Color(0.9, 0.85, 0.4)
	hm.metallic = 0.8
	hm.roughness = 0.3
	handle.material_override = hm
	handle.position = Vector3(0.42, 0.0, 0.07)
	d.add_child(handle)
	return d


func hit(impulse: Vector3) -> void:
	if busted:
		apply_central_impulse(impulse * 0.5)
		return
	busted = true
	freeze = false
	apply_impulse(impulse * mass * 0.6, Vector3(0, 0.6, 0))
	angular_velocity = Vector3(randf_range(-3, 3), randf_range(-5, 5), randf_range(-3, 3))
	Game.I.sfx.play("crack", 1.0, 2.0)
	Game.I.ui.popup("ХРЯСЬ!", Color(1.0, 0.85, 0.2))
