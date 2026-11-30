## Faz uma pessoa (aren.gd sem combate) andar pela estrada entre xa e xb, sem
## pressa, parando um pouco em cada ponta; para quando alguém fala com ela.
## `lag` atrasa quem anda junto (o segundo viajante vem atrás).
extends Node

const Gen := preload("res://world/stream/terrain_gen.gd")

var xa := 170.0
var xb := 198.0
var lag := 0.0
var side := 0.6         # distância do meio da estrada (z)
var _dir := 1.0
var _pause := 0.0

func _physics_process(delta: float) -> void:
	var body := get_parent() as CharacterBody3D
	if body == null:
		return
	if InkBridge.active and InkBridge.current == "cap2_viajantes":
		body.scripted_dir = Vector2.ZERO
		return
	if _pause > 0.0:
		_pause -= delta
		body.scripted_dir = Vector2.ZERO
		return
	var x := body.global_position.x
	var goal := (xb if _dir > 0.0 else xa) + lag * _dir
	if (_dir > 0.0 and x >= goal) or (_dir < 0.0 and x <= goal):
		_dir = -_dir
		_pause = 3.5
		return
	var ahead := x + _dir * 2.0
	var tgt := Vector2(ahead, Gen.road_z(ahead) + side)
	var d := (tgt - Vector2(x, body.global_position.z)).normalized()
	body.scripted_dir = d * 0.45
