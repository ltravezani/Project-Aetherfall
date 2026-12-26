shader_type spatial;
render_mode specular_disabled, shadows_disabled;
// Lago congelado: placas de gelo com rachaduras claras e manchas de neve.

uniform vec3 deep : source_color = vec3(0.07, 0.2, 0.36);
uniform vec3 pale : source_color = vec3(0.3, 0.52, 0.7);
uniform vec3 crack : source_color = vec3(0.78, 0.92, 1.0);

varying vec3 world;

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

// Distância até a borda da célula mais próxima.
float cell_edge(vec2 p) {
	vec2 cell = floor(p);
	vec2 inside = fract(p);
	vec2 best_way = vec2(0.0);
	float best = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 way = vec2(float(x), float(y)) + hash2(cell + vec2(float(x), float(y))) - inside;
			if (dot(way, way) < best) {
				best = dot(way, way);
				best_way = way;
			}
		}
	}
	float edge = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 way = vec2(float(x), float(y)) + hash2(cell + vec2(float(x), float(y))) - inside;
			vec2 gap = way - best_way;
			if (dot(gap, gap) > 0.0001) {
				edge = min(edge, dot(0.5 * (best_way + way), normalize(gap)));
			}
		}
	}
	return edge;
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 part = fract(p);
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(hash2(cell).x, hash2(cell + vec2(1.0, 0.0)).x, part.x), mix(hash2(cell + vec2(0.0, 1.0)).x, hash2(cell + vec2(1.0)).x, part.x), part.y);
}

float cloud(vec2 p) {
	return sin(p.x * 0.31 + sin(p.y * 0.23) * 2.0) * sin(p.y * 0.27 + sin(p.x * 0.19) * 2.3) * 0.5 + 0.5;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 bent = world.xz + vec2(sin(world.z * 0.9), cos(world.x * 0.8)) * 0.25;
	float big = cell_edge(bent * 0.13);
	vec3 color = mix(deep, pale, cloud(world.xz) * 0.8 + 0.1);
	color = mix(color, crack, (1.0 - smoothstep(0.004, 0.02, big)) * 0.85);
	color += crack * (1.0 - smoothstep(0.0, 0.09, big)) * 0.12;
	// De perto: veios finos, bolhas presas e geada riscada pelo vento.
	float fine = cell_edge(bent * 0.62 + 4.0);
	color = mix(color, crack, (1.0 - smoothstep(0.0, 0.03, fine)) * 0.2 * smoothstep(0.35, 0.75, cloud(world.xz * 2.3)));
	float scratch = noise(world.xz * vec2(1.3, 9.0) + world.zx * 0.8);
	color *= 0.84 + scratch * 0.3;
	color += pale * smoothstep(0.86, 0.95, noise(world.xz * 7.0)) * 0.3;
	float snow = smoothstep(0.8, 1.0, cloud(world.zx * 1.7 + 9.0) + UV.x * UV.x * 0.55 - 0.1);
	ALBEDO = mix(color, vec3(0.5, 0.6, 0.74), snow * 0.75);
	EMISSION = pale * 0.06;
	ROUGHNESS = 0.4;
}
