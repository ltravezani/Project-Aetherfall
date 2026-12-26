shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Nevasca de Hiberna no chão da arena: tudo congela, menos o círculo em volta dos braseiros acesos.
#include "lava_common.gdshaderinc"

uniform float outer_radius = 34.0;
// x, z e raio de cada abrigo, em metros a partir do centro. Raio zero desliga.
uniform vec3 shelter_a = vec3(0.0);
uniform vec3 shelter_b = vec3(0.0);
uniform float power : hint_range(0.0, 1.0) = 0.0;
varying vec2 local_position;

void vertex() {
	local_position = VERTEX.xz;
}

float shelter(vec3 place) {
	return place.z > 0.0 ? length(local_position - place.xy) - place.z : 99.0;
}

void fragment() {
	float away = min(shelter(shelter_a), shelter(shelter_b));
	vec2 wind = local_position * 0.35 + vec2(-TIME * 2.4, TIME * 0.5);
	float n = value_noise(wind) * 0.6 + value_noise(wind * vec2(0.6, 3.2)) * 0.4;
	float cold = smoothstep(0.0, 1.2, away) * smoothstep(outer_radius, outer_radius - 2.0, length(local_position));
	float line = smoothstep(0.35, 0.0, abs(away));
	ALBEDO = mix(mix(vec3(0.25, 0.5, 0.85), vec3(0.9, 0.97, 1.0), n), vec3(1.0, 0.72, 0.3), line);
	ALPHA = clamp(cold * (0.16 + 0.5 * n * n) + line * 0.85, 0.0, 1.0) * power;
}
