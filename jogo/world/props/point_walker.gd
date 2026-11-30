## Faz uma pessoa (aren.gd sem combate) ir e voltar entre dois pontos, sem
## pressa, parando um pouco em cada ponta; para quando alguém fala com ela
## (o nó `knot`). Os operários de Porto Velho carregando madeira.
extends Node

var a := Vector2.ZERO
var b := Vector2.ZERO
var knot := ""
var pause := 3.0
var _to_b := true
var _wait := 0.0

func _physics_process(delta: float) -> void:
	var body := get_parent() as CharacterBody3D
	if body == null:
		return
	if InkBridge.active and InkBridge.current == knot:
		body.scripted_dir = Vector2.ZERO
		return
	if _wait > 0.0:
		_wait -= delta
		body.scripted_dir = Vector2.ZERO
		return
	var here := Vector2(body.global_position.x, body.global_position.z)
	var goal := b if _to_b else a
	if here.distance_to(goal) < 0.6:
		_to_b = not _to_b
		_wait = pause
		body.scripted_dir = Vector2.ZERO
		return
	body.scripted_dir = (goal - here).normalized() * 0.45
