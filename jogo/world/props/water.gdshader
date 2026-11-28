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

// canal do rio (M8): z do centro e meia-largura; a correnteza é mais rápida no
// meio e lenta nas margens. channel.y <= 0 desliga (lagos e lagoa).
uniform vec2 channel = vec2(0.0, 0.0);
// faixa rasa junto às margens (metros): água mais clara, onde dá pé
uniform float shallow_width = 0.0;
uniform vec3 shallow_color : source_color = vec3(0.1, 0.14, 0.13);
// obstáculos na correnteza (x, z, raio): esteira de espuma rio abaixo
uniform vec4 obstacles[8];
uniform int obstacle_count = 0;

// chuva (weather.gd): anéis de gotas na superfície
global uniform float ascii_rain;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

// padrão da correnteza num ponto já deslocado
float current_pattern(vec2 q) {
	float n = vnoise(q * vec2(0.55, 1.7)) * 0.6 + vnoise(q * vec2(1.4, 3.3) + 7.3) * 0.4;
	// linhas de correnteza: faixas finas e compridas no sentido do fluxo
	float lines = smoothstep(0.82, 0.97, vnoise(q * vec2(0.18, 4.2) + 3.1));
	return clamp(smoothstep(0.55, 0.85, n) + lines * 0.9, 0.0, 1.3);
}

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// velocidade local: perfil do canal (rápido no meio, devagar na beira)
	float across = channel.y > 0.0 ? clamp(abs(wp.z - channel.x) / channel.y, 0.0, 1.0) : 0.0;
	vec2 vel = flow * (channel.y > 0.0 ? mix(1.6, 0.25, across * across) : 1.0);
	// flow map: duas camadas defasadas meio ciclo, misturadas em triângulo,
	// para a velocidade variar sem o desenho esticar com o tempo
	float cyc = 2.5;
	float p0 = fract(TIME / cyc);
	float p1 = fract(TIME / cyc + 0.5);
	float wgt = abs(1.0 - 2.0 * p0);
	vec2 q0 = wp.xz - vel * p0 * cyc;
	vec2 q1 = wp.xz - vel * p1 * cyc + vec2(5.3, 2.1);
	float ripple = mix(current_pattern(q0), current_pattern(q1), 1.0 - wgt);
	vec2 q = wp.xz - flow * TIME;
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
	// esteiras atrás dos obstáculos (rio abaixo = sentido do flow)
	vec2 fdir = length(flow) > 0.01 ? normalize(flow) : vec2(1.0, 0.0);
	for (int i = 0; i < obstacle_count; i++) {
		vec2 rel = wp.xz - obstacles[i].xy;
		float along = dot(rel, fdir);
		float side = abs(dot(rel, vec2(-fdir.y, fdir.x)));
		float w = obstacles[i].z * (1.0 + along * 0.12);
		if (along > -obstacles[i].z * 0.6 && along < 14.0 && side < w) {
			float churn = vnoise(vec2(along * 1.6 - TIME * length(flow) * 2.2, side * 3.0 + float(i) * 7.0));
			foam = max(foam, (1.0 - smoothstep(0.0, 14.0, along)) * (1.0 - smoothstep(w * 0.4, w, side)) * smoothstep(0.45, 0.75, churn));
		}
	}
	// faixa rasa: água mais clara junto à margem, com uma linha onde fica fundo
	float shallow = 0.0;
	float drop = 0.0;
	if (shallow_width > 0.0 && channel.y > 0.0) {
		float from_bank = channel.y - abs(wp.z - channel.x);
		shallow = 1.0 - smoothstep(shallow_width * 0.7, shallow_width, from_bank);
		drop = 1.0 - smoothstep(0.0, 0.18, abs(from_bank - shallow_width));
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
	ALBEDO = mix(deep, shallow_color, shallow) + ripple_color * (ripple + ascii_rain * 0.5) + vec3(0.25, 0.3, 0.34) * foam + vec3(0.3, 0.36, 0.42) * rings
		- vec3(0.03) * drop;
	EMISSION = sparkle_color * spark + vec3(0.18, 0.22, 0.26) * foam;
	ROUGHNESS = 0.25;
	SPECULAR = 0.3;
}
