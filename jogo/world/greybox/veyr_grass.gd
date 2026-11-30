## A grama da Estrada de Veyr, em faixas de 32 m montadas em segundo plano
## (WorkerThreadPool) quando Aren chega perto e soltas quando ele se afasta.
## Montar a estrada inteira de uma vez daria perto de um milhão de lâminas.
## Sem pisoteio próprio: o mapa de pisoteio é o da grama dos Campos.
extends Node3D

const GrassField := preload("res://world/props/grass_field.gd")
const EV := preload("res://world/greybox/estrada_veyr.gd")

const STRIP := 32.0
const LOAD_R := 70.0
const UNLOAD_R := 110.0

var height_fn: Callable
var _strips := {}        # índice → GrassField (na árvore)
var _pending := {}       # índice → [task id, GrassField]
var target: Node3D

func _rect(i: int) -> Rect2:
	return Rect2(-50.0, 46.0 + i * STRIP, 100.0, STRIP)

func _count() -> int:
	return ceili((EV.SLIDE_Z - 3.0 - 46.0) / STRIP)

func _process(_delta: float) -> void:
	if target == null:
		target = get_tree().get_first_node_in_group("jogador") as Node3D
		if target == null:
			return
	var z := target.global_position.z
	for i in _count():
		var c := _rect(i).get_center().y
		var d := absf(c - z)
		if d < LOAD_R and not _strips.has(i) and not _pending.has(i) and _pending.size() < 3:
			var g := Node3D.new()
			g.set_script(GrassField)
			g.name = "GramaVeyr%d" % i
			g.area = _rect(i)
			g.density = 26.0
			g.trample = false
			g.seed = 900 + i
			g.height_fn = height_fn
			_pending[i] = [WorkerThreadPool.add_task(g.build), g]
		elif d > UNLOAD_R and _strips.has(i):
			_strips[i].queue_free()
			_strips.erase(i)
	for i in _pending.keys():
		var it: Array = _pending[i]
		if WorkerThreadPool.is_task_completed(it[0]):
			WorkerThreadPool.wait_for_task_completion(it[0])
			_pending.erase(i)
			add_child(it[1])
			_strips[i] = it[1]
			break   # um por quadro

func _exit_tree() -> void:
	for i in _pending:
		WorkerThreadPool.wait_for_task_completion(_pending[i][0])
		(_pending[i][1] as Node).free()
	_pending.clear()
