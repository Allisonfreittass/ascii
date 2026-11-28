## Cutscene em planos de câmera (pedido do usuário: "cinematográfico").
## Referências usadas: plano aberto com panorâmica para mostrar o terreno e o
## resultado de uma luta; revelar o chefe com a câmera subindo devagar, em
## ângulo baixo; câmera calma, sem cortes que confundam a direção da cena.
##
## Uso:
##   var cs := Cutscene.new()
##   add_child(cs)
##   await cs.play([
##       {"at": Vector3(0, 0, 20), "size": 22.0, "pitch": 30.0, "dur": 0.0, "hold": 2.5},
##       {"at": aren, "size": 8.0, "dur": 3.0, "line": ["", "Treze anos."]},
##   ])
## Cada plano: "at" (Vector3 ou Node3D seguido), "size" (altura visível em m),
## "pitch" (graus; menor = mais baixo, mais "de lado"), "dur" (transição),
## "hold" (parado depois), "line" ([quem, texto], legenda no começo do plano).
## Faixas de cinema e HUD escondida (Events.cinematic); Esc pula.
class_name Cutscene
extends Node

var skipped := false
var _rig: Node3D
var _focus: Node3D
var _follow: Node3D

func play(shots: Array, lock_player := true) -> void:
	_rig = get_tree().get_first_node_in_group("camera_rig") as Node3D
	if _rig == null:
		return
	var old_target: Node3D = _rig.target
	var old_size: float = _rig.size
	var old_pitch: float = _rig.pitch_deg
	var player := get_tree().get_first_node_in_group("jogador")
	if lock_player and player:
		player.set_cutscene(true)
	_focus = Node3D.new()
	_focus.name = "FocoCutscene"
	get_tree().current_scene.add_child(_focus)
	_focus.global_position = old_target.global_position if old_target else Vector3.ZERO
	_rig.target = _focus
	Events.cinematic.emit(true)
	for shot in shots:
		if skipped:
			break
		var at = shot.get("at", Vector3.ZERO)
		_follow = at if at is Node3D else null
		var dest: Vector3 = (at as Node3D).global_position if at is Node3D else at
		if shot.has("line"):
			var ln: Array = shot.line
			Events.subtitle.emit(ln[0], ln[1], float(shot.get("dur", 0.0)) + float(shot.get("hold", 0.0)) - 0.2)
		var dur := float(shot.get("dur", 0.0))
		if dur <= 0.0:
			_focus.global_position = dest
			_rig.size = float(shot.get("size", _rig.size))
			_rig.pitch_deg = float(shot.get("pitch", _rig.pitch_deg))
		else:
			var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			if _follow == null:
				tw.tween_property(_focus, "global_position", dest, dur)
			tw.tween_property(_rig, "size", float(shot.get("size", _rig.size)), dur)
			tw.tween_property(_rig, "pitch_deg", float(shot.get("pitch", _rig.pitch_deg)), dur)
			await _wait(dur, tw)
		await _wait(float(shot.get("hold", 0.0)))
	# volta à câmera de jogo, sem corte
	_follow = null
	var back := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if old_target:
		back.tween_property(_focus, "global_position", old_target.global_position, 0.8)
	back.tween_property(_rig, "size", old_size, 0.8)
	back.tween_property(_rig, "pitch_deg", old_pitch, 0.8)
	await back.finished
	_rig.target = old_target
	_focus.queue_free()
	Events.cinematic.emit(false)
	if lock_player and player:
		player.set_cutscene(false)

func _process(_delta: float) -> void:
	# plano que segue alguém (Aren andando, por exemplo): o foco vai junto
	if _follow and is_instance_valid(_follow) and _focus:
		_focus.global_position = _focus.global_position.lerp(_follow.global_position, 0.12)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		skipped = true

func _wait(t: float, tw: Tween = null) -> void:
	var left := t
	while left > 0.0 and not skipped:
		await get_tree().process_frame
		left -= get_process_delta_time()
	if skipped and tw and tw.is_valid():
		tw.kill()
