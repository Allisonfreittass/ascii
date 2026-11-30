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
			g.density = 64.0
			g.trample = false
			g.seed = 900 + i
			_pending[i] = [WorkerThreadPool.add_task(_build_strip.bind(g, _rect(i))), g]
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

## Monta a faixa na thread: primeiro a grade de alturas (1 m), depois a grama
## interpola dela (o relevo por lâmina custava segundos e travava a fila).
func _build_strip(g: Node3D, r: Rect2) -> void:
	var nx := int(r.size.x) + 2
	var nz := int(r.size.y) + 2
	var hs := PackedFloat32Array()
	hs.resize(nx * nz)
	for iz in nz:
		for ix in nx:
			hs[iz * nx + ix] = EV.height(r.position.x + ix, r.position.y + iz)
	var x0 := r.position.x
	var z0 := r.position.y
	var camp := EV.camp()
	g.height_fn = func(p: Vector2) -> float:
		if p.y < 46.0 or p.y > EV.SLIDE_Z - 1.0 or p.distance_to(camp) < 4.5:
			return -1.0
		var wob := (EV.Gen._vnoise(p.x * 0.45, p.y * 0.45, 17) - 0.5) * 1.3 + (EV.Gen._vnoise(p.x * 2.3, p.y * 2.3, 19) - 0.5) * 0.4
		var dxr := absf(p.x - EV.road_x(p.y))
		if dxr > 0.3 and dxr < 1.25 + wob:
			return -1.0
		var fx := clampf(p.x - x0, 0.0, nx - 1.001)
		var fz := clampf(p.y - z0, 0.0, nz - 1.001)
		var ix := int(fx)
		var iz := int(fz)
		var h00: float = hs[iz * nx + ix]
		var h10: float = hs[iz * nx + ix + 1]
		var h01: float = hs[(iz + 1) * nx + ix]
		var h11: float = hs[(iz + 1) * nx + ix + 1]
		if maxf(absf(h10 - h00), absf(h01 - h00)) > 0.7 or maxf(absf(h11 - h10), absf(h11 - h01)) > 0.7:
			return -1.0
		var tx := fx - ix
		var tz := fz - iz
		return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)
	g.build()

func _exit_tree() -> void:
	for i in _pending:
		WorkerThreadPool.wait_for_task_completion(_pending[i][0])
		(_pending[i][1] as Node).free()
	_pending.clear()
