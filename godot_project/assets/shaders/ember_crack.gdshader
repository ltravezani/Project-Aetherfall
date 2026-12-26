shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_back;
// Rachaduras do piso por onde a lava aparece, com brilho que respira.

uniform vec3 color : source_color = vec3(1.0, 0.34, 0.08);
uniform vec3 hot : source_color = vec3(1.0, 0.906, 0.665);

varying vec3 world;

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz * 0.75 + vec2(sin(world.z * 2.3), cos(world.x * 2.1)) * 0.12;
	vec2 cell = floor(p);
	vec2 inside = fract(p);
	float near = 9.0;
	float second = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 way = vec2(float(x), float(y)) + hash2(cell + vec2(float(x), float(y))) - inside;
			float far = length(way);
			if (far < near) {
				second = near;
				near = far;
			} else {
				second = min(second, far);
			}
		}
	}
	float edge = second - near;
	float fade = smoothstep(1.0, 0.25, length(UV * 2.0 - 1.0) + sin(world.x * 1.7) * 0.12);
	float pulse = 0.75 + 0.25 * sin(TIME * 1.4 + world.x * 0.5 + world.z * 0.3);
	float line = smoothstep(0.055 * fade, 0.0, edge) + smoothstep(0.35, 0.0, edge) * 0.16;
	ALBEDO = mix(color, hot, smoothstep(0.02, 0.0, edge) * 0.7) * line * fade * pulse;
}
