## Inventário de Aren (autoload "Inventory"). Guarda os itens na ordem em que
## foram obtidos e soma os bônus das melhorias. O save (M3) serializa `items`.
extends Node

const ItemDB := preload("res://core/item_db.gd")

signal item_added(id: String, count: int)
signal changed

## id -> quantidade
var items := {}
## ordem de aquisição (a HUD mostra nessa ordem)
var order: Array[String] = []

func _ready() -> void:
	pass  # o que Aren carrega depende de onde o jogo começa (prólogo, cap. 1 ou save)

## Esvazia (novo jogo).
func clear() -> void:
	items.clear()
	order.clear()
	changed.emit()

func to_dict() -> Dictionary:
	return {"items": items.duplicate(), "order": order.duplicate()}

func from_dict(d: Dictionary) -> void:
	items = d.get("items", {}).duplicate()
	for k in items:
		items[k] = int(items[k])
	order.assign(d.get("order", []))
	changed.emit()

func add(id: String, count := 1, silent := false) -> void:
	if ItemDB.get_item(id).is_empty():
		push_warning("item desconhecido: %s" % id)
		return
	if not items.has(id):
		order.append(id)
	items[id] = int(items.get(id, 0)) + count
	if not silent:
		item_added.emit(id, count)
	changed.emit()

func has(id: String) -> bool:
	return int(items.get(id, 0)) > 0

## Soma de um bônus (ex.: "estamina", "dano") de todas as melhorias.
func bonus(stat: String) -> float:
	var total := 0.0
	for id in items:
		var b: Dictionary = ItemDB.get_item(id).get("bonus", {})
		total += float(b.get(stat, 0.0)) * int(items[id])
	return total

## Gasta um item consumível. Devolve false se não tinha.
func consume(id: String, count := 1) -> bool:
	if int(items.get(id, 0)) < count:
		return false
	items[id] = int(items[id]) - count
	changed.emit()
	return true

## Reabastece um consumível até a capacidade (descanso no abrigo). Só se o
## jogador já o encontrou alguma vez.
func refill(id: String, capacity: int) -> void:
	if items.has(id) and int(items[id]) < capacity:
		items[id] = capacity
		changed.emit()
