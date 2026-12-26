shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_toon, shadows_disabled;

// Asas: cor por vértice, com brilho próprio guardado no alfa. O refino soma a aura do nível.

uniform vec4 upgrade_glow_color : source_color = vec4(1.0);
uniform float upgrade_glow_intensity = 0.0;
uniform float upgrade_prismatic = 0.0;
uniform float metallic = 0.0;

varying float height;

void vertex() {
	height = VERTEX.y;
}

void fragment() {
	vec3 tone = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = tone;
	METALLIC = metallic;
	ROUGHNESS = mix(0.7, 0.38, metallic);
	float shimmer = 0.85 + 0.15 * sin(TIME * 3.0 - height * 5.0);
	vec3 rainbow = 0.55 + 0.45 * cos(TIME * 1.6 - height * 3.0 + vec3(0.0, 2.1, 4.2));
	vec3 aura = mix(upgrade_glow_color.rgb, rainbow, upgrade_prismatic);
	EMISSION = tone * COLOR.a * shimmer + aura * upgrade_glow_intensity * 0.3 * shimmer;
}
