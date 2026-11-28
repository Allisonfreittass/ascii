## Grade levadiça. Bloqueia a passagem (com colisão) até o chefe dono dela ser
## resolvido; então sobe. Na arena de Garran, separa a ponte da margem norte.
extends Node3D

@export var boss_id := ""
@export var width := 4.4
@export var height := 3.0

var _bars: Node3D
var _body: StaticBody3D

func _ready() -> void:
	set_meta("ascii_material", 2)  # pedra/ferro sem halo (metal 8 é da espada)
	_bars = Node3D.new()
	add_child(_bars)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.32, 0.33, 0.36)
	iron.roughness = 0.6
	var n := int(width / 0.35)
	for i in n + 1:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.06, height, 0.06)
		bm.material = iron
		bar.mesh = bm
		bar.position = Vector3(-width * 0.5 + i * width / n, height * 0.5, 0)
		_bars.add_child(bar)
	for y in [0.6, 1.6, 2.6]:
		var cross := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(width, 0.06, 0.06)
		cm.material = iron
		cross.mesh = cm
		cross.position = Vector3(0, y, 0)
		_bars.add_child(cross)
	_body = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(width, height, 0.3)
	cs.shape = bs
	cs.position.y = height * 0.5
	_body.add_child(cs)
	add_child(_body)
	Events.boss_resolved.connect(_on_boss_resolved)

func _on_boss_resolved(id: String, _outcome: String) -> void:
	if id != boss_id:
		return
	_body.process_mode = Node.PROCESS_MODE_DISABLED
	(_body.get_child(0) as CollisionShape3D).disabled = true
	var tw := create_tween()
	tw.tween_property(_bars, "position:y", height - 0.25, 2.5).set_trans(Tween.TRANS_SINE)
