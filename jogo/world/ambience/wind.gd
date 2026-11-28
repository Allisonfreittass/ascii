## Vento da região. Escreve o uniform global ascii_wind (lido pela grama, pelas
## copas e pelo passe de ID) e responde, para scripts, a mesma conta do shader
## (a capa de Aren usa wind_at). Grupo "vento".
extends Node

## Direção no plano xz (de onde para onde sopra).
@export var direction := Vector2(1.0, 0.2)
## Força base e força extra das rajadas (fração do comprimento da lâmina).
@export var strength := 0.28
@export var gust_strength := 0.55
## A força base respira devagar (período em segundos).
@export var breath_period := 24.0

const GUST_SPEED := 5.0
const GUST_SPACING := 0.36

var _t := 0.0

func _ready() -> void:
	add_to_group("vento")

func _process(delta: float) -> void:
	_t = fmod(_t + delta, 3600.0)
	var base := strength * (0.8 + 0.2 * sin(_t * TAU / breath_period))
	var d := direction.normalized()
	RenderingServer.global_shader_parameter_set("ascii_wind", Vector4(d.x, d.y, base, gust_strength))

## Mesma conta de wind_offset() em wind.gdshaderinc, com TIME aproximado pelo
## relógio do motor (só precisa parecer igual, não ser idêntico).
func wind_at(p: Vector3, phase := 0.0) -> Vector2:
	var t := Time.get_ticks_msec() / 1000.0
	var d := direction.normalized()
	var s := Vector2(p.x, p.z).dot(d) * GUST_SPACING - t * GUST_SPEED * GUST_SPACING
	var g := 0.5 + 0.5 * sin(s) * cos(s * 0.37 + 1.3)
	g = g * g * g
	var flutter := sin(t * 2.4 + phase) * 0.35 + sin(t * 3.6 + phase * 1.7) * 0.15
	var base := strength * (0.8 + 0.2 * sin(_t * TAU / breath_period))
	return d * (base * (0.65 + flutter) + gust_strength * g)
