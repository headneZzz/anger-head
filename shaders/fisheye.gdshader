shader_type canvas_item;

// Динамический fish eye: бочкообразная дисторсия всего кадра.
// strength растёт от скорости, пого, крюка и торнадо.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float strength : hint_range(0.0, 1.0) = 0.15;

void fragment() {
	vec2 uv = SCREEN_UV - vec2(0.5);
	float r2 = dot(uv, uv);
	vec2 warped = uv * (1.0 + strength * r2) / (1.0 + strength * 0.5);
	COLOR = texture(screen_tex, warped + vec2(0.5));
}
