## Ponto de descanso (a fogueira do abrigo): E descansa. Cura Aren, reabastece
## as bandagens (combate.md: a cura só reabastece em abrigos) e reinicia os
## inimigos e o chefe ainda não resolvido. Também é onde Aren volta ao morrer.
extends Node3D

@export var reach := 1.9
@export var capacidade_bandagens := 3

var _player: Node3D
var _in_range := false

func _ready() -> void:
	add_to_group("descanso")

func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("jogador")
		if _player == null:
			return
	var near: bool = _player.global_position.distance_to(global_position) < reach + 0.9 and not _player.is_busy()
	if near != _in_range:
		_in_range = near
		Events.interaction_prompt.emit(self, "descansar" if near else "")
	if near and not _player.get("scripted") and Input.is_action_just_pressed("interagir"):
		rest()

func respawn_point() -> Vector3:
	return global_position + Vector3(1.3, 1.2, 1.2)

func rest(revive_player := false) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("jogador")
	if revive_player:
		_player.revive(respawn_point())
	else:
		_player.rig.combatant.reset()
		_player.apply_attributes()
	Inventory.refill("bandagens", capacidade_bandagens)
	get_tree().call_group("cerebro_inimigo", "reset")
	Events.subtitle.emit("", "Aren descansa junto ao fogo.", 2.0)
	SaveSystem.request_save("descanso")
	NarrativeState.set_flag("descanso.ultimo", str(name))
	# pontos ganhos no caminho: aplicados aqui, num lugar seguro
	if not revive_player and Atributos.pontos > 0 and get_tree().get_first_node_in_group("painel_atributos") == null:
		var panel := CanvasLayer.new()
		panel.set_script(load("res://ui/hud/attributes_panel.gd"))
		get_tree().current_scene.add_child(panel)
