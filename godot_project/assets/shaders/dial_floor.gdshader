shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Mostrador de doze fatias no chão da arena: as acesas estouram, as livres ficam verdes quando são poucas.

uniform vec3 low : source_color = vec3(1.0, 0.4, 0.12);
uniform vec3 high : source_color = vec3(1.0, 0.9, 0.6);
uniform vec3 safe : source_color = vec3(0.35, 1.0, 0.45);
// Lado do plano, em metros.
uniform float extent = 52.0;

// Fatias avisadas, fatias que acabam de estourar e fatias livres, um bit cada.
instance uniform float warned = 0.0;
instance uniform float burst = 0.0;
instance uniform float free = 0.0;
// De 1 a 0 depois do estouro.
instance uniform float power : hint_range(0.0, 1.0) = 0.0;

float is_in(float mask, int slice) {
	return float((int(mask + 0.5) >> slice) & 1);
}

void fragment() {
	vec2 at = (UV - vec2(0.5)) * extent;
	float away = length(at) / (extent * 0.5);
	// A fatia 0 é a do norte (-Z), e elas andam como as horas.
	float turn = mod(atan(at.x, -at.y) / TAU * 12.0 + 12.5, 12.0);
	int slice = int(floor(turn));
	float side = abs(fract(turn) - 0.5) * 2.0;
	float body = (1.0 - smoothstep(0.96, 1.0, away)) * (1.0 - smoothstep(0.9, 0.99, side));
	float border = max(smoothstep(0.78, 0.92, side), smoothstep(0.9, 0.96, away)) * body;
	float flow = 0.5 + 0.5 * sin(away * 46.0 - TIME * 9.0);
	float pulse = 0.65 + 0.35 * sin(TIME * 11.0);
	vec3 color = mix(low, high, flow * 0.4) * is_in(warned, slice) * (0.16 + 0.12 * flow + border * 0.6) * pulse;
	color += mix(low, high, 0.6) * is_in(burst, slice) * power * 1.3;
	color += safe * is_in(free, slice) * (0.07 + border * 0.45);
	ALBEDO = color * body;
}
