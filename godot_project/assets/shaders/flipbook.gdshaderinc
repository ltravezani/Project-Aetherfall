// Efeito animado por quadros: uma folha com "columns" x "rows" desenhos, tocada uma vez de 0 a 1.

uniform sampler2D sheet : source_color, filter_linear, repeat_disable;
uniform float columns = 5.0;
uniform float rows = 5.0;
uniform float frames = 25.0;
// Ligado, a folha é branca e a claridade dela vai da cor do efeito ao branco.
uniform bool tinted = true;

instance uniform float part = 0.0;
instance uniform vec4 tint : source_color = vec4(1.0);
// Deitado no chão, em vez de virado para a câmera.
instance uniform bool flat_down = false;

void vertex() {
	if (!flat_down) {
		vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
		mat4 facing = mat4(INV_VIEW_MATRIX[0] * size.x, INV_VIEW_MATRIX[1] * size.y, INV_VIEW_MATRIX[2] * size.z, MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = VIEW_MATRIX * facing;
	}
}

vec4 frame_at(float index, vec2 uv) {
	index = min(index, frames - 1.0);
	return texture(sheet, (vec2(mod(index, columns), floor(index / columns)) + uv) / vec2(columns, rows));
}

vec4 flipbook(vec2 uv) {
	float at = clamp(part, 0.0, 0.999) * frames;
	// Mistura o quadro com o seguinte, para poucos desenhos parecerem contínuos.
	vec4 drawn = mix(frame_at(floor(at), uv), frame_at(floor(at) + 1.0, uv), fract(at));
	if (tinted) {
		drawn.rgb = mix(tint.rgb, vec3(1.0), smoothstep(0.6, 1.0, drawn.r) * 0.45) * (0.25 + drawn.r * 0.85);
	} else {
		drawn.rgb *= tint.rgb;
	}
	drawn.a *= tint.a * (1.0 - smoothstep(0.85, 1.0, part));
	return drawn;
}
