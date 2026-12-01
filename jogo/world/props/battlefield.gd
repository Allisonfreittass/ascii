## Campos de Veyr como campo de batalha (pedido do usuário: "não parece um
## campo onde uma batalha aconteceu"). Os restos de uma luta de dois anos atrás:
## flechas cravadas, escudos e elmos caídos, lanças quebradas, carroças
## queimadas, um cavalo morto, estandartes rasgados, uma vala comum com cruzes
## de galho e manchas de terra queimada sem grama. Os corvos levantam voo
## quando Aren chega perto. Tudo fora da estrada e dos lugares do capítulo.
extends RefCounted

const LowPoly := preload("res://world/props/lowpoly.gd")
const Props := preload("res://world/stream/cinzas_props.gd")

const M_WOOD := 3
const M_METAL := 2
const M_CLOTH := 12
const M_DARK := 9
const M_STONE := 2

## Áreas onde não pôr nada (estrada, soldado, capela, abrigo, lagoa, bosque, platô).
const KEEP_OUT := [Rect2(-2.6, 9.0, 5.2, 28.0), Rect2(3.5, 11.5, 4.5, 4.5), Rect2(6.5, 25.5, 7.5, 7.5),
	Rect2(-9.5, 8.0, 7.5, 5.5), Rect2(12.0, 13.0, 14.0, 12.0), Rect2(-31.0, 14.0, 18.0, 16.0), Rect2(20.0, 12.0, 20.0, 20.0)]

static func _free(p: Vector2) -> bool:
	for r in KEEP_OUT:
		if (r as Rect2).has_point(p):
			return false
	return true

## Monta tudo em `root`; devolve as manchas queimadas (a grama as evita).
static func build(root: Node3D, area: Rect2, seed: int) -> Array[Rect2]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var scorch: Array[Rect2] = []
	# manchas de terra queimada
	for i in 7:
		var c := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		if not _free(c):
			continue
		var r := rng.randf_range(1.4, 2.6)
		_crater(root, c, r, rng)
		# a grama só some dentro da cratera (a borda fica coberta de capim)
		scorch.append(Rect2(c - Vector2(r, r) * 0.6, Vector2(r, r) * 1.2))
		# no meio da queimada, uma carroça carbonizada
		if rng.randf() < 0.5:
			_burnt_cart(root, c, rng)
	# flechas cravadas, em grupos (uma saraivada que caiu aqui)
	for g in 9:
		var c := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		if not _free(c):
			continue
		var tilt := Vector3(rng.randf_range(-0.5, -0.3), rng.randf_range(-0.3, 0.3), 0.0)
		for k in rng.randi_range(5, 11):
			var q := c + Vector2(rng.randf_range(-1.6, 1.6), rng.randf_range(-1.2, 1.2))
			var a := Props._mesh(root, Props._box_mesh(Vector3(0.025, 0.75, 0.025), Color(0.42, 0.34, 0.24)), Vector3(q.x, 0.3, q.y), M_WOOD)
			a.rotation = tilt + Vector3(rng.randf_range(-0.12, 0.12), 0.0, rng.randf_range(-0.12, 0.12))
			var fl := Props._mesh(root, Props._box_mesh(Vector3(0.09, 0.12, 0.01), Color(0.75, 0.72, 0.66)), a.position + a.basis.y * 0.36, M_CLOTH)
			fl.rotation = a.rotation
	# escudos, elmos e lanças quebradas pelo chão
	for i in 26:
		var q := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		if not _free(q):
			continue
		var roll := rng.randf()
		if roll < 0.4:
			var sh := MeshInstance3D.new()
			var sm := CylinderMesh.new()
			sm.top_radius = 0.38
			sm.bottom_radius = 0.38
			sm.height = 0.05
			sm.radial_segments = 10
			var smat := StandardMaterial3D.new()
			# escudo redondo de tábuas caído (antes um disco liso cinza que, no
			# meio do capim, parecia um losango boiando): madeira pintada e
			# gasta, aro de ferro e o umbo no meio, meio afundado na terra
			smat.albedo_color = [Color(0.42, 0.16, 0.12), Color(0.4, 0.32, 0.22), Color(0.24, 0.27, 0.32)][rng.randi() % 3].darkened(rng.randf_range(0.1, 0.35))
			smat.roughness = 1.0
			sm.material = smat
			sh.mesh = sm
			sh.position = Vector3(q.x, 0.0, q.y)
			var rim := MeshInstance3D.new()
			var rm := TorusMesh.new()
			rm.inner_radius = 0.35
			rm.outer_radius = 0.4
			rm.rings = 12
			var rmat := StandardMaterial3D.new()
			rmat.albedo_color = Color(0.3, 0.29, 0.28)
			rm.material = rmat
			rim.mesh = rm
			rim.scale = Vector3(1, 0.6, 1)
			rim.set_meta("ascii_material", M_METAL)
			sh.add_child(rim)
			var boss := MeshInstance3D.new()
			var bmm := SphereMesh.new()
			bmm.radius = 0.09
			bmm.height = 0.09
			bmm.is_hemisphere = true
			bmm.material = rmat
			boss.mesh = bmm
			boss.position.y = 0.025
			boss.set_meta("ascii_material", M_METAL)
			sh.add_child(boss)
			sh.rotation = Vector3(rng.randf_range(-0.35, 0.35), rng.randf() * TAU, rng.randf_range(-0.35, 0.35))
			sh.set_meta("ascii_material", M_CLOTH)
			root.add_child(sh)
		elif roll < 0.65:
			var hm := Props._mesh(root, LowPoly.rock(0.18, Color(0.4, 0.41, 0.44), rng.randi(), 0.6), Vector3(q.x, 0.08, q.y), M_METAL)
			hm.scale = Vector3(1.0, 0.8, 1.1)
		else:
			var sp := Props._mesh(root, Props._box_mesh(Vector3(0.04, 0.04, rng.randf_range(1.2, 2.2)), Color(0.36, 0.28, 0.2)), Vector3(q.x, 0.04, q.y), M_WOOD, rng.randf() * TAU)
			sp.rotation.x = rng.randf_range(-0.05, 0.05)
	# estandartes rasgados em mastros cravados
	for i in 3:
		var q := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		if not _free(q):
			continue
		var pole := Props._mesh(root, Props._box_mesh(Vector3(0.08, 2.6, 0.08), Color(0.3, 0.22, 0.15)), Vector3(q.x, 1.2, q.y), M_WOOD)
		pole.rotation.z = rng.randf_range(-0.25, 0.25)
		var flag := Props._mesh(root, Props._box_mesh(Vector3(0.6, 0.7, 0.03), Color(0.42, 0.14, 0.12)), Vector3(q.x + 0.32, 2.15, q.y), M_CLOTH)
		flag.rotation.z = pole.rotation.z + rng.randf_range(-0.2, 0.2)
		Props._solid(root, Vector3(q.x, 1.2, q.y), Vector3(0.2, 2.4, 0.2))
	# o cavalo morto (perto da estrada, mas fora dela)
	_horse(root, Vector2(-5.5, 24.5), rng)
	# vala comum com cruzes de galho, a oeste
	_mass_grave(root, Vector2(-10.0, 31.0), rng)
	# a trincheira rasa que cortava o campo de leste a oeste, com a paliçada
	# de estacas quebradas na frente (virada para o sul, de onde vinham)
	var trench := _trench(root, Vector2(-13.5, 18.2), Vector2(12.0, 16.4), rng)
	scorch.append_array(trench)
	# ossos e armas enferrujadas espalhados (o que ninguém recolheu)
	for i in 22:
		var q := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		if not _free(q):
			continue
		var roll := rng.randf()
		if roll < 0.35:
			_bones(root, q, rng)
		elif roll < 0.7:
			# espada enferrujada cravada ou caída
			var stuck := rng.randf() < 0.5
			var sw := Props._mesh(root, Props._box_mesh(Vector3(0.07, 0.9, 0.02), Color(0.42, 0.3, 0.22)), Vector3(q.x, 0.35 if stuck else 0.03, q.y), M_METAL, rng.randf() * TAU)
			if stuck:
				sw.rotation.z = rng.randf_range(-0.4, 0.4)
				Props._mesh(root, Props._box_mesh(Vector3(0.26, 0.05, 0.05), Color(0.36, 0.26, 0.18)), Vector3(q.x, 0.78, q.y), M_METAL, sw.rotation.y)
			else:
				sw.rotation.x = PI * 0.5
		else:
			# elmo meio enterrado
			var hm := Props._mesh(root, LowPoly.drums(0.17, 0.2, Color(0.4, 0.33, 0.27), rng.randi(), 8), Vector3(q.x, 0.05, q.y), M_METAL)
			hm.rotation = Vector3(rng.randf_range(0.3, 1.0), rng.randf() * TAU, 0)
	# esqueleto de cavalo perto da vala
	_horse_bones(root, Vector2(-15.0, 27.5), rng)
	return scorch

## Trincheira rasa de a até b: vala de terra escura com barro no fundo, a
## terra jogada para fora formando um parapeito baixo, e as estacas da
## paliçada (muitas quebradas) na frente. Devolve as áreas sem grama.
static func _trench(root: Node3D, a: Vector2, b: Vector2, rng: RandomNumberGenerator) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var d := (b - a)
	var length := d.length()
	var dir := d / length
	var side := Vector2(-dir.y, dir.x)
	var n := int(length / 1.2)
	for i in n:
		var t := (i + 0.5) / n
		var c := a.lerp(b, t) + side * sin(t * 9.0) * 0.4
		if not _free(c):
			continue
		var ang := -atan2(dir.y, dir.x)
		# fundo de barro
		Props._mesh(root, Props._box_mesh(Vector3(1.35, 0.03, 1.1), Color(0.24, 0.18, 0.13)), Vector3(c.x, 0.0, c.y), M_STONE, ang)
		# parapeito de terra dos dois lados (torrões)
		for sgn in [-1.0, 1.0]:
			var q: Vector2 = c + side * sgn * 0.85
			var cl := Props._mesh(root, LowPoly.rock(rng.randf_range(0.3, 0.45), Color(0.4, 0.31, 0.22).lerp(Color(0.32, 0.3, 0.26), rng.randf()), rng.randi(), 0.45), Vector3(q.x, 0.05, q.y), M_STONE)
			cl.scale = Vector3(1.6, 0.6, 1.0)
			cl.rotation.y = rng.randf() * TAU
		# estaca da paliçada na frente (sul), muitas quebradas e tortas
		if rng.randf() < 0.75:
			var sq: Vector2 = c - side * 1.6 + dir * rng.randf_range(-0.3, 0.3)
			var h := rng.randf_range(0.5, 1.5) if rng.randf() < 0.6 else rng.randf_range(0.2, 0.5)
			var stake := Props._mesh(root, LowPoly.drums(0.06, h, Color(0.38, 0.28, 0.18).darkened(rng.randf() * 0.3), rng.randi(), 5), Vector3(sq.x, h * 0.45, sq.y), M_WOOD)
			stake.rotation = Vector3(rng.randf_range(-0.5, -0.2), 0, rng.randf_range(-0.3, 0.3)).rotated(Vector3.UP, ang)
		out.append(Rect2(c - Vector2(0.6, 0.6), Vector2(1.2, 1.2)))
	return out

## Ossos (costelas e um crânio) quase cobertos pelo capim.
static func _bones(root: Node3D, c: Vector2, rng: RandomNumberGenerator) -> void:
	var bone := Color(0.82, 0.78, 0.68)
	for k in rng.randi_range(2, 4):
		var b := Props._mesh(root, Props._box_mesh(Vector3(0.38, 0.03, 0.035), bone.darkened(rng.randf() * 0.2)), Vector3(c.x + rng.randf_range(-0.3, 0.3), 0.03, c.y + rng.randf_range(-0.3, 0.3)), M_STONE, rng.randf() * TAU)
		b.rotation.z = rng.randf_range(-0.2, 0.2)
	if rng.randf() < 0.5:
		Props._mesh(root, LowPoly.rock(0.1, bone, rng.randi(), 0.85), Vector3(c.x + 0.25, 0.07, c.y - 0.2), M_STONE)

## Esqueleto de cavalo: espinha, costelas em arco, crânio comprido.
static func _horse_bones(root: Node3D, c: Vector2, rng: RandomNumberGenerator) -> void:
	var bone := Color(0.8, 0.76, 0.66)
	Props._mesh(root, Props._box_mesh(Vector3(1.6, 0.06, 0.06), bone), Vector3(c.x, 0.08, c.y), M_STONE, 0.3)
	for k in 7:
		var x := -0.6 + k * 0.18
		var rib := Props._mesh(root, Props._box_mesh(Vector3(0.04, 0.04, 0.55), bone.darkened(rng.randf() * 0.15)), Vector3(c.x + x * cos(0.3), 0.12, c.y - x * sin(0.3)), M_STONE, 0.3)
		rib.rotation.x = 0.4
	var sk := Props._mesh(root, Props._box_mesh(Vector3(0.5, 0.12, 0.16), bone), Vector3(c.x + 1.0 * cos(0.3), 0.08, c.y - 1.0 * sin(0.3)), M_STONE, 0.6)
	sk.rotation.z = 0.15

const WATER_SHADER := preload("res://world/props/water.gdshader")

## Cratera de uma bala de pedra / queimada antiga (no lugar da mancha preta, que
## o filtro lia como um buraco no mundo): fundo de lama escura com textura,
## anel de terra revirada e torrões em volta, e uma poça parada no fundo que
## reflete o céu (material de poça). Às vezes, sem água: só lama e cinza.
static func _crater(root: Node3D, c: Vector2, r: float, rng: RandomNumberGenerator) -> void:
	var sq := rng.randf_range(0.65, 1.0)
	var rot := rng.randf() * TAU
	var mud := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r * 0.92
	cm.height = 0.05
	cm.radial_segments = 14
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 0.23, 0.16)
	m.roughness = 0.95
	cm.material = m
	mud.mesh = cm
	mud.position = Vector3(c.x, 0.0, c.y)
	mud.scale = Vector3(1.0, 1.0, sq)
	mud.rotation.y = rot
	mud.set_meta("ascii_material", M_STONE)
	root.add_child(mud)
	# anel de terra revirada: torrões de terra e cinza em volta da borda
	var n := int(r * 4.5)
	for k in n:
		var a := k * TAU / n + rng.randf_range(-0.2, 0.2)
		var rr := r * rng.randf_range(0.88, 1.12)
		var lp := Vector2(cos(a) * rr, sin(a) * rr * sq).rotated(-rot)
		var sz := rng.randf_range(0.18, 0.42)
		var col := Color(0.44, 0.34, 0.24).lerp(Color(0.42, 0.4, 0.37), rng.randf())
		var clod := Props._mesh(root, LowPoly.rock(sz, col, rng.randi(), 0.55), Vector3(c.x + lp.x, sz * 0.15, c.y + lp.y), M_STONE)
		clod.rotation.y = rng.randf() * TAU
	# a poça no fundo (água parada que reflete o céu e a lua)
	if rng.randf() < 0.7:
		var pw := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = r * rng.randf_range(0.35, 0.6)
		pm.bottom_radius = pm.top_radius
		pm.height = 0.01
		pm.radial_segments = 12
		pw.mesh = pm
		var sm := ShaderMaterial.new()
		sm.shader = WATER_SHADER
		sm.set_shader_parameter("flow", Vector2.ZERO)
		sm.set_shader_parameter("sparkle_density", 0.1)
		pw.material_override = sm
		pw.position = Vector3(c.x + rng.randf_range(-0.3, 0.3), 0.04, c.y + rng.randf_range(-0.3, 0.3))
		pw.scale = Vector3(1.0, 1.0, sq * rng.randf_range(0.7, 1.0))
		pw.rotation.y = rot
		pw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pw.set_meta("ascii_material", 22)
		pw.set_meta("raio", pm.top_radius)
		pw.add_to_group("poca")
		root.add_child(pw)

static func _burnt_cart(root: Node3D, c: Vector2, rng: RandomNumberGenerator) -> void:
	var rot := rng.randf() * TAU
	var bed := Props._mesh(root, LowPoly.planks(Vector3(2.2, 0.1, 1.3), Color(0.2, 0.15, 0.11), rng.randi()), Vector3(c.x, 0.35, c.y), M_WOOD, rot)
	bed.rotation.z = 0.35
	var wheel := Props._mesh(root, Props._box_mesh(Vector3(0.9, 0.9, 0.08), Color(0.18, 0.13, 0.1)), Vector3(c.x + 0.6, 0.45, c.y + 0.7), M_WOOD, rot)
	wheel.rotation.x = 0.2
	Props._solid(root, Vector3(c.x, 0.4, c.y), Vector3(2.0, 0.8, 1.2), rot)

static func _horse(root: Node3D, c: Vector2, rng: RandomNumberGenerator) -> void:
	var coat := Color(0.28, 0.2, 0.14)
	var body := Props._mesh(root, LowPoly.rock(0.75, coat, 7001, 0.5), Vector3(c.x, 0.4, c.y), M_STONE)
	body.scale = Vector3(1.7, 0.7, 0.9)
	var neck := Props._mesh(root, Props._box_mesh(Vector3(0.9, 0.3, 0.32), coat), Vector3(c.x + 1.4, 0.25, c.y + 0.4), M_STONE, 0.5)
	neck.rotation.z = -0.15
	Props._mesh(root, Props._box_mesh(Vector3(0.55, 0.28, 0.3), coat.darkened(0.1)), Vector3(c.x + 1.9, 0.16, c.y + 0.75), M_STONE, 0.8)
	for k in 4:
		var leg := Props._mesh(root, Props._box_mesh(Vector3(0.12, 0.12, 0.9), coat.darkened(0.2)), Vector3(c.x - 0.6 + k * 0.4, 0.2, c.y - 0.7 - (k % 2) * 0.2), M_STONE, rng.randf_range(-0.4, 0.4))
		leg.rotation.x = 0.3
	# a sela ainda presa
	Props._mesh(root, Props._box_mesh(Vector3(0.6, 0.12, 0.55), Color(0.35, 0.16, 0.1)), Vector3(c.x, 0.78, c.y), M_CLOTH, 0.1)
	Props._solid(root, Vector3(c.x, 0.4, c.y), Vector3(2.6, 0.8, 1.6))

static func _mass_grave(root: Node3D, c: Vector2, rng: RandomNumberGenerator) -> void:
	var mound := Props._mesh(root, LowPoly.rock(1.6, Color(0.2, 0.16, 0.12), 7101, 0.85), Vector3(c.x, -0.1, c.y), M_STONE)
	mound.scale = Vector3(2.6, 0.35, 0.9)
	Props._solid(root, Vector3(c.x, 0.15, c.y), Vector3(8.0, 0.3, 2.6))
	for k in 7:
		var q := c + Vector2(-3.4 + k * 1.1, -1.5 + rng.randf_range(-0.15, 0.15))
		var tilt := rng.randf_range(-0.2, 0.2)
		var post := Props._mesh(root, Props._box_mesh(Vector3(0.07, 0.9, 0.07), Color(0.34, 0.26, 0.18)), Vector3(q.x, 0.45, q.y), M_WOOD)
		post.rotation.z = tilt
		var bar := Props._mesh(root, Props._box_mesh(Vector3(0.45, 0.06, 0.06), Color(0.34, 0.26, 0.18)), Vector3(q.x, 0.65, q.y), M_WOOD)
		bar.rotation.z = tilt
