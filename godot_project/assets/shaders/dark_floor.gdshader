shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Escuro que fere, no Jardim sem Luz e na sala de Naevra: cobre o chão, menos os círculos em volta das luzes acesas.
#include "lava_common.gdshaderinc"

const int MOST = 12;
// x, z e raio de cada luz, em metros a partir do centro. Raio zero desliga.
uniform vec3 lights[MOST];
uniform vec2 half_size = vec2(24.0);
uniform float power : hint_range(0.0, 1.0) = 1.0;
varying vec2 local_position;

void vertex() {
	local_position = VERTEX.xz;
}

void fragment() {
	float away = 99.0;
	for (int i = 0; i < MOST; i++) {
		if (lights[i].z > 0.0) {
			away = min(away, length(local_position - lights[i].xy) - lights[i].z);
		}
	}
	vec2 drift = local_position * 0.22 + vec2(TIME * 0.16, -TIME * 0.1);
	float n = value_noise(drift) * 0.6 + value_noise(drift * 2.7 + 4.0) * 0.4;
	float edge = min(half_size.x - abs(local_position.x), half_size.y - abs(local_position.y));
	float cover = smoothstep(0.0, 1.6, away + (n - 0.5) * 0.9) * smoothstep(0.0, 1.5, edge);
	float line = smoothstep(0.3, 0.0, abs(away)) * step(away, 90.0);
	// Olhos que piscam no escuro.
	vec2 cell = floor(local_position / 2.6);
	vec2 spot = fract(local_position / 2.6) - 0.5;
	float wink = step(0.86, value_noise(cell * 3.7 + 11.0)) * smoothstep(0.55, 1.0, sin(TIME * 0.7 + cell.x * 2.1 + cell.y * 3.3));
	float eyes = smoothstep(0.05, 0.02, length((spot - vec2(0.09, 0.0)) * vec2(1.0, 1.8))) + smoothstep(0.05, 0.02, length((spot + vec2(0.09, 0.0)) * vec2(1.0, 1.8)));
	vec3 night = mix(vec3(0.012, 0.008, 0.035), vec3(0.09, 0.05, 0.2), n * n);
	ALBEDO = mix(night, vec3(0.62, 1.0, 0.86), line) + vec3(0.5, 0.35, 1.0) * eyes * wink * step(1.4, away);
	ALPHA = clamp(cover * (0.8 + 0.16 * n) + line * 0.75, 0.0, 1.0) * power;
}
