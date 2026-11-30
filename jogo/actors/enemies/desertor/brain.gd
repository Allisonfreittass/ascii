## Cérebro do soldado desertor (tecnico/combate.md §3): máquina de estados com
## pesos e memória das últimas 6 ações do jogador. Se a mesma ação se repete 3
## vezes seguidas, escolhe a resposta que pune essa ação:
## - ataque leve repetido → defende e contra-ataca com estocada;
## - ataque pesado repetido → interrompe a antecipação com um chute rápido;
## - esquiva para o mesmo lado → espera a esquiva e estoca onde ele vai cair;
## - defesa repetida → chute que quebra a guarda.
## Dois desertores revezam: só quem tem a "vez" ataca; o outro rodeia.
extends Node

const MAT_NORMAL := 18
const MAT_ALERTA := 19

## Tipo (combate variado): "espadachim" (corte e estocada, revezando),
## "lanceiro" (mantém distância, estoca e recua), "brutamontes" (lento, chuta
## para quebrar a guarda, aguenta golpes leves sem recuar).
@export var tipo := "espadachim"
@export var aggro_radius := 8.0
@export var leash_radius := 20.0

var actor: CharacterBody3D
var player: Node3D
var home := Vector3.ZERO
var state := "ocioso"
var memory: Array[String] = []
var punish := ""
var _cooldown := 0.0
var _decide_t := 0.0
var _strafe := 1.0
var _counter_t := -1.0
var _counter_atk: StringName = &""
var _rng := RandomNumberGenerator.new()
var _alert := false
var _back_t := 0.0
## Intervalo entre punições de repetição (o desertor pune, não persegue).
var _punish_cd := 0.0

func _ready() -> void:
	actor = get_parent()
	_rng.randomize()
	_strafe = 1.0 if _rng.randf() < 0.5 else -1.0
	home = actor.global_position
	Events.player_action.connect(_on_player_action)

func reset() -> void:
	_looted = false
	state = "ocioso"
	memory.clear()
	punish = ""
	actor.face_target = null
	actor.scripted_dir = Vector2.ZERO
	actor.remove_from_group("em_combate")
	actor.remove_from_group("vez_de_atacar")
	actor.revive(home)
	_set_alert(false)

func _set_alert(on: bool) -> void:
	if on != _alert:
		_alert = on
		actor.model.set_material(MAT_ALERTA if on else MAT_NORMAL)

var _looted := false

func _physics_process(delta: float) -> void:
	if actor.is_dead() and not _looted:
		# espólio: moedas da cruzada e, às vezes, pão
		_looted = true
		# golpe pesado de misericórdia decepa; golpe leve às vezes leva o braço
		var from: Vector3 = (actor.global_position - player.global_position).normalized() if player else Vector3.ZERO
		# toda morte decepa: golpe pesado leva a cabeça; leve, o braço (às vezes a cabeça)
		if actor._last_hit_by_heavy or _rng.randf() < 0.3:
			actor.sever("cabeca", from * 2.5)
		else:
			actor.sever("braco", from * 2.0)
		Inventory.add("moedas", _rng.randi_range(2, 5))
		if _rng.randf() < 0.6:
			Inventory.add("pao_duro", 1)
	if actor.is_dead():
		actor.scripted_dir = Vector2.ZERO
		actor.remove_from_group("em_combate")
		actor.remove_from_group("vez_de_atacar")
		_set_alert(false)
		return
	# silhueta clara durante a antecipação do golpe (combate.md §2)
	_set_alert(actor.estado == actor.Estado.ATACANDO and actor.atk_phase < 1.0)
	if not actor.is_busy() and actor.is_in_group("vez_de_atacar") and _cooldown > 0.3:
		actor.remove_from_group("vez_de_atacar")
	player = get_tree().get_first_node_in_group("jogador")
	if player == null or player.is_dead():
		_go_home()
		return
	var to: Vector3 = player.global_position - actor.global_position
	to.y = 0.0
	var d := to.length()
	_cooldown -= delta
	_punish_cd -= delta
	match state:
		"ocioso":
			actor.scripted_dir = Vector2.ZERO
			if d < aggro_radius:
				state = "combate"
				actor.add_to_group("em_combate")
		"combate":
			if actor.global_position.distance_to(home) > leash_radius:
				_go_home()
				return
			actor.face_target = player
			if _counter_t >= 0.0:
				_counter_t -= delta
				if _counter_t < 0.0:
					actor.set_block(false)
					_try_attack(_counter_atk, true)
			if _back_t > 0.0:
				_back_t -= delta
				if not actor.is_busy():
					actor.scripted_dir = -Vector2(to.x, to.z).normalized() * 0.8
					return
			_decide_t -= delta
			if _decide_t <= 0.0 and not actor.is_busy():
				_decide_t = 0.2
				_decide(d, to.normalized())
		"voltar":
			var th := home - actor.global_position
			th.y = 0.0
			if th.length() < 0.6:
				reset()
			else:
				actor.face_target = null
				actor.scripted_dir = Vector2(th.x, th.z).normalized() * 0.8

func _go_home() -> void:
	if state == "combate":
		state = "voltar"
		actor.remove_from_group("em_combate")
		actor.set_block(false)

func _decide(d: float, dir: Vector3) -> void:
	var side := Vector2(-dir.z, dir.x) * _strafe
	var fwd := Vector2(dir.x, dir.z)
	var my_turn := actor.is_in_group("vez_de_atacar") or get_tree().get_node_count_in_group("vez_de_atacar") == 0
	if not my_turn:
		# espera a vez rodeando a uma distância segura
		actor.scripted_dir = (side + fwd * clampf(d - 3.4, -1.0, 1.0)).normalized() * 0.55
		return
	var want := 1.9
	if tipo == "lanceiro":
		want = 2.7
	elif tipo == "brutamontes":
		want = 1.5
	if d > 4.5:
		actor.scripted_dir = fwd
		return
	var reach := 3.2 if tipo == "lanceiro" else 2.6
	if tipo == "lanceiro" and d < 2.2:
		# perto demais para a lança: recua antes de atacar
		actor.scripted_dir = (-fwd + side * 0.3).normalized() * 0.85
		return
	if _cooldown <= 0.0 and d < reach:
		var atk := _pick_attack(d)
		if _try_attack(atk):
			return
	# aproxima, recua ou rodeia
	if d > want + 0.4:
		actor.scripted_dir = (fwd + side * 0.3).normalized() * 0.75
	elif d < want - 0.6:
		actor.scripted_dir = (-fwd + side * 0.4).normalized() * 0.6
	else:
		actor.scripted_dir = side * 0.5
		if _rng.randf() < 0.05:
			_strafe = -_strafe

func _pick_attack(d: float) -> StringName:
	var blocking: bool = player.estado == player.Estado.DEFENDENDO
	# o chute que quebra a guarda é raro: a punição de quem só defende vem
	# pela memória de repetição (3 defesas seguidas), não por sorteio
	var w := {&"desertor_corte": 0.55, &"desertor_estocada": 0.3 if d > 1.6 else 0.15, &"desertor_chute": 0.12 if blocking else 0.05}
	match tipo:
		"lanceiro":
			w = {&"desertor_estocada": 0.85, &"desertor_corte": 0.15 if d < 1.6 else 0.0, &"desertor_chute": 0.0}
		"brutamontes":
			w = {&"desertor_corte": 0.4, &"desertor_estocada": 0.05, &"desertor_chute": 0.6 if blocking else 0.3}
	var total := 0.0
	for k in w:
		total += w[k]
	var r := _rng.randf() * total
	for k in w:
		r -= w[k]
		if r <= 0.0:
			return k
	return &"desertor_corte"

func _try_attack(id: StringName, force := false) -> bool:
	if not force and get_tree().get_node_count_in_group("vez_de_atacar") > 0 and not actor.is_in_group("vez_de_atacar"):
		return false
	actor.scripted_dir = Vector2.ZERO
	if actor.attack(id):
		actor.add_to_group("vez_de_atacar")
		_cooldown = _rng.randf_range(0.9, 1.8)
		if tipo == "lanceiro":
			_back_t = 1.3   # estoca e recua
		elif tipo == "brutamontes":
			_cooldown += 0.6
		return true
	return false

## Memória das ações do jogador e reação imediata (punição de repetição).
func _on_player_action(action: String, info: Dictionary) -> void:
	if state != "combate" or player == null:
		return
	var key := action if action != "esquiva" else "esquiva_" + str(info.get("lado", "tras"))
	if action == "cura":
		key = "cura"
	memory.append(key)
	if memory.size() > 6:
		memory.pop_front()
	var n := memory.size()
	if n >= 3 and memory[n - 1] == memory[n - 2] and memory[n - 2] == memory[n - 3]:
		punish = memory[n - 1]
	var d: float = actor.global_position.distance_to(player.global_position)
	if d > 3.6 or actor.is_busy():
		return
	if punish == key and _punish_cd <= 0.0 and _rng.randf() < 0.6:
		_punish_cd = 4.0
		match action:
			"ataque_leve":
				actor.set_block(true)
				_counter_t = 0.5
				_counter_atk = &"desertor_estocada"
			"ataque_pesado":
				_try_attack(&"desertor_chute", true)
			"esquiva":
				_counter_t = 0.3
				_counter_atk = &"desertor_estocada"
			"defesa":
				_try_attack(&"desertor_chute", true)
		return
	# sem padrão: às vezes defende um ataque, às vezes aproveita a cura
	if action == "ataque_leve" and _rng.randf() < 0.25:
		actor.set_block(true)
		_counter_t = 0.6
		_counter_atk = &"desertor_corte"
	elif action == "cura":
		_try_attack(&"desertor_estocada", true)
