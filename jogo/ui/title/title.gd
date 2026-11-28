## Tela de título e roteador de início.
## Fundo: uma cena 3D viva passando pelo filtro ASCII.
## - padrão: Aren de armadura sentado no chão, encostado numa árvore de flores,
##   a espada fincada ao lado, pétalas caindo, campo de flores, entardecer rosado;
## - depois do final feliz (Profile): Aren e Mara sentados lado a lado, de
##   costas, olhando o pôr do sol entre árvores, pássaros; o menu oferece
##   "Novo jogo +".
## Menu (estilo terminal): Continuar · Novo jogo · Configurações · Sair.
## Rotas sem menu: --shot=... (capturas: --scene=prologo|titulo, padrão ponte),
## --continue-test, --narrative-test. F8 alterna o fundo (depuração).
extends Node3D

const PROLOGO := "res://world/prologo/prologo.tscn"
const PONTE := "res://world/greybox/ponte_arken.tscn"
const GrassField := preload("res://world/props/grass_field.gd")
const Wind := preload("res://world/ambience/wind.gd")
const SkyCycle := preload("res://world/ambience/sky_cycle.gd")
const FOLIAGE_SHADER := preload("res://world/props/foliage.gdshader")

enum M { CEU, NEVOA, PEDRA, MADEIRA, AGUA, VEGETACAO, PERSONAGEM, TECIDO, METAL, SOMBRA, FOLHAGEM, PEDRA_MACICA,
	ESTANDARTE, CACHOEIRA, INSIGNIA, ARMADURA, INTERATIVO, BRASA, INIMIGO, ALERTA, CHEFE, FOLHAGEM_CLARA, POCA, NPC }

## Fundo forçado pela tecla F8 / --titulo-final (depuração).
static var forced_happy := -1

var happy := false
var mono: SystemFont
var _sel := 0
var _opts: Array = []
var _menu_box: VBoxContainer
var _cfg: PanelContainer
var _cfg_box: VBoxContainer
var _cfg_sel := 0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if _route(args):
		return
	happy = Profile.happy_ending_reached() if forced_happy < 0 else forced_happy == 1
	if "--titulo-final" in args:
		happy = true
	_rng.seed = 5
	# o silêncio antes do título: nada soa até o nome aparecer; depois, o vento
	Sound.silence(0.0)
	_backdrop()
	_menu()
	get_tree().create_timer(2.2).timeout.connect(func(): Sound.unsilence(4.0))
	if "--scene=titulo" in args:
		_shot(args)

## Rotas de teste e captura (sem menu). Devolve true se saiu da tela.
func _route(args: PackedStringArray) -> bool:
	if "--narrative-test" in args:
		var t: RefCounted = load("res://tools/narrative_check.gd").new()
		var fails: int = t.run(NarrativeState)
		get_tree().quit(1 if fails > 0 else 0)
		return true
	if "--continue-test" in args:
		SaveSystem.path = SaveSystem.TEST_PATH
		_continue.call_deferred()
		SaveSystem.report_after_load()
		return true
	for a in args:
		if (a.begins_with("--shot=") or a == "--test") and not ("--scene=titulo" in args):
			SaveSystem.disabled = not ("--save-test" in args)
			if "--save-test" in args:
				SaveSystem.path = SaveSystem.TEST_PATH
				SaveSystem.delete_save()
			var scene := PONTE
			if "--scene=prologo" in args:
				scene = PROLOGO
				NarrativeState.new_game()
				Inventory.clear()
			get_tree().change_scene_to_file.call_deferred(scene)
			return true
	return false

# ---------------------------------------------------------------- fundo 3D
func _backdrop() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.03, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)
	var light := DirectionalLight3D.new()
	light.shadow_enabled = true
	add_child(light)
	var wind := Node.new()
	wind.set_script(Wind)
	wind.strength = 0.18
	wind.gust_strength = 0.3
	add_child(wind)
	var world := Node3D.new()
	world.name = "Mundo"
	add_child(world)
	# chão e morros ao fundo
	_box(world, Vector3(0, -0.29, 0), Vector3(80, 0.58, 60), Color(0.02, 0.03, 0.03), M.VEGETACAO)
	var floor_body := StaticBody3D.new()
	var fcs := CollisionShape3D.new()
	var fsh := BoxShape3D.new()
	fsh.size = Vector3(80, 1, 60)
	fcs.shape = fsh
	floor_body.add_child(fcs)
	floor_body.position = Vector3(0, -0.5, 0)
	world.add_child(floor_body)
	for k in 6:
		var hill := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = _rng.randf_range(5, 8)
		sm.height = sm.radius * 0.6
		sm.material = _mat(Color(0.06, 0.07, 0.08))
		hill.mesh = sm
		hill.position = Vector3(-30 + k * 12 + _rng.randf_range(-3, 3), -2.6, -12.0 - _rng.randf_range(0, 0.8))
		hill.set_meta("ascii_material", M.NEVOA)
		world.add_child(hill)
	_sky(world)
	var g := Node3D.new()
	g.set_script(GrassField)
	g.name = "Grama"
	g.area = Rect2(-26, -11, 52, 26)
	g.density = 26.0
	g.trample = false
	g.flower_ratio = 0.16
	g.flower_colors.assign([Color(0.95, 0.55, 0.7), Color(0.98, 0.92, 0.9), Color(0.9, 0.4, 0.55)] if not happy
		else [Color(1.0, 0.8, 0.35), Color(0.95, 0.5, 0.35), Color(0.85, 0.5, 0.8), Color(1.0, 0.95, 0.75)])
	g.set_meta("ascii_material", M.VEGETACAO)
	world.add_child(g)
	var focus := Node3D.new()
	world.add_child(focus)
	if happy:
		_scene_happy(world, focus)
		light.light_color = Color(1.0, 0.82, 0.55)
		light.rotation_degrees = Vector3(-24, -25, 0)
	else:
		_scene_rest(world, focus)
		light.light_color = Color(1.0, 0.7, 0.72)
		light.rotation_degrees = Vector3(-28, 30, 0)
	var rig := CameraRig.new()
	rig.target = focus
	rig.pitch_deg = 9.0   # baixa: o horizonte e o céu entram no quadro
	rig.size = 7.0
	rig.look_offset = Vector3.ZERO
	add_child(rig)
	var layer := CanvasLayer.new()
	add_child(layer)
	var view := AsciiView.new()
	view.rig = rig
	view.world_root = world
	layer.add_child(view)
	var sky := Node.new()
	sky.set_script(SkyCycle)
	sky.light = light
	sky.environment = env
	sky.hour = 17.3 if happy else 18.25
	sky.day_minutes = 0.0
	add_child(sky)
	# o ciclo do dia move a luz; aqui a luz é composta à mão
	sky.set_process(false)
	sky._apply(true)
	light.light_energy = 1.1
	light.rotation_degrees = Vector3(-24, -25, 0) if happy else Vector3(-28, 30, 0)

## Padrão: o cavaleiro descansando sob a árvore de flores.
func _scene_rest(w: Node3D, focus: Node3D) -> void:
	focus.position = Vector3(0.6, 0.6, 0.4)
	var tree := Vector3(1.6, 0, -0.8)
	_trunk(w, tree, 0.42, 4.2)
	for k in 9:
		var a := k * TAU / 8.0
		var r := 1.0 if k > 0 else 2.0
		var at := tree + (Vector3(0, 4.6, 0) if k == 0 else Vector3(cos(a) * 1.9, 4.1 + _rng.randf() * 0.9, sin(a) * 1.5))
		_crown(w, at, r, Color(0.75, 0.35, 0.48) if k > 0 else Color(0.5, 0.22, 0.32), M.ESTANDARTE)
	# galho que passa por cima do enquadramento
	_crown(w, tree + Vector3(-3.6, 4.4, 0.8), 1.3, Color(0.72, 0.33, 0.46), M.ESTANDARTE)
	var knight := _person(w, "Cavaleiro", tree + Vector3(-0.55, 1.2, 0.75), {"bainha": false, "carta_no_cinto": true}, M.PERSONAGEM)
	knight.rotation.y = deg_to_rad(155.0)  # de costas para a árvore, olhando o campo
	knight.set_cutscene.call_deferred(true, &"sentado")
	_planted_sword(w, tree + Vector3(0.75, 0, 0.55))
	_petals(w, tree + Vector3(-1.5, 4.0, 1.0), Vector3(6, 1.2, 4), Color(0.95, 0.5, 0.65))

## Final feliz: os dois sentados lado a lado olhando o pôr do sol.
func _scene_happy(w: Node3D, focus: Node3D) -> void:
	focus.position = Vector3(0, 0.8, -0.6)
	for side in [-1.0, 1.0]:
		var at := Vector3(side * 4.6, 0, -2.0 + side * 0.6)
		_trunk(w, at, 0.5, 5.0)
		for k in 7:
			var a := k * TAU / 6.0
			_crown(w, at + Vector3(cos(a) * 2.2 - side * 0.8, 5.2 + _rng.randf() * 1.2, sin(a) * 1.6), 1.6,
				Color(0.16, 0.22, 0.12), M.FOLHAGEM if k % 2 == 0 else M.FOLHAGEM_CLARA)
	var aren := _person(w, "Aren", Vector3(-0.9, 1.2, -0.2), {"bainha": true, "carta": false}, M.PERSONAGEM)
	aren.rotation.y = 0.15
	aren.set_cutscene.call_deferred(true, &"sentado_cruzado")
	var mara := _person(w, "Mara", Vector3(0.75, 1.2, 0.0), {
		"material": M.NPC, "elmo": "nenhum", "cabelo_longo": true, "cabelo": Color(0.14, 0.08, 0.05), "saia": true,
		"capa": false, "cruz": false, "carta": false, "escudo_costas": false, "ombreiras": false,
		"cores": {"WHITE": Color(0.55, 0.42, 0.34), "MAIL": Color(0.62, 0.52, 0.42), "PLATE": Color(0.3, 0.22, 0.16)},
	}, M.NPC)
	mara.rotation.y = -0.1
	mara.set_cutscene.call_deferred(true, &"sentado_cruzado")
	_birds(w)

## Céu de pôr do sol em fogo (ui/title/fire_sky.gdshader): degradê amarelo →
## laranja → vermelho → carmim → roxo, nuvens em faixas com a base acesa e o
## topo escuro, sol achatado com halo. No final feliz, mais dourado. Passa pelo filtro como
## névoa (glifos leves), então vira "céu de caracteres".
func _sky(w: Node3D) -> void:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(70, 9)
	q.mesh = qm
	var sm := ShaderMaterial.new()
	sm.shader = load("res://ui/title/fire_sky.gdshader")
	if happy:
		# final feliz: o mesmo fogo, mais dourado e menos sangue
		sm.set_shader_parameter("c_mid", Color(0.95, 0.45, 0.15))
		sm.set_shader_parameter("c_high", Color(0.65, 0.25, 0.22))
		sm.set_shader_parameter("c_top", Color(0.3, 0.16, 0.2))
		sm.set_shader_parameter("sun_uv", Vector2(0.53, 0.82))
		sm.set_shader_parameter("sun_r", 0.09)
	q.material_override = sm
	# câmera ortográfica baixa: o fundo precisa estar perto e baixo para entrar
	# no quadro (a faixa visível tem só ~7 m de altura)
	q.position = Vector3(0, 2.6, -13.5)
	q.rotation.x = deg_to_rad(-9.0)
	# o céu passa direto pelo filtro (modo passagem, como a grama)
	q.set_meta("ascii_material", M.VEGETACAO)
	w.add_child(q)

# ---------------------------------------------------------------- peças
func _mat(c: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

func _box(parent: Node, pos: Vector3, size: Vector3, c: Color, mid: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = _mat(c)
	mi.mesh = bm
	mi.position = pos
	mi.set_meta("ascii_material", mid)
	parent.add_child(mi)
	return mi

func _trunk(w: Node3D, at: Vector3, r: float, h: float) -> void:
	var t := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r * 0.6
	cm.bottom_radius = r
	cm.height = h
	cm.material = _mat(Color(0.2, 0.15, 0.11))
	t.mesh = cm
	t.position = at + Vector3(0, h * 0.5, 0)
	t.set_meta("ascii_material", M.MADEIRA)
	w.add_child(t)

func _crown(w: Node3D, at: Vector3, r: float, c: Color, mid: int) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 1.5
	mi.mesh = sm
	var fm := ShaderMaterial.new()
	fm.shader = FOLIAGE_SHADER
	fm.set_shader_parameter("albedo", c)
	fm.set_shader_parameter("sway", 0.1)
	mi.material_override = fm
	mi.position = at
	mi.set_meta("ascii_material", mid)
	mi.set_meta("ascii_sway", 0.1)
	w.add_child(mi)

func _planted_sword(w: Node3D, at: Vector3) -> void:
	var s := Node3D.new()
	s.position = at
	s.rotation = Vector3(0.08, 0.3, -0.06)
	s.set_meta("ascii_material", M.METAL)
	w.add_child(s)
	_box(s, Vector3(0, 0.55, 0), Vector3(0.07, 1.1, 0.02), Color(0.8, 0.83, 0.88), M.METAL)
	_box(s, Vector3(0, 1.12, 0), Vector3(0.36, 0.05, 0.06), Color(0.7, 0.72, 0.76), M.METAL)
	_box(s, Vector3(0, 1.26, 0), Vector3(0.045, 0.22, 0.045), Color(0.26, 0.19, 0.14), M.METAL)

func _person(w: Node3D, nm: String, pos: Vector3, look: Dictionary, mid: int) -> CharacterBody3D:
	var b := CharacterBody3D.new()
	b.name = nm
	b.set_script(load("res://actors/aren/aren.gd"))
	b.is_player = false
	b.combat_enabled = false
	b.aparencia = look
	b.position = pos
	b.add_to_group("ascii_halo")
	var cs := CollisionShape3D.new()
	cs.shape = CapsuleShape3D.new()
	b.add_child(cs)
	w.add_child(b)
	return b

func _petals(w: Node3D, at: Vector3, ext: Vector3, c: Color) -> void:
	var gp := GPUParticles3D.new()
	gp.amount = 90
	gp.lifetime = 7.0
	gp.preprocess = 7.0
	gp.position = at
	gp.visibility_aabb = AABB(Vector3(-12, -8, -8), Vector3(24, 14, 16))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = ext
	pm.direction = Vector3(-1, -0.4, 0.3)
	pm.spread = 30.0
	pm.initial_velocity_min = 0.2
	pm.initial_velocity_max = 0.6
	pm.gravity = Vector3(-0.15, -0.35, 0.05)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.8
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.15
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	gp.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.05)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = c
	q.material = m
	gp.draw_pass_1 = q
	gp.set_meta("ascii_no_twin", true)
	w.add_child(gp)

func _birds(w: Node3D) -> void:
	for k in 3:
		var gp := GPUParticles3D.new()
		gp.amount = 18
		gp.lifetime = 14.0
		gp.preprocess = 14.0
		gp.position = Vector3(-14 + k * 3.0, 6.0 + k * 0.8, -9.0 - k * 2.0)
		gp.visibility_aabb = AABB(Vector3(-10, -4, -6), Vector3(40, 10, 12))
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(1.5, 0.6, 1.0)
		pm.direction = Vector3(1, 0.05, 0)
		pm.spread = 6.0
		pm.initial_velocity_min = 1.6
		pm.initial_velocity_max = 2.0
		pm.gravity = Vector3.ZERO
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 0.4
		pm.turbulence_influence_min = 0.02
		pm.turbulence_influence_max = 0.06
		gp.process_material = pm
		var q := QuadMesh.new()
		q.size = Vector2(0.18, 0.06)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.albedo_color = Color(0.12, 0.1, 0.09)
		q.material = m
		gp.draw_pass_1 = q
		gp.set_meta("ascii_no_twin", true)
		w.add_child(gp)

# ---------------------------------------------------------------- menu (camada nítida)
func _menu() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 10
	add_child(cl)
	mono = SystemFont.new()
	mono.font_names = PackedStringArray(["Menlo", "SF Mono", "DejaVu Sans Mono", "monospace"])
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(root)
	# faixa escura à esquerda para o texto ler sobre a cena
	var shade := TextureRect.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0, 0, 0, 0.82), Color(0, 0, 0, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0)
	shade.texture = gt
	shade.anchor_bottom = 1.0
	shade.offset_right = 900
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	root.add_child(shade)
	var v := VBoxContainer.new()
	v.position = Vector2(120, 330)
	v.add_theme_constant_override("separation", 22)
	root.add_child(v)
	v.add_child(_label(" ".join("O ÚLTIMO MAPA".split("")), 44, Color(0.93, 0.91, 0.86)))
	v.add_child(_label("um cartógrafo volta para casa" if not happy else "um cartógrafo voltou para casa", 14, Color(0.62, 0.64, 0.7)))
	var sep := ColorRect.new()
	sep.color = Color(0.78, 0.8, 0.84, 0.4)
	sep.custom_minimum_size = Vector2(420, 1)
	v.add_child(sep)
	_menu_box = VBoxContainer.new()
	_menu_box.add_theme_constant_override("separation", 10)
	v.add_child(_menu_box)
	if SaveSystem.has_save():
		var d := SaveSystem.read()
		_opts.append(["Continuar", _continue, d.get("saved_at", "").replace("T", "  ")])
	_opts.append(["Novo jogo +" if happy else "Novo jogo", _new_game, "a vida de Mara é sorteada a cada jogo" if not happy else "você já encontrou um final"])
	_opts.append(["Configurações", _open_config, ""])
	_opts.append(["Sair", func(): get_tree().quit(), ""])
	_draw_menu()
	var hint := _label("↑↓ — escolher  ·  E / Enter — confirmar", 11, Color(0.5, 0.52, 0.58))
	hint.position = Vector2(120, 1010)
	root.add_child(hint)
	_build_config(root)

func _label(t: String, size: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", mono)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	return l

func _draw_menu() -> void:
	for c in _menu_box.get_children():
		c.queue_free()
	for i in _opts.size():
		var on := i == _sel
		_menu_box.add_child(_label(("> " if on else "  ") + _opts[i][0], 20 if on else 17, Color(0.98, 0.86, 0.62) if on else Color(0.72, 0.74, 0.8)))
		if on and _opts[i][2] != "":
			_menu_box.add_child(_label("    " + _opts[i][2], 11, Color(0.58, 0.6, 0.66)))

# ---------------------------------------------------------------- configurações
func _build_config(root: Control) -> void:
	_cfg = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.92)
	sb.border_color = Color(0.78, 0.8, 0.84, 0.55)
	sb.set_border_width_all(1)
	sb.set_content_margin_all(18)
	_cfg.add_theme_stylebox_override("panel", sb)
	_cfg.position = Vector2(600, 330)
	_cfg.custom_minimum_size = Vector2(520, 0)
	_cfg.visible = false
	root.add_child(_cfg)
	_cfg_box = VBoxContainer.new()
	_cfg_box.add_theme_constant_override("separation", 10)
	_cfg.add_child(_cfg_box)

const TEXTO_VEL := [[0.6, "lenta"], [1.0, "normal"], [1.7, "rápida"], [99.0, "instantânea"]]

func _cfg_items() -> Array:
	var c := Profile.config
	var vel := "normal"
	for t in TEXTO_VEL:
		if is_equal_approx(float(t[0]), float(c.texto)):
			vel = t[1]
	return [["Tela cheia", "sim" if c.tela_cheia else "não"], ["VSync", "ligado" if c.vsync else "desligado"],
		["Velocidade do texto", vel], ["Volume", "%d%%" % roundi(float(c.get("volume", 0.8)) * 100)],
		["Música", "%d%%" % roundi(float(c.get("musica", 0.7)) * 100)],
		["Intensidade do ASCII", "%d%%" % roundi(float(c.get("ascii", 0.3)) * 100)],
		["Caracteres", ["grandes", "médios", "pequenos"][clampi(int(c.get("celula", 1)), 0, 2)]], ["Voltar", ""]]

func _draw_config() -> void:
	for ch in _cfg_box.get_children():
		ch.queue_free()
	_cfg_box.add_child(_label(" ".join("CONFIGURAÇÕES".split("")), 12, Color(0.6, 0.62, 0.68)))
	var items := _cfg_items()
	for i in items.size():
		var on := i == _cfg_sel
		var t: String = ("> " if on else "  ") + "%-22s %s" % [items[i][0], ("< %s >" % items[i][1]) if items[i][1] != "" else ""]
		_cfg_box.add_child(_label(t, 16, Color(0.98, 0.86, 0.62) if on else Color(0.72, 0.74, 0.8)))
	_cfg_box.add_child(_label("←→ / E — mudar  ·  Esc — voltar", 11, Color(0.5, 0.52, 0.58)))

func _open_config() -> void:
	_cfg.visible = true
	_cfg_sel = 0
	_draw_config()

func _change_config(dir: int) -> void:
	var c := Profile.config
	match _cfg_sel:
		0:
			c.tela_cheia = not c.tela_cheia
		1:
			c.vsync = not c.vsync
		2:
			var idx := 1
			for i in TEXTO_VEL.size():
				if is_equal_approx(float(TEXTO_VEL[i][0]), float(c.texto)):
					idx = i
			c.texto = TEXTO_VEL[posmod(idx + dir, TEXTO_VEL.size())][0]
		3:
			c.volume = clampf(snappedf(float(c.get("volume", 0.8)) + 0.1 * (dir if dir != 0 else 1), 0.1), 0.0, 1.0)
		4:
			c.musica = clampf(snappedf(float(c.get("musica", 0.7)) + 0.1 * (dir if dir != 0 else 1), 0.1), 0.0, 1.0)
		5:
			c.ascii = clampf(snappedf(float(c.get("ascii", 0.3)) + 0.1 * (dir if dir != 0 else 1), 0.1), 0.0, 1.0)
		6:
			c.celula = posmod(int(c.get("celula", 1)) + (dir if dir != 0 else 1), 3)
		7:
			_cfg.visible = false
			return
	Profile.apply_config()
	Profile.save()
	_draw_config()

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: int = event.physical_keycode
	if k == KEY_F8:
		forced_happy = 0 if happy else 1
		get_tree().reload_current_scene()
		return
	if _cfg.visible:
		match k:
			KEY_UP, KEY_W:
				_cfg_sel = posmod(_cfg_sel - 1, _cfg_items().size())
				_draw_config()
			KEY_DOWN, KEY_S:
				_cfg_sel = posmod(_cfg_sel + 1, _cfg_items().size())
				_draw_config()
			KEY_LEFT, KEY_A:
				_change_config(-1)
			KEY_RIGHT, KEY_D, KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_change_config(1)
			KEY_ESCAPE:
				_cfg.visible = false
		return
	match k:
		KEY_UP, KEY_W:
			_sel = posmod(_sel - 1, _opts.size())
			_draw_menu()
		KEY_DOWN, KEY_S:
			_sel = posmod(_sel + 1, _opts.size())
			_draw_menu()
		KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_opts[_sel][1].call()

# ---------------------------------------------------------------- ações
func _continue() -> void:
	var d := SaveSystem.load_globals()
	if d.is_empty():
		_new_game()
		return
	SaveSystem.pending_scene_state = d.get("scene_state", {})
	get_tree().change_scene_to_file(d.get("scene", PONTE))

func _new_game() -> void:
	SaveSystem.delete_save()
	NarrativeState.new_game()
	Inventory.clear()
	Telemetry.data = {}
	InkBridge.reset()
	get_tree().change_scene_to_file(PROLOGO)

func _shot(args: PackedStringArray) -> void:
	var path := ""
	for a in args:
		if a.begins_with("--shot="):
			path = a.substr(7)
	if path == "":
		return
	await get_tree().create_timer(2.2).timeout
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
