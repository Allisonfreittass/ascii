// Filtro ASCII: transforma a imagem da cena em caracteres, com tratamento por material.
// Ver tecnico/render-ascii.md (§5 escolha do glifo, §6 estabilidade, §7 reflexo).
shader_type canvas_item;

#include "res://render/ascii/ascii_common.gdshaderinc"

uniform sampler2D glyph_atlas : filter_linear, repeat_disable;
uniform sampler2D ramp_lut : filter_nearest, repeat_disable;
uniform sampler2D palette_lut : filter_linear, repeat_disable;
uniform sampler2D state_tex : filter_nearest, repeat_disable;
// raio-x: material dos personagens sem nada na frente (ascii_view.gd)
uniform sampler2D xray_tex : filter_nearest, repeat_disable;
uniform float xray_strength = 0.5;
uniform vec2 atlas_grid = vec2(16.0, 2.0);
uniform vec2 grid = vec2(160.0, 52.0);

// paleta da região
uniform float palette_row = 0.0;
uniform float palette_rows = 2.0;
uniform vec3 background = vec3(0.012, 0.016, 0.03);
// clarão do raio (clima): ilumina a tela inteira por um instante
uniform float flash = 0.0;

// arestas
uniform float edge_min = 0.3;
uniform int glyph_vbar = 19;
uniform int glyph_hbar = 26;
uniform int glyph_slash = 17;
uniform int glyph_bslash = 18;

// personagem: halo escuro e brilho (px de tela)
uniform float halo_px = 5.0;
uniform float glow_px = 14.0;
uniform float glow_strength = 0.22;
// retângulos (uv) em volta dos personagens: halo e brilho só são testados ali
uniform int halo_count = 0;
uniform vec4 halo_boxes[8];
uniform float small_ink = 2.6;
// quanto as massas (pedra, copas, madeira) variam de glifo dentro da mesma face
uniform float texture_amount = 0.2;

// luzes habitadas: célula na tela, um único caractere âmbar com anel vazio
uniform int glyph_star = 7;
uniform int light_count = 0;
uniform vec2 light_cells[8];
uniform float light_depth[8];
uniform vec2 refl_cells[8];
uniform vec3 light_color = vec3(0.95, 0.66, 0.23);

// modo de visão alternativo: 0 normal, 1 terminal verde
uniform float vision_mode : hint_range(0.0, 1.0) = 0.0;
uniform float glitch : hint_range(0.0, 1.0) = 0.0;
// modo de comparação: pontilhado Bayer 4x4 em vez de glifos
// Intensidade do ASCII (M8, pedido do usuário: "só vê que é ASCII se prestar
// atenção"). 1 = só glifos (o visual de antes). Abaixo disso a imagem colorida
// volta como base e o glifo vira textura: clareia onde há tinta, escurece onde
// não há. Ver tecnico/render-ascii.md §14.
uniform float ascii_amount : hint_range(0.0, 1.0) = 0.3;
uniform bool dither_mode = false;
uniform float dither_px = 3.0;

float glyph(int idx, vec2 local) {
	vec2 g = vec2(float(idx % int(atlas_grid.x)), float(idx / int(atlas_grid.x)));
	return texture(glyph_atlas, (g + local) / atlas_grid).r;
}

vec3 palette(float l) {
	return texture(palette_lut, vec2(clamp(l, 0.0, 1.0), (palette_row + 0.5) / palette_rows)).rgb;
}

vec3 grade(vec3 c, int m) {
	return mix(c, palette(lum(c)), mat_col[m].y);
}

vec4 state_fetch(vec2 bc) {
	return texelFetch(state_tex, ivec2(clamp(bc, vec2(0.0), grid - 1.0)), 0);
}

const float BAYER[16] = { 0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0 };

void fragment() {
	vec2 px = UV * screen_px;
	// glitch: desloca faixas horizontais durante a transição
	if (glitch > 0.0) {
		float band = floor(px.y / (cell_px.y * 3.0));
		float h = hash(vec2(band, floor(TIME * 18.0)));
		if (h < glitch * 0.6) px.x += (hash(vec2(band, 7.0)) - 0.5) * 160.0 * glitch;
	}
	vec2 uv = px / screen_px;
	vec2 bc = floor(px / cell_px);           // célula base na tela
	vec2 anchor = cam_cell * vec2(1.0, -1.0); // soma à célula de tela = célula presa ao mundo

	int mp = mat_at(uv);
	vec4 ms = mat_ms[mp];
	int mode = int(ms.x);
	bool is_char = ms.w > 0.5;

	// halo escuro e brilho em volta dos personagens
	vec3 glow = vec3(0.0);
	bool in_halo = false;
	bool near_char = false;
	for (int i = 0; i < 8; i++) {
		if (i >= halo_count) break;
		vec4 b = halo_boxes[i];
		near_char = near_char || (uv.x >= b.x && uv.y >= b.y && uv.x <= b.z && uv.y <= b.w);
	}
	for (int i = 0; i < 8; i++) {
		if (!near_char) break;
		float ang = float(i) * 0.785398;
		vec2 dir = vec2(cos(ang), sin(ang)) / screen_px;
		int m1 = mat_at(uv + dir * halo_px);
		int m2 = mat_at(uv + dir * glow_px);
		if (mat_ms[m1].w > 0.5) { in_halo = true; glow += mat_glow[m1].rgb; }
		if (mat_ms[m2].w > 0.5) glow += mat_glow[m2].rgb * 0.5;
	}
	glow *= glow_strength / 8.0;
	if (is_char) glow *= 0.4;
	else if (in_halo) mode = MODE_VAZIO;

	// raio-x: personagem coberto (árvore, estandarte, muralha) aparece apagado
	// por cima do que o cobre, com o contorno claro
	int mx = clamp(int(round(texture(xray_tex, uv).r * 32.0)), 0, 31);
	bool xray = !is_char && near_char && mat_ms[mx].w > 0.5 && mode != MODE_VAZIO;

	vec3 outc = background;
	float v = 0.0;
	float a = 0.0;

	if (xray) {
		vec2 cs = cell_px * mat_ms[mx].y;
		vec2 cellf = floor(px / cs);
		vec2 cuv = (cellf + 0.5) * cs / screen_px;
		vec2 o = cs / screen_px;
		// contorno: célula na borda da silhueta do raio-x
		bool rim = false;
		vec2 nb[4] = { vec2(o.x, 0.0), vec2(-o.x, 0.0), vec2(0.0, o.y), vec2(0.0, -o.y) };
		for (int k = 0; k < 4; k++)
			rim = rim || mat_ms[clamp(int(round(texture(xray_tex, cuv + nb[k]).r * 32.0)), 0, 31)].w < 0.5;
		v = rim ? 0.9 : 0.45;
		int idx = int(round(texelFetch(ramp_lut, ivec2(int(v * LEVELS), mx), 0).r * 255.0));
		a = clamp(glyph(idx, fract(px / cs)) * small_ink, 0.0, 1.0);
		outc = background + mat_tint[mx].rgb * xray_strength * (rim ? 1.4 : 1.0) * a;
		glow = vec3(0.0);
	} else if (dither_mode && mode != MODE_VAZIO) {
		// comparação com estilo pixelado: blocos de dither_px com limiar Bayer
		vec2 db = floor(px / dither_px);
		vec2 duv = (db + 0.5) * dither_px / screen_px;
		vec3 c = scene_color(duv, mp);
		v = expose(c, mp);
		ivec2 bi = ivec2(mod(db + anchor * cell_px / dither_px, 4.0));
		float thr = (BAYER[bi.y * 4 + bi.x] + 0.5) / 16.0;
		vec3 col = grade(mix(c * mat_col[mp].x, mat_tint[mp].rgb, mat_tint[mp].a), mp);
		a = v > thr ? 1.0 : 0.0;
		outc = background + col * a;
	} else if (mode == MODE_PASSAGEM) {
		// a cena passa direto, só com a paleta: é como a grama de traços aparece
		vec3 c = scene_color(uv, mp) * mat_col[mp].x;
		outc = max(background, grade(c, mp));
		v = expose(c, mp);
		a = smoothstep(0.03, 0.2, lum(c)); // só o traço conta como tinta (visão verde)
	} else if (mode == MODE_GRADE) {
		float sc = ms.y;
		vec2 cs = cell_px * sc;
		vec2 cellf = floor(px / cs);
		vec2 local = fract(px / cs);
		vec2 cell_uv = cs / screen_px;
		vec2 cuv = (cellf + 0.5) * cell_uv;
		vec2 wcell = cellf + anchor / sc;

		// células base e grandes: tudo já foi calculado uma vez por célula no passe
		// de estado (cor média, nível estável da histerese, aresta). Só as células
		// pequenas (personagens) e as de borda entre materiais calculam por pixel.
		vec3 c = vec3(0.0);
		int e = 0;
		v = -1.0;
		if (sc > 0.99 && sc < 1.01) {
			vec4 st = state_fetch(bc);
			if (state_mat(st) == mp) { v = (state_level(st) + 0.5) / LEVELS; c = st.gba; e = state_edge(st); }
		} else if (sc > 1.01) {
			float acc = 0.0, n = 0.0;
			for (int j = 0; j < 4; j++) {
				vec4 st = state_fetch(cellf * 2.0 + vec2(float(j % 2), float(j / 2)));
				if (state_mat(st) == mp) {
					acc += state_level(st); c += st.gba; n += 1.0;
					if (e == 0) e = state_edge(st);
				}
			}
			if (n > 0.0) { v = (floor(acc / n) + 0.5) / LEVELS; c /= n; }
		}
		if (v < 0.0) {
			c = cell_color(cuv, cell_uv, mp);
			v = expose(c, mp);
			e = edge_code(cuv, cell_uv, mp);
		}

		int idx;
		if (e > 0) {
			// o contorno aparece mesmo na sombra: a silhueta é o que dá leitura
			v = max(v, is_char ? 0.95 : edge_min);  // contorno do personagem claro
			idx = e == 1 ? glyph_vbar : (e == 2 ? glyph_hbar : (e == 3 ? glyph_bslash : glyph_slash));
		} else {
			// textura das massas (referências: pedras e copas são "$%&8@" misturados,
			// não uma fileira do mesmo glifo): ruído preso ao mundo, por célula e em
			// manchas; o personagem fica limpo
			float jitter = (hash(wcell) - 0.5) * 0.04; // preso ao mundo, não ao tempo
			if (!is_char) {
				vec2 q = wcell * 0.3;
				vec2 qi = floor(q);
				vec2 qf = fract(q);
				qf = qf * qf * (3.0 - 2.0 * qf);
				float patch = mix(mix(hash(qi), hash(qi + vec2(1.0, 0.0)), qf.x), mix(hash(qi + vec2(0.0, 1.0)), hash(qi + vec2(1.0, 1.0)), qf.x), qf.y);
				jitter = (hash(wcell) - 0.5) * texture_amount + (patch - 0.5) * texture_amount * 0.9;
			}
			int step_i = int(clamp(v + jitter, 0.0, 0.999) * LEVELS);
			idx = int(round(texelFetch(ramp_lut, ivec2(step_i, mp), 0).r * 255.0));
		}

		// cor: a densidade carrega a luz; a cor tinge; a paleta da região unifica
		vec3 col = mix(c * mat_col[mp].x, mat_tint[mp].rgb * (0.35 + v), mat_tint[mp].a);
		col = grade(col, mp);
		if (is_char) col = max(col, mat_tint[mp].rgb * (0.45 + 0.55 * v));
		a = glyph(idx, local);
		// células pequenas: o glifo reduzido perde tinta no filtro linear; compensa
		if (sc < 0.99) a = clamp(a * small_ink, 0.0, 1.0);
		vec3 classic = background + col * a;
		// base suave: a cor da cena no pixel (com a paleta), modulada pelo glifo
		vec3 smooth_c = max(background, grade(scene_color(uv, mp) * mat_col[mp].x, mp));
		vec3 soft = smooth_c * (0.62 + 0.7 * a);
		outc = mix(soft, classic, ascii_amount);
	}

	// luzes habitadas e seus reflexos
	for (int i = 0; i < 8; i++) {
		if (i >= light_count) break;
		vec2 d = bc - light_cells[i];
		if (abs(d.x) <= 1.0 && abs(d.y) <= 1.0) {
			vec2 luv = (light_cells[i] + 0.5) * cell_px / screen_px;
			// oclusão: só desenha se nada na frente da luz
			if (depth_at(luv) + 0.004 >= light_depth[i]) {
				if (d == vec2(0.0)) { outc = background + light_color * 1.2 * glyph(glyph_star, fract(px / cell_px)); a = 1.0; v = 1.0; }
				else { outc = background; a = 0.0; }
				glow = vec3(0.0);
			}
		}
		vec2 r = bc - refl_cells[i];
		if (abs(r.x) <= 1.0 && abs(r.y) <= 1.0) {
			vec2 ruv = (refl_cells[i] + 0.5) * cell_px / screen_px;
			if (mat_col[mat_at(ruv)].z > 0.5) {
				if (r == vec2(0.0)) { outc = background + light_color * 0.8 * glyph(glyph_star, fract(px / cell_px)); a = 1.0; v = 0.8; }
				else { outc = background; a = 0.0; }
			}
		}
	}

	outc += glow;
	outc += flash * vec3(0.7, 0.78, 0.95) * (0.18 + 0.82 * clamp(a, 0.0, 1.0));

	// modo terminal verde
	vec3 green = vec3(0.10, 1.0, 0.30) * (0.15 + 0.85 * v) * clamp(a, 0.0, 1.0) + vec3(0.0, 0.025, 0.0);
	outc = mix(outc, green, vision_mode);
	if (glitch > 0.0) {
		float band = floor(px.y / (cell_px.y * 3.0));
		if (hash(vec2(band, floor(TIME * 12.0) + 3.0)) < glitch * 0.3) outc = outc.brg * 1.4;
	}
	COLOR = vec4(outc, 1.0);
}
