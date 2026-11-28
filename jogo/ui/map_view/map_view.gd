## Tela do mapa (M), tecnico/cartografia.md §1 e §3.
## Desde o M8, um mapa ilustrado em pergaminho (map_canvas.gd), desenhado da
## mesma grade da Cartography. O mapa antigo (de Aren e Mara) aparece por
## baixo, em traço apagado cor de sépia; o atual por cima, a tinta. Níveis:
##   desconhecida → papel vazio (nada de névoa nem "?": o vazio é honesto);
##   relatada     → pontilhado ". . ." e nome entre colchetes com a fonte;
##   conhecida    → traço contínuo com o glifo do tipo.
## À direita: legenda, diferenças entre os dois mapas e as anotações do lugar
## escolhido (↑↓), com o histórico riscado.
## Na primeira vez no capítulo 1, roda a cena "o mapa incompleto" antes.
## Abre pausando o jogo, como o inventário.
extends CanvasLayer

const SEPIA := Color(0.5, 0.4, 0.29)
const PAPEL := Color(0.04, 0.035, 0.03, 0.97)
const LINHA := Color(0.78, 0.8, 0.84, 0.55)
const TEXTO := Color(0.86, 0.88, 0.92)
const FRACO := Color(0.55, 0.58, 0.64)
const NOME_FONTE := {"npc:soldado": "disse o soldado"}

var mono: SystemFont
var _panel: PanelContainer
var _canvas: Control
var _side: RichTextLabel
var _title: Label
var _sel := 0
var _pending_open := false

func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("mapa_view")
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
	_canvas = Control.new()
	_canvas.set_script(load("res://ui/map_view/map_canvas.gd"))
	_canvas.custom_minimum_size = Vector2(1000, 760)
	h.add_child(_canvas)
	_side = _rich(12)
	_side.custom_minimum_size = Vector2(420, 760)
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
	_canvas.render(sel_e)
	_draw_side(sel_e)

func _draw_side(sel_e: MapEntry) -> void:
	var C := Cartography
	var t := ""
	t += "[color=#8c93a3]%s[/color]\n" % _spaced("Legenda")
	t += "[color=#%s]a tinta: o que Aren conhece hoje[/color]\n" % TEXTO.to_html(false)
	t += "[color=#%s]sépia apagada: o mapa antigo, ano 2[/color]\n" % SEPIA.lightened(0.3).to_html(false)
	t += "[color=#%s]· · ·  relatado (ainda não visto)[/color]    [color=#ff7359]X[/color] Aren\n\n" % Color(0.8, 0.78, 0.66).to_html(false)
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
