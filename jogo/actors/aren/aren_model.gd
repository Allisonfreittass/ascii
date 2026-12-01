## Modelo provisório de Aren: um dos últimos cruzados. Primitivas sobre um
## esqueleto de pivôs (Node3D) que aren.gd anima por código.
## Elmo pontudo fechado com cruz no topo, camal de malha, manto branco nos
## ombros, ombreiras e braçais de placa escura, sobreveste branca com cruz
## vermelha (frente e costas) e abas que acompanham as pernas, cinto largo,
## grevas e sapatos de placa, capa vermelha longa em quatro segmentos, escudo
## nas costas, espada larga na mão direita e a carta na esquerda.
## Frente = -Z; origem no centro da cápsula (sola em y = -0.9).
extends RefCounted

# IDs de material (tecnico/render-ascii.md §4)
const PERSONAGEM := 6   # sobreveste, manto, malha clara
const TECIDO := 7       # capa
const METAL := 8        # espada
const SOMBRA := 9       # fenda do elmo
const INSIGNIA := 14    # cruz vermelha
const ARMADURA := 15    # placa escura

var MAIL := Color(0.55, 0.57, 0.6)
var WHITE := Color(0.88, 0.87, 0.83)
var RED := Color(0.62, 0.1, 0.08)
var LEATHER := Color(0.26, 0.19, 0.14)
var PLATE := Color(0.3, 0.32, 0.36)
var STEEL := Color(0.8, 0.83, 0.88)

## Camada visual 5: só o personagem. A luz de recorte de aren.gd ilumina só ela.
const LAYER_PERSONAGEM := 5
var CAPE := Color(0.5, 0.12, 0.1)

## Aparência (para reutilizar o esqueleto em inimigos):
## material: um ID único para todas as malhas (inimigos; troca no aviso de golpe)
## cores: {"MAIL": Color, ...} sobrescreve as cores acima
## cruz, carta, escudo_costas, escudo_braco, capa: bool; elmo: "fechado" | "chapeu"
var look := {}
## Todas as malhas, para trocar o material ASCII de uma vez (set_material).
var meshes: Array[MeshInstance3D] = []
var shield_arm: Node3D

## Comprimentos da perna (usados pela cinemática em aren.gd).
## (medidas do corpo de verdade, actors/modelos: coxa 0,429 e canela 0,456 m
## na escala 0,94/0,949)
const THIGH := 0.425
const SHIN := 0.4517
const FOOT_H := 0.94 - THIGH - SHIN
const HIP_Y := -0.9 + THIGH + SHIN + FOOT_H   # quadril com a perna esticada

## Pivôs para a animação.
var root: Node3D        # sobe, desce e balança de lado
var pelvis: Node3D      # gira (yaw) e inclina com o passo
var torso: Node3D
var head: Node3D
var thighs: Array[Node3D] = []    # [esquerda, direita]
var knees: Array[Node3D] = []
var ankles: Array[Node3D] = []
var shoulders: Array[Node3D] = []
var elbows: Array[Node3D] = []
var flaps: Array[Node3D] = []     # abas da sobreveste [frente, trás]
var cape: Array[Node3D] = []      # juntas da capa, de cima para baixo
var sword: Node3D
## Bainha nas costas (diagonal, punho sobre o ombro direito) e a pose da espada
## guardada dentro dela.
var scabbard: Node3D
var hand_mount: Node3D      # onde a espada fica na mão (filho do antebraço direito)
const SWORD_IN_HAND := Transform3D(Basis.IDENTITY, Vector3(0, -0.31, 0))
const SkinnedBody := preload("res://actors/aren/skinned_body.gd")
## Corpo de verdade (skinned_body.gd); null no boneco antigo ("boneco": true).
var sk: SkinnedBody
## Comprimento do braço e do antebraço (o IK de duas mãos usa).
var arm_up := 0.31
var arm_low := 0.31

func _opt(k: String, default: Variant) -> Variant:
	return look.get(k, default)

func build(body: Node3D, aparencia := {}) -> void:
	look = aparencia.duplicate()
	_vary(body)
	var cores: Dictionary = look.get("cores", {})
	for k in cores:
		set(k, cores[k])
	var civil := _civil()
	if not look.get("boneco", false) and not "--boneco" in OS.get_cmdline_user_args():
		_build_skinned(body)
	else:
		_build_boneco(body, civil)
	_build_hand_side(body)

func _build_boneco(body: Node3D, civil: bool) -> void:
	root = _pivot(body, Vector3.ZERO)
	pelvis = _pivot(root, Vector3(0, HIP_Y, 0))
	var wid: float = _opt("largura", 1.0)

	# pernas: armadura (coxa de malha, joelheira em placa com asa, greva,
	# sapato em lâminas) ou roupa comum (calça e bota de couro)
	for s in [-1.0, 1.0]:
		var thigh := _pivot(pelvis, Vector3(s * 0.13 * wid, 0, 0))
		var knee := _pivot(thigh, Vector3(0, -THIGH, 0))
		var ankle := _pivot(knee, Vector3(0, -SHIN, 0))
		if civil:
			_capsule(thigh, 0.1 * wid, THIGH + 0.12, Vector3(0, -THIGH * 0.5, 0), MAIL, PERSONAGEM)
			_cone(knee, 0.085, 0.075, SHIN * 0.55, Vector3(0, -SHIN * 0.27, 0), MAIL, PERSONAGEM)
			var boot := _cone(knee, 0.082, 0.078, SHIN * 0.5, Vector3(0, -SHIN * 0.76, 0), PLATE, PERSONAGEM)
			boot.scale = Vector3(1.0, 1.0, 0.95)
			_box(ankle, Vector3(0.11, 0.07, 0.24), Vector3(0, -0.045, -0.055), PLATE, PERSONAGEM)
		else:
			_capsule(thigh, 0.105, THIGH + 0.12, Vector3(0, -THIGH * 0.5, 0), MAIL, PERSONAGEM)
			# joelheira (poleyn): placa curva com a asa do lado de fora
			var pk := _box(knee, Vector3(0.14, 0.12, 0.05), Vector3(0, 0.01, -0.085), PLATE, ARMADURA)
			pk.rotation.x = 0.25
			var wing := _box(knee, Vector3(0.03, 0.1, 0.09), Vector3(s * 0.075, 0.0, -0.05), PLATE, ARMADURA)
			wing.rotation.y = s * 0.5
			_cone(knee, 0.098, 0.075, SHIN, Vector3(0, -SHIN * 0.5, 0), PLATE, ARMADURA)
			# sapato de placa em lâminas que se sobrepõem até o bico
			_box(ankle, Vector3(0.13, 0.07, 0.13), Vector3(0, -0.045, -0.015), PLATE, ARMADURA)
			var l1 := _box(ankle, Vector3(0.12, 0.055, 0.09), Vector3(0, -0.055, -0.1), PLATE, ARMADURA)
			l1.rotation.x = 0.12
			var toe := _box(ankle, Vector3(0.095, 0.04, 0.08), Vector3(0, -0.065, -0.17), PLATE, ARMADURA)
			toe.rotation.x = 0.25
		thighs.append(thigh)
		knees.append(knee)
		ankles.append(ankle)

	# abas: da sobreveste (cavaleiro) ou da túnica (roupa comum)
	for front in [true, false]:
		var flap := _pivot(pelvis, Vector3(0, 0.04, -0.17 if front else 0.17))
		var long: float = 0.52 if not civil else (0.62 if _opt("tunica_longa", false) else 0.4)
		var m := _strip(0.25 * wid, 0.17, 0.29 * wid, 0.2, long, 110.0, 180.0 if front else 0.0)
		_mesh(flap, m, Vector3.ZERO, WHITE, PERSONAGEM)
		var hem := _strip(0.29 * wid, 0.2, 0.295 * wid, 0.205, 0.05, 110.0, 180.0 if front else 0.0)
		_mesh(flap, hem, Vector3(0, -long + 0.05, 0), RED if not civil else WHITE.darkened(0.35), INSIGNIA if not civil else PERSONAGEM)
		flaps.append(flap)

	torso = _pivot(pelvis, Vector3(0, 0.06, 0))
	if civil:
		_civil_torso(wid)
	else:
		_knight_torso()

	head = _pivot(torso, Vector3(0, 0.66, 0))
	_head(civil)

	# braços: malha e braçal com cotoveleira e manopla de dedos (cavaleiro) ou
	# manga e mão à mostra (roupa comum)
	for s in [-1.0, 1.0]:
		var sh := _pivot(torso, Vector3(s * 0.35 * wid, 0.47, 0))
		var el := _pivot(sh, Vector3(0, -0.31, 0))
		if civil:
			_capsule(sh, 0.075, 0.38, Vector3(0, -0.15, 0), WHITE, PERSONAGEM)
			_cone(el, 0.07, 0.06, 0.22, Vector3(0, -0.11, 0), WHITE, PERSONAGEM)
			_hand(el, s, _opt("pele", Color(0.78, 0.62, 0.5)), PERSONAGEM)
		else:
			_capsule(sh, 0.078, 0.38, Vector3(0, -0.15, 0), MAIL, PERSONAGEM)
			# cotoveleira (couter): placa em leque atrás do cotovelo
			var cp := _box(el, Vector3(0.11, 0.11, 0.04), Vector3(0, 0.0, 0.07), PLATE, ARMADURA)
			cp.rotation.x = -0.3
			_cone(el, 0.078, 0.065, 0.24, Vector3(0, -0.12, 0), PLATE, ARMADURA)
			_hand(el, s, PLATE, ARMADURA)
		shoulders.append(sh)
		elbows.append(el)

## Corpo de verdade: pivôs nas posições dos ossos do modelo, as peças de
## cruzado (sobreveste, cruz, elmo, capa, escudo) por cima, e o modelo ligado.
func _build_skinned(body: Node3D) -> void:
	sk = SkinnedBody.new()
	sk.prepare(look)
	var civil := _civil()
	root = _pivot(body, Vector3.ZERO)
	var pp := sk.rest_pos("pelvis")
	pelvis = _pivot(root, pp)
	var pv := {"pelvis": pelvis}
	for i in 2:
		var side := "l" if i == 0 else "r"
		var tp := sk.rest_pos("thigh_" + side)
		var thigh := _pivot(pelvis, tp - pp)
		var knee := _pivot(thigh, Vector3(0, -THIGH, 0))
		var ankle := _pivot(knee, Vector3(0, -SHIN, 0))
		thighs.append(thigh)
		knees.append(knee)
		ankles.append(ankle)
		pv["thigh%d" % i] = thigh
		pv["knee%d" % i] = knee
		pv["ankle%d" % i] = ankle
	var sp := sk.rest_pos("spine_01")
	torso = _pivot(pelvis, sp - pp)
	pv["torso"] = torso
	var dy := 0.06 - (sp.y - pp.y)   # as peças foram feitas com o tronco 6 cm acima do quadril
	var acc := _pivot(torso, Vector3(0, dy, 0))
	# abas (pivôs que a animação move): pano da sobreveste só no cavaleiro
	# a saia de pano que a perna empurra (pivôs da animação):
	#   cavaleiro: sobreveste até o meio da canela, aberta na frente e atrás
	#   (montaria), por cima da cota de malha que desce até o joelho;
	#   homem do povo: túnica até o joelho, de lã; mulher: vestido até o tornozelo
	var woman: bool = civil and (_opt("saia", false) or _opt("mulher", false) or _opt("cabelo_longo", false))
	for front in [true, false]:
		var flap := _pivot(pelvis, Vector3(0, 0.04, -0.15 if front else 0.15))
		if _opt("cruz", true) and not civil:
			var m := _strip(0.23, 0.15, 0.29, 0.2, 0.7, 110.0, 180.0 if front else 0.0)
			var sf := _mesh(flap, m, Vector3.ZERO, WHITE, PERSONAGEM)
			if _opt("sujo", false):
				_soil(sf, 0.7, front)
				_tatters(flap, 0.29, 0.2, 0.7, front)
			var mail := _strip(0.215, 0.14, 0.25, 0.17, 0.42, 150.0, 180.0 if front else 0.0)
			_mesh(flap, mail, Vector3(0, 0.0, 0.012 if front else -0.012), MAIL, PERSONAGEM)
		elif civil:
			var ln := 0.86 if woman or _opt("tunica_longa", false) else 0.44
			var wid2 := 0.3 if woman else 0.25
			var tun := _strip(0.2, 0.14, wid2, wid2 * 0.7, ln, 125.0, 180.0 if front else 0.0)
			_mesh(flap, tun, Vector3.ZERO, WHITE, PERSONAGEM)
			var hem2 := _strip(wid2, wid2 * 0.7, wid2 + 0.005, wid2 * 0.7 + 0.005, 0.04, 125.0, 180.0 if front else 0.0)
			_mesh(flap, hem2, Vector3(0, -ln + 0.04, 0), WHITE.darkened(0.3), PERSONAGEM)
		flaps.append(flap)
	if not civil and _opt("cruz", true):
		# sobreveste branca com a cruz por cima do couro, presa no cinto
		var tab := _cone(acc, 0.24, 0.22, 0.5, Vector3(0, 0.24, 0), WHITE, PERSONAGEM)
		tab.scale = Vector3(1.0, 1.0, 0.78)
		if _opt("sujo", false):
			_soil(tab, 0.5, true)
		for side2 in [-1.0, 1.0]:
			var z: float = side2 * 0.176
			_box(acc, Vector3(0.1, 0.42, 0.012), Vector3(0, 0.24, z), RED, INSIGNIA)
			_box(acc, Vector3(0.32, 0.1, 0.012), Vector3(0, 0.32, z + side2 * 0.004), RED, INSIGNIA)
		var belt := TorusMesh.new()
		belt.inner_radius = 0.2
		belt.outer_radius = 0.255
		var bl := _mesh(acc, belt, Vector3(0, 0.0, 0), LEATHER, ARMADURA)
		bl.scale = Vector3(1.0, 0.7, 0.8)
		_box(acc, Vector3(0.08, 0.065, 0.03), Vector3(0, 0.0, -0.2), STEEL, ARMADURA)
	if civil:
		# (o avental de caixa ficava boiando na frente do corpo de verdade: sai)
		if _opt("cruz", false):
			_box(acc, Vector3(0.03, 0.12, 0.012), Vector3(0, 0.36, -0.15), Color(0.5, 0.36, 0.2), PERSONAGEM)
			_box(acc, Vector3(0.08, 0.025, 0.012), Vector3(0, 0.39, -0.15), Color(0.5, 0.36, 0.2), PERSONAGEM)
	var hp := sk.rest_pos("Head")
	head = _pivot(torso, hp - sp)
	pv["head"] = head
	var hacc := _pivot(head, Vector3(0, -0.04, 0))
	_head_gear(hacc, civil)
	for i in 2:
		var side3 := "l" if i == 0 else "r"
		var up := sk.rest_pos("upperarm_" + side3)
		var lo := sk.rest_pos("lowerarm_" + side3)
		var ha := sk.rest_pos("hand_" + side3)
		arm_up = up.distance_to(lo)
		arm_low = lo.distance_to(ha) + 0.07   # até o meio da palma
		var sh := _pivot(torso, up - sp)
		var el := _pivot(sh, Vector3(0, -arm_up, 0))
		shoulders.append(sh)
		elbows.append(el)
		pv["sh%d" % i] = sh
		pv["el%d" % i] = el
	sk.attach(root, pv)
	var mid := int(look.material) if look.has("material") else PERSONAGEM
	for mi in sk.meshes:
		mi.set_meta("ascii_material", mid)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.layers = 1 | (1 << (LAYER_PERSONAGEM - 1))
		meshes.append(mi)

## O que vai na cabeça por cima do modelo: elmo fechado, chapéu de ferro ou o
## chapéu de quem não é soldado.
func _head_gear(h: Node3D, civil: bool) -> void:
	var elmo: String = _opt("elmo", "fechado")
	if elmo == "fechado":
		# elmo fechado de topo quase plano (fim do séc. XII), sobre o camal
		_cone(h, 0.142, 0.15, 0.3, Vector3(0, 0.17, 0.01), PLATE, ARMADURA, 0.35)
		_cone(h, 0.09, 0.142, 0.06, Vector3(0, 0.35, 0.01), PLATE, ARMADURA, 0.35)
		_cone(h, 0.175, 0.185, 0.12, Vector3(0, -0.04, 0.01), MAIL, PERSONAGEM)   # camal (coifa de malha) no pescoço
		_box(h, Vector3(0.24, 0.035, 0.02), Vector3(0, 0.22, -0.137), Color.BLACK, SOMBRA)
		_box(h, Vector3(0.035, 0.12, 0.02), Vector3(0, 0.13, -0.142), Color.BLACK, SOMBRA)
		# (sem cruz no topo: os elmos da época não tinham; a cruz vai na sobreveste e no escudo)
	elif elmo == "chapeu" and not civil:
		var brim := _cone(h, 0.17, 0.28, 0.05, Vector3(0, 0.25, 0.01), PLATE, ARMADURA)
		(brim.mesh as CylinderMesh).radial_segments = 10
		_cone(h, 0.07, 0.17, 0.14, Vector3(0, 0.33, 0.01), PLATE, ARMADURA)
	elif civil and _opt("mulher", false) and not _opt("cabelo_longo", false):
		# véu de linho por cima do cabelo e a barbicha (touca) sob o queixo
		var veil := _sphere(h, 0.155, Vector3(0, 0.2, 0.035), Color(0.88, 0.85, 0.76), PERSONAGEM)
		veil.scale = Vector3(1.05, 1.0, 1.08)
		var drape := _cone(h, 0.14, 0.2, 0.3, Vector3(0, 0.02, 0.07), Color(0.88, 0.85, 0.76), PERSONAGEM)
		drape.scale = Vector3(1.0, 1.0, 0.75)
		var chin := _cone(h, 0.1, 0.12, 0.1, Vector3(0, 0.05, -0.02), Color(0.9, 0.88, 0.8), PERSONAGEM)
		chin.scale = Vector3(1.0, 1.0, 0.9)
	else:
		if civil and _opt("capuz", false):
			# capuz de lã com a gola nos ombros (o chaperon dos camponeses)
			var hood := _sphere(h, 0.16, Vector3(0, 0.2, 0.04), WHITE.darkened(0.3), PERSONAGEM)
			hood.scale = Vector3(1.05, 1.05, 1.12)
			var cape2 := _cone(h, 0.12, 0.3, 0.14, Vector3(0, -0.06, 0.02), WHITE.darkened(0.3), PERSONAGEM)
			cape2.scale = Vector3(1.0, 1.0, 0.85)
		match String(_opt("chapeu", "")):
			"palha":
				var b2 := _cone(h, 0.19, 0.3, 0.03, Vector3(0, 0.27, 0.01), Color(0.78, 0.68, 0.42), PERSONAGEM)
				(b2.mesh as CylinderMesh).radial_segments = 10
				_cone(h, 0.1, 0.14, 0.12, Vector3(0, 0.33, 0.01), Color(0.78, 0.68, 0.42), PERSONAGEM)
			"gorro":
				var g := _cone(h, 0.05, 0.14, 0.15, Vector3(0, 0.3, 0.03), WHITE.darkened(0.4), PERSONAGEM)
				g.rotation.x = 0.3
			"feltro":
				_cone(h, 0.23, 0.23, 0.025, Vector3(0, 0.27, 0.01), LEATHER.lightened(0.1), PERSONAGEM)
				_cone(h, 0.11, 0.13, 0.11, Vector3(0, 0.33, 0.01), LEATHER.lightened(0.1), PERSONAGEM)

## Sujeira de quem voltou de treze anos de guerra (pedido do usuário: "o Aren
## poderia estar mais sujo"): a sobreveste ganha uma textura de manchas
## (barro, fuligem e sangue velho), mais forte embaixo.
static var _soil_tex: Texture2D

func _soil(mi: MeshInstance3D, h: float, front: bool) -> void:
	if _soil_tex == null:
		var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
		var n := FastNoiseLite.new()
		n.seed = 41
		n.frequency = 0.05
		var n2 := FastNoiseLite.new()
		n2.seed = 77
		n2.frequency = 0.12
		for y in 128:
			for x in 128:
				var v := 0.5 + n.get_noise_2d(x, y) * 0.5
				var low := float(y) / 127.0          # mais sujo perto da barra
				var c := Color(1, 1, 1)
				c = c.lerp(Color(0.72, 0.66, 0.56), clampf(v * 0.7 + low * 0.5, 0.0, 1.0))   # encardido
				c = c.lerp(Color(0.42, 0.34, 0.25), smoothstep(0.62, 0.8, v * 0.6 + low * 0.55))   # barro
				var b := 0.5 + n2.get_noise_2d(x + 300, y) * 0.5
				c = c.lerp(Color(0.38, 0.12, 0.08), smoothstep(0.78, 0.86, b) * 0.8)   # sangue velho
				img.set_pixel(x, y, c)
		_soil_tex = ImageTexture.create_from_image(img)
	var mat: StandardMaterial3D = mi.material_override if mi.material_override else (mi.mesh as PrimitiveMesh).material
	if mat == null:
		return
	mat.albedo_texture = _soil_tex
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(1.6, 1.6, 1.6)

## Barra rasgada: tiras irregulares penduradas na borda de baixo.
func _tatters(flap: Node3D, rx: float, rz: float, h: float, front: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91 if front else 92
	for k in 7:
		var a := deg_to_rad(lerpf(-50.0, 50.0, k / 6.0)) + (PI if front else 0.0)
		var ln := rng.randf_range(0.04, 0.13)
		var t := _box(flap, Vector3(rng.randf_range(0.04, 0.07), ln, 0.008), Vector3(sin(a) * rx * 0.98, -h - ln * 0.5 + 0.01, cos(a) * rz * 0.98), WHITE.darkened(0.25), PERSONAGEM)
		t.rotation = Vector3(0, a, rng.randf_range(-0.25, 0.25))

## Pedaço que voa quando a cabeça ou o braço é decepado (o osso some do corpo).
func sever_piece(node: Node3D, part: String) -> void:
	if sk == null:
		return
	sk.hide_part(part)
	var skin: Color = _opt("pele", Color(0.78, 0.62, 0.5))
	if part == "cabeca":
		var f := _sphere(node, 0.11, Vector3(0, 0.12, 0), skin, PERSONAGEM)
		f.scale = Vector3(0.9, 1.15, 1.0)
	else:
		_capsule(node, 0.065, arm_up + 0.05, Vector3(0, -arm_up * 0.5, 0), WHITE.darkened(0.3), PERSONAGEM)

## Atualiza os ossos (aren.gd chama depois de animar).
func sync_bones() -> void:
	if sk:
		sk.sync(root)

func _build_hand_side(body: Node3D) -> void:
	# espada longa na mão direita (ponta para baixo, ao longo de -y do pivô):
	# pomo de disco, punho enrolado em couro, guarda com quilhões inclinados,
	# lâmina de seção losango que afina até a ponta, com sulco central escuro
	hand_mount = _pivot(elbows[1], Vector3(0, -arm_low, 0))
	sword = _pivot(hand_mount, Vector3.ZERO)
	sword.set_meta("ascii_material", METAL)
	var pommel := _cone(sword, 0.045, 0.045, 0.03, Vector3(0, 0.15, 0), STEEL, METAL)
	pommel.rotation.x = PI / 2
	_cone(sword, 0.02, 0.022, 0.18, Vector3(0, 0.04, 0), LEATHER, METAL)
	for k in 4:
		_cone(sword, 0.024, 0.024, 0.012, Vector3(0, -0.02 + k * 0.035, 0), LEATHER.darkened(0.3), METAL)
	for side in [-1.0, 1.0]:
		var q := _box(sword, Vector3(0.17, 0.035, 0.045), Vector3(side * 0.09, -0.065, 0), STEEL, METAL)
		q.rotation.z = side * 0.22   # quilhões levemente caídos para a lâmina
		_sphere(sword, 0.022, Vector3(side * 0.175, -0.045, 0), STEEL, METAL)
	_box(sword, Vector3(0.06, 0.04, 0.05), Vector3(0, -0.07, 0), STEEL, METAL)  # ricasso
	var blade := MeshInstance3D.new()
	# 7,5 cm de largura e 3,5 cm de espessura: mais grossa que o real para não
	# sumir numa célula de 4 px quando fica de lado para a câmera
	blade.mesh = _blade_mesh(0.98, 0.075, 0.035)
	var bm := StandardMaterial3D.new()
	bm.albedo_color = STEEL
	bm.metallic = 0.6
	bm.roughness = 0.25
	bm.emission_enabled = true
	bm.emission = Color(0.45, 0.65, 1.0)
	bm.emission_energy_multiplier = 0.55
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	blade.material_override = bm
	blade.position = Vector3(0, -0.09, 0)
	var bmid := METAL if not look.has("material") else int(look.material)
	blade.set_meta("ascii_material", bmid)
	blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blade.layers = 1 | (1 << (LAYER_PERSONAGEM - 1))
	sword.add_child(blade)
	meshes.append(blade)
	if look.get("lanca", false):
		# lança (o lanceiro): cabo longo de madeira e ponta de ferro no lugar
		# da lâmina; segura pelo meio
		blade.visible = false
		var haft := _cone(sword, 0.022, 0.026, 2.1, Vector3(0, -0.55, 0), Color(0.38, 0.28, 0.17), METAL)
		haft.set_meta("ascii_material", 3)
		var tip := _cone(sword, 0.0, 0.045, 0.24, Vector3(0, -1.68, 0), STEEL, METAL)
		tip.rotation.x = PI
	# sulco (fuller) escuro dos dois lados
	for z in [-0.0085, 0.0085]:
		_box(sword, Vector3(0.012, 0.6, 0.002), Vector3(0, -0.42, z), Color(0.25, 0.27, 0.3), METAL)

	# carta na mão esquerda
	if _opt("carta", true):
		_letter()
	if _opt("escudo_braco", false):
		# escudo no antebraço esquerdo, de frente (investida)
		shield_arm = _pivot(elbows[0], Vector3(0.02, -0.18, -0.12))
		_box(shield_arm, Vector3(0.62, 0.72, 0.06), Vector3(0, 0, 0), PLATE, ARMADURA)
		_box(shield_arm, Vector3(0.1, 0.6, 0.012), Vector3(0, 0, -0.035), RED, INSIGNIA)
		_box(shield_arm, Vector3(0.48, 0.1, 0.012), Vector3(0, 0.1, -0.035), RED, INSIGNIA)
	_rest_of_build(body)

func _letter() -> void:
	if _opt("carta_no_cinto", false):
		# segurando a espada com as duas mãos, a carta vai numa bolsa no cinto
		_box(torso, Vector3(0.16, 0.14, 0.07), Vector3(-0.22, -0.04, -0.15), LEATHER, PERSONAGEM)
		var tip := _box(torso, Vector3(0.12, 0.05, 0.01), Vector3(-0.22, 0.05, -0.17), Color(0.95, 0.92, 0.82), PERSONAGEM)
		tip.rotation.z = 0.15
		return
	var letter := _box(elbows[0], Vector3(0.24, 0.015, 0.18), Vector3(0, -arm_low - 0.03, -0.09), Color(0.95, 0.92, 0.82), PERSONAGEM)
	letter.rotation.x = -0.4

func _rest_of_build(body: Node3D) -> void:
	if not _opt("capa", true):
		if _opt("escudo_costas", true):
			_shield_back()
		if _opt("bainha", false):
			_scabbard()
		if _opt("saia", false):
			# vestido longo (Mara): cone do quadril aos tornozelos
			var dress := _cone(torso, 0.25, 0.42, 0.95, Vector3(0, -0.5, 0), WHITE, PERSONAGEM)
			dress.scale = Vector3(1.0, 1.0, 0.85)
		_shadow(body)
		return
	# capa vermelha longa: quatro faixas curvas que envolvem as costas e abrem
	# para baixo, presas sob o manto
	# (pedido do usuário: "a capa precisa de detalhes"): lã grossa com pregas
	# que se abrem para baixo, forro mais escuro por dentro, segmentos que se
	# sobrepõem (sem frestas), gola franzida nos ombros presa por um broche e,
	# no Aren, barra puída e a lã encardida de barro embaixo
	var parent := _pivot(torso, Vector3(0, 0.56, 0.2))
	var lengths: Array = _opt("capa_comprimento", [0.36, 0.36, 0.34, 0.3])
	var radii := [0.3, 0.34, 0.39, 0.44, 0.48]
	var dirty: bool = _opt("sujo", false)
	var wool := CAPE.darkened(0.12) if dirty else CAPE
	var lining := wool.darkened(0.45)
	var y0 := 0.0
	var total := 0.0
	for l in lengths:
		total += float(l)
	for i in 4:
		var joint := _pivot(parent, Vector3.ZERO if i == 0 else Vector3(0, -lengths[i - 1], 0))
		var ln: float = lengths[i] + (0.04 if i < 3 else 0.0)   # sobreposição: sem fresta
		var outer := _cape_strip(radii[i], radii[i + 1], ln, y0, total, 1.0, i == 3 and dirty)
		var om := _mesh(joint, outer, Vector3.ZERO, wool, TECIDO)
		if dirty:
			_soil(om, ln, false)
			var mat := om.material_override as StandardMaterial3D
			if mat:
				mat.albedo_color = Color(0.62, 0.11, 0.08)   # a textura de sujeira clareia: vermelho de lã mais fundo
		var inner := _cape_strip(radii[i] - 0.012, radii[i + 1] - 0.012, ln, y0, total, -1.0, i == 3 and dirty)
		_mesh(joint, inner, Vector3.ZERO, lining, TECIDO)
		cape.append(joint)
		parent = joint
		y0 += float(lengths[i])
	# gola franzida sobre os ombros e o broche que prende a capa na frente
	var col := _pivot(torso, Vector3(0, 0.58, 0.04))
	for k in 9:
		var a := deg_to_rad(lerpf(-105.0, 105.0, k / 8.0))
		var fold := _box(col, Vector3(0.07, 0.05, 0.035), Vector3(sin(a) * 0.2, 0.0, cos(a) * 0.15), wool.darkened(0.08 * (k % 2)), TECIDO)
		fold.rotation.y = a
	for sx in [-1.0, 1.0]:
		var br := _cone(torso, 0.032, 0.032, 0.015, Vector3(sx * 0.13, 0.55, -0.16), Color(0.72, 0.58, 0.3), METAL)
		br.rotation.x = PI * 0.5
	_box(torso, Vector3(0.26, 0.012, 0.012), Vector3(0, 0.55, -0.168), Color(0.3, 0.22, 0.14), TECIDO)   # cordão

	# escudo em amêndoa nas costas, por cima da capa, com a cruz
	if _opt("escudo_costas", true):
		_shield_back()
	if _opt("bainha", false):
		_scabbard()
	_shadow(body)

## Bainha de couro nas costas, em diagonal: a boca fica atrás do ombro direito.
func _scabbard() -> void:
	scabbard = _pivot(torso, Vector3(0.08, 0.36, 0.33))
	scabbard.rotation = Vector3(0.12, 0.0, -2.45)  # boca para cima e para a direita
	var sheath := _cone(scabbard, 0.05, 0.035, 1.02, Vector3(0, -0.6, 0), LEATHER, ARMADURA)
	sheath.scale = Vector3(1.0, 1.0, 0.45)
	_cone(scabbard, 0.055, 0.055, 0.05, Vector3(0, -0.1, 0), STEEL, ARMADURA)   # boca
	_cone(scabbard, 0.04, 0.02, 0.06, Vector3(0, -1.12, 0), STEEL, ARMADURA)    # ponteira
	for y in [-0.35, -0.75]:
		_cone(scabbard, 0.056, 0.056, 0.03, Vector3(0, y, 0), LEATHER.darkened(0.3), ARMADURA)

## Põe a espada na mão ou na bainha (mantém a malha, os gêmeos e o rastro).
func put_sword(in_hand: bool) -> void:
	if sword == null:
		return
	var target: Node3D = hand_mount if in_hand else scabbard
	if target == null or sword.get_parent() == target:
		return
	sword.get_parent().remove_child(sword)
	target.add_child(sword)
	if in_hand:
		sword.transform = Transform3D.IDENTITY
	else:
		sword.transform = Transform3D(Basis.IDENTITY, Vector3(0, -0.0, 0))

## Escudo em amêndoa (heater) de madeira com a cruz. Um nó só, que muda de
## lugar: nas costas (espada nas duas mãos) ou no braço esquerdo (postura de
## espada e escudo, tecla R).
var shield: Node3D
var shield_back_mount: Node3D
var shield_arm_mount: Node3D
## Escudo erguido na defesa: preso ao tronco, à frente do peito (no braço ele
## atravessava o corpo quando o braço subia); a mão vai até a alça por IK.
var shield_guard_mount: Node3D

func _shield_back() -> void:
	shield_back_mount = _pivot(torso, Vector3(-0.05, 0.22, 0.3))
	shield_back_mount.rotation = Vector3(0.1, 0, 0.3)
	shield_arm_mount = _pivot(elbows[0], Vector3(0.05, -0.17, -0.1))
	shield_arm_mount.rotation = Vector3(0.0, -0.25, 0.0)
	shield_guard_mount = _pivot(torso, Vector3(-0.08, 0.3, -0.5))
	shield_guard_mount.rotation = Vector3(0.12, 0.25, 0.0)
	shield = _pivot(shield_back_mount, Vector3.ZERO)
	var wood := PLATE.lerp(Color(0.62, 0.58, 0.5), 0.5) if look.get("sujo", false) else PLATE
	_box(shield, Vector3(0.5, 0.5, 0.05), Vector3(0, 0.05, 0), wood, ARMADURA)
	var tip := PrismMesh.new()
	tip.size = Vector3(0.5, 0.36, 0.05)
	var tp := _mesh(shield, tip, Vector3(0, -0.38, 0), wood, ARMADURA)
	tp.rotation.z = PI
	var cross_c := RED.darkened(0.25) if look.get("sujo", false) else RED
	# a cruz vai no lado de fora: nas costas é +z, no braço vira para a frente
	for z in [0.032, -0.032]:
		_box(shield, Vector3(0.09, 0.62, 0.012), Vector3(0, -0.04, z), cross_c, INSIGNIA)
		_box(shield, Vector3(0.38, 0.09, 0.012), Vector3(0, 0.12, z), cross_c, INSIGNIA)
	# aro de ferro na borda de cima
	_box(shield, Vector3(0.52, 0.035, 0.06), Vector3(0, 0.3, 0), STEEL.darkened(0.3), ARMADURA)

## Escudo na mão (true) ou nas costas; guard = erguido na frente do peito.
func put_shield(in_hand: bool, guard := false) -> void:
	if shield == null:
		return
	var target: Node3D = (shield_guard_mount if guard else shield_arm_mount) if in_hand else shield_back_mount
	if shield.get_parent() == target:
		return
	shield.get_parent().remove_child(shield)
	target.add_child(shield)
	shield.transform = Transform3D.IDENTITY

func _shadow(body: Node3D) -> void:
	# sombra falsa: mancha elíptica suave no chão, um pouco para a frente (a lua
	# está atrás da cidade). Sem gêmeo de ID: escurece o que estiver embaixo
	# (grama em passagem, pedra em glifos) em vez de abrir um buraco.
	shadow = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.5, 1.9)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(0, 0, 0, 0.85)
	sm.albedo_texture = _soft_ellipse()
	pm.material = sm
	shadow.mesh = pm
	shadow.position = Vector3(0, -0.885, 0.12)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.set_meta("ascii_no_twin", true)
	shadow.top_level = true
	body.add_child(shadow)

## Sombra falsa (top_level: segue a posição do corpo, mas não gira com ele).
var shadow: MeshInstance3D

static func _soft_ellipse() -> Texture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	return gt

func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n

func _box(parent: Node3D, size: Vector3, pos: Vector3, c: Color, mid: int, rough := 0.8) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	return _mesh(parent, bm, pos, c, mid, rough)

func _capsule(parent: Node3D, r: float, h: float, pos: Vector3, c: Color, mid: int) -> MeshInstance3D:
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = h
	cm.radial_segments = 12
	cm.rings = 4
	return _mesh(parent, cm, pos, c, mid)

func _cone(parent: Node3D, r_top: float, r_bottom: float, h: float, pos: Vector3, c: Color, mid: int, rough := 0.8) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bottom
	cm.height = h
	cm.radial_segments = 14
	cm.rings = 1
	return _mesh(parent, cm, pos, c, mid, rough)

## Faixa curva (pano): arco de elipse que desce do raio de cima ao de baixo.
## center_deg 0 = costas (+z), 180 = frente. A origem fica no ponto central de
## cima, para a faixa girar presa ali (capa, abas da sobreveste).
## Faixa da capa com pregas: o raio ondula em volta das costas e a onda
## aprofunda para baixo (a lã cai em dobras). y0/total: onde a faixa está na
## capa inteira (as pregas casam de uma faixa para a outra). side -1 = forro.
## ragged: barra puída (borda de baixo recortada).
static func _cape_strip(r_top: float, r_bot: float, h: float, y0: float, total: float, side: float, ragged: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 22
	var rows := 4
	var arc := deg_to_rad(150.0)
	var origin := Vector3(0, 0, r_top * 0.55)
	var grid := []
	for j in rows + 1:
		var t := float(j) / rows
		var gy := (y0 + h * t) / total            # 0 no ombro, 1 na barra
		var r := lerpf(r_top, r_bot, t)
		var depth := 0.012 + 0.05 * gy
		var row := []
		for i in seg + 1:
			var u := float(i) / seg
			var a := -arc * 0.5 + arc * u
			var fold := sin(u * TAU * 3.5 + 0.6) * depth + sin(u * TAU * 7.0) * depth * 0.3
			var rr := r + fold * side
			var y := -h * t
			if ragged and j == rows:
				y += absf(sin(u * 37.0) * 0.06) + absf(sin(u * 11.0 + 1.0)) * 0.04
			row.append(Vector3(sin(a) * rr, y, cos(a) * rr * 0.53) - origin)
		grid.append(row)
	for j in rows:
		for i in seg:
			var q := [grid[j][i], grid[j + 1][i], grid[j][i + 1], grid[j][i + 1], grid[j + 1][i], grid[j + 1][i + 1]]
			if side < 0.0:
				q = [q[0], q[2], q[1], q[3], q[5], q[4]]
			for v in q:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()

static func _strip(rx_top: float, rz_top: float, rx_bot: float, rz_bot: float, h: float,
		arc_deg: float, center_deg: float, seg := 10) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := deg_to_rad(center_deg)
	var origin := Vector3(sin(c) * rx_top, 0, cos(c) * rz_top)
	var pts := []
	for j in 2:
		var row := []
		for i in seg + 1:
			var a := c + deg_to_rad(-arc_deg * 0.5 + arc_deg * i / seg)
			var rx := rx_top if j == 0 else rx_bot
			var rz := rz_top if j == 0 else rz_bot
			row.append(Vector3(sin(a) * rx, -h * j, cos(a) * rz) - origin)
		pts.append(row)
	for i in seg:
		for tri in [[pts[0][i], pts[1][i], pts[0][i + 1]], [pts[0][i + 1], pts[1][i], pts[1][i + 1]]]:
			for v in tri:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func _sphere(parent: Node3D, r: float, pos: Vector3, c: Color, mid: int) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 12
	sm.rings = 6
	return _mesh(parent, sm, pos, c, mid)

func _mesh(parent: Node3D, mesh: Mesh, pos: Vector3, c: Color, mid: int, rough := 0.8) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if mid == ARMADURA:
		# placa de aço: reflexo e brilho de metal (referência: o cavaleiro do
		# vídeo, cinza com luz batendo nas placas)
		# pouco metal: o céu é uma cor escura lisa, e metal demais reflete só
		# o escuro (a armadura escura de Garran virava uma silhueta preta)
		m.metallic = 0.3
		m.roughness = 0.34
		m.metallic_specular = 0.9
		m.rim_enabled = true
		m.rim = 0.35
		m.rim_tint = 0.6
	var mi := MeshInstance3D.new()
	if mesh is PrimitiveMesh:
		(mesh as PrimitiveMesh).material = m
	else:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED  # pano: os dois lados aparecem
		mi.material_override = m
	mi.mesh = mesh
	mi.position = pos
	if look.has("material") and mid != SOMBRA:
		mid = look.material
	mi.set_meta("ascii_material", mid)
	meshes.append(mi)
	# o personagem não projeta sombra: a sombra falsa (disco) faz esse papel
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1 | (1 << (LAYER_PERSONAGEM - 1))
	parent.add_child(mi)
	return mi

## Troca o material ASCII de todas as malhas (e dos gêmeos de ID e raio-x).
## Inimigos usam isso para clarear a silhueta durante a antecipação do golpe.
func set_material(id: int) -> void:
	for mi in meshes:
		if int(mi.get_meta("ascii_material")) == SOMBRA:
			continue
		mi.set_meta("ascii_material", id)
		for c in mi.get_children():
			if c.has_meta("ascii_twin"):
				(c as GeometryInstance3D).set_instance_shader_parameter("material_id", id)

## Lâmina: seção em losango (largura w, espessura t), comprimento len ao longo
## de -y, afinando a partir de 80% até a ponta.
static func _blade_mesh(length: float, w: float, t: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [[0.0, 1.0], [0.8, 0.82], [1.0, 0.0]]
	var prof := func(k: float) -> Array:
		var hw := w * 0.5 * k
		var ht := t * 0.5 * k
		return [Vector2(-hw, 0), Vector2(0, ht), Vector2(hw, 0), Vector2(0, -ht)]
	for r in 2:
		var y0 := -length * float(rings[r][0])
		var y1 := -length * float(rings[r + 1][0])
		var a: Array = prof.call(float(rings[r][1]))
		var b: Array = prof.call(float(rings[r + 1][1]))
		for i in 4:
			var j := (i + 1) % 4
			var p0 := Vector3(a[i].x, y0, a[i].y)
			var p1 := Vector3(a[j].x, y0, a[j].y)
			var q0 := Vector3(b[i].x, y1, b[i].y)
			var q1 := Vector3(b[j].x, y1, b[j].y)
			for v in [p0, q0, p1, p1, q0, q1]:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()

# ------------------------------------------------------------------ peças

## Roupa comum: material 24 (gente da vida do mundo, Aren no prólogo) ou
## "roupa": "civil". Sem malha, sem placa, sem sobreveste de cruzado.
func _civil() -> bool:
	return int(look.get("material", -1)) == 24 or look.get("roupa", "") == "civil"

## Mulheres da vida do mundo (vestido longo e véu; roteiro: fim do séc. XII).
const MULHERES := ["Comerciante", "Companheira", "Conselheira", "MaeIvar", "Menina", "MoradoraAldeia", "MulherDoPao",
	"Peixeira", "Salgadeira", "Seris", "Viajante2", "Moradora", "Odile", "Brenna", "Ysra", "CriancaPraia2", "Crianca2"]

## Variação por pessoa (pedido do usuário: "diferenciar um do outro"). Sorteada
## pelo nome do corpo, sempre a mesma; só preenche o que a aparência não diz.
func _vary(body: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(body.name) + "|aparencia")
	var mat := int(look.get("material", -1))
	if mat == 18:
		# desertores: uns mais largos, outros mais magros
		if not look.has("largura"):
			look.largura = rng.randf_range(0.92, 1.12)
		return
	if not _civil() or body.get("is_player") == true or look.get("fixo", false):
		return
	if String(body.name) in MULHERES:
		look.mulher = true
	var skins := [Color(0.86, 0.7, 0.58), Color(0.78, 0.62, 0.5), Color(0.68, 0.5, 0.38), Color(0.55, 0.39, 0.28), Color(0.42, 0.29, 0.2)]
	var hairs := [Color(0.08, 0.06, 0.05), Color(0.18, 0.12, 0.08), Color(0.32, 0.22, 0.13), Color(0.45, 0.24, 0.12), Color(0.55, 0.53, 0.5), Color(0.82, 0.8, 0.76)]
	if not look.has("pele"):
		look.pele = skins[rng.randi() % skins.size()]
	if not look.has("cabelo"):
		look.cabelo = hairs[rng.randi() % hairs.size()]
	if not look.has("largura"):
		look.largura = rng.randf_range(0.88, 1.2)
	var saia: bool = look.get("saia", false) or look.get("cabelo_longo", false)
	if not look.has("cabelo_estilo") and not look.get("cabelo_longo", false):
		look.cabelo_estilo = ["curto", "curto", "careca", "rabo", "coque", "desgrenhado"][rng.randi() % 6]
	saia = saia or look.get("mulher", false)
	if not look.has("barba") and not saia:
		look.barba = rng.randf() < 0.45
	if not look.has("avental"):
		look.avental = rng.randf() < 0.25
	if look.get("elmo", "nenhum") == "chapeu" and not look.has("chapeu"):
		look.chapeu = ["palha", "gorro", "feltro"][rng.randi() % 3]
	elif not look.has("chapeu") and rng.randf() < 0.2:
		look.chapeu = "gorro"
	if not look.has("capuz") and not look.has("chapeu") and rng.randf() < 0.3:
		look.capuz = true
	# calça e bota com cor própria (antes a pessoa inteira era de um tom só)
	if not look.get("cor_unica", false):
		var cores: Dictionary = (look.get("cores", {}) as Dictionary).duplicate()
		var pants := [Color(0.3, 0.27, 0.22), Color(0.22, 0.22, 0.24), Color(0.36, 0.3, 0.2), Color(0.25, 0.28, 0.22), Color(0.4, 0.36, 0.3)]
		var boots := [Color(0.22, 0.16, 0.11), Color(0.16, 0.13, 0.11), Color(0.3, 0.22, 0.15)]
		cores.MAIL = pants[rng.randi() % pants.size()]
		cores.PLATE = boots[rng.randi() % boots.size()]
		look.cores = cores

## Tronco do cavaleiro: malha, sobreveste com a cruz, cinto, gola e ombreiras
## em lâminas de placa (antes eram esferas).
func _knight_torso() -> void:
	var chest := _cone(torso, 0.27, 0.22, 0.58, Vector3(0, 0.27, 0), MAIL, PERSONAGEM)
	chest.scale = Vector3(1.0, 1.0, 0.68)
	var tab := _cone(torso, 0.285, 0.245, 0.52, Vector3(0, 0.25, 0), WHITE, PERSONAGEM)
	tab.scale = Vector3(1.0, 1.0, 0.7)
	for side in ([-1.0, 1.0] if _opt("cruz", true) else []):
		var z: float = side * 0.193
		var v := _box(torso, Vector3(0.11, 0.46, 0.012), Vector3(0, 0.25, z), RED, INSIGNIA)
		v.rotation.x = side * 0.05
		_box(torso, Vector3(0.36, 0.11, 0.012), Vector3(0, 0.33, z + side * 0.004), RED, INSIGNIA)
	var belt := TorusMesh.new()
	belt.inner_radius = 0.22
	belt.outer_radius = 0.285
	var bl := _mesh(torso, belt, Vector3(0, 0.0, 0), LEATHER, ARMADURA)
	bl.scale = Vector3(1.0, 0.7, 0.72)
	_box(torso, Vector3(0.09, 0.07, 0.03), Vector3(0, 0.0, -0.205), STEEL, ARMADURA)   # fivela
	# camal de malha e a gola do manto (facetada, não uma bola)
	_cone(torso, 0.15, 0.25, 0.18, Vector3(0, 0.6, 0), MAIL, PERSONAGEM)
	var collar := _cone(torso, 0.2, 0.36, 0.14, Vector3(0, 0.52, 0.02), WHITE, PERSONAGEM)
	collar.scale = Vector3(1.0, 1.0, 0.78)
	(collar.mesh as CylinderMesh).radial_segments = 8
	if _opt("ombreiras", true):
		for s in [-1.0, 1.0]:
			# três lâminas que descem em leque sobre o ombro, a de cima maior,
			# com a borda dobrada (o filtro desenha o contorno nas arestas)
			var lames := [[Vector3(0.26, 0.05, 0.28), Vector3(0.33, 0.6, 0.0), -0.35],
				[Vector3(0.22, 0.045, 0.25), Vector3(0.4, 0.53, 0.0), -0.62],
				[Vector3(0.17, 0.04, 0.22), Vector3(0.45, 0.46, 0.0), -0.9]]
			for l in lames:
				var sz: Vector3 = l[0]
				var p: Vector3 = l[1]
				var pl := _box(torso, sz, Vector3(s * p.x, p.y, p.z), PLATE, ARMADURA)
				pl.rotation.z = s * float(l[2])
			var rim := _box(torso, Vector3(0.24, 0.025, 0.03), Vector3(s * 0.33, 0.63, -0.14), STEEL, ARMADURA)
			rim.rotation.z = s * -0.35

## Tronco de roupa comum: túnica com cinto de corda, gola aberta e, às vezes,
## avental.
func _civil_torso(wid: float) -> void:
	var tun := _cone(torso, 0.25 * wid, 0.27 * wid, 0.6, Vector3(0, 0.26, 0), WHITE, PERSONAGEM)
	tun.scale = Vector3(1.0, 1.0, 0.72)
	var belt := TorusMesh.new()
	belt.inner_radius = 0.24 * wid
	belt.outer_radius = 0.275 * wid
	var bl := _mesh(torso, belt, Vector3(0, 0.0, 0), LEATHER, PERSONAGEM)
	bl.scale = Vector3(1.0, 0.5, 0.74)
	var neck := _cone(torso, 0.11, 0.2 * wid, 0.1, Vector3(0, 0.58, 0), WHITE.darkened(0.12), PERSONAGEM)
	neck.scale = Vector3(1.0, 1.0, 0.8)
	_box(torso, Vector3(0.05, 0.12, 0.01), Vector3(0, 0.5, -0.19), WHITE.darkened(0.3), PERSONAGEM)   # abertura da gola
	if _opt("avental", false):
		var ap := _box(torso, Vector3(0.34 * wid, 0.62, 0.015), Vector3(0, -0.1, -0.205), Color(0.74, 0.7, 0.6), PERSONAGEM)
		ap.rotation.x = 0.06
	if _opt("cruz", false):
		# o capelão: cruz de madeira no peito, pendurada
		_box(torso, Vector3(0.03, 0.12, 0.012), Vector3(0, 0.36, -0.2), Color(0.5, 0.36, 0.2), PERSONAGEM)
		_box(torso, Vector3(0.08, 0.025, 0.012), Vector3(0, 0.39, -0.2), Color(0.5, 0.36, 0.2), PERSONAGEM)

## Cabeça: elmo fechado, chapéu de ferro, ou rosto com cabelo, barba e chapéu.
func _head(civil: bool) -> void:
	var elmo: String = _opt("elmo", "fechado")
	if elmo == "nenhum" or (civil and elmo == "chapeu"):
		var skin: Color = _opt("pele", Color(0.78, 0.62, 0.5))
		var hair: Color = _opt("cabelo", Color(0.18, 0.12, 0.08))
		_cone(head, 0.055, 0.065, 0.1, Vector3(0, 0.03, 0), skin, PERSONAGEM)   # pescoço
		var face := _sphere(head, 0.13, Vector3(0, 0.15, 0), skin, PERSONAGEM)
		face.scale = Vector3(0.92, 1.12, 1.0)
		_box(head, Vector3(0.03, 0.05, 0.04), Vector3(0, 0.14, -0.13), skin.darkened(0.08), PERSONAGEM)   # nariz
		var style: String = _opt("cabelo_estilo", "curto")
		if _opt("cabelo_longo", false):
			var cap := _sphere(head, 0.14, Vector3(0, 0.2, 0.025), hair, PERSONAGEM)
			cap.scale = Vector3(1.0, 0.85, 1.05)
			var back := _cone(head, 0.12, 0.16, 0.42, Vector3(0, 0.02, 0.08), hair, PERSONAGEM)
			back.scale = Vector3(1.0, 1.0, 0.6)
		elif style != "careca":
			var cap2 := _sphere(head, 0.14, Vector3(0, 0.205, 0.03), hair, PERSONAGEM)
			cap2.scale = Vector3(1.02, 0.78 if style != "desgrenhado" else 0.95, 1.06)
			match style:
				"rabo":
					var tail := _cone(head, 0.04, 0.025, 0.2, Vector3(0, 0.1, 0.15), hair, PERSONAGEM)
					tail.rotation.x = 0.4
				"coque":
					_sphere(head, 0.06, Vector3(0, 0.27, 0.1), hair, PERSONAGEM)
		else:
			var fringe := _sphere(head, 0.135, Vector3(0, 0.14, 0.04), hair, PERSONAGEM)
			fringe.scale = Vector3(1.0, 0.5, 0.9)   # coroa raspada: só a volta de trás
		if _opt("barba", false):
			var beard := _box(head, Vector3(0.17, 0.11, 0.08), Vector3(0, 0.06, -0.08), hair, PERSONAGEM)
			beard.rotation.x = 0.15
		match String(_opt("chapeu", "")):
			"palha":
				var brim := _cone(head, 0.2, 0.3, 0.03, Vector3(0, 0.25, 0), Color(0.78, 0.68, 0.42), PERSONAGEM)
				(brim.mesh as CylinderMesh).radial_segments = 10
				_cone(head, 0.1, 0.15, 0.12, Vector3(0, 0.31, 0), Color(0.78, 0.68, 0.42), PERSONAGEM)
			"gorro":
				var g := _cone(head, 0.05, 0.15, 0.16, Vector3(0, 0.28, 0.02), WHITE.darkened(0.4), PERSONAGEM)
				g.rotation.x = 0.3
			"feltro":
				_cone(head, 0.24, 0.24, 0.025, Vector3(0, 0.25, 0), LEATHER.lightened(0.1), PERSONAGEM)
				_cone(head, 0.12, 0.14, 0.11, Vector3(0, 0.31, 0), LEATHER.lightened(0.1), PERSONAGEM)
		if _opt("capuz", false):
			var hood := _sphere(head, 0.17, Vector3(0, 0.18, 0.04), WHITE.darkened(0.25), PERSONAGEM)
			hood.scale = Vector3(1.05, 1.05, 1.15)
	elif elmo == "chapeu":
		# chapéu de ferro (kettle hat) de soldado comum, rosto à mostra
		_sphere(head, 0.15, Vector3(0, 0.14, 0), MAIL, PERSONAGEM)
		var brim2 := _cone(head, 0.17, 0.3, 0.06, Vector3(0, 0.22, 0), PLATE, ARMADURA)
		(brim2.mesh as CylinderMesh).radial_segments = 10
		_cone(head, 0.06, 0.17, 0.14, Vector3(0, 0.32, 0), PLATE, ARMADURA)
	else:
		_cone(head, 0.158, 0.168, 0.3, Vector3(0, 0.15, 0), PLATE, ARMADURA, 0.35)
		_cone(head, 0.02, 0.158, 0.16, Vector3(0, 0.38, 0), PLATE, ARMADURA, 0.35)
		_box(head, Vector3(0.26, 0.035, 0.02), Vector3(0, 0.2, -0.163), Color.BLACK, SOMBRA)
		_box(head, Vector3(0.035, 0.12, 0.02), Vector3(0, 0.11, -0.168), Color.BLACK, SOMBRA)

## Mão: punho, palma, dedos dobrados para dentro e polegar (antes uma bola).
## Na armadura é a manopla, com o punho em sino.
func _hand(el: Node3D, s: float, c: Color, mid: int) -> void:
	if mid == ARMADURA:
		_cone(el, 0.06, 0.082, 0.06, Vector3(0, -0.255, 0), c, mid)   # punho da manopla
	_box(el, Vector3(0.08, 0.085, 0.045), Vector3(0, -0.31, -0.005), c, mid)       # palma
	var fingers := _box(el, Vector3(0.075, 0.07, 0.035), Vector3(0, -0.37, -0.02), c, mid)
	fingers.rotation.x = -0.55
	var tips := _box(el, Vector3(0.07, 0.035, 0.03), Vector3(0, -0.395, -0.05), c.darkened(0.08), mid)
	tips.rotation.x = -1.1
	var thumb := _box(el, Vector3(0.025, 0.06, 0.028), Vector3(-s * 0.045, -0.315, -0.035), c, mid)
	thumb.rotation.z = -s * 0.5
