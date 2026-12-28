shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// Contorno opcional: o avesso do modelo, um pouco maior, desenhado atrás dele.

uniform vec3 color : source_color = vec3(0.055, 0.03, 0.025);
// Parte da altura da tela; igual de perto e de longe.
uniform float width = 0.0034;
// Metros para trás da peça. Sem isto, as cascas abertas (ombreiras, golas) ficavam pretas por dentro.
uniform float push = 0.03;

void vertex() {
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	view.xyz += normalize(view.xyz) * push;
	vec4 clip = PROJECTION_MATRIX * view;
	vec2 way = (PROJECTION_MATRIX * vec4(MODELVIEW_NORMAL_MATRIX * NORMAL, 0.0)).xy;
	way.x *= VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	way = way / max(length(way), 0.0001);
	way.x *= VIEWPORT_SIZE.y / VIEWPORT_SIZE.x;
	clip.xy += way * width * clip.w;
	POSITION = clip;
}

void fragment() {
	ALBEDO = color;
}
