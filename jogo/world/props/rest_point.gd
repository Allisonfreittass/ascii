## Ponto de descanso (a fogueira do abrigo): E descansa. Cura Aren, reabastece
## as bandagens (combate.md: a cura só reabastece em abrigos) e reinicia os
## inimigos e o chefe ainda não resolvido. Também é onde Aren volta ao morrer.
extends Node3D

@export var reach := 1.9
@export var capacidade_bandagens := 3

var _player: Node3D
var _in_range := false

func _ready() -> void:
	add_to_group("descanso")
	_smoke()

## Fumaça subindo da fogueira (vida no mundo): manchas claras e lentas que se
## inclinam com o vento e somem no alto. Vista de longe, marca onde há gente.
func _smoke() -> void:
	var gp := GPUParticles3D.new()
	gp.name = "Fumaca"
	gp.amount = 28
	gp.lifetime = 5.0
	gp.preprocess = 5.0
	gp.position = Vector3(0, 0.4, 0)
	gp.visibility_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 14, 12))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.15
	pm.direction = Vector3(0.25, 1, 0.1)
	pm.spread = 8.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.0
	pm.gravity = Vector3(0.35, 0.15, 0.1)   # o vento leva para o lado
	pm.scale_min = 0.6
	pm.scale_max = 1.0
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.4))
	sc.add_point(Vector2(1, 2.6))
	var sct := CurveTexture.new()
	sct.curve = sc
	pm.scale_curve = sct
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 0.6, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)])
	var ft := GradientTexture1D.new()
	ft.gradient = fade
	pm.color_ramp = ft
	gp.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.7, 0.7)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.72, 0.72, 0.74, 0.6)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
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
	gp.set_meta("ascii_material", 1)   # névoa
	gp.set_meta("ascii_no_twin", true)
	add_child(gp)

func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("jogador")
		if _player == null:
			return
	var near: bool = _player.global_position.distance_to(global_position) < reach + 0.9 and not _player.is_busy()
	if near != _in_range:
		_in_range = near
		Events.interaction_prompt.emit(self, "descansar" if near else "")
	if near and not _player.get("scripted") and Input.is_action_just_pressed("interagir"):
		rest()

func respawn_point() -> Vector3:
	return global_position + Vector3(1.3, 1.2, 1.2)

func rest(revive_player := false) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("jogador")
	if revive_player:
		_player.revive(respawn_point())
	else:
		_player.rig.combatant.reset()
		_player.apply_attributes()
	Inventory.refill("bandagens", capacidade_bandagens)
	get_tree().call_group("cerebro_inimigo", "reset")
	Events.subtitle.emit("", "Aren descansa junto ao fogo.", 2.0)
	SaveSystem.request_save("descanso")
	NarrativeState.set_flag("descanso.ultimo", str(name))
	# pontos ganhos no caminho: aplicados aqui, num lugar seguro
	if not revive_player and Atributos.pontos > 0 and get_tree().get_first_node_in_group("painel_atributos") == null:
		var panel := CanvasLayer.new()
		panel.set_script(load("res://ui/hud/attributes_panel.gd"))
		get_tree().current_scene.add_child(panel)
