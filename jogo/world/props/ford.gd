## Vau: as pedras da ponte caída, da margem até a ilhota (roteiro, Cap. 1:
## "As pedras da ponte caída ainda seguram um homem").
## Cartografia §4: passagens só abrem depois de existir no mapa. Antes disso
## as pedras estão abaixo da linha d'água (não há caminho visível nem parede
## invisível na frente de algo que se vê); quando o vau é relatado, elas
## aparecem e dá para atravessar andando. Chegar à ilhota o torna conhecido.
extends Node3D

const LowPoly := preload("res://world/props/lowpoly.gd")

@export var entry_id: StringName = &"vau_moinho"
## Começo (na margem) e fim (na ilhota), em coordenadas do mundo; y ignorado.
@export var from := Vector3.ZERO
@export var to := Vector3.ZERO
@export var width := 1.4
## Altura do topo do caminho (as pedras ficam um pouco acima da água).
@export var top_y := -0.15

var _stones: Array[MeshInstance3D] = []
var _walk: CollisionShape3D
var _block: CollisionShape3D
var _open := false
var _player: Node3D

func _ready() -> void:
	var dir := to - from
	dir.y = 0.0
	var length := dir.length()
	var yaw := atan2(dir.x, dir.z)
	var mid := (from + to) * 0.5
	# chão do caminho (só colisão) e a trava na margem enquanto não se sabe do vau
	var body := StaticBody3D.new()
	body.name = "Caminho"
	add_child(body)
	_walk = CollisionShape3D.new()
	var ws := BoxShape3D.new()
	ws.size = Vector3(width, 0.4, length + 0.6)
	_walk.shape = ws
	_walk.position = Vector3(mid.x, top_y - 0.2, mid.z)
	_walk.rotation.y = yaw
	body.add_child(_walk)
	# paredes dos lados: a correnteza (não se sai do vau para o rio)
	for sx in [-1.0, 1.0]:
		var side := CollisionShape3D.new()
		var ss := BoxShape3D.new()
		ss.size = Vector3(0.2, 3.0, length)
		side.shape = ss
		side.position = Vector3(mid.x, 1.0, mid.z) + Vector3(cos(yaw), 0, -sin(yaw)) * sx * (width * 0.5 + 0.1)
		side.rotation.y = yaw
		body.add_child(side)
	_block = CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(width + 0.2, 3.0, 0.3)
	_block.shape = bs
	_block.position = Vector3(from.x, 1.5, from.z)
	_block.rotation.y = yaw
	body.add_child(_block)
	# pedras: lajes da ponte caída, tortas, em zigue-zague
	var n := maxi(3, int(length / 0.75))
	for i in n:
		var t := (i + 0.5) / n
		var p := from.lerp(to, t)
		var mi := MeshInstance3D.new()
		mi.mesh = LowPoly.rock(0.42, Color(0.36, 0.36, 0.38), 900 + i, 0.15)
		mi.scale = Vector3(1.2, 0.55, 0.9)
		mi.rotation.y = yaw + (0.4 if i % 2 == 0 else -0.3)
		mi.position = Vector3(p.x + (0.22 if i % 2 == 0 else -0.22), top_y - 0.9, p.z)
		mi.set_meta("ascii_material", 2)   # pedra
		add_child(mi)
		_stones.append(mi)
	_apply(_known(), true)

func _known() -> bool:
	return Cartography.level(entry_id) >= MapEntry.Nivel.RELATADA

func _apply(open: bool, instant := false) -> void:
	_open = open
	_walk.disabled = not open
	_block.disabled = open
	for i in _stones.size():
		var s := _stones[i]
		var y := top_y - 0.12 if open else top_y - 0.9
		if instant:
			s.position.y = y
		else:
			var tw := create_tween()
			tw.tween_interval(i * 0.12)
			tw.tween_property(s, "position:y", y, 0.8).set_trans(Tween.TRANS_SINE)

func is_open() -> bool:
	return _open

func _process(_delta: float) -> void:
	var known := _known()
	if known != _open:
		_apply(known)
	if not _open:
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("jogador")
		if _player == null:
			return
	# atravessou: o vau passa de relatado a conhecido
	if Cartography.level(entry_id) < MapEntry.Nivel.CONHECIDA:
		var pp := _player.global_position
		if Vector2(pp.x - to.x, pp.z - to.z).length() < 1.2:
			Cartography.map_add(entry_id, MapEntry.Nivel.CONHECIDA, &"explorado")
