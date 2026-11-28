// Água de rio e lago: ondulação e brilhos que andam com a correnteza, em
// coordenadas de mundo (a câmera em passos não faz a água "nadar").
// No filtro, a ondulação vira variação de ~ - = e os brilhos viram glifos claros,
// como os "pontos brilhantes" das referências. O reflexo planar é somado depois
// pelo filtro (render-ascii.md §7).
shader_type spatial;
render_mode cull_back;

uniform vec3 deep : source_color = vec3(0.02, 0.04, 0.06);
uniform vec3 ripple_color : source_color = vec3(0.07, 0.11, 0.15);
uniform vec3 sparkle_color : source_color = vec3(0.6, 0.75, 0.9);
// correnteza em m/s (rio corre em x; no lago fica perto de zero)
uniform vec2 flow = vec2(0.7, 0.0);
uniform float sparkle_density = 0.06;
// espuma em volta de um ponto (base da cachoeira); raio <= 0 desliga
uniform vec3 foam_center = vec3(0.0, 0.0, 0.0);
uniform float foam_radius = 0.0;

// chuva (weather.gd): anéis de gotas na superfície
global uniform float ascii_rain;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 q = wp.xz - flow * TIME;
	// ondulação: faixas alongadas na direção da correnteza
	float n = vnoise(q * vec2(0.55, 1.7)) * 0.6 + vnoise(q * vec2(1.4, 3.3) + 7.3) * 0.4;
	float ripple = smoothstep(0.55, 0.85, n);
	// brilhos: um ponto pequeno por célula de 0,33 m, piscando devagar
	vec2 g = floor(q * 3.0);
	float h = hash(g);
	float tw = 0.5 + 0.5 * sin(TIME * 2.0 + h * 40.0);
	float dot_ = 1.0 - smoothstep(0.08, 0.16, length(fract(q * 3.0) - 0.5));
	float spark = step(1.0 - sparkle_density, h) * pow(tw, 6.0) * dot_;
	// espuma: anel turbulento na base da cachoeira
	float foam = 0.0;
	if (foam_radius > 0.0) {
		float d = distance(wp.xz, foam_center.xz) / foam_radius;
		float churn = vnoise(wp.xz * 2.5 + vec2(0.0, TIME * 1.5)) * vnoise(wp.xz * 5.0 - TIME * 0.8);
		foam = (1.0 - smoothstep(0.3, 1.0, d)) * smoothstep(0.15, 0.4, churn);
	}
	// anéis de chuva: uma gota por célula de 0,5 m, em tempos sorteados
	float rings = 0.0;
	if (ascii_rain > 0.01) {
		vec2 rc = floor(wp.xz * 2.0);
		float rh = hash(rc + 3.7);
		float t = fract(TIME * (0.9 + rh) + rh * 9.0);
		vec2 rpos = (rc + 0.25 + 0.5 * vec2(hash(rc + 1.3), hash(rc + 5.1))) / 2.0;
		float d = distance(wp.xz, rpos);
		float r = t * 0.22;
		rings = (1.0 - smoothstep(0.0, 0.025, abs(d - r))) * (1.0 - t) * step(1.0 - ascii_rain * 0.8, hash(rc + floor(TIME * (0.9 + rh) + rh * 9.0)));
	}
	ALBEDO = deep + ripple_color * (ripple + ascii_rain * 0.5) + vec3(0.25, 0.3, 0.34) * foam + vec3(0.3, 0.36, 0.42) * rings;
	EMISSION = sparkle_color * spark + vec3(0.18, 0.22, 0.26) * foam;
	ROUGHNESS = 0.25;
	SPECULAR = 0.3;
}
