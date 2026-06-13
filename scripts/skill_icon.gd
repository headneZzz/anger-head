class_name SkillIcon
extends Control

# Квадратик скилла как в WoW: иконка, клавиша, радиальная шторка кулдауна

enum Kind { SLAP, POGO, TORNADO, HOOK }

const SIZE := 76.0

var kind := Kind.SLAP
var key_text := ""
var accent := Color.WHITE
var _remaining := 0.0
var _usable := true

var overlay: ColorRect
var cd_label: Label
var key_label: Label


func _init(k: Kind, key: String) -> void:
	kind = k
	key_text = key
	accent = [
		Color(1.0, 0.55, 0.65), Color(1.0, 0.6, 0.2),
		Color(0.4, 0.85, 1.0), Color(0.8, 0.5, 1.0),
	][k]


func _ready() -> void:
	custom_minimum_size = Vector2(SIZE, SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	overlay = ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/cooldown_wipe.gdshader")
	overlay.material = sm
	add_child(overlay)

	cd_label = Label.new()
	cd_label.add_theme_font_size_override("font_size", 24)
	cd_label.add_theme_color_override("font_color", Color(1, 1, 1))
	cd_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	cd_label.add_theme_constant_override("outline_size", 6)
	cd_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cd_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cd_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cd_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cd_label)

	key_label = Label.new()
	key_label.text = key_text
	key_label.add_theme_font_size_override("font_size", 14)
	key_label.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
	key_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	key_label.add_theme_constant_override("outline_size", 5)
	key_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	key_label.offset_left = -44
	key_label.offset_top = -22
	key_label.offset_right = -4
	key_label.offset_bottom = -2
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	key_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(key_label)


func set_state(remaining: float, max_cd: float, usable: bool) -> void:
	var changed := (usable != _usable) or absf(remaining - _remaining) > 0.001
	_remaining = remaining
	_usable = usable
	(overlay.material as ShaderMaterial).set_shader_parameter(
		"progress", clampf(remaining / max_cd, 0.0, 1.0) if max_cd > 0.0 else 0.0)
	cd_label.text = ("%.1f" % remaining) if remaining > 0.05 else ""
	if changed:
		queue_redraw()


func _draw() -> void:
	# Подложка и рамка
	draw_rect(Rect2(0, 0, SIZE, SIZE), Color(0.08, 0.07, 0.11, 0.88))
	draw_rect(Rect2(1, 1, SIZE - 2, SIZE - 2), Color(0.85, 0.72, 0.45, 0.9), false, 2.0)

	var c := accent if (_usable and _remaining <= 0.05) else Color(0.42, 0.42, 0.48)
	var mid := Vector2(SIZE / 2.0, SIZE / 2.0 - 4.0)
	match kind:
		Kind.SLAP:
			# Ладонь: пясть + пальцы + большой палец
			draw_circle(mid + Vector2(0, 7), 13, c)
			for i in 4:
				var fx := -10.5 + i * 7.0
				draw_circle(mid + Vector2(fx, -6 - (1 if (i == 1 or i == 2) else 0) * 4), 4.2, c)
			draw_circle(mid + Vector2(14, 6), 4.5, c)
			draw_arc(mid + Vector2(-18, 2), 7, -2.4, -0.8, 8, c, 2.0)
		Kind.POGO:
			# Пружина + стрелка вверх
			var pts := PackedVector2Array([
				mid + Vector2(-9, 18), mid + Vector2(9, 13), mid + Vector2(-9, 8),
				mid + Vector2(9, 3), mid + Vector2(-9, -2),
			])
			draw_polyline(pts, c, 3.0)
			draw_polygon(PackedVector2Array([
				mid + Vector2(0, -22), mid + Vector2(-8, -8), mid + Vector2(8, -8),
			]), [c])
		Kind.TORNADO:
			# Вихрь из дуг
			draw_arc(mid + Vector2(0, -6), 15, 0.3, 5.2, 22, c, 3.5)
			draw_arc(mid + Vector2(1, 3), 10, 1.2, 6.0, 18, c, 3.0)
			draw_arc(mid + Vector2(2, 11), 5.5, 0.0, 4.6, 12, c, 2.5)
		Kind.HOOK:
			# Крюк: дуга + трос + точка-цель
			draw_arc(mid + Vector2(-2, 8), 11, 0.4, 3.6, 18, c, 3.5)
			draw_line(mid + Vector2(8.5, 3), mid + Vector2(14, -14), c, 3.0)
			draw_circle(mid + Vector2(14, -16), 3.5, c)
