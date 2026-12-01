## Mapas pintados das regiões (tecnico/cartografia.md §11): a pintura de cada
## região (jogo/pintados/, feitas no Gemini a partir das guias) e como ela se
## liga ao mundo.
##
## A pintura não segue o terreno ao metro: o pintor moveu coisas de lugar. Por
## isso cada região tem pontos de amarração (mundo x, z → pixel da pintura):
## um ajuste afim pelos pontos e, perto de cada ponto, a correção do resto
## (peso gaussiano), para que a ponte do mundo caia na ponte pintada.
## "rotulos" põe o nome (e o que se revela) de um lugar onde ele está pintado,
## quando o pintor trocou a ordem (Estrada de Veyr) e a amarração dobraria.
## "titulo": a faixa pintada com o nome da região, sempre à vista.
extends RefCounted

const MAPS := {
	"ponte_arken": {
		"img": "res://pintados/ponte_arken.png",
		"ancoras": [
			[Vector2(-40, -37), Vector2(24, 70)], [Vector2(40, -37), Vector2(1228, 70)],
			[Vector2(-40, 37), Vector2(24, 1184)], [Vector2(40, 37), Vector2(1228, 1184)],
			[Vector2(0, 0), Vector2(605, 590)], [Vector2(0, -9), Vector2(630, 432)],
			[Vector2(19, 18), Vector2(915, 880)], [Vector2(21, 0), Vector2(920, 600)],
			[Vector2(-28, -10), Vector2(210, 440)], [Vector2(0, 36), Vector2(620, 1170)],
			[Vector2(0, -30), Vector2(600, 180)],
		],
		"rotulos": {},
	},
	"estrada_veyr": {
		"img": "res://pintados/estrada_veyr.jpeg",
		"ancoras": [
			[Vector2(-56, 36), Vector2(20, 20)], [Vector2(56, 36), Vector2(1004, 20)],
			[Vector2(-56, 416), Vector2(20, 1004)], [Vector2(56, 416), Vector2(1004, 1004)],
			[Vector2(0, 40), Vector2(595, 235)], [Vector2(7, 71), Vector2(510, 330)],
			[Vector2(-7, 109), Vector2(330, 420)], [Vector2(13, 161), Vector2(655, 465)],
			[Vector2(-1, 228), Vector2(560, 650)], [Vector2(-15, 261), Vector2(390, 720)],
			[Vector2(6, 351), Vector2(630, 880)], [Vector2(0, 410), Vector2(520, 1000)],
		],
		"rotulos": {},
		"titulo": Rect2(270, 40, 460, 80),
	},
	"estrada_cinzas": {
		"img": "res://pintados/estrada_cinzas.jpeg",
		"ancoras": [
			[Vector2(40, -96), Vector2(30, 150)], [Vector2(300, -96), Vector2(1150, 180)],
			[Vector2(40, -8), Vector2(30, 770)], [Vector2(300, -8), Vector2(1150, 700)],
			[Vector2(40, -22), Vector2(20, 575)], [Vector2(172, -22), Vector2(560, 555)],
			[Vector2(296, -22), Vector2(1150, 545)], [Vector2(180, -96), Vector2(600, 170)],
			[Vector2(180, -8), Vector2(600, 760)], [Vector2(95, -33), Vector2(140, 440)],
			[Vector2(149, -44), Vector2(350, 440)], [Vector2(205, -32), Vector2(700, 460)],
			[Vector2(300, -52), Vector2(1160, 450)],
		],
		"rotulos": {
			&"posto": Vector2(140, 440), &"carroca": Vector2(110, 570),
			&"aldeia": Vector2(350, 440), &"cemiterio": Vector2(300, 515),
			&"janelas": Vector2(700, 460), &"ruinas_cardo": Vector2(960, 480),
			&"mina": Vector2(900, 310), &"lumen": Vector2(1165, 440),
			&"serra": Vector2(600, 170), &"rio": Vector2(600, 740), &"estrada": Vector2(560, 560),
		},
		"titulo": Rect2(370, 30, 520, 85),
	},
	"lumen": {
		"img": "res://pintados/lumen.jpeg",
		"ancoras": [
			[Vector2(298, -96), Vector2(20, 120)], [Vector2(362, -96), Vector2(800, 120)],
			[Vector2(298, -8), Vector2(20, 1290)], [Vector2(362, -8), Vector2(800, 1290)],
			[Vector2(300, -25), Vector2(100, 655)], [Vector2(346, -25), Vector2(780, 655)],
			[Vector2(330, -10), Vector2(420, 1230)],
		],
		"rotulos": {
			&"casa_antiga": Vector2(265, 520), &"oficina": Vector2(440, 470),
			&"arquivo": Vector2(650, 555), &"porto": Vector2(420, 1190),
			&"muralha": Vector2(45, 400), &"rua_porto": Vector2(400, 900),
			&"cidade": Vector2(300, 660), &"rio": Vector2(600, 1260),
		},
		"titulo": Rect2(110, 45, 600, 95),
	},
	"porto_velho": {
		"img": "res://pintados/porto_velho.jpeg",
		"ancoras": [
			[Vector2(356, -66), Vector2(20, 30)], [Vector2(526, -66), Vector2(1290, 30)],
			[Vector2(356, -6), Vector2(20, 790)], [Vector2(526, -6), Vector2(1290, 790)],
			[Vector2(356, -15), Vector2(20, 640)], [Vector2(441, -9), Vector2(600, 720)],
			[Vector2(450, -13), Vector2(700, 630)], [Vector2(450, -26), Vector2(650, 510)],
			[Vector2(414, -36), Vector2(555, 330)], [Vector2(486, -18), Vector2(1010, 410)],
			[Vector2(505, -17), Vector2(1150, 600)], [Vector2(476, -39), Vector2(1045, 540)],
			[Vector2(450, -60), Vector2(680, 160)],
		],
		"rotulos": {},
		"titulo": Rect2(385, 35, 540, 90),
	},
	"halven": {
		"img": "res://pintados/halven.jpeg",
		"ancoras": [
			[Vector2(430, -96), Vector2(30, 30)], [Vector2(470, -96), Vector2(994, 30)],
			[Vector2(430, -46), Vector2(30, 994)], [Vector2(470, -46), Vector2(994, 994)],
			[Vector2(441, -86), Vector2(325, 160)], [Vector2(459, -86), Vector2(705, 160)],
			[Vector2(441, -54), Vector2(325, 870)], [Vector2(459, -54), Vector2(705, 870)],
			[Vector2(450, -82), Vector2(510, 290)], [Vector2(462, -69), Vector2(770, 550)],
		],
		"rotulos": {&"nave": Vector2(510, 905)},
		"titulo": Rect2(275, 40, 470, 75),
	},
	"salmar": {
		"img": "res://pintados/salmar.jpeg",
		"ancoras": [
			[Vector2(372, -190), Vector2(20, 20)], [Vector2(530, -190), Vector2(1290, 20)],
			[Vector2(372, -106), Vector2(20, 800)], [Vector2(530, -106), Vector2(1290, 800)],
			[Vector2(500, -158), Vector2(1060, 200)], [Vector2(486, -146), Vector2(1105, 260)],
			[Vector2(445, -133), Vector2(650, 530)], [Vector2(460, -163), Vector2(650, 370)],
			[Vector2(408, -141), Vector2(240, 455)], [Vector2(378, -141), Vector2(20, 465)],
			[Vector2(468, -106), Vector2(670, 800)], [Vector2(451, -177), Vector2(560, 150)],
		],
		"rotulos": {},
		"titulo": Rect2(385, 35, 540, 90),
	},
}

static func has(regiao: String) -> bool:
	return MAPS.has(regiao) and ResourceLoader.exists(MAPS[regiao].img)

## A pintura do mapa antigo (ano 2), se existir: mesmo nome com "_antigo".
## Feita no Gemini a partir da de hoje, no mesmo enquadramento (mesma amarração).
static func old_img(regiao: String) -> String:
	if not MAPS.has(regiao):
		return ""
	var base: String = MAPS[regiao].img
	for ext in [".png", ".jpeg", ".jpg"]:
		var p: String = base.get_basename() + "_antigo" + ext
		if ResourceLoader.exists(p):
			return p
	return ""

## Liga o mundo à pintura de uma região.
class Warp:
	var a: Transform2D            # ajuste afim (mundo → pixel)
	var pts: PackedVector2Array   # pontos de amarração no mundo
	var res: PackedVector2Array   # o que o afim erra em cada ponto (pixels)
	var sigma2 := 1.0

	func _init(anchors: Array, world: Rect2) -> void:
		# mínimos quadrados: [x y 1] · M = [u v]
		var s := [[0.0, 0.0, 0.0], [0.0, 0.0, 0.0], [0.0, 0.0, 0.0]]
		var bu := [0.0, 0.0, 0.0]
		var bv := [0.0, 0.0, 0.0]
		for an in anchors:
			var w: Vector2 = an[0]
			var p: Vector2 = an[1]
			var row := [w.x, w.y, 1.0]
			for i in 3:
				for j in 3:
					s[i][j] += row[i] * row[j]
				bu[i] += row[i] * p.x
				bv[i] += row[i] * p.y
		var mu := _solve(s, bu)
		var mv := _solve(s, bv)
		a = Transform2D(Vector2(mu[0], mv[0]), Vector2(mu[1], mv[1]), Vector2(mu[2], mv[2]))
		for an in anchors:
			pts.append(an[0])
			res.append((an[1] as Vector2) - a * (an[0] as Vector2))
		var r := maxf(world.size.x, world.size.y) * 0.18
		sigma2 = r * r

	static func _solve(m: Array, b: Array) -> Array:
		# Cramer 3x3
		var det := func(q: Array) -> float:
			return q[0][0] * (q[1][1] * q[2][2] - q[1][2] * q[2][1]) - q[0][1] * (q[1][0] * q[2][2] - q[1][2] * q[2][0]) + q[0][2] * (q[1][0] * q[2][1] - q[1][1] * q[2][0])
		var d: float = det.call(m)
		var out := [0.0, 0.0, 0.0]
		if absf(d) < 1e-9:
			return out
		for k in 3:
			var q := [m[0].duplicate(), m[1].duplicate(), m[2].duplicate()]
			for i in 3:
				q[i][k] = b[i]
			out[k] = det.call(q) / d
		return out

	func map(w: Vector2) -> Vector2:
		var p := a * w
		# Shepard com alcance: exato em cada ponto, some longe de todos
		var sw := 0.0
		var corr := Vector2.ZERO
		for i in pts.size():
			var d2 := w.distance_squared_to(pts[i])
			var g := exp(-d2 / (2.0 * sigma2)) / (d2 + 0.01)
			sw += g
			corr += res[i] * g
		return p + corr / (sw + 1.0 / sigma2)
