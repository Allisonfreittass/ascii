## Greybox da Ponte de Arken (marco M1).
## Construída por código só para validar o filtro; será substituída
## por uma cena montada no editor no M8.
extends Node3D

enum M { CEU, NEVOA, PEDRA, MADEIRA, AGUA, VEGETACAO, PERSONAGEM, TECIDO, METAL, SOMBRA, FOLHAGEM, PEDRA_MACICA, ESTANDARTE }

const GrassField := preload("res://world/props/grass_field.gd")
const LightBeacon := preload("res://world/props/light_beacon.gd")

var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 7
	_environment()
	var world := Node3D.new()
	world.name = "Mundo"
	add_child(world)
	_terrain(world)
	_bridge(world)
	_city(world)
	_trees(world)
	var aren := _aren(world)
	_grass(world, aren)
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
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.62, 0.72, 0.92)
	moon.light_energy = 0.7
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-35, 160, 0)  # luz vinda de trás da cidade
	add_child(moon)

func _terrain(w: Node3D) -> void:
	# margem próxima (z > 7) e distante (z < -7); rio entre elas
	# a base das margens fica no nível da água: o que está abaixo do plano
	# apareceria no reflexo planar (render-ascii.md §7)
	_box(w, Vector3(0, -0.29, 22), Vector3(80, 0.58, 30), Color(0.02, 0.03, 0.03), M.VEGETACAO)
	_static(w, Vector3(0, -0.5, 22), Vector3(80, 1, 30))
	_box(w, Vector3(0, -0.29, -22), Vector3(80, 0.58, 30), Color(0.18, 0.19, 0.21), M.PEDRA)
	_static(w, Vector3(0, -0.5, -22), Vector3(80, 1, 30))
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 14)
	pm.material = _mat(Color(0.02, 0.04, 0.06), 0.05)
	water.mesh = pm
	water.position = Vector3(0, -0.6, 0)
	water.set_meta("ascii_material", M.AGUA)
	w.add_child(water)

func _bridge(w: Node3D) -> void:
	var stone := Color(0.42, 0.44, 0.48)
	_box(w, Vector3(0, 0.0, 0), Vector3(4.4, 0.6, 18), stone, M.PEDRA)
	_static(w, Vector3(0, 0.0, 0), Vector3(4.4, 0.6, 18))
	for sx in [-2.3, 2.3]:
		_box(w, Vector3(sx, 0.6, 0), Vector3(0.35, 0.8, 18), stone.darkened(0.1), M.PEDRA)
		_static(w, Vector3(sx, 0.6, 0), Vector3(0.35, 1.6, 18))
	for z in [-4.5, 0.0, 4.5]:
		_box(w, Vector3(0, -0.45, z), Vector3(3.6, 0.3, 1.4), stone.darkened(0.25), M.PEDRA)
	# mastro do estandarte (Garran)
	_box(w, Vector3(1.2, 1.8, -2), Vector3(0.18, 3.6, 0.18), Color(0.35, 0.27, 0.2), M.MADEIRA)
	_box(w, Vector3(1.75, 3.0, -2), Vector3(1.0, 1.4, 0.05), Color(0.45, 0.16, 0.14), M.ESTANDARTE)

func _city(w: Node3D) -> void:
	var wall := Color(0.30, 0.32, 0.36)
	# muralha com portão
	_box(w, Vector3(-11, 2.5, -10), Vector3(18, 5, 1.5), wall, M.PEDRA_MACICA)
	_box(w, Vector3(11, 2.5, -10), Vector3(18, 5, 1.5), wall, M.PEDRA_MACICA)
	_box(w, Vector3(0, 4.5, -10), Vector3(4, 1, 1.5), wall, M.PEDRA_MACICA)
	_box(w, Vector3(0, 2.0, -10.6), Vector3(4, 4, 0.2), Color(0.01, 0.01, 0.02), M.CEU)
	# casas e telhados
	for i in 14:
		var x := -26.0 + i * 4.0 + rng.randf_range(-0.6, 0.6)
		if absf(x) < 3.0:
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
	lantern.position = Vector3(-2.75, 1.5, -3.0)
	w.add_child(lantern)
	_box(w, Vector3(-2.6, 0.75, -3.0), Vector3(0.12, 1.5, 0.12), Color(0.3, 0.25, 0.2), M.MADEIRA)

func _trees(w: Node3D) -> void:
	for i in 9:
		var p := Vector3(rng.randf_range(-24, 24), 0, rng.randf_range(10, 26))
		if absf(p.x) < 4.0:
			continue
		var t := Node3D.new()
		t.position = p
		t.set_meta("ascii_material", M.VEGETACAO)
		w.add_child(t)
		var trunk := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.2
		cm.bottom_radius = 0.3
		cm.height = 3.0
		cm.material = _mat(Color(0.2, 0.16, 0.12))
		trunk.mesh = cm
		trunk.position.y = 1.5
		trunk.set_meta("ascii_material", M.MADEIRA)
		t.add_child(trunk)
		var crown := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = rng.randf_range(1.6, 2.4)
		sm.height = sm.radius * 1.8
		sm.material = _mat(Color(0.12, 0.2, 0.15))
		crown.mesh = sm
		crown.position.y = 3.6
		crown.set_meta("ascii_material", M.FOLHAGEM)
		t.add_child(crown)

func _grass(w: Node3D, aren: Node3D) -> void:
	var g := Node3D.new()
	g.set_script(GrassField)
	g.name = "Grama"
	g.area = Rect2(-40, 7.6, 80, 28)
	# caminho de terra até a ponte
	g.exclude.append(Rect2(-1.4, 7.6, 2.8, 4.5))
	g.clear_target = aren
	g.set_meta("ascii_material", M.VEGETACAO)
	w.add_child(g)

## Silhueta provisória de Aren com primitivas: cabeça e capuz, ombros, manto,
## pernas, espada na mão direita e a carta na esquerda. Frente = -Z.
func _aren(w: Node3D) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.name = "Aren"
	body.set_script(load("res://actors/aren/aren.gd"))
	body.position = Vector3(0, 1.2, 10.5)
	body.rotation.y = 2.5  # de frente para a câmera, olhando para a esquerda
	body.set_meta("ascii_material", M.PERSONAGEM)
	body.add_to_group("ascii_halo")
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	body.add_child(cs)
	var skin := Color(0.82, 0.84, 0.88)
	var cloth := Color(0.55, 0.22, 0.2)
	# pernas
	for sx in [-0.11, 0.11]:
		_part(body, BoxMesh.new(), Vector3(0.15, 0.8, 0.17), Vector3(sx, -0.5, 0), skin.darkened(0.15), M.PERSONAGEM)
	# tronco e ombros
	_part(body, BoxMesh.new(), Vector3(0.44, 0.62, 0.26), Vector3(0, 0.16, 0), skin, M.PERSONAGEM)
	var sh := CapsuleMesh.new()
	sh.radius = 0.12
	sh.height = 0.66
	var shoulders := _part(body, sh, Vector3.ZERO, Vector3(0, 0.44, 0), skin, M.PERSONAGEM)
	shoulders.rotation.z = PI / 2
	# cabeça e capuz
	var head := SphereMesh.new()
	head.radius = 0.14
	head.height = 0.28
	_part(body, head, Vector3.ZERO, Vector3(0, 0.7, -0.02), skin.lightened(0.1), M.PERSONAGEM)
	var hood := SphereMesh.new()
	hood.radius = 0.18
	hood.height = 0.3
	_part(body, hood, Vector3.ZERO, Vector3(0, 0.72, 0.05), cloth, M.TECIDO)
	# manto: cone aberto nas costas, dos ombros aos joelhos
	var cone := CylinderMesh.new()
	cone.top_radius = 0.24
	cone.bottom_radius = 0.42
	cone.height = 1.05
	var cape := _part(body, cone, Vector3.ZERO, Vector3(0, -0.02, 0.17), cloth, M.TECIDO)
	cape.scale = Vector3(1.0, 1.0, 0.45)  # achatado: capa nas costas, não um cone
	# braço direito e espada (apontada à frente e para baixo)
	_part(body, BoxMesh.new(), Vector3(0.11, 0.56, 0.11), Vector3(0.32, 0.16, -0.04), skin, M.PERSONAGEM)
	var sword := Node3D.new()
	sword.position = Vector3(0.36, -0.12, -0.08)
	sword.rotation = Vector3(-0.35, 0, 0.75)  # baixa, apontando para fora e para a frente
	sword.set_meta("ascii_material", M.METAL)
	body.add_child(sword)
	var blade := _part(sword, BoxMesh.new(), Vector3(0.06, 1.15, 0.1), Vector3(0, -0.6, 0), Color(0.75, 0.82, 0.95), M.METAL, 0.3)
	var bm := blade.mesh.material as StandardMaterial3D
	bm.emission_enabled = true
	bm.emission = Color(0.45, 0.65, 1.0)
	bm.emission_energy_multiplier = 0.6
	_part(sword, BoxMesh.new(), Vector3(0.3, 0.05, 0.07), Vector3(0, -0.02, 0), Color(0.6, 0.62, 0.66), M.METAL)
	# braço esquerdo erguido segurando a carta
	var arm := _part(body, BoxMesh.new(), Vector3(0.11, 0.5, 0.11), Vector3(-0.32, 0.22, -0.16), skin, M.PERSONAGEM)
	arm.rotation.x = 0.9
	var letter := _part(body, BoxMesh.new(), Vector3(0.3, 0.02, 0.22), Vector3(-0.34, 0.08, -0.42), Color(0.95, 0.92, 0.82), M.PERSONAGEM)
	letter.rotation.x = -0.5
	# sombra falsa: disco escuro no chão, sem colisão; a grama em volta se recolhe
	var shadow := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.8
	disc.bottom_radius = 0.8
	disc.height = 0.02
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(0, 0, 0)
	disc.material = sm
	shadow.mesh = disc
	shadow.position = Vector3(0, -0.88, 0)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.set_meta("ascii_material", M.SOMBRA)
	body.add_child(shadow)
	w.add_child(body)
	return body

func _part(parent: Node3D, mesh: PrimitiveMesh, size: Vector3, pos: Vector3, c: Color, mid: int, rough := 0.8) -> MeshInstance3D:
	if mesh is BoxMesh:
		(mesh as BoxMesh).size = size
	mesh.material = _mat(c, rough)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.set_meta("ascii_material", mid)
	# o personagem não projeta sombra: a sombra falsa (disco) faz esse papel
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

# ---------- depuração: L torna conhecido o dono da luz da torre (ela entra no reflexo)
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_L:
		Events.light_owner_known.emit("torre_arken")

# ---------- captura para testes:
# -- --shot=arquivo.png [--raw] [--vision] [--walk] [--pos=x,z] [--known]
#    [--dither] [--palette=N] [--bench] [--flicker] [--debug]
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
	for a in args:
		if a.begins_with("--pos="):
			var xz := a.substr(6).split(",")
			aren.global_position = Vector3(float(xz[0]), 1.2, float(xz[1]))
		if a.begins_with("--palette="):
			for i in int(a.substr(10)):
				_key(KEY_P)
	if "--known" in args:
		Events.light_owner_known.emit.call_deferred("torre_arken")
	if "--dither" in args:
		_key(KEY_B)
	if "--walk" in args:
		Input.action_press("mover_cima")
	for i in 90:
		await get_tree().process_frame
	if "--flicker" in args:
		await _flicker_test("--walk" in args)
	if "--bench" in args:
		await _bench()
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
		var idimg := v.id_vp.get_texture().get_image()
		var rc: PackedVector2Array = v.mat.get_shader_parameter("refl_cells")
		var lc: PackedVector2Array = v.mat.get_shader_parameter("light_cells")
		var i := 0
		for n in get_tree().get_nodes_in_group("luz_habitada"):
			var info := "LUZ %s conhecida=%s tela=%s reflexo=%s" % [n.owner_id, n.known, lc[i], rc[i]]
			if rc[i].x >= 0 and rc[i].y >= 0 and rc[i].x < 160 and rc[i].y < 52:
				var uv := (rc[i] + Vector2(0.5, 0.5)) * v.cell_px / Vector2(get_viewport().get_visible_rect().size)
				var px := idimg.get_pixelv(Vector2i(uv * Vector2(idimg.get_size())))
				info += " material_no_reflexo=%d" % roundi(px.r * 255.0 / 16.0)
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
		for i in n:
			await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - t0) / 1000.0 / n
		if base == 0.0:
			base = ms
		print("BENCH %-38s %6.2f ms  (%+.2f)  draw calls %d" % [c[0], ms, ms - base,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	v.screen.visible = true
	grass.visible = true
	v.refl_every = refl_every
	v.id_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	print("BENCH grama: ", grass.instance_count, " lâminas")

## Conta células base que mudam de um quadro para o outro, descontado o passo da
## câmera e fora do retângulo de Aren. Parado deve dar 0.
func _flicker_test(walking: bool) -> void:
	var v := _view()
	var rig := v.rig as CameraRig
	var aren := find_child("Aren", true, false) as Node3D
	var prev: Image = null
	var prev_cell := Vector2i.ZERO
	var total := 0
	var worst := 0
	var frames := 120
	for f in frames:
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var cell := rig.cell_coord
		if prev:
			var d := cell - prev_cell
			var ap := v.cam.unproject_position(aren.global_position) / Vector2(v.world_vp.size) * Vector2(img.get_size())
			var ac := (ap / v.cell_px).floor()
			var changed := 0
			var cols := int(img.get_width() / v.cell_px.x)
			var rows := int(img.get_height() / v.cell_px.y)
			for cy in range(2, rows - 2):
				for cx in range(2, cols - 2):
					if absf(cx - ac.x) < 14 and absf(cy - ac.y) < 12:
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
			total += changed
			worst = maxi(worst, changed)
		prev = img
		prev_cell = cell
	print("FLICKER %s: média %.1f células/quadro, pior %d (de ~%d)" % [
		"andando" if walking else "parado", float(total) / (frames - 1), worst,
		int(1280 / v.cell_px.x) * int(720 / v.cell_px.y)])
