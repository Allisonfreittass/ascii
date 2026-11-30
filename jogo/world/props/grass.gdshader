// Lâmina de grama: um traço fino com um ponto na ponta (referencias/personagem-grama.png).
// A malha só codifica a forma (UV = lado, altura; UV2 = canto do ponto); a lâmina é
// montada em espaço de vista com largura em pixels, então fica fina em qualquer zoom.
// O tamanho e a inclinação vêm do eixo Y da instância. Em volta de Aren as lâminas
// se recolhem: é a sombra falsa que limpa a grama. O vento (wind.gdshaderinc) inclina
// a ponta; INSTANCE_CUSTOM.a escala o ponto (flores têm ponto maior).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://world/ambience/wind.gdshaderinc"

// metros por pixel da tela (ascii_view.gd) e centro da área limpa (grass_field.gd)
global uniform float ascii_px_world;
global uniform vec3 ascii_clear_center;
// mapa de pisoteio (grass_field.gd): R = quanto deitou, GB = direção
global uniform sampler2D ascii_trail : filter_linear, repeat_disable;
global uniform vec4 ascii_trail_rect;
// chuva (weather.gd): grama molhada fica mais escura
global uniform float ascii_rain;
// dia (sky_cycle.gd): 0 à noite, 1 ao meio-dia
global uniform float ascii_daylight;
// árvores (x, z, raio, altura) e sombra (direção por metro de altura, força)
global uniform sampler2D ascii_trees : filter_nearest;
global uniform int ascii_tree_count;
global uniform vec4 ascii_shadow;

// Sombra das copas sobre a grama: elipses suaves deslocadas pela direção da
// luz, balançando com o vento como as copas (foliage.gdshader).
float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float cloud_shadow(vec2 p) {
	vec2 q = p * 0.045 + TIME * vec2(0.018, 0.007);
	float n = vnoise(q) * 0.65 + vnoise(q * 2.3 + 7.1) * 0.35;
	return smoothstep(0.48, 0.72, n);
}

float canopy_shadow(vec2 p) {
	float sh = 0.0;
	for (int i = 0; i < 64; i++) {
		if (i >= ascii_tree_count) break;
		vec4 t = texelFetch(ascii_trees, ivec2(i, 0), 0);
		vec2 c = t.xy + ascii_shadow.xy * t.w * 0.75;
		c += wind_offset(t.xy, t.x * 0.37 + t.y * 0.21) * t.w * 0.18;
		vec2 dd = (p - c) / vec2(t.z * 1.15, t.z * 0.95);
		float d = length(dd);
		// borda irregular, como folhas
		float edge = 0.12 * sin(atan(dd.y, dd.x) * 7.0 + t.x) + 0.06 * sin(atan(dd.y, dd.x) * 13.0);
		sh = max(sh, 1.0 - smoothstep(0.55 + edge, 1.05 + edge, d));
	}
	return sh * ascii_shadow.z;
}

uniform float line_px = 1.3;
uniform float dot_px = 3.0;
uniform float clear_radius = 0.3;
uniform float clear_soft = 0.25;
// sombra falsa nas lâminas: escurece em volta de Aren
uniform float shadow_radius = 1.1;
uniform float shadow_strength = 0.8;

varying vec3 tint;

void vertex() {
	vec3 base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 up = (MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float k = smoothstep(clear_radius, clear_radius + clear_soft, distance(base.xz, ascii_clear_center.xz));
	// só abre a grama no mesmo nível de Aren (não a do alto do penhasco acima dele)
	float dy = abs(base.y - (ascii_clear_center.y - 0.9));
	k = max(k, step(1.0, dy));
	// vento: a ponta deita na direção do vento, mantendo mais ou menos o comprimento
	float len = length(up);
	float phase = fract(sin(dot(base.xz, vec2(12.9898, 78.233))) * 43758.5453) * 6.2831;
	vec2 w = wind_offset(base.xz, phase) * len;
	vec3 tip = up + vec3(w.x, -0.35 * length(w), w.y);
	tip = normalize(tip) * len;
	// pisoteio: a lâmina deita na direção gravada e se levanta aos poucos
	vec2 tuv = (base.xz - ascii_trail_rect.xy) / ascii_trail_rect.zw;
	vec4 tr = texture(ascii_trail, tuv);
	float flat_k = smoothstep(0.0, 0.7, tr.r);
	vec2 tdir = tr.gb * 2.0 - 1.0;
	vec3 lying = normalize(vec3(tdir.x, 0.12, tdir.y)) * len * 0.85;
	tip = mix(tip, lying, flat_k);
	// queimada (A do mapa): lâmina curta, torta e carbonizada, com brasa na ponta
	float burn = smoothstep(0.1, 0.6, tr.a);
	tip *= 1.0 - 0.6 * burn;
	tip.xz += vec2(sin(phase * 3.0), cos(phase * 2.0)) * 0.08 * burn;
	vec3 bv = (VIEW_MATRIX * vec4(base, 1.0)).xyz;
	vec3 tv = (VIEW_MATRIX * vec4(base + tip * k, 1.0)).xyz;
	vec2 dir = tv.xy - bv.xy;
	float L = length(dir);
	dir = L > 1e-5 ? dir / L : vec2(0.0, 1.0);
	vec2 perp = vec2(-dir.y, dir.x);
	vec3 p;
	if (UV2 == vec2(0.0)) {
		p = mix(bv, tv, UV.y) + vec3(perp * UV.x * line_px * ascii_px_world * 0.5, 0.0);
		// lâmina com orvalho/flor (a > 0): o caule é verde; só o ponto tem a cor dela
		vec3 stem = INSTANCE_CUSTOM.a > 0.0 ? vec3(0.03, 0.16, 0.06) * (0.8 + 0.4 * fract(phase)) : INSTANCE_CUSTOM.rgb;
		// a base da lâmina é mais escura (profundidade); de dia, menos
		tint = stem * mix(mix(0.38, 0.62, ascii_daylight), 1.05, UV.y);
	} else {
		p = tv + vec3(UV2 * dot_px * INSTANCE_CUSTOM.a * ascii_px_world * 0.5 * k, 0.002);
		tint = INSTANCE_CUSTOM.rgb * 1.25;
	}
	vec3 charcoal = vec3(0.07, 0.055, 0.045);
	tint = mix(tint, charcoal, burn);
	if (UV2 != vec2(0.0)) {
		// brasas: algumas pontas ainda acesas logo depois do raio; a chuva apaga
		float lit = smoothstep(0.55, 0.95, tr.a) * step(0.55, fract(phase * 7.13)) * (1.0 - 0.75 * ascii_rain);
		float flick = 0.6 + 0.4 * sin(TIME * 9.0 + phase * 5.0);
		tint = mix(tint, vec3(1.0, 0.42, 0.1) * 1.6 * flick, lit);
	}
	tint *= 1.0 - 0.18 * ascii_rain;
	// de dia a grama acende (verde vivo); de noite fica como está
	tint *= mix(0.92, 1.45, ascii_daylight);
	// sombras de nuvem: manchas grandes e suaves correndo com o vento
	// (referência "fake shadows": o campo nunca fica de uma cor só)
	tint *= 1.0 - 0.5 * cloud_shadow(base.xz);
	// a rajada clareia a grama (as lâminas deitam e mostram o lado de cima,
	// mais claro): faixas claras atravessando o campo (ref-vegetacao-3.jpg)
	tint *= 1.0 + 0.3 * wind_gust(base.xz) * UV.y;
	tint *= 1.0 - canopy_shadow(base.xz) * 0.85;
	// gotas na ponta das lâminas: pontos azuis piscando com a chuva
	if (UV2 != vec2(0.0) && ascii_rain > 0.01) {
		float gl = step(1.0 - 0.06 * ascii_rain, fract(sin(dot(base.xz + floor(TIME * 2.5 + phase), vec2(41.3, 17.9))) * 9731.7));
		tint = mix(tint, vec3(0.55, 0.75, 1.0) * 1.7, gl);
	}
	// grama amassada fica mais escura; a sombra falsa escurece em volta de Aren
	float dc = distance(base.xz, ascii_clear_center.xz + vec2(0.0, 0.12));
	float shade = 1.0 - shadow_strength * (1.0 - smoothstep(0.25, shadow_radius, dc)) * (1.0 - step(1.0, dy));
	tint *= shade * (1.0 - 0.5 * flat_k);
	VERTEX = p;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	ALBEDO = tint;
}
