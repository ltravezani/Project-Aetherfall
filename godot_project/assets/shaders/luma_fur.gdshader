shader_type spatial;
render_mode diffuse_toon, specular_disabled;
// Pelo da Luma: a cor vem dos vértices e o alfa deles diz quanto cada ponta brilha.

uniform vec4 rim_color : source_color = vec4(0.45, 0.85, 1.0, 1.0);
uniform float rim = 0.32;

varying vec3 place;

// Cada fio tem o seu tom, que varia devagar ao longo do comprimento.
float strand(vec3 p, float fine) {
	float own = fract(sin(dot(floor(p.xy * fine), vec2(12.99, 78.23))) * 43758.55);
	return 0.5 + 0.5 * sin(p.z * 60.0 + own * 40.0);
}

void vertex() {
	place = VERTEX;
}

void fragment() {
	// Mechas finas ao longo do corpo.
	float strands = strand(place, 170.0) * 0.6 + strand(place + 3.0, 90.0) * 0.4;
	vec3 fur = pow(COLOR.rgb, vec3(2.2));
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	float breath = 0.8 + 0.2 * sin(TIME * 2.2 + place.z * 9.0);
	ALBEDO = fur * mix(0.76, 1.12, strands);
	EMISSION = rim_color.rgb * edge * rim + fur * COLOR.a * breath * 1.6;
	ROUGHNESS = 1.0;
}
