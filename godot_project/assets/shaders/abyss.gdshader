shader_type spatial;
render_mode unshaded, shadows_disabled;
// Vazio em volta da Torre Perdida: névoa gelada que gira devagar sobre um fundo sem fim.
#include "lava_common.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.02, 0.035, 0.08);
uniform vec3 mist : source_color = vec3(0.2, 0.36, 0.58);

varying vec2 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float turn = TIME * 0.012;
	vec2 p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * world_position * 0.045;
	float n = value_noise(p + value_noise(p * 2.3 + TIME * 0.03) * 1.4) * 0.65 + value_noise(p * 3.1 - TIME * 0.04) * 0.35;
	ALBEDO = mix(deep, mist, smoothstep(0.35, 0.95, n));
}
