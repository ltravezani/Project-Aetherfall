shader_type canvas_item;
// Escurece as bordas da tela, para o olhar ficar no centro da ação.

uniform vec4 edge_color : source_color = vec4(0.035, 0.015, 0.075, 0.72);

void fragment() {
	vec2 from_center = (UV - 0.5) * 2.0;
	float edge = smoothstep(0.55, 1.5, length(from_center));
	COLOR = vec4(edge_color.rgb, edge * edge_color.a);
}
