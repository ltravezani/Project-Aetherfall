shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Barra de vida que sempre olha para a câmera.

instance uniform float ratio : hint_range(0.0, 1.0) = 1.0;
instance uniform vec4 bar_color : source_color = vec4(0.9, 0.25, 0.25, 1.0);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	bool frame = UV.x < 0.02 || UV.x > 0.98 || UV.y < 0.16 || UV.y > 0.84;
	vec3 inside = UV.x < ratio ? bar_color.rgb : vec3(0.12, 0.1, 0.14);
	ALBEDO = frame ? vec3(0.05, 0.04, 0.07) : inside;
	ALPHA = 0.95;
}
