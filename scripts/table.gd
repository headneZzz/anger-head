class_name Table
extends KillerProp

# Столик: можно шлёпнуть, торнадить или запустить в злодея


static func create(pos: Vector3, rot_y_deg: float, _color: Color) -> Table:
	var t := Table.new()
	t.kill_label = "СТОЛОМ"
	t.position = pos
	t.rotation_degrees = Vector3(0, rot_y_deg, 0)
	t.mass = 7.0
	t.collision_layer = 16
	t.collision_mask = 1 | 2 | 8 | 16

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.35, 0.8, 0.95)
	col.shape = box
	col.position = Vector3(0, 0.4, 0)
	t.add_child(col)

	var model: Node3D = (load("res://assets/models/table_wood.glb") as PackedScene).instantiate()
	t.add_child(model)
	return t
