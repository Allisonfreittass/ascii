## Ponte entre o Ink e o jogo (autoload "InkBridge", estado-narrativo.md §7).
## - Carrega todos os .ink de narrative/ink/ numa história só.
## - Variáveis do Ink espelham flags: "prologo_promessa" ↔ "prologo.promessa"
##   (o primeiro "_" vira "."); sincroniza nos dois sentidos.
## - Escolhas com tags "tend:x=n" viram NarrativeState.record_choice.
## - Tags nas linhas: "fala:NOME" (locutor), "item:id" (dá um item),
##   "cena:id" (Events.story_event, para a cena tratar).
## - Funções EXTERNAL do Ink são métodos deste nó (tendencia_dominante...).
## Quem mostra a conversa é a caixa de diálogo (ui/dialogue/dialogue_box.gd),
## que chama next() e choose().
extends Node

const INK_DIR := "res://narrative/ink/"

var story: InkStory
var current := ""
var active := false

func _ready() -> void:
	reset()

## Recarrega a história do zero (novo jogo).
func reset() -> void:
	active = false
	current = ""
	story = InkStory.new()
	story.host = self
	var files: Array = []
	for f in DirAccess.get_files_at(INK_DIR):
		if f.ends_with(".ink"):
			files.append(INK_DIR + f)
	files.sort()
	story.load_files(files)
	for e in story.errors():
		push_error("Ink: " + e)
	story.variable_changed.connect(_on_var_changed)

static func var_to_flag(v: String) -> String:
	var i := v.find("_")
	return v if i < 0 else v.substr(0, i) + "." + v.substr(i + 1)

## Copia flags → variáveis antes de uma conversa.
func pull_flags() -> void:
	for v in story.variables:
		var f := var_to_flag(v)
		if NarrativeState.flags.has(f):
			story.variables[v] = NarrativeState.flags[f]

func _on_var_changed(name: String, value: Variant) -> void:
	NarrativeState.set_flag(var_to_flag(name), value)

## Começa uma conversa. Devolve false se o nó não existe ou já há conversa.
func run(knot: String) -> bool:
	if active or not story.has_knot(knot):
		return false
	pull_flags()
	current = knot
	active = true
	story.start(knot)
	Events.dialogue_started.emit(knot)
	return true

## Próximo resultado (linha, opções ou fim). Aplica as tags de efeito.
func next() -> Dictionary:
	var r := story.next()
	if r.type == "line":
		r.speaker = ""
		for t in r.tags:
			if t.begins_with("fala:"):
				r.speaker = t.substr(5)
			elif t.begins_with("item:"):
				Inventory.add(t.substr(5))
			elif t.begins_with("cena:"):
				Events.story_event.emit("cena", t.substr(5))
			elif t.begins_with("ponto:"):
				Events.story_event.emit("ponto", t.substr(6))
			elif t.begins_with("efeito:"):
				Events.story_event.emit("efeito", t.substr(7))
		if r.text == "" and r.speaker == "":
			return next()  # linha só de efeito
	elif r.type == "end":
		_finish()
	return r

func choose(index: int) -> void:
	var c := story.choose(index)
	if c.is_empty():
		return
	var pesos := {}
	for t in c.tags:
		if t.begins_with("tend:"):
			var kv: PackedStringArray = t.substr(5).split("=")
			pesos[kv[0]] = int(kv[1]) if kv.size() > 1 else 1
	if not pesos.is_empty():
		NarrativeState.record_choice(c.id, pesos, c.text)
		SaveSystem.request_save("escolha")

func _finish() -> void:
	if not active:
		return
	active = false
	var k := current
	current = ""
	Events.dialogue_ended.emit(k)

# ---------------------------------------------------------------- funções EXTERNAL
func tendencia_dominante() -> String:
	return NarrativeState.tendencia_dominante()

func map_add(id: String, nivel := 2, fonte := "explorado") -> void:
	Cartography.map_add(StringName(id), nivel, StringName(fonte))

func map_note(id: String, texto: String, tom: String) -> void:
	Cartography.add_note(StringName(id), texto, StringName(tom))

func tom_atual() -> String:
	return String(Cartography.tom_atual())

func luz_conhecida(id: String) -> void:
	Events.light_owner_known.emit(id)

func tem_item(id: String) -> bool:
	return Inventory.has(id)

func usar_item(id: String) -> void:
	Inventory.consume(id)

# ---------------------------------------------------------------- save
func to_dict() -> Dictionary:
	return story.state_to_dict()

func from_dict(d: Dictionary) -> void:
	story.state_from_dict(d)
