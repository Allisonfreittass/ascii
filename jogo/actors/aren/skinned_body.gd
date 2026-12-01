## Corpo de verdade para os personagens (pedido do usuário, caminho B: "um
## personagem 3D de verdade"). Modelos CC0 de Quaternius (actors/modelos/,
## LICENCA.txt): o corpo com a roupa (camponês ou patrulheiro), a cabeça
## recortada do corpo-base, cabelo, barba e sobrancelhas.
##
## A animação continua a nossa, por código, nos pivôs de aren_model.gd: a cada
## quadro (sync) cada osso copia a rotação do seu pivô. No começo (attach) se
## guarda, para cada osso, a diferença entre o pivô em repouso e o osso em
## repouso; os braços do modelo vêm abertos (pose em T) e são baixados para
## ficar como os nossos em repouso (ao longo do corpo).
extends RefCounted

const DIR := "res://actors/modelos/"
## Altura do quadril do modelo (0,949 m) → a nossa (0,94 m).
const K := 0.94 / 0.949
## Ossos que seguem um pivô (o resto segue o pai em repouso).
const MAP := {
	"pelvis": "pelvis", "spine_01": "torso", "Head": "head",
	"thigh_l": "thigh0", "calf_l": "knee0", "foot_l": "ankle0",
	"thigh_r": "thigh1", "calf_r": "knee1", "foot_r": "ankle1",
	"upperarm_l": "sh0", "lowerarm_l": "el0",
	"upperarm_r": "sh1", "lowerarm_r": "el1",
}
## Dedos dobrados (mão fechada no punho da espada ou à toa).
const CURL := {"index": 0.9, "middle": 1.0, "ring": 1.05, "pinky": 1.1}

static var _head_cache := {}
static var _warm: Array = []

## Carrega os modelos uma vez no começo (senão a primeira pessoa de cada tipo
## que aparece no mundo contínuo trava um quadro carregando o glTF).
static func warm() -> void:
	if not _warm.is_empty():
		return
	for f in ["Male_Peasant", "Female_Peasant", "Male_Ranger", "Superhero_Male_FullBody", "Superhero_Female_FullBody",
			"Hair_Buzzed", "Hair_SimpleParted", "Hair_Long", "Hair_Buns", "Hair_Beard", "Eyebrows_Regular", "Eyebrows_Female"]:
		_warm.append(load(DIR + f + ".gltf"))
	for g in ["T_Ranger_BaseColor_cinza.png", "T_Peasant_BaseColor_cinza.png"]:
		_warm.append(load(DIR + g))

var holder: Node3D
var skel: Skeleton3D
var female := false
var _maps := []          # [osso, pivô, offset Basis, é pelve]
var _rest_local: Array[Transform3D] = []
var _parent: PackedInt32Array
var _pelvis_off := Vector3.ZERO
var _curl := {}          # osso → Quaternion (local) dos dedos
var meshes: Array[MeshInstance3D] = []
var _hidden := {}        # osso → true (parte decepada: some com os filhos)

## Posição de repouso de um osso no espaço do corpo (Aren olha para -Z, sola em
## y = -0,9).
func rest_pos(bone: String) -> Vector3:
	var i := skel.find_bone(bone)
	var p := skel.get_bone_global_rest(i).origin
	return Vector3(-p.x, p.y, -p.z) * K + Vector3(0, -0.9, 0)

## Carrega o modelo (ainda fora da árvore do corpo) para ler as medidas.
func prepare(look: Dictionary) -> void:
	female = look.get("saia", false) or look.get("cabelo_longo", false) or look.get("mulher", false)
	var civil: bool = int(look.get("material", -1)) == 24 or look.get("roupa", "") == "civil"
	var outfit: String
	if civil or female:
		outfit = "Female_Peasant" if female else "Male_Peasant"
	else:
		outfit = "Male_Ranger"
	var inst: Node3D = (load(DIR + outfit + ".gltf") as PackedScene).instantiate()
	holder = Node3D.new()
	holder.name = "Corpo"
	holder.rotation.y = PI
	holder.scale = Vector3.ONE * K
	holder.position.y = -0.9
	holder.add_child(inst)
	skel = inst.find_child("Skeleton3D", true, false) as Skeleton3D
	_parent.resize(skel.get_bone_count())
	for b in skel.get_bone_count():
		_parent[b] = skel.get_bone_parent(b)
		_rest_local.append(skel.get_bone_rest(b))
	for mi in skel.get_children():
		if mi is MeshInstance3D:
			meshes.append(mi)
	# capuz do patrulheiro: some debaixo de elmo ou chapéu
	# ombreira de placa e braçadeira são de outra época (a placa vem só no séc.
	# XIV): o cruzado é malha da cabeça aos pés, com a sobreveste por cima
	for nm in ["*Head_Hood", "*Acc_Pauldron", "*Arms_Bracer"]:
		var part := skel.find_child(nm, false, false)
		if part:
			part.free()
	meshes = meshes.filter(func(m): return is_instance_valid(m))
	_add_head(look)
	_add_hair(look)
	_tint(look)

## Liga ao corpo: o modelo vai para debaixo do pivô raiz e cada osso guarda a
## diferença para o seu pivô.
func attach(root: Node3D, pivots: Dictionary) -> void:
	root.add_child(holder)
	var hold_inv := holder.transform.affine_inverse()
	for b in skel.get_bone_count():
		var nm := skel.get_bone_name(b)
		if not MAP.has(nm):
			continue
		var pv: Node3D = pivots[MAP[nm]]
		var rel := hold_inv * _to_root(pv, root)
		var pb := rel.basis.orthonormalized()
		var rest := skel.get_bone_global_rest(b).basis.orthonormalized()
		var desired := _align(b, nm) * rest
		_maps.append([b, pv, pb.inverse() * desired, nm == "pelvis"])
		if nm == "pelvis":
			_pelvis_off = skel.get_bone_global_rest(b).origin - rel.origin
	for b in skel.get_bone_count():
		var nm2 := skel.get_bone_name(b)
		for f in CURL:
			if nm2.begins_with(f + "_0") and not nm2.contains("leaf"):
				_curl[b] = Quaternion(Vector3.RIGHT, float(CURL[f]) * (0.75 if nm2.contains("_01_") else 1.0))
	sync(root)

## Baixa os braços da pose em T: o osso do braço passa a apontar para baixo.
func _align(b: int, nm: String) -> Basis:
	if not (nm.begins_with("upperarm") or nm.begins_with("lowerarm")):
		return Basis.IDENTITY
	var side := "l" if nm.ends_with("_l") else "r"
	var up := skel.find_bone("upperarm_" + side)
	var lo := skel.find_bone("lowerarm_" + side)
	var dir := (skel.get_bone_global_rest(lo).origin - skel.get_bone_global_rest(up).origin).normalized()
	return Basis(Quaternion(dir, Vector3.DOWN))

static func _to_root(n: Node3D, root: Node3D) -> Transform3D:
	var t := n.transform
	var p := n.get_parent() as Node3D
	while p != null and p != root:
		t = p.transform * t
		p = p.get_parent() as Node3D
	return t

## Copia a pose dos pivôs para os ossos (chamado a cada quadro, depois da animação).
func sync(root: Node3D) -> void:
	if skel == null or not is_instance_valid(skel):
		return
	var hold_inv := holder.transform.affine_inverse()
	var n := skel.get_bone_count()
	var glob: Array[Transform3D] = []
	glob.resize(n)
	var mapped := {}
	for m in _maps:
		var rel := hold_inv * _to_root(m[1], root)
		var g := Transform3D(rel.basis.orthonormalized() * (m[2] as Basis), Vector3.ZERO)
		if m[3]:
			g.origin = rel.origin + _pelvis_off
		mapped[m[0]] = [g, m[3]]
	for b in n:
		var par := _parent[b]
		var pg: Transform3D = glob[par] if par >= 0 else Transform3D.IDENTITY
		var g2: Transform3D
		if mapped.has(b):
			var mm: Array = mapped[b]
			g2 = mm[0]
			if not mm[1]:
				g2.origin = (pg * _rest_local[b]).origin
		else:
			g2 = pg * _rest_local[b]
			if _curl.has(b):
				g2.basis = g2.basis * Basis(_curl[b])
		glob[b] = g2
		var loc := pg.affine_inverse() * g2
		skel.set_bone_pose_position(b, loc.origin)
		skel.set_bone_pose_rotation(b, loc.basis.orthonormalized().get_rotation_quaternion())
		if _hidden.has(b):
			skel.set_bone_pose_scale(b, Vector3.ONE * 0.001)

## Decepar: a cabeça ou o braço direito somem do corpo (o pedaço que voa é
## montado por aren_model.sever_piece).
func hide_part(part: String) -> void:
	var b := skel.find_bone("Head" if part == "cabeca" else "upperarm_r")
	if b >= 0:
		_hidden[b] = true

# ------------------------------------------------------------------ cabeça e cabelo

## A cabeça e o pescoço do corpo-base (o corpo da roupa não tem cabeça): só os
## triângulos acima do ombro, com a mesma pele (skin) do modelo.
func _add_head(look: Dictionary) -> void:
	var key := "female" if female else "male"
	var base_path := DIR + ("Superhero_Female_FullBody" if female else "Superhero_Male_FullBody") + ".gltf"
	var base: Node3D = (load(base_path) as PackedScene).instantiate()
	var bskel := base.find_child("Skeleton3D", true, false) as Skeleton3D
	for mi in bskel.get_children():
		if not (mi is MeshInstance3D):
			continue
		var src := mi as MeshInstance3D
		var mesh: Mesh = src.mesh
		if src.name.begins_with("SuperHero") or src.name.begins_with("Superhero"):
			if not _head_cache.has(key):
				_head_cache[key] = _cut_head(src.mesh as ArrayMesh, 1.47 if not female else 1.4)
			mesh = _head_cache[key]
		var h := MeshInstance3D.new()
		h.name = "Cabeca_" + String(src.name)
		h.mesh = mesh
		h.skin = src.skin
		# materiais antes de entrar na árvore: a malha recortada não guarda o
		# material da superfície, e o renderizador reclamava ("material is null")
		for s in src.mesh.get_surface_count():
			var mat := src.get_active_material(s)
			if mat:
				h.set_surface_override_material(s, mat)
		skel.add_child(h)
		h.skeleton = NodePath("..")
		meshes.append(h)
	base.free()

static func _cut_head(src: ArrayMesh, min_y: float) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var arr := src.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var keep := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			if v[idx[t]].y > min_y and v[idx[t + 1]].y > min_y and v[idx[t + 2]].y > min_y:
				keep.append(idx[t])
				keep.append(idx[t + 1])
				keep.append(idx[t + 2])
		if keep.is_empty():
			keep = PackedInt32Array([idx[0], idx[1], idx[2]])
		arr[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, src.surface_get_format(s) & ~Mesh.ARRAY_FORMAT_INDEX | Mesh.ARRAY_FORMAT_INDEX)
		var sm := src.surface_get_material(s)
		if sm:
			out.surface_set_material(s, sm)
	return out

func _add_hair(look: Dictionary) -> void:
	var names := []
	if look.get("cabelo_longo", false):
		names.append("Hair_Long")
	else:
		match str(look.get("cabelo_estilo", "curto")):
			"careca":
				pass
			"curto":
				names.append("Hair_Buzzed")
			"coque":
				names.append("Hair_Buns")
			_:
				names.append("Hair_SimpleParted")
	if look.get("barba", false):
		names.append("Hair_Beard")
	if look.get("mulher", false) and not look.get("cabelo_longo", false):
		names = []   # o véu cobre o cabelo
	names.append("Eyebrows_Female" if female else "Eyebrows_Regular")
	# só com a cabeça à mostra (elmo e chapéu de ferro cobrem)
	if str(look.get("elmo", "nenhum")) == "fechado" or (str(look.get("elmo", "nenhum")) == "chapeu" and int(look.get("material", -1)) != 24):
		names = names.filter(func(x): return x == "Hair_Beard")
	var head_b := skel.find_bone("Head")
	var att := BoneAttachment3D.new()
	att.bone_name = "Head"
	skel.add_child(att)
	var inv := skel.get_bone_global_rest(head_b).affine_inverse()
	var hair_c: Color = look.get("cabelo", Color(0.18, 0.12, 0.08))
	for nm in names:
		var sc: Node3D = (load(DIR + nm + ".gltf") as PackedScene).instantiate()
		for mi in sc.find_children("*", "MeshInstance3D", true, false):
			var src := mi as MeshInstance3D
			var h := MeshInstance3D.new()
			h.name = nm
			h.mesh = src.mesh
			h.transform = inv * src.transform
			var m := StandardMaterial3D.new()
			m.albedo_color = hair_c
			m.roughness = 0.9
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			h.material_override = m
			att.add_child(h)
			meshes.append(h)
		sc.free()

## Cores por pessoa: a roupa puxa para a cor da aparência (WHITE), a pele para
## o tom sorteado. A textura continua por baixo (costuras, couro, dobras).
func _tint(look: Dictionary) -> void:
	var cores: Dictionary = look.get("cores", {})
	var civil: bool = int(look.get("material", -1)) == 24 or look.get("roupa", "") == "civil"
	# camponês: a túnica na cor da pessoa; soldado: o couro e o pano por baixo
	# da sobreveste no tom da malha (o verde do patrulheiro vira cinza de ferro)
	var cloth: Color = cores.get("WHITE", Color(0.88, 0.87, 0.83)) if civil or female else cores.get("MAIL", Color(0.55, 0.57, 0.6))
	var skin: Color = look.get("pele", Color(0.78, 0.62, 0.5))
	for mi in meshes:
		# cabelo e barba já têm material próprio (material_override): mexer na
		# superfície deles deixava instâncias sem material no renderizador
		if mi.mesh == null or mi.material_override != null:
			continue
		for s in mi.mesh.get_surface_count():
			var base := mi.get_active_material(s) as StandardMaterial3D
			if base == null:
				continue
			var m := base.duplicate() as StandardMaterial3D
			var nm := String(base.resource_name)
			if nm.contains("Regular") or nm.contains("Superhero") or nm.contains("SuperHero"):
				# pele: o tom da pessoa por cima da textura (a textura já é clara)
				m.albedo_color = skin.lightened(0.25)
			elif nm.contains("Eye"):
				pass
			elif String(mi.name).contains("Legs") or String(mi.name).contains("Feet"):
				# calça (meias de lã) e sapato de couro: cores próprias
				var gray2 := DIR + ("T_Ranger_BaseColor_cinza.png" if String(m.albedo_texture.resource_path if m.albedo_texture else "").contains("Ranger") else "T_Peasant_BaseColor_cinza.png")
				if ResourceLoader.exists(gray2):
					m.albedo_texture = load(gray2)
				var lc: Color = cores.get("PLATE" if String(mi.name).contains("Feet") else "MAIL", Color(0.3, 0.27, 0.22))
				if not civil and not female:
					lc = cores.get("MAIL", Color(0.55, 0.57, 0.6)) if String(mi.name).contains("Legs") else Color(0.32, 0.24, 0.17)
				m.albedo_color = Color(minf(lc.r * 1.5, 1.0), minf(lc.g * 1.5, 1.0), minf(lc.b * 1.5, 1.0))
			else:
				# a textura é clara: multiplicar pela cor da pessoa (com folga para
				# não escurecer demais) dá a túnica de cada um
				# textura em cinza (o verde do patrulheiro e o bege do camponês
				# sairiam por cima de qualquer cor): a cor vem toda da pessoa
				var tex := String(m.albedo_texture.resource_path if m.albedo_texture else "")
				var gray := DIR + ("T_Ranger_BaseColor_cinza.png" if tex.contains("Ranger") else "T_Peasant_BaseColor_cinza.png")
				if ResourceLoader.exists(gray):
					m.albedo_texture = load(gray)
				m.albedo_color = Color(minf(cloth.r * 1.5, 1.0), minf(cloth.g * 1.5, 1.0), minf(cloth.b * 1.5, 1.0))
			mi.set_surface_override_material(s, m)
