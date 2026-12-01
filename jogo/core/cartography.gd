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
## Onde Aren andou, por região (uma célula da grade por byte): o mapa pintado
## revela o caminho, não só os lugares nomeados (cartografia.md §11).
var _vistos := {}          # regiao → PackedByteArray (cols * rows)
const VISTO_R := 9.0       # metros revelados em volta de Aren
var _visto_t := 0.0

func _ready() -> void:
	# registro automático: entrar numa área nomeada a torna conhecida (§4)
	Events.place_discovered.connect(func(id, _t): discover(StringName(id)))

func _process(delta: float) -> void:
	_visto_t -= delta
	if _visto_t > 0.0 or regiao == "":
		return
	_visto_t = 0.3
	var pl := get_tree().get_first_node_in_group("jogador") as Node3D
	if pl == null:
		return
	visit(Vector2(pl.global_position.x, pl.global_position.z))

## Marca como percorrido o que fica em volta de (x, z).
func visit(p: Vector2) -> void:
	if not world_rect.grow(VISTO_R).has_point(p):
		return
	var v: PackedByteArray = _vistos.get(regiao, PackedByteArray())
	if v.size() != cols * rows:
		v.resize(cols * rows)
	var cs := world_rect.size / Vector2(cols, rows)
	var a := ((p - Vector2.ONE * VISTO_R - world_rect.position) / cs).floor()
	var b := ((p + Vector2.ONE * VISTO_R - world_rect.position) / cs).floor()
	for y in range(maxi(0, int(a.y)), mini(rows - 1, int(b.y)) + 1):
		for x in range(maxi(0, int(a.x)), mini(cols - 1, int(b.x)) + 1):
			var c := world_rect.position + (Vector2(x, y) + Vector2(0.5, 0.5)) * cs
			if c.distance_to(p) <= VISTO_R:
				v[y * cols + x] = 1
	_vistos[regiao] = v

## Células percorridas da região atual (vazio se nenhuma).
func vistos() -> PackedByteArray:
	var v: PackedByteArray = _vistos.get(regiao, PackedByteArray())
	return v if v.size() == cols * rows else PackedByteArray()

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
	var vs := {}
	for k in _vistos:
		vs[k] = Marshalls.raw_to_base64(_vistos[k])
	return {"state": _state.duplicate(true), "aberto_uma_vez": aberto_uma_vez, "vistos": vs}

func from_dict(d: Dictionary) -> void:
	_state = d.get("state", {}).duplicate(true)
	aberto_uma_vez = d.get("aberto_uma_vez", false)
	_vistos.clear()
	var vs: Dictionary = d.get("vistos", {})
	for k in vs:
		_vistos[k] = Marshalls.base64_to_raw(vs[k])
	if regiao != "":
		var st: Dictionary = _state.get(regiao, {})
		for id in st:
			if entries.has(StringName(id)):
				entries[StringName(id)].from_state(st[id])
		changed.emit()

func reset() -> void:
	_state.clear()
	_vistos.clear()
	regiao = ""
	entries.clear()
	aberto_uma_vez = false
