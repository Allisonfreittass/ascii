## Vau: travessia que só existe para Aren depois de estar no mapa
## (cartografia.md §4: "atalhos e passagens só abrem depois de existir no mapa
## como relatada ou conhecida"). E atravessa pelas pedras até o outro ponto.
extends Node3D

@export var entry_id: StringName = &"vau_moinho"
@export var to: Vector3
@export var prompt := "atravessar o vau"
@export var reach := 1.6

var _player: Node3D
var _in_range := false
var _busy := false

func _process(_delta: float) -> void:
	if _busy or InkBridge.active:
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("jogador")
		if _player == null:
			return
	var known := Cartography.level(entry_id) >= MapEntry.Nivel.RELATADA
	var near := known and _player.global_position.distance_to(global_position) < reach + 0.6
	if near != _in_range:
		_in_range = near
		Events.interaction_prompt.emit(self, prompt if near else "")
	if near and not _player.get("scripted") and Input.is_action_just_pressed("interagir"):
		cross()

func cross() -> void:
	_busy = true
	_in_range = false
	Events.interaction_prompt.emit(self, "")
	Cartography.map_add(entry_id, MapEntry.Nivel.CONHECIDA, &"explorado")
	_player.set_cutscene(true)
	var from := _player.global_position
	var dest := Vector3(to.x, from.y, to.z)
	var dir := dest - from
	_player.rotation.y = atan2(-dir.x, -dir.z)
	var tw := create_tween()
	# pula de pedra em pedra: quatro saltos curtos
	for i in 4:
		var a := from.lerp(dest, float(i + 1) / 4.0)
		tw.tween_property(_player, "global_position", a + Vector3(0, 0.25, 0), 0.22).set_trans(Tween.TRANS_SINE)
		tw.tween_property(_player, "global_position", a, 0.16)
	await tw.finished
	_player.set_cutscene(false)
	_busy = false
