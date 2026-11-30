## Névoa e nuvens (world/props/mist.gdshader).
##   clouds(): uma camada de nuvens alta, que segue Aren e só aparece no
##             reflexo da água (camada LAYER_SO_REFLEXO);
##   bank():   um banco de névoa baixa sobre a água, parado no lugar.
extends Node3D

const SHADER := preload("res://world/props/mist.gdshader")

var follow: Node3D
var _plane: MeshInstance3D

## Nuvens que a água reflete (as nuvens em si não aparecem no céu: a câmera
## olha para baixo; elas só existem no espelho).
static func clouds(parent: Node, target: Node3D, height := 30.0) -> Node3D:
	var n := Node3D.new()
	n.set_script(load("res://world/props/mist.gd"))
	n.name = "NuvensDoReflexo"
	n.follow = target
	parent.add_child(n)
	n._make(Vector2(160, 160), height, Color(0.62, 0.68, 0.78), 0.8, 0.03, Vector2(0.012, 0.004), 0.56, 0.16, AsciiView.LAYER_SO_REFLEXO)
	return n

## Névoa baixa sobre a água (rect em x/z, altura do plano).
static func bank(parent: Node, rect: Rect2, y: float, density := 0.35) -> Node3D:
	var n := Node3D.new()
	n.set_script(load("res://world/props/mist.gd"))
	n.name = "Nevoa"
	parent.add_child(n)
	n.position = Vector3(rect.get_center().x, y, rect.get_center().y)
	n._make(rect.size, 0.0, Color(0.8, 0.84, 0.9), density, 0.11, Vector2(0.05, 0.012), 0.5, 0.26, 1)
	return n

func _make(size: Vector2, h: float, col: Color, dens: float, sc: float, spd: Vector2, thr: float, soft: float, layer: int) -> void:
	_plane = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	_plane.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("color", col)
	m.set_shader_parameter("density", dens)
	m.set_shader_parameter("scale", sc)
	m.set_shader_parameter("speed", spd)
	m.set_shader_parameter("threshold", thr)
	m.set_shader_parameter("softness", soft)
	_plane.material_override = m
	_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_plane.position.y = h
	_plane.layers = 1 << (layer - 1)
	_plane.set_meta("ascii_material", 1)    # névoa
	_plane.set_meta("ascii_no_twin", true)
	add_child(_plane)

func _process(_delta: float) -> void:
	if follow and is_instance_valid(follow):
		global_position = Vector3(follow.global_position.x, 0.0, follow.global_position.z)
