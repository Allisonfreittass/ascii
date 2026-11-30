## Som do jogo (autoload "Sound", M8). Gera tudo com Synth numa thread ao
## abrir o jogo e mistura, a cada quadro, as camadas de ambiente pelo lugar
## onde Aren está: vento (pela força do vento ali), água (pelas fontes que a
## cena registra), chuva e trovão (pelo clima), grilos à noite, pássaros de dia.
## Os efeitos (passos, aço, golpes) são tocados em posição, atenuados pela
## distância até Aren. O "silêncio" (antes do título) abaixa o mundo inteiro.
##
## Barramentos: Master (volume da configuração) ← Mundo (silêncio) ← Ambiente
## (abaixa nos diálogos) e Efeitos.
extends Node

signal baked

const Synth := preload("res://audio/synth.gd")

const LOOPS := {"vento": -12.0, "rio": -9.0, "cachoeira": -4.0, "chuva": -7.0, "mar": -7.0, "grilos": -23.0,
	"fogo": -9.0, "folhas": -15.0, "sapos": -19.0}
## Música (roteiro §41: econômica; para a cruzada, vozes distantes e percussão).
## Medieval: bordões de sanfona em quintas e oitavas (sem terças, como o
## organum), alaúde no modo dórico de lá, cantochão em quintas paralelas e um
## tambor de moldura distante. Bordões em afinação justa sobre f0 = 11/3 Hz.
const DRONE_F0 := 11.0 / 3.0
const CHORDS := {"la": [15, 30, 45], "re": [20, 40, 60], "do": [18, 36, 54]}
const CHORD_ORDER := ["la", "re", "la", "do"]
const CHORD_SECONDS := 20.0
## Dórico de lá (justa): lá, si, dó, ré, mi, fá#, sol, lá.
const PLUCKS := [220.0, 247.5, 264.0, 293.33, 330.0, 371.25, 396.0, 440.0]
const LOWS := [110.0, 146.67, 110.0, 132.0]
## Frases de cantochão (graus do dórico, voz grave; a quinta vai junto).
const CHANTS := [[110.0, 123.75, 132.0, 123.75, 110.0], [146.67, 132.0, 146.67, 165.0, 146.67], [110.0, 132.0, 146.67, 132.0, 123.75, 110.0]]
const MUSIC_DB := -24.0

## Trilhas gravadas (feitas pelo usuário, em audio/). Se existirem, substituem a
## música sintetizada: a ambientação toca em laço; ao entrar na arena de um
## chefe, a faixa dele entra com transição e volta à ambientação quando o chefe
## é resolvido ou Aren morre. ids = os de Events.boss_arena_entered.
const TRACKS := {
	"ambiente": "res://audio/ambinteacao.mp3",
	"garran": "res://audio/boss1.mp3",            # Chefe 1, o Porta-Estandarte
	"seris": "res://audio/boss2.mp3",             # Chefe 2, a Viúva do Cerco
	"santo": "res://audio/boss3.mp3",             # Chefe 3, o Santo da Retirada
	"homem_que_voltou": "res://audio/boss4.mp3",  # Chefe 4, o Homem que Voltou
}
## Seções de cada trilha gravada, em segundos (medidas pela intensidade de
## cada MP3: tecnico/audio, `audio/README` no fim deste arquivo). A trilha toca
## em laço dentro da seção atual e troca de seção com transição:
##   abertura — o começo calmo (a conversa antes da luta, a chegada na arena);
##   meio     — a luta começou;
##   climax   — o chefe passou da metade da vida (a parte mais forte);
##   pausa    — um vale calmo da faixa (a figura parada; Seris pede distância);
##   calmo / tenso — a ambientação explorando / com inimigos comuns em combate.
const SECTIONS := {
	"ambiente": {"calmo": Vector2(0, 120), "alerta": Vector2(198, 224), "tenso": Vector2(166, 202)},
	"garran": {"abertura": Vector2(0, 28), "meio": Vector2(30, 136), "climax": Vector2(138, 196), "pausa": Vector2(6, 28)},
	"seris": {"abertura": Vector2(0, 16), "meio": Vector2(16, 118), "climax": Vector2(120, 182), "pausa": Vector2(186, 200)},
	"santo": {"abertura": Vector2(0, 24), "meio": Vector2(26, 118), "climax": Vector2(120, 192), "pausa": Vector2(96, 106)},
	"homem_que_voltou": {"abertura": Vector2(0, 20), "meio": Vector2(22, 112), "climax": Vector2(114, 164), "pausa": Vector2(90, 100)},
}
const TRACK_DB := {"ambiente": -13.0, "chefe": -7.0}
const TRACK_FADE := 3.0

## Volume base de cada efeito, em dB.
const FX_DB := {"passo": -13.0, "armadura": -21.0, "aco": -4.0, "aco_perfeito": -3.0, "carne": -5.0,
	"corte": -11.0, "corte_pesado": -9.0, "aviso": -5.0, "sacar": -15.0, "guardar": -15.0,
	"queda": -6.0, "poca": -8.0, "passo_lama": -12.0, "coruja": -16.0, "corvo": -19.0, "trovao": -3.0, "trovao_longe": -6.0, "passaro": -20.0,
	"onda": -5.0, "onda_pedra": -6.0}
const SURFACES := ["grama", "terra", "pedra", "madeira", "agua"]
const POOL := 24
const REF_DIST := 2.0
const MAX_DIST := 34.0

var ready_ok := false
var bake_ms := 0
var bank := {}          # nome -> Array[AudioStreamWAV]
var _loops := {}        # nome -> AudioStreamPlayer
var _target := {}       # nome -> dB alvo
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _sources: Array = []   # [owner, kind, Rect2 | Vector3, raio]
var _rng := RandomNumberGenerator.new()
var _bird_t := 6.0
var _dialogue := false
var _silenced := false
var _mundo_db := 0.0
var _tween: Tween
## Silêncio pedido antes do bake terminar: o mundo começa calado.
var start_silent := false
## Quantas vezes cada efeito tocou (testes).
var counts := {}
var _pads: Array[AudioStreamPlayer] = []
var _tracks := {}                         # id -> AudioStream (carregadas)
var _tplayers: Array[AudioStreamPlayer] = []
var _tcur := 0
var track_now := ""                       # faixa tocando (testes)
var boss := ""                            # chefe cuja faixa deve tocar
var section := ""                         # seção tocando (SECTIONS)
var _want_section := ""
var _pause_t := 0.0                       # pausa com volta automática
var _after_pause := ""
var _abertura_t := 0.0
var _sec_offset := 0.0   # onde a seção começa no arquivo tocando (0 nos arquivos de seção)
var _track_db := -80.0
## Silêncio de música (o reencontro com Mara: "o silêncio precisa existir
## antes da primeira nota"). Os sons do mundo continuam.
var music_hold := false
var _pad_cur := 0
var _chord_i := 0
var _chord_t := 0.0
var _pluck_t := 4.0
var _low_t := 9.0
var _owl_t := 25.0
var _crow_t := 30.0
var _music_db := -80.0
var _chant_t := 20.0
var _drum_t := 30.0
var _task := -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_bus("Mundo", "Master")
	_bus("Ambiente", "Mundo")
	_bus("Efeitos", "Mundo")
	_bus("Musica", "Mundo")
	apply_volume()
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = &"Efeitos"
		add_child(p)
		_pool.append(p)
	Events.dialogue_started.connect(func(_k): _dialogue = true)
	Events.dialogue_ended.connect(func(_k): _dialogue = false)
	Events.telegraph.connect(func(src, at, _d): play("aviso", at))
	_load_tracks()
	Events.boss_arena_entered.connect(func(id): if _tracks.has(id): set_boss(id))
	Events.boss_resolved.connect(func(id, _o): if id == boss: set_boss(""))
	# a vida do chefe escolhe a seção: luta começou → meio; metade → clímax
	Events.boss_bar.connect(func(_n, frac):
		if boss == "" or frac < 0.0:
			return
		if frac <= 0.5:
			music_section("climax")
		elif frac >= 0.999 and _want_section == "abertura" and _abertura_t < 14.0 - 6.0:
			music_section("meio"))
	Events.actor_died.connect(func(a): if a and a.is_in_group("jogador"): set_boss(""))
	# sem tela (ferramentas e testes headless) não há o que tocar
	if DisplayServer.get_name() != "headless":
		_task = WorkerThreadPool.add_task(_bake)

func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1

func _bus(nm: String, send: String) -> void:
	if AudioServer.get_bus_index(nm) >= 0:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, nm)
	AudioServer.set_bus_send(i, send)

## Volume geral e da música (configuração, 0..1).
func apply_volume() -> void:
	var v: float = float(Profile.config.get("volume", 0.8))
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(0, v <= 0.001)
	var mi := AudioServer.get_bus_index("Musica")
	if mi >= 0:
		var mv: float = float(Profile.config.get("musica", 0.7))
		AudioServer.set_bus_volume_db(mi, linear_to_db(maxf(mv, 0.0001)))
		AudioServer.set_bus_mute(mi, mv <= 0.001)

# ------------------------------------------------------------------ síntese

func _bake() -> void:
	var t0 := Time.get_ticks_msec()
	var b := {}
	b["vento"] = [Synth.to_wav(Synth.wind(10.0, 11), true)]
	b["rio"] = [Synth.to_wav(Synth.river(6.0, 12), true)]
	b["cachoeira"] = [Synth.to_wav(Synth.waterfall(5.0, 13), true)]
	b["chuva"] = [Synth.to_wav(Synth.rain(5.0, 14), true)]
	b["mar"] = [Synth.to_wav(Synth.sea(14.0, 15), true)]
	b["grilos"] = [Synth.to_wav(Synth.crickets(3.0, 16), true)]
	for s in SURFACES:
		var v := []
		for k in 4:
			v.append(Synth.to_wav(Synth.step(s, 100 + k * 7 + s.length())))
		b["passo_" + s] = v
	b["poca"] = _variants(func(k): return Synth.puddle(500 + k), 4)
	b["passo_lama"] = _variants(func(k): return Synth.mud(510 + k), 4)
	b["armadura"] = _variants(func(k): return Synth.armor(200 + k), 4)
	b["aco"] = _variants(func(k): return Synth.clang(false, 300 + k), 3)
	b["aco_perfeito"] = _variants(func(k): return Synth.clang(true, 310 + k), 2)
	b["carne"] = _variants(func(k): return Synth.flesh(320 + k), 3)
	b["corte"] = _variants(func(k): return Synth.swoosh(false, 330 + k), 3)
	b["corte_pesado"] = _variants(func(k): return Synth.swoosh(true, 340 + k), 2)
	b["aviso"] = _variants(func(k): return Synth.telegraph(350 + k), 1)
	b["sacar"] = _variants(func(k): return Synth.draw_blade(false, 360 + k), 1)
	b["guardar"] = _variants(func(k): return Synth.draw_blade(true, 370 + k), 1)
	b["queda"] = _variants(func(k): return Synth.body_fall(380 + k), 2)
	b["onda"] = _variants(func(k): return Synth.wave_crash(600 + k), 4)
	b["onda_pedra"] = _variants(func(k): return Synth.wave_crash(610 + k, true), 3)
	b["trovao"] = _variants(func(k): return Synth.thunder(true, 390 + k), 2)
	b["trovao_longe"] = _variants(func(k): return Synth.thunder(false, 395 + k), 2)
	b["passaro"] = _variants(func(k): return Synth.bird(400 + k), 4)
	b["fogo"] = [Synth.to_wav(Synth.fire(4.0, 17), true)]
	b["folhas"] = [Synth.to_wav(Synth.leaves(6.0, 18), true)]
	b["sapos"] = [Synth.to_wav(Synth.frogs(7.0, 19), true)]
	b["coruja"] = _variants(func(k): return Synth.owl(420 + k), 2)
	b["corvo"] = _variants(func(k): return Synth.crow(430 + k), 2)
	# música: acordes (um período em afinação justa, f0 = 11 Hz), cordas dedilhadas
	# da pentatônica de lá menor e notas graves longas
	for nm in CHORDS:
		b["acorde_" + nm] = [Synth.to_wav(Synth.drone_period(DRONE_F0, CHORDS[nm]), true)]
	b["canto"] = []
	for ph in CHANTS:
		b["canto"].append(Synth.to_wav(Synth.chant(ph)))
	b["tambor"] = _variants(func(k): return Synth.frame_drum(700 + k), 2)
	b["dedilhado"] = []
	for i in PLUCKS.size():
		b["dedilhado"].append(Synth.to_wav(Synth.pluck(PLUCKS[i], 600 + i)))
	b["grave"] = []
	for f in LOWS:
		b["grave"].append(Synth.to_wav(Synth.low_string(f)))
	_on_baked.call_deferred(b, Time.get_ticks_msec() - t0)

func _variants(fn: Callable, n: int) -> Array:
	var v := []
	for k in n:
		v.append(Synth.to_wav(fn.call(k)))
	return v

func _on_baked(b: Dictionary, ms: int) -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	bank = b
	bake_ms = ms
	for nm in LOOPS:
		var p := AudioStreamPlayer.new()
		p.bus = &"Ambiente"
		p.stream = bank[nm][0]
		p.volume_db = -80.0
		add_child(p)
		p.play(_rng.randf() * 2.0)
		_loops[nm] = p
	for i in 2:
		var pp := AudioStreamPlayer.new()
		pp.bus = &"Musica"
		pp.volume_db = -80.0
		add_child(pp)
		_pads.append(pp)
	_pads[0].stream = bank["acorde_" + CHORD_ORDER[0]][0]
	_pads[0].play()
	ready_ok = true
	baked.emit()

# ------------------------------------------------------------------ fontes da cena

## Área de água (rio, lagoa) no plano xz.
func add_area(owner: Node, kind: String, r: Rect2) -> void:
	_sources.append([owner, kind, r, 0.0])

## Fonte pontual (cachoeira) com raio de alcance pleno.
func add_point(owner: Node, kind: String, at: Vector3, radius: float) -> void:
	_sources.append([owner, kind, at, radius])

func listener() -> Node3D:
	return get_tree().get_first_node_in_group("jogador") as Node3D

# ------------------------------------------------------------------ mistura

func _process(delta: float) -> void:
	if not ready_ok:
		return
	var L := listener()
	var lp := L.global_position if L else Vector3.ZERO
	for nm in LOOPS:
		_target[nm] = -80.0
	# vento: força do vento onde Aren está; sem cena, uma brisa
	var wn := get_tree().get_first_node_in_group("vento")
	var wmag := 0.35
	if wn and L:
		wmag = (wn.wind_at(lp) as Vector2).length()
	_target["vento"] = LOOPS["vento"] + linear_to_db(clampf(0.25 + wmag * 0.9, 0.05, 1.6))
	_loops["vento"].pitch_scale = lerpf(_loops["vento"].pitch_scale, clampf(0.85 + wmag * 0.35, 0.85, 1.3), delta * 0.8)
	# água: a fonte mais próxima de cada tipo
	_sources = _sources.filter(func(s): return is_instance_valid(s[0]) and s[0].is_inside_tree())
	if L:
		for s in _sources:
			var d := 0.0
			if s[2] is Rect2:
				var r: Rect2 = s[2]
				var q := Vector2(clampf(lp.x, r.position.x, r.end.x), clampf(lp.z, r.position.y, r.end.y))
				d = q.distance_to(Vector2(lp.x, lp.z))
			else:
				d = maxf((s[2] as Vector3).distance_to(lp) - s[3], 0.0)
			var k: String = s[1]
			if k == "sapos" and not sky_night():
				continue
			var db: float = LOOPS[k] - 20.0 * log(maxf(d, REF_DIST) / REF_DIST) / log(10.0) * 0.9
			_target[k] = maxf(_target[k], db)
	# mar agitado: com chuva e tempestade o mar cresce
	var wx0 := get_tree().get_first_node_in_group("clima")
	if _target["mar"] > -79.0 and wx0:
		_target["mar"] += 5.0 * float(wx0.rain)
	# chuva e grilos
	var wx := get_tree().get_first_node_in_group("clima")
	var rain: float = wx.rain if wx else 0.0
	if rain > 0.01:
		_target["chuva"] = LOOPS["chuva"] + linear_to_db(rain)
	var sky := get_tree().get_first_node_in_group("tempo")
	if sky and sky.is_night() and rain < 0.3:
		_target["grilos"] = LOOPS["grilos"] + linear_to_db(1.0 - rain * 3.0)
	# pássaros de dia, sem chuva, de vez em quando
	if sky and L and not sky.is_night() and sky.daylight() > 0.5 and rain < 0.15:
		_bird_t -= delta
		if _bird_t <= 0.0:
			_bird_t = _rng.randf_range(6.0, 16.0)
			var a := _rng.randf() * TAU
			play("passaro", lp + Vector3(cos(a), 2.0, sin(a)) * _rng.randf_range(6.0, 16.0), 0.0, 0.15)
	# folhas: só com vento
	_target["folhas"] += linear_to_db(clampf(wmag * 1.6, 0.05, 1.3))
	# coruja à noite, corvos de dia, longe
	if L and sky:
		if sky.is_night():
			_owl_t -= delta
			if _owl_t <= 0.0:
				_owl_t = _rng.randf_range(18.0, 40.0)
				var a2 := _rng.randf() * TAU
				play("coruja", lp + Vector3(cos(a2), 6.0, sin(a2)) * _rng.randf_range(12.0, 22.0), 0.0, 0.05)
		elif rain < 0.3:
			_crow_t -= delta
			if _crow_t <= 0.0:
				_crow_t = _rng.randf_range(25.0, 60.0)
				var a3 := _rng.randf() * TAU
				play("corvo", lp + Vector3(cos(a3), 8.0, sin(a3)) * _rng.randf_range(14.0, 24.0), 0.0, 0.08)
	_music(delta, sky)
	var duck := -6.0 if _dialogue else 0.0
	for nm in LOOPS:
		var p: AudioStreamPlayer = _loops[nm]
		var tgt: float = _target[nm] + duck
		p.volume_db = move_toward(p.volume_db, tgt, delta * (40.0 if tgt > p.volume_db else 25.0))

func sky_night() -> bool:
	var sky := get_tree().get_first_node_in_group("tempo")
	return sky != null and sky.is_night()

## Música: acordes lentos que se revezam, notas dedilhadas espaçadas e, de vez
## em quando, uma nota grave. Some no combate; mais rala à noite; respeita o
## silêncio (barramento Mundo) e o volume de música da configuração.
## Arquivo de cada seção (audio/secoes/<faixa>_<seção>.mp3, cortado das faixas
## sem recodificar): tocar sempre do começo de um arquivo curto. Pular para o
## meio de um MP3 custa ~0,5 ms por segundo de faixa na thread principal (80 ms
## para chegar no clímax), um soluço no meio da luta.
var _section_streams := {}   # "id/seção" -> AudioStream

func _section_stream(track: String, sec: String) -> AudioStream:
	var key := track + "/" + sec
	if _section_streams.has(key):
		return _section_streams[key]
	var base: String = (TRACKS[track] as String).get_file().get_basename()
	var path := "res://audio/secoes/%s_%s.mp3" % [base, sec]
	var st: AudioStream = load(path) if ResourceLoader.exists(path) else null
	if st and "loop" in st:
		st.loop = false   # o laço é feito com transição (sem emenda seca)
	_section_streams[key] = st
	return st

func _load_tracks() -> void:
	for id in TRACKS:
		if ResourceLoader.exists(TRACKS[id]):
			var st = load(TRACKS[id])
			if st is AudioStream:
				if "loop" in st:
					st.loop = true
				_tracks[id] = st
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = &"Musica"
		p.volume_db = -80.0
		add_child(p)
		_tplayers.append(p)

## Troca a trilha para a do chefe `id` ("" = volta à ambientação).
func set_boss(id: String) -> void:
	boss = id
	_want_section = "abertura" if id != "" else ""
	_abertura_t = 14.0
	_pause_t = 0.0

## Posição na faixa original (testes): arquivo de seção → começo da seção + posição.
func track_position() -> float:
	var p := _tplayers[_tcur]
	var r: Vector2 = SECTIONS.get(track_now, {}).get(section, Vector2.ZERO)
	return p.get_playback_position() + (r.x - _sec_offset)

## Pede uma seção da faixa atual (SECTIONS). "pausa" volta sozinha para a
## seção de antes depois de `pause_s` segundos.
func music_section(name: String, pause_s := 0.0) -> void:
	if name == "pausa" and pause_s > 0.0:
		if _want_section != "pausa":
			_after_pause = _want_section if _want_section != "" else "meio"
		_pause_t = pause_s
	_want_section = name

func _section_of(track: String) -> String:
	var secs: Dictionary = SECTIONS.get(track, {})
	if track == "ambiente":
		if not Telemetry.in_combat:
			return "calmo"
		# briga comum: o trecho contido; o tenso (rápido, empolgado) só no
		# perigo de verdade: muita gente em cima de Aren ou ele quase caindo
		return "tenso" if _danger() else "alerta"
	if secs.has(_want_section):
		return _want_section
	return "abertura" if secs.has("abertura") else ""

## Perigo de verdade numa luta comum: 4 ou mais inimigos lutando, ou Aren com
## menos de 35% da vida. Com histerese (sai do tenso só com 3 ou menos e 45%),
## para a música não ficar trocando a cada golpe.
var _danger_on := false
func _danger() -> bool:
	var n := get_tree().get_node_count_in_group("em_combate")
	var frac := 1.0
	var pl := listener()
	if pl and pl.get("rig") != null and pl.rig and pl.rig.get("combatant") != null:
		var cb: Node = pl.rig.combatant
		frac = float(cb.vida) / maxf(float(cb.vida_max), 1.0)
	if _danger_on:
		_danger_on = n >= 4 or frac < 0.45
	else:
		_danger_on = n >= 4 or frac < 0.35
	return _danger_on

## Começa `track` na seção `sec` no tocador livre (a transição faz o resto).
func _start_track(track: String, sec: String) -> void:
	_tcur = 1 - _tcur
	var p := _tplayers[_tcur]
	var st := _section_stream(track, sec)
	p.volume_db = -60.0
	if st:
		p.stream = st
		p.play(0.0)
	else:
		p.stream = _tracks[track]
		p.play(SECTIONS.get(track, {}).get(sec, Vector2.ZERO).x)
	track_now = track
	section = sec
	_sec_offset = 0.0 if st else SECTIONS.get(track, {}).get(sec, Vector2.ZERO).x

func has_tracks() -> bool:
	return _tracks.has("ambiente")

## Trilhas gravadas: decide a faixa, faz a transição entre os dois tocadores e
## o volume (a ambientação baixa em combate comum e um pouco à noite).
func _tracks_music(delta: float, sky: Node) -> void:
	var want := boss if boss != "" and _tracks.has(boss) else "ambiente"
	# a abertura dura até a luta começar (ou 14 s, para quem entra direto lutando)
	if _want_section == "abertura" and want != "ambiente":
		_abertura_t -= delta
		if _abertura_t <= 0.0:
			_want_section = "meio"
	if _pause_t > 0.0:
		_pause_t -= delta
		if _pause_t <= 0.0:
			_want_section = _after_pause
	var sec := _section_of(want)
	if want != track_now or sec != section:
		_start_track(want, sec)
	else:
		# laço dentro da seção: perto do fim, volta ao começo dela com transição
		var r: Vector2 = SECTIONS.get(want, {}).get(sec, Vector2.ZERO)
		var cur0 := _tplayers[_tcur]
		if r.y > 0.0 and cur0.playing and track_position() > r.y - TRACK_FADE * 0.6:
			_start_track(want, sec)
		elif r.y > 0.0 and not cur0.playing:
			_start_track(want, sec)
	var base: float = TRACK_DB["chefe"] if want != "ambiente" else TRACK_DB["ambiente"]
	if music_hold:
		base = -60.0
	if want == "ambiente":
		if Telemetry.in_combat:
			base -= 10.0
		elif sky != null and sky.is_night():
			base -= 3.0
	var step := 60.0 / TRACK_FADE * delta
	var cur := _tplayers[_tcur]
	cur.volume_db = move_toward(cur.volume_db, base, step)
	var old := _tplayers[1 - _tcur]
	if old.playing:
		old.volume_db = move_toward(old.volume_db, -60.0, step)
		if old.volume_db <= -59.0:
			old.stop()
	_track_db = cur.volume_db

func _music(delta: float, sky: Node) -> void:
	if has_tracks():
		_tracks_music(delta, sky)
		return
	var night: bool = sky != null and sky.is_night()
	var target := MUSIC_DB - (4.0 if night else 0.0) + 2.5 * sin(Time.get_ticks_msec() * 0.00012)
	if Telemetry.in_combat:
		target = -60.0
	_music_db = move_toward(_music_db, target, delta * (6.0 if target > _music_db else 15.0))
	_chord_t += delta
	var fade := clampf(_chord_t / 3.0, 0.0, 1.0)
	if _chord_t >= CHORD_SECONDS:
		_chord_t = 0.0
		fade = 0.0
		_chord_i = (_chord_i + 1) % CHORD_ORDER.size()
		_pad_cur = 1 - _pad_cur
		var p: AudioStreamPlayer = _pads[_pad_cur]
		p.stream = bank["acorde_" + CHORD_ORDER[_chord_i]][0]
		p.play()
	_pads[_pad_cur].volume_db = _music_db + linear_to_db(maxf(fade, 0.001))
	_pads[1 - _pad_cur].volume_db = _music_db + linear_to_db(maxf(1.0 - fade, 0.001))
	if Telemetry.in_combat or _music_db < -45.0:
		return
	_pluck_t -= delta
	if _pluck_t <= 0.0:
		_pluck_t = _rng.randf_range(4.0, 10.0) * (1.6 if night else 1.0)
		var notes: int = 1 if _rng.randf() < 0.7 else 2
		for n in notes:
			var i := _rng.randi() % PLUCKS.size()
			_music_note(bank["dedilhado"][i], _music_db + 6.0 - n * 3.0, n * 0.35)
	_low_t -= delta
	if _low_t <= 0.0:
		_low_t = _rng.randf_range(16.0, 30.0)
		_music_note(bank["grave"][_chord_i % LOWS.size()], _music_db + 3.0, 0.0)
	# vozes distantes (cantochão) de vez em quando; à noite, mais raras
	_chant_t -= delta
	if _chant_t <= 0.0:
		_chant_t = _rng.randf_range(35.0, 60.0) * (1.4 if night else 1.0)
		_music_note(bank["canto"][_rng.randi() % bank["canto"].size()], _music_db - 2.0, 0.0)
	# tambor de moldura longe (a cruzada, o exército): só de dia
	if not night:
		_drum_t -= delta
		if _drum_t <= 0.0:
			_drum_t = _rng.randf_range(28.0, 50.0)
			_music_note(bank["tambor"][_rng.randi() % 2], _music_db - 4.0, 0.0)

func _music_note(stream: AudioStream, db: float, delay: float) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	var p := _pool[_next]
	_next = (_next + 1) % POOL
	p.bus = &"Musica"
	p.stream = stream
	p.volume_db = db
	p.pitch_scale = 1.0
	p.play()
	counts["musica"] = counts.get("musica", 0) + 1
	# devolve o canal ao barramento de efeitos quando acabar
	p.finished.connect(func(): p.bus = &"Efeitos", CONNECT_ONE_SHOT)

# ------------------------------------------------------------------ efeitos

## Toca um efeito. at = INF: sem posição (perto). Devolve o volume usado (ou -INF se cortado).
func play(nm: String, at := Vector3.INF, db := 0.0, pitch_var := 0.06) -> float:
	if not ready_ok or not bank.has(nm):
		return -INF
	var vol: float = FX_DB.get(nm, -10.0) + db
	if at != Vector3.INF:
		var L := listener()
		if L:
			var d := L.global_position.distance_to(at)
			if d > MAX_DIST:
				return -INF
			vol -= 20.0 * log(maxf(d, REF_DIST) / REF_DIST) / log(10.0)
	var arr: Array = bank[nm]
	var p := _pool[_next]
	_next = (_next + 1) % POOL
	p.bus = &"Efeitos"
	p.stream = arr[_rng.randi() % arr.size()]
	p.volume_db = vol
	p.pitch_scale = 1.0 + _rng.randf_range(-pitch_var, pitch_var)
	p.play()
	counts[nm] = counts.get(nm, 0) + 1
	return vol

## Um passo em `at`. run 0..1; armadura: argolas e placas junto.
## Na chuva o chão muda: grama e terra viram lama, pedra e madeira respingam;
## pisar numa poça é um "plash" (mais alto correndo).
func step(at: Vector3, run: float, armor: bool, gain_db := 0.0) -> void:
	var surf := surface_at(at)
	var db := gain_db + lerpf(0.0, 4.0, run)
	if in_puddle(at):
		play("poca", at, db + lerpf(-2.0, 3.0, run), 0.12)
		if armor:
			play("armadura", at, db - 2.0, 0.08)
		return
	var wx := get_tree().get_first_node_in_group("clima")
	var wet: float = wx.wetness if wx else 0.0
	if wet > 0.35 and (surf == "grama" or surf == "terra"):
		play("passo_lama", at, db, 0.1)
		if run > 0.5:
			play("passo_agua", at, db - 6.0, 0.12)
	else:
		play("passo_" + surf, at, db, 0.1)
		if wet > 0.35 and surf != "agua":
			play("passo_agua", at, db - 9.0 + run * 3.0, 0.12)
	if armor:
		play("armadura", at, db + (2.0 if run > 0.5 else 0.0), 0.08)

## Um ponto está dentro de uma poça visível (grupo "poca", meta "raio")?
func in_puddle(at: Vector3) -> bool:
	for p in get_tree().get_nodes_in_group("poca"):
		var n := p as Node3D
		if n == null or not n.visible:
			continue
		var l := n.global_transform.affine_inverse() * at
		var r: float = n.get_meta("raio", 0.8)
		if Vector2(l.x, l.z).length() < r and absf(at.y - n.global_position.y) < 0.6:
			return true
	return false

## Superfície sob um ponto: a cena responde (surface_at), senão grama.
func surface_at(at: Vector3) -> String:
	var sc := get_tree().current_scene
	if sc and sc.has_method("surface_at"):
		return sc.surface_at(at)
	return "grama"

## Trovão: chega depois do clarão (343 m/s).
func thunder(at: Vector3) -> void:
	var L := listener()
	var d := L.global_position.distance_to(at) if L else 8.0
	await get_tree().create_timer(minf(d / 343.0 + 0.15, 2.0)).timeout
	var nm := "trovao" if d < 12.0 else "trovao_longe"
	if ready_ok:
		var p := _pool[_next]
		_next = (_next + 1) % POOL
		p.bus = &"Efeitos"
		p.stream = bank[nm][_rng.randi() % bank[nm].size()]
		p.volume_db = FX_DB[nm]
		p.pitch_scale = _rng.randf_range(0.9, 1.05)
		p.play()
		counts[nm] = counts.get(nm, 0) + 1

# ------------------------------------------------------------------ silêncio

## O mundo inteiro some em `t` segundos (antes do título).
func silence(t := 1.5) -> void:
	_silenced = true
	_fade_world(-80.0, t)

func unsilence(t := 2.0) -> void:
	_silenced = false
	_fade_world(0.0, t)

func is_silent() -> bool:
	return _silenced

func world_db() -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Mundo"))

func _fade_world(db: float, t: float) -> void:
	if _tween:
		_tween.kill()
	var i := AudioServer.get_bus_index("Mundo")
	if t <= 0.0:
		AudioServer.set_bus_volume_db(i, db)
		return
	_tween = create_tween()
	_tween.tween_method(func(v): AudioServer.set_bus_volume_db(i, v), AudioServer.get_bus_volume_db(i), db, t)

# ------------------------------------------------------------------ teste

## Medidas de cada som: duração, RMS e "brilho" (cruzamentos por zero/s).
func stats() -> Dictionary:
	var out := {}
	for nm in bank:
		var w: AudioStreamWAV = bank[nm][0]
		var n := w.data.size() / 2
		var s2 := 0.0
		var zc := 0
		var prev := 0
		for i in n:
			var v := w.data.decode_s16(i * 2)
			s2 += float(v) * v
			if (v >= 0) != (prev >= 0):
				zc += 1
			prev = v
		# emenda do laço comparada ao passo médio entre amostras vizinhas (1 = invisível)
		var loop_jump := 0.0
		if w.loop_mode == AudioStreamWAV.LOOP_FORWARD:
			var dsum := 0.0
			for i in range(1, n):
				dsum += absf(w.data.decode_s16(i * 2) - w.data.decode_s16((i - 1) * 2))
			var seam := absf(w.data.decode_s16((n - 1) * 2) - w.data.decode_s16(0))
			loop_jump = seam / maxf(dsum / (n - 1), 1.0)
		out[nm] = {"seg": float(n) / Synth.SR, "rms": sqrt(s2 / n) / 32768.0, "zc": zc / (float(n) / Synth.SR), "laco": loop_jump}
	return out

func loop_db(nm: String) -> float:
	return _loops[nm].volume_db if _loops.has(nm) else -80.0

func target_db(nm: String) -> float:
	return _target.get(nm, -80.0)

func dump(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	for nm in bank:
		for k in bank[nm].size():
			(bank[nm][k] as AudioStreamWAV).save_to_wav("%s/%s_%d.wav" % [dir, nm, k])
