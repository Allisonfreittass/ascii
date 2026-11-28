## Greybox da Ponte de Arken (marco M1).
## Construída por código só para validar o filtro; será substituída
## por uma cena montada no editor no M8.
extends Node3D

enum M { CEU, NEVOA, PEDRA, MADEIRA, AGUA, VEGETACAO, PERSONAGEM, TECIDO, METAL, SOMBRA, FOLHAGEM, PEDRA_MACICA, ESTANDARTE, CACHOEIRA, INSIGNIA, ARMADURA, INTERATIVO, BRASA }

const GrassField := preload("res://world/props/grass_field.gd")
const LightBeacon := preload("res://world/props/light_beacon.gd")
const Wind := preload("res://world/ambience/wind.gd")
const WATER_SHADER := preload("res://world/props/water.gdshader")
const WATERFALL_SHADER := preload("res://world/props/waterfall.gdshader")
const FOLIAGE_SHADER := preload("res://world/props/foliage.gdshader")
const Chest := preload("res://world/props/chest.gd")
const RegionArea := preload("res://world/props/region_area.gd")
const Gate := preload("res://world/props/gate.gd")
const Hud := preload("res://ui/hud/hud.gd")
const Layout := preload("res://world/greybox/ponte_arken_layout.gd")
const SkyCycle := preload("res://world/ambience/sky_cycle.gd")
const Weather := preload("res://world/ambience/weather.gd")

var _env: Environment
var _moon: DirectionalLight3D

## Lagoa na margem sul (desvio opcional com píer e baú).
const POND := Rect2(14, 15, 10, 8)
## Arena de Garran: a ponte alarga numa plataforma sobre o rio.
const ARENA := Rect2(-6, -4.5, 12, 9)
const DECK_Y := 0.3

## Lago e cachoeira na margem norte, à esquerda da ponte.
const LAKE := Rect2(-33, -13, 10, 6)      # x, z, largura, profundidade
const WATER_Y := -0.6

var rng := RandomNumberGenerator.new()

func _ready() -> void:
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
	_rocks(world)
	_bounds(world)
	_rest_area(world)
	_chests(world)
	_regions(world)
	var aren := _aren(world)
	_grass(world, aren)
	_ambience(world)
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

func _box(parent: Node, pos: Vector3, size: Vector3, c: Color, mid: int, rot_y := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = _mat(c)
	mi.mesh = bm
	mi.position = pos
	mi.rotation.y = rot_y
	mi.set_meta("ascii_material", mid)
	parent.add_child(mi)
	return mi

func _prism(parent: Node, pos: Vector3, size: Vector3, c: Color, mid: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = size
	pm.material = _mat(c)
	mi.mesh = pm
	mi.position = pos
	mi.set_meta("ascii_material", mid)
	parent.add_child(mi)
	return mi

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
	var near := Color(0.02, 0.03, 0.03)
	_bank(w, Rect2(-40, 7, POND.position.x + 40, 30), near, M.VEGETACAO)
	_bank(w, Rect2(POND.end.x, 7, 40 - POND.end.x, 30), near, M.VEGETACAO)
	_bank(w, Rect2(POND.position.x, 7, POND.size.x, POND.position.y - 7), near, M.VEGETACAO)
	_bank(w, Rect2(POND.position.x, POND.end.y, POND.size.x, 37 - POND.end.y), near, M.VEGETACAO)
	var pond := _water(w, POND, Vector2(0.05, 0.03))
	(pond.material_override as ShaderMaterial).set_shader_parameter("sparkle_density", 0.08)
	# píer de madeira até o meio da lagoa
	var plank := Color(0.5, 0.4, 0.28)
	var pier_len := 6.2
	var px := POND.position.x - 0.8 + pier_len * 0.5
	_box(w, Vector3(px, -0.04, POND.get_center().y), Vector3(pier_len, 0.12, 1.3), plank, M.MADEIRA)
	_static(w, Vector3(px, -0.5, POND.get_center().y), Vector3(pier_len, 1.0, 1.3))
	for i in 4:
		for sz in [-0.6, 0.6]:
			_box(w, Vector3(POND.position.x + 0.6 + i * 1.6, -0.3, POND.get_center().y + sz), Vector3(0.12, 0.6, 0.12), plank.darkened(0.3), M.MADEIRA)
	# margem norte em três pedaços, com o buraco do lago
	var far := Color(0.18, 0.19, 0.21)
	_bank(w, Rect2(-40, -37, LAKE.position.x + 40, 30), far, M.PEDRA)
	_bank(w, Rect2(LAKE.end.x, -37, 40 - LAKE.end.x, 30), far, M.PEDRA)
	_bank(w, Rect2(LAKE.position.x, -37, LAKE.size.x, LAKE.position.y + 37), far, M.PEDRA)
	# rio: corre para +x
	_water(w, Rect2(-40, -7, 80, 14), Vector2(0.7, 0.0))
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
	_box(w, Vector3(cx, top * 0.5, face_z - 2.5), Vector3(LAKE.size.x, top, 5), rock, M.PEDRA_MACICA)
	_static(w, Vector3(cx, top * 0.5, face_z - 2.5), Vector3(LAKE.size.x, top, 5))
	# saliências na face, para a queda não ser um retângulo liso
	for sx in [-3.6, -2.4, 2.5, 3.7]:
		_box(w, Vector3(cx + sx, rng.randf_range(1.5, 4.5), face_z + 0.35), Vector3(1.4, rng.randf_range(2.0, 4.0), 0.9), rock.darkened(0.1), M.PEDRA_MACICA)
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
			var cm := CylinderMesh.new()
			cm.top_radius = 0.38
			cm.bottom_radius = 0.45
			cm.height = hs[k]
			cm.radial_segments = 10
			cm.material = _mat(stone.darkened(0.05))
			pil.mesh = cm
			pil.position = Vector3(sx * 4.3, DECK_Y + hs[k] * 0.5, sz * 2.9)
			pil.rotation.z = (k - 1.5) * 0.04
			pil.set_meta("ascii_material", M.PEDRA)
			w.add_child(pil)
			_static(w, pil.position, Vector3(0.8, hs[k], 0.8))
			k += 1
	# mastro do estandarte no centro: o marco da arena
	_box(w, Vector3(0, DECK_Y + 2.1, 0), Vector3(0.2, 4.2, 0.2), Color(0.35, 0.27, 0.2), M.MADEIRA)
	_box(w, Vector3(0, DECK_Y + 4.0, 0), Vector3(1.3, 0.1, 0.1), Color(0.35, 0.27, 0.2), M.MADEIRA)
	_box(w, Vector3(0.0, DECK_Y + 3.25, 0.02), Vector3(1.15, 1.5, 0.05), Color(0.45, 0.16, 0.14), M.ESTANDARTE)
	_static(w, Vector3(0, DECK_Y + 1.0, 0), Vector3(0.3, 2.0, 0.3))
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
		_prism(w, Vector3(x, h + 0.9, z), Vector3(3.6, 1.8, 3.4), Color(0.2, 0.2, 0.23), M.PEDRA_MACICA)
	# catedral partida
	_box(w, Vector3(-3, 7, -26), Vector3(9, 14, 8), Color(0.36, 0.38, 0.43), M.PEDRA_MACICA)
	_box(w, Vector3(-8.5, 10, -26), Vector3(3, 20, 3), Color(0.36, 0.38, 0.43), M.PEDRA_MACICA)
	_box(w, Vector3(2.5, 12, -26), Vector3(3, 24, 3), Color(0.36, 0.38, 0.43), M.PEDRA_MACICA)
	_prism(w, Vector3(2.5, 27, -26), Vector3(3.2, 6, 3.2), Color(0.33, 0.35, 0.4), M.PEDRA_MACICA)
	# torre com a luz habitada
	_box(w, Vector3(14, 6, -18), Vector3(2.6, 12, 2.6), Color(0.26, 0.27, 0.3), M.PEDRA_MACICA)
	_prism(w, Vector3(14, 13.2, -18), Vector3(3, 2.4, 3), Color(0.22, 0.22, 0.25), M.PEDRA_MACICA)
	# luz habitada de dono desconhecido: não aparece no reflexo
	var beacon := Node3D.new()
	beacon.set_script(LightBeacon)
	beacon.name = "LuzTorre"
	beacon.owner_id = "torre_arken"
	# torre de vigia baixa na margem: a luz fica a ~3,6 m da água, então ela e o
	# lugar onde estaria o reflexo cabem na mesma tela (a ausência é visível)
	_box(w, Vector3(5.5, 3.0, -8.4), Vector3(1.8, 6.0, 1.8), Color(0.28, 0.29, 0.32), M.PEDRA_MACICA)
	_prism(w, Vector3(5.5, 6.8, -8.4), Vector3(2.2, 1.6, 2.2), Color(0.22, 0.22, 0.25), M.PEDRA_MACICA)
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
		if absf(p.x) < 5.0:
			continue
		spots.append(p)
	# beira do lago, na margem norte
	spots.append_array([Vector3(-36.5, 0, -9), Vector3(-38.5, 0, -12), Vector3(-21.2, 0, -14.5)])
	for i in spots.size():
		if i % 3 == 0:
			_conifer(w, spots[i], rng.randf_range(4.5, 7.0))
		else:
			_broadleaf(w, spots[i], rng.randf_range(1.3, 2.0))

func _trunk(t: Node3D, h: float, r: float) -> void:
	var trunk := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r * 0.6
	cm.bottom_radius = r
	cm.height = h
	cm.material = _mat(Color(0.2, 0.16, 0.12))
	trunk.mesh = cm
	trunk.position.y = h * 0.5
	trunk.set_meta("ascii_material", M.MADEIRA)
	t.add_child(trunk)

func _crown(t: Node3D, mesh: PrimitiveMesh, pos: Vector3, c: Color, sway: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var sm := ShaderMaterial.new()
	sm.shader = FOLIAGE_SHADER
	sm.set_shader_parameter("albedo", c)
	sm.set_shader_parameter("sway", sway)
	mi.material_override = sm
	mi.position = pos
	mi.set_meta("ascii_material", M.FOLHAGEM)
	mi.set_meta("ascii_sway", sway)
	t.add_child(mi)

func _conifer(w: Node3D, p: Vector3, h: float) -> void:
	var t := Node3D.new()
	t.position = p
	w.add_child(t)
	_trunk(t, h * 0.35, 0.22)
	var c := Color(0.08, 0.17, 0.14)
	for k in 3:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = (1.5 - k * 0.38) * h / 6.0
		cone.height = h * 0.38
		_crown(t, cone, Vector3(0, h * (0.38 + k * 0.2), 0), c.lightened(k * 0.05), 0.08 + k * 0.04)

func _broadleaf(w: Node3D, p: Vector3, r: float) -> void:
	var t := Node3D.new()
	t.position = p
	w.add_child(t)
	_trunk(t, 2.6, 0.26)
	var c := Color(0.12, 0.2, 0.15)
	for k in 4:
		var sm := SphereMesh.new()
		var rr := r * rng.randf_range(0.6, 0.85)
		sm.radius = rr
		sm.height = rr * 1.7
		sm.radial_segments = 12
		sm.rings = 6
		var off := Vector3(rng.randf_range(-0.8, 0.8), 3.2 + rng.randf_range(0.0, 1.0), rng.randf_range(-0.8, 0.8)) * Vector3(r * 0.6, 1, r * 0.6)
		_crown(t, sm, off, c.lightened(rng.randf_range(0.0, 0.12)), 0.12)

## Pedras na beira do lago e do rio.
func _rocks(w: Node3D) -> void:
	var spots := [
		Vector3(-32.4, -0.25, -12.3), Vector3(-23.7, -0.2, -12.0), Vector3(-31.0, -0.2, -7.4),
		Vector3(-24.5, -0.3, -7.6), Vector3(-12, -0.3, 7.3), Vector3(9, -0.3, 7.4), Vector3(20, -0.3, -7.3),
	]
	for p in spots:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = rng.randf_range(0.5, 0.9)
		sm.height = sm.radius * 1.2
		sm.radial_segments = 8
		sm.rings = 4
		sm.material = _mat(Color(0.3, 0.31, 0.34))
		mi.mesh = sm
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
	var sm := SphereMesh.new()
	sm.radius = 1.3
	sm.height = 2.6
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.albedo_color = Color(0.85, 0.9, 1.0)
	sm.material = mm
	moon.mesh = sm
	var d := 60.0
	var pitch := deg_to_rad(42.0)
	moon.position = Vector3(4.0, WATER_Y + d * sin(pitch), -d * cos(pitch))
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moon.set_meta("ascii_no_twin", true)
	w.add_child(moon)

func _grass(w: Node3D, aren: Node3D) -> void:
	var g := Node3D.new()
	g.set_script(GrassField)
	g.name = "Grama"
	g.area = Rect2(-40, 7.6, 80, 28)
	# caminho de terra até a ponte
	g.exclude.append(Rect2(-1.4, 7.6, 2.8, 4.5))
	g.exclude.append(POND.grow(0.1))
	g.exclude.append(Rect2(-8.6, 8.0, 5.2, 4.6))  # abrigo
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
	var walls := [
		# rio, margem sul e norte (a ponte passa no meio)
		Rect2(-40, 6.85, 37.8, 0.3), Rect2(2.2, 6.85, 37.8, 0.3),
		Rect2(-40, -7.15, LAKE.position.x + 40, 0.3), Rect2(LAKE.end.x, -7.15, -2.2 - LAKE.end.x, 0.3), Rect2(2.2, -7.15, 37.8, 0.3),
		# lago da cachoeira
		Rect2(LAKE.position.x - 0.15, LAKE.position.y, 0.3, LAKE.size.y), Rect2(LAKE.end.x - 0.15, LAKE.position.y, 0.3, LAKE.size.y),
		# lagoa: oeste com abertura do píer, e as outras três beiras
		Rect2(POND.position.x - 0.15, POND.position.y, 0.3, POND.size.y * 0.5 - 0.65),
		Rect2(POND.position.x - 0.15, POND.get_center().y + 0.65, 0.3, POND.size.y * 0.5 - 0.65),
		Rect2(POND.end.x - 0.15, POND.position.y, 0.3, POND.size.y),
		Rect2(POND.position.x, POND.position.y - 0.15, POND.size.x, 0.3), Rect2(POND.position.x, POND.end.y - 0.15, POND.size.x, 0.3),
		# laterais e ponta do píer
		Rect2(POND.position.x, POND.get_center().y - 0.8, 5.4, 0.15), Rect2(POND.position.x, POND.get_center().y + 0.65, 5.4, 0.15),
		Rect2(POND.position.x + 5.4, POND.get_center().y - 0.8, 0.15, 1.6),
		# bordas do mapa
		Rect2(-40.3, -37, 0.3, 74), Rect2(40, -37, 0.3, 74), Rect2(-40, 37, 80, 0.3),
	]
	for r in walls:
		var rr: Rect2 = r
		_static(w, Vector3(rr.get_center().x, 1.5, rr.get_center().y), Vector3(maxf(rr.size.x, 0.1), 3.0, maxf(rr.size.y, 0.1)))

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

## Aren: cápsula de colisão; o modelo de cruzado e a animação ficam em
## actors/aren/ (aren_model.gd e aren.gd).
func _aren(w: Node3D) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.name = "Aren"
	body.set_script(load("res://actors/aren/aren.gd"))
	body.position = Vector3(0, 1.2, 10.5)
	body.rotation.y = 2.5  # de frente para a câmera, olhando para a esquerda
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

# ---------- depuração: L torna conhecido o dono da luz da torre (ela entra no reflexo)
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_L:
		Events.light_owner_known.emit("torre_arken")
	# T: +1 hora (Shift: -1); K: próximo clima; J: chama um raio
	if event is InputEventKey and event.pressed and not event.echo:
		var sky := find_child("Tempo", false, false)
		var weather := find_child("Clima", false, false)
		match event.physical_keycode:
			KEY_T:
				sky.hour = fposmod(sky.hour + (-1.0 if event.shift_pressed else 1.0), 24.0)
			KEY_K:
				weather.set_estado(weather.estado + 1)
			KEY_J:
				weather.strike()
	# G: dá Garran por resolvido (o combate é do M6); abre a grade norte
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_G:
		Events.boss_resolved.emit("garran", "derrotado")

# ---------- captura para testes:
# -- --shot=arquivo.png [--raw] [--vision] [--walk] [--pos=x,z] [--known]
#    [--dither] [--palette=N] [--bench] [--flicker] [--debug] [--walk-left] [--run] [--hide=No1,No2]
#    [--interact] [--inventory] [--resolve] [--brake] [--reverse] [--climb]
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
	var aren := find_child("Aren", true, false) as Node3D
	aren.scripted = true
	for a in args:
		if a.begins_with("--pos="):
			var xz := a.substr(6).split(",")
			aren.global_position = Vector3(float(xz[0]), 1.2, float(xz[1]))
		if a.begins_with("--palette="):
			# o 1º P força a paleta 0, o 2º a 1...
			for i in int(a.substr(10)) + 1:
				_key(KEY_P)
		if a.begins_with("--hour="):
			(find_child("Tempo", false, false)).hour = float(a.substr(7))
		if a.begins_with("--weather="):
			var wn := find_child("Clima", false, false)
			wn.set_estado(["limpo", "nublado", "chuva", "tempestade"].find(a.substr(10)))
			wn.rain = wn.RAIN[wn.estado]
			wn.overcast = wn.OVERCAST[wn.estado]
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
	if "--vision" in args:
		_key(KEY_V)
		for i in 90:
			await get_tree().process_frame
	if "--raw" in args:
		_key(KEY_F9)
		for i in 5:
			await get_tree().process_frame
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
