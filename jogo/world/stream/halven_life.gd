## Halven com sinais de vida (roteiro §18: "Aren encontra sinais de que alguém
## continua vivendo ali"; texto em narrative/ink/cap5_halven.ink).
##   - no degrau seco do altar, o canto de Edran: a cama com o cobertor dobrado
##     em quatro, a tigela de pão, a caneca virada, o hábito secando num varal,
##     os livros de registro abertos secando nas pedras, o balde de tirar água,
##     o fogareiro (descanso);
##   - na porta, a mulher que deixa pão (vem dos túneis de Porto Velho, deixa o
##     cesto na soleira e volta) e o cesto coberto com pano.
extends RefCounted

const Gen := preload("res://world/stream/terrain_gen.gd")
const LowPoly := preload("res://world/props/lowpoly.gd")
const Props := preload("res://world/stream/cinzas_props.gd")
const Interactable := preload("res://world/props/interactable.gd")
const Halven := preload("res://world/stream/halven.gd")

const STEP_Y := 0.3                       # topo do degrau seco do altar
const PORTA := Vector2(450.0, -52.4)      # soleira, do lado de fora
const TUNEL := Vector2(474.0, -51.5)      # de onde a mulher vem
const WOOD := Color(0.34, 0.26, 0.18)

static func _civ(c: Color) -> Dictionary:
	return {"material": 24, "elmo": "nenhum", "cruz": false, "carta": false, "escudo_costas": false, "capa": false, "ombreiras": false,
		"cores": {"WHITE": c, "MAIL": c.darkened(0.2), "PLATE": c.darkened(0.4)}}

static func npcs() -> Array:
	return [
		{"nome": "MulherDoPao", "p": PORTA + Vector2(2.0, 1.4), "rot": 0.0, "knot": "cap5_padeira", "prompt": "falar com a mulher do pão",
			"look": _civ(Color(0.46, 0.38, 0.3)), "vai": [PORTA + Vector2(2.0, 1.4), TUNEL],
			# só de manhã: deixa o pão e volta para Porto Velho pelos túneis
			"rotina": [TUNEL, 6.0, 14.0]},
	]

static func build(root: Node3D, r: Rect2) -> void:
	if r.has_point(Halven.ALTAR):
		_canto(root)
	if r.has_point(PORTA):
		_porta(root)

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

## O canto onde Edran vive, no degrau seco.
static func _canto(root: Node3D) -> void:
	var a := Halven.ALTAR
	var y := STEP_Y
	var rng := RandomNumberGenerator.new()
	rng.seed = 5501
	# a cama (Halven já põe o estrado): cobertor dobrado em quatro, travesseiro de saco
	var bed := a + Vector2(-3.2, 0.6)
	Props._mesh(root, Props._box_mesh(Vector3(0.6, 0.12, 0.45), Color(0.36, 0.34, 0.26)), Vector3(bed.x + 0.4, y + 0.2, bed.y), 12)
	Props._mesh(root, Props._box_mesh(Vector3(0.45, 0.1, 0.3), Color(0.7, 0.66, 0.54)), Vector3(bed.x - 0.6, y + 0.18, bed.y), 12)
	# tigela de pão e a caneca virada para baixo (para a cinza não entrar)
	var bw := a + Vector2(-1.9, 1.3)
	Props._mesh(root, LowPoly.drums(0.16, 0.08, Color(0.5, 0.36, 0.24), 5502, 8), Vector3(bw.x, y + 0.04, bw.y), 3)
	Props._mesh(root, LowPoly.rock(0.08, Color(0.62, 0.46, 0.26), 5503, 0.6), Vector3(bw.x, y + 0.1, bw.y), 12)
	Props._mesh(root, LowPoly.drums(0.06, 0.12, Color(0.4, 0.4, 0.42), 5504, 6), Vector3(bw.x + 0.32, y + 0.06, bw.y + 0.1), 8)
	# o hábito secando num varal entre dois paus, atrás da cama
	var vr := a + Vector2(-3.4, -1.4)
	for sx in [-1.0, 1.0]:
		Props._mesh(root, Props._box_mesh(Vector3(0.06, 1.7, 0.06), WOOD), Vector3(vr.x + sx, y + 0.85, vr.y), 3)
	Props._mesh(root, Props._box_mesh(Vector3(2.0, 0.03, 0.03), WOOD.lightened(0.2)), Vector3(vr.x, y + 1.65, vr.y), 3)
	var robe := Props._mesh(root, Props._box_mesh(Vector3(0.7, 1.1, 0.05), Color(0.16, 0.15, 0.16)), Vector3(vr.x - 0.25, y + 1.1, vr.y), 12)
	robe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cloth := Props._mesh(root, Props._box_mesh(Vector3(0.45, 0.5, 0.04), Color(0.7, 0.68, 0.6)), Vector3(vr.x + 0.55, y + 1.38, vr.y), 12)
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# os livros de registro abertos, secando nas pedras (duas metades cada)
	var lv := a + Vector2(1.8, 1.0)
	for k in 4:
		var q := lv + Vector2(k * 0.55 - 0.8, rng.randf_range(-0.25, 0.25))
		var rot := rng.randf_range(-0.3, 0.3)
		var bk := Props._mesh(root, Props._box_mesh(Vector3(0.46, 0.03, 0.32), Color(0.84, 0.8, 0.68).darkened(rng.randf_range(0.0, 0.2))), Vector3(q.x, y + 0.02, q.y), 12, rot)
		var spine := MeshInstance3D.new()
		spine.mesh = Props._box_mesh(Vector3(0.03, 0.05, 0.32), Color(0.4, 0.2, 0.14))
		spine.set_meta("ascii_material", 12)
		bk.add_child(spine)
	_interact(root, "cap5_livros", "olhar os livros secando", Vector3(lv.x, y + 0.9, lv.y), 1.7)
	_interact(root, "cap5_cama", "olhar a cama de palha", Vector3(bed.x, y + 0.9, bed.y), 1.6)
	# o balde de tirar água, na beira do degrau, e a corda
	var bd := a + Vector2(3.6, 1.8)
	Props._mesh(root, LowPoly.drums(0.2, 0.32, WOOD.darkened(0.1), 5505, 8), Vector3(bd.x, y + 0.16, bd.y), 3)
	# o fogareiro de Edran: brasa num prato de pedra (descanso)
	var fg := a + Vector2(3.0, 0.4)
	for i in 3:
		var e := Props._mesh(root, Props._box_mesh(Vector3(0.1, 0.06, 0.1), Color(1.0, 0.45, 0.15)), Vector3(fg.x + 0.1 * (i - 1), y + 0.22, fg.y + 0.05 * i), 17)
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fire := OmniLight3D.new()
	fire.light_color = Color(1.0, 0.55, 0.25)
	fire.light_energy = 0.35
	fire.omni_range = 3.5
	fire.position = Vector3(fg.x, y + 0.6, fg.y)
	root.add_child(fire)
	var rp := Node3D.new()
	rp.set_script(load("res://world/props/rest_point.gd"))
	rp.name = "DescansoHalven"
	rp.position = Vector3(fg.x, y, fg.y)
	root.add_child(rp)
	Sound.add_point.call_deferred(root, "fogo", Vector3(fg.x, y + 0.2, fg.y), 0.25)

## A porta: o cesto de pão coberto com pano na soleira.
static func _porta(root: Node3D) -> void:
	var p := PORTA + Vector2(0.9, 0.0)
	var gy := Gen.height(p.x, p.y)
	Props._mesh(root, LowPoly.drums(0.24, 0.22, Color(0.56, 0.42, 0.24), 5510, 8), Vector3(p.x, gy + 0.11, p.y), 3)
	Props._mesh(root, Props._box_mesh(Vector3(0.5, 0.03, 0.5), Color(0.78, 0.74, 0.64)), Vector3(p.x, gy + 0.24, p.y), 12, 0.3)
