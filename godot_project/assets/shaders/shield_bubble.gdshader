shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// Escudo da Égide de Fúria: só a borda brilha, para não esconder o personagem. Cada golpe solta uma onda de onde bateu.

uniform vec4 shield_color : source_color = vec4(0.35, 0.7, 1.0, 1.0);
// Direção do último golpe, nos eixos da bolha, e quanto tempo faz.
uniform vec3 hit_from = vec3(0.0, 0.0, 1.0);
uniform float hit_age = 9.0;
uniform float strength = 1.0;

varying vec3 way;

void vertex() {
	way = normalize(VERTEX);
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.4);
	float flow = 0.85 + 0.15 * sin(TIME * 5.0 + UV.y * 26.0);
	float away = acos(clamp(dot(normalize(way), normalize(hit_from)), -1.0, 1.0));
	float front = hit_age * 5.0;
	float wave = exp(-pow((away - front) * 5.0, 2.0)) * (1.0 - clamp(hit_age * 1.8, 0.0, 1.0));
	ALBEDO = mix(shield_color.rgb, vec3(1.0), wave * 0.6);
	ALPHA = (clamp(rim * flow, 0.0, 1.0) * 0.8 + 0.015 + wave * 0.85) * strength;
}
