// Lâmina de grama: um traço fino com um ponto na ponta (referencias/personagem-grama.png).
// A malha só codifica a forma (UV = lado, altura; UV2 = canto do ponto); a lâmina é
// montada em espaço de vista com largura em pixels, então fica fina em qualquer zoom.
// O tamanho e a inclinação vêm do eixo Y da instância. Em volta de Aren as lâminas
// se recolhem: é a sombra falsa que limpa a grama.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

// metros por pixel da tela (ascii_view.gd) e centro da área limpa (grass_field.gd)
global uniform float ascii_px_world;
global uniform vec3 ascii_clear_center;

uniform float line_px = 1.1;
uniform float dot_px = 3.0;
uniform float clear_radius = 0.85;
uniform float clear_soft = 0.45;

varying vec3 tint;

void vertex() {
	vec3 base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 up = (MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float k = smoothstep(clear_radius, clear_radius + clear_soft, distance(base.xz, ascii_clear_center.xz));
	vec3 bv = (VIEW_MATRIX * vec4(base, 1.0)).xyz;
	vec3 tv = (VIEW_MATRIX * vec4(base + up * k, 1.0)).xyz;
	vec2 dir = tv.xy - bv.xy;
	float L = length(dir);
	dir = L > 1e-5 ? dir / L : vec2(0.0, 1.0);
	vec2 perp = vec2(-dir.y, dir.x);
	vec3 p;
	if (UV2 == vec2(0.0)) {
		p = mix(bv, tv, UV.y) + vec3(perp * UV.x * line_px * ascii_px_world * 0.5, 0.0);
		tint = INSTANCE_CUSTOM.rgb * mix(0.55, 1.0, UV.y);
	} else {
		p = tv + vec3(UV2 * dot_px * ascii_px_world * 0.5 * k, 0.002);
		tint = INSTANCE_CUSTOM.rgb * 1.25;
	}
	VERTEX = p;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	ALBEDO = tint;
}
