## Estado narrativo mínimo (autoload "NarrativeState"). O sistema completo
## (tendências, log de escolhas, Ink) é do M3; por ora só guarda flags.
extends Node

const ItemDB := preload("res://core/item_db.gd")

var flags := {}

func set_flag(key: String, value: Variant) -> void:
	flags[key] = value

func get_flag(key: String, default: Variant = null) -> Variant:
	return flags.get(key, default)

## Registros (aba do inventário): o que aconteceu, em ordem.
var registros: Array[Dictionary] = []
var derrotados := 0

func _ready() -> void:
	Events.place_discovered.connect(func(_id, title): if title != "": _log("lugar", "Chegou a %s." % title))
	Events.actor_died.connect(_on_died)
	Events.boss_resolved.connect(func(id, outcome): _log("chefe", "Garran: %s." % ("morreu pela espada" if outcome == "morreu" else ("sucumbiu aos ferimentos" if outcome == "sucumbiu" else outcome))) if id == "garran" else null)
	Inventory.item_added.connect(func(id, n): _log("item", "Encontrou: %s." % ItemDB.get_item(id).get("nome", id)))

func _on_died(actor: Node) -> void:
	if actor.is_in_group("jogador"):
		_log("morte", "Aren caiu e voltou ao fogo.")
	elif actor.name != "Garran":
		derrotados += 1
		_log("combate", "Derrubou um desertor (%d)." % derrotados)

func _log(tipo: String, texto: String) -> void:
	var sky := get_tree().get_first_node_in_group("tempo")
	var quando: String = ("dia %d, %s" % [sky.day, sky.clock_text()]) if sky else ""
	registros.append({"tipo": tipo, "texto": texto, "quando": quando})
