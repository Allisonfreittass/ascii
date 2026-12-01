## Mundo contínuo em chunks (tecnico/arquitetura.md §8). Carrega, em segundo
## plano, os chunks de terreno em volta de Aren e solta os que ficaram longe.
## Cada chunk é montado inteiro numa thread (WorkerThreadPool): alturas, malhas
## (chão e rocha), estrada, colisão, grama, árvores, pedras e os gêmeos de ID
## do filtro ASCII. A thread principal só põe na árvore um chunk pronto por
## quadro (sem tela de load e sem soluço).
## O estado que importa (baús, variantes) vive nas flags globais, então soltar
## um chunk não perde nada.
extends Node3D

const Gen := preload("res://world/stream/terrain_gen.gd")
const LowPoly := preload("res://world/props/lowpoly.gd")
const GrassField := preload("res://world/props/grass_field.gd")
const Props := preload("res://world/stream/cinzas_props.gd")
const LumenCity := preload("res://world/stream/lumen_city.gd")
const LumenMap := preload("res://world/stream/lumen_map.gd")
const PortoVelho := preload("res://world/stream/porto_velho.gd")
const PortoMap := preload("res://world/stream/porto_velho_map.gd")
const Halven := preload("res://world/stream/halven.gd")
const HalvenMap := preload("res://world/stream/halven_map.gd")
const Salmar := preload("res://world/stream/salmar.gd")
const SalmarMap := preload("res://world/stream/salmar_map.gd")
const EstradaAntiga := preload("res://world/stream/estrada_antiga.gd")
const SideStories := preload("res://world/stream/side_stories.gd")
const CinzasLife := preload("res://world/stream/cinzas_life.gd")
const PortoLife := preload("res://world/stream/porto_life.gd")
const HalvenLife := preload("res://world/stream/halven_life.gd")
const SalmarLife := preload("res://world/stream/salmar_life.gd")
const PointWalker := preload("res://world/props/point_walker.gd")
const RoadWalker := preload("res://world/props/road_walker.gd")
const Brain := preload("res://actors/enemies/desertor/brain.gd")
const Bush := preload("res://world/props/bush.gd")
const NpcLife := preload("res://world/props/npc_life.gd")
const EstradaVeyr := preload("res://world/greybox/estrada_veyr.gd")
const VeyrMap := preload("res://world/greybox/estrada_veyr_map.gd")
const CutsceneScript := preload("res://world/cinematics/cutscene.gd")
const WATER_SHADER := preload("res://world/props/water.gdshader")
const CinzasMap := preload("res://world/stream/estrada_cinzas_map.gd")
const Interactable := preload("res://world/props/interactable.gd")
const Gate := preload("res://world/props/gate.gd")

## Carrega chunks cujo centro está a menos disto de Aren; solta além de unload.
@export var load_radius := 58.0
@export var unload_radius := 84.0
@export var max_builds := 2

## Material ASCII de cada parte (ids de materials.tres).
const MID_GROUND := 5
const MID_ROCK := 25
const MID_ROAD := 3
const MID_TREE := 10
const MID_STONE := 2

var loaded := {}          # Vector2i -> Node3D
var _pending := {}        # Vector2i -> task id
var _ready_q: Array = []  # [Vector2i, Node3D]
var _mutex := Mutex.new()
var view: Node            # AsciiView (gêmeos de ID)
var stats := {"montados": 0, "soltos": 0, "max_ms_anexar": 0.0}
var _announced := false
var _npcs := {}
var _barricade_started := false
var _late_grass: Array = []   # [chunk, grama] a pôr no próximo quadro
var _npc_queue: Array = []   # [chunk, nome, posição, rotação, nó, prompt, aparência]
var _climb := false
var _storm := false            # id -> Node (personagens da estrada, na thread principal)

## Mapa da região (Cartography troca de mapa ao cruzar x = 40) e nomes dos lugares.
func _region_and_places(p: Vector2) -> void:
	# três mapas: Ponte de Arken (x < 40), Estrada das Cinzas, Lúmen (dentro das muralhas)
	var want := ""
	if p.y > 38.5 and p.x < Gen.X0 - 1.0:
		want = VeyrMap.REGIAO
	elif p.x < Gen.X0 - 1.0:
		want = "ponte_arken"
	elif p.x > Gen.COAST_X0 and p.y < -108.0:
		want = SalmarMap.REGIAO
	elif Gen.HALVEN.grow(10.0).has_point(p):
		want = HalvenMap.REGIAO
	elif p.x > 357.0:
		want = PortoMap.REGIAO
	elif p.x > Gen.LUMEN_X + 1.0 and p.x < 355.0:
		want = LumenMap.REGIAO
	elif p.x > Gen.X0 + 1.0 and p.x < Gen.LUMEN_X - 1.0:
		want = CinzasMap.REGIAO
	if want != "" and Cartography.regiao != want:
		match want:
			"ponte_arken":
				Cartography.set_region(load("res://world/greybox/ponte_arken_map.gd"))
			VeyrMap.REGIAO:
				Cartography.set_region(VeyrMap)
			CinzasMap.REGIAO:
				Cartography.set_region(CinzasMap)
				if not _announced:
					_announced = true
					Events.place_discovered.emit("estrada", "Estrada das Cinzas")
			LumenMap.REGIAO:
				Cartography.set_region(LumenMap)
				Events.place_discovered.emit("cidade", "Lúmen")
			SalmarMap.REGIAO:
				Cartography.set_region(SalmarMap)
			HalvenMap.REGIAO:
				Cartography.set_region(HalvenMap)
			PortoMap.REGIAO:
				Cartography.set_region(PortoMap)
				Events.place_discovered.emit("trilha_rio", "Porto Velho")
	if Cartography.regiao == VeyrMap.REGIAO:
		for pl in EstradaVeyr.places():
			if p.distance_to(pl.p) < 7.0:
				Events.place_discovered.emit(pl.id, pl.nome)
		# o mirante: a primeira vez lá em cima, a câmera abre para o vale
		var mp := EstradaVeyr.mirante()
		if p.distance_to(mp) < 3.0 and not NarrativeState.get_flag("veyr.mirante", false) and not InkBridge.active:
			NarrativeState.set_flag("veyr.mirante", true)
			_mirante_view()
		return
	if Cartography.regiao == SalmarMap.REGIAO:
		for pl in Salmar.places() + EstradaAntiga.places():
			if p.distance_to(pl.p) < 7.0:
				Events.place_discovered.emit(pl.id, pl.nome)
		# a subida do farol é silenciosa: a música some e as faixas de cinema
		# entram até a primeira conversa com Mara
		var pl3 := get_tree().get_first_node_in_group("jogador") as Node3D
		if pl3 and _mara_at_top() and p.distance_to(Gen.FAROL) < Salmar.TOWER_R + 2.5 \
				and pl3.global_position.y > Gen.height(Gen.FAROL.x, Gen.FAROL.y) + 2.0 and not _climb:
			_climb = true
			Sound.music_hold = true
			Events.cinematic.emit(true)
		return
	if Cartography.regiao == HalvenMap.REGIAO:
		for pl in Halven.places():
			if p.distance_to(pl.p) < 6.0:
				Events.place_discovered.emit(pl.id, pl.nome)
		return
	if Cartography.regiao == PortoMap.REGIAO:
		for pl in PortoVelho.places() + PortoLife.places():
			if p.distance_to(pl.p) < 8.0:
				Events.place_discovered.emit(pl.id, pl.nome)
		# a cena da barricada começa sozinha ao chegar perto (uma vez)
		if p.distance_to(Vector2(Gen.BARRICADE_X, -17.0)) < 9.0 and str(NarrativeState.get_flag("cap4.resposta", "")) == "" \
				and not InkBridge.active and not _barricade_started:
			_barricade_started = true
			Events.place_discovered.emit("barricada", "A barricada")
			InkBridge.run("cap4_barricada")
		return
	if Cartography.regiao == LumenMap.REGIAO:
		for pl in LumenCity.places():
			if p.distance_to(pl.p) < 7.0:
				Events.place_discovered.emit(pl.id, pl.nome)
		return
	if Cartography.regiao != CinzasMap.REGIAO:
		return
	for lm in Gen.LANDMARKS:
		if p.distance_to(Gen.landmark_pos(lm)) < float(lm.r) + 3.0:
			Events.place_discovered.emit(lm.id, lm.nome)
	for pl in CinzasLife.places():
		if p.distance_to(pl.p) < 6.0:
			Events.place_discovered.emit(pl.id, pl.nome)
	# Cena 4: chegando ao abrigo pela primeira vez, a tempestade
	if not NarrativeState.get_flag("cap2.abrigo", false) and not _storm and p.distance_to(CinzasLife.shelter()) < 16.0:
		_storm = true
		var clima := get_tree().current_scene.find_child("Clima", false, false) if get_tree().current_scene else null
		if clima and clima.has_method("set_estado"):
			clima.set_estado(3)
	if p.x > Gen.LUMEN_X - 30.0:
		Events.place_discovered.emit("lumen", "Lúmen")

func _process(_delta: float) -> void:
	var tt := Time.get_ticks_msec() / 1000.0
	for b in get_tree().get_nodes_in_group("boia"):
		var ph: float = b.get_meta("boia", 0.0)
		(b as Node3D).position.y = -0.58 + sin(tt * 0.9 + ph) * 0.03
		(b as Node3D).rotation.z = sin(tt * 0.6 + ph) * 0.08
	var pl := get_tree().get_first_node_in_group("jogador") as Node3D
	if pl == null:
		return
	if view == null:
		view = get_tree().get_first_node_in_group("ascii_view")
	var p := Vector2(pl.global_position.x, pl.global_position.z)
	var c := Gen.chunk_of(p.x, p.y)
	_region_and_places(p)
	# 0) Aren apareceu dentro do domínio sem chão (início, save): monta já o chunk
	#    sob os pés, nesta thread (um soluço só, no instante em que ele aparece)
	if Gen.in_domain(p.x, p.y) and not loaded.has(c):
		if _pending.has(c):
			if _pending[c] >= 0:
				WorkerThreadPool.wait_for_task_completion(_pending[c])
				_pending[c] = -1
		else:
			_build(c)
			_pending[c] = -1
		_attach_key(c)
	# 1) pedir os que faltam (mais perto primeiro)
	var reach := int(ceil(load_radius / Gen.CHUNK)) + 1
	var want: Array = []
	for di in range(-reach, reach + 1):
		for dk in range(-reach, reach + 1):
			var key := Vector2i(c.x + di, c.y + dk)
			if key.x < 0 or key.y < 0:
				continue
			var d := Gen.chunk_rect(key.x, key.y).get_center().distance_to(p)
			if d < load_radius and not loaded.has(key) and not _pending.has(key):
				want.append([d, key])
	want.sort_custom(func(a, b): return a[0] < b[0])
	for w in want:
		if _pending.size() >= max_builds:
			break
		var key: Vector2i = w[1]
		_pending[key] = WorkerThreadPool.add_task(_build.bind(key))
	# 1a) a grama de um chunk montado no quadro anterior
	if not _late_grass.is_empty():
		var lg: Array = _late_grass.pop_front()
		if is_instance_valid(lg[0]):
			(lg[0] as Node).add_child(lg[1])
		else:
			(lg[1] as Node).free()
	# 1b) uma pessoa da fila por quadro (o chunk pode ter sido solto)
	while not _npc_queue.is_empty():
		var it: Array = _npc_queue.pop_front()
		if is_instance_valid(it[0]):
			if it.size() == 4:
				_enemy(it[0], it[1], it[2])
			else:
				var made := _npc(it[0], it[1], it[2], it[3], it[4], it[5], it[6])
				if it.size() > 7:
					_npc_extra(made, it[7])
			break
	# 2) pôr na árvore no máximo um pronto por quadro
	_mutex.lock()
	var item = _ready_q.pop_front() if not _ready_q.is_empty() else null
	_mutex.unlock()
	if item != null:
		_attach(item)
	# 3) soltar os longe
	for key3 in loaded.keys():
		if Gen.chunk_rect(key3.x, key3.y).get_center().distance_to(p) > unload_radius:
			loaded[key3].queue_free()
			loaded.erase(key3)
			stats.soltos += 1

func _attach(item: Array) -> void:
	var key: Vector2i = item[0]
	if _pending.has(key) and _pending[key] >= 0:
		WorkerThreadPool.wait_for_task_completion(_pending[key])
	_pending.erase(key)
	if loaded.has(key):
		(item[1] as Node).free()
		return
	var t0 := Time.get_ticks_usec()
	add_child(item[1])
	loaded[key] = item[1]
	_spawn_npcs(item[1], key)
	if (item[1] as Node).has_meta("grama_pendente"):
		_late_grass.append([item[1], item[1].get_meta("grama_pendente")])
		(item[1] as Node).remove_meta("grama_pendente")
	stats.montados += 1
	stats.max_ms_anexar = maxf(stats.max_ms_anexar, (Time.get_ticks_usec() - t0) / 1000.0)

## Tira da fila e põe na árvore o chunk `key` (já montado).
func _attach_key(key: Vector2i) -> void:
	_mutex.lock()
	var found = null
	for i in _ready_q.size():
		if _ready_q[i][0] == key:
			found = _ready_q[i]
			_ready_q.remove_at(i)
			break
	_mutex.unlock()
	if found != null:
		_attach(found)

## Personagens dos chunks (na thread principal: aren.gd monta o modelo no _ready).
func _spawn_npcs(root: Node3D, key: Vector2i) -> void:
	var r := Gen.chunk_rect(key.x, key.y)
	for lm in Gen.LANDMARKS:
		if lm.id == "carroca" and r.has_point(Gen.landmark_pos(lm)):
			var p := Gen.landmark_pos(lm) + Vector2(1.2, 1.6)
			_npc(root, "Elian", Vector3(p.x, Gen.height(p.x, p.y) + 1.2, p.y), -2.4, "cap2_elian", "falar com o homem da carroça",
				{"material": 24, "elmo": "nenhum", "cruz": false, "carta": false, "escudo_costas": false, "capa": false, "ombreiras": false,
				"cores": {"WHITE": Color(0.42, 0.36, 0.28), "MAIL": Color(0.4, 0.37, 0.33), "PLATE": Color(0.28, 0.22, 0.16)}})
	# Mara: no topo do farol até a Cena 1 (conversa sozinha ao chegar perto);
	# depois, na casa dela
	# Cap. 8: depois da estrada antiga, ela está de novo no alto, ao pôr do sol
	if not _npcs.has("Mara") or not is_instance_valid(_npcs["Mara"]):
		var at_top := _mara_at_top()
		var mp: Vector3 = Salmar.top() + Vector3(1.0, 1.2, 1.2) if at_top else Vector3(Salmar.MARA_HOUSE.x + 0.8, Gen.height(Salmar.MARA_HOUSE.x, Salmar.MARA_HOUSE.y) + 1.2, Salmar.MARA_HOUSE.y)
		if r.has_point(Vector2(mp.x, mp.z)):
			_mara_npc(root, at_top)
	for n in LumenCity.npcs() + PortoVelho.npcs() + Halven.npcs() + Salmar.npcs() + SideStories.npcs():
		if n.nome == "Seris" and str(NarrativeState.get_flag("cap4.seris", "")) != "":
			continue   # depois do confronto, Seris não volta para a barricada
		if r.has_point(n.p):
			var q: Vector2 = n.p
			var gy := Gen.height(q.x, q.y) if q.x < Gen.LUMEN_X - 1.0 else 0.0
			# um por quadro: montar o modelo de cada pessoa custa caro
			_npc_queue.append([root, n.nome, Vector3(q.x, gy + 1.2, q.y), n.rot, n.knot, n.prompt, n.look])
	# a gente e os saqueadores da Estrada das Cinzas (um por quadro)
	for n in CinzasLife.npcs() + PortoLife.npcs() + HalvenLife.npcs() + SalmarLife.npcs():
		if r.has_point(n.p):
			var q2: Vector2 = n.p
			_npc_queue.append([root, n.nome, Vector3(q2.x, Gen.height(q2.x, q2.y) + 1.2, q2.y), n.rot, n.knot, n.prompt, n.look, n])
	for e in CinzasLife.enemies() + PortoLife.enemies():
		if r.has_point(e.p) and not NarrativeState.get_flag("cinzas.morto." + e.nome, false):
			var q3: Vector2 = e.p
			_npc_queue.append([root, e.nome, Vector3(q3.x, Gen.height(q3.x, q3.y) + 1.2, q3.y), "inimigo"])
	var gz := Gen.road_z(Gen.LUMEN_X)
	if r.has_point(Vector2(Gen.LUMEN_X - 2.0, gz)):
		var gate := Node3D.new()
		gate.set_script(Gate)
		gate.name = "PortaoLumen"
		gate.boss_id = "portao_lumen"
		gate.width = 4.6
		gate.height = 4.6
		gate.position = Vector3(Gen.LUMEN_X - 0.6, 0.0, gz)
		gate.rotation.y = PI * 0.5
		root.add_child(gate)
		var guard := _npc(root, "Guarda", Vector3(Gen.LUMEN_X - 3.0, 1.2, gz + 2.6), -PI * 0.5, "cap3_guarda", "falar com a guarda",
			{"material": 23, "elmo": "chapeu", "cruz": false, "carta": false, "escudo_costas": false, "escudo_braco": true, "capa": false,
			"cores": {"WHITE": Color(0.3, 0.36, 0.5), "MAIL": Color(0.5, 0.5, 0.52), "PLATE": Color(0.4, 0.4, 0.44)}})
		guard.set_meta("portao", gate)
		if NarrativeState.get_flag("cap3.portao_aberto", false):
			gate.call_deferred("_on_boss_resolved", "portao_lumen", "aberto")

func _npc(root: Node3D, nm: String, pos: Vector3, rot: float, knot: String, prompt: String, look: Dictionary) -> CharacterBody3D:
	var s := CharacterBody3D.new()
	s.name = nm
	s.set_script(load("res://actors/aren/aren.gd"))
	s.is_player = false
	s.combat_enabled = false
	s.aparencia = look
	s.position = pos
	s.rotation.y = rot
	s.add_to_group("ascii_halo")
	var cs := CollisionShape3D.new()
	cs.shape = CapsuleShape3D.new()
	s.add_child(cs)
	root.add_child(s)
	if knot == "":
		s.set_cutscene.call_deferred(true)
		_npcs[nm] = s
		if view and view.has_method("_make_id_twins"):
			view._make_id_twins(s, 6)
		return s
	var talk := Node3D.new()
	talk.set_script(Interactable)
	talk.name = "Falar"
	talk.knot = knot
	talk.prompt = prompt
	talk.reach = 1.8
	# pode voltar a falar: o Ink tem o ramo da volta (e a Cena 6 do Cap. 3 é
	# justamente a segunda visita a Neris)
	talk.once = false
	s.add_child(talk)
	# vira para Aren quando ele chega perto (world/props/npc_life.gd)
	var life := Node.new()
	life.set_script(NpcLife)
	s.add_child(life)
	if view and view.has_method("_make_id_twins"):
		view._make_id_twins(s, 6)
	_npcs[nm] = s
	return s

## Mara no alto do farol: na chegada (Cap. 6, Cena 1) e na última conversa (Cap. 8).
func _mara_at_top() -> bool:
	if str(NarrativeState.get_flag("cap6.farol", "")) == "":
		return true
	return NarrativeState.get_flag("cap7.fim", false) and str(NarrativeState.get_flag("cap8.decisao", "")) == ""

func _mara_npc(root: Node3D, at_top: bool) -> CharacterBody3D:
	var first := str(NarrativeState.get_flag("cap6.farol", "")) == ""
	var mp: Vector3 = Salmar.top() + Vector3(1.0, 1.2, 1.2) if at_top else Vector3(Salmar.MARA_HOUSE.x + 0.8, Gen.height(Salmar.MARA_HOUSE.x, Salmar.MARA_HOUSE.y) + 1.2, Salmar.MARA_HOUSE.y)
	var knot := ("cap6_farol" if first else "cap8_ultima") if at_top else "cap6_mara"
	var m := _npc(root, "Mara", mp, PI if at_top else 0.0, knot, "falar com Mara", Salmar.mara_look())
	if at_top:
		m.get_node("Falar").auto = true
		m.get_node("Falar").reach = 2.6
	return m

## Extras das pessoas da Estrada das Cinzas: quem anda pela estrada; o velho
## do abrigo fala sozinho na primeira vez.
func _npc_extra(npc: CharacterBody3D, n: Dictionary) -> void:
	if n.has("anda"):
		var w := Node.new()
		w.set_script(RoadWalker)
		w.xa = CinzasLife.WALK_X.x
		w.xb = CinzasLife.WALK_X.y
		w.lag = n.anda
		w.side = 0.6 if n.anda == 0.0 else -0.4
		npc.add_child(w)
	if n.has("vai"):
		var pw := Node.new()
		pw.set_script(PointWalker)
		pw.a = n.vai[0]
		pw.b = n.vai[1]
		pw.knot = n.knot
		npc.add_child(pw)
	if n.has("rotina"):
		# hora de sair e de voltar para casa (world/props/routine.gd)
		var rt := Node.new()
		rt.set_script(load("res://world/props/routine.gd"))
		rt.name = "Rotina"
		rt.casa = n.rotina[0]
		rt.sai = n.rotina[1]
		rt.volta = n.rotina[2]
		rt.trabalho = n.p
		rt.knot = n.knot
		npc.add_child(rt)
	if n.has("escala"):
		# criança: o modelo menor; a cápsula sobe para o pé ficar no chão
		var e: float = n.escala
		npc.model.root.scale = Vector3.ONE * e
		for ch in npc.get_children():
			if ch is CollisionShape3D:
				(ch as CollisionShape3D).position.y += 0.88 * (1.0 - e)
	if n.get("abrigo", false) and not NarrativeState.get_flag("cap2.abrigo", false):
		npc.get_node("Falar").auto = true
		npc.get_node("Falar").reach = 3.0

## Saqueador da Estrada das Cinzas (os mortos ficam mortos). O tipo vem do
## nome (estável: o mesmo saqueador é sempre do mesmo tipo).
func _enemy(root: Node3D, nm: String, pos: Vector3) -> void:
	var sc := get_tree().current_scene
	if sc == null or not sc.has_method("_fighter"):
		return
	var tipo := enemy_kind(nm)
	var look := enemy_look(tipo)
	var st := {"vida_max": 80.0, "equilibrio_max": 35.0, "estamina_max": 0.0}
	var scale := 1.0
	if tipo == "brutamontes":
		st = {"vida_max": 150.0, "equilibrio_max": 110.0, "estamina_max": 0.0, "regen_equilibrio": 14.0}
		scale = 1.18
	elif tipo == "lanceiro":
		st = {"vida_max": 65.0, "equilibrio_max": 30.0, "estamina_max": 0.0}
	var d: CharacterBody3D = sc._fighter(root, nm, pos, look, ["desertor_corte", "desertor_estocada", "desertor_chute"], st, scale, 0.35 * scale)
	d.rotation.y = randf() * TAU
	if tipo == "brutamontes":
		d.walk_speed = 1.7
		d.run_speed = 3.2
	var b := Node.new()
	b.set_script(Brain)
	b.tipo = tipo
	b.name = "Cerebro"
	b.add_to_group("cerebro_inimigo")
	d.add_child(b)
	if view and view.has_method("_make_id_twins"):
		view._make_id_twins(d, 18)

## Tipo de um saqueador pelo nome (estável entre visitas).
static func enemy_kind(nm: String) -> String:
	var h := absi(hash(nm)) % 10
	return "brutamontes" if h < 3 else ("lanceiro" if h < 6 else "espadachim")

## Aparência por tipo: o lanceiro leve, sem capa, de chapéu; o brutamontes de
## elmo fechado, placa escura; o espadachim como sempre.
static func enemy_look(tipo: String) -> Dictionary:
	match tipo:
		"lanceiro":
			return {"material": 18, "cruz": false, "carta": false, "escudo_costas": false, "elmo": "chapeu", "capa": false, "lanca": true,
				"cores": {"WHITE": Color(0.46, 0.4, 0.28), "MAIL": Color(0.4, 0.36, 0.3), "PLATE": Color(0.36, 0.32, 0.26)}}
		"brutamontes":
			return {"material": 18, "cruz": false, "carta": false, "escudo_costas": false, "elmo": "fechado", "ombreiras": true,
				"capa_comprimento": [0.34, 0.3, 0.24, 0.18],
				"cores": {"WHITE": Color(0.26, 0.24, 0.22), "CAPE": Color(0.2, 0.12, 0.1), "PLATE": Color(0.24, 0.24, 0.26)}}
	return {"material": 18, "cruz": false, "carta": false, "escudo_costas": false, "elmo": "chapeu",
		"capa_comprimento": [0.3, 0.28, 0.22, 0.16],
		"cores": {"WHITE": Color(0.34, 0.31, 0.26), "CAPE": Color(0.24, 0.22, 0.18), "PLATE": Color(0.3, 0.29, 0.27)}}

## A guarda abre o portão quando a conversa termina ("Ela abre caminho.").
## A luta com Seris (Chefe 2) fica num nó próprio, fora dos chunks.
var seris_fight: Node3D

func _ready() -> void:
	seris_fight = Node3D.new()
	seris_fight.set_script(load("res://actors/bosses/seris/fight.gd"))
	seris_fight.name = "LutaSeris"
	add_child(seris_fight)
	var edran_fight := Node3D.new()
	edran_fight.set_script(load("res://actors/bosses/edran/fight.gd"))
	edran_fight.name = "LutaEdran"
	add_child(edran_fight)
	var figura_fight := Node3D.new()
	figura_fight.set_script(load("res://actors/bosses/figura/fight.gd"))
	figura_fight.name = "LutaFigura"
	add_child(figura_fight)
	Events.dialogue_ended.connect(_on_dialogue_ended_salmar)
	Events.actor_died.connect(func(a):
		if a and str(a.name).begins_with("Saqueador"):
			NarrativeState.set_flag("cinzas.morto." + str(a.name), true))
	Events.dialogue_ended.connect(func(k):
		if k == "cap2_abrigo" and _npcs.has("VelhoAbrigo") and is_instance_valid(_npcs["VelhoAbrigo"]):
			_npcs["VelhoAbrigo"].get_node("Falar").auto = false
		elif k == "cap2_aldeia_moradora" and Cartography.regiao == CinzasMap.REGIAO:
			Cartography.set_region(CinzasMap))   # o nome novo da aldeia no mapa
	Events.story_event.connect(func(k, v): if k == "cena" and v == "noite_mapas": _night_maps())
	# Cap. 7 → 8: depois da estrada antiga, Mara espera no alto do farol
	Events.story_event.connect(func(k, v): if k == "cena" and v == "volta_farol": _mara_to_top.call_deferred())
	var ending := Node.new()
	ending.set_script(load("res://world/cinematics/ending.gd"))
	ending.name = "Finais"
	add_child(ending)
	Events.dialogue_ended.connect(func(k):
		if k == "cap3_guarda" and _npcs.has("Guarda") and is_instance_valid(_npcs["Guarda"]):
			var g: Node = _npcs["Guarda"].get_meta("portao")
			if is_instance_valid(g):
				g._on_boss_resolved("portao_lumen", "aberto")
				NarrativeState.set_flag("cap3.portao_aberto", true))

## Depois da Cena 1: a música volta devagar e Mara desce para a casa.
func _on_dialogue_ended_salmar(k: String) -> void:
	if k == "cap8_ultima":
		_climb = false   # os finais seguram a música e a câmera daqui em diante
		# a última conversa não recomeça: Mara não tem mais o que pedir
		if _npcs.has("Mara") and is_instance_valid(_npcs["Mara"]):
			var talk: Node = _npcs["Mara"].get_node_or_null("Falar")
			if talk:
				talk.queue_free()
		return
	if k != "cap6_farol":
		return
	if _climb:
		_climb = false
		Events.cinematic.emit(false)
	Sound.music_hold = false
	if _npcs.has("Mara") and is_instance_valid(_npcs["Mara"]):
		_npcs["Mara"].queue_free()
		_npcs.erase("Mara")
	var hp := Vector3(Salmar.MARA_HOUSE.x + 0.8, Gen.height(Salmar.MARA_HOUSE.x, Salmar.MARA_HOUSE.y) + 1.2, Salmar.MARA_HOUSE.y)
	_npc(self, "Mara", hp, 0.0, "cap6_mara", "falar com Mara", Salmar.mara_look())

## O mirante da Estrada de Veyr: a câmera sobe e mostra o vale para o norte,
## até a ravina e os campos.
func _mirante_view() -> void:
	var cs: Node = CutsceneScript.new()
	add_child(cs)
	var z := EstradaVeyr.MIRANTE_Z - 34.0
	await cs.play([
		{"at": Vector3(EstradaVeyr.road_x(z), 0.0, z), "size": 34.0, "pitch": 26.0, "dur": 3.0, "hold": 3.5,
			"line": ["", "Lá embaixo, depois da ravina, os Campos de Veyr. A guerra acabou há dois anos. O campo ainda não sabe."]},
	])
	cs.queue_free()

func _mara_to_top() -> void:
	if _npcs.has("Mara") and is_instance_valid(_npcs["Mara"]):
		_npcs["Mara"].queue_free()
		_npcs.erase("Mara")
	_mara_npc(self, true)

## Cena 6: a noite e a câmera sobre os dois mapas.
func _night_maps() -> void:
	var sky := get_tree().get_first_node_in_group("tempo")
	if sky:
		sky.hour = 22.5
	NarrativeState.set_flag("cap6.fim", true)
	# o telhado sai do caminho da câmera, de cima para a mesa
	for rf in get_tree().get_nodes_in_group("telhado_hospedes"):
		rf.visible = false
	var cs: Node = CutsceneScript.new()
	add_child(cs)
	var t := Vector3(Salmar.GUEST_HOUSE.x, Gen.height(Salmar.GUEST_HOUSE.x, Salmar.GUEST_HOUSE.y) + 0.8, Salmar.GUEST_HOUSE.y - 0.5)
	await cs.play([
		{"at": t, "size": 6.0, "pitch": 55.0, "dur": 1.5, "hold": 1.0},
		{"at": t + Vector3(0.4, 0, 0), "size": 2.6, "pitch": 72.0, "dur": 4.0, "hold": 4.0},
	])
	cs.queue_free()
	for rf in get_tree().get_nodes_in_group("telhado_hospedes"):
		if is_instance_valid(rf):
			rf.visible = true

func _exit_tree() -> void:
	for key in _pending:
		if _pending[key] >= 0:
			WorkerThreadPool.wait_for_task_completion(_pending[key])
	_pending.clear()
	for item in _ready_q:
		(item[1] as Node).free()
	_ready_q.clear()

# ------------------------------------------------------------------ montagem (thread)

func _build(key: Vector2i) -> void:
	var r := Gen.chunk_rect(key.x, key.y)
	var root := Node3D.new()
	root.name = "Chunk_%d_%d" % [key.x, key.y]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var n := int(Gen.CHUNK) + 1
	var hs := PackedFloat32Array()
	hs.resize(n * n)
	for iz in n:
		for ix in n:
			hs[iz * n + ix] = Gen.height(r.position.x + ix, r.position.y + iz)
	_terrain(root, r, hs, n)
	_road(root, r)
	_collision(root, r, hs, n)
	_scatter(root, r, rng)
	for lm in Gen.LANDMARKS:
		if r.has_point(Gen.landmark_pos(lm)):
			Props.build_landmark(root, lm)
	Props.build_fields(root, r)
	if r.end.x > Gen.LUMEN_X - 2.0:
		Props.build_lumen(root, r, rng)
		LumenCity.build(root, r)
		_river_water(root, r)
	if r.end.x > Gen.PORTO_X0 - 4.0:
		PortoVelho.build(root, r)
		Halven.build(root, r)
	if r.end.x > Gen.COAST_X0 - 4.0:
		Salmar.build(root, r)
		EstradaAntiga.build(root, r)
	if r.end.y > -12.0 and r.position.y < -6.0:
		_south_crags(root, r)
	SideStories.build(root, r)
	CinzasLife.build(root, r)
	PortoLife.build(root, r)
	HalvenLife.build(root, r)
	SalmarLife.build(root, r)
	_grass(root, r, key, hs, n)
	if view and view.has_method("_make_id_twins"):
		view._make_id_twins(root, MID_GROUND)
	_mutex.lock()
	_ready_q.append([key, root])
	_mutex.unlock()

## Afloramentos na face da beira sul (a garganta do rio): blocos de rocha
## saindo da parede em alturas diferentes, como na ravina dos Campos, para a
## face não ser um painel liso. Só visual (ficam abaixo da beira).
func _south_crags(root: Node3D, r: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(r.position.x) * 31 + 5
	var x := maxf(r.position.x, Gen.X0 + 6.0)
	while x < r.end.x:
		var z := rng.randf_range(-8.6, -7.6)
		var lip := Gen.height(x, -10.5)
		if lip > -1.0:
			for k in rng.randi_range(1, 3):
				var y := rng.randf_range(-9.0, lip - 0.6)
				var sz := Vector3(rng.randf_range(1.4, 3.6), rng.randf_range(0.9, 2.4), rng.randf_range(0.9, 1.8))
				var mi := MeshInstance3D.new()
				var col := Gen.ROCK.darkened(rng.randf_range(0.05, 0.4)).lerp(Color(0.62, 0.42, 0.3), rng.randf_range(0.0, 0.3))
				mi.mesh = LowPoly.crag(sz, col, rng.randi())
				mi.position = Vector3(x + rng.randf_range(-0.6, 0.6), y, z)
				mi.rotation.y = rng.randf_range(-0.4, 0.4)
				mi.set_meta("ascii_material", MID_ROCK)
				mi.layers = 1 << (AsciiView.LAYER_SEM_REFLEXO - 1)
				root.add_child(mi)
		x += rng.randf_range(2.0, 3.6)

## Chão (liso, cor do chão sob a grama) e encostas íngremes (rocha em estratos,
## facetada), em malhas separadas: cada uma com seu material no filtro.
func _terrain(root: Node3D, r: Rect2, hs: PackedFloat32Array, n: int) -> void:
	var g := SurfaceTool.new()
	g.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := SurfaceTool.new()
	k.begin(Mesh.PRIMITIVE_TRIANGLES)
	# calçamento das cidades: malha própria no material de pedra (vira glifo)
	var pv := SurfaceTool.new()
	pv.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pn := 0
	var gn := 0
	var kn := 0
	for iz in n - 1:
		for ix in n - 1:
			var p00 := Vector3(r.position.x + ix, hs[iz * n + ix], r.position.y + iz)
			var p10 := Vector3(r.position.x + ix + 1, hs[iz * n + ix + 1], r.position.y + iz)
			var p01 := Vector3(r.position.x + ix, hs[(iz + 1) * n + ix], r.position.y + iz + 1)
			var p11 := Vector3(r.position.x + ix + 1, hs[(iz + 1) * n + ix + 1], r.position.y + iz + 1)
			# a face da frente aponta para cima (o material desenha os dois
			# lados, mas o de trás usa a normal invertida e não recebe o sol)
			for tri in [[p00, p01, p10], [p10, p01, p11]]:
				var a: Vector3 = tri[0]
				var b: Vector3 = tri[1]
				var c: Vector3 = tri[2]
				var nrm := (b - a).cross(c - a).normalized()
				if nrm.y < 0.0:
					nrm = -nrm
				if nrm.y < 0.8:
					# rocha: faixas pela altura (estratos) e mais escura embaixo
					var band := fposmod(floor((a.y + b.y + c.y) / 3.0 / 0.9), 4.0)
					var col := Gen.ROCK.darkened(0.14 * band + 0.25 * (1.0 - clampf(a.y / 8.0, 0.0, 1.0)))
					# uma faixa clara a cada quatro (estrato de pedra mais clara)
					if band == 1.0:
						col = col.lightened(0.18)
					# personalidade da rocha: manchas quentes e frias, musgo nas faces
					# menos íngremes, fendas escuras (referência: as pedras do vídeo)
					var mx := (a.x + b.x + c.x) / 3.0
					var mz := (a.z + b.z + c.z) / 3.0
					var warm := Gen._vnoise(mx * 0.09, mz * 0.09, 71)
					col = col.lerp(Color(0.62, 0.42, 0.3), smoothstep(0.55, 0.85, warm) * 0.45)
					col = col.lerp(Color(0.36, 0.42, 0.5), smoothstep(0.45, 0.15, warm) * 0.4)
					col = col.lerp(Color(0.22, 0.36, 0.16), smoothstep(0.55, 0.78, nrm.y) * 0.75)
					var hv := Gen._hash(int(floor(mx * 1.7)), int(floor(mz * 1.7 + (a.y + b.y + c.y) * 0.6)), 73)
					if hv < 0.12:
						col = col.darkened(0.45)
					else:
						col = col.darkened((hv - 0.56) * 0.22)
					for v in [a, c, b]:
						k.set_color(col)
						k.set_normal(nrm)
						k.add_vertex(v)
					kn += 1
				else:
					for v in [a, c, b]:
						var gc := Gen.GROUND.lerp(Gen.ASH, Gen.ash(v.x, v.z))
						var tx := (a.x + b.x + c.x) / 3.0
						var tz := (a.z + b.z + c.z) / 3.0
						if v.x > Gen.COAST_X0 and v.z < Gen.SEA_Z + 5.0:
							# areia da praia de Salmar, com ondulações do vento e
							# a faixa molhada (mais escura) perto da água
							# (cor por vértice, não por triângulo: com a cor do centro
							# do triângulo a areia virava um xadrez de quadradinhos)
							gc = Color(0.56, 0.5, 0.37)
							gc = gc.darkened(0.05 * (0.5 + 0.5 * sin(v.x * 1.1 + v.z * 0.7 + sin(v.z * 0.4) * 2.0)))
							gc = gc.lerp(Color(0.6, 0.53, 0.4), (Gen._vnoise(v.x * 0.21 - v.z * 0.13, v.z * 0.21 + v.x * 0.13, 87) - 0.5) * 0.5)
							gc = gc.darkened(0.28 * smoothstep(Gen.SEA_Z + 2.5, Gen.SEA_Z - 0.5, v.z))
						elif (v.x > Gen.LUMEN_X + 0.5 and v.x < 356.0) or (v.x > Gen.PORTO_X0 - 8.0 and v.z > -110.0):
							# calçamento de pedra irregular (cidade, porto): cada
							# pedra (meio metro) com o seu tom, juntas mais escuras
							# lajes de 1 m (os dois triângulos do quadrado com a mesma cor)
							var sx := floori(tx)
							var sz := floori(tz)
							var hv := Gen._hash(sx, sz, 81)
							gc = Color(0.5, 0.46, 0.4).lerp(Color(0.3, 0.3, 0.31), hv).lerp(Color(0.52, 0.44, 0.33), Gen._hash(sx, sz, 83) * 0.35)
							if hv < 0.08:
								gc = gc.darkened(0.35)   # laje quebrada
							# junta: a borda de cada laje mais escura (meio-fio entre as pedras)
							var fx := tx - floorf(tx)
							var fz := tz - floorf(tz)
							if fx < 0.18 or fz < 0.18:
								gc = gc.darkened(0.25)
							var dirt := Gen._vnoise(tx * 0.12, tz * 0.12, 85)
							gc = gc.lerp(Color(0.28, 0.24, 0.19), smoothstep(0.55, 0.8, dirt) * 0.7)   # barro
						var town: bool = not (v.x > Gen.COAST_X0 and v.z < Gen.SEA_Z + 5.0) and ((tx > Gen.LUMEN_X + 0.5 and tx < 356.0) or (tx > Gen.PORTO_X0 - 8.0 and tz > -110.0))
						var st2: SurfaceTool = pv if town else g
						st2.set_color(gc)
						st2.set_normal(Gen.normal(v.x, v.z))
						st2.add_vertex(v)
						if town:
							pn += 1
					gn += 1
	if gn > 0:
		var mi := MeshInstance3D.new()
		var m := g.commit()
		m.surface_set_material(0, LowPoly.material())
		mi.mesh = m
		mi.set_meta("ascii_material", MID_GROUND)
		# o chão fica fora do reflexo: onde ele está abaixo da água (nave de
		# Halven, porto), a câmera do reflexo olha de baixo e ele taparia tudo
		mi.layers = 1 << (AsciiView.LAYER_SEM_REFLEXO - 1)
		root.add_child(mi)
	if pn > 0:
		var mp := MeshInstance3D.new()
		var mpm := pv.commit()
		mpm.surface_set_material(0, LowPoly.material())
		mp.mesh = mpm
		mp.set_meta("ascii_material", MID_STONE)
		mp.layers = 1 << (AsciiView.LAYER_SEM_REFLEXO - 1)
		root.add_child(mp)
	if kn > 0:
		var mk := MeshInstance3D.new()
		var mm := k.commit()
		mm.surface_set_material(0, LowPoly.material())
		mk.mesh = mm
		mk.set_meta("ascii_material", MID_ROCK)
		root.add_child(mk)

## Faixa de terra da estrada, colada no chão.
func _road(root: Node3D, r: Rect2) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := 1.3
	var any := false
	var x := r.position.x
	while x < r.end.x - 0.01:
		var x1 := minf(x + 1.0, r.end.x)
		if x >= Gen.LUMEN_X - 1.0 and x < 356.0 or x > Gen.BARRICADE_X:
			x = x1
			continue   # dentro de Lúmen as ruas são calçadas; depois da barricada, água
		var z0 := Gen.road_z(x)
		var z1 := Gen.road_z(x1)
		if (z0 > r.position.y - 2.0 and z0 < r.end.y + 2.0) or (z1 > r.position.y - 2.0 and z1 < r.end.y + 2.0):
			any = true
			var q := [Vector3(x, Gen.height(x, z0 - half) + 0.03, z0 - half), Vector3(x1, Gen.height(x1, z1 - half) + 0.03, z1 - half),
				Vector3(x1, Gen.height(x1, z1 + half) + 0.03, z1 + half), Vector3(x, Gen.height(x, z0 + half) + 0.03, z0 + half)]
			for idx in [0, 1, 2, 0, 2, 3]:
				st.set_color(Gen.ROAD)
				st.set_normal(Vector3.UP)
				st.add_vertex(q[idx])
		x = x1
	if any:
		var mi := MeshInstance3D.new()
		var m := st.commit()
		m.surface_set_material(0, LowPoly.material())
		mi.mesh = m
		mi.set_meta("ascii_material", MID_ROAD)
		root.add_child(mi)

func _collision(root: Node3D, r: Rect2, hs: PackedFloat32Array, n: int) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := HeightMapShape3D.new()
	sh.map_width = n
	sh.map_depth = n
	sh.map_data = hs
	cs.shape = sh
	body.add_child(cs)
	body.position = Vector3(r.position.x + Gen.CHUNK * 0.5, 0.0, r.position.y + Gen.CHUNK * 0.5)
	root.add_child(body)

## Pinheiros, pedras e alguns arbustos, longe da estrada e fora da rocha.
func _scatter(root: Node3D, r: Rect2, rng: RandomNumberGenerator) -> void:
	for i in 34:
		var p := Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))
		if Gen.road_dist(p.x, p.y) < 4.0 or Gen.normal(p.x, p.y).y < 0.85 or p.x > Gen.LUMEN_X - 8.0:
			continue
		var near_lm := false
		for lm in Gen.LANDMARKS:
			if p.distance_to(Gen.landmark_pos(lm)) < float(lm.r) + 2.0:
				near_lm = true
		if near_lm:
			continue
		if Gen.ash(p.x, p.y) > 0.5:
			if rng.randf() < 0.45 and not (p.y - Gen.road_z(p.x) > 0.0 and p.y - Gen.road_z(p.x) < 11.0):
				Props.dead_tree(root, p, rng)
			continue
		# entre a estrada e a câmera (ao sul) só pedras baixas: árvore ali tapa Aren
		var south := p.y - Gen.road_z(p.x)
		var near_cam := south > 0.0 and south < 11.0
		var h := Gen.height(p.x, p.y)
		var roll := rng.randf()
		if near_cam and roll < 0.32:
			roll = 0.4
		if roll < 0.32:
			var mi := MeshInstance3D.new()
			mi.mesh = LowPoly.pine(rng.randf_range(4.0, 7.5), Color(0.2, 0.42, 0.22).darkened(rng.randf_range(0.0, 0.2)), rng.randi())
			mi.position = Vector3(p.x, h - 0.1, p.y)
			mi.rotation.y = rng.randf() * TAU
			mi.set_meta("ascii_material", MID_TREE)
			root.add_child(mi)
			var b := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = Vector3(0.5, 2.0, 0.5)
			cs.shape = sh
			b.add_child(cs)
			b.position = mi.position + Vector3(0, 1.0, 0)
			root.add_child(b)
		elif roll >= 0.5 and roll < 0.66 and not near_cam:
			Bush.build(root, Vector3(p.x, h, p.y), rng.randf_range(0.7, 1.3), rng)
		elif roll < 0.5:
			var rk := MeshInstance3D.new()
			var rad := rng.randf_range(0.3, 0.9)
			rk.mesh = LowPoly.rock(rad, Color(0.45, 0.43, 0.4), rng.randi(), 0.35)
			rk.position = Vector3(p.x, h - 0.05, p.y)
			rk.rotation.y = rng.randf() * TAU
			rk.set_meta("ascii_material", MID_STONE)
			root.add_child(rk)

## Água do rio diante de Lúmen e de Porto Velho (e da passagem alagada).
func _river_water(root: Node3D, r: Rect2) -> void:
	var x0 := maxf(r.position.x, Gen.LUMEN_X)
	if x0 >= r.end.x:
		return
	var z0 := -13.5
	if r.end.x > Gen.BARRICADE_X:
		z0 = -24.5
	if r.end.y < z0:
		return
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(r.end.x - x0, Gen.Z0 + 3.0 - z0)
	water.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = WATER_SHADER
	sm.set_shader_parameter("flow", Vector2(0.5, 0.0))
	water.material_override = sm
	water.position = Vector3((x0 + r.end.x) * 0.5, -0.6, (z0 + Gen.Z0 + 3.0) * 0.5)
	water.set_meta("ascii_material", 4)
	root.add_child(water)

func _grass(root: Node3D, r: Rect2, key: Vector2i, hs: PackedFloat32Array, n: int) -> void:
	var g := Node3D.new()
	g.set_script(GrassField)
	g.name = "Grama"
	g.area = r
	g.density = 64.0
	g.trample = false
	g.seed = hash(key) & 0xFFFF
	# altura e inclinação pela grade do chunk (interpolada): calcular o relevo
	# de novo para cada lâmina custava 1 a 5 s por chunk
	var x0 := r.position.x
	var z0 := r.position.y
	g.height_fn = func(p: Vector2) -> float:
		var fx := clampf(p.x - x0, 0.0, n - 1.001)
		var fz := clampf(p.y - z0, 0.0, n - 1.001)
		var ix := int(fx)
		var iz := int(fz)
		var h00: float = hs[iz * n + ix]
		var h10: float = hs[iz * n + ix + 1]
		var h01: float = hs[(iz + 1) * n + ix]
		var h11: float = hs[(iz + 1) * n + ix + 1]
		var tx := fx - ix
		var tz := fz - iz
		# encosta íngreme (como normal.y < 0,8): sem grama. A inclinação é a do
		# ponto (interpolada, não a da célula de 1 m) e o limite ondula por
		# ruído: a grama para em linha torta na beira da rocha, não em degraus
		var sx := absf(lerpf(h10 - h00, h11 - h01, tz))
		var sz := absf(lerpf(h01 - h00, h11 - h10, tx))
		if maxf(sx, sz) > 0.72 + (GrassField._vn(p * 0.9, 27) - 0.5) * 0.35:
			return -1.0
		if not Gen.grass_allowed(p):
			return -1.0
		return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)
	g.set_meta("ascii_material", MID_GROUND)
	g.build()
	# a grama entra na árvore um quadro depois do chunk (subir os MultiMesh
	# densos junto com o resto passava de 12 ms num quadro só)
	root.set_meta("grama_pendente", g)
