## Mar agitado em Salmar (pedido do usuário: "o barulho das ondas nas praias,
## ondas fortes batendo nas pedras"). Só existe quando Aren está na costa.
##   - ondas: de tempos em tempos uma frente de espuma vem do largo em linha
##     torta, engrossa quando a onda quebra, sobe a areia, para e escorre de
##     volta, sumindo; o estrondo toca onde ela quebra mais perto de Aren;
##   - pedras: quando a frente passa por uma pedra do mar (grupo "rocha_mar",
##     montado por salmar.gd) ou bate na falésia sob o farol, o mar explode
##     em respingo branco que sobe e cai, com o som de água contra pedra;
##   - o tempo manda: com chuva e tempestade as ondas vêm mais seguidas, mais
##     rápidas, sobem mais a areia e o respingo é maior (e o som do mar cresce).
extends Node3D

const Gen := preload("res://world/stream/terrain_gen.gd")

const SPAN := 26.0      # meia largura da frente de onda (em x, em volta de Aren)
const SEG := 1.4        # largura de cada pedaço da espuma
const START := 16.0     # de onde a onda vem (metros mar adentro)
const WATER_Y := -0.6
const MAX_DROPS := 320

var _rng := RandomNumberGenerator.new()
var _wait := 1.5
var _waves: Array = []     # {segs, z0, t, speed, power, sounded, rocks}
var _pool: Array = []      # pedaços de espuma livres
var _foam_mesh: BoxMesh
var _drops: Array = []     # [pos, vel, vida, vida_total, tamanho]
var _spray: MultiMeshInstance3D
var storm := 0.0           # 0 calmo .. 1 tempestade (lido do clima)
## Para testes: contadores.
var stats := {"ondas": 0, "quebras": 0, "respingos": 0}

func _ready() -> void:
	_rng.randomize()
	_foam_mesh = BoxMesh.new()
	_foam_mesh.size = Vector3(SEG * 1.08, 0.02, 1.0)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.92, 0.94, 0.93)
	fm.roughness = 0.9   # com luz: de noite a espuma escurece com o resto (não vira barra branca)
	_foam_mesh.material = fm
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var drop := BoxMesh.new()
	drop.size = Vector3.ONE * 0.09
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.95, 0.97, 1.0)
	dm.roughness = 0.8
	drop.material = dm
	mm.mesh = drop
	mm.instance_count = MAX_DROPS
	mm.visible_instance_count = 0
	_spray = MultiMeshInstance3D.new()
	_spray.multimesh = mm
	_spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spray.set_meta("ascii_material", 16)
	_spray.layers = 1 << 3
	add_child(_spray)
	# o som do mar: toda a água de Salmar, até a linha da praia
	Sound.add_area(self, "mar", Rect2(Gen.COAST_X0, -260.0, 530.0 - Gen.COAST_X0, 260.0 + Gen.SEA_Z))

func _at_coast(p: Vector3) -> bool:
	return p.x > Gen.COAST_X0 - 6.0 and p.z < -128.0 and p.z > -200.0

func _process(delta: float) -> void:
	var pl := get_tree().get_first_node_in_group("jogador") as Node3D
	var on := pl != null and _at_coast(pl.global_position)
	_update_drops(delta)
	if not on:
		for w in _waves:
			_free_wave(w)
		_waves.clear()
		return
	var clima := get_tree().current_scene.find_child("Clima", false, false) if get_tree().current_scene else null
	var target := 0.0
	if clima and clima.get("estado") != null:
		target = [0.0, 0.3, 0.65, 1.0][int(clima.estado)]
	storm = move_toward(storm, target, delta / 8.0)
	_wait -= delta
	if _wait <= 0.0:
		_wait = lerpf(8.5, 3.8, storm) * _rng.randf_range(0.75, 1.25)
		_spawn(pl.global_position)
	for w in _waves.duplicate():
		if _step_wave(w, delta, pl.global_position):
			_free_wave(w)
			_waves.erase(w)

# ------------------------------------------------------------------ ondas

func _spawn(at: Vector3) -> void:
	var w := {"segs": [], "t": 0.0, "speed": lerpf(1.7, 2.9, storm) * _rng.randf_range(0.9, 1.1),
		"power": lerpf(0.55, 1.25, storm) * _rng.randf_range(0.8, 1.2), "sounded": false, "rocks": []}
	var n := int(SPAN * 2.0 / SEG)
	var x0 := snappedf(at.x, SEG) - SPAN
	var bend := _rng.randf_range(-0.15, 0.15)
	for i in n:
		var x := x0 + i * SEG
		if x < Gen.COAST_X0 + 4.0 or x > 520.0:
			continue
		var mi: MeshInstance3D = _pool.pop_back() if not _pool.is_empty() else _new_seg()
		mi.visible = true
		var off := sin(x * 0.21 + w.t) * 0.7 + sin(x * 0.67) * 0.3 + (x - at.x) * bend + _rng.randf_range(-0.45, 0.45)
		var cliff := Gen.cliff_k(x) > 0.3
		var shore := Gen.SEA_Z - 0.9 if cliff else Gen.SEA_Z + _rng.randf_range(0.2, 0.7)
		# espuma rendada: cada pedaço com a sua largura, e alguns vãos
		var lace := _rng.randf_range(0.35, 1.0) if _rng.randf() > 0.15 else 0.0
		if lace == 0.0 and not cliff:
			mi.visible = false
			_pool.append(mi)
			continue
		# [nó, x, atraso em z, linha da praia, falésia?, tempo na praia, quebrou?, renda]
		w.segs.append([mi, x, off, shore, cliff, 0.0, false, maxf(lace, 0.5)])
	for r in get_tree().get_nodes_in_group("rocha_mar"):
		var rp: Vector3 = (r as Node3D).global_position
		if absf(rp.x - at.x) < SPAN:
			w.rocks.append([rp, float(r.get_meta("rocha_mar", 0.6)), false])
	_waves.append(w)
	stats.ondas += 1

func _new_seg() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _foam_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("ascii_material", 4)
	mi.layers = 1 << 3
	add_child(mi)
	return mi

func _free_wave(w: Dictionary) -> void:
	for s in w.segs:
		(s[0] as MeshInstance3D).visible = false
		_pool.append(s[0])

## Avança a onda; true quando ela acabou.
func _step_wave(w: Dictionary, delta: float, pl: Vector3) -> bool:
	w.t += delta
	var front: float = Gen.SEA_Z - START + w.t * w.speed
	var alive := false
	var nearest := INF
	var nearest_p := Vector3.ZERO
	for s in w.segs:
		var mi: MeshInstance3D = s[0]
		if not mi.visible:
			continue
		alive = true
		var x: float = s[1]
		var z: float = front + float(s[2])
		var shore: float = s[3]
		if z < shore:
			# vindo: no largo é só ondulação (não aparece); a crista branca
			# nasce nos últimos ~6 m e engrossa até quebrar
			var near := clampf((z - (shore - 6.0)) / 6.0, 0.0, 1.0)
			near = near * near
			mi.position = Vector3(x, WATER_Y + 0.03 + near * 0.04, z)
			mi.scale = Vector3(maxf(near, 0.01) * float(s[7]), 1.0, 0.02 + near * 0.4 * w.power * float(s[7]))
			continue
		if s[4]:
			# falésia: a onda explode contra a rocha
			mi.visible = false
			_burst(Vector3(x, WATER_Y + 0.2, shore), 10 + int(14.0 * w.power), 3.5 + 3.5 * w.power)
			stats.quebras += 1
			var d := Vector2(x - pl.x, shore - pl.z).length()
			if d < nearest:
				nearest = d
				nearest_p = Vector3(x, WATER_Y, shore)
			continue
		# praia: espuma larga sobe a areia, para, escorre de volta e some
		s[5] += delta
		var tr: float = s[5]
		if not s[6]:
			s[6] = true
			stats.quebras += 1
			var d2 := Vector2(x - pl.x, shore - pl.z).length()
			if d2 < nearest:
				nearest = d2
				nearest_p = Vector3(x, WATER_Y, shore)
		var run: float = 1.6 * w.power * sin(clampf(tr / 2.4, 0.0, 1.0) * PI)
		var zz: float = shore + run
		var gy := maxf(Gen.height(x, zz), WATER_Y) + 0.03
		var fade := 1.0 - smoothstep(1.4, 2.6, tr)
		mi.position = Vector3(x, gy, zz)
		mi.scale = Vector3(maxf(fade, 0.01) * float(s[7]), 1.0, (0.25 + 0.45 * w.power) * float(s[7]) * (0.4 + 0.6 * fade))
		if tr > 2.6:
			mi.visible = false
	# pedras no caminho da frente
	for r in w.rocks:
		if r[2]:
			continue
		var rp: Vector3 = r[0]
		if front + sin(rp.x * 0.21) * 0.7 >= rp.z - float(r[1]):
			r[2] = true
			_burst(rp + Vector3(0, float(r[1]) * 0.4, -float(r[1]) * 0.6), 6 + int(float(r[1]) * 10.0 * w.power), (2.5 + float(r[1]) * 2.0) * w.power)
			var d3 := Vector2(rp.x - pl.x, rp.z - pl.z).length()
			if d3 < 14.0:
				Sound.play("onda_pedra", rp, -2.0 + w.power * 2.0)
	if nearest < INF and not w.sounded:
		w.sounded = true
		Sound.play("onda", nearest_p, -3.0 + w.power * 3.0, 0.1)
	return not alive and w.t > 1.0

# ------------------------------------------------------------------ respingo

func _burst(at: Vector3, n: int, up: float) -> void:
	stats.respingos += 1
	for i in n:
		if _drops.size() >= MAX_DROPS:
			_drops.pop_front()
		var v := Vector3(_rng.randf_range(-1.4, 1.4), up * _rng.randf_range(0.55, 1.15), _rng.randf_range(0.2, 1.8))
		var life := _rng.randf_range(0.7, 1.4)
		_drops.append([at + Vector3(_rng.randf_range(-0.5, 0.5), 0, _rng.randf_range(-0.3, 0.3)), v, life, life, _rng.randf_range(0.6, 1.6)])

func _update_drops(delta: float) -> void:
	var mm := _spray.multimesh
	var keep := []
	for d in _drops:
		d[2] -= delta
		if d[2] <= 0.0:
			continue
		d[1] += Vector3(0, -9.0, 0) * delta
		d[1] *= 1.0 - delta * 0.6
		d[0] += d[1] * delta
		if d[0].y < WATER_Y - 0.1:
			continue
		keep.append(d)
	_drops = keep
	for i in _drops.size():
		var d: Array = _drops[i]
		var k: float = float(d[2]) / float(d[3])
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * float(d[4]) * (0.4 + 0.6 * k)), d[0]))
	mm.visible_instance_count = _drops.size()
