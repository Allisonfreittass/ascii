## Mapa ilustrado em pergaminho (M8, pedido do usuário: "o mapa poderia ser
## mais detalhado", com referência de mapa de fantasia desenhado à mão).
## Desenha a partir dos mesmos dados da Cartography (cartografia.md §1 e §3):
##   desconhecido → papel vazio (o vazio é honesto: nada é inventado);
##   relatado     → traço pontilhado e nome entre colchetes com a fonte;
##   conhecido    → desenho a tinta: árvores, água com ondas, estrada, muralha
##                  com a cidade, ponte de tábuas, ruínas, abrigo, capela.
## O mapa antigo (ano 2, de Aren e Mara) aparece por baixo, em sépia apagada.
extends Control

const PARCH := Color(0.84, 0.75, 0.56)
const PARCH_D := Color(0.66, 0.55, 0.37)
const INK := Color(0.23, 0.16, 0.1)
const INK_SOFT := Color(0.23, 0.16, 0.1, 0.55)
const SEPIA := Color(0.52, 0.38, 0.24, 0.42)
const WATER := Color(0.42, 0.58, 0.58)
const WATER_D := Color(0.27, 0.42, 0.45)
const GRASS := Color(0.6, 0.66, 0.4)
const FOREST := Color(0.3, 0.45, 0.26)
const FOREST_D := Color(0.18, 0.3, 0.17)
const ROAD := Color(0.78, 0.66, 0.44)
const STONE := Color(0.58, 0.56, 0.52)
const ROOF := Color(0.55, 0.28, 0.2)
const RED := Color(0.66, 0.16, 0.12)
const AMBER := Color(0.95, 0.65, 0.25)
const MARGIN := 18.0

var sel: MapEntry
var _serif: SystemFont
var _serif_i: SystemFont
var _rng := RandomNumberGenerator.new()
var _cw := 8.0
var _ch := 16.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_serif = SystemFont.new()
	_serif.font_names = PackedStringArray(["Georgia", "Palatino", "Times New Roman", "Liberation Serif", "serif"])
	_serif_i = SystemFont.new()
	_serif_i.font_names = _serif.font_names
	_serif_i.font_italic = true

func render(selected: MapEntry) -> void:
	sel = selected
	queue_redraw()

# ------------------------------------------------------------------ geometria

func _area() -> Rect2:
	return Rect2(Vector2(MARGIN, MARGIN), size - Vector2(MARGIN, MARGIN) * 2.0)

## Centro de uma célula da grade da Cartography, em pixels.
func _px(c: Vector2) -> Vector2:
	var a := _area()
	return a.position + Vector2((c.x + 0.5) * _cw, (c.y + 0.5) * _ch)

func _cellset(cells: PackedVector2Array) -> Dictionary:
	var d := {}
	for c in cells:
		d[Vector2i(c)] = true
	return d

# ------------------------------------------------------------------ desenho

func _draw() -> void:
	var C := Cartography
	var a := _area()
	_cw = a.size.x / C.cols
	_ch = a.size.y / C.rows
	_rng.seed = 41
	_paper()
	# 1) o mapa antigo, por baixo
	for id in C.entries:
		var e: MapEntry = C.entries[id]
		if not e.no_mapa_antigo:
			continue
		var tipo: StringName = e.antigo_tipo if e.antigo_tipo != &"" else e.tipo
		var cells: PackedVector2Array = e.antigo_celulas if not e.antigo_celulas.is_empty() else e.celulas
		_old_shape(tipo, cells)
	# 2) o atual: primeiro as áreas (água, campo, mata), depois as linhas e os ícones
	var order := [&"campo", &"colina", &"agua", &"mata", &"estrada", &"passagem", &"muralha", &"ponte", &"ruina", &"abrigo", &"ponto", &"povoado", &"cemiterio", &"mina"]
	for tipo in order:
		for id in C.entries:
			var e: MapEntry = C.entries[id]
			if e.tipo != tipo:
				continue
			if e.conhecimento == MapEntry.Nivel.CONHECIDA:
				_known(e)
			elif e.conhecimento == MapEntry.Nivel.RELATADA:
				_reported(e)
	# 3) nomes, Aren, rosa dos ventos e moldura
	_labels()
	_aren()
	_compass(Vector2(a.position.x + 60, a.end.y - 64), 42.0)
	_cartouche()
	_border()

func _paper() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, PARCH)
	# bordas queimadas: faixas cada vez mais escuras
	for i in 14:
		var t := float(i) / 14.0
		var inset := i * 3.0
		draw_rect(r.grow(-inset), Color(PARCH_D, 0.09 * (1.0 - t)), false, 6.0)
	# manchas e grão do papel
	for i in 26:
		var p := Vector2(_rng.randf() * size.x, _rng.randf() * size.y)
		draw_circle(p, _rng.randf_range(20.0, 90.0), Color(PARCH_D, _rng.randf_range(0.04, 0.09)))
	for i in 900:
		var p := Vector2(_rng.randf() * size.x, _rng.randf() * size.y)
		draw_rect(Rect2(p, Vector2.ONE), Color(INK, _rng.randf_range(0.04, 0.12)))

## Título no alto, com filete: o papel vazio em volta é o que Aren não conhece.
func _cartouche() -> void:
	var t: String = Cartography.titulo
	var fs := 26
	var sz := _serif_i.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var c := Vector2(size.x * 0.5, 64)
	_text(c - Vector2(sz.x * 0.5, 0), t, _serif_i, fs, INK)
	var y := c.y + 14
	draw_line(Vector2(c.x - sz.x * 0.5, y), Vector2(c.x + sz.x * 0.5, y), INK_SOFT, 1.2, true)
	draw_line(Vector2(c.x - sz.x * 0.35, y + 5), Vector2(c.x + sz.x * 0.35, y + 5), Color(INK, 0.3), 1.0, true)
	for sx in [-1.0, 1.0]:
		var e := Vector2(c.x + sx * (sz.x * 0.5 + 14), c.y - 8)
		draw_circle(e, 3.0, INK_SOFT)
		draw_arc(e + Vector2(sx * 9, 0), 6.0, PI * 0.5, PI * 1.5 if sx > 0 else PI * -0.5, 8, INK_SOFT, 1.2, true)

func _border() -> void:
	var r := Rect2(Vector2.ONE * 6.0, size - Vector2.ONE * 12.0)
	draw_rect(r, INK_SOFT, false, 2.0)
	draw_rect(r.grow(-5.0), Color(INK, 0.35), false, 1.0)
	for c in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		draw_circle(c, 4.0, INK_SOFT)

# ------------------------------------------------------------------ mapa antigo

func _old_shape(tipo: StringName, cells: PackedVector2Array) -> void:
	var w := 1.2
	match tipo:
		&"estrada", &"muralha", &"passagem":
			_polyline_cells(cells, SEPIA, 2.0, true)
		&"agua":
			_outline_cells(_cellset(cells), SEPIA, w)
		&"povoado":
			_outline_cells(_cellset(cells), SEPIA, w)
			var ctr := _center(cells)
			for k in 5:
				var p := ctr + Vector2(_rng.randf_range(-40, 40), _rng.randf_range(-22, 22))
				_house(p, 9.0, Color(0, 0, 0, 0), SEPIA)
		&"ponte":
			_bridge(cells, SEPIA, true)
		_:
			_outline_cells(_cellset(cells), SEPIA, w)

# ------------------------------------------------------------------ conhecido

func _known(e: MapEntry) -> void:
	match e.tipo:
		&"campo":
			_fill_cells(e.celulas, Color(GRASS, 0.35))
			for c in e.celulas:
				if _rng.randf() < 0.18:
					_tuft(_px(c) + Vector2(_rng.randf_range(-3, 3), _rng.randf_range(-4, 4)))
		&"agua":
			_water(e.celulas)
		&"colina":
			_fill_cells(e.celulas, Color(0.66, 0.6, 0.4, 0.5))
			_outline_cells(_cellset(e.celulas), Color(INK, 0.6), 1.2)
			for c in e.celulas:
				var ci := Vector2i(c)
				if (ci.x * 5 + ci.y * 3) % 4 == 0:
					_hill(_px(c) + Vector2(_rng.randf_range(-3, 3), _rng.randf_range(-3, 3)), _rng.randf_range(9.0, 13.0))
		&"mata":
			_fill_cells(e.celulas, Color(FOREST, 0.3))
			var cs := e.celulas
			for c in cs:
				var cx := int(c.x)
				var cy := int(c.y)
				if (cx + cy * 3) % 2 == 0 and _rng.randf() < 0.85:
					_tree(_px(c) + Vector2(_rng.randf_range(-4, 4), _rng.randf_range(-5, 3)), _rng.randf_range(6.5, 9.5))
		&"estrada":
			_road(e.celulas)
		&"passagem":
			_stones(e.celulas)
		&"muralha":
			_wall(e.celulas, e.id == &"cidade")
		&"ponte":
			_bridge(e.celulas, INK, false)
		&"ruina":
			_ruins(e.celulas)
		&"abrigo":
			_camp(_center(e.celulas))
		&"ponto":
			_chapel(_center(e.celulas))
		&"cemiterio":
			var cc := _center(e.celulas)
			for k in 6:
				var q := cc + Vector2(-10 + (k % 3) * 10, -4 + (k / 3) * 9)
				draw_line(q + Vector2(0, -6), q + Vector2(0, 5), INK, 1.4, true)
				draw_line(q + Vector2(-3, -2), q + Vector2(3, -2), INK, 1.4, true)
		&"mina":
			var mc := _center(e.celulas)
			draw_arc(mc, 7.0, PI, TAU, 10, INK, 1.6, true)
			draw_rect(Rect2(mc + Vector2(-5, -6), Vector2(10, 6)), Color(INK, 0.85))
			draw_rect(Rect2(mc + Vector2(-9, 2), Vector2(18, 5)), WATER)
		&"povoado":
			var ctr := _center(e.celulas)
			for k in 6:
				_house(ctr + Vector2(_rng.randf_range(-36, 36), _rng.randf_range(-18, 18)), 10.0, ROOF, INK)

func _reported(e: MapEntry) -> void:
	var cells := e.celulas
	for i in cells.size():
		if i % 2 == 0:
			draw_circle(_px(cells[i]), 2.2, INK_SOFT)

# ------------------------------------------------------------------ peças

func _center(cells: PackedVector2Array) -> Vector2:
	var s := Vector2.ZERO
	for c in cells:
		s += _px(c)
	return s / maxf(cells.size(), 1)

## Mancha de tinta: círculos sobrepostos nas células (borda recortada, sem
## costura de grade). A cor é opaca, misturada ao papel.
func _fill_cells(cells: PackedVector2Array, col: Color) -> void:
	var opaque := PARCH.lerp(Color(col, 1.0), col.a)
	var r := maxf(_cw, _ch) * 0.62
	for c in cells:
		draw_circle(_px(c), r, opaque)

## Contorno de uma área: borda das células sem vizinho do mesmo conjunto,
## com um tremor leve de traço à mão.
func _outline_cells(set: Dictionary, col: Color, w: float, out := 0.0) -> void:
	var dirs := [[Vector2i(1, 0), Vector2(0.5, -0.5), Vector2(0.5, 0.5)], [Vector2i(-1, 0), Vector2(-0.5, -0.5), Vector2(-0.5, 0.5)],
		[Vector2i(0, 1), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)], [Vector2i(0, -1), Vector2(-0.5, -0.5), Vector2(0.5, -0.5)]]
	for k in set:
		var c: Vector2i = k
		var p := _px(Vector2(c))
		for d in dirs:
			if set.has(c + d[0]):
				continue
			var nrm := Vector2(d[0])
			# a borda da área fica no meio entre a célula e o vizinho vazio (círculos da mancha)
			var push := nrm * (Vector2(_cw, _ch) * 0.12 + Vector2.ONE * out)
			var a: Vector2 = p + Vector2((d[1] as Vector2).x * _cw, (d[1] as Vector2).y * _ch) + push
			var b: Vector2 = p + Vector2((d[2] as Vector2).x * _cw, (d[2] as Vector2).y * _ch) + push
			# traço à mão: 3 pedaços com tremor contínuo (mesmo ruído nas pontas)
			var prev := a + nrm * _wob(a)
			for sgm in range(1, 4):
				var q := a.lerp(b, sgm / 3.0)
				var cur := q + nrm * _wob(q)
				draw_line(prev, cur, col, w, true)
				prev = cur

func _wob(p: Vector2) -> float:
	return sin(p.x * 0.23 + p.y * 0.11) * 1.8 + sin(p.x * 0.07 - p.y * 0.19) * 1.6

func _water(cells: PackedVector2Array) -> void:
	var set := _cellset(cells)
	_fill_cells(cells, Color(WATER, 0.8))
	# linhas da costa repetidas para fora, cada vez mais fracas (como nos mapas à mão)
	_outline_cells(set, Color(WATER_D, 0.35), 1.0, 9.0)
	_outline_cells(set, Color(WATER_D, 0.55), 1.0, 5.0)
	_outline_cells(set, INK, 1.6)
	# ondinhas
	for c in cells:
		var ci := Vector2i(c)
		if (ci.x * 7 + ci.y * 5) % 9 != 0:
			continue
		var p := _px(c)
		for k in 2:
			var o := p + Vector2(k * 7.0 - 3.5, k * 3.0)
			draw_arc(o, 3.5, PI * 1.1, PI * 1.9, 5, Color(WATER_D, 0.9), 1.1, true)

## Morrinho desenhado: arco com hachuras do lado da sombra.
func _hill(p: Vector2, w: float) -> void:
	var pts := PackedVector2Array()
	for i in 9:
		var t := float(i) / 8.0
		pts.append(p + Vector2(lerpf(-w, w, t), -sin(t * PI) * w * 0.7))
	var fill := pts.duplicate()
	fill.append(p + Vector2(w, 0))
	fill.append(p + Vector2(-w, 0))
	draw_colored_polygon(fill, Color(0.72, 0.66, 0.46))
	draw_polyline(pts, INK, 1.3, true)
	for k in 4:
		var x := w * (0.15 + k * 0.2)
		var top := -sin((x / w * 0.5 + 0.5) * PI) * w * 0.7
		draw_line(p + Vector2(x, top + 2.0), p + Vector2(x - 2.0, -1.0), Color(INK, 0.5), 1.0, true)

func _tuft(p: Vector2) -> void:
	var g := Color(0.36, 0.42, 0.22, 0.8)
	draw_line(p, p + Vector2(-2, -4), g, 1.0, true)
	draw_line(p, p + Vector2(0, -5), g, 1.0, true)
	draw_line(p, p + Vector2(2, -4), g, 1.0, true)

func _tree(p: Vector2, r: float) -> void:
	draw_line(p + Vector2(0, r * 0.4), p + Vector2(0, r * 1.15), INK, 1.4, true)
	draw_circle(p + Vector2(1.2, 1.2), r, Color(FOREST_D, 0.9))
	draw_circle(p, r, FOREST)
	draw_circle(p + Vector2(-r * 0.3, -r * 0.35), r * 0.45, FOREST.lightened(0.15))
	draw_arc(p, r, 0, TAU, 14, INK, 1.1, true)

func _polyline_cells(cells: PackedVector2Array, col: Color, w: float, dashed := false) -> void:
	if cells.size() < 2:
		return
	var pts := PackedVector2Array()
	for c in cells:
		pts.append(_px(c))
	if dashed:
		for i in range(0, pts.size() - 1, 2):
			draw_line(pts[i], pts[i + 1], col, w, true)
	else:
		draw_polyline(pts, col, w, true)

## Estrada: faixa de terra com margens a tinta e pedrinhas.
func _road(cells: PackedVector2Array) -> void:
	if cells.size() < 2:
		return
	var pts := PackedVector2Array()
	for i in cells.size():
		var p := _px(cells[i])
		pts.append(p + Vector2(sin(i * 0.7) * 1.5, 0))
	draw_polyline(pts, INK, 8.0, true)
	draw_polyline(pts, ROAD, 5.6, true)
	for i in range(0, pts.size(), 3):
		draw_circle(pts[i] + Vector2(_rng.randf_range(-1.5, 1.5), _rng.randf_range(-1.5, 1.5)), 0.9, Color(INK, 0.5))

func _stones(cells: PackedVector2Array) -> void:
	for i in cells.size():
		if i % 2 == 0:
			var p := _px(cells[i])
			draw_circle(p, 3.0, STONE)
			draw_arc(p, 3.0, 0, TAU, 8, INK, 1.0, true)

## Muralha com ameias e torres; se é a cidade, casas e torres atrás dela.
func _wall(cells: PackedVector2Array, city: bool) -> void:
	if cells.size() < 2:
		return
	var a := _px(cells[0])
	var b := _px(cells[cells.size() - 1])
	if city:
		# a cidade atrás da muralha (ao norte): casas, uma torre e a catedral partida
		_rng.seed = 77
		for k in 22:
			var t := _rng.randf()
			var p := a.lerp(b, t) + Vector2(_rng.randf_range(-4, 4), -_rng.randf_range(12, 46))
			_house(p, _rng.randf_range(8.0, 11.0), ROOF.darkened(_rng.randf_range(0.0, 0.25)), INK)
		_tower(a.lerp(b, 0.36) + Vector2(0, -50), 1.2)
		_tower(a.lerp(b, 0.82) + Vector2(0, -34), 0.9)
		_rng.seed = 41
	draw_line(a, b, INK, 7.0, true)
	draw_line(a, b, STONE, 4.4, true)
	var n := int(a.distance_to(b) / 9.0)
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		draw_rect(Rect2(p + Vector2(-2.2, -6.5), Vector2(4.4, 3.5)), STONE)
		draw_rect(Rect2(p + Vector2(-2.2, -6.5), Vector2(4.4, 3.5)), INK, false, 1.0)
	# portão no meio
	var g := a.lerp(b, 0.5)
	draw_rect(Rect2(g + Vector2(-7, -10), Vector2(14, 14)), STONE)
	draw_rect(Rect2(g + Vector2(-7, -10), Vector2(14, 14)), INK, false, 1.2)
	draw_arc(g + Vector2(0, 4), 4.0, PI, TAU, 8, INK, 2.0, true)

func _tower(p: Vector2, s: float) -> void:
	var w := 9.0 * s
	var h := 26.0 * s
	draw_rect(Rect2(p + Vector2(-w * 0.5, -h), Vector2(w, h)), STONE.darkened(0.08))
	draw_rect(Rect2(p + Vector2(-w * 0.5, -h), Vector2(w, h)), INK, false, 1.1)
	var roof := PackedVector2Array([p + Vector2(-w * 0.65, -h), p + Vector2(0, -h - 12.0 * s), p + Vector2(w * 0.65, -h)])
	draw_colored_polygon(roof, ROOF.darkened(0.2))
	roof.append(roof[0])
	draw_polyline(roof, INK, 1.1, true)
	draw_rect(Rect2(p + Vector2(-1.2, -h * 0.65), Vector2(2.4, 4.0)), INK)

func _house(p: Vector2, s: float, roof_col: Color, ink: Color) -> void:
	var body := Rect2(p + Vector2(-s * 0.5, -s * 0.55), Vector2(s, s * 0.55))
	if roof_col.a > 0.0:
		draw_rect(body, Color(0.86, 0.8, 0.66))
	draw_rect(body, ink, false, 1.0)
	var roof := PackedVector2Array([p + Vector2(-s * 0.62, -s * 0.55), p + Vector2(0, -s * 1.05), p + Vector2(s * 0.62, -s * 0.55)])
	if roof_col.a > 0.0:
		draw_colored_polygon(roof, roof_col)
	roof.append(roof[0])
	draw_polyline(roof, ink, 1.0, true)

## Ponte: tabuleiro de pedra sobre a água, na direção do maior lado.
func _bridge(cells: PackedVector2Array, ink: Color, old: bool) -> void:
	if cells.is_empty():
		return
	var mn := _px(cells[0])
	var mx := mn
	for c in cells:
		var p := _px(c)
		mn = mn.min(p)
		mx = mx.max(p)
	var r := Rect2(mn - Vector2(_cw, _ch) * 0.5, mx - mn + Vector2(_cw, _ch))
	if not old:
		draw_rect(r, STONE.lightened(0.1))
		var vertical := r.size.y > r.size.x
		var n := int((r.size.y if vertical else r.size.x) / 5.0)
		for i in n:
			var t := (i + 0.5) / n
			if vertical:
				var y := lerpf(r.position.y, r.end.y, t)
				draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(INK, 0.35), 1.0)
			else:
				var x := lerpf(r.position.x, r.end.x, t)
				draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(INK, 0.35), 1.0)
	draw_rect(r, ink, false, 1.6 if not old else 1.0)

func _ruins(cells: PackedVector2Array) -> void:
	var c := _center(cells)
	for k in 4:
		var p := c + Vector2(_rng.randf_range(-8, 8), _rng.randf_range(-24, 24))
		var w := _rng.randf_range(6, 11)
		var h := _rng.randf_range(4, 9)
		draw_rect(Rect2(p, Vector2(w, h)), STONE)
		draw_line(p, p + Vector2(w, 0), INK, 1.0)
		draw_line(p, p + Vector2(0, h), INK, 1.0)
		draw_line(p + Vector2(w, 0), p + Vector2(w * 0.7, h * 0.4), INK, 1.0)

func _camp(p: Vector2) -> void:
	var tent := PackedVector2Array([p + Vector2(-9, 4), p + Vector2(0, -9), p + Vector2(9, 4)])
	draw_colored_polygon(tent, Color(0.76, 0.66, 0.48))
	tent.append(tent[0])
	draw_polyline(tent, INK, 1.2, true)
	draw_line(p + Vector2(0, -9), p + Vector2(0, 4), INK, 1.0)
	draw_circle(p + Vector2(13, 2), 2.6, AMBER)
	draw_arc(p + Vector2(13, 2), 4.0, PI * 1.1, PI * 1.9, 6, RED, 1.0, true)

func _chapel(p: Vector2) -> void:
	_house(p + Vector2(-3, 4), 16.0, ROOF.darkened(0.1), INK)
	draw_rect(Rect2(p + Vector2(5, -14), Vector2(6, 14)), Color(0.86, 0.8, 0.66))
	draw_rect(Rect2(p + Vector2(5, -14), Vector2(6, 14)), INK, false, 1.0)
	draw_line(p + Vector2(8, -21), p + Vector2(8, -14), INK, 1.3)
	draw_line(p + Vector2(5.5, -18.5), p + Vector2(10.5, -18.5), INK, 1.3)

# ------------------------------------------------------------------ texto e marcas

func _text(p: Vector2, t: String, font: Font, fs: int, col: Color) -> Vector2:
	var sz := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string_outline(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(PARCH, 0.85))
	draw_string(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	return sz

func _labels() -> void:
	var C := Cartography
	for id in C.entries:
		var e: MapEntry = C.entries[id]
		if e.rotulo.x < 0:
			continue
		var p := _px(e.rotulo) + Vector2(-_cw * 0.5, _ch * 0.3)
		var hl: bool = e == sel
		var shown := false
		if e.conhecimento == MapEntry.Nivel.CONHECIDA:
			var sz := _text(p, e.nome, _serif, 15, RED if hl else INK)
			if hl:
				draw_arc(p + Vector2(sz.x * 0.5, -5), sz.x * 0.6 + 6, 0, TAU, 32, Color(RED, 0.7), 1.4, true)
			shown = true
		elif e.conhecimento == MapEntry.Nivel.RELATADA:
			var fonte: String = {"npc:soldado": "disse o soldado"}.get(String(e.fonte), String(e.fonte))
			_text(p, "[%s — %s]" % [e.nome, fonte], _serif_i, 13, RED if hl else Color(INK, 0.75))
			shown = true
		if e.no_mapa_antigo and (e.conhecimento < MapEntry.Nivel.CONHECIDA or (e.antigo_nome != "" and e.antigo_nome != e.nome)):
			var old_name: String = e.antigo_nome if e.antigo_nome != "" else e.nome
			_text(p + Vector2(0, 15 if shown else 0), old_name, _serif_i, 12, Color(0.5, 0.36, 0.22, 0.85))

func _aren() -> void:
	var pl := get_tree().get_first_node_in_group("jogador") as Node3D
	if pl == null:
		return
	var p := _px(Vector2(Cartography.to_cell(pl.global_position)))
	draw_circle(p, 7.0, Color(RED, 0.18))
	draw_line(p + Vector2(-5, -5), p + Vector2(5, 5), RED, 2.4, true)
	draw_line(p + Vector2(5, -5), p + Vector2(-5, 5), RED, 2.4, true)

func _compass(c: Vector2, r: float) -> void:
	draw_circle(c, r * 0.95, Color(PARCH.lightened(0.08), 0.8))
	draw_arc(c, r * 0.95, 0, TAU, 40, INK_SOFT, 1.2, true)
	draw_arc(c, r * 0.8, 0, TAU, 40, Color(INK, 0.3), 1.0, true)
	for k in 8:
		var ang := k * TAU / 8.0 - PI * 0.5
		var long := k % 2 == 0
		var tip := c + Vector2(cos(ang), sin(ang)) * r * (0.92 if long else 0.55)
		var side := Vector2(cos(ang + PI * 0.5), sin(ang + PI * 0.5)) * r * (0.12 if long else 0.08)
		var tri := PackedVector2Array([c + side, tip, c - side])
		draw_colored_polygon(tri, RED if k == 0 else (INK if long else Color(INK, 0.55)))
	draw_circle(c, 3.0, INK)
	_text(c + Vector2(-5, -r - 4), "N", _serif, 14, INK)
