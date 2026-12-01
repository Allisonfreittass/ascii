## Gerador do terreno contínuo (mundo em chunks, tecnico/arquitetura.md §8).
## 2ª etapa: a estrada é a Estrada das Cinzas (roteiro, Cap. 2: campos
## abandonados, postos destruídos, cemitérios improvisados, ruínas, minas
## inundadas) e termina nas muralhas novas de Lúmen (Cap. 3), em x = LUMEN_X.
## Ao norte, uma serra fecha o vale; ao sul, a garganta do rio.
## Funções puras e determinísticas: a mesma posição dá sempre o mesmo chão, em
## qualquer thread. Por enquanto cobre o que vem depois da Ponte de Arken, a
## leste da margem norte (x >= 40, z <= -8): a estrada para Lúmen segue entre
## morros, para leste e para o norte, sem fim.
##
## As bordas são relevo, não parede: ao sul a encosta da garganta do rio sobe
## (o rio corre por baixo dela); a oeste, ao norte da passagem, a serra da
## Ponte de Arken continua.
extends RefCounted

const CHUNK := 32.0
## Canto do domínio: chunk (i, k) cobre x em [X0 + 32i, +32] e z em [Z0 - 32k - 32, Z0 - 32k].
const X0 := 40.0
const Z0 := -7.0
## Chão sob a grama (sRGB nos vértices, como o dos Campos).
const GROUND := Color(0.03, 0.075, 0.06)
const ROCK := Color(0.56, 0.51, 0.44)
const ROAD := Color(0.36, 0.29, 0.2)
const ASH := Color(0.13, 0.125, 0.12)
## As muralhas de Lúmen cruzam o vale aqui; a cidade fica do outro lado.
const LUMEN_X := 300.0
## Porto Velho (Cap. 4): depois do morro a leste de Lúmen, junto à foz do rio.
const PORTO_X0 := 410.0
const PORTO_X1 := 490.0
## A barricada fecha a passagem costeira; depois dela, a passagem alagada.
const BARRICADE_X := 486.0
const PORTO_ROAD_Z := -15.0
## Catedral de Halven (Cap. 5): nave ao norte de Porto Velho, numa baixada
## alagada (o chão fica abaixo da água; anda-se com água na canela).
const HALVEN := Rect2(441.0, -86.0, 18.0, 32.0)
const HALVEN_FLOOR := -1.0
## Costa de Salmar (Cap. 6): ao norte da serra, por uma passagem logo ao
## norte de Halven. Campo baixo, o promontório do farol, a praia e o mar.
const PASS_X := 468.0
const FAROL := Vector2(500.0, -158.0)
const SEA_Z := -166.0
## A costa continua a oeste da vila até aqui (Cap. 7: a estrada antiga); além
## disso, a serra desce até o mar.
const COAST_X0 := 372.0
## Cap. 7: a estrada antiga da costa (parecida com a do prólogo), da vila para
## oeste, e o trecho onde a figura aparece.
const OLD_ROAD_X0 := 378.0
const OLD_ROAD_X1 := 436.0
const ANTIGA := Vector2(392.0, -142.0)
## Fim do vale ao norte (a serra sobe a partir daqui).
const NORTH_Z := -96.0

## Lugares fixos da estrada: id, x ao longo da estrada, deslocamento para o lado
## (negativo = norte), raio de chão plano. Os ids são os do mapa da região
## (estrada_cinzas_map.gd) e de Events.place_discovered.
const LANDMARKS := [
	{"id": "posto", "nome": "Posto da Cruzada", "x": 95.0, "side": -9.0, "r": 7.0},
	{"id": "carroca", "nome": "A carroça de Elian", "x": 132.0, "side": -4.5, "r": 5.0},
	{"id": "cemiterio", "nome": "Cemitério da estrada", "x": 176.0, "side": -11.0, "r": 7.5},
	{"id": "ruinas_cardo", "nome": "Ruínas de Cardo", "x": 224.0, "side": -13.0, "r": 10.0},
	{"id": "mina", "nome": "Mina inundada", "x": 262.0, "side": -24.0, "r": 7.0},
	{"id": "janelas", "nome": "A casa das janelas acesas", "x": 204.0, "side": -10.0, "r": 6.0},
	{"id": "aldeia", "nome": "A aldeia", "x": 150.0, "side": -19.0, "r": 10.0},
]

## Lavouras abandonadas da Estrada das Cinzas (roteiro §14: "Campos
## abandonados"): x na estrada, distância ao norte dela, tamanho do lote.
const FIELDS := [
	{"x": 70.0, "side": -17.0, "w": 13.0, "d": 7.0},
	{"x": 112.0, "side": -19.0, "w": 11.0, "d": 8.0},
	{"x": 197.0, "side": -21.0, "w": 13.0, "d": 7.0},
	{"x": 246.0, "side": -22.0, "w": 10.0, "d": 6.0},
]

static func field_rect(f: Dictionary) -> Rect2:
	var c := Vector2(float(f.x), road_z(float(f.x)) + float(f.side))
	return Rect2(c - Vector2(float(f.w), float(f.d)) * 0.5, Vector2(float(f.w), float(f.d)))

## Dentro de uma lavoura: o capim volta só em manchas (os sulcos aparecem).
static func in_field(p: Vector2) -> bool:
	if p.x < 60.0 or p.x > 255.0:
		return false
	for f in FIELDS:
		if field_rect(f).has_point(p):
			return true
	return false

static func landmark_pos(lm: Dictionary) -> Vector2:
	var x: float = lm.x
	return Vector2(x, road_z(x) + float(lm.side))

static func chunk_rect(i: int, k: int) -> Rect2:
	return Rect2(X0 + i * CHUNK, Z0 - (k + 1) * CHUNK, CHUNK, CHUNK)

static func chunk_of(x: float, z: float) -> Vector2i:
	return Vector2i(floori((x - X0) / CHUNK), floori((Z0 - z) / CHUNK))

static func in_domain(x: float, z: float) -> bool:
	return x >= X0 and z <= Z0 and x <= 530.0

# ------------------------------------------------------------------ ruído

static func _hash(ix: int, iz: int, s: int) -> float:
	var h := ix * 374761393 + iz * 668265263 + s * 1442695041
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFF) / 65535.0

static func _vnoise(x: float, z: float, s: int) -> float:
	var ix := floori(x)
	var iz := floori(z)
	var fx := x - ix
	var fz := z - iz
	fx = fx * fx * (3.0 - 2.0 * fx)
	fz = fz * fz * (3.0 - 2.0 * fz)
	var a := lerpf(_hash(ix, iz, s), _hash(ix + 1, iz, s), fx)
	var b := lerpf(_hash(ix, iz + 1, s), _hash(ix + 1, iz + 1, s), fx)
	return lerpf(a, b, fz)

static func _fbm(x: float, z: float, s: int) -> float:
	return _vnoise(x, z, s) * 0.6 + _vnoise(x * 2.1, z * 2.1, s + 7) * 0.3 + _vnoise(x * 4.3, z * 4.3, s + 13) * 0.1

# ------------------------------------------------------------------ forma

## Linha da estrada (z em função de x): sai da margem norte em z -16 e serpenteia.
static func road_z(x: float) -> float:
	if x > 356.0:
		# depois de Lúmen: a trilha do rio, pela passagem no morro, até Porto Velho
		return PORTO_ROAD_Z + sin(x * 0.07) * 0.8
	var t := x - X0
	return -16.0 - 6.0 * sin(t * 0.021) - 3.0 * sin(t * 0.053 + 0.4) - t * 0.04

static func road_dist(x: float, z: float) -> float:
	return absf(z - road_z(x))

## A estrada antiga da costa (Cap. 7): z em função de x.
static func old_road_z(x: float) -> float:
	return -141.0 + sin(x * 0.09) * 2.0 - smoothstep(420.0, 436.0, x) * 2.0

## Distância até a estrada antiga (INF fora do trecho dela).
static func old_road_dist(x: float, z: float) -> float:
	if x < OLD_ROAD_X0 - 1.0 or x > OLD_ROAD_X1 + 1.0:
		return INF
	return absf(z - old_road_z(x))

## Altura do chão em (x, z).
static func height(x: float, z: float) -> float:
	var d := road_dist(x, z)
	# morros: baixos perto da estrada, mais altos longe dela
	var hills := _fbm(x * 0.035, z * 0.035, 3) * 5.0 + _fbm(x * 0.11, z * 0.11, 9) * 0.9
	var open_k := smoothstep(3.0, 14.0, d)
	# emenda com a Ponte de Arken (x = 40, chão em 0): o relevo cresce depois dela
	var seam := smoothstep(40.0, 47.0, x)
	var h := hills * open_k * seam
	# outeiros de rocha aqui e ali, longe da estrada
	var crag := smoothstep(0.72, 0.82, _vnoise(x * 0.05, z * 0.05, 21)) * 4.5 * smoothstep(8.0, 16.0, d)
	h += crag * seam
	# garganta do rio ao sul: a encosta sobe até a beira (o rio corre lá embaixo)
	var gorge := smoothstep(-13.5, -8.0, z) * smoothstep(40.5, 45.0, x)
	# a serra da Ponte de Arken continua a oeste, ao norte da passagem
	# (a borda leste dela ondula com z: antes era uma parede reta em x 42,5–47)
	var re := 47.0 + _vnoise(z * 0.23 + 5.1, 1.7, 69) * 8.0 + (_vnoise(z * 0.6, 7.0, 71) - 0.5) * 4.0
	var ridge := smoothstep(re, re - 4.5, x) * smoothstep(-23.0, -26.0, z)
	h += 9.0 * gorge + 11.0 * ridge
	# serra ao norte fecha o vale
	var north := smoothstep(NORTH_Z + 8.0, NORTH_Z - 6.0, z)
	# sobre Porto Velho e Halven, a serra é só uma faixa (depois dela, Salmar),
	# com uma passagem logo ao norte de Halven
	var salmar_span := smoothstep(COAST_X0, COAST_X0 + 12.0, x) * (1.0 - smoothstep(520.0, 530.0, x))
	var band := 1.0 - smoothstep(-106.0, -114.0, z)
	var gap := 1.0 - smoothstep(6.0, 9.0, absf(x - PASS_X))
	north *= lerpf(1.0, band * (1.0 - gap), salmar_span)
	h += 16.0 * north
	# chão plano nos lugares fixos e diante de Lúmen (a cidade é plana)
	for lm in LANDMARKS:
		var lp := landmark_pos(lm)
		var fk := 1.0 - smoothstep(float(lm.r), float(lm.r) + 6.0, Vector2(x, z).distance_to(lp))
		h = lerpf(h, minf(h, 0.4), fk)
	var city := smoothstep(LUMEN_X - 26.0, LUMEN_X - 6.0, x) * (1.0 - north)
	h = lerpf(h, 0.0, city)
	# porto: dentro da cidade, ao sul do cais, o chão desce para a água do rio
	# e sobe de novo na outra margem (nada de vazio depois da água)
	var harbor := smoothstep(LUMEN_X - 4.0, LUMEN_X + 1.0, x)
	h = lerpf(h, -1.6, harbor * smoothstep(-12.6, -11.4, z) * (1.0 - smoothstep(-9.0, -7.6, z)))
	h += harbor * 5.0 * smoothstep(-9.0, -7.2, z)
	# atrás da cidade, o morro onde Lúmen se apoia; o rio abre uma passagem
	# nele (z > -27), por onde a trilha segue até Porto Velho
	var hill := smoothstep(LUMEN_X + 56.0, LUMEN_X + 70.0, x) * (1.0 - smoothstep(PORTO_X0 - 12.0, PORTO_X0, x))
	h += 18.0 * hill * (1.0 - smoothstep(-32.0, -27.0, z))
	# Porto Velho: chão plano do cais até os armazéns
	var porto := smoothstep(PORTO_X0 - 10.0, PORTO_X0, x) * (1.0 - north)
	h = lerpf(h, 0.0, porto * (1.0 - smoothstep(PORTO_X1 + 8.0, PORTO_X1 + 16.0, x)))
	# a baixada da catedral de Halven (alagada)
	var hk := 1.0 - smoothstep(0.0, 3.0, _rect_dist(HALVEN, Vector2(x, z)))
	h = lerpf(h, HALVEN_FLOOR, hk)
	# depois da barricada, a passagem costeira alagada (z > -22) e a falésia
	var flood := smoothstep(BARRICADE_X + 3.0, BARRICADE_X + 7.0, x) * smoothstep(-24.0, -21.0, z)
	h = lerpf(h, -1.5, flood)
	h += 22.0 * smoothstep(PORTO_X1 + 8.0, PORTO_X1 + 16.0, x) * (1.0 - flood) * smoothstep(-104.0, -96.0, z)
	h += 22.0 * smoothstep(516.0, 526.0, x)
	# Salmar: campo baixo, o promontório do farol e a praia descendo ao mar
	var coast := salmar_span * smoothstep(-108.0, -116.0, z)
	if coast > 0.0:
		var meadow := 0.3 + _fbm(x * 0.06, z * 0.06, 51) * 1.2
		var head := (1.0 - smoothstep(9.0, 20.0, Vector2(x, z).distance_to(FAROL))) * 4.0
		var sea := smoothstep(SEA_Z + 3.0, SEA_Z - 3.0, z)
		# debaixo do farol a costa é falésia: o promontório chega à beira e cai
		# de uma vez no mar (a encosta vira rocha em estratos pela inclinação)
		var fk := cliff_k(x)
		if fk > 0.0:
			sea = lerpf(sea, smoothstep(SEA_Z + 1.2, SEA_Z - 0.8, z), fk)
			head = maxf(head, fk * 2.6 * smoothstep(SEA_Z - 0.5, SEA_Z + 2.0, z))
		# a estrada antiga corre plana pelo campo
		var on_old := 1.0 - smoothstep(2.0, 6.0, old_road_dist(x, z))
		meadow = lerpf(meadow, 0.45, on_old * 0.8)
		h = lerpf(h, lerpf(meadow + head, -1.8, sea), coast)
	# a beira sul do mundo contínuo (z > -10): penhasco descendo para a garganta
	# do rio, no escuro. Quem passa da beira cai (não há parede invisível).
	var edge := smoothstep(-10.5, -8.2, z) * smoothstep(X0 + 3.0, X0 + 8.0, x)
	h = lerpf(h, -16.0, edge)
	# rocha não é rampa lisa: blocos e degraus irregulares onde há encosta
	var rocky := clampf(gorge * 1.2 + ridge + north + crag / 4.5, 0.0, 1.0)
	if rocky > 0.01:
		var jag := (_vnoise(x * 0.7, z * 0.7, 31) - 0.5) * 1.6 + (_vnoise(x * 1.9, z * 1.9, 37) - 0.5) * 0.6
		var terrace: float = floorf(h / 1.1) * 1.1
		h = lerpf(h, lerpf(h, terrace, 0.55) + jag, rocky * smoothstep(0.5, 2.5, h))
	return h

## Peso da falésia sob o farol (0..1) na coordenada x da costa.
static func cliff_k(x: float) -> float:
	return 1.0 - smoothstep(11.0, 17.0, absf(x - 500.0))

static func _rect_dist(r: Rect2, p: Vector2) -> float:
	var q := Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))
	return q.distance_to(p)

## Normal do chão (diferenças finitas).
static func normal(x: float, z: float) -> Vector3:
	var e := 0.5
	var dx := height(x + e, z) - height(x - e, z)
	var dz := height(x, z + e) - height(x, z - e)
	return Vector3(-dx, 2.0 * e, -dz).normalized()

## Mancha de cinza (0..1): os campos queimados da estrada.
static func ash(x: float, z: float) -> float:
	# coordenadas giradas e entortadas: o ruído de valor puro deixava a borda
	# das manchas reta, alinhada a x/z (a grama parava em linha de régua)
	var qx := x * 0.8 - z * 0.6
	var qz := x * 0.6 + z * 0.8
	qx += (_vnoise(x * 0.02, z * 0.02, 47) - 0.5) * 26.0
	qz += (_vnoise(x * 0.02 + 9.0, z * 0.02, 53) - 0.5) * 26.0
	# entorte de média escala: a borda grande ainda corria reta por uns 15 m
	# (ao lado da lavoura do x 70); agora ela recorta a cada poucos metros
	qx += (_vnoise(x * 0.09, z * 0.09, 57) - 0.5) * 8.0
	qz += (_vnoise(x * 0.09 + 4.0, z * 0.09, 59) - 0.5) * 8.0
	var v := _vnoise(qx * 0.045, qz * 0.045, 41) * 0.8 + _vnoise(qx * 0.16, qz * 0.16, 43) * 0.2 + 0.1
	return smoothstep(0.44, 0.76, v) * (1.0 - smoothstep(LUMEN_X - 40.0, LUMEN_X - 20.0, x))

## A cinza tira a grama aqui? A borda é uma faixa larga e recortada, não uma
## linha: dentro dela há tufos de capim avançando na cinza e manchas de cinza
## comendo o capim (a borda grande corria reta por uns 15 m perto da lavoura
## do x 70).
static func ash_blocks(p: Vector2) -> bool:
	var a := ash(p.x, p.y)
	var edge := 0.55 + (_vnoise(p.x * 0.3, p.y * 0.3, 61) - 0.5) * 1.2 + (_vnoise(p.x * 0.8, p.y * 0.8, 63) - 0.5) * 0.35
	if a > 0.12 and a < 0.92:
		var patch := _vnoise(p.x * 0.42 + 3.0, p.y * 0.42, 65) * 0.7 + _vnoise(p.x * 1.1, p.y * 1.1, 67) * 0.3
		if patch > 0.66:
			return false    # tufo de capim dentro da cinza
		if patch < 0.3:
			return true     # mancha de cinza dentro do capim
	return a > edge

## Altura para a grama: -1 onde não há grama (estrada, rocha, cinza, cidade).
static func grass_height(p: Vector2) -> float:
	if not in_domain(p.x, p.y) or (p.x > LUMEN_X - 2.0 and p.x < 356.0) or (p.x > PORTO_X0 - 8.0 and p.y > -110.0):
		return -1.0
	if p.y < SEA_Z + 4.0 - cliff_k(p.x) * 3.0 and p.x > COAST_X0:
		return -1.0   # praia
	if old_road_dist(p.x, p.y) < 1.5:
		return -1.0
	if ash_blocks(p):
		return -1.0
	if road_dist(p.x, p.y) < 1.6:
		return -1.0
	if normal(p.x, p.y).y < 0.8:
		return -1.0
	return height(p.x, p.y)

## Onde pode haver grama, sem olhar altura e inclinação (o chunk já tem as
## alturas numa grade: o streamer interpola; ver world_streamer._grass).
static func grass_allowed(p: Vector2) -> bool:
	if not in_domain(p.x, p.y) or (p.x > LUMEN_X - 2.0 and p.x < 356.0) or (p.x > PORTO_X0 - 8.0 and p.y > -110.0):
		return false
	if p.x > COAST_X0 and p.y < SEA_Z + 4.0 - cliff_k(p.x) * 3.0 + (_vnoise(p.x * 0.3, p.y * 0.3, 29) - 0.5) * 2.4 + (_vnoise(p.x * 1.7, p.y * 1.7, 31) - 0.5) * 0.6:
		return false   # a beira da praia ondula (dunas de capim avançando na areia)
	# beira da estrada irregular: a linha ondula e a grama invade (nada de borda reta)
	var wob := (_vnoise(p.x * 0.45, p.y * 0.45, 17) - 0.5) * 1.3 + (_vnoise(p.x * 2.3, p.y * 2.3, 19) - 0.5) * 0.4
	var rd := road_dist(p.x, p.y)
	var od := old_road_dist(p.x, p.y)
	# estradas abandonadas (a militar até Lúmen, a antiga da costa): capim no
	# meio, entre os sulcos das rodas
	if in_field(p) and _vnoise(p.x * 0.7, p.y * 0.7, 23) < 0.62:
		return false
	var median := (rd < 0.3 and p.x < LUMEN_X - 6.0) or od < 0.28
	if not median and (od < 1.2 + wob or rd < 1.3 + wob):
		return false
	return not ash_blocks(p)

## Superfície para os passos.
static func surface(x: float, z: float) -> String:
	if x > COAST_X0 and z < SEA_Z + 4.0:
		return "terra"   # areia
	if x > COAST_X0 and z < -110.0:
		return "grama" if road_dist(x, z) > 1.6 and old_road_dist(x, z) > 1.4 else "terra"
	if x > LUMEN_X - 1.0:
		return "pedra"
	if road_dist(x, z) < 1.6 or ash(x, z) > 0.55:
		return "terra"
	if normal(x, z).y < 0.8:
		return "pedra"
	return "grama"
