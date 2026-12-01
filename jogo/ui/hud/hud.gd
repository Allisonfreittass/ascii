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
var _toast_icon: ItemIcon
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
# combate
var _boss_panel: PanelContainer
var _boss_name: Label
var _boss_bar: Label
var _enemy_layer: Control
var _enemy_labels := {}
var _telegraphs: Array = []   # [Label, source, offset, t, dur]
var _sub: Label
var _tween_sub: Tween
var _vignette: TextureRect
var _tween_vig: Tween
var _death: Label
var _names: Array = []        # [Label, world_pos]
var _telemetry: Label
var _tween_toast: Tween
var _tween_title: Tween

func _ready() -> void:
	add_to_group("hud")
	layer = 10
	var pausa := CanvasLayer.new()
	pausa.set_script(preload("res://ui/pause/pause_menu.gd"))
	pausa.name = "Pausa"
	add_child(pausa)
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	_build_combat()
	_build_narrative_debug()
	var mv := CanvasLayer.new()
	mv.set_script(load("res://ui/map_view/map_view.gd"))
	mv.name = "Mapa"
	add_child(mv)
	Cartography.noted.connect(func(_id, texto): Events.subtitle.emit("", "Anotado no mapa: “%s”" % texto, 3.0))
	var db := CanvasLayer.new()
	db.set_script(load("res://ui/dialogue/dialogue_box.gd"))
	db.name = "Dialogo"
	add_child(db)
	Inventory.changed.connect(_refresh)
	Inventory.item_added.connect(_on_item_added)
	Events.place_discovered.connect(_on_place)
	Events.interaction_prompt.connect(_on_prompt)
	Events.player_damaged.connect(func(_a): _calm_t = 0.0)
	Inventory.item_added.connect(func(_i, _c): _calm_t = 0.0)
	_refresh()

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
			toggle_inventory()   # fecha e despausa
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

## Caixinha com o ícone desenhado do item (backlog #1).
func _icon_box(id: String, color: Color, px := 30, active := false) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _frame(Color(0, 0, 0, 0.6), Color(color, 0.9) if active else LINHA, 2))
	p.custom_minimum_size = Vector2(px, px)
	p.add_child(ItemIcon.new().setup(id, px - 4))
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

# ---------- HUD cinematográfica: andando à toa, a moldura some
## Segundos andando livre (sem combate, conversa, menu, aviso ou ferimento)
## até a HUD sumir; parado por STOP_SHOW segundos, ela volta.
const CALM_HIDE := 4.0
const STOP_SHOW := 1.6
var _calm_t := 0.0
var _stop_t := 0.0
var _chrome_a := 1.0

func _update_cinematic(delta: float) -> void:
	var pl := get_tree().get_first_node_in_group("jogador") as CharacterBody3D
	if pl == null:
		return
	var moving := Vector2(pl.velocity.x, pl.velocity.z).length() > 0.3
	var busy: bool = Telemetry.in_combat or InkBridge.active or (_win != null and _win.visible) \
		or (_prompt != null and _prompt.visible) or vida < 0.6 or pl.get("estado") != 0 or get_tree().paused
	if busy:
		_calm_t = 0.0
	elif moving:
		_stop_t = 0.0
		_calm_t += delta
	else:
		_stop_t += delta
		if _stop_t > STOP_SHOW:
			_calm_t = 0.0
	var target := 0.0 if _calm_t > CALM_HIDE else 1.0
	_chrome_a = move_toward(_chrome_a, target, delta * (1.25 if target < _chrome_a else 3.0))
	for n in [_clock.get_parent() if _clock else null, _objective.get_parent() if _objective else null,
			_root.get_node_or_null("BarraInferior"), _root.get_node_or_null("Atalhos")]:
		if n:
			(n as CanvasItem).modulate.a = _chrome_a

func cinematic_hidden() -> bool:
	return _chrome_a < 0.05

func _process(delta: float) -> void:
	_update_combat(delta)
	_update_cinematic(delta)
	var sky := get_tree().get_first_node_in_group("tempo")
	var wn := get_tree().get_first_node_in_group("clima")
	if sky == null:
		return
	var periodo := "noite" if sky.is_night() else ("crepúsculo" if sky.twilight() > 0.4 else "dia")
	var clima: String = wn.nome() if wn else "limpo"
	_clock.text = "DIA %d  ·  %s  ·  %s  [%s]  %s" % [sky.day, sky.clock_text(), periodo, GLIFO_CLIMA.get(clima, "?"), clima]

# ---------- barra inferior: arma, item rápido, vida/estamina com régua, itens
var _quick: Label
## Objetivo fixo pela cena (prólogo); vazio = calculado pelas flags.
var objective_override := ""
var _objective: Label
var _place_region := ""
const REGION_NAMES := {"estrada_veyr": "Estrada de Veyr", "ponte_arken": "Campos de Veyr", "estrada_cinzas": "Estrada das Cinzas",
	"lumen": "Lúmen", "porto_velho": "Porto Velho", "halven": "Catedral de Halven", "salmar": "Costa de Salmar"}
var _place := "Campos de Veyr"

func _build_items_bar() -> void:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _frame(BG, LINHA, 10))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor(pc, 0.5, 1.0, Vector2(0, -44))
	pc.name = "BarraInferior"
	_root.add_child(pc)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	pc.add_child(h)
	# arma equipada
	var wv := VBoxContainer.new()
	wv.add_theme_constant_override("separation", 2)
	wv.add_child(_label(_spaced("Arma"), 10, FRACO))
	var wbox := PanelContainer.new()
	wbox.add_theme_stylebox_override("panel", _frame(Color(0, 0, 0, 0.5), LINHA, 4))
	var wl := _label(" o-==|=========> ", 12, Color(0.75, 0.86, 1.0))
	wbox.add_child(wl)
	wv.add_child(wbox)
	wv.add_child(_label(ItemDB.equip_list(NarrativeState.capitulo)[0].nome, 10, FRACO))
	h.add_child(wv)
	# item rápido (Q): bandagens / pão
	var qv := VBoxContainer.new()
	qv.add_theme_constant_override("separation", 2)
	qv.add_child(_label(_spaced("Cura") + " · q", 10, FRACO))
	_quick = _label("", 14, COR_TIPO[ItemDB.Tipo.SUPRIMENTO])
	var qbox := PanelContainer.new()
	qbox.add_theme_stylebox_override("panel", _frame(Color(0, 0, 0, 0.5), LINHA, 4))
	qbox.custom_minimum_size = Vector2(70, 0)
	qbox.add_child(_quick)
	qv.add_child(qbox)
	h.add_child(qv)
	# vida e estamina com régua (como a barra de XP da referência)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 1)
	_vida_lbl = _label("", FS, VIDA)
	_est_lbl = _label("", FS, ESTAMINA)
	bv.add_child(_vida_lbl)
	bv.add_child(_est_lbl)
	var ruler := "          "
	for k in 5:
		ruler += "|" + "  .  .  .".substr(0, 9) if k < 4 else "|"
	bv.add_child(_label("          " + "|---------".repeat(4) + "|", 10, Color(FRACO, 0.6)))
	h.add_child(bv)
	# itens (glifos, como as runas)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 4)
	iv.add_child(_label(_spaced("Itens") + " · tab", 10, FRACO))
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", 5)
	iv.add_child(_bar)
	h.add_child(iv)
	# local e objetivo (canto superior esquerdo)
	var op := PanelContainer.new()
	op.add_theme_stylebox_override("panel", _frame(BG, LINHA, 8))
	op.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor(op, 0.0, 0.0, Vector2(24, 24))
	_root.add_child(op)
	_objective = _label("", FS_PEQ, TEXTO)
	op.add_child(_objective)
	Events.place_discovered.connect(func(_id, t): if t != "": _place = t)
	# trocar de região troca o nome no canto (antes ficava "Campos de Veyr")
	Cartography.changed.connect(func():
		if Cartography.regiao != _place_region:
			_place_region = Cartography.regiao
			_place = REGION_NAMES.get(_place_region, _place))

func _refresh() -> void:
	for c in _bar.get_children():
		c.queue_free()
	for id in Inventory.order:
		var it := ItemDB.get_item(id)
		var col: Color = COR_TIPO.get(it.get("tipo"), TEXTO)
		var box := _icon_box(id, col, 32)
		box.tooltip_text = it.get("nome", id)
		box.mouse_filter = Control.MOUSE_FILTER_PASS
		_bar.add_child(box)
	_quick.text = " + x%d " % Inventory.items.get("bandagens", 0) if Inventory.has("bandagens") else (" o x%d " % Inventory.items.get("pao_duro", 0) if Inventory.has("pao_duro") else " — ")
	_update_status()
	if _win and _win.visible:
		_fill_window()

func _build_status() -> void:
	pass  # vida e estamina ficam na barra inferior

## Barra em caracteres: "[||||||||||......]". A estamina é curta (Aren está
## desgastado, combate.md) e cresce com as melhorias.
static func _ascii_bar(frac: float, cells: int) -> String:
	var n := clampi(roundi(frac * cells), 0, cells)
	return "[" + "|".repeat(n) + ".".repeat(cells - n) + "]"

func _update_status() -> void:
	var pl := get_tree().get_first_node_in_group("jogador")
	if pl and pl.get("rig") and pl.rig.combatant:
		var c: Combatant = pl.rig.combatant
		vida = c.vida / c.vida_max
		estamina = maxf(c.estamina, 0.0) / maxf(c.max_estamina(), 1.0)
	var est_cells := roundi(26.0 * (1.0 + Inventory.bonus("estamina")))
	_vida_lbl.text = "VIDA      %s %3d" % [_ascii_bar(vida, 40), roundi(vida * 100)]
	_est_lbl.text = "ESTAMINA  %s%s %3d" % [_ascii_bar(estamina, est_cells), " ".repeat(40 - est_cells), roundi(estamina * 100)]
	if _objective:
		var obj := objective_for_story()
		if objective_override != "":
			obj = objective_override
		var bar := _root.get_node_or_null("BarraInferior")
		if bar and pl:
			var fight: bool = pl.get("combat_enabled") != false
			bar.visible = fight
			var hints := _root.get_node_or_null("Atalhos") as Label
			if hints:
				hints.text = HINTS_COMBATE if fight else "WASD — andar  ·  Shift — correr  ·  E — interagir / falar  ·  M — mapa  ·  Tab — inventário"
		_objective.text = "%s\nobjetivo  ·  %s" % [_spaced(_place), obj]

## Objetivo pelo ponto da história (backlog 20: ficava parado no Cap. 1).
## Lê as flags do roteiro do fim para o começo: o primeiro passo ainda não
## dado é o objetivo. Diz para onde ir, nunca o que escolher.
static func objective_for_story() -> String:
	var F := func(k: String) -> bool:
		var v: Variant = NarrativeState.get_flag(k, null)
		return v != null and not (v is bool and v == false) and str(v) != ""
	if F.call("jogo.final") or F.call("cap8.decisao"):
		return "—"
	if F.call("cap7.fim"):
		return "Volte ao farol de Salmar. Mara está esperando."
	if F.call("cap7.inicio"):
		return "Siga a estrada antiga da costa, para oeste."
	if F.call("cap6.fim"):
		return "De manhã, fale com Mara."
	if F.call("cap6.farol"):
		return "Fique em Salmar. Fale com Mara e com quem a conhece."
	if F.call("cap5.insignia"):
		return "Siga a costa para o norte, até Salmar e o farol."
	if F.call("cap5.luta"):
		return "Decida o que fazer com a insígnia, no altar."
	if F.call("cap4.edran"):
		return "Vá à catedral inundada de Halven, ao norte dos armazéns."
	if F.call("cap4.seris"):
		return "Ouça o que os moradores de Porto Velho têm a dizer."
	if F.call("cap3.porto"):
		return "Siga o rio até Porto Velho."
	if F.call("cap3.portao_aberto"):
		return "Procure notícias de Mara em Lúmen."
	if F.call("cap2.abrigo") or F.call("cap2.aldeia"):
		return "Siga a Estrada das Cinzas até as muralhas de Lúmen."
	if F.call("cap1.garran_fim"):
		return "Siga pela margem norte, rumo a Lúmen."
	return "Atravesse a Ponte de Arken."

# ---------- linha de atalhos
const HINTS_COMBATE := "WASD — andar  ·  Shift — correr  ·  J/clique — golpe (combo)  ·  K/botão dir. — pesado  ·  L/Ctrl — defender  ·  R — escudo/duas mãos  ·  Espaço — esquivar (2x: rolar)  ·  Q — curar  ·  E — interagir  ·  M — mapa  ·  Tab — inventário"
func _build_hints() -> void:
	var l := _label(HINTS_COMBATE, FS_PEQ, FRACO)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.anchor_top = 1.0
	l.anchor_bottom = 1.0
	l.offset_top = -26
	l.offset_bottom = -8
	l.name = "Atalhos"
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
	_toast_icon = ItemIcon.new().setup("", 72)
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
	_toast_icon.setup(id, 72)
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

# ---------- janela de inventário (como a tela de armadura da referência)
# título · abas (peças de equipamento, Itens, Registros) · fileira de glifos ·
# chips de material · prévia ASCII ao vivo à esquerda · detalhe à direita ·
# atalhos no rodapé.
const AsciiPreview := preload("res://ui/hud/ascii_preview.gd")
var _preview: Control
var _glyph_row: HBoxContainer
var _chips: HFlowContainer
var _detail: VBoxContainer
var _sel_item := ""

func _tab_names() -> Array:
	var t := []
	for e in ItemDB.equip_list(NarrativeState.capitulo):
		t.append(e.slot)
	t.append("Itens")
	t.append("Registros")
	return t

func _build_window() -> void:
	_win = PanelContainer.new()
	_win.add_theme_stylebox_override("panel", _frame(Color(0, 0, 0, 0.94), LINHA, 0))
	_win.set_anchors_preset(Control.PRESET_CENTER)
	_win.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_win.grow_vertical = Control.GROW_DIRECTION_BOTH
	_win.custom_minimum_size = Vector2(1180, 880)
	_win.visible = false
	_root.add_child(_win)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	_win.add_child(v)
	# título
	var head := HBoxContainer.new()
	var hp := _pad(head, 12, 7)
	v.add_child(hp)
	head.add_child(_label(_spaced("Inventário") + "   ·   Equipamento", FS_PEQ, TEXTO))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var close := _button("fechar", false)
	close.pressed.connect(func(): toggle_inventory())
	head.add_child(close)
	v.add_child(_sep())
	# abas
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 6)
	v.add_child(_pad(_tabs, 12, 8))
	# glifos dos itens
	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", 6)
	gv.add_child(_label("Itens — clique para ver", FS_PEQ, FRACO))
	_glyph_row = HBoxContainer.new()
	_glyph_row.add_theme_constant_override("separation", 6)
	gv.add_child(_glyph_row)
	v.add_child(_pad(gv, 12, 4))
	# chips de material
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 6)
	cv.add_child(_label("Material", FS_PEQ, FRACO))
	_chips = HFlowContainer.new()
	_chips.add_theme_constant_override("h_separation", 6)
	_chips.add_theme_constant_override("v_separation", 6)
	cv.add_child(_chips)
	v.add_child(_pad(cv, 12, 8))
	v.add_child(_sep())
	# corpo: prévia | detalhe
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 0)
	v.add_child(body)
	_preview = Control.new()
	_preview.set_script(AsciiPreview)
	_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview.size_flags_stretch_ratio = 1.6
	body.add_child(_preview)
	var vline := ColorRect.new()
	vline.color = LINHA
	vline.custom_minimum_size = Vector2(1, 0)
	body.add_child(vline)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 10)
	var dp := _pad(_detail, 18, 14)
	dp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(dp)
	v.add_child(_sep())
	var foot := HBoxContainer.new()
	v.add_child(_pad(foot, 12, 7))
	foot.add_child(_label("botão direito — girar  ·  roda — zoom  ·  ←→ — abas  ·  Tab — fechar", FS_PEQ, FRACO))

func _pad(c: Control, hx: int, vy: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", hx)
	m.add_theme_constant_override("margin_right", hx)
	m.add_theme_constant_override("margin_top", vy)
	m.add_theme_constant_override("margin_bottom", vy)
	m.add_child(c)
	return m

func _button(text: String, on: bool, color := TEXTO) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", FS_PEQ)
	b.add_theme_color_override("font_color", color if on else FRACO)
	b.add_theme_color_override("font_hover_color", TEXTO)
	b.add_theme_stylebox_override("normal", _frame(Color(1, 1, 1, 0.07) if on else Color(0, 0, 0, 0), Color(0.9, 0.82, 0.6, 0.9) if on else LINHA, 5))
	b.add_theme_stylebox_override("hover", _frame(Color(1, 1, 1, 0.08), TEXTO, 5))
	b.add_theme_stylebox_override("pressed", _frame(Color(1, 1, 1, 0.12), TEXTO, 5))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b

func toggle_inventory() -> void:
	_win.visible = not _win.visible
	_preview.set_active(_win.visible)
	# inventário aberto pausa o jogo: Aren não anda nem ataca, e os cliques
	# ficam na janela (a HUD roda com process_mode ALWAYS)
	get_tree().paused = _win.visible
	if _win.visible:
		_fill_window()

func _set_tab(i: int) -> void:
	_tab = posmod(i, _tab_names().size())
	_sel_item = ""
	_fill_window()

func _select(i: int) -> void:
	if _tab_names()[_tab] != "Itens" or Inventory.order.is_empty():
		return
	var k := clampi(Inventory.order.find(_sel_item) + (i - _sel), 0, Inventory.order.size() - 1)
	_sel = i
	_sel_item = Inventory.order[k]
	_fill_window()

func _fill_window() -> void:
	var names := _tab_names()
	for c in _tabs.get_children():
		c.queue_free()
	for i in names.size():
		var b := _button(names[i], i == _tab)
		b.pressed.connect(_set_tab.bind(i))
		_tabs.add_child(b)
	for c in _glyph_row.get_children():
		c.queue_free()
	for id in Inventory.order:
		var it := ItemDB.get_item(id)
		var col: Color = COR_TIPO.get(it.get("tipo"), TEXTO)
		var box := _icon_box(id, col, 40, id == _sel_item)
		box.tooltip_text = it.get("nome", id)
		box.mouse_filter = Control.MOUSE_FILTER_STOP
		box.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_tab = names.find("Itens")
			_sel_item = id
			_fill_window())
		_glyph_row.add_child(box)
	for c in _chips.get_children():
		c.queue_free()
	var seen := {}
	for e in ItemDB.equip_list(NarrativeState.capitulo):
		if seen.has(e.material):
			continue
		seen[e.material] = true
		var on: bool = names[_tab] == e.slot
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", _frame(Color(1, 1, 1, 0.06) if on else Color(0, 0, 0, 0), Color(0.9, 0.82, 0.6, 0.9) if on else LINHA, 5))
		var parts := (e.material as String).split(" ", false, 1)
		var hb := HBoxContainer.new()
		hb.add_child(_label(parts[0], FS_PEQ, Color(0.9, 0.7, 0.45)))
		hb.add_child(_label(parts[1] if parts.size() > 1 else "", FS_PEQ, TEXTO))
		chip.add_child(hb)
		_chips.add_child(chip)
	for c in _detail.get_children():
		c.queue_free()
	var tab_name: String = names[_tab]
	if tab_name == "Itens":
		_detail_items()
	elif tab_name == "Registros":
		_detail_records()
	else:
		_detail_equip(ItemDB.equip_list(NarrativeState.capitulo)[_tab])

func _detail_equip(e: Dictionary) -> void:
	_detail.add_child(_label(_spaced(e.slot), FS_PEQ, FRACO))
	_detail.add_child(ItemIcon.new().setup("eq:" + e.slot, 96))
	_detail.add_child(_label(e.nome, 17, TEXTO))
	var meta := _label("Material: %s   ·   Defesa: %d" % [e.material, e.defesa], FS_PEQ, Color(0.9, 0.7, 0.45))
	_detail.add_child(meta)
	var d := _label(e.descricao, FS, TEXTO)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = 360
	_detail.add_child(d)
	_detail.add_child(_sep())
	_detail_stats()

func _detail_stats() -> void:
	var pl := get_tree().get_first_node_in_group("jogador")
	var c: Combatant = pl.rig.combatant if pl else null
	var lines := [_spaced("Atributos"), ""]
	if c:
		lines.append("vida        %3d / %d" % [roundi(c.vida), roundi(c.vida_max)])
		lines.append("estamina    %3d / %d" % [roundi(maxf(c.estamina, 0.0)), roundi(c.max_estamina())])
		lines.append("equilíbrio  %3d" % roundi(c.equilibrio_max))
	lines.append("defesa      %3d" % ItemDB.defesa_total(NarrativeState.capitulo))
	lines.append("dano        +%d%%" % roundi(Inventory.bonus("dano") * 100))
	lines.append("estamina    +%d%%" % roundi(Inventory.bonus("estamina") * 100))
	lines.append("")
	for k in Atributos.ATRS:
		lines.append("%-11s %2d   %s" % [Atributos.NOMES[k].to_lower(), Atributos.niveis[k], Atributos.efeito(k, Atributos.niveis[k])])
	if Atributos.pontos > 0:
		lines.append("pontos      %2d   (na fogueira)" % Atributos.pontos)
	_detail.add_child(_label("\n".join(lines), FS_PEQ, FRACO))

func _detail_items() -> void:
	_detail.add_child(_label(_spaced("Itens") + "   ·   %d" % Inventory.order.size(), FS_PEQ, FRACO))
	if Inventory.order.is_empty():
		_detail.add_child(_label("— vazio —", FS, FRACO))
		return
	if _sel_item == "" or not Inventory.order.has(_sel_item):
		_sel_item = Inventory.order[0]
	var it := ItemDB.get_item(_sel_item)
	var col: Color = COR_TIPO.get(it.get("tipo"), TEXTO)
	_detail.add_child(ItemIcon.new().setup(_sel_item, 96))
	var n: int = Inventory.items.get(_sel_item, 0)
	_detail.add_child(_label(it.get("nome", _sel_item) + ("   x%d" % n if n > 1 or it.get("tipo") == ItemDB.Tipo.SUPRIMENTO else ""), 17, col))
	var meta: String = NOME_TIPO.get(it.get("tipo"), "")
	var b: Dictionary = it.get("bonus", {})
	for k in b:
		meta += "  ·  %s +%d%%" % [k, roundi(float(b[k]) * 100)]
	if it.has("cura"):
		meta += "  ·  cura (Q)"
	_detail.add_child(_label(meta, FS_PEQ, Color(0.9, 0.7, 0.45)))
	var d := _label(it.get("descricao", ""), FS, TEXTO)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = 360
	_detail.add_child(d)
	_detail.add_child(_sep())
	var all := []
	for id in Inventory.order:
		var x := ItemDB.get_item(id)
		all.append(("> " if id == _sel_item else "  ") + "%s  %s" % [x.get("glifo", "?"), x.get("nome", id)])
	_detail.add_child(_label("\n".join(all), FS_PEQ, FRACO))

func _detail_records() -> void:
	_detail.add_child(_label(_spaced("Registros"), FS_PEQ, FRACO))
	var regs: Array = NarrativeState.registros
	if regs.is_empty():
		_detail.add_child(_label("Nada ainda.", FS, FRACO))
	var start := maxi(0, regs.size() - 16)
	var lines := []
	for i in range(start, regs.size()):
		var r: Dictionary = regs[i]
		lines.append("%-14s %s" % [r.quando, r.texto])
	var l := _label("\n".join(lines), FS_PEQ, TEXTO)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 360
	_detail.add_child(l)
	_detail.add_child(_sep())
	var m := Telemetry.metrics()
	var t := [_spaced("Como Aren luta")]
	if m.is_empty():
		t.append("ainda sem combates")
	else:
		t.append("agressão     %.2f golpes/s" % m.agressao)
		t.append("paciência    %.1f s" % m.paciencia)
		t.append("esquiva/def. %.1f" % m.esquiva_vs_defesa)
	_detail.add_child(_label("\n".join(t), FS_PEQ, FRACO))

# ---------- combate: chefe, inimigos, avisos, legendas, dano, morte, nomes
func _view() -> Node:
	return get_tree().get_first_node_in_group("ascii_view")

## Posição de tela (px da HUD) de um ponto do mundo, pela câmera do filtro.
func _project(p: Vector3) -> Vector2:
	var v := _view()
	if v == null or v.cam.is_position_behind(p):
		return Vector2(-999, -999)
	var uv: Vector2 = v.cam.unproject_position(p) / Vector2(v.world_vp.size)
	return uv * _root.size

## Arredonda para a célula da grade ASCII (8×14 px), como a camada nítida pede.
func _snap(px: Vector2) -> Vector2:
	var v := _view()
	var cell: Vector2 = v.cell_px if v else Vector2(8, 14)
	return (px / cell).floor() * cell

func _build_combat() -> void:
	_boss_panel = PanelContainer.new()
	_boss_panel.add_theme_stylebox_override("panel", _frame(BG, LINHA, 8))
	_boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor(_boss_panel, 0.5, 0.0, Vector2(0, 24))
	_boss_panel.visible = false
	_root.add_child(_boss_panel)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 4)
	_boss_panel.add_child(bv)
	_boss_name = _label("", FS_PEQ, TEXTO)
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(_boss_name)
	_boss_bar = _label("", FS, Color(0.95, 0.7, 0.5))
	bv.add_child(_boss_bar)
	Events.boss_bar.connect(_on_boss_bar)

	_enemy_layer = Control.new()
	_enemy_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_enemy_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_enemy_layer)
	_root.move_child(_enemy_layer, 0)

	_sub = _label("", 16, TEXTO)
	_sub.anchor_left = 0.0
	_sub.anchor_right = 1.0
	_sub.anchor_top = 1.0
	_sub.anchor_bottom = 1.0
	_sub.offset_top = -190
	_sub.offset_bottom = -160
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.add_theme_constant_override("outline_size", 6)
	_sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_sub.modulate.a = 0.0
	_root.add_child(_sub)
	Events.subtitle.connect(_on_subtitle)

	_vignette = TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.75, 1.0])
	g.colors = PackedColorArray([Color(0.6, 0.05, 0.03, 0.0), Color(0.6, 0.05, 0.03, 0.0), Color(0.6, 0.06, 0.04, 0.3)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.05, 0.5)
	gt.width = 256
	gt.height = 144
	_vignette.texture = gt
	_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vignette.stretch_mode = TextureRect.STRETCH_SCALE
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette.modulate.a = 0.0
	_root.add_child(_vignette)
	_root.move_child(_vignette, 0)
	Events.player_damaged.connect(_on_player_damaged)

	_death = _label("", 34, Color(0.9, 0.5, 0.45))
	_death.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_death.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_death.grow_vertical = Control.GROW_DIRECTION_BOTH
	_death.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death.add_theme_constant_override("outline_size", 8)
	_death.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_death.modulate.a = 0.0
	_root.add_child(_death)
	Events.actor_died.connect(_on_actor_died)
	Events.telegraph.connect(_on_telegraph)
	Events.names_revealed.connect(_on_names)
	# faixas de cinema (golpe final)
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color(0, 0, 0, 1)
		bar.anchor_left = 0.0
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 1.0
		bar.anchor_bottom = 0.0 if top else 1.0
		bar.offset_top = 0.0 if top else 0.0
		bar.offset_bottom = 0.0
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.name = "FaixaCima" if top else "FaixaBaixo"
		_root.add_child(bar)
	Events.cinematic.connect(_on_cinematic)
	Events.story_event.connect(_on_story_event)

	var tp := PanelContainer.new()
	tp.add_theme_stylebox_override("panel", _frame(BG, LINHA, 10))
	_anchor(tp, 1.0, 0.0, Vector2(-24, 70))
	tp.visible = false
	tp.name = "Telemetria"
	_root.add_child(tp)
	_telemetry = _label("", FS_PEQ, FRACO)
	tp.add_child(_telemetry)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F10:
		var tp := _root.get_node("Telemetria") as Control
		tp.visible = not tp.visible

func _on_boss_bar(boss_name: String, frac: float) -> void:
	_boss_panel.visible = frac >= 0.0
	if frac < 0.0:
		return
	if boss_name != "":
		_boss_name.text = _spaced(boss_name)
	_boss_bar.text = _ascii_bar(frac, 64)

func _on_subtitle(speaker: String, text: String, duration: float) -> void:
	_sub.text = ("%s  —  %s" % [speaker, text]) if speaker != "" else text
	_sub.add_theme_color_override("font_color", Color(0.95, 0.72, 0.6) if speaker == "GARRAN" else (Color(0.85, 0.9, 1.0) if speaker == "AREN" else FRACO))
	if _tween_sub:
		_tween_sub.kill()
	_tween_sub = create_tween()
	_tween_sub.tween_property(_sub, "modulate:a", 1.0, 0.15)
	_tween_sub.tween_interval(maxf(duration - 0.3, 0.2))
	_tween_sub.tween_property(_sub, "modulate:a", 0.0, 0.3)

func _on_player_damaged(amount: float) -> void:
	if _tween_vig:
		_tween_vig.kill()
	_vignette.modulate.a = clampf(0.35 + amount / 60.0, 0.35, 0.8)
	_tween_vig = create_tween()
	_tween_vig.tween_property(_vignette, "modulate:a", 0.0, 0.45)

func _on_actor_died(actor: Node) -> void:
	if not actor.is_in_group("jogador"):
		return
	_death.text = _spaced("Você caiu")
	var tw := create_tween()
	tw.tween_property(_death, "modulate:a", 1.0, 0.8)
	tw.tween_interval(1.6)
	tw.tween_property(_death, "modulate:a", 0.0, 0.8)

## Aviso de golpe: um glifo pisca na célula de onde o golpe sai.
func _on_telegraph(source: Node3D, world_pos: Vector3, duration: float) -> void:
	var l := _label("!", 15, Color(1.0, 0.62, 0.25))
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	_enemy_layer.add_child(l)
	var off := world_pos - source.global_position
	_telegraphs.append([l, source, off, 0.0, duration])

func _on_names(world_pos: Vector3, names: PackedStringArray) -> void:
	for i in names.size():
		var a := TAU * float(i) / names.size()
		var p := world_pos + Vector3(cos(a) * 1.1, 0.05, sin(a) * 0.7)
		var l := _label(names[i], 12, Color(0.92, 0.84, 0.64))
		l.add_to_group("nomes_no_chao")
		l.modulate.a = 0.0
		_enemy_layer.add_child(l)
		create_tween().tween_property(l, "modulate:a", 0.9, 1.5).set_delay(0.3 + i * 0.15)
		_names.append([l, p])
	Events.subtitle.emit("", "Os nomes estavam costurados no tecido.", 3.0)

func _update_combat(delta: float) -> void:
	# barrinhas sobre inimigos feridos ou em combate (não o chefe)
	var seen := {}
	for e in get_tree().get_nodes_in_group("inimigo"):
		if e.name == "Garran" or e.is_dead():
			continue
		var c: Combatant = e.rig.combatant
		if c.vida >= c.vida_max and not e.is_in_group("em_combate"):
			continue
		var l: Label = _enemy_labels.get(e)
		if l == null:
			l = _label("", 11, Color(0.92, 0.7, 0.55))
			l.add_theme_constant_override("outline_size", 3)
			l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
			_enemy_layer.add_child(l)
			_enemy_labels[e] = l
		l.text = _ascii_bar(c.vida / c.vida_max, 12)
		var p := _snap(_project(e.global_position + Vector3(0, 1.45, 0)))
		l.position = p - Vector2(l.size.x * 0.5, 0)
		l.visible = true
		seen[e] = true
	for e in _enemy_labels.keys():
		if not seen.has(e):
			if is_instance_valid(_enemy_labels[e]):
				_enemy_labels[e].visible = false
	# avisos de golpe piscando (8 Hz), presos à célula da grade
	for i in range(_telegraphs.size() - 1, -1, -1):
		var t: Array = _telegraphs[i]
		t[3] += delta
		var l: Label = t[0]
		if t[3] > t[4] or not is_instance_valid(t[1]):
			l.queue_free()
			_telegraphs.remove_at(i)
			continue
		var src: Node3D = t[1]
		var off: Vector3 = (src.global_transform.basis * (src.global_transform.basis.inverse() * t[2]))
		l.position = _snap(_project(src.global_position + off))
		l.visible = fmod(t[3] * 8.0, 2.0) < 1.3
	# nomes no chão acompanham a câmera
	for i in range(_names.size() - 1, -1, -1):
		var n: Array = _names[i]
		if not is_instance_valid(n[0]):
			_names.remove_at(i)
			continue
		(n[0] as Label).position = _snap(_project(n[1])) - Vector2((n[0] as Label).size.x * 0.5, 0)
	_update_status()
	var tp := _root.get_node_or_null("Telemetria") as Control
	if tp and tp.visible:
		var m := Telemetry.metrics()
		var lines := [_spaced("Telemetria") + "  ·  " + Telemetry.capitulo, ""]
		for k in m:
			lines.append("%-22s %8.2f" % [k, float(m[k])])
		lines.append("")
		lines.append("em combate: %s" % ("sim" if Telemetry.in_combat else "não"))
		lines.append("garran: %s" % str(NarrativeState.get_flag("cap1.garran_fim", "—")))
		_telemetry.text = "\n".join(lines)

func _on_cinematic(on: bool) -> void:
	var h := 120.0 if on else 0.0
	var top := _root.get_node("FaixaCima") as ColorRect
	var bot := _root.get_node("FaixaBaixo") as ColorRect
	var tw := create_tween().set_ignore_time_scale(true).set_parallel(true)
	tw.tween_property(top, "offset_bottom", h, 0.5)
	tw.tween_property(bot, "offset_top", -h, 0.5)
	# a HUD de jogo some durante a cena (legendas ficam)
	for c in _root.get_children():
		if c is PanelContainer and c != _win:
			tw.tween_property(c, "modulate:a", 0.0 if on else 1.0, 0.4)

# ---------- painel narrativo (F4) e aviso de save
var _narr: Label
var _saved: Label

func _build_narrative_debug() -> void:
	var tp := PanelContainer.new()
	tp.add_theme_stylebox_override("panel", _frame(Color(0, 0, 0, 0.92), LINHA, 12))
	_anchor(tp, 0.0, 0.0, Vector2(24, 80))
	tp.visible = false
	tp.name = "Narrativa"
	_root.add_child(tp)
	_narr = _label("", FS_PEQ, TEXTO)
	tp.add_child(_narr)
	_saved = _label("", FS_PEQ, FRACO)
	_anchor(_saved, 1.0, 1.0, Vector2(-24, -120))
	_saved.modulate.a = 0.0
	_root.add_child(_saved)
	Events.game_saved.connect(func(reason):
		_saved.text = "salvo  ·  %s" % reason
		var tw := create_tween()
		tw.tween_property(_saved, "modulate:a", 1.0, 0.3)
		tw.tween_interval(1.6)
		tw.tween_property(_saved, "modulate:a", 0.0, 0.6))

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F4:
		var tp := _root.get_node("Narrativa") as Control
		tp.visible = not tp.visible
		if tp.visible:
			_fill_narrative()

## Painel de depuração narrativa (estado-narrativo.md §9): flags, log de
## escolhas, tendências por capítulo e o final que seria calculado agora.
func _fill_narrative() -> void:
	var N := NarrativeState
	var lines := [_spaced("Narrativa") + "  ·  F4", ""]
	lines.append("capítulo        %s" % N.capitulo)
	lines.append("vida de Mara    %s  (sorteada no novo jogo)" % N.mara_vida)
	lines.append("")
	lines.append(_spaced("Flags"))
	var keys := N.flags.keys()
	keys.sort()
	for k in keys:
		lines.append("  %-26s %s" % [k, str(N.flags[k])])
	if keys.is_empty():
		lines.append("  —")
	lines.append("")
	lines.append(_spaced("Escolhas"))
	for c in N.choices:
		lines.append("  %-8s %-22s %s" % [c.cap, c.id, JSON.stringify(c.pesos)])
	if N.choices.is_empty():
		lines.append("  —")
	lines.append("")
	lines.append(_spaced("Tendências") + "        imposição   fuga   presença")
	var by: Dictionary = N.tendencies_by_chapter()
	for cap in N.CAPITULOS:
		if by.has(cap):
			lines.append("  %-14s %9d %6d %10d" % [cap, by[cap].imposicao, by[cap].fuga, by[cap].presenca])
	var cur: Dictionary = N.current_pattern()
	lines.append("  %-14s %9.1f %6.1f %10.1f" % ["padrão atual", cur.imposicao, cur.fuga, cur.presenca])
	lines.append("")
	lines.append("dominante agora  %s" % N.tendencia_dominante())
	lines.append("final calculado  %s" % N.compute_ending())
	_narr.text = "\n".join(lines)

# ---------- textos do mundo e flashback
func add_world_label(l: Label) -> void:
	_enemy_layer.add_child(l)

var _flash_tint: ColorRect

func _on_story_event(kind: String, value: String) -> void:
	if kind != "efeito":
		return
	if _flash_tint == null:
		_flash_tint = ColorRect.new()
		_flash_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_flash_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flash_tint.color = Color(0.55, 0.3, 0.15, 0.0)
		_root.add_child(_flash_tint)
		_root.move_child(_flash_tint, 0)
	var tw := create_tween()
	# flashback: a cena fica cor de sépia queimada enquanto dura a lembrança
	tw.tween_property(_flash_tint, "color:a", 0.42 if value == "flashback" else 0.0, 0.8)
