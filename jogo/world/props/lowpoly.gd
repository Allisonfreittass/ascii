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
		# as cores dos vértices são escritas em sRGB, como o albedo dos materiais
		# do greybox (senão tudo fica mais claro que o resto da cena)
		_shared_mat.vertex_color_is_srgb = true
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
		# camadas mais claras em cima (a luz pega as pontas), um tom mais frio no meio
		var c := col.lightened(0.1 * k) if k % 2 == 0 else col.lerp(Color(0.12, 0.3, 0.28), 0.35)
		var apex := Vector3(0, y1, 0)
		for s in sides:
			var a0 := rot + s * TAU / sides
			var a1 := rot + (s + 1) * TAU / sides
			var p0 := Vector3(cos(a0) * r, y0, sin(a0) * r)
			var p1 := Vector3(cos(a1) * r, y0, sin(a1) * r)
			m.tri(p0, p1, apex, c if s % 2 == 0 else c.darkened(0.12), Vector3(0, (y0 + y1) * 0.4, 0))
			m.tri(p0, p1, Vector3(0, y0, 0), c.darkened(0.3), Vector3(0, y1, 0))
	return _done(m)

# ------------------------------------------------------------------ terreno alto (M8, 2ª versão)
# Referências: penhascos em camadas (estratos) com a beirada de capim
# sobrando por cima; o capim do alto é o mesmo do campo (GrassField com
# height_fn), então só o chão escuro sob a grama vem daqui.

## Normal para fora de cada vértice de um contorno fechado em sentido qualquer
## (média das normais das duas arestas).
static func _vertex_normals(outline: PackedVector2Array) -> PackedVector2Array:
	var n := outline.size()
	var area := 0.0
	for i in n:
		var a := outline[i]
		var b := outline[(i + 1) % n]
		area += a.x * b.y - b.x * a.y
	var sgn := 1.0 if area > 0.0 else -1.0
	var out := PackedVector2Array()
	for i in n:
		var p0 := outline[(i - 1 + n) % n]
		var p1 := outline[i]
		var p2 := outline[(i + 1) % n]
		var e0 := (p1 - p0).normalized()
		var e1 := (p2 - p1).normalized()
		var n0 := Vector2(e0.y, -e0.x) * sgn
		var n1 := Vector2(e1.y, -e1.x) * sgn
		out.append((n0 + n1).normalized())
	return out

## Paredes em estratos ao redor de `outline` (x/z), do chão (base_y) até o
## topo de cada vértice (tops). Camadas de 0,5–0,9 m, cada uma um pouco para
## dentro ou para fora (as saliências viram linhas no filtro); mais escuras
## embaixo; no topo, a beirada de capim sobra 15 cm para fora.
## closed = false: contorno aberto (a borda de dentro de uma faixa).
static func strata_walls(outline: PackedVector2Array, tops: PackedFloat32Array, base_y: float, col: Color, seed := 0, closed := true) -> ArrayMesh:
	var m := Mesher.new(seed)
	var normals := _vertex_normals(outline)
	var hmax := 0.0
	for t in tops:
		hmax = maxf(hmax, t - base_y)
	# A espessura das camadas é comum, mas a borda não é uma régua: cada
	# vértice recebe uma pequena quebra contínua. Isso evita que um paredão
	# comprido vire um painel de faixas perfeitamente retas no filtro ASCII.
	var bands := PackedFloat32Array([base_y])
	var y := base_y
	while y < base_y + hmax:
		y += m.rng.randf_range(0.5, 0.9)
		bands.append(y)
	var n := outline.size()
	var offs := PackedFloat32Array()
	var shades := PackedFloat32Array()
	var edge_y: Array[PackedFloat32Array] = []
	var edge_out: Array[PackedFloat32Array] = []
	for b in bands.size():
		offs.append(m.rng.randf_range(-0.22, 0.16))
		shades.append(m.rng.randf_range(-0.16, 0.12))
		var y_jitter := PackedFloat32Array()
		var out_jitter := PackedFloat32Array()
		for i in n:
			# Amplitude pequena diante da altura da fiada; a última fiada fica
			# fixa para encaixar a parede no topo de terra/grama.
			var fade := 0.0 if b == bands.size() - 1 else 1.0
			var wave := sin(i * 1.37 + b * 0.63) * 0.12 + sin(i * 0.51 - b * 1.11) * 0.07
			y_jitter.append((wave + m.rng.randf_range(-0.07, 0.07)) * fade)
			out_jitter.append(m.rng.randf_range(-0.1, 0.1))
		edge_y.append(y_jitter)
		edge_out.append(out_jitter)
	var sod := Color(0.13, 0.17, 0.1)
	var edges := n if closed else n - 1
	for i in edges:
		var j := (i + 1) % n
		var a := outline[i]
		var b := outline[j]
		var na := normals[i]
		var nb := normals[j]
		var ta := tops[i]
		var tb := tops[j]
		var mid := (a + b) * 0.5
		var inside := Vector3(mid.x - (na + nb).x, (ta + tb) * 0.25, mid.y - (na + nb).y)
		# lado inclinado (rampa): camadas horizontais cortariam a inclinação em
		# lascas finas e compridas; aqui vai uma face só de pedra, sem beirada
		if absf(ta - tb) > 0.3:
			var c0 := col.darkened(0.15)
			m.quad(Vector3(a.x, base_y, a.y), Vector3(b.x, base_y, b.y), Vector3(b.x, tb - 0.04, b.y), Vector3(a.x, ta - 0.04, a.y), c0, inside)
			continue
		for k in bands.size() - 1:
			var y0 := bands[k]
			if y0 >= maxf(ta, tb) - 0.18:
				break
			var y1a := minf(bands[k + 1], ta - 0.18)
			var y1b := minf(bands[k + 1], tb - 0.18)
			var oa := offs[k] + edge_out[k][i]
			var ob := offs[k] + edge_out[k][j]
			var h := clampf((y0 - base_y) / maxf(hmax, 0.1), 0.0, 1.0)
			var c := col.darkened(0.3 * (1.0 - h))
			c = c.lightened(shades[k]) if shades[k] > 0.0 else c.darkened(-shades[k])
			# Facetas muito suaves quebram o tom chapado sem transformar a face
			# em ruído. A variação depende da semente do trecho.
			var facet := m.rng.randf_range(-0.07, 0.07)
			c = c.lightened(facet) if facet > 0.0 else c.darkened(-facet)
			var y0a := y0 + edge_y[k][i]
			var y0b := y0 + edge_y[k][j]
			var y1a_w := maxf(y0a, y1a + edge_y[k + 1][i])
			var y1b_w := maxf(y0b, y1b + edge_y[k + 1][j])
			var p0 := Vector3(a.x + na.x * oa, y0a, a.y + na.y * oa)
			var p1 := Vector3(b.x + nb.x * ob, y0b, b.y + nb.y * ob)
			var p2 := Vector3(b.x + nb.x * (offs[k + 1] + edge_out[k + 1][j]), y1b_w, b.y + nb.y * (offs[k + 1] + edge_out[k + 1][j]))
			var p3 := Vector3(a.x + na.x * (offs[k + 1] + edge_out[k + 1][i]), y1a_w, a.y + na.y * (offs[k + 1] + edge_out[k + 1][i]))
			m.quad(p0, p1, p2, p3, c, inside)
			# degrau entre esta camada e a de cima (a saliência)
			var o2a := offs[k + 1] + edge_out[k + 1][i]
			var o2b := offs[k + 1] + edge_out[k + 1][j]
			if (absf(o2a - oa) > 0.02 or absf(o2b - ob) > 0.02) and bands[k + 1] < maxf(ta, tb) - 0.18:
				var q0 := Vector3(a.x + na.x * o2a, y1a_w, a.y + na.y * o2a)
				var q1 := Vector3(b.x + nb.x * o2b, y1b_w, b.y + nb.y * o2b)
				m.quad(p3, p2, q1, q0, c.darkened(0.25), inside - Vector3(0, 0.5, 0))
		# beirada de capim no topo: sobra para fora e cai um pouco
		var la := Vector3(a.x + na.x * 0.16, ta - 0.22, a.y + na.y * 0.16)
		var lb := Vector3(b.x + nb.x * 0.16, tb - 0.22, b.y + nb.y * 0.16)
		var ua := Vector3(a.x + na.x * 0.12, ta + 0.02, a.y + na.y * 0.12)
		var ub := Vector3(b.x + nb.x * 0.12, tb + 0.02, b.y + nb.y * 0.12)
		m.quad(la, lb, ub, ua, sod, inside)
		var ka := Vector3(a.x, ta + 0.02, a.y)
		var kb := Vector3(b.x, tb + 0.02, b.y)
		m.quad(ua, ub, kb, ka, sod.lightened(0.05), inside - Vector3(0, 1, 0))
	return _done(m)

## Tampo do alto: o contorno triangulado, cada vértice na sua altura; a cor é
## a do chão sob a grama (a grama do campo é desenhada por cima).
static func cap(outline: PackedVector2Array, tops: PackedFloat32Array, col: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx := Geometry2D.triangulate_polygon(outline)
	for i in idx:
		st.set_color(col)
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(outline[i].x, tops[i] + 0.02, outline[i].y))
	var mesh := st.commit()
	mesh.surface_set_material(0, material())
	return mesh
