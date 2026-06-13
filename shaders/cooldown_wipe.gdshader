shader_type canvas_item;

// Радиальная шторка кулдауна как в WoW: progress 1 = только заюзал, 0 = готов
uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV - vec2(0.5);
	float ang = atan(uv.x, -uv.y); // 0 наверху, по часовой
	float n = mod(ang + 6.2831853, 6.2831853) / 6.2831853;
	COLOR = vec4(0.0, 0.0, 0.0, n < progress ? 0.62 : 0.0);
}
