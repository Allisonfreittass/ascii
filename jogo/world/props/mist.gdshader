// Névoa e nuvens (referências: producao/referencias/ref-1/2.webp, video-contato.jpg):
// um plano com ruído suave que anda devagar com o vento. Usado em dois papéis:
//   nuvens altas que só a câmera do reflexo vê (a água mostra nuvens passando
//   pela lua) e névoa baixa sobre a água (bancos brancos, translúcidos).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

uniform vec3 color : source_color = vec3(0.78, 0.82, 0.88);
uniform float density = 0.55;      // opacidade máxima
uniform float scale = 0.05;        // tamanho das manchas (1/m)
uniform vec2 speed = vec2(0.02, 0.006);
uniform float threshold = 0.45;    // abaixo disso é céu limpo
uniform float softness = 0.3;
uniform float edge_fade = 0.15;    // some perto da borda do plano (UV)

varying vec3 wpos;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		s += vnoise(p) * a;
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return s;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = wpos.xz * scale + TIME * speed;
	float n = fbm(q);
	float m = smoothstep(threshold, threshold + softness, n);
	vec2 e = min(UV, 1.0 - UV);
	m *= smoothstep(0.0, edge_fade, min(e.x, e.y));
	ALBEDO = color * (0.75 + 0.35 * n);
	ALPHA = m * density;
}
