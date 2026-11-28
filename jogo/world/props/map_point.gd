## Ponto de interesse onde Aren pode registrar no mapa (cartografia.md §4).
## E abre a escolha de anotação (nó do Ink, com opções no tom atual).
## Registrar leva alguns segundos parado; com inimigo em combate, não dá.
extends Node3D

@export var entry_id: StringName
@export var knot := ""
@export var reach := 1.6
@export var tempo := 1.6

var done := false
var _player: Node3D
var _in_range := false

func _process(_delta: float) -> void:
	if done or InkBridge.active:
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("jogador")
		if _player == null:
			return
	var near := _player.global_position.distance_to(global_position) < reach + 0.6
	if near != _in_range:
		_in_range = near
		Events.interaction_prompt.emit(self, "registrar no mapa" if near else "")
	if near and not _player.get("scripted") and Input.is_action_just_pressed("interagir"):
		register()

func register() -> void:
	if done:
		return
	if Telemetry.in_combat:
		Events.subtitle.emit("", "Não dá para desenhar com alguém tentando matar você.", 2.0)
		return
	_in_range = false
	Events.interaction_prompt.emit(self, "")
	_player.set_cutscene(true, &"curar")  # agachado, desenhando
	await get_tree().create_timer(tempo).timeout
	_player.set_cutscene(false)
	done = true
	InkBridge.run(knot)
