shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
// Silhueta do herói quando um telhado, uma copa ou uma coluna fica entre ele e a câmera.

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform vec3 color : source_color = vec3(1.0, 0.72, 0.36);
// Folga para o capim e as próprias peças do herói não contarem como obstáculo.
uniform float gap = 0.75;

void fragment() {
	float depth = texture(depth_texture, SCREEN_UV).x;
	vec4 scene = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float in_front = scene.z / scene.w - VERTEX.z;
	if (in_front < gap) {
		discard;
	}
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = color * (0.35 + rim * 0.9);
	ALPHA = 0.32 + rim * 0.5;
}
