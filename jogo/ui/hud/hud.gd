## HUD (camada nítida, tecnico/render-ascii.md §9). Fica acima do filtro e não
## passa por ele. Os contêineres são interface comum (painéis escuros e
## translúcidos, borda fina); os itens são desenhados em ASCII, em fonte
## monoespaçada, com a cor do tipo do item.
## - barra de itens (canto inferior esquerdo), na ordem em que foram obtidos;
## - aviso de item obtido (topo);
## - nome do lugar na primeira entrada (topo, centralizado);
## - prompt de interação (embaixo, centralizado);
## - painel de inventário (Tab ou I), com história e melhorias separadas.
extends CanvasLayer

const ItemDB := preload("res://core/item_db.gd")

const COR_TIPO := {
	ItemDB.Tipo.HISTORIA: Color(0.9, 0.82, 0.62),     # pergaminho
	ItemDB.Tipo.MELHORIA: Color(0.58, 0.74, 1.0),     # aço
	ItemDB.Tipo.SUPRIMENTO: Color(0.92, 0.45, 0.4),   # vermelho de bandagem
}
const BG := Color(0.02, 0.03, 0.05, 0.82)
const BORDA := Color(0.55, 0.6, 0.7, 0.45)
const TEXTO := Color(0.85, 0.88, 0.93)
const TEXTO_FRACO := Color(0.6, 0.64, 0.72)

var mono: SystemFont
var _bar: HBoxContainer
var _toast: PanelContainer
var _toast_icon: Label
var _toast_name: Label
var _toast_desc: Label
var _title: Label
var _prompt: PanelContainer
var _prompt_label: Label
var _prompt_source: Object
var _panel: PanelContainer
var _panel_lists := {}
var _tween_toast: Tween
var _tween_title: Tween

func _ready() -> void:
	layer = 10
	mono = SystemFont.new()
	mono.font_names = PackedStringArray(["Menlo", "SF Mono", "DejaVu Sans Mono", "Consolas", "Courier New", "monospace"])
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_bar(root)
	_build_toast(root)
	_build_title(root)
	_build_prompt(root)
	_build_panel(root)
	Inventory.changed.connect(_refresh)
	Inventory.item_added.connect(_on_item_added)
	Events.place_discovered.connect(_on_place)
	Events.interaction_prompt.connect(_on_prompt)
	_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventario"):
		_panel.visible = not _panel.visible
		if _panel.visible:
			_fill_panel()
		get_viewport().set_input_as_handled()

# ---------- estilo
func _box_style(bg := BG, border := BORDA, radius := 4, pad := 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	return sb

func _label(text: String, size: int, color: Color, use_mono := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if use_mono:
		l.add_theme_font_override("font", mono)
		l.add_theme_constant_override("line_spacing", -2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _icon(id: String, size: int) -> Label:
	var it := ItemDB.get_item(id)
	var l := _label("\n".join(it.get("icone", ["?"])), size, COR_TIPO.get(it.get("tipo"), TEXTO), true)
	return l

# ---------- barra de itens
func _build_bar(root: Control) -> void:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _box_style(BG, BORDA, 4, 8))
	pc.anchor_top = 1.0
	pc.anchor_bottom = 1.0
	pc.offset_left = 16
	pc.offset_bottom = -16
	pc.grow_vertical = Control.GROW_DIRECTION_BEGIN
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pc.add_child(v)
	var head := _label("ITENS   [Tab]", 10, TEXTO_FRACO)
	v.add_child(head)
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", 6)
	v.add_child(_bar)

func _refresh() -> void:
	for c in _bar.get_children():
		c.queue_free()
	for id in Inventory.order:
		var it := ItemDB.get_item(id)
		var slot := PanelContainer.new()
		var col: Color = COR_TIPO.get(it.get("tipo"), TEXTO)
		slot.add_theme_stylebox_override("panel", _box_style(Color(0, 0, 0, 0.35), Color(col, 0.55), 3, 5))
		slot.tooltip_text = it.get("nome", id)
		slot.mouse_filter = Control.MOUSE_FILTER_PASS
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		slot.add_child(v)
		v.add_child(_icon(id, 9))
		var n: int = Inventory.items.get(id, 0)
		if it.get("tipo") == ItemDB.Tipo.SUPRIMENTO:
			var cnt := _label("x%d" % n, 10, col, true)
			cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			v.add_child(cnt)
		_bar.add_child(slot)
	if _panel and _panel.visible:
		_fill_panel()

# ---------- aviso de item obtido
func _build_toast(root: Control) -> void:
	_toast = PanelContainer.new()
	_toast.add_theme_stylebox_override("panel", _box_style(BG, BORDA, 4, 12))
	_toast.anchor_left = 0.5
	_toast.anchor_right = 0.5
	_toast.offset_top = 18
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.modulate.a = 0.0
	root.add_child(_toast)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	_toast.add_child(h)
	_toast_icon = _label("", 13, TEXTO, true)
	h.add_child(_toast_icon)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	v.add_child(_label("OBTIDO", 10, TEXTO_FRACO))
	_toast_name = _label("", 17, TEXTO)
	v.add_child(_toast_name)
	_toast_desc = _label("", 12, TEXTO_FRACO)
	_toast_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_desc.custom_minimum_size.x = 300
	v.add_child(_toast_desc)

func _on_item_added(id: String, count: int) -> void:
	var it := ItemDB.get_item(id)
	var col: Color = COR_TIPO.get(it.get("tipo"), TEXTO)
	_toast_icon.text = "\n".join(it.get("icone", ["?"]))
	_toast_icon.add_theme_color_override("font_color", col)
	_toast_name.text = it.get("nome", id) + ("  x%d" % count if count > 1 else "")
	_toast_name.add_theme_color_override("font_color", col)
	_toast_desc.text = it.get("descricao", "")
	(_toast.get_theme_stylebox("panel") as StyleBoxFlat).border_color = Color(col, 0.6)
	if _tween_toast:
		_tween_toast.kill()
	_tween_toast = create_tween()
	_tween_toast.tween_property(_toast, "modulate:a", 1.0, 0.25)
	_tween_toast.tween_interval(3.5)
	_tween_toast.tween_property(_toast, "modulate:a", 0.0, 0.8)

# ---------- nome do lugar
func _build_title(root: Control) -> void:
	_title = _label("", 26, Color(0.88, 0.9, 0.95))
	_title.anchor_left = 0.0
	_title.anchor_right = 1.0
	_title.anchor_top = 0.2
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_constant_override("outline_size", 6)
	_title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_title.modulate.a = 0.0
	root.add_child(_title)

func _on_place(_id: String, title: String) -> void:
	if title == "":
		return
	_title.text = " ".join(title.to_upper().split(""))  # letras espaçadas
	if _tween_title:
		_tween_title.kill()
	_tween_title = create_tween()
	_tween_title.tween_property(_title, "modulate:a", 1.0, 1.0)
	_tween_title.tween_interval(2.2)
	_tween_title.tween_property(_title, "modulate:a", 0.0, 1.4)

# ---------- prompt de interação
func _build_prompt(root: Control) -> void:
	_prompt = PanelContainer.new()
	_prompt.add_theme_stylebox_override("panel", _box_style(BG, BORDA, 4, 8))
	_prompt.anchor_left = 0.5
	_prompt.anchor_right = 0.5
	_prompt.anchor_top = 1.0
	_prompt.anchor_bottom = 1.0
	_prompt.offset_bottom = -64
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.visible = false
	root.add_child(_prompt)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	_prompt.add_child(h)
	var key := PanelContainer.new()
	key.add_theme_stylebox_override("panel", _box_style(Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.5), 3, 4))
	key.add_child(_label(" E ", 13, TEXTO, true))
	h.add_child(key)
	_prompt_label = _label("", 14, TEXTO)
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

# ---------- painel de inventário
func _build_panel(root: Control) -> void:
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", _box_style(Color(0.02, 0.03, 0.05, 0.92), BORDA, 6, 18))
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.custom_minimum_size = Vector2(760, 0)
	_panel.visible = false
	root.add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_panel.add_child(v)
	var head := HBoxContainer.new()
	head.add_child(_label("INVENTÁRIO", 18, TEXTO))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(_label("[Tab] fechar", 11, TEXTO_FRACO))
	v.add_child(head)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 24)
	v.add_child(cols)
	for grupo in [["HISTÓRIA", [ItemDB.Tipo.HISTORIA]], ["MELHORIAS E SUPRIMENTOS", [ItemDB.Tipo.MELHORIA, ItemDB.Tipo.SUPRIMENTO]]]:
		var c := VBoxContainer.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_theme_constant_override("separation", 10)
		c.add_child(_label(grupo[0], 11, TEXTO_FRACO))
		var list := VBoxContainer.new()
		list.add_theme_constant_override("separation", 10)
		c.add_child(list)
		cols.add_child(c)
		_panel_lists[grupo[0]] = [list, grupo[1]]
	v.add_child(_label("", 1, TEXTO_FRACO))
	var stats := _label("", 11, TEXTO_FRACO)
	stats.name = "Stats"
	v.add_child(stats)

func _fill_panel() -> void:
	for key in _panel_lists:
		var list: VBoxContainer = _panel_lists[key][0]
		var tipos: Array = _panel_lists[key][1]
		for c in list.get_children():
			c.queue_free()
		var any := false
		for id in Inventory.order:
			var it := ItemDB.get_item(id)
			if not tipos.has(it.get("tipo")):
				continue
			any = true
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 12)
			var ic := PanelContainer.new()
			var col: Color = COR_TIPO.get(it.get("tipo"), TEXTO)
			ic.add_theme_stylebox_override("panel", _box_style(Color(0, 0, 0, 0.35), Color(col, 0.5), 3, 6))
			ic.add_child(_icon(id, 11))
			row.add_child(ic)
			var t := VBoxContainer.new()
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var n: int = Inventory.items.get(id, 0)
			t.add_child(_label(it.get("nome", id) + ("  x%d" % n if n > 1 or it.get("tipo") == ItemDB.Tipo.SUPRIMENTO else ""), 14, col))
			var desc := _label(it.get("descricao", ""), 12, TEXTO_FRACO)
			desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			desc.custom_minimum_size.x = 220
			t.add_child(desc)
			row.add_child(t)
			list.add_child(row)
		if not any:
			list.add_child(_label("—", 12, TEXTO_FRACO))
	var stats := _panel.find_child("Stats", true, false) as Label
	stats.text = "Estamina +%d%%   ·   Dano +%d%%" % [roundi(Inventory.bonus("estamina") * 100), roundi(Inventory.bonus("dano") * 100)]
