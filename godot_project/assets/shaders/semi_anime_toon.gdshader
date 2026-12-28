shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_toon, specular_toon;

// Shader inicial Semi-Anime (3 bandas suaves + rim light sutil)
// Aplique em personagens/NPCs para ficar entre Aura Kingdom e Torchlight II.

uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap;
// Tecido coberto de geada: troca a cor da textura por tons de cinza claro, que recebem a albedo_color.
uniform float frost : hint_range(0.0, 1.0) = 0.0;
uniform float shadow_cut : hint_range(0.0, 1.0) = 0.42;
uniform float shadow_smoothness : hint_range(0.01, 0.35) = 0.09;
uniform vec4 shadow_tint : source_color = vec4(0.42, 0.44, 0.62, 1.0);

// Faixa do meio, entre a sombra e a luz, e o reflexo recortado das peças de metal.
uniform float light_cut : hint_range(0.0, 1.0) = 0.66;
uniform float mid_light : hint_range(0.0, 1.0) = 0.84;
uniform float shine : hint_range(0.0, 2.0) = 0.0;

uniform vec4 rim_color : source_color = vec4(1.0, 0.78, 0.5, 1.0);
uniform float rim_strength : hint_range(0.0, 2.0) = 0.7;
uniform float rim_power : hint_range(1.0, 8.0) = 3.2;

// Intensidade extra para equipamentos +7/+9/+11/+13/+15
uniform vec4 upgrade_glow_color : source_color = vec4(1.0, 0.82, 0.28, 1.0);
uniform float upgrade_glow_intensity : hint_range(0.0, 3.0) = 0.0;
// Velocidade e força da pulsação, e quanto a cor passa pelo arco-íris (+13 a +15).
uniform float upgrade_pulse_speed = 3.5;
uniform float upgrade_pulse_amount : hint_range(0.0, 1.0) = 0.2;
uniform float upgrade_prismatic : hint_range(0.0, 1.0) = 0.0;
varying float model_height;

void vertex() {
	model_height = VERTEX.y;
}

void fragment() {
	vec4 tex = texture(albedo_texture, UV);
	vec3 pale = vec3(0.05 + 2.2 * dot(tex.rgb, vec3(0.3, 0.55, 0.15)));
	ALBEDO = mix(tex.rgb, min(pale, vec3(1.0)), frost) * albedo_color.rgb;
	ROUGHNESS = 0.62;
	METALLIC = 0.08;

	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - ndotv, rim_power);
	float pulse = 1.0 - upgrade_pulse_amount * (0.5 - 0.5 * sin(TIME * upgrade_pulse_speed)) * 2.0;
	vec3 rainbow = 0.55 + 0.45 * cos(TIME * 1.6 - model_height * 4.0 + vec3(0.0, 2.1, 4.2));
	vec3 glow_color = mix(upgrade_glow_color.rgb, rainbow, upgrade_prismatic);
	EMISSION = rim_color.rgb * rim * rim_strength * 0.35
		+ glow_color * (0.35 + rim * 1.4) * upgrade_glow_intensity * pulse;
}

void light() {
	float ndotl = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float band = smoothstep(shadow_cut - shadow_smoothness, shadow_cut + shadow_smoothness, ndotl);
	float high = smoothstep(light_cut - shadow_smoothness, light_cut + shadow_smoothness, ndotl);
	vec3 lit = mix(shadow_tint.rgb, vec3(mix(mid_light, 1.0, high)), band);
	// O Godot multiplica DIFFUSE_LIGHT por ALBEDO depois; multiplicar aqui escureceria as cores.
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * lit / PI;
	float glint = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 48.0);
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * smoothstep(0.35, 0.55, glint) * shine * 0.12;
}
