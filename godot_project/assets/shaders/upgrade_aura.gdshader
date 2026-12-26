shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
// Camada de energia por cima da arma refinada: correntes que sobem pela lâmina e borda acesa.

uniform vec4 aura_color : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform float strength = 0.0;
uniform float flow_speed = 1.0;
uniform float prismatic : hint_range(0.0, 1.0) = 0.0;
uniform float thickness = 0.015;
varying vec3 model_position;

void vertex() {
	model_position = VERTEX;
	VERTEX += NORMAL * thickness;
}

void fragment() {
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.6);
	float along = model_position.y * 9.0 - TIME * 3.0 * flow_speed;
	float side = model_position.x * 14.0 + model_position.z * 14.0;
	float flow = sin(along + sin(side + TIME * flow_speed) * 1.4) * 0.5 + 0.5;
	flow *= sin(along * 0.43 + side * 0.6 + 1.7) * 0.5 + 0.5;
	vec3 rainbow = 0.55 + 0.45 * cos(TIME * 1.6 - model_position.y * 4.0 + vec3(0.0, 2.1, 4.2));
	vec3 color = mix(aura_color.rgb, rainbow, prismatic);
	ALBEDO = color * (rim * 0.75 + flow * flow * 1.3 + 0.1) * strength;
}
