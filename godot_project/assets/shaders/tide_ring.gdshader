shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Onda em anel de Alarico: cresce a partir do centro e tem uma abertura por onde o herói passa.

uniform vec3 low : source_color = vec3(0.12, 0.6, 0.72);
uniform vec3 high : source_color = vec3(0.86, 1.0, 0.96);
uniform vec3 safe : source_color = vec3(0.35, 1.0, 0.45);
// Lado do plano, em metros.
uniform float extent = 64.0;

instance uniform float radius = 2.0;
// Ângulo do meio da abertura e metade da largura dela, em radianos.
instance uniform float gap = 0.0;
instance uniform float half_gap = 0.42;
instance uniform float power : hint_range(0.0, 1.0) = 1.0;
// Com 1, a onda vem de fora e fecha sobre o centro.
instance uniform float inward : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 at = (UV - vec2(0.5)) * extent;
	float away = length(at);
	float turn = abs(mod(atan(at.x, at.y) - gap + PI, TAU) - PI);
	float open = smoothstep(half_gap, half_gap - 0.04, turn);
	float out_crest = smoothstep(radius - 2.6, radius, away) * (1.0 - smoothstep(radius, radius + 0.35, away));
	float in_crest = smoothstep(radius - 0.35, radius, away) * (1.0 - smoothstep(radius, radius + 2.6, away));
	float crest = mix(out_crest, in_crest, inward);
	float foam = 0.6 + 0.4 * sin(turn * 60.0 + away * 3.0 - TIME * 14.0);
	float lane = open * smoothstep(half_gap - 0.1, half_gap - 0.02, turn) * mix(step(radius, away), step(away, radius), inward) * (1.0 - smoothstep(20.0, 30.0, away));
	ALBEDO = mix(low, high, crest * foam) * crest * (1.0 - open) * (0.35 + 1.3 * power) + safe * lane * 0.45;
}
