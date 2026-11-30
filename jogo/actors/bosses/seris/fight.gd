## Chefe 2: Seris, a Viúva do Cerco (roteiro, Cap. 4, §17).
## "Seris não é mais forte que Aren. Ela conhece o lugar." A luta é no cais
## entre os armazéns de Porto Velho e muda durante o combate:
##   - ela interrompe: quando Aren começa o golpe pesado perto dela, solta uma
##     carga do guindaste entre os dois (acerta quem estiver embaixo e fica no
##     chão, fechando passagem);
##   - a cada tanto derruba outra carga perto de Aren (com aviso "!");
##   - moradores presos atrás de uma carga caída.
## Resoluções (gravam cap4.seris e abrem a Cena 2, cap4_depois):
##   derrotou  — a vida dela cai a 12%: ela se senta, não morre;
##   protegeu  — Aren fica 7 s junto dos moradores presos, mesmo sob ataque;
##   correntes — Aren solta as três correntes dos barcos (E nos postes);
##   recuou    — depois que ela pede distância, Aren se afasta sem atacar.
## Se Aren morre, tudo volta ao começo.
extends Node3D

const Gen := preload("res://world/stream/terrain_gen.gd")
const LowPoly := preload("res://world/props/lowpoly.gd")
const Props := preload("res://world/stream/cinzas_props.gd")

## Arena: o cais entre os armazéns e a água.
const ARENA := Rect2(414.0, -22.0, 70.0, 10.0)
const TRAPPED := Vector2(452.0, -14.0)
const POSTS := [Vector2(431.6, -12.4), Vector2(451.6, -12.4), Vector2(471.6, -12.4)]
const PROTECT_TIME := 7.0

var state := "espera"
var seris: CharacterBody3D
var player: CharacterBody3D
var _rng := RandomNumberGenerator.new()
var _cooldown := 0.0
var _decide := 0.0
var _cargo_cd := 0.0
var _drop_t := 10.0
var _protect := 0.0
var _released := {}
var _asked_distance := false
var _distance_t := 0.0
var _spawned: Array[Node] = []
var _residents: Array[Node] = []
var _prompt_on := false
var _carga: AttackData
var stats := {"cargas": 0, "interrupcoes": 0}
## Testes: resolver sem abrir a cena do depois.
var skip_scene := false
var _e_prev := false

func _ready() -> void:
	_rng.randomize()
	_carga = load("res://combat/attack_data/seris_carga.tres")
	Events.actor_died.connect(_on_actor_died)
	Events.dialogue_ended.connect(func(k): if k == "cap4_depois": _after_scene())

func _flag(k: String, d: Variant = "") -> Variant:
	return NarrativeState.get_flag(k, d)

func _process(delta: float) -> void:
	player = get_tree().get_first_node_in_group("jogador") as CharacterBody3D
	if player == null:
		return
	var pp := Vector2(player.global_position.x, player.global_position.z)
	match state:
		"espera":
			if str(_flag("cap4.resposta")) != "" and str(_flag("cap4.seris")) == "" and ARENA.has_point(pp) and not InkBridge.active:
				start()
		"luta":
			_fight(delta, pp)

# ------------------------------------------------------------------ começo e fim

func start() -> void:
	state = "luta"
	var st := get_parent()
	if st and st.get("_npcs") != null and st._npcs.has("Seris") and is_instance_valid(st._npcs["Seris"]):
		st._npcs["Seris"].visible = false
		st._npcs["Seris"].process_mode = Node.PROCESS_MODE_DISABLED
	var sc := get_tree().current_scene
	var look := {"material": 18, "elmo": "nenhum", "cruz": false, "carta": false, "escudo_costas": false, "capa": false, "ombreiras": false,
		"cores": {"WHITE": Color(0.3, 0.3, 0.34), "MAIL": Color(0.25, 0.24, 0.26), "PLATE": Color(0.2, 0.18, 0.18)}}
	seris = sc._fighter(self, "SerisLuta", Vector3(474.0, 1.2, -17.0), look, ["seris_corte", "seris_estocada"],
		{"vida_max": 220.0, "equilibrio_max": 45.0, "estamina_max": 0.0, "regen_equilibrio": 18.0})
	seris.walk_speed = 3.0
	seris.run_speed = 5.2
	seris.rotation.y = PI * 0.5
	_spawned.append(seris)
	seris.add_to_group("em_combate")
	seris.rig.combatant.health_changed.connect(_on_health)
	var view := get_tree().get_first_node_in_group("ascii_view")
	if view and view.has_method("_make_id_twins"):
		view._make_id_twins(seris, 18)
	_trap_residents()
	Events.boss_arena_entered.emit("seris")
	Events.boss_bar.emit("Seris, a Viúva do Cerco", 1.0)
	Events.subtitle.emit("SERIS", "Você quer passar? Então veja o que tem no caminho.", 3.5)
	_drop_t = 9.0
	_protect = 0.0
	_released.clear()
	_asked_distance = false
	_distance_t = 0.0
	_cooldown = 0.0
	_cargo_cd = 0.0

func resolve(result: String) -> void:
	if state != "luta":
		return
	state = "fim"
	NarrativeState.set_flag("cap4.seris", result)
	Events.boss_bar.emit("", -1.0)
	Events.boss_resolved.emit("seris", result)
	_set_prompt(false)
	if seris and is_instance_valid(seris):
		seris.remove_from_group("em_combate")
		seris.scripted_dir = Vector2.ZERO
		seris.rig.combatant.invulneravel = true
		seris.set_cutscene(true, &"sentado" if result == "derrotou" else &"")
	await get_tree().create_timer(1.0).timeout
	if not skip_scene:
		InkBridge.run("cap4_depois")
	else:
		_after_scene()

func _after_scene() -> void:
	# Seris vai embora (ou fica sentada, se foi vencida); os moradores saem
	var res := str(_flag("cap4.seris"))
	for r in _residents:
		if is_instance_valid(r):
			r.queue_free()
	_residents.clear()
	if seris and is_instance_valid(seris) and res != "derrotou":
		seris.queue_free()

func _on_actor_died(a: Node) -> void:
	if state != "luta" or a == null or not a.is_in_group("jogador"):
		return
	# Aren caiu: tudo volta ao começo (as cargas caídas também)
	state = "espera"
	Events.boss_bar.emit("", -1.0)
	for n in _spawned:
		if is_instance_valid(n):
			n.queue_free()
	_spawned.clear()
	_residents.clear()
	_set_prompt(false)
	var st := get_parent()
	if st and st.get("_npcs") != null and st._npcs.has("Seris") and is_instance_valid(st._npcs["Seris"]):
		st._npcs["Seris"].visible = true
		st._npcs["Seris"].process_mode = Node.PROCESS_MODE_INHERIT

func _on_health(frac: float) -> void:
	if state == "luta" or state == "parado":
		Events.boss_bar.emit("Seris, a Viúva do Cerco", frac)
	if state == "luta" and frac <= 0.12:
		resolve("derrotou")
	elif state == "luta" and frac <= 0.55 and not _asked_distance:
		_asked_distance = true
		_distance_t = 12.0
		Events.subtitle.emit("SERIS", "Distância. Me dê distância.", 3.0)
		Sound.music_section("pausa", 10.0)

# ------------------------------------------------------------------ luta

func _fight(delta: float, pp: Vector2) -> void:
	if seris == null or not is_instance_valid(seris):
		return
	var sp := Vector2(seris.global_position.x, seris.global_position.z)
	var d := sp.distance_to(pp)
	seris.face_target = player
	_cooldown -= delta
	_cargo_cd -= delta
	_drop_t -= delta
	# (1) recuar: depois do pedido, longe dela e sem atacar
	if _distance_t > 0.0:
		_distance_t -= delta
		var attacking: bool = player.estado == player.Estado.ATACANDO
		if d > 11.0 and not attacking:
			resolve("recuou")
			return
	# (2) proteger os moradores presos
	if pp.distance_to(TRAPPED) < 2.8 and not _residents.is_empty():
		_protect += delta
		if _protect >= PROTECT_TIME:
			resolve("protegeu")
			return
	# (3) correntes: E perto de um poste solta a corrente
	var near_post := -1
	for i in POSTS.size():
		if not _released.has(i) and pp.distance_to(POSTS[i]) < 1.7:
			near_post = i
	_set_prompt(near_post >= 0)
	# borda do E feita aqui (o "acabou de apertar" do motor se perde se o
	# aperto chega depois deste nó ter rodado no quadro)
	var e_now := Input.is_action_pressed("interagir")
	var e_edge := e_now and not _e_prev
	_e_prev = e_now
	if near_post >= 0 and e_edge:
		_release_chain(near_post)
		if _released.size() >= POSTS.size():
			resolve("correntes")
			return
	# interrupção pelo ambiente: Aren começa o golpe pesado perto dela
	var heavy: bool = player.estado == player.Estado.ATACANDO and player.current != null and player.current.nome == &"aren_pesado" and player.atk_phase < 0.7
	if heavy and d < 4.5 and _cargo_cd <= 0.0:
		_cargo_cd = 4.0
		stats.interrupcoes += 1
		drop_cargo((sp + pp) * 0.5, 0.35)
	elif _drop_t <= 0.0:
		_drop_t = _rng.randf_range(11.0, 16.0)
		drop_cargo(pp + Vector2(_rng.randf_range(-1.5, 1.5), _rng.randf_range(-1.0, 1.0)), 0.9)
	# combate: rápida, mantém a distância; parada enquanto espera a distância
	if _distance_t > 0.0:
		seris.scripted_dir = Vector2.ZERO
		return
	_decide -= delta
	if _decide > 0.0 or seris.is_busy():
		return
	_decide = 0.12
	var to := (pp - sp).normalized()
	if _cooldown <= 0.0 and d < 2.6:
		var id: StringName = &"seris_estocada" if d > 1.8 or _rng.randf() < 0.3 else &"seris_corte"
		seris.scripted_dir = Vector2.ZERO
		if seris.attack(id):
			_cooldown = _rng.randf_range(0.6, 1.2)
			return
	if d > 2.3:
		seris.scripted_dir = to
	elif d < 1.3:
		seris.scripted_dir = -to * 0.7
	else:
		# rodeia (ela conhece o lugar e não fica parada na frente)
		seris.scripted_dir = Vector2(-to.y, to.x) * 0.6
	# fica no cais
	var c := Vector2(clampf(sp.x, ARENA.position.x + 1.0, ARENA.end.x - 1.0), clampf(sp.y, ARENA.position.y + 1.0, ARENA.end.y - 1.0))
	if c != sp:
		seris.scripted_dir = (c - sp).normalized()

## Uma carga cai do alto em `at` depois de `warn` s (com o aviso "!"). Fica no
## chão como obstáculo (a arena muda); acerta Aren se ele estiver embaixo.
func drop_cargo(at: Vector2, warn: float) -> void:
	stats.cargas += 1
	Events.telegraph.emit(seris, Vector3(at.x, 1.0, at.y), warn)
	var box := Props._mesh(self, LowPoly.planks(Vector3(1.4, 1.2, 1.4), Color(0.32, 0.24, 0.16), _rng.randi(), 0.25), Vector3(at.x, 9.0, at.y), 3, _rng.randf() * TAU)
	_spawned.append(box)
	var view := get_tree().get_first_node_in_group("ascii_view")
	if view and view.has_method("_make_id_twins"):
		view._make_id_twins(box, 3)
	await get_tree().create_timer(warn).timeout
	if not is_instance_valid(box):
		return
	var tw := create_tween()
	tw.tween_property(box, "position:y", 0.6, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	if not is_instance_valid(box):
		return
	Sound.play("queda", box.global_position, 2.0)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.4, 1.2, 1.4)
	cs.shape = sh
	body.add_child(cs)
	body.position = box.position
	add_child(body)
	_spawned.append(body)
	if player and Vector2(player.global_position.x, player.global_position.z).distance_to(at) < 1.3 and state == "luta":
		player.receive_hit(_carga, seris)

## Os moradores presos atrás de uma carga caída (perto do cais).
func _trap_residents() -> void:
	var sc := get_tree().current_scene
	var cols := [Color(0.5, 0.36, 0.3), Color(0.38, 0.4, 0.46), Color(0.46, 0.44, 0.32)]
	for i in 3:
		var look := {"material": 24, "elmo": "nenhum", "cruz": false, "carta": false, "escudo_costas": false, "capa": false, "ombreiras": false,
			"cores": {"WHITE": cols[i], "MAIL": cols[i].darkened(0.2), "PLATE": cols[i].darkened(0.4)}}
		var r: CharacterBody3D = sc._fighter(self, "Preso%d" % i, Vector3(TRAPPED.x - 1.2 + i * 1.2, 1.2, TRAPPED.y + 0.6), look, [], {"vida_max": 999.0})
		r.remove_from_group("inimigo")
		r.combat_enabled = false
		r.set_cutscene.call_deferred(true, &"sentado")
		_residents.append(r)
		_spawned.append(r)
	var pile := Props._mesh(self, LowPoly.planks(Vector3(3.4, 1.1, 1.2), Color(0.3, 0.22, 0.15), 4444, 0.3), Vector3(TRAPPED.x, 0.55, TRAPPED.y - 1.4), 3)
	_spawned.append(pile)
	Events.subtitle.emit("MORADOR", "Aqui! A carga caiu, a gente não consegue sair!", 3.5)

func _release_chain(i: int) -> void:
	_released[i] = true
	var at := Vector3(POSTS[i].x, 0.4, POSTS[i].y)
	Sound.play("aco", at, 2.0)
	# a corrente (do chunk) cai na água
	var st := get_parent()
	if st and st.get("loaded") != null:
		for key in st.loaded:
			for c in (st.loaded[key] as Node).get_children():
				if c is MeshInstance3D and c.has_meta("corrente") and (c as Node3D).global_position.distance_to(at) < 3.0:
					var tw := create_tween()
					tw.tween_property(c, "position:y", -1.2, 0.8)
	Events.subtitle.emit("", "A corrente cede. O barco começa a se afastar do cais. (%d de 3)" % _released.size(), 2.5)

## Testes: desfaz a luta (como se Aren tivesse caído) e limpa o resultado.
func reset_for_test() -> void:
	NarrativeState.set_flag("cap4.seris", "")
	if state == "fim":
		state = "luta"
	_on_actor_died(player)

func _set_prompt(on: bool) -> void:
	if on != _prompt_on:
		_prompt_on = on
		Events.interaction_prompt.emit(self, "soltar a corrente" if on else "")
