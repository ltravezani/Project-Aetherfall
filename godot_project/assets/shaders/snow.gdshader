shader_type spatial;
render_mode diffuse_toon, specular_disabled;
// Montes de neve: sombra azulada na base, crista clara e grão fino, no mesmo tom do chão nevado.

uniform vec3 shade : source_color = vec3(0.42, 0.5, 0.66);
uniform vec3 light : source_color = vec3(0.62, 0.7, 0.84);

varying vec3 world;
varying float height;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 part = fract(p);
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), part.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0)), part.x), part.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	height = VERTEX.y;
	// A base se espalha em línguas irregulares.
	VERTEX.xz *= 1.0 + (noise(world.xz * 1.6) - 0.5) * 0.45 * smoothstep(0.35, 0.0, height);
}

void fragment() {
	float ripple = noise(world.xz * vec2(2.2, 6.0) + noise(world.xz) * 3.0);
	float grain = noise(world.xz * 26.0);
	ALBEDO = mix(shade, light, smoothstep(-0.05, 0.4, height) * 0.7 + ripple * 0.3) * (0.92 + grain * 0.12);
}
