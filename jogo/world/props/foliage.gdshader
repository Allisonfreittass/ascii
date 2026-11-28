// Copa de árvore que balança com o vento. O balanço cresce com a altura local
// (a base da copa fica quase parada). Usado também pelo passe de ID (id_pass),
// com a mesma conta, para o gêmeo balançar junto.
shader_type spatial;

#include "res://world/ambience/wind.gdshaderinc"

uniform vec3 albedo : source_color = vec3(0.12, 0.2, 0.15);
uniform float sway = 0.35;

void vertex() {
	vec3 o = NODE_POSITION_WORLD;
	float h = max(VERTEX.y + 1.0, 0.0);
	vec2 w = wind_offset(o.xz, o.x * 0.37 + o.z * 0.21) * sway * h;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(w.x, 0.0, w.y);
}

void fragment() {
	ALBEDO = albedo;
	ROUGHNESS = 0.95;
}
