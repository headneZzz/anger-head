class_name PauseMenu
extends CanvasLayer

# Окно паузы. process_mode ALWAYS: работает, пока дерево на паузе,
# поэтому Esc для снятия паузы обрабатывается здесь, а не в Game.

signal resumed
signal menu_requested

var settings: SettingsMenu


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.05, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	vbox.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	vbox.grow_horizontal = Control.GROW_DIRECTION_BOTH
	vbox.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(vbox)

	var title := Label.new()
	title.text = "ПАУЗА"
	title.add_theme_font_size_override("font_size", 64)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	_button(vbox, "ПРОДОЛЖИТЬ", func() -> void: resumed.emit())
	_button(vbox, "НАСТРОЙКИ", func() -> void: settings.visible = true)
	_button(vbox, "ВЫЙТИ В МЕНЮ", func() -> void: menu_requested.emit())

	settings = SettingsMenu.new()
	settings.visible = false
	add_child(settings)


func _button(parent: Control, text: String, on_press: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 32)
	b.custom_minimum_size = Vector2(300, 56)
	b.pressed.connect(on_press)
	parent.add_child(b)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if settings.visible:
			settings.visible = false
			SettingsStore.save_settings()
		else:
			resumed.emit()
