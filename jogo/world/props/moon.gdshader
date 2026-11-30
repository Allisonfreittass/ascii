// A lua: disco claro com mares escuros e crateras (ruído na esfera), um pouco
// mais escura na borda. É o que aparece refletido na água.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

uniform vec3 base : source_color = vec3(0.86, 0.9, 0.98);
uniform vec3 mare : source_color = vec3(0.42, 0.46, 0.55);

varying vec3 lpos;
varying vec3 vnrm;

float h31(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float vn3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1, 0, 0)), f.x), mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), f.x), mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	lpos = VERTEX;
	vnrm = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 p = normalize(lpos);
	float m = vn3(p * 2.2) * 0.6 + vn3(p * 5.0 + 3.0) * 0.4;      // mares
	float c = vn3(p * 11.0 + 7.0);                                // crateras pequenas
	vec3 col = mix(base, mare, smoothstep(0.48, 0.68, m));
	col *= 0.82 + 0.25 * smoothstep(0.3, 0.8, c);
	col *= 0.7 + 0.3 * clamp(vnrm.z, 0.0, 1.0);                   // borda mais escura
	ALBEDO = col;
}
