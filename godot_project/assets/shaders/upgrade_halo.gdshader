shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Halo de energia nas costas, para armas +11 ou mais.

uniform vec4 halo_color : source_color = vec4(0.35, 0.8, 1.0, 1.0);
uniform float strength = 1.0;
uniform float prismatic : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float angle = atan(p.y, p.x);
	float ring = smoothstep(0.045, 0.0, abs(r - 0.72)) + smoothstep(0.02, 0.0, abs(r - 0.6)) * 0.6;
	// Raios que giram devagar entre os dois anéis e para fora.
	float rays = pow(0.5 + 0.5 * cos(angle * 12.0 + TIME * 0.7), 10.0);
	rays *= smoothstep(0.55, 0.7, r) * smoothstep(0.98, 0.72, r);
	float glow = smoothstep(1.0, 0.5, r) * smoothstep(0.2, 0.7, r) * 0.22;
	vec3 rainbow = 0.55 + 0.45 * cos(angle + TIME * 1.2 + vec3(0.0, 2.1, 4.2));
	vec3 color = mix(halo_color.rgb, rainbow, prismatic);
	ALBEDO = color * (ring + rays * 0.9 + glow) * strength * (0.85 + 0.15 * sin(TIME * 2.5));
}
