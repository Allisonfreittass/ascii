## Ciclo do dia (grupo "tempo"). Uma hora do relógio move a luz principal (lua
## de noite, atrás da cidade, como no M1; sol de dia, de leste a oeste), a luz
## ambiente, os vaga-lumes e a paleta do filtro ASCII (noite, crepúsculo, dia,
## misturadas; o clima puxa para a paleta de chuva).
## A arte do jogo não muda: só a luz e a mistura de paletas.
extends Node

## Hora inicial (0..24).
@export var hour := 22.0
## Minutos reais para um dia inteiro. 0 congela o relógio.
@export var day_minutes := 12.0
@export var light: DirectionalLight3D
## Luz de preenchimento vinda do lado da câmera (sul), sem sombra: o sol e a
## lua vêm de trás da cidade (o reflexo no rio pede isso), e sem ela tudo que
## olha para a câmera (paredões, faces das casas) fica no escuro. Criada sozinha.
var fill: DirectionalLight3D
@export var environment: Environment
## Vaga-lumes (aparecem só à noite).
@export var fireflies: GPUParticles3D

# índices das paletas em materials.tres
const PAL_NOITE := 0
const PAL_DIA := 2
const PAL_CREPUSCULO := 3
const PAL_CHUVA := 4

const MOON_ROT := Vector3(-35, 160, 0)
const MOON_COLOR := Color(0.62, 0.72, 0.92)
const SUN_COLOR := Color(1.0, 0.94, 0.84)
const DUSK_COLOR := Color(1.0, 0.62, 0.38)
const AMB_NIGHT := Color(0.25, 0.32, 0.45)
const AMB_DAY := Color(0.55, 0.6, 0.66)

## 0..1, escrito pelo clima: escurece, esfria e puxa para a paleta de chuva.
var overcast := 0.0
## Multiplicador momentâneo de luz (clarão do raio), escrito pelo clima.
var flash := 0.0
var day := 1

var _view: Node
var _pal_timer := 0.0

func _ready() -> void:
	add_to_group("tempo")
	_view = get_tree().get_first_node_in_group("ascii_view")
	_apply(true)

func _process(delta: float) -> void:
	if day_minutes > 0.0:
		hour += delta * 24.0 / (day_minutes * 60.0)
		if hour >= 24.0:
			hour -= 24.0
			day += 1
	_apply(false, delta)

## Quão "de dia" está: 0 à noite, 1 ao meio-dia; crepúsculo perto de 6 h e 18 h.
func daylight() -> float:
	return clampf(sin((hour - 6.0) / 12.0 * PI) * 1.6 + 0.15, 0.0, 1.0)

func twilight() -> float:
	var d := minf(absf(hour - 6.0), absf(hour - 18.0))
	return clampf(1.0 - d / 1.6, 0.0, 1.0)

func is_night() -> bool:
	return daylight() < 0.05

func clock_text() -> String:
	var h := int(hour)
	var m := int((hour - h) * 60.0)
	return "%02d:%02d" % [h, m]

func _apply(force: bool, delta := 0.0) -> void:
	var dl := daylight()
	var tw := twilight()
	# a grama é desenhada sem luz: ela clareia com o dia por este global
	RenderingServer.global_shader_parameter_set("ascii_daylight", dl * (1.0 - overcast * 0.4))
	if light:
		# sol: arco de leste (6 h) a oeste (18 h); lua: fixa atrás da cidade
		var sun_t := clampf((hour - 6.0) / 12.0, 0.0, 1.0)
		var sun_rot := Vector3(-lerpf(8.0, 8.0, sun_t) - 62.0 * sin(sun_t * PI), lerpf(-100.0, 100.0, sun_t), 0)
		var r := MOON_ROT.lerp(sun_rot, smoothstep(0.0, 0.25, dl))
		light.rotation_degrees = r
		var col := MOON_COLOR.lerp(SUN_COLOR, dl).lerp(DUSK_COLOR, tw * 0.7)
		light.light_color = col.lerp(Color(0.6, 0.65, 0.7), overcast * 0.6)
		light.light_energy = (lerpf(0.7, 1.25, dl) * (1.0 - overcast * 0.55)) + flash * 4.0
		if fill == null and light.is_inside_tree():
			fill = DirectionalLight3D.new()
			fill.name = "Preenchimento"
			fill.shadow_enabled = false
			fill.rotation_degrees = Vector3(-38, 0, 0)    # do sul para o norte, de cima
			light.get_parent().add_child(fill)
		if fill:
			fill.light_color = light.light_color
			fill.light_energy = lerpf(0.06, 0.55, dl) * (1.0 - overcast * 0.5)
	if environment:
		var amb := AMB_NIGHT.lerp(AMB_DAY, dl).lerp(Color(0.4, 0.44, 0.5), overcast * 0.5)
		environment.ambient_light_color = amb
		environment.ambient_light_energy = lerpf(0.4, 0.75, dl) * (1.0 - overcast * 0.3) + flash * 2.5
	if light:
		# direção da sombra (por metro de altura) e força, para as sombras das
		# copas desenhadas na grama
		var d := -light.global_transform.basis.z
		var k := 1.0 / maxf(-d.y, 0.35)
		var strength := lerpf(0.55, 0.75, dl) * (1.0 - overcast * 0.7)
		RenderingServer.global_shader_parameter_set("ascii_shadow", Vector4(d.x * k, d.z * k, strength, 0.0))
	if fireflies:
		fireflies.amount_ratio = clampf(1.0 - dl * 3.0, 0.0, 1.0) * (1.0 - overcast)
	# paleta do filtro: refaz 4x por segundo (é uma mistura de 256 cores)
	_pal_timer -= delta
	if _view and (force or _pal_timer <= 0.0):
		_pal_timer = 0.25
		var night := 1.0 - dl
		var w := {
			PAL_NOITE: night * (1.0 - tw),
			PAL_DIA: dl * (1.0 - tw),
			PAL_CREPUSCULO: tw,
			PAL_CHUVA: overcast * 1.2,
		}
		_view.set_palette_weights(w)
	if _view:
		_view.set_flash(flash)
