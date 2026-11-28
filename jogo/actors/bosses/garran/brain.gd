## Garran, o Porta-Estandarte (tecnico/combate.md §5; roteiro §13).
## - Intro: falas do roteiro quando Aren entra na arena (legendas até o Ink do M3).
## - Golpes: corte horizontal (cobre a largura da ponte), investida com escudo
##   (perto da mureta derruba o equilíbrio de Aren), golpe de cima (se errar,
##   1,2 s de punição) e, na fase 2, varredura com o mastro.
## - Estandarte: com 70%, 45% e 20% de vida ele cai num ponto da plataforma.
##   Garran larga o que está fazendo e vai buscá-lo; ao se abaixar fica 2,5 s
##   vulnerável. Se Aren estiver entre ele e o estandarte, ele não para: investe.
##   Na segunda vez, ele arranca o mastro (fase 2). Na terceira, as tiras com os
##   nomes caem e ficam no chão, em caracteres.
## - Fim: com a vida zerada, ajoelha. cap1.garran_fim = "morreu" se o último
##   golpe foi pesado, "sucumbiu" nos outros casos.
extends Node

const MAT_NORMAL := 20
const MAT_ALERTA := 19
const THRESHOLDS := [0.7, 0.45, 0.2]
const NAMES := ["OREN", "BRAM", "TALES", "IVAR", "COSME", "LUCIO", "MATEUS", "DARIO", "EDRIC", "SAUL", "ABEL", "NUNO"]

const INTRO := [
	["GARRAN", "Identifique-se."], ["AREN", "Aren."], ["GARRAN", "Unidade?"], ["AREN", "Não existe mais."],
	["GARRAN", "Repita."], ["AREN", "A cruzada terminou."], ["GARRAN", "Não recebi essa ordem."],
	["AREN", "Não há mais ninguém para recebê-la."], ["GARRAN", "Então atravesse sobre meu corpo."],
]
const RETRY := [["GARRAN", "De novo."]]
const OUTRO := [["GARRAN", "Eles tinham nomes."], ["AREN", "Eu sei."], ["GARRAN", "Não. Você sabia."]]

@export var arena := Rect2(-6, -4.5, 12, 9)
@export var line_time := 2.1

var actor: CharacterBody3D
var player: Node3D
## O mastro da arena (com o filho "Estandarte"), passado pela cena.
var mast: Node3D
var banner: Node3D
var state := "espera"
var phase := 1
var falls := 0
var _pending_fall := false
var _home := Vector3.ZERO
var _decide_t := 0.0
var _cooldown := 0.0
var _rng := RandomNumberGenerator.new()
var _alert := false
var _banner_home: Transform3D
var _mast_home: Transform3D
var _weapon: Node3D
var _charged := false
var _seq_id := 0

func _ready() -> void:
	actor = get_parent()
	_rng.randomize()
	_home = actor.global_position
	if mast:
		banner = mast.get_node("Estandarte")
		_banner_home = banner.transform
		_mast_home = mast.global_transform
	actor.rig.combatant.health_changed.connect(_on_health)
	actor.rig.combatant.died.connect(_on_died)
	actor.hit_received.connect(_on_actor_hit)
	Events.boss_arena_entered.connect(_on_arena)

func _set_alert(on: bool) -> void:
	if on != _alert:
		_alert = on
		actor.model.set_material(MAT_ALERTA if on else MAT_NORMAL)

# ---------- intro e fim (legendas)
func _on_arena(id: String) -> void:
	if id != "garran" or state != "espera":
		return
	player = get_tree().get_first_node_in_group("jogador")
	state = "intro"
	var seq := _seq_id
	actor.set_cutscene(true)
	player.set_cutscene(true)
	actor.face_target = player
	# a conversa só na primeira vez; depois de cair, Aren volta e a luta
	# recomeça com uma linha só (o save guarda a flag)
	var lines: Array = INTRO if not NarrativeState.get_flag("cap1.garran_intro", false) else RETRY
	if lines == INTRO:
		_intro_shots()
	for line in lines:
		if seq != _seq_id:
			return
		Events.subtitle.emit(line[0], line[1], line_time - 0.2)
		await get_tree().create_timer(line_time).timeout
	NarrativeState.set_flag("cap1.garran_intro", true)
	if seq != _seq_id or state != "intro":
		return
	actor.set_cutscene(false)
	player.set_cutscene(false)
	actor.add_to_group("em_combate")
	Events.boss_bar.emit("Garran, o Porta-Estandarte", 1.0)
	state = "luta"

## A entrada em planos (só na primeira vez), junto com as falas: o estandarte
## de baixo, Garran revelado de baixo para cima (câmera baixa, subindo devagar)
## e os dois frente a frente na ponte; depois a câmera volta para a luta.
func _intro_shots() -> void:
	var cs: Node = load("res://world/cinematics/cutscene.gd").new()
	get_tree().current_scene.add_child(cs)
	var g := actor.global_position
	var mid := (g + player.global_position) * 0.5
	await cs.play([
		{"at": (mast.global_position if mast else g) + Vector3(0, 3.0, 0), "size": 6.0, "pitch": 20.0, "dur": 1.6, "hold": 2.2},
		{"at": g + Vector3(0, -0.6, 0), "size": 4.2, "pitch": 14.0, "dur": 1.8, "hold": 0.8},
		{"at": g + Vector3(0, 1.6, 0), "size": 4.8, "pitch": 18.0, "dur": 3.2, "hold": 2.2},
		{"at": mid, "size": 8.5, "pitch": 34.0, "dur": 2.2, "hold": 4.8},
	], false)
	cs.queue_free()

## Golpe final: câmera lenta, clarão, câmera se aproxima entre os dois, faixas
## de cinema; Garran cai de joelhos, o estandarte desce devagar ao lado dele e
## vêm as falas do roteiro. Depois tudo volta ao normal.
func _on_died(_atk: AttackData) -> void:
	state = "fim"
	_set_alert(false)
	actor.remove_from_group("em_combate")
	Events.boss_bar.emit("", -1.0)
	var outcome := "morreu" if actor._last_hit_by_heavy else "sucumbiu"
	NarrativeState.set_flag("cap1.garran_fim", outcome)
	actor.set_cutscene(true, &"morto")
	if player == null:
		player = get_tree().get_first_node_in_group("jogador")
	if player:
		player.set_cutscene(true)
	await get_tree().create_timer(0.09, true, false, true).timeout  # deixa a parada do impacto terminar
	Events.cinematic.emit(true)
	var view := get_tree().get_first_node_in_group("ascii_view")
	var rig := get_tree().get_first_node_in_group("camera_rig")
	var focus := Node3D.new()
	get_tree().current_scene.add_child(focus)
	var old_target: Node3D = rig.target if rig else null
	var old_size: float = rig.size if rig else 8.0
	if player:
		focus.global_position = (player.global_position + actor.global_position) * 0.5
	if rig:
		rig.target = focus
	actor._sparks(actor.global_position + Vector3(0, 0.6, 0), Color(1.0, 0.85, 0.6), 90)
	# o golpe que o derruba leva o braço da espada
	var away := (actor.global_position - player.global_position).normalized() if player else Vector3.ZERO
	actor.sever("braco", away * 3.0)
	Engine.time_scale = 0.2
	var tw := create_tween().set_ignore_time_scale(true)
	if rig:
		tw.tween_property(rig, "size", 4.5, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if view:
		view.set_flash(0.9)
		create_tween().set_ignore_time_scale(true).tween_method(func(v): view.set_flash(v), 0.9, 0.0, 0.7)
	await get_tree().create_timer(1.3, true, false, true).timeout
	Engine.time_scale = 1.0
	# o estandarte desce devagar ao lado dele
	if banner:
		var gx := banner.global_transform
		banner.get_parent().remove_child(banner)
		get_tree().current_scene.add_child(banner)
		banner.global_transform = gx
		var to := actor.global_position + actor.global_transform.basis.x * 0.9
		to.y = 0.33
		var bt := create_tween()
		bt.tween_property(banner, "global_position", to, 1.6).set_trans(Tween.TRANS_SINE)
		bt.parallel().tween_property(banner, "rotation", Vector3(-PI / 2, 0.4, 0), 1.6)
	for line in OUTRO:
		Events.subtitle.emit(line[0], line[1], line_time - 0.2)
		await get_tree().create_timer(line_time).timeout
	if outcome == "morreu" and player:
		await _execution(view)
	else:
		# sucumbe aos ferimentos: tomba
		actor.fall_down()
		await get_tree().create_timer(1.6).timeout
	if rig:
		var back := create_tween()
		back.tween_property(rig, "size", old_size, 1.2).set_trans(Tween.TRANS_SINE)
		rig.target = old_target
	Events.cinematic.emit(false)
	focus.queue_free()
	if player:
		player.set_cutscene(false)
	# escolha posterior (roteiro §13): o destino do estandarte muda a ponte
	if InkBridge.run("cap1_estandarte"):
		await Events.dialogue_ended
	Events.boss_resolved.emit("garran", outcome)

## Execução (último golpe foi pesado: "morreu"): Aren se aproxima, ergue a
## espada e decepa a cabeça em câmera lenta; o corpo tomba.
func _execution(view: Node) -> void:
	var to: Vector3 = player.global_position - actor.global_position
	to.y = 0.0
	var spot := actor.global_position + to.normalized() * 1.35
	spot.y = player.global_position.y
	player.set_cutscene(false)
	var mv := create_tween()
	mv.tween_property(player, "global_position", spot, 0.7).set_trans(Tween.TRANS_SINE)
	await mv.finished
	var look := actor.global_position - player.global_position
	player.rotation.y = atan2(-look.x, -look.z)
	player.face_target = actor
	player.attack(&"aren_pesado")
	var atk: AttackData = player.rig.attacks[&"aren_pesado"]
	await get_tree().create_timer(atk.antecipacao + atk.ativa * 0.5).timeout
	Engine.time_scale = 0.15
	if view:
		view.set_flash(1.0)
		create_tween().set_ignore_time_scale(true).tween_method(func(v): view.set_flash(v), 1.0, 0.0, 0.6)
	actor.sever("cabeca", -look.normalized() * 2.2)
	actor._sparks(actor.global_position + Vector3(0, 0.9, 0), Color(1.0, 0.8, 0.6), 60)
	await get_tree().create_timer(1.1, true, false, true).timeout
	Engine.time_scale = 1.0
	player.face_target = null
	actor.fall_down()
	await get_tree().create_timer(1.8).timeout
	player.set_cutscene(true)

## Morte do jogador ou descanso: tudo volta ao começo (se ainda não acabou).
func reset() -> void:
	if state == "fim":
		return
	_seq_id += 1
	state = "espera"
	phase = 1
	falls = 0
	_pending_fall = false
	actor.remove_from_group("em_combate")
	actor.face_target = null
	actor.scripted_dir = Vector2.ZERO
	actor.revive(_home)
	actor.rotation.y = 0.0
	actor.rotation.y = PI  # de frente para quem chega do sul
	Events.boss_bar.emit("", -1.0)
	_restore_mast()
	get_tree().call_group("nomes_no_chao", "queue_free")
	# a região só avisa na primeira entrada: deixa a arena avisar de novo
	var region := get_tree().root.find_child("Regiao_arena", true, false)
	if region:
		region.set("_visited", false)

# ---------- luta
func _on_health(frac: float) -> void:
	if state == "fim" or falls >= THRESHOLDS.size():
		return
	if frac <= THRESHOLDS[falls] and not _pending_fall and state == "luta":
		_pending_fall = true

func _on_actor_hit(result: String, _atk: AttackData) -> void:
	Events.boss_bar.emit("Garran, o Porta-Estandarte", actor.rig.combatant.vida / actor.rig.combatant.vida_max)

func _physics_process(delta: float) -> void:
	if state == "espera" or state == "intro" or state == "fim" or actor.is_dead():
		if state != "intro":
			_set_alert(false)
		return
	player = get_tree().get_first_node_in_group("jogador")
	if player == null or player.is_dead():
		return
	_set_alert(actor.estado == actor.Estado.ATACANDO and actor.atk_phase < 1.0)
	_cooldown -= delta
	match state:
		"luta":
			actor.face_target = player
			if _pending_fall and not actor.is_busy():
				_pending_fall = false
				_drop_banner()
				return
			_decide_t -= delta
			if _decide_t <= 0.0 and not actor.is_busy():
				_decide_t = 0.15
				_fight()
		"buscar":
			_go_for_banner()
		"abaixado":
			if not actor.is_busy():
				_pick_banner()
		"arrancar":
			_go_rip_mast()
	_keep_in_arena()

func _fight() -> void:
	var to: Vector3 = player.global_position - actor.global_position
	to.y = 0.0
	var d := to.length()
	var fwd := Vector2(to.x, to.z).normalized()
	if _cooldown <= 0.0:
		var id := _pick_attack(d)
		if id != &"":
			actor.scripted_dir = Vector2.ZERO
			if actor.attack(id):
				_cooldown = _rng.randf_range(0.5, 1.3)
				return
	# controla o espaço: avança devagar até a distância de golpe
	if d > 2.6:
		actor.scripted_dir = fwd * 0.75
	elif d < 1.4:
		actor.scripted_dir = -fwd * 0.5
	else:
		actor.scripted_dir = Vector2.ZERO

func _pick_attack(d: float) -> StringName:
	if d > 4.8:
		return &"garran_investida" if _rng.randf() < 0.6 else &""
	if d > 3.0:
		return &"garran_investida" if _rng.randf() < 0.35 else &""
	var w := {&"garran_corte": 0.4, &"garran_golpe_cima": 0.35, &"garran_investida": 0.15}
	if phase == 2:
		w[&"garran_varredura"] = 0.4 if d < 3.2 else 0.1
	var total := 0.0
	for k in w:
		total += w[k]
	var r := _rng.randf() * total
	for k in w:
		r -= w[k]
		if r <= 0.0:
			return k
	return &"garran_corte"

func _keep_in_arena() -> void:
	var p := actor.global_position
	var margin := 1.0
	var c := Vector2(clampf(p.x, arena.position.x + margin, arena.end.x - margin), clampf(p.z, arena.position.y + margin, arena.end.y - margin))
	if c != Vector2(p.x, p.z):
		var back := (c - Vector2(p.x, p.z)).normalized()
		actor.scripted_dir = back

# ---------- estandarte
func _drop_banner() -> void:
	if banner == null:
		return
	var target := Vector3.ZERO
	for i in 12:
		var x := _rng.randf_range(arena.position.x + 1.5, arena.end.x - 1.5)
		var z := _rng.randf_range(arena.position.y + 1.5, arena.end.y - 1.5)
		target = Vector3(x, 0.32, z)
		if target.distance_to(actor.global_position) > 3.0 and absf(x) + absf(z) > 1.5:
			break
	var gx := banner.global_transform
	banner.get_parent().remove_child(banner)
	get_tree().current_scene.add_child(banner)
	banner.global_transform = gx
	var tw := create_tween()
	tw.tween_property(banner, "global_position", target, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(banner, "rotation", Vector3(-PI / 2, _rng.randf() * TAU, 0), 0.6)
	if falls == 2:
		# terceira queda: as tiras com os nomes se soltam
		tw.tween_callback(func():
			var picked := PackedStringArray()
			var pool := NAMES.duplicate()
			pool.shuffle()
			for i in 7:
				picked.append(pool[i])
			Events.names_revealed.emit(target, picked))
	state = "buscar"

func _go_for_banner() -> void:
	var to_b := banner.global_position - actor.global_position
	to_b.y = 0.0
	# Aren entre Garran e o estandarte: não para, investe
	var to_p: Vector3 = player.global_position - actor.global_position
	to_p.y = 0.0
	var along := to_p.dot(to_b.normalized())
	var off := (to_p - to_b.normalized() * along).length()
	if along > 0.5 and along < to_b.length() and off < 1.3 and not actor.is_busy():
		actor.face_target = player
		if actor.attack(&"garran_investida"):
			return
	if actor.is_busy():
		return
	if to_b.length() < 1.1:
		actor.scripted_dir = Vector2.ZERO
		actor.face_target = banner
		actor.vulnerable_crouch(2.5)
		state = "abaixado"
		return
	actor.face_target = null
	actor.scripted_dir = Vector2(to_b.x, to_b.z).normalized()

func _pick_banner() -> void:
	falls += 1
	if falls == 2 and phase == 1:
		_reattach_banner_to_mast()
		state = "arrancar"
		return
	if phase == 2 and _weapon:
		_attach_banner_to_weapon()
	else:
		_reattach_banner_to_mast()
	state = "luta"

func _reattach_banner_to_mast() -> void:
	banner.get_parent().remove_child(banner)
	mast.add_child(banner)
	banner.transform = _banner_home

# ---------- fase 2: arranca o mastro
func _go_rip_mast() -> void:
	var to := mast.global_position - actor.global_position
	to.y = 0.0
	if to.length() > 1.3:
		actor.face_target = null
		actor.scripted_dir = Vector2(to.x, to.z).normalized()
		return
	actor.scripted_dir = Vector2.ZERO
	state = "arrancando"
	actor.set_cutscene(true, &"abaixado")
	await get_tree().create_timer(1.4).timeout
	if state != "arrancando":
		return
	# o mastro sai da ponte e vai para a mão direita dele
	var col := mast.get_node_or_null("Colisao")
	if col:
		col.process_mode = Node.PROCESS_MODE_DISABLED
		(col.get_child(0) as CollisionShape3D).disabled = true
	mast.visible = false
	_weapon = Node3D.new()
	actor.model.sword.add_child(_weapon)
	_weapon.position = Vector3(0, -1.2, 0)
	var pole := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.18, 3.6, 0.18)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.35, 0.27, 0.2)
	bm.material = m
	pole.mesh = bm
	pole.set_meta("ascii_material", MAT_NORMAL)
	_weapon.add_child(pole)
	_twin(pole)
	for c in actor.model.sword.get_children():
		if c is MeshInstance3D:
			c.visible = false
	_attach_banner_to_weapon()
	phase = 2
	actor.set_cutscene(false)
	Events.subtitle.emit("", "Garran arranca o mastro da ponte.", 2.0)
	state = "luta"

func _attach_banner_to_weapon() -> void:
	banner.get_parent().remove_child(banner)
	_weapon.add_child(banner)
	banner.position = Vector3(0.6, -1.4, 0)
	banner.rotation = Vector3.ZERO

## Gêmeos de ID para a malha nova (o filtro precisa saber o material dela).
func _twin(mi: MeshInstance3D) -> void:
	var view := get_tree().get_first_node_in_group("ascii_view")
	if view:
		view._make_id_twins(mi, MAT_NORMAL)
	actor.model.meshes.append(mi)

func _restore_mast() -> void:
	if mast == null:
		return
	if _weapon:
		_weapon.queue_free()
		_weapon = null
		for c in actor.model.sword.get_children():
			if c is MeshInstance3D:
				c.visible = true
	if banner.get_parent() != mast:
		banner.get_parent().remove_child(banner)
		mast.add_child(banner)
	banner.transform = _banner_home
	mast.visible = true
	var col := mast.get_node_or_null("Colisao")
	if col:
		col.process_mode = Node.PROCESS_MODE_INHERIT
		(col.get_child(0) as CollisionShape3D).disabled = false
