## Mapa da região da Ponte de Arken (Cap. 1), para a Cartography.
## Cada entrada diz onde está na grade, o que era no mapa antigo de Aren e Mara
## (ano 2) e como começa o conhecimento de Aren.
## Diferenças do Cap. 1 (cartografia.md §7; roteiro, Cap. 1, Cena 4: "Uma ponte
## foi destruída. Um povoado desapareceu. Uma nova rota surgiu."):
##   - a Ponte do Moinho virou ruínas no rio;
##   - o Vilarejo de Veyr virou o Bosque das Carroças;
##   - o píer da lagoa é novo (e o abrigo também).
extends RefCounted

const REGIAO := "ponte_arken"
const COLS := 96
const ROWS := 44
const WORLD_RECT := Rect2(-40, -37, 80, 74)
const TITULO := "Ponte de Arken e Campos de Veyr — ano 16"
const ANTIGO_TITULO := "Mapa de Aren e Mara — ano 2"

func cell(x: float, z: float) -> Vector2:
	var u := (Vector2(x, z) - WORLD_RECT.position) / WORLD_RECT.size
	return Vector2(clampi(int(u.x * COLS), 0, COLS - 1), clampi(int(u.y * ROWS), 0, ROWS - 1))

func rect(r: Rect2) -> PackedVector2Array:
	var a := cell(r.position.x, r.position.y)
	var b := cell(r.end.x - 0.01, r.end.y - 0.01)
	var out := PackedVector2Array()
	for y in range(int(a.y), int(b.y) + 1):
		for x in range(int(a.x), int(b.x) + 1):
			out.append(Vector2(x, y))
	return out

func line(p0: Vector2, p1: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := int(maxf(p0.distance_to(p1) / 0.4, 1))
	var seen := {}
	for i in n + 1:
		var p := p0.lerp(p1, float(i) / n)
		var c := cell(p.x, p.y)
		if not seen.has(c):
			seen[c] = true
			out.append(c)
	return out

func _e(id: StringName, nome: String, tipo: StringName, cells: PackedVector2Array, label: Vector2, antigo := false, nivel := 0) -> MapEntry:
	var e := MapEntry.new()
	e.id = id
	e.nome = nome
	e.tipo = tipo
	e.celulas = cells
	e.rotulo = label
	e.no_mapa_antigo = antigo
	e.conhecimento = nivel
	if nivel > 0:
		e.fonte = &"explorado"
	return e

func entries() -> Array[MapEntry]:
	var L: Array[MapEntry] = []
	# visíveis desde a chegada (Aren as vê da estrada)
	L.append(_e(&"rio", "Rio Arken", &"agua", rect(Rect2(-40, -7, 80, 14)), cell(-34, 0), true, 2))
	L.append(_e(&"estrada", "Estrada de Veyr", &"estrada", line(Vector2(0, 36), Vector2(0, 9.6)), cell(1.5, 30), true, 2))
	var cidade := _e(&"cidade", "Muralha de Arken", &"muralha", line(Vector2(-20, -10), Vector2(20, -10)), cell(-8, -12.5), true, 2)
	L.append(cidade)
	# salas do nível (registradas ao entrar: Events.place_discovered)
	L.append(_e(&"campo", "Campos de Veyr", &"campo", rect(Rect2(-14, 13, 28, 23)), cell(-11, 24), true))
	var bosque := _e(&"bosque", "Bosque das Carroças", &"mata", rect(Rect2(-30, 15, 16, 14)), cell(-29, 14), true)
	bosque.antigo_tipo = &"povoado"
	bosque.antigo_nome = "Vilarejo de Veyr"
	bosque.antigo_celulas = rect(Rect2(-27, 17, 10, 8))
	L.append(bosque)
	var lagoa := _e(&"lagoa", "A Lagoa Parada", &"agua", rect(Rect2(14, 15, 10, 8)), cell(14, 25), true)
	lagoa.revela.append(&"pier")
	L.append(lagoa)
	L.append(_e(&"abrigo", "Abrigo", &"abrigo", rect(Rect2(-8, 9, 4, 3)), cell(-12, 8), false))
	L.append(_e(&"arena", "Ponte de Arken", &"ponte", rect(Rect2(-2.2, -9, 4.4, 18)), cell(3, -3), true))
	L.append(_e(&"margem_norte", "Margem Norte", &"estrada", line(Vector2(-20, -8.6), Vector2(20, -8.6)), cell(10, -8.6), true))
	L.append(_e(&"lago_cachoeira", "Queda de Arken", &"agua", rect(Rect2(-33, -13, 10, 6)), cell(-35, -15), true))
	# novos e mudados (as diferenças)
	var pier := _e(&"pier", "Píer", &"estrada", line(Vector2(13.2, 19), Vector2(19.2, 19)), cell(13, 21), false)
	L.append(pier)
	var ruinas := _e(&"ruinas_moinho", "Ruínas do Moinho", &"ruina", rect(Rect2(19.6, -6.5, 2.8, 13)), cell(23.5, -2), true)
	ruinas.antigo_tipo = &"ponte"
	ruinas.antigo_nome = "Ponte do Moinho"
	var velha := MapNote.new()
	velha.texto = "Ponte do Moinho. Atravessamos aqui na chuva."
	velha.tom = &"mara"
	ruinas.anotacoes.append(velha)
	L.append(ruinas)
	var capela := _e(&"capela", "Capela de Veyr", &"ponto", rect(Rect2(7.5, 26.5, 5, 5)), cell(13, 27), true)
	var mara := MapNote.new()
	mara.texto = "Capela. Sino bonito."
	mara.tom = &"mara"
	capela.anotacoes.append(mara)
	L.append(capela)
	# o platô a leste da lagoa (sempre esteve lá)
	L.append(_e(&"alto", "Alto de Veyr", &"colina", rect(Rect2(28, 14, 9, 14)), cell(28.2, 13.2), true))
	# passagem só relatada (o soldado ferido conta)
	L.append(_e(&"vau_moinho", "Vau do Moinho", &"passagem", line(Vector2(21, 7.4), Vector2(21, 1.5)), cell(22.5, 5), false))
	return L
