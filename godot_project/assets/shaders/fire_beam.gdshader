shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Feixe no chão, como a cruz de fogo de Ignis e os ponteiros de Hiberna: fraco enquanto avisa, forte quando fere.

uniform vec3 low : source_color = vec3(1.0, 0.565, 0.247);
uniform vec3 high : source_color = vec3(1.0, 0.906, 0.627);

instance uniform float power : hint_range(0.0, 1.0) = 0.3;

void fragment() {
	float across = abs(UV.x - 0.5) * 2.0;
	float along = abs(UV.y - 0.5) * 2.0;
	float edge = smoothstep(1.0, 0.86, across) * smoothstep(1.0, 0.93, along);
	float border = smoothstep(0.78, 0.94, across) * edge;
	float flow = 0.5 + 0.5 * sin(along * 38.0 - TIME * 12.0 + sin(UV.x * 14.0 + TIME * 5.0) * 1.6);
	float heat = edge * (0.35 + 0.65 * flow) * (1.0 - across * 0.5);
	ALBEDO = mix(low, high, flow * power) * (heat * power + border * 0.7);
}
