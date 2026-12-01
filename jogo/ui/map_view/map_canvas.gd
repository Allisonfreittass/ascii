## Carta do cartógrafo (pedido do usuário: "o mapa precisa parecer um mapa de
## cartógrafo, já que o Aren era um cartógrafo"). Desenhada a partir dos dados
## da Cartography (cartografia.md §1 e §3), mas sem cara de grade:
##   - as áreas (água, mata, campo, colina, povoado) viram contornos orgânicos:
##     a grade de células é suavizada, ganha um tremor de ruído preso ao papel
##     e é traçada em curvas de nível (marching squares);
##   - a água tem as linhas de costa repetidas para fora, como nas cartas à mão;
##   - mata é árvore desenhada uma a uma (copa redonda e pinheiro), colina é
##     monte com hachura do lado da sombra, campo é tufo de capim, estrada é
##     curva suave;
##   - moldura graduada, rosa dos ventos de 16 pontas, escala em passos, faixa
##     com o título e a assinatura de Aren.
## Desconhecido continua papel vazio; relatado, contorno pontilhado e o nome
## entre colchetes com a fonte; o mapa antigo (ano 2), traço de lápis sépia.
##
## Desde o §11, a região que tem pintura (jogo/pintados/) mostra a pintura,
## revelada pelo que Aren conhece e por onde ele andou (painted_maps.gd e
## painted_reveal.gdshader); os nomes e a agulha de Aren vão por cima.
extends Control

const Painted := preload("res://ui/map_view/painted_maps.gd")
const REVEAL := preload("res://ui/map_view/painted_reveal.gdshader")
const MASK_DIV := 4

const INK := Color(0.2, 0.13, 0.07)
const INK_SOFT := Color(0.2, 0.13, 0.07, 0.55)
const PARCH := Color(0.86, 0.77, 0.58)
const SEPIA := Color(0.55, 0.38, 0.22, 0.5)
const WATER := Color(0.5, 0.63, 0.6)
const WATER_D := Color(0.24, 0.38, 0.4)
const GRASS := Color(0.62, 0.66, 0.42)
const FOREST := Color(0.36, 0.48, 0.28)
const FOREST_L := Color(0.5, 0.6, 0.34)
const FOREST_D := Color(0.18, 0.28, 0.15)
const HILL := Color(0.74, 0.64, 0.44)
const ROAD := Color(0.8, 0.68, 0.46)
const STONE := Color(0.64, 0.6, 0.54)
const ROOF := Color(0.6, 0.3, 0.2)
const RED := Color(0.64, 0.12, 0.08)
const AMBER := Color(0.95, 0.65, 0.25)
const SUB := 3            # subdivisões por célula no traçado dos contornos
const PASSO := 0.75       # metros por passo (escala)

## Onde a carta é desenhada: o controle inteiro (map_view o põe à esquerda da
## tela e recorta o que passa da moldura).
var map_rect := Rect2(0, 0, 1340, 960)
var sel: MapEntry
var _serif: SystemFont
var _serif_i: SystemFont
var _rng := RandomNumberGenerator.new()
var _cw := 8.0
var _ch := 16.0
var _origin := Vector2.ZERO
var _cache := {}          # chave → {"tris", "lines"} (contornos já traçados)
var _cache_key := ""
var _paint: TextureRect       # a pintura (atrás do que _draw desenha)
var _pregion := ""
var _pinfo: Dictionary
var _warp
var _pscale := 1.0
var _porigin := Vector2.ZERO
## Mostrando o mapa antigo (tecla A na tela do mapa).
var antigo := false
var _ptex := ""
var _psize := Vector2.ONE     # tamanho da pintura de hoje (a amarração é nela)
## Para testes: quanto da pintura está à vista (0..1) e se ela está em uso.
var painted_on := false
var revealed := 0.0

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

## A carta guarda a proporção do mundo (uma carta de verdade não estica).
func _layout() -> void:
	var C := Cartography
	var w: Rect2 = C.world_rect
	var inner := map_rect.grow(-40.0)
	var s := minf(inner.size.x / w.size.x, inner.size.y / w.size.y)
	var size_px := w.size * s
	_origin = inner.position + (inner.size - size_px) * 0.5
	_cw = w.size.x / C.cols * s
	_ch = w.size.y / C.rows * s
	var key := "%s|%d|%d|%.1f" % [C.regiao, C.cols, C.rows, s]
	if key != _cache_key:
		_cache.clear()
		_cache_key = key

## Ponto em espaço de célula (centro da célula i em i + 0,5) → pixel.
func _q2px(q: Vector2) -> Vector2:
	return _origin + Vector2(q.x * _cw, q.y * _ch)

func _px(c: Vector2) -> Vector2:
	return _q2px(c + Vector2(0.5, 0.5))

func _px2q(p: Vector2) -> Vector2:
	return Vector2((p.x - _origin.x) / _cw, (p.y - _origin.y) / _ch)

# ------------------------------------------------------------------ ruído

static func _h(ix: int, iz: int, sd: int) -> float:
	var n := (ix * 374761393 + iz * 668265263 + sd * 982451653) & 0x7fffffff
	n = (n ^ (n >> 13)) * 1274126177 & 0x7fffffff
	return float(n & 0xffff) / 65535.0

static func _vn(q: Vector2, sd: int) -> float:
	var i := Vector2i(floori(q.x), floori(q.y))
	var f := q - Vector2(i)
	f = f * f * (Vector2(3, 3) - 2.0 * f)
	var a := lerpf(_h(i.x, i.y, sd), _h(i.x + 1, i.y, sd), f.x)
	var b := lerpf(_h(i.x, i.y + 1, sd), _h(i.x + 1, i.y + 1, sd), f.x)
	return lerpf(a, b, f.y)

## Tremor de traço à mão, preso ao papel (em pixels).
func _wob(p: Vector2) -> float:
	return (_vn(p * 0.035, 5) - 0.5) * 0.32 + (_vn(p * 0.11, 6) - 0.5) * 0.12

# ------------------------------------------------------------------ campo e contornos

## Campo suavizado de um conjunto de células: 1 dentro, 0 fora, borrado.
func _field(cells: PackedVector2Array) -> Dictionary:
	var C := Cartography
	var pad := 14
	var w := C.cols + pad * 2
	var h := C.rows + pad * 2
	var g := PackedFloat32Array()
	g.resize(w * h)
	var mn := Vector2i(1 << 20, 1 << 20)
	var mx := Vector2i(-(1 << 20), -(1 << 20))
	var put := func(ci: Vector2i) -> void:
		g[(ci.y + pad) * w + ci.x + pad] = 1.0
	for c in cells:
		var ci := Vector2i(c)
		put.call(ci)
		mn = Vector2i(mini(mn.x, ci.x), mini(mn.y, ci.y))
		mx = Vector2i(maxi(mx.x, ci.x), maxi(mx.y, ci.y))
		# área que toca a borda da região continua para fora (o mar não
		# termina em linha reta: segue até a moldura, que recorta)
		var ext := [[ci.x == 0, Vector2i(-1, 0)], [ci.x == C.cols - 1, Vector2i(1, 0)], [ci.y == 0, Vector2i(0, -1)], [ci.y == C.rows - 1, Vector2i(0, 1)]]
		for ex in ext:
			if ex[0]:
				for k in range(1, pad - 1):
					var o: Vector2i = ci + (ex[1] as Vector2i) * k
					put.call(o)
					mn = Vector2i(mini(mn.x, o.x), mini(mn.y, o.y))
					mx = Vector2i(maxi(mx.x, o.x), maxi(mx.y, o.y))
		if (ci.x == 0 or ci.x == C.cols - 1) and (ci.y == 0 or ci.y == C.rows - 1):
			var sx := -1 if ci.x == 0 else 1
			var sy := -1 if ci.y == 0 else 1
			for kx in range(1, pad - 1):
				for ky in range(1, pad - 1):
					put.call(ci + Vector2i(sx * kx, sy * ky))
	for _it in 3:
		var o := PackedFloat32Array()
		o.resize(w * h)
		for y in range(1, h - 1):
			for x in range(1, w - 1):
				var s := g[y * w + x] * 4.0
				s += (g[y * w + x - 1] + g[y * w + x + 1] + g[(y - 1) * w + x] + g[(y + 1) * w + x]) * 2.0
				s += g[(y - 1) * w + x - 1] + g[(y - 1) * w + x + 1] + g[(y + 1) * w + x - 1] + g[(y + 1) * w + x + 1]
				o[y * w + x] = s / 16.0
		g = o
	# áreas finas (um rio de uma célula) não podem sumir no borrão: a própria
	# célula continua acima do nível do contorno
	for c in cells:
		var ci2 := Vector2i(c)
		var ix2 := (ci2.y + pad) * w + ci2.x + pad
		g[ix2] = maxf(g[ix2], 0.78)
	return {"g": g, "w": w, "h": h, "pad": pad, "mn": mn, "mx": mx}

## Valor do campo num ponto (espaço de célula), com o tremor do papel.
func _fval(f: Dictionary, q: Vector2, wobble := true) -> float:
	var g: PackedFloat32Array = f.g
	var w: int = f.w
	var h: int = f.h
	var pad: int = f.pad
	if wobble:
		# o traço do cartógrafo não segue a grade: o ponto é deslocado por um
		# ruído largo preso ao papel (até ~22 px), e a borda vira curva
		var pp := _q2px(q)
		var wv := Vector2(_vn(pp * 0.004, 13) - 0.5, _vn(pp * 0.004 + Vector2(31.0, 7.0), 17) - 0.5) * 50.0
		wv += Vector2(_vn(pp * 0.02, 19) - 0.5, _vn(pp * 0.02 + Vector2(5.0, 3.0), 23) - 0.5) * 10.0
		q += Vector2(wv.x / _cw, wv.y / _ch)
	var x := q.x - 0.5 + pad
	var y := q.y - 0.5 + pad
	var ix := clampi(floori(x), 0, w - 2)
	var iy := clampi(floori(y), 0, h - 2)
	var tx := clampf(x - ix, 0.0, 1.0)
	var ty := clampf(y - iy, 0.0, 1.0)
	var v := lerpf(lerpf(g[iy * w + ix], g[iy * w + ix + 1], tx), lerpf(g[(iy + 1) * w + ix], g[(iy + 1) * w + ix + 1], tx), ty)
	if wobble:
		v += _wob(_q2px(q))
	return v

## Marching squares: triângulos da área (v >= nível) e os segmentos da borda.
func _contour(f: Dictionary, level: float, want_fill: bool) -> Dictionary:
	var mn: Vector2i = f.mn
	var mx: Vector2i = f.mx
	var x0 := float(mn.x - 2)
	var y0 := float(mn.y - 2)
	var nx := (mx.x - mn.x + 5) * SUB
	var ny := (mx.y - mn.y + 5) * SUB
	var vals := PackedFloat32Array()
	vals.resize((nx + 1) * (ny + 1))
	for j in ny + 1:
		for i in nx + 1:
			vals[j * (nx + 1) + i] = _fval(f, Vector2(x0 + float(i) / SUB, y0 + float(j) / SUB))
	var tris := PackedVector2Array()
	var lines := PackedVector2Array()
	for j in ny:
		for i in nx:
			var q := [Vector2(x0 + float(i) / SUB, y0 + float(j) / SUB), Vector2(x0 + float(i + 1) / SUB, y0 + float(j) / SUB),
				Vector2(x0 + float(i + 1) / SUB, y0 + float(j + 1) / SUB), Vector2(x0 + float(i) / SUB, y0 + float(j + 1) / SUB)]
			var v := [vals[j * (nx + 1) + i], vals[j * (nx + 1) + i + 1], vals[(j + 1) * (nx + 1) + i + 1], vals[(j + 1) * (nx + 1) + i]]
			var inside := 0
			for k in 4:
				if v[k] >= level:
					inside += 1
			if inside == 0:
				continue
			if inside == 4:
				if want_fill:
					var a := _q2px(q[0])
					var b := _q2px(q[1])
					var c := _q2px(q[2])
					var d := _q2px(q[3])
					tris.append_array([a, b, c, a, c, d])
				continue
			var poly := PackedVector2Array()
			var cross := PackedVector2Array()
			for k in 4:
				var k2 := (k + 1) % 4
				var va: float = v[k]
				var vb: float = v[k2]
				if va >= level:
					poly.append(_q2px(q[k]))
				if (va >= level) != (vb >= level):
					var t := (level - va) / (vb - va)
					var e := _q2px((q[k] as Vector2).lerp(q[k2], t))
					poly.append(e)
					cross.append(e)
			if cross.size() >= 2:
				lines.append(cross[0])
				lines.append(cross[1])
			if cross.size() >= 4:
				lines.append(cross[2])
				lines.append(cross[3])
			if want_fill and poly.size() >= 3:
				for k in range(1, poly.size() - 1):
					tris.append_array([poly[0], poly[k], poly[k + 1]])
	return {"tris": tris, "lines": lines}

## Contorno com cache (as células de uma entrada não mudam).
func _shape(key: String, cells: PackedVector2Array, level: float, fill: bool) -> Dictionary:
	var k := "%s@%.2f%s" % [key, level, "f" if fill else ""]
	if not _cache.has(k):
		var fk := "campo:" + key
		if not _cache.has(fk):
			_cache[fk] = _field(cells)
		_cache[k] = _contour(_cache[fk], level, fill)
	return _cache[k]

func _fieldof(key: String, cells: PackedVector2Array) -> Dictionary:
	var fk := "campo:" + key
	if not _cache.has(fk):
		_cache[fk] = _field(cells)
	return _cache[fk]

func _fill(tris: PackedVector2Array, col: Color) -> void:
	if tris.is_empty():
		return
	var idx := PackedInt32Array()
	idx.resize(tris.size())
	for i in tris.size():
		idx[i] = i
	var cols := PackedColorArray()
	cols.resize(tris.size())
	cols.fill(col)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, tris, cols)

func _stroke(lines: PackedVector2Array, col: Color, w: float, dashed := false) -> void:
	if lines.is_empty():
		return
	if not dashed:
		draw_multiline(lines, col, w, true)
		return
	var d := PackedVector2Array()
	for i in range(0, lines.size() - 1, 2):
		var m: Vector2 = (lines[i] + lines[i + 1]) * 0.5
		if fmod(m.x * 0.7 + m.y * 0.43, 9.0) < 5.0:
			d.append(lines[i])
			d.append(lines[i + 1])
	if not d.is_empty():
		draw_multiline(d, col, w, true)

# ------------------------------------------------------------------ desenho

func _draw() -> void:
	var C := Cartography
	map_rect = Rect2(Vector2.ZERO, size)
	_layout()
	painted_on = Painted.has(C.regiao)
	if _paint:
		_paint.visible = painted_on
	if painted_on:
		_draw_painted()
		return
	_rng.seed = 41
	# 1) o mapa antigo, a lápis sépia, por baixo e um pouco desencontrado
	for id in C.entries:
		var e: MapEntry = C.entries[id]
		if not e.no_mapa_antigo:
			continue
		var tipo: StringName = e.antigo_tipo if e.antigo_tipo != &"" else e.tipo
		var cells: PackedVector2Array = e.antigo_celulas if not e.antigo_celulas.is_empty() else e.celulas
		_old_shape("antigo:" + String(id), tipo, cells)
	# 2) o atual: áreas de baixo para cima, depois linhas e ícones
	var order := [&"campo", &"colina", &"agua", &"povoado", &"mata", &"estrada", &"passagem", &"muralha", &"ponte", &"ruina", &"abrigo", &"ponto", &"cemiterio", &"mina", &"combate"]
	for tipo in order:
		for id in C.entries:
			var e: MapEntry = C.entries[id]
			if e.tipo != tipo:
				continue
			if e.conhecimento == MapEntry.Nivel.CONHECIDA:
				_known(e)
			elif e.conhecimento == MapEntry.Nivel.RELATADA:
				_reported(e)
	_labels()
	_aren()
	_frame()
	_compass(Vector2(map_rect.end.x - 110, map_rect.position.y + 120), 62.0)
	_scale_bar(Vector2(map_rect.end.x - 420, map_rect.end.y - 62))
	_cartouche()
	_signature()

# ------------------------------------------------------------------ mapa antigo

func _old_shape(key: String, tipo: StringName, cells: PackedVector2Array) -> void:
	var shift := Vector2(3, -2)
	match tipo:
		&"estrada", &"muralha", &"passagem":
			var pts := _smooth_path(cells)
			for i in pts.size():
				pts[i] += shift
			if pts.size() >= 2:
				_dashed_poly(pts, SEPIA, 1.6, 6.0, 4.0)
		_:
			var sh := _shape(key, cells, 0.45, false)
			var ln: PackedVector2Array = sh.lines.duplicate()
			for i in ln.size():
				ln[i] += shift
			_stroke(ln, SEPIA, 1.2)
			if tipo == &"povoado":
				var ctr := _center(cells) + shift
				for k in 5:
					_house(ctr + Vector2(_rng.randf_range(-30, 30), _rng.randf_range(-16, 16)), 9.0, Color(0, 0, 0, 0), SEPIA)

# ------------------------------------------------------------------ conhecido

func _known(e: MapEntry) -> void:
	var key := String(e.id)
	match e.tipo:
		&"campo":
			var sh := _shape(key, e.celulas, 0.42, true)
			_fill(sh.tris, PARCH.lerp(GRASS, 0.28))
			_stroke(sh.lines, Color(INK, 0.25), 1.0, true)
			_scatter(e, 15.0, 0.5, func(p: Vector2, r: float): _tuft(p, r), 0.55)
		&"agua":
			_water(e)
		&"colina":
			var sh2 := _shape(key, e.celulas, 0.42, true)
			_fill(sh2.tris, PARCH.lerp(HILL, 0.45))
			_stroke(sh2.lines, Color(INK, 0.45), 1.1)
			_scatter(e, 30.0, 0.55, func(p: Vector2, r: float): _mountain(p, r), 1.0, true)
		&"mata":
			var sh3 := _shape(key, e.celulas, 0.45, true)
			_fill(sh3.tris, PARCH.lerp(FOREST_L, 0.42))
			_stroke(sh3.lines, Color(FOREST_D, 0.7), 1.2)
			_scatter(e, 12.5, 0.5, func(p: Vector2, r: float): _tree(p, r), 1.0, true)
		&"povoado":
			var sh4 := _shape(key, e.celulas, 0.45, true)
			_fill(sh4.tris, PARCH.lerp(Color(0.78, 0.62, 0.42), 0.3))
			_stroke(sh4.lines, Color(INK, 0.35), 1.0, true)
			_scatter(e, 26.0, 0.55, func(p: Vector2, r: float): _house(p, r * 0.6 + 6.0, ROOF.darkened(_rng.randf_range(0.0, 0.3)), INK), 0.6, true)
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
			for k in 7:
				var q := cc + Vector2(-14 + (k % 4) * 9, -5 + (k / 4) * 11) + Vector2(_rng.randf_range(-1.5, 1.5), 0)
				draw_line(q + Vector2(0, -6), q + Vector2(0, 5), INK, 1.4, true)
				draw_line(q + Vector2(-3, -2.5), q + Vector2(3, -2.5), INK, 1.4, true)
				draw_line(q + Vector2(-3, 5), q + Vector2(3, 5), Color(INK, 0.4), 1.0, true)
		&"mina":
			var mc := _center(e.celulas)
			_mountain(mc + Vector2(0, 4), 16.0)
			draw_arc(mc + Vector2(0, 2), 5.0, PI, TAU, 10, INK, 1.6, true)
			draw_rect(Rect2(mc + Vector2(-5, -3), Vector2(10, 5)), Color(INK, 0.9))
			draw_line(mc + Vector2(-9, 8), mc + Vector2(9, 8), WATER_D, 2.0, true)
		&"combate":
			var bc := _center(e.celulas)
			draw_line(bc + Vector2(-7, -7), bc + Vector2(7, 7), INK, 2.0, true)
			draw_line(bc + Vector2(7, -7), bc + Vector2(-7, 7), INK, 2.0, true)

func _reported(e: MapEntry) -> void:
	match e.tipo:
		&"estrada", &"muralha", &"passagem":
			var pts := _smooth_path(e.celulas)
			if pts.size() >= 2:
				_dashed_poly(pts, INK_SOFT, 1.4, 2.0, 5.0)
		_:
			var sh := _shape(String(e.id), e.celulas, 0.45, false)
			_stroke(sh.lines, INK_SOFT, 1.3, true)

## Espalha símbolos dentro da área (pontos em grade sacudida onde o campo
## passa de `level`), desenhados de cima para baixo (os de baixo cobrem).
func _scatter(e: MapEntry, spacing: float, level: float, fn: Callable, keep := 1.0, size_by_depth := false) -> void:
	var f := _fieldof(String(e.id), e.celulas)
	var mn: Vector2i = f.mn
	var mx: Vector2i = f.mx
	var a := _q2px(Vector2(mn.x - 1, mn.y - 1))
	var b := _q2px(Vector2(mx.x + 2, mx.y + 2))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(e.id)
	var pts := []
	var y := a.y
	var row := 0
	while y < b.y:
		var x := a.x + (spacing * 0.5 if row % 2 == 1 else 0.0)
		while x < b.x:
			var p := Vector2(x + rng.randf_range(-0.35, 0.35) * spacing, y + rng.randf_range(-0.3, 0.3) * spacing)
			var v := _fval(f, _px2q(p))
			if v >= level and rng.randf() < keep:
				var depth := clampf((v - level) / 0.35, 0.0, 1.0)
				pts.append([p, spacing * 0.5 * (0.7 + 0.3 * depth if size_by_depth else 1.0) * rng.randf_range(0.85, 1.15)])
			x += spacing
		y += spacing * 0.82
		row += 1
	pts.sort_custom(func(m, n): return m[0].y < n[0].y)
	for it in pts:
		fn.call(it[0], it[1])

# ------------------------------------------------------------------ peças

func _center(cells: PackedVector2Array) -> Vector2:
	var s := Vector2.ZERO
	for c in cells:
		s += _px(c)
	return s / maxf(cells.size(), 1)

## Água: lâmina com fundo mais escuro no meio, margem a tinta, linhas de costa
## repetidas para fora (cada vez mais fracas) e ondinhas.
func _water(e: MapEntry) -> void:
	var key := String(e.id)
	var sh := _shape(key, e.celulas, 0.45, true)
	for lv in [0.12, 0.22, 0.33]:
		var o := _shape(key, e.celulas, lv, false)
		_stroke(o.lines, Color(WATER_D, 0.2 + (lv - 0.12) * 1.2), 1.0)
	_fill(sh.tris, PARCH.lerp(WATER, 0.75))
	_stroke(sh.lines, INK, 1.7)
	var inner := _shape(key, e.celulas, 0.6, false)
	_stroke(inner.lines, Color(WATER_D, 0.35), 1.0, true)
	var f := _fieldof(key, e.celulas)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(e.id) + 3
	var mn: Vector2i = f.mn
	var mx: Vector2i = f.mx
	var a := _q2px(Vector2(mn.x, mn.y))
	var b := _q2px(Vector2(mx.x + 1, mx.y + 1))
	var n := int((b.x - a.x) * (b.y - a.y) / 2600.0)
	for i in n:
		var p := Vector2(rng.randf_range(a.x, b.x), rng.randf_range(a.y, b.y))
		if _fval(f, _px2q(p)) < 0.8:
			continue
		for k in 2:
			var o2 := p + Vector2(k * 8.0 - 4.0, 0)
			draw_arc(o2, 4.0, PI * 1.15, PI * 1.85, 6, Color(WATER_D, 0.75), 1.1, true)
	# um barco, se a água é grande (mar, rio largo)
	if e.celulas.size() > 260:
		for t in 30:
			var p2 := Vector2(rng.randf_range(a.x, b.x), rng.randf_range(a.y, b.y))
			if _fval(f, _px2q(p2), false) > 0.95:
				_ship(p2)
				break

func _ship(p: Vector2) -> void:
	var hull := PackedVector2Array([p + Vector2(-14, 0), p + Vector2(14, 0), p + Vector2(9, 6), p + Vector2(-9, 6)])
	draw_colored_polygon(hull, Color(0.5, 0.34, 0.2))
	hull.append(hull[0])
	draw_polyline(hull, INK, 1.2, true)
	draw_line(p, p + Vector2(0, -24), INK, 1.4, true)
	var sail := PackedVector2Array([p + Vector2(1, -22), p + Vector2(13, -6), p + Vector2(1, -4)])
	draw_colored_polygon(sail, Color(0.92, 0.86, 0.72))
	sail.append(sail[0])
	draw_polyline(sail, INK, 1.1, true)
	draw_line(p + Vector2(0, -24), p + Vector2(-7, -21), RED, 1.4, true)
	draw_arc(p + Vector2(-18, 8), 4.0, PI * 1.1, PI * 1.9, 5, Color(WATER_D, 0.8), 1.0, true)
	draw_arc(p + Vector2(18, 8), 4.0, PI * 1.1, PI * 1.9, 5, Color(WATER_D, 0.8), 1.0, true)

## Monte: dois flancos a tinta, o lado da sombra (direita) hachurado.
func _mountain(p: Vector2, r: float) -> void:
	var w := r * 1.15
	var hgt := r * _rng.randf_range(0.9, 1.25)
	var peak := p + Vector2(_rng.randf_range(-0.12, 0.12) * w, -hgt)
	var left := PackedVector2Array([p + Vector2(-w, 0), p + Vector2(-w * 0.45, -hgt * 0.45), peak])
	var right := PackedVector2Array([peak, p + Vector2(w * 0.4, -hgt * 0.5), p + Vector2(w, 0)])
	var body := PackedVector2Array([p + Vector2(-w, 0)])
	body.append_array(PackedVector2Array([left[1], peak, right[1], p + Vector2(w, 0)]))
	draw_colored_polygon(body, PARCH.lerp(HILL, 0.55))
	var shade := PackedVector2Array([peak, right[1], p + Vector2(w, 0), p + Vector2(w * 0.1, 0)])
	draw_colored_polygon(shade, PARCH.lerp(HILL, 0.85).darkened(0.08))
	for k in 6:
		var t := (k + 1) / 7.0
		var top := peak.lerp(p + Vector2(w, 0), t)
		draw_line(top, top + Vector2(-w * 0.22, hgt * 0.32).lerp(Vector2(-w * 0.1, hgt * 0.15), t), Color(INK, 0.55), 1.0, true)
	draw_polyline(left, INK, 1.4, true)
	draw_polyline(right, INK, 1.4, true)

func _tuft(p: Vector2, r: float) -> void:
	var g := Color(0.34, 0.4, 0.2, 0.75)
	var s := r * 0.45
	draw_line(p, p + Vector2(-s * 0.6, -s), g, 1.0, true)
	draw_line(p, p + Vector2(0, -s * 1.25), g, 1.0, true)
	draw_line(p, p + Vector2(s * 0.6, -s), g, 1.0, true)

## Árvore desenhada: copa de folha larga (borda em gomos) ou pinheiro.
func _tree(p: Vector2, r: float) -> void:
	var rr := r * 1.05
	if _vn(p * 0.05, 9) > 0.62:
		# pinheiro: dois triângulos empilhados
		var t1 := PackedVector2Array([p + Vector2(-rr * 0.8, 0), p + Vector2(0, -rr * 1.5), p + Vector2(rr * 0.8, 0)])
		var t2 := PackedVector2Array([p + Vector2(-rr * 0.65, -rr * 0.7), p + Vector2(0, -rr * 2.1), p + Vector2(rr * 0.65, -rr * 0.7)])
		draw_line(p, p + Vector2(0, rr * 0.4), INK, 1.3, true)
		for t in [t1, t2]:
			draw_colored_polygon(t, FOREST.darkened(0.12))
			var sh := PackedVector2Array([t[1], t[2], (t[0] + t[2]) * 0.5])
			draw_colored_polygon(sh, FOREST_D)
			var o: PackedVector2Array = t.duplicate()
			o.append(o[0])
			draw_polyline(o, INK, 1.1, true)
		return
	var c := p + Vector2(0, -rr * 0.9)
	draw_line(p + Vector2(0, -rr * 0.2), p + Vector2(0, rr * 0.35), INK, 1.4, true)
	var crown := PackedVector2Array()
	var n := 9
	for k in n * 3:
		var ang := TAU * k / (n * 3)
		var bump := 1.0 + 0.12 * absf(sin(ang * n * 0.5))
		crown.append(c + Vector2(cos(ang), sin(ang) * 0.92) * rr * bump)
	var col := FOREST.lerp(FOREST_L, _vn(p * 0.03, 11) * 0.6)
	draw_colored_polygon(crown, col)
	draw_circle(c + Vector2(rr * 0.3, rr * 0.25), rr * 0.6, Color(FOREST_D, 0.45))
	draw_circle(c + Vector2(-rr * 0.3, -rr * 0.3), rr * 0.35, Color(FOREST_L.lightened(0.15), 0.8))
	crown.append(crown[0])
	draw_polyline(crown, INK, 1.1, true)

## Caminho suave pelas células (média móvel), para estrada e muralha.
func _smooth_path(cells: PackedVector2Array) -> PackedVector2Array:
	var raw := PackedVector2Array()
	for c in cells:
		raw.append(_px(c))
	if raw.size() < 3:
		return raw
	var out := PackedVector2Array()
	for i in raw.size():
		var s := Vector2.ZERO
		var n := 0
		for k in range(i - 2, i + 3):
			if k >= 0 and k < raw.size():
				s += raw[k]
				n += 1
		out.append(s / n)
	out[0] = raw[0]
	out[out.size() - 1] = raw[raw.size() - 1]
	return out

func _dashed_poly(pts: PackedVector2Array, col: Color, w: float, on: float, off: float) -> void:
	var acc := 0.0
	var drawing := true
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var seg := a.distance_to(b)
		var t := 0.0
		while t < seg:
			var lim := (on if drawing else off) - acc
			var step := minf(lim, seg - t)
			if drawing:
				draw_line(a.lerp(b, t / seg), a.lerp(b, (t + step) / seg), col, w, true)
			t += step
			acc += step
			if acc >= (on if drawing else off) - 0.001:
				acc = 0.0
				drawing = not drawing

## Estrada: faixa de terra com as duas margens a tinta e pedrinhas.
func _road(cells: PackedVector2Array) -> void:
	var pts := _smooth_path(cells)
	if pts.size() < 2:
		return
	draw_polyline(pts, INK, 6.4, true)
	draw_polyline(pts, ROAD, 4.2, true)
	_dashed_poly(pts, Color(INK, 0.35), 1.0, 3.0, 7.0)

func _stones(cells: PackedVector2Array) -> void:
	var pts := _smooth_path(cells)
	for i in pts.size():
		if i % 2 == 0:
			var p := pts[i]
			draw_circle(p, 3.2, STONE)
			draw_arc(p, 3.2, 0, TAU, 8, INK, 1.0, true)

## Muralha com ameias e torres; se é a cidade, casas e torres atrás dela.
func _wall(cells: PackedVector2Array, city: bool) -> void:
	var pts := _smooth_path(cells)
	if pts.size() < 2:
		return
	var a := pts[0]
	var b := pts[pts.size() - 1]
	if city:
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		for k in 26:
			var t := rng.randf()
			var p := a.lerp(b, t) + Vector2(rng.randf_range(-4, 4), -rng.randf_range(12, 52))
			_house(p, rng.randf_range(8.0, 11.0), ROOF.darkened(rng.randf_range(0.0, 0.25)), INK)
		_tower(a.lerp(b, 0.36) + Vector2(0, -52), 1.2)
		_tower(a.lerp(b, 0.82) + Vector2(0, -36), 0.9)
	draw_polyline(pts, INK, 7.0, true)
	draw_polyline(pts, STONE, 4.4, true)
	var total := 0.0
	for i in pts.size() - 1:
		total += pts[i].distance_to(pts[i + 1])
	var n := int(total / 9.0)
	for i in n:
		var d := (i + 0.5) / n * total
		var p := _along(pts, d)
		draw_rect(Rect2(p + Vector2(-2.2, -6.5), Vector2(4.4, 3.5)), STONE)
		draw_rect(Rect2(p + Vector2(-2.2, -6.5), Vector2(4.4, 3.5)), INK, false, 1.0)
	var g := _along(pts, total * 0.5)
	draw_rect(Rect2(g + Vector2(-7, -10), Vector2(14, 14)), STONE)
	draw_rect(Rect2(g + Vector2(-7, -10), Vector2(14, 14)), INK, false, 1.2)
	draw_arc(g + Vector2(0, 4), 4.0, PI, TAU, 8, INK, 2.0, true)

func _along(pts: PackedVector2Array, d: float) -> Vector2:
	var acc := 0.0
	for i in pts.size() - 1:
		var seg := pts[i].distance_to(pts[i + 1])
		if acc + seg >= d:
			return pts[i].lerp(pts[i + 1], (d - acc) / maxf(seg, 0.001))
		acc += seg
	return pts[pts.size() - 1]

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
		draw_rect(body, Color(0.88, 0.82, 0.68))
		draw_rect(Rect2(body.position + Vector2(s * 0.6, 0), Vector2(s * 0.4, body.size.y)), Color(0.74, 0.66, 0.52))
	draw_rect(body, ink, false, 1.0)
	var roof := PackedVector2Array([p + Vector2(-s * 0.62, -s * 0.55), p + Vector2(0, -s * 1.05), p + Vector2(s * 0.62, -s * 0.55)])
	if roof_col.a > 0.0:
		draw_colored_polygon(roof, roof_col)
	roof.append(roof[0])
	draw_polyline(roof, ink, 1.0, true)
	if roof_col.a > 0.0:
		draw_rect(Rect2(p + Vector2(-s * 0.12, -s * 0.3), Vector2(s * 0.24, s * 0.3)), Color(ink, 0.8))

## Ponte: tabuleiro de tábuas sobre a água, na direção do maior lado.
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
	var vertical := r.size.y > r.size.x
	if vertical:
		r = r.grow_individual(-r.size.x * 0.2, 0, -r.size.x * 0.2, 0)
	else:
		r = r.grow_individual(0, -r.size.y * 0.2, 0, -r.size.y * 0.2)
	if not old:
		draw_rect(r, Color(0.7, 0.58, 0.42))
		var n := int((r.size.y if vertical else r.size.x) / 5.0)
		for i in n:
			var t := (i + 0.5) / n
			if vertical:
				var y := lerpf(r.position.y, r.end.y, t)
				draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(INK, 0.4), 1.0)
			else:
				var x := lerpf(r.position.x, r.end.x, t)
				draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(INK, 0.4), 1.0)
	draw_rect(r, ink, false, 1.6 if not old else 1.0)

func _ruins(cells: PackedVector2Array) -> void:
	var c := _center(cells)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for k in 5:
		var p := c + Vector2(rng.randf_range(-12, 12), rng.randf_range(-14, 14))
		var w := rng.randf_range(6, 11)
		var h := rng.randf_range(4, 10)
		draw_rect(Rect2(p, Vector2(w, h)), STONE)
		draw_line(p, p + Vector2(w, 0), INK, 1.1)
		draw_line(p, p + Vector2(0, h), INK, 1.1)
		draw_line(p + Vector2(w, 0), p + Vector2(w * 0.7, h * 0.4), INK, 1.0)

func _camp(p: Vector2) -> void:
	var tent := PackedVector2Array([p + Vector2(-10, 5), p + Vector2(0, -10), p + Vector2(10, 5)])
	draw_colored_polygon(tent, Color(0.78, 0.68, 0.5))
	tent.append(tent[0])
	draw_polyline(tent, INK, 1.2, true)
	draw_line(p + Vector2(0, -10), p + Vector2(0, 5), INK, 1.0)
	draw_circle(p + Vector2(14, 3), 2.6, AMBER)
	draw_arc(p + Vector2(14, 3), 4.0, PI * 1.1, PI * 1.9, 6, RED, 1.0, true)

func _chapel(p: Vector2) -> void:
	_house(p + Vector2(-3, 4), 16.0, ROOF.darkened(0.1), INK)
	draw_rect(Rect2(p + Vector2(5, -14), Vector2(6, 14)), Color(0.88, 0.82, 0.68))
	draw_rect(Rect2(p + Vector2(5, -14), Vector2(6, 14)), INK, false, 1.0)
	draw_line(p + Vector2(8, -21), p + Vector2(8, -14), INK, 1.3)
	draw_line(p + Vector2(5.5, -18.5), p + Vector2(10.5, -18.5), INK, 1.3)

# ------------------------------------------------------------------ texto e marcas

func _text(p: Vector2, t: String, font: Font, fs: int, col: Color, halo := true) -> Vector2:
	var sz := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	if halo:
		draw_string_outline(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(PARCH, 0.8))
	draw_string(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	return sz

static func _spaced(t: String) -> String:
	return " ".join(t.to_upper().split(""))

func _labels() -> void:
	var C := Cartography
	if painted_on and antigo and _ptex != _pinfo.img:
		_labels_old()
		return
	for id in C.entries:
		var e: MapEntry = C.entries[id]
		if e.rotulo.x < 0:
			continue
		var p := _px(e.rotulo) + Vector2(-_cw * 0.5, _ch * 0.3)
		if painted_on:
			p = _entry_px(e)
			var tw := _serif.get_string_size(e.nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			p += Vector2(-tw * 0.5, 6)
			p.x = clampf(p.x, map_rect.position.x + 6.0, map_rect.end.x - tw - 6.0)
		var hl: bool = e == sel
		var shown := false
		var area: bool = e.tipo in [&"agua", &"mata", &"colina", &"campo"] and e.celulas.size() > 30
		if e.conhecimento == MapEntry.Nivel.CONHECIDA:
			var nm: String = _spaced(e.nome) if area else e.nome
			var fs := 17 if area else 16
			var col := (Color(0.16, 0.3, 0.34) if e.tipo == &"agua" else INK) if not hl else RED
			var sz := _text(p, nm, _serif_i if area else _serif, fs, col)
			if hl:
				_hand_circle(p + Vector2(sz.x * 0.5, -6), Vector2(sz.x * 0.62 + 10, 17))
			shown = true
		elif e.conhecimento == MapEntry.Nivel.RELATADA:
			var fonte: String = {"npc:soldado": "disse o soldado"}.get(String(e.fonte), String(e.fonte))
			var sz2 := _text(p, "[%s — %s]" % [e.nome, fonte], _serif_i, 14, RED if hl else Color(INK, 0.75))
			if hl:
				_hand_circle(p + Vector2(sz2.x * 0.5, -6), Vector2(sz2.x * 0.62 + 10, 17))
			shown = true
		if e.no_mapa_antigo and (e.conhecimento < MapEntry.Nivel.CONHECIDA or (e.antigo_nome != "" and e.antigo_nome != e.nome)):
			var old_name: String = e.antigo_nome if e.antigo_nome != "" else e.nome
			_text(p + Vector2(3, (17 if shown else 0) - 2), old_name, _serif_i, 13, Color(0.5, 0.33, 0.18, 0.8))

## Círculo a tinta vermelha feito à mão: duas voltas que não fecham iguais.
func _hand_circle(c: Vector2, r: Vector2) -> void:
	for k in 2:
		var pts := PackedVector2Array()
		var a0 := -0.4 + k * 0.5
		for i in 34:
			var ang := a0 + TAU * 1.05 * i / 33.0
			var rr := 1.0 + 0.05 * sin(ang * 3.0 + k)
			pts.append(c + Vector2(cos(ang) * r.x, sin(ang) * r.y) * rr)
		draw_polyline(pts, Color(RED, 0.8 - k * 0.3), 1.6 - k * 0.4, true)

## Aren: a agulha vermelha do cartógrafo, apontando para onde ele olha.
func _aren() -> void:
	var pl := get_tree().get_first_node_in_group("jogador") as Node3D
	if pl == null:
		return
	var C := Cartography
	var w: Rect2 = C.world_rect
	var u := (Vector2(pl.global_position.x, pl.global_position.z) - w.position) / w.size
	var p := _q2px(Vector2(u.x * C.cols, u.y * C.rows))
	if painted_on:
		p = _wpx(Vector2(pl.global_position.x, pl.global_position.z))
	var fwd := -pl.global_transform.basis.z
	var d := Vector2(fwd.x, fwd.z).normalized()
	if d.length() < 0.1:
		d = Vector2(0, -1)
	var side := Vector2(-d.y, d.x)
	draw_circle(p, 13.0, Color(RED, 0.12))
	draw_arc(p, 13.0, 0, TAU, 24, Color(RED, 0.55), 1.2, true)
	var arrow := PackedVector2Array([p + d * 12.0, p + side * 5.0 - d * 6.0, p - d * 2.5, p - side * 5.0 - d * 6.0])
	draw_colored_polygon(arrow, RED)
	arrow.append(arrow[0])
	draw_polyline(arrow, Color(INK, 0.8), 1.0, true)
	_text(p + Vector2(15, 18), "Aren", _serif_i, 13, RED)

## Moldura: filete grosso, faixa graduada (pretos e brancos alternados, como
## os graus das cartas antigas) e filete fino; cantos com quadrado.
func _frame() -> void:
	var r := map_rect
	draw_rect(r, INK, false, 2.6)
	var inner := r.grow(-12.0)
	draw_rect(inner, INK, false, 1.2)
	var step := 34.0
	for side in 4:
		var a: Vector2
		var b: Vector2
		match side:
			0: a = r.position + Vector2(12, 6); b = Vector2(r.end.x - 12, r.position.y + 6)
			1: a = Vector2(r.position.x + 12, r.end.y - 6); b = r.end - Vector2(12, 6)
			2: a = r.position + Vector2(6, 12); b = Vector2(r.position.x + 6, r.end.y - 12)
			3: a = Vector2(r.end.x - 6, r.position.y + 12); b = r.end - Vector2(6, 12)
		var n := int(a.distance_to(b) / step)
		for i in n:
			if i % 2 == 0:
				draw_line(a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), INK, 6.0)
	for c in [r.position, Vector2(r.end.x - 12, r.position.y), r.end - Vector2(12, 12), Vector2(r.position.x, r.end.y - 12)]:
		draw_rect(Rect2(c, Vector2(12, 12)), PARCH.darkened(0.1))
		draw_rect(Rect2(c, Vector2(12, 12)), INK, false, 1.2)
		draw_line(c, c + Vector2(12, 12), INK, 1.0, true)
		draw_line(c + Vector2(12, 0), c + Vector2(0, 12), INK, 1.0, true)

## Rosa dos ventos de 16 pontas: anéis graduados, pontas alternadas claro e
## escuro (metade sombreada), flor-de-lis vermelha no norte.
func _compass(c: Vector2, r: float) -> void:
	draw_circle(c, r * 1.02, Color(PARCH.lightened(0.06), 0.85))
	draw_arc(c, r * 1.02, 0, TAU, 64, INK, 1.4, true)
	draw_arc(c, r * 0.92, 0, TAU, 64, Color(INK, 0.6), 1.0, true)
	for k in 64:
		var ang := k * TAU / 64.0
		var l := 0.06 if k % 4 == 0 else 0.03
		draw_line(c + Vector2(cos(ang), sin(ang)) * r * 0.92, c + Vector2(cos(ang), sin(ang)) * r * (0.92 + l), INK, 1.0, true)
	for k in range(15, -1, -1):
		var ang := k * TAU / 16.0 - PI * 0.5
		var lv := 0 if k % 4 == 0 else (1 if k % 2 == 0 else 2)
		var len: float = [0.98, 0.7, 0.45][lv]
		var wid: float = [0.13, 0.1, 0.07][lv]
		var dir := Vector2(cos(ang), sin(ang))
		var sd := Vector2(-dir.y, dir.x)
		var tip := c + dir * r * len
		var lhalf := PackedVector2Array([c, tip, c + sd * r * wid])
		var rhalf := PackedVector2Array([c, c - sd * r * wid, tip])
		var light := PARCH.lightened(0.12)
		var dark := INK if lv == 0 else INK.lerp(PARCH, 0.25 * lv)
		if k == 0:
			dark = RED
			light = RED.lightened(0.45)
		draw_colored_polygon(lhalf, light)
		draw_colored_polygon(rhalf, dark)
		var o := PackedVector2Array([c + sd * r * wid, tip, c - sd * r * wid])
		draw_polyline(o, INK, 1.0, true)
	draw_circle(c, r * 0.08, PARCH)
	draw_arc(c, r * 0.08, 0, TAU, 16, INK, 1.2, true)
	# flor-de-lis no norte
	var n := c + Vector2(0, -r * 1.12)
	draw_circle(n + Vector2(0, -6), 3.2, RED)
	draw_arc(n + Vector2(-5, -2), 4.0, PI * 0.2, PI * 1.1, 6, RED, 1.6, true)
	draw_arc(n + Vector2(5, -2), 4.0, PI * -0.1, PI * 0.8, 6, RED, 1.6, true)
	for d in [["N", Vector2(-6, -r * 1.12 - 14)], ["S", Vector2(-5, r * 1.12 + 16)], ["L", Vector2(r * 1.1, 6)], ["O", Vector2(-r * 1.1 - 14, 6)]]:
		_text(c + (d[1] as Vector2), d[0], _serif, 16, INK, false)

## Escala em passos (o cartógrafo mede andando).
func _scale_bar(p: Vector2) -> void:
	var C := Cartography
	var m_per_px: float = C.world_rect.size.x / (_cw * C.cols)
	var passos := 50.0
	while passos / PASSO / m_per_px > 90.0:
		passos *= 0.5
	while passos * PASSO / m_per_px < 45.0:
		passos *= 2.0
	var seg := passos * PASSO / m_per_px
	for i in 4:
		var r := Rect2(p + Vector2(i * seg, 0), Vector2(seg, 7))
		draw_rect(r, INK if i % 2 == 0 else PARCH.lightened(0.05))
		draw_rect(r, INK, false, 1.0)
	for i in 5:
		_text(p + Vector2(i * seg - 6, -6), str(int(passos * i)), _serif, 12, INK, false)
	_text(p + Vector2(seg * 4 + 10, 8), "passos", _serif_i, 13, INK, false)

## Faixa com o título, no alto à esquerda (a fita dobra nas pontas).
func _cartouche() -> void:
	var t: String = Cartography.titulo
	var fs := 28
	var sz := _serif_i.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var c := Vector2(map_rect.position.x + 60 + sz.x * 0.5 + 30, map_rect.position.y + 74)
	var hw := sz.x * 0.5 + 34
	var band := PackedVector2Array([c + Vector2(-hw, -24), c + Vector2(hw, -24), c + Vector2(hw, 16), c + Vector2(-hw, 16)])
	for sx in [-1.0, 1.0]:
		var tail := PackedVector2Array([c + Vector2(sx * hw, -14), c + Vector2(sx * (hw + 30), -14), c + Vector2(sx * (hw + 20), 2), c + Vector2(sx * (hw + 30), 22), c + Vector2(sx * hw, 22)])
		draw_colored_polygon(tail, PARCH.darkened(0.16))
		tail.append(tail[0])
		draw_polyline(tail, INK, 1.2, true)
		draw_line(c + Vector2(sx * hw, 16), c + Vector2(sx * hw, 22), INK, 1.2, true)
	draw_colored_polygon(band, PARCH.lightened(0.05))
	band.append(band[0])
	draw_polyline(band, INK, 1.5, true)
	draw_line(c + Vector2(-hw + 6, -19), c + Vector2(hw - 6, -19), Color(INK, 0.4), 1.0, true)
	draw_line(c + Vector2(-hw + 6, 11), c + Vector2(hw - 6, 11), Color(INK, 0.4), 1.0, true)
	_text(c + Vector2(-sz.x * 0.5, 5), t, _serif_i, fs, INK, false)

func _signature() -> void:
	var p := Vector2(map_rect.position.x + 34, map_rect.end.y - 30)
	_text(p, "levantado a pé por Aren, cartógrafo", _serif_i, 14, Color(INK, 0.75), false)
	draw_line(p + Vector2(0, 6), p + Vector2(230, 4), Color(INK, 0.45), 1.0, true)

# ------------------------------------------------------------------ pintura

## Mundo (x, z) → pixel da tela, pela pintura.
func _wpx(w: Vector2) -> Vector2:
	return _porigin + _warp.map(w) * _pscale

## Centro de uma célula da grade no mundo.
func _cell_world(c: Vector2) -> Vector2:
	var C := Cartography
	return C.world_rect.position + (c + Vector2(0.5, 0.5)) / Vector2(C.cols, C.rows) * C.world_rect.size

## Onde vai o nome do lugar (e o que se revela dele) na pintura, em pixels da pintura.
func _entry_img(e: MapEntry) -> Vector2:
	var rot: Dictionary = _pinfo.get("rotulos", {})
	if rot.has(e.id):
		return rot[e.id]
	return _warp.map(_cell_world(e.rotulo if e.rotulo.x >= 0 else _center_cell(e.celulas)))

func _entry_px(e: MapEntry) -> Vector2:
	return _porigin + _entry_img(e) * _pscale

static func _center_cell(cells: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for q in cells:
		c += q
	return c / maxf(1.0, cells.size())

func _draw_painted() -> void:
	var C := Cartography
	if _paint == null:
		_paint = TextureRect.new()
		_paint.show_behind_parent = true
		_paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_paint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_paint.stretch_mode = TextureRect.STRETCH_SCALE
		_paint.material = ShaderMaterial.new()
		(_paint.material as ShaderMaterial).shader = REVEAL
		add_child(_paint)
	if _pregion != C.regiao:
		_pregion = C.regiao
		_pinfo = Painted.MAPS[C.regiao]
		_warp = Painted.Warp.new(_pinfo.ancoras, C.world_rect)
		_psize = (load(_pinfo.img) as Texture2D).get_size()
	var want: String = Painted.old_img(C.regiao) if antigo else ""
	if want == "":
		want = _pinfo.img
	if want != _ptex:
		_ptex = want
		_paint.texture = load(want)
	# a antiga pode ter outro tamanho: tudo é medido na de hoje e a antiga
	# estica no mesmo retângulo (mesmo enquadramento)
	var ts := _psize
	_pscale = minf(map_rect.size.x / ts.x, map_rect.size.y / ts.y)
	_porigin = map_rect.position + (map_rect.size - ts * _pscale) * 0.5
	_paint.position = _porigin
	_paint.size = ts * _pscale
	var mat := _paint.material as ShaderMaterial
	mat.set_shader_parameter("px_size", ts)
	mat.set_shader_parameter("mask", ImageTexture.create_from_image(_build_mask(ts)))
	_labels()
	_aren()

## Máscara do que está à vista: 1 percorrido, 0,45 relatado, 0 desconhecido.
func _build_mask(ts: Vector2) -> Image:
	var C := Cartography
	var mw := int(ts.x) / MASK_DIV
	var mh := int(ts.y) / MASK_DIV
	var img := Image.create(mw, mh, false, Image.FORMAT_L8)
	var buf := PackedFloat32Array()
	buf.resize(mw * mh)
	var cs := C.world_rect.size / Vector2(C.cols, C.rows)
	var rot: Dictionary = _pinfo.get("rotulos", {})
	var disc := func(cimg: Vector2, r: float, val: float) -> void:
		var c := cimg / MASK_DIV
		var rr := r / MASK_DIV
		for y in range(maxi(0, int(c.y - rr)), mini(mh - 1, int(c.y + rr)) + 1):
			for x in range(maxi(0, int(c.x - rr)), mini(mw - 1, int(c.x + rr)) + 1):
				var d := Vector2(x, y).distance_to(c)
				if d > rr:
					continue
				var v := val * (1.0 - smoothstep(rr * 0.55, rr, d))
				var i := y * mw + x
				if v > buf[i]:
					buf[i] = v
	var cell_r := func(w: Vector2) -> float:
		var a: Vector2 = _warp.map(w)
		return maxf(maxf(a.distance_to(_warp.map(w + Vector2(cs.x, 0))), a.distance_to(_warp.map(w + Vector2(0, cs.y)))) * 1.1, 14.0)
	var old_on: bool = antigo and _ptex != String(_pinfo.img)
	for id in C.entries:
		var e: MapEntry = C.entries[id]
		var val := 0.0
		if old_on:
			# o mapa antigo: o que os dois desenharam juntos, inteiro
			if not e.no_mapa_antigo:
				continue
			val = 1.0
		else:
			if e.so_antigo or e.conhecimento == MapEntry.Nivel.DESCONHECIDA:
				continue
			val = 1.0 if e.conhecimento == MapEntry.Nivel.CONHECIDA else 0.45
		if rot.has(e.id) and e.celulas.size() <= 60:
			disc.call(rot[e.id], 75.0, val)
			continue
		for q in e.celulas:
			var w := _cell_world(q)
			disc.call(_warp.map(w), cell_r.call(w) * 1.5, val)
	var vs: PackedByteArray = PackedByteArray() if old_on else C.vistos()
	for i in vs.size():
		if vs[i] == 0:
			continue
		var w2 := _cell_world(Vector2(i % C.cols, i / C.cols))
		disc.call(_warp.map(w2), cell_r.call(w2) * 1.6, 1.0)
	# a faixa com o nome da região, pintada, fica sempre à vista
	if _pinfo.has("titulo"):
		var t: Rect2 = _pinfo.titulo
		for y in range(int(t.position.y) / MASK_DIV, mini(mh, int(t.end.y) / MASK_DIV)):
			for x in range(int(t.position.x) / MASK_DIV, mini(mw, int(t.end.x) / MASK_DIV)):
				buf[y * mw + x] = 1.0
	var seen := 0
	for y in mh:
		for x in mw:
			var v2 := buf[y * mw + x]
			if v2 > 0.7:
				seen += 1
			img.set_pixel(x, y, Color(v2, v2, v2))
	revealed = float(seen) / float(mw * mh)
	# borra um pouco (as bordas viram mancha de tinta, não círculos)
	img.resize(mw / 5, mh / 5, Image.INTERPOLATE_BILINEAR)
	img.resize(mw, mh, Image.INTERPOLATE_CUBIC)
	return img

## Nomes do mapa antigo (ano 2), a sépia, como os dois escreveram.
func _labels_old() -> void:
	var C := Cartography
	for id in C.entries:
		var e: MapEntry = C.entries[id]
		if not e.no_mapa_antigo or e.rotulo.x < 0:
			continue
		var nm: String = e.antigo_nome if e.antigo_nome != "" else e.nome
		var tw := _serif_i.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var p := _entry_px(e) + Vector2(-tw * 0.5, 6)
		p.x = clampf(p.x, map_rect.position.x + 6.0, map_rect.end.x - tw - 6.0)
		_text(p, nm, _serif_i, 16, Color(0.42, 0.26, 0.12), true)
