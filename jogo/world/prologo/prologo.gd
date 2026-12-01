## Prólogo — A promessa (roteiro, Parte IV; fatia-vertical.md §2).
## Campo costeiro perto de Lúmen, treze anos antes. Sem combate: Aren ainda é
## só cartógrafo. Construído em código, como o greybox da ponte.
## Fluxo:
##   cena 1 (tarde): explorar (árvore, pedra, casa, praia) e falar com Mara →
##     recebe o Mapa de Lúmen;
##   cena 2 (noite, meses depois): no portão, a escolha da despedida (Ink, com
##     pesos de tendência);
##   cena 3: Aren atravessa o portão, Mara fica; a tela escurece; título;
##     segue para a Ponte de Arken (capítulo 1, ano 15).
## O texto está em narrative/ink/prologo.ink.
extends Node3D

const GrassField := preload("res://world/props/grass_field.gd")
const Wind := preload("res://world/ambience/wind.gd")
const SkyCycle := preload("res://world/ambience/sky_cycle.gd")
const Interactable := preload("res://world/props/interactable.gd")
const Hud := preload("res://ui/hud/hud.gd")
const LowPoly := preload("res://world/props/lowpoly.gd")
const Borders := preload("res://world/props/borders.gd")
## Material do filtro para paredes de penhasco em estratos (materials.tres, m25).
const PENHASCO := 25
const WATER_SHADER := preload("res://world/props/water.gdshader")
const FOLIAGE_SHADER := preload("res://world/props/foliage.gdshader")
const PONTE := "res://world/greybox/ponte_arken.tscn"

enum M { CEU, NEVOA, PEDRA, MADEIRA, AGUA, VEGETACAO, PERSONAGEM, TECIDO, METAL, SOMBRA, FOLHAGEM, PEDRA_MACICA,
	ESTANDARTE, CACHOEIRA, INSIGNIA, ARMADURA, INTERATIVO, BRASA, INIMIGO, ALERTA, CHEFE, FOLHAGEM_CLARA, POCA, NPC, CIVIL }

const AREN_START := Vector3(0, 1.2, 13)
const MARA_HILL := Vector3(-3.0, 1.2, -3.0)
const GATE := Vector3(17.0, 0, 1.0)

var fase := "cena1"
var aren: CharacterBody3D
var mara: CharacterBody3D
var sky: Node
var hud: CanvasLayer
var _env: Environment
var _light: DirectionalLight3D
var _fade: ColorRect
var _caption: Label
var _title: Label
var _rng := RandomNumberGenerator.new()

## Ondas: na água do mar, empurram de volta para a praia (mais forte no fundo).
func _process(_delta: float) -> void:
	if aren == null:
		return
	var feet := aren.global_position - Vector3(0, 0.88, 0)
	var push := Vector2.ZERO
	var depth := 0.0
	if feet.z < -16.0 and feet.y < -0.55:
		depth = clampf((-0.6 - feet.y) / 0.25 + 0.3, 0.0, 1.0)
		var k := clampf((-17.2 - feet.z) / 1.5, 0.0, 1.8)
		push = Vector2(0.0, 3.4 * k * (0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.0009)))
	aren.wade = depth
	aren.water_push = push

## Superfície sob um ponto, para o som dos passos (Sound.surface_at).
func surface_at(p: Vector3) -> String:
	if p.z < -16.0 and p.y < -0.5:
		return "agua"                                   # mar raso
	if p.z < -9.8:
		return "terra"                                  # praia
	if absf(p.x - GATE.x) < 1.2 and absf(p.z - GATE.z) < 2.2:
		return "pedra"                                  # arco do portão
	if absf(p.x) < 1.6 or (p.x > -1.6 and p.x < 17.0 and absf(p.z - 1.0) < 1.4):
		return "terra"                                  # estradas
	return "grama"

func _ready() -> void:
	_rng.seed = 3
	NarrativeState.capitulo = "prologo"
	Telemetry.capitulo = "prologo"
	_environment()
	var wind := Node.new()
	wind.set_script(Wind)
	wind.name = "Vento"
	wind.strength = 0.22
	add_child(wind)
	var world := Node3D.new()
	world.name = "Mundo"
	add_child(world)
	_terrain(world)
	_props(world)
	Sound.add_area(self, "mar", Rect2(-45, -56, 90, 40))
	Sound.unsilence(2.0)
	aren = _person(world, "Aren", AREN_START, {
		"material": M.CIVIL, "elmo": "nenhum", "capa": false, "cruz": false, "carta": false, "escudo_costas": false, "ombreiras": false,
		"cores": {"WHITE": Color(0.5, 0.42, 0.3), "MAIL": Color(0.46, 0.4, 0.33), "PLATE": Color(0.3, 0.23, 0.16), "LEATHER": Color(0.24, 0.17, 0.11)},
	}, true)
	aren.rotation.y = PI
	mara = _person(world, "Mara", MARA_HILL, {
		"material": M.NPC, "roupa": "civil", "fixo": true, "elmo": "nenhum", "cabelo_longo": true, "cabelo": Color(0.12, 0.07, 0.04), "saia": true,
		"capa": false, "cruz": false, "carta": false, "escudo_costas": false, "ombreiras": false,
		"cores": {"WHITE": Color(0.55, 0.3, 0.26), "MAIL": Color(0.62, 0.52, 0.42), "PLATE": Color(0.3, 0.22, 0.16), "LEATHER": Color(0.3, 0.2, 0.14)},
	}, false)
	mara.rotation.y = 0.6
	var talk := Node3D.new()
	talk.set_script(Interactable)
	talk.name = "FalarMara"
	talk.knot = "cena1_mara"
	talk.prompt = "falar com Mara"
	talk.reach = 1.7
	mara.add_child(talk)
	var g := Node3D.new()
	g.set_script(GrassField)
	g.name = "Grama"
	g.area = Rect2(-42, -9, 84, 34)
	g.height_fn = ground_height
	g.exclude.append(Rect2(-1.6, -9, 3.2, 34))      # estrada norte-sul
	g.exclude.append(Rect2(-1.6, -0.4, 18.6, 2.8))  # ramal até o portão
	g.exclude.append(Rect2(6.5, -2.5, 6, 5))        # chão da casa
	g.density = 22.0
	g.clear_target = aren
	g.set_meta("ascii_material", M.VEGETACAO)
	world.add_child(g)
	# câmera, filtro, tempo, HUD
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
	view.water_height = -0.6
	layer.add_child(view)
	sky = Node.new()
	sky.set_script(SkyCycle)
	sky.name = "Tempo"
	sky.light = _light
	sky.environment = _env
	sky.hour = 17.2
	sky.day_minutes = 0.0  # o prólogo tem horas fixas por cena
	add_child(sky)
	hud = CanvasLayer.new()
	hud.set_script(Hud)
	hud.name = "HUD"
	add_child(hud)
	_build_transition()
	Events.dialogue_ended.connect(_on_dialogue_ended)
	Events.story_event.connect(_on_story_event)
	var st: Dictionary = SaveSystem.pending_scene_state
	SaveSystem.pending_scene_state = {}
	if st.get("fase", "") == "cena2":
		_enter_cena2(false)
	else:
		hud.objective_override = "Mara espera perto da colina."
		Events.place_discovered.emit.call_deferred("campo_costeiro", "Campo costeiro de Lúmen")
		SaveSystem.request_save.call_deferred("prólogo")
	_harness.call_deferred()

# ---------------------------------------------------------------- estado (save)
func save_scene_state() -> Dictionary:
	return {"fase": fase}

# ---------------------------------------------------------------- fluxo
func _on_dialogue_ended(knot: String) -> void:
	if knot == "cena1_mara" and fase == "cena1" and NarrativeState.get_flag("prologo.mapa", false):
		await get_tree().create_timer(1.2).timeout
		await _fade_to(1.0, 1.2)
		_caption_show("Alguns meses depois.", 2.2)
		await get_tree().create_timer(2.4).timeout
		_enter_cena2(true)

func _enter_cena2(fade_in: bool) -> void:
	fase = "cena2"
	sky.hour = 22.5
	aren.revive(GATE + Vector3(-5.0, 1.2, 0.3))
	aren.rotation.y = -PI / 2
	mara.revive(GATE + Vector3(-1.8, 1.2, 1.4))
	mara.face_target = aren
	var talk := mara.get_node("FalarMara")
	talk.enabled = false
	hud.objective_override = "O portão de Lúmen. A noite antes da partida."
	# a conversa começa ao chegar perto dela
	var trig := Node3D.new()
	trig.set_script(Interactable)
	trig.name = "Despedida"
	trig.knot = "cena2_despedida"
	trig.auto = true
	trig.reach = 2.4
	mara.add_child(trig)
	if fade_in:
		SaveSystem.request_save("prólogo")
		await _fade_to(0.0, 1.4)

func _on_story_event(kind: String, value: String) -> void:
	if kind == "cena" and value == "partida":
		_cena3.call_deferred()

## Cena 3: Aren atravessa o portão; Mara fica na estrada. Não há abraço: só os
## dois se afastando. Escurece, título, capítulo 1.
func _cena3() -> void:
	fase = "cena3"
	await get_tree().create_timer(0.6).timeout
	mara.face_target = null
	mara.scripted_dir = Vector2(-0.8, 0.6)
	aren.set_cutscene(false)
	aren.scripted = true
	aren.scripted_dir = Vector2(1, 0)
	await get_tree().create_timer(1.6).timeout
	mara.scripted_dir = Vector2.ZERO
	await get_tree().create_timer(1.6).timeout
	# o mundo some junto com a imagem: o título aparece em silêncio
	Sound.silence(2.4)
	await _fade_to(1.0, 2.0)
	aren.scripted_dir = Vector2.ZERO
	await get_tree().create_timer(1.2).timeout
	_title.text = " ".join("O ÚLTIMO MAPA".split(""))
	var tw := create_tween()
	tw.tween_property(_title, "modulate:a", 1.0, 2.0)
	tw.tween_interval(2.6)
	tw.tween_property(_title, "modulate:a", 0.0, 1.6)
	await tw.finished
	_caption_show("Treze anos depois.", 2.4)
	await get_tree().create_timer(2.6).timeout
	NarrativeState.capitulo = "cap1"
	Telemetry.capitulo = "cap1"
	NarrativeState.set_flag("jogo.vindo_do_prologo", true)
	get_tree().change_scene_to_file(PONTE)

# ---------------------------------------------------------------- transição (camada nítida)
func _build_transition() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 20
	add_child(cl)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_fade)
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Menlo", "SF Mono", "DejaVu Sans Mono", "monospace"])
	for i in 2:
		var l := Label.new()
		l.add_theme_font_override("font", mono)
		l.add_theme_font_size_override("font_size", 46 if i == 1 else 20)
		l.add_theme_color_override("font_color", Color(0.9, 0.9, 0.86) if i == 1 else Color(0.7, 0.72, 0.76))
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.modulate.a = 0.0
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cl.add_child(l)
		if i == 0:
			_caption = l
		else:
			_title = l

func _fade_to(a: float, t: float) -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", a, t)
	await tw.finished

func _caption_show(text: String, t: float) -> void:
	_caption.text = text
	var tw := create_tween()
	tw.tween_property(_caption, "modulate:a", 1.0, 0.6)
	tw.tween_interval(maxf(t - 1.2, 0.2))
	tw.tween_property(_caption, "modulate:a", 0.0, 0.6)

# ---------------------------------------------------------------- cenário
func _environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.04, 0.07)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.5, 0.55)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)
	_env = env
	_light = DirectionalLight3D.new()
	_light.name = "LuzPrincipal"
	_light.shadow_enabled = true
	add_child(_light)

func _mat(c: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

var _lp_seed := 0
## Faixas altas das bordas (Borders.ridge): a grama sobe nelas.
var _ridges: Array = []

## Altura do chão para a grama (GrassField.height_fn): o alto das faixas.
func ground_height(p: Vector2) -> float:
	for rd in _ridges:
		var h := Borders.height_at(rd, p)
		if h > -0.5:
			return h
	if absf(p.x) > 35.0:
		return -1.0
	return 0.0

func _box(parent: Node, pos: Vector3, size: Vector3, c: Color, mid: int, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	# M8: pedra vira alvenaria, madeira fina vira tábuas (world/props/lowpoly.gd)
	_lp_seed += 1
	if (mid == M.PEDRA or mid == M.PEDRA_MACICA) and size.y >= 0.4 and size.x * size.z <= 150.0:
		mi.mesh = LowPoly.masonry(size, c, _lp_seed)
	elif mid == M.MADEIRA and size.y >= 0.05 and size.y <= 0.2 and maxf(size.x, size.z) >= 0.9 and minf(size.x, size.z) >= 0.2:
		mi.mesh = LowPoly.planks(size, c, _lp_seed)
	else:
		var bm := BoxMesh.new()
		bm.size = size
		bm.material = _mat(c)
		mi.mesh = bm
	mi.position = pos
	mi.rotation = rot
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

func _terrain(w: Node3D) -> void:
	# campo (chão escuro sob a grama, como na ponte) e a estrada de terra
	_box(w, Vector3(0, -0.29, 8), Vector3(70, 0.58, 40), Color(0.03, 0.075, 0.06), M.VEGETACAO)
	_static(w, Vector3(0, -0.5, 8), Vector3(70, 1, 40))
	_box(w, Vector3(0, -0.005, 8), Vector3(3.0, 0.02, 34), Color(0.3, 0.25, 0.18), M.MADEIRA)
	_box(w, Vector3(7.7, -0.004, 1.0), Vector3(18.6, 0.02, 2.6), Color(0.3, 0.25, 0.18), M.MADEIRA)
	# praia e mar ao norte: a estrada "termina no mar"
	_box(w, Vector3(0, -0.29, -13.0), Vector3(70, 0.58, 6), Color(0.45, 0.4, 0.3), M.PEDRA)
	_static(w, Vector3(0, -0.5, -13.0), Vector3(70, 1, 6))
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(90, 40)
	sea.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = WATER_SHADER
	sm.set_shader_parameter("flow", Vector2(0.05, 0.35))
	sm.set_shader_parameter("sparkle_density", 0.09)
	sea.material_override = sm
	sea.position = Vector3(0, -0.6, -36)
	sea.set_meta("ascii_material", M.AGUA)
	w.add_child(sea)
	# limites: o mar ao norte (a beira da praia); nos lados, paredões de rocha,
	# e ao sul, do lado da câmera, a beira de uma ravina (world/props/borders.gd)
	var rock := Color(0.3, 0.29, 0.28)
	# faixas de terreno alto em estratos, com a grama do campo por cima
	var strata := Color(0.56, 0.51, 0.44)
	var ground := Color(0.03, 0.075, 0.06)
	_ridges.append(Borders.ridge(w, Vector3(-35, 0, 28), Vector3(-35, 0, -10), Vector3(-1, 0, 0), strata, PENHASCO, ground, M.VEGETACAO, 21))
	_ridges.append(Borders.ridge(w, Vector3(35, 0, -10), Vector3(35, 0, 28), Vector3(1, 0, 0), strata, PENHASCO, ground, M.VEGETACAO, 23))
	# na praia, até o mar, só rocha
	Borders.cliff(w, Vector3(-35, 0, -10), Vector3(-35, 0, -16), Vector3(-1, 0, 0), rock, M.PEDRA, 27)
	Borders.cliff(w, Vector3(35, 0, -16), Vector3(35, 0, -10), Vector3(1, 0, 0), rock, M.PEDRA, 29)
	Borders.ravine(w, Vector3(-35, 0, 28), Vector3(35, 0, 28), Vector3(0, 0, 1), rock, M.PEDRA, 25)
	# o mar: a praia desce em rampa até a água e o fundo segue raso; as ondas
	# empurram de volta para a areia (sem parede invisível). Ver _process.
	var sl := 1.6
	var sb := StaticBody3D.new()
	var scs := CollisionShape3D.new()
	var ssh := BoxShape3D.new()
	ssh.size = Vector3(70, 0.2, sqrt(sl * sl + 0.64))
	scs.shape = ssh
	sb.add_child(scs)
	sb.position = Vector3(0, -0.5, -16.0 - sl * 0.5)
	sb.rotation.x = -atan2(0.8, sl)    # alta na areia (z -16), desce para o mar
	w.add_child(sb)
	_static(w, Vector3(0, -1.3, -26.0), Vector3(70, 1.0, 17.0))
	# colina (onde Mara espera)
	var hill := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 6.0
	hs.height = 3.0
	hs.material = _mat(Color(0.04, 0.06, 0.05))
	hill.mesh = hs
	hill.position = Vector3(-9.0, -0.8, -6.0)
	hill.scale = Vector3(1.0, 1.0, 0.8)
	hill.set_meta("ascii_material", M.VEGETACAO)
	w.add_child(hill)
	var hb := StaticBody3D.new()
	var hcs := CollisionShape3D.new()
	var hsh := SphereShape3D.new()
	hsh.radius = 3.0
	hcs.shape = hsh
	hb.add_child(hcs)
	hb.position = Vector3(-9.0, -1.6, -6.0)
	w.add_child(hb)
	# portão de Lúmen a leste: muralha com arco
	var wall := Color(0.32, 0.33, 0.36)
	_box(w, GATE + Vector3(0.3, 2.5, -6.0), Vector3(1.5, 5, 10), wall, M.PEDRA_MACICA)
	_box(w, GATE + Vector3(0.3, 2.5, 8.0), Vector3(1.5, 5, 10), wall, M.PEDRA_MACICA)
	_box(w, GATE + Vector3(0.3, 4.5, 1.0), Vector3(1.5, 1, 4), wall, M.PEDRA_MACICA)
	# ameias ao longo da muralha (ao longo de z)
	for zc in [-6.0, 8.0]:
		var mm := MeshInstance3D.new()
		_lp_seed += 1
		mm.mesh = LowPoly.merlons(10.0, 0.5, wall, _lp_seed)
		mm.position = GATE + Vector3(-0.15, 5.08, zc)
		mm.rotation.y = PI * 0.5
		mm.set_meta("ascii_material", M.PEDRA_MACICA)
		w.add_child(mm)
	_static(w, GATE + Vector3(0.3, 2.5, -6.0), Vector3(1.5, 5, 10))
	_static(w, GATE + Vector3(0.3, 2.5, 8.0), Vector3(1.5, 5, 10))
	for z in [-1.0, 3.0]:
		var torch := OmniLight3D.new()
		torch.light_color = Color(1.0, 0.6, 0.3)
		torch.light_energy = 0.8
		torch.omni_range = 4.0
		torch.position = GATE + Vector3(-1.0, 2.6, z)
		w.add_child(torch)
		_box(w, GATE + Vector3(-0.6, 2.4, z), Vector3(0.1, 0.5, 0.1), Color(0.3, 0.22, 0.14), M.MADEIRA)
		var flame := MeshInstance3D.new()
		var fm := SphereMesh.new()
		fm.radius = 0.09
		fm.height = 0.18
		var fmat := StandardMaterial3D.new()
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fmat.albedo_color = Color(1.0, 0.6, 0.25)
		fm.material = fmat
		flame.mesh = fm
		flame.position = GATE + Vector3(-0.6, 2.75, z)
		flame.set_meta("ascii_material", M.BRASA)
		w.add_child(flame)

func _props(w: Node3D) -> void:
	# a árvore onde os dois descansavam
	var tree := Node3D.new()
	tree.position = Vector3(-6.5, 0, 7.0)
	w.add_child(tree)
	var trunk := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.2
	cm.bottom_radius = 0.34
	cm.height = 2.6
	cm.material = _mat(Color(0.22, 0.17, 0.12))
	trunk.mesh = cm
	trunk.position.y = 1.3
	trunk.set_meta("ascii_material", M.MADEIRA)
	tree.add_child(trunk)
	for k in 5:
		var crown := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.0 if k > 0 else 1.6
		sm.height = sm.radius * 1.6
		crown.mesh = sm
		var fm := ShaderMaterial.new()
		fm.shader = FOLIAGE_SHADER
		fm.set_shader_parameter("albedo", Color(0.15, 0.27, 0.18) if k > 0 else Color(0.08, 0.15, 0.11))
		fm.set_shader_parameter("sway", 0.12)
		crown.material_override = fm
		var a := k * TAU / 4.0
		crown.position = Vector3(0, 3.4, 0) if k == 0 else Vector3(cos(a) * 1.2, 3.1 + _rng.randf() * 0.6, sin(a) * 1.2)
		crown.set_meta("ascii_material", M.FOLHAGEM if k == 0 else M.FOLHAGEM_CLARA)
		crown.set_meta("ascii_sway", 0.12)
		tree.add_child(crown)
	_static(w, tree.position + Vector3(0, 1.3, 0), Vector3(0.6, 2.6, 0.6))
	_interact(w, "cena1_arvore", "examinar a árvore", tree.position + Vector3(0.7, 1.0, 0.6))
	Sound.add_point(self, "folhas", tree.position + Vector3(0, 3.0, 0), 2.5)
	# a pedra com as distâncias
	var stone := _box(w, Vector3(3.2, 0.45, 9.0), Vector3(0.6, 0.9, 0.35), Color(0.4, 0.4, 0.42), M.PEDRA, Vector3(0, 0.25, 0.05))
	_static(w, stone.position, Vector3(0.6, 0.9, 0.35))
	_interact(w, "cena1_pedra", "ler a pedra", stone.position + Vector3(-0.6, 0.6, 0))
	# a casa abandonada: três paredes, telhado caído de um lado
	var hut := Vector3(9.5, 0, -0.5) + Vector3(0, 0, -3.0)
	var wc := Color(0.36, 0.32, 0.27)
	_box(w, hut + Vector3(0, 1.1, -1.5), Vector3(4, 2.2, 0.25), wc, M.PEDRA)
	_box(w, hut + Vector3(-2.0, 1.1, 0), Vector3(0.25, 2.2, 3.0), wc, M.PEDRA)
	_box(w, hut + Vector3(2.0, 0.6, 0), Vector3(0.25, 1.2, 3.0), wc.darkened(0.1), M.PEDRA)
	_box(w, hut + Vector3(-0.5, 2.0, -0.3), Vector3(3.2, 0.12, 3.4), Color(0.3, 0.22, 0.14), M.MADEIRA, Vector3(0.0, 0.0, -0.35))
	_box(w, hut + Vector3(0.3, 0.25, -0.9), Vector3(1.4, 0.1, 0.4), Color(0.32, 0.24, 0.16), M.MADEIRA)
	_static(w, hut + Vector3(0, 1.1, -1.5), Vector3(4, 2.2, 0.25))
	_static(w, hut + Vector3(-2.0, 1.1, 0), Vector3(0.25, 2.2, 3.0))
	_static(w, hut + Vector3(2.0, 0.6, 0), Vector3(0.25, 1.2, 3.0))
	_interact(w, "cena1_casa", "entrar na casa", hut + Vector3(0.0, 1.0, 1.0))
	# o caminho até a praia
	_interact(w, "cena1_praia", "olhar o mar", Vector3(0.0, 1.0, -9.0))

func _interact(w: Node3D, knot: String, prompt: String, at: Vector3) -> void:
	var it := Node3D.new()
	it.set_script(Interactable)
	it.name = "Ver_" + knot
	it.knot = knot
	it.prompt = prompt
	it.reach = 1.4
	it.position = at
	w.add_child(it)

func _person(w: Node3D, nm: String, pos: Vector3, look: Dictionary, player: bool) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.name = nm
	body.set_script(load("res://actors/aren/aren.gd"))
	body.is_player = player
	body.aparencia = look
	body.combat_enabled = false
	body.position = pos
	body.add_to_group("ascii_halo")
	body.add_to_group("jogador" if player else "npc")
	if not player:
		body.walk_speed = 1.4
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	body.add_child(cs)
	w.add_child(body)
	return body

# ---------------------------------------------------------------- captura para testes
# godot --path jogo -- --scene=prologo --shot=arquivo.png [--story=N] [--prologo-cena2]
#   --story=N: joga o prólogo inteiro sozinho escolhendo a opção N da despedida
func _harness() -> void:
	var args := OS.get_cmdline_user_args()
	var path := ""
	for a in args:
		if a.begins_with("--shot="):
			path = a.substr(7)
	if path == "":
		return
	aren.scripted = true
	var pick := -1
	for a in args:
		if a.begins_with("--story="):
			pick = int(a.substr(8))
	await get_tree().create_timer(0.8 if "--prologo-escolha" in args else 1.6).timeout
	if "--sea-test" in args:
		aren.global_position = Vector3(4.0, 1.2, -13.0)
		await get_tree().create_timer(0.5).timeout
		aren.scripted_dir = Vector2(0, -1)
		await get_tree().create_timer(5.0).timeout
		var inside: Vector3 = aren.global_position
		var feet_y := inside.y - 0.88
		aren.scripted_dir = Vector2(0, 1)
		await get_tree().create_timer(3.5).timeout
		aren.scripted_dir = Vector2.ZERO
		var back: Vector3 = aren.global_position
		var ok := inside.z < -16.0 and inside.z > -20.5 and feet_y < -0.55 and back.z > -15.5
		print("MAR %s  entra no mar (z %.1f, pé %.2f), as ondas seguram, volta à praia (z %.1f)" % ["OK    " if ok else "FALHA ", inside.z, feet_y, back.z])
		get_tree().quit()
		return
	if "--inventory" in args:
		hud.toggle_inventory()
		await get_tree().create_timer(0.8, true).timeout
		get_viewport().get_texture().get_image().save_png(path)
		get_tree().quit()
		return
	if "--prologo-cena2" in args:
		_enter_cena2(false)
		await get_tree().create_timer(1.0).timeout
	if "--prologo-escolha" in args:
		_enter_cena2(false)
		aren.global_position = mara.global_position + Vector3(-1.6, 0, 0)
		await get_tree().create_timer(0.6).timeout
		var dbx := hud.get_node("Dialogo")
		for i in 60:
			if dbx._cur.get("type", "") == "choices":
				break
			dbx._advance()
		await get_tree().create_timer(6.0).timeout  # deixa a corneta tocar duas vezes
		get_viewport().get_texture().get_image().save_png(path)
		if "--wait-silence" in args:
			await get_tree().create_timer(9.0).timeout
			print("PROLOGO depois de esperar: promessa = %s" % NarrativeState.get_flag("prologo.promessa"))
		get_tree().quit()
		return
	if pick >= 0:
		var db := hud.get_node("Dialogo")
		# cena 1: fala com Mara
		aren.global_position = MARA_HILL + Vector3(1.2, 0, 1.2)
		InkBridge.run("cena1_mara")
		await get_tree().create_timer(0.5).timeout
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_cena1.png"))
		db.auto_play(0)
		print("PROLOGO mapa: %s  item: %s" % [NarrativeState.get_flag("prologo.mapa"), Inventory.has("mapa_lumen")])
		while fase != "cena2":
			await get_tree().create_timer(0.2).timeout
		await get_tree().create_timer(1.8).timeout
		aren.global_position = mara.global_position + Vector3(-1.6, 0, 0)
		while not InkBridge.active:
			await get_tree().create_timer(0.1).timeout
		await get_tree().create_timer(0.3).timeout
		# avança até as opções e captura a escolha na tela
		for i in 60:
			if db._cur.get("type", "") == "choices":
				break
			db._advance()
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_escolha.png"))
		db._pick(pick)
		db.auto_play(0)
		print("PROLOGO promessa: %s  escolhas: %s" % [NarrativeState.get_flag("prologo.promessa"), JSON.stringify(NarrativeState.choices.map(func(c): return [c.id, c.pesos]))])
		while fase != "cena3":
			await get_tree().create_timer(0.2).timeout
		await get_tree().create_timer(2.2).timeout
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_partida.png"))
		return  # a cena muda sozinha para a ponte
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
