## Algo com que Aren pode interagir: um NPC ou um objeto de cena. E abre a
## conversa (nó do Ink). Com `auto`, a conversa começa sozinha quando Aren chega
## perto (uma vez).
extends Node3D

@export var knot := ""
@export var prompt := "examinar"
@export var reach := 1.8
@export var auto := false
## Some depois da primeira conversa (só para auto).
@export var once := true

var enabled := true
var _player: Node3D
var _in_range := false
var _done := false

func _ready() -> void:
	add_to_group("interativo")

func _process(_delta: float) -> void:
	if not enabled or InkBridge.active:
		if _in_range:
			_in_range = false
			Events.interaction_prompt.emit(self, "")
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("jogador")
		if _player == null:
			return
	var d := _player.global_position.distance_to(global_position)
	var near := d < reach + 0.6
	if auto:
		if near and not (_done and once):
			_done = true
			InkBridge.run(knot)
		return
	if near != _in_range:
		_in_range = near
		Events.interaction_prompt.emit(self, prompt if near else "")
	if near and not _player.get("scripted") and Input.is_action_just_pressed("interagir"):
		interact()

func interact() -> void:
	_in_range = false
	Events.interaction_prompt.emit(self, "")
	InkBridge.run(knot)
