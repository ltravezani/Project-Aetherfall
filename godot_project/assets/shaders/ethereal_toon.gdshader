shader_type spatial;
render_mode diffuse_toon, specular_disabled;
// Criaturas etéreas (slime e Luma): cor em duas faixas com borda luminosa.

uniform vec4 base_color : source_color = vec4(0.3, 0.8, 0.95, 1.0);
uniform vec4 glow_color : source_color = vec4(0.7, 1.0, 1.0, 1.0);
uniform float glow = 0.6;
instance uniform float flash : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	ALBEDO = mix(base_color.rgb, vec3(1.0), flash);
	EMISSION = glow_color.rgb * (rim * glow + 0.08) + vec3(flash * 0.7);
	ROUGHNESS = 1.0;
}
