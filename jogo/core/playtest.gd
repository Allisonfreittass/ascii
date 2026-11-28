## Registro de sessão para o teste da fatia (M8, autoload "Playtest").
## Grava, só no computador de quem joga, o que ajuda a responder as perguntas
## de producao/fatia-vertical.md §5. Não muda nada no jogo.
##   1. mapa antigo × atual: aberturas do mapa, tempo com ele aberto;
##   2. janela de Garran: janelas abertas, quantas foram punidas, mortes;
##   3. luz na torre: segundos com a luz na tela, perto dela, se virou conhecida;
##   4. capela: o que foi escrito no livro e quando;
##   5. cansaço: duração da sessão, pausas (janela sem foco).
## Arquivo: user://teste/sessao_<data>.json (ver producao/teste-m8.md).
## F6: o observador marca um momento (aparece na linha do tempo).
extends Node

const DIR := "user://teste"
const SAVE_EVERY := 20.0

var enabled := true
var path := ""
var data := {}
var _t := 0.0
var _save_t := 0.0
var _garran: Node = null
var _garran_state := ""
var _window_hit := false
var _fight_t := 0.0
var _map_open := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	# capturas e testes automáticos não viram sessão de teste
	for a in args:
		if a.begins_with("--shot=") or a == "--test" or a.ends_with("-test"):
			enabled = false
	if "--playtest-test" in args:
		enabled = true
	if not enabled:
		return
	_begin()
	Events.place_discovered.connect(func(id, t): _log("lugar", {"id": id, "nome": t}))
	Events.choice_made.connect(func(id, p): _log("escolha", {"id": id, "pesos": p}))
	Events.dialogue_started.connect(func(k): _log("conversa", {"knot": k}))
	Events.flag_changed.connect(_on_flag)
	Events.actor_died.connect(_on_died)
	Events.boss_arena_entered.connect(func(id): _log("arena", {"chefe": id}))
	Events.boss_resolved.connect(func(id, o):
		_log("chefe_resolvido", {"chefe": id, "resultado": o})
		if id == "garran":
			data.garran.resultado = o)
	Events.light_owner_known.connect(func(id):
		_log("luz_conhecida", {"id": id})
		data.luz.conhecida.append(id))
	Events.game_saved.connect(func(r): _log("save", {"motivo": r}))

func _begin() -> void:
	var stamp := Time.get_datetime_string_from_system().replace(":", "").replace("-", "").replace("T", "_")
	DirAccess.make_dir_recursive_absolute(DIR)
	if path == "":
		path = "%s/sessao_%s.json" % [DIR, stamp]
	data = {
		"versao": 1,
		"inicio": Time.get_datetime_string_from_system(),
		"duracao_s": 0.0,
		"pausas_sem_foco": 0,
		"mapa": {"aberturas": 0, "segundos": 0.0, "primeira_s": -1.0},
		"garran": {"janelas": 0, "janelas_punidas": 0, "golpes_na_janela": 0, "golpes": 0, "mortes": 0, "segundos_luta": 0.0, "resultado": ""},
		"luz": {"segundos_na_tela": 0.0, "segundos_perto": 0.0, "conhecida": []},
		"capela": {"registro": "", "t": -1.0},
		"mortes": 0,
		"linha_do_tempo": [],
	}

func _log(kind: String, info := {}) -> void:
	if not enabled or data.is_empty():
		return
	var tl: Array = data.linha_do_tempo
	if tl.size() < 800:
		tl.append({"t": snappedf(_t, 0.1), "tipo": kind, "info": info})

func _on_flag(key: String, value: Variant) -> void:
	if key.begins_with("cap1.") or key.begins_with("prologo.") or key.begins_with("jogo."):
		_log("flag", {"chave": key, "valor": value})
	if key == "cap1.oren_registro":
		data.capela.registro = str(value)
		data.capela.t = snappedf(_t, 0.1)

func _on_died(actor: Node) -> void:
	if actor and actor.is_in_group("jogador"):
		data.mortes += 1
		var where := "garran" if _fight_t > 0.0 and _garran and is_instance_valid(_garran) and _garran.is_inside_tree() else "outro"
		if where == "garran":
			data.garran.mortes += 1
		_log("morte", {"onde": where})

func _notification(what: int) -> void:
	if not enabled or data.is_empty():
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		data.pausas_sem_foco += 1
		_log("sem_foco")
	elif what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		save()

func _unhandled_input(event: InputEvent) -> void:
	if enabled and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F6:
		_log("marca_observador")
		Events.game_saved.emit("marca do teste")   # aviso discreto na HUD

func _process(delta: float) -> void:
	if not enabled:
		return
	_t += delta
	data.duracao_s = snappedf(_t, 0.1)
	_track_map(delta)
	_track_garran(delta)
	_track_light(delta)
	_save_t += delta
	if _save_t >= SAVE_EVERY:
		_save_t = 0.0
		save()

func _track_map(delta: float) -> void:
	var mv := get_tree().get_first_node_in_group("mapa_view")
	var open: bool = mv != null and mv.is_open()
	if open and not _map_open:
		data.mapa.aberturas += 1
		if data.mapa.primeira_s < 0.0:
			data.mapa.primeira_s = snappedf(_t, 0.1)
		_log("mapa_aberto")
	elif _map_open and not open:
		_log("mapa_fechado")
	_map_open = open
	if open:
		data.mapa.segundos += delta

func _track_garran(delta: float) -> void:
	if _garran == null or not is_instance_valid(_garran):
		_garran = null
		var sc := get_tree().current_scene
		var g := sc.find_child("Garran", true, false) if sc else null
		if g and g.has_signal("hit_received"):
			_garran = g
			g.hit_received.connect(_on_garran_hit)
		return
	var brain := _garran.get_node_or_null("Cerebro")
	if brain == null:
		return
	var st: String = brain.get("state")
	if Telemetry.in_combat and _garran.get("rig") and _garran.rig.combatant.vida > 0.0:
		_fight_t += delta
		data.garran.segundos_luta += delta
	if st == "abaixado" and _garran_state != "abaixado":
		data.garran.janelas += 1
		_window_hit = false
		_log("garran_janela")
	elif _garran_state == "abaixado" and st != "abaixado":
		if _window_hit:
			data.garran.janelas_punidas += 1
		_log("garran_janela_fim", {"punida": _window_hit})
	_garran_state = st

func _on_garran_hit(result: String, _atk) -> void:
	if result != "acertou" and result != "desequilibrou":
		return
	data.garran.golpes += 1
	if _garran_state == "abaixado":
		data.garran.golpes_na_janela += 1
		_window_hit = true

func _track_light(delta: float) -> void:
	var view := get_tree().get_first_node_in_group("ascii_view")
	var pl := get_tree().get_first_node_in_group("jogador") as Node3D
	if view == null or view.get("cam") == null:
		return
	for l in get_tree().get_nodes_in_group("luz_habitada"):
		if l.get("known") == true or not (l is Node3D):
			continue
		var p: Vector3 = (l as Node3D).global_position
		if view.cam.is_position_in_frustum(p):
			data.luz.segundos_na_tela += delta
		if pl and pl.global_position.distance_to(p) < 10.0:
			data.luz.segundos_perto += delta

func save() -> void:
	if not enabled or path == "" or data.is_empty():
		return
	var out := data.duplicate(true)
	out.mapa.segundos = snappedf(out.mapa.segundos, 0.1)
	out.garran.segundos_luta = snappedf(out.garran.segundos_luta, 0.1)
	out.luz.segundos_na_tela = snappedf(out.luz.segundos_na_tela, 0.1)
	out.luz.segundos_perto = snappedf(out.luz.segundos_perto, 0.1)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(out, "\t"))
