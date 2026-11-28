// Passe de ID: escreve o material (R) e a profundidade linear (G) de cada superfície.
// Usado só pelos "gêmeos" na camada visual 20 (ver ascii_view.gd).
shader_type spatial;
render_mode unshaded, cull_back, fog_disabled, shadows_disabled, ambient_light_disabled;

instance uniform int material_id = 2;
uniform float far_dist = 120.0;

void fragment() {
	float d = clamp(-VERTEX.z / far_dist, 0.0, 1.0);
	// ids espaçados de 16 em 16 para sobreviver à quantização
	ALBEDO = vec3(float(material_id) * 16.0 / 255.0, d, 0.0);
}
