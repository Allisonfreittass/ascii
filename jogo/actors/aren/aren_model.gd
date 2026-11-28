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

const MAIL := Color(0.55, 0.57, 0.6)
const WHITE := Color(0.88, 0.87, 0.83)
const RED := Color(0.62, 0.1, 0.08)
const LEATHER := Color(0.26, 0.19, 0.14)
const PLATE := Color(0.3, 0.32, 0.36)
const STEEL := Color(0.8, 0.83, 0.88)

## Camada visual 5: só o personagem. A luz de recorte de aren.gd ilumina só ela.
const LAYER_PERSONAGEM := 5
const CAPE := Color(0.5, 0.12, 0.1)

## Comprimentos da perna (usados pela cinemática em aren.gd).
const THIGH := 0.44
const SHIN := 0.42
const FOOT_H := 0.08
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

func build(body: Node3D) -> void:
	root = _pivot(body, Vector3.ZERO)
	pelvis = _pivot(root, Vector3(0, HIP_Y, 0))

	# pernas: coxa de malha (cápsula), joelheira, greva cônica, sapato arredondado
	for s in [-1.0, 1.0]:
		var thigh := _pivot(pelvis, Vector3(s * 0.13, 0, 0))
		_capsule(thigh, 0.105, THIGH + 0.12, Vector3(0, -THIGH * 0.5, 0), MAIL, PERSONAGEM)
		var knee := _pivot(thigh, Vector3(0, -THIGH, 0))
		_sphere(knee, 0.085, Vector3(0, 0, -0.06), PLATE, ARMADURA)
		_cone(knee, 0.098, 0.075, SHIN, Vector3(0, -SHIN * 0.5, 0), PLATE, ARMADURA)
		var ankle := _pivot(knee, Vector3(0, -SHIN, 0))
		var foot := _sphere(ankle, 0.09, Vector3(0, -0.04, -0.07), PLATE, ARMADURA)
		foot.scale = Vector3(1.0, 0.55, 1.85)
		thighs.append(thigh)
		knees.append(knee)
		ankles.append(ankle)

	# abas da sobreveste: faixas curvas na frente e atrás, empurradas pelas coxas
	for front in [true, false]:
		var flap := _pivot(pelvis, Vector3(0, 0.04, -0.17 if front else 0.17))
		var m := _strip(0.25, 0.17, 0.29, 0.2, 0.52, 110.0, 180.0 if front else 0.0)
		_mesh(flap, m, Vector3.ZERO, WHITE, PERSONAGEM)
		var hem := _strip(0.29, 0.2, 0.295, 0.205, 0.05, 110.0, 180.0 if front else 0.0)
		_mesh(flap, hem, Vector3(0, -0.47, 0), RED, INSIGNIA)
		flaps.append(flap)

	# tronco em barril: malha, sobreveste por cima, cruz grande, cinto (toro) com fivela
	torso = _pivot(pelvis, Vector3(0, 0.06, 0))
	var chest := _cone(torso, 0.27, 0.22, 0.58, Vector3(0, 0.27, 0), MAIL, PERSONAGEM)
	chest.scale = Vector3(1.0, 1.0, 0.68)
	var tab := _cone(torso, 0.285, 0.245, 0.52, Vector3(0, 0.25, 0), WHITE, PERSONAGEM)
	tab.scale = Vector3(1.0, 1.0, 0.7)
	for side in [-1.0, 1.0]:
		var z: float = side * 0.193
		var v := _box(torso, Vector3(0.11, 0.46, 0.012), Vector3(0, 0.25, z), RED, INSIGNIA)
		v.rotation.x = side * 0.05
		_box(torso, Vector3(0.36, 0.11, 0.012), Vector3(0, 0.33, z + side * 0.004), RED, INSIGNIA)
	var belt := TorusMesh.new()
	belt.inner_radius = 0.22
	belt.outer_radius = 0.285
	var bl := _mesh(torso, belt, Vector3(0, 0.0, 0), LEATHER, ARMADURA)
	bl.scale = Vector3(1.0, 0.7, 0.72)
	var buckle := _sphere(torso, 0.05, Vector3(0, 0.0, -0.2), STEEL, ARMADURA)
	buckle.scale = Vector3(1.2, 1.0, 0.4)
	# camal de malha e manto branco sobre os ombros
	_cone(torso, 0.15, 0.25, 0.18, Vector3(0, 0.6, 0), MAIL, PERSONAGEM)
	var mantle := SphereMesh.new()
	mantle.radius = 0.36
	mantle.height = 0.3
	var mt := _mesh(torso, mantle, Vector3(0, 0.52, 0.03), WHITE, PERSONAGEM)
	mt.scale = Vector3(1.2, 0.6, 0.85)
	# ombreiras de placa em camadas arredondadas
	for s in [-1.0, 1.0]:
		var pd := _sphere(torso, 0.17, Vector3(s * 0.34, 0.52, 0), PLATE, ARMADURA)
		pd.scale = Vector3(1.0, 0.78, 1.1)
		var lame := _sphere(torso, 0.15, Vector3(s * 0.39, 0.42, 0), PLATE, ARMADURA)
		lame.scale = Vector3(0.9, 0.4, 1.05)
		lame.rotation.z = s * -0.45

	# elmo pontudo (sugarloaf), fenda e respiro escuros, cruz no topo
	head = _pivot(torso, Vector3(0, 0.66, 0))
	_cone(head, 0.158, 0.168, 0.3, Vector3(0, 0.15, 0), PLATE, ARMADURA, 0.35)
	_cone(head, 0.02, 0.158, 0.16, Vector3(0, 0.38, 0), PLATE, ARMADURA, 0.35)
	_box(head, Vector3(0.26, 0.035, 0.02), Vector3(0, 0.2, -0.163), Color.BLACK, SOMBRA)
	_box(head, Vector3(0.035, 0.12, 0.02), Vector3(0, 0.11, -0.168), Color.BLACK, SOMBRA)
	_box(head, Vector3(0.025, 0.13, 0.025), Vector3(0, 0.51, 0), WHITE, PERSONAGEM)
	_box(head, Vector3(0.09, 0.025, 0.025), Vector3(0, 0.53, 0), WHITE, PERSONAGEM)

	# braços: malha em cima, braçal cônico e manopla arredondada
	for s in [-1.0, 1.0]:
		var sh := _pivot(torso, Vector3(s * 0.35, 0.47, 0))
		_capsule(sh, 0.078, 0.38, Vector3(0, -0.15, 0), MAIL, PERSONAGEM)
		var el := _pivot(sh, Vector3(0, -0.31, 0))
		_sphere(el, 0.075, Vector3(0, 0, 0.02), PLATE, ARMADURA)
		_cone(el, 0.078, 0.065, 0.26, Vector3(0, -0.13, 0), PLATE, ARMADURA)
		var hand := _sphere(el, 0.072, Vector3(0, -0.3, 0), PLATE, ARMADURA)
		hand.scale = Vector3(1.0, 1.2, 1.15)
		shoulders.append(sh)
		elbows.append(el)

	# espada larga na mão direita: pomo, punho, guarda em cruz, lâmina com brilho
	sword = _pivot(elbows[1], Vector3(0, -0.31, 0))
	sword.set_meta("ascii_material", METAL)
	_sphere(sword, 0.04, Vector3(0, 0.12, 0), STEEL, METAL)
	_cone(sword, 0.024, 0.024, 0.2, Vector3(0, 0.01, 0), LEATHER, METAL)
	_box(sword, Vector3(0.38, 0.05, 0.06), Vector3(0, -0.1, 0), STEEL, METAL)
	var blade := _box(sword, Vector3(0.075, 1.05, 0.02), Vector3(0, -0.65, 0), STEEL, METAL, 0.25)
	var bm := blade.mesh.material as StandardMaterial3D
	bm.emission_enabled = true
	bm.emission = Color(0.45, 0.65, 1.0)
	bm.emission_energy_multiplier = 0.6

	# carta na mão esquerda
	var letter := _box(elbows[0], Vector3(0.24, 0.015, 0.18), Vector3(0, -0.34, -0.09), Color(0.95, 0.92, 0.82), PERSONAGEM)
	letter.rotation.x = -0.4

	# capa vermelha longa: quatro faixas curvas que envolvem as costas e abrem
	# para baixo, presas sob o manto
	var parent := _pivot(torso, Vector3(0, 0.56, 0.2))
	var lengths := [0.36, 0.36, 0.34, 0.3]
	var radii := [0.3, 0.34, 0.39, 0.44, 0.48]
	for i in 4:
		var joint := _pivot(parent, Vector3.ZERO if i == 0 else Vector3(0, -lengths[i - 1], 0))
		var strip := _strip(radii[i], radii[i] * 0.55, radii[i + 1], radii[i + 1] * 0.5, lengths[i], 150.0, 0.0)
		_mesh(joint, strip, Vector3.ZERO, CAPE, TECIDO)
		cape.append(joint)
		parent = joint

	# escudo em amêndoa nas costas, por cima da capa, com a cruz
	var shield := _pivot(torso, Vector3(-0.05, 0.22, 0.3))
	shield.rotation = Vector3(0.1, 0, 0.3)
	_box(shield, Vector3(0.5, 0.5, 0.05), Vector3(0, 0.05, 0), PLATE, ARMADURA)
	var tip := PrismMesh.new()
	tip.size = Vector3(0.5, 0.36, 0.05)
	var tp := _mesh(shield, tip, Vector3(0, -0.38, 0), PLATE, ARMADURA)
	tp.rotation.z = PI
	_box(shield, Vector3(0.09, 0.62, 0.012), Vector3(0, -0.04, 0.032), RED, INSIGNIA)
	_box(shield, Vector3(0.38, 0.09, 0.012), Vector3(0, 0.12, 0.032), RED, INSIGNIA)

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
	var mi := MeshInstance3D.new()
	if mesh is PrimitiveMesh:
		(mesh as PrimitiveMesh).material = m
	else:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED  # pano: os dois lados aparecem
		mi.material_override = m
	mi.mesh = mesh
	mi.position = pos
	mi.set_meta("ascii_material", mid)
	# o personagem não projeta sombra: a sombra falsa (disco) faz esse papel
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1 | (1 << (LAYER_PERSONAGEM - 1))
	parent.add_child(mi)
	return mi
