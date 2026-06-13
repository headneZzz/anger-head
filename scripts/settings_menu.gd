class_name SettingsMenu
extends PanelContainer

signal closed


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	custom_minimum_size = Vector2(460, 0)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	add_child(vbox)

	var title := Label.new()
	title.text = "НАСТРОЙКИ"
	title.add_theme_font_size_override("font_size", 36)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	_slider(vbox, "Чувствительность мыши", 0.3, 2.5, SettingsStore.sensitivity,
		func(v: float) -> void: SettingsStore.sensitivity = v)
	_slider(vbox, "Громкость", 0.0, 1.0, SettingsStore.volume,
		func(v: float) -> void:
			SettingsStore.volume = v
			SettingsStore.apply())
	_slider(vbox, "Сила fish eye", 0.0, 1.5, SettingsStore.fisheye,
		func(v: float) -> void: SettingsStore.fisheye = v)

	var fs := CheckBox.new()
	fs.text = "Полный экран"
	fs.add_theme_font_size_override("font_size", 22)
	fs.button_pressed = SettingsStore.fullscreen
	fs.toggled.connect(func(on: bool) -> void:
		SettingsStore.fullscreen = on
		SettingsStore.apply())
	vbox.add_child(fs)

	var close := Button.new()
	close.text = "ЗАКРЫТЬ"
	close.add_theme_font_size_override("font_size", 26)
	close.pressed.connect(func() -> void:
		SettingsStore.save_settings()
		visible = false
		closed.emit())
	vbox.add_child(close)


func _slider(parent: Control, label_text: String, min_v: float, max_v: float,
		value: float, on_change: Callable) -> void:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 22)
	parent.add_child(l)
	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(400, 24)

	var update_label := func(v: float) -> void:
		l.text = "%s: %.2f" % [label_text, v]
	update_label.call(value)
	s.value_changed.connect(func(v: float) -> void:
		update_label.call(v)
		on_change.call(v))
	parent.add_child(s)
