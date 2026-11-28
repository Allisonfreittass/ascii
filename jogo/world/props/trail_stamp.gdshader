// Mapa de pisoteio da grama (um texel ≈ 15 cm do campo). Ping-pong: lê o
// quadro anterior, apaga devagar (a grama se levanta) e carimba o ator.
// R = quanto está deitada (0..1); GB = direção para onde deitou (xz, 0..1);
// A = queimada (raio): 1 recém-queimada, volta a crescer devagar.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D prev : filter_linear, repeat_disable;
uniform vec4 rect = vec4(-40.0, 7.6, 80.0, 28.0);   // x, z, largura, profundidade
// retângulo do quadro anterior (a janela anda com Aren; lê o rastro pela posição no mundo)
uniform vec4 prev_rect = vec4(-40.0, 7.6, 80.0, 28.0);
uniform vec2 actor = vec2(0.0, -1000.0);             // xz do ator
uniform vec2 actor_vel = vec2(0.0);
uniform float radius = 0.55;
uniform float recover = 0.998;  // fator por quadro, calculado pela meia-vida em grass_field.gd
uniform float burn_recover = 0.9999;
// carimbo de queimada neste quadro (raio); raio <= 0 = nada
uniform vec2 burn_center = vec2(0.0, -1000.0);
uniform float burn_radius = 0.0;

void fragment() {
	vec2 w = rect.xy + UV * rect.zw;
	vec2 puv = (w - prev_rect.xy) / prev_rect.zw;
	vec4 p = (puv.x < 0.0 || puv.y < 0.0 || puv.x > 1.0 || puv.y > 1.0) ? vec4(0.0) : texture(prev, puv);
	float s = p.r * recover;
	vec2 dir = p.gb * 2.0 - 1.0;
	vec2 d = w - actor;
	float k = 1.0 - smoothstep(radius * 0.55, radius, length(d));
	if (k > 0.02) {
		// deita para fora do pé e para a frente do passo
		vec2 out_dir = length(d) > 1e-3 ? normalize(d) : vec2(0.0, 1.0);
		float sp = length(actor_vel);
		vec2 push = sp > 0.3 ? normalize(out_dir * 0.6 + actor_vel / sp) : out_dir;
		if (k >= s) dir = push;
		s = max(s, k);
	}
	float b = p.a * burn_recover;
	if (burn_radius > 0.0) {
		// borda irregular: o fogo não queima um círculo perfeito
		vec2 bd = w - burn_center;
		float ang = atan(bd.y, bd.x);
		float rr = burn_radius * (0.8 + 0.2 * sin(ang * 5.0 + burn_center.x) + 0.1 * sin(ang * 11.0));
		b = max(b, 1.0 - smoothstep(rr * 0.5, rr, length(bd)));
	}
	COLOR = vec4(s, dir * 0.5 + 0.5, b);
}
