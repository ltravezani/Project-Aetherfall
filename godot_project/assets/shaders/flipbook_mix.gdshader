shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://assets/shaders/flipbook.gdshaderinc"

void fragment() {
	vec4 drawn = flipbook(UV);
	ALBEDO = drawn.rgb;
	ALPHA = drawn.a;
}
