## Lutador humanoide: Aren (jogador) e, com outra aparência e um cérebro, os
## inimigos (desertores, Garran). Andar em 3/4 relativo à câmera, animação
## procedural e combate (tecnico/combate.md).
## O modelo (aren_model.gd) é um esqueleto de pivôs; aqui eles são girados por
## código a partir de tabelas de poses-chave de marcha (caminhada e corrida),
## interpoladas por Catmull-Rom periódico e misturadas pela velocidade.
## A animação é só visual: colisão e movimento usam a cápsula (arquitetura §1).
extends CharacterBody3D

const ArenModel := preload("res://actors/aren/aren_model.gd")
const Poses := preload("res://combat/attack_poses.gd")

enum Estado { LIVRE, ATACANDO, ESQUIVANDO, DEFENDENDO, CURANDO, GOLPEADO, ATORDOADO, MORTO, CENA }

signal attack_started(atk: AttackData)
signal hit_received(result: String, atk: AttackData)

## true: lê o teclado (Aren); false: um cérebro chama os métodos de ação.
@export var is_player := true
## Aparência (aren_model.gd: material, cores, cruz, carta, elmo...).
@export var aparencia := {}
## Golpes deste lutador (o primeiro é o leve, o segundo o pesado, no jogador).
@export var ataques: Array[AttackData] = []
## Vida, equilíbrio e estamina (Combatant).
@export var stats := {}
@export var model_scale := 1.0
## Sem combate (prólogo: Aren ainda é só cartógrafo; NPCs). Esconde a espada.
@export var combat_enabled := true
@export_group("Combate")
@export var custo_esquiva := 22.0
@export var velocidade_esquiva := 7.0
@export var cura_tempo := 1.2
@export var cura_valor := 45.0
@export var velocidade_defendendo := 1.3
@export_group("")

@export var walk_speed := 2.6
@export var run_speed := 6.0
@export var turn_speed := 9.0
@export_group("Peso da armadura")
## Aceleração (m/s²) andando e correndo: a armadura demora a embalar.
@export var accel_walk := 9.0
@export var accel_run := 6.5
## Frenagem (m/s²) ao soltar o direcional ou ao inverter correndo.
@export var brake_decel := 13.0
## Giro máximo da direção do movimento (rad/s), andando e correndo:
## correndo, a curva é larga.
@export var turn_rate_walk := 9.0
@export var turn_rate_run := 3.0
## Ângulo (rad) a partir do qual, correndo, ele freia antes de virar.
@export var reverse_angle := 2.0
## Altura máxima de degrau que ele sobe andando (borda da ponte, pedras).
@export var step_height := 0.35
@export_group("")
@export var camera_rig: Node3D
## Comprimento de um ciclo (dois passos) em metros, andando e correndo.
## Cadência = velocidade / comprimento. Valores casados com a amplitude das
## pernas para o pé de apoio quase não escorregar.
@export var walk_cycle_m := 1.45
@export var run_cycle_m := 3.0

# ---- Tabelas de marcha: 8 poses por ciclo da perna (0%, 12,5%, ... 87,5%),
# começando no contato do calcanhar. Graus: quadril (flexão +), joelho
# (flexão +), tornozelo (dorsiflexão +).
# Valores aproximados de curvas normativas de análise de marcha (apoio ~60% na
# caminhada; joelho quase estendido no contato, ~15–20° na carga, ~60° no meio
# do balanço). Na corrida, apoio ~35%, fase de voo, joelho até ~115° no balanço.
# Ajustados para um homem pesado de armadura: passada curta, joelho mais dobrado.
#                   contato carga  apoio  impulso pré-bal. bal.ini bal.méd bal.fim
const WALK_HIP   := [30.0,  22.0,  10.0,   0.0, -10.0,    2.0,   22.0,  32.0]
const WALK_KNEE  := [ 5.0,  20.0,  10.0,   6.0,  14.0,   42.0,   62.0,  25.0]
const WALK_ANKLE := [ 0.0,  -6.0,   4.0,   9.0,   2.0,  -16.0,   -2.0,   2.0]
#                   contato carga  apoio  impulso  voo   bal.ini bal.méd bal.fim
const RUN_HIP    := [32.0,  18.0,  -2.0, -15.0,  -2.0,   30.0,   50.0,  44.0]
const RUN_KNEE   := [24.0,  44.0,  30.0,  22.0,  75.0,  115.0,   85.0,  36.0]
const RUN_ANKLE  := [ 2.0,  14.0,   4.0, -24.0, -12.0,    0.0,    8.0,   3.0]
# Corrida: altura do quadril (m), mais baixa no apoio, mais alta no voo
# (na caminhada ela sai da cinemática da perna de apoio).
const RUN_BOB    := [-0.05, -0.09, -0.04,  0.02, -0.05,  -0.09,  -0.04,   0.02]

var model := ArenModel.new()
var _phase := 0.0           # 0..1, ciclo da perna esquerda
var _t := 0.0
var _move := 0.0            # 0 parado .. 1 em movimento (suavizado)
var _run := 0.0             # 0 andando .. 1 correndo (suavizado)
var _cape_angle: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _cape_vel: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _cape_side := 0.0
var _last_y := 0.0
var _wind: Node
var _speed := 0.0          # módulo da velocidade horizontal
var _heading := Vector2(0, -1)  # direção do movimento (xz)
var _braking := 0.0        # 0..1, suavizado: pose de frenagem
var _brake_lead := 0       # perna que finca na frenagem (0 esq., 1 dir.)
var _accel_fwd := 0.0      # aceleração ao longo do movimento (m/s²), suavizada
var _yaw_rate := 0.0       # giro do corpo (rad/s), suavizado
var _prev_yaw := 0.0
var _prev_atk_phase := 0.0
var _pitch := 0.0          # mola do tronco (inclinação para frente/trás)
var _pitch_v := 0.0
## Captura automática: ignora o teclado real (a janela de teste rouba o foco e
## o que se digita em outro app chegaria ao jogo) e usa só a entrada simulada.
var scripted := false
var scripted_dir := Vector2.ZERO
var scripted_run := false
var scripted_block := false
## Cérebro (inimigos): olhar para este alvo ao andar (andar de lado).
var face_target: Node3D

var rig := CombatRig.new()
var estado: Estado = Estado.LIVRE
var current: AttackData
## Fase do golpe ou da esquiva (0..3), escrita pela trilha de animação.
var atk_phase := 0.0
var _state_t := 0.0
var _hold_pose: StringName = &""
var _hold_w := 0.0
var _atk_w := 0.0
var _anim_pose: StringName = &""
var _dodge_dir := Vector2.ZERO
var _knock := Vector2.ZERO
## Água (escrito pela cena a cada quadro): wade 0..1 = quão fundo (anda mais
## devagar); water_push = empurrão da correnteza em m/s, somado ao movimento.
var wade := 0.0
var water_push := Vector2.ZERO
var _buffer := ""
var _buffer_t := 0.0
var _punish_t := 0.0
var _last_hit_by_heavy := false
# ---- espada: na mão (duas mãos em guarda e nos golpes, uma correndo) ou na bainha
const SHEATHE_AFTER := 6.0      # s sem combate para guardar
const SHEATHE_TIME := 0.55
const DRAW_TIME := 0.4
var _drawn := true
var _wpn_state := ""            # "", "guardando", "sacando"
var _wpn_t := 0.0
var _idle_t := 0.0
var _ik_w := 0.0
var _guard_w := 0.0
var severed := {}
var _want_block := false
var _rolling := false
var _fall := 0.0                # 0 de pé .. 1 deitado no chão (morte)
var _fall_dir := -1.0           # -1 cai de cara, +1 de costas

## Postura (tecla R): "duas_maos" (espada nas duas mãos, escudo nas costas) ou
## "escudo" (espada numa mão, escudo no braço: defesa mais larga e barata, golpe
## 15% mais fraco).
var postura := "duas_maos"

func set_postura(p: String) -> void:
	postura = p
	model.put_shield(p == "escudo")
	var c: Node = rig.combatant if rig else null
	if c:
		c.defesa_arco = -0.5 if p == "escudo" else -0.15
		c.defesa_custo = 0.5 if p == "escudo" else 1.0
		c.defesa_fura = 0.04 if p == "escudo" else 0.1

func _ready() -> void:
	floor_snap_length = step_height + 0.05
	if is_player and int(aparencia.get("material", -1)) != 24 and not aparencia.has("sujo"):
		aparencia = aparencia.duplicate()
		aparencia.sujo = true   # treze anos de guerra
	model.build(self, aparencia)
	if model_scale != 1.0:
		model.root.scale = Vector3.ONE * model_scale
	_wind = get_tree().get_first_node_in_group("vento")
	if ataques.is_empty():
		ataques = [load("res://combat/attack_data/aren_leve.tres"), load("res://combat/attack_data/aren_pesado.tres"),
			load("res://combat/attack_data/aren_leve_2.tres"), load("res://combat/attack_data/aren_leve_3.tres")]
	rig.build(self, ataques, stats)
	_base_walk = walk_speed
	_base_run = run_speed
	_base_regen = rig.combatant.regen_estamina
	if is_player:
		apply_attributes.call_deferred()
	if not combat_enabled:
		model.sword.visible = false
	rig.combatant.staggered.connect(_on_staggered)
	rig.combatant.died.connect(_on_died)
	# camadas de física: 1 mundo, 2 jogador, 3 inimigos
	collision_layer = 1 << (1 if is_player else 2)
	collision_mask = 1 | (1 << 1) | (1 << 2)
	rig.hitbox.collision_layer = 0
	rig.hitbox.collision_mask = 1 << (2 if is_player else 1)
	if is_player and model.scabbard:
		_drawn = false
		model.put_sword(false)
	if is_player:
		Inventory.changed.connect(func(): rig.combatant.bonus_estamina = Inventory.bonus("estamina"))
		rig.combatant.bonus_estamina = Inventory.bonus("estamina")
	if not is_player:
		return
	# luz de recorte: vem do lado da câmera, acima e à esquerda, e só ilumina o
	# personagem (camada 5). Com a lua atrás da cidade, a frente dele ficava na
	# sombra e a silhueta apagava no filtro.
	var key := DirectionalLight3D.new()
	key.name = "LuzPersonagem"
	key.light_cull_mask = 1 << (ArenModel.LAYER_PERSONAGEM - 1)
	key.light_color = Color(0.85, 0.9, 1.0)
	key.light_energy = 0.9
	key.shadow_enabled = false
	key.rotation_degrees = Vector3(-50, -25, 0)
	key.top_level = true
	add_child(key)

## Movimento com o peso da armadura: a velocidade tem módulo e direção
## separados. A direção gira com limite (correndo, curva larga) e as curvas
## fechadas custam velocidade; inverter correndo obriga a frear primeiro; soltar
## o direcional freia em vez de parar na hora. O corpo olha para onde o
## movimento vai, então os pés não escorregam de lado.
func _physics_process(delta: float) -> void:
	_check_fall_death()
	var by_keys := is_player and not scripted
	var input := Input.get_vector("mover_esquerda", "mover_direita", "mover_cima", "mover_baixo") if by_keys else scripted_dir
	if by_keys:
		_read_actions(input)
	elif is_player and scripted:
		set_block(scripted_block)
	_tick_state(delta)
	_tick_weapon(delta)
	var free := estado == Estado.LIVRE or estado == Estado.DEFENDENDO
	if not free:
		input = Vector2.ZERO
	var dir := Vector3(input.x, 0, input.y)
	if camera_rig:
		dir = dir.rotated(Vector3.UP, camera_rig.global_rotation.y)
	var running := (Input.is_key_pressed(KEY_SHIFT) if by_keys else scripted_run) and estado == Estado.LIVRE
	var target_speed := run_speed if running else walk_speed
	if estado == Estado.DEFENDENDO:
		target_speed = velocidade_defendendo
	var fast := clampf(_speed / run_speed, 0.0, 1.0)
	var prev_speed := _speed
	var brake := false
	if dir.length() > 0.01:
		var want := Vector2(dir.x, dir.z).normalized()
		if _speed < 0.3:
			_heading = want
		var ang := _heading.angle_to(want)
		if absf(ang) > reverse_angle and _speed > walk_speed * 1.1:
			# inverter correndo: finca o pé e freia antes de virar
			_speed = move_toward(_speed, 0.0, brake_decel * delta)
			brake = true
		else:
			var max_turn := lerpf(turn_rate_walk, turn_rate_run, fast)
			_heading = _heading.rotated(clampf(ang, -max_turn * delta, max_turn * delta)).normalized()
			# curva fechada custa velocidade
			var turn_cost := clampf(absf(ang) / PI, 0.0, 1.0) * 0.45 * fast
			var goal := target_speed * (1.0 - turn_cost) * (1.0 - 0.5 * wade)
			var acc := accel_run if goal > walk_speed else accel_walk
			_speed = move_toward(_speed, goal, (acc if goal > _speed else brake_decel * 0.7) * delta)
			brake = goal < _speed - 1.0
	else:
		_speed = move_toward(_speed, 0.0, brake_decel * delta)
		brake = prev_speed > walk_speed * 0.8
	velocity.x = _heading.x * _speed
	velocity.z = _heading.y * _speed
	# corpo: olha para o movimento (ou para a entrada, parado); andando de lado
	# (cérebro com alvo, ou defendendo perto de um inimigo) olha para o alvo
	var face := _heading if _speed > 0.3 or dir.length() < 0.01 else Vector2(dir.x, dir.z).normalized()
	var look_at_target := _strafe_target()
	if free and look_at_target:
		var to := look_at_target.global_position - global_position
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), clampf(delta * turn_speed, 0, 1))
	elif free and (_speed > 0.05 or dir.length() > 0.01):
		rotation.y = lerp_angle(rotation.y, atan2(-face.x, -face.y), clampf(delta * turn_speed, 0, 1))
	_combat_motion(delta)
	var a := (_speed - prev_speed) / maxf(delta, 1e-4)
	_accel_fwd = lerpf(_accel_fwd, a, clampf(delta * 10.0, 0, 1))
	if brake and _braking < 0.05:
		# finca o pé que estava mais à frente no ciclo
		_brake_lead = 0 if _cycle(RUN_HIP, _phase) >= _cycle(RUN_HIP, _phase + 0.5) else 1
	_braking = move_toward(_braking, 1.0 if brake and _speed > 0.6 else 0.0, delta * (7.0 if brake else 4.0))
	velocity.x += water_push.x
	velocity.z += water_push.y
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	if is_player and Telemetry.in_combat:
		var e := nearest_enemy(12.0)
		if e:
			var to := e.global_position - global_position
			Telemetry.report_movement(Vector2(velocity.x, velocity.z).dot(Vector2(to.x, to.z)) < -0.5, delta)
	var wanted := Vector3(velocity.x, 0, velocity.z)
	move_and_slide()
	_try_step(wanted, delta)
	# se bateu em algo, a velocidade real manda
	_speed = minf(_speed, Vector2(velocity.x, velocity.z).length() + 0.01)

# ======================================================================
# Combate
# ======================================================================

## Teclado do jogador: ataques, esquiva, defesa e cura (com buffer de 0,25 s
## para encadear um golpe no fim do outro).
func _read_actions(input: Vector2) -> void:
	if Input.is_action_just_pressed("ataque_leve"):
		_buffer = "leve"
		_buffer_t = 0.25
	elif Input.is_action_just_pressed("ataque_pesado"):
		_buffer = "pesado"
		_buffer_t = 0.25
	elif Input.is_action_just_pressed("esquiva"):
		_buffer = "esquiva"
		_buffer_t = 0.2
	elif Input.is_action_just_pressed("curar"):
		_buffer = "curar"
		_buffer_t = 0.2
	if Input.is_action_just_pressed("postura") and estado == Estado.LIVRE and model.shield != null:
		set_postura("escudo" if postura == "duas_maos" else "duas_maos")
	set_block(Input.is_action_pressed("defesa"))
	if _buffer != "":
		var done := false
		match _buffer:
			"leve":
				# combo: no fim de um golpe leve, o próximo da sequência
				if estado == Estado.ATACANDO and current and current.combo_next != &"" and atk_phase >= 2.1:
					done = attack(current.combo_next)
				else:
					done = attack(ataques[0].nome)
			"pesado":
				done = attack(ataques[1].nome)
			"esquiva":
				var d := input
				if camera_rig:
					d = d.rotated(-camera_rig.global_rotation.y)
				done = dodge(d)
			"curar":
				done = heal()
		if done:
			_buffer = ""

func _tick_state(delta: float) -> void:
	_state_t += delta
	_buffer_t -= delta
	if _buffer_t <= 0.0:
		_buffer = ""
	match estado:
		Estado.CURANDO:
			if _state_t >= cura_tempo:
				# bandagem cura mais; sem ela, pão duro
				if Inventory.consume("bandagens"):
					rig.combatant.heal(cura_valor)
				elif Inventory.consume("pao_duro"):
					rig.combatant.heal(cura_valor * 0.45)
				_set_state(Estado.LIVRE)
		Estado.GOLPEADO:
			if _state_t >= 0.3:
				_set_state(Estado.LIVRE)
		Estado.ATORDOADO:
			if _state_t >= (0.8 if is_player else 1.1) + _punish_t:
				_punish_t = 0.0
				rig.combatant.vulneravel = false
				_set_state(Estado.LIVRE)

func _set_state(e: Estado) -> void:
	estado = e
	_state_t = 0.0
	match e:
		Estado.LIVRE, Estado.CENA:
			_hold_pose = &""
		Estado.DEFENDENDO:
			_hold_pose = &"defesa"
		Estado.CURANDO:
			_hold_pose = &"curar"
		Estado.GOLPEADO:
			_hold_pose = &"golpeado"
		Estado.ATORDOADO:
			_hold_pose = &"atordoado"
		Estado.MORTO:
			_hold_pose = &"morto"
	if e != Estado.ATACANDO:
		rig.player.speed_scale = 1.0
	if e != Estado.ATACANDO and e != Estado.ESQUIVANDO:
		if rig.player.is_playing():
			rig.player.stop()
		rig.hitbox.active = false
		atk_phase = 0.0
	if e != Estado.DEFENDENDO:
		rig.combatant.stop_block()

func is_busy() -> bool:
	return estado != Estado.LIVRE and estado != Estado.DEFENDENDO

func is_dead() -> bool:
	return estado == Estado.MORTO

## Começa um golpe. Gira para o alvo durante a antecipação (mira suave).
func attack(id: StringName) -> bool:
	if not combat_enabled:
		return false
	var chaining := estado == Estado.ATACANDO and current != null and current.combo_next == id and atk_phase >= 2.1
	if (is_busy() and not chaining) or not rig.attacks.has(id):
		return false
	if not _ensure_drawn():
		return false
	var atk: AttackData = rig.attacks[id]
	if not rig.combatant.spend(atk.custo_estamina):
		return false
	_idle_t = 0.0
	current = atk
	_anim_pose = atk.pose
	_set_state(Estado.ATACANDO)
	rig.hitbox.configure(atk)
	rig.player.play(atk.nome)
	rig.player.seek(0.0, true)
	rig.player.speed_scale = Atributos.golpe_vel() if is_player else 1.0
	attack_started.emit(atk)
	if is_player:
		var tgt := nearest_enemy(3.5)
		var opening: bool = tgt != null and (tgt.estado == Estado.ATORDOADO or tgt.rig.combatant.vulneravel)
		Events.player_action.emit("ataque_pesado" if atk == ataques[1] else "ataque_leve", {"na_abertura": opening, "golpe": String(atk.nome)})
	if atk.aviso:
		var origin := global_position + Vector3(0, 0.4, 0) - global_transform.basis.z * maxf(atk.alcance * 0.5, 0.6)
		Events.telegraph.emit(self, origin, atk.antecipacao)
	return true

func _attack_finished() -> void:
	if estado != Estado.ATACANDO:
		return
	var atk := current
	atk_phase = 0.0
	if not is_player:
		Events.enemy_attack_ended.emit(self)
	# golpe que abre punição se errar (golpe de cima de Garran)
	if atk and atk.punicao_se_errar > 0.0 and rig.hitbox.hits == 0:
		_punish_t = atk.punicao_se_errar
		rig.combatant.vulneravel = true
		_set_state(Estado.ATORDOADO)
		return
	_set_state(Estado.LIVRE)

## Esquiva: rolamento curto com invulnerabilidade (trilha da animação). Pode
## cancelar a recuperação de um golpe pagando o dobro.
func dodge(dir: Vector2) -> bool:
	if not combat_enabled:
		return false
	# segundo toque durante a esquiva curta: emenda num rolamento
	if estado == Estado.ESQUIVANDO and not _rolling and _state_t < 0.3:
		return roll(dir)
	var cancel := estado == Estado.ATACANDO and atk_phase >= 2.0
	if is_busy() and not cancel:
		return false
	if not rig.combatant.spend(custo_esquiva * (2.0 if cancel else 1.0)):
		return false
	_rolling = false
	if dir.length() < 0.1:
		dir = Vector2(global_transform.basis.z.x, global_transform.basis.z.z)  # para trás
	_dodge_dir = dir.normalized()
	_anim_pose = &"esquiva"
	_set_state(Estado.ESQUIVANDO)
	rig.player.play(&"esquiva")
	rig.player.seek(0.0, true)
	if is_player:
		var lado := "tras"
		var e := nearest_enemy(6.0)
		if e:
			var to := e.global_position - global_position
			var cr := to.x * _dodge_dir.y - to.z * _dodge_dir.x
			var fw := Vector2(to.x, to.z).normalized().dot(_dodge_dir)
			lado = "frente" if fw > 0.5 else ("tras" if fw < -0.5 else ("esq" if cr > 0.0 else "dir"))
		Events.player_action.emit("esquiva", {"lado": lado})
	return true

func _dodge_finished() -> void:
	if estado == Estado.ESQUIVANDO and not _rolling:
		_set_state(Estado.LIVRE)

## Rolamento (esquiva apertada duas vezes): vai mais longe, invulnerável por
## mais tempo, custa mais estamina e deixa uma recuperação no fim.
func roll(dir: Vector2) -> bool:
	if not rig.combatant.spend(custo_esquiva * 0.9):
		return false
	if dir.length() > 0.1:
		_dodge_dir = dir.normalized()
	_rolling = true
	_anim_pose = &"rolamento"
	estado = Estado.ESQUIVANDO
	_state_t = 0.0
	rig.player.play(&"rolamento")
	rig.player.seek(0.0, true)
	if is_player:
		Events.player_action.emit("esquiva", {"lado": "rolamento"})
	return true

func _roll_finished() -> void:
	if estado == Estado.ESQUIVANDO and _rolling:
		_rolling = false
		_set_state(Estado.LIVRE)

func set_block(on: bool) -> void:
	_want_block = on
	if not combat_enabled:
		return
	if on and estado == Estado.LIVRE and not _ensure_drawn():
		return
	if on:
		_idle_t = 0.0
	if on and estado == Estado.LIVRE:
		_set_state(Estado.DEFENDENDO)
		rig.combatant.start_block()
		if is_player:
			Events.player_action.emit("defesa", {})
	elif not on and estado == Estado.DEFENDENDO:
		_set_state(Estado.LIVRE)

## Cura: parado ~1,2 s; gasta uma bandagem no fim (golpe no meio cancela).
func heal() -> bool:
	if is_busy() or not (Inventory.has("bandagens") or Inventory.has("pao_duro")) or rig.combatant.vida >= rig.combatant.vida_max:
		return false
	_set_state(Estado.CURANDO)
	if is_player:
		Events.player_action.emit("cura", {})
	return true

## Fica abaixado e vulnerável por t segundos (Garran pegando o estandarte).
func vulnerable_crouch(t: float) -> void:
	_set_state(Estado.ATORDOADO)
	_hold_pose = &"abaixado"
	_punish_t = maxf(t - 1.1, 0.0)
	rig.combatant.vulneravel = true

## Trava em cena (falas): não age nem recebe golpe; hold = pose mantida.
func set_cutscene(on: bool, hold: StringName = &"") -> void:
	if on:
		_set_state(Estado.CENA)
		_hold_pose = hold
	elif estado == Estado.CENA:
		_set_state(Estado.LIVRE)

## Volta ao estado inicial (morte do jogador, descanso no abrigo).
func revive(at: Vector3) -> void:
	if _fall > 0.0:
		_fall = 0.0
		model.root.rotation = Vector3.ZERO
		model.root.position = Vector3.ZERO
		collision_layer = 1 << (1 if is_player else 2)
		add_to_group("ascii_halo")
		if not is_player:
			add_to_group("inimigo")
	global_position = at
	velocity = Vector3.ZERO
	_speed = 0.0
	_knock = Vector2.ZERO
	rig.combatant.reset()
	rig.combatant.bonus_estamina = Inventory.bonus("estamina") if is_player else 0.0
	apply_attributes()
	_set_state(Estado.LIVRE)

func damage_mult() -> float:
	if not is_player:
		return 1.0
	return (1.0 + Inventory.bonus("dano")) * Atributos.dano_mult() * (0.85 if postura == "escudo" else 1.0)

## Atributos (core/attributes.gd): passo, estamina e recuperação. O dano, a
## velocidade dos golpes e a esquiva são lidos na hora.
var _base_walk := 2.6
var _base_run := 6.0
var _base_regen := 55.0
func apply_attributes() -> void:
	if not is_player or rig == null:
		return
	walk_speed = _base_walk * Atributos.move_mult()
	run_speed = _base_run * Atributos.move_mult()
	rig.combatant.bonus_estamina = Inventory.bonus("estamina") + Atributos.estamina_bonus()
	rig.combatant.regen_estamina = _base_regen * Atributos.regen_mult()

## Golpe recebido (chamado pela hitbox do atacante).
func receive_hit(atk: AttackData, attacker: Node3D) -> String:
	if estado == Estado.MORTO or estado == Estado.CENA:
		return ""
	var mult: float = attacker.damage_mult() if attacker.has_method("damage_mult") else 1.0
	_last_hit_by_heavy = attacker.get("ataques") != null and attacker.ataques.size() > 1 and atk == attacker.ataques[1]
	var r := rig.combatant.take_hit(atk, attacker, mult)
	hit_received.emit(r, atk)
	match r:
		"defesa_perfeita":
			Sound.play("aco_perfeito", global_position + Vector3(0, 1.1, 0))
		"defendeu", "quebrou_defesa":
			Sound.play("aco", global_position + Vector3(0, 1.1, 0))
		"acertou", "desequilibrou":
			Sound.play("carne", global_position + Vector3(0, 1.0, 0))
	if r == "" or r == "esquivou":
		return r
	var push := (global_position - attacker.global_position)
	push.y = 0.0
	push = push.normalized() if push.length() > 0.01 else -global_transform.basis.z
	_knock = Vector2(push.x, push.z) * atk.empurrao
	# vinheta vermelha só quando o golpe passou de verdade
	if is_player and (r == "acertou" or r == "desequilibrou" or r == "quebrou_defesa"):
		Events.player_damaged.emit(float(atk.dano))
	if r == "defendeu" or r == "defesa_perfeita":
		# defesa: faíscas azuis na lâmina e um tranco curto para trás
		_sparks(model.sword.global_transform * Vector3(0, -0.5, 0) if model.sword.is_inside_tree() else global_position + Vector3(0, 0.4, 0),
			Color(0.65, 0.85, 1.0), 45 if r == "defesa_perfeita" else 28)
	match r:
		"acertou":
			# lutadores pesados (equilíbrio alto) não recuam com golpe comum
			if rig.combatant.equilibrio_max < 100.0 and estado != Estado.ATORDOADO:
				_set_state(Estado.GOLPEADO)
		"defendeu", "defesa_perfeita":
			_knock *= 0.4
	_hitstop(0.05 if r == "acertou" else 0.03)
	return r

## Faíscas no ponto de contato: laranja ao acertar, azul na defesa.
func _on_hit_landed(target: Node, result: String) -> void:
	if result == "" or result == "esquivou":
		return
	var blocked := result.begins_with("defe")
	var at: Vector3 = (target as Node3D).global_position + Vector3(0, 0.35, 0)
	at = at.lerp(global_position + Vector3(0, 0.35, 0), 0.35)
	_sparks(at, Color(0.6, 0.8, 1.0) if blocked else Color(1.0, 0.7, 0.35), 26 if result == "acertou" else 40)

func _sparks(at: Vector3, c: Color, n: int) -> void:
	var gp := GPUParticles3D.new()
	gp.amount = n
	gp.lifetime = 0.35
	gp.one_shot = true
	gp.explosiveness = 0.95
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0.6, 0)
	pm.spread = 80.0
	pm.initial_velocity_min = 2.5
	pm.initial_velocity_max = 6.0
	pm.gravity = Vector3(0, -9.0, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	gp.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.04, 0.04)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = c
	q.material = m
	gp.draw_pass_1 = q
	gp.set_meta("ascii_no_twin", true)
	get_tree().current_scene.add_child(gp)
	gp.global_position = at
	gp.emitting = true
	get_tree().create_timer(1.0).timeout.connect(gp.queue_free)

func _on_staggered() -> void:
	if estado != Estado.MORTO:
		_set_state(Estado.ATORDOADO)

## Queda (penhasco, ravina, beira do mundo): abaixo de FALL_KILL_Y, Aren morre.
## Não há parede invisível nas beiras: quem passa da borda cai.
const FALL_KILL_Y := -5.0
func _check_fall_death() -> void:
	if not is_player or estado == Estado.MORTO or rig == null:
		return
	# além da beira sul do mundo contínuo (x > 43, z > -7,5) não há chão: caiu
	var past_edge := global_position.x > 43.0 and global_position.z > -7.5 and global_position.y < -1.5
	if global_position.y < FALL_KILL_Y or past_edge:
		Events.subtitle.emit("", "Aren cai.", 2.0)
		Sound.play("queda", global_position)
		rig.combatant.invulneravel = false
		rig.combatant.vida = 0.0
		rig.combatant.dead = true
		velocity = Vector3.ZERO
		rig.combatant.died.emit(null)

func _on_died(_atk: AttackData) -> void:
	_set_state(Estado.MORTO)
	fall_down()
	Events.actor_died.emit(self)

## Tomba até ficar deitado no chão; sem colisão (dá para passar por cima).
## Cai de costas se o golpe veio da frente.
func fall_down() -> void:
	if _fall > 0.0:
		return
	_fall = 0.001
	var p := get_tree().get_first_node_in_group("jogador" if not is_player else "inimigo") as Node3D
	if p:
		var to := p.global_position - global_position
		_fall_dir = 1.0 if (-global_transform.basis.z).dot(to) > 0.0 else -1.0
	collision_layer = 0
	remove_from_group("ascii_halo")
	remove_from_group("inimigo")
	get_tree().create_timer(0.45).timeout.connect(func(): if is_inside_tree(): Sound.play("queda", global_position))

func _apply_fall(delta: float) -> void:
	if _fall <= 0.0:
		return
	# acelera como queda e quica de leve no fim
	_fall = minf(_fall + delta * (0.6 + 2.6 * _fall), 1.0)
	var k := _fall * _fall
	var lie := 0.9 * model_scale - 0.17
	model.root.rotation.x = _fall_dir * 1.5 * k
	model.root.position.y = lerpf(model.root.position.y, -lie, k)
	model.root.position.z = -_fall_dir * 0.35 * k * model_scale
	# braços e pernas soltos no chão
	for i in 2:
		model.thighs[i].rotation.x = lerpf(model.thighs[i].rotation.x, deg_to_rad(6.0 + 10.0 * i), k)
		model.knees[i].rotation.x = lerpf(model.knees[i].rotation.x, deg_to_rad(-8.0 - 14.0 * i), k)
		model.shoulders[i].rotation.x = lerpf(model.shoulders[i].rotation.x, deg_to_rad(-_fall_dir * 40.0), k)
		model.shoulders[i].rotation.z = lerpf(model.shoulders[i].rotation.z, deg_to_rad((-1.0 if i == 0 else 1.0) * 55.0), k)
	model.torso.rotation = model.torso.rotation.lerp(Vector3.ZERO, k)
	model.head.rotation.y = lerpf(model.head.rotation.y, 0.6, k)

## Parada curta no impacto (todos os lutadores), dá peso ao golpe.
func _hitstop(t: float) -> void:
	if Engine.time_scale < 1.0:
		return
	Engine.time_scale = 0.05
	get_tree().create_timer(t, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)

## Movimento imposto pelo combate (substitui o da locomoção).
func _combat_motion(delta: float) -> void:
	match estado:
		Estado.ATACANDO:
			var fwd := -global_transform.basis.z
			if atk_phase < 1.0:
				# mira suave só nos primeiros 60% da antecipação; depois trava,
				# para quem esquiva para o lado no fim escapar do golpe
				var tgt := _attack_target() if atk_phase < 0.6 else null
				if tgt:
					var to := tgt.global_position - global_position
					rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), clampf(delta * 10.0, 0, 1))
				velocity.x = 0.0
				velocity.z = 0.0
			elif atk_phase < 2.0 and current:
				var sp := current.avanco / maxf(current.ativa, 0.05)
				velocity.x = fwd.x * sp
				velocity.z = fwd.z * sp
			else:
				velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
				velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
			_speed = 0.0
		Estado.ESQUIVANDO:
			var k := 1.0 if atk_phase < 2.0 else maxf(0.0, 3.0 - atk_phase)
			var sp := velocidade_esquiva * (1.25 if _rolling else 1.0) * (Atributos.esquiva_mult() if is_player else 1.0)
			velocity.x = _dodge_dir.x * sp * k
			velocity.z = _dodge_dir.y * sp * k
			_speed = 0.0
		Estado.GOLPEADO, Estado.ATORDOADO, Estado.CURANDO, Estado.MORTO, Estado.CENA:
			velocity.x = _knock.x
			velocity.z = _knock.y
			_speed = 0.0
	_knock = _knock.move_toward(Vector2.ZERO, 30.0 * delta)

func _attack_target() -> Node3D:
	if face_target:
		return face_target
	return nearest_enemy(4.5) if is_player else null

func _strafe_target() -> Node3D:
	if face_target and is_instance_valid(face_target):
		return face_target
	if is_player and estado == Estado.DEFENDENDO:
		return nearest_enemy(5.0)
	return null

func nearest_enemy(radius: float) -> Node3D:
	var best: Node3D = null
	var bd := radius
	for e in get_tree().get_nodes_in_group("inimigo" if is_player else "jogador"):
		if e == self or (e.has_method("is_dead") and e.is_dead()):
			continue
		var d := global_position.distance_to(e.global_position)
		if d < bd:
			bd = d
			best = e
	return best

# ---------- espada: guardar, sacar e empunhar

## Saca se estiver guardada. Devolve true se já está na mão (a ação segue).
func _ensure_drawn() -> bool:
	if _drawn and _wpn_state == "":
		return true
	if _wpn_state == "guardando":
		# desiste de guardar: a espada volta para a mão
		_wpn_state = "sacando"
		_wpn_t = DRAW_TIME * 0.5
	elif _wpn_state == "":
		_wpn_state = "sacando"
		Sound.play("sacar", global_position + Vector3(0, 1.4, 0))
		# para defender, saca às pressas (metade do tempo)
		_wpn_t = DRAW_TIME * 0.5 if _want_block else 0.0
	_buffer_t = maxf(_buffer_t, DRAW_TIME + 0.15)  # a ação pedida acontece ao terminar
	return false

func _tick_weapon(delta: float) -> void:
	if not is_player or model.scabbard == null:
		return
	if Telemetry.in_combat or estado != Estado.LIVRE:
		_idle_t = 0.0
	else:
		_idle_t += delta
	if _wpn_state == "" and _drawn and _idle_t > SHEATHE_AFTER:
		_wpn_state = "guardando"
		Sound.play("guardar", global_position + Vector3(0, 1.4, 0))
		_wpn_t = 0.0
	if _wpn_state == "guardando":
		_wpn_t += delta
		if _wpn_t >= SHEATHE_TIME * 0.6 and _drawn:
			model.put_sword(false)
			_drawn = false
		if _wpn_t >= SHEATHE_TIME:
			_wpn_state = ""
	elif _wpn_state == "sacando":
		_wpn_t += delta
		if _wpn_t >= DRAW_TIME * 0.45 and not _drawn:
			model.put_sword(true)
			_drawn = true
		if _wpn_t >= DRAW_TIME:
			_wpn_state = ""

## Direção da lâmina (ponta) no espaço de Aren: x = direita, y = cima,
## z = frente. Para cada golpe: preparação (fase 1), meio da janela ativa (1,5)
## e impacto (2). Cortes varrem na horizontal passando pela frente; a estocada
## aponta para a frente; o pesado sobe atrás da cabeça e desce na frente.
## Medido com --swing-test (frente/lado/cima da ponta em cada fase).
const LAMINA_GUARDA := Vector3(0.12, 0.6, 0.8)
const LAMINA := {
	&"corte": [Vector3(0.75, 0.35, -0.55), Vector3(0.15, 0.08, 1.0), Vector3(-0.85, 0.02, 0.5)],
	&"corte_reverso": [Vector3(-0.8, 0.35, -0.45), Vector3(-0.1, 0.08, 1.0), Vector3(0.85, 0.02, 0.5)],
	&"estocada": [Vector3(0.12, 0.12, 0.98), Vector3(0.04, 0.04, 1.0), Vector3(0.0, 0.0, 1.0)],
	&"pesado": [Vector3(0.05, 0.75, -0.65), Vector3(0.02, 0.6, 0.8), Vector3(0.0, -0.45, 0.9)],
	&"corte_largo": [Vector3(0.85, 0.3, -0.45), Vector3(0.1, 0.05, 1.0), Vector3(-0.9, 0.0, 0.4)],
	&"investida": [Vector3(0.1, 0.4, 0.9), Vector3(0.05, 0.2, 1.0), Vector3(0.0, 0.1, 1.0)],
	&"varredura": [Vector3(0.9, 0.1, -0.4), Vector3(0.0, 0.05, 1.0), Vector3(-0.9, 0.05, 0.4)],
	&"chute": [Vector3(0.12, 0.6, 0.8), Vector3(0.12, 0.6, 0.8), Vector3(0.12, 0.6, 0.8)],
}

static func _slerp_dir(a: Vector3, b: Vector3, t: float) -> Vector3:
	return Quaternion(a.normalized(), b.normalized()).slerp(Quaternion.IDENTITY, 1.0 - t) * a.normalized() if a.normalized().dot(b.normalized()) > -0.999 else a.lerp(b, t).normalized()

## Direção da lâmina na fase atual do golpe (local de Aren).
func _blade_dir() -> Vector3:
	var k: Array = LAMINA.get(_anim_pose, [])
	if k.is_empty():
		return LAMINA_GUARDA
	var p := atk_phase
	if p < 1.0:
		return _slerp_dir(LAMINA_GUARDA, k[0], Poses._ease(p))
	if p < 1.5:
		return _slerp_dir(k[0], k[1], (p - 1.0) / 0.5)
	if p < 2.0:
		return _slerp_dir(k[1], k[2], (p - 1.5) / 0.5)
	if p < 2.3:
		return (k[2] as Vector3).normalized()
	return _slerp_dir(k[2], LAMINA_GUARDA, Poses._ease(clampf((p - 2.3) / 0.7, 0.0, 1.0)))

## Orienta a espada para que a ponta (−Y do pivô) aponte para `dir` (local de
## Aren), com a face larga voltada para cima/frente. Peso w.
func _orient_sword(dir_local: Vector3, w: float) -> void:
	if w <= 0.001 or not model.sword.is_inside_tree():
		return
	var b := global_transform.basis
	var tip := (b * Vector3(dir_local.x, dir_local.y, -dir_local.z)).normalized()  # frente = −Z
	var y_axis := -tip
	var ref := b.y if absf(tip.dot(b.y)) < 0.95 else -b.z
	var x_axis := ref.cross(y_axis).normalized()
	var z_axis := x_axis.cross(y_axis).normalized()
	var target := Basis(x_axis, y_axis, z_axis).orthonormalized()
	var cur := model.sword.global_transform.basis.orthonormalized()
	var q := cur.get_rotation_quaternion().slerp(target.get_rotation_quaternion(), clampf(w, 0.0, 1.0))
	model.sword.global_transform = Transform3D(Basis(q), model.sword.global_transform.origin)

## Pose da mão alcançando o punho atrás do ombro (guardar e sacar).
const POSE_BAINHA := {"sh_r_x": 165, "sh_r_z": 35, "el_r_x": 115, "torso_y": -12, "head_y": -10}
## Guarda de duas mãos: espada em diagonal à frente, ponta para cima.
const POSE_GUARDA := {"sh_r_x": 38, "sh_r_z": -18, "el_r_x": 72, "sword_x": 128, "sword_z": 22, "torso_y": -8, "crouch": -0.03}

## Braço esquerdo por cinemática inversa de 2 ossos até um ponto do mundo
## (punho da espada, ou o meio da lâmina na defesa cruzada).
func _arm_ik(sh: Node3D, el: Node3D, target_world: Vector3, w: float) -> void:
	if w <= 0.001:
		return
	var parent := sh.get_parent() as Node3D
	var d := parent.global_transform.affine_inverse() * target_world - sh.position
	var a: float = model.arm_up
	var b: float = model.arm_low + 0.02
	var dist := clampf(d.length(), 0.1, a + b - 0.01)
	var bend := PI - acos(clampf((a * a + b * b - dist * dist) / (2.0 * a * b), -1.0, 1.0))
	var alpha := asin(clampf(b * sin(bend) / dist, -1.0, 1.0))
	var y := -d.normalized()
	var right := Vector3(1, 0, 0)
	var x := (right - y * right.dot(y)).normalized()
	var z := x.cross(y)
	var target_basis := Basis(x, y, z) * Basis(Vector3.RIGHT, -alpha)
	var q := sh.basis.get_rotation_quaternion().slerp(target_basis.get_rotation_quaternion(), w)
	sh.basis = Basis(q)
	el.rotation = Vector3(lerpf(el.rotation.x, bend, w), 0.0, 0.0)

func _apply_weapon_pose(delta: float) -> void:
	if severed.has("braco") or not combat_enabled:
		return
	# espada guardada: fica parada dentro da bainha
	if not _drawn:
		model.sword.transform = Transform3D.IDENTITY
	# guarda de duas mãos andando/parado com a espada na mão; correndo, uma mão
	var free := estado == Estado.LIVRE
	var guard := 1.0 if (_drawn and free and _run < 0.35 and _wpn_state == "") else 0.0
	_guard_w = move_toward(_guard_w, guard, delta * 5.0)
	var bainha := 0.0
	if _wpn_state != "":
		var dur := SHEATHE_TIME if _wpn_state == "guardando" else DRAW_TIME
		bainha = sin(clampf(_wpn_t / dur, 0.0, 1.0) * PI)
	var R := func(v: float) -> float: return deg_to_rad(v)
	for pose_w in [[POSE_GUARDA, _guard_w * (1.0 - _atk_w) * (1.0 - _hold_w)], [POSE_BAINHA, bainha]]:
		var pd: Dictionary = pose_w[0]
		var w: float = pose_w[1]
		if w <= 0.001:
			continue
		model.shoulders[1].rotation.x = lerpf(model.shoulders[1].rotation.x, R.call(pd.get("sh_r_x", 0.0)), w)
		model.shoulders[1].rotation.z = lerpf(model.shoulders[1].rotation.z, R.call(pd.get("sh_r_z", 0.0)), w)
		model.elbows[1].rotation.x = lerpf(model.elbows[1].rotation.x, R.call(pd.get("el_r_x", 0.0)), w)
		if _drawn and pd.has("sword_x"):
			model.sword.rotation.x = lerpf(model.sword.rotation.x, R.call(pd.sword_x), w)
			model.sword.rotation.z = lerpf(model.sword.rotation.z, R.call(pd.get("sword_z", 0.0)), w)
		model.torso.rotation.y += R.call(pd.get("torso_y", 0.0)) * w
		model.root.position.y += float(pd.get("crouch", 0.0)) * w
	# direção da lâmina: guarda (parado, andando) e golpes
	if _drawn and _wpn_state == "" and model.sword.get_parent() == model.hand_mount:
		var w_dir := maxf(_guard_w * (1.0 - _hold_w), _atk_w if estado == Estado.ATACANDO else 0.0)
		_orient_sword(_blade_dir() if estado == Estado.ATACANDO else LAMINA_GUARDA, w_dir)
	# defesa cruzada: a lâmina atravessa à frente do peito, na horizontal, com a
	# ponta para a esquerda e um pouco para cima (orientação imposta no mundo)
	# (com escudo a espada não cruza o peito: fica de lado, ponta para cima,
	# pronta para golpear por cima do escudo)
	if estado == Estado.DEFENDENDO and _drawn and postura == "escudo":
		model.shoulders[1].rotation = Vector3(deg_to_rad(-35.0), 0.0, deg_to_rad(20.0))
		model.elbows[1].rotation = Vector3(deg_to_rad(95.0), 0.0, 0.0)
		model.sword.rotation = Vector3(deg_to_rad(-80.0), 0.0, 0.0)
	elif estado == Estado.DEFENDENDO and _drawn and _hold_w > 0.01:
		var b := global_transform.basis
		var blade_dir := (-b.x * 0.93 + Vector3.UP * 0.37).normalized()   # para onde a ponta aponta
		var y_axis := -blade_dir                                          # a lâmina corre em -Y do pivô
		var z_axis := (b.z - y_axis * b.z.dot(y_axis)).normalized()       # face larga para o inimigo
		var target := Basis(y_axis.cross(z_axis), y_axis, z_axis).orthonormalized()
		var cur := model.sword.global_transform.basis.orthonormalized()
		var q := cur.get_rotation_quaternion().slerp(target.get_rotation_quaternion(), _hold_w)
		model.sword.global_transform = Transform3D(Basis(q), model.sword.global_transform.origin)
	# mão esquerda no punho (duas mãos) ou na lâmina (defesa cruzada)
	var two_hands := postura == "duas_maos" and _drawn and _wpn_state == "" and (estado == Estado.ATACANDO or estado == Estado.DEFENDENDO or (free and _run < 0.35))
	_ik_w = move_toward(_ik_w, 1.0 if two_hands else 0.0, delta * 7.0)
	if postura == "escudo":
		var raised := estado == Estado.DEFENDENDO
		model.put_shield(true, raised)
		if raised:
			# a mão esquerda segura a alça atrás do escudo (sem atravessar o peito)
			_arm_ik(model.shoulders[0], model.elbows[0], model.shield.global_transform * Vector3(0.0, 0.0, 0.07), 1.0)
	if _ik_w > 0.001:
		var on_blade := estado == Estado.DEFENDENDO
		var local_pt := Vector3(0, -0.55, 0) if on_blade else Vector3(0, 0.09, 0)
		_arm_ik(model.shoulders[0], model.elbows[0], model.sword.global_transform * local_pt, _ik_w)

# ---------- desmembramento (golpe final)

## Decepa a cabeça ("cabeca") ou o braço da espada ("braco"): a parte vira um
## corpo rígido que voa, com sangue em partículas e uma poça no chão.
func sever(part: String, push := Vector3.ZERO) -> void:
	if severed.has(part):
		return
	var node: Node3D = model.head if part == "cabeca" else model.shoulders[1]
	if node == null or not node.is_inside_tree():
		return
	severed[part] = true
	var gt := node.global_transform
	var rb := RigidBody3D.new()
	rb.collision_layer = 0
	rb.collision_mask = 1
	rb.mass = 3.0
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.14 * model_scale if part == "cabeca" else 0.12 * model_scale
	cs.shape = sh
	rb.add_child(cs)
	get_tree().current_scene.add_child(rb)
	rb.global_transform = gt
	node.get_parent().remove_child(node)
	rb.add_child(node)
	model.sever_piece(node, part)
	node.transform = Transform3D.IDENTITY
	var side := global_transform.basis.x * (1.0 if part == "braco" else -0.4)
	rb.linear_velocity = push + side * 1.8 + Vector3(0, 3.5 if part == "cabeca" else 2.0, 0)
	rb.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-6, 6), randf_range(-8, 8))
	# o resto do corpo continua animando nós órfãos no lugar da parte decepada
	if part == "cabeca":
		model.head = Node3D.new()
	else:
		model.shoulders[1] = Node3D.new()
		model.elbows[1] = Node3D.new()
		model.sword = Node3D.new()
	_blood(gt.origin, part)
	get_tree().create_timer(12.0).timeout.connect(func(): if is_instance_valid(rb): rb.freeze = true)

func _blood(at: Vector3, part: String) -> void:
	var gp := GPUParticles3D.new()
	gp.amount = 70
	gp.lifetime = 0.9
	gp.one_shot = true
	gp.explosiveness = 0.85
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0) + global_transform.basis.x * (0.6 if part == "braco" else 0.0)
	pm.spread = 35.0
	pm.initial_velocity_min = 2.0
	pm.initial_velocity_max = 4.5
	pm.gravity = Vector3(0, -9.8, 0)
	gp.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(0.62, 0.04, 0.03)
	q.material = m
	gp.draw_pass_1 = q
	gp.set_meta("ascii_no_twin", true)
	get_tree().current_scene.add_child(gp)
	gp.global_position = at
	gp.emitting = true
	# poça escura que cresce no chão
	var pool := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.5
	cm.bottom_radius = 0.5
	cm.height = 0.01
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color(0.22, 0.01, 0.01)
	cm.material = pmat
	pool.mesh = cm
	pool.set_meta("ascii_no_twin", true)
	get_tree().current_scene.add_child(pool)
	pool.global_position = Vector3(global_position.x, global_position.y - 0.88 * model_scale + 0.02, global_position.z)
	pool.scale = Vector3(0.1, 1, 0.1)
	create_tween().tween_property(pool, "scale", Vector3(1.4, 1, 1.1) * model_scale, 2.5)

## Subir degrau: CharacterBody3D não sobe quinas sozinho. Se bateu numa parede
## andando, testa se o corpo cabe erguido até step_height e um pouco à frente;
## se couber, sobe e o floor snap assenta no degrau.
func _try_step(wanted: Vector3, delta: float) -> void:
	if not is_on_wall() or wanted.length() < 0.2:
		return
	var up := Vector3(0, step_height, 0)
	var fwd := wanted.normalized() * maxf(wanted.length() * delta, 0.06)
	var t := global_transform
	if test_move(t, up):
		return
	if test_move(t.translated(up), fwd):
		return
	global_position += up + fwd
	velocity.x = wanted.x
	velocity.z = wanted.z
	apply_floor_snap()

func _process(delta: float) -> void:
	_animate(delta)
	model.sync_bones()

## Amostra periódica de 8 poses com Catmull-Rom (contínua e suave no laço).
static func _cycle(keys: Array, p: float) -> float:
	var n := keys.size()
	var x := fposmod(p, 1.0) * n
	var i := int(x)
	var f := x - i
	var p0: float = keys[(i - 1 + n) % n]
	var p1: float = keys[i % n]
	var p2: float = keys[(i + 1) % n]
	var p3: float = keys[(i + 2) % n]
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * f + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * f * f + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * f * f * f)

func _leg(p: float, r: float) -> Vector3:
	return Vector3(
		lerpf(_cycle(WALK_HIP, p), _cycle(RUN_HIP, p), r),
		lerpf(_cycle(WALK_KNEE, p), _cycle(RUN_KNEE, p), r),
		lerpf(_cycle(WALK_ANKLE, p), _cycle(RUN_ANKLE, p), r))

## Alcance vertical da perna (quadril → tornozelo) para ângulos em graus.
## Armadura de placa faz barulho a cada passo (Aren, Garran); desertores de chapéu, não.
func _armored() -> bool:
	return model != null and str(model.look.get("elmo", "fechado")) == "fechado"

static func _reach(hip: float, knee: float) -> float:
	return ArenModel.THIGH * cos(deg_to_rad(hip)) + ArenModel.SHIN * cos(deg_to_rad(hip - knee))

func _animate(delta: float) -> void:
	_t = fmod(_t + delta, 3600.0)
	var spd := Vector2(velocity.x, velocity.z).length()
	_move = move_toward(_move, 1.0 if spd > 0.3 else 0.0, delta * 4.0)
	_run = move_toward(_run, smoothstep(walk_speed * 1.15, run_speed * 0.9, spd), delta * 3.0)
	var cycle_m := lerpf(walk_cycle_m, run_cycle_m, _run)
	# freando, o passo quase para: o pé fica fincado
	var ph0 := _phase
	_phase = fposmod(_phase + spd / cycle_m * delta * (1.0 - 0.85 * _braking), 1.0)
	# passo: o pé toca o chão em 0 e 0,5 do ciclo
	if spd > 0.4 and _fall <= 0.0 and is_on_floor() and (_phase < ph0 or (ph0 < 0.5 and _phase >= 0.5)):
		Sound.step(global_position - Vector3(0, 0.88 * model_scale, 0), _run, _armored(), (0.0 if is_player else -3.0) + (4.0 if model_scale > 1.15 else 0.0))
	var yr := angle_difference(_prev_yaw, rotation.y) / maxf(delta, 1e-4)
	_prev_yaw = rotation.y
	_yaw_rate = lerpf(_yaw_rate, yr, clampf(delta * 8.0, 0, 1))
	var w := _move
	var idle := 1.0 - w
	var r := _run

	# ---- pernas
	var legs := [_leg(_phase, r), _leg(_phase + 0.5, r)]
	# parado: base larga, joelhos destravados, peso alternando devagar
	var sway := sin(_t * 0.9)
	var idle_legs := [Vector3(4.0 + sway, 9.0 + sway * 2.0, -5.0), Vector3(4.0 - sway, 9.0 - sway * 2.0, -5.0)]
	# frenagem: perna da frente fincada e esticada, a de trás dobrada
	var brake_legs := [Vector3(34.0, 14.0, 12.0), Vector3(-14.0, 32.0, -8.0)]
	if _brake_lead == 1:
		brake_legs.reverse()
	for i in 2:
		var a: Vector3 = (legs[i] as Vector3) * w + (idle_legs[i] as Vector3) * idle
		a = a.lerp(brake_legs[i], _braking)
		legs[i] = a
		model.thighs[i].rotation.x = deg_to_rad(a.x)
		model.knees[i].rotation.x = -deg_to_rad(a.y)
		model.ankles[i].rotation.x = deg_to_rad(a.z)  # relativo à canela, como nas curvas de marcha
		model.thighs[i].rotation.z = (-1.0 if i == 0 else 1.0) * 0.04  # base um pouco aberta

	# ---- quadril: altura pela perna de apoio (o pé mais baixo toca o chão)
	var l0: Vector3 = legs[0]
	var l1: Vector3 = legs[1]
	var full := ArenModel.THIGH + ArenModel.SHIN
	var ground := maxf(_reach(l0.x, l0.y), _reach(l1.x, l1.y)) - full
	var bob := lerpf(ground, _cycle(RUN_BOB, _phase) + ground * 0.3, r)
	model.root.position.y = bob - 0.015 * w - 0.05 * _braking  # mais baixo andando e freando: peso
	# curva: o corpo inclina para dentro, mais quanto mais rápido
	model.root.rotation.z = clampf(_yaw_rate * spd * 0.03, -0.28, 0.28)
	# desloca o peso para a perna de apoio (esquerda na 1ª metade do ciclo)
	model.root.position.x = -sin(_phase * TAU) * lerpf(0.03, 0.012, r) * w + sway * 0.012 * idle
	# o quadril gira com a perna que avança; o tronco gira ao contrário
	var yaw := -cos(_phase * TAU) * deg_to_rad(lerpf(6.0, 9.0, r)) * w
	model.pelvis.rotation.y = yaw
	model.pelvis.rotation.z = sin(_phase * TAU) * deg_to_rad(3.0) * w
	model.torso.rotation.y = -yaw * 1.7
	model.torso.rotation.z = -model.pelvis.rotation.z * 0.8
	# inclinação: andando pouco, correndo bem para a frente; ombros pesados.
	# O tronco é uma mola puxada pela aceleração: arrancando vai para a frente,
	# freando vai para trás e, ao parar, balança um pouco (o peso da armadura).
	var pitch_goal := -deg_to_rad(lerpf(5.0, 15.0, r)) * w - deg_to_rad(2.0)
	pitch_goal += clampf(-_accel_fwd * 0.018, -0.25, 0.35) + deg_to_rad(14.0) * _braking
	_pitch_v += ((pitch_goal - _pitch) * 55.0 - _pitch_v * 7.0) * delta
	_pitch += _pitch_v * delta
	model.torso.rotation.x = _pitch
	model.torso.scale.y = 1.0 + sin(_t * 1.6) * 0.012 * idle
	# cabeça compensa a inclinação e procura o horizonte quando parado
	model.head.rotation.x = -model.torso.rotation.x * 0.6 + sin(_t * 0.5) * 0.04 * idle
	model.head.rotation.y = -model.torso.rotation.y * 0.5 + sin(_t * 0.31) * 0.22 * idle

	# ---- braços: cada braço acompanha a perna do lado oposto
	var hip_r := l1.x
	var hip_l := l0.x
	# esquerdo (carta): andando balança pouco; correndo bombeia a 90°
	var l_sh := lerpf((hip_r - 10.0) * 0.45, (hip_r - 15.0) * 0.8, r)
	var l_el := lerpf(30.0 + maxf(0.0, hip_r - 10.0) * 0.3, 88.0 + (hip_r - 15.0) * 0.3, r)
	# freando, os braços vão para a frente pela inércia
	model.shoulders[0].rotation.x = deg_to_rad(l_sh * w + 6.0 * idle + 28.0 * _braking)
	model.shoulders[0].rotation.z = deg_to_rad(-6.0)
	model.elbows[0].rotation.x = deg_to_rad(l_el * w + (35.0 + sin(_t * 1.6) * 2.0) * idle)
	# direito (espada): o peso da lâmina segura o braço; ponta baixa à frente
	var r_sh := lerpf((hip_l - 10.0) * 0.2 + 6.0, (hip_l - 15.0) * 0.45 + 10.0, r)
	var r_el := lerpf(22.0, 65.0, r)
	model.shoulders[1].rotation.x = deg_to_rad(r_sh * w + 8.0 * idle + 18.0 * _braking)
	model.shoulders[1].rotation.z = deg_to_rad(10.0)
	model.elbows[1].rotation.x = deg_to_rad(r_el * w + 16.0 * idle)
	model.sword.rotation.x = deg_to_rad(lerpf(42.0, 70.0, r) * w + 30.0 * idle)
	model.sword.rotation.z = deg_to_rad(-8.0)

	# ---- abas da sobreveste: a da frente é empurrada pela coxa que avança
	model.flaps[0].rotation.x = deg_to_rad(maxf(maxf(l0.x, l1.x), 0.0) * 0.85)
	model.flaps[1].rotation.x = deg_to_rad(minf(minf(l0.x, l1.x), 0.0) * 0.85 - 4.0 * r)

	_apply_combat_pose(delta)
	_apply_weapon_pose(delta)
	_apply_fall(delta)
	_update_trail(delta)

	# sombra falsa: segue o peso (balanço lateral) e encolhe quando ele sobe
	var gp := global_position
	var lateral := global_transform.basis.x * model.root.position.x
	model.shadow.global_position = Vector3(gp.x + lateral.x, gp.y - 0.885, gp.z + lateral.z + 0.12)
	model.shadow.scale = Vector3.ONE * (1.0 - clampf(bob + 0.02, 0.0, 0.1) * 2.0)

	_animate_cape(delta, spd, bob)

# ---------- rastro da espada: fita clara na janela ativa do golpe
var _trail_pts: Array = []    # [base, ponta, idade]
var _trail_mesh: ImmediateMesh
var _trail_mi: MeshInstance3D

func _update_trail(delta: float) -> void:
	if _trail_mi == null:
		_trail_mesh = ImmediateMesh.new()
		_trail_mi = MeshInstance3D.new()
		_trail_mi.mesh = _trail_mesh
		_trail_mi.top_level = true
		_trail_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_trail_mi.set_meta("ascii_no_twin", true)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_trail_mi.material_override = m
		add_child(_trail_mi)
		_trail_mi.global_transform = Transform3D.IDENTITY
	for p in _trail_pts:
		p[2] += delta
	while not _trail_pts.is_empty() and _trail_pts[0][2] > 0.16:
		_trail_pts.pop_front()
	var swinging := estado == Estado.ATACANDO and atk_phase >= 0.85 and atk_phase <= 2.2 and model.sword.is_inside_tree()
	if estado == Estado.ATACANDO and _prev_atk_phase < 1.0 and atk_phase >= 1.0:
		Sound.play("corte_pesado" if _anim_pose in [&"pesado", &"investida", &"varredura", &"corte_largo"] else "corte", global_position + Vector3(0, 1.0, 0))
	_prev_atk_phase = atk_phase if estado == Estado.ATACANDO else 0.0
	if swinging:
		var st := model.sword.global_transform
		var length := 1.0 if model_scale == 1.0 else 1.0 * model_scale
		_trail_pts.append([st * Vector3(0, -0.25, 0), st * Vector3(0, -length, 0), 0.0])
	_trail_mesh.clear_surfaces()
	if _trail_pts.size() < 2:
		return
	var col := Color(0.75, 0.88, 1.0) if is_player else Color(1.0, 0.7, 0.45)
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in _trail_pts.size() - 1:
		var a: Array = _trail_pts[i]
		var b: Array = _trail_pts[i + 1]
		var fa := 1.0 - float(a[2]) / 0.16
		var fb := 1.0 - float(b[2]) / 0.16
		var ca := Color(col, 0.75 * fa)
		var cb := Color(col, 0.75 * fb)
		for v in [[a[0], Color(ca, 0.0)], [a[1], ca], [b[1], cb], [a[0], Color(ca, 0.0)], [b[1], cb], [b[0], Color(cb, 0.0)]]:
			_trail_mesh.surface_set_color(v[1])
			_trail_mesh.surface_add_vertex(v[0])
	_trail_mesh.surface_end()

## Sobrepõe a pose do golpe (pela fase da trilha) ou a pose mantida do estado
## (defesa, cura, golpeado, atordoado, morto) à locomoção.
func _apply_combat_pose(delta: float) -> void:
	var anim := estado == Estado.ATACANDO or estado == Estado.ESQUIVANDO
	_atk_w = move_toward(_atk_w, 1.0 if anim else 0.0, delta * 12.0)
	_hold_w = move_toward(_hold_w, 1.0 if _hold_pose != &"" else 0.0, delta * 8.0)
	var ch := {}
	if _atk_w > 0.001 and _anim_pose != &"":
		var sm := Poses.sample(_anim_pose, atk_phase)
		for k in sm:
			ch[k] = float(sm[k]) * _atk_w
	if _hold_w > 0.001 and _hold_pose != &"":
		var hp: Dictionary = Poses.HOLD.get(_hold_pose, {})
		for k in hp:
			ch[k] = float(ch.get(k, 0.0)) + float(hp[k]) * _hold_w
	if ch.is_empty():
		model.root.position.z = 0.0
		model.root.rotation.y = 0.0
		if _fall <= 0.0:
			model.root.rotation.x = 0.0
		return
	var w := maxf(_atk_w, _hold_w)
	var R := func(k: String) -> float: return deg_to_rad(float(ch.get(k, 0.0)))
	model.torso.rotation.y += R.call("torso_y")
	model.torso.rotation.x += R.call("torso_x")
	model.root.position.y += float(ch.get("crouch", 0.0))
	model.root.position.z = -float(ch.get("lunge", 0.0))
	model.root.rotation.y = R.call("spin")
	if _fall <= 0.0:
		model.root.rotation.x = R.call("roll")
	for pair in [["sh_r_x", model.shoulders[1], "x"], ["sh_r_z", model.shoulders[1], "z"], ["el_r_x", model.elbows[1], "x"],
			["sword_x", model.sword, "x"], ["sword_z", model.sword, "z"], ["sh_l_x", model.shoulders[0], "x"],
			["sh_l_z", model.shoulders[0], "z"], ["el_l_x", model.elbows[0], "x"], ["thigh_r", model.thighs[1], "x"],
			["knee_r", model.knees[1], "x"], ["thigh_l", model.thighs[0], "x"], ["knee_l", model.knees[0], "x"]]:
		if not ch.has(pair[0]):
			continue
		var node: Node3D = pair[1]
		var target: float = R.call(pair[0]) / maxf(w, 0.001)
		if pair[0] == "knee_r" or pair[0] == "knee_l":
			target = -target
		var cur: float = node.rotation.x if pair[2] == "x" else node.rotation.z
		var v := lerpf(cur, target, w)
		if pair[2] == "x":
			node.rotation.x = v
		else:
			node.rotation.z = v

## Capa: cada junta é uma mola que segue um ângulo-alvo. O alvo vem da
## velocidade (a capa vai para trás), do vento nas costas e do sobe-e-desce do
## passo; as juntas de baixo amplificam e atrasam, o que dá a ondulação.
func _animate_cape(delta: float, spd: float, bob: float) -> void:
	if model.cape.size() < 4:
		return
	var wind := Vector2.ZERO
	if _wind:
		wind = _wind.wind_at(global_position, 1.3)
	var wl := global_transform.basis.inverse() * Vector3(wind.x, 0, wind.y)  # +z local = costas
	# freando, a capa é jogada para a frente pela inércia
	var back := clampf(wl.z, -0.5, 1.0) * 0.6 + spd * 0.075 + clampf(_accel_fwd * 0.04, -0.6, 0.2)
	var side := clampf(wl.x, -1.0, 1.0) * 0.4
	_cape_side = lerpf(_cape_side, side, clampf(delta * 3.0, 0, 1))
	var vy := (bob - _last_y) / maxf(delta, 1e-4)
	_last_y = bob
	for i in 4:
		var flutter := sin(_t * (4.5 + i) + i * 1.3) * (0.03 + 0.05 * back) * (i + 1)
		var target := -(0.08 + back * (0.28 + 0.14 * i)) + flutter
		var k := 70.0 - i * 13.0
		var damp := 8.0
		# o passo sacode a capa: subida empurra a ponta para trás
		_cape_vel[i] += ((target - _cape_angle[i]) * k - _cape_vel[i] * damp - vy * 2.0 * (i + 1)) * delta
		_cape_angle[i] += _cape_vel[i] * delta
		model.cape[i].rotation.x = _cape_angle[i] if i == 0 else _cape_angle[i] - _cape_angle[i - 1] * 0.6
		model.cape[i].rotation.z = _cape_side * (0.25 + 0.15 * i)
