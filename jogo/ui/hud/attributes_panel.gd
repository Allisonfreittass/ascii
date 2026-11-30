## Painel dos atributos (abre na fogueira quando há pontos; core/attributes.gd).
## ↑/↓ escolhe, →/D põe um ponto, ←/A tira (só os desta visita), E ou Enter
## confirma, Esc fecha sem aplicar. Mostra o efeito de agora e o do próximo
## ponto; Aren fica parado enquanto o painel está aberto.
extends CanvasLayer

const TEXTO := Color(0.86, 0.88, 0.92)
const FRACO := Color(0.55, 0.58, 0.64)
const OURO := Color(0.95, 0.74, 0.4)
const BG := Color(0.02, 0.025, 0.03, 0.92)
const LINHA := Color(0.32, 0.34, 0.38)

signal closed(applied: bool)

var _sel := 0
var _pend := {"forca": 0, "destreza": 0, "velocidade": 0, "folego": 0}
var _rows: Array = []   # [nome, nível, efeito, próximo] por atributo
var _head: Label
var _foot: Label
var _player: Node

func _ready() -> void:
	layer = 40
	add_to_group("painel_atributos")
	_player = get_tree().get_first_node_in_group("jogador")
	if _player and _player.has_method("set_cutscene"):
		_player.set_cutscene(true)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = BG
	sb.border_color = LINHA
	sb.set_border_width_all(1)
	sb.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", sb)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -330
	panel.offset_right = 330
	panel.offset_top = -120
	panel.offset_bottom = 120
	root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	_head = _label("", 13, FRACO)
	box.add_child(_head)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 10)
	box.add_child(grid)
	for i in Atributos.ATRS.size():
		var row := []
		for c in 4:
			var l := _label("", 15, TEXTO)
			row.append(l)
			grid.add_child(l)
		_rows.append(row)
	_foot = _label("↑ ↓ escolher   ·   → pôr ponto   ·   ← tirar   ·   E confirmar   ·   Esc fechar", 11, FRACO)
	box.add_child(_foot)
	_refresh()

func _label(t: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l

func _left() -> int:
	var n := 0
	for k in _pend:
		n += _pend[k]
	return Atributos.pontos - n

func _refresh() -> void:
	_head.text = "A T R I B U T O S      ·      pontos para distribuir: %d" % _left()
	for i in _rows.size():
		var k: String = Atributos.ATRS[i]
		var lv: int = Atributos.niveis[k] + _pend[k]
		var row: Array = _rows[i]
		row[0].text = ("›  " if i == _sel else "    ") + Atributos.NOMES[k]
		row[1].text = str(lv) + (("  (+%d)" % _pend[k]) if _pend[k] > 0 else "")
		row[2].text = Atributos.efeito(k, lv)
		row[3].text = ("→  " + Atributos.efeito(k, lv + 1)) if _left() > 0 and i == _sel else ""
		for c in 4:
			row[c].add_theme_color_override("font_color", OURO if i == _sel else (FRACO if c == 3 else TEXTO))

func add(atr: String, n := 1) -> void:
	for i in n:
		if _left() > 0:
			_pend[atr] += 1
	_refresh()

func confirm() -> void:
	var dist := {}
	for k in _pend:
		if _pend[k] > 0:
			dist[k] = _pend[k]
	var ok := Atributos.spend(dist) if not dist.is_empty() else false
	if ok:
		Events.subtitle.emit("", "Aren sente o corpo responder um pouco melhor.", 2.5)
	_close(ok)

func _close(applied: bool) -> void:
	if _player and is_instance_valid(_player) and _player.has_method("set_cutscene"):
		_player.set_cutscene(false)
	closed.emit(applied)
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: String = Atributos.ATRS[_sel]
	match event.physical_keycode:
		KEY_UP, KEY_W:
			_sel = (_sel + Atributos.ATRS.size() - 1) % Atributos.ATRS.size()
		KEY_DOWN, KEY_S:
			_sel = (_sel + 1) % Atributos.ATRS.size()
		KEY_RIGHT, KEY_D:
			add(k)
		KEY_LEFT, KEY_A:
			if _pend[k] > 0:
				_pend[k] -= 1
		KEY_E, KEY_ENTER, KEY_KP_ENTER:
			confirm()
		KEY_ESCAPE:
			_close(false)
		_:
			return
	get_viewport().set_input_as_handled()
	if is_inside_tree():
		_refresh()
