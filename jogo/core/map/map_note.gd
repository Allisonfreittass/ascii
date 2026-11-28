## Anotação do mapa (cartografia.md §2). Anotações antigas nunca são apagadas:
## a nova versão marca a anterior como substituída.
class_name MapNote
extends Resource

@export var texto := ""
## militar | neutro | pessoal | mara (a letra de Mara no mapa antigo)
@export var tom: StringName = &"neutro"
@export var versao := 0
@export var substituida_por := -1

func to_dict() -> Dictionary:
	return {"texto": texto, "tom": String(tom), "versao": versao, "substituida_por": substituida_por}

static func from_dict(d: Dictionary) -> MapNote:
	var n := MapNote.new()
	n.texto = d.get("texto", "")
	n.tom = StringName(d.get("tom", "neutro"))
	n.versao = int(d.get("versao", 0))
	n.substituida_por = int(d.get("substituida_por", -1))
	return n
