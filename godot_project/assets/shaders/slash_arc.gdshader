shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Rastro do golpe: um arco que varre da direita para a esquerda, como a espada, e some.
// A borda de fora é rasgada em farpas, que se abrem conforme o golpe se desfaz.

instance uniform vec4 slash_color : source_color = vec4(1.0, 0.9, 0.6, 1.0);
// Cor do refino da arma, só no fio de fora. Alfa zero desliga.
instance uniform vec4 edge_color : source_color = vec4(0.0);
instance uniform float progress = 0.0;
instance uniform float arc = 2.4;

float hash(float value) {
	return fract(sin(value * 91.7) * 4375.5);
}

// Farpas de tamanhos misturados: cada uma sobe devagar e cai de uma vez, como lasca de metal.
float barbs(float angle, float count) {
	float spot = angle * count;
	float here = floor(spot);
	float part = fract(spot);
	return hash(here) * hash(here + 31.0) * (1.0 - part);
}

void fragment() {
	vec2 point = (UV - vec2(0.5)) * 2.0;
	float radius = length(point);
	float angle = atan(-point.x, -point.y);
	float head = mix(-arc * 0.5, arc * 0.5, clamp(progress * 1.6, 0.0, 1.0));
	float behind = head - angle;
	float trail = step(0.0, behind) * (1.0 - clamp(behind / 2.4, 0.0, 1.0));
	float open = 0.4 + progress * 1.6;
	float outer = 0.985 - (barbs(angle + 7.0, 19.0) * 0.13 + barbs(angle + 3.0, 47.0) * 0.06) * open;
	float inner = mix(0.9, 0.5, trail * trail) + barbs(angle + 11.0, 13.0) * 0.2 * open;
	float body = clamp((radius - inner) / max(outer - inner, 0.02), 0.0, 1.0);
	// Forte junto ao fio e riscado ao longo do movimento.
	float band = body * body * (1.0 - smoothstep(outer - 0.015, outer, radius));
	float lines = hash(floor(radius * 46.0)) * 0.65 + hash(floor(radius * 21.0) + 5.0) * 0.35;
	band *= mix(1.0, lines, 0.55 * (1.0 - trail * 0.5));
	float white = smoothstep(0.45, 0.9, trail * band);
	float rim = smoothstep(outer - 0.12, outer - 0.03, radius) * edge_color.a;
	ALBEDO = mix(mix(slash_color.rgb, vec3(1.0, 0.98, 0.92), white * 0.85), edge_color.rgb, rim * 0.85);
	ALPHA = clamp(trail * band * 1.7, 0.0, 1.0) * (1.0 - progress * progress) * slash_color.a;
}
