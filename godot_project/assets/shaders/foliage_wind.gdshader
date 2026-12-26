shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled;
// Grama e flores: cor por vértice e balanço suave ao vento. UV.y = 1 na base e 0 na ponta.

uniform float sway = 0.10;
// Cada mapa escolhe o tom da vegetação (scripts/world/map_look.gd).
uniform vec3 tint : source_color = vec3(1.0);
uniform float wind_speed = 1.6;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float wind = sin(TIME * wind_speed + origin.x * 0.35 + origin.z * 0.25);
	VERTEX.xz += vec2(wind, wind * 0.5) * sway * (1.0 - UV.y);
	// Ilumina como o chão, sem escurecer as lâminas viradas contra o sol.
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	ALBEDO = COLOR.rgb * tint;
	ROUGHNESS = 1.0;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
