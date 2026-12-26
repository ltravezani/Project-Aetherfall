shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Marca que uma skill deixa no chão: rachadura, queimado, raiz ou runa. Some aos pedaços.
// Vermelho = desenho, verde = parte acesa, azul = ruído da erosão.

uniform sampler2D mark_texture : filter_linear_mipmap, repeat_disable;
// Cor da parte apagada; alfa zero deixa só a parte acesa.
uniform vec4 body_color : source_color = vec4(0.03, 0.02, 0.02, 0.85);

instance uniform vec4 heat_color : source_color = vec4(1.0, 0.45, 0.12, 1.0);
instance uniform float heat = 1.0;
// 0 inteira, 1 sumida.
instance uniform float erosion = 0.0;
// Raio já revelado, de 0 a 1: a marca se abre do meio para fora.
instance uniform float reveal = 1.0;
instance uniform float turn = 0.0;

void fragment() {
	vec2 spot = UV - vec2(0.5);
	float radius = length(spot) * 2.0;
	float c = cos(turn);
	float s = sin(turn);
	vec3 mark = texture(mark_texture, mat2(vec2(c, s), vec2(-s, c)) * spot + vec2(0.5)).rgb;
	float shown = (1.0 - smoothstep(reveal - 0.12, reveal + 0.02, radius)) * smoothstep(erosion - 0.12, erosion + 0.03, mark.b * 0.88 + 0.06);
	shown *= step(erosion, 0.995);
	float lit = mark.g * clamp(heat, 0.0, 1.0);
	ALBEDO = mix(body_color.rgb, heat_color.rgb * (1.0 + heat * 0.8), lit);
	ALPHA = clamp(max(mark.r * body_color.a, lit * heat_color.a) * shown, 0.0, 1.0);
}
