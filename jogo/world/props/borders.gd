## Bordas naturais do mundo (pedido do usuário: "pra não ter parede invisível
## poderia ser penhascos e mares"). O limite do que se pode andar passa a ser
## geografia: paredão de rocha nos lados e no fundo, e a beira de uma ravina
## do lado da câmera (um paredão ali taparia Aren). A colisão fica onde a
## rocha está; o mar e o rio seguem sendo água.
## Ver tecnico/arquitetura.md §8 (mundo contínuo: as bordas são geografia).
extends RefCounted

const LowPoly := preload("res://world/props/lowpoly.gd")

## Paredão de a até b. `out` aponta para fora do mundo (normalizado no plano).
## Duas fileiras: a da frente (5–9 m) e a de trás, mais alta (serra).
## Por cima: manta de capim (top_mid) e pinheiros na fileira de trás (tree_mid);
## top_mid < 0 deixa a rocha nua.
static func cliff(parent: Node3D, a: Vector3, b: Vector3, out: Vector3, col: Color, mid: int, seed: int,
		h_min := 5.0, h_max := 9.0, base_y := -0.3, top_mid := 21, tree_mid := 10) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var d := b - a
	d.y = 0.0
	var length := d.length()
	d /= length
	out = Vector3(out.x, 0, out.z).normalized()
	var yaw := atan2(-d.z, d.x)    # eixo x local ao longo da borda
	var n := maxi(1, int(length / 3.5))
	var seg := length / n
	for row in 2:
		for i in n:
			var h := rng.randf_range(h_min, h_max) * (1.0 if row == 0 else 1.7)
			var depth := rng.randf_range(2.5, 4.0) * (1.0 if row == 0 else 1.6)
			var size := Vector3(seg * rng.randf_range(1.1, 1.35), h, depth)
			var c := a + d * (seg * (i + 0.5)) + out * (depth * 0.5 + row * 3.2 + rng.randf_range(-0.3, 0.4))
			var mi := MeshInstance3D.new()
			mi.mesh = LowPoly.crag(size, col.darkened(rng.randf_range(0.0, 0.18) + row * 0.12), seed * 31 + row * 1000 + i)
			mi.position = Vector3(c.x, base_y + h * 0.5, c.z)
			mi.rotation.y = yaw + rng.randf_range(-0.12, 0.12)
			mi.set_meta("ascii_material", mid)
			parent.add_child(mi)
			if top_mid >= 0:
				# capim no topo, cobrindo a borda irregular do rochedo
				var tf := MeshInstance3D.new()
				tf.mesh = LowPoly.turf(Vector3(size.x * 1.02, h * 0.22, size.z * 1.02), Color(0.2, 0.3, 0.16), seed * 53 + row * 1000 + i)
				tf.position = Vector3(c.x, base_y + h * 0.93, c.z)
				tf.rotation.y = mi.rotation.y
				tf.set_meta("ascii_material", top_mid)
				parent.add_child(tf)
				# pinheiros (mais na fileira de trás: a serra coberta de mata)
				var trees := rng.randi_range(1, 3) if row == 1 else (1 if rng.randf() < 0.35 else 0)
				for k in trees:
					var pt := MeshInstance3D.new()
					var th := rng.randf_range(4.0, 7.5)
					pt.mesh = LowPoly.pine(th, Color(0.14, 0.24, 0.15), seed * 59 + row * 1000 + i * 7 + k)
					var off := d * rng.randf_range(-seg * 0.4, seg * 0.4) + out * rng.randf_range(-depth * 0.3, depth * 0.3)
					pt.position = Vector3(c.x, base_y + h * 1.02, c.z) + off
					pt.set_meta("ascii_material", tree_mid)
					parent.add_child(pt)
	_wall(parent, a + out * 0.4, b + out * 0.4, 8.0, 0.8)

## Beira de ravina de a até b (lado da câmera): pedras baixas na beira, a
## face de rocha descendo para o escuro e a colisão na beira.
static func ravine(parent: Node3D, a: Vector3, b: Vector3, out: Vector3, col: Color, mid: int, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var d := b - a
	d.y = 0.0
	var length := d.length()
	d /= length
	out = Vector3(out.x, 0, out.z).normalized()
	var yaw := atan2(-d.z, d.x)
	# pedras na beira
	var k := 0
	var t := 0.0
	while t < length:
		var p := a + d * t + out * rng.randf_range(0.1, 0.5)
		var mi := MeshInstance3D.new()
		mi.mesh = LowPoly.rock(rng.randf_range(0.3, 0.65), col.lightened(0.05), seed * 17 + k, 0.4)
		mi.position = Vector3(p.x, 0.0, p.z)
		mi.rotation.y = rng.randf() * TAU
		mi.set_meta("ascii_material", mid)
		parent.add_child(mi)
		t += rng.randf_range(0.9, 1.7)
		k += 1
	# a face descendo
	var n := maxi(1, int(length / 4.0))
	var seg := length / n
	for i in n:
		var h := rng.randf_range(7.0, 11.0)
		var size := Vector3(seg * 1.2, h, rng.randf_range(1.2, 2.0))
		var c := a + d * (seg * (i + 0.5)) + out * (0.9 + rng.randf_range(0.0, 0.5))
		var mi := MeshInstance3D.new()
		mi.mesh = LowPoly.crag(size, col.darkened(0.25 + rng.randf_range(0.0, 0.15)), seed * 41 + i)
		mi.position = Vector3(c.x, -0.35 - h * 0.5, c.z)
		mi.rotation.y = yaw
		mi.set_meta("ascii_material", mid)
		parent.add_child(mi)
	_wall(parent, a + out * 0.3, b + out * 0.3, 3.0, 0.4)

## Desmoronamento sobre uma estrada (o caminho de onde Aren veio, cortado).
static func rockslide(parent: Node3D, at: Vector3, width: float, col: Color, mid: int, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in 9:
		var mi := MeshInstance3D.new()
		var r := rng.randf_range(0.5, 1.3)
		mi.mesh = LowPoly.rock(r, col.darkened(rng.randf_range(0.0, 0.2)), seed * 13 + i, 0.3)
		mi.position = at + Vector3(rng.randf_range(-width * 0.5, width * 0.5), r * 0.25, rng.randf_range(-0.8, 0.8))
		mi.rotation.y = rng.randf() * TAU
		mi.set_meta("ascii_material", mid)
		parent.add_child(mi)
	_wall(parent, at + Vector3(-width * 0.5 - 0.5, 0, -0.6), at + Vector3(width * 0.5 + 0.5, 0, -0.6), 3.0, 1.0)

static func _wall(parent: Node3D, a: Vector3, b: Vector3, h: float, thick: float) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	var d := b - a
	d.y = 0.0
	sh.size = Vector3(d.length(), h, thick)
	cs.shape = sh
	body.add_child(cs)
	var m := (a + b) * 0.5
	body.position = Vector3(m.x, h * 0.5 - 0.5, m.z)
	body.rotation.y = atan2(-d.z, d.x)
	parent.add_child(body)

## Faixa de terreno alto ao longo de a→b (2ª versão das bordas, pelas
## referências): parede em estratos com contorno irregular virada para o mundo,
## topo plano onde a grama do campo continua (height_at → GrassField), e a
## serra de rocha e pinheiros atrás (cliff). Devolve os dados para height_at.
static func ridge(parent: Node3D, a: Vector3, b: Vector3, out: Vector3, col: Color, mid: int, ground_col: Color, ground_mid: int,
		seed: int, h_min := 3.5, h_max := 6.5, depth := 7.0) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var d := Vector2(b.x - a.x, b.z - a.z)
	var length := d.length()
	d /= length
	var o := Vector2(out.x, out.z).normalized()
	var a2 := Vector2(a.x, a.z)
	var step := 1.6
	var n := int(length / step) + 1
	step = length / (n - 1)
	var heights := PackedFloat32Array()
	var inner := PackedVector2Array()
	var ph := rng.randf() * TAU
	for i in n:
		var t := i * step
		var k := 0.5 + 0.5 * (0.6 * sin(t * 0.11 + ph) + 0.4 * sin(t * 0.31 + ph * 2.0))
		heights.append(lerpf(h_min, h_max, k))
		# beira irregular: entra e sai até 1,6 m (nunca para dentro do mundo)
		var j := 0.8 + 0.6 * sin(t * 0.5 + ph * 3.0) + 0.3 * sin(t * 1.7) + rng.randf_range(-0.12, 0.12)
		if i == 0 or i == n - 1:
			j = 0.3
		inner.append(a2 + d * t + o * maxf(j, 0.05))
	var outline := PackedVector2Array(inner)
	var tops := PackedFloat32Array(heights)
	for i in range(n - 1, -1, -1):
		outline.append(a2 + d * (i * step) + o * depth)
		tops.append(heights[i])
	var walls := MeshInstance3D.new()
	walls.mesh = LowPoly.strata_walls(outline, tops, -0.4, col, seed)
	walls.set_meta("ascii_material", mid)
	parent.add_child(walls)
	var top := MeshInstance3D.new()
	top.mesh = LowPoly.cap(outline, tops, ground_col)
	top.set_meta("ascii_material", ground_mid)
	parent.add_child(top)
	var body := StaticBody3D.new()
	for msh in [walls.mesh, top.mesh]:
		var cs := CollisionShape3D.new()
		cs.shape = (msh as ArrayMesh).create_trimesh_shape()
		body.add_child(cs)
	# chão por baixo da faixa inteira (da linha da borda até o fundo): entre o
	# fim do campo e a parede torta não pode haver vão para cair
	var fl := CollisionShape3D.new()
	var fs := BoxShape3D.new()
	fs.size = Vector3(length + 2.0, 1.0, depth + 2.0)
	fl.shape = fs
	var fc := a2 + d * (length * 0.5) + o * (depth * 0.5)
	fl.position = Vector3(fc.x, -0.5, fc.y)
	fl.rotation.y = atan2(-d.y, d.x)
	body.add_child(fl)
	parent.add_child(body)
	var floor_mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(length + 2.0, 0.6, depth + 2.0)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = ground_col
	bm.material = fmat
	floor_mi.mesh = bm
	floor_mi.position = Vector3(fc.x, -0.29, fc.y)
	floor_mi.rotation.y = fl.rotation.y
	floor_mi.set_meta("ascii_material", ground_mid)
	parent.add_child(floor_mi)
	# e uma trava alta na linha de fora (ninguém atravessa a faixa por baixo)
	_wall(parent, a + out * (depth + 0.5), b + out * (depth + 0.5), 14.0, 1.0)
	# pedras caídas na base e alguns pinheiros no alto (na metade de fora)
	for i in range(0, n, 2):
		if rng.randf() < 0.55:
			var p := inner[i] - o * rng.randf_range(0.2, 0.9)
			var rk := MeshInstance3D.new()
			rk.mesh = LowPoly.rock(rng.randf_range(0.25, 0.6), col.darkened(0.1), seed * 7 + i, 0.4)
			rk.position = Vector3(p.x, 0.0, p.y)
			rk.rotation.y = rng.randf() * TAU
			rk.set_meta("ascii_material", mid)
			parent.add_child(rk)
		if rng.randf() < 0.3:
			var q := a2 + d * (i * step) + o * rng.randf_range(depth * 0.5, depth - 0.8)
			var pt := MeshInstance3D.new()
			pt.mesh = LowPoly.pine(rng.randf_range(3.5, 6.0), Color(0.14, 0.24, 0.15), seed * 11 + i)
			pt.position = Vector3(q.x, heights[i], q.y)
			pt.set_meta("ascii_material", 10)
			parent.add_child(pt)
	# a serra atrás
	cliff(parent, a + out * depth, b + out * depth, out, col.darkened(0.1), mid, seed + 1, h_max + 3.0, h_max + 8.0)
	return {"outline": outline, "a": a2, "d": d, "step": step, "heights": heights}

## Altura do alto da faixa em p, ou -1 se p não está nela.
static func height_at(r: Dictionary, p: Vector2) -> float:
	if not Geometry2D.is_point_in_polygon(p, r.outline):
		return -1.0
	var t: float = (p - (r.a as Vector2)).dot(r.d) / float(r.step)
	var h: PackedFloat32Array = r.heights
	var i := clampi(int(t), 0, h.size() - 2)
	return lerpf(h[i], h[i + 1], clampf(t - i, 0.0, 1.0))
