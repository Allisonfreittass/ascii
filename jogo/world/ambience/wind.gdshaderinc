// Vento compartilhado por grama, copas e passe de ID (o gêmeo precisa balançar
// igual ao original, senão o material de borda "descola").
// ascii_wind = (direção x, direção z, força base, força das rajadas), escrito por wind.gd.
// Tudo em coordenadas de mundo, para o vento não andar junto com a câmera.
// Os períodos dividem 3600 s, onde TIME volta a zero.
global uniform vec4 ascii_wind;

const float WIND_GUST_SPEED = 5.0;   // m/s das faixas de rajada
const float WIND_GUST_SPACING = 0.36; // rad/m (faixas a ~17 m)

// rajada: faixas largas que atravessam o campo na direção do vento (0..1)
float wind_gust(vec2 p) {
	vec2 d = normalize(ascii_wind.xy);
	float s = dot(p, d) * WIND_GUST_SPACING - TIME * WIND_GUST_SPEED * WIND_GUST_SPACING;
	float g = 0.5 + 0.5 * sin(s) * cos(s * 0.37 + 1.3);
	return g * g * g;
}

// deslocamento horizontal (xz) num ponto do mundo; phase quebra a sincronia
vec2 wind_offset(vec2 p, float phase) {
	vec2 d = normalize(ascii_wind.xy);
	float flutter = sin(TIME * 2.4 + phase) * 0.35 + sin(TIME * 3.6 + phase * 1.7) * 0.15;
	float w = ascii_wind.z * (0.65 + flutter) + ascii_wind.w * wind_gust(p);
	return d * w;
}
