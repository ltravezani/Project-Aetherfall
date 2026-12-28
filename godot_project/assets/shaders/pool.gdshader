shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Poça de metal derretido: borda irregular, crosta escura que se move e o meio aceso.

#include "res://assets/shaders/lava_common.gdshaderinc"

uniform vec3 hot : source_color = vec3(1.0, 0.72, 0.28);
uniform vec3 warm : source_color = vec3(0.95, 0.26, 0.05);
uniform vec3 crust : source_color = vec3(0.09, 0.05, 0.05);

// 0 fechada, 1 aberta.
instance uniform float open : hint_range(0.0, 1.0) = 1.0;
instance uniform float seed = 0.0;

void fragment() {
	vec2 at = (UV - vec2(0.5)) * 2.0;
	float edge = length(at) + (value_noise(at * 3.0 + seed) - 0.5) * 0.35;
	float body = 1.0 - smoothstep(open * 0.86 - 0.06, open * 0.86, edge);
	float flow = value_noise(at * 3.4 + vec2(TIME * 0.25, seed)) * 0.6 + value_noise(at * 8.0 - vec2(seed, TIME * 0.35)) * 0.4;
	vec3 color = mix(warm, hot, smoothstep(0.42, 0.75, flow));
	color = mix(crust, color, smoothstep(0.28, 0.46, flow + (1.0 - edge) * 0.25));
	color += hot * smoothstep(0.62, 0.84, edge) * 0.5;
	ALBEDO = color * 1.25;
	ALPHA = body;
}
