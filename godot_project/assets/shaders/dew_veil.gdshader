shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Véu dos portais élficos: fios de orvalho que caem dentro de um arco. Com "stars", é um pedaço de noite.

uniform vec3 color_a : source_color = vec3(0.1, 0.5, 0.42);
uniform vec3 color_b : source_color = vec3(0.75, 1.0, 0.88);
uniform float open : hint_range(0.0, 1.0) = 1.0;
uniform float stars : hint_range(0.0, 1.0) = 0.0;
// 0 é um arco redondo; 1, uma ogiva.
uniform float pointed : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 at = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float side = abs(at.x);
	float top = mix(sqrt(max(0.0, 1.0 - side * side)), 1.0 - pow(side, 1.7), pointed);
	float inside = smoothstep(0.0, 0.07, top - at.y);
	float rim = inside * (1.0 - smoothstep(0.02, 0.24, top - at.y));
	// Fios que caem, cada um no próprio passo.
	float column = floor(at.x * 26.0);
	float pace = 0.25 + hash(vec2(column, 3.0)) * 0.5;
	float fall = fract(at.y * 1.4 + TIME * pace + hash(vec2(column, 7.0)));
	float thread = (1.0 - abs(fract(at.x * 26.0) - 0.5) * 2.0) * pow(fall, 5.0);
	float haze = soft(vec2(at.x * 3.0, at.y * 2.2 + TIME * 0.22)) * 0.6 + soft(vec2(at.x * 7.0 + 9.0, at.y * 5.0 + TIME * 0.4)) * 0.4;
	vec3 dew = mix(color_a, color_b, clamp(haze * 0.8 + thread, 0.0, 1.0)) * (0.7 + thread * 1.6);
	// Estrelas que piscam no fundo da noite.
	vec2 cell = floor(at * 15.0);
	vec2 spot = fract(at * 15.0) - 0.5 - (vec2(hash(cell), hash(cell + 5.0)) - 0.5) * 0.6;
	float star = step(0.72, hash(cell + 11.0)) * smoothstep(0.16, 0.0, length(spot)) * (0.55 + 0.45 * sin(TIME * 2.0 + hash(cell) * 40.0));
	vec3 night = mix(color_a * 0.35, color_a, haze) + color_b * star * 2.2 * open;
	vec3 color = mix(dew, night, stars) + color_b * rim * (0.35 + 0.65 * open);
	ALBEDO = color;
	ALPHA = inside * mix(open * (0.42 + 0.4 * haze + thread * 0.5), 0.94, stars);
}
