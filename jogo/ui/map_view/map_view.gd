## Tela do mapa (M), tecnico/cartografia.md §1 e §3.
## Uma grade de caracteres, como papel quadriculado. O mapa antigo (de Aren e
## Mara) aparece por baixo, em traço apagado cor de sépia; o atual por cima,
## em traço firme. Níveis:
##   desconhecida → papel vazio (nada de névoa nem "?": o vazio é honesto);
##   relatada     → pontilhado ". . ." e nome entre colchetes com a fonte;
##   conhecida    → traço contínuo com o glifo do tipo.
## À direita: legenda, diferenças entre os dois mapas e as anotações do lugar
## escolhido (↑↓), com o histórico riscado.
## Na primeira vez no capítulo 1, roda a cena "o mapa incompleto" antes.
## Abre pausando o jogo, como o inventário.
extends CanvasLayer

const GLIFO := {&"estrada": "=", &"ruina": "#", &"abrigo": "^", &"agua": "~", &"combate": "x", &"passagem": ":",
	&"povoado": "n", &"ponte": "H", &"muralha": "+", &"mata": "t", &"campo": ",", &"ponto": "*"}
const COR := {&"estrada": Color(0.92, 0.85, 0.68), &"ruina": Color(0.8, 0.74, 0.66), &"abrigo": Color(1.0, 0.68, 0.38),
	&"agua": Color(0.52, 0.76, 0.98), &"combate": Color(0.95, 0.5, 0.45), &"passagem": Color(0.9, 0.85, 0.6),
	&"povoado": Color(0.9, 0.8, 0.6), &"ponte": Color(0.88, 0.88, 0.9), &"muralha": Color(0.7, 0.72, 0.78),
	&"mata": Color(0.5, 0.82, 0.58), &"campo": Color(0.42, 0.6, 0.42), &"ponto": Color(0.95, 0.9, 0.7)}
const SEPIA := Color(0.5, 0.4, 0.29)
const PAPEL := Color(0.04, 0.035, 0.03, 0.97)
const LINHA := Color(0.78, 0.8, 0.84, 0.55)
const TEXTO := Color(0.86, 0.88, 0.92)
const FRACO := Color(0.55, 0.58, 0.64)
const NOME_FONTE := {"npc:soldado": "disse o soldado"}

var mono: SystemFont
var _panel: PanelContainer
var _grid: RichTextLabel
var _side: RichTextLabel
var _title: Label
var _sel := 0
var _pending_open := false

func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	mono = SystemFont.new()
	mono.font_names = PackedStringArray(["Menlo", "SF Mono", "DejaVu Sans Mono", "Consolas", "monospace"])
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PAPEL
	sb.border_color = LINHA
	sb.set_border_width_all(1)
	sb.set_content_margin_all(16)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.visible = false
	root.add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)
	_title = _label("", 12, TEXTO)
	v.add_child(_title)
	var sep := ColorRect.new()
	sep.color = LINHA
	sep.custom_minimum_size = Vector2(0, 1)
	v.add_child(sep)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	v.add_child(h)
	_grid = _rich(13)
	_grid.custom_minimum_size = Vector2(830, 720)
	h.add_child(_grid)
	_side = _rich(12)
	_side.custom_minimum_size = Vector2(440, 740)
	h.add_child(_side)
	v.add_child(_label("↑↓ — lugar  ·  M / Tab / Esc — fechar", 11, FRACO))
	Cartography.changed.connect(func(): if _panel.visible: _draw())
	Events.dialogue_ended.connect(_on_dialogue_ended)

func _label(t: String, size: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", mono)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	return l

func _rich(size: int) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = false
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_OFF
	r.add_theme_font_override("normal_font", mono)
	r.add_theme_font_override("mono_font", mono)
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_constant_override("line_separation", 0)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

static func _spaced(t: String) -> String:
	return " ".join(t.to_upper().split(""))

func is_open() -> bool:
	return _panel.visible

func toggle() -> void:
	if _panel.visible:
		close()
		return
	if InkBridge.active:
		return
	# primeira vez no capítulo 1: "Não era assim." (roteiro, Cap. 1, Cena 4)
	if not Cartography.aberto_uma_vez and Cartography.regiao == "ponte_arken" and InkBridge.story.has_knot("cap1_mapa_incompleto"):
		Cartography.aberto_uma_vez = true
		Cartography.map_add(&"estrada", 2)
		_pending_open = true
		InkBridge.run("cap1_mapa_incompleto")
		return
	open()

func _on_dialogue_ended(knot: String) -> void:
	if _pending_open and knot == "cap1_mapa_incompleto":
		_pending_open = false
		open()

func open() -> void:
	_panel.visible = true
	get_tree().paused = true
	_draw()

func close() -> void:
	_panel.visible = false
	get_tree().paused = false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("mapa"):
		toggle()
		get_viewport().set_input_as_handled()
		return
	if not _panel.visible or not (event is InputEventKey) or not event.pressed:
		return
	match event.physical_keycode:
		KEY_ESCAPE, KEY_TAB:
			close()
		KEY_UP, KEY_W:
			_sel -= 1
			_draw()
		KEY_DOWN, KEY_S:
			_sel += 1
			_draw()
		_:
			return
	get_viewport().set_input_as_handled()

## Lugares que aparecem na lista (conhecidos, relatados ou do mapa antigo com nota).
func _listed() -> Array:
	var out := []
	for id in Cartography.entries:
		var e: MapEntry = Cartography.entries[id]
		if e.conhecimento > 0 or (e.no_mapa_antigo and not e.anotacoes.is_empty()):
			out.append(e)
	return out

func _draw() -> void:
	var C := Cartography
	_title.text = "%s   ·   %s" % [_spaced("Mapa"), C.titulo]
	var listed := _listed()
	_sel = posmod(_sel, maxi(listed.size(), 1))
	var sel_e: MapEntry = listed[_sel] if not listed.is_empty() else null
	# camadas: char e cor por célula
	var ch := []
	var col := []
	for y in C.rows:
		ch.append([])
		col.append([])
		for x in C.cols:
			ch[y].append(" ")
			col[y].append(Color(0, 0, 0, 0))
	var put := func(c: Vector2, g: String, k: Color) -> void:
		var x := int(c.x)
		var y := int(c.y)
		if x >= 0 and y >= 0 and x < C.cols and y < C.rows:
			ch[y][x] = g
			col[y][x] = k
	# 1) mapa antigo: tudo o que existia no ano 2, em sépia
	for id in C.entries:
		var e: MapEntry = C.entries[id]
		if not e.no_mapa_antigo:
			continue
		var tipo: StringName = e.antigo_tipo if e.antigo_tipo != &"" else e.tipo
		var cells: PackedVector2Array = e.antigo_celulas if not e.antigo_celulas.is_empty() else e.celulas
		for c in cells:
			put.call(c, GLIFO.get(tipo, "*"), SEPIA)
	# 2) atual, por cima
	for id in C.entries:
		var e: MapEntry = C.entries[id]
		if e.conhecimento == MapEntry.Nivel.CONHECIDA:
			for c in e.celulas:
				put.call(c, GLIFO.get(e.tipo, "*"), COR.get(e.tipo, TEXTO))
		elif e.conhecimento == MapEntry.Nivel.RELATADA:
			for i in e.celulas.size():
				if i % 2 == 0:
					put.call(e.celulas[i], ".", Color(0.8, 0.78, 0.66))
	# 3) nomes
	var write := func(at: Vector2, text: String, k: Color) -> void:
		for i in text.length():
			put.call(at + Vector2(i, 0), text[i], k)
	for id in C.entries:
		var e: MapEntry = C.entries[id]
		if e.rotulo.x < 0:
			continue
		var hl: bool = e == sel_e
		if e.conhecimento == MapEntry.Nivel.CONHECIDA:
			write.call(e.rotulo, e.nome, Color(1.0, 0.9, 0.55) if hl else TEXTO)
		elif e.conhecimento == MapEntry.Nivel.RELATADA:
			write.call(e.rotulo, "[%s — %s]" % [e.nome, NOME_FONTE.get(String(e.fonte), String(e.fonte))], Color(1.0, 0.9, 0.55) if hl else Color(0.8, 0.78, 0.66))
		if e.no_mapa_antigo and (e.conhecimento < MapEntry.Nivel.CONHECIDA or (e.antigo_nome != "" and e.antigo_nome != e.nome)):
			var old_name: String = e.antigo_nome if e.antigo_nome != "" else e.nome
			write.call(e.rotulo + Vector2(0, 1), old_name, SEPIA.lightened(0.15))
	# 4) Aren
	var p := get_tree().get_first_node_in_group("jogador") as Node3D
	if p:
		var c := C.to_cell(p.global_position)
		put.call(Vector2(c), "@", Color(1.0, 0.45, 0.35))
	# para bbcode: agrupa trechos da mesma cor
	var lines := PackedStringArray()
	for y in C.rows:
		var s := ""
		var run := ""
		var run_col := Color(0, 0, 0, 0)
		for x in C.cols:
			var k: Color = col[y][x]
			var g: String = ch[y][x]
			if g == "[":
				g = "[lb]"
			elif g == "]":
				g = "[rb]"
			if k != run_col:
				s += _flush(run, run_col)
				run = ""
				run_col = k
			run += g
		s += _flush(run, run_col)
		lines.append(s)
	_grid.text = "\n".join(lines)
	_draw_side(sel_e)

func _flush(run: String, k: Color) -> String:
	if run == "":
		return ""
	if k.a <= 0.0:
		return run
	return "[color=#%s]%s[/color]" % [k.to_html(false), run]

func _draw_side(sel_e: MapEntry) -> void:
	var C := Cartography
	var t := ""
	t += "[color=#8c93a3]%s[/color]\n" % _spaced("Legenda")
	t += "[color=#%s]= estrada  # ruína  ^ abrigo  ~ água  H ponte[/color]\n" % TEXTO.to_html(false)
	t += "[color=#%s]t mata  , campo  + muralha  : passagem[/color]\n" % TEXTO.to_html(false)
	t += "[color=#%s]. . .  relatado[/color]    [color=#%s]sépia: mapa antigo[/color]    [color=#ff7359]@[/color] Aren\n\n" % [Color(0.8, 0.78, 0.66).to_html(false), SEPIA.lightened(0.15).to_html(false)]
	t += "[color=#8c93a3]%s[/color]  [color=#%s]%s[/color]\n" % [_spaced("Diferenças"), SEPIA.lightened(0.2).to_html(false), C.antigo_titulo]
	var diffs := C.differences()
	if diffs.is_empty():
		t += "[color=#8c93a3]—[/color]\n"
	for d in diffs:
		t += "• %s\n" % d
	t += "\n[color=#8c93a3]%s[/color]\n" % _spaced("Lugares")
	var listed := _listed()
	for i in listed.size():
		var e: MapEntry = listed[i]
		var nm := e.nome if e.conhecimento > 0 else e.antigo_nome
		var marca := ("> " if i == _sel else "  ")
		var nivel: String = ["", "relatado", "conhecido"][e.conhecimento]
		t += "%s%s [color=#8c93a3]%s[/color]\n" % [marca, nm, nivel]
	if sel_e:
		t += "\n[color=#8c93a3]%s[/color]  %s\n" % [_spaced("Anotações"), sel_e.nome]
		if sel_e.anotacoes.is_empty():
			t += "[color=#8c93a3]nenhuma[/color]\n"
		for n in sel_e.anotacoes:
			var quem: String = {"mara": "Mara, ano 2", "militar": "Aren", "neutro": "Aren", "pessoal": "Aren"}.get(String(n.tom), "Aren")
			if n.substituida_por >= 0:
				t += "[color=#6b6258][s]%s[/s]  (%s)[/color]\n" % [n.texto, quem]
			else:
				t += "%s  [color=#8c93a3](%s)[/color]\n" % [n.texto, quem]
	_side.text = t
