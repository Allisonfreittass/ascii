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
## Altura do topo do caminho no fim (as pedras ficam um pouco acima da água)
## e no começo (start_y; NAN = igual ao fim). O caminho sobe em rampa.
@export var top_y := -0.15
@export var start_y := NAN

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
	var y0 := top_y if is_nan(start_y) else start_y
	var a3 := Vector3(from.x, y0, from.z)
	var b3 := Vector3(to.x, top_y, to.z)
	# chão do caminho (só colisão) e a trava na margem enquanto não se sabe do vau
	var body := StaticBody3D.new()
	body.name = "Caminho"
	add_child(body)
	_walk = CollisionShape3D.new()
	var ws := BoxShape3D.new()
	ws.size = Vector3(width, 0.4, (b3 - a3).length() + 0.6)
	_walk.shape = ws
	# caixa inclinada de a3 a b3 (o topo é o caminho)
	var basis := Basis.looking_at((b3 - a3).normalized(), Vector3.UP)
	_walk.transform = Transform3D(basis, (a3 + b3) * 0.5 - basis.y * 0.2)
	body.add_child(_walk)
	# sem paredes: fora das pedras é a correnteza do rio que empurra (a cena
	# desliga o empurrão no corredor do vau quando ele está aberto: is_open)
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
		mi.position = Vector3(p.x + (0.22 if i % 2 == 0 else -0.22), lerpf(y0, top_y, t) - 0.9, p.z)
		mi.set_meta("y_open", lerpf(y0, top_y, t) - 0.12)
		mi.set_meta("ascii_material", 2)   # pedra
		add_child(mi)
		_stones.append(mi)
	_apply(_known(), true)

func _known() -> bool:
	return Cartography.level(entry_id) >= MapEntry.Nivel.RELATADA

func _apply(open: bool, instant := false) -> void:
	_open = open
	_walk.disabled = not open
	_block.disabled = true   # nada de parede invisível: fechado, só não há pedras
	for i in _stones.size():
		var s := _stones[i]
		var y: float = (s.get_meta("y_open") as float) if open else (s.get_meta("y_open") as float) - 0.8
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
