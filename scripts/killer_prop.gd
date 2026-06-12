class_name KillerProp
extends RigidBody3D

# Физический объект, который убивает врагов, если прилетает в них на скорости

var kill_label := "ПРЕДМЕТОМ"


func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = 6
	body_entered.connect(_on_contact)


func _on_contact(body: Node) -> void:
	if body is Enemy and linear_velocity.length() > 4.0:
		(body as Enemy).die(linear_velocity * 1.2 + Vector3.UP * 4.0)
		Game.I.ui.popup("УБИТ %s!" % kill_label, Color(1.0, 0.7, 0.1))
		Game.I.sfx.play("crack", 1.2, -2.0)
