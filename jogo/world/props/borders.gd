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
