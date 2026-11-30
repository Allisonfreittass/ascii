## Chefe 4: O Homem que Voltou (roteiro, Cap. 7, §22; tecnico/combate.md §4).
## Na estrada antiga da costa. A figura usa a armadura antiga de Aren e luta
## com os golpes dele (o combo de três, o golpe pesado, a esquiva), uma
## lembrança imperfeita: os golpes são os mesmos, mas avisam e demoram um
## pouco mais.
## O estilo vem da Telemetry (como o jogador lutou a jornada toda):
##   agressivo — cadeias longas, encurta a distância correndo;
##   recuo     — mantém distância, esquiva para trás quando Aren ataca e
##               contra-ataca no fim da esquiva;
##   paciente  — espera em guarda e pune a recuperação de Aren.
## A dificuldade é a mesma nos três; só o estilo muda.
## Na metade da vida, a figura para (5 s). Se Aren atacar, a luta continua
## (cap7.parado = "atacou"); se esperar, ela abaixa a espada e pergunta "Você
## ainda quer vencer alguma coisa?" (cap7.parado = "esperou"), e avança de novo.
## Não tem reflexo próprio na água (as malhas ficam fora da câmera do reflexo),
## mas tem sombra, passos e mexe as poças.
## Ao cair, abre cap7_fim (a insígnia). Se Aren morre, tudo volta ao começo.
extends Node3D

const Gen := preload("res://world/stream/terrain_gen.gd")

const ARENA_R := 15.0
const STILL_TIME := 5.0
const LINES := [[0.8, "FIGURA", "Você desenhava o caminho. Outros andavam nele."],
	[0.3, "FIGURA", "Quantas vezes você disse que era a última?"]]

var state := "espera"       # espera, surgindo, chegando, conversa, luta, parado, fim
var figura: CharacterBody3D
var player: CharacterBody3D
var estilo := {"agressivo": 0.34, "recuo": 0.33, "paciente": 0.33}
var dominante := "paciente"
## Testes: força um estilo ("" = da Telemetry) e resolve sem abrir a cena.
var force_style := ""
var skip_scene := false
var stats := {"cadeias": 0, "esquivas": 0, "contra": 0, "punicoes": 0, "golpes": 0}

var _rng := RandomNumberGenerator.new()
var _mode := "paciente"
var _mode_t := 0.0
var _decide := 0.0
var _cooldown := 0.0
var _chain := 0
var _counter_t := -1.0
var _punish_t := -1.0
var _still_done := false
var _still_t := 0.0
var _lowered := false
var _said := 0
var _layer_t := 0.0
var _approach_t := 0.0
var _counter_go := -1.0
var _rearm_t := 0.0

func _ready() -> void:
	_rng.randomize()
	Events.story_event.connect(_on_story)
	Events.actor_died.connect(_on_actor_died)

func _flag(k: String, d: Variant = "") -> Variant:
	return NarrativeState.get_flag(k, d)

func _on_story(k: String, v: Variant) -> void:
	if k != "cena":
		return
	if v == "passos" and state == "espera":
		approach.call_deferred()
	elif v == "luta_figura":
		start.call_deferred()
	elif v == "volta_farol":
		_back_to_lighthouse.call_deferred()

# ------------------------------------------------------------------ estilo

## Lê a Telemetry da jornada inteira (todos os capítulos) e monta os pesos.
func compute_style() -> void:
	var t := {"ataques": 0.0, "seg": 0.0, "pac": 0.0, "pac_n": 0.0, "esq": 0.0, "def": 0.0, "recuo": 0.0, "abertura": 0.0}
	for cap in Telemetry.data:
		var c: Dictionary = Telemetry.data[cap]
		t.ataques += c.get("ataques", 0)
		t.seg += c.get("segundos_combate", 0.0)
		t.pac += c.get("paciencia_soma", 0.0)
		t.pac_n += c.get("paciencia_n", 0)
		t.esq += c.get("esquivas", 0)
		t.def += c.get("defesas", 0)
		t.recuo += c.get("recuo", 0.0)
		t.abertura += c.get("ataques_abertura", 0)
	var seg := maxf(t.seg, 1.0)
	var agg: float = t.ataques / seg
	var rec: float = t.recuo / seg
	var pac: float = t.pac / maxf(t.pac_n, 1.0)
	var w_agg := 0.2 + clampf((agg - 0.3) / 0.6, 0.0, 1.0)
	var w_rec := 0.2 + clampf((rec - 0.08) / 0.3, 0.0, 1.0) + 0.4 * clampf(t.esq / (t.def + 1.0) - 1.0, 0.0, 1.0)
	var w_pac := 0.2 + clampf((pac - 0.8) / 1.5, 0.0, 1.0) + 0.4 * clampf(t.abertura / maxf(t.ataques, 1.0) * 2.0, 0.0, 1.0)
	if force_style != "":
		w_agg = 0.1 + (1.0 if force_style == "agressivo" else 0.0)
		w_rec = 0.1 + (1.0 if force_style == "recuo" else 0.0)
		w_pac = 0.1 + (1.0 if force_style == "paciente" else 0.0)
	var s := w_agg + w_rec + w_pac
	estilo = {"agressivo": w_agg / s, "recuo": w_rec / s, "paciente": w_pac / s}
	dominante = "agressivo"
	for k in estilo:
		if estilo[k] > estilo[dominante]:
			dominante = k

func _pick_mode() -> void:
	var r := _rng.randf()
	var acc := 0.0
	for k in estilo:
		acc += estilo[k]
		if r <= acc:
			_mode = k
			break
	_mode_t = _rng.randf_range(2.5, 4.5)

# ------------------------------------------------------------------ chegada e começo

func _look() -> Dictionary:
	return {"material": 20, "cruz": true, "carta": false, "escudo_costas": false, "elmo": "fechado",
		"cores": {"WHITE": Color(0.48, 0.46, 0.41), "MAIL": Color(0.32, 0.32, 0.34), "PLATE": Color(0.3, 0.3, 0.32), "CAPE": Color(0.3, 0.12, 0.1)}}

## Passos na estrada: a figura vem do oeste, andando, até perto de Aren.
func approach() -> void:
	if state != "espera" or str(_flag("cap7.luta", "")) == "fim":
		return
	player = get_tree().get_first_node_in_group("jogador") as CharacterBody3D
	if player == null:
		return
	# na primeira vez vem de longe, pela estrada; depois de cair, já espera perto
	var x := Gen.ANTIGA.x - (5.0 if _flag("cap7.visto", false) else 8.0)   # no campo plano, longe da encosta
	var z := Gen.old_road_z(x)
	# o chão de onde ela vem precisa estar montado (senão cai no vazio)
	state = "surgindo"
	var st := get_parent()
	if st and st.get("loaded") != null:
		for i in 600:
			if st.loaded.has(Gen.chunk_of(x, z)):
				break
			await get_tree().process_frame
	if state != "surgindo":
		return
	state = "chegando"
	_approach_t = 0.0
	figura = get_tree().current_scene._fighter(self, "Figura", Vector3(x, Gen.height(x, z) + 1.2, z), _look(),
		["figura_leve", "figura_pesado", "figura_leve_2", "figura_leve_3"],
		{"vida_max": 300.0, "equilibrio_max": 70.0, "estamina_max": 0.0, "regen_equilibrio": 14.0})
	figura.walk_speed = 2.1
	figura.run_speed = 4.4
	figura.rotation.y = -PI * 0.5
	figura.rig.combatant.invulneravel = true
	figura.rig.combatant.health_changed.connect(_on_health)
	figura.rig.combatant.died.connect(func(_a): resolve())
	var view := get_tree().get_first_node_in_group("ascii_view")
	if view and view.has_method("_make_id_twins"):
		view._make_id_twins(figura, 20)
	_no_reflection()

func start() -> void:
	if state == "luta" or figura == null or not is_instance_valid(figura):
		return
	state = "luta"
	compute_style()
	_pick_mode()
	figura.add_to_group("em_combate")
	figura.rig.combatant.invulneravel = false
	figura.walk_speed = 2.4
	_still_done = false
	_lowered = false
	_said = 0
	_chain = 0
	_cooldown = 0.6
	_counter_t = -1.0
	_punish_t = -1.0
	if not player.attack_started.is_connected(_on_player_attack):
		player.attack_started.connect(_on_player_attack)
	Events.boss_arena_entered.emit("homem_que_voltou")
	Events.boss_bar.emit("O Homem que Voltou", 1.0)

func resolve() -> void:
	if state != "luta" and state != "parado":
		return
	state = "fim"
	NarrativeState.set_flag("cap7.luta", "fim")
	if str(_flag("cap7.parado", "")) == "":
		NarrativeState.set_flag("cap7.parado", "atacou")
	Events.boss_bar.emit("", -1.0)
	Events.boss_resolved.emit("homem_que_voltou", "derrotado")
	if figura and is_instance_valid(figura):
		figura.remove_from_group("em_combate")
		figura.scripted_dir = Vector2.ZERO
	await get_tree().create_timer(1.8).timeout
	if not skip_scene:
		InkBridge.run("cap7_fim")

func _on_actor_died(a: Node) -> void:
	if (state != "luta" and state != "parado") or a == null or not a.is_in_group("jogador"):
		return
	state = "espera"
	_rearm_t = 3.0   # Aren levanta antes de ela voltar
	Events.boss_bar.emit("", -1.0)
	if figura and is_instance_valid(figura):
		figura.queue_free()
	figura = null

## Testes: desfaz a luta (como se Aren tivesse caído).
func reset_for_test() -> void:
	if state == "fim":
		state = "luta"
	_on_actor_died(player)

## Sem reflexo próprio: as malhas do mundo vão para a camada que o reflexo não vê.
func _no_reflection() -> void:
	if figura == null or not is_instance_valid(figura):
		return
	var world_bit := 1 << (AsciiView.LAYER_MUNDO - 1)
	var sem := 1 << (AsciiView.LAYER_SEM_REFLEXO - 1)
	for n in figura.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if gi.layers & world_bit:
			gi.layers = (gi.layers & ~world_bit) | sem

## Depois da cena: Aren volta ao farol (corte para a base do farol, ao entardecer).
func _back_to_lighthouse() -> void:
	if figura and is_instance_valid(figura):
		figura.queue_free()
	figura = null
	var pl := get_tree().get_first_node_in_group("jogador") as Node3D
	var cl := CanvasLayer.new()
	cl.layer = 60
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(fade)
	add_child(cl)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.8)
	await tw.finished
	var sky := get_tree().get_first_node_in_group("tempo")
	if sky:
		sky.hour = 18.5
	if pl:
		var p := Gen.FAROL + Vector2(-6.0, 5.0)
		pl.global_position = Vector3(p.x, Gen.height(p.x, p.y) + 1.2, p.y)
		(pl as CharacterBody3D).velocity = Vector3.ZERO
	await get_tree().create_timer(0.6).timeout
	var tw2 := create_tween()
	tw2.tween_property(fade, "color:a", 0.0, 1.2)
	await tw2.finished
	cl.queue_free()

# ------------------------------------------------------------------ luta

func _on_health(frac: float) -> void:
	if state == "luta" or state == "parado":
		Events.boss_bar.emit("O Homem que Voltou", frac)
	while _said < LINES.size() and frac <= LINES[_said][0]:
		Events.subtitle.emit(LINES[_said][1], LINES[_said][2], 3.0)
		_said += 1
	if state == "luta" and frac <= 0.5 and not _still_done:
		_still_done = true
		_begin_still()

func _begin_still() -> void:
	state = "parado"
	Sound.music_section("pausa", STILL_TIME + 4.0)   # a música também para e espera
	_still_t = 0.0
	_lowered = false
	figura.scripted_dir = Vector2.ZERO
	figura.set_block(false)

func _on_player_attack(_atk: Variant) -> void:
	if figura == null or not is_instance_valid(figura):
		return
	if state == "parado" and not _lowered:
		# Aren atacou enquanto a figura esperava: a luta continua
		NarrativeState.set_flag("cap7.parado", "atacou")
		NarrativeState.record_choice("cap7_parado", {"imposicao": 1}, "Atacou a figura parada.")
		state = "luta"
		_cooldown = 0.0
		return
	if state != "luta":
		return
	var d := figura.global_position.distance_to(player.global_position)
	if _mode == "recuo" and d < 2.8 and not figura.is_busy() and _rng.randf() < 0.75:
		var away := Vector2(figura.global_position.x - player.global_position.x, figura.global_position.z - player.global_position.z).normalized()
		if figura.dodge(away):
			stats.esquivas += 1
			_counter_t = 0.5
	elif _mode == "paciente" and d < 3.2:
		_punish_t = 0.25   # espera o golpe de Aren acabar

func _process(delta: float) -> void:
	_layer_t -= delta
	if _layer_t <= 0.0:
		_layer_t = 0.3
		_no_reflection()   # malhas criadas depois (rastro da espada) também
	player = get_tree().get_first_node_in_group("jogador") as CharacterBody3D
	if player == null:
		return
	# nunca cai por baixo do chão (chunk montado depois, empurrão na encosta)
	if figura and is_instance_valid(figura):
		var gy := Gen.height(figura.global_position.x, figura.global_position.z)
		if figura.global_position.y < gy - 1.0:
			figura.global_position.y = gy + 1.2
			figura.velocity = Vector3.ZERO
	var pp := Vector2(player.global_position.x, player.global_position.z)
	match state:
		"espera":
			# depois de cair (ou de voltar à estrada), a figura volta sozinha
			_rearm_t -= delta
			if _rearm_t <= 0.0 and _flag("cap7.visto", false) and str(_flag("cap7.luta", "")) != "fim" and pp.distance_to(Gen.ANTIGA) < ARENA_R \
					and not InkBridge.active:
				approach()
		"chegando":
			_approach(delta, pp)
		"luta":
			_fight(delta, pp)
		"parado":
			_still(delta)

func _approach(delta: float, pp: Vector2) -> void:
	if figura == null or not is_instance_valid(figura):
		state = "espera"
		return
	_approach_t += delta
	var fp := Vector2(figura.global_position.x, figura.global_position.z)
	var d := fp.distance_to(pp)
	figura.face_target = player
	if d > 4.5 and _approach_t < 16.0:
		figura.scripted_dir = (pp - fp).normalized() * 0.8
		return
	figura.scripted_dir = Vector2.ZERO
	if InkBridge.active:
		return   # espera a leitura da placa acabar
	state = "conversa"
	InkBridge.run("cap7_figura")

func _still(delta: float) -> void:
	_still_t += delta
	figura.scripted_dir = Vector2.ZERO
	figura.face_target = player
	if not _lowered and _still_t >= STILL_TIME:
		_lowered = true
		NarrativeState.set_flag("cap7.parado", "esperou")
		NarrativeState.record_choice("cap7_parado", {"presenca": 2}, "Esperou a figura parada.")
		figura.set_cutscene(true, &"")
		Events.subtitle.emit("FIGURA", "Você ainda quer vencer alguma coisa?", 3.5)
	if _lowered and _still_t >= STILL_TIME + 4.0:
		figura.set_cutscene(false)
		state = "luta"
		_cooldown = 0.3
		_mode = "agressivo"
		_mode_t = 2.5

func _fight(delta: float, pp: Vector2) -> void:
	if figura == null or not is_instance_valid(figura) or figura.is_dead():
		return
	var fp := Vector2(figura.global_position.x, figura.global_position.z)
	var d := fp.distance_to(pp)
	var to := (pp - fp).normalized()
	figura.face_target = player
	_cooldown -= delta
	_mode_t -= delta
	if _mode_t <= 0.0:
		_pick_mode()
	# combo: no fim de um golpe leve, o próximo (só no modo agressivo vai até o fim)
	if figura.estado == figura.Estado.ATACANDO and figura.current and figura.current.combo_next != &"" and figura.atk_phase >= 2.1:
		var want := 2 if _mode == "agressivo" else (1 if _rng.randf() < 0.4 else 0)
		if _chain < want and d < 2.4:
			if figura.attack(figura.current.combo_next):
				_chain += 1
				stats.golpes += 1
				if _chain == 2:
					stats.cadeias += 1
		return
	# contra-ataque no fim da esquiva (modo recuo): volta correndo e golpeia
	if _counter_t >= 0.0:
		_counter_t -= delta
		if _counter_t < 0.0:
			_counter_go = 1.2
		return
	if _counter_go >= 0.0:
		_counter_go -= delta
		if figura.is_busy():
			return
		if d > 2.0:
			figura.scripted_dir = to
		else:
			figura.scripted_dir = Vector2.ZERO
			if figura.attack(&"figura_leve_3" if _rng.randf() < 0.5 else &"figura_pesado"):
				stats.contra += 1
				stats.golpes += 1
				_chain = 0
				_cooldown = _rng.randf_range(0.7, 1.2)
				_counter_go = -1.0
		return
	# punição da recuperação de Aren (modo paciente)
	if _punish_t >= 0.0:
		_punish_t -= delta
		var busy: bool = player.estado == player.Estado.ATACANDO
		if _punish_t < 0.0 and not busy:
			_punish_t = -1.0
		elif _punish_t < 0.0 and busy and player.atk_phase >= 2.0 and not figura.is_busy() and d < 2.6:
			figura.set_block(false)
			figura.scripted_dir = Vector2.ZERO
			if figura.attack(&"figura_pesado"):
				stats.punicoes += 1
				stats.golpes += 1
				_chain = 0
				_cooldown = _rng.randf_range(0.6, 1.0)
			_punish_t = -1.0
		elif _punish_t < 0.0:
			_punish_t = 0.05
		return
	_decide -= delta
	if _decide > 0.0 or figura.is_busy():
		return
	_decide = 0.12
	match _mode:
		"agressivo":
			figura.set_block(false)
			if d > 2.0:
				figura.scripted_dir = to * (1.0 if d > 4.0 else 0.7)
			elif _cooldown <= 0.0:
				figura.scripted_dir = Vector2.ZERO
				if figura.attack(&"figura_leve" if _rng.randf() < 0.7 else &"figura_pesado"):
					_chain = 0
					stats.golpes += 1
					_cooldown = _rng.randf_range(0.35, 0.7)
		"recuo":
			figura.set_block(false)
			var side := Vector2(-to.y, to.x) * (0.4 if int(Time.get_ticks_msec() / 2200) % 2 == 0 else -0.4)
			if d < 2.6:
				figura.scripted_dir = -to * 0.6 + side
			elif d > 4.2:
				figura.scripted_dir = to * 0.6
			else:
				figura.scripted_dir = side
			if _cooldown <= 0.0 and d < 2.0:
				if figura.attack(&"figura_leve"):
					_chain = 0
					stats.golpes += 1
					_cooldown = _rng.randf_range(1.0, 1.6)
		"paciente":
			# em guarda, rodeando devagar a 2,5 m; só ataca se Aren ficar parado
			var side2 := Vector2(-to.y, to.x) * 0.35
			if d > 3.0:
				figura.set_block(false)
				figura.scripted_dir = to * 0.55
			elif d < 2.0:
				figura.scripted_dir = -to * 0.45
			else:
				figura.set_block(true)
				figura.scripted_dir = side2
			if _cooldown <= 0.0 and d < 2.4 and player.estado == player.Estado.LIVRE and _rng.randf() < 0.25:
				figura.set_block(false)
				if figura.attack(&"figura_pesado" if _rng.randf() < 0.5 else &"figura_leve"):
					_chain = 0
					stats.golpes += 1
					_cooldown = _rng.randf_range(1.4, 2.2)
	# fica na estrada antiga
	if fp.distance_to(Gen.ANTIGA) > ARENA_R:
		figura.scripted_dir = (Gen.ANTIGA - fp).normalized() * 0.7
