shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_toon, specular_toon;
// Água das fontes e quedas de Ysmerel: nas partes deitadas, ondas lentas; nas de pé, fios que descem.
#include "lava_common.gdshaderinc"

uniform vec4 deep_color : source_color = vec4(0.06, 0.3, 0.36, 1.0);
uniform vec4 glint_color : source_color = vec4(0.62, 1.0, 0.9, 1.0);
varying vec3 world;
varying float standing;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	standing = 1.0 - abs(normalize(mat3(MODEL_MATRIX) * NORMAL).y);
}

void fragment() {
	vec2 flat_at = world.xz * 1.1 + vec2(TIME * 0.16, TIME * 0.11);
	float wave = value_noise(flat_at) * 0.6 + value_noise(flat_at * 2.6 - TIME * 0.24) * 0.4;
	float ring = smoothstep(0.6, 0.66, wave) * (1.0 - smoothstep(0.7, 0.78, wave));
	float along = world.x + world.z;
	float streak = value_noise(vec2(along * 5.0, world.y * 0.7 + TIME * 2.6)) * 0.6 + value_noise(vec2(along * 11.0, world.y * 1.6 + TIME * 4.4)) * 0.4;
	float falling = smoothstep(0.35, 0.8, standing);
	float glint = mix(ring * 0.7, smoothstep(0.42, 0.78, streak), falling);
	ALBEDO = mix(deep_color.rgb, glint_color.rgb, glint * 0.8);
	EMISSION = glint_color.rgb * (0.05 + glint * 0.26);
	ROUGHNESS = 0.16;
	ALPHA = mix(0.9, 0.62 + glint * 0.36, falling);
}
