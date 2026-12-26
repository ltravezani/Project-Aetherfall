shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_toon, specular_toon;

// Água estilizada dos rios e lagos: ondas que correm, brilho na espuma e margens suaves.
// UV.x vai de 0 a 1 entre as margens (ou do centro à borda, nos lagos); UV.y segue a corrente em metros.

uniform vec4 deep_color : source_color = vec4(0.02, 0.1, 0.14, 1.0);
uniform vec4 glint_color : source_color = vec4(0.25, 0.75, 0.75, 1.0);
uniform float flow = 0.6;
uniform bool pool = false;
varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float edge = pool ? 1.0 - UV.x : 1.0 - abs(UV.x - 0.5) * 2.0;
	vec2 at = pool ? world.xz * 0.7 + vec2(TIME * flow * 0.25) : vec2(UV.x * 7.0, UV.y * 0.55 - TIME * flow);
	float wave = noise(at) * 0.6 + noise(at * 2.3 + vec2(TIME * 0.3, -TIME * flow * 0.7)) * 0.4;
	float glint = smoothstep(0.6, 0.66, wave) * (1.0 - smoothstep(0.7, 0.76, wave));
	float foam = smoothstep(0.24, 0.1, edge + wave * 0.12);
	ALBEDO = mix(deep_color.rgb, glint_color.rgb, clamp(glint * 0.45 + foam * 0.5, 0.0, 1.0));
	EMISSION = glint_color.rgb * (glint * 0.22 + foam * 0.16 + 0.02);
	ROUGHNESS = 0.18;
	ALPHA = 0.9 * smoothstep(0.0, 0.07, edge);
}
