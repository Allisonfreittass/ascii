// Céu de pôr do sol "em fogo" (tela de título). Física: no fim da tarde a luz
// atravessa muito ar e perde o azul (Rayleigh); as gotas das nuvens espalham o
// que sobra (Mie, sem preferência de cor) e acendem a base das nuvens em
// laranja e vermelho, enquanto o alto do céu passa a carmim e roxo.
// Desenhado em modo passagem pelo filtro ASCII (o degradê fica inteiro).
// UV.y = 0 no alto, 1 no horizonte.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 c_horizon : source_color = vec3(1.0, 0.86, 0.45);   // amarelo quente
uniform vec3 c_low : source_color = vec3(1.0, 0.5, 0.12);        // laranja
uniform vec3 c_mid : source_color = vec3(0.86, 0.18, 0.08);      // vermelho fogo
uniform vec3 c_high : source_color = vec3(0.45, 0.07, 0.16);     // carmim
uniform vec3 c_top : source_color = vec3(0.16, 0.05, 0.16);      // roxo escuro
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.42, 0.14);   // base acesa
uniform vec3 cloud_dark : source_color = vec3(0.22, 0.07, 0.14); // topo apagado
uniform vec2 sun_uv = vec2(0.62, 0.9);
uniform float sun_r = 0.07;  // em alturas do painel
uniform float aspect = 7.8;   // largura / altura do painel
uniform float drift = 0.004;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0, a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; }
	return v;
}

void fragment() {
	float h = 1.0 - UV.y;   // 0 no horizonte, 1 no alto
	vec3 sky = mix(c_horizon, c_low, smoothstep(0.0, 0.18, h));
	sky = mix(sky, c_mid, smoothstep(0.14, 0.42, h));
	sky = mix(sky, c_high, smoothstep(0.38, 0.72, h));
	sky = mix(sky, c_top, smoothstep(0.7, 1.0, h));
	// brilho em volta do sol
	vec2 d = (UV - sun_uv) * vec2(aspect, 1.0);
	float glow = exp(-length(d) * 4.0);
	sky += vec3(1.0, 0.55, 0.2) * glow * 0.55;
	// nuvens em faixas horizontais, esticadas e à deriva
	vec2 q = vec2(UV.x * aspect * 1.4 + TIME * drift, UV.y * 6.0);
	float n = fbm(q * vec2(0.6, 1.0));
	float band = smoothstep(0.15, 0.55, h) * (1.0 - smoothstep(0.75, 0.98, h));
	float cover = smoothstep(0.48, 0.7, n) * band;
	// base iluminada (lado do horizonte) e topo escuro: compara com a amostra de cima
	float above = fbm((q + vec2(0.0, -0.18)) * vec2(0.6, 1.0));
	float lit = clamp((n - above) * 3.0 + 0.55 - h * 0.5, 0.0, 1.0);
	vec3 cloud = mix(cloud_dark, cloud_lit, lit) * (1.0 + glow * 0.8);
	// borda da nuvem mais clara (o "fogo" das bordas)
	float rim = smoothstep(0.48, 0.53, n) * (1.0 - smoothstep(0.53, 0.6, n)) * band;
	vec3 col = mix(sky, cloud, cover);
	col += vec3(1.0, 0.65, 0.3) * rim * 0.6 * (1.0 - h * 0.6);
	// sol achatado (a refração aperta a borda de baixo), núcleo claro, halo laranja
	vec2 sd = d * vec2(1.0, 1.35);
	float core = 1.0 - smoothstep(sun_r * 0.92, sun_r, length(sd));
	col = mix(col, vec3(1.0, 0.96, 0.82), core);
	ALBEDO = col;
}
