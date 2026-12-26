shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Névoa rasteira: um plano que acompanha o herói e engrossa onde o chão está mais fundo.

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec4 mist_color : source_color = vec4(0.4, 0.75, 0.75, 1.0);
uniform float amount = 0.0;
uniform float thickness = 2.4;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float through = VERTEX.z - behind.z / behind.w;
	float cloud = texture(noise, world.xz * 0.021 + TIME * vec2(0.006, 0.003)).r * texture(noise, world.xz * 0.047 - TIME * vec2(0.004, 0.009)).r;
	float edge = 1.0 - smoothstep(0.55, 1.0, length(UV - 0.5) * 2.0);
	ALBEDO = mist_color.rgb;
	ALPHA = clamp(through / thickness, 0.0, 1.0) * smoothstep(0.1, 0.5, cloud) * edge * amount;
}
