## Clima (grupo "clima"): limpo, nublado, chuva e tempestade, com transições
## suaves e troca automática a cada poucos minutos (K troca na hora).
## - nuvens: escurecem a luz e puxam a paleta para a de chuva (sky_cycle.overcast);
## - chuva: riscos caindo em volta do jogador, respingos no chão, anéis na água
##   e grama molhada (uniform global ascii_rain); vento mais forte;
## - tempestade: raios. Cada raio tem um traço de luz do céu ao chão, um clarão
##   na cena e na tela, e queima a grama onde cai (mapa de queimada em
##   grass_field.gd), com brasas e fumaça; a chuva apaga o fogo mais rápido.
extends Node3D

enum Estado { LIMPO, NUBLADO, CHUVA, TEMPESTADE }
const NOMES := ["limpo", "nublado", "chuva", "tempestade"]
#                          limpo  nublado chuva tempestade
const OVERCAST := [0.0, 0.45, 0.75, 1.0]
const RAIN := [0.0, 0.0, 0.6, 1.0]
const WIND := [1.0, 1.3, 1.7, 2.6]

## Tempo de cada lugar (pedido do usuário: "tempo ligado ao lugar e ao
## roteiro"). pesos: chance de cada estado (limpo, nublado, chuva, tempestade);
## vento: multiplica o vento; nevoa: névoa baixa em volta de Aren; cinza:
## flocos de cinza no ar (a chuva lava).
const PERFIS := {
	# campo de batalha recente: céu pesado, fumaça e cinza das fogueiras
	"ponte_arken": {"pesos": [0.25, 0.45, 0.25, 0.05], "vento": 1.0, "nevoa": 0.08, "cinza": 0.15},
	"estrada_veyr": {"pesos": [0.35, 0.4, 0.2, 0.05], "vento": 1.0, "nevoa": 0.08, "cinza": 0.05},
	# terra queimada: seca, cinza no ar o tempo todo (a tempestade do abrigo é forçada)
	"estrada_cinzas": {"pesos": [0.35, 0.5, 0.12, 0.03], "vento": 1.2, "nevoa": 0.0, "cinza": 0.7},
	"lumen": {"pesos": [0.5, 0.35, 0.15, 0.0], "vento": 0.8, "nevoa": 0.0, "cinza": 0.0},
	# beira-rio úmida: garoa e neblina do rio
	"porto_velho": {"pesos": [0.25, 0.4, 0.35, 0.0], "vento": 0.9, "nevoa": 0.12, "cinza": 0.0},
	# a igreja inundada: sem sol, névoa na baixada, cinza do incêndio
	"halven": {"pesos": [0.05, 0.55, 0.4, 0.0], "vento": 0.6, "nevoa": 0.2, "cinza": 0.2},
	# roteiro §20: "o ambiente muda", "o trecho mais aberto": céu aberto, vento do mar
	"salmar": {"pesos": [0.6, 0.25, 0.1, 0.05], "vento": 1.7, "nevoa": 0.0, "cinza": 0.0},
}
const PERFIL_PADRAO := {"pesos": [0.4, 0.35, 0.2, 0.05], "vento": 1.0, "nevoa": 0.0, "cinza": 0.0}

@export var estado: Estado = Estado.LIMPO
## Troca automática de clima (segundos entre trocas). 0 desliga.
@export var change_every := Vector2(120, 300)
## Intervalo entre raios na tempestade (segundos).
@export var lightning_every := Vector2(5, 14)
@export var player: Node3D
@export var grass: Node3D
@export var sky: Node
@export var wind: Node

var rain := 0.0
## Chão molhado: sobe com a chuva, seca devagar (~1 min).
var wetness := 0.0
var overcast := 0.0
var _wind_mult := 1.0
var _wind_base := Vector2.ZERO
var _rain_fx: GPUParticles3D
var _splash_fx: GPUParticles3D
var _next_change := 0.0
var _next_bolt := 0.0
var _flash_t := -1.0
var _rng := RandomNumberGenerator.new()
var _regiao := ""
var _region_t := 0.0
var _nevoa: Node3D
var _cinza_fx: GPUParticles3D
var nevoa := 0.0           # névoa do lugar, agora (0..1)
var cinza := 0.0           # cinza no ar, agora (0..1)
var _held := 0.0           # segundos em que o lugar não mexe no tempo pedido de fora
var _chegou := {}          # lugares onde o roteiro já pediu o tempo da chegada

const FLASH_KEYS := [[0.0, 1.0], [0.06, 0.15], [0.11, 0.85], [0.18, 0.3], [0.6, 0.0]]

func _ready() -> void:
	add_to_group("clima")
	_rng.randomize()
	if wind:
		_wind_base = Vector2(wind.strength, wind.gust_strength)
	_rain_fx = _make_rain()
	_splash_fx = _make_splashes()
	_cinza_fx = _make_ash()
	_next_change = _rng.randf_range(change_every.x, change_every.y)
	_next_bolt = _rng.randf_range(lightning_every.x, lightning_every.y)
	rain = RAIN[estado]
	overcast = OVERCAST[estado]

## hold: quem pede o tempo de fora (história, testes, tecla K) segura ele por
## uns minutos antes de o lugar voltar a mandar.
func set_estado(e: int, hold := true) -> void:
	estado = posmod(e, 4) as Estado
	if hold:
		_held = 120.0
		_next_change = maxf(_next_change, _rng.randf_range(change_every.x, change_every.y))

func nome() -> String:
	return NOMES[estado]

func perfil() -> Dictionary:
	return PERFIS.get(_regiao, PERFIL_PADRAO)

## Mudou de região: o tempo vai para o do lugar logo (não na hora: uns segundos).
## Na primeira chegada a alguns lugares o roteiro manda no céu.
func _on_region(r: String) -> void:
	_regiao = r
	if _held > 0.0:
		return
	_next_change = minf(_next_change, _rng.randf_range(15.0, 35.0))
	if _chegou.has(r):
		return
	_chegou[r] = true
	match r:
		"salmar":
			set_estado(Estado.LIMPO, false)  # "o ambiente muda": a costa abre
		"halven":
			set_estado(maxi(int(estado), Estado.NUBLADO), false)

func _process(delta: float) -> void:
	# transições suaves (~6 s)
	rain = move_toward(rain, RAIN[estado], delta / 6.0)
	overcast = move_toward(overcast, OVERCAST[estado], delta / 6.0)
	_region_t -= delta
	_held -= delta
	if _region_t <= 0.0:
		_region_t = 1.0
		var cr: String = Cartography.regiao if Cartography else ""
		if cr != _regiao:
			_on_region(cr)
	var pf := perfil()
	_wind_mult = move_toward(_wind_mult, WIND[estado] * float(pf.vento), delta / 5.0)
	nevoa = move_toward(nevoa, float(pf.nevoa) * (1.0 + 0.5 * overcast), delta / 10.0)
	cinza = move_toward(cinza, float(pf.cinza) * (1.0 - rain), delta / 6.0)
	_update_place_fx()
	if change_every.y > 0.0:
		_next_change -= delta
		if _next_change <= 0.0:
			_next_change = _rng.randf_range(change_every.x, change_every.y)
			_pick_next()
	if wind:
		wind.strength = _wind_base.x * _wind_mult
		wind.gust_strength = _wind_base.y * _wind_mult
	RenderingServer.global_shader_parameter_set("ascii_rain", rain)
	wetness = move_toward(wetness, 1.0 if rain > 0.2 else 0.0, delta / (8.0 if rain > 0.2 else 60.0))
	RenderingServer.global_shader_parameter_set("ascii_wetness", wetness)
	for p in get_tree().get_nodes_in_group("poca"):
		p.visible = wetness > 0.15
		p.scale.y = 1.0
	# chuva e respingos acompanham o jogador
	if player:
		var p := player.global_position
		var w := Vector2.ZERO
		if wind:
			w = wind.direction.normalized() * wind.strength
		_rain_fx.global_position = Vector3(p.x - w.x * 3.0, p.y + 9.0, p.z - 2.0 - w.y * 3.0)
		_splash_fx.global_position = Vector3(p.x, 0.05, p.z - 1.0)
		(_rain_fx.process_material as ParticleProcessMaterial).direction = Vector3(w.x * 0.25, -1, w.y * 0.25).normalized()
	_rain_fx.amount_ratio = rain
	_splash_fx.amount_ratio = rain
	_rain_fx.emitting = rain > 0.01
	_splash_fx.emitting = rain > 0.01
	# raios
	if estado == Estado.TEMPESTADE and rain > 0.7:
		_next_bolt -= delta
		if _next_bolt <= 0.0:
			_next_bolt = _rng.randf_range(lightning_every.x, lightning_every.y)
			strike()
	# clarão
	var f := 0.0
	if _flash_t >= 0.0:
		_flash_t += delta
		f = _flash_curve(_flash_t)
		if _flash_t > 0.6:
			_flash_t = -1.0
	if sky:
		sky.overcast = overcast
		sky.flash = f

func _pick_next() -> void:
	# sorteia o tempo que o lugar pede e anda um passo até ele (o tempo muda
	# aos poucos: de limpo não vai direto para tempestade)
	var w: Array = perfil().pesos
	var r := _rng.randf() * (float(w[0]) + float(w[1]) + float(w[2]) + float(w[3]))
	var alvo := 0
	for i in 4:
		r -= float(w[i])
		if r <= 0.0:
			alvo = i
			break
	var e := int(estado)
	if alvo > e:
		e += 1
	elif alvo < e:
		e -= 1
	set_estado(e, false)

## Névoa baixa e cinza no ar, em volta de Aren.
func _update_place_fx() -> void:
	if player == null:
		return
	if _nevoa == null and nevoa > 0.01:
		var Mist := load("res://world/props/mist.gd")
		_nevoa = Node3D.new()
		_nevoa.set_script(Mist)
		_nevoa.name = "NevoaDoLugar"
		_nevoa.follow = player
		add_child(_nevoa)
		_nevoa._make(Vector2(90, 90), 0.6, Color(0.78, 0.8, 0.84), 0.0, 0.07, Vector2(0.03, 0.01), 0.52, 0.3, 1)
	if _nevoa:
		_nevoa.visible = nevoa > 0.01
		(_nevoa._plane.material_override as ShaderMaterial).set_shader_parameter("density", nevoa)
		# rente ao chão onde Aren pisa (o corpo fica ~0,9 m acima do pé)
		_nevoa._plane.position.y = player.global_position.y - 0.9 + 0.5
	var p := player.global_position
	_cinza_fx.global_position = Vector3(p.x - 2.0, p.y + 7.0, p.z - 3.0)
	_cinza_fx.amount_ratio = cinza
	_cinza_fx.emitting = cinza > 0.02

## Flocos de cinza caindo devagar, girando com o vento.
func _make_ash() -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.name = "Cinza"
	gp.amount = 500
	gp.lifetime = 6.0
	gp.local_coords = false
	gp.visibility_aabb = AABB(Vector3(-24, -14, -20), Vector3(48, 18, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(18, 2.0, 14)
	pm.direction = Vector3(0.6, -1, 0.2)
	pm.spread = 25.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 1.0
	pm.gravity = Vector3(0.25, -0.55, 0.08)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 4.0
	pm.angular_velocity_min = -90.0
	pm.angular_velocity_max = 90.0
	gp.process_material = pm
	var bm := BoxMesh.new()
	bm.size = Vector3(0.06, 0.01, 0.05)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.55, 0.53, 0.5)
	bm.material = m
	gp.draw_pass_1 = bm
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gp.set_meta("ascii_material", 1)
	gp.emitting = false
	add_child(gp)
	return gp

static func _flash_curve(t: float) -> float:
	for i in FLASH_KEYS.size() - 1:
		var a: Array = FLASH_KEYS[i]
		var b: Array = FLASH_KEYS[i + 1]
		if t >= a[0] and t <= b[0]:
			return lerpf(a[1], b[1], (t - a[0]) / (b[0] - a[0]))
	return 0.0

## Um raio: perto do jogador (3 a 9 m), nunca em cima dele.
func strike(at := Vector3.INF) -> void:
	var target := at
	if target == Vector3.INF:
		var base := player.global_position if player else Vector3.ZERO
		var a := _rng.randf() * TAU
		target = base + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(3.0, 9.0)
	target.y = 0.0
	_flash_t = 0.0
	_spawn_bolt(target)
	Sound.thunder(target)
	if grass and grass.has_method("burn"):
		if grass.burn(target, _rng.randf_range(1.3, 2.0)):
			_spawn_fire(target)

## Traço do raio: polilinha em zigue-zague do céu ao chão, com galhos, como
## fitas voltadas para a câmera; some em ~0,35 s.
func _spawn_bolt(target: Vector3) -> void:
	var cam_fwd := Vector3(0, -sin(deg_to_rad(42.0)), -cos(deg_to_rad(42.0)))
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var paths := [_zigzag(target + Vector3(_rng.randf_range(-3, 3), 22, _rng.randf_range(-6, -2)), target, 14, 0.9)]
	for k in 2:
		var src: Array = paths[0]
		var i := _rng.randi_range(3, 8)
		var from: Vector3 = src[i]
		paths.append(_zigzag(from, from + Vector3(_rng.randf_range(-3, 3), -_rng.randf_range(3, 6), _rng.randf_range(-1, 1)), 5, 0.6))
	for k in paths.size():
		var pts: Array = paths[k]
		var width := 0.09 if k == 0 else 0.05
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var side := (b - a).cross(cam_fwd).normalized() * width
			for v in [a - side, a + side, b + side, a - side, b + side, b - side]:
				im.surface_add_vertex(v)
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.85, 0.9, 1.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("ascii_no_twin", true)
	add_child(mi)
	var light := OmniLight3D.new()
	light.light_color = Color(0.8, 0.85, 1.0)
	light.light_energy = 6.0
	light.omni_range = 14.0
	light.position = target + Vector3(0, 2.0, 0)
	add_child(light)
	var tw := create_tween()
	tw.tween_property(mi, "visible", false, 0.0).set_delay(0.07)
	tw.tween_property(mi, "visible", true, 0.0).set_delay(0.05)
	tw.tween_property(light, "light_energy", 0.0, 0.3)
	tw.tween_callback(mi.queue_free)
	tw.tween_callback(light.queue_free)

func _zigzag(from: Vector3, to: Vector3, n: int, jitter: float) -> Array:
	var pts := [from]
	for i in range(1, n):
		var t := float(i) / n
		var p := from.lerp(to, t)
		p += Vector3(_rng.randf_range(-jitter, jitter), 0, _rng.randf_range(-jitter, jitter) * 0.5) * (1.0 - t * 0.6)
		pts.append(p)
	pts.append(to)
	return pts

## Fogo na queimada: chamas baixas, brasas subindo, fumaça e luz que tremula.
## Dura menos se estiver chovendo.
func _spawn_fire(at: Vector3) -> void:
	var node := Node3D.new()
	node.position = at
	add_child(node)
	var life := lerpf(9.0, 4.0, rain)
	var flame := _particles(node, 160, 0.6, Vector3(0.9, 0.05, 0.9), Color(1.0, 0.55, 0.2, 0.9), 0.05, true)
	var fp := flame.process_material as ParticleProcessMaterial
	fp.direction = Vector3(0, 1, 0)
	fp.spread = 18.0
	fp.initial_velocity_min = 0.6
	fp.initial_velocity_max = 1.4
	fp.gravity = Vector3(0, 0.5, 0)
	var smoke := _particles(node, 24, 3.0, Vector3(0.7, 0.1, 0.7), Color(0.4, 0.4, 0.42, 0.14), 1.0, true)
	var sp := smoke.process_material as ParticleProcessMaterial
	sp.direction = Vector3(0.2, 1, 0)
	sp.spread = 15.0
	sp.initial_velocity_min = 0.5
	sp.initial_velocity_max = 0.9
	sp.gravity = Vector3(0.3, 0.2, 0)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.5, 0.2)
	light.light_energy = 1.2
	light.omni_range = 3.5
	light.position = Vector3(0, 0.5, 0)
	node.add_child(light)
	var tw := create_tween()
	tw.tween_interval(life)
	tw.tween_callback(func(): flame.emitting = false; smoke.emitting = false)
	tw.tween_property(light, "light_energy", 0.0, 1.5)
	tw.tween_interval(3.0)
	tw.tween_callback(node.queue_free)
	# a luz do fogo tremula
	var flick := func():
		if is_instance_valid(light) and light.light_energy > 0.05:
			light.light_energy = clampf(light.light_energy * _rng.randf_range(0.85, 1.15), 0.3, 1.6)
	var timer := Timer.new()
	timer.wait_time = 0.08
	timer.autostart = true
	timer.timeout.connect(flick)
	node.add_child(timer)

# ---------- partículas
func _make_rain() -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.name = "Chuva"
	gp.amount = 2400
	gp.lifetime = 0.75
	gp.local_coords = false
	gp.visibility_aabb = AABB(Vector3(-20, -14, -18), Vector3(40, 18, 36))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(15, 0.5, 12)
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 2.0
	pm.initial_velocity_min = 15.0
	pm.initial_velocity_max = 18.0
	pm.gravity = Vector3(0, -6, 0)
	pm.particle_flag_align_y = true
	gp.process_material = pm
	var bm := BoxMesh.new()
	bm.size = Vector3(0.014, 0.55, 0.014)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.62, 0.72, 0.86, 0.5)
	bm.material = m
	gp.draw_pass_1 = bm
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gp.emitting = false
	add_child(gp)
	return gp

func _make_splashes() -> GPUParticles3D:
	var gp := _particles(self, 500, 0.25, Vector3(14, 0.02, 10), Color(0.7, 0.8, 0.92, 0.6), 0.05, false)
	gp.name = "Respingos"
	gp.local_coords = false
	var pm := gp.process_material as ParticleProcessMaterial
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 60.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.4
	pm.gravity = Vector3(0, -9.0, 0)
	gp.emitting = false
	return gp

func _particles(parent: Node, amount: int, life: float, extents: Vector3, c: Color, size: float, soft: bool) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.amount = amount
	gp.lifetime = life
	gp.visibility_aabb = AABB(-extents - Vector3(4, 2, 4), extents * 2.0 + Vector3(8, 8, 8))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 0.7, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var ft := GradientTexture1D.new()
	ft.gradient = fade
	pm.color_ramp = ft
	gp.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = c
	if soft or c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if soft:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		m.albedo_texture = gt
	q.material = m
	gp.draw_pass_1 = q
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(gp)
	return gp
