// Mapa pintado revelado pelo que Aren conhece (cartografia.md §11).
// mask (R): 0 desconhecido (papel em branco: transparente, o pergaminho da
// tela aparece), ~0,45 relatado (rascunho a lápis: só os traços da pintura,
// cinza e fracos), 1 percorrido (a pintura inteira). A borda entre eles é
// irregular, com um fio de tinta, como tinta que se espalhou no papel.
shader_type canvas_item;

uniform sampler2D mask : filter_linear;
uniform vec2 px_size = vec2(1024.0, 1024.0);
uniform vec3 ink : source_color = vec3(0.2, 0.13, 0.07);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float lum(vec3 c) { return dot(c, vec3(0.3, 0.59, 0.11)); }

void fragment() {
	vec2 p = UV * px_size;
	float n = vnoise(p * 0.035) * 0.6 + vnoise(p * 0.11) * 0.4;
	float m = texture(mask, UV).r + (n - 0.5) * 0.4;
	vec4 c = texture(TEXTURE, UV);
	// traços: gradiente do brilho da pintura
	vec2 t = TEXTURE_PIXEL_SIZE * 1.5;
	float gx = lum(texture(TEXTURE, UV + vec2(t.x, 0)).rgb) - lum(texture(TEXTURE, UV - vec2(t.x, 0)).rgb);
	float gy = lum(texture(TEXTURE, UV + vec2(0, t.y)).rgb) - lum(texture(TEXTURE, UV - vec2(0, t.y)).rgb);
	float edge = clamp(length(vec2(gx, gy)) * 3.5, 0.0, 1.0);
	float full = smoothstep(0.66, 0.74, m);
	float sketch = smoothstep(0.24, 0.32, m);
	// lápis: grafite cinza nos traços, uma aguada muito leve
	vec4 pencil = vec4(mix(vec3(0.42, 0.38, 0.33), ink, 0.3), edge * 0.7 + 0.06);
	vec4 o = mix(vec4(pencil.rgb, 0.0), pencil, sketch);
	o = mix(o, c, full);
	// fio de tinta na borda do que foi percorrido
	float rim = smoothstep(0.6, 0.66, m) * (1.0 - smoothstep(0.7, 0.78, m));
	o.rgb = mix(o.rgb, ink, rim * 0.55);
	o.a = max(o.a, rim * 0.6);
	// fundo branco que o gerador deixou nos cantos do papel rasgado
	float white = smoothstep(0.9, 0.97, min(c.r, min(c.g, c.b)));
	o.a *= 1.0 - white;
	COLOR = o;
}
