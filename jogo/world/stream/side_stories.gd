## Histórias secundárias (roteiro §30–34; texto em narrative/ink/secundarias.ink).
## Quem está onde no mundo contínuo e o que se monta nos chunks:
##   Estrada das Cinzas — o mensageiro (junto do cemitério), o túmulo de Ivar,
##     a casa das janelas acesas e o dono dela;
##   Lúmen — a conselheira (rua principal), o cartógrafo cego e a mãe de Ivar
##     (rua do porto);
##   Porto Velho — o irmão de Ivar, o velho do cais e Hask, perto do memorial.
## Elian (cap2_elian) e Ysra (cap3_ysra) levam às histórias depois da primeira
## conversa.
extends RefCounted

const Gen := preload("res://world/stream/terrain_gen.gd")
const LowPoly := preload("res://world/props/lowpoly.gd")
const Props := preload("res://world/stream/cinzas_props.gd")
const Interactable := preload("res://world/props/interactable.gd")
const LightBeacon := preload("res://world/props/light_beacon.gd")

const WALL := Color(0.5, 0.46, 0.4)
const ROOF := Color(0.32, 0.24, 0.2)
const WOOD := Color(0.36, 0.27, 0.18)

static func _lm(id: String) -> Vector2:
	for lm in Gen.LANDMARKS:
		if lm.id == id:
			return Gen.landmark_pos(lm)
	return Vector2.ZERO

static func _civ(c: Color, hat := false) -> Dictionary:
	return {"material": 24, "elmo": "chapeu" if hat else "nenhum", "cruz": false, "carta": false, "escudo_costas": false, "capa": false, "ombreiras": false,
		"cores": {"WHITE": c, "MAIL": c.darkened(0.2), "PLATE": c.darkened(0.4)}}

static func lumen_g() -> float:
	return Gen.road_z(Gen.LUMEN_X)

static func npcs() -> Array:
	var cem := _lm("cemiterio")
	var jan := _lm("janelas")
	var g := lumen_g()
	return [
		{"nome": "Mensageiro", "p": cem + Vector2(4.5, 6.5), "rot": PI * 0.5, "knot": "sec_mensageiro", "prompt": "falar com o mensageiro", "look": _civ(Color(0.42, 0.34, 0.24), true)},
		{"nome": "DonoJanelas", "p": jan + Vector2(1.5, 3.6), "rot": 0.0, "knot": "sec_janelas", "prompt": "falar com o homem", "look": _civ(Color(0.38, 0.36, 0.33))},
		{"nome": "Conselheira", "p": Vector2(316.0, g + 1.8), "rot": PI, "knot": "sec_conselheira", "prompt": "falar com a conselheira", "look": _civ(Color(0.32, 0.4, 0.36))},
		{"nome": "Cartografo", "p": Vector2(325.0, g - 14.0), "rot": -PI * 0.5, "knot": "sec_cartografo", "prompt": "falar com o velho que desenha", "look": _civ(Color(0.45, 0.43, 0.4))},
		{"nome": "MaeIvar", "p": Vector2(326.5, g - 20.0), "rot": -PI * 0.5, "knot": "sec_mae", "prompt": "falar com a mulher", "look": _civ(Color(0.4, 0.3, 0.34))},
		{"nome": "IrmaoIvar", "p": Vector2(420.0, -31.0), "rot": PI * 0.5, "knot": "sec_irmao", "prompt": "falar com o homem do cais", "look": _civ(Color(0.34, 0.36, 0.42))},
		{"nome": "VelhoCais", "p": Vector2(424.5, -34.0), "rot": PI, "knot": "sec_velho", "prompt": "falar com o velho", "look": _civ(Color(0.44, 0.4, 0.34))},
		{"nome": "Hask", "p": Vector2(428.0, -30.0), "rot": -PI * 0.5, "knot": "sec_hask", "prompt": "falar com o carregador", "look": _civ(Color(0.4, 0.33, 0.27))},
	]

static func build(root: Node3D, r: Rect2) -> void:
	var cem := _lm("cemiterio")
	var grave := cem + Vector2(6.5, 0.5)
	if r.has_point(grave):
		_grave(root, grave)
	var jan := _lm("janelas")
	if r.has_point(jan):
		_window_house(root, jan)

## A tábua de Ivar, na beira do cemitério; a carta deixada fica sob a pedra.
static func _grave(root: Node3D, p: Vector2) -> void:
	var y := Gen.height(p.x, p.y)
	var b := Props._mesh(root, LowPoly.planks(Vector3(0.5, 0.9, 0.08), WOOD.darkened(0.15), 8101), Vector3(p.x, y + 0.45, p.y), 3)
	b.rotation.z = 0.06
	Props._mesh(root, LowPoly.rock(0.22, Color(0.4, 0.39, 0.37), 8102, 0.5), Vector3(p.x + 0.1, y + 0.05, p.y + 0.35), 2)
	if str(NarrativeState.get_flag("sec.entrega", "")) == "tumulo" and NarrativeState.get_flag("sec.entrega_fim", false):
		Props._mesh(root, Props._box_mesh(Vector3(0.24, 0.01, 0.16), Color(0.75, 0.7, 0.58)), Vector3(p.x + 0.12, y + 0.12, p.y + 0.42), 16)
	var it := Node3D.new()
	it.set_script(Interactable)
	it.name = "Ver_sec_tumulo"
	it.knot = "sec_tumulo"
	it.prompt = "ver a tábua"
	it.reach = 1.5
	it.once = false
	it.position = Vector3(p.x, y + 0.8, p.y + 0.8)
	root.add_child(it)

## A casa das janelas acesas: quatro janelas com vela (luzes de casa, que
## entram no reflexo); a do canto treme até alguém consertar a moldura.
static func _window_house(root: Node3D, p: Vector2) -> void:
	var y := Gen.height(p.x, p.y)
	Props._mesh(root, LowPoly.masonry(Vector3(6.0, 3.0, 4.0), WALL, 8201), Vector3(p.x, y + 1.4, p.y), 11)
	Props._mesh(root, LowPoly.gable_roof(Vector3(6.0, 1.4, 4.0), ROOF, 8202), Vector3(p.x, y + 3.6, p.y), 12)
	Props._solid(root, Vector3(p.x, y + 1.5, p.y), Vector3(6.0, 3.0, 4.0))
	var fixed: bool = str(NarrativeState.get_flag("sec.janelas", "")) == "consertou"
	for k in 4:
		var wx: float = p.x + [-2.3, -1.3, 1.3, 2.3][k]
		var at := Vector3(wx, y + 1.6, p.y + 2.03)
		Props._mesh(root, Props._box_mesh(Vector3(0.6, 0.7, 0.04), Color(0.95, 0.72, 0.36)), at, 16)
		var corner := k == 3
		# moldura: a do canto podre (torta, escura) até o conserto
		var fr := Props._mesh(root, Props._box_mesh(Vector3(0.76, 0.08, 0.06), WOOD.darkened(0.4 if corner and not fixed else 0.0)), at + Vector3(0, -0.4, 0.02), 3)
		if corner and not fixed:
			fr.rotation.z = 0.25
		var lb := Node3D.new()
		lb.set_script(LightBeacon)
		lb.owner_id = "janelas_%d" % k
		lb.known = true
		lb.energy = 0.35 if (not corner or fixed) else 0.18
		lb.light_range = 3.5
		lb.position = at + Vector3(0, 0, 0.4)
		root.add_child(lb)
	Props._mesh(root, Props._box_mesh(Vector3(0.9, 1.8, 0.06), Color(0.24, 0.2, 0.16)), Vector3(p.x, y + 0.9, p.y + 2.03), 9)
