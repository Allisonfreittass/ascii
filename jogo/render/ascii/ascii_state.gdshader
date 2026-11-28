// Histerese temporal (tecnico/render-ascii.md §6.2).
// Roda numa SubViewport do tamanho da grade base (um pixel por célula) e guarda,
// por célula, o nível de luminância estável. O nível só muda quando o valor novo
// sai da faixa atual por mais que a margem. O estado anterior é lido deslocado
// pelo passo da câmera, para acompanhar o mundo e não a tela.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "res://render/ascii/ascii_common.gdshaderinc"

uniform sampler2D prev_state : filter_nearest, repeat_disable;
uniform vec2 grid = vec2(160.0, 52.0);
// deslocamento (em células) entre o quadro anterior e este
uniform vec2 shift = vec2(0.0);
uniform float margin = 0.04;

void fragment() {
	vec2 cell = floor(UV * grid);
	vec2 cell_uv = cell_px / screen_px;
	vec2 cuv = (cell + 0.5) * cell_uv;
	int m = mat_at(cuv);
	vec3 c = cell_color(cuv, cell_uv, m);
	float v = expose(c, m);
	float k = min(floor(v * LEVELS), LEVELS - 1.0);

	vec2 pc = cell + shift;
	if (pc.x >= 0.0 && pc.y >= 0.0 && pc.x < grid.x && pc.y < grid.y) {
		vec4 p = texelFetch(prev_state, ivec2(pc), 0);
		if (state_mat(p) == m) {
			float pk = state_level(p);
			if (v >= pk / LEVELS - margin && v <= (pk + 1.0) / LEVELS + margin) k = pk;
		}
	}
	int e = edge_code(cuv, cell_uv, m);
	COLOR = vec4(float(m) * 80.0 + k * 5.0 + float(e), c);
}
