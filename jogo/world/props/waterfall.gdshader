// Cachoeira: riscos finos caindo sobre um fundo escuro, mais densos e claros
// embaixo, onde a água bate (referencias/cachoeira-*.png). Desenhada pelo filtro
// em modo "passagem", como a grama: os riscos aparecem como geometria, não glifos.
// UV.x atravessa a queda; UV.y desce.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 back : source_color = vec3(0.04, 0.07, 0.11);
uniform vec3 streak : source_color = vec3(0.72, 0.84, 0.96);
uniform float columns = 70.0;
uniform float height_m = 6.6;
uniform float speed = 4.5;

float hash(float x) { return fract(sin(x * 91.3458) * 47453.5453); }

void fragment() {
	float cx = floor(UV.x * columns);
	float h = hash(cx);
	float h2 = hash(cx + 17.0);
	// cada coluna cai com velocidade e comprimento de risco próprios (acelera ao cair)
	float y = UV.y * height_m;
	float fall = y * (0.8 + 0.4 * UV.y);
	float phase = fract((fall - TIME * speed * (0.8 + 0.5 * h)) / (0.9 + 1.2 * h2) + h * 7.0);
	float len = mix(0.25, 0.6, UV.y);
	float line = step(phase, len) * step(fract(UV.x * columns), 0.42);
	// borda irregular da queda e respingo mais claro embaixo
	float edge = smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.92, UV.x);
	float bright = mix(0.45, 1.0, UV.y) * (0.6 + 0.4 * h2);
	vec3 c = back * (1.0 + UV.y) + streak * line * bright;
	c += streak * 0.35 * smoothstep(0.82, 1.0, UV.y) * (0.5 + 0.5 * sin(TIME * 9.0 + cx));
	ALBEDO = c * edge;
}
