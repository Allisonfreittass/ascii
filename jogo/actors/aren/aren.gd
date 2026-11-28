## Aren (provisório): andar em 3/4 relativo à câmera, com animação procedural.
## O modelo (aren_model.gd) é um esqueleto de pivôs; aqui eles são girados por
## código a partir de tabelas de poses-chave de marcha (caminhada e corrida),
## interpoladas por Catmull-Rom periódico e misturadas pela velocidade.
## A animação é só visual: colisão e movimento usam a cápsula (arquitetura §1).
extends CharacterBody3D

const ArenModel := preload("res://actors/aren/aren_model.gd")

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
var _pitch := 0.0          # mola do tronco (inclinação para frente/trás)
var _pitch_v := 0.0
## Captura automática: ignora o teclado real (a janela de teste rouba o foco e
## o que se digita em outro app chegaria ao jogo) e usa só a entrada simulada.
var scripted := false
var scripted_dir := Vector2.ZERO
var scripted_run := false

func _ready() -> void:
	floor_snap_length = step_height + 0.05
	model.build(self)
	_wind = get_tree().get_first_node_in_group("vento")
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
	var input := scripted_dir if scripted else Input.get_vector("mover_esquerda", "mover_direita", "mover_cima", "mover_baixo")
	var dir := Vector3(input.x, 0, input.y)
	if camera_rig:
		dir = dir.rotated(Vector3.UP, camera_rig.global_rotation.y)
	var running := scripted_run if scripted else Input.is_key_pressed(KEY_SHIFT)
	var target_speed := run_speed if running else walk_speed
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
			var goal := target_speed * (1.0 - turn_cost)
			var acc := accel_run if goal > walk_speed else accel_walk
			_speed = move_toward(_speed, goal, (acc if goal > _speed else brake_decel * 0.7) * delta)
			brake = goal < _speed - 1.0
	else:
		_speed = move_toward(_speed, 0.0, brake_decel * delta)
		brake = prev_speed > walk_speed * 0.8
	velocity.x = _heading.x * _speed
	velocity.z = _heading.y * _speed
	# corpo: olha para o movimento (ou para a entrada, parado)
	var face := _heading if _speed > 0.3 or dir.length() < 0.01 else Vector2(dir.x, dir.z).normalized()
	if _speed > 0.05 or dir.length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(-face.x, -face.y), clampf(delta * turn_speed, 0, 1))
	var a := (_speed - prev_speed) / maxf(delta, 1e-4)
	_accel_fwd = lerpf(_accel_fwd, a, clampf(delta * 10.0, 0, 1))
	if brake and _braking < 0.05:
		# finca o pé que estava mais à frente no ciclo
		_brake_lead = 0 if _cycle(RUN_HIP, _phase) >= _cycle(RUN_HIP, _phase + 0.5) else 1
	_braking = move_toward(_braking, 1.0 if brake and _speed > 0.6 else 0.0, delta * (7.0 if brake else 4.0))
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	var wanted := Vector3(velocity.x, 0, velocity.z)
	move_and_slide()
	_try_step(wanted, delta)
	# se bateu em algo, a velocidade real manda
	_speed = minf(_speed, Vector2(velocity.x, velocity.z).length() + 0.01)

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
static func _reach(hip: float, knee: float) -> float:
	return ArenModel.THIGH * cos(deg_to_rad(hip)) + ArenModel.SHIN * cos(deg_to_rad(hip - knee))

func _animate(delta: float) -> void:
	_t = fmod(_t + delta, 3600.0)
	var spd := Vector2(velocity.x, velocity.z).length()
	_move = move_toward(_move, 1.0 if spd > 0.3 else 0.0, delta * 4.0)
	_run = move_toward(_run, smoothstep(walk_speed * 1.15, run_speed * 0.9, spd), delta * 3.0)
	var cycle_m := lerpf(walk_cycle_m, run_cycle_m, _run)
	# freando, o passo quase para: o pé fica fincado
	_phase = fposmod(_phase + spd / cycle_m * delta * (1.0 - 0.85 * _braking), 1.0)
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

	# sombra falsa: segue o peso (balanço lateral) e encolhe quando ele sobe
	var gp := global_position
	var lateral := global_transform.basis.x * model.root.position.x
	model.shadow.global_position = Vector3(gp.x + lateral.x, gp.y - 0.885, gp.z + lateral.z + 0.12)
	model.shadow.scale = Vector3.ONE * (1.0 - clampf(bob + 0.02, 0.0, 0.1) * 2.0)

	_animate_cape(delta, spd, bob)

## Capa: cada junta é uma mola que segue um ângulo-alvo. O alvo vem da
## velocidade (a capa vai para trás), do vento nas costas e do sobe-e-desce do
## passo; as juntas de baixo amplificam e atrasam, o que dá a ondulação.
func _animate_cape(delta: float, spd: float, bob: float) -> void:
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
