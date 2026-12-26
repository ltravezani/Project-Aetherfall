shader_type canvas_item;
// Globo de vidro dividido ao meio: vida à esquerda, recurso à direita. O líquido sobe e desce com ondas.

uniform float health : hint_range(0.0, 1.0) = 1.0;
uniform float resource : hint_range(0.0, 1.0) = 0.5;
uniform vec3 health_color : source_color = vec3(0.78, 0.06, 0.05);
uniform vec3 resource_color : source_color = vec3(0.1, 0.4, 0.9);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 part = fract(p);
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), part.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0)), part.x), part.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	bool left = p.x < 0.0;
	float amount = left ? health : resource;
	vec3 tint = left ? health_color : resource_color;
	float level = 1.0 - amount * 2.0;
	float wave = (sin(p.x * 7.0 + TIME * 2.2) + sin(p.x * 11.0 - TIME * 1.7)) * 0.018 * step(0.01, amount) * step(amount, 0.995);
	float under = smoothstep(-0.012, 0.012, p.y - level - wave);
	// Redemoinhos lentos dentro do líquido.
	float smoke = noise(p * 3.2 + vec2(TIME * 0.12, TIME * 0.35)) * 0.6 + noise(p * 7.0 - vec2(TIME * 0.2, -TIME * 0.5)) * 0.4;
	float depth = sqrt(max(0.0, 1.0 - r * r));
	vec3 liquid = tint * (0.32 + depth * 0.75) * (0.7 + smoke * 0.75);
	liquid += tint * 0.9 * smoothstep(0.05, 0.0, abs(p.y - level - wave)) * step(amount, 0.995);
	vec3 empty = vec3(0.045, 0.035, 0.035) + depth * 0.03;
	vec3 color = mix(empty, liquid, under);
	// Reflexos do vidro.
	color += vec3(1.0, 0.95, 0.85) * smoothstep(0.34, 0.0, length((p - vec2(-0.36, -0.5)) * vec2(0.8, 1.35))) * 0.38;
	color += vec3(0.6, 0.7, 0.9) * smoothstep(0.72, 0.98, r) * smoothstep(0.2, 0.9, p.y) * 0.22;
	color *= 1.0 - smoothstep(0.75, 1.0, r) * 0.55;
	COLOR = vec4(color, 1.0 - smoothstep(0.97, 1.0, r));
}
