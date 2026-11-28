## Cartografia (autoload "Cartography", tecnico/cartografia.md).
## Só existe no mapa o que Aren descobriu ou ouviu. Dois mapas: o antigo (de
## Aren e Mara, ano 2), que não muda, e o atual, desenhado por cima.
## A região carrega a definição (world/.../*_map.gd) com set_region(); o
## estado (conhecimento, anotações) é guardado por região e vai no save.
extends Node

signal changed
## Anotação nova ou reescrita (a HUD avisa).
signal noted(id: StringName, texto: String)

## Tom da anotação por tendência dominante (cartografia.md §5).
const TOM_POR_TENDENCIA := {"imposicao": &"militar", "fuga": &"neutro", "presenca": &"pessoal", "misto": &"neutro"}

var regiao := ""
var cols := 96
var rows := 44
## Retângulo do mundo (x, z, largura, profundidade) coberto pela grade.
var world_rect := Rect2(-40, -37, 80, 74)
var titulo := ""
var antigo_titulo := ""
var entries := {}          # id → MapEntry
var _state := {}           # regiao → {id → estado}
var aberto_uma_vez := false

func _ready() -> void:
	# registro automático: entrar numa área nomeada a torna conhecida (§4)
	Events.place_discovered.connect(func(id, _t): discover(StringName(id)))

func discover(id: StringName) -> void:
	var e: MapEntry = entries.get(id)
	if e == null:
		return
	map_add(id, MapEntry.Nivel.CONHECIDA, &"explorado")
	for r in e.revela:
		map_add(r, MapEntry.Nivel.CONHECIDA, &"explorado")

func set_region(def: Script) -> void:
	if regiao != "":
		_state[regiao] = _snapshot()
	var d: Object = def.new()
	regiao = d.REGIAO
	cols = d.COLS
	rows = d.ROWS
	world_rect = d.WORLD_RECT
	titulo = d.TITULO
	antigo_titulo = d.ANTIGO_TITULO
	entries.clear()
	for e in d.entries():
		entries[e.id] = e
	var st: Dictionary = _state.get(regiao, {})
	for id in st:
		if entries.has(StringName(id)):
			entries[StringName(id)].from_state(st[id])
	changed.emit()

func _snapshot() -> Dictionary:
	var out := {}
	for id in entries:
		out[String(id)] = entries[id].to_state()
	return out

func get_entry(id: StringName) -> MapEntry:
	return entries.get(id)

func level(id: StringName) -> int:
	var e: MapEntry = entries.get(id)
	return e.conhecimento if e else 0

## Registra conhecimento. Nunca rebaixa (o que é conhecido não volta a relatado).
func map_add(id: StringName, nivel := MapEntry.Nivel.CONHECIDA, fonte := &"explorado") -> void:
	var e: MapEntry = entries.get(id)
	if e == null or e.so_antigo:
		return
	if nivel > e.conhecimento:
		e.conhecimento = nivel
		e.fonte = fonte
		changed.emit()

## Reescreve a anotação de um lugar: a atual vira histórico.
func add_note(id: StringName, texto: String, tom: StringName) -> void:
	var e: MapEntry = entries.get(id)
	if e == null:
		return
	var nova := MapNote.new()
	nova.texto = texto
	nova.tom = tom
	nova.versao = e.anotacoes.size()
	var atual := e.nota_atual()
	if atual:
		atual.substituida_por = nova.versao
	e.anotacoes.append(nova)
	if e.conhecimento < MapEntry.Nivel.CONHECIDA and not e.so_antigo:
		e.conhecimento = MapEntry.Nivel.CONHECIDA
	noted.emit(id, texto)
	changed.emit()
	SaveSystem.request_save("mapa")

## Tom atual das anotações: segue o padrão de Aren, o jogador não escolhe.
func tom_atual() -> StringName:
	return TOM_POR_TENDENCIA.get(NarrativeState.tendencia_dominante(), &"neutro")

## Mundo (x, z) → célula da grade.
func to_cell(p: Vector3) -> Vector2i:
	var u := (Vector2(p.x, p.z) - world_rect.position) / world_rect.size
	return Vector2i(clampi(int(u.x * cols), 0, cols - 1), clampi(int(u.y * rows), 0, rows - 1))

## Diferenças entre o mapa antigo e o atual, já descobertas.
func differences() -> Array[String]:
	var out: Array[String] = []
	for id in entries:
		var e: MapEntry = entries[id]
		if e.so_antigo and _seen_place_of(e):
			out.append("%s: não existe mais." % e.antigo_nome)
		elif e.conhecimento >= MapEntry.Nivel.CONHECIDA and not e.no_mapa_antigo and e.antigo_nome == "":
			out.append("%s: não existia antes." % e.nome)
		elif e.conhecimento >= MapEntry.Nivel.CONHECIDA and e.antigo_nome != "" and e.antigo_nome != e.nome:
			out.append("Aqui havia %s. Agora: %s." % [e.antigo_nome, e.nome.to_lower()])
	return out

## Uma entrada só do mapa antigo conta como diferença quando Aren viu o lugar
## (a ruína que a substituiu é conhecida).
func _seen_place_of(e: MapEntry) -> bool:
	for id in entries:
		var o: MapEntry = entries[id]
		if o != e and o.conhecimento >= MapEntry.Nivel.CONHECIDA and o.antigo_nome == e.antigo_nome and o.antigo_nome != "":
			return true
	return false

func to_dict() -> Dictionary:
	if regiao != "":
		_state[regiao] = _snapshot()
	return {"state": _state.duplicate(true), "aberto_uma_vez": aberto_uma_vez}

func from_dict(d: Dictionary) -> void:
	_state = d.get("state", {}).duplicate(true)
	aberto_uma_vez = d.get("aberto_uma_vez", false)
	if regiao != "":
		var st: Dictionary = _state.get(regiao, {})
		for id in st:
			if entries.has(StringName(id)):
				entries[StringName(id)].from_state(st[id])
		changed.emit()

func reset() -> void:
	_state.clear()
	regiao = ""
	entries.clear()
	aberto_uma_vez = false
