shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix;
// Espiral animada do portal.

uniform vec4 color_a : source_color = vec4(0.2, 0.8, 0.7, 1.0);
uniform vec4 color_b : source_color = vec4(0.9, 1.0, 0.85, 1.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radius = length(p);
	float angle = atan(p.y, p.x);
	float swirl = sin(angle * 3.0 + radius * 9.0 - TIME * 2.2) * 0.5 + 0.5;
	float rings = sin(radius * 16.0 - TIME * 3.0) * 0.5 + 0.5;
	ALBEDO = mix(color_a.rgb, color_b.rgb, swirl * 0.65 + rings * 0.2);
	ALPHA = smoothstep(1.0, 0.82, radius) * (0.6 + 0.35 * swirl);
}
