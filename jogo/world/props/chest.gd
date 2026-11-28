## Baú com um item. Enquanto fechado, usa o material "interativo" (a mesma cor
## para tudo que se pode usar, como a skill de level design recomenda) e entra
## no grupo ascii_halo (halo escuro e brilho). Aberto, vira madeira comum.
extends Node3D

const AsciiViewScript := preload("res://render/ascii/ascii_view.gd")
const ItemDB := preload("res://core/item_db.gd")
const INTERATIVO := 16
const MADEIRA := 3

@export var item_id := ""
@export var count := 1
@export var reach := 1.7

var opened := false
var _lid: Node3D
var _player: Node3D
var _in_range := false

const W := 0.92    # largura
const D := 0.6     # profundidade
const H := 0.46    # altura do corpo
const LID_R := 0.3 # raio da tampa abaulada

func _ready() -> void:
	add_to_group("bau")
	add_to_group("ascii_halo")
	set_meta("ascii_material", INTERATIVO)
	var wood := Color(0.46, 0.32, 0.18)
	var wood_dark := Color(0.3, 0.2, 0.11)
	var iron := Color(0.2, 0.21, 0.23)
	# pés
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_box(self, Vector3(0.1, 0.06, 0.1), Vector3(x * (W * 0.5 - 0.06), 0.03, z * (D * 0.5 - 0.06)), iron)
	# corpo de tábuas horizontais (frestas escuras entre elas)
	var planks := 3
	for k in planks:
		var ph := (H - 0.06) / planks
		_box(self, Vector3(W, ph - 0.012, D), Vector3(0, 0.06 + ph * (k + 0.5), 0), wood if k % 2 == 0 else wood.darkened(0.08))
	_box(self, Vector3(W - 0.04, H - 0.08, D - 0.04), Vector3(0, 0.06 + (H - 0.06) * 0.5, 0), wood_dark)  # miolo atrás das frestas
	# fundo escuro do interior (aparece com a tampa aberta)
	_box(self, Vector3(W - 0.08, 0.02, D - 0.08), Vector3(0, H - 0.005, 0), Color(0.03, 0.02, 0.015))
	# cintas de ferro verticais e cantoneiras
	for x in [-0.3, 0.3]:
		_box(self, Vector3(0.07, H + 0.01, D + 0.02), Vector3(x, 0.06 + (H - 0.06) * 0.5, 0), iron)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_box(self, Vector3(0.05, H - 0.02, 0.05), Vector3(x * (W * 0.5 - 0.005), 0.06 + (H - 0.06) * 0.5, z * (D * 0.5 - 0.005)), iron)
	_box(self, Vector3(W + 0.02, 0.05, D + 0.02), Vector3(0, H - 0.02, 0), iron)  # aro de cima
	# tampa abaulada (meio barril), dobradiça atrás
	_lid = Node3D.new()
	_lid.position = Vector3(0, H, D * 0.5)
	add_child(_lid)
	var barrel := MeshInstance3D.new()
	barrel.mesh = _half_barrel(W, D * 0.5, LID_R * 0.55)
	var bm := StandardMaterial3D.new()
	bm.albedo_color = wood
	bm.roughness = 0.85
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	barrel.material_override = bm
	barrel.position = Vector3(0, 0, -D * 0.5)
	_lid.add_child(barrel)
	for x in [-0.3, 0.3]:
		var band := MeshInstance3D.new()
		band.mesh = _half_barrel(0.075, D * 0.5 + 0.012, LID_R * 0.55 + 0.012)
		var im := StandardMaterial3D.new()
		im.albedo_color = iron
		im.cull_mode = BaseMaterial3D.CULL_DISABLED
		band.material_override = im
		band.position = Vector3(x, 0, -D * 0.5)
		_lid.add_child(band)
	# fechadura: espelho de ferro com buraco, na frente
	_box(self, Vector3(0.14, 0.17, 0.02), Vector3(0, H - 0.06, -D * 0.5 - 0.012), iron)
	_box(self, Vector3(0.025, 0.06, 0.01), Vector3(0, H - 0.07, -D * 0.5 - 0.024), Color(0, 0, 0))
	_box(_lid, Vector3(0.08, 0.1, 0.02), Vector3(0, 0.03, -D - 0.012), iron)  # lingueta na tampa
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(W, H + 0.2, D)
	cs.shape = bs
	cs.position.y = (H + 0.2) * 0.5
	body.add_child(cs)
	add_child(body)

## Meio barril deitado no eixo x: semicírculo de raio rz (profundidade) e
## altura ry, com as duas tampas laterais. Origem no centro da base.
static func _half_barrel(width: float, rz: float, ry: float, seg := 12) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := width * 0.5
	for i in seg:
		var a0 := PI * i / seg
		var a1 := PI * (i + 1) / seg
		var p0 := Vector2(cos(a0) * rz, sin(a0) * ry)
		var p1 := Vector2(cos(a1) * rz, sin(a1) * ry)
		# casca
		for v in [Vector3(-hw, p0.y, p0.x), Vector3(hw, p0.y, p0.x), Vector3(hw, p1.y, p1.x),
				Vector3(-hw, p0.y, p0.x), Vector3(hw, p1.y, p1.x), Vector3(-hw, p1.y, p1.x)]:
			st.add_vertex(v)
		# tampas laterais
		for sx in [-hw, hw]:
			for v in [Vector3(sx, 0, 0), Vector3(sx, p0.y, p0.x), Vector3(sx, p1.y, p1.x)]:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func _process(_delta: float) -> void:
	if opened:
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("jogador")
		if _player == null:
			return
	var near := _player.global_position.distance_to(global_position + Vector3(0, 0.9, 0)) < reach + 0.6
	if near != _in_range:
		_in_range = near
		Events.interaction_prompt.emit(self, "abrir baú" if near else "")
	if near and not _player.get("scripted") and Input.is_action_just_pressed("interagir"):
		open()

func open(silent := false) -> void:
	if opened:
		return
	opened = true
	NarrativeState.set_flag("bau." + item_id, true)
	_in_range = false
	Events.interaction_prompt.emit(self, "")
	remove_from_group("ascii_halo")
	AsciiViewScript.set_ascii_material(self, MADEIRA)
	var tw := create_tween()
	tw.tween_property(_lid, "rotation:x", -1.95, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# brilho dourado saindo do baú
	var gp := GPUParticles3D.new()
	gp.amount = 40
	gp.lifetime = 1.2
	gp.one_shot = true
	gp.explosiveness = 0.7
	gp.position = Vector3(0, H, 0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(W * 0.4, 0.02, D * 0.35)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 25.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.4
	pm.gravity = Vector3(0, -0.4, 0)
	gp.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.04, 0.04)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.albedo_color = Color(1.0, 0.85, 0.45)
	q.material = qm
	gp.draw_pass_1 = q
	gp.set_meta("ascii_no_twin", true)
	add_child(gp)
	gp.emitting = true
	if item_id != "" and not silent:
		Inventory.add(item_id, count)

func _box(parent: Node3D, size: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	return _mesh(parent, bm, pos, c)

func _mesh(parent: Node3D, mesh: PrimitiveMesh, pos: Vector3, c: Color) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	mesh.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi
