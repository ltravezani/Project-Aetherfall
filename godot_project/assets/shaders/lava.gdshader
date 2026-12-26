shader_type spatial;
render_mode unshaded, shadows_disabled;
// Lava em volta da Cripta: placas escuras à deriva sobre rios acesos.
#include "lava_common.gdshaderinc"

varying vec2 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = world_position * 0.16 + vec2(TIME * 0.03, TIME * 0.018);
	float n = value_noise(p + value_noise(p * 2.1 - TIME * 0.05) * 0.9);
	float vein = 1.0 - smoothstep(0.0, 0.13, abs(n - 0.5));
	vec3 rock = mix(vec3(0.035, 0.018, 0.03), vec3(0.1, 0.03, 0.03), n);
	ALBEDO = rock + mix(vec3(0.75, 0.12, 0.02), vec3(1.0, 0.55, 0.12), vein * vein) * vein;
}
