// Prévia do personagem em ASCII (janela do inventário): a imagem da câmera da
// prévia vira glifos coloridos numa grade fina, só onde há personagem (alfa).
shader_type canvas_item;

uniform sampler2D src : filter_linear, repeat_disable;
uniform sampler2D glyph_atlas : filter_linear, repeat_disable;
uniform vec2 atlas_grid = vec2(16.0, 2.0);
uniform vec2 size_px = vec2(600.0, 600.0);
uniform vec2 cell = vec2(7.0, 12.0);
uniform int ramp[12];
uniform int ramp_len = 10;
uniform float gain = 2.2;

float glyph(int idx, vec2 local) {
	vec2 g = vec2(float(idx % int(atlas_grid.x)), float(idx / int(atlas_grid.x)));
	return texture(glyph_atlas, (g + local) / atlas_grid).r;
}

void fragment() {
	vec2 px = UV * size_px;
	vec2 c = floor(px / cell);
	vec2 local = fract(px / cell);
	vec2 cuv = (c + 0.5) * cell / size_px;
	vec2 o = cell / size_px * 0.25;
	vec4 s = (texture(src, cuv + vec2(-o.x, -o.y)) + texture(src, cuv + vec2(o.x, -o.y))
			+ texture(src, cuv + vec2(-o.x, o.y)) + texture(src, cuv + vec2(o.x, o.y))) * 0.25;
	if (s.a < 0.35) {
		COLOR = vec4(0.0);
	} else {
		vec3 col = s.rgb / max(s.a, 0.001);
		float l = clamp(dot(col, vec3(0.3, 0.55, 0.15)) * gain + 0.12, 0.0, 0.999);
		int idx = ramp[int(l * float(ramp_len))];
		float a = glyph(idx, local);
		COLOR = vec4(col * gain * 0.9 + vec3(0.08), a);
	}
}
