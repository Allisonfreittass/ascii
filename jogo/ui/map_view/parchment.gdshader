// Pergaminho da tela do mapa: manchas de umidade, fibras do papel, grão,
// bordas queimadas e escurecidas, uma dobra vertical e uma horizontal.
shader_type canvas_item;

uniform vec2 px_size = vec2(1920.0, 1080.0);
uniform vec3 light : source_color = vec3(0.89, 0.81, 0.62);
uniform vec3 mid : source_color = vec3(0.8, 0.69, 0.48);
uniform vec3 dark : source_color = vec3(0.42, 0.28, 0.15);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	mat2 r = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 5; i++) {
		s += a * vnoise(p);
		p = r * p * 2.03 + 11.0;
		a *= 0.5;
	}
	return s;
}

void fragment() {
	vec2 p = UV * px_size;
	// manchas grandes e médias
	float stain = fbm(p * 0.0035);
	float blot = smoothstep(0.62, 0.8, fbm(p * 0.009 + 40.0));
	vec3 c = mix(light, mid, smoothstep(0.3, 0.75, stain));
	c = mix(c, mid * 0.92, blot * 0.5);
	// anéis de umidade (bordas mais escuras das manchas)
	float ring = smoothstep(0.02, 0.0, abs(fbm(p * 0.006 + 7.0) - 0.58));
	c = mix(c, mid * 0.95, ring * 0.06);
	// fibras: ruído esticado na horizontal
	float fib = vnoise(vec2(p.x * 0.02, p.y * 0.6)) * vnoise(vec2(p.x * 0.05 + 3.0, p.y * 0.9));
	c *= 1.0 - fib * 0.03;
	// grão
	c *= 0.96 + hash(floor(p)) * 0.05;
	// dobras do papel (meio, na vertical e na horizontal)
	float fold = exp(-abs(p.x - px_size.x * 0.5) * 0.25) + exp(-abs(p.y - px_size.y * 0.5) * 0.25);
	c *= 1.0 - fold * 0.06;
	c = mix(c, c * 1.04, exp(-abs(p.x - px_size.x * 0.5 - 3.0) * 0.4) * 0.6);
	// bordas queimadas: escurece perto da borda, com recorte irregular
	vec2 d2 = min(p, px_size - p);
	float edge = min(d2.x, d2.y) + (fbm(p * 0.02) - 0.5) * 34.0 - 6.0;
	c = mix(dark, c, smoothstep(0.0, 55.0, edge));
	c = mix(vec3(0.12, 0.07, 0.03), c, smoothstep(-6.0, 14.0, edge));
	COLOR = vec4(c, 1.0);
}
