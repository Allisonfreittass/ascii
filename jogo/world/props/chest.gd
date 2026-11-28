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

func _ready() -> void:
	add_to_group("bau")
	add_to_group("ascii_halo")
	set_meta("ascii_material", INTERATIVO)
	var wood := Color(0.42, 0.3, 0.18)
	var iron := Color(0.25, 0.26, 0.28)
	_box(self, Vector3(0.9, 0.45, 0.58), Vector3(0, 0.225, 0), wood)
	for x in [-0.32, 0.32]:
		_box(self, Vector3(0.07, 0.47, 0.6), Vector3(x, 0.225, 0), iron)
	_lid = Node3D.new()
	_lid.position = Vector3(0, 0.45, 0.29)  # dobradiça atrás
	add_child(_lid)
	# tampa: caixa baixa + meia abóbada (cilindro deitado, achatado na vertical;
	# a metade de baixo fica dentro da caixa da tampa)
	_box(_lid, Vector3(0.92, 0.14, 0.6), Vector3(0, 0.07, -0.29), wood)
	var dome := Node3D.new()
	dome.position = Vector3(0, 0.14, -0.29)
	dome.scale = Vector3(1.0, 0.5, 1.0)
	_lid.add_child(dome)
	var top := CylinderMesh.new()
	top.top_radius = 0.29
	top.bottom_radius = 0.29
	top.height = 0.9
	top.radial_segments = 14
	var lid := _mesh(dome, top, Vector3.ZERO, wood)
	lid.rotation.z = PI / 2
	_box(_lid, Vector3(0.12, 0.16, 0.04), Vector3(0, 0.06, -0.6), iron)  # fecho
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.9, 0.75, 0.6)
	cs.shape = bs
	cs.position.y = 0.37
	body.add_child(cs)
	add_child(body)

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

func open() -> void:
	if opened:
		return
	opened = true
	_in_range = false
	Events.interaction_prompt.emit(self, "")
	remove_from_group("ascii_halo")
	AsciiViewScript.set_ascii_material(self, MADEIRA)
	var tw := create_tween()
	tw.tween_property(_lid, "rotation:x", -1.9, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if item_id != "":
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
