## A costa de Salmar com gente trabalhando (roteiro §20: "pequenas aldeias de
## pescadores, praias rochosas"; texto em narrative/ink/cap6_costa.ink). Além
## das quatro pessoas que conhecem Mara (salmar.gd):
##   - o velho que remenda rede sentado na praia, com o braseiro (descanso);
##   - a mulher que salga peixe no varal de secar;
##   - duas crianças correndo na beira da água;
##   - o pescador que leva o cesto dos barcos até a vila e volta;
##   - um barco ancorado no mar, balançando; covos empilhados.
extends RefCounted

const Gen := preload("res://world/stream/terrain_gen.gd")
const LowPoly := preload("res://world/props/lowpoly.gd")
const Props := preload("res://world/stream/cinzas_props.gd")
const Interactable := preload("res://world/props/interactable.gd")

const REDES := Vector2(432.0, -155.0)     # o velho e o braseiro
const VARAL := Vector2(428.0, -146.5)     # o varal de peixe
const BARCO_MAR := Vector2(457.0, -178.0)
const WOOD := Color(0.4, 0.31, 0.21)

static func _civ(c: Color, hat := false) -> Dictionary:
	return {"material": 24, "elmo": "chapeu" if hat else "nenhum", "cruz": false, "carta": false, "escudo_costas": false, "capa": false, "ombreiras": false,
		"cores": {"WHITE": c, "MAIL": c.darkened(0.2), "PLATE": c.darkened(0.4)}}

static func npcs() -> Array:
	return [
		{"nome": "Remendeiro", "p": REDES + Vector2(1.2, 0.6), "rot": -0.6, "knot": "cap6_remendeiro", "prompt": "falar com o velho das redes", "look": _civ(Color(0.32, 0.34, 0.36), true), "rotina": [Vector2(434.0, -144.6), 7.0, 22.0]},
		{"nome": "Salgadeira", "p": VARAL + Vector2(0.0, 3.3), "rot": 0.0, "knot": "cap6_salgadeira", "prompt": "falar com a mulher do sal", "look": _civ(Color(0.5, 0.44, 0.36)), "rotina": [Vector2(437.0, -133.6), 6.0, 18.0]},
		{"nome": "CriancaPraia", "p": Vector2(439.0, -164.6), "rot": 1.6, "knot": "cap6_praia", "prompt": "olhar as crianças", "look": _civ(Color(0.56, 0.3, 0.26)), "escala": 0.62,
			"vai": [Vector2(439.0, -164.6), Vector2(462.0, -164.4)], "rotina": [Vector2(447.0, -140.6), 8.0, 19.0]},
		{"nome": "CriancaPraia2", "p": Vector2(442.0, -165.0), "rot": 1.6, "knot": "cap6_praia", "prompt": "olhar as crianças", "look": _civ(Color(0.3, 0.38, 0.46)), "escala": 0.6,
			"vai": [Vector2(442.0, -165.0), Vector2(465.0, -164.8)], "rotina": [Vector2(447.6, -140.6), 8.0, 19.0]},
		{"nome": "PescadorCesto", "p": Vector2(438.0, -159.0), "rot": 0.0, "knot": "cap6_cesto", "prompt": "falar com o pescador do cesto", "look": _civ(Color(0.36, 0.3, 0.24), true),
			"vai": [Vector2(438.0, -159.0), Vector2(438.5, -134.5)], "rotina": [Vector2(456.0, -133.6), 5.0, 18.0]},
	]

static func build(root: Node3D, r: Rect2) -> void:
	if r.has_point(REDES):
		_redes(root)
	if r.has_point(VARAL):
		_varal(root)
	if r.has_point(BARCO_MAR):
		_barco_mar(root)

## O velho e a rede no chão, o banquinho, o braseiro dos pescadores e os covos.
static func _redes(root: Node3D) -> void:
	var c := REDES
	var y := Gen.height(c.x, c.y)
	var net := Props._mesh(root, Props._box_mesh(Vector3(2.6, 0.04, 1.8), Color(0.46, 0.44, 0.36)), Vector3(c.x + 1.8, y + 0.03, c.y + 0.4), 12, 0.3)
	net.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 6:
		Props._mesh(root, LowPoly.rock(0.07, Color(0.7, 0.5, 0.2), 6201 + k, 0.7), Vector3(c.x + 0.8 + k * 0.4, y + 0.06, c.y + 1.2), 3)
	Props._mesh(root, LowPoly.drums(0.18, 0.4, WOOD, 6210, 6), Vector3(c.x + 1.5, y + 0.2, c.y + 1.2), 3)
	# covos (armadilhas de vime) empilhados
	for k in 5:
		Props._mesh(root, LowPoly.drums(0.28, 0.5, Color(0.5, 0.4, 0.26).darkened(0.05 * k), 6220 + k, 7), Vector3(c.x - 2.2 + (k % 3) * 0.6, y + 0.25 + (k / 3) * 0.5, c.y - 0.8), 3, 0.0)
	Props._solid(root, Vector3(c.x - 1.6, y + 0.4, c.y - 0.8), Vector3(1.8, 0.8, 0.7))
	# o braseiro: descanso e atributos
	var fp := c + Vector2(-0.8, 2.2)
	var fy := Gen.height(fp.x, fp.y)
	for i in 6:
		var a := i * TAU / 6.0
		Props._mesh(root, LowPoly.rock(0.16, Color(0.5, 0.48, 0.45), 6230 + i, 0.6), Vector3(fp.x + cos(a) * 0.5, fy + 0.08, fp.y + sin(a) * 0.5), 2)
	for i in 3:
		var e := Props._mesh(root, Props._box_mesh(Vector3(0.12, 0.07, 0.12), Color(1.0, 0.45, 0.15)), Vector3(fp.x + 0.12 * (i - 1), fy + 0.1, fp.y + 0.06 * i), 17)
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fire := OmniLight3D.new()
	fire.light_color = Color(1.0, 0.55, 0.25)
	fire.light_energy = 0.6
	fire.omni_range = 5.0
	fire.position = Vector3(fp.x, fy + 0.7, fp.y)
	root.add_child(fire)
	var rp := Node3D.new()
	rp.set_script(load("res://world/props/rest_point.gd"))
	rp.name = "DescansoSalmar"
	rp.position = Vector3(fp.x, fy, fp.y)
	root.add_child(rp)
	Sound.add_point.call_deferred(root, "fogo", Vector3(fp.x, fy + 0.3, fp.y), 0.4)

## O varal de peixe: três paus, duas varas, peixes abertos pendurados; a mesa e o sal.
static func _varal(root: Node3D) -> void:
	var c := VARAL
	var y := Gen.height(c.x, c.y)
	for sx in [-1.5, 0.0, 1.5]:
		Props._mesh(root, Props._box_mesh(Vector3(0.08, 1.8, 0.08), WOOD), Vector3(c.x + sx, y + 0.9, c.y), 3)
	Props._mesh(root, Props._box_mesh(Vector3(3.2, 0.05, 0.05), WOOD.lightened(0.15)), Vector3(c.x, y + 1.75, c.y), 3)
	Props._mesh(root, Props._box_mesh(Vector3(3.2, 0.05, 0.05), WOOD.lightened(0.15)), Vector3(c.x, y + 1.3, c.y), 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6250
	for row in [1.75, 1.3]:
		for k in 7:
			var f := Props._mesh(root, Props._box_mesh(Vector3(0.14, 0.34, 0.03), Color(0.7, 0.66, 0.56).darkened(rng.randf_range(0.0, 0.25))), Vector3(c.x - 1.4 + k * 0.46, y + row - 0.2, c.y), 8)
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Props._solid(root, Vector3(c.x, y + 0.9, c.y), Vector3(3.2, 1.8, 0.2))
	# a mesa de salgar e o barril de sal
	var t := c + Vector2(0.0, 2.4)
	Props._mesh(root, LowPoly.planks(Vector3(1.8, 0.08, 0.7), WOOD.lightened(0.05), 6260), Vector3(t.x, y + 0.8, t.y), 3)
	for sx in [-0.7, 0.7]:
		Props._mesh(root, Props._box_mesh(Vector3(0.08, 0.8, 0.08), WOOD), Vector3(t.x + sx, y + 0.4, t.y), 3)
	Props._solid(root, Vector3(t.x, y + 0.42, t.y), Vector3(1.8, 0.84, 0.7))
	Props._mesh(root, LowPoly.drums(0.3, 0.7, WOOD.darkened(0.1), 6261, 8), Vector3(t.x + 1.5, y + 0.35, t.y), 3)
	Props._mesh(root, LowPoly.rock(0.22, Color(0.9, 0.88, 0.82), 6262, 0.4), Vector3(t.x + 1.5, y + 0.72, t.y), 12)

## Um barco ancorado no mar, balançando (o streamer balança o grupo "boia").
static func _barco_mar(root: Node3D) -> void:
	var c := BARCO_MAR
	var hull := Props._mesh(root, LowPoly.planks(Vector3(1.5, 0.5, 4.0), WOOD.darkened(0.15), 6270), Vector3(c.x, -0.58, c.y), 3, 0.5)
	var mast := MeshInstance3D.new()
	mast.mesh = Props._box_mesh(Vector3(0.09, 2.6, 0.09), WOOD.darkened(0.3))
	mast.position = Vector3(0, 1.4, 0.3)
	mast.set_meta("ascii_material", 3)
	hull.add_child(mast)
	var sail := MeshInstance3D.new()
	sail.mesh = Props._box_mesh(Vector3(0.03, 1.6, 1.3), Color(0.82, 0.76, 0.62))
	sail.position = Vector3(0, 1.6, -0.35)
	sail.set_meta("ascii_material", 12)
	hull.add_child(sail)
	hull.set_meta("boia", 1.3)
	hull.add_to_group("boia")
	hull.layers = 1 << 3
