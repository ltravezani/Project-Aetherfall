shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Feixe vertical dos drops: forte no centro e na base, some no topo.

uniform float beam_height = 7.0;
instance uniform vec4 beam_color : source_color = vec4(1.0, 0.8, 0.1, 1.0);

varying float height;

void vertex() {
	height = VERTEX.y / beam_height + 0.5;
}

void fragment() {
	float center = pow(abs(dot(NORMAL, VIEW)), 1.6);
	float shimmer = 0.85 + 0.15 * sin(TIME * 4.0 - height * 24.0);
	ALBEDO = beam_color.rgb;
	ALPHA = center * pow(1.0 - height, 1.4) * shimmer * beam_color.a;
}
