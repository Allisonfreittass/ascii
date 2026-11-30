## Chefe 3: Edran, o Santo da Retirada (roteiro, Cap. 5, §19).
## Na nave alagada de Halven. Edran luta em formação (estocada longa de lança,
## varredura) e, a cada tanto, chama "Formação!": surgem dois soldados nos
## flancos dele. Um é real (corpo acima da água e reflexo abaixo); o outro é
## uma ilusão, que existe só na camada do reflexo (AsciiView.LAYER_SO_REFLEXO):
## aparece na água, ameaça e golpeia, mas não tem corpo, não fere e não pode
## ser ferida. "O jogador precisa observar antes de atacar."
## Vozes: as falas de Edran do roteiro (pela vida dele) e as dos companheiros
## mortos. Ao cair, abre cap5_fim (finalização e a insígnia). Se Aren morre,
## tudo volta ao começo (falar com Edran recomeça a luta).
extends Node3D

const Gen := preload("res://world/stream/terrain_gen.gd")
const Brain := preload("res://actors/enemies/desertor/brain.gd")
const H := preload("res://world/stream/halven.gd")

const LINES := [[0.75, "EDRAN", "Eles morreram porque alguém precisava continuar!"],
	[0.5, "EDRAN", "Você quer esquecer porque não suporta lembrar!"],
	[0.25, "EDRAN", "Se parar agora, o que terá restado?"]]
const VOICES := [["OREN", "Aren... a estrada era por aqui?"], ["BRAM", "Desenha o caminho, cartógrafo."],
	["TALES", "Ninguém volta pela mesma ponte."], ["IVAR", "Você disse que era seguro."]]
const FORMATION_EVERY := 11.0
const ILLUSION_LIFE := 14.0

var state := "espera"
var edran: CharacterBody3D
var player: CharacterBody3D
var _rng := RandomNumberGenerator.new()
var _spawned: Array[Node] = []
var _cooldown := 0.0
var _decide := 0.0
var _formation_t := 6.0
var _voice_t := 9.0
var _said := 0
var stats := {"reais": 0, "ilusoes": 0}
## Testes: resolver sem abrir a cena do fim.
var skip_scene := false

func _ready() -> void:
	_rng.randomize()
	Events.story_event.connect(func(k, v): if k == "cena" and v == "luta_edran": start.call_deferred())
	Events.actor_died.connect(_on_actor_died)

func _npc() -> Node:
	var st := get_parent()
	if st and st.get("_npcs") != null and st._npcs.has("Edran") and is_instance_valid(st._npcs["Edran"]):
		return st._npcs["Edran"]
	return null

func start() -> void:
	if state == "luta":
		return
	state = "luta"
	player = get_tree().get_first_node_in_group("jogador") as CharacterBody3D
	var npc := _npc()
	var at := Vector3(H.ALTAR.x, 0.4, H.ALTAR.y + 3.0)
	if npc:
		at = npc.global_position
		npc.visible = false
		npc.process_mode = Node.PROCESS_MODE_DISABLED
	var look := {"material": 20, "elmo": "nenhum", "cruz": true, "carta": false, "escudo_costas": false, "capa": true, "ombreiras": false,
		"cores": {"WHITE": Color(0.2, 0.19, 0.2), "MAIL": Color(0.3, 0.29, 0.31), "PLATE": Color(0.22, 0.21, 0.22), "CAPE": Color(0.4, 0.12, 0.1)}}
	edran = get_tree().current_scene._fighter(self, "EdranLuta", at, look, ["edran_lanca", "edran_formacao"],
		{"vida_max": 320.0, "equilibrio_max": 80.0, "estamina_max": 0.0, "regen_equilibrio": 12.0})
	edran.walk_speed = 2.0
	edran.add_to_group("em_combate")
	edran.rig.combatant.health_changed.connect(_on_health)
	edran.rig.combatant.died.connect(func(_a): resolve())
	_twins(edran, 20)
	_spawned.append(edran)
	_formation_t = 6.0
	_voice_t = 9.0
	_said = 0
	Events.boss_arena_entered.emit("santo")
	Events.boss_bar.emit("Edran, o Santo da Retirada", 1.0)

func resolve() -> void:
	if state != "luta":
		return
	state = "fim"
	NarrativeState.set_flag("cap5.luta", "derrotado")
	Events.boss_bar.emit("", -1.0)
	Events.boss_resolved.emit("santo", "derrotado")
	for n in _spawned:
		if is_instance_valid(n) and n != edran:
			n.queue_free()
	if edran and is_instance_valid(edran):
		edran.remove_from_group("em_combate")
	await get_tree().create_timer(1.6).timeout
	if not skip_scene:
		InkBridge.run("cap5_fim")

func _on_actor_died(a: Node) -> void:
	if state != "luta" or a == null or not a.is_in_group("jogador"):
		return
	state = "espera"
	Events.boss_bar.emit("", -1.0)
	for n in _spawned:
		if is_instance_valid(n):
			n.queue_free()
	_spawned.clear()
	var npc := _npc()
	if npc:
		npc.visible = true
		npc.process_mode = Node.PROCESS_MODE_INHERIT

## Testes: desfaz a luta (como se Aren tivesse caído).
func reset_for_test() -> void:
	if state == "fim":
		state = "luta"
	_on_actor_died(player)

func _on_health(frac: float) -> void:
	if state == "luta" or state == "parado":
		Events.boss_bar.emit("Edran, o Santo da Retirada", frac)
	while _said < LINES.size() and frac <= LINES[_said][0]:
		Events.subtitle.emit(LINES[_said][1], LINES[_said][2], 3.0)
		_said += 1

func _twins(n: Node, mid: int) -> void:
	var view := get_tree().get_first_node_in_group("ascii_view")
	if view and view.has_method("_make_id_twins"):
		view._make_id_twins(n, mid)

var _layer_t := 0.0
var _ghost_mat: StandardMaterial3D

func _process(delta: float) -> void:
	# malhas que a ilusão cria depois (rastro da espada, sombra) também vão
	# para a camada do reflexo
	_layer_t -= delta
	if _layer_t <= 0.0:
		_layer_t = 0.25
		for n in _spawned:
			if is_instance_valid(n) and n.has_meta("ilusao"):
				_make_illusion(n)
	if state != "luta" or edran == null or not is_instance_valid(edran) or player == null:
		return
	var pp := Vector2(player.global_position.x, player.global_position.z)
	var ep := Vector2(edran.global_position.x, edran.global_position.z)
	var d := pp.distance_to(ep)
	edran.face_target = player
	_cooldown -= delta
	_formation_t -= delta
	_voice_t -= delta
	if _voice_t <= 0.0:
		_voice_t = _rng.randf_range(12.0, 18.0)
		var v: Array = VOICES[_rng.randi() % VOICES.size()]
		Events.subtitle.emit(v[0], v[1], 2.6)
	if _formation_t <= 0.0 and not edran.is_busy():
		_formation_t = FORMATION_EVERY
		formation()
	_decide -= delta
	if _decide > 0.0 or edran.is_busy():
		return
	_decide = 0.15
	var to := (pp - ep).normalized()
	if _cooldown <= 0.0:
		var id: StringName = &""
		if d > 1.8 and d < 3.0:
			id = &"edran_lanca"
		elif d <= 1.8:
			id = &"edran_formacao" if _rng.randf() < 0.55 else &"edran_lanca"
		if id != &"":
			edran.scripted_dir = Vector2.ZERO
			if edran.attack(id):
				_cooldown = _rng.randf_range(0.9, 1.6)
				return
	# avança em linha, sem pressa; recua um passo se ficar colado
	if d > 2.6:
		edran.scripted_dir = to * 0.8
	elif d < 1.2:
		edran.scripted_dir = -to * 0.6
	else:
		edran.scripted_dir = Vector2.ZERO
	# fica na nave
	var r := Gen.HALVEN.grow(-1.5)
	var c := Vector2(clampf(ep.x, r.position.x, r.end.x), clampf(ep.y, r.position.y, r.end.y))
	if c != ep:
		edran.scripted_dir = (c - ep).normalized()

## "Formação!": dois soldados surgem nos flancos de Edran, um real e uma
## ilusão (o lado de cada um é sorteado: é preciso olhar para a água).
func formation() -> void:
	Events.subtitle.emit("EDRAN", "Formação!", 1.6)
	var side := Vector3(-edran.global_transform.basis.z.z, 0, edran.global_transform.basis.z.x).normalized() * 2.4
	var real_left := _rng.randf() < 0.5
	_spawn_soldier(edran.global_position + (side if real_left else -side), true)
	_spawn_soldier(edran.global_position + (-side if real_left else side), false)

func _spawn_soldier(at: Vector3, real: bool) -> void:
	var look := {"material": 18, "cruz": true, "carta": false, "escudo_costas": false, "elmo": "fechado",
		"cores": {"WHITE": Color(0.75, 0.74, 0.7), "PLATE": Color(0.4, 0.41, 0.44), "CAPE": Color(0.45, 0.12, 0.1)}}
	var atks := ["desertor_corte", "desertor_estocada"] if real else ["ilusao_corte"]
	var s: CharacterBody3D = get_tree().current_scene._fighter(self, ("Soldado" if real else "Ilusao") + str(stats.reais + stats.ilusoes), at,
		look, atks, {"vida_max": 50.0 if real else 9999.0, "equilibrio_max": 30.0, "estamina_max": 0.0})
	var b := Node.new()
	b.set_script(Brain)
	b.name = "Cerebro"
	s.add_child(b)
	_spawned.append(s)
	if real:
		stats.reais += 1
		_twins(s, 18)
	else:
		stats.ilusoes += 1
		s.set_meta("ilusao", true)
		_make_illusion.call_deferred(s)
		get_tree().create_timer(ILLUSION_LIFE).timeout.connect(func(): if is_instance_valid(s): s.queue_free())

## A ilusão só existe no reflexo: as malhas vão para a camada que só a câmera
## do reflexo vê; sem corpo (camada de colisão 0), sem halo, sem gêmeo de ID.
func _make_illusion(s: CharacterBody3D) -> void:
	if not is_instance_valid(s):
		return
	s.collision_layer = 0
	s.remove_from_group("ascii_halo")
	s.rig.combatant.invulneravel = true
	var layer := 1 << (AsciiView.LAYER_SO_REFLEXO - 1)
	if _ghost_mat == null:
		# claro e sem sombra: o reflexo tem que ler forte na água escura
		_ghost_mat = StandardMaterial3D.new()
		_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ghost_mat.albedo_color = Color(0.8, 0.88, 1.0)
	for n in s.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		gi.layers = layer
		gi.material_override = _ghost_mat
