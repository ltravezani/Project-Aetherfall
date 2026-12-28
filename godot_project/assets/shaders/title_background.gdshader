shader_type canvas_item;
// Fundo do título: a pintura com estrelas piscando, neblina nos vales, e cristais pulsando. As fagulhas são de title_motes.gd.

uniform sampler2D picture : source_color, filter_linear;
uniform float dim = 1.0;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 part = fract(p);
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(hash2(cell), hash2(cell + vec2(1.0, 0.0)), part.x), mix(hash2(cell + vec2(0.0, 1.0)), hash2(cell + vec2(1.0)), part.x), part.y);
}

void fragment() {
	float screen = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 size = vec2(textureSize(picture, 0));
	float shape = size.x / size.y;
	// A pintura cobre a tela inteira sem esticar e respira bem devagar.
	vec2 cover = screen > shape ? vec2(1.0, shape / screen) : vec2(screen / shape, 1.0);
	float zoom = 0.965 + 0.015 * sin(TIME * 0.09);
	vec2 drift = vec2(sin(TIME * 0.05), 0.5 * cos(TIME * 0.07)) * 0.008;
	vec2 at = (UV - 0.5) * cover * zoom + 0.5 + drift;
	vec3 color = texture(picture, at).rgb;

	float light = max(color.r, max(color.g, color.b));
	// Estrelas: só os pontos claros do céu piscam, cada região no seu ritmo.
	float star = smoothstep(0.35, 0.75, light) * (1.0 - smoothstep(0.34, 0.42, at.y));
	if (star > 0.0) {
		float beat = sin(TIME * (0.8 + 1.6 * noise(at * 19.0)) + 30.0 * noise(at * 11.0));
		color *= 1.0 + star * beat * 0.45;
	}
	// Cristais: o azul-esverdeado das torres e dos vales pulsa.
	float crystal = smoothstep(0.12, 0.4, min(color.g, color.b) - color.r) * smoothstep(0.38, 0.44, at.y);
	color += vec3(0.08, 0.72, 0.7) * crystal * (0.22 + 0.22 * sin(TIME * 1.3 + at.x * 9.0));
	// Neblina que corre entre os morros.
	float valley = smoothstep(0.5, 0.64, at.y) * (1.0 - smoothstep(0.74, 0.95, at.y));
	if (valley > 0.0) {
		float mist = noise(at * vec2(5.0, 13.0) + vec2(TIME * 0.05, 0.0)) * 0.6 + noise(at * vec2(11.0, 27.0) - vec2(TIME * 0.07, 0.0)) * 0.4;
		color = mix(color, vec3(0.5, 0.25, 0.55), valley * smoothstep(0.42, 0.85, mist) * 0.42);
	}

	// Uma estrela cadente de vez em quando.
	float turn = floor(TIME / 9.0);
	float run = fract(TIME / 9.0) * 9.0;
	vec2 head = vec2(0.15 + 0.6 * hash(turn), 0.04 + 0.14 * hash(turn + 7.0)) + vec2(0.34, 0.13) * run;
	vec2 way = normalize(vec2(0.34 * screen, 0.13));
	vec2 back = (head - UV) * vec2(screen, 1.0);
	float along = dot(back, way);
	float side = abs(dot(back, vec2(-way.y, way.x)));
	color += vec3(0.7, 0.95, 1.0) * smoothstep(0.0022, 0.0, side) * step(0.0, along) * smoothstep(0.16, 0.0, along) * smoothstep(0.0, 0.15, run) * smoothstep(1.0, 0.6, run);

	COLOR = vec4(color * dim, 1.0);
}
