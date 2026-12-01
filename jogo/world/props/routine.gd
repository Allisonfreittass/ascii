## Rotina pela hora do dia (pedido do usuário: "rotina por hora do dia").
## Filho de uma pessoa do mundo (aren.gd sem combate). Fora do horário dela, a
## pessoa larga o que faz, anda até a porta de casa e some lá dentro; na hora
## de sair, aparece na porta e volta para o trabalho (o andar de ida e volta,
## point_walker.gd, só retoma quando ela chega).
## Só para gente comum da vida do mundo: quem a história precisa (Mara, Edran,
## Seris, as quatro pessoas de Salmar) não tem rotina e está sempre lá.
extends Node

var casa := Vector2.ZERO       # porta de casa (onde some)
var trabalho := Vector2.ZERO   # onde ela fica de dia
var sai := 6.5                 # hora em que sai de casa
var volta := 20.0              # hora em que volta para casa
var knot := ""

var estado := "fora"           # fora, indo, casa, voltando
var _layer := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("rotina")
	# nasceu (o chunk montou) fora do horário: já está em casa
	if _fora_do_horario():
		_esconder.call_deferred(true)

static func hour_now(tree: SceneTree) -> float:
	var sky := tree.get_first_node_in_group("tempo")
	return float(sky.hour) if sky else 12.0

func _fora_do_horario() -> bool:
	var h := fposmod(hour_now(get_tree()), 24.0)
	if sai < volta:
		return h < sai or h >= volta
	return h < sai and h >= volta   # turno que vira a noite

func _body() -> CharacterBody3D:
	return get_parent() as CharacterBody3D

func _walker() -> Node:
	for c in _body().get_children():
		if c.get_script() and String(c.get_script().resource_path).ends_with("point_walker.gd"):
			return c
	return null

func _physics_process(_delta: float) -> void:
	var b := _body()
	if b == null:
		return
	if InkBridge.active and InkBridge.current == knot and knot != "":
		b.scripted_dir = Vector2.ZERO
		return
	var noite := _fora_do_horario()
	var here := Vector2(b.global_position.x, b.global_position.z)
	match estado:
		"fora":
			if noite:
				estado = "indo"
				var w := _walker()
				if w:
					w.set_physics_process(false)
		"indo":
			if not noite:
				_chegou_no_trabalho()
			elif here.distance_to(casa) < 0.8:
				b.scripted_dir = Vector2.ZERO
				_esconder(false)
			else:
				b.scripted_dir = (casa - here).normalized() * 0.45
		"casa":
			if not noite:
				_mostrar()
		"voltando":
			if noite:
				estado = "indo"
			elif here.distance_to(trabalho) < 0.8:
				_chegou_no_trabalho()
			else:
				b.scripted_dir = (trabalho - here).normalized() * 0.45

func _esconder(teleport: bool) -> void:
	var b := _body()
	if teleport:
		b.global_position = Vector3(casa.x, b.global_position.y, casa.y)
	b.scripted_dir = Vector2.ZERO
	b.visible = false
	_layer = b.collision_layer if b.collision_layer != 0 else _layer
	b.collision_layer = 0
	b.process_mode = Node.PROCESS_MODE_DISABLED
	var talk := b.get_node_or_null("Falar")
	if talk:
		talk.enabled = false
	var w := _walker()
	if w:
		w.set_physics_process(false)
	estado = "casa"

func _mostrar() -> void:
	var b := _body()
	b.process_mode = Node.PROCESS_MODE_INHERIT
	b.visible = true
	if _layer != 0:
		b.collision_layer = _layer
	var talk := b.get_node_or_null("Falar")
	if talk:
		talk.enabled = true
	estado = "voltando"

func _chegou_no_trabalho() -> void:
	var b := _body()
	b.scripted_dir = Vector2.ZERO
	var w := _walker()
	if w:
		w.set_physics_process(true)
	estado = "fora"
