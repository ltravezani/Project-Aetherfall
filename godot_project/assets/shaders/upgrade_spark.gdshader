shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Faísca do refino: ponto de luz macio que sempre olha para a câmera.

uniform vec4 spark_color : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform float prismatic : hint_range(0.0, 1.0) = 0.0;
varying flat vec3 tint;

void vertex() {
	vec3 rainbow = 0.55 + 0.45 * cos(INSTANCE_CUSTOM.y * 6.0 + float(INSTANCE_ID) * 1.7 + vec3(0.0, 2.1, 4.2));
	tint = mix(spark_color.rgb, rainbow, prismatic);
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float core = smoothstep(1.0, 0.0, r);
	ALBEDO = (tint * core * core + vec3(smoothstep(0.35, 0.0, r)) * 0.7);
}
