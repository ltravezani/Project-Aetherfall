shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled;
// Copas, arbustos e bandeiras: textura recortada com balanço suave ao vento.

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
// Troca a cor da textura pela do tom, guardando só o claro e o escuro: as copas rosa e douradas.
uniform float repaint : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_cut : hint_range(0.0, 1.0) = 0.35;
// Neve acumulada: pinta mais as folhas viradas para cima e as pontas.
uniform float snow : hint_range(0.0, 1.0) = 0.0;
uniform float sway = 0.06;
uniform float wind_speed = 1.3;

varying float upward;

void vertex() {
	upward = abs(normalize(mat3(MODEL_MATRIX) * NORMAL).y);
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wind = sin(TIME * wind_speed + world.x * 0.6 + world.z * 0.45 + world.y * 0.8);
	VERTEX += vec3(wind, 0.0, wind * 0.6) * sway;
}

void fragment() {
	vec4 color = texture(albedo_texture, UV);
	color.rgb = mix(color.rgb, vec3(dot(color.rgb, vec3(0.3, 0.6, 0.1)) * 1.7), repaint);
	color *= tint;
	vec3 leaf = color.rgb * COLOR.rgb;
	float light = dot(leaf, vec3(0.3, 0.6, 0.1));
	leaf = mix(leaf, vec3(0.16, 0.26, 0.32) * (0.4 + light * 3.0), snow);
	float cover = snow * smoothstep(0.25, 0.8, upward * 0.7 + light * 1.6);
	ALBEDO = mix(leaf, vec3(0.56, 0.65, 0.78), cover);
	ALPHA = color.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	ROUGHNESS = 1.0;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
