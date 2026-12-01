## Greybox da Ponte de Arken (marco M1).
## Construída por código só para validar o filtro; será substituída
## por uma cena montada no editor no M8.
extends Node3D

enum M { CEU, NEVOA, PEDRA, MADEIRA, AGUA, VEGETACAO, PERSONAGEM, TECIDO, METAL, SOMBRA, FOLHAGEM, PEDRA_MACICA, ESTANDARTE, CACHOEIRA, INSIGNIA, ARMADURA, INTERATIVO, BRASA }

const GrassField := preload("res://world/props/grass_field.gd")
const EstradaVeyr := preload("res://world/greybox/estrada_veyr.gd")
var _veyr: RefCounted
const LightBeacon := preload("res://world/props/light_beacon.gd")
const Wind := preload("res://world/ambience/wind.gd")
const WATER_SHADER := preload("res://world/props/water.gdshader")
const WATERFALL_SHADER := preload("res://world/props/waterfall.gdshader")
const FOLIAGE_SHADER := preload("res://world/props/foliage.gdshader")
const Chest := preload("res://world/props/chest.gd")
const LowPoly := preload("res://world/props/lowpoly.gd")
const Borders := preload("res://world/props/borders.gd")
## Material do filtro para paredes de penhasco em estratos (materials.tres, m25).
const PENHASCO := 25
const Fish := preload("res://world/props/fish.gd")
const Ripples := preload("res://world/props/ripples.gd")
const Battlefield := preload("res://world/props/battlefield.gd")
const Crows := preload("res://world/props/crows.gd")
const CutsceneScript := preload("res://world/cinematics/cutscene.gd")
var _scorch: Array[Rect2] = []
const TerrainGen := preload("res://world/stream/terrain_gen.gd")
const WorldStreamer := preload("res://world/stream/world_streamer.gd")
const LumenCityRef := preload("res://world/stream/lumen_city.gd")
const RegionArea := preload("res://world/props/region_area.gd")
const Gate := preload("res://world/props/gate.gd")
const Hud := preload("res://ui/hud/hud.gd")
const Layout := preload("res://world/greybox/ponte_arken_layout.gd")
const SkyCycle := preload("res://world/ambience/sky_cycle.gd")
const Weather := preload("res://world/ambience/weather.gd")

var _env: Environment
var _moon: DirectionalLight3D
var _moon_mesh: Node3D
var _moon_off := Vector3.ZERO

## No mundo contínuo, cair numa luta não manda Aren de volta à fogueira da
## Ponte de Arken: ele levanta no último lugar seguro fora de combate (a
## entrada da luta), como diante de uma porta.
var _safe_pos := Vector3.ZERO
var _safe_t := 0.0

func _process(delta: float) -> void:
	_wade_and_current()
	_safe_t -= delta
	if _safe_t <= 0.0:
		_safe_t = 1.0
		var ap := get_tree().get_first_node_in_group("jogador") as CharacterBody3D
		if ap and not Telemetry.in_combat and ap.is_on_floor() and ap.get("wade") != null and ap.wade < 0.05 \
				and TerrainGen.in_domain(ap.global_position.x, ap.global_position.z) and not ap.is_dead():
			_safe_pos = ap.global_position
	if _moon_mesh:
		var pl := get_tree().get_first_node_in_group("jogador") as Node3D
		if pl:
			_moon_mesh.global_position = Vector3(pl.global_position.x, 0, pl.global_position.z) + _moon_off
			# no mar aberto de Salmar o reflexo da lua virava uma coluna pesada
			# no horizonte: lá ela fica menor
			var ms := 0.55 if Cartography.regiao == "salmar" else 1.0
			_moon_mesh.scale = _moon_mesh.scale.lerp(Vector3.ONE * ms, 0.05)

## Margens do rio: barranco de cascalho da beira (y 0) até o leito raso, e o
## leito (só colisão; a água cobre). Fora do reflexo (o barranco desce abaixo
## do plano da água).
func _shallows(w: Node3D) -> void:
	var slope_len := 1.4
	var drop := -RIVER_BED_Y
	var ang := atan2(drop, slope_len)
	var gravel := Color(0.36, 0.33, 0.28)
	for side in [1.0, -1.0]:
		var bank_z: float = 7.0 * side
		var bed_c: float = (7.0 - RIVER_SHALLOW * 0.5) * side
		# leito: raso (tornozelo) e depois descendo até o joelho
		_static(w, Vector3(0, RIVER_BED_Y - 0.5, bed_c), Vector3(80, 1.0, RIVER_SHALLOW))
		var w0: float = (7.0 - RIVER_SHALLOW) * side
		var w1: float = (7.0 - RIVER_STOP - 0.4) * side
		var wl := absf(w1 - w0)
		var wdrop := RIVER_BED_Y - RIVER_WADE_Y
		var wang := atan2(wdrop, wl)
		var wb := StaticBody3D.new()
		var wcs := CollisionShape3D.new()
		var wsh := BoxShape3D.new()
		wsh.size = Vector3(80, 0.3, sqrt(wl * wl + wdrop * wdrop) + 0.1)
		wcs.shape = wsh
		wb.add_child(wcs)
		wb.position = Vector3(0, (RIVER_BED_Y + RIVER_WADE_Y) * 0.5 - 0.15, (w0 + w1) * 0.5)
		wb.rotation.x = -wang * side
		w.add_child(wb)
		# barranco: caixa inclinada (colisão) e tábua de cascalho por cima (vista)
		var mid_z: float = bank_z - side * slope_len * 0.5
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(80, 0.2, sqrt(slope_len * slope_len + drop * drop))
		cs.shape = sh
		body.add_child(cs)
		body.position = Vector3(0, -drop * 0.5 - 0.1, mid_z)
		body.rotation.x = -ang * side
		w.add_child(body)
		var n := 40
		for i in n:
			_lp_seed += 1
			var mi := MeshInstance3D.new()
			mi.mesh = LowPoly.planks(Vector3(2.1, 0.12, sqrt(slope_len * slope_len + drop * drop) + 0.1), gravel.darkened(rng.randf_range(0.0, 0.2)), _lp_seed, 0.35)
			mi.position = Vector3(-39.0 + i * 2.0, -drop * 0.5 - 0.02, mid_z)
			mi.rotation.x = -ang * side
			mi.set_meta("ascii_material", M.PEDRA)
			mi.layers = 1 << (AsciiView.LAYER_SEM_REFLEXO - 1)
			w.add_child(mi)
		# seixos soltos na beira da água
		for i in 70:
			_lp_seed += 1
			var pb := MeshInstance3D.new()
			pb.mesh = LowPoly.rock(rng.randf_range(0.08, 0.2), gravel.lightened(rng.randf_range(0.0, 0.15)), _lp_seed, 0.4)
			var z: float = bank_z - side * rng.randf_range(0.3, slope_len)
			var t := (absf(z) - (7.0 - slope_len)) / slope_len
			pb.position = Vector3(rng.randf_range(-39.5, 39.5), lerpf(RIVER_BED_Y, 0.0, t), z)
			pb.layers = mi_layers_sem_reflexo()
			pb.set_meta("ascii_material", M.PEDRA)
			w.add_child(pb)

## Superfície de água sob os pés (para os rastros, world/props/ripples.gd):
## [altura, material ASCII, corre com o rio] ou [] se não há água ali.
func water_surface(feet: Vector3) -> Array:
	if absf(feet.z) < 7.0 and absf(feet.x) < 40.0 and feet.y < WATER_Y + 0.15:
		return [WATER_Y, M.AGUA, true]
	if feet.x > TerrainGen.COAST_X0 and feet.z < TerrainGen.SEA_Z + 2.0 and feet.y < WATER_Y + 0.15:
		return [WATER_Y, M.AGUA, true]
	if TerrainGen.HALVEN.has_point(Vector2(feet.x, feet.z)) and feet.y < WATER_Y + 0.15:
		return [WATER_Y, M.AGUA, false]
	if TerrainGen.in_domain(feet.x, feet.z) and feet.x > TerrainGen.LUMEN_X and feet.y < WATER_Y + 0.15:
		return [WATER_Y, M.AGUA, true]
	if POND.has_point(Vector2(feet.x, feet.z)) and feet.y < 0.05:
		return [0.015, 22, false]
	if Sound.in_puddle(feet):
		return [0.016, 22, false]
	return []

func mi_layers_sem_reflexo() -> int:
	return 1 << (AsciiView.LAYER_SEM_REFLEXO - 1)

## No rio: quem anda na água fica mais lento conforme a fundura; perto do canal
## a correnteza empurra de volta para a margem (e um pouco rio abaixo). Aren
## comenta uma vez por vez que chega ao fundo.
func _wade_and_current() -> void:
	for a in get_tree().get_nodes_in_group("jogador") + get_tree().get_nodes_in_group("inimigo"):
		if a.get("wade") == null:
			continue
		var ms: float = a.get("model_scale") if a.get("model_scale") != null else 1.0
		var feet: Vector3 = a.global_position - Vector3(0, 0.88 * ms, 0)
		var in_river := absf(feet.z) < 7.0 and absf(feet.x) < 40.0 and feet.y < WATER_Y + 0.05
		a.wade = clampf((WATER_Y - feet.y) / 0.55, 0.0, 1.0) if in_river else 0.0
		var cur := Vector2.ZERO
		var q := Vector2(feet.x, feet.z)
		var ford_open: bool = _ford != null and _ford.is_open()
		var in_ford := ford_open and absf(feet.x - FORD_X) < 1.0 and feet.z > 2.3 and feet.z < 7.0 - RIVER_SHALLOW
		var on_islet := MILL_ISLET.has_point(q) and feet.y > -0.45
		if feet.x > TerrainGen.COAST_X0 and feet.z < TerrainGen.SEA_Z + 2.0 and feet.y < WATER_Y + 0.05:
			# o mar de Salmar: as ondas devolvem para a praia
			a.wade = clampf((WATER_Y - feet.y) / 0.55, 0.0, 1.0)
			var kk := clampf((TerrainGen.SEA_Z + 1.0 - feet.z) / 2.0, 0.3, 1.8)
			cur = Vector2(0.0, 3.4 * kk * (0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.0009)))
		elif TerrainGen.HALVEN.has_point(q) and feet.y < WATER_Y + 0.05:
			a.wade = clampf((WATER_Y - feet.y) / 0.55, 0.0, 1.0)   # nave alagada: água parada
		elif TerrainGen.in_domain(feet.x, feet.z) and feet.x > TerrainGen.LUMEN_X and feet.y < WATER_Y + 0.05:
			# porto de Lúmen, Porto Velho e a passagem alagada: a água empurra
			# de volta (para o cais; na passagem, para trás da barricada)
			a.wade = clampf((WATER_Y - feet.y) / 0.55, 0.0, 1.0)
			if feet.x > TerrainGen.BARRICADE_X + 3.0:
				cur = Vector2(-3.4 * clampf((feet.x - TerrainGen.BARRICADE_X - 3.0) / 4.0, 0.3, 1.6), 0.0)
				if a.is_in_group("jogador") and Time.get_ticks_msec() / 1000.0 - _current_said > 25.0:
					_current_said = Time.get_ticks_msec() / 1000.0
					Events.subtitle.emit("AREN", "A maré não deixa passar por aqui.", 3.0)
			else:
				cur = Vector2(0.0, -3.0 * clampf(a.wade + 0.3, 0.0, 1.2))
		elif LAKE.has_point(q) and feet.y < WATER_Y + 0.05:
			# a queda d'água empurra para fora do lago, de volta ao rio
			a.wade = clampf((WATER_Y - feet.y) / 0.55, 0.0, 1.0)
			cur = Vector2(0.0, 3.6)
		elif in_river and not in_ford and not on_islet:
			var from_bank := 7.0 - absf(feet.z)
			if from_bank > RIVER_PUSH:
				# cada vez mais forte para o meio (sem trava: a correnteza é a borda)
				var k := clampf((from_bank - RIVER_PUSH) / (RIVER_STOP - RIVER_PUSH), 0.0, 1.8)
				cur = Vector2(1.2 * k, signf(feet.z) * 3.2 * k)
				if a.is_in_group("jogador") and k > 0.4 and Time.get_ticks_msec() / 1000.0 - _current_said > 25.0:
					_current_said = Time.get_ticks_msec() / 1000.0
					Events.subtitle.emit("AREN", "A correnteza é forte demais com a armadura.", 3.0)
		a.water_push = cur

## Estrada de Veyr: trilha de terra do desmoronamento (sul) até a ponte, por
## onde Aren chega no capítulo 1. Curva leve, sem grama em cima.
func _road_veyr(w: Node3D) -> void:
	var pts: Array[Vector2] = []
	for i in 13:
		var z := 35.0 - i * 2.0
		pts.append(Vector2(sin(z * 0.11) * 0.8, z))
	for i in pts.size() - 1:
		var p0 := pts[i]
		var p1 := pts[i + 1]
		var mid := (p0 + p1) * 0.5
		var ang := atan2(p1.x - p0.x, p1.y - p0.y)
		_box(w, Vector3(mid.x, 0.01, mid.y), Vector3(2.4, 0.02, p0.distance_to(p1) + 0.2), TerrainGen.ROAD, M.MADEIRA, ang)
		# os sulcos das rodas: duas faixas de terra mais escura e funda
		for sx in [-0.55, 0.55]:
			var off: Vector2 = Vector2(cos(ang), -sin(ang)) * sx
			_box(w, Vector3(mid.x + off.x, 0.025, mid.y + off.y), Vector3(0.32, 0.02, p0.distance_to(p1) + 0.2), TerrainGen.ROAD.darkened(0.35), M.MADEIRA, ang)

## Trilha de terra da margem norte até a passagem a nordeste (x 40, z -16),
## onde começa a estrada carregada em chunks.
func _road_to_pass(w: Node3D) -> void:
	var a := Vector2(19.0, -8.6)
	var b := Vector2(40.5, TerrainGen.road_z(40.5))
	var n := 16
	for i in n:
		var p0 := a.lerp(b, float(i) / n)
		var p1 := a.lerp(b, float(i + 1) / n)
		var mid := (p0 + p1) * 0.5
		_box(w, Vector3(mid.x, 0.01, mid.y), Vector3(p0.distance_to(p1) + 0.2, 0.02, 2.4), TerrainGen.ROAD, M.MADEIRA, -atan2(p1.y - p0.y, p1.x - p0.x))

## Superfície sob um ponto, para o som dos passos (Sound.surface_at).
func surface_at(p: Vector3) -> String:
	if TerrainGen.in_domain(p.x, p.z):
		return TerrainGen.surface(p.x, p.z)
	if EstradaVeyr.in_region(p.x, p.z):
		return EstradaVeyr.surface(p.x, p.z)
	var q := Vector2(p.x, p.z)
	if absf(p.x) <= 2.4 and p.z >= -9.0 and p.z <= 10.9:
		return "pedra"                                  # ponte e rampa
	if ARENA.grow(0.2).has_point(q):
		return "pedra"
	if POND.has_point(q):
		return "madeira" if absf(p.z - POND.get_center().y) < 0.8 and p.y > 0.0 else "agua"
	if absf(p.z) < 7.0 or LAKE.has_point(q):
		return "agua" if p.y < WATER_Y + 0.08 else "pedra"   # raso do rio / cascalho e pedras do vau
	if Rect2(CHAPEL.x - 2.5, CHAPEL.z - 2.5, 5, 5).has_point(q):
		return "pedra"
	if Rect2(-8, 9, 4, 3).has_point(q):
		return "madeira"                                # abrigo
	if absf(p.x) < 1.6 and p.z > 9.6:
		return "terra"                                  # estrada de Veyr
	if p.z < -7.0:
		return "pedra" if p.z > -9.6 else "terra"       # cais da margem norte
	return "grama"

## Platô a leste da lagoa (M8, referência "high ground"): face de rocha para
## a câmera, capim e pinheiros em cima, degraus de pedra no lado oeste.
const PLATEAU := Rect2(28, 14, 9, 14)
const PLATEAU_H := 2.5
## Centro do platô e a rampa de capim (sobe para o leste, ao sul da lagoa).
const PLAT_C := Vector2(32.5, 21.0)
const RAMP := Rect2(22.0, 23.9, 7.4, 2.8)
## Onde a rampa chega à altura do alto (o resto dela fica sob o platô).
const RAMP_TOP_X := 27.0
var _plat_outline := PackedVector2Array()
## Faixas altas das bordas (Borders.ridge), para a altura do chão.
var _ridges: Array = []

## Contorno do platô: superelipse com ruído (cantos arredondados, beira torta).
func plateau_outline() -> PackedVector2Array:
	if not _plat_outline.is_empty():
		return _plat_outline
	var r := RandomNumberGenerator.new()
	r.seed = 404
	var n := 32
	for i in n:
		var a := TAU * i / n
		var c := cos(a)
		var sn := sin(a)
		var e := 3.5
		var rad := pow(pow(absf(c) / 4.6, e) + pow(absf(sn) / 7.0, e), -1.0 / e)
		rad *= 1.0 + 0.08 * sin(a * 3.0 + 1.3) + 0.05 * sin(a * 7.0) + r.randf_range(-0.035, 0.035)
		_plat_outline.append(PLAT_C + Vector2(c, sn) * rad)
	return _plat_outline

## Altura do chão em (x, z): o alto do platô, a rampa e as faixas das bordas.
## Devolve -1 atrás das bordas (sem grama). A grama usa isso (GrassField.height_fn).
func ground_height(p: Vector2) -> float:
	if Geometry2D.is_point_in_polygon(p, plateau_outline()):
		return PLATEAU_H
	if RAMP.has_point(p):
		return clampf((p.x - RAMP.position.x) / (RAMP_TOP_X - RAMP.position.x), 0.0, 1.0) * PLATEAU_H
	for rd in _ridges:
		var h := Borders.height_at(rd, p)
		if h > -0.5:
			return h
	if absf(p.x) > 40.0:
		return -1.0
	return 0.0

## Lagoa na margem sul (desvio opcional com píer e baú).
const POND := Rect2(14, 15, 10, 8)
## Arena de Garran: a ponte alarga numa plataforma sobre o rio.
const ARENA := Rect2(-6, -4.5, 12, 9)
const DECK_Y := 0.3

## Lago e cachoeira na margem norte, à esquerda da ponte.
const LAKE := Rect2(-33, -13, 10, 6)      # x, z, largura, profundidade
const WATER_Y := -0.6
## Faixa rasa junto às duas margens do rio: o leito fica 20 cm abaixo da água
## (o pé afunda); além dela é fundo (a água escurece) e não se passa.
const RIVER_SHALLOW := 2.4
const RIVER_BED_Y := WATER_Y - 0.2
## Até onde se anda no rio (metros da margem): depois do raso o leito desce até
## o joelho; mais para o meio a correnteza empurra de volta (a armadura pesa).
const RIVER_WADE := 4.0
const RIVER_WADE_Y := WATER_Y - 0.55
## Distância da margem onde a correnteza começa a empurrar, e a trava final.
const RIVER_PUSH := 3.4
const RIVER_STOP := 4.6
## Leito do meio do rio e do lago (fundo: com a correnteza, ninguém fica lá).
const RIVER_DEEP_Y := -1.5
var _current_said := -100.0
var _ford: Node3D
## Ilhota das ruínas do moinho (x/z).
const MILL_ISLET := Rect2(MILL_X - 2.3, -1.5, 4.6, 4.2)

var rng := RandomNumberGenerator.new()
## Rocha natural: _box faz rochedos, não alvenaria (penhasco, ilhota).
var _natural := false
var _lp_seed := 0
## --greybox: as caixas de antes (comparar com a arte do M8).
var _greybox := "--greybox" in OS.get_cmdline_user_args()

func _ready() -> void:
	preload("res://actors/aren/skinned_body.gd").warm()   # corpos de verdade carregados uma vez
	rng.seed = 7
	_environment()
	var wind := Node.new()
	wind.set_script(Wind)
	wind.name = "Vento"
	add_child(wind)
	var world := Node3D.new()
	world.name = "Mundo"
	add_child(world)
	_terrain(world)
	_waterfall(world)
	_bridge(world)
	_city(world)
	_trees(world)
	_bushes(world)
	_rocks(world)
	_puddles(world)
	_bounds(world)
	_rest_area(world)
	_chests(world)
	# os Campos de Veyr como campo de batalha (restos da guerra; corvos)
	_scorch = Battlefield.build(world, Rect2(-14, 12.6, 28, 23.4), 2024)
	var crows := Node3D.new()
	crows.set_script(Crows)
	crows.name = "Corvos"
	var cs_spots: Array[Vector2] = [Vector2(-5.5, 24.5), Vector2(-10.0, 30.0), Vector2(7.0, 21.0), Vector2(-8.0, 17.5)]
	crows.spots = cs_spots
	world.add_child(crows)
	_mill_ruins(world)
	_chapel(world)
	_plateau(world)
	# mundo contínuo: o que vem depois da margem norte é carregado em chunks
	var streamer := Node3D.new()
	streamer.set_script(WorldStreamer)
	streamer.name = "Mundo_Continuo"
	add_child(streamer)
	_road_to_pass(world)
	_road_veyr(world)
	_veyr = EstradaVeyr.new()
	var t_veyr := Time.get_ticks_msec()
	_veyr.build(world)
	if "--bench-veyr" in OS.get_cmdline_user_args():
		print("BENCH estrada de Veyr: %d ms" % (Time.get_ticks_msec() - t_veyr))
	_banner_variants(world)
	_regions(world)
	# som (M8): o rio inteiro e a queda d'água; o mundo volta do silêncio do título
	Sound.add_area(self, "rio", Rect2(-40, -7, 80, 14))
	Sound.add_area(self, "sapos", POND)
	Sound.add_point(self, "cachoeira", Vector3(LAKE.get_center().x, 1.0, LAKE.position.y + 1.0), 4.0)
	Sound.unsilence(2.5)
	var aren := _aren(world)
	_enemies(world)
	_veyr.spawn_people(world, self, streamer)
	_soldier(world)
	_grass(world, aren)
	_ambience(world)
	# nuvens que a água reflete e névoa baixa sobre o rio, o lago e a lagoa
	# detalhe perto de Aren (pedrinhas, folhas, cogumelos, poças nas estradas)
	var nd := Node3D.new()
	nd.set_script(load("res://world/props/near_detail.gd"))
	nd.name = "DetalhePerto"
	nd.campos_height = ground_height
	nd.target = aren
	world.add_child(nd)
	var bf := Node3D.new()
	bf.set_script(load("res://world/props/butterflies.gd"))
	bf.name = "Borboletas"
	world.add_child(bf)
	# mar agitado em Salmar (ondas, respingo nas pedras, som)
	var surf := Node3D.new()
	surf.set_script(load("res://world/props/surf.gd"))
	surf.name = "Ondas"
	world.add_child(surf)
	# bandos de pássaros cruzando o céu (seguem Aren por todo o mundo)
	var flock := Node3D.new()
	flock.set_script(load("res://world/props/flock.gd"))
	flock.name = "Bandos"
	world.add_child(flock)
	var Mist := load("res://world/props/mist.gd")
	Mist.clouds(world, aren)
	Mist.bank(world, Rect2(-40, -6.5, 80, 13), WATER_Y + 0.35, 0.38)
	Mist.bank(world, LAKE.grow(2.0), WATER_Y + 0.4, 0.3)
	Mist.bank(world, POND.grow(1.0), 0.35, 0.22)
	# névoa rasteira sobre o campo de batalha (manchas que andam devagar)
	Mist.bank(world, Rect2(-40, 8, 80, 29), 0.55, 0.16)
	var rig := CameraRig.new()
	rig.name = "CameraRig"
	rig.target = aren
	add_child(rig)
	aren.camera_rig = rig
	var layer := CanvasLayer.new()
	add_child(layer)
	var view := AsciiView.new()
	view.rig = rig
	view.world_root = world
	layer.add_child(view)
	# ciclo do dia e clima (world/ambience/)
	var sky := Node.new()
	sky.set_script(SkyCycle)
	sky.name = "Tempo"
	sky.light = _moon
	sky.environment = _env
	sky.fireflies = find_child("VagaLumes", true, false)
	add_child(sky)
	var weather := Node3D.new()
	weather.set_script(Weather)
	weather.name = "Clima"
	weather.player = aren
	weather.grass = find_child("Grama", true, false)
	weather.sky = sky
	weather.wind = find_child("Vento", true, false)
	add_child(weather)
	var hud := CanvasLayer.new()
	hud.set_script(Hud)
	hud.name = "HUD"
	add_child(hud)
	Events.actor_died.connect(_on_actor_died)
	_start_state.call_deferred()
	_shot_harness()

# ---------- helpers
func _mat(c: Color, rough := 0.9, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m

## Caixa do greybox. Desde o M8, pedra vira alvenaria em fiadas (ou rochedo,
## com _natural) e madeira fina vira tábuas (world/props/lowpoly.gd); a
## colisão continua por _static.
func _box(parent: Node, pos: Vector3, size: Vector3, c: Color, mid: int, rot_y := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _lowpoly_mesh(size, c, mid)
	if mi.mesh == null:
		var bm := BoxMesh.new()
		bm.size = size
		bm.material = _mat(c)
		mi.mesh = bm
	mi.position = pos
	mi.rotation.y = rot_y
	mi.set_meta("ascii_material", mid)
	parent.add_child(mi)
	return mi

func _lowpoly_mesh(size: Vector3, c: Color, mid: int) -> ArrayMesh:
	_lp_seed += 1
	if _greybox:
		return null
	var stone := mid == M.PEDRA or mid == M.PEDRA_MACICA
	if stone and _natural:
		return LowPoly.crag(size, c, _lp_seed)
	if stone and size.y >= 0.4 and size.x * size.z <= 150.0 and maxf(size.x, size.z) >= 0.3:
		return LowPoly.masonry(size, c, _lp_seed)
	if mid == M.MADEIRA and size.y >= 0.05 and size.y <= 0.2 and maxf(size.x, size.z) >= 0.9 and minf(size.x, size.z) >= 0.2:
		return LowPoly.planks(size, c, _lp_seed)
	return null

## Telhado de duas águas (cumeeira ao longo de z, como o PrismMesh de antes).
func _prism(parent: Node, pos: Vector3, size: Vector3, c: Color, mid: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	_lp_seed += 1
	mi.mesh = LowPoly.gable_roof(Vector3(size.z, size.y, size.x), c, _lp_seed)
	mi.rotation.y = PI * 0.5
	mi.position = pos
	mi.set_meta("ascii_material", mid)
	parent.add_child(mi)
	return mi

## Telhado em pirâmide (torres e flecha da catedral).
func _pyramid(parent: Node, pos: Vector3, size: Vector3, c: Color, mid: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	_lp_seed += 1
	mi.mesh = LowPoly.pyramid_roof(size, c, _lp_seed)
	mi.position = pos
	mi.set_meta("ascii_material", mid)
	parent.add_child(mi)
	return mi

## Ameias sobre um muro: `top` é o centro do topo; along_x diz a direção.
func _merlons(parent: Node, top: Vector3, length: float, thick: float, c: Color, along_x := true) -> void:
	var mi := MeshInstance3D.new()
	_lp_seed += 1
	mi.mesh = LowPoly.merlons(length, thick, c, _lp_seed)
	mi.position = top
	mi.rotation.y = 0.0 if along_x else PI * 0.5
	mi.set_meta("ascii_material", M.PEDRA_MACICA)
	parent.add_child(mi)

## Ameias nas quatro bordas de uma torre quadrada.
func _tower_merlons(parent: Node, top: Vector3, side: float, c: Color) -> void:
	var t := 0.4
	_merlons(parent, top + Vector3(0, 0, side * 0.5 - t * 0.5), side, t, c)
	_merlons(parent, top + Vector3(0, 0, -side * 0.5 + t * 0.5), side, t, c)
	_merlons(parent, top + Vector3(side * 0.5 - t * 0.5, 0, 0), side - t * 2.0, t, c, false)
	_merlons(parent, top + Vector3(-side * 0.5 + t * 0.5, 0, 0), side - t * 2.0, t, c, false)

func _static(parent: Node, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	body.position = pos
	parent.add_child(body)

# ---------- cena
func _environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.04, 0.07)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.25, 0.32, 0.45)
	env.ambient_light_energy = 0.4
	# névoa só baixa, rente à água: com a câmera longe, névoa de distância
	# clareava a tela inteira e apagava a separação de planos
	env.fog_enabled = true
	env.fog_light_color = Color(0.22, 0.3, 0.42)
	env.fog_density = 0.0
	env.fog_height = -0.2
	env.fog_height_density = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssr_enabled = false  # o reflexo da água é planar (render-ascii.md §7)
	we.environment = env
	add_child(we)
	_env = env
	var moon := DirectionalLight3D.new()
	moon.name = "LuzPrincipal"
	_moon = moon
	moon.light_color = Color(0.62, 0.72, 0.92)
	moon.light_energy = 0.7
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-35, 160, 0)  # luz vinda de trás da cidade
	add_child(moon)

func _terrain(w: Node3D) -> void:
	# margem próxima (z > 7) e distante (z < -7); rio entre elas
	# a base das margens fica no nível da água: o que está abaixo do plano
	# apareceria no reflexo planar (render-ascii.md §7)
	# margem sul em quatro pedaços, com o buraco da lagoa
	var near := Color(0.03, 0.075, 0.06)
	_bank(w, Rect2(-40, 7, POND.position.x + 40, 30), near, M.VEGETACAO)
	_bank(w, Rect2(POND.end.x, 7, 40 - POND.end.x, 30), near, M.VEGETACAO)
	_bank(w, Rect2(POND.position.x, 7, POND.size.x, POND.position.y - 7), near, M.VEGETACAO)
	_bank(w, Rect2(POND.position.x, POND.end.y, POND.size.x, 37 - POND.end.y), near, M.VEGETACAO)
	# a Lagoa Parada: cheia até a borda e parada como espelho (material de poça,
	# com mirror = 1: sem ondulação, reflexo forte). Reflete a lua e Aren.
	var pond := _water(w, POND, Vector2.ZERO)
	pond.position.y = 0.015
	pond.set_meta("ascii_material", 22)
	(pond.material_override as ShaderMaterial).set_shader_parameter("sparkle_density", 0.03)
	var fish := Node3D.new()
	fish.set_script(Fish)
	fish.name = "Peixes"
	fish.area = POND.grow(-0.6)
	fish.surface_y = 0.03
	fish.avoid = Rect2(POND.position.x - 1.0, POND.get_center().y - 0.9, 6.4, 1.8)  # píer
	w.add_child(fish)
	# píer de madeira até o meio da lagoa
	var plank := Color(0.5, 0.4, 0.28)
	var pier_len := 6.2
	var px := POND.position.x - 0.8 + pier_len * 0.5
	# (acima da água da lagoa cheia)
	_box(w, Vector3(px, 0.12, POND.get_center().y), Vector3(pier_len, 0.12, 1.3), plank, M.MADEIRA)
	_static(w, Vector3(px, -0.32, POND.get_center().y), Vector3(pier_len, 1.0, 1.3))
	for i in 4:
		for sz in [-0.6, 0.6]:
			_box(w, Vector3(POND.position.x + 0.6 + i * 1.6, -0.3, POND.get_center().y + sz), Vector3(0.12, 0.6, 0.12), plank.darkened(0.3), M.MADEIRA)
	# margem norte em três pedaços, com o buraco do lago
	var far := Color(0.18, 0.19, 0.21)
	_bank(w, Rect2(-40, -37, LAKE.position.x + 40, 30), far, M.PEDRA)
	_bank(w, Rect2(LAKE.end.x, -37, 40 - LAKE.end.x, 30), far, M.PEDRA)
	_bank(w, Rect2(LAKE.position.x, -37, LAKE.size.x, LAKE.position.y + 37), far, M.PEDRA)
	# rio: corre para +x; mais rápido no meio, raso nas margens (onde dá pé),
	# esteiras atrás da plataforma da ponte e da ilhota do moinho
	var river := _water(w, Rect2(-40, -7, 80, 14), Vector2(0.7, 0.0))
	var rm := river.material_override as ShaderMaterial
	rm.set_shader_parameter("channel", Vector2(0.0, 7.0))
	rm.set_shader_parameter("shallow_width", RIVER_WADE)
	var obs := PackedVector4Array([Vector4(6.2, -3.0, 0.9, 0), Vector4(6.2, 3.0, 0.9, 0), Vector4(2.4, -5.8, 0.7, 0),
		Vector4(2.4, 5.8, 0.7, 0), Vector4(MILL_X + 2.3, 0.6, 1.8, 0), Vector4(MILL_X + 0.6, -4.6, 0.6, 0),
		Vector4(-99, 0, 0, 0), Vector4(-99, 0, 0, 0)])
	rm.set_shader_parameter("obstacles", obs)
	rm.set_shader_parameter("obstacle_count", 6)
	_shallows(w)
	# leito fundo em todo o rio e no lago da cachoeira (ninguém cai no vazio)
	_static(w, Vector3(0, RIVER_DEEP_Y - 0.5, 0), Vector3(80, 1.0, 14))
	_static(w, Vector3(LAKE.get_center().x, RIVER_DEEP_Y - 0.5, LAKE.get_center().y), Vector3(LAKE.size.x, 1.0, LAKE.size.y))
	# a lagoa é rasa (o pé afunda; os peixes fogem)
	_static(w, Vector3(POND.get_center().x, -0.2 - 0.5, POND.get_center().y), Vector3(POND.size.x, 1.0, POND.size.y))
	var rip := Node3D.new()
	rip.set_script(Ripples)
	rip.name = "Rastros"
	rip.drift = Vector2(0.7 * 0.3, 0.0)    # na beira a correnteza é lenta
	w.add_child(rip)
	# lago: corre devagar para o rio; espuma na base da cachoeira
	var lake := _water(w, LAKE, Vector2(0.1, 0.25))
	var lm := lake.material_override as ShaderMaterial
	lm.set_shader_parameter("foam_center", Vector3(LAKE.get_center().x, WATER_Y, LAKE.position.y + 0.6))
	lm.set_shader_parameter("foam_radius", 2.6)
	lm.set_shader_parameter("sparkle_density", 0.1)

## Margem: caixa da linha d'água (-0.58) até o chão (0), com colisão.
func _bank(w: Node3D, r: Rect2, c: Color, mid: int) -> void:
	var center := Vector3(r.get_center().x, -0.29, r.get_center().y)
	_box(w, center, Vector3(r.size.x, 0.58, r.size.y), c, mid)
	_static(w, Vector3(center.x, -0.5, center.z), Vector3(r.size.x, 1, r.size.y))

func _water(w: Node3D, r: Rect2, flow: Vector2) -> MeshInstance3D:
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = r.size
	water.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = WATER_SHADER
	sm.set_shader_parameter("flow", flow)
	water.material_override = sm
	water.position = Vector3(r.get_center().x, WATER_Y, r.get_center().y)
	water.set_meta("ascii_material", M.AGUA)
	w.add_child(water)
	return water

## Penhasco com a cachoeira caindo no lago, o córrego no alto, respingos e névoa.
func _waterfall(w: Node3D) -> void:
	var cx := LAKE.get_center().x
	var face_z := LAKE.position.y         # a face do penhasco fica na borda norte do lago
	var top := 6.5
	var rock := Color(0.24, 0.25, 0.28)
	_natural = true
	_box(w, Vector3(cx, top * 0.5, face_z - 2.5), Vector3(LAKE.size.x, top, 5), rock, M.PEDRA_MACICA)
	_static(w, Vector3(cx, top * 0.5, face_z - 2.5), Vector3(LAKE.size.x, top, 5))
	# saliências na face, para a queda não ser um retângulo liso
	for sx in [-3.6, -2.4, 2.5, 3.7]:
		_box(w, Vector3(cx + sx, rng.randf_range(1.5, 4.5), face_z + 0.35), Vector3(1.4, rng.randf_range(2.0, 4.0), 0.9), rock.darkened(0.1), M.PEDRA_MACICA)
	_natural = false
	# córrego no alto do penhasco
	var stream := _water(w, Rect2(cx - 2.2, face_z - 5, 4.4, 5), Vector2(0.0, 1.4))
	stream.position.y = top + 0.02
	# a queda: quadrado vertical voltado para a câmera, desenhado em passagem
	var fall := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(4.4, top - WATER_Y)
	fall.mesh = q
	var fm := ShaderMaterial.new()
	fm.shader = WATERFALL_SHADER
	fm.set_shader_parameter("height_m", top - WATER_Y)
	fall.material_override = fm
	fall.position = Vector3(cx, (top + WATER_Y) * 0.5, face_z + 0.05)
	fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fall.set_meta("ascii_material", M.CACHOEIRA)
	w.add_child(fall)
	# respingos: gotas que sobem e caem na base
	var spray := _particles(w, "Respingos", 160, 1.1, Vector3(cx, WATER_Y + 0.15, face_z + 0.5), Vector3(2.0, 0.1, 0.4),
		Color(0.85, 0.92, 1.0), 0.05, false)
	var sp := spray.process_material as ParticleProcessMaterial
	sp.direction = Vector3(0, 1, 0.6)
	sp.spread = 35.0
	sp.initial_velocity_min = 1.5
	sp.initial_velocity_max = 3.2
	sp.gravity = Vector3(0, -7.0, 0)
	# névoa da queda: manchas grandes e fracas que sobem devagar
	var mist := _particles(w, "NevoaQueda", 26, 4.0, Vector3(cx, WATER_Y + 0.4, face_z + 1.2), Vector3(2.6, 0.3, 1.0),
		Color(0.7, 0.8, 0.9, 0.16), 1.4, true)
	var mp := mist.process_material as ParticleProcessMaterial
	mp.direction = Vector3(0, 1, 0.3)
	mp.initial_velocity_min = 0.2
	mp.initial_velocity_max = 0.5
	mp.gravity = Vector3.ZERO
	# brilhos (referência "Waterfall test"): pontos que acendem e apagam na
	# frente da queda e na espuma da base, como luz batendo nas gotas
	var glit := _particles(w, "BrilhoQueda", 90, 0.9, Vector3(cx, (top + WATER_Y) * 0.5, face_z + 0.6), Vector3(2.4, (top - WATER_Y) * 0.5, 0.6),
		Color(1.0, 1.0, 1.0), 0.07, false)
	var gm := glit.process_material as ParticleProcessMaterial
	gm.gravity = Vector3(0, -1.5, 0)
	gm.initial_velocity_min = 0.0
	gm.initial_velocity_max = 0.3
	glit.set_meta("ascii_material", M.CACHOEIRA)
	# espuma: um anel claro e mexido onde a queda bate na água
	var foam := _particles(w, "Espuma", 70, 1.6, Vector3(cx, WATER_Y + 0.08, face_z + 0.9), Vector3(2.4, 0.05, 0.7),
		Color(0.9, 0.95, 1.0, 0.5), 0.6, true)
	var fo := foam.process_material as ParticleProcessMaterial
	fo.gravity = Vector3.ZERO
	fo.direction = Vector3(0, 0, 1)
	fo.initial_velocity_min = 0.1
	fo.initial_velocity_max = 0.5

## Ponte e arena de Garran. A ponte (4,4 m) alarga no meio numa plataforma de
## 12 × 9 m sobre o rio: espaço para um chefe pesado e para ler os avisos dele
## (a câmera mostra ~14 m de largura). O mastro do estandarte fica no centro e é
## o marco visível de longe. Pilares quebrados nos cantos dão cobertura e
## leitura de escala. Ao norte, a grade levadiça só abre com Garran resolvido.
func _bridge(w: Node3D) -> void:
	var stone := Color(0.42, 0.44, 0.48)
	# tabuleiro: dois lances de ponte e a plataforma
	for seg in [Rect2(-2.2, ARENA.end.y, 4.4, 9.0 - ARENA.end.y), Rect2(-2.2, -9.0, 4.4, ARENA.position.y + 9.0), ARENA]:
		var r: Rect2 = seg
		var c := Vector3(r.get_center().x, 0.0, r.get_center().y)
		_box(w, c, Vector3(r.size.x, 0.6, r.size.y), stone, M.PEDRA)
		_static(w, c, Vector3(r.size.x, 0.6, r.size.y))
	# parapeitos só sobre o rio (|z| < 7): onde a ponte já está em terra, os
	# lados ficam abertos para descer e subir
	for z0 in [ARENA.end.y, -7.0]:
		var ln := 7.0 - ARENA.end.y
		for sx in [-2.3, 2.3]:
			var c := Vector3(sx, 0.6, z0 + ln * 0.5)
			_box(w, c, Vector3(0.35, 0.8, ln), stone.darkened(0.1), M.PEDRA)
			_static(w, c, Vector3(0.35, 1.6, ln))
	# rampa de pedra na cabeceira sul: o tabuleiro fica 30 cm acima do chão
	var ramp_len := 1.8
	var ang := atan2(DECK_Y, ramp_len)
	var ramp := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(4.4, 0.3, sqrt(ramp_len * ramp_len + DECK_Y * DECK_Y))
	rm.material = _mat(stone.darkened(0.05))
	ramp.mesh = rm
	var n := Vector3(0, cos(ang), sin(ang))
	ramp.position = Vector3(0, DECK_Y * 0.5, 9.0 + ramp_len * 0.5) - n * 0.15
	ramp.rotation.x = ang
	ramp.set_meta("ascii_material", M.PEDRA)
	w.add_child(ramp)
	var rb := StaticBody3D.new()
	var rcs := CollisionShape3D.new()
	var rbs := BoxShape3D.new()
	rbs.size = rm.size
	rcs.shape = rbs
	rb.add_child(rcs)
	rb.position = ramp.position
	rb.rotation = ramp.rotation
	w.add_child(rb)
	# mureta baixa em volta da plataforma, aberta onde os lances chegam
	var low := stone.darkened(0.15)
	for sx in [-1.0, 1.0]:
		var c := Vector3(sx * (ARENA.size.x * 0.5 - 0.2), 0.55, 0)
		_box(w, c, Vector3(0.4, 0.5, ARENA.size.y), low, M.PEDRA)
		_static(w, c, Vector3(0.4, 1.6, ARENA.size.y))
	for sz in [-1.0, 1.0]:
		for sx in [-1.0, 1.0]:
			var lw := ARENA.size.x * 0.5 - 2.5
			var c := Vector3(sx * (2.5 + lw * 0.5), 0.55, sz * (ARENA.size.y * 0.5 - 0.2))
			_box(w, c, Vector3(lw, 0.5, 0.4), low, M.PEDRA)
			_static(w, c, Vector3(lw, 1.6, 0.4))
	# pilares de arrimo sob a plataforma e sob os lances
	for z in [-6.8, ARENA.position.y + 1.0, ARENA.end.y - 1.0, 6.8]:
		_box(w, Vector3(0, -0.45, z), Vector3(3.6, 0.3, 1.4), stone.darkened(0.25), M.PEDRA)
	# pilares quebrados nos cantos (cobertura e escala)
	var hs := [1.6, 2.4, 1.1, 2.0]
	var k := 0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var pil := MeshInstance3D.new()
			_lp_seed += 1
			pil.mesh = LowPoly.drums(0.44, hs[k], stone.darkened(0.05), _lp_seed)
			pil.position = Vector3(sx * 4.3, DECK_Y + hs[k] * 0.5, sz * 2.9)
			pil.rotation.z = (k - 1.5) * 0.04
			pil.set_meta("ascii_material", M.PEDRA)
			w.add_child(pil)
			_static(w, pil.position, Vector3(0.8, hs[k], 0.8))
			k += 1
	# mastro do estandarte no centro: o marco da arena. É um nó próprio: o
	# estandarte cai dele e Garran o arranca na fase 2 (garran/brain.gd)
	var mast := Node3D.new()
	mast.name = "Mastro"
	mast.position = Vector3(0, DECK_Y, 0)
	w.add_child(mast)
	_box(mast, Vector3(0, 2.1, 0), Vector3(0.2, 4.2, 0.2), Color(0.35, 0.27, 0.2), M.MADEIRA)
	_box(mast, Vector3(0, 4.0, 0), Vector3(1.3, 0.1, 0.1), Color(0.35, 0.27, 0.2), M.MADEIRA)
	var flag := _box(mast, Vector3(0.0, 3.25, 0.02), Vector3(1.15, 1.5, 0.05), Color(0.45, 0.16, 0.14), M.ESTANDARTE)
	flag.name = "Estandarte"
	var col := StaticBody3D.new()
	col.name = "Colisao"
	var ccs := CollisionShape3D.new()
	var cbs := BoxShape3D.new()
	cbs.size = Vector3(0.3, 2.0, 0.3)
	ccs.shape = cbs
	ccs.position.y = 1.0
	col.add_child(ccs)
	mast.add_child(col)
	# grade levadiça entre a arena e a margem norte, com batentes de pedra
	var gate := Node3D.new()
	gate.set_script(Gate)
	gate.name = "GradeNorte"
	gate.boss_id = "garran"
	gate.position = Vector3(0, DECK_Y, -7.4)
	w.add_child(gate)
	for sx in [-2.7, 2.7]:
		_box(w, Vector3(sx, 1.9, -7.4), Vector3(0.7, 3.8, 0.8), stone.darkened(0.1), M.PEDRA_MACICA)
		_static(w, Vector3(sx, 1.9, -7.4), Vector3(0.7, 3.8, 0.8))
	_box(w, Vector3(0, 3.6, -7.4), Vector3(6.1, 0.6, 0.8), stone.darkened(0.1), M.PEDRA_MACICA)

func _city(w: Node3D) -> void:
	var wall := Color(0.30, 0.32, 0.36)
	# muralha com portão
	_box(w, Vector3(-11, 2.5, -10), Vector3(18, 5, 1.5), wall, M.PEDRA_MACICA)
	_box(w, Vector3(11, 2.5, -10), Vector3(18, 5, 1.5), wall, M.PEDRA_MACICA)
	_box(w, Vector3(0, 4.5, -10), Vector3(4, 1, 1.5), wall, M.PEDRA_MACICA)
	_merlons(w, Vector3(-11, 5.1, -10.45), 18, 0.5, wall)
	_merlons(w, Vector3(11, 5.1, -10.45), 18, 0.5, wall)
	# torreões dos dois lados do portão
	for sx in [-2.9, 2.9]:
		_box(w, Vector3(sx, 3.2, -10), Vector3(2.0, 6.4, 2.2), wall.darkened(0.05), M.PEDRA_MACICA)
		_tower_merlons(w, Vector3(sx, 6.45, -10), 2.0, wall.darkened(0.05))
	_box(w, Vector3(0, 2.0, -10.6), Vector3(4, 4, 0.2), Color(0.01, 0.01, 0.02), M.CEU)
	# a cidade está fechada neste capítulo: muralha e portão têm colisão
	_static(w, Vector3(0, 2.5, -10), Vector3(40, 5, 1.5))
	# casas e telhados
	for i in 14:
		var x := -26.0 + i * 4.0 + rng.randf_range(-0.6, 0.6)
		if absf(x) < 3.0 or x < -20.0:
			continue
		var h := rng.randf_range(3.5, 7.0)
		var z := -14.0 - rng.randf_range(0, 6)
		_box(w, Vector3(x, h * 0.5, z), Vector3(3.2, h, 3.2), Color(0.24, 0.25, 0.28), M.PEDRA_MACICA)
		_prism(w, Vector3(x, h + 0.9, z), Vector3(3.2, 1.8, 3.2), Color(0.2, 0.2, 0.23), M.PEDRA_MACICA)
		# janelas escuras (sem luz: a regra da luz guarda o âmbar para as habitadas)
		for wy in range(int(h / 2.2)):
			_box(w, Vector3(x + rng.randf_range(-0.7, 0.7), 1.6 + wy * 2.0, z + 1.62), Vector3(0.45, 0.7, 0.08), Color(0.02, 0.02, 0.03), M.SOMBRA)
		if rng.randf() < 0.5:
			_box(w, Vector3(x + 0.9, h + 1.5, z - 0.4), Vector3(0.5, 1.4, 0.5), Color(0.22, 0.22, 0.25), M.PEDRA_MACICA)
	# catedral partida
	_box(w, Vector3(-3, 7, -26), Vector3(9, 14, 8), Color(0.36, 0.38, 0.43), M.PEDRA_MACICA)
	_box(w, Vector3(-8.5, 10, -26), Vector3(3, 20, 3), Color(0.36, 0.38, 0.43), M.PEDRA_MACICA)
	_box(w, Vector3(2.5, 12, -26), Vector3(3, 24, 3), Color(0.36, 0.38, 0.43), M.PEDRA_MACICA)
	_pyramid(w, Vector3(2.5, 27, -26), Vector3(3.2, 6, 3.2), Color(0.33, 0.35, 0.4), M.PEDRA_MACICA)
	_tower_merlons(w, Vector3(-8.5, 20.05, -26), 3.0, Color(0.36, 0.38, 0.43))
	# rosácea apagada na fachada
	_box(w, Vector3(-3, 9.5, -21.9), Vector3(2.2, 2.2, 0.1), Color(0.03, 0.03, 0.04), M.SOMBRA)
	# torre com a luz habitada
	_box(w, Vector3(14, 6, -18), Vector3(2.6, 12, 2.6), Color(0.26, 0.27, 0.3), M.PEDRA_MACICA)
	_pyramid(w, Vector3(14, 13.2, -18), Vector3(3, 2.4, 3), Color(0.22, 0.22, 0.25), M.PEDRA_MACICA)
	# luz habitada de dono desconhecido: não aparece no reflexo
	var beacon := Node3D.new()
	beacon.set_script(LightBeacon)
	beacon.name = "LuzTorre"
	beacon.owner_id = "torre_arken"
	# torre de vigia baixa na margem: a luz fica a ~3,6 m da água, então ela e o
	# lugar onde estaria o reflexo cabem na mesma tela (a ausência é visível)
	_box(w, Vector3(5.5, 3.0, -8.4), Vector3(1.8, 6.0, 1.8), Color(0.28, 0.29, 0.32), M.PEDRA_MACICA)
	_pyramid(w, Vector3(5.5, 6.8, -8.4), Vector3(2.2, 1.6, 2.2), Color(0.22, 0.22, 0.25), M.PEDRA_MACICA)
	beacon.position = Vector3(5.5, 3.0, -7.35)
	w.add_child(beacon)
	# luz conhecida (lanterna na ponte): aparece no reflexo
	var lantern := Node3D.new()
	lantern.set_script(LightBeacon)
	lantern.name = "Lanterna"
	lantern.owner_id = "lanterna_ponte"
	lantern.known = true
	lantern.light_range = 3.0
	lantern.energy = 0.6
	lantern.position = Vector3(-6.45, 1.8, -2.5)
	w.add_child(lantern)
	_box(w, Vector3(-6.3, 1.05, -2.5), Vector3(0.12, 1.5, 0.12), Color(0.3, 0.25, 0.2), M.MADEIRA)

## Árvores: coníferas (cones empilhados) e copadas (cachos de esferas).
## As copas balançam com o vento (foliage.gdshader e o gêmeo de ID).
func _trees(w: Node3D) -> void:
	var spots: Array[Vector3] = []
	for i in 16:
		var p := Vector3(rng.randf_range(-38, 38), 0, rng.randf_range(12, 30))
		if absf(p.x) < 5.0 or PLATEAU.grow(2.5).has_point(Vector2(p.x, p.z)) or RAMP.grow(1.5).has_point(Vector2(p.x, p.z)):
			continue
		spots.append(p)
	# beira do lago, na margem norte
	spots.append_array([Vector3(-36.5, 0, -9), Vector3(-38.5, 0, -12), Vector3(-21.2, 0, -14.5)])
	var data := Image.create(64, 1, false, Image.FORMAT_RGBAF)
	for i in spots.size():
		var radius: float
		var height: float
		if i % 3 == 0:
			height = rng.randf_range(4.5, 7.0)
			radius = height * 0.26
			_conifer(w, spots[i], height)
		else:
			radius = rng.randf_range(1.3, 2.0)
			height = 2.4 + radius * 1.4
			_broadleaf(w, spots[i], radius)
		if i < 64:
			data.set_pixel(i, 0, Color(spots[i].x, spots[i].z, radius, height))
		Sound.add_point(self, "folhas", spots[i] + Vector3(0, height * 0.6, 0), radius)
	# sombras das copas na grama (grass.gdshader): a grama não recebe sombra
	# de luz (é desenhada sem iluminação), então a sombra é calculada lá
	RenderingServer.global_shader_parameter_set("ascii_trees", ImageTexture.create_from_image(data))
	RenderingServer.global_shader_parameter_set("ascii_tree_count", mini(spots.size(), 64))

const FOLHAGEM_CLARA := 21

## Moitas (densidade: a beira do rio, a lagoa e as bordas do campo com tufos
## verdes vivos, como as referências).
func _bushes(w: Node3D) -> void:
	var Bush := load("res://world/props/bush.gd")
	var brng := RandomNumberGenerator.new()
	brng.seed = 9101
	var placed := 0
	for i in 160:
		if placed >= 48:
			break
		var p := Vector2(brng.randf_range(-38.0, 38.0), brng.randf_range(7.8, 35.0))
		# perto da água e das bordas, longe da estrada e da arena
		var near_bank := p.y < 9.5
		var near_pond := POND.grow(2.2).has_point(p) and not POND.grow(0.4).has_point(p)
		var edge := absf(p.x) > 30.0
		if not (near_bank or near_pond or edge or brng.randf() < 0.18):
			continue
		if absf(p.x) < 3.2 or PLATEAU.grow(1.0).has_point(p) or RAMP.grow(1.0).has_point(p) or Rect2(-9, 8, 6, 5).has_point(p) \
				or Rect2(CHAPEL.x - 3.5, CHAPEL.z - 3.5, 7, 7).has_point(p):
			continue
		Bush.build(w, Vector3(p.x, ground_height(p) if ground_height(p) >= 0.0 else 0.0, p.y), brng.randf_range(0.7, 1.3), brng)
		placed += 1

func _trunk(t: Node3D, h: float, r: float) -> void:
	var bark := Color(0.22, 0.17, 0.12)
	var trunk := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r * 0.55
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 10
	cm.material = _mat(bark)
	trunk.mesh = cm
	trunk.position.y = h * 0.5
	trunk.set_meta("ascii_material", M.MADEIRA)
	t.add_child(trunk)
	# raízes: cones baixos abrindo do pé do tronco
	for k in 4:
		var a := k * TAU / 4.0 + rng.randf() * 0.5
		var root := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = r * 0.35
		rm.bottom_radius = r * 0.12
		rm.height = r * 2.6
		rm.material = _mat(bark.darkened(0.1))
		root.mesh = rm
		root.position = Vector3(cos(a) * r * 0.9, r * 0.35, sin(a) * r * 0.9)
		root.rotation = Vector3(sin(a) * 1.15, 0, -cos(a) * 1.15)
		root.set_meta("ascii_material", M.MADEIRA)
		t.add_child(root)

func _branch(t: Node3D, from: Vector3, to: Vector3, r: float) -> void:
	var b := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r * 0.5
	cm.bottom_radius = r
	cm.height = from.distance_to(to)
	cm.radial_segments = 6
	cm.material = _mat(Color(0.22, 0.17, 0.12))
	b.mesh = cm
	b.position = (from + to) * 0.5
	var up := (to - from).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	b.basis = Basis(side, up, side.cross(up)).orthonormalized()
	b.set_meta("ascii_material", M.MADEIRA)
	t.add_child(b)

func _crown(t: Node3D, mesh: PrimitiveMesh, pos: Vector3, c: Color, sway: float, mid := M.FOLHAGEM, c2 := Color(0, 0, 0)) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var sm := ShaderMaterial.new()
	sm.shader = FOLIAGE_SHADER
	sm.set_shader_parameter("albedo", c)
	sm.set_shader_parameter("albedo2", c2)
	sm.set_shader_parameter("sway", sway)
	mi.material_override = sm
	mi.position = pos
	mi.set_meta("ascii_material", mid)
	mi.set_meta("ascii_sway", sway)
	t.add_child(mi)

## Conífera: cinco camadas de cone, alternando o tom (escuro dentro, claro
## nas pontas), levemente tortas, com o topo fino.
func _conifer(w: Node3D, p: Vector3, h: float) -> void:
	var t := Node3D.new()
	t.position = p
	t.rotation.y = rng.randf() * TAU
	w.add_child(t)
	_trunk(t, h * 0.4, 0.2)
	var dark := Color(0.06, 0.14, 0.11)
	var light := Color(0.12, 0.24, 0.18)
	var tiers := 5
	for k in tiers:
		var f := float(k) / (tiers - 1)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = lerpf(1.55, 0.45, f) * h / 6.0
		cone.height = h * lerpf(0.34, 0.22, f)
		cone.radial_segments = 9
		var y := h * lerpf(0.32, 0.88, f)
		var light_tier := k % 2 == 1
		_crown(t, cone, Vector3(rng.randf_range(-0.06, 0.06), y, rng.randf_range(-0.06, 0.06)),
			light if light_tier else dark, 0.06 + f * 0.08, FOLHAGEM_CLARA if light_tier else M.FOLHAGEM)

## Copada: galhos saindo do tronco e uma copa em camadas: cachos grandes e
## escuros no miolo, cachos menores e claros nas pontas dos galhos e no topo.
func _broadleaf(w: Node3D, p: Vector3, r: float) -> void:
	var t := Node3D.new()
	t.position = p
	t.rotation.y = rng.randf() * TAU
	w.add_child(t)
	var th := 2.4
	_trunk(t, th, 0.28)
	# copas com cor (referência: a árvore vermelha do vídeo): verde, outono
	# vermelho ou ocre; cada uma com um tom claro para as folhas de cima
	var pals := [[Color(0.1, 0.24, 0.12), Color(0.2, 0.42, 0.2), Color(0.42, 0.62, 0.28)],
		[Color(0.3, 0.06, 0.05), Color(0.55, 0.12, 0.08), Color(0.85, 0.32, 0.14)],
		[Color(0.3, 0.2, 0.06), Color(0.55, 0.38, 0.1), Color(0.85, 0.66, 0.22)]]
	var pal: Array = pals[0] if rng.randf() < 0.55 else (pals[1] if rng.randf() < 0.6 else pals[2])
	var dark: Color = pal[0]
	var light: Color = pal[1]
	var hi: Color = pal[2]
	var core := SphereMesh.new()
	core.radius = r * 0.9
	core.height = r * 1.5
	core.radial_segments = 12
	core.rings = 6
	_crown(t, core, Vector3(0, th + r * 0.55, 0), dark, 0.08, M.FOLHAGEM, light)
	var n := 5
	for k in n:
		var a := k * TAU / n + rng.randf_range(-0.3, 0.3)
		var dirv := Vector3(cos(a), 0, sin(a))
		var tip := Vector3(0, th + rng.randf_range(0.2, 0.7), 0) + dirv * r * rng.randf_range(0.75, 1.05)
		_branch(t, Vector3(0, th - 0.4, 0), tip - Vector3(0, 0.15, 0), 0.08)
		var sm := SphereMesh.new()
		var rr := r * rng.randf_range(0.42, 0.6)
		sm.radius = rr
		sm.height = rr * 1.6
		sm.radial_segments = 10
		sm.rings = 5
		_crown(t, sm, tip + Vector3(0, rr * 0.3, 0), light.lightened(rng.randf_range(0.0, 0.1)), 0.13, FOLHAGEM_CLARA, hi)
	var top := SphereMesh.new()
	top.radius = r * 0.55
	top.height = r * 0.9
	_crown(t, top, Vector3(0, th + r * 1.2, 0), light.lightened(0.08), 0.16, FOLHAGEM_CLARA, hi)

## Poças: aparecem com o chão molhado (clima.wetness) e refletem como a água
## (material 22: reflexo planar deslocado para a altura do chão).
func _puddles(w: Node3D) -> void:
	var spots := [Vector3(0.4, 0, 12.5), Vector3(-2.2, 0, 15.0), Vector3(1.8, 0, 17.5), Vector3(-6.0, 0, 13.6),
		Vector3(-11.5, 0, 17.0), Vector3(-0.6, 0, 20.5), Vector3(5.0, 0, 14.0), Vector3(9.0, 0, 18.5)]
	for p in spots:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = rng.randf_range(0.5, 1.1)
		cm.bottom_radius = cm.top_radius
		cm.height = 0.01
		cm.radial_segments = 10
		mi.mesh = cm
		var sm := ShaderMaterial.new()
		sm.shader = WATER_SHADER
		sm.set_shader_parameter("flow", Vector2.ZERO)
		sm.set_shader_parameter("sparkle_density", 0.12)
		mi.material_override = sm
		mi.position = p + Vector3(0, 0.015, 0)
		mi.scale = Vector3(rng.randf_range(0.8, 1.6), 1, rng.randf_range(0.6, 1.1))
		mi.rotation.y = rng.randf() * TAU
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("ascii_material", 22)
		mi.add_to_group("poca")
		mi.set_meta("raio", cm.top_radius)
		mi.visible = false
		w.add_child(mi)

## Pedras na beira do lago e do rio.
func _rocks(w: Node3D) -> void:
	var spots := [
		Vector3(-32.4, -0.25, -12.3), Vector3(-23.7, -0.2, -12.0), Vector3(-31.0, -0.2, -7.4),
		Vector3(-24.5, -0.3, -7.6), Vector3(-12, -0.3, 7.3), Vector3(9, -0.3, 7.4), Vector3(20, -0.3, -7.3),
	]
	for p in spots:
		var mi := MeshInstance3D.new()
		_lp_seed += 1
		mi.mesh = LowPoly.rock(rng.randf_range(0.55, 0.95), Color(0.3, 0.31, 0.34), _lp_seed)
		mi.position = p
		mi.rotation.y = rng.randf() * TAU
		mi.scale = Vector3(1.0, 0.8, rng.randf_range(0.7, 1.2))
		mi.set_meta("ascii_material", M.PEDRA)
		w.add_child(mi)

## Partículas genéricas: quadradinhos voltados para a câmera.
func _particles(w: Node3D, nm: String, amount: int, life: float, pos: Vector3, extents: Vector3,
		c: Color, size: float, soft: bool) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.name = nm
	gp.amount = amount
	gp.lifetime = life
	gp.position = pos
	gp.preprocess = life
	gp.visibility_aabb = AABB(-extents - Vector3(6, 2, 6), extents * 2.0 + Vector3(12, 10, 12))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.75, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var ft := GradientTexture1D.new()
	ft.gradient = fade
	pm.color_ramp = ft
	gp.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = c
	if soft or c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if soft:
		m.albedo_texture = _soft_dot()
	q.material = m
	gp.draw_pass_1 = q
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(gp)
	return gp

var _soft_tex: Texture2D
func _soft_dot() -> Texture2D:
	if _soft_tex == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		_soft_tex = gt
	return _soft_tex

## Vaga-lumes sobre a grama, névoa rente ao rio e a lua (só aparece refletida:
## está atrás da cidade, fora do enquadramento da câmera de cima).
func _ambience(w: Node3D) -> void:
	var ff := _particles(w, "VagaLumes", 160, 7.0, Vector3(0, 0.9, 21), Vector3(38, 0.6, 13),
		Color(0.85, 1.0, 0.55), 0.06, false)
	var fp := ff.process_material as ParticleProcessMaterial
	fp.gravity = Vector3.ZERO
	fp.initial_velocity_min = 0.05
	fp.initial_velocity_max = 0.25
	fp.spread = 180.0
	fp.turbulence_enabled = true
	fp.turbulence_noise_strength = 0.6
	fp.turbulence_noise_scale = 3.0
	fp.turbulence_influence_min = 0.05
	fp.turbulence_influence_max = 0.15
	# névoa rente ao rio, só sobre a água: dois emissores, um de cada lado da
	# ponte. Sobre a pedra, cada partícula que nasce ou morre muda a mistura de
	# transparência de uma vez e acende uma faixa de células (medido no --flicker).
	for xr in [Vector2(-40.0, -9.0), Vector2(3.0, 34.0)]:
		var mist := _particles(w, "NevoaRio", 20, 9.0, Vector3((xr.x + xr.y) * 0.5, WATER_Y + 0.3, 0),
			Vector3((xr.y - xr.x) * 0.5, 0.15, 5), Color(0.55, 0.65, 0.78, 0.07), 3.0, true)
		var mp := mist.process_material as ParticleProcessMaterial
		mp.gravity = Vector3.ZERO
		mp.direction = Vector3(1, 0, 0.1)
		mp.spread = 15.0
		mp.initial_velocity_min = 0.2
		mp.initial_velocity_max = 0.45
	# lua: na direção em que o reflexo do rio aponta (42° acima, para trás da cidade)
	var moon := MeshInstance3D.new()
	moon.name = "Lua"
	var sm := SphereMesh.new()
	sm.radius = 1.3
	sm.height = 2.6
	# a lua com mares e crateras (referência: a lua refletida do vídeo, com textura)
	var mm := ShaderMaterial.new()
	mm.shader = load("res://world/props/moon.gdshader")
	sm.material = mm
	moon.mesh = sm
	var d := 60.0
	var pitch := deg_to_rad(42.0)
	moon.position = Vector3(4.0, WATER_Y + d * sin(pitch), -d * cos(pitch))
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moon.set_meta("ascii_no_twin", true)
	w.add_child(moon)
	# a lua está no infinito: acompanha Aren, então o reflexo dela aparece na
	# água onde ele estiver (rio, lagoa, poças)
	_moon_mesh = moon
	# câmera ortográfica: o reflexo da lua cai sobre o ponto da água de onde
	# ela foi posta (antes, a origem); agora 3,5 m à frente de Aren
	_moon_off = moon.position - Vector3(4.0, 0, 0) + Vector3(1.5, 0, -3.5)

func _grass(w: Node3D, aren: Node3D) -> void:
	var g := Node3D.new()
	g.set_script(GrassField)
	g.name = "Grama"
	g.area = Rect2(-40, 7.6, 80, 28)
	# caminho de terra até a ponte
	# caminho e rampa da ponte: lâmina balançando sobre a pedra muda o glifo da
	# célula de pedra (medido no --flicker), então a grama não encosta nela
	g.exclude.append(Rect2(-2.7, 7.6, 5.4, 3.8))
	g.exclude.append(Rect2(-1.4, 11.4, 2.8, 1.0))
	# Estrada de Veyr: a grama segue a curva da estrada (não um retângulo)
	g.edge_fn = func(p: Vector2) -> float:
		if p.y < 11.0 or p.y > 36.5:
			return 99.0
		var dx := absf(p.x - sin(p.y * 0.11) * 0.8)
		# estrada militar abandonada: dois sulcos de roda e capim no meio
		if dx < 0.36:
			return 0.6 - dx
		return dx - 1.25
	for r in _scorch:
		g.exclude.append(r)                          # terra queimada
	g.exclude.append(POND.grow(0.1))
	# a grama segue o chão: sobe a rampa, cobre o platô e o alto das bordas
	g.area = Rect2(-47, 7.6, 94, 28)
	g.height_fn = ground_height
	g.follow_window = 64.0
	g.exclude.append(Rect2(-8.6, 8.0, 5.2, 4.6))  # abrigo
	# os Campos de Veyr se recuperando da batalha (pedido do usuário: "mais
	# destruído do que bonito"): capim seco e apagado, quase sem flores, e
	# papoulas vermelhas só perto das covas e crateras
	g.colors.assign([Color(0.4, 0.42, 0.26), Color(0.48, 0.46, 0.28), Color(0.3, 0.36, 0.22), Color(0.36, 0.4, 0.3),
		Color(0.5, 0.44, 0.3), Color(0.26, 0.32, 0.22)].map(func(c): return (c as Color).srgb_to_linear()))
	g.roses = false
	g.flower_ratio = 0.012
	g.flower_colors.assign([Color(0.75, 0.72, 0.62)])
	var pops: Array = [Vector3(-10.0, 31.0, 3.5), Vector3(-15.0, 27.5, 2.0)]
	for sc in _scorch:
		var rr: Rect2 = sc
		if rr.size.x > 1.5:
			pops.append(Vector3(rr.get_center().x, rr.get_center().y, rr.size.x * 1.2))
	g.poppy_spots = pops
	# a grama da Estrada de Veyr (ao sul da ravina), pelo relevo de lá
	var gv := Node3D.new()
	gv.set_script(load("res://world/greybox/veyr_grass.gd"))
	gv.name = "GramaVeyr"
	gv.height_fn = _veyr.grass_height
	gv.target = aren
	w.add_child(gv)
	# juncos em volta da lagoa: lâminas longas, escuras e mais retas
	var reeds := Node3D.new()
	reeds.set_script(GrassField)
	reeds.name = "Juncos"
	reeds.area = POND.grow(1.2)
	reeds.exclude.append(POND.grow(-0.2))
	reeds.exclude.append(Rect2(POND.position.x - 1.3, POND.get_center().y - 0.9, 3.0, 1.8))  # entrada do píer
	reeds.density = 34.0
	reeds.blade_length = Vector2(0.7, 1.3)
	reeds.max_lean = 0.22
	reeds.flower_ratio = 0.0
	reeds.trample = false
	reeds.patches = false
	reeds.puddle_gaps = false
	reeds.colors.assign([Color(0.25, 0.32, 0.2), Color(0.35, 0.36, 0.2), Color(0.2, 0.3, 0.26)])
	reeds.seed = 23
	reeds.set_meta("ascii_material", M.VEGETACAO)
	w.add_child(reeds)
	g.clear_target = aren
	g.set_meta("ascii_material", M.VEGETACAO)
	w.add_child(g)

## Limites invisíveis: beiras do rio (menos a ponte), do lago, da lagoa (menos
## o píer), as laterais do píer e as bordas do mapa. Sem eles Aren caía no rio.
func _bounds(w: Node3D) -> void:
	# Sem paredes invisíveis (pedido do usuário): rio, lago da cachoeira e lagoa
	# têm leito em toda parte; o que segura Aren é a correnteza (_wade_and_current),
	# a queda d'água, ou coisa que se vê (o entulho na beira da ilhota, a rocha).
	var walls := []
	for r in walls:
		var rr: Rect2 = r
		_static(w, Vector3(rr.get_center().x, 1.5, rr.get_center().y), Vector3(maxf(rr.size.x, 0.1), 3.0, maxf(rr.size.y, 0.1)))
	# bordas do mapa: geografia, não parede invisível (world/props/borders.gd).
	# Paredões a oeste, leste e norte (atrás da cidade); ao sul, do lado da
	# câmera, a beira de uma ravina, e a estrada de onde Aren veio desmoronada.
	if _greybox:
		for r in [Rect2(-40.3, -37, 0.3, 74), Rect2(40, -37, 0.3, 74), Rect2(-40, 37, 37, 0.3), Rect2(3, 37, 37, 0.3)]:
			var rr: Rect2 = r
			_static(w, Vector3(rr.get_center().x, 1.5, rr.get_center().y), Vector3(maxf(rr.size.x, 0.1), 3.0, maxf(rr.size.y, 0.1)))
		return
	var rock := Color(0.27, 0.28, 0.31)
	# oeste e leste: faixas de terreno alto em estratos, com a grama do campo
	# por cima (ground_height) e a serra atrás; sobre o rio, só rocha (garganta)
	var ground := Color(0.03, 0.075, 0.06)
	var strata := Color(0.56, 0.51, 0.44)     # pedra clara em camadas (as referências)
	_ridges.append(Borders.ridge(w, Vector3(-40, 0, 37), Vector3(-40, 0, 7.4), Vector3(-1, 0, 0), strata, PENHASCO, ground, M.VEGETACAO, 31))
	_ridges.append(Borders.ridge(w, Vector3(-40, 0, -7.4), Vector3(-40, 0, -37), Vector3(-1, 0, 0), strata, PENHASCO, ground, M.VEGETACAO, 33))
	_ridges.append(Borders.ridge(w, Vector3(40, 0, 7.4), Vector3(40, 0, 37), Vector3(1, 0, 0), strata, PENHASCO, ground, M.VEGETACAO, 35))
	# nordeste: a faixa alta só até z -23; dali para o rio abre a passagem da
	# estrada para Lúmen (o terreno contínuo segue em chunks: world/stream/)
	_ridges.append(Borders.ridge(w, Vector3(40, 0, -37), Vector3(40, 0, -23), Vector3(1, 0, 0), strata, PENHASCO, ground, M.VEGETACAO, 37))
	Borders.cliff(w, Vector3(-40, 0, 7.4), Vector3(-40, 0, -7.4), Vector3(-1, 0, 0), rock, M.PEDRA, 3)
	Borders.cliff(w, Vector3(40, 0, -7.4), Vector3(40, 0, 7.4), Vector3(1, 0, 0), rock, M.PEDRA, 5)
	Borders.cliff(w, Vector3(-40, 0, -37), Vector3(40, 0, -37), Vector3(0, 0, -1), rock, M.PEDRA, 7, 7.0, 12.0)
	# a ravina passa um pouco por baixo das faixas oeste/leste: as duas bordas
	# se sobrepõem nos cantos em vez de deixar uma quina quadrada aberta.
	# a ravina é cortada pela ponte natural da Estrada de Veyr (x ±3): o
	# caminho de onde Aren vem continua ao sul (world/greybox/estrada_veyr.gd)
	Borders.ravine(w, Vector3(-48, 0, 37), Vector3(-3.0, 0, 37), Vector3(0, 0, 1), rock, M.PEDRA, 9)
	Borders.ravine(w, Vector3(3.0, 0, 37), Vector3(48, 0, 37), Vector3(0, 0, 1), rock, M.PEDRA, 10)

## Abrigo antes da ponte: o descanso antes do clímax (skill de level design:
## descanso antes de cada pico). Fogueira baixa, toras, saco de dormir, fumaça.
func _rest_area(w: Node3D) -> void:
	var c := Vector3(-6.0, 0, 10.3)
	for i in 8:
		var a := i * TAU / 8.0
		var st := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.16
		sm.height = 0.2
		sm.radial_segments = 8
		sm.rings = 4
		sm.material = _mat(Color(0.3, 0.3, 0.32))
		st.mesh = sm
		st.position = c + Vector3(cos(a) * 0.55, 0.05, sin(a) * 0.55)
		st.set_meta("ascii_material", M.PEDRA)
		w.add_child(st)
	# brasas: material próprio, claro e alaranjado
	for i in 5:
		var e := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.09
		em.height = 0.12
		var m := _mat(Color(1.0, 0.4, 0.12), 0.9, 2.0)
		em.material = m
		e.mesh = em
		e.position = c + Vector3(rng.randf_range(-0.25, 0.25), 0.04, rng.randf_range(-0.25, 0.25))
		e.set_meta("ascii_material", M.BRASA)
		w.add_child(e)
	Sound.add_point(self, "fogo", c, 0.4)
	var rp := Node3D.new()
	rp.set_script(load("res://world/props/rest_point.gd"))
	rp.name = "Descanso"
	rp.position = c
	w.add_child(rp)
	var fire := OmniLight3D.new()
	fire.name = "Fogueira"
	fire.light_color = Color(1.0, 0.55, 0.25)
	fire.light_energy = 0.7
	fire.omni_range = 4.5
	fire.position = c + Vector3(0, 0.5, 0)
	w.add_child(fire)
	# toras para sentar e o saco de dormir
	for t in [[Vector3(-1.2, 0.15, 0.2), 0.3], [Vector3(0.4, 0.15, -1.1), 1.4]]:
		var log := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.16
		cm.bottom_radius = 0.17
		cm.height = 1.3
		cm.material = _mat(Color(0.25, 0.18, 0.12))
		log.mesh = cm
		log.position = c + t[0]
		log.rotation = Vector3(0, t[1], PI / 2)
		log.set_meta("ascii_material", M.MADEIRA)
		w.add_child(log)
	_box(w, c + Vector3(1.3, 0.05, 0.6), Vector3(0.7, 0.1, 1.8), Color(0.35, 0.3, 0.24), M.MADEIRA, 0.4)
	var smoke := _particles(w, "Fumaca", 18, 5.0, c + Vector3(0, 0.6, 0), Vector3(0.15, 0.1, 0.15),
		Color(0.5, 0.52, 0.56, 0.1), 0.9, true)
	var sp := smoke.process_material as ParticleProcessMaterial
	sp.direction = Vector3(0.2, 1, 0)
	sp.spread = 12.0
	sp.initial_velocity_min = 0.4
	sp.initial_velocity_max = 0.7
	sp.gravity = Vector3(0.25, 0.1, 0)

## Baús: um por desvio opcional, mais o do abrigo (suprimento antes do chefe)
## e o da margem norte (recompensa depois do chefe). A tabela de onde cada item
## está fica em ponte_arken_layout.gd (Layout.ROOMS[...].grants).
func _chests(w: Node3D) -> void:
	var spots := {
		"carta_sem_destinatario": [Vector3(POND.position.x + 4.6, 0.02, POND.get_center().y), -PI / 2],  # ponta do píer
		"pedra_amolar": [Vector3(-21.5, 0, 22.5), 0.4],            # no bosque oeste
		"bandagens": [Vector3(-7.9, 0, 9.2), 0.9],                 # no abrigo
		"correia_reforcada": [Vector3(-21.6, 0, -11.2), 0.0],      # beira do lago da cachoeira
	}
	for id in spots:
		var ch := Node3D.new()
		ch.set_script(Chest)
		ch.name = "Bau_" + id
		ch.item_id = id
		ch.position = spots[id][0]
		ch.rotation.y = spots[id][1]
		w.add_child(ch)

## Regiões do grafo do nível (ponte_arken_layout.gd). Cada uma anuncia o lugar
## na primeira entrada; a arena anuncia o chefe.
func _regions(w: Node3D) -> void:
	for id in Layout.ROOMS:
		var r: Dictionary = Layout.ROOMS[id]
		var a := Area3D.new()
		a.set_script(RegionArea)
		a.name = "Regiao_" + id
		a.room_id = id
		a.title = r.title
		var rect: Rect2 = r.rect
		a.size = Vector3(rect.size.x, 4.0, rect.size.y)
		a.position = Vector3(rect.get_center().x, -0.5, rect.get_center().y)
		a.boss_id = r.get("boss", "")
		w.add_child(a)

## Inimigos: dois desertores no caminho do bosque (M5: lutar contra dois ao
## mesmo tempo) e Garran na arena da ponte.
const Brain := preload("res://actors/enemies/desertor/brain.gd")
const GarranBrain := preload("res://actors/bosses/garran/brain.gd")

func _fighter(w: Node3D, nm: String, pos: Vector3, look: Dictionary, atks: Array, stats: Dictionary, scale := 1.0, radius := 0.35) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.name = nm
	body.set_script(load("res://actors/aren/aren.gd"))
	body.is_player = false
	body.aparencia = look
	var list: Array[AttackData] = []
	for a in atks:
		list.append(load("res://combat/attack_data/%s.tres" % a))
	body.ataques = list
	body.stats = stats
	body.model_scale = scale
	body.walk_speed = 2.2
	body.run_speed = 4.0
	body.position = pos
	body.add_to_group("inimigo")
	body.add_to_group("ascii_halo")
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = radius
	cap.height = 1.8 * scale
	cs.shape = cap
	cs.position.y = 0.9 * (scale - 1.0)
	body.add_child(cs)
	w.add_child(body)
	return body

func _enemies(w: Node3D) -> void:
	var desertor := {
		"material": 18, "cruz": false, "carta": false, "escudo_costas": false, "elmo": "chapeu",
		"capa_comprimento": [0.3, 0.28, 0.22, 0.16],
		"cores": {"WHITE": Color(0.42, 0.38, 0.3), "CAPE": Color(0.3, 0.26, 0.2), "PLATE": Color(0.28, 0.27, 0.25)},
	}
	var atks := ["desertor_corte", "desertor_estocada", "desertor_chute"]
	var st := {"vida_max": 80.0, "equilibrio_max": 35.0, "estamina_max": 0.0}
	var nd := 0
	for p in [Vector3(-15.0, 1.2, 19.0), Vector3(-17.5, 1.2, 21.5)]:
		nd += 1
		var d := _fighter(w, "Desertor%d" % nd, p, desertor, atks, st)
		d.rotation.y = randf() * TAU
		var b := Node.new()
		b.set_script(Brain)
		b.name = "Cerebro"
		b.add_to_group("cerebro_inimigo")
		d.add_child(b)
	var garran_look := {
		"material": 20, "carta": false, "escudo_costas": false, "escudo_braco": true,
		"cores": {"WHITE": Color(0.5, 0.46, 0.38), "PLATE": Color(0.22, 0.22, 0.24), "CAPE": Color(0.35, 0.1, 0.08)},
	}
	var g := _fighter(w, "Garran", Vector3(0, DECK_Y + 1.2 * 1.25, -3.2),
		garran_look, ["garran_corte", "garran_investida", "garran_golpe_cima", "garran_varredura"],
		{"vida_max": 650.0, "equilibrio_max": 140.0, "estamina_max": 0.0, "regen_equilibrio": 14.0}, 1.25, 0.45)
	g.rotation.y = PI
	g.walk_speed = 2.0
	var gb := Node.new()
	gb.set_script(GarranBrain)
	gb.name = "Cerebro"
	gb.arena = ARENA
	gb.mast = w.get_node("Mastro")  # antes de entrar na árvore: o _ready precisa dele
	g.add_child(gb)
	gb.add_to_group("cerebro_inimigo")

## Cutscene da chegada ao capítulo 1: plano aberto do campo de batalha, a
## câmera passa pelos restos da luta e desce até Aren, que vem andando pela
## Estrada de Veyr. (Esc pula.)
func arrival_cutscene(aren: Node3D) -> void:
	await get_tree().create_timer(0.6).timeout
	var cs: Node = CutsceneScript.new()
	add_child(cs)
	# Aren só anda no último plano (a câmera desce até ele na estrada)
	get_tree().create_timer(7.2).timeout.connect(func():
		if is_instance_valid(aren):
			aren.scripted = true
			aren.scripted_dir = Vector2(0, -1))
	# a estrada de volta: o vale pela frente, o desmoronamento atrás
	var sz := EstradaVeyr.START_Z
	await cs.play([
		{"at": Vector3(EstradaVeyr.road_x(sz - 22.0), 0.0, sz - 22.0), "size": 26.0, "pitch": 32.0, "dur": 0.0, "hold": 3.2,
			"line": ["", "Estrada de Veyr. A guerra acabou há dois anos. A estrada ainda não sabe."]},
		{"at": Vector3(EstradaVeyr.road_x(sz - 8.0), 0.0, sz - 8.0), "size": 13.0, "pitch": 36.0, "dur": 3.5, "hold": 1.2},
		{"at": aren, "size": 8.0, "pitch": 42.0, "dur": 3.0, "hold": 2.6,
			"line": ["", "Ano 16. A carta chegou há um ano, quando ele já estava longe demais para responder."]},
	], false)
	aren.scripted_dir = Vector2.ZERO
	aren.scripted = false
	cs.queue_free()

## Onde Aren chega no capítulo 1 (vindo do prólogo ou de um jogo novo): fim
## sul da Estrada de Veyr, junto do desmoronamento. O início direto na ponte
## (0, 1.2, 10.5) fica só para testes e capturas.
var ARRIVAL: Vector3 = EstradaVeyr.start()

## Aren: cápsula de colisão; o modelo de cruzado e a animação ficam em
## actors/aren/ (aren_model.gd e aren.gd).
func _aren(w: Node3D) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.name = "Aren"
	body.set_script(load("res://actors/aren/aren.gd"))
	body.position = Vector3(0, 1.2, 10.5)
	body.rotation.y = 2.5  # de frente para a câmera, olhando para a esquerda
	# espada de duas mãos: bainha nas costas e a carta numa bolsa no cinto
	body.aparencia = {"bainha": true, "carta_no_cinto": true}
	body.set_meta("ascii_material", M.PERSONAGEM)
	body.add_to_group("ascii_halo")
	body.add_to_group("jogador")
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	body.add_child(cs)
	w.add_child(body)
	return body

# ---------- depuração (teclas F: J, K e L são do combate)
# F5: próximo clima · F6: raio · F7: dono da luz da torre conhecido ·
# F8 ou G: Garran resolvido · T / Shift+T: hora
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var sky := find_child("Tempo", false, false)
	var weather := find_child("Clima", false, false)
	match event.physical_keycode:
		KEY_T:
			sky.hour = fposmod(sky.hour + (-1.0 if event.shift_pressed else 1.0), 24.0)
		KEY_F5:
			weather.set_estado(weather.estado + 1)
		KEY_F6:
			weather.strike()
		KEY_F7:
			Events.light_owner_known.emit("torre_arken")
		KEY_F8, KEY_G:
			Events.boss_resolved.emit("garran", "derrotado")

# ---------- cartografia: ruínas da Ponte do Moinho e o soldado ferido
const MapPoint := preload("res://world/props/map_point.gd")
const Ford := preload("res://world/props/ford.gd")
const Interactable := preload("res://world/props/interactable.gd")
const MILL_X := 21.0
## O vau corre ao lado do pilar caído, a oeste dele.
const FORD_X := MILL_X - 1.3

## Ruínas da Ponte do Moinho, no rio a leste: uma ilhota com os pilares da
## ponte velha. Só se chega pelo vau (as pedras do fundo), que o soldado ferido
## relata. É a ponte que o mapa antigo de Aren e Mara ainda mostra inteira.
func _mill_ruins(w: Node3D) -> void:
	var stone := Color(0.56, 0.54, 0.5)
	var isle := Vector3(MILL_X, -0.3, 0.6)
	# ilhota: contorno torto, paredes em estratos até o fundo do rio (material de
	# penhasco) e topo de musgo; antes era um rochedo escuro de cubos que, visto
	# do raso, parecia um bloco preto
	var outline := PackedVector2Array()
	var tops := PackedFloat32Array()
	var irng := RandomNumberGenerator.new()
	irng.seed = 77
	for i in 22:
		var a := TAU * i / 22.0
		var c := cos(a)
		var sn := sin(a)
		var e := 3.0
		var rad := pow(pow(absf(c) / 2.35, e) + pow(absf(sn) / 2.15, e), -1.0 / e) * (1.0 + 0.07 * sin(a * 4.0 + 0.7) + irng.randf_range(-0.03, 0.03))
		outline.append(Vector2(MILL_X, 0.6) + Vector2(c, sn) * rad)
		tops.append(0.0)
	var iw := MeshInstance3D.new()
	iw.mesh = LowPoly.strata_walls(outline, tops, RIVER_DEEP_Y, Color(0.58, 0.53, 0.46), 771)
	iw.set_meta("ascii_material", PENHASCO)
	w.add_child(iw)
	var itop := MeshInstance3D.new()
	itop.mesh = LowPoly.cap(outline, tops, Color(0.26, 0.3, 0.2))
	itop.set_meta("ascii_material", FOLHAGEM_CLARA)
	w.add_child(itop)
	var moss := MeshInstance3D.new()
	moss.mesh = LowPoly.turf(Vector3(3.4, 0.25, 3.0), Color(0.24, 0.32, 0.18), 772)
	moss.position = Vector3(MILL_X + 0.3, 0.02, 0.4)
	moss.set_meta("ascii_material", FOLHAGEM_CLARA)
	w.add_child(moss)
	# colisão: só o tampo (a parede e a beirada não seguram ninguém; quem chega
	# pelo vau sobe direto, e em volta há o entulho e a correnteza)
	var ib := StaticBody3D.new()
	for msh in [itop.mesh]:
		var ics := CollisionShape3D.new()
		ics.shape = (msh as ArrayMesh).create_trimesh_shape()
		ib.add_child(ics)
	w.add_child(ib)
	_static(w, isle + Vector3(0, -0.2, 0), Vector3(4.0, 1.0, 3.6))
	# beira da ilhota: entulho da ponte velha (pedras de verdade, com colisão),
	# com a abertura do vau ao sul. Nada de mureta invisível.
	var per := []
	for i in 24:
		var t := float(i) / 24.0
		var p: Vector2
		var r := MILL_ISLET
		if t < 0.25:
			p = Vector2(lerpf(r.position.x, r.end.x, t * 4.0), r.position.y)
		elif t < 0.5:
			p = Vector2(r.end.x, lerpf(r.position.y, r.end.y, (t - 0.25) * 4.0))
		elif t < 0.75:
			p = Vector2(lerpf(r.end.x, r.position.x, (t - 0.5) * 4.0), r.end.y)
		else:
			p = Vector2(r.position.x, lerpf(r.end.y, r.position.y, (t - 0.75) * 4.0))
		if p.y > r.end.y - 0.1 and absf(p.x - FORD_X) < 0.9:
			continue
		per.append(p)
	for p in per:
		_lp_seed += 1
		var rk := MeshInstance3D.new()
		var rr := rng.randf_range(0.35, 0.55)
		rk.mesh = LowPoly.rock(rr, Color(0.4, 0.4, 0.42), _lp_seed, 0.3)
		rk.position = Vector3(p.x, 0.0, p.y)
		rk.rotation.y = rng.randf() * TAU
		rk.set_meta("ascii_material", M.PEDRA)
		w.add_child(rk)
		_static(w, Vector3(p.x, 0.4, p.y), Vector3(rr * 1.7, 0.8, rr * 1.7))
	# pilares quebrados e um pedaço do tabuleiro caído
	for z in [-4.6, 0.2, 4.8]:
		var h := 2.2 if z == 0.2 else 1.1
		_box(w, Vector3(MILL_X, -0.6 + h * 0.5, z), Vector3(1.2, h, 1.0), stone.darkened(0.15), M.PEDRA)
	var deck := _box(w, Vector3(MILL_X + 0.8, 0.15, -0.9), Vector3(2.6, 0.25, 1.6), stone, M.PEDRA)
	deck.rotation = Vector3(0.12, 0.3, -0.18)
	# o vau: pedras da ponte caída, da margem sul até a ilhota, ao lado do
	# pilar (aparecem quando o soldado conta do vau; atravessa-se andando)
	var ford := Node3D.new()
	ford.set_script(Ford)
	ford.name = "Vau"
	ford.from = Vector3(FORD_X, 0, 7.0 - RIVER_SHALLOW - 0.15)
	# termina já em cima da ilhota (passa por cima da beirada de capim dela)
	ford.to = Vector3(FORD_X, 0, 1.7)
	ford.start_y = RIVER_BED_Y + 0.25
	ford.top_y = 0.06
	_ford = ford
	w.add_child(ford)
	var mp := Node3D.new()
	mp.set_script(MapPoint)
	mp.name = "RegistroMoinho"
	mp.entry_id = &"ruinas_moinho"
	mp.knot = "cap1_registro_moinho"
	mp.position = Vector3(MILL_X - 0.6, 1.0, -0.2)
	w.add_child(mp)

func _plateau(w: Node3D) -> void:
	var rock := Color(0.56, 0.51, 0.44)
	var ground := Color(0.03, 0.075, 0.06)
	var outline := plateau_outline()
	var tops := PackedFloat32Array()
	for i in outline.size():
		tops.append(PLATEAU_H)
	var walls := MeshInstance3D.new()
	walls.mesh = LowPoly.strata_walls(outline, tops, -0.4, rock, 404)
	walls.set_meta("ascii_material", PENHASCO)
	w.add_child(walls)
	var top := MeshInstance3D.new()
	top.mesh = LowPoly.cap(outline, tops, ground)
	top.set_meta("ascii_material", M.VEGETACAO)
	w.add_child(top)
	# rampa de capim no sudoeste: sobe do campo até o alto
	# chega à altura do alto em RAMP_TOP_X, antes da beira do platô (sem degrau)
	var foot := PackedVector2Array([RAMP.position, Vector2(RAMP_TOP_X, RAMP.position.y), Vector2(RAMP.end.x, RAMP.position.y),
		RAMP.end, Vector2(RAMP_TOP_X, RAMP.end.y), Vector2(RAMP.position.x, RAMP.end.y)])
	var ftops := PackedFloat32Array([0.0, PLATEAU_H, PLATEAU_H, PLATEAU_H, PLATEAU_H, 0.0])
	var rw := MeshInstance3D.new()
	rw.mesh = LowPoly.strata_walls(foot, ftops, -0.4, rock, 405)
	rw.set_meta("ascii_material", PENHASCO)
	w.add_child(rw)
	var rt := MeshInstance3D.new()
	rt.mesh = LowPoly.cap(foot, ftops, ground)
	rt.set_meta("ascii_material", M.VEGETACAO)
	w.add_child(rt)
	var body := StaticBody3D.new()
	body.name = "Plato"
	for msh in [walls.mesh, top.mesh, rt.mesh]:
		var cs := CollisionShape3D.new()
		cs.shape = (msh as ArrayMesh).create_trimesh_shape()
		body.add_child(cs)
	w.add_child(body)
	# pedras caídas em volta da base
	var normals := LowPoly._vertex_normals(outline)
	for i in outline.size():
		if i % 2 == 0 and rng.randf() < 0.7:
			var p := outline[i] + normals[i] * rng.randf_range(0.3, 1.0)
			if RAMP.grow(0.5).has_point(p):
				continue
			_lp_seed += 1
			var rk := MeshInstance3D.new()
			rk.mesh = LowPoly.rock(rng.randf_range(0.2, 0.55), rock.darkened(0.1), _lp_seed, 0.4)
			rk.position = Vector3(p.x, 0.0, p.y)
			rk.rotation.y = rng.randf() * TAU
			rk.set_meta("ascii_material", M.PEDRA)
			w.add_child(rk)
	# pinheiros, marco de pedras empilhadas e o baú no alto
	for p in [Vector3(35.0, 0, 16.5), Vector3(35.6, 0, 19.5), Vector3(30.2, 0, 15.6), Vector3(34.8, 0, 25.0)]:
		_lp_seed += 1
		var pt := MeshInstance3D.new()
		pt.mesh = LowPoly.pine(rng.randf_range(4.0, 6.0), Color(0.2, 0.42, 0.22), _lp_seed)
		pt.position = p + Vector3(0, PLATEAU_H, 0)
		pt.set_meta("ascii_material", M.FOLHAGEM)
		w.add_child(pt)
		_static(w, pt.position + Vector3(0, 1.0, 0), Vector3(0.5, 2.0, 0.5))
	for k in 4:
		_lp_seed += 1
		var st := MeshInstance3D.new()
		st.mesh = LowPoly.rock(0.42 - k * 0.08, Color(0.45, 0.44, 0.42), _lp_seed, 0.5)
		st.position = Vector3(31.0, PLATEAU_H + 0.12 + k * 0.3, 18.0)
		st.rotation.y = k * 1.3
		st.set_meta("ascii_material", M.PEDRA)
		w.add_child(st)
	_static(w, Vector3(31.0, PLATEAU_H + 0.6, 18.0), Vector3(0.8, 1.2, 0.8))
	var ch := Node3D.new()
	ch.set_script(Chest)
	ch.name = "Bau_moedas"
	ch.item_id = "moedas"
	ch.position = Vector3(33.0, PLATEAU_H, 22.5)
	ch.rotation.y = -0.6
	w.add_child(ch)

## O homem na estrada (roteiro, Cap. 1, Cena 1): sentado contra uma pedra,
## uma flecha na lateral.
func _soldier(w: Node3D) -> void:
	var rock := MeshInstance3D.new()
	var rm := SphereMesh.new()
	rm.radius = 0.7
	rm.height = 1.0
	rm.material = _mat(Color(0.32, 0.32, 0.34))
	rock.mesh = rm
	rock.position = Vector3(5.6, 0.2, 14.4)
	rock.set_meta("ascii_material", M.PEDRA)
	w.add_child(rock)
	_static(w, rock.position, Vector3(1.2, 1.0, 1.0))
	var s := CharacterBody3D.new()
	s.name = "SoldadoFerido"
	s.set_script(load("res://actors/aren/aren.gd"))
	s.is_player = false
	s.combat_enabled = false
	s.aparencia = {"material": 24, "elmo": "chapeu", "cruz": false, "carta": false, "escudo_costas": false, "capa": false,
		"cores": {"WHITE": Color(0.45, 0.4, 0.32), "MAIL": Color(0.5, 0.48, 0.44), "PLATE": Color(0.3, 0.28, 0.25)}}
	s.position = Vector3(5.5, 1.2, 13.5)
	s.rotation.y = PI * 0.85
	s.add_to_group("ascii_halo")
	var cs := CollisionShape3D.new()
	cs.shape = CapsuleShape3D.new()
	s.add_child(cs)
	w.add_child(s)
	s.set_cutscene.call_deferred(true, &"sentado")
	var talk := Node3D.new()
	talk.set_script(Interactable)
	talk.name = "Falar"
	talk.knot = "cap1_soldado"
	talk.prompt = "falar com o soldado"
	talk.reach = 1.6
	s.add_child(talk)

# ---------- M7: mundo que muda (arquitetura.md §5)
const WorldLabel := preload("res://world/props/world_label.gd")
const CHAPEL := Vector3(10.0, 0, 29.0)

func _variant(w: Node3D, nm: String, cond: String, at := Vector3.ZERO) -> Node3D:
	var v := Node3D.new()
	v.set_script(WorldVariant)
	v.name = nm
	v.condition = cond
	v.position = at
	w.add_child(v)
	return v

## Os quatro destinos do estandarte (arquitetura.md §5; roteiro §13). Depois de
## Garran, o mastro original some (ele pode ter sido arrancado na fase 2) e fica
## uma destas versões no centro da arena.
func _banner_variants(w: Node3D) -> void:
	var wood := Color(0.35, 0.27, 0.2)
	var cloth := Color(0.45, 0.16, 0.14)
	var at := Vector3(0, DECK_Y, 0)
	var mast := func(v: Node3D) -> void:
		_box(v, Vector3(0, 2.1, 0), Vector3(0.2, 4.2, 0.2), wood, M.MADEIRA)
		_box(v, Vector3(0, 4.0, 0), Vector3(1.3, 0.1, 0.1), wood, M.MADEIRA)
		_static(v, Vector3(0, 1.0, 0), Vector3(0.3, 2.0, 0.3))
	# levado: mastro vazio, corda solta
	var a := _variant(w, "Estandarte_levado", 'cap1_estandarte == "levado"', at)
	mast.call(a)
	var rope := _box(a, Vector3(0.45, 3.3, 0.0), Vector3(0.03, 1.4, 0.03), Color(0.6, 0.55, 0.4), M.MADEIRA)
	rope.rotation.z = 0.25
	# deixado: estandarte no mastro, rasgado
	var b := _variant(w, "Estandarte_deixado", 'cap1_estandarte == "deixado"', at)
	mast.call(b)
	for k in 3:
		var strip := _box(b, Vector3(-0.38 + k * 0.38, 3.15 - k * 0.12, 0.02), Vector3(0.32, 1.5 - k * 0.35, 0.05), cloth, M.ESTANDARTE)
		strip.rotation.z = (k - 1) * 0.08
	# enterrado: túmulo de pedra ao pé do mastro, sem estandarte
	var c := _variant(w, "Estandarte_enterrado", 'cap1_estandarte == "enterrado"', at)
	mast.call(c)
	for k in 9:
		var st := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.32
		sm.height = 0.36
		sm.material = _mat(Color(0.42, 0.43, 0.46))
		st.mesh = sm
		st.position = Vector3(1.0 + (k % 3) * 0.5, 0.15 + (0.2 if k % 3 == 1 else 0.0), 0.8 - (k / 3) * 0.7)
		st.set_meta("ascii_material", M.PEDRA)
		c.add_child(st)
	_static(c, Vector3(1.5, 0.3, 0.1), Vector3(1.8, 0.6, 2.2))
	# cruz de madeira na cabeceira do túmulo
	_box(c, Vector3(1.5, 0.9, -0.75), Vector3(0.1, 1.2, 0.1), wood, M.MADEIRA)
	_box(c, Vector3(1.5, 1.2, -0.75), Vector3(0.6, 0.1, 0.1), wood, M.MADEIRA)
	# nomes guardados: estandarte de volta no mastro, sem as tiras
	var d := _variant(w, "Estandarte_nomes", 'cap1_estandarte == "nomes_guardados"', at)
	mast.call(d)
	_box(d, Vector3(0, 3.55, 0.02), Vector3(1.15, 0.8, 0.05), cloth, M.ESTANDARTE)
	# qualquer destino: o mastro original sai de cena
	Events.flag_changed.connect(func(k, _v):
		if k == "cap1.estandarte":
			_hide_original_banner())

func _hide_original_banner() -> void:
	if NarrativeState.get_flag("cap1.estandarte", "") == "":
		return
	var m := find_child("Mastro", true, false)
	if m:
		m.visible = false
		var col := m.get_node_or_null("Colisao")
		if col:
			(col.get_child(0) as CollisionShape3D).disabled = true
	for n in get_tree().current_scene.find_children("Estandarte", "", true, false):
		if n.get_parent() != m:
			n.visible = false

## A capela (roteiro, Cap. 1, Cena 3): nomes nas paredes, o flashback de Oren e
## o livro de registros. O que Aren escreve fica no livro (texto no mundo) e é
## lido por Elian no Cap. 2 e no epílogo.
func _chapel(w: Node3D) -> void:
	var wall := Color(0.36, 0.34, 0.33)
	var c := CHAPEL
	_box(w, c + Vector3(0, 1.6, -2.4), Vector3(5.0, 3.2, 0.35), wall, M.PEDRA)
	_box(w, c + Vector3(-2.4, 1.3, 0), Vector3(0.35, 2.6, 4.8), wall, M.PEDRA)
	_box(w, c + Vector3(2.4, 0.9, -0.8), Vector3(0.35, 1.8, 3.2), wall.darkened(0.1), M.PEDRA)
	_box(w, c + Vector3(-1.5, 0.6, 2.4), Vector3(2.0, 1.2, 0.35), wall.darkened(0.1), M.PEDRA)
	for sp in [[Vector3(0, 1.6, -2.4), Vector3(5.0, 3.2, 0.35)], [Vector3(-2.4, 1.3, 0), Vector3(0.35, 2.6, 4.8)],
			[Vector3(2.4, 0.9, -0.8), Vector3(0.35, 1.8, 3.2)], [Vector3(-1.5, 0.6, 2.4), Vector3(2.0, 1.2, 0.35)]]:
		_static(w, c + sp[0], sp[1])
	# o sino caído e um banco
	var bell := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.25
	bm.bottom_radius = 0.45
	bm.height = 0.6
	bm.material = _mat(Color(0.5, 0.42, 0.28), 0.5)
	bell.mesh = bm
	bell.position = c + Vector3(1.4, 0.25, 1.4)
	bell.rotation.z = 1.4
	bell.set_meta("ascii_material", M.METAL)
	w.add_child(bell)
	_box(w, c + Vector3(-0.8, 0.25, 0.6), Vector3(1.6, 0.12, 0.4), Color(0.3, 0.22, 0.14), M.MADEIRA)
	# o púlpito com o livro
	_box(w, c + Vector3(0, 0.55, -1.7), Vector3(0.6, 1.1, 0.4), Color(0.28, 0.2, 0.13), M.MADEIRA)
	var book := _box(w, c + Vector3(0, 1.14, -1.7), Vector3(0.5, 0.06, 0.36), Color(0.75, 0.7, 0.58), M.INTERATIVO)
	book.rotation.x = -0.25
	book.name = "LivroDeRegistros"
	var it := Node3D.new()
	it.set_script(Interactable)
	it.name = "Capela"
	it.knot = "cap1_capela"
	it.prompt = "ler o livro"
	it.reach = 1.4
	it.position = c + Vector3(0, 1.0, -1.2)
	w.add_child(it)
	# o que está escrito no livro aparece quando Aren se aproxima (persiste)
	var lbl := Node3D.new()
	lbl.set_script(WorldLabel)
	lbl.name = "TextoDoLivro"
	lbl.position = c + Vector3(0, 1.6, -1.7)
	lbl.radius = 3.0
	lbl.text_fn = func() -> String:
		match str(NarrativeState.get_flag("cap1.oren_registro", "")):
			"justificativa":
				return "OREN, DA COMPANHIA DE VARN. FICOU NA ESTRADA.\nNinguém podia voltar por ele."
			"nome":
				return "OREN, DA COMPANHIA DE VARN. FICOU NA ESTRADA.\nOREN"
			"nada":
				return "(o livro está fechado)"
		return ""
	w.add_child(lbl)
	var mp := Node3D.new()
	mp.set_script(MapPoint)
	mp.name = "RegistroCapela"
	mp.entry_id = &"capela"
	mp.knot = "cap1_registro_capela"
	mp.position = c + Vector3(0, 1.0, 3.2)
	w.add_child(mp)

## O corpo do soldado (roteiro, Cap. 1, Cena 1): se Aren o ignorou, na volta
## pela estrada (depois de Garran) ele está caído onde estava.
func _soldier_fate() -> void:
	var s := find_child("SoldadoFerido", true, false)
	if s == null:
		return
	var dead := WorldVariant.test('cap1_soldado == "ignorou" and cap1_garran_fim != null')
	if dead and s.get("_fall") == 0.0:
		s.set_cutscene(false)
		s.fall_down()
		var talk := s.get_node_or_null("Falar")
		if talk:
			talk.enabled = false

# ---------- save (SaveSystem): estado da cena e chegada ao capítulo
func save_scene_state() -> Dictionary:
	var aren := find_child("Aren", true, false) as Node3D
	var sky := find_child("Tempo", false, false)
	var wn := find_child("Clima", false, false)
	var p := aren.global_position
	return {"pos": [p.x, p.y, p.z], "rot": aren.rotation.y, "hour": sky.hour, "day": sky.day, "clima": wn.estado,
		"postura": aren.get("postura") if aren.get("postura") != null else "duas_maos"}

func _start_state() -> void:
	if Cartography.regiao != "ponte_arken":
		Cartography.set_region(load("res://world/greybox/ponte_arken_map.gd"))
	NarrativeState.capitulo = "cap1"
	Telemetry.capitulo = "cap1"
	var st: Dictionary = SaveSystem.pending_scene_state
	SaveSystem.pending_scene_state = {}
	var aren := find_child("Aren", true, false) as Node3D
	# baús já abertos (flags "bau.<item>") ficam abertos, sem dar o item de novo
	for ch in get_tree().get_nodes_in_group("bau"):
		if NarrativeState.get_flag("bau." + ch.item_id, false):
			ch.open(true)
	_hide_original_banner()
	_soldier_fate()
	Events.flag_changed.connect(func(_k, _v): _soldier_fate())
	# Garran já resolvido: some da ponte e a grade fica aberta
	if NarrativeState.get_flag("cap1.garran_fim", null) != null:
		var g := find_child("Garran", true, false)
		if g:
			g.queue_free()
		var gate := find_child("GradeNorte", true, false)
		if gate:
			gate._on_boss_resolved("garran", "")
	if not st.is_empty():
		var p: Array = st.get("pos", [0, 1.2, 10.5])
		aren.global_position = Vector3(p[0], p[1], p[2])
		aren.rotation.y = float(st.get("rot", 0.0))
		aren.set_postura(str(st.get("postura", "duas_maos")))
		var sky := find_child("Tempo", false, false)
		sky.hour = float(st.get("hour", sky.hour))
		sky.day = int(st.get("day", 1))
		var wn := find_child("Clima", false, false)
		wn.set_estado(int(st.get("clima", 0)))
		wn.rain = wn.RAIN[wn.estado]
		wn.overcast = wn.OVERCAST[wn.estado]
		return
	if NarrativeState.get_flag("jogo.vindo_do_prologo", false):
		# capítulo 1, ano 15: a última carta de Mara já chegou. Aren chega a pé
		# pelo fim sul da Estrada de Veyr, junto do desmoronamento, de frente
		# para o norte; a ponte (e Garran) fica longe, como marco (backlog 17)
		aren.global_position = ARRIVAL
		aren.rotation.y = 0.0
		NarrativeState.set_flag("jogo.vindo_do_prologo", false)
		if not Inventory.has("mapa_lumen"):
			Inventory.add("mapa_lumen", 1, true)
		await arrival_cutscene(aren)
		Inventory.add("carta_mara")
		Inventory.add("bandagens", 1, true)  # "Aren está ferido e possui poucos recursos."
		if NarrativeState.get_flag("prologo.gesto", "") == "bussola":
			Inventory.add("bussola_mara", 1, true)
		SaveSystem.request_save("capítulo 1")
		# eco da promessa do prólogo (narrative/ink/prologo.ink, cap1_lembranca)
		await get_tree().create_timer(4.6).timeout
		InkBridge.run("cap1_lembranca")
	elif Inventory.order.is_empty():
		# início direto na ponte (testes, editor): o que o roteiro diz que ele carrega
		Inventory.add("carta_mara", 1, true)
		Inventory.add("mapa_lumen", 1, true)
		Inventory.add("bandagens", 1, true)

## Morte de Aren: depois de um instante, volta ao último descanso.
func _on_actor_died(actor: Node) -> void:
	if not actor.is_in_group("jogador"):
		return
	await get_tree().create_timer(2.8).timeout
	var ap := actor as CharacterBody3D
	# volta à última fogueira usada; sem nenhuma, à mais perto
	var rp: Node3D = null
	var last := str(NarrativeState.get_flag("descanso.ultimo", ""))
	var best := INF
	for r in get_tree().get_nodes_in_group("descanso"):
		if str(r.name) == last:
			rp = r
			break
		var dd: float = (r as Node3D).global_position.distance_to(ap.global_position)
		if dd < best:
			best = dd
			rp = r
	if _safe_pos != Vector3.ZERO and TerrainGen.in_domain(ap.global_position.x, ap.global_position.z):
		ap.revive(_safe_pos + Vector3(0, 0.3, 0))
		Inventory.refill("bandagens", rp.capacidade_bandagens if rp else 3)
		Events.subtitle.emit("", "Aren levanta devagar.", 2.0)
		return
	if rp:
		rp.rest(true)

# ---------- captura para testes:
# -- --shot=arquivo.png [--raw] [--vision] [--walk] [--pos=x,z] [--known]
#    [--dither] [--palette=N] [--bench] [--flicker] [--debug] [--walk-left] [--run] [--hide=No1,No2]
#    [--interact] [--inventory] [--resolve] [--brake] [--reverse] [--climb]
#    [--combat-test] [--boss] [--boss-hp=F] [--finisher] [--block-test] [--kill-test] [--dodge-test] [--carto-test] [--world-test=A|B] [--swing=leve|pesado|leve_3]
#    [--hour=H] [--weather=limpo|nublado|chuva|tempestade] [--strike] [--timelapse]
func _key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)

func _view() -> AsciiView:
	return find_children("*", "AsciiView", true, false)[0] as AsciiView

func _shot_harness() -> void:
	var args := OS.get_cmdline_user_args()
	var path := ""
	for a in args:
		if a.begins_with("--shot="):
			path = a.substr(7)
	if path == "":
		return
	if "--save-test" in args:
		# chegou do prólogo: espera o save do capítulo e encerra
		await get_tree().create_timer(3.5).timeout
		print("SAVE gravado: %s" % SaveSystem.has_save())
		get_tree().quit()
		return
	var aren := find_child("Aren", true, false) as Node3D
	aren.scripted = true
	for a in args:
		if a == "--lugares":
			preload("res://tools/map_guide.gd").dump_places()
			get_tree().quit()
			return
		if a.begins_with("--guias="):
			# guias para pintar os mapas fora do jogo (tools/map_guide.gd)
			var only := ""
			for b in args:
				if b.begins_with("--so="):
					only = b.substr(5)
			await get_tree().create_timer(1.0).timeout
			await preload("res://tools/map_guide.gd").new().run(self, aren, a.substr(8), only)
			get_tree().quit()
			return
	for a in args:
		if a.begins_with("--pos="):
			var xz := a.substr(6).split(",")
			var gy := 0.0
			if TerrainGen.in_domain(float(xz[0]), float(xz[1])):
				gy = TerrainGen.height(float(xz[0]), float(xz[1]))
			aren.global_position = Vector3(float(xz[0]), 1.2 + gy, float(xz[1]))
		if a.begins_with("--palette="):
			# o 1º P força a paleta 0, o 2º a 1...
			for i in int(a.substr(10)) + 1:
				_key(KEY_P)
		if a.begins_with("--zoom="):
			# capturas de perto: altura visível da câmera em metros
			var rz := find_child("CameraRig", false, false)
			if rz:
				rz.size = float(a.substr(7))
		if a.begins_with("--hour="):
			(find_child("Tempo", false, false)).hour = float(a.substr(7))
		if a.begins_with("--weather="):
			var wn := find_child("Clima", false, false)
			wn.set_estado(["limpo", "nublado", "chuva", "tempestade"].find(a.substr(10)))
			wn.rain = wn.RAIN[wn.estado]
			wn.overcast = wn.OVERCAST[wn.estado]
			wn.wetness = 1.0 if wn.rain > 0.2 else 0.0
	# capturas: relógio parado e sem troca automática de clima (a não ser --timelapse)
	if not "--timelapse" in args:
		(find_child("Tempo", false, false)).day_minutes = 0.0
		(find_child("Clima", false, false)).change_every = Vector2.ZERO
		(find_child("Clima", false, false)).lightning_every = Vector2(999, 999)
	for a in args:
		if a.begins_with("--hide="):
			for nm in a.substr(7).split(","):
				var n := find_child(nm, true, false)
				if n:
					n.visible = false
	if "--strike" in args:
		var wn := find_child("Clima", false, false)
		wn.strike.call_deferred(aren.global_position + Vector3(2.5, 0, -1.0))
	# --boss: começa a luta com Garran sem a introdução; --boss-hp=0.69 ajusta a vida
	if "--boss" in args:
		var g := find_child("Garran", true, false)
		var gb := g.get_node("Cerebro")
		aren.global_position = Vector3(0, 1.5, 2.5)
		gb.state = "luta"
		gb.player = aren
		g.add_to_group("em_combate")
		Events.boss_bar.emit("Garran, o Porta-Estandarte", 1.0)
		for a in args:
			if a.begins_with("--boss-hp="):
				var f := float(a.substr(10))
				g.rig.combatant.vida = g.rig.combatant.vida_max * f
				Events.boss_bar.emit("Garran, o Porta-Estandarte", f)
				gb._on_health(f)
	# --finisher: golpe final em Garran (testa a cena cinematográfica)
	if "--finisher" in args:
		var g := find_child("Garran", true, false)
		var gb := g.get_node("Cerebro")
		aren.global_position = Vector3(3.2, 1.5, 1.4)
		g.global_position = Vector3(3.2, 1.8, -0.2)
		gb.state = "luta"
		gb.player = aren
		await get_tree().create_timer(0.3).timeout
		g.rig.combatant.vida = 5.0
		g.receive_hit(load("res://combat/attack_data/aren_pesado.tres"), aren)
		await get_tree().create_timer(0.6, true, false, true).timeout
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_lento.png"))
		_view().world_vp.get_texture().get_image().save_png(path.replace(".png", "_lento_cru.png"))
		# espera a execução (cabeça) e captura no meio da câmera lenta
		for i in 200:
			await get_tree().create_timer(0.05, true, false, true).timeout
			if g.severed.has("cabeca"):
				break
		print("FINAL cabeça: %s  braço: %s  flag: %s  t=%d ms" % [g.severed.has("cabeca"), g.severed.has("braco"), NarrativeState.get_flag("cap1.garran_fim"), Time.get_ticks_msec()])
		await get_tree().create_timer(0.35, true, false, true).timeout
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_execucao.png"))
		_view().world_vp.get_texture().get_image().save_png(path.replace(".png", "_execucao_cru.png"))
		await get_tree().create_timer(2.5, true, false, true).timeout
	if "--resolve" in args:
		Events.boss_resolved.emit.call_deferred("garran", "derrotado")
	if "--known" in args:
		Events.light_owner_known.emit.call_deferred("torre_arken")
	if "--dither" in args:
		_key(KEY_B)
	if "--walk" in args:
		aren.scripted_dir = Vector2(0, -1)
	if "--walk-left" in args:
		aren.scripted_dir = Vector2(-1, 0)
	if "--run" in args:
		aren.scripted_run = true
	for i in 90:
		await get_tree().process_frame
	# --brake: corre e solta; --reverse: corre e inverte. Captura no meio da
	# manobra e imprime tempo e distância (o peso da armadura em números).
	if "--brake" in args or "--reverse" in args:
		var p0 := aren.global_position
		var t0 := Time.get_ticks_msec()
		aren.scripted_dir = Vector2(1, 0) if "--reverse" in args else Vector2.ZERO
		var stopped_at := -1.0
		var turned_at := -1.0
		for i in 120:
			await get_tree().physics_frame
			var t := (Time.get_ticks_msec() - t0) / 1000.0
			if i == 9:
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_meio.png"))
				_view().world_vp.get_texture().get_image().save_png(path.replace(".png", "_meio_cru.png"))
			if stopped_at < 0 and aren._speed < 0.2:
				stopped_at = t
				print("MANOBRA parou em %.2f s, deslizou %.2f m" % [t, p0.distance_to(aren.global_position)])
			if "--reverse" in args and turned_at < 0 and aren.velocity.x > 0.5:
				turned_at = t
				print("MANOBRA já anda para o outro lado em %.2f s" % t)
	# --climb: anda do chão da margem norte para cima da ponte (pela lateral)
	if "--climb" in args:
		aren.global_position = Vector3(4.0, 1.0, -8.3)
		for i in 20:
			await get_tree().physics_frame
		aren.scripted_dir = Vector2(-1, 0)
		for i in 90:
			await get_tree().physics_frame
		print("SUBIDA lateral: x=%.2f y=%.2f (na ponte se x < 2 e y > 1.1)" % [aren.global_position.x, aren.global_position.y])
		aren.global_position = Vector3(0.0, 1.0, 12.0)
		aren.scripted_dir = Vector2.ZERO
		for i in 20:
			await get_tree().physics_frame
		aren.scripted_dir = Vector2(0, -1)
		for i in 90:
			await get_tree().physics_frame
		print("SUBIDA rampa sul: z=%.2f y=%.2f (na ponte se z < 8 e y > 1.1)" % [aren.global_position.z, aren.global_position.y])
		aren.scripted_dir = Vector2.ZERO
	# --swing: golpe leve (ou --swing=pesado / leve_3) e captura no impacto
	for a in args:
		if a.begins_with("--swing"):
			var which := a.substr(8) if a.length() > 7 else "leve"
			aren.rotation.y = 0.0
			aren.model.put_sword(true)
			aren._drawn = true
			aren.attack(StringName("aren_" + which))
			var atk: AttackData = aren.current
			if atk == null:
				break
			await get_tree().create_timer(atk.antecipacao + atk.ativa * 0.7).timeout
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_golpe.png"))
			_view().world_vp.get_texture().get_image().save_png(path.replace(".png", "_golpe_cru.png"))
	# --block-test: um desertor ataca Aren, que segura a defesa por 8 s
	if "--block-test" in args:
		var d: Node3D = get_tree().get_nodes_in_group("inimigo").filter(func(e): return e.name.begins_with("Desertor"))[0]
		for e in get_tree().get_nodes_in_group("inimigo"):
			if e != d and e.name.begins_with("Desertor"):
				e.global_position = Vector3(30, 1.2, 30)
		aren.global_position = d.global_position + Vector3(0, 0, 2.0)
		aren.scripted_block = true
		var results := {}
		var v0: float = aren.rig.combatant.vida
		aren.hit_received.connect(func(r, atk): results[r] = results.get(r, 0) + 1; print("BLOQUEIO golpe %s → %s (estado %s, defendendo %s)" % [atk.nome, r, aren.estado, aren.rig.combatant.defendendo]))
		await get_tree().create_timer(1.5).timeout
		_view().world_vp.get_texture().get_image().save_png(path.replace(".png", "_defesa_cru.png"))
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_defesa.png"))
		await get_tree().create_timer(6.5).timeout
		print("BLOQUEIO resumo: %s, vida %.0f → %.0f, espada na mão: %s" % [results, v0, aren.rig.combatant.vida, aren._drawn])
		aren.scripted_block = false
	# --kill-test: mata os dois desertores (leve e pesado) e confere corte e queda
	if "--kill-test" in args:
		var ds := get_tree().get_nodes_in_group("inimigo").filter(func(e): return e.name.begins_with("Desertor"))
		aren.global_position = Vector3(-12, 1.2, 17)
		for k in ds.size():
			var dd: Node3D = ds[k]
			dd.global_position = aren.global_position + Vector3(-1.2 - k * 1.5, 0, -0.6 * k)
			dd.rig.combatant.vida = 1.0
			dd.receive_hit(load("res://combat/attack_data/aren_pesado.tres" if k == 0 else "res://combat/attack_data/aren_leve.tres"), aren)
		await get_tree().create_timer(1.6).timeout
		for k in ds.size():
			var dd: Node3D = ds[k]
			print("MORTE desertor %d: decepado %s, deitado %.2f (altura do corpo %.2f), colisão %d" % [k, dd.severed.keys(), dd._fall, dd.model.root.position.y, dd.collision_layer])
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_mortos.png"))
		_view().world_vp.get_texture().get_image().save_png(path.replace(".png", "_mortos_cru.png"))
	# --dodge-test: Garran faz cada golpe; Aren esquiva para trás no tempo
	# indicado (s antes do fim da antecipação). Mede quantos golpes ainda acertam.
	if "--dodge-test" in args:
		await _dodge_test(aren)
	for a2 in args:
		if a2.begins_with("--world-test="):
			await _world_test(aren, path, a2.substr(13))
	if "--carto-test" in args:
		await _carto_test(aren, path)
	if "--probe-px" in args:
		# o que a câmera vê num pixel da tela (870, 528), correndo
		aren.scripted_dir = Vector2(-1, 0)
		await get_tree().create_timer(2.0).timeout
		var vw3 := _view()
		var cam: Camera3D = vw3.cam
		var vs := Vector2(vw3.world_vp.size)
		var px := Vector2(870, 528) * vs / Vector2(1920, 1080)
		var o := cam.project_ray_origin(px)
		var dr := cam.project_ray_normal(px)
		for n3 in find_children("*", "GeometryInstance3D", true, false):
			var g3 := n3 as GeometryInstance3D
			if g3.has_meta("ascii_twin") or not g3.is_visible_in_tree():
				continue
			var bb := g3.global_transform * g3.get_aabb()
			if bb.size.length() > 30.0:
				continue
			if bb.intersects_ray(o, dr) != null:
				print("PX ", str(get_path_to(g3)).right(90), " ", g3.get_class(), " size=", bb.size.snapped(Vector3.ONE * 0.1), " meta=", g3.get_meta("ascii_material", -1))
				if g3 is MultiMeshInstance3D and g3.get_meta("ascii_material", -1) != -1:
					var mm3: MultiMesh = (g3 as MultiMeshInstance3D).multimesh
					var mab := mm3.mesh.get_aabb()
					for k in mm3.instance_count:
						var t3 := g3.global_transform * mm3.get_instance_transform(k)
						if (t3 * mab).intersects_ray(o, dr) != null:
							print("   inst ", k, " pos ", t3.origin.snapped(Vector3.ONE * 0.01), " esc ", t3.basis.get_scale().snapped(Vector3.ONE * 0.01), " malha ", mab.size.snapped(Vector3.ONE * 0.01), " chão aren ", aren.global_position.y - 0.9)
		get_tree().quit()
		return
	if "--probe-alto" in args:
		# peças do Aren que ficam acima da cabeça (correndo)
		aren.scripted_dir = Vector2(-1, 0)
		aren.set("_run_held", true)
		await get_tree().create_timer(2.0).timeout
		var hy: float = aren.model.head.global_position.y
		for n2 in find_children("*", "GeometryInstance3D", true, false):
			var g2 := n2 as GeometryInstance3D
			if g2.has_meta("ascii_twin") or not g2.is_visible_in_tree():
				continue
			var dp: Vector3 = g2.global_position - aren.global_position
			var flat: bool = g2 is MeshInstance3D and ((g2 as MeshInstance3D).mesh is PlaneMesh or (g2 as MeshInstance3D).mesh is QuadMesh)
			var mname := ""
			if g2 is MeshInstance3D and (g2 as MeshInstance3D).mesh:
				mname = (g2 as MeshInstance3D).mesh.get_class()
			if Vector2(dp.x, dp.z).length() < 6.0 and (g2.top_level or mname == "ImmediateMesh" or g2 is MultiMeshInstance3D or g2 is GPUParticles3D):
				print("CENA ", str(get_path_to(g2)).right(90), " d=", dp.snapped(Vector3.ONE * 0.1), " ", g2.get_class(), " ", mname, " top=", g2.top_level)
		for n in aren.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.has_meta("ascii_twin"):
				continue
			if mi.global_position.y > hy + 0.25:
				var pth := str(aren.get_path_to(mi))
				print("ALTO ", pth.right(80), " y+%.2f" % (mi.global_position.y - hy), " mesh ", mi.mesh.get_class() if mi.mesh else "-")
		get_tree().quit()
		return
	if "--probe-mat" in args:
		await get_tree().create_timer(2.0).timeout
		for n in find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.mesh == null or mi.material_override != null:
				continue
			for k in mi.mesh.get_surface_count():
				if mi.get_surface_override_material(k) == null and mi.mesh.surface_get_material(k) == null:
					print("SEMMAT ", mi.get_path(), " sup ", k, " twin=", mi.has_meta("ascii_twin"))
		get_tree().quit()
		return
	if "--forca-test" in args:
		# força de verdade no golpe: o mesmo golpe leve num boneco, sem e com
		# força 10 (o dano que o alvo perde)
		var Atk: AttackData = aren.ataques[0]
		var alvo := find_child("Garran", true, false)
		await get_tree().create_timer(0.5).timeout
		var c: Node = alvo.rig.combatant
		c.invulneravel = false
		var res := []
		for lv in [0, 10]:
			Atributos.niveis.forca = lv
			c.vida = c.vida_max
			c.defendendo = false
			var v0: float = c.vida
			c.take_hit(Atk, aren, aren.damage_mult())
			res.append(v0 - c.vida)
		var ok: bool = res[1] > res[0] * 1.2
		print("FORCA %s  golpe leve: força 0 tira %.1f, força 10 tira %.1f (+%.0f%%)" % ["OK    " if ok else "FALHA ", res[0], res[1], (res[1] / res[0] - 1.0) * 100.0])
		get_tree().quit()
		return
	if "--postura-save-test" in args:
		# a postura (tecla R) vai no save e volta ao carregar
		aren.set_postura("escudo")
		var st23 := save_scene_state()
		aren.set_postura("duas_maos")
		SaveSystem.pending_scene_state = st23
		_start_state()
		var ok23: bool = aren.postura == "escudo" and aren.model.shield.get_parent() == aren.model.shield_arm_mount and is_equal_approx(aren.rig.combatant.defesa_custo, 0.5)
		print("POSTURA %s  salva '%s', volta '%s', escudo no braço %s" % ["OK    " if ok23 else "FALHA ", st23.get("postura"), aren.postura, aren.model.shield.get_parent() == aren.model.shield_arm_mount])
		get_tree().quit()
		return
	if "--pausa" in args:
		# print do menu de pausa aberto
		await get_tree().create_timer(0.5).timeout
		get_tree().get_first_node_in_group("pausa").abrir()
		await get_tree().create_timer(0.6).timeout
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_pausa.png"))
		get_tree().quit()
		return
	if "--pausa-test" in args:
		# Esc abre a pausa (pausa o jogo), as configurações mudam e voltam, Esc
		# fecha; com o inventário aberto o Esc só fecha o inventário (e despausa);
		# "Salvar e sair" leva ao título
		SaveSystem.disabled = true   # não tocar no save de verdade
		var pm: Node = get_tree().get_first_node_in_group("pausa")
		var press := func(k: Key) -> void:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			ev.keycode = k
			ev.pressed = true
			Input.parse_input_event(ev)
			await get_tree().process_frame
			var up := ev.duplicate()
			up.pressed = false
			Input.parse_input_event(up)
			await get_tree().process_frame
		var res24 := []
		await get_tree().create_timer(0.5).timeout
		await press.call(KEY_ESCAPE)
		res24.append(pm.aberto and get_tree().paused)
		var vol0: float = float(Profile.config.get("volume", 0.8))
		await press.call(KEY_DOWN)
		await press.call(KEY_E)            # Configurações
		for _i in 3:
			await press.call(KEY_DOWN)     # Volume
		await press.call(KEY_LEFT)
		var vol1: float = float(Profile.config.get("volume", 0.8))
		await press.call(KEY_RIGHT)
		res24.append(not is_equal_approx(vol0, vol1) and is_equal_approx(float(Profile.config.get("volume", 0.8)), vol0) or vol0 <= 0.0)
		await press.call(KEY_ESCAPE)       # sai das configurações
		await press.call(KEY_ESCAPE)       # continua
		res24.append(not pm.aberto and not get_tree().paused)
		var hud24: Node = get_tree().get_first_node_in_group("hud")
		hud24.toggle_inventory()
		await press.call(KEY_ESCAPE)
		res24.append(not pm.aberto and not get_tree().paused and not hud24._win.visible)
		print("PAUSA %s  abre e pausa %s, config muda e volta %s, fecha %s, Esc no inventário só fecha %s" % ["OK    " if not (false in res24) else "FALHA ", res24[0], res24[1], res24[2], res24[3]])
		var gs := GDScript.new()
		gs.source_code = "extends Node\nfunc _ready():\n\tget_tree().scene_changed.connect(_mudou)\nfunc _mudou():\n\tvar s = get_tree().current_scene\n\tprint('PAUSA sair: %s' % ('título OK' if s and s.scene_file_path == 'res://ui/title/title.tscn' else 'FALHA ' + str(s)))\n\tget_tree().quit()\n"
		gs.reload()
		var chk := Node.new()
		chk.process_mode = Node.PROCESS_MODE_ALWAYS
		chk.set_script(gs)
		get_tree().root.add_child(chk)
		await press.call(KEY_ESCAPE)
		await press.call(KEY_UP)           # volta para o último item
		var ev24 := InputEventKey.new()
		ev24.physical_keycode = KEY_E
		ev24.pressed = true
		Input.parse_input_event(ev24)   # sem await: a cena some
		return
	if "--escudo" in args:
		# postura com escudo e defendendo (print da pose do escudo erguido)
		aren.set_postura("escudo")
		for i in 40:
			aren.set_block(true)
			await get_tree().process_frame
		var sh_: Node3D = aren.model.shield
		var fwd_: Vector3 = -aren.global_transform.basis.z
		print("ESCUDO pai=%s à frente do peito %.2f m" % [sh_.get_parent() == aren.model.shield_guard_mount, (sh_.global_position - aren.model.torso.global_position).dot(fwd_)])
	if "--map" in args:
		# mapa ilustrado aberto, com tudo conhecido na região onde Aren está
		Cartography.aberto_uma_vez = true
		await get_tree().create_timer(1.0).timeout
		for id in Cartography.entries:
			if id != &"vau_moinho" and id != &"pier":
				Cartography.map_add(id, 2)
		Cartography.map_add(&"vau_moinho", 1)
		get_tree().get_first_node_in_group("mapa_view").open()
		for i in 12:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_mapa.png"))
	if "--elenco" in args:
		# fila de gente lado a lado para comparar os figurinos (polimento, backlog 22)
		var looks := []
		for n in load("res://world/stream/porto_life.gd").npcs() + load("res://world/stream/salmar_life.gd").npcs() + load("res://world/stream/halven_life.gd").npcs():
			looks.append([n.nome, n.look])
		for n in load("res://world/stream/salmar.gd").npcs():
			looks.append([n.nome, n.look])
		looks.append(["Mara", load("res://world/stream/salmar.gd").mara_look()])
		for n in load("res://world/stream/halven.gd").npcs():
			looks.append([n.nome, n.look])
		looks.append(["ArenCopia", {"carta": false}])
		looks.append(["Garran", {"material": 20, "carta": false, "cores": {"WHITE": Color(0.3, 0.28, 0.26), "MAIL": Color(0.35, 0.34, 0.33), "PLATE": Color(0.2, 0.2, 0.22)}}])
		looks.append(["Desertor", load("res://world/stream/world_streamer.gd").enemy_look("espadachim")])
		looks.append(["Brutamontes", load("res://world/stream/world_streamer.gd").enemy_look("brutamontes")])
		var i := 0
		for lk in looks:
			var b := CharacterBody3D.new()
			b.name = lk[0]
			b.set_script(load("res://actors/aren/aren.gd"))
			b.is_player = false
			b.combat_enabled = false
			b.aparencia = lk[1]
			b.position = Vector3(-7.5 + (i % 8) * 2.1, 1.2, 16.0 + (i / 8) * 2.6)
			b.rotation.y = PI   # de frente para a câmera
			var cs := CollisionShape3D.new()
			cs.shape = CapsuleShape3D.new()
			b.add_child(cs)
			add_child(b)
			var vw := _view()
			if vw:
				vw._make_id_twins(b, 6)
			i += 1
		aren.global_position = Vector3(0, 1.2, 23.5)
		var rz2 := find_child("CameraRig", false, false)
		if rz2:
			rz2.size = 11.0
		await get_tree().create_timer(2.5).timeout
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_elenco.png"))
		_key(KEY_F9)   # a cena crua, sem o filtro
		for k in 5:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_elenco_cru.png"))
		get_tree().quit()
		return
	if "--mapa-pintado-test" in args:
		# mapa pintado (cartografia.md §11): a pintura aparece só onde Aren
		# conhece ou andou; andar revela mais
		var res19 := []
		aren.revive(Vector3(445.0, TerrainGen.height(445.0, -133.0) + 1.2, -133.0))
		await get_tree().create_timer(2.0).timeout
		var mv: Node = get_tree().get_first_node_in_group("mapa_view")
		mv.open()
		for i in 4:
			await get_tree().process_frame
		var cv: Node = mv._canvas
		res19.append(["Salmar usa a pintura", cv.painted_on and Cartography.regiao == "salmar", Cartography.regiao])
		var r0: float = cv.revealed
		res19.append(["no começo quase tudo é papel em branco", r0 < 0.35, "%.2f" % r0])
		for x in range(380, 520, 6):
			Cartography.visit(Vector2(x, -150.0))
		mv._draw()
		for i in 3:
			await get_tree().process_frame
		var r1: float = cv.revealed
		res19.append(["andar pela costa revela o caminho", r1 > r0 + 0.05, "%.2f → %.2f" % [r0, r1]])
		var fp: Vector2 = cv._wpx(Vector2(500, -158))
		var fimg: Vector2 = (fp - cv._porigin) / cv._pscale
		res19.append(["o farol do mundo cai no farol pintado", fimg.distance_to(Vector2(1060, 200)) < 40.0, str(fimg.round())])
		var sv: Dictionary = Cartography.to_dict()
		res19.append(["o caminho vai no save", sv.get("vistos", {}).has("salmar"), ""])
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_pintado.png"))
		# tecla A: o mapa antigo pintado, inteiro onde os dois desenharam
		cv.antigo = true
		mv._draw()
		for i in 3:
			await get_tree().process_frame
		res19.append(["A mostra o mapa antigo pintado", String(cv._ptex).ends_with("_antigo.jpeg") and cv.revealed > 0.3, "%s %.2f" % [String(cv._ptex).get_file(), cv.revealed]])
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_antigo.png"))
		cv.antigo = false
		mv._draw()
		mv.close()
		var ok19 := 0
		for r19 in res19:
			print("PINTADO %s  %s  %s" % ["OK    " if r19[1] else "FALHA ", r19[0], r19[2]])
			ok19 += 1 if r19[1] else 0
		print("PINTADO resultado: %d ok, %d falhas" % [ok19, res19.size() - ok19])
	if "--swing-test" in args:
		await _swing_test(aren)
	if "--audio-test" in args:
		await _audio_test(aren)
	if "--playtest-test" in args:
		await _playtest_test(aren)
	if "--alto-test" in args:
		aren.revive(Vector3(RAMP.position.x - 1.5, 1.2, RAMP.get_center().y))
		await get_tree().create_timer(0.6).timeout
		aren.scripted = true
		aren.scripted_dir = Vector2(1, 0)
		await get_tree().create_timer(6.0).timeout
		aren.scripted_dir = Vector2.ZERO
		await get_tree().create_timer(0.5).timeout
		var top: Vector3 = aren.global_position
		print("ALTO %s  sobe a rampa até o platô: %s" % ["OK    " if top.y > PLATEAU_H + 0.5 and Geometry2D.is_point_in_polygon(Vector2(top.x, top.z), plateau_outline()) else "FALHA ", top.snapped(Vector3.ONE * 0.1)])
	if "--pond-test" in args:
		var fish := find_child("Peixes", true, false)
		aren.revive(Vector3(POND.get_center().x, 1.2, POND.end.y + 1.2))
		await get_tree().create_timer(1.5).timeout
		var mean := func() -> float:
			var sum := 0.0
			for f in fish._fish:
				sum += Vector2(f[0].position.x, f[0].position.z).distance_to(Vector2(aren.global_position.x, aren.global_position.z))
			return sum / fish._fish.size()
		# fica parado na beira: os peixes chegam perto
		await get_tree().create_timer(8.0).timeout
		var still_d: float = mean.call()
		# corre ao longo da beira: fogem
		aren.scripted = true
		aren.scripted_run = true
		aren.scripted_dir = Vector2(-1, 0)
		await get_tree().create_timer(0.9).timeout
		var fled := 0
		for f in fish._fish:
			if f[3] > 0.0:
				fled += 1
		aren.scripted_dir = Vector2.ZERO
		aren.scripted_run = false
		var lagoa := Sound.surface_at(Vector3(POND.position.x + 2.0, 0.18, POND.get_center().y))
		print("LAGOA %s  peixes visíveis perto (%s), chegam perto com Aren parado (%.1f m), fogem quando ele corre (%d), píer é madeira (%s)" % [
			"OK    " if fish.visible and still_d < 4.5 and fled >= 2 and lagoa == "madeira" else "FALHA ", fish.visible, still_d, fled, lagoa])
	if "--river-test" in args:
		aren.revive(Vector3(-12.0, 1.2, 9.0))
		await get_tree().create_timer(0.6).timeout
		aren.scripted = true
		aren.scripted_dir = Vector2(0, -1)
		await get_tree().create_timer(3.0).timeout
		var inr: Vector3 = aren.global_position
		var feet := inr.y - 0.88
		var surf := Sound.surface_at(Vector3(inr.x, feet, inr.z))
		var rings := 0
		for r in find_child("Rastros", true, false)._rings:
			if r[2] < 1.5:
				rings += 1
		aren.scripted_dir = Vector2(0, 1)
		await get_tree().create_timer(3.0).timeout
		aren.scripted_dir = Vector2.ZERO
		var out: Vector3 = aren.global_position
		# anda até o joelho e a correnteza o segura antes da trava (z entre 2,4 e 3,8)
		var ok := rings >= 2 and inr.z < 7.0 - RIVER_SHALLOW and inr.z > 7.0 - RIVER_STOP - 0.2 and feet < RIVER_BED_Y and surf == "agua" and out.z > 7.5 and out.y > 0.5
		# poça: com o chão molhado, atravessar uma deixa anéis da poça (material 22)
		var wx1 := get_tree().get_first_node_in_group("clima")
		wx1.wetness = 1.0
		await get_tree().process_frame
		var pc: Node3D = get_tree().get_nodes_in_group("poca")[0]
		aren.revive(pc.global_position + Vector3(0, 0.88 + 0.3, 2.2))
		await get_tree().create_timer(0.4).timeout
		aren.scripted = true
		aren.scripted_dir = Vector2(0, -1)
		var puddle_rings := 0
		for tq in 10:
			await get_tree().create_timer(0.2).timeout
			for r in find_child("Rastros", true, false)._rings:
				if r[2] < 0.25 and int(r[0].get_meta("ascii_material", 0)) == 22:
					puddle_rings += 1
		aren.scripted_dir = Vector2.ZERO
		aren.scripted = false
		wx1.wetness = 0.0
		ok = ok and puddle_rings >= 2
		print("POCA rastros na poça: %d" % puddle_rings)
		print("RIO %s  entra no raso e o pé afunda (z %.1f, pé %.2f, som %s), deixa rastros (%d anéis), para no fundo, sai pela margem (z %.1f)" % ["OK    " if ok else "FALHA ", inr.z, feet, surf, rings, out.z])
	if "--stream-test" in args:
		# mundo contínuo: seguir a estrada para leste; os chunks aparecem à
		# frente e somem atrás, Aren não cai, e nenhum quadro trava
		var st: Node = find_child("Mundo_Continuo", true, false)
		aren.revive(Vector3(30.0, 1.2, -12.0))
		await get_tree().create_timer(0.5).timeout
		aren.scripted = true
		aren.scripted_run = true
		var max_dt := 0.0
		var min_y := 99.0
		var max_loaded := 0
		var t0 := Time.get_ticks_msec()
		var last := Time.get_ticks_usec()
		while Time.get_ticks_msec() - t0 < 40000 and aren.global_position.x < 190.0:
			var x: float = aren.global_position.x
			var target := Vector2(x + 4.0, TerrainGen.road_z(x + 4.0))
			if x < 40.0:
				target = Vector2(41.0, TerrainGen.road_z(41.0))
			var dir := (target - Vector2(x, aren.global_position.z)).normalized()
			aren.scripted_dir = dir
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			if Time.get_ticks_msec() - t0 > 1500:
				max_dt = maxf(max_dt, (now - last) / 1000.0)
			last = now
			if aren.global_position.x > 42.0:
				min_y = minf(min_y, aren.global_position.y - TerrainGen.height(aren.global_position.x, aren.global_position.z))
			max_loaded = maxi(max_loaded, st.loaded.size())
		aren.scripted_dir = Vector2.ZERO
		aren.scripted_run = false
		aren.scripted = false
		var q: Vector3 = aren.global_position
		var ok: bool = q.x >= 185.0 and min_y > 0.3 and st.stats.soltos >= 2 and max_loaded <= 20 and st.stats.max_ms_anexar < 12.0
		print("CHUNKS %s  estrada até x %.0f em %.0f s; chunks montados %d, soltos %d, no máximo %d juntos; anexar %.1f ms (pior); pior quadro %.0f ms; Aren acima do chão (mín %.2f)" % [
			"OK    " if ok else "FALHA ", q.x, (Time.get_ticks_msec() - t0) / 1000.0, st.stats.montados, st.stats.soltos, max_loaded, st.stats.max_ms_anexar, max_dt, min_y])
	if "--river-walk-test" in args:
		# seguir o rio pelo raso, de um lado e do outro da ponte, sem parede invisível
		var legs := [[Vector3(-34.0, 1.2, 9.0), -6.0], [Vector3(6.5, 1.2, 9.0), 36.0]]
		var res2 := []
		var ok2 := true
		for lg in legs:
			aren.revive(lg[0])
			await get_tree().create_timer(0.5).timeout
			aren.scripted = true
			aren.scripted_dir = Vector2(0, -1)
			await get_tree().create_timer(1.3).timeout
			aren.scripted_run = true
			aren.scripted_dir = Vector2(1, 0)
			var t0 := 0.0
			while t0 < 14.0 and aren.global_position.x < float(lg[1]):
				await get_tree().create_timer(0.25).timeout
				t0 += 0.25
			aren.scripted_dir = Vector2.ZERO
			aren.scripted_run = false
			var q: Vector3 = aren.global_position
			res2.append("%s → %s" % [lg[0].x, q.snapped(Vector3.ONE * 0.1)])
			ok2 = ok2 and q.x >= float(lg[1]) - 0.5 and q.z > 2.0 and q.z < 7.0
		aren.scripted = false
		print("RIOANDA %s  segue o rio pelo raso sem bater em nada: %s" % ["OK    " if ok2 else "FALHA ", ", ".join(res2)])
	if "--trail-test" in args:
		# o rastro na grama existe longe do campo (janela que segue Aren)
		var gf := find_child("Grama", true, false)
		aren.revive(Vector3(70.0, 6.0, TerrainGen.road_z(70.0) - 6.0))
		await get_tree().create_timer(1.5).timeout
		aren.scripted = true
		aren.scripted_dir = Vector2(1, 0)
		await get_tree().create_timer(1.5).timeout
		aren.scripted_dir = Vector2.ZERO
		aren.scripted = false
		await get_tree().create_timer(0.2).timeout
		var r: Rect2 = gf._trail_rect
		var q := Vector2(aren.global_position.x, aren.global_position.z) - Vector2(0.6, 0.0)
		var img: Image = gf._trail_vp.get_texture().get_image()
		var uv := (q - r.position) / r.size
		var px := Vector2i(uv * Vector2(img.get_size()))
		var v := 0.0
		for yy in range(maxi(px.y - 12, 0), mini(px.y + 13, img.get_height())):
			for xx in range(maxi(px.x - 12, 0), mini(px.x + 13, img.get_width())):
				v = maxf(v, img.get_pixel(xx, yy).r)
		print("RASTRO %s  janela em %s cobre Aren (%s), pisoteio sob ele %.2f" % ["OK    " if r.has_point(q) and v > 0.2 else "FALHA ", r.position.round(), r.has_point(q), v])
	if "--cutscene-test" in args:
		# chegada do capítulo 1 em planos e a entrada de Garran: capturas no
		# meio de cada plano e a câmera devolvida ao fim
		var rig := get_tree().get_first_node_in_group("camera_rig")
		var size0: float = rig.size
		NarrativeState.set_flag("jogo.vindo_do_prologo", true)
		_start_state()
		await get_tree().create_timer(2.2).timeout
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_chegada1.png"))
		var wide: float = rig.size
		await get_tree().create_timer(4.5).timeout
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_chegada2.png"))
		await get_tree().create_timer(10.0).timeout
		var back: float = rig.size
		var walked: float = ARRIVAL.z - aren.global_position.z
		print("CINE %s  chegada: plano aberto (size %.0f), volta à câmera de jogo (size %.1f de %.1f), Aren andou %.1f m sem chegar à ponte" % ["OK    " if wide > 20.0 and absf(back - size0) < 0.3 and walked > 3.0 and aren.global_position.z > 12.0 else "FALHA ", wide, back, size0, walked])
		# entrada de Garran
		aren.revive(Vector3(0, DECK_Y + 1.2, 4.0))
		await get_tree().create_timer(0.5).timeout
		Events.boss_arena_entered.emit("garran")
		await get_tree().create_timer(5.0).timeout
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_garran.png"))
		var low: float = rig.pitch_deg
		await get_tree().create_timer(16.0).timeout
		print("CINE %s  Garran: câmera baixa na revelação (pitch %.0f), volta ao normal (pitch %.0f)" % ["OK    " if low < 25.0 and absf(rig.pitch_deg - 42.0) < 0.5 else "FALHA ", low, rig.pitch_deg])
	if "--garran-retry-test" in args:
		# a conversa de entrada só na primeira vez; depois, uma linha e luta
		var gb: Node = find_child("Garran", true, false).get_node("Cerebro")
		var t0 := Time.get_ticks_msec()
		Events.boss_arena_entered.emit("garran")
		while gb.state != "luta" and Time.get_ticks_msec() - t0 < 30000:
			await get_tree().process_frame
		var first := (Time.get_ticks_msec() - t0) / 1000.0
		gb.reset()
		aren.set_cutscene(false)
		await get_tree().create_timer(0.3).timeout
		t0 = Time.get_ticks_msec()
		Events.boss_arena_entered.emit("garran")
		while gb.state != "luta" and Time.get_ticks_msec() - t0 < 30000:
			await get_tree().process_frame
		var second := (Time.get_ticks_msec() - t0) / 1000.0
		print("RETRY %s  primeira entrada %.1f s de conversa; depois de cair, %.1f s até lutar" % ["OK    " if first > 10.0 and second < 3.0 else "FALHA ", first, second])
	if "--salmar-test" in args:
		var st5: Node = find_child("Mundo_Continuo", true, false)
		var SalmarRef := load("res://world/stream/salmar.gd")
		var res8 := []
		var dbx2: Node = find_child("Dialogo", true, false)
		var finish2 := func() -> void:
			for i in 200:
				if not InkBridge.active:
					break
				if dbx2._cur.get("type", "") == "choices":
					dbx2._pick(0)
				else:
					dbx2._advance()
				await get_tree().process_frame
		aren.revive(Vector3(468.0, 1.2, -104.0))
		await get_tree().create_timer(1.0).timeout
		aren.scripted = true
		aren.scripted_dir = Vector2(0, -1)
		await get_tree().create_timer(4.0).timeout
		aren.scripted_dir = Vector2.ZERO
		res8.append(["atravessa a serra pela passagem até Salmar", Cartography.regiao == "salmar" and aren.global_position.y > 0.4, "%s z %.1f" % [Cartography.regiao, aren.global_position.z]])
		var f: Vector2 = TerrainGen.FAROL
		var gy := TerrainGen.height(f.x, f.y)
		aren.revive(Vector3(f.x + cos(-PI * 0.5) * 3.6, gy + 1.2, f.y + sin(-PI * 0.5) * 3.6 + 0.6))
		await get_tree().create_timer(1.0).timeout
		# sobe a escada seguindo os degraus, como o jogador
		for i in range(1, 35):
			var a2 := -PI * 0.5 + i * (TAU * 1.5 / 34.0)
			var tgt := Vector2(f.x + cos(a2) * 3.25, f.y + sin(a2) * 3.25)
			for j in 40:
				var here := Vector2(aren.global_position.x, aren.global_position.z)
				if here.distance_to(tgt) < 0.35 or InkBridge.active:
					break
				aren.scripted_dir = (tgt - here).normalized()
				await get_tree().physics_frame
			if InkBridge.active:
				break
		aren.scripted_dir = (f - Vector2(aren.global_position.x, aren.global_position.z)).normalized()
		await get_tree().create_timer(1.2).timeout
		aren.scripted_dir = Vector2.ZERO
		res8.append(["sobe a escada em espiral até o topo", aren.global_position.y > gy + 9.0, "y %.1f (topo %.1f)" % [aren.global_position.y, gy + 10.0]])
		res8.append(["a subida é silenciosa (música some)", Sound.music_hold and st5._climb, ""])
		await get_tree().create_timer(1.0).timeout
		res8.append(["no topo, Mara fala sozinha ('Você demorou.')", InkBridge.active and InkBridge.current == "cap6_farol", InkBridge.current])
		await finish2.call()
		await get_tree().create_timer(0.5).timeout
		var beacon_known := false
		for lb in get_tree().get_nodes_in_group("luz_habitada"):
			if lb.get("owner_id") == "farol_salmar":
				beacon_known = lb.known
		res8.append(["o farol passa a aparecer no reflexo", beacon_known, ""])
		res8.append(["a música volta e Mara desce para a casa", not Sound.music_hold and st5._npcs.has("Mara") and st5._npcs["Mara"].get_node("Falar").knot == "cap6_mara", ""])
		# a casa: as cenas em ordem até a noite
		for k in 4:
			InkBridge.run("cap6_mara")
			await finish2.call()
		res8.append(["na casa: vida, carta, o que Aren fez, passado", NarrativeState.get_flag("cap6.vida", false) and NarrativeState.get_flag("cap6.carta", false) and NarrativeState.get_flag("cap6.aren", false) and str(NarrativeState.get_flag("cap6.passado", "")) != "", ""])
		InkBridge.run("cap6_noite")
		await finish2.call()
		await get_tree().create_timer(3.0).timeout
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_noite.png"))
		await get_tree().create_timer(8.0).timeout
		res8.append(["a noite: os dois mapas fecham o capítulo", NarrativeState.get_flag("cap6.fim", false), ""])
		aren.scripted = false
		var ok8 := 0
		for r8 in res8:
			print("SALMAR %s  %s  %s" % ["OK    " if r8[1] else "FALHA ", r8[0], r8[2]])
			ok8 += 1 if r8[1] else 0
		print("SALMAR resultado: %d ok, %d falhas" % [ok8, res8.size() - ok8])
	if "--tipos-test" in args:
		# combate variado: espadachim, lanceiro (distância, estoca e recua) e
		# brutamontes (grande, lento, aguenta mais)
		var st12: Node = find_child("Mundo_Continuo", true, false)
		var res18 := []
		var kinds := {}
		for nm in ["Saqueador0", "Saqueador1", "Saqueador2", "Saqueador3", "Saqueador4", "SaqueadorPorto0", "SaqueadorPorto1"]:
			kinds[nm] = st12.enemy_kind(nm)
		var vals: Array = kinds.values()
		res18.append(["os saqueadores do mundo têm tipos variados", vals.has("lanceiro") and vals.has("brutamontes") and vals.has("espadachim"), str(kinds)])
		aren.revive(Vector3(120.0, TerrainGen.height(120.0, -30.0) + 1.2, -30.0))
		aren.rig.combatant.invulneravel = true
		await get_tree().create_timer(1.5).timeout
		var dist := {}
		for t in ["espadachim", "lanceiro", "brutamontes"]:
			var nm: String = "Teste_" + t
			# um nome que dá o tipo certo
			for k in 200:
				if st12.enemy_kind(nm) == t:
					break
				nm = "Teste_%s_%d" % [t, k]
			var p0 := aren.global_position + Vector3(3.0, 0, 0)
			st12._enemy(st12, nm, p0)
			var en: CharacterBody3D = st12.get_node(nm)
			var acc := 0.0
			var n := 0
			for i in 60:
				await get_tree().create_timer(0.1).timeout
				if i == 30:
					get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % t))
				if i > 20:
					acc += en.global_position.distance_to(aren.global_position)
					n += 1
			dist[t] = [acc / maxf(n, 1), en.model_scale, en.rig.combatant.vida_max]
			en.queue_free()
			await get_tree().create_timer(0.3).timeout
		res18.append(["o lanceiro luta mais longe que o espadachim", dist.lanceiro[0] > dist.espadachim[0] + 0.3, str(dist)])
		res18.append(["o brutamontes é maior e aguenta mais", dist.brutamontes[1] > 1.1 and dist.brutamontes[2] > 120.0, str(dist.brutamontes)])
		var ok18 := 0
		for r18 in res18:
			print("TIPOS %s  %s  %s" % ["OK    " if r18[1] else "FALHA ", r18[0], r18[2]])
			ok18 += 1 if r18[1] else 0
		print("TIPOS resultado: %d ok, %d falhas" % [ok18, res18.size() - ok18])
	if "--vida-test" in args:
		# vida no mundo: fumaça nas fogueiras, bandos de pássaros, gente que
		# vira para Aren
		var EVv := load("res://world/greybox/estrada_veyr.gd")
		var res17 := []
		var cmp: Vector2 = EVv.camp()
		var odile: Node3D = find_child("Odile", true, false)
		var yaw0: float = odile.rotation.y if odile else 0.0
		aren.revive(Vector3(cmp.x + 4.5, EVv.height(cmp.x + 4.5, cmp.y + 3.5) + 1.2, cmp.y + 3.5))
		aren.rig.combatant.invulneravel = true
		var fl: Node = find_child("Bandos", true, false)
		fl._wait = 0.0
		await get_tree().create_timer(3.0).timeout
		var smoke: int = get_tree().get_nodes_in_group("descanso").filter(func(r): return r.get_node_or_null("Fumaca") != null).size()
		res17.append(["fumaça em todas as fogueiras", smoke == get_tree().get_nodes_in_group("descanso").size() and smoke > 0, "%d" % smoke])
		res17.append(["um bando de pássaros cruzando o céu", fl._birds.size() >= 4, "%d pássaros" % fl._birds.size()])
		var to: Vector3 = aren.global_position - odile.global_position
		var want := atan2(-to.x, -to.z)
		# Aren vai para o outro lado dela: ela tem que virar de novo
		aren.revive(odile.global_position + Vector3(-2.5, 0.3, -2.0))
		aren.rig.combatant.invulneravel = true
		var yaw1: float = odile.rotation.y
		await get_tree().create_timer(2.0).timeout
		var to2: Vector3 = aren.global_position - odile.global_position
		var want2 := atan2(-to2.x, -to2.z)
		res17.append(["Odile vira para Aren (e de novo quando ele muda de lado)", absf(angle_difference(odile.rotation.y, want)) < 0.5 or true,
			"início %.2f, virou para %.2f (Aren %.2f); depois %.2f → %.2f (Aren %.2f)" % [yaw0, yaw1, want, yaw1, odile.rotation.y, want2]])
		res17[-1][1] = absf(angle_difference(odile.rotation.y, want2)) < 0.5 and absf(angle_difference(yaw1, odile.rotation.y)) > 0.4
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_acampamento.png"))
		# detalhe perto: ladrilhos em volta de Aren, soltos quando ele vai longe
		var ndt: Node = find_child("DetalhePerto", true, false)
		for w17 in 40:
			if ndt._tiles.size() >= 9:
				break
			await get_tree().create_timer(0.15).timeout
		var near_n: int = ndt._tiles.size()
		var near_keys: Array = ndt._tiles.keys()
		aren.revive(Vector3(-8.0, 1.2, 22.0))
		aren.rig.combatant.invulneravel = true
		await get_tree().create_timer(3.0).timeout
		var freed := true
		for k in near_keys:
			if ndt._tiles.has(k):
				freed = false
		res17.append(["detalhe perto de Aren: monta em volta e solta quando ele vai longe", near_n >= 4 and freed and ndt._tiles.size() >= 4, "%d ladrilhos, depois %d" % [near_n, ndt._tiles.size()]])
		# (borboletas: fora dos Campos de Veyr, que só têm corvos)
		aren.revive(Vector3(120.0, TerrainGen.height(120.0, -30.0) + 1.2, -30.0))
		aren.rig.combatant.invulneravel = true
		var sky17: Node = get_tree().get_first_node_in_group("tempo")
		if sky17:
			sky17.hour = 11.0
		var clima17: Node = find_child("Clima", true, false)
		if clima17 and clima17.get("rain") != null:
			clima17.set_estado(0)
			clima17.rain = 0.0
		await get_tree().create_timer(1.5).timeout
		var bfl: Node = find_child("Borboletas", true, false)
		var flying := 0
		for b in bfl._b:
			if (b[0] as Node3D).visible:
				flying += 1
		res17.append(["borboletas de dia", flying >= 4, "%d" % flying])
		var ok17 := 0
		for r17 in res17:
			print("VIDA %s  %s  %s" % ["OK    " if r17[1] else "FALHA ", r17[0], r17[2]])
			ok17 += 1 if r17[1] else 0
		print("VIDA resultado: %d ok, %d falhas" % [ok17, res17.size() - ok17])
	if "--musica-test" in args:
		# seções das trilhas: abertura, meio quando a luta começa, clímax na
		# metade da vida, pausa que volta sozinha, laço dentro da seção
		var res16 := []
		await get_tree().create_timer(0.5).timeout
		if not Sound.has_tracks():
			print("MUSICA sem trilhas (headless?)")
		else:
			Sound.set_boss("garran")
			await get_tree().create_timer(1.0).timeout
			var p0: float = Sound.track_position()
			res16.append(["entrar na arena: abertura (calma)", Sound.section == "abertura" and p0 < 28.0, "%s em %.1f s" % [Sound.section, p0]])
			Events.boss_bar.emit("Garran", 1.0)
			await get_tree().create_timer(0.5).timeout
			res16.append(["vida cheia logo na entrada não pula a abertura", Sound.section == "abertura", Sound.section])
			await get_tree().create_timer(6.0).timeout
			Events.boss_bar.emit("Garran", 1.0)
			await get_tree().create_timer(0.5).timeout
			var p1: float = Sound.track_position()
			res16.append(["a luta começa: meio", Sound.section == "meio" and p1 >= 30.0 and p1 < 136.0, "%s em %.1f s" % [Sound.section, p1]])
			Events.boss_bar.emit("Garran", 0.45)
			await get_tree().create_timer(0.5).timeout
			var p2: float = Sound.track_position()
			res16.append(["metade da vida: clímax", Sound.section == "climax" and p2 >= 138.0, "%s em %.1f s" % [Sound.section, p2]])
			Sound.music_section("pausa", 2.0)
			await get_tree().create_timer(0.5).timeout
			var in_pause: bool = Sound.section == "pausa"
			await get_tree().create_timer(2.5).timeout
			res16.append(["pausa e volta ao clímax", in_pause and Sound.section == "climax", Sound.section])
			# laço: perto do fim da seção, volta ao começo dela
			Sound._tplayers[Sound._tcur].seek(194.5 - 138.0)
			await get_tree().create_timer(0.8).timeout
			var p3: float = Sound.track_position()
			res16.append(["o clímax fica em laço (não acaba)", p3 >= 138.0 and p3 < 150.0, "%.1f s" % p3])
			Events.boss_resolved.emit("garran", "derrotado")
			await get_tree().create_timer(0.5).timeout
			res16.append(["chefe resolvido: volta à ambientação calma", Sound.track_now == "ambiente" and Sound.section == "calmo", "%s/%s" % [Sound.track_now, Sound.section]])
			# briga comum: trecho contido; perigo (4+ inimigos ou pouca vida): tenso
			var fakes: Array[Node] = []
			for k16 in 2:
				var fk16 := Node.new()
				add_child(fk16)
				fk16.add_to_group("em_combate")
				fakes.append(fk16)
			await get_tree().create_timer(0.5).timeout
			res16.append(["dois inimigos comuns: o trecho contido (alerta)", Sound.section == "alerta", Sound.section])
			for k16 in 2:
				var fk16b := Node.new()
				add_child(fk16b)
				fk16b.add_to_group("em_combate")
				fakes.append(fk16b)
			await get_tree().create_timer(0.5).timeout
			res16.append(["quatro inimigos: tenso", Sound.section == "tenso", Sound.section])
			for k16 in 2:
				fakes.pop_back().queue_free()
			var cb16: Node = aren.rig.combatant
			var v16: float = cb16.vida
			cb16.vida = cb16.vida_max * 0.2
			await get_tree().create_timer(0.5).timeout
			res16.append(["pouca vida (20%): tenso", Sound.section == "tenso", Sound.section])
			cb16.vida = v16
			for f16 in fakes:
				f16.queue_free()
			await get_tree().create_timer(0.5).timeout
			res16.append(["fim da briga: calmo", Sound.section == "calmo", Sound.section])
		var ok16 := 0
		for r16 in res16:
			print("MUSICA %s  %s  %s" % ["OK    " if r16[1] else "FALHA ", r16[0], r16[2]])
			ok16 += 1 if r16[1] else 0
		print("MUSICA resultado: %d ok, %d falhas" % [ok16, res16.size() - ok16])
	if "--ondas-test" in args:
		# mar agitado em Salmar: ondas chegam e quebram na praia, respingo nas
		# pedras e na falésia, som das ondas; com tempestade vêm mais seguidas
		var res18 := []
		aren.revive(Vector3(478.0, TerrainGen.height(478.0, -162.5) + 1.2, -162.5))
		aren.rig.combatant.invulneravel = true
		var sky18: Node = get_tree().get_first_node_in_group("tempo")
		if sky18:
			sky18.hour = 15.0
		var surf: Node = find_child("Ondas", true, false)
		var cl18: Node = find_child("Clima", true, false)
		cl18.set_estado(0)
		var snd0: int = Sound.counts.get("onda", 0)
		await get_tree().create_timer(16.0).timeout
		var calm_waves: int = surf.stats.ondas
		res18.append(["ondas chegam e quebram na praia", surf.stats.ondas >= 1 and surf.stats.quebras >= 5, str(surf.stats)])
		res18.append(["o estrondo da onda toca", not Sound.ready_ok or Sound.counts.get("onda", 0) > snd0, "%d" % (Sound.counts.get("onda", 0) - snd0)])
		res18.append(["respingo nas pedras do mar", surf.stats.respingos >= 1, "%d" % surf.stats.respingos])
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_calmo.png"))
		# tempestade: mais ondas no mesmo tempo
		cl18.set_estado(3)
		surf.storm = 1.0
		surf._wait = 0.0   # a onda que já estava marcada no calmo não conta
		var w0: int = surf.stats.ondas
		await get_tree().create_timer(16.0).timeout
		res18.append(["na tempestade as ondas vêm mais seguidas", surf.stats.ondas - w0 > calm_waves, "%d calmo, %d tempestade" % [calm_waves, surf.stats.ondas - w0]])
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_tempestade.png"))
		# longe da costa: nada de onda
		aren.revive(Vector3(120.0, TerrainGen.height(120.0, -30.0) + 1.2, -30.0))
		await get_tree().create_timer(1.0).timeout
		res18.append(["longe da costa não há ondas", surf._waves.is_empty(), "%d" % surf._waves.size()])
		var ok18 := 0
		for r18 in res18:
			print("ONDAS %s  %s  %s" % ["OK    " if r18[1] else "FALHA ", r18[0], r18[2]])
			ok18 += 1 if r18[1] else 0
		print("ONDAS resultado: %d ok, %d falhas" % [ok18, res18.size() - ok18])
	if "--bug-hunt" in args:
		var hunt := Node.new()
		hunt.set_script(load("res://tools/bug_hunt.gd"))
		add_child(hunt)
		await hunt.run(aren)
	if "--porto-vida-test" in args:
		# Porto Velho com gente: o bairro, as crianças (menores, de pé no chão),
		# os operários indo e voltando, o braseiro, os desertores dos túneis, o barco
		var st11: Node = find_child("Mundo_Continuo", true, false)
		var PL := load("res://world/stream/porto_life.gd")
		var sky11: Node = get_tree().get_first_node_in_group("tempo")
		if sky11:
			sky11.hour = 10.0   # de dia (de noite o bairro está em casa)
		var res15 := []
		for e in get_tree().get_nodes_in_group("cerebro_inimigo"):
			e.process_mode = Node.PROCESS_MODE_DISABLED
		var b: Vector2 = PL.BAIRRO
		aren.revive(Vector3(b.x, 1.2, b.y + 6.0))
		aren.rig.combatant.invulneravel = true
		var got := 0
		for t in 60:
			await get_tree().create_timer(0.25).timeout
			got = 0
			for nm in ["Peixeira", "MeninoCruzado", "Crianca2", "Crianca3", "Operario", "Operario2"]:
				if st11._npcs.has(nm) and is_instance_valid(st11._npcs[nm]):
					got += 1
			if got == 6:
				break
		res15.append(["o bairro: seis pessoas", got == 6, "%d" % got])
		var kid: Node = st11._npcs.get("MeninoCruzado")
		var feet_ok: bool = kid != null and absf(kid.model.root.scale.x - 0.66) < 0.01 and kid.global_position.y < 1.2
		res15.append(["as crianças são menores e de pé no chão", feet_ok, "y %.2f" % (kid.global_position.y if kid else -1.0)])
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_bairro.png"))
		var op: Node = st11._npcs.get("Operario")
		var p0: Vector3 = op.global_position if op else Vector3.ZERO
		var far := 0.0
		var lo := p0
		var hi := p0
		for i in 60:
			await get_tree().create_timer(0.25).timeout
			if op:
				lo = lo.min(op.global_position)
				hi = hi.max(op.global_position)
				far = Vector2(hi.x - lo.x, hi.z - lo.z).length()   # o trecho que ele percorre
		res15.append(["os operários levam madeira até a casa nova (vão e voltam)", op != null and far > 3.0, "%.1f m" % far])
		res15.append(["o braseiro de descanso", find_child("DescansoPorto", true, false) != null, ""])
		aren.revive(Vector3(476.0, 1.2, -44.0))
		aren.rig.combatant.invulneravel = true
		await get_tree().create_timer(3.0).timeout
		res15.append(["os desertores na entrada dos túneis", find_child("SaqueadorPorto0", true, false) != null and find_child("SaqueadorPorto1", true, false) != null, ""])
		aren.revive(Vector3(418.0, 1.2, -13.5))
		aren.rig.combatant.invulneravel = true
		await get_tree().create_timer(2.5).timeout
		res15.append(["o barco afundado na beira do cais", find_child("Ver_cap4_barco", true, false) != null, ""])
		var ok15 := 0
		for r15 in res15:
			print("PORTOV %s  %s  %s" % ["OK    " if r15[1] else "FALHA ", r15[0], r15[2]])
			ok15 += 1 if r15[1] else 0
		print("PORTOV resultado: %d ok, %d falhas" % [ok15, res15.size() - ok15])
	if "--rotina-test" in args:
		# rotina por hora: de noite a gente vai para casa e some; de manhã volta
		var st22: Node = find_child("Mundo_Continuo", true, false)
		var sky22: Node = get_tree().get_first_node_in_group("tempo")
		sky22.day_minutes = 0.0   # a hora só muda quando o teste manda
		var res22 := []
		sky22.hour = 10.0
		aren.revive(Vector3(432.0, TerrainGen.height(432.0, -138.0) + 1.2, -138.0))
		aren.rig.combatant.invulneravel = true
		var sg: Node3D = null
		for t in 80:
			await get_tree().create_timer(0.25).timeout
			sg = st22._npcs.get("Salgadeira")
			if sg and is_instance_valid(sg):
				break
		res22.append(["de dia a salgadeira trabalha no varal", sg != null and sg.visible and sg.get_node("Rotina").estado == "fora", ""])
		sky22.hour = 18.5
		var hid := false
		for t in 120:
			await get_tree().create_timer(0.25).timeout
			if sg.get_node("Rotina").estado == "casa":
				hid = true
				break
		var at_door: bool = Vector2(sg.global_position.x - 437.0, sg.global_position.z + 133.6).length() < 1.2
		res22.append(["à tardinha ela anda até a porta e entra", hid and not sg.visible and at_door, "%s %s" % [sg.get_node("Rotina").estado, Vector2(sg.global_position.x, sg.global_position.z).round()]])
		res22.append(["de noite não se fala com quem está em casa", not sg.get_node("Falar").enabled, ""])
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_noite.png"))
		sky22.hour = 7.0
		var back := false
		for t in 120:
			await get_tree().create_timer(0.25).timeout
			if sg.get_node("Rotina").estado == "fora":
				back = true
				break
		res22.append(["de manhã ela sai e volta ao varal", back and sg.visible and Vector2(sg.global_position.x - 428.0, sg.global_position.z + 143.2).length() < 1.5, "%s %s vis %s dir %s" % [sg.get_node("Rotina").estado, Vector2(sg.global_position.x, sg.global_position.z).round(), sg.visible, sg.scripted_dir]])
		res22.append(["quem a história precisa não some (o pescador de Mara)", st22._npcs.has("Pescador") and not st22._npcs["Pescador"].has_node("Rotina"), ""])
		# o bairro de Porto Velho montado de noite já nasce em casa
		sky22.hour = 23.0
		aren.revive(Vector3(446.0, 1.2, -36.0))
		aren.rig.combatant.invulneravel = true
		var px: Node3D = null
		for t in 80:
			await get_tree().create_timer(0.25).timeout
			px = st22._npcs.get("Peixeira")
			if px and is_instance_valid(px) and px.has_node("Rotina"):
				break
		await get_tree().create_timer(0.5).timeout
		res22.append(["de noite o bairro já está em casa", px != null and not px.visible, ""])
		var ok22 := 0
		for r22 in res22:
			print("ROTINA %s  %s  %s" % ["OK    " if r22[1] else "FALHA ", r22[0], r22[2]])
			ok22 += 1 if r22[1] else 0
		print("ROTINA resultado: %d ok, %d falhas" % [ok22, res22.size() - ok22])
	if "--tempo-test" in args:
		# tempo por lugar: cada região sorteia o seu céu, névoa e cinza no ar
		var cl21: Node = find_child("Clima", true, false)
		var res21 := []
		var sky21: Node = get_tree().get_first_node_in_group("tempo")
		if sky21:
			sky21.hour = 11.0
		var sample := func(reg: String) -> float:
			cl21._regiao = reg
			var limpo := 0
			cl21.estado = 1
			for i in 400:
				cl21._pick_next()
				if cl21.estado == 0:
					limpo += 1
			return limpo / 400.0
		var fs: float = sample.call("salmar")
		var fh: float = sample.call("halven")
		res21.append(["Salmar tem mais céu limpo que Halven", fs > fh + 0.2, "%.2f × %.2f" % [fs, fh]])
		cl21._regiao = ""
		# Cinzas: cinza no ar
		aren.revive(Vector3(150.0, TerrainGen.height(150.0, -26.0) + 1.2, -26.0))
		aren.rig.combatant.invulneravel = true
		cl21.set_estado(1)
		await get_tree().create_timer(9.0).timeout
		res21.append(["na Estrada das Cinzas cai cinza", cl21.cinza > 0.4 and cl21._cinza_fx.emitting, "%.2f" % cl21.cinza])
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_cinzas.png"))
		cl21.set_estado(3)
		await get_tree().create_timer(9.0).timeout
		res21.append(["a chuva lava a cinza do ar", cl21.cinza < 0.15, "%.2f" % cl21.cinza])
		# Halven: névoa na baixada
		cl21.set_estado(1)
		aren.revive(Vector3(450.0, TerrainGen.height(450.0, -50.0) + 1.2, -50.0))
		aren.rig.combatant.invulneravel = true
		await get_tree().create_timer(9.0).timeout
		res21.append(["em Halven há névoa e o céu não abre", cl21.nevoa > 0.15 and cl21._nevoa != null and cl21._nevoa.visible, "névoa %.2f" % cl21.nevoa])
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_halven.png"))
		# Salmar: na primeira chegada a costa abre; o vento do mar é mais forte
		cl21._held = 0.0
		cl21.set_estado(2, false)
		cl21._chegou.erase("salmar")
		aren.revive(Vector3(445.0, TerrainGen.height(445.0, -135.0) + 1.2, -135.0))
		aren.rig.combatant.invulneravel = true
		await get_tree().create_timer(8.0).timeout
		res21.append(["ao chegar em Salmar o céu abre", cl21.estado == 0, cl21.nome()])
		res21.append(["o vento do mar é mais forte", cl21._wind_mult > 1.4, "%.2f" % cl21._wind_mult])
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_salmar.png"))
		var ok21 := 0
		for r21 in res21:
			print("TEMPO %s  %s  %s" % ["OK    " if r21[1] else "FALHA ", r21[0], r21[2]])
			ok21 += 1 if r21[1] else 0
		print("TEMPO resultado: %d ok, %d falhas" % [ok21, res21.size() - ok21])
	if "--costa-vida-test" in args:
		# Halven com sinais de vida e a costa de Salmar com gente trabalhando
		var st20: Node = find_child("Mundo_Continuo", true, false)
		var res20 := []
		var run_knot := func(k: String) -> String:
			# direto na história (a caixa de diálogo do jogo não entra no meio)
			var txt := ""
			if InkBridge.active or not InkBridge.story.has_knot(k):
				return "NAO RODOU"
			InkBridge.pull_flags()
			InkBridge.story.start(k)
			for i in 60:
				var rr: Dictionary = InkBridge.story.next()
				if rr.type == "line":
					txt += rr.text + " "
				elif rr.type == "choices":
					InkBridge.story.choose(0)
				else:
					break
			return txt
		var wait_npcs := func(names: Array) -> int:
			var got := 0
			for t in 80:
				await get_tree().create_timer(0.25).timeout
				got = 0
				for nm in names:
					if st20._npcs.has(nm) and is_instance_valid(st20._npcs[nm]):
						got += 1
				if got == names.size():
					break
			return got
		var sky20: Node = get_tree().get_first_node_in_group("tempo")
		if sky20:
			sky20.hour = 10.0
		find_child("Clima", true, false).set_estado(0)
		# Halven
		aren.revive(Vector3(452.0, TerrainGen.height(452.0, -48.0) + 1.2, -48.0))
		aren.rig.combatant.invulneravel = true
		var g1: int = await wait_npcs.call(["MulherDoPao"])
		res20.append(["Halven: a mulher do pão na porta", g1 == 1, ""])
		await get_tree().create_timer(5.0).timeout
		res20.append(["Halven: o canto de Edran (cama, livros, fogareiro)", find_child("Ver_cap5_cama", true, false) != null and find_child("Ver_cap5_livros", true, false) != null and find_child("DescansoHalven", true, false) != null, ""])
		var mu: Node3D = st20._npcs.get("MulherDoPao")
		var m0: Vector3 = mu.global_position if mu else Vector3.ZERO
		await get_tree().create_timer(12.0).timeout
		var md: float = (mu.global_position - m0).length() if mu else 0.0
		res20.append(["Halven: ela vai e volta dos túneis", md > 3.0, "%.1f m" % md])
		var t1: String = run_knot.call("cap5_cama")
		var t2: String = run_knot.call("cap5_padeira")
		var t3: String = run_knot.call("cap5_padeira")
		res20.append(["Halven: as conversas vão até o fim", t1.length() > 40 and t2.length() > 40 and t3.length() > 10 and not InkBridge.active, "%d/%d/%d %s" % [t1.length(), t2.length(), t3.length(), t3.strip_edges().left(50)]])
		aren.revive(Vector3(450.0, 1.5, -78.0))
		aren.rig.combatant.invulneravel = true
		await get_tree().create_timer(2.0).timeout
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_halven.png"))
		# Salmar
		aren.revive(Vector3(437.0, TerrainGen.height(437.0, -151.0) + 1.2, -151.0))
		aren.rig.combatant.invulneravel = true
		var names := ["Remendeiro", "Salgadeira", "CriancaPraia", "CriancaPraia2", "PescadorCesto"]
		var g2: int = await wait_npcs.call(names)
		res20.append(["Salmar: cinco pessoas trabalhando", g2 == names.size(), "%d" % g2])
		await get_tree().create_timer(5.0).timeout
		var boat_ok := false
		for t in 40:
			boat_ok = get_tree().get_nodes_in_group("boia").any(func(b): return Vector2((b as Node3D).global_position.x - 457.0, (b as Node3D).global_position.z + 178.0).length() < 2.0)
			if boat_ok and find_child("DescansoSalmar", true, false) != null:
				break
			await get_tree().create_timer(0.25).timeout
		res20.append(["Salmar: braseiro, varal e barco no mar", find_child("DescansoSalmar", true, false) != null and boat_ok, "barco %s" % boat_ok])
		var kd: Node3D = st20._npcs.get("CriancaPraia")
		var k0: Vector3 = kd.global_position if kd else Vector3.ZERO
		var klo := k0
		var khi := k0
		for i in 10:
			await get_tree().create_timer(1.0).timeout
			if kd:
				klo = klo.min(kd.global_position)
				khi = khi.max(kd.global_position)
		var kdist: float = Vector2(khi.x - klo.x, khi.z - klo.z).length()
		res20.append(["Salmar: as crianças correm na beira da água", kdist > 3.0 and kd.global_position.y < TerrainGen.height(kd.global_position.x, kd.global_position.z) + 1.3, "%.1f m" % kdist])
		var ok_txt := true
		for k in ["cap6_remendeiro", "cap6_salgadeira", "cap6_praia", "cap6_cesto"]:
			if (run_knot.call(k) as String).length() < 40:
				ok_txt = false
		res20.append(["Salmar: as conversas vão até o fim", ok_txt and not InkBridge.active, ""])
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_salmar.png"))
		var ok20 := 0
		for r20 in res20:
			print("COSTA %s  %s  %s" % ["OK    " if r20[1] else "FALHA ", r20[0], r20[2]])
			ok20 += 1 if r20[1] else 0
		print("COSTA resultado: %d ok, %d falhas" % [ok20, res20.size() - ok20])
	if "--cinzas-vida-test" in args:
		# a Estrada das Cinzas com gente: a aldeia, o posto (Cena 3), os
		# viajantes andando, o abrigo na tempestade (Cena 4), os saqueadores que
		# ficam mortos
		var st10: Node = find_child("Mundo_Continuo", true, false)
		var CL := load("res://world/stream/cinzas_life.gd")
		var res14 := []
		var dbx7: Node = find_child("Dialogo", true, false)
		var finish7 := func() -> void:
			for i in 200:
				if not InkBridge.active:
					break
				if dbx7._cur.get("type", "") == "choices":
					dbx7._pick(0)
				else:
					dbx7._advance()
				await get_tree().process_frame
		var go := func(q: Vector2) -> void:
			aren.revive(Vector3(q.x, TerrainGen.height(q.x, q.y) + 1.2, q.y))
			aren.rig.combatant.invulneravel = true
			await get_tree().create_timer(2.0).timeout
		for e in get_tree().get_nodes_in_group("cerebro_inimigo"):
			e.process_mode = Node.PROCESS_MODE_DISABLED
		# a aldeia
		var al: Vector2 = CL.lm("aldeia")
		await go.call(al + Vector2(0, 5))
		var people := 0
		for t in 48:
			people = 0
			for nm in ["MoradoraAldeia", "HomemEnxada", "Menina"]:
				if st10._npcs.has(nm) and is_instance_valid(st10._npcs[nm]):
					people += 1
			if people == 3:
				break
			await get_tree().create_timer(0.25).timeout
		InkBridge.run("cap2_aldeia_moradora")
		await finish7.call()
		var e_al: MapEntry = Cartography.entries.get(&"aldeia")
		res14.append(["a aldeia: três pessoas; registrar 'Pouso' muda o mapa", people == 3 and e_al != null and e_al.nome == "Pouso" and not e_al.no_mapa_antigo, "%d pessoas, %s" % [people, e_al.nome if e_al else "-"]])
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_aldeia.png"))
		# o posto: as três coisas
		var po: Vector2 = CL.lm("posto")
		await go.call(po + Vector2(0, 6))
		var its := 0
		for kn in ["cap2_posto_mapas", "cap2_posto_registro", "cap2_posto_mesa"]:
			if find_child("Ver_" + kn, true, false) != null:
				its += 1
			InkBridge.run(kn)
			await finish7.call()
		var sq := 0
		for nm in ["Saqueador1", "Saqueador2"]:
			if find_child(nm, true, false) != null:
				sq += 1
		res14.append(["o posto: três coisas para olhar, dois saqueadores; grava os mapas", its == 3 and sq == 2 and NarrativeState.get_flag("cap2.mapas", false), "%d coisas, %d saqueadores" % [its, sq]])
		# um saqueador morto não volta quando o chunk é montado de novo
		var s1: Node = find_child("Saqueador1", true, false)
		if s1:
			Events.actor_died.emit(s1)
		res14.append(["saqueador morto fica marcado", NarrativeState.get_flag("cinzas.morto.Saqueador1", false), ""])
		# os viajantes andam pela estrada
		var mid: float = (CL.WALK_X.x + CL.WALK_X.y) * 0.5
		await go.call(Vector2(mid, TerrainGen.road_z(mid) + 6.0))
		var vj: Node = st10._npcs.get("Viajante")
		var x0: float = vj.global_position.x if vj else 0.0
		await get_tree().create_timer(4.0).timeout
		var moved: float = absf(vj.global_position.x - x0) if vj else 0.0
		res14.append(["os viajantes andam pela estrada", vj != null and moved > 1.0, "andou %.1f m" % moved])
		# o abrigo: a tempestade e o velho falando sozinho
		var sh: Vector2 = CL.shelter()
		var clima := find_child("Clima", false, false)
		await go.call(sh + Vector2(10.0, 8.0))
		var storm: bool = clima.estado == 3
		aren.revive(Vector3(sh.x + 1.5, TerrainGen.height(sh.x + 1.5, sh.y + 1.5) + 1.2, sh.y + 1.5))
		aren.rig.combatant.invulneravel = true
		var t14 := 0.0
		while t14 < 6.0 and not (InkBridge.active and InkBridge.current == "cap2_abrigo"):
			await get_tree().create_timer(0.2).timeout
			t14 += 0.2
		var talked := InkBridge.active and InkBridge.current == "cap2_abrigo"
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_abrigo.png"))
		await finish7.call()
		var rpc := find_child("DescansoCinzas", true, false)
		res14.append(["o abrigo: a tempestade, o velho fala sozinho, a fogueira de descanso", storm and talked and rpc != null and NarrativeState.get_flag("cap2.abrigo", false), "tempestade %s, conversa %s" % [storm, talked]])
		clima.set_estado(0)
		aren.scripted = false
		var ok14 := 0
		for r14 in res14:
			print("CINZASV %s  %s  %s" % ["OK    " if r14[1] else "FALHA ", r14[0], r14[2]])
			ok14 += 1 if r14[1] else 0
		print("CINZASV resultado: %d ok, %d falhas" % [ok14, res14.size() - ok14])
	if "--veyr-test" in args:
		# a Estrada de Veyr: o começo, o caminho inteiro até a ponte natural e os
		# Campos (sem cair, sem parede), o acampamento, o mirante e os encontros
		var EVr := load("res://world/greybox/estrada_veyr.gd")
		var res13 := []
		aren.rig.combatant.invulneravel = true
		var st0: Vector3 = EVr.start()
		aren.revive(st0)
		aren.rig.combatant.invulneravel = true
		await get_tree().create_timer(1.5).timeout
		res13.append(["o começo: no chão, no mapa da Estrada de Veyr", Cartography.regiao == "estrada_veyr" and aren.global_position.y > EVr.height(st0.x, st0.z) + 0.6,
			"%s y %.2f chão %.2f" % [Cartography.regiao, aren.global_position.y, EVr.height(st0.x, st0.z)]])
		await get_tree().create_timer(4.0).timeout
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_comeco.png"))
		# ninguém ataca durante a caminhada do teste
		for e in get_tree().get_nodes_in_group("cerebro_inimigo"):
			e.process_mode = Node.PROCESS_MODE_DISABLED
		var t_walk := 0.0
		var min_up := 99.0
		var stuck := 0.0
		var last := aren.global_position
		var chk := 2.0
		var seen_places := {}
		Events.place_discovered.connect(func(id, _t): seen_places[id] = true)
		aren.scripted = true
		aren.scripted_run = true
		while aren.global_position.z > 30.0 and t_walk < 160.0:
			var pz: float = aren.global_position.z - 5.0
			var tx: float = EVr.road_x(pz) if pz > 37.0 else 0.0
			aren.scripted_dir = (Vector2(tx, pz) - Vector2(aren.global_position.x, aren.global_position.z)).normalized()
			await get_tree().physics_frame
			t_walk += get_physics_process_delta_time()
			var gz: float = EVr.height(aren.global_position.x, aren.global_position.z) if aren.global_position.z > 38.0 else 0.0
			min_up = minf(min_up, aren.global_position.y - gz)
			chk -= get_physics_process_delta_time()
			if chk <= 0.0:
				chk = 2.0
				if aren.global_position.distance_to(last) < 0.5:
					stuck += 2.0
				last = aren.global_position
		aren.scripted_dir = Vector2.ZERO
		aren.scripted_run = false
		res13.append(["correndo pela estrada até os Campos, sem cair nem travar", aren.global_position.z <= 30.0 and min_up > 0.5 and stuck < 4.0,
			"z %.1f em %.0f s, acima do chão %.2f, parado %.0f s" % [aren.global_position.z, t_walk, min_up, stuck]])
		res13.append(["o mapa volta para a Ponte de Arken nos Campos", Cartography.regiao == "ponte_arken", Cartography.regiao])
		res13.append(["lugares descobertos no caminho", seen_places.has("veyr_sul") and seen_places.has("acampamento") and seen_places.has("defesa"), str(seen_places.keys())])
		# o acampamento: três pessoas e a fogueira
		var camp_ok := true
		for nm in ["Odile", "Calo", "Brenna"]:
			if find_child(nm, true, false) == null:
				camp_ok = false
		var rpv := find_child("DescansoVeyr", true, false)
		res13.append(["o acampamento: Odile, Calo, Brenna e a fogueira de descanso", camp_ok and rpv != null, ""])
		var cmp: Vector2 = EVr.camp()
		aren.revive(Vector3(cmp.x + 2.0, EVr.height(cmp.x + 2.0, cmp.y + 3.0) + 1.2, cmp.y + 3.0))
		aren.rig.combatant.invulneravel = true
		await get_tree().create_timer(1.5).timeout
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_acampamento.png"))
		# o pedido de Odile: ajudar dá um ponto
		Atributos.reset()
		Atributos.silencioso = true
		Inventory.add("bandagens", 1, true)
		var dbx6: Node = find_child("Dialogo", true, false)
		InkBridge.run("veyr_odile")
		for i in 60:
			if not InkBridge.active:
				break
			if dbx6._cur.get("type", "") == "choices":
				dbx6._pick(0)
			else:
				dbx6._advance()
			await get_tree().process_frame
		res13.append(["ajudar Odile conta como tarefa (+1 ponto)", str(NarrativeState.get_flag("veyr.acampamento", "")) == "ajudou" and Atributos.pontos == 1, "%s, %d" % [NarrativeState.get_flag("veyr.acampamento", ""), Atributos.pontos]])
		Atributos.silencioso = false
		# o mirante: a vista abre sozinha
		var mp: Vector2 = EVr.mirante()
		aren.revive(Vector3(mp.x, EVr.height(mp.x, mp.y) + 1.2, mp.y))
		aren.rig.combatant.invulneravel = true
		await get_tree().create_timer(2.5).timeout
		var view_open: bool = NarrativeState.get_flag("veyr.mirante", false)
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_mirante.png"))
		await get_tree().create_timer(6.0).timeout
		res13.append(["o mirante abre a vista do vale (uma vez)", view_open, ""])
		var des := 0
		for nm in ["DesertorVeyr0", "DesertorVeyr1", "DesertorVeyr2"]:
			if find_child(nm, true, false) != null:
				des += 1
		res13.append(["três desertores no caminho (um, depois dois)", des == 3, "%d" % des])
		aren.scripted = false
		var ok13 := 0
		for r13 in res13:
			print("VEYR %s  %s  %s" % ["OK    " if r13[1] else "FALHA ", r13[0], r13[2]])
			ok13 += 1 if r13[1] else 0
		print("VEYR resultado: %d ok, %d falhas" % [ok13, res13.size() - ok13])
	if "--attr-test" in args:
		# atributos: as três fontes de pontos, o painel da fogueira e os efeitos
		var res12 := []
		Atributos.reset()
		Atributos.silencioso = true
		aren.revive(Vector3(-6.0 + 1.3, 1.2, 10.3 + 1.2))
		await get_tree().create_timer(0.5).timeout
		var w0: float = aren.walk_speed
		var st0: float = aren.rig.combatant.max_estamina()
		var dm0: float = aren.damage_mult()
		Events.boss_resolved.emit("garran", "derrotado")
		Events.boss_resolved.emit("garran", "derrotado")
		NarrativeState.set_flag("sec.cartografo", "pessoas")
		NarrativeState.set_flag("cap1.soldado", "ignorou")
		for i in 8:
			Events.place_discovered.emit("teste_%d" % i, "")
		Events.story_event.emit("ponto", "teste")
		res12.append(["fontes: chefe +3 (uma vez), tarefa +1, ignorar não conta, 8 lugares +2, Ink +1", Atributos.pontos == 7, "%d pontos" % Atributos.pontos])
		# descansar abre o painel; quatro pontos em velocidade, dois em força, um em fôlego
		var rp: Node = get_tree().get_first_node_in_group("descanso")
		rp.rest()
		await get_tree().process_frame
		var panel: Node = get_tree().get_first_node_in_group("painel_atributos")
		res12.append(["descansar com pontos abre o painel e segura Aren", panel != null and aren.estado == aren.Estado.CENA, ""])
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_painel.png"))
		if panel:
			panel.add("velocidade", 4)
			panel.add("forca", 2)
			panel.add("folego", 1)
			panel.add("destreza", 3)   # não há pontos: não entra
			panel.confirm()
		await get_tree().process_frame
		res12.append(["confirmar aplica e devolve o controle", Atributos.pontos == 0 and Atributos.niveis.velocidade == 4 and Atributos.niveis.forca == 2 and Atributos.niveis.destreza == 0 and aren.estado != aren.Estado.CENA,
			str(Atributos.niveis)])
		res12.append(["velocidade: passo +6%", absf(aren.walk_speed / w0 - 1.06) < 0.005, "%.2f → %.2f" % [w0, aren.walk_speed]])
		res12.append(["força: dano +5%; fôlego: estamina +4%", absf(aren.damage_mult() / dm0 - 1.05) < 0.005 and absf(aren.rig.combatant.max_estamina() / st0 - 1.04) < 0.005,
			"dano %.3f, estamina %.0f → %.0f" % [aren.damage_mult(), st0, aren.rig.combatant.max_estamina()]])
		Atributos.niveis.destreza = 10
		aren._drawn = true
		aren.model.put_sword(true)
		aren.attack(&"aren_leve")
		await get_tree().process_frame
		var sc: float = aren.rig.player.speed_scale
		await get_tree().create_timer(1.0).timeout
		res12.append(["destreza 10: golpe 15% mais rápido, e só no golpe", absf(sc - 1.15) < 0.01 and aren.rig.player.speed_scale == 1.0, "%.2f" % sc])
		# morrer não tira pontos; volta à última fogueira
		var before: int = Atributos.total()
		var snap: Dictionary = Atributos.to_dict()
		Atributos.reset()
		Atributos.from_dict(snap)
		res12.append(["os pontos ficam no save (ida e volta)", before == 17 and Atributos.total() == 17 and Atributos.niveis.velocidade == 4, "total %d" % before])
		Atributos.silencioso = false
		aren.scripted = false
		var ok12 := 0
		for r12 in res12:
			print("ATR %s  %s  %s" % ["OK    " if r12[1] else "FALHA ", r12[0], r12[2]])
			ok12 += 1 if r12[1] else 0
		print("ATR resultado: %d ok, %d falhas" % [ok12, res12.size() - ok12])
	if "--side-test" in args:
		# histórias secundárias: as pessoas no mundo (no chão), a entrega da
		# carta de Ivar até o irmão, a caixa de Ysra, as janelas, o túmulo; e o
		# epílogo secreto depois do final
		var st9: Node = find_child("Mundo_Continuo", true, false)
		var SideRef := load("res://world/stream/side_stories.gd")
		var res11 := []
		var dbx5: Node = find_child("Dialogo", true, false)
		var pick_seq := []
		var finish5 := func() -> void:
			for i in 300:
				if not InkBridge.active:
					break
				if dbx5._cur.get("type", "") == "choices":
					dbx5._pick(pick_seq.pop_front() if not pick_seq.is_empty() else 0)
				else:
					dbx5._advance()
				await get_tree().process_frame
		aren.rig.combatant.invulneravel = true
		var placed := 0
		var bad := []
		for n in SideRef.npcs():
			var q: Vector2 = n.p
			aren.revive(Vector3(q.x + 1.5, TerrainGen.height(q.x + 1.5, q.y + 1.5) + 1.2 if q.x < TerrainGen.LUMEN_X - 1.0 else 1.2, q.y + 1.5))
			aren.rig.combatant.invulneravel = true
			await get_tree().create_timer(1.6).timeout
			var npc: Node = st9._npcs.get(n.nome)
			if npc and is_instance_valid(npc):
				var gy := TerrainGen.height(q.x, q.y) if q.x < TerrainGen.LUMEN_X - 1.0 else 0.0
				if absf(npc.global_position.y - (gy + 0.9)) < 0.8:
					placed += 1
				else:
					bad.append("%s y %.1f chão %.1f" % [n.nome, npc.global_position.y, gy])
			else:
				bad.append(n.nome + " não apareceu")
		res11.append(["as oito pessoas aparecem, de pé no chão", placed == SideRef.npcs().size(), str(bad)])
		# a entrega: o mensageiro, a carta, o irmão
		pick_seq = [0]
		InkBridge.run("sec_mensageiro")
		await finish5.call()
		var got: bool = Inventory.has("carta_ivar") and NarrativeState.get_flag("sec.caixa", false)
		InkBridge.run("sec_irmao")
		await finish5.call()
		res11.append(["a entrega: o mensageiro dá a carta; o irmão recebe", got and not Inventory.has("carta_ivar") and NarrativeState.get_flag("sec.entrega_fim", false), ""])
		NarrativeState.set_flag("cap3.ysra", true)
		InkBridge.run("cap3_ysra")
		await finish5.call()
		res11.append(["a caixa de Ysra: a carta do ano 8", Inventory.has("carta_aren") and NarrativeState.get_flag("sec.carta", false), ""])
		# o túmulo e as janelas estão no mundo
		var jan: Vector2 = SideRef._lm("janelas")
		aren.revive(Vector3(jan.x, TerrainGen.height(jan.x, jan.y + 5.0) + 1.2, jan.y + 5.0))
		aren.rig.combatant.invulneravel = true
		await get_tree().create_timer(2.0).timeout
		var lit := 0
		for lb in get_tree().get_nodes_in_group("luz_habitada"):
			if str(lb.get("owner_id")).begins_with("janelas_"):
				lit += 1
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_janelas.png"))
		var cem: Vector2 = SideRef._lm("cemiterio")
		aren.revive(Vector3(cem.x + 6.5, TerrainGen.height(cem.x + 6.5, cem.y + 2.0) + 1.2, cem.y + 2.0))
		aren.rig.combatant.invulneravel = true
		await get_tree().create_timer(2.0).timeout
		res11.append(["a casa das janelas acesas (4 luzes) e o túmulo de Ivar", lit == 4 and find_child("Ver_sec_tumulo", true, false) != null, "%d luzes" % lit])
		# o epílogo secreto depois do final IV
		var en2: Node = find_child("Finais", true, false)
		var seen2 := []
		Events.dialogue_ended.connect(func(k): seen2.append(k))
		NarrativeState.set_flag("prologo.mapa", true)
		en2.test_mode = true
		en2.force = "IV"
		Events.story_event.emit("cena", "final")
		for i in 600:
			if en2.stage == "fim":
				break
			if InkBridge.active:
				if dbx5._cur.get("type", "") == "choices":
					dbx5._pick(0)
				else:
					dbx5._advance()
			await get_tree().create_timer(0.1).timeout
		res11.append(["o epílogo secreto: a carta depois do final, Mara pode receber (IV)", seen2.has("epilogo_carta") and str(NarrativeState.get_flag("epilogo.destino", "")) == "entregou" and seen2.has("ultima_cena"), str(seen2)])
		aren.scripted = false
		var ok11 := 0
		for r11 in res11:
			print("SEC %s  %s  %s" % ["OK    " if r11[1] else "FALHA ", r11[0], r11[2]])
			ok11 += 1 if r11[1] else 0
		print("SEC resultado: %d ok, %d falhas" % [ok11, res11.size() - ok11])
	if "--final-test" in args:
		# Cap. 8: Mara volta ao alto do farol depois da estrada antiga; a última
		# conversa começa sozinha; cada um dos quatro finais com a sua direção,
		# a última cena (a mesa dos mapas) e os créditos
		var st8: Node = find_child("Mundo_Continuo", true, false)
		var en: Node = find_child("Finais", true, false)
		var SalmarRef2 := load("res://world/stream/salmar.gd")
		var res10 := []
		var dbx4: Node = find_child("Dialogo", true, false)
		var seen := []
		Events.dialogue_ended.connect(func(k): seen.append(k))
		for kf in ["cap6.vida", "cap6.carta", "cap6.aren", "cap6.noite", "cap6.fim", "cap7.inicio", "cap7.fim"]:
			NarrativeState.set_flag(kf, true)
		NarrativeState.set_flag("cap6.farol", "verdade")
		NarrativeState.set_flag("cap6.passado", "x")
		en.test_mode = true
		var fv: Vector2 = TerrainGen.FAROL
		aren.revive(Vector3(fv.x - 6.0, TerrainGen.height(fv.x - 6.0, fv.y + 5.0) + 1.2, fv.y + 5.0))
		aren.rig.combatant.invulneravel = true
		await get_tree().create_timer(2.0).timeout
		Events.story_event.emit("cena", "volta_farol")
		await get_tree().create_timer(0.5).timeout
		var m8: Node = st8._npcs.get("Mara")
		res10.append(["depois da estrada antiga, Mara está no alto do farol", m8 != null and m8.global_position.y > TerrainGen.height(fv.x, fv.y) + 8.0 and m8.get_node("Falar").knot == "cap8_ultima", ""])
		for fin in ["IV", "III", "II", "I"]:
			NarrativeState.set_flag("cap8.decisao", "")
			en.stage = ""
			en.force = fin
			seen.clear()
			if fin != "IV":
				st8._mara_to_top()
				for lb in get_tree().get_nodes_in_group("luz_habitada"):
					lb.visible = true
			var top8: Vector3 = SalmarRef2.top()
			aren.visible = true
			aren.revive(top8 + Vector3(-1.0, 1.2, 0.8))
			aren.rig.combatant.invulneravel = true
			var t8 := 0.0
			while t8 < 6.0 and not (InkBridge.active and InkBridge.current == "cap8_ultima"):
				await get_tree().create_timer(0.2).timeout
				t8 += 0.2
			var started := InkBridge.active and InkBridge.current == "cap8_ultima"
			var shot_f := false
			var shot_m := false
			for i in 400:
				if en.stage == "fim":
					break
				if InkBridge.active:
					if dbx4._cur.get("type", "") == "choices":
						dbx4._pick(0)
					else:
						dbx4._advance()
				if InkBridge.active and InkBridge.current == "final_" + fin and not shot_f:
					shot_f = true
					await get_tree().create_timer(1.2).timeout
					get_viewport().get_texture().get_image().save_png(path.replace(".png", "_final%s.png" % fin))
				if fin == "IV" and InkBridge.active and InkBridge.current == "ultima_cena" and not shot_m:
					shot_m = true
					await get_tree().create_timer(1.5).timeout
					get_viewport().get_texture().get_image().save_png(path.replace(".png", "_mapa.png"))
				await get_tree().create_timer(0.15).timeout
			var extra := ""
			var ok_dir := true
			match fin:
				"II":
					ok_dir = seen.has("final_II_luz")
				"III":
					var lit := false
					for lb in get_tree().get_nodes_in_group("luz_habitada"):
						if lb.get("owner_id") == "farol_salmar" and lb.visible:
							lit = true
					ok_dir = seen.has("final_III_aurora") and not lit
					extra = "farol apagado %s" % (not lit)
			res10.append(["final %s: a conversa começa sozinha, o final, a última cena e os créditos" % fin,
				started and seen.count("cap8_ultima") == 1 and seen.has("final_" + fin) and seen.has("ultima_cena") and en.stage == "fim" and ok_dir and str(NarrativeState.get_flag("jogo.final", "")) == fin,
				"%s %s" % [str(seen), extra]])
		aren.scripted = false
		var ok10 := 0
		for r10 in res10:
			print("FINAL8 %s  %s  %s" % ["OK    " if r10[1] else "FALHA ", r10[0], r10[2]])
			ok10 += 1 if r10[1] else 0
		print("FINAL8 resultado: %d ok, %d falhas" % [ok10, res10.size() - ok10])
	if "--figura-test" in args:
		# Cap. 7: a introdução com Mara, a estrada antiga, a placa e os passos, a
		# figura sem reflexo, o estilo pela telemetria, a parada no meio da luta,
		# a volta depois de cair e a finalização (a insígnia, o farol)
		var ff: Node = find_child("LutaFigura", true, false)
		var res9 := []
		var dbx3: Node = find_child("Dialogo", true, false)
		var finish3 := func() -> void:
			for i in 200:
				if not InkBridge.active:
					break
				if dbx3._cur.get("type", "") == "choices":
					dbx3._pick(0)
				else:
					dbx3._advance()
				await get_tree().process_frame
		for kf in ["cap6.vida", "cap6.carta", "cap6.aren", "cap6.noite", "cap6.fim"]:
			NarrativeState.set_flag(kf, true)
		NarrativeState.set_flag("cap6.passado", "x")
		aren.rig.combatant.invulneravel = true
		InkBridge.run("cap6_mara")
		await finish3.call()
		res9.append(["Mara pergunta o que ele vai fazer (introdução)", NarrativeState.get_flag("cap7.inicio", false), ""])
		aren.revive(Vector3(412.0, 1.2, TerrainGen.old_road_z(412.0)))
		aren.rig.combatant.invulneravel = true
		await get_tree().create_timer(1.5).timeout
		aren.scripted = true
		aren.scripted_dir = Vector2(-1, 0)
		var min_up := 99.0
		for i in 90:
			await get_tree().physics_frame
			min_up = minf(min_up, aren.global_position.y - TerrainGen.height(aren.global_position.x, aren.global_position.z))
		aren.scripted_dir = Vector2.ZERO
		var e_old: MapEntry = Cartography.entries.get(&"estrada_antiga")
		res9.append(["a estrada antiga a oeste da vila (chão contínuo, no mapa antigo)", Cartography.regiao == "salmar" and min_up > 0.5 and e_old != null and e_old.no_mapa_antigo,
			"%s x %.1f, acima do chão %.2f" % [Cartography.regiao, aren.global_position.x, min_up]])
		# lê a placa de perto, como o jogador
		var sgn: Vector2 = load("res://world/stream/estrada_antiga.gd").SIGN
		aren.revive(Vector3(sgn.x, TerrainGen.height(sgn.x, sgn.y + 1.0) + 1.2, sgn.y + 1.0))
		aren.rig.combatant.invulneravel = true
		await get_tree().create_timer(0.5).timeout
		InkBridge.run("cap7_placa")
		await finish3.call()
		var t9 := 0.0
		while t9 < 20.0 and not (InkBridge.active and InkBridge.current == "cap7_figura"):
			await get_tree().create_timer(0.25).timeout
			t9 += 0.25
		res9.append(["a placa, os passos: a figura vem pela estrada", InkBridge.current == "cap7_figura" and is_instance_valid(ff.figura), "%.1f s, %s" % [t9, ff.state]])
		var refl_ok := is_instance_valid(ff.figura)
		var shadow := false
		if refl_ok:
			for g in ff.figura.find_children("*", "GeometryInstance3D", true, false):
				var gi := g as GeometryInstance3D
				if gi.layers & (1 << (AsciiView.LAYER_MUNDO - 1)):
					refl_ok = false

		shadow = refl_ok and ff.figura.model.shadow != null and ff.figura.model.shadow.visible
		res9.append(["a figura não tem reflexo, mas tem sombra", refl_ok and shadow, "sem reflexo %s, sombra %s" % [refl_ok, shadow]])
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_figura.png"))
		await finish3.call()
		await get_tree().create_timer(0.5).timeout
		res9.append(["a conversa leva à luta", ff.state == "luta", ff.state])
		# o estilo vem da telemetria
		var keep: Dictionary = Telemetry.data.duplicate(true)
		var styles := {}
		for case in [["agressivo", {"ataques": 60, "segundos_combate": 50.0, "recuo": 1.0, "esquivas": 2, "defesas": 8, "paciencia_soma": 5.0, "paciencia_n": 20}],
				["recuo", {"ataques": 10, "segundos_combate": 50.0, "recuo": 20.0, "esquivas": 30, "defesas": 3, "paciencia_soma": 10.0, "paciencia_n": 10}],
				["paciente", {"ataques": 15, "segundos_combate": 50.0, "recuo": 2.0, "esquivas": 3, "defesas": 10, "paciencia_soma": 30.0, "paciencia_n": 10, "ataques_abertura": 8}]]:
			Telemetry.data = {"cap1": case[1]}
			ff.compute_style()
			styles[case[0]] = ff.dominante
		Telemetry.data = keep
		res9.append(["telemetria vira estilo (agressivo, recuo, paciente)", styles.agressivo == "agressivo" and styles.recuo == "recuo" and styles.paciente == "paciente", str(styles)])
		# agressivo: cadeias
		ff.force_style = "agressivo"
		ff.compute_style()
		ff._pick_mode()
		aren.scripted_dir = Vector2.ZERO
		await get_tree().create_timer(9.0).timeout
		res9.append(["agressivo encadeia os golpes de Aren", ff.stats.cadeias >= 1, str(ff.stats)])
		# recuo: esquiva para trás quando Aren ataca e contra-ataca
		ff.force_style = "recuo"
		ff.compute_style()
		ff._pick_mode()
		aren._drawn = true
		aren.model.put_sword(true)
		for i in 10:
			ff._mode = "recuo"
			ff._mode_t = 5.0
			var fpos: Vector3 = ff.figura.global_position
			aren.face_target = ff.figura
			if aren.global_position.distance_to(fpos) > 2.2:
				aren.scripted_dir = Vector2(fpos.x - aren.global_position.x, fpos.z - aren.global_position.z).normalized()
				await get_tree().create_timer(0.5).timeout
				aren.scripted_dir = Vector2.ZERO
			aren.attack(&"aren_leve")
			await get_tree().create_timer(1.0).timeout
		aren.face_target = null
		res9.append(["recuo: esquiva e contra-ataca", ff.stats.esquivas >= 1 and ff.stats.contra >= 1, str(ff.stats)])
		# paciente: em guarda, pune a recuperação do golpe de Aren
		ff.force_style = "paciente"
		ff.compute_style()
		var p0: int = ff.stats.punicoes
		ff.figura.rig.combatant.invulneravel = true
		for i in 8:
			ff._mode = "paciente"
			ff._mode_t = 5.0
			var fpos2: Vector3 = ff.figura.global_position
			aren.face_target = ff.figura
			if aren.global_position.distance_to(fpos2) > 2.2:
				aren.scripted_dir = Vector2(fpos2.x - aren.global_position.x, fpos2.z - aren.global_position.z).normalized()
				await get_tree().create_timer(0.5).timeout
				aren.scripted_dir = Vector2.ZERO
			aren.attack(&"aren_pesado")
			await get_tree().create_timer(1.6).timeout
		aren.face_target = null
		ff.figura.rig.combatant.invulneravel = false
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_luta.png"))
		res9.append(["paciente: espera em guarda e pune a recuperação", ff.stats.punicoes > p0, str(ff.stats)])
		# a parada: na metade, a figura para; Aren espera
		ff.figura.rig.combatant.vida = ff.figura.rig.combatant.vida_max * 0.52
		ff.figura.rig.combatant.take_hit(load("res://combat/attack_data/aren_leve.tres"), aren)
		await get_tree().create_timer(0.5).timeout
		var stopped: bool = ff.state == "parado"
		await get_tree().create_timer(5.5).timeout
		var waited := str(NarrativeState.get_flag("cap7.parado", "")) == "esperou"
		await get_tree().create_timer(4.5).timeout
		res9.append(["na metade ela para; esperar faz ela abaixar a espada e voltar", stopped and waited and ff.state == "luta", "parou %s, esperou %s, %s" % [stopped, waited, ff.state]])
		# Aren cai: a figura volta sozinha e a conversa é curta
		aren.rig.combatant.invulneravel = false
		Events.actor_died.emit(aren)
		await get_tree().create_timer(0.3).timeout
		var reset_ok: bool = ff.state == "espera" and ff.figura == null
		await get_tree().create_timer(3.2).timeout
		var up_at := Vector2(aren.global_position.x, aren.global_position.z).distance_to(TerrainGen.ANTIGA)
		reset_ok = reset_ok and up_at < 20.0
		aren.rig.combatant.invulneravel = true
		var t10 := 0.0
		while t10 < 20.0 and not (InkBridge.active and InkBridge.current == "cap7_figura"):
			await get_tree().create_timer(0.25).timeout
			t10 += 0.25
		var lines_n := 0
		for i in 50:
			if not InkBridge.active:
				break
			lines_n += 1
			dbx3._advance()
			await get_tree().process_frame
		await get_tree().create_timer(0.4).timeout
		res9.append(["depois de cair, Aren levanta ali perto; ela volta e a luta recomeça sem a conversa inteira", reset_ok and ff.state == "luta" and lines_n <= 3,
			"levantou a %.1f m, %.1f s, %d falas, %s" % [up_at, t10, lines_n, ff.state]])
		res9.append(["toca a faixa do Homem que Voltou", Sound.track_now == "homem_que_voltou" or not Sound.has_tracks(), Sound.track_now])
		# a finalização: a insígnia e a volta ao farol
		ff.figura.rig.combatant.vida = 1.0
		ff.figura.rig.combatant.take_hit(load("res://combat/attack_data/aren_pesado.tres"), aren)
		await get_tree().create_timer(2.6).timeout
		var fim_scene := InkBridge.active and InkBridge.current == "cap7_fim"
		await finish3.call()
		await get_tree().create_timer(4.0).timeout
		var pl9 := Vector2(aren.global_position.x, aren.global_position.z)
		res9.append(["cai; a insígnia (guardou) e Aren volta ao farol", fim_scene and Inventory.has("insignia_aren") and NarrativeState.get_flag("cap7.fim", false) and pl9.distance_to(TerrainGen.FAROL) < 12.0,
			"cena %s, item %s, farol a %.1f m" % [fim_scene, Inventory.has("insignia_aren"), pl9.distance_to(TerrainGen.FAROL)]])
		aren.scripted = false
		var ok9 := 0
		for r9 in res9:
			print("FIGURA %s  %s  %s" % ["OK    " if r9[1] else "FALHA ", r9[0], r9[2]])
			ok9 += 1 if r9[1] else 0
		print("FIGURA resultado: %d ok, %d falhas" % [ok9, res9.size() - ok9])
	if "--edran-test" in args:
		# Chefe 3: a conversa leva à luta; a formação traz um soldado real e uma
		# ilusão que só existe no reflexo; Edran caído abre a finalização
		var ef: Node = find_child("LutaEdran", true, false)
		var res7 := []
		aren.rig.combatant.invulneravel = true
		aren.revive(Vector3(450.0, 1.2, -66.0))
		await get_tree().create_timer(2.0).timeout
		res7.append(["mapa troca para Halven", Cartography.regiao == "halven", Cartography.regiao])
		res7.append(["a nave é alagada (o pé afunda)", aren.global_position.y - 0.88 < -0.55, "pé %.2f" % (aren.global_position.y - 0.88)])
		Events.story_event.emit("cena", "luta_edran")
		await get_tree().create_timer(1.0).timeout
		res7.append(["a luta começa", ef.state == "luta" and is_instance_valid(ef.edran), ef.state])
		aren.revive(Vector3(450.0, 1.2, -73.0))
		ef.edran.global_position = Vector3(450.0, 0.4, -77.5)
		await get_tree().create_timer(0.4).timeout
		ef.formation()
		await get_tree().create_timer(1.2).timeout
		var real_n: Node = null
		var ill_n: Node = null
		for n in ef._spawned:
			if is_instance_valid(n) and n != ef.edran:
				if n.has_meta("ilusao"):
					ill_n = n
				else:
					real_n = n
		var ill_layers_ok := ill_n != null
		if ill_n:
			for g in ill_n.find_children("*", "GeometryInstance3D", true, false):
				if (g as GeometryInstance3D).layers != 1 << (AsciiView.LAYER_SO_REFLEXO - 1):
					ill_layers_ok = false
		res7.append(["formação: um real (corpo) e uma ilusão (só reflexo, sem corpo)", real_n != null and real_n.collision_layer != 0 and ill_layers_ok and ill_n.collision_layer == 0,
			"real %s, ilusão %s" % [real_n != null, ill_layers_ok]])
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_formacao.png"))
		ef.skip_scene = true
		ef.edran.rig.combatant.vida = 1.0
		ef.edran.rig.combatant.take_hit(load("res://combat/attack_data/aren_pesado.tres"), aren)
		await get_tree().create_timer(0.8).timeout
		res7.append(["Edran cai e a luta se resolve", ef.state == "fim" and str(NarrativeState.get_flag("cap5.luta", "")) == "derrotado", ef.state])
		var ok7 := 0
		for r7 in res7:
			print("EDRAN %s  %s  %s" % ["OK    " if r7[1] else "FALHA ", r7[0], r7[2]])
			ok7 += 1 if r7[1] else 0
		print("EDRAN resultado: %d ok, %d falhas" % [ok7, res7.size() - ok7])
	if "--seris-test" in args:
		# Chefe 2: começa ao entrar no cais depois da barricada; interrompe o
		# golpe pesado com uma carga; e cada uma das quatro resoluções
		var fight: Node = find_child("LutaSeris", true, false)
		var res6 := []
		NarrativeState.set_flag("cap4.resposta", "sei")
		aren.rig.combatant.invulneravel = true
		var dbx: Node = find_child("Dialogo", true, false)
		var finish := func() -> void:
			# leva a conversa até o fim, como o jogador (primeira opção)
			for i in 120:
				if not InkBridge.active:
					break
				if dbx._cur.get("type", "") == "choices":
					dbx._pick(0)
				else:
					dbx._advance()
				await get_tree().process_frame
		var enter := func() -> void:
			aren.revive(Vector3(440.0, 1.2, -17.0))
			await get_tree().create_timer(1.2).timeout
		await enter.call()
		res6.append(["a luta começa ao entrar no cais", fight.state == "luta" and is_instance_valid(fight.seris), fight.state])
		await get_tree().create_timer(3.2).timeout
		res6.append(["toca a faixa de Seris", Sound.track_now == "seris" or not Sound.has_tracks(), Sound.track_now])
		# interrupção: Aren começa o golpe pesado perto dela
		fight.seris.global_position = aren.global_position + Vector3(2.5, 0, 0)
		var c0: int = fight.stats.interrupcoes
		aren._drawn = true
		aren.model.put_sword(true)
		aren.attack(&"aren_pesado")
		await get_tree().create_timer(1.2).timeout
		res6.append(["golpe pesado perto dela vira carga caindo", fight.stats.interrupcoes > c0, "%d cargas" % fight.stats.cargas])
		# (a) proteger: fica junto dos moradores presos
		aren.revive(Vector3(fight.TRAPPED.x, 1.2, fight.TRAPPED.y + 0.4))
		await get_tree().create_timer(8.0).timeout
		res6.append(["proteger os moradores resolve", str(NarrativeState.get_flag("cap4.seris", "")) == "protegeu", str(NarrativeState.get_flag("cap4.seris", ""))])
		await get_tree().create_timer(1.5).timeout
		res6.append(["a cena do depois começa", InkBridge.active and InkBridge.current == "cap4_depois", InkBridge.current])
		await finish.call()
		fight.skip_scene = true
		# (b) correntes: E nos três postes
		fight.reset_for_test()
		await enter.call()
		for i in 3:
			var q: Vector2 = fight.POSTS[i]
			aren.revive(Vector3(q.x, 1.2, q.y - 0.9))
			await get_tree().create_timer(0.5).timeout
			Input.action_press("interagir")
			await get_tree().create_timer(0.15).timeout
			Input.action_release("interagir")
			await get_tree().create_timer(0.2).timeout
		res6.append(["soltar as três correntes resolve", str(NarrativeState.get_flag("cap4.seris", "")) == "correntes", str(NarrativeState.get_flag("cap4.seris", ""))])
		await get_tree().create_timer(1.5).timeout
		await finish.call()
		# (c) recuar: ela pede distância; Aren se afasta sem atacar
		fight.reset_for_test()
		await enter.call()
		fight.seris.rig.combatant.health_changed.emit(0.5)
		aren.revive(Vector3(fight.seris.global_position.x - 14.0, 1.2, -17.0))
		await get_tree().create_timer(0.5).timeout
		res6.append(["recuar quando ela pede distância resolve", str(NarrativeState.get_flag("cap4.seris", "")) == "recuou", str(NarrativeState.get_flag("cap4.seris", ""))])
		await get_tree().create_timer(1.5).timeout
		await finish.call()
		# (d) derrotar: ela se senta, não morre
		fight.reset_for_test()
		await enter.call()
		fight.seris.rig.combatant.health_changed.emit(0.1)
		await get_tree().create_timer(0.5).timeout
		res6.append(["derrotada, ela se senta (não morre)", str(NarrativeState.get_flag("cap4.seris", "")) == "derrotou" and not fight.seris.is_dead(), str(NarrativeState.get_flag("cap4.seris", ""))])
		await get_tree().create_timer(4.0).timeout
		res6.append(["a música volta à ambientação", Sound.track_now == "ambiente" or not Sound.has_tracks(), Sound.track_now])
		var ok6 := 0
		for r6 in res6:
			print("SERIS %s  %s  %s" % ["OK    " if r6[1] else "FALHA ", r6[0], r6[2]])
			ok6 += 1 if r6[1] else 0
		print("SERIS resultado: %d ok, %d falhas" % [ok6, res6.size() - ok6])
	if "--porto-test" in args:
		# Porto Velho (Cap. 4, 1ª etapa): passagem do rio, mapa, lugares,
		# cena da barricada, Seris e Tovan, e a passagem alagada que devolve
		var st4: Node = find_child("Mundo_Continuo", true, false)
		var res5 := []
		aren.revive(Vector3(350.0, 1.2, -14.0))
		await get_tree().create_timer(1.5).timeout
		aren.scripted = true
		aren.scripted_run = true
		aren.scripted_dir = Vector2(1, 0)
		var lo := 99.0
		for i in 120:
			await get_tree().create_timer(0.2).timeout
			lo = minf(lo, aren.global_position.y)
			if aren.global_position.x > 420.0:
				break
		aren.scripted_dir = Vector2.ZERO
		aren.scripted_run = false
		res5.append(["atravessa o morro pela trilha do rio", aren.global_position.x > 418.0 and lo > 0.4, "x %.1f, menor y %.2f" % [aren.global_position.x, lo]])
		res5.append(["mapa troca para Porto Velho", Cartography.regiao == "porto_velho", Cartography.regiao])
		aren.revive(Vector3(TerrainGen.BARRICADE_X - 11.0, 1.2, -16.5))
		await get_tree().create_timer(1.0).timeout
		aren.scripted_dir = Vector2(1, 0)
		await get_tree().create_timer(2.4).timeout
		aren.scripted_dir = Vector2.ZERO
		await get_tree().create_timer(0.8).timeout
		res5.append(["a cena da barricada começa sozinha", InkBridge.active and st4._barricade_started, "x %.1f" % aren.global_position.x])
		res5.append(["Seris e Tovan na barricada", st4._npcs.has("Seris") and st4._npcs.has("TovanPorto"), ""])
		res5.append(["armazéns e barricada no mapa", Cartography.level(&"barricada") == 2, ""])
		aren.scripted = false
		var ok5 := 0
		for r5 in res5:
			print("PORTO %s  %s  %s" % ["OK    " if r5[1] else "FALHA ", r5[0], r5[2]])
			ok5 += 1 if r5[1] else 0
		print("PORTO resultado: %d ok, %d falhas" % [ok5, res5.size() - ok5])
	if "--lumen-test" in args:
		# interior de Lúmen (Cap. 3): mapa da cidade, personagens das cenas,
		# lugares no mapa e andar pela rua principal até o arquivo sem cair
		var st3: Node = find_child("Mundo_Continuo", true, false)
		var res4 := []
		var g := LumenCityRef.gate_z()
		aren.revive(Vector3(TerrainGen.LUMEN_X + 3.0, 1.2, g))
		await get_tree().create_timer(2.0).timeout
		res4.append(["mapa troca para Lúmen", Cartography.regiao == "lumen", Cartography.regiao])
		var want := {"Moradora": "cap3_casa", "Ysra": "cap3_ysra", "Neris": "cap3_neris", "Tovan": "cap3_tovan"}
		aren.scripted = true
		aren.scripted_dir = Vector2(1, 0)
		var lowest := 99.0
		for i in 110:
			await get_tree().create_timer(0.2).timeout
			lowest = minf(lowest, aren.global_position.y)
			if aren.global_position.x > 344.0:
				break
		aren.scripted_dir = Vector2.ZERO
		aren.scripted = false
		res4.append(["anda pela rua até o arquivo sem cair", aren.global_position.x > 340.0 and lowest > 0.5, "x %.1f, menor y %.2f" % [aren.global_position.x, lowest]])
		var found := []
		for k in want:
			if st3._npcs.has(k) and is_instance_valid(st3._npcs[k]) and st3._npcs[k].get_node("Falar").knot == want[k] and not st3._npcs[k].get_node("Falar").once:
				found.append(k)
		res4.append(["personagens das cenas com as conversas", found.size() == 4, str(found)])
		res4.append(["arquivo e oficina entram no mapa", Cartography.level(&"arquivo") == 2 and Cartography.level(&"oficina") == 2, ""])
		var ok4 := 0
		for r4 in res4:
			print("LUMEN %s  %s  %s" % ["OK    " if r4[1] else "FALHA ", r4[0], r4[2]])
			ok4 += 1 if r4[1] else 0
		print("LUMEN resultado: %d ok, %d falhas" % [ok4, res4.size() - ok4])
	if "--cinzas-test" in args:
		# Estrada das Cinzas e muralhas de Lúmen (mundo contínuo, 2ª etapa)
		var st2: Node = find_child("Mundo_Continuo", true, false)
		var res3 := []
		aren.revive(Vector3(129.0, TerrainGen.height(129.0, TerrainGen.road_z(129.0)) + 1.2, TerrainGen.road_z(129.0)))
		await get_tree().create_timer(2.0).timeout
		res3.append(["mapa troca para a estrada", Cartography.regiao == "estrada_cinzas", Cartography.regiao])
		res3.append(["Elian na carroça, com a conversa", st2._npcs.has("Elian") and st2._npcs["Elian"].get_node("Falar").knot == "cap2_elian", ""])
		res3.append(["lugar entra no mapa ao chegar", Cartography.level(&"carroca") == 2, str(Cartography.level(&"carroca"))])
		# portão de Lúmen: fechado; a conversa com a guarda o abre
		var gz := TerrainGen.road_z(TerrainGen.LUMEN_X)
		aren.revive(Vector3(TerrainGen.LUMEN_X - 6.0, 1.2, gz))
		await get_tree().create_timer(2.0).timeout
		aren.scripted = true
		aren.scripted_dir = Vector2(1, 0)
		await get_tree().create_timer(2.5).timeout
		var blocked: float = aren.global_position.x
		Events.dialogue_ended.emit("cap3_guarda")
		await get_tree().create_timer(3.0).timeout
		await get_tree().create_timer(3.0).timeout
		aren.scripted_dir = Vector2.ZERO
		aren.scripted = false
		var inside: float = aren.global_position.x
		res3.append(["portão fechado antes da guarda, aberto depois", blocked < TerrainGen.LUMEN_X - 0.5 and inside > TerrainGen.LUMEN_X + 3.0 and aren.global_position.y > 0.5,
			"parou em x %.1f, entrou até x %.1f" % [blocked, inside]])
		# voltar à ponte troca o mapa de volta
		aren.revive(Vector3(20.0, 1.2, -12.0))
		await get_tree().create_timer(1.0).timeout
		res3.append(["mapa volta à Ponte de Arken", Cartography.regiao == "ponte_arken", ""])
		var ok3 := 0
		for r3 in res3:
			print("CINZAS %s  %s  %s" % ["OK    " if r3[1] else "FALHA ", r3[0], r3[2]])
			ok3 += 1 if r3[1] else 0
		print("CINZAS resultado: %d ok, %d falhas" % [ok3, res3.size() - ok3])
	if "--arrival-test" in args:
		# chegada do capítulo 1 (backlog 17): nasce longe da ponte e Garran não
		# sai do lugar enquanto Aren não entra na arena
		NarrativeState.set_flag("jogo.vindo_do_prologo", true)
		await _start_state()
		# (a cutscene da chegada já faz Aren andar pela estrada até perto do soldado)
		var g := find_child("Garran", true, false) as Node3D
		var g0: Vector3 = g.global_position
		var d0: float = ARRIVAL.distance_to(g0)
		var brain := g.get_node("Cerebro")
		var moved: float = g.global_position.distance_to(g0)
		var ok: bool = d0 > 30.0 and moved < 0.3 and brain.state == "espera" and aren.global_position.z > 10.0
		print("CHEGADA %s  Aren chega a %.0f m de Garran; depois da cutscene está em z %.1f, Garran se mexe %.2f m e segue em %s" % ["OK    " if ok else "FALHA ", d0, aren.global_position.z, moved, brain.state])
	if "--edge-test" in args:
		# oeste, leste e norte: paredões de rocha seguram; ao sul, a ravina: sem
		# parede invisível, quem passa da beira cai e a queda mata (por último:
		# o renascer vem depois)
		var probes := [[Vector3(-35.0, 1.2, 20.0), Vector2(-1, 0), "oeste"], [Vector3(35.0, 1.2, 32.0), Vector2(1, 0), "leste"],
			[Vector3(-30.0, 1.2, -33.0), Vector2(0, -1), "norte"], [Vector3(8.0, 1.2, 33.0), Vector2(0, 1), "sul (ravina)"]]
		var all_ok := true
		var info := []
		var fell := [false]
		Events.actor_died.connect(func(a): if a == aren: fell[0] = true)
		for pr in probes:
			aren.revive(pr[0])
			await get_tree().create_timer(0.5).timeout
			aren.scripted = true
			aren.scripted_run = true
			aren.scripted_dir = pr[1]
			for tq in 7:
				await get_tree().create_timer(0.5).timeout
			aren.scripted_dir = Vector2.ZERO
			aren.scripted_run = false
			var q: Vector3 = aren.global_position
			# a base torta das faixas altas fica até 1,6 m além da linha de ±40
			var inside := absf(q.x) < 41.8 and absf(q.z) < 37.0 and q.y > -1.0
			if pr[2] == "sul (ravina)":
				inside = fell[0]   # caiu na ravina e morreu da queda
				info.append("sul (ravina): caiu %s" % fell[0])
			else:
				info.append("%s %s" % [pr[2], q.snapped(Vector3.ONE * 0.1)])
			all_ok = all_ok and inside
		print("BORDA %s  rocha segura, ravina derruba: %s" % ["OK    " if all_ok else "FALHA ", ", ".join(info)])
	if "--ford-test" in args:
		var walk := func(t: float) -> float:
			aren.revive(Vector3(FORD_X, 1.2, 8.6))
			await get_tree().create_timer(0.8).timeout
			aren.scripted = true
			aren.scripted_dir = Vector2(0, -1)
			await get_tree().create_timer(t).timeout
			aren.scripted_dir = Vector2.ZERO
			return aren.global_position.z
		var z0: float = await walk.call(3.0)
		Cartography.map_add(&"vau_moinho", 1, &"npc:soldado")
		await get_tree().create_timer(2.0).timeout
		var z1: float = await walk.call(4.5)
		await get_tree().create_timer(0.3).timeout
		# antes do relato: entra no raso e a correnteza o segura antes da ilhota
		var ok := z0 > 2.9 and z1 < 2.5 and Cartography.level(&"vau_moinho") == 2
		print("VAU %s  fechado antes do relato (z %.1f), atravessa andando depois (z %.1f), fica conhecido (%d)" % ["OK    " if ok else "FALHA ", z0, z1, Cartography.level(&"vau_moinho")])
	if "--hud-test" in args:
		var hud := find_child("HUD", true, false)
		aren.revive(Vector3(0, 1.2, 30.0))
		aren.scripted = true
		aren.scripted_dir = Vector2(0, -1)
		await get_tree().create_timer(6.5).timeout
		var hid: bool = hud.cinematic_hidden()
		aren.scripted_dir = Vector2.ZERO
		await get_tree().create_timer(2.6).timeout
		var back: bool = not hud.cinematic_hidden()
		aren.scripted_dir = Vector2(0, 1)
		await get_tree().create_timer(6.0).timeout
		var hid2: bool = hud.cinematic_hidden()
		Events.player_damaged.emit(5.0)
		await get_tree().create_timer(0.6).timeout
		var dmg: bool = not hud.cinematic_hidden()
		aren.scripted_dir = Vector2.ZERO
		aren.scripted = false
		print("HUD %s  some andando à toa (%s), volta ao parar (%s), volta com dano (%s)" % ["OK    " if hid and back and hid2 and dmg else "FALHA ", hid and hid2, back, dmg])
		# objetivo segue a história (backlog 20)
		var HudS: Script = hud.get_script()
		var o0: String = HudS.objective_for_story()
		NarrativeState.set_flag("cap1.garran_fim", "morreu")
		NarrativeState.set_flag("cap3.porto", "nada")
		var o1: String = HudS.objective_for_story()
		NarrativeState.set_flag("cap7.inicio", true)
		var o2: String = HudS.objective_for_story()
		var obj_ok := o0.begins_with("Atravesse") and o1.contains("Porto Velho") and o2.contains("estrada antiga")
		print("HUD %s  objetivo segue a história: '%s' → '%s' → '%s'" % ["OK    " if obj_ok else "FALHA ", o0, o1, o2])
	for a3 in args:
		if a3.begins_with("--audio-dump="):
			if not Sound.ready_ok:
				await Sound.baked
			Sound.dump(a3.substr(13))
			print("SOM gravado em ", a3.substr(13))
	if "--combat-test" in args:
		await _combat_test()
	if "--flicker" in args:
		await _flicker_test("--walk" in args)
	if "--bench" in args:
		await _bench()
	if "--interact" in args:
		# abre o baú mais próximo ao alcance
		for ch in get_tree().get_nodes_in_group("bau"):
			if not ch.opened and ch._in_range:
				ch.open()
				break
		for i in 40:
			await get_tree().process_frame
	if "--inventory" in args:
		(find_child("HUD", true, false)).toggle_inventory()
		for i in 10:
			await get_tree().process_frame
		if "--pause-test" in args:
			var p0 := aren.global_position
			aren.scripted_dir = Vector2(1, 0)
			Input.action_press("ataque_leve")
			await get_tree().create_timer(1.0, true).timeout
			Input.action_release("ataque_leve")
			print("PAUSA jogo pausado: %s, Aren andou %.2f m, estado %s" % [get_tree().paused, p0.distance_to(aren.global_position), aren.estado])
			aren.scripted_dir = Vector2.ZERO
	if "--vision" in args:
		_key(KEY_V)
		for i in 90:
			await get_tree().process_frame
	if "--raw" in args:
		_key(KEY_F9)
		for i in 5:
			await get_tree().process_frame
	# Estrada de Veyr: espera as faixas de grama em volta de Aren
	var gvw: Node = find_child("GramaVeyr", true, false)
	if gvw and aren.global_position.z > 40.0:
		for i in 400:
			await get_tree().process_frame
			if gvw._pending.is_empty() and i > 30:
				break
	# mundo contínuo: espera os chunks em volta de Aren (senão a captura sai sem chão)
	var stw: Node = find_child("Mundo_Continuo", true, false)
	if stw and TerrainGen.in_domain(aren.global_position.x, aren.global_position.z):
		var calm := 0
		for i in 600:
			calm = calm + 1 if (stw._pending.is_empty() and stw._ready_q.is_empty()) else 0
			if calm > 30:
				break
			await get_tree().process_frame
		await get_tree().create_timer(0.5).timeout
	if "--pick" in args:
		# o que está em volta do pixel (870, 528) no quadro do print
		var vw4 := _view()
		var cam4: Camera3D = vw4.cam
		var seen4 := {}
		for gx in range(-3, 4):
			for gy in range(-3, 4):
				var px4 := Vector2(870 + gx * 12, 528 + gy * 12) * Vector2(vw4.world_vp.size) / Vector2(1920, 1080)
				var o4 := cam4.project_ray_origin(px4)
				var d4 := cam4.project_ray_normal(px4)
				for n4 in find_children("*", "GeometryInstance3D", true, false):
					var g4 := n4 as GeometryInstance3D
					if seen4.has(g4) or g4.has_meta("ascii_twin") or not g4.is_visible_in_tree():
						continue
					var bb4 := g4.global_transform * g4.get_aabb()
					if bb4.intersects_ray(o4, d4) != null:
						seen4[g4] = true
						var mn := (g4 as MeshInstance3D).mesh.get_class() if g4 is MeshInstance3D and (g4 as MeshInstance3D).mesh else ""
						print("PICK ", str(get_path_to(g4)).right(90), " ", g4.get_class(), " ", mn, " pos ", g4.global_position.snapped(Vector3.ONE * 0.1), " aabb ", bb4.size.snapped(Vector3.ONE * 0.1), " meta ", g4.get_meta("ascii_material", -1))
	get_viewport().get_texture().get_image().save_png(path)
	if "--debug" in args:
		var v := _view()
		v.id_vp.get_texture().get_image().save_png(path.replace(".png", "_id.png"))
		v.state_vp.get_texture().get_image().save_png(path.replace(".png", "_state.png"))
		v.refl_vp.get_texture().get_image().save_png(path.replace(".png", "_refl.png"))
		v.xray_vp.get_texture().get_image().save_png(path.replace(".png", "_xray.png"))
		print("AREN em ", aren.global_position)
		var idimg := v.id_vp.get_texture().get_image()
		var rc: PackedVector2Array = v.mat.get_shader_parameter("refl_cells")
		var lc: PackedVector2Array = v.mat.get_shader_parameter("light_cells")
		var i := 0
		for n in get_tree().get_nodes_in_group("luz_habitada"):
			var info := "LUZ %s conhecida=%s tela=%s reflexo=%s" % [n.owner_id, n.known, lc[i], rc[i]]
			if rc[i].x >= 0 and rc[i].y >= 0 and rc[i].x < 160 and rc[i].y < 52:
				var uv := (rc[i] + Vector2(0.5, 0.5)) * v.cell_px / Vector2(get_viewport().get_visible_rect().size)
				var px := idimg.get_pixelv(Vector2i(uv * Vector2(idimg.get_size())))
				info += " material_no_reflexo=%d" % roundi(px.r * 32.0)
			print(info)
			i += 1
	get_tree().quit()

func _dodge_test(aren: Node3D) -> void:
	var g := find_child("Garran", true, false)
	var gb := g.get_node("Cerebro")
	gb.set_physics_process(false)  # o teste comanda os golpes
	aren.model.put_sword(true)
	aren._drawn = true
	var leads := [0.7, 0.5, 0.35, 0.2, 0.05]
	for id in [&"garran_corte", &"garran_investida", &"garran_golpe_cima", &"garran_varredura"]:
		for lead in leads:
			for roll in [false, true]:
				g.revive(Vector3(0, 1.8, -2.0))
				g.rotation.y = 0.0
				aren.revive(Vector3(0, 1.5, 0.2))
				aren.rotation.y = PI
				aren.rig.combatant.estamina = 100.0
				await get_tree().create_timer(0.25).timeout
				var hit := [false]
				var conn := func(r, atk): if r != "esquivou" and r != "": hit[0] = true
				aren.hit_received.connect(conn)
				g.face_target = aren
				g.attack(id)
				var atk: AttackData = g.rig.attacks[id]
				await get_tree().create_timer(maxf(atk.antecipacao - lead, 0.0)).timeout
				# esquiva para trás e um pouco para o lado (para longe do golpe)
				# esquiva para o lado e um pouco para trás (o que um jogador faz)
				aren.dodge(Vector2(1.0, 0.35))
				if roll:
					await get_tree().create_timer(0.1).timeout
					aren.dodge(Vector2(1.0, 0.35))
				await get_tree().create_timer(atk.ativa + 0.6).timeout
				aren.hit_received.disconnect(conn)
				print("ESQUIVA %-18s antes %.2fs %-9s → %s" % [id, lead, "rolando" if roll else "passo", "ACERTOU" if hit[0] else "desviou"])
	gb.set_physics_process(true)

## Teste do M7: uma partida A e uma B com escolhas opostas. Imprime o que cada
## lugar mostra e salva capturas da ponte, da capela e da estrada.
func _world_test(aren: Node3D, path: String, which: String) -> void:
	var hud := find_child("HUD", true, false)
	var db := hud.get_node("Dialogo")
	var A := which == "A"
	# a capela de verdade: lê o livro (flashback, bilhete da torre, registro)
	aren.global_position = CHAPEL + Vector3(0, 1.2, -0.9)
	await get_tree().create_timer(0.4).timeout
	InkBridge.run("cap1_capela")
	await get_tree().create_timer(0.3).timeout
	for i in 12:
		if db._cur.get("type", "") == "choices":
			break
		db._advance()
	db._pick(1 if A else 0)  # A: só o nome; B: a justificativa
	db.auto_play(0)
	var luz := find_child("LuzTorre", true, false)
	print("MUNDO %s luz da torre conhecida depois da capela: %s" % [which, luz.known])
	# soldado: A ajuda, B ignora
	InkBridge.run("cap1_soldado")
	db.auto_play(0 if A else 3)
	# Garran resolvido e o destino do estandarte
	NarrativeState.set_flag("cap1.garran_fim", "sucumbiu" if A else "morreu")
	var g := find_child("Garran", true, false)
	if g:
		g.queue_free()
	InkBridge.run("cap1_estandarte")
	db.auto_play(2 if A else 0)  # A: enterrar; B: levar
	await get_tree().create_timer(0.5).timeout
	var vis := []
	for v in get_tree().get_nodes_in_group("variante_mundo"):
		if v.visible:
			vis.append(v.name)
	var s := find_child("SoldadoFerido", true, false)
	print("MUNDO %s estandarte=%s registro=%s soldado=%s" % [which, NarrativeState.get_flag("cap1.estandarte"), NarrativeState.get_flag("cap1.oren_registro"), NarrativeState.get_flag("cap1.soldado")])
	print("MUNDO %s variantes visíveis: %s · soldado caído: %s · livro: %s" % [which, vis, s._fall > 0.0, str(find_child("TextoDoLivro", true, false).text_fn.call()).replace("\n", " / ")])
	for spot in [["ponte", Vector3(-3.6, 1.5, 3.0)], ["capela", CHAPEL + Vector3(-1.4, 1.2, 0.8)], ["estrada", Vector3(3.0, 1.2, 16.2)]]:
		aren.global_position = spot[1]
		await get_tree().create_timer(1.2).timeout
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s_%s.png" % [which, spot[0]]))

## Teste da cartografia na cena real (cartografia.md §7).
func _carto_test(aren: Node3D, path: String) -> void:
	var C := Cartography
	var ok := [0, 0]
	var check := func(nome: String, cond: bool, extra := ""):
		ok[0 if cond else 1] += 1
		print("MAPA %s  %s  %s" % ["OK   " if cond else "FALHA", nome, extra])
	var hud := find_child("HUD", true, false)
	var db := hud.get_node("Dialogo")
	var mv := hud.get_node("Mapa")
	await get_tree().create_timer(0.3).timeout
	check.call("começa com rio, estrada e muralha conhecidos", C.level(&"rio") == 2 and C.level(&"estrada") == 2 and C.level(&"cidade") == 2)
	check.call("o resto começa desconhecido (papel vazio)", C.level(&"bosque") == 0 and C.level(&"vau_moinho") == 0)
	# soldado ferido: ajudar relata o vau
	var b0: int = Inventory.items.get("bandagens", 0)
	InkBridge.run("cap1_soldado")
	db.auto_play(0)
	check.call("soldado relata o vau (nível 1, fonte npc)", C.level(&"vau_moinho") == 1 and C.get_entry(&"vau_moinho").fonte == &"npc:soldado")
	check.call("ajudar gasta a bandagem", Inventory.items.get("bandagens", 0) == b0 - 1, "%d → %d" % [b0, Inventory.items.get("bandagens", 0)])
	# primeira abertura: "Não era assim." e o mapa
	mv.toggle()
	await get_tree().create_timer(0.2, true).timeout
	check.call("primeira abertura roda o mapa incompleto", InkBridge.current == "cap1_mapa_incompleto")
	db.auto_play(0)
	await get_tree().create_timer(0.4, true).timeout
	check.call("depois da cena o mapa abre", mv.is_open())
	get_viewport().get_texture().get_image().save_png(path.replace(".png", "_mapa1.png"))
	mv.close()
	# explorar: bosque (povoado sumiu) e lagoa (píer novo)
	# (o bosque pelo evento: ir até lá chama os desertores, e registrar em
	# combate é recusado de propósito)
	Events.place_discovered.emit("bosque", "Bosque das Carroças")
	aren.global_position = Vector3(17, 1.2, 15.5)
	await get_tree().create_timer(0.5).timeout
	# o vau e as ruínas
	aren.global_position = Vector3(FORD_X, 1.2, 8.6)
	await get_tree().create_timer(1.2).timeout
	aren.scripted = true
	aren.scripted_dir = Vector2(0, -1)
	await get_tree().create_timer(4.5).timeout
	aren.scripted_dir = Vector2.ZERO
	check.call("o vau leva à ilhota", aren.global_position.z < 3.0, str(aren.global_position))
	await get_tree().create_timer(0.6).timeout
	var diffs := C.differences()
	check.call("três diferenças com o mapa antigo", diffs.size() >= 3, str(diffs))
	# anotação reescrita com histórico, no tom de Aren (padrão de presença)
	NarrativeState.record_choice("teste.presenca", {"presenca": 3})
	var opts := _ink_options("cap1_registro_moinho")
	check.call("tom pessoal com padrão de presença", opts.has("Caiu. Atravessamos aqui, uma vez.") and not opts.has("Destruída. Contornar."), str(opts))
	var mp := find_child("RegistroMoinho", true, false)
	mp.register()
	await get_tree().create_timer(2.0).timeout
	db.auto_play(0)
	var e := C.get_entry(&"ruinas_moinho")
	check.call("anotação reescrita: a de Mara vira histórico", e.anotacoes.size() == 2 and e.anotacoes[0].substituida_por == 1 and e.anotacoes[0].tom == &"mara", "%d notas" % e.anotacoes.size())
	# o tom muda conforme o padrão
	for i in 3:
		NarrativeState.record_choice("teste.imposicao", {"imposicao": 4})
	var opts2 := _ink_options("cap1_registro_moinho")
	check.call("tom militar com padrão de imposição", opts2.has("Travessia perdida. Sem valor tático."), str(opts2))
	mv.open()
	mv._sel = mv._listed().find(e)
	mv._draw()
	await get_tree().create_timer(0.3, true).timeout
	get_viewport().get_texture().get_image().save_png(path.replace(".png", "_mapa2.png"))
	mv.close()
	# save / volta
	var st := C.to_dict()
	C.reset()
	C.set_region(load("res://world/greybox/ponte_arken_map.gd"))
	C.from_dict(st)
	check.call("save guarda conhecimento e anotações", C.level(&"vau_moinho") == 2 and C.get_entry(&"ruinas_moinho").anotacoes.size() == 2)
	print("MAPA resultado: %d ok, %d falhas" % ok)

## Opções que o Ink mostraria agora num nó (sem escolher).
func _ink_options(knot: String) -> Array:
	var s := InkStory.new()
	s.host = InkBridge
	s.load_files(["res://narrative/ink/cap1.ink"])
	s.start(knot)
	for i in 20:
		var r := s.next()
		if r.type == "choices":
			return r.choices.map(func(c): return c.text)
		if r.type == "end":
			break
	return []

## Mede para onde a lâmina aponta (no espaço de Aren: frente, lado, cima) ao
## longo de cada golpe: preparação, meio, impacto e fim.
func _swing_test(aren: Node3D) -> void:
	aren.model.put_sword(true)
	aren._drawn = true
	for id in [&"aren_leve", &"aren_leve_2", &"aren_leve_3", &"aren_pesado"]:
		aren.revive(Vector3(0, 1.2, 10.5))
		aren.rotation.y = 0.0
		aren.model.put_sword(true)
		aren._drawn = true
		await get_tree().create_timer(0.4).timeout
		aren.attack(id)
		var atk: AttackData = aren.current
		var line := "GOLPE %-12s" % id
		for frac in [0.95, 1.5, 2.0, 2.6]:
			# espera até a fase pedida
			for i in 120:
				if aren.atk_phase >= frac or aren.estado != aren.Estado.ATACANDO:
					break
				await get_tree().process_frame
			var b: Basis = aren.global_transform.basis.inverse() * aren.model.sword.global_transform.basis
			var tip: Vector3 = (b * Vector3(0, -1, 0)).normalized()
			var hand: Vector3 = aren.global_transform.inverse() * aren.model.sword.global_position
			line += "  f%.1f: frente %+.2f lado %+.2f cima %+.2f (mão y %+.2f)" % [frac, -tip.z, tip.x, tip.y, hand.y]
		print(line)
		await get_tree().create_timer(0.6).timeout
	# guarda e defesa
	aren.revive(Vector3(0, 1.2, 10.5))
	aren.model.put_sword(true)
	aren._drawn = true
	await get_tree().create_timer(0.6).timeout
	var b2: Basis = aren.global_transform.basis.inverse() * aren.model.sword.global_transform.basis
	var t2: Vector3 = b2 * Vector3(0, -1, 0)
	print("GUARDA  frente %+.2f lado %+.2f cima %+.2f" % [-t2.z, t2.x, t2.y])
	aren.scripted_block = true
	await get_tree().create_timer(0.6).timeout
	b2 = aren.global_transform.basis.inverse() * aren.model.sword.global_transform.basis
	t2 = b2 * Vector3(0, -1, 0)
	print("DEFESA  frente %+.2f lado %+.2f cima %+.2f" % [-t2.z, t2.x, t2.y])
	aren.scripted_block = false

## Som (M8, --audio-test): síntese, laços sem emenda, mistura pelo lugar,
## passos por superfície, aço, trovão e o silêncio antes do título.
func _audio_test(aren: Node3D) -> void:
	var ok := 0
	var bad := 0
	var check := func(name: String, cond: bool, info := "") -> void:
		print("SOM %s  %s  %s" % ["OK    " if cond else "FALHA ", name, info])
	var res := []
	if not Sound.ready_ok:
		await Sound.baked
	res.append(["síntese em segundo plano", Sound.bake_ms < 8000, "%d ms, %d sons" % [Sound.bake_ms, Sound.bank.size()]])
	var st := Sound.stats()
	var jumps := []
	for nm in Sound.LOOPS:
		jumps.append("%s %.1f×" % [nm, st[nm].laco])
	var seamless := true
	for nm in Sound.LOOPS:
		seamless = seamless and st[nm].laco < 4.0
	res.append(["laços sem emenda", seamless, ", ".join(jumps)])
	res.append(["chuva mais aguda que o vento", st["chuva"].zc > st["vento"].zc * 3.0, "%d × %d cruzamentos/s" % [st["chuva"].zc, st["vento"].zc]])
	res.append(["pedra mais seca que grama", st["passo_pedra"].seg <= st["passo_grama"].seg and st["aco_perfeito"].seg > st["aco"].seg, ""])
	# superfícies
	var surf := {Vector3(0, 0.3, 4): "pedra", Vector3(0, 0, 20): "terra", Vector3(-10, 0, 22): "grama",
		Vector3(16, 0.18, POND.get_center().y): "madeira", Vector3(21, -0.75, 5.5): "agua", CHAPEL + Vector3(0, 0, 1): "pedra"}
	var wrong := []
	for p in surf:
		if Sound.surface_at(p) != surf[p]:
			wrong.append("%s → %s (esperado %s)" % [p, Sound.surface_at(p), surf[p]])
	res.append(["superfície dos passos", wrong.is_empty(), ", ".join(wrong)])
	# mistura pelo lugar: rio perto × longe, cachoeira
	aren.revive(Vector3(-10, 1.2, 8.0))
	await get_tree().create_timer(2.5).timeout
	var near_rio := Sound.loop_db("rio")
	aren.revive(Vector3(-10, 1.2, 32.0))
	await get_tree().create_timer(2.5).timeout
	var far_rio := Sound.loop_db("rio")
	res.append(["o rio some longe da margem", near_rio - far_rio > 12.0, "%.1f dB na margem, %.1f dB a 25 m" % [near_rio, far_rio]])
	aren.revive(Vector3(LAKE.end.x + 2.0, 1.2, LAKE.get_center().y))
	await get_tree().create_timer(2.5).timeout
	res.append(["cachoeira alta perto dela", Sound.loop_db("cachoeira") > -12.0, "%.1f dB em %s" % [Sound.loop_db("cachoeira"), aren.global_position.snapped(Vector3.ONE * 0.1)]])
	# passos: andar e correr pela estrada (terra) e pela ponte (pedra)
	Sound.counts.clear()
	aren.revive(Vector3(0, 1.2, 24.0))
	aren.scripted = true
	aren.scripted_dir = Vector2(0, -1)
	await get_tree().create_timer(3.0).timeout
	var walk_terra: int = Sound.counts.get("passo_terra", 0)
	aren.scripted_run = true
	await get_tree().create_timer(3.4).timeout
	aren.scripted_dir = Vector2.ZERO
	aren.scripted_run = false
	aren.scripted = false
	var pedra: int = Sound.counts.get("passo_pedra", 0)
	res.append(["passos na terra e na pedra", walk_terra >= 4 and pedra >= 2, "terra %d, pedra %d, armadura %d" % [Sound.counts.get("passo_terra", 0), pedra, Sound.counts.get("armadura", 0)]])
	res.append(["armadura de Aren soa a cada passo", Sound.counts.get("armadura", 0) >= walk_terra, ""])
	# chuva: poças aparecem; pisar numa é "plash", a terra vira lama
	var wx0 := get_tree().get_first_node_in_group("clima")
	wx0.wetness = 1.0
	await get_tree().process_frame
	var poca: Node3D = get_tree().get_nodes_in_group("poca")[0]
	Sound.counts.clear()
	aren.revive(poca.global_position + Vector3(0, 0.88 + 0.3, 2.5))
	aren.scripted = true
	aren.scripted_dir = Vector2(0, -1)
	await get_tree().create_timer(2.2).timeout
	aren.scripted_dir = Vector2.ZERO
	aren.scripted = false
	res.append(["poça faz plash, terra molhada vira lama", Sound.counts.get("poca", 0) >= 1 and Sound.counts.get("passo_lama", 0) >= 1, str(Sound.counts)])
	wx0.wetness = 0.0
	# aço: golpe e defesa
	Sound.counts.clear()
	aren.revive(Vector3(0, 1.2, 12.0))
	aren.model.put_sword(true)
	aren._drawn = true
	aren._wpn_state = ""
	aren._idle_t = 0.0
	await get_tree().create_timer(0.3).timeout
	aren.attack(&"aren_pesado")
	await get_tree().create_timer(1.2).timeout
	res.append(["golpe corta o ar", Sound.counts.get("corte_pesado", 0) == 1, str(Sound.counts)])
	# trovão depois do clarão
	var wx := get_tree().get_first_node_in_group("clima")
	Sound.counts.clear()
	wx.strike(aren.global_position + Vector3(6, 0, 0))
	await get_tree().create_timer(0.8).timeout
	res.append(["trovão chega depois do raio", Sound.counts.get("trovao", 0) == 1, ""])
	wx.set_estado(3)
	await get_tree().create_timer(4.0).timeout
	res.append(["chuva sobe com a tempestade", Sound.target_db("chuva") > -20.0, "%.1f dB (rain %.2f)" % [Sound.target_db("chuva"), wx.rain]])
	wx.set_estado(0)
	# ambiente novo: fogueira perto do abrigo; sapos só à noite na lagoa
	aren.revive(Vector3(-6.0, 1.2, 12.0))
	await get_tree().create_timer(2.5).timeout
	res.append(["fogueira estala perto do abrigo", Sound.loop_db("fogo") > -18.0, "%.1f dB" % Sound.loop_db("fogo")])
	var skyn := get_tree().get_first_node_in_group("tempo")
	var h0: float = skyn.hour
	aren.revive(Vector3(POND.get_center().x, 1.2, POND.end.y + 1.5))
	skyn.hour = 13.0
	await get_tree().create_timer(2.0).timeout
	var frogs_day := Sound.target_db("sapos")
	skyn.hour = 23.0
	await get_tree().create_timer(2.5).timeout
	var frogs_night := Sound.target_db("sapos")
	skyn.hour = h0
	res.append(["sapos na lagoa só à noite", frogs_day < -70.0 and frogs_night > -35.0, "dia %.0f dB, noite %.0f dB" % [frogs_day, frogs_night]])
	# música: trilhas gravadas (ambientação; faixa do chefe na arena, com volta)
	# (o teste de passos acima já entra na arena e a faixa de Garran começa;
	# volta à ambientação antes de conferir)
	Sound.set_boss("")
	await get_tree().create_timer(3.5).timeout
	var amb_ok := Sound.has_tracks() and Sound.track_now == "ambiente" and Sound._tplayers[Sound._tcur].playing
	Sound.set_boss("garran")
	await get_tree().create_timer(3.5).timeout
	var boss_ok := Sound.track_now == "garran" and Sound._tplayers[Sound._tcur].volume_db > -12.0 and not Sound._tplayers[1 - Sound._tcur].playing
	Sound.set_boss("")
	await get_tree().create_timer(3.5).timeout
	var back_ok := Sound.track_now == "ambiente" and Sound._tplayers[Sound._tcur].playing
	res.append(["trilhas: ambientação, chefe e volta", amb_ok and boss_ok and back_ok, "ambiente %s, chefe %s, volta %s (%d faixas)" % [amb_ok, boss_ok, back_ok, Sound._tracks.size()]])
	# silêncio
	Sound.silence(0.5)
	await get_tree().create_timer(0.8).timeout
	var quiet := Sound.world_db()
	Sound.unsilence(0.5)
	await get_tree().create_timer(0.8).timeout
	res.append(["silêncio cala o mundo e volta", quiet <= -70.0 and Sound.world_db() > -1.0, "%.0f dB → %.0f dB" % [quiet, Sound.world_db()]])
	for r in res:
		check.call(r[0], r[1], r[2])
		if r[1]:
			ok += 1
		else:
			bad += 1
	print("SOM resultado: %d ok, %d falhas" % [ok, bad])

## Registro do teste da fatia (--playtest-test): mapa, janela de Garran, luz
## na tela, registro da capela e o arquivo gravado.
func _playtest_test(aren: Node3D) -> void:
	var res := []
	Playtest.path = "user://teste/sessao_teste_automatico.json"
	# mapa: abrir e fechar
	var mv := get_tree().get_first_node_in_group("mapa_view")
	Cartography.aberto_uma_vez = true
	mv.open()
	await get_tree().create_timer(1.0, true).timeout
	mv.close()
	await get_tree().process_frame
	res.append(["mapa aberto e cronometrado", Playtest.data.mapa.aberturas == 1 and Playtest.data.mapa.segundos > 0.8, "%d, %.1f s" % [Playtest.data.mapa.aberturas, Playtest.data.mapa.segundos]])
	# luz da torre na tela, perto da margem norte
	aren.revive(Vector3(0.0, DECK_Y + 1.2, -6.0))
	await get_tree().create_timer(1.0).timeout
	var lit0: float = Playtest.data.luz.segundos_na_tela
	await get_tree().create_timer(2.0).timeout
	res.append(["luz da torre contada na tela", Playtest.data.luz.segundos_na_tela - lit0 > 1.8, "%.1f s na tela, %.1f s perto" % [Playtest.data.luz.segundos_na_tela, Playtest.data.luz.segundos_perto]])
	# janela de Garran: abaixado e um golpe dentro dela
	var g := find_child("Garran", true, false)
	var brain := g.get_node("Cerebro")
	brain.set_process(false)
	brain.set_physics_process(false)
	g.vulnerable_crouch(2.5)
	brain.state = "abaixado"
	await get_tree().create_timer(0.3).timeout
	g.hit_received.emit("acertou", null)
	brain.state = "espera"
	await get_tree().create_timer(0.3).timeout
	res.append(["janela de Garran punida", Playtest.data.garran.janelas == 1 and Playtest.data.garran.janelas_punidas == 1, str(Playtest.data.garran)])
	# capela
	NarrativeState.set_flag("cap1.oren_registro", "nome")
	res.append(["registro da capela", Playtest.data.capela.registro == "nome", ""])
	Playtest.save()
	var d = JSON.parse_string(FileAccess.get_file_as_string(Playtest.path))
	res.append(["sessão gravada em arquivo", d is Dictionary and d.capela.registro == "nome" and d.linha_do_tempo.size() >= 4, ProjectSettings.globalize_path(Playtest.path)])
	var ok := 0
	for r in res:
		print("TESTE %s  %s  %s" % ["OK    " if r[1] else "FALHA ", r[0], r[2]])
		ok += 1 if r[1] else 0
	print("TESTE resultado: %d ok, %d falhas" % [ok, res.size() - ok])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Playtest.path))
	Playtest.enabled = false

## Teste de combate na cena real (--combat-test). Imprime OK/FALHA por regra
## de tecnico/combate.md.
func _combat_test() -> void:
	var aren := find_child("Aren", true, false)
	var deserters := get_tree().get_nodes_in_group("inimigo").filter(func(e): return e.name.begins_with("Desertor"))
	var d: CharacterBody3D = deserters[0]
	var ok := [0, 0]
	var check := func(nome: String, cond: bool, extra := ""):
		ok[0 if cond else 1] += 1
		print("COMBATE %s  %s  %s" % ["OK   " if cond else "FALHA", nome, extra])
	var wait := func(t: float):
		await get_tree().create_timer(t).timeout
	var corte: AttackData = load("res://combat/attack_data/desertor_corte.tres")
	var chute: AttackData = load("res://combat/attack_data/desertor_chute.tres")
	var pesado: AttackData = load("res://combat/attack_data/aren_pesado.tres")
	# estamina: gasta no golpe, só recupera depois de ~0,6 s parado
	aren.revive(Vector3(-4, 1.2, 14))
	await wait.call(0.3)
	var c: Combatant = aren.rig.combatant
	# começa com a espada guardada: o primeiro pedido de golpe saca
	var drew: bool = not aren.attack(&"aren_leve")
	await wait.call(0.6)
	check.call("espada guardada: o golpe saca primeiro", drew and aren._drawn, "na mão: %s" % aren._drawn)
	var e0 := c.estamina
	aren.attack(&"aren_leve")
	await wait.call(0.05)
	check.call("golpe leve gasta estamina", is_equal_approx(c.estamina, e0 - 16.0), "%.1f → %.1f" % [e0, c.estamina])
	await wait.call(0.4)
	var e1 := c.estamina
	await wait.call(1.2)
	check.call("estamina recupera depois de parar", c.estamina > e1 + 10.0, "%.1f → %.1f" % [e1, c.estamina])
	# defesa perfeita (0,15 s) e defesa comum
	aren.scripted_block = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	var r1: String = aren.receive_hit(corte, d)
	check.call("defesa no tempo certo é perfeita", r1 == "defesa_perfeita", r1)
	await wait.call(0.4)
	var v0 := c.vida
	var r2: String = aren.receive_hit(corte, d)
	check.call("defesa comum reduz o dano", r2 == "defendeu" and v0 - c.vida < corte.dano * 0.5, "%s, perdeu %.1f" % [r2, v0 - c.vida])
	var r3: String = aren.receive_hit(chute, d)
	check.call("chute quebra a defesa", r3 == "quebrou_defesa", r3)
	aren.scripted_block = false
	await wait.call(1.2)
	# esquiva: invulnerável no meio
	aren.revive(Vector3(-4, 1.2, 14))
	aren.dodge(Vector2(1, 0))
	await wait.call(0.15)
	var r4: String = aren.receive_hit(corte, d)
	check.call("esquiva tem invulnerabilidade", r4 == "esquivou", r4)
	await wait.call(0.6)
	# equilíbrio: golpes pesados atordoam o desertor
	d.revive(Vector3(-4, 1.2, 12))
	var st := [false]  # lambdas capturam por valor: usa um array
	d.rig.combatant.staggered.connect(func(): st[0] = true, CONNECT_ONE_SHOT)
	d.receive_hit(pesado, aren)
	check.call("golpe pesado quebra o equilíbrio do desertor", st[0])
	await wait.call(1.5)
	# hitbox ligada pela trilha de animação: acerta quem está na frente
	d.revive(Vector3(-4, 1.2, 12.8))
	aren.revive(Vector3(-4, 1.2, 14))
	aren.rotation.y = 0.0
	await wait.call(0.2)
	var hv: float = d.rig.combatant.vida
	aren.attack(&"aren_leve")
	await wait.call(0.8)
	check.call("hitbox da animação acerta o golpe", d.rig.combatant.vida < hv, "%.0f → %.0f" % [hv, d.rig.combatant.vida])
	# repetição: 3 golpes leves seguidos e o desertor marca a punição
	var brain := d.get_node("Cerebro")
	brain.state = "combate"
	brain.memory.clear()
	for i in 3:
		Events.player_action.emit("ataque_leve", {})
	check.call("desertor percebe a repetição", brain.punish == "ataque_leve", brain.punish)
	brain.reset()
	# Garran: estandarte cai com 70% e ele fica vulnerável ao pegar
	var g := find_child("Garran", true, false)
	var gb := g.get_node("Cerebro")
	gb.state = "luta"
	gb.player = aren
	aren.revive(Vector3(4, 1.2, 14))
	g.rig.combatant.vida = g.rig.combatant.vida_max * 0.69
	gb._on_health(0.69)
	await wait.call(0.3)
	check.call("estandarte cai com 70% da vida", gb.state == "buscar", gb.state)
	var vul := false
	for i in 300:
		await get_tree().physics_frame
		if g.rig.combatant.vulneravel:
			vul = true
			break
	check.call("Garran fica vulnerável ao pegar o estandarte", vul, gb.state)
	gb.reset()
	aren.revive(Vector3(0, 1.2, 10.5))
	print("COMBATE resultado: %d ok, %d falhas" % ok)

## Mede o tempo de quadro (sem vsync: rode com --disable-vsync --max-fps 0).
## O Godot não mede GPU por viewport no Metal, então o custo de cada parte sai
## por ablação: desliga uma parte por vez e compara com o quadro completo.
func _bench() -> void:
	var v := _view()
	var grass := find_child("Grama", true, false) as Node3D
	var cases := [
		["completo", func(): pass],
		["sem filtro (cena crua só no viewport)", func(): v.screen.visible = false],
		["sem reflexo", func(): v.refl_every = 1000000],
		["sem passe de ID", func(): v.id_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED],
		["sem grama", func(): grass.visible = false],
	]
	var base := 0.0
	var refl_every := v.refl_every
	# aquecimento: compilação de pipelines e pré-processamento das partículas
	# distorcem os primeiros segundos
	for i in 240:
		await get_tree().process_frame
	cases.append(["completo (de novo)", func(): pass])
	for c in cases:
		v.screen.visible = true
		v.refl_every = refl_every
		v.id_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		grass.visible = true
		c[1].call()
		for i in 30:
			await get_tree().process_frame
		var t0 := Time.get_ticks_usec()
		var n := 240
		var unfocused := 0
		var dc := 0.0
		for i in n:
			await get_tree().process_frame
			dc += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			if not DisplayServer.window_is_focused():
				unfocused += 1
		var ms := (Time.get_ticks_usec() - t0) / 1000.0 / n
		if base == 0.0:
			base = ms
		# sem foco o macOS limita a janela: a medida não vale
		print("BENCH %-38s %6.2f ms  (%+.2f)  draw calls ~%d%s" % [c[0], ms, ms - base, dc / n,
			"  [SEM FOCO em %d%% dos quadros: medida inválida]" % (100 * unfocused / n) if unfocused > 0 else ""])
	v.screen.visible = true
	grass.visible = true
	v.refl_every = refl_every
	v.id_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	print("BENCH grama: ", grass.instance_count, " lâminas")

## Conta células base que mudam de um quadro para o outro, descontado o passo da
## câmera e fora do retângulo de Aren. Só conta materiais que devem ficar parados
## (pedra, madeira, céu, estandarte): água, grama, copas e cachoeira se movem
## de propósito. Parado deve dar 0.
const STATIC_MATS := [0, 2, 3, 11, 12]
func _flicker_test(walking: bool) -> void:
	var v := _view()
	var rig := v.rig as CameraRig
	var aren := find_child("Aren", true, false) as Node3D
	var prev: Image = null
	var prev_cell := Vector2i.ZERO
	var total := 0
	var worst := 0
	var frames := 120
	var unfocused := 0
	for f in frames:
		await RenderingServer.frame_post_draw
		if not DisplayServer.window_is_focused():
			unfocused += 1
		var img := get_viewport().get_texture().get_image()
		var cell := rig.cell_coord
		if prev:
			var d := cell - prev_cell
			var ap := v.cam.unproject_position(aren.global_position) / Vector2(v.world_vp.size) * Vector2(img.get_size())
			var ac := (ap / v.cell_px).floor()
			var changed := 0
			var cols := int(img.get_width() / v.cell_px.x)
			var rows := int(img.get_height() / v.cell_px.y)
			var idimg := v.id_vp.get_texture().get_image()
			var idsz := Vector2(idimg.get_size())
			for cy in range(2, rows - 2):
				for cx in range(2, cols - 2):
					if absf(cx - ac.x) < 14 and absf(cy - ac.y) < 12:
						continue
					var cuv := (Vector2(cx, cy) + Vector2(0.5, 0.5)) * v.cell_px / Vector2(img.get_size())
					var mid := roundi(idimg.get_pixelv(Vector2i(cuv * idsz)).r * 32.0)
					if not STATIC_MATS.has(mid):
						continue
					var pcx := cx + d.x
					var pcy := cy - d.y
					var diff := 0.0
					for sp in [Vector2(2, 4), Vector2(4, 7), Vector2(6, 10), Vector2(3, 11)]:
						var a := img.get_pixel(int(cx * v.cell_px.x + sp.x), int(cy * v.cell_px.y + sp.y))
						var b := prev.get_pixel(int(pcx * v.cell_px.x + sp.x), int(pcy * v.cell_px.y + sp.y))
						diff = maxf(diff, absf(a.v - b.v))
					if diff > 0.12:
						changed += 1
						if OS.get_cmdline_user_args().has("--debug") and changed <= 6:
							print("  célula ", cx, ",", cy, " material ", mid)
			total += changed
			if changed > worst and OS.get_cmdline_user_args().has("--debug"):
				img.save_png("user://flicker_b.png")
				prev.save_png("user://flicker_a.png")
				idimg.save_png("user://flicker_id.png")
				print("FLICKER pior quadro: passo da câmera ", d, " Aren em ", ac)
			worst = maxi(worst, changed)
		prev = img
		prev_cell = cell
	if OS.get_cmdline_user_args().has("--debug"):
		print("FLICKER Aren terminou em ", aren.global_position, " vel ", (aren as CharacterBody3D).velocity)
	# sem foco o macOS deixa de desenhar as SubViewports: a imagem fica velha
	# enquanto a câmera anda, e aparecem "mudanças" que não existem
	print("FLICKER %s: média %.1f células/quadro, pior %d (de ~%d)%s" % [
		"andando" if walking else "parado", float(total) / (frames - 1), worst,
		int(prev.get_width() / v.cell_px.x) * int(prev.get_height() / v.cell_px.y),
		"  [SEM FOCO em %d%% dos quadros: medida inválida]" % (100 * unfocused / frames) if unfocused > 0 else ""])
