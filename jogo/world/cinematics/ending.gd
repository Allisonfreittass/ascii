## Os finais (roteiro §24–27) e a última cena (§29), depois de cap8_ultima.
## O final vem do padrão inteiro (NarrativeState.finish_game, que grava no
## perfil: o título muda depois do final IV). Cada final tem a sua direção:
##   I   — os dois sentados no alto do farol, à noite, olhando o mar;
##   II  — Aren desce e vai embora pela costa; a câmera fica com ele; quando
##         ele olha para trás, a luz continua acesa ("É apenas uma luz.");
##   III — Mara desce; Aren fica sozinho no farol até o amanhecer, quando a
##         luz se apaga;
##   IV  — os dois descem juntos e entram na casa dela; a câmera fica do lado
##         de fora; a porta fica aberta.
## Depois, a última cena na mesa dos dois mapas (o espaço em branco), a frase
## final e os créditos; no fim, volta ao título.
extends Node

const CutsceneScript := preload("res://world/cinematics/cutscene.gd")
const Gen := preload("res://world/stream/terrain_gen.gd")
const Salmar := preload("res://world/stream/salmar.gd")

const FRASE := "Nem todo caminho precisa terminar em algum lugar."
const CREDITOS := [
	["O ÚLTIMO MAPA", ""],
	["Uma história sobre voltar", "e sobre o que não volta"],
	["Feito em Godot", "com um filtro ASCII próprio"],
	["Trilhas", "uma para cada chefe, e a do caminho"],
	["Obrigado por jogar.", ""],
]

## Testes: força o final ("I".."IV"), não grava no perfil, não troca de cena
## e encurta as pausas.
var force := ""
var test_mode := false
var stage := ""          # final, carta, ultima, creditos, fim
var final_id := ""
var _k := 1.0
var _overlay: ColorRect
var _layer: CanvasLayer

func _ready() -> void:
	Events.story_event.connect(_on_story)

func _on_story(k: String, v: Variant) -> void:
	if k == "cena" and v == "final" and stage == "":
		_run.call_deferred()

func _t(s: float) -> float:
	return s * _k

func _wait_dialogue() -> void:
	await get_tree().process_frame
	while InkBridge.active:
		await get_tree().process_frame

func _say(knot: String) -> void:
	await _wait_dialogue()
	InkBridge.run(knot)
	await _wait_dialogue()

func _mara() -> CharacterBody3D:
	var st := get_parent()
	if st and st.get("_npcs") != null and st._npcs.has("Mara") and is_instance_valid(st._npcs["Mara"]):
		return st._npcs["Mara"]
	return null

func _aren() -> CharacterBody3D:
	return get_tree().get_first_node_in_group("jogador") as CharacterBody3D

func _hour(h: float) -> void:
	var sky := get_tree().get_first_node_in_group("tempo")
	if sky:
		sky.hour = h

func _shots(shots: Array, lock := true) -> void:
	var cs: Node = CutsceneScript.new()
	add_child(cs)
	for s in shots:
		if s.has("dur"):
			s.dur = _t(s.dur)
		if s.has("hold"):
			s.hold = _t(s.hold)
	await cs.play(shots, lock)
	cs.queue_free()

## Segura um plano enquanto a conversa corre (solta com _release).
func _hold(at: Variant, size: float, pitch: float, dur := 1.5, lock := false) -> Node:
	var cs: Node = CutsceneScript.new()
	add_child(cs)
	cs.play([{"at": at, "size": size, "pitch": pitch, "dur": _t(dur), "hold": 99999.0}], lock)
	return cs

func _release(cs: Node) -> void:
	if cs and is_instance_valid(cs):
		cs.skipped = true
		await get_tree().create_timer(0.9).timeout
		cs.queue_free()

## Move um plano segurado (sem voltar à câmera de jogo no meio).
func _move(cs: Node, at: Vector3, size: float, pitch: float, dur: float) -> void:
	if cs == null or not is_instance_valid(cs) or cs._focus == null:
		return
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(cs._focus, "global_position", at, _t(dur))
	tw.tween_property(cs._rig, "size", size, _t(dur))
	tw.tween_property(cs._rig, "pitch_deg", pitch, _t(dur))
	await tw.finished

func _fade(a: float, dur: float) -> void:
	if _layer == null:
		_layer = CanvasLayer.new()
		_layer.layer = 70
		_overlay = ColorRect.new()
		_overlay.color = Color(0, 0, 0, 0)
		_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.add_child(_overlay)
		add_child(_layer)
	var tw := create_tween()
	tw.tween_property(_overlay, "color:a", a, maxf(_t(dur), 0.05))
	await tw.finished

func _place(body: CharacterBody3D, p: Vector2, yaw := 0.0) -> void:
	if body == null:
		return
	body.global_position = Vector3(p.x, Gen.height(p.x, p.y) + 1.2, p.y)
	body.velocity = Vector3.ZERO
	body.rotation.y = yaw

func _beacon_off() -> void:
	for lb in get_tree().get_nodes_in_group("luz_habitada"):
		if lb.get("owner_id") == "farol_salmar":
			lb.visible = false

# ------------------------------------------------------------------ roteiro

func _run() -> void:
	stage = "final"
	_k = 0.2 if test_mode else 1.0
	await _wait_dialogue()
	var f := ""
	if force != "":
		f = force
		NarrativeState.set_flag("jogo.final", f)
	elif test_mode:
		f = NarrativeState.compute_ending()
		NarrativeState.set_flag("jogo.final", f)
	else:
		f = NarrativeState.finish_game()
	final_id = f.split(" ")[0]
	Sound.music_hold = true
	var top := Salmar.top()
	var sea := top + Vector3(0, -2.0, -7.0)   # o mar fica ao norte do farol
	match final_id:
		"I":
			_hour(20.5)
			var c1 := _hold(top, 6.0, 34.0)
			await _say("final_I")
			await _move(c1, sea, 11.0, 18.0, 4.0)
			await get_tree().create_timer(_t(5.0)).timeout
			await _fade(1.0, 1.5)
			await _release(c1)
		"II":
			var c2 := _hold(top, 5.0, 40.0)
			await _say("final_II")
			await _fade(1.0, 0.8)
			await _release(c2)
			var mara := _mara()
			if mara:
				_place(mara, Gen.FAROL + Vector2(0.0, 4.5))
			var aren := _aren()
			_place(aren, Gen.FAROL + Vector2(-4.0, 5.5), PI * 0.5)
			aren.scripted = true
			aren.scripted_dir = Vector2(-1.0, 0.15)
			# a câmera vai com ele; depois volta para a luz
			var c2b := _hold(aren, 8.0, 30.0, 0.0)
			await _fade(0.0, 1.0)
			await get_tree().create_timer(_t(7.0)).timeout
			aren.scripted_dir = Vector2.ZERO
			c2b._follow = null
			await _move(c2b, top + Vector3(0, 1.2, 0), 9.0, 22.0, 3.0)
			await _say("final_II_luz")
			await get_tree().create_timer(_t(2.0)).timeout
			await _fade(1.0, 1.5)
			await _release(c2b)
			aren.scripted = false
		"III":
			var c3 := _hold(top, 5.5, 38.0)
			await _say("final_III")
			var mara3 := _mara()
			if mara3:
				mara3.visible = false
				mara3.process_mode = Node.PROCESS_MODE_DISABLED
			await _fade(1.0, 1.2)
			await _release(c3)
			_hour(5.6)
			var c3b := _hold(top, 9.0, 24.0, 0.0)
			await get_tree().create_timer(_t(1.0)).timeout
			await _fade(0.0, 1.5)
			await _say("final_III_aurora")
			_beacon_off()
			_hour(6.4)
			await _move(c3b, top, 12.0, 20.0, 4.0)
			await get_tree().create_timer(_t(3.0)).timeout
			await _fade(1.0, 1.5)
			await _release(c3b)
		_:
			final_id = "IV"
			var c4 := _hold(top, 5.0, 36.0)
			await _say("final_IV")
			await _fade(1.0, 1.0)
			await _release(c4)
			_hour(21.0)
			var door := Salmar.MARA_HOUSE
			var aren4 := _aren()
			var mara4 := _mara()
			_place(aren4, door + Vector2(-0.7, 7.0), PI)
			_place(mara4, door + Vector2(0.7, 7.0), PI)
			aren4.scripted = true
			aren4.scripted_dir = Vector2(0, -0.5)
			if mara4:
				mara4.scripted_dir = Vector2(0, -0.5)
			# a câmera fica do lado de fora
			var outside := Vector3(door.x, Gen.height(door.x, door.y) + 1.0, door.y + 3.5)
			var c4b := _hold(outside, 7.5, 26.0, 0.0)
			await _fade(0.0, 1.2)
			await get_tree().create_timer(_t(5.5)).timeout
			aren4.scripted_dir = Vector2.ZERO
			aren4.visible = false
			if mara4:
				mara4.scripted_dir = Vector2.ZERO
				mara4.visible = false
			Events.subtitle.emit("", "A porta fica aberta.", _t(3.5))
			await get_tree().create_timer(_t(4.0)).timeout
			await _fade(1.0, 1.5)
			await _release(c4b)
			aren4.visible = true
			aren4.scripted = false
	await _secret_letter()
	await _last_scene()
	await _credits()
	stage = "fim"
	Sound.music_hold = false
	if not test_mode:
		get_tree().change_scene_to_file("res://ui/title/title.tscn")

## §28, a carta sem resposta: só se Aren achou a carta do ano 8 na caixa de
## Ysra e guardou o mapa antigo. Não muda o final. Mara só pode recebê-la
## onde ela ainda está (finais I e IV).
func _secret_letter() -> void:
	if not (NarrativeState.get_flag("sec.carta", false) and NarrativeState.get_flag("prologo.mapa", false) and Inventory.has("carta_aren")):
		return
	stage = "carta"
	NarrativeState.set_flag("sec.mara_aceita", final_id == "I" or final_id == "IV")
	var top := Salmar.top()
	var cs := _hold(top, 4.5, 50.0, 0.0)
	await _fade(0.0, 1.2)
	await _say("epilogo_carta")
	await _release(cs)

## §29: a mesa dos dois mapas, de cima; o espaço em branco onde o mapa
## terminava no mar.
func _last_scene() -> void:
	stage = "ultima"
	await _fade(1.0, 1.0)
	_hour(22.0)
	for rf in get_tree().get_nodes_in_group("telhado_hospedes"):
		rf.visible = false
	var g := Salmar.GUEST_HOUSE
	var t := Vector3(g.x, Gen.height(g.x, g.y) + 0.8, g.y - 0.5)
	var cs := _hold(t + Vector3(0.4, 0, 1.1), 3.2, 74.0, 0.0, true)
	await _fade(0.0, 1.2)
	await _say("ultima_cena")
	await get_tree().create_timer(_t(1.5)).timeout
	await _fade(1.0, 2.0)
	await _release(cs)

func _credits() -> void:
	stage = "creditos"
	for rf in get_tree().get_nodes_in_group("telhado_hospedes"):
		if is_instance_valid(rf):
			rf.visible = true
	var lbl := Label.new()
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 30)
	lbl.add_theme_color_override("font_color", Color(0.86, 0.82, 0.72))
	lbl.modulate.a = 0.0
	_layer.add_child(lbl)
	var lines: Array = [[FRASE, ""]] + CREDITOS
	for i in lines.size():
		lbl.text = lines[i][0] + ("\n\n" + lines[i][1] if lines[i][1] != "" else "")
		lbl.add_theme_font_size_override("font_size", 30 if i == 0 else 22)
		var tw := create_tween()
		tw.tween_property(lbl, "modulate:a", 1.0, _t(1.6))
		tw.tween_interval(_t(4.5 if i == 0 else 3.0))
		tw.tween_property(lbl, "modulate:a", 0.0, _t(1.4))
		await tw.finished
		await get_tree().create_timer(_t(0.6)).timeout
