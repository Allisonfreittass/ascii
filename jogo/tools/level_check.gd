## Verifica o grafo e o ritmo de um nível (método da skill de level design).
## Uso: godot --headless --path jogo --script res://tools/level_check.gd
## Sai com código 1 se algo falhar.
extends SceneTree

const Layout := preload("res://world/greybox/ponte_arken_layout.gd")
const ItemDB := preload("res://core/item_db.gd")

var errors: Array[String] = []

func _init() -> void:
	_check_items()
	_check_two_way()
	_check_reachability()
	_check_pacing()
	if errors.is_empty():
		print("NÍVEL OK: %d salas, %d momentos" % [Layout.ROOMS.size(), Layout.BEATS.size()])
	else:
		for e in errors:
			print("ERRO: ", e)
	quit(0 if errors.is_empty() else 1)

func _check_items() -> void:
	for id in Layout.ROOMS:
		for g in Layout.ROOMS[id].grants:
			if not str(g).begins_with("flag:") and not str(g).begins_with("mapa:") and ItemDB.get_item(g).is_empty():
				errors.append("sala %s dá item desconhecido %s" % [id, g])
		for ex in Layout.ROOMS[id].exits:
			if not Layout.ROOMS.has(ex.to):
				errors.append("sala %s sai para sala inexistente %s" % [id, ex.to])

## Toda saída tem volta, a menos que marcada como mão única (e nesse caso o
## destino precisa ter outra saída: sem beco sem saída depois de uma queda).
func _check_two_way() -> void:
	for id in Layout.ROOMS:
		for ex in Layout.ROOMS[id].exits:
			var back := false
			for ex2 in Layout.ROOMS[ex.to].exits:
				if ex2.to == id:
					back = true
			if not back and not ex.get("one_way", false):
				errors.append("saída %s → %s não tem volta (marque one_way se for de propósito)" % [id, ex.to])
			if ex.get("one_way", false) and Layout.ROOMS[ex.to].exits.is_empty():
				errors.append("queda %s → %s leva a beco sem saída" % [id, ex.to])

## Busca em (sala, chaves que já tenho): o objetivo e todos os itens precisam
## ser alcançáveis na ordem certa (a chave não pode estar atrás da própria porta).
func _check_reachability() -> void:
	var start := [Layout.START, []]
	var seen := {}
	var queue := [start]
	var rooms_seen := {}
	var items_seen := {}
	while not queue.is_empty():
		var st: Array = queue.pop_front()
		var room: String = st[0]
		var keys: Array = (st[1] as Array).duplicate()
		for g in Layout.ROOMS[room].grants:
			if not keys.has(g):
				keys.append(g)
			items_seen[g] = true
		keys.sort()
		var key := room + "|" + ",".join(keys)
		if seen.has(key):
			continue
		seen[key] = true
		rooms_seen[room] = true
		for ex in Layout.ROOMS[room].exits:
			var need: String = ex.get("needs", "")
			if need == "" or keys.has(need):
				queue.append([ex.to, keys])
	if not rooms_seen.has(Layout.GOAL):
		errors.append("objetivo %s inalcançável" % Layout.GOAL)
	for id in Layout.ROOMS:
		if not rooms_seen.has(id):
			errors.append("sala %s inalcançável" % id)
		for g in Layout.ROOMS[id].grants:
			if not items_seen.has(g):
				errors.append("item %s inalcançável" % g)

## Ritmo em dente de serra: no máximo 2 momentos intensos seguidos, descanso
## antes de cada clímax, não abrir com clímax.
func _check_pacing() -> void:
	var run := 0
	for i in Layout.BEATS.size():
		var b: Dictionary = Layout.BEATS[i]
		if not Layout.ROOMS.has(b.room):
			errors.append("momento %d em sala inexistente %s" % [i, b.room])
		run = run + 1 if b.intensity >= 0.7 else 0
		if run > 2:
			errors.append("mais de 2 momentos intensos seguidos (até %s)" % b.room)
		if b.type == "climax":
			if i == 0:
				errors.append("o nível abre com o clímax")
			elif Layout.BEATS[i - 1].type != "rest":
				errors.append("clímax em %s sem descanso antes" % b.room)
