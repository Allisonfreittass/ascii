// Código comum ao filtro (ascii_screen) e ao passe de histerese (ascii_state).
// Ver tecnico/render-ascii.md.

uniform sampler2D world_tex : filter_linear, repeat_disable;
uniform sampler2D id_tex : filter_nearest, repeat_disable;
uniform sampler2D refl_tex : filter_linear, repeat_disable;
uniform float refl_strength = 0.45;
// ondulação horizontal do reflexo, em pixels
uniform float refl_wobble = 3.0;
// metros de altura do plano refletor → uv (ascii_view.gd); mat_col.w = altura - rio
uniform float refl_k = 0.186;
// posição da câmera em células (inteira): ancora ruído e ondulação no mundo (§6.3)
uniform vec2 cam_cell = vec2(0.0);

uniform vec2 screen_px = vec2(1280.0, 720.0);
uniform vec2 cell_px = vec2(8.0, 14.0);

// Um vec4 por ID de material (ver materials.tres / ascii_view.gd):
// mat_ms   = (modo 0 grade|1 passagem|2 vazio, escala da célula, arestas, halo)
// mat_expo = (preto, branco, gamma, valor mínimo)
// mat_tint = (cor do material, força)
// mat_col  = (ganho, força da paleta, reflexivo, -)
// mat_glow = (cor do brilho, água parada 0..1)
uniform vec4 mat_ms[32];
uniform vec4 mat_expo[32];
uniform vec4 mat_tint[32];
uniform vec4 mat_col[32];
uniform vec4 mat_glow[32];

const int MODE_GRADE = 0;
const int MAT_METAL = 8;
const int MODE_PASSAGEM = 1;
const int MODE_VAZIO = 2;
const float LEVELS = 16.0;

int mat_at(vec2 uv) { return clamp(int(round(texture(id_tex, uv).r * 32.0)), 0, 31); }
float depth_at(vec2 uv) { return texture(id_tex, uv).g; }
float lum(vec3 c) { return dot(c, vec3(0.30, 0.55, 0.15)); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

// Cor da cena num ponto; materiais reflexivos somam o reflexo planar.
// A câmera do reflexo é espelhada no plano da água: mesma linha, coluna invertida.
vec3 scene_color(vec2 uv, int m) {
	vec3 c = texture(world_tex, uv).rgb;
	if (mat_col[m].z > 0.5) {
		// ondulação do reflexo, presa à linha do mundo (cam_cell) e não à tela
		float wy = uv.y * screen_px.y / cell_px.y - cam_cell.y;
		// água parada (mat_glow.w): sem ondulação e reflexo mais forte (espelho)
		float still = mat_glow[m].w;
		vec2 ruv = vec2(1.0 - uv.x + sin(wy * 0.9 + TIME * 1.6) * refl_wobble * (1.0 - still) / screen_px.x, uv.y + mat_col[m].w * refl_k);
		c += texture(refl_tex, ruv).rgb * mix(refl_strength, 1.1, still);
	}
	return c;
}

// Cor média da célula, só com as amostras do próprio material:
// a borda de um objeto não "vaza" a cor do vizinho para dentro da célula.
vec3 cell_color(vec2 cuv, vec2 cell_uv, int m) {
	vec2 o = cell_uv * 0.25;
	vec3 acc = vec3(0.0);
	float n = 0.0;
	vec2 offs[5] = { vec2(0.0), vec2(-o.x, -o.y), vec2(o.x, -o.y), vec2(-o.x, o.y), vec2(o.x, o.y) };
	for (int i = 0; i < 5; i++) {
		vec2 uv = cuv + offs[i];
		if (mat_at(uv) == m) {
			acc += scene_color(uv, m);
			n += 1.0;
		}
	}
	return n > 0.0 ? acc / n : scene_color(cuv, m);
}

// Exposição por material: pontos de preto/branco, curva e valor mínimo
// (a curva e o "lift" vêm da técnica da ascii-magic-art).
float expose(vec3 c, int m) {
	vec4 e = mat_expo[m];
	float v = clamp((lum(c) - e.x) / max(e.y - e.x, 1e-4), 0.0, 1.0);
	v = pow(v, max(e.z, 1e-3));
	return e.w + (1.0 - e.w) * v;
}

uniform float edge_depth = 0.012;

// Aresta da célula: 0 nenhuma, 1 |, 2 _, 3 \, 4 /. Quebra de profundidade pela
// segunda derivada (plano inclinado não vira aresta) ou troca de material.
int edge_code(vec2 cuv, vec2 cell_uv, int m) {
	if (mat_ms[m].z < 0.5) return 0;
	// personagens: só o contorno da silhueta (vizinho que não é personagem).
	// Arestas internas (placa x sobreveste) viravam ruído em células de 4 px.
	if (mat_ms[m].w > 0.5) {
		// a espada (metal) tem contorno contra qualquer outro material, inclusive
		// o próprio corpo: senão some quando passa na frente dele (defesa, golpes)
		bool own = m == MAT_METAL;
		int nr = mat_at(cuv + vec2(cell_uv.x, 0.0)), nl = mat_at(cuv - vec2(cell_uv.x, 0.0));
		int nd = mat_at(cuv + vec2(0.0, cell_uv.y)), nu = mat_at(cuv - vec2(0.0, cell_uv.y));
		float r = (own ? nr != m : mat_ms[nr].w < 0.5) ? 1.0 : 0.0;
		float l = (own ? nl != m : mat_ms[nl].w < 0.5) ? 1.0 : 0.0;
		float d = (own ? nd != m : mat_ms[nd].w < 0.5) ? 1.0 : 0.0;
		float u = (own ? nu != m : mat_ms[nu].w < 0.5) ? 1.0 : 0.0;
		if (r + l + d + u < 0.5) return 0;
		float gx = r - l, gy = d - u;
		if (abs(gx) < 0.5 && abs(gy) < 0.5) return (r + l > d + u) ? 1 : 2;
		float ang = mod(degrees(atan(gy, gx)) + 180.0, 180.0);
		if (ang < 22.5 || ang > 157.5) return 1;
		if (ang > 67.5 && ang < 112.5) return 2;
		return ang < 67.5 ? 3 : 4;
	}
	float dC = depth_at(cuv);
	float dR = depth_at(cuv + vec2(cell_uv.x, 0.0)), dL = depth_at(cuv - vec2(cell_uv.x, 0.0));
	float dU = depth_at(cuv - vec2(0.0, cell_uv.y)), dD = depth_at(cuv + vec2(0.0, cell_uv.y));
	float lap = abs(dR + dL - 2.0 * dC) + abs(dU + dD - 2.0 * dC);
	bool mat_edge = mat_at(cuv + vec2(cell_uv.x, 0.0)) != m || mat_at(cuv + vec2(0.0, cell_uv.y)) != m;
	if (!(lap > edge_depth || mat_edge)) return 0;
	float ang = mod(degrees(atan(dD - dU, dR - dL)) + 180.0, 180.0);
	if (ang < 22.5 || ang > 157.5) return 1;
	if (ang > 67.5 && ang < 112.5) return 2;
	return ang < 67.5 ? 3 : 4;
}

// Estado por célula (ascii_state): R = material*80 + nível*5 + aresta, GBA = cor média.
// Inteiros são exatos em float16 até 2048 (23*80 + 15*5 + 4 = 1919).
// Materiais 25..31 (M8: penhasco) usam o lado negativo: -(1 + (m-25)*80 + ...),
// para que tudo continue exato em float16 (|valor| <= 2048).
const int MAT_SPLIT = 25;
float state_v(vec4 s) { return s.r < -0.5 ? -s.r - 1.0 : s.r; }
float state_rest(vec4 s) { float v = state_v(s); return v - floor((v + 0.5) / 80.0) * 80.0; }
int state_mat(vec4 s) { return (s.r < -0.5 ? MAT_SPLIT : 0) + int(floor((state_v(s) + 0.5) / 80.0)); }
float state_level(vec4 s) { return floor((state_rest(s) + 0.5) / 5.0); }
int state_edge(vec4 s) { float r = state_rest(s); return int(round(r - floor((r + 0.5) / 5.0) * 5.0)); }
float state_encode(int m, float k, int e) {
	if (m >= MAT_SPLIT) return -(1.0 + float(m - MAT_SPLIT) * 80.0 + k * 5.0 + float(e));
	return float(m) * 80.0 + k * 5.0 + float(e);
}
