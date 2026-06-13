class_name UI
extends CanvasLayer

var time_label: Label
var kills_label: Label
var vignette: ColorRect
var hint_label: Label
var hearts_label: Label
var mode_overlay: Control
var skill_icons: Array[SkillIcon] = []


func _ready() -> void:
	time_label = _make_label("0.00", 30, Color(1, 1, 1, 0.9))
	time_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	time_label.offset_top = 12
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(time_label)

	kills_label = _make_label("УБИТО 0/0", 22, Color(1, 0.6, 0.3, 0.9))
	kills_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	kills_label.offset_top = 14
	kills_label.offset_right = -20
	kills_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(kills_label)

	var crosshair := _make_label("·", 36, Color(1, 1, 1, 0.85))
	_center(crosshair, 0, 0)
	add_child(crosshair)

	hearts_label = _make_label("", 42, Color(1.0, 0.25, 0.35))
	hearts_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hearts_label.offset_top = 12
	hearts_label.offset_left = 20
	add_child(hearts_label)

	# Панель скиллов внизу по центру (как в WoW)
	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 10)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -96
	bar.offset_bottom = -16
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	for args in [
		[SkillIcon.Kind.SLAP, "ЛКМ"], [SkillIcon.Kind.POGO, "ПКМ"],
		[SkillIcon.Kind.TORNADO, "Q"], [SkillIcon.Kind.HOOK, "E"],
	]:
		var icon := SkillIcon.new(args[0], args[1])
		bar.add_child(icon)
		skill_icons.append(icon)

	hint_label = _make_label("SPACE в воздухе: вертолёт   R: рестарт   ESC: пауза", 18, Color(1, 1, 1, 0.7))
	hint_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint_label.offset_top = -126
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint_label)
	var tw := create_tween()
	tw.tween_interval(7.0)
	tw.tween_property(hint_label, "modulate:a", 0.0, 1.5)

	vignette = ColorRect.new()
	vignette.color = Color(1.0, 0.3, 0.5, 0.0)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vignette)


func _make_label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _center(c: Control, ox: float, oy: float) -> void:
	c.anchor_left = 0.5
	c.anchor_top = 0.5
	c.anchor_right = 0.5
	c.anchor_bottom = 0.5
	c.offset_left = ox
	c.offset_top = oy
	c.offset_right = ox
	c.offset_bottom = oy
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.grow_vertical = Control.GROW_DIRECTION_BOTH


func set_time(t: float) -> void:
	time_label.text = "%.2f" % t


func set_kills(k: int, total: int) -> void:
	kills_label.text = "УБИТО %d/%d" % [k, total]


func update_skills(p: Player) -> void:
	var no_stun := p.stun <= 0.0
	skill_icons[0].set_state(p.attack_cd, Player.ATTACK_CD, no_stun)
	skill_icons[1].set_state(p.pogo_cd, Player.POGO_CD,
		no_stun and (p.is_on_floor() or p.air_pogo_charge))
	skill_icons[2].set_state(p.tornado_cd, Player.TORNADO_CD, no_stun)
	skill_icons[3].set_state(p.hook_cd, Player.HOOK_CD, no_stun and not p.hooked)


func update_hearts(lives: int, easy: bool) -> void:
	hearts_label.visible = easy
	hearts_label.text = "♥ ".repeat(lives).strip_edges()


func show_mode_select() -> void:
	mode_overlay = Control.new()
	mode_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(mode_overlay)

	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.01, 0.07, 0.92)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mode_overlay.add_child(bg)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	vbox.grow_horizontal = Control.GROW_DIRECTION_BOTH
	vbox.grow_vertical = Control.GROW_DIRECTION_BOTH
	mode_overlay.add_child(vbox)

	for entry in [
		["ANGER HEAD", 90, Color(1.0, 0.4, 0.6)],
		[MainMenu.SLOGANS.pick_random(), 22, Color(1, 1, 1, 0.6)],
		[" ", 20, Color.WHITE],
		["[1]   ХАРДКОР: одна жизнь", 36, Color(1.0, 0.3, 0.3)],
		["[2]   ЛЁГКИЙ: три жизни", 36, Color(0.4, 1.0, 0.5)],
		[" ", 20, Color.WHITE],
		["ЛКМ шлепок   ПКМ ракетный прыжок   E крюк-кошка", 22, Color(1, 1, 1, 0.75)],
		["Q торнадо 360   SPACE в воздухе: вертолёт   R рестарт", 22, Color(1, 1, 1, 0.75)],
	]:
		var l := _make_label(entry[0], entry[1], entry[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(l)


func hide_mode_select() -> void:
	if mode_overlay:
		mode_overlay.queue_free()
		mode_overlay = null


func popup(text: String, color: Color) -> void:
	var l := _make_label(text, 44, color)
	l.add_theme_constant_override("outline_size", 10)
	_center(l, randf_range(-130, 130), randf_range(-120, -30))
	add_child(l)
	l.reset_size()
	l.pivot_offset = l.size / 2.0
	l.scale = Vector2(0.3, 0.3)
	var tw := create_tween()
	tw.tween_property(l, "scale", Vector2(1.15, 1.15), 0.12) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 1.0, 0.05)
	tw.tween_interval(0.35)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.parallel().tween_property(l, "position:y", l.position.y - 50, 0.25)
	tw.tween_callback(l.queue_free)


func self_slap_flash() -> void:
	popup("ШЛЁП СЕБЕ ПО ЛИЦУ!", Color(1.0, 0.35, 0.55))
	var tw := create_tween()
	tw.tween_property(vignette, "color:a", 0.4, 0.05)
	tw.tween_property(vignette, "color:a", 0.0, 0.6)


func show_death(reason: String) -> void:
	var overlay := ColorRect.new()
	overlay.color = Color(0.3, 0.0, 0.05, 0.55)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)

	var title := _make_label("ТЫ ОБОСРАЛСЯ", 72, Color(1.0, 0.2, 0.25))
	title.add_theme_constant_override("outline_size", 14)
	_center(title, 0, -60)
	add_child(title)
	title.reset_size()
	title.pivot_offset = title.size / 2.0
	title.scale = Vector2(0.5, 0.5)
	var tw := create_tween()
	tw.tween_property(title, "scale", Vector2(1, 1), 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var sub := _make_label(reason, 28, Color(1, 1, 1, 0.85))
	_center(sub, 0, 20)
	add_child(sub)


func show_win(t: float, medal: String, best: float, kills: int, total: int, has_next: bool) -> void:
	var overlay := ColorRect.new()
	overlay.color = Color(0.02, 0.02, 0.08, 0.75)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 8)
	vbox.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	vbox.grow_horizontal = Control.GROW_DIRECTION_BOTH
	vbox.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(vbox)

	var medal_colors := {
		"ACE": Color(1.0, 0.3, 0.9),
		"ЗОЛОТО": Color(1.0, 0.85, 0.2),
		"СЕРЕБРО": Color(0.8, 0.85, 0.95),
		"БРОНЗА": Color(0.8, 0.5, 0.3),
	}

	for entry in [
		["УРОВЕНЬ ПРОЙДЕН", 60, Color(0.3, 1.0, 0.5)],
		["время: %.2f с" % t, 38, Color(1, 1, 1)],
		[medal, 64, medal_colors[medal]],
		["лучшее: %.2f с" % best, 24, Color(1, 1, 1, 0.7)],
		["злодеев устранено: %d/%d" % [kills, total], 24, Color(1, 0.6, 0.3)],
	]:
		var l := _make_label(entry[0], entry[1], entry[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(l)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 18)
	vbox.add_child(buttons)
	if has_next:
		_win_button(buttons, "ПРОДОЛЖИТЬ", func() -> void: Game.I.continue_next())
	_win_button(buttons, "ЗАНОВО (R)", func() -> void: Game.I.restart())
	_win_button(buttons, "В МЕНЮ", func() -> void: Game.I.to_menu())


func _win_button(parent: Control, text: String, on_press: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 28)
	b.custom_minimum_size = Vector2(220, 52)
	b.pressed.connect(on_press)
	parent.add_child(b)
