## Greybox da Ponte de Arken (marco M1).
## Construída por código só para validar o filtro; será substituída
## por uma cena montada no editor no M8.
extends Node3D

enum M { CEU, NEVOA, PEDRA, MADEIRA, AGUA, VEGETACAO, PERSONAGEM, TECIDO, METAL, SOMBRA, FOLHAGEM, PEDRA_MACICA, ESTANDARTE, CACHOEIRA }

const GrassField := preload("res://world/props/grass_field.gd")
const LightBeacon := preload("res://world/props/light_beacon.gd")
const Wind := preload("res://world/ambience/wind.gd")
const WATER_SHADER := preload("res://world/props/water.gdshader")
const WATERFALL_SHADER := preload("res://world/props/waterfall.gdshader")
const FOLIAGE_SHADER := preload("res://world/props/foliage.gdshader")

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
	_bank(w, Rect2(-40, 7, 80, 30), Color(0.02, 0.03, 0.03), M.VEGETACAO)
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
	lantern.position = Vector3(-2.75, 1.5, -3.0)
	w.add_child(lantern)
	_box(w, Vector3(-2.6, 0.75, -3.0), Vector3(0.12, 1.5, 0.12), Color(0.3, 0.25, 0.2), M.MADEIRA)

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
	g.clear_target = aren
	g.set_meta("ascii_material", M.VEGETACAO)
	w.add_child(g)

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

# ---------- captura para testes:
# -- --shot=arquivo.png [--raw] [--vision] [--walk] [--pos=x,z] [--known]
#    [--dither] [--palette=N] [--bench] [--flicker] [--debug] [--walk-left] [--run] [--hide=No1,No2]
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
	for a in args:
		if a.begins_with("--hide="):
			for nm in a.substr(7).split(","):
				var n := find_child(nm, true, false)
				if n:
					n.visible = false
	if "--known" in args:
		Events.light_owner_known.emit.call_deferred("torre_arken")
	if "--dither" in args:
		_key(KEY_B)
	if "--walk" in args:
		Input.action_press("mover_cima")
	if "--walk-left" in args:
		Input.action_press("mover_esquerda")
	if "--run" in args:
		var ev := InputEventKey.new()
		ev.keycode = KEY_SHIFT
		ev.physical_keycode = KEY_SHIFT
		ev.pressed = true
		Input.parse_input_event(ev)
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
					var mid := roundi(idimg.get_pixelv(Vector2i(cuv * idsz)).r * 255.0 / 16.0)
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
		int(1280 / v.cell_px.x) * int(720 / v.cell_px.y),
		"  [SEM FOCO em %d%% dos quadros: medida inválida]" % (100 * unfocused / frames) if unfocused > 0 else ""])
