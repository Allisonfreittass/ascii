## Lugar no mapa (cartografia.md §2).
class_name MapEntry
extends Resource

enum Nivel { DESCONHECIDA, RELATADA, CONHECIDA }

@export var id: StringName
@export var nome := ""
## estrada, ruina, abrigo, passagem, ponto, combate, agua, povoado, ponte, muralha, mata
@export var tipo: StringName = &"ponto"
## Células da grade do mapa (coluna, linha).
@export var celulas := PackedVector2Array()
## Onde o nome é escrito.
@export var rotulo := Vector2(-1, -1)
@export var conhecimento := 0
@export var fonte: StringName = &""
## Existia no mapa de Aren e Mara? Com "so_antigo", não existe mais.
@export var no_mapa_antigo := false
@export var so_antigo := false
## Como era no mapa antigo (tipo e nome podem ser outros: o povoado virou mata).
@export var antigo_tipo: StringName = &""
@export var antigo_nome := ""
@export var antigo_celulas := PackedVector2Array()
@export var anotacoes: Array[MapNote] = []
## Outras entradas que passam a conhecidas junto com esta (a lagoa revela o píer).
@export var revela: Array[StringName] = []

func nota_atual() -> MapNote:
	for i in range(anotacoes.size() - 1, -1, -1):
		if anotacoes[i].substituida_por < 0:
			return anotacoes[i]
	return null

func to_state() -> Dictionary:
	return {"conhecimento": conhecimento, "fonte": String(fonte), "anotacoes": anotacoes.map(func(n): return n.to_dict())}

func from_state(d: Dictionary) -> void:
	conhecimento = int(d.get("conhecimento", 0))
	fonte = StringName(d.get("fonte", ""))
	anotacoes.clear()
	for n in d.get("anotacoes", []):
		anotacoes.append(MapNote.from_dict(n))
