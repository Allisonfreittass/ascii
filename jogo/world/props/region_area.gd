## Região do nível (uma "sala" do grafo em ponte_arken_layout.gd). Na primeira
## entrada de Aren, anuncia o lugar (Events.place_discovered); arenas anunciam
## também a entrada do chefe.
extends Area3D

@export var room_id := ""
@export var title := ""
@export var size := Vector3(10, 4, 10)
## Se não vazio, é a arena deste chefe.
@export var boss_id := ""

var _visited := false

func _ready() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 1 << 1  # só o jogador (camada 2)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position.y = size.y * 0.5
	add_child(cs)
	body_entered.connect(_on_enter)

func _on_enter(body: Node) -> void:
	if not body.is_in_group("jogador"):
		return
	if boss_id != "":
		Events.boss_arena_entered.emit(boss_id)
	if not _visited:
		_visited = true
		Events.place_discovered.emit(room_id, title)
