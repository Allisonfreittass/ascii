## Variante de mundo (tecnico/arquitetura.md §5). Mostra os filhos quando a
## condição (expressão sobre flags) é verdadeira; esconde, e tira a colisão,
## quando é falsa. Reavalia ao entrar na cena e quando qualquer flag muda.
## Na condição, cada flag "cap1.estandarte" vira a variável "cap1_estandarte".
## Ex.: 'cap1_estandarte == "enterrado"', 'cap1_soldado == "ignorou" and cap1_garran_fim != null'.
class_name WorldVariant
extends Node3D

@export var condition := "false"

func _ready() -> void:
	add_to_group("variante_mundo")
	Events.flag_changed.connect(func(_k, _v): evaluate())
	evaluate.call_deferred()

func evaluate() -> void:
	var on := WorldVariant.test(condition)
	if visible == on:
		return
	visible = on
	for b in find_children("*", "CollisionObject3D", true, false):
		(b as CollisionObject3D).process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
		for cs in b.find_children("*", "CollisionShape3D", true, false):
			(cs as CollisionShape3D).disabled = not on

static func test(cond: String) -> bool:
	var names: PackedStringArray = []
	var values: Array = []
	for k in NarrativeState.flags:
		names.append(String(k).replace(".", "_"))
		values.append(NarrativeState.flags[k])
	# flags ausentes nas expressões valem null
	var rx := RegEx.create_from_string("[a-z][a-z0-9]*_[a-z0-9_]+")
	for m in rx.search_all(cond):
		var n := m.get_string()
		if not names.has(n):
			names.append(n)
			values.append(null)
	var ex := Expression.new()
	if ex.parse(cond, names) != OK:
		push_warning("WorldVariant: condição inválida: %s" % cond)
		return false
	var r: Variant = ex.execute(values, null, false)
	return r == true
