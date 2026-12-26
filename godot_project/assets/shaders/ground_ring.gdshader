shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Círculo no chão: aviso de ataque e onda de impacto.

instance uniform vec4 ring_color : source_color = vec4(1.0, 0.75, 0.25, 0.9);
// Cor do refino da arma, só no fio de fora. Alfa zero desliga.
instance uniform vec4 edge_color : source_color = vec4(0.0);
instance uniform float progress : hint_range(0.0, 1.0) = 1.0;
instance uniform float fill = 0.25;

void fragment() {
	float radius = length(UV - vec2(0.5)) * 2.0;
	float edge = smoothstep(progress - 0.16, progress - 0.04, radius) * (1.0 - smoothstep(progress - 0.03, progress, radius));
	float inside = (1.0 - smoothstep(progress - 0.03, progress, radius)) * fill;
	float outer = smoothstep(progress - 0.07, progress - 0.04, radius) * edge_color.a;
	ALBEDO = mix(ring_color.rgb, edge_color.rgb, outer);
	ALPHA = clamp(edge + inside, 0.0, 1.0) * ring_color.a;
}
