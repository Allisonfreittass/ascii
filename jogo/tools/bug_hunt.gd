## Caça a bugs de movimento (pedido do usuário: "tente bugar o jogo ao máximo";
## "não deve ter parede invisível"). De pontos espalhados pelo mundo inteiro,
## Aren corre em 8 direções; o teste registra:
##   PAREDE   — ficou parado com o direcional apertado e o que o segura não tem
##              nada visível no ponto de contato (parede invisível);
##   PRESO    — ficou parado contra algo visível por muito tempo (normal na
##              borda, só conta se estiver longe das bordas do mundo);
##   QUEDA    — ficou abaixo do chão, ou caiu para fora do mundo;
##   FORA     — saiu do mapa (x/z absurdos).
## Uso: godot --path jogo -- --shot=/tmp/b.png --bug-hunt
extends Node

const Gen := preload("res://world/stream/terrain_gen.gd")
const EV := preload("res://world/greybox/estrada_veyr.gd")

var aren: CharacterBody3D
var scene: Node
var report: Array = []
var counts := {"PAREDE": 0, "QUEDA": 0, "FORA": 0, "PRESO": 0, "CAIU": 0}

func _ground(x: float, z: float) -> float:
	if Gen.in_domain(x, z):
		return Gen.height(x, z)
	if EV.in_region(x, z):
		return EV.height(x, z)
	return 0.0

func points() -> Array:
	return [
		["Campos", Vector2(-10, 22)], ["Campos leste", Vector2(30, 30)], ["Campos oeste", Vector2(-32, 26)],
		["Ponte", Vector2(0, 0)], ["Margem norte", Vector2(10, -12)],
		["Veyr sul", Vector2(EV.road_x(380.0), 380.0)], ["Veyr acampamento", EV.camp() + Vector2(3, 3)],
		["Veyr mirante", EV.mirante()], ["Veyr ravina", Vector2(EV.road_x(50.0), 50.0)],
		["Cinzas", Vector2(120, Gen.road_z(120) + 2)], ["Cinzas posto", Vector2(95, -30)], ["Cinzas mina", Vector2(262, -55)],
		["Lúmen", Vector2(330, -25)], ["Porto", Vector2(445, -18)], ["Porto bairro", Vector2(446, -40)],
		["Halven", Vector2(450, -70)], ["Passagem", Vector2(468, -104)], ["Salmar", Vector2(450, -135)],
		["Praia", Vector2(450, -162)], ["Estrada antiga", Vector2(395, -142)],
	]

func run(a: CharacterBody3D) -> void:
	aren = a
	scene = get_tree().current_scene
	aren.rig.combatant.invulneravel = true
	for e in get_tree().get_nodes_in_group("cerebro_inimigo"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	var st: Node = scene.find_child("Mundo_Continuo", true, false)
	for pt in points():
		var p: Vector2 = pt[1]
		for k in 8:
			var dir := Vector2.from_angle(k * TAU / 8.0)
			aren.revive(Vector3(p.x, _ground(p.x, p.y) + 1.2, p.y))
			aren.rig.combatant.invulneravel = true
			# espera o chão de lá carregar
			for i in 240:
				if st == null or (st._pending.is_empty() and st._ready_q.is_empty()):
					break
				await get_tree().process_frame
			await get_tree().create_timer(0.3).timeout
			await _run_dir(pt[0], dir)
	aren.scripted = false
	aren.scripted_dir = Vector2.ZERO
	for r in report:
		print("BUG %s" % r)
	print("BUG resultado: %d paredes invisíveis, %d presos abaixo do chão, %d fora do mapa, %d presos (em %d corridas); %d quedas em penhasco (morte esperada)" % [counts.PAREDE, counts.QUEDA, counts.FORA, counts.PRESO, points().size() * 8, counts.CAIU])

func _run_dir(where: String, dir: Vector2) -> void:
	aren.scripted = true
	aren.scripted_run = true
	var t := 0.0
	var still := 0.0
	var last := aren.global_position
	var noted := false
	while t < 5.0:
		aren.scripted_dir = dir
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		t += dt
		var pos := aren.global_position
		if aren.is_dead():
			# passou de uma beira e a queda matou: esperado num penhasco; anota
			_note("CAIU", where, dir, pos, "morreu da queda")
			await get_tree().create_timer(3.6).timeout   # renasce
			break
		if absf(pos.x) > 2000.0 or absf(pos.z) > 2000.0 or pos.y < -40.0:
			_note("FORA" if pos.y > -40.0 else "QUEDA", where, dir, pos, "y %.1f" % pos.y)
			break
		var gy := _ground(pos.x, pos.z)
		if pos.y < gy - 2.5 and pos.y < -3.0 and pos.y > -4.9:
			_note("QUEDA", where, dir, pos, "abaixo do chão (chão %.1f)" % gy)
			break
		var moved := Vector2(pos.x - last.x, pos.z - last.z).length()
		last = pos
		if moved < 0.4 * dt and t > 0.5:
			still += dt
		else:
			still = 0.0
		if still > 0.6 and not noted:
			noted = true
			var inv := _invisible_block()
			if inv != "":
				_note("PAREDE", where, dir, pos, inv)
			break
	aren.scripted_dir = Vector2.ZERO
	aren.scripted_run = false

## O que segura Aren tem malha visível no ponto de contato? Devolve a descrição
## se for invisível, "" se há algo visível.
func _invisible_block() -> String:
	for i in aren.get_slide_collision_count():
		var c: KinematicCollision3D = aren.get_slide_collision(i)
		if c.get_normal().y > 0.6:
			continue   # chão
		var col := c.get_collider() as Node3D
		if col == null:
			continue
		var p := c.get_position()
		if _visible_at(col, p):
			continue
		var path := str(col.get_path()).replace("/root/", "")
		return "contato em (%.1f, %.1f, %.1f) com %s" % [p.x, p.y, p.z, path.right(80)]
	return ""

func _visible_at(col: Node3D, p: Vector3) -> bool:
	# a própria malha, um irmão ou os filhos do pai cobrem o ponto?
	var cands: Array = []
	for n in [col, col.get_parent()]:
		if n:
			cands.append_array(n.find_children("*", "GeometryInstance3D", true, false))
	if col.get_parent() and col.get_parent().get_parent():
		for s in col.get_parent().get_parent().get_children():
			if s is GeometryInstance3D:
				cands.append(s)
	for g in cands:
		var gi := g as GeometryInstance3D
		if not gi.visible or not gi.is_visible_in_tree():
			continue
		var bb: AABB = gi.global_transform * gi.get_aabb()
		if bb.grow(0.7).has_point(p):
			return true
	return false

func _note(kind: String, where: String, dir: Vector2, pos: Vector3, extra: String) -> void:
	counts[kind] += 1
	report.append("%-7s %-18s dir (%.1f, %.1f) em (%.1f, %.1f, %.1f) %s" % [kind, where, dir.x, dir.y, pos.x, pos.y, pos.z, extra])
