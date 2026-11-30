// Copa de árvore que balança com o vento. O balanço cresce com a altura local
// (a base da copa fica quase parada). Usado também pelo passe de ID (id_pass),
// com a mesma conta, para o gêmeo balançar junto.
// Textura de folhas (referências: a árvore vermelha do vídeo, as moitas verdes da
// cachoeira): duas cores misturadas por ruído preso ao mundo, mais clara em cima,
// com um brilho fraco para a cor não sumir à noite. `albedo2` vazio (preto) usa
// uma versão mais clara de `albedo`.
shader_type spatial;

#include "res://world/ambience/wind.gdshaderinc"

uniform vec3 albedo : source_color = vec3(0.12, 0.2, 0.15);
uniform vec3 albedo2 : source_color = vec3(0.0);
uniform float sway = 0.35;
uniform float leaf_scale = 2.6;
uniform float night_glow = 0.12;

varying vec3 wpos;
varying vec3 wnrm;

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec3 o = NODE_POSITION_WORLD;
	float h = max(VERTEX.y + 1.0, 0.0);
	vec2 w = wind_offset(o.xz, o.x * 0.37 + o.z * 0.21) * sway * h;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(w.x, 0.0, w.y);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 c2 = dot(albedo2, vec3(1.0)) > 0.001 ? albedo2 : albedo * 1.6;
	// folhas: manchas pequenas e médias, presas ao mundo
	vec2 q = wpos.xz * leaf_scale + wpos.y * vec2(0.7, -0.5) * leaf_scale;
	float n = vn(q) * 0.6 + vn(q * 2.7 + 3.1) * 0.4;
	float top = smoothstep(-0.2, 0.9, wnrm.y);
	vec3 col = mix(albedo, c2, smoothstep(0.35, 0.75, n) * (0.55 + 0.45 * top));
	ALBEDO = col;
	EMISSION = col * night_glow;
	ROUGHNESS = 0.95;
}
