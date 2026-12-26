shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Bordas da arena em chamas na última fase de Ignis.
#include "lava_common.gdshaderinc"

uniform float inner_radius = 23.0;
varying vec2 local_position;

void vertex() {
	local_position = VERTEX.xz;
}

void fragment() {
	float r = length(local_position);
	float inside = smoothstep(inner_radius - 0.6, inner_radius + 0.8, r);
	float line = smoothstep(0.5, 0.0, abs(r - inner_radius));
	float n = value_noise(local_position * 0.7 + vec2(TIME * 0.8, -TIME * 1.1));
	ALBEDO = vec3(1.0, 0.3, 0.05) * inside * (0.12 + 0.42 * n * n) + vec3(1.0, 0.6, 0.2) * line;
}
