## Ícone desenhado de um item ou peça de equipamento (backlog #1: ícones
## normais, legíveis, em vez de arte ASCII). Formas vetoriais simples, com
## contorno escuro, desenhadas num quadrado de 0..1 e escaladas ao tamanho.
## id: item do ItemDB ("carta_mara") ou peça ("eq:Elmo").
class_name ItemIcon
extends Control

var id := ""

const INK := Color(0.08, 0.06, 0.05)
const PARCH := Color(0.92, 0.84, 0.64)
const PARCH_D := Color(0.7, 0.6, 0.42)
const RED := Color(0.72, 0.14, 0.1)
const STEEL := Color(0.78, 0.82, 0.88)
const STEEL_D := Color(0.45, 0.48, 0.54)
const LEATHER := Color(0.5, 0.33, 0.2)
const WOOD := Color(0.55, 0.38, 0.22)
const CLOTH := Color(0.62, 0.16, 0.13)
const WHITE := Color(0.93, 0.92, 0.88)
const GOLD := Color(0.95, 0.78, 0.35)

func setup(item_id: String, px: float) -> ItemIcon:
	id = item_id
	custom_minimum_size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()
	return self

func _side() -> float:
	return minf(size.x, size.y)

func _p(x: float, y: float) -> Vector2:
	var s := minf(size.x, size.y)
	var o := (size - Vector2(s, s)) * 0.5
	return o + Vector2(x, y) * s

func _poly(pts: Array, fill: Color, outline := true) -> void:
	var pv := PackedVector2Array()
	for q in pts:
		pv.append(_p(q.x, q.y))
	draw_colored_polygon(pv, fill)
	if outline:
		pv.append(pv[0])
		draw_polyline(pv, INK, maxf(_side() / 32.0, 1.2), true)

func _rect(x: float, y: float, w: float, h: float, fill: Color) -> void:
	_poly([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)], fill)

func _line(a: Vector2, b: Vector2, c: Color, w := 1.0) -> void:
	draw_line(_p(a.x, a.y), _p(b.x, b.y), c, maxf(_side() / 40.0, 1.0) * w, true)

func _circle(x: float, y: float, r: float, fill: Color, outline := true) -> void:
	var s := minf(size.x, size.y)
	draw_circle(_p(x, y), r * s, fill)
	if outline:
		draw_arc(_p(x, y), r * s, 0, TAU, 24, INK, maxf(_side() / 32.0, 1.2), true)

func _envelope(paper: Color, seal: Color, cross := false) -> void:
	_rect(0.12, 0.28, 0.76, 0.48, paper)
	_poly([Vector2(0.12, 0.28), Vector2(0.5, 0.56), Vector2(0.88, 0.28)], paper.darkened(0.1))
	if cross:
		_line(Vector2(0.38, 0.4), Vector2(0.62, 0.64), INK, 1.4)
		_line(Vector2(0.62, 0.4), Vector2(0.38, 0.64), INK, 1.4)
	else:
		_circle(0.5, 0.56, 0.08, seal)

func _draw() -> void:
	match id:
		"carta_mara":
			_envelope(PARCH, RED)
		"carta_sem_destinatario":
			_envelope(PARCH_D, RED, true)
		"mapa_lumen":
			_poly([Vector2(0.1, 0.22), Vector2(0.37, 0.16), Vector2(0.63, 0.24), Vector2(0.9, 0.18), Vector2(0.9, 0.8), Vector2(0.63, 0.86), Vector2(0.37, 0.78), Vector2(0.1, 0.84)], PARCH)
			_line(Vector2(0.37, 0.16), Vector2(0.37, 0.78), PARCH_D)
			_line(Vector2(0.63, 0.24), Vector2(0.63, 0.86), PARCH_D)
			_line(Vector2(0.18, 0.62), Vector2(0.5, 0.5), Color(0.45, 0.3, 0.2), 1.4)
			_line(Vector2(0.5, 0.5), Vector2(0.82, 0.42), Color(0.45, 0.3, 0.2), 1.4)
			draw_arc(_p(0.7, 0.66), minf(size.x, size.y) * 0.06, 0, TAU, 16, RED, maxf(_side() / 36.0, 1.0))
		"bussola_mara":
			_circle(0.5, 0.52, 0.34, GOLD)
			_circle(0.5, 0.52, 0.26, PARCH)
			_poly([Vector2(0.5, 0.3), Vector2(0.56, 0.52), Vector2(0.44, 0.52)], RED, false)
			_poly([Vector2(0.5, 0.74), Vector2(0.56, 0.52), Vector2(0.44, 0.52)], STEEL_D, false)
			_rect(0.45, 0.12, 0.1, 0.07, GOLD)
		"bandagens":
			_circle(0.42, 0.55, 0.26, WHITE)
			_circle(0.42, 0.55, 0.1, Color(0.8, 0.78, 0.74))
			_poly([Vector2(0.6, 0.38), Vector2(0.9, 0.5), Vector2(0.88, 0.62), Vector2(0.62, 0.72)], WHITE)
			_line(Vector2(0.7, 0.5), Vector2(0.78, 0.58), RED, 1.6)
			_line(Vector2(0.78, 0.5), Vector2(0.7, 0.58), RED, 1.6)
		"pao_duro":
			_poly([Vector2(0.12, 0.6), Vector2(0.2, 0.38), Vector2(0.4, 0.3), Vector2(0.62, 0.3), Vector2(0.82, 0.38), Vector2(0.9, 0.6), Vector2(0.8, 0.7), Vector2(0.2, 0.7)], Color(0.78, 0.55, 0.28))
			for x in [0.35, 0.5, 0.65]:
				_line(Vector2(x - 0.05, 0.42), Vector2(x + 0.05, 0.36), Color(0.55, 0.36, 0.16), 1.3)
		"moedas":
			for k in 3:
				_poly([Vector2(0.22, 0.62 - k * 0.1), Vector2(0.78, 0.62 - k * 0.1), Vector2(0.78, 0.7 - k * 0.1), Vector2(0.22, 0.7 - k * 0.1)], GOLD.darkened(0.15 * (2 - k)))
			_circle(0.5, 0.38, 0.2, GOLD)
			_circle(0.5, 0.38, 0.12, GOLD.darkened(0.1), false)
		"correia_reforcada":
			_poly([Vector2(0.06, 0.42), Vector2(0.94, 0.42), Vector2(0.94, 0.58), Vector2(0.06, 0.58)], LEATHER)
			_rect(0.4, 0.34, 0.2, 0.32, STEEL)
			_rect(0.46, 0.4, 0.08, 0.2, LEATHER.darkened(0.3))
			for x in [0.16, 0.26, 0.74, 0.84]:
				_circle(x, 0.5, 0.025, STEEL_D, false)
		"pedra_amolar":
			_poly([Vector2(0.16, 0.6), Vector2(0.3, 0.38), Vector2(0.84, 0.36), Vector2(0.84, 0.52), Vector2(0.7, 0.66), Vector2(0.16, 0.68)], Color(0.55, 0.56, 0.6))
			_line(Vector2(0.32, 0.46), Vector2(0.78, 0.44), Color(0.75, 0.77, 0.82), 1.2)
		"estandarte_garran":
			_line(Vector2(0.24, 0.1), Vector2(0.24, 0.92), WOOD, 3.0)
			_poly([Vector2(0.27, 0.14), Vector2(0.86, 0.18), Vector2(0.78, 0.36), Vector2(0.86, 0.54), Vector2(0.27, 0.5)], CLOTH)
			_line(Vector2(0.5, 0.2), Vector2(0.48, 0.48), Color(0.4, 0.08, 0.06), 1.2)
		"nomes_costurados":
			for k in 3:
				_poly([Vector2(0.14, 0.24 + k * 0.2), Vector2(0.86, 0.2 + k * 0.2), Vector2(0.86, 0.32 + k * 0.2), Vector2(0.14, 0.36 + k * 0.2)], CLOTH.lightened(k * 0.08))
				_line(Vector2(0.22, 0.3 + k * 0.2), Vector2(0.78, 0.27 + k * 0.2), PARCH, 0.8)
		"insignia_edran":
			_circle(0.5, 0.5, 0.32, STEEL_D)
			_rect(0.45, 0.24, 0.1, 0.52, RED)
			_rect(0.3, 0.4, 0.4, 0.1, RED)
		"carta_ivar", "carta_aren":
			_poly([Vector2(0.14, 0.28), Vector2(0.86, 0.28), Vector2(0.86, 0.74), Vector2(0.14, 0.74)], PARCH)
			_line(Vector2(0.14, 0.28), Vector2(0.5, 0.54), PARCH.darkened(0.35), 1.2)
			_line(Vector2(0.86, 0.28), Vector2(0.5, 0.54), PARCH.darkened(0.35), 1.2)
			if id == "carta_aren":
				_line(Vector2(0.2, 0.66), Vector2(0.4, 0.66), RED, 1.0)
		"insignia_aren":
			_poly([Vector2(0.5, 0.16), Vector2(0.8, 0.3), Vector2(0.74, 0.7), Vector2(0.5, 0.86), Vector2(0.26, 0.7), Vector2(0.2, 0.3)], STEEL_D)
			_rect(0.45, 0.28, 0.1, 0.46, RED.darkened(0.3))
			_rect(0.32, 0.42, 0.36, 0.1, RED.darkened(0.3))
		"copia_mapa_mara":
			_poly([Vector2(0.12, 0.2), Vector2(0.88, 0.2), Vector2(0.88, 0.8), Vector2(0.12, 0.8)], PARCH)
			for k in 3:
				_line(Vector2(0.2, 0.35 + k * 0.15), Vector2(0.6, 0.3 + k * 0.15), Color(0.3, 0.45, 0.6), 1.2)
			draw_arc(_p(0.72, 0.62), minf(size.x, size.y) * 0.07, 0, TAU, 14, RED, maxf(_side() / 36.0, 1.0))
		# ---- equipamento
		"eq:Arma":
			_poly([Vector2(0.48, 0.08), Vector2(0.52, 0.08), Vector2(0.54, 0.62), Vector2(0.5, 0.7), Vector2(0.46, 0.62)], STEEL)
			_rect(0.3, 0.62, 0.4, 0.06, STEEL_D)
			_rect(0.46, 0.68, 0.08, 0.16, LEATHER)
			_circle(0.5, 0.88, 0.05, STEEL_D)
		"eq:Elmo":
			_poly([Vector2(0.24, 0.84), Vector2(0.24, 0.42), Vector2(0.5, 0.1), Vector2(0.76, 0.42), Vector2(0.76, 0.84)], STEEL_D)
			_rect(0.3, 0.46, 0.4, 0.05, INK)
			_rect(0.475, 0.5, 0.05, 0.18, INK)
		"eq:Ombros":
			_circle(0.3, 0.5, 0.2, STEEL_D)
			_circle(0.7, 0.5, 0.2, STEEL_D)
		"eq:Peito":
			_poly([Vector2(0.2, 0.18), Vector2(0.8, 0.18), Vector2(0.74, 0.86), Vector2(0.26, 0.86)], WHITE)
			_rect(0.46, 0.26, 0.08, 0.5, RED)
			_rect(0.32, 0.38, 0.36, 0.08, RED)
		"eq:Manoplas":
			_poly([Vector2(0.3, 0.86), Vector2(0.3, 0.4), Vector2(0.4, 0.2), Vector2(0.7, 0.24), Vector2(0.72, 0.6), Vector2(0.62, 0.86)], STEEL_D)
			for k in 3:
				_line(Vector2(0.32, 0.46 + k * 0.1), Vector2(0.7, 0.46 + k * 0.1), INK, 0.8)
		"eq:Pernas":
			_rect(0.26, 0.12, 0.18, 0.76, STEEL_D)
			_rect(0.56, 0.12, 0.18, 0.76, STEEL_D)
			_circle(0.35, 0.46, 0.08, STEEL)
			_circle(0.65, 0.46, 0.08, STEEL)
		"eq:Botas":
			_poly([Vector2(0.3, 0.14), Vector2(0.52, 0.14), Vector2(0.52, 0.66), Vector2(0.86, 0.7), Vector2(0.86, 0.86), Vector2(0.3, 0.86)], LEATHER)
		"eq:Corpo":
			_poly([Vector2(0.36, 0.14), Vector2(0.64, 0.14), Vector2(0.88, 0.3), Vector2(0.8, 0.46), Vector2(0.7, 0.4), Vector2(0.72, 0.88), Vector2(0.28, 0.88), Vector2(0.3, 0.4), Vector2(0.2, 0.46), Vector2(0.12, 0.3)], Color(0.5, 0.42, 0.3))
			_line(Vector2(0.5, 0.16), Vector2(0.5, 0.5), INK, 0.8)
		"eq:Capa":
			_poly([Vector2(0.34, 0.12), Vector2(0.66, 0.12), Vector2(0.86, 0.88), Vector2(0.14, 0.88)], CLOTH)
		"eq:Escudo":
			_poly([Vector2(0.2, 0.14), Vector2(0.8, 0.14), Vector2(0.8, 0.5), Vector2(0.5, 0.9), Vector2(0.2, 0.5)], STEEL_D)
			_rect(0.46, 0.2, 0.08, 0.56, RED)
			_rect(0.3, 0.32, 0.4, 0.08, RED)
		"eq:Cinto":
			_poly([Vector2(0.06, 0.42), Vector2(0.94, 0.42), Vector2(0.94, 0.58), Vector2(0.06, 0.58)], LEATHER)
			_rect(0.6, 0.3, 0.22, 0.36, LEATHER.darkened(0.2))
		"eq:Caderno":
			_rect(0.22, 0.12, 0.56, 0.76, Color(0.4, 0.28, 0.18))
			_rect(0.28, 0.16, 0.46, 0.68, PARCH)
			for k in 4:
				_line(Vector2(0.34, 0.3 + k * 0.12), Vector2(0.68, 0.3 + k * 0.12), PARCH_D, 0.8)
		_:
			_circle(0.5, 0.5, 0.3, PARCH_D)
