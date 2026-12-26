shader_type canvas_item;
// Geada que avança das bordas da tela quando a nevasca aperta.

uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec4 tint : source_color = vec4(0.72, 0.86, 1.0, 1.0);
uniform float amount = 0.0;

void fragment() {
	vec2 from_center = abs(UV - 0.5) * 2.0;
	float edge = max(from_center.x, from_center.y);
	float grain = texture(noise, UV * vec2(2.4, 1.8)).r;
	float ice = smoothstep(1.02 - 0.34 * amount, 1.05, edge + (grain - 0.5) * 0.35);
	COLOR = vec4(tint.rgb, ice * 0.62 * amount * smoothstep(0.2, 0.7, grain + 0.25));
}
