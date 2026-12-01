## Porto Velho com gente (Cap. 4; texto em narrative/ink/cap4_porto.ink).
## Ao norte dos armazéns, o bairro dos pescadores: casas baixas, bancas de
## peixe, redes secando, o braseiro (descanso e atributos), a peixeira, as
## crianças que brincam de cruzada, os operários de Tovan levantando a casa
## nova; na entrada dos túneis (o caminho de Halven), dois desertores; na beira
## do cais, o barco afundado com o pote de barro.
extends RefCounted

const Gen := preload("res://world/stream/terrain_gen.gd")
const LowPoly := preload("res://world/props/lowpoly.gd")
const Props := preload("res://world/stream/cinzas_props.gd")
const Interactable := preload("res://world/props/interactable.gd")
const LightBeacon := preload("res://world/props/light_beacon.gd")

const BAIRRO := Vector2(446.0, -44.0)
const CASA_NOVA := Vector2(468.5, -42.0)
const MADEIRA := Vector2(461.0, -38.5)
const BARCO := Vector2(417.0, -9.6)
const WALL := Color(0.6, 0.56, 0.48)
const ROOF := Color(0.42, 0.24, 0.18)
const WOOD := Color(0.36, 0.27, 0.18)

static func _civ(c: Color, hat := false) -> Dictionary:
	return {"material": 24, "elmo": "chapeu" if hat else "nenhum", "cruz": false, "carta": false, "escudo_costas": false, "capa": false, "ombreiras": false,
		"cores": {"WHITE": c, "MAIL": c.darkened(0.2), "PLATE": c.darkened(0.4)}}

static func npcs() -> Array:
	var b := BAIRRO
	var kid := _civ(Color(0.44, 0.22, 0.2))
	return [
		{"nome": "Peixeira", "p": b + Vector2(-6.0, 1.8), "rot": 0.4, "knot": "cap4_peixeira", "prompt": "falar com a peixeira", "look": _civ(Color(0.3, 0.36, 0.42)), "rotina": [Vector2(435.0, -45.6), 6.0, 19.0]},
		{"nome": "MeninoCruzado", "p": b + Vector2(4.5, 3.0), "rot": -0.8, "knot": "cap4_criancas", "prompt": "olhar a brincadeira", "look": kid, "escala": 0.66, "rotina": [Vector2(450.0, -48.4), 8.0, 19.0]},
		{"nome": "Crianca2", "p": b + Vector2(6.0, 4.2), "rot": 2.2, "knot": "", "prompt": "", "look": _civ(Color(0.3, 0.34, 0.4)), "escala": 0.62, "rotina": [Vector2(450.6, -48.4), 8.0, 19.0]},
		{"nome": "Crianca3", "p": b + Vector2(3.4, 4.6), "rot": 1.2, "knot": "", "prompt": "", "look": _civ(Color(0.36, 0.32, 0.22)), "escala": 0.6, "rotina": [Vector2(449.4, -48.4), 8.0, 19.0]},
		{"nome": "Operario", "p": MADEIRA + Vector2(1.6, 1.4), "rot": 0.0, "knot": "cap4_operarios", "prompt": "falar com os operários", "look": _civ(Color(0.32, 0.28, 0.22), true), "vai": [MADEIRA + Vector2(1.6, 1.4), CASA_NOVA + Vector2(-2.8, 0.4)], "rotina": [Vector2(457.0, -45.8), 7.0, 18.0]},
		{"nome": "Operario2", "p": MADEIRA + Vector2(0.2, 1.8), "rot": 0.0, "knot": "cap4_operarios", "prompt": "falar com os operários", "look": _civ(Color(0.28, 0.3, 0.26)), "vai": [MADEIRA + Vector2(0.2, 1.8), CASA_NOVA + Vector2(-2.8, 1.6)], "rotina": [Vector2(457.6, -45.8), 7.0, 18.0]},
	]

static func enemies() -> Array:
	return [
		{"nome": "SaqueadorPorto0", "p": Vector2(474.0, -50.5)},
		{"nome": "SaqueadorPorto1", "p": Vector2(479.0, -49.0)},
	]

static func places() -> Array:
	return [{"id": "bairro", "nome": "O bairro dos pescadores", "p": BAIRRO}]

# ------------------------------------------------------------------ montagem (thread)

static func build(root: Node3D, r: Rect2) -> void:
	if r.has_point(BAIRRO):
		_bairro(root)
	if r.has_point(CASA_NOVA):
		_casa_nova(root)
	if r.has_point(BARCO):
		_barco(root)

static func _interact(root: Node3D, knot: String, prompt: String, at: Vector3, reach := 1.6) -> void:
	var it := Node3D.new()
	it.set_script(Interactable)
	it.name = "Ver_" + knot
	it.knot = knot
	it.prompt = prompt
	it.reach = reach
	it.once = false
	it.position = at
	root.add_child(it)

static func _bairro(root: Node3D) -> void:
	var b := BAIRRO
	var rng := RandomNumberGenerator.new()
	rng.seed = 8101
	# casas baixas de pedra caiada, com luz nas janelas
	for c in [Vector2(-11.0, -4.0), Vector2(-3.5, -7.5), Vector2(4.0, -7.0), Vector2(11.0, -4.5)]:
		var q: Vector2 = b + c
		var w := rng.randf_range(3.6, 4.6)
		var d := rng.randf_range(3.0, 3.6)
		var h := rng.randf_range(2.4, 3.0)
		Props._mesh(root, LowPoly.masonry(Vector3(w, h, d), WALL.darkened(rng.randf_range(0.0, 0.12)), rng.randi()), Vector3(q.x, h * 0.5 - 0.1, q.y), 11)
		Props._mesh(root, LowPoly.gable_roof(Vector3(w, 1.3, d), ROOF.darkened(rng.randf_range(0.0, 0.2)), rng.randi()), Vector3(q.x, h + 0.6, q.y), 12)
		Props._solid(root, Vector3(q.x, h * 0.5, q.y), Vector3(w, h, d))
		var lb := Node3D.new()
		lb.set_script(LightBeacon)
		lb.owner_id = "bairro_%d" % int(c.x)
		lb.known = true
		lb.energy = 0.3
		lb.light_range = 3.0
		lb.position = Vector3(q.x, 1.3, q.y + d * 0.5 + 0.3)
		root.add_child(lb)
	# a banca da peixeira: tábua sobre barris, peixes, um toldo
	var st := b + Vector2(-6.0, 0.4)
	for sx in [-0.8, 0.8]:
		Props._mesh(root, LowPoly.drums(0.28, 0.7, WOOD, 8110 + int(sx * 10), 8), Vector3(st.x + sx, 0.35, st.y), 3)
	Props._mesh(root, LowPoly.planks(Vector3(2.2, 0.08, 0.8), WOOD.lightened(0.05), 8112), Vector3(st.x, 0.75, st.y), 3)
	for k in 5:
		var f := Props._mesh(root, Props._box_mesh(Vector3(0.32, 0.06, 0.1), Color(0.6, 0.62, 0.64)), Vector3(st.x - 0.8 + k * 0.4, 0.82, st.y + rng.randf_range(-0.2, 0.2)), 8, rng.randf_range(-0.4, 0.4))
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Props._mesh(root, Props._box_mesh(Vector3(2.6, 0.04, 1.4), Color(0.5, 0.26, 0.2)), Vector3(st.x, 2.0, st.y - 0.2), 12)
	Props._solid(root, Vector3(st.x, 0.4, st.y), Vector3(2.2, 0.8, 0.8))
	# redes secando num varal
	var rd := b + Vector2(-1.0, -3.2)
	for sx in [-1.6, 1.6]:
		Props._mesh(root, Props._box_mesh(Vector3(0.08, 1.8, 0.08), WOOD), Vector3(rd.x + sx, 0.9, rd.y), 3)
	var net := Props._mesh(root, Props._box_mesh(Vector3(3.0, 1.0, 0.03), Color(0.42, 0.4, 0.34)), Vector3(rd.x, 1.2, rd.y), 12)
	net.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# o braseiro dos pescadores: descanso e atributos
	var fp := b + Vector2(0.5, 1.5)
	Props._mesh(root, LowPoly.drums(0.45, 0.5, Color(0.28, 0.27, 0.26), 8120, 8), Vector3(fp.x, 0.25, fp.y), 2)
	for i in 3:
		var e := Props._mesh(root, Props._box_mesh(Vector3(0.12, 0.07, 0.12), Color(1.0, 0.45, 0.15)), Vector3(fp.x + 0.12 * (i - 1), 0.53, fp.y + 0.06 * i), 17)
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Props._solid(root, Vector3(fp.x, 0.25, fp.y), Vector3(0.9, 0.5, 0.9))
	var fire := OmniLight3D.new()
	fire.light_color = Color(1.0, 0.55, 0.25)
	fire.light_energy = 0.6
	fire.omni_range = 5.0
	fire.position = Vector3(fp.x, 0.9, fp.y)
	root.add_child(fire)
	var rp := Node3D.new()
	rp.set_script(load("res://world/props/rest_point.gd"))
	rp.name = "DescansoPorto"
	rp.position = Vector3(fp.x, 0.0, fp.y)
	root.add_child(rp)
	Sound.add_point.call_deferred(root, "fogo", Vector3(fp.x, 0.3, fp.y), 0.4)

## A casa nova: estrutura de madeira levantada pela metade, o monte de vigas.
static func _casa_nova(root: Node3D) -> void:
	var c := CASA_NOVA
	for sx in [-2.0, 2.0]:
		for sz in [-1.6, 1.6]:
			Props._mesh(root, Props._box_mesh(Vector3(0.16, 2.6, 0.16), WOOD.lightened(0.1)), Vector3(c.x + sx, 1.3, c.y + sz), 3)
			Props._solid(root, Vector3(c.x + sx, 1.3, c.y + sz), Vector3(0.2, 2.6, 0.2))
	for sz in [-1.6, 1.6]:
		Props._mesh(root, Props._box_mesh(Vector3(4.2, 0.14, 0.14), WOOD.lightened(0.1)), Vector3(c.x, 2.55, c.y + sz), 3)
	Props._mesh(root, LowPoly.planks(Vector3(4.0, 1.0, 0.12), WOOD.lightened(0.08), 8201), Vector3(c.x, 0.5, c.y - 1.6), 3)
	Props._solid(root, Vector3(c.x, 0.5, c.y - 1.6), Vector3(4.0, 1.0, 0.15))
	var m := MADEIRA
	for k in 5:
		var v := Props._mesh(root, Props._box_mesh(Vector3(3.0, 0.16, 0.18), WOOD.darkened(0.05 * k)), Vector3(m.x, 0.1 + (k / 2) * 0.17, m.y - 0.6 + (k % 3) * 0.2), 3)
		v.rotation.y = 0.05 * k

## O barco afundado na beira do cais, com o pote de barro no banco.
static func _barco(root: Node3D) -> void:
	var c := BARCO
	var hull := Props._mesh(root, LowPoly.planks(Vector3(1.4, 0.6, 3.2), WOOD.darkened(0.25), 8301), Vector3(c.x, -0.5, c.y), 3, 0.3)
	hull.rotation.x = -0.35
	Props._mesh(root, LowPoly.drums(0.14, 0.24, Color(0.5, 0.34, 0.24), 8302, 8), Vector3(c.x + 0.2, -0.05, c.y - 1.1), 16)
	_interact(root, "cap4_barco", "olhar o barco afundado", Vector3(c.x + 0.2, 0.6, c.y - 2.0), 1.8)
