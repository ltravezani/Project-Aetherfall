shader_type canvas_item;
// Usado só por tools/gerar_mapas.gd: destaca a área do jogo na foto aérea, com a borda em latão.

uniform sampler2D area : filter_linear;
uniform vec4 outside : source_color = vec4(0.055, 0.035, 0.115, 1.0);
uniform vec4 border : source_color = vec4(0.08, 0.72, 0.71, 1.0);
uniform float brightness = 1.3;

float inside_at(vec2 uv) {
	vec2 cell = 1.0 / vec2(textureSize(area, 0));
	float total = 0.0;
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			total += texture(area, uv + vec2(float(x), float(y)) * cell).r;
		}
	}
	return total / 25.0;
}

void fragment() {
	vec3 photo = texture(TEXTURE, UV).rgb;
	float gray = dot(photo, vec3(0.3, 0.59, 0.11));
	vec3 bright = clamp((mix(vec3(gray), photo, 0.82) - 0.32) * 1.2 + 0.32, 0.0, 1.0) * brightness;
	vec3 far = mix(outside.rgb, vec3(gray) * vec3(0.45, 0.36, 0.62), 0.55);
	float inside = inside_at(UV);
	// A borda fica um pouco para fora do chão livre, para as árvores e casas da beira entrarem.
	vec3 result = mix(far, bright, smoothstep(0.12, 0.26, inside));
	result = mix(result, border.rgb, (1.0 - smoothstep(0.02, 0.07, abs(inside - 0.15))) * 0.75);
	COLOR = vec4(result, 1.0);
}
