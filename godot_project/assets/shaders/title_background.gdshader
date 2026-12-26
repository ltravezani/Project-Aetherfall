shader_type canvas_item;
// Fundo do título: céu de anoitecer, montanhas e fagulhas etéreas.

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float ridge(float x, float seed) {
	float cell = floor(x);
	float f = fract(x);
	return mix(hash(cell + seed), hash(cell + 1.0 + seed), f * f * (3.0 - 2.0 * f));
}

void fragment() {
	vec2 p = UV;
	vec3 color = mix(vec3(0.07, 0.08, 0.2), vec3(0.95, 0.48, 0.28), smoothstep(0.05, 0.85, p.y));
	color += vec3(0.35, 0.75, 0.85) * exp(-pow((p.x - 0.5) * 22.0, 2.0)) * 0.22 * (1.0 - p.y);
	for (int i = 0; i < 3; i++) {
		float layer = float(i);
		float x = p.x * (3.0 + layer * 2.0) + TIME * 0.006 * (layer + 1.0);
		float top = 0.62 + layer * 0.1 - 0.16 * ridge(x, layer * 17.0) - 0.05 * ridge(x * 3.1, layer * 31.0);
		color = mix(color, mix(vec3(0.42, 0.24, 0.38), vec3(0.06, 0.06, 0.13), layer / 2.0), smoothstep(top, top + 0.004, p.y));
	}
	for (int i = 0; i < 26; i++) {
		float n = float(i);
		vec2 at = vec2(hash(n) + 0.02 * sin(TIME * 0.6 + n), fract(hash(n + 50.0) - TIME * (0.012 + 0.02 * hash(n + 9.0))));
		vec2 d = (p - at) * vec2(1.0 / (SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y), 1.0);
		color += mix(vec3(0.4, 0.9, 1.0), vec3(1.0, 0.7, 0.3), hash(n + 3.0)) * 0.000018 / (dot(d, d) + 0.00002) * (0.6 + 0.4 * sin(TIME * 2.0 + n * 4.0));
	}
	COLOR = vec4(color, 1.0);
}
