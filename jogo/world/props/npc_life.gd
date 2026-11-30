## Vida nas pessoas paradas: quando Aren chega perto, a pessoa vira a cabeça e
## depois o corpo para ele (devagar); quando ele vai embora, volta ao que
## fazia (a direção de antes). De vez em quando muda o peso de perna (um giro
## pequeno), para ninguém ficar uma estátua.
extends Node

@export var reach := 4.5
var _home_yaw := 0.0
var _t := 0.0
var _shift := 0.0

func _ready() -> void:
	var body := get_parent() as Node3D
	if body:
		_home_yaw = body.rotation.y
	_t = randf() * 6.0

func _process(delta: float) -> void:
	var body := get_parent() as CharacterBody3D
	if body == null or body.get("scripted_dir") == null:
		return
	if body.scripted_dir.length() > 0.01:
		return   # está andando (quem anda tem o próprio script)
	for ch in body.get_children():
		var sc: Script = ch.get_script()
		if sc and (sc.resource_path.ends_with("point_walker.gd") or sc.resource_path.ends_with("road_walker.gd")):
			return   # quem vai e volta não vira
	var pl := get_tree().get_first_node_in_group("jogador") as Node3D
	var goal := _home_yaw
	if pl:
		var to := pl.global_position - body.global_position
		to.y = 0.0
		if to.length() < reach and to.length() > 0.3:
			goal = atan2(-to.x, -to.z)
	_t -= delta
	if _t <= 0.0:
		_t = randf_range(4.0, 9.0)
		_shift = randf_range(-0.25, 0.25)
	body.rotation.y = lerp_angle(body.rotation.y, goal + _shift * 0.5, clampf(delta * 2.2, 0.0, 1.0))
