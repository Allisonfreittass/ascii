// Passe de ID: escreve o material (R) e a profundidade linear (G) de cada superfície.
// Usado só pelos "gêmeos" na camada visual 20 (ver ascii_view.gd).
// sway_amount > 0 repete o balanço das copas (foliage.gdshader).
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, ambient_light_disabled;

#include "res://world/ambience/wind.gdshaderinc"

instance uniform int material_id = 2;
instance uniform float sway_amount = 0.0;
uniform float far_dist = 120.0;

void vertex() {
	if (sway_amount > 0.0) {
		vec3 o = NODE_POSITION_WORLD;
		float h = max(VERTEX.y + 1.0, 0.0);
		vec2 w = wind_offset(o.xz, o.x * 0.37 + o.z * 0.21) * sway_amount * h;
		VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(w.x, 0.0, w.y);
	}
}

void fragment() {
	float d = clamp(-VERTEX.z / far_dist, 0.0, 1.0);
	// id / 32: a viewport de ID é float16, então até 24 IDs são exatos
	ALBEDO = vec3(float(material_id) / 32.0, d, 0.0);
}
