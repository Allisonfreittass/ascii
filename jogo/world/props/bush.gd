## Moita (referência: as moitas verdes vivas na beira da cachoeira): três a
## cinco bolas de folhas com o shader das copas (textura de folhas, cor que
## não some à noite). Pode ser montada numa thread (só cria nós).
extends RefCounted

const FOLIAGE_SHADER := preload("res://world/props/foliage.gdshader")

## Paletas (escuro, claro): verde vivo, verde-azulado, verde-amarelado e,
## de vez em quando, uma moita florida (rosada) ou de outono.
const PALS := [
	[Color(0.1, 0.3, 0.12), Color(0.32, 0.62, 0.24)],
	[Color(0.06, 0.26, 0.2), Color(0.2, 0.52, 0.4)],
	[Color(0.2, 0.32, 0.08), Color(0.55, 0.66, 0.2)],
	[Color(0.3, 0.1, 0.14), Color(0.75, 0.36, 0.45)],
	[Color(0.32, 0.14, 0.05), Color(0.8, 0.42, 0.14)],
]

static func build(root: Node3D, at: Vector3, size: float, rng: RandomNumberGenerator) -> void:
	var r := rng.randf()
	var pal: Array = PALS[0] if r < 0.38 else (PALS[1] if r < 0.62 else (PALS[2] if r < 0.84 else (PALS[3] if r < 0.92 else PALS[4])))
	var n := rng.randi_range(3, 5)
	for k in n:
		var a := k * TAU / n + rng.randf_range(-0.4, 0.4)
		var rr := size * rng.randf_range(0.35, 0.55)
		var sm := SphereMesh.new()
		sm.radius = rr
		sm.height = rr * 1.5
		sm.radial_segments = 9
		sm.rings = 5
		var mi := MeshInstance3D.new()
		mi.mesh = sm
		var m := ShaderMaterial.new()
		m.shader = FOLIAGE_SHADER
		m.set_shader_parameter("albedo", (pal[0] as Color).lightened(rng.randf_range(0.0, 0.08)))
		m.set_shader_parameter("albedo2", pal[1])
		m.set_shader_parameter("sway", 0.1)
		m.set_shader_parameter("leaf_scale", 4.0)
		m.set_shader_parameter("night_glow", 0.16)
		mi.material_override = m
		var off := Vector3(cos(a), 0, sin(a)) * size * 0.35 if k > 0 else Vector3.ZERO
		mi.position = at + off + Vector3(0, rr * 0.55, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("ascii_material", 21 if k > 0 else 10)
		mi.set_meta("ascii_sway", 0.1)
		root.add_child(mi)
