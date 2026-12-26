shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://assets/shaders/flipbook.gdshaderinc"

void fragment() {
	vec4 drawn = flipbook(UV);
	ALBEDO = drawn.rgb;
	ALPHA = drawn.a;
}
