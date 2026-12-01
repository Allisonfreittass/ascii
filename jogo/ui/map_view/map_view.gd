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
const TINTA := Color(0.2, 0.13, 0.07)
const TINTA_FRACA := Color(0.36, 0.26, 0.16)

var mono: SystemFont
var serif: SystemFont
var serif_i: SystemFont
var _panel: Control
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
	# página inteira de pergaminho: a carta à esquerda, as anotações do
	# cartógrafo à direita (pedido do usuário: "parecer um mapa de cartógrafo")
	_panel = Control.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	root.add_child(_panel)
	var paper := ColorRect.new()
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pm := ShaderMaterial.new()
	pm.shader = load("res://ui/map_view/parchment.gdshader")
	paper.material = pm
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(paper)
	_canvas = Control.new()
	_canvas.set_script(load("res://ui/map_view/map_canvas.gd"))
	_canvas.position = Vector2(60, 60)
	_canvas.size = Vector2(1340, 960)
	_canvas.clip_contents = true
	_panel.add_child(_canvas)
	serif = SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "Palatino", "Times New Roman", "serif"])
	serif_i = SystemFont.new()
	serif_i.font_names = serif.font_names
	serif_i.font_italic = true
	_title = _label("", 12, TINTA)
	_title.visible = false
	_panel.add_child(_title)
	_side = _rich(16)
	_side.position = Vector2(1440, 70)
	_side.size = Vector2(440, 940)
	_side.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel.add_child(_side)
	var hint := _label("↑↓ — lugar   ·   A — mapa antigo   ·   M / Tab / Esc — fechar", 14, TINTA_FRACA)
	hint.add_theme_font_override("font", serif_i)
	hint.position = Vector2(1440, 1030)
	_panel.add_child(hint)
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
	r.add_theme_font_override("normal_font", serif if serif else mono)
	r.add_theme_font_override("italics_font", serif_i if serif_i else mono)
	r.add_theme_font_override("mono_font", mono)
	r.add_theme_color_override("default_color", TINTA)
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
		KEY_A:
			# o mapa de Aren e Mara (ano 2), pintado, no lugar do de hoje
			_canvas.antigo = not _canvas.antigo
			_draw()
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
	var H := "[color=#6b4a2a][font_size=13]%s[/font_size][/color]\n"
	var t := ""
	t += H % _spaced("Legenda")
	t += "a tinta — o que Aren conhece hoje\n"
	t += "[color=#8c6a48]a lápis — o mapa antigo, ano 2[/color]\n"
	t += "[i]· · ·[/i]  relatado, ainda não visto\n"
	t += "[color=#a31f14]➤[/color]  Aren\n\n"
	t += H % _spaced("Diferenças")
	t += "[i][color=#6b4a2a]%s[/color][/i]\n" % C.antigo_titulo
	var diffs := C.differences()
	if diffs.is_empty():
		t += "—\n"
	for d in diffs:
		t += "• %s\n" % d
	t += "\n" + H % _spaced("Lugares")
	var listed := _listed()
	for i in listed.size():
		var e: MapEntry = listed[i]
		var nm := e.nome if e.conhecimento > 0 else e.antigo_nome
		var nivel: String = ["no mapa antigo", "relatado", "conhecido"][e.conhecimento]
		if i == _sel:
			t += "[color=#a31f14]➤ %s[/color]  [i][color=#8c6a48]%s[/color][/i]\n" % [nm, nivel]
		else:
			t += "   %s  [i][color=#8c6a48]%s[/color][/i]\n" % [nm, nivel]
	if sel_e:
		t += "\n" + H % (_spaced("Anotações") + "  ·  " + sel_e.nome.to_upper())
		if sel_e.anotacoes.is_empty():
			t += "[i][color=#8c6a48]nenhuma[/color][/i]\n"
		for n in sel_e.anotacoes:
			var quem: String = {"mara": "Mara, ano 2", "militar": "Aren", "neutro": "Aren", "pessoal": "Aren"}.get(String(n.tom), "Aren")
			if n.substituida_por >= 0:
				t += "[color=#8c7a66][s]%s[/s]  (%s)[/color]\n" % [n.texto, quem]
			else:
				t += "[i]%s[/i]  [color=#8c6a48]— %s[/color]\n" % [n.texto, quem]
	_side.text = t
