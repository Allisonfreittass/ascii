## Arte low-poly procedural (M8: "troca do greybox por arte low-poly, só nas
## três áreas da fatia"). Gera malhas facetadas (normais por face, cor por
## vértice) para o que era caixa: alvenaria em fiadas, ameias, telhados de
## telhas, pedras e rochedos. A colisão continua sendo as caixas de antes.
##
## O filtro ASCII lê as juntas entre blocos como linhas de contorno (normais e
## profundidades diferentes), então a pedra ganha fiadas "=" sem textura.
extends RefCounted

static var _shared_mat: StandardMaterial3D

static func material() -> StandardMaterial3D:
	if _shared_mat == null:
		_shared_mat = StandardMaterial3D.new()
		_shared_mat.vertex_color_use_as_albedo = true
		_shared_mat.roughness = 0.92
		_shared_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _shared_mat

static func _done(m: Mesher) -> ArrayMesh:
	var mesh := m.commit()
	mesh.surface_set_material(0, material())
	return mesh

## Construtor de triângulos facetados.
class Mesher:
	var st := SurfaceTool.new()
	var rng := RandomNumberGenerator.new()

	func _init(seed: int) -> void:
		rng.seed = seed
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	## Triângulo com normal da face, virada para longe de `inside`.
	func tri(a: Vector3, b: Vector3, c: Vector3, col: Color, inside: Vector3) -> void:
		var n := (b - a).cross(c - a)
		if n.length_squared() < 1e-12:
			return
		n = n.normalized()
		if n.dot((a + b + c) / 3.0 - inside) < 0.0:
			n = -n
			var t := b
			b = c
			c = t
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(a)
		st.set_normal(n)
		st.add_vertex(b)
		st.set_normal(n)
		st.add_vertex(c)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, inside: Vector3) -> void:
		tri(a, b, c, col, inside)
		tri(a, c, d, col, inside)

	## Caixa com cantos levemente deslocados (pedra talhada à mão).
	## xf: posição e orientação; size: dimensões; j: deslocamento máximo dos cantos.
	func box(xf: Transform3D, size: Vector3, col: Color, j := 0.0, skip_bottom := true) -> void:
		var h := size * 0.5
		var p := []
		for i in 8:
			var v := Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z)
			if j > 0.0:
				v += Vector3(rng.randf_range(-j, j), rng.randf_range(-j, j), rng.randf_range(-j, j))
			p.append(xf * v)
		var c := xf.origin
		if not skip_bottom:
			quad(p[0], p[1], p[5], p[4], col, c)
		quad(p[2], p[3], p[7], p[6], col.lightened(0.04), c)   # topo
		quad(p[0], p[1], p[3], p[2], col, c)                   # -z
		quad(p[4], p[5], p[7], p[6], col, c)                   # +z
		quad(p[0], p[4], p[6], p[2], col.darkened(0.03), c)    # -x
		quad(p[1], p[5], p[7], p[3], col.darkened(0.03), c)    # +x

	func commit() -> ArrayMesh:
		return st.commit()

# ------------------------------------------------------------------ alvenaria

## Parede/bloco de pedra em fiadas. size: dimensões da caixa (centrada na origem).
## A face de baixo fica aberta (está no chão). top_coping: lajes no topo.
static func masonry(size: Vector3, col: Color, seed := 0, top_coping := true) -> ArrayMesh:
	var m := Mesher.new(seed)
	var mortar := col.darkened(0.7)
	var inset := 0.035
	m.box(Transform3D.IDENTITY, size - Vector3(inset, inset, inset) * 2.0, mortar)
	var big := maxf(size.x, maxf(size.y, size.z))
	var bw := clampf(big / 9.0, 0.5, 1.5)
	# juntas largas e blocos com valores bem diferentes: a célula ASCII tem
	# ~25 cm na distância da câmera, juntas finas e tons parecidos somem nela
	var gap := clampf(bw * 0.13, 0.06, 0.16)
	var dep := clampf(bw * 0.16, 0.06, 0.16)
	# as quatro faces verticais: (normal, tangente, largura da face, meia profundidade)
	var faces := [
		[Vector3(0, 0, 1), Vector3(1, 0, 0), size.x, size.z * 0.5],
		[Vector3(0, 0, -1), Vector3(-1, 0, 0), size.x, size.z * 0.5],
		[Vector3(1, 0, 0), Vector3(0, 0, -1), size.z, size.x * 0.5],
		[Vector3(-1, 0, 0), Vector3(0, 0, 1), size.z, size.x * 0.5],
	]
	var rows := maxi(1, roundi(size.y / (bw * 0.5)))
	var ch := size.y / rows
	for f in faces:
		var nrm: Vector3 = f[0]
		var tan: Vector3 = f[1]
		var fw: float = f[2]
		var hd: float = f[3]
		if fw < 0.12:
			continue
		var basis := Basis(tan, Vector3.UP, nrm)
		for r in rows:
			var y := -size.y * 0.5 + ch * (r + 0.5)
			var u := -fw * 0.5
			var first := (0.5 if r % 2 == 1 else 1.0) * bw * m.rng.randf_range(0.7, 1.1)
			var k := 0
			while u < fw * 0.5 - 0.01:
				var w := first if k == 0 else bw * m.rng.randf_range(0.75, 1.25)
				w = minf(w, fw * 0.5 - u)
				if fw * 0.5 - (u + w) < bw * 0.3:
					w = fw * 0.5 - u      # não deixa lasca no fim da fiada
				var cu := u + w * 0.5
				var d := dep * m.rng.randf_range(0.6, 1.2)
				var shade := m.rng.randf_range(-0.5, 0.32)
				var c := col.lightened(shade) if shade > 0.0 else col.darkened(-shade)
				var o := tan * cu + Vector3.UP * y + nrm * (hd - d * 0.5 + 0.01 + m.rng.randf_range(-0.012, 0.012))
				m.box(Transform3D(basis, o), Vector3(maxf(w - gap, 0.04), ch - gap, d), c, gap * 0.35)
				u += w
				k += 1
	if top_coping and size.x * size.z >= 60.0:
		# piso de lajes (plataformas grandes)
		var cell := bw * 1.25
		var nx := maxi(1, roundi(size.x / cell))
		var nz := maxi(1, roundi(size.z / cell))
		for ix in nx:
			for iz in nz:
				var sx := size.x / nx
				var sz := size.z / nz
				var o := Vector3(-size.x * 0.5 + sx * (ix + 0.5), size.y * 0.5, -size.z * 0.5 + sz * (iz + 0.5))
				var c3 := col.lightened(m.rng.randf_range(0.0, 0.25)) if (ix * 7 + iz * 3) % 3 != 0 else col.darkened(m.rng.randf_range(0.25, 0.45))
				m.box(Transform3D(Basis(Vector3.UP, m.rng.randf_range(-0.02, 0.02)), o), Vector3(sx - gap, 0.05, sz - gap), c3, 0.01)
	elif top_coping:
		# lajes no topo, em fileira ao longo do lado maior
		var along_x := size.x >= size.z
		var L := size.x if along_x else size.z
		var W := size.z if along_x else size.x
		var n := maxi(1, roundi(L / (bw * 1.2)))
		var sw := L / n
		for i in n:
			var c2 := col.lightened(m.rng.randf_range(0.0, 0.25)) if i % 2 == 0 else col.darkened(m.rng.randf_range(0.2, 0.4))
			var t := -L * 0.5 + sw * (i + 0.5)
			var o := Vector3(t, size.y * 0.5 + 0.03, 0) if along_x else Vector3(0, size.y * 0.5 + 0.03, t)
			var s := Vector3(sw - gap, 0.08, W + 0.06) if along_x else Vector3(W + 0.06, 0.08, sw - gap)
			m.box(Transform3D(Basis.IDENTITY, o), s, c2, 0.015)
	return _done(m)

## Ameias ao longo de um muro: merlões sobre o topo (y = 0 é o topo do muro).
static func merlons(length: float, thick: float, col: Color, seed := 0, mw := 0.7, gap := 0.55, h := 0.7) -> ArrayMesh:
	var m := Mesher.new(seed)
	var n := maxi(1, int((length + gap) / (mw + gap)))
	var span := n * mw + (n - 1) * gap
	for i in n:
		var x := -span * 0.5 + mw * 0.5 + i * (mw + gap)
		var hh := h * m.rng.randf_range(0.85, 1.05)
		if m.rng.randf() < 0.12:
			hh *= 0.45     # merlão quebrado
		m.box(Transform3D(Basis.IDENTITY, Vector3(x, hh * 0.5, 0)), Vector3(mw, hh, thick), col.lightened(m.rng.randf_range(0.0, 0.08)), 0.03)
	return _done(m)

# ------------------------------------------------------------------ telhados

## Telhado de duas águas com telhas em fiadas, beiral e cumeeira.
## size: largura (x, ao longo da cumeeira), altura, profundidade (z).
static func gable_roof(size: Vector3, col: Color, seed := 0, overhang := 0.3) -> ArrayMesh:
	var m := Mesher.new(seed)
	var w := size.x + overhang * 2.0
	var hd := size.z * 0.5 + overhang
	var hgt := size.y
	var slope := Vector2(hd, hgt).length()
	var ang := atan2(hgt, hd)
	var rows := maxi(2, roundi(slope / 0.35))
	var rl := slope / rows
	for side: float in [-1.0, 1.0]:
		var basis := Basis(Vector3.RIGHT, side * ang)
		for r in rows:
			var t := (r + 0.5) / rows
			var z: float = side * hd * (1.0 - t)
			var y := -hgt * 0.5 + hgt * t
			var tiles := maxi(1, roundi(w / 0.55))
			var tw := w / tiles
			for k in tiles:
				var c := col.darkened(m.rng.randf_range(0.0, 0.14)) if (k + r) % 3 != 0 else col.lightened(0.05)
				var x := -w * 0.5 + tw * (k + 0.5)
				var o := Vector3(x, y, z) + basis * Vector3(0, 0.03, side * 0.02)
				m.box(Transform3D(basis, o), Vector3(tw - 0.03, 0.07, rl + 0.08), c, 0.012)
	# cumeeira e empenas
	m.box(Transform3D(Basis.IDENTITY, Vector3(0, hgt * 0.5 + 0.04, 0)), Vector3(w + 0.05, 0.12, 0.2), col.darkened(0.25), 0.01)
	var wall := col.darkened(0.35)
	for sx in [-0.5, 0.5]:
		var x: float = sx * size.x
		m.tri(Vector3(x, -hgt * 0.5, -size.z * 0.5), Vector3(x, -hgt * 0.5, size.z * 0.5), Vector3(x, hgt * 0.5, 0), wall, Vector3(0, -hgt * 0.2, 0))
	return _done(m)

## Telhado de quatro águas em pirâmide (torres), com telhas em fiadas.
static func pyramid_roof(size: Vector3, col: Color, seed := 0) -> ArrayMesh:
	var m := Mesher.new(seed)
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var top := Vector3(0, size.y * 0.5, 0)
	var base_y := -size.y * 0.5
	var corners := [Vector3(-hx, base_y, -hz), Vector3(hx, base_y, -hz), Vector3(hx, base_y, hz), Vector3(-hx, base_y, hz)]
	var rows := maxi(3, roundi(size.y / 0.4))
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		for r in rows:
			var t0 := float(r) / rows
			var t1 := float(r + 1) / rows
			var a0 := a.lerp(top, t0)
			var b0 := b.lerp(top, t0)
			var a1 := a.lerp(top, t1)
			var b1 := b.lerp(top, t1)
			var c := col.darkened(0.12) if r % 2 == 0 else col
			m.quad(a0, b0, b1, a1, c, Vector3(0, base_y, 0))
			# beirada da fiada: degrau fino que o filtro lê como linha
			m.quad(a0, b0, b0 + Vector3(0, -0.05, 0), a0 + Vector3(0, -0.05, 0), col.darkened(0.4), Vector3(0, base_y + size.y * 0.3, 0))
	return _done(m)

# ------------------------------------------------------------------ pedras

## Pedra solta: icosaedro subdividido com raio irregular, base achatada.
static func rock(radius: float, col: Color, seed := 0, flat := 0.35) -> ArrayMesh:
	var m := Mesher.new(seed)
	var t := (1.0 + sqrt(5.0)) / 2.0
	var v := [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t),
		Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	var f := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
		[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	var scale := []
	for i in v.size():
		scale.append(m.rng.randf_range(0.72, 1.12))
	var pts := []
	for i in v.size():
		var p: Vector3 = (v[i] as Vector3).normalized() * radius * scale[i]
		p.y = maxf(p.y, -radius * flat)
		pts.append(p)
	for tr in f:
		var c := col.lightened(m.rng.randf_range(0.0, 0.1)) if m.rng.randf() < 0.5 else col.darkened(m.rng.randf_range(0.0, 0.12))
		m.tri(pts[tr[0]], pts[tr[1]], pts[tr[2]], c, Vector3.ZERO)
	return _done(m)

## Rochedo (penhasco, ilhota): caixa subdividida com cantos e arestas tortos.
static func crag(size: Vector3, col: Color, seed := 0) -> ArrayMesh:
	var m := Mesher.new(seed)
	var n := 3
	var cell := size / n
	for ix in n:
		for iy in n:
			for iz in n:
				if ix > 0 and ix < n - 1 and iz > 0 and iz < n - 1 and iy < n - 1:
					continue   # o miolo não aparece
				var o := -size * 0.5 + cell * Vector3(ix + 0.5, iy + 0.5, iz + 0.5)
				var s := cell * Vector3(m.rng.randf_range(1.0, 1.25), m.rng.randf_range(0.9, 1.2), m.rng.randf_range(1.0, 1.25))
				if iy == n - 1:
					s.y *= m.rng.randf_range(0.6, 1.1)
					o.y -= cell.y * 0.5 - s.y * 0.5
				var b := Basis(Vector3.UP, m.rng.randf_range(-0.15, 0.15)) * Basis(Vector3.RIGHT, m.rng.randf_range(-0.08, 0.08))
				var c := col.lightened(m.rng.randf_range(0.0, 0.08)) if (ix + iy + iz) % 2 == 0 else col.darkened(m.rng.randf_range(0.0, 0.1))
				m.box(Transform3D(b, o), s, c, minf(cell.x, cell.z) * 0.12)
	return _done(m)

## Coluna em tambores empilhados (pilares quebrados).
static func drums(radius: float, height: float, col: Color, seed := 0, sides := 8) -> ArrayMesh:
	var m := Mesher.new(seed)
	var n := maxi(1, roundi(height / (radius * 1.1)))
	var dh := height / n
	for i in n:
		var r := radius * m.rng.randf_range(0.92, 1.02) * (1.0 - 0.04 * i)
		var y0 := -height * 0.5 + dh * i
		var y1 := y0 + dh - 0.035
		var off := Vector3(m.rng.randf_range(-0.03, 0.03), 0, m.rng.randf_range(-0.03, 0.03))
		var rot := m.rng.randf() * TAU
		var c := col.lightened(m.rng.randf_range(0.0, 0.08)) if i % 2 == 0 else col.darkened(0.06)
		if i == n - 1:
			y1 -= m.rng.randf_range(0.0, dh * 0.4)    # topo quebrado
		var ctr := off + Vector3(0, (y0 + y1) * 0.5, 0)
		for s in sides:
			var a0 := rot + s * TAU / sides
			var a1 := rot + (s + 1) * TAU / sides
			var p0 := off + Vector3(cos(a0) * r, y0, sin(a0) * r)
			var p1 := off + Vector3(cos(a1) * r, y0, sin(a1) * r)
			var q1 := off + Vector3(cos(a1) * r, y1, sin(a1) * r)
			var q0 := off + Vector3(cos(a0) * r, y1, sin(a0) * r)
			if i == n - 1:
				q0.y += m.rng.randf_range(-0.08, 0.05)
				q1.y += m.rng.randf_range(-0.08, 0.05)
			m.quad(p0, p1, q1, q0, c, ctr)
			m.tri(q0, q1, off + Vector3(0, y1, 0), c.lightened(0.05), ctr - Vector3(0, dh, 0))
	return _done(m)

## Tábuas lado a lado (píer, telhado caído, bancos). size: comprimento (x), espessura, largura (z).
static func planks(size: Vector3, col: Color, seed := 0, plank_w := 0.22) -> ArrayMesh:
	var m := Mesher.new(seed)
	var n := maxi(1, roundi(size.z / plank_w))
	var pw := size.z / n
	for i in n:
		var c := col.darkened(m.rng.randf_range(0.0, 0.18))
		var l := size.x * m.rng.randf_range(0.93, 1.0)
		var o := Vector3(m.rng.randf_range(-0.04, 0.04), m.rng.randf_range(-0.01, 0.01), -size.z * 0.5 + pw * (i + 0.5))
		m.box(Transform3D(Basis(Vector3.UP, m.rng.randf_range(-0.015, 0.015)), o), Vector3(l, size.y, pw - 0.025), c, 0.008, false)
	return _done(m)

# ------------------------------------------------------------------ alto (M8)

## Manta de capim por cima de rocha (topo de penhasco e de platô): placa de
## terra com tufos baixos e irregulares por cima.
static func turf(size: Vector3, col: Color, seed := 0) -> ArrayMesh:
	var m := Mesher.new(seed)
	m.box(Transform3D(Basis.IDENTITY, Vector3(0, -size.y * 0.15, 0)), Vector3(size.x, size.y * 0.7, size.z), col.darkened(0.35), 0.04)
	var cell := 0.9
	var nx := maxi(1, int(size.x / cell))
	var nz := maxi(1, int(size.z / cell))
	for ix in nx:
		for iz in nz:
			var h := m.rng.randf_range(0.08, 0.32)
			var o := Vector3(-size.x * 0.5 + (ix + 0.5) * size.x / nx + m.rng.randf_range(-0.15, 0.15), size.y * 0.2 + h * 0.5,
				-size.z * 0.5 + (iz + 0.5) * size.z / nz + m.rng.randf_range(-0.15, 0.15))
			var c := col.lightened(m.rng.randf_range(0.0, 0.2)) if (ix + iz) % 3 != 0 else col.darkened(m.rng.randf_range(0.05, 0.2))
			m.box(Transform3D(Basis(Vector3.UP, m.rng.randf_range(0.0, 1.5)), o), Vector3(size.x / nx * 1.15, h, size.z / nz * 1.15), c, 0.05)
	return _done(m)

## Pinheiro low-poly: três saias de seis lados e um tronco.
static func pine(height: float, col: Color, seed := 0) -> ArrayMesh:
	var m := Mesher.new(seed)
	var trunk := Color(0.24, 0.17, 0.11)
	m.box(Transform3D(Basis.IDENTITY, Vector3(0, height * 0.12, 0)), Vector3(height * 0.06, height * 0.24, height * 0.06), trunk, 0.0)
	var sides := 6
	for k in 3:
		var r := height * (0.3 - k * 0.07)
		var y0 := height * (0.18 + k * 0.24)
		var y1 := y0 + height * 0.42
		var rot := m.rng.randf() * TAU
		var c := col.lightened(0.06 * k) if k % 2 == 0 else col.darkened(0.08)
		var apex := Vector3(0, y1, 0)
		for s in sides:
			var a0 := rot + s * TAU / sides
			var a1 := rot + (s + 1) * TAU / sides
			var p0 := Vector3(cos(a0) * r, y0, sin(a0) * r)
			var p1 := Vector3(cos(a1) * r, y0, sin(a1) * r)
			m.tri(p0, p1, apex, c if s % 2 == 0 else c.darkened(0.12), Vector3(0, (y0 + y1) * 0.4, 0))
			m.tri(p0, p1, Vector3(0, y0, 0), c.darkened(0.3), Vector3(0, y1, 0))
	return _done(m)
