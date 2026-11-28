## HUD (camada nítida, tecnico/render-ascii.md §9), no estilo de terminal:
## tudo em fonte monoespaçada, painéis pretos com borda fina clara e cantos
## retos, títulos em caixa alta espaçada, glifos em caixinhas. Fica acima do
## filtro e não passa por ele. Os contêineres são interface comum; os itens são
## desenhados em ASCII, na cor do tipo.
## - barra de itens (inferior esquerdo): um glifo por item, como runas;
## - vida e estamina em caracteres (inferior, centro); a estamina cresce com as
##   melhorias (Inventory.bonus("estamina"));
## - linha de atalhos (rodapé);
## - aviso de item obtido (topo), nome do lugar na primeira entrada;
## - prompt de interação;
## - janela de inventário (Tab ou I): abas, lista e painel de detalhe.
extends CanvasLayer

const ItemDB := preload("res://core/item_db.gd")

const COR_TIPO := {
	ItemDB.Tipo.HISTORIA: Color(0.92, 0.84, 0.64),    # pergaminho
	ItemDB.Tipo.MELHORIA: Color(0.6, 0.76, 1.0),      # aço
	ItemDB.Tipo.SUPRIMENTO: Color(0.95, 0.47, 0.42),  # bandagem
}
const NOME_TIPO := {
	ItemDB.Tipo.HISTORIA: "história",
	ItemDB.Tipo.MELHORIA: "melhoria",
	ItemDB.Tipo.SUPRIMENTO: "suprimento",
}
const ABAS := [["Tudo", []], ["História", [ItemDB.Tipo.HISTORIA]], ["Melhorias", [ItemDB.Tipo.MELHORIA]], ["Suprimentos", [ItemDB.Tipo.SUPRIMENTO]]]

const BG := Color(0.0, 0.0, 0.0, 0.86)
const LINHA := Color(0.78, 0.8, 0.84, 0.55)
const TEXTO := Color(0.86, 0.88, 0.92)
const FRACO := Color(0.55, 0.58, 0.64)
const VIDA := Color(0.9, 0.42, 0.38)
const ESTAMINA := Color(0.62, 0.86, 0.7)
const FS := 13          # corpo
const FS_PEQ := 11      # rótulos

## Valores de jogo (o combate do M5 vai alimentar; por ora cheios).
var vida := 1.0
var estamina := 1.0

var mono: SystemFont
var _root: Control
var _bar: HBoxContainer
var _vida_lbl: Label
var _est_lbl: Label
var _toast: PanelContainer
var _toast_icon: Label
var _toast_name: Label
var _toast_desc: Label
var _title: Label
var _prompt: PanelContainer
var _prompt_label: Label
var _prompt_source: Object
var _win: PanelContainer
var _tabs: HBoxContainer
var _list: VBoxContainer
var _detail_icon: Label
var _detail_name: Label
var _detail_meta: Label
var _detail_desc: Label
var _stats: Label
var _tab := 0
var _sel := 0
var _clock: Label
var _tween_toast: Tween
var _tween_title: Tween

func _ready() -> void:
	layer = 10
	mono = SystemFont.new()
	mono.font_names = PackedStringArray(["Menlo", "SF Mono", "DejaVu Sans Mono", "Consolas", "Courier New", "monospace"])
	mono.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Theme.new()
	th.default_font = mono
	th.default_font_size = FS
	_root.theme = th
	add_child(_root)
	_build_items_bar()
	_build_status()
	_build_hints()
	_build_toast()
	_build_title()
	_build_prompt()
	_build_window()
	_build_clock()
	Inventory.changed.connect(_refresh)
	Inventory.item_added.connect(_on_item_added)
	Events.place_discovered.connect(_on_place)
	Events.interaction_prompt.connect(_on_prompt)
	_refresh()

func toggle_inventory() -> void:
	_win.visible = not _win.visible
	if _win.visible:
		_fill_window()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventario"):
		toggle_inventory()
		get_viewport().set_input_as_handled()
		return
	if not _win.visible or not (event is InputEventKey) or not event.pressed:
		return
	match event.physical_keycode:
		KEY_UP:
			_select(_sel - 1)
		KEY_DOWN:
			_select(_sel + 1)
		KEY_LEFT:
			_set_tab(_tab - 1)
		KEY_RIGHT:
			_set_tab(_tab + 1)
		KEY_ESCAPE:
			_win.visible = false
		_:
			return
	get_viewport().set_input_as_handled()

# ---------- peças de estilo
func _frame(bg := BG, border := LINHA, pad := 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(0)
	sb.set_content_margin_all(pad)
	return sb

func _label(text: String, size := FS, color := TEXTO) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("line_spacing", -1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

## Título em caixa alta espaçada: "INVENTÁRIO · ITENS" → "I N V E N T Á R I O  ·  I T E N S".
static func _spaced(t: String) -> String:
	return " ".join(t.to_upper().split(""))

## Caixinha com um glifo (como as runas da referência).
func _glyph_box(g: String, color: Color, size := 30, active := false) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _frame(Color(0, 0, 0, 0.6), Color(color, 0.9) if active else LINHA, 0))
	p.custom_minimum_size = Vector2(size, size)
	var l := _label(g, 15, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p

func _sep() -> ColorRect:
	var r := ColorRect.new()
	r.color = LINHA
	r.custom_minimum_size = Vector2(0, 1)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

func _anchor(c: Control, ax: float, ay: float, off: Vector2) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = off.x
	c.offset_right = off.x
	c.offset_top = off.y
	c.offset_bottom = off.y
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH if ax == 0.5 else (Control.GROW_DIRECTION_BEGIN if ax == 1.0 else Control.GROW_DIRECTION_END)
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN if ay == 1.0 else Control.GROW_DIRECTION_END

# ---------- relógio e clima (canto superior direito)
const GLIFO_CLIMA := {"limpo": "  o  ", "nublado": " ~~~ ", "chuva": " /// ", "tempestade": " /!/ "}

func _build_clock() -> void:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _frame(BG, LINHA, 8))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor(pc, 1.0, 0.0, Vector2(-24, 24))
	_root.add_child(pc)
	_clock = _label("", FS, TEXTO)
	pc.add_child(_clock)

func _process(_delta: float) -> void:
	var sky := get_tree().get_first_node_in_group("tempo")
	var wn := get_tree().get_first_node_in_group("clima")
	if sky == null or wn == null:
		return
	var periodo := "noite" if sky.is_night() else ("crepúsculo" if sky.twilight() > 0.4 else "dia")
	var clima: String = wn.nome()
	_clock.text = "DIA %d  ·  %s  ·  %s  [%s]  %s" % [sky.day, sky.clock_text(), periodo, GLIFO_CLIMA.get(clima, "?"), clima]

# ---------- barra de itens (glifos)
func _build_items_bar() -> void:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _frame(BG, LINHA, 10))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor(pc, 0.0, 1.0, Vector2(24, -40))
	_root.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pc.add_child(v)
	v.add_child(_label(_spaced("Itens") + "   ·   tab", FS_PEQ, FRACO))
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", 6)
	v.add_child(_bar)

func _refresh() -> void:
	for c in _bar.get_children():
		c.queue_free()
	for id in Inventory.order:
		var it := ItemDB.get_item(id)
		var col: Color = COR_TIPO.get(it.get("tipo"), TEXTO)
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		var box := _glyph_box(it.get("glifo", "?"), col)
		box.tooltip_text = it.get("nome", id)
		box.mouse_filter = Control.MOUSE_FILTER_PASS
		cell.add_child(box)
		var n: int = Inventory.items.get(id, 0)
		var cnt := _label(("x%d" % n) if it.get("tipo") == ItemDB.Tipo.SUPRIMENTO else " ", 10, FRACO)
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(cnt)
		_bar.add_child(cell)
	_update_status()
	if _win and _win.visible:
		_fill_window()

# ---------- vida e estamina em caracteres
func _build_status() -> void:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _frame(BG, LINHA, 8))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor(pc, 0.5, 1.0, Vector2(0, -40))
	_root.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	pc.add_child(v)
	_vida_lbl = _label("", FS, VIDA)
	_est_lbl = _label("", FS, ESTAMINA)
	v.add_child(_vida_lbl)
	v.add_child(_est_lbl)

## Barra em caracteres: "[||||||||||......]". A estamina é curta (Aren está
## desgastado, combate.md) e cresce com as melhorias.
static func _ascii_bar(frac: float, cells: int) -> String:
	var n := clampi(roundi(frac * cells), 0, cells)
	return "[" + "|".repeat(n) + ".".repeat(cells - n) + "]"

func _update_status() -> void:
	var est_cells := roundi(24.0 * (1.0 + Inventory.bonus("estamina")))
	_vida_lbl.text = "VIDA      %s  %3d" % [_ascii_bar(vida, 40), roundi(vida * 100)]
	_est_lbl.text = "ESTAMINA  %s%s  %3d" % [_ascii_bar(estamina, est_cells), " ".repeat(40 - est_cells), roundi(estamina * 100)]

# ---------- linha de atalhos
func _build_hints() -> void:
	var l := _label("WASD — andar  ·  Shift — correr  ·  E — interagir  ·  Tab — inventário  ·  T — hora  ·  K — clima  ·  V — visão", FS_PEQ, FRACO)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.anchor_top = 1.0
	l.anchor_bottom = 1.0
	l.offset_top = -28
	l.offset_bottom = -10
	_root.add_child(l)

# ---------- aviso de item obtido
func _build_toast() -> void:
	_toast = PanelContainer.new()
	_toast.add_theme_stylebox_override("panel", _frame(BG, LINHA, 12))
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor(_toast, 0.5, 0.0, Vector2(0, 28))
	_toast.modulate.a = 0.0
	_root.add_child(_toast)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_toast.add_child(v)
	v.add_child(_label(_spaced("Obtido"), FS_PEQ, FRACO))
	v.add_child(_sep())
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	v.add_child(h)
	_toast_icon = _label("", 15, TEXTO)
	h.add_child(_toast_icon)
	var t := VBoxContainer.new()
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(t)
	_toast_name = _label("", 16, TEXTO)
	t.add_child(_toast_name)
	_toast_desc = _label("", FS, FRACO)
	_toast_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_desc.custom_minimum_size.x = 380
	t.add_child(_toast_desc)

func _on_item_added(id: String, count: int) -> void:
	var it := ItemDB.get_item(id)
	var col: Color = COR_TIPO.get(it.get("tipo"), TEXTO)
	_toast_icon.text = "\n".join(it.get("icone", ["?"]))
	_toast_icon.add_theme_color_override("font_color", col)
	_toast_name.text = it.get("nome", id) + ("  x%d" % count if count > 1 else "")
	_toast_name.add_theme_color_override("font_color", col)
	_toast_desc.text = it.get("descricao", "")
	if _tween_toast:
		_tween_toast.kill()
	_tween_toast = create_tween()
	_tween_toast.tween_property(_toast, "modulate:a", 1.0, 0.25)
	_tween_toast.tween_interval(3.5)
	_tween_toast.tween_property(_toast, "modulate:a", 0.0, 0.8)

# ---------- nome do lugar
func _build_title() -> void:
	_title = _label("", 28, TEXTO)
	_title.anchor_left = 0.0
	_title.anchor_right = 1.0
	_title.anchor_top = 0.22
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_constant_override("outline_size", 8)
	_title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_title.modulate.a = 0.0
	_root.add_child(_title)

func _on_place(_id: String, title: String) -> void:
	if title == "":
		return
	_title.text = _spaced(title)
	if _tween_title:
		_tween_title.kill()
	_tween_title = create_tween()
	_tween_title.tween_property(_title, "modulate:a", 1.0, 1.0)
	_tween_title.tween_interval(2.2)
	_tween_title.tween_property(_title, "modulate:a", 0.0, 1.4)

# ---------- prompt de interação
func _build_prompt() -> void:
	_prompt = PanelContainer.new()
	_prompt.add_theme_stylebox_override("panel", _frame(BG, LINHA, 8))
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor(_prompt, 0.5, 1.0, Vector2(0, -120))
	_prompt.visible = false
	_root.add_child(_prompt)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	_prompt.add_child(h)
	h.add_child(_glyph_box("E", TEXTO, 26, true))
	_prompt_label = _label("", 14, TEXTO)
	_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(_prompt_label)

func _on_prompt(source: Object, text: String) -> void:
	if text == "":
		if source == _prompt_source:
			_prompt.visible = false
			_prompt_source = null
		return
	_prompt_source = source
	_prompt_label.text = text
	_prompt.visible = true

# ---------- janela de inventário
func _build_window() -> void:
	_win = PanelContainer.new()
	_win.add_theme_stylebox_override("panel", _frame(Color(0, 0, 0, 0.93), LINHA, 0))
	_win.set_anchors_preset(Control.PRESET_CENTER)
	_win.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_win.grow_vertical = Control.GROW_DIRECTION_BOTH
	_win.custom_minimum_size = Vector2(980, 560)
	_win.visible = false
	_root.add_child(_win)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	_win.add_child(v)
	# barra de título
	var head := HBoxContainer.new()
	var hp := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		hp.add_theme_constant_override("margin_" + side, 10 if side in ["left", "right"] else 6)
	hp.add_child(head)
	v.add_child(hp)
	head.add_child(_label(_spaced("Inventário") + "  ·  " + _spaced("Itens"), FS_PEQ, TEXTO))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var close := Button.new()
	close.text = "fechar"
	close.add_theme_font_size_override("font_size", FS_PEQ)
	close.add_theme_stylebox_override("normal", _frame(Color(0, 0, 0, 0), LINHA, 4))
	close.add_theme_stylebox_override("hover", _frame(Color(1, 1, 1, 0.08), TEXTO, 4))
	close.add_theme_stylebox_override("pressed", _frame(Color(1, 1, 1, 0.15), TEXTO, 4))
	close.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	close.pressed.connect(func(): _win.visible = false)
	head.add_child(close)
	v.add_child(_sep())
	# abas
	var tp := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		tp.add_theme_constant_override("margin_" + side, 10 if side in ["left", "right"] else 8)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 6)
	tp.add_child(_tabs)
	v.add_child(tp)
	v.add_child(_sep())
	# corpo: lista | detalhe
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 0)
	v.add_child(body)
	var lp := MarginContainer.new()
	lp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		lp.add_theme_constant_override("margin_" + side, 12)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	lp.add_child(_list)
	body.add_child(lp)
	var vline := ColorRect.new()
	vline.color = LINHA
	vline.custom_minimum_size = Vector2(1, 0)
	body.add_child(vline)
	var dp := MarginContainer.new()
	dp.custom_minimum_size = Vector2(400, 0)
	for side in ["left", "right", "top", "bottom"]:
		dp.add_theme_constant_override("margin_" + side, 16)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 10)
	dp.add_child(dv)
	body.add_child(dp)
	dv.add_child(_label(_spaced("Detalhe"), FS_PEQ, FRACO))
	_detail_icon = _label("", 22, TEXTO)
	dv.add_child(_detail_icon)
	_detail_name = _label("", 16, TEXTO)
	dv.add_child(_detail_name)
	_detail_meta = _label("", FS_PEQ, FRACO)
	dv.add_child(_detail_meta)
	_detail_desc = _label("", FS, TEXTO)
	_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_desc.custom_minimum_size.x = 360
	dv.add_child(_detail_desc)
	v.add_child(_sep())
	# rodapé: totais e atalhos
	var fp := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		fp.add_theme_constant_override("margin_" + side, 10 if side in ["left", "right"] else 6)
	var foot := HBoxContainer.new()
	fp.add_child(foot)
	v.add_child(fp)
	_stats = _label("", FS_PEQ, FRACO)
	foot.add_child(_stats)
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp2)
	foot.add_child(_label("setas — escolher  ·  ←→ — abas  ·  Tab — fechar", FS_PEQ, FRACO))

func _items_in_tab() -> Array:
	var tipos: Array = ABAS[_tab][1]
	var out := []
	for id in Inventory.order:
		if tipos.is_empty() or tipos.has(ItemDB.get_item(id).get("tipo")):
			out.append(id)
	return out

func _set_tab(i: int) -> void:
	_tab = posmod(i, ABAS.size())
	_sel = 0
	_fill_window()

func _select(i: int) -> void:
	var ids := _items_in_tab()
	if ids.is_empty():
		return
	_sel = clampi(i, 0, ids.size() - 1)
	_fill_window()

func _tab_button(i: int) -> Button:
	var b := Button.new()
	b.text = ABAS[i][0]
	b.add_theme_font_size_override("font_size", FS_PEQ)
	var on := i == _tab
	b.add_theme_color_override("font_color", TEXTO if on else FRACO)
	b.add_theme_stylebox_override("normal", _frame(Color(1, 1, 1, 0.06) if on else Color(0, 0, 0, 0), TEXTO if on else LINHA, 5))
	b.add_theme_stylebox_override("hover", _frame(Color(1, 1, 1, 0.08), TEXTO, 5))
	b.add_theme_stylebox_override("pressed", _frame(Color(1, 1, 1, 0.12), TEXTO, 5))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(_set_tab.bind(i))
	return b

func _fill_window() -> void:
	for c in _tabs.get_children():
		c.queue_free()
	for i in ABAS.size():
		_tabs.add_child(_tab_button(i))
	for c in _list.get_children():
		c.queue_free()
	var ids := _items_in_tab()
	_sel = clampi(_sel, 0, maxi(ids.size() - 1, 0))
	for k in ids.size():
		var id: String = ids[k]
		var it := ItemDB.get_item(id)
		var col: Color = COR_TIPO.get(it.get("tipo"), TEXTO)
		var on := k == _sel
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _frame(Color(1, 1, 1, 0.06) if on else Color(0, 0, 0, 0), Color(col, 0.7) if on else Color(0, 0, 0, 0), 4))
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: _select(k))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		row.add_child(h)
		h.add_child(_glyph_box(it.get("glifo", "?"), col, 26, on))
		var nm := _label(it.get("nome", id), FS, col if on else TEXTO)
		nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(nm)
		var n: int = Inventory.items.get(id, 0)
		var meta := _label(("x%d" % n) if it.get("tipo") == ItemDB.Tipo.SUPRIMENTO else NOME_TIPO.get(it.get("tipo"), ""), FS_PEQ, FRACO)
		meta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(meta)
		_list.add_child(row)
	if ids.is_empty():
		_list.add_child(_label("— vazio —", FS, FRACO))
		_detail_icon.text = ""
		_detail_name.text = ""
		_detail_meta.text = ""
		_detail_desc.text = ""
	else:
		var it := ItemDB.get_item(ids[_sel])
		var col: Color = COR_TIPO.get(it.get("tipo"), TEXTO)
		_detail_icon.text = "\n".join(it.get("icone", ["?"]))
		_detail_icon.add_theme_color_override("font_color", col)
		_detail_name.text = it.get("nome", "")
		_detail_name.add_theme_color_override("font_color", col)
		var meta: String = NOME_TIPO.get(it.get("tipo"), "")
		var b: Dictionary = it.get("bonus", {})
		for k in b:
			meta += "  ·  %s +%d%%" % [k, roundi(float(b[k]) * 100)]
		if it.has("cura"):
			meta += "  ·  cura"
		_detail_meta.text = meta
		_detail_desc.text = it.get("descricao", "")
	_stats.text = "estamina +%d%%  ·  dano +%d%%  ·  %d itens" % [roundi(Inventory.bonus("estamina") * 100), roundi(Inventory.bonus("dano") * 100), Inventory.order.size()]
