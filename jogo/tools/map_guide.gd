## Guias para pintar os mapas fora do jogo (pedido do usuário: gerar os mapas
## completos no ChatGPT e revelar as partes conforme Aren desenha).
##
## Para cada região, uma câmera ortográfica olha o mundo de cima, em ladrilhos,
## levando Aren junto para o mundo contínuo montar os chunks. De cada ladrilho
## guarda duas imagens: a cor (de dia, sem névoa) e o passe de ID de material
## com a profundidade (que dá a altura do chão). Salva por região:
##   <dir>/<regiao>_cor.png   foto de cima
##   <dir>/<regiao>_id.png    R = material * 8, G = altura (0..255)
## A classificação nas cores da guia fica em tools/map_guide_paint.py.
##
## Uso: godot --path jogo -- --shot=/tmp/x.png --guias=/pasta [--so=regiao]
extends RefCounted

const TerrainGen := preload("res://world/stream/terrain_gen.gd")

const PPM := 6.0         # pixels por metro
const TILE := 48.0       # metros por ladrilho
const CAM_Y := 100.0     # altura da câmera; o passe de ID mede até 120 m
const FAR := 120.0

const REGIONS := [
	"res://world/greybox/ponte_arken_map.gd",
	"res://world/greybox/estrada_veyr_map.gd",
	"res://world/stream/estrada_cinzas_map.gd",
	"res://world/stream/lumen_map.gd",
	"res://world/stream/porto_velho_map.gd",
	"res://world/stream/halven_map.gd",
	"res://world/stream/salmar_map.gd",
]

var _host: Node
var _aren: Node3D
var _vp_id: SubViewport
var _vp_col: SubViewport
var _cam_id: Camera3D
var _cam_col: Camera3D

func run(host: Node, aren: Node3D, dir: String, only := "") -> void:
	_host = host
	_aren = aren
	DirAccess.make_dir_recursive_absolute(dir)
	var px := int(TILE * PPM)
	_vp_id = _vp(px, true)
	_vp_col = _vp(px, false)
	_cam_id = _cam(_vp_id, 1 << 19)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0)
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_cam_id.environment = e
	_cam_col = _cam(_vp_col, 0xFFFFF & ~(1 << 19) & ~(1 << 18) & ~(1 << 2))
	var ec := Environment.new()
	ec.background_mode = Environment.BG_COLOR
	ec.background_color = Color(0.1, 0.1, 0.1)
	ec.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ec.ambient_light_color = Color.WHITE
	ec.ambient_light_energy = 0.9
	_cam_col.environment = ec
	var sky: Node = host.get_tree().get_first_node_in_group("tempo")
	if sky:
		sky.hour = 12.0
	var clima: Node = host.find_child("Clima", true, false)
	if clima:
		clima.set_estado(0)
	_aren.rig.combatant.invulneravel = true
	for path in REGIONS:
		var d: Script = load(path)
		var nm: String = d.REGIAO
		if only != "" and nm != only:
			continue
		await _region(nm, d.WORLD_RECT, dir)
	_vp_id.queue_free()
	_vp_col.queue_free()

func _vp(px: int, hdr: bool) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(px, px)
	vp.use_hdr_2d = hdr
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_host.add_child(vp)
	return vp

func _cam(vp: SubViewport, mask: int) -> Camera3D:
	var c := Camera3D.new()
	c.cull_mask = mask
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = TILE
	c.near = 0.5
	c.far = 200.0
	vp.add_child(c)
	c.global_transform = Transform3D(Basis.from_euler(Vector3(-PI / 2.0, 0.0, 0.0)), Vector3(0, CAM_Y, 0))
	return c

func _region(nm: String, r: Rect2, dir: String) -> void:
	var w := int(r.size.x * PPM)
	var h := int(r.size.y * PPM)
	var col := Image.create(w, h, false, Image.FORMAT_RGB8)
	var ids := Image.create(w, h, false, Image.FORMAT_RGB8)
	var nx := int(ceil(r.size.x / TILE))
	var nz := int(ceil(r.size.y / TILE))
	var streamer := _host.find_child("Mundo_Continuo", true, false)
	for k in nz:
		for i in nx:
			var c := r.position + Vector2(i + 0.5, k + 0.5) * TILE
			var gy: float = TerrainGen.height(c.x, c.y) if TerrainGen.in_domain(c.x, c.y) else 0.0
			_aren.revive(Vector3(c.x, gy + 1.2, c.y))
			_aren.visible = true
			# espera os chunks em volta montarem
			var t := 0
			while t < 240:
				await _host.get_tree().process_frame
				t += 1
				if t > 40 and (streamer == null or (streamer._pending.is_empty() and _tile_loaded(streamer, c))):
					break
			for _f in 20:
				await _host.get_tree().process_frame
			_aren.visible = false
			for cm in [_cam_id, _cam_col]:
				(cm as Camera3D).global_position = Vector3(c.x, CAM_Y, c.y)
			_vp_id.render_target_update_mode = SubViewport.UPDATE_ONCE
			_vp_col.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var a := _vp_col.get_texture().get_image()
			var b := _vp_id.get_texture().get_image()
			a.convert(Image.FORMAT_RGB8)
			var o := Vector2i(int(i * TILE * PPM), int(k * TILE * PPM))
			var n := a.get_width()
			for y in n:
				var yy := o.y + y
				if yy >= h:
					break
				for x in n:
					var xx := o.x + x
					if xx >= w:
						break
					col.set_pixel(xx, yy, a.get_pixel(x, y))
					var p := b.get_pixel(x, y)
					var mid := roundi(p.r * 32.0)
					# altura: d = (CAM_Y - y) / FAR → y = CAM_Y - d*FAR; guarda y em -20..30
					var gh := CAM_Y - p.g * FAR if mid > 0 else -20.0
					# B: cinza do chão (0..250) e 255 nas lavouras abandonadas
					var wx := r.position.x + xx / PPM
					var wz := r.position.y + yy / PPM
					var bb := 0
					if TerrainGen.in_domain(wx, wz):
						bb = 255 if TerrainGen.in_field(Vector2(wx, wz)) else int(clampf(TerrainGen.ash(wx, wz), 0.0, 1.0) * 250.0)
					ids.set_pixel(xx, yy, Color8(mid * 8, clampi(int((gh + 20.0) / 50.0 * 255.0), 0, 255), bb))
	_aren.visible = true
	col.save_png(dir.path_join(nm + "_cor.png"))
	ids.save_png(dir.path_join(nm + "_id.png"))
	print("GUIA %s %dx%d (%d ladrilhos)" % [nm, w, h, nx * nz])

## Todos os chunks que cobrem o ladrilho já estão na árvore?
func _tile_loaded(streamer: Node, c: Vector2) -> bool:
	var half := TILE * 0.5
	var a := TerrainGen.chunk_of(c.x - half, c.y + half)
	var b := TerrainGen.chunk_of(c.x + half - 0.01, c.y - half + 0.01)
	for i in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
		for k in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			if i < 0 or k < 0:
				continue
			var cr := TerrainGen.chunk_rect(i, k)
			if not TerrainGen.in_domain(cr.get_center().x, cr.get_center().y):
				continue
			if not streamer.loaded.has(Vector2i(i, k)):
				return false
	return true

## Imprime o centro (no mundo) de cada lugar de cada região (--lugares).
static func dump_places() -> void:
	for path in REGIONS:
		var s: Script = load(path)
		var d: Object = s.new()
		var r: Rect2 = s.WORLD_RECT
		print("== %s %s" % [s.REGIAO, r])
		for e in d.entries():
			var c := Vector2.ZERO
			for q in e.celulas:
				c += q
			c /= maxf(1.0, e.celulas.size())
			var w := r.position + (c + Vector2(0.5, 0.5)) / Vector2(s.COLS, s.ROWS) * r.size
			print("  %-26s %-10s (%.0f, %.0f) n=%d" % [e.id, e.tipo, w.x, w.y, e.celulas.size()])
