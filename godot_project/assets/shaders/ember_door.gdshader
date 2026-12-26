shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Selo na entrada das arenas: de fogo na Cripta, de gelo na Torre.
#include "lava_common.gdshaderinc"

uniform vec3 low : source_color = vec3(0.854, 0.313, 0.221);
uniform vec3 high : source_color = vec3(1.0, 0.809, 0.484);

void fragment() {
	vec2 p = UV * vec2(16.0, 5.0);
	float n = value_noise(p * 1.3 + vec2(0.0, TIME * 1.4)) * 0.6 + value_noise(p * 3.1 + vec2(TIME * 0.4, TIME * 2.2)) * 0.4;
	float bars = smoothstep(0.1, 0.0, abs(fract(p.x) - 0.5)) * 0.35;
	float base = smoothstep(0.0, 0.9, UV.y);
	ALBEDO = mix(low, high, n) * (n * base * 1.1 + bars + 0.12);
}
