## Luz habitada (tecnico/render-ascii.md §8).
## Ilumina o entorno na cena 3D, mas quem a desenha é o filtro: um único
## caractere âmbar com anel vazio. Enquanto o dono for desconhecido, a lâmpada
## fica na camada 2 (luz_desconhecida) e não aparece no reflexo.
extends Node3D

const LAYER_MUNDO := 1
const LAYER_LUZ_DESCONHECIDA := 2

@export var owner_id := ""
@export var known := false:
	set(v):
		known = v
		_apply_layer()
@export var color := Color(0.95, 0.66, 0.23)
@export var energy := 0.45
@export var light_range := 4.0

var _lamp: MeshInstance3D

func _ready() -> void:
	add_to_group("luz_habitada")
	set_meta("ascii_material", 0)
	var omni := OmniLight3D.new()
	omni.light_color = color
	omni.light_energy = energy
	omni.omni_range = light_range
	add_child(omni)
	_lamp = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.24
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	sm.material = m
	_lamp.mesh = sm
	add_child(_lamp)
	_apply_layer()
	var ev := get_node_or_null("/root/Events")
	if ev:
		ev.light_owner_known.connect(_on_owner_known)

func _on_owner_known(id: String) -> void:
	if id == owner_id:
		known = true

func _apply_layer() -> void:
	if _lamp:
		_lamp.layers = 1 << ((LAYER_MUNDO if known else LAYER_LUZ_DESCONHECIDA) - 1)
