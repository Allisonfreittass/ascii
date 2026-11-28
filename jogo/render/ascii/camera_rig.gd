## Câmera 3/4 que segue um alvo e anda em passos de célula,
## para o fundo não "nadar" na grade de caracteres.
class_name CameraRig
extends Node3D

@export var target: Node3D
## Inclinação em graus abaixo do horizonte (3/4 ≈ 40–50°).
@export var pitch_deg := 42.0
@export var distance := 30.0
## Altura visível (projeção ortográfica). Com 8 m, Aren ocupa ~1/4 da tela.
@export var size := 8.0
## Ponto olhado em relação ao alvo: um pouco à frente, para Aren ficar
## abaixo do centro e o caminho à frente aparecer.
@export var look_offset := Vector3(0, 0.6, -0.8)
@export var near := 0.1
@export var far := 120.0
@export var follow_speed := 6.0
## Distância (em células) que o alvo precisa andar para a câmera dar um passo.
@export var snap_margin := 0.65
## Preenchidos pelo AsciiView.
var screen_px := Vector2(1280, 720)
var cell_px := Vector2(8, 14)
## Posição da câmera em células (inteira), no plano da tela.
var cell_coord := Vector2i.ZERO
var _smooth := Vector3.ZERO

func _ready() -> void:
	add_to_group("camera_rig")
	if target:
		_smooth = target.global_position
	_place(0.0)

func _offset() -> Vector3:
	var p := deg_to_rad(pitch_deg)
	return Vector3(0, sin(p), cos(p)) * distance

func _physics_process(delta: float) -> void:
	_place(delta)

func _place(delta: float) -> void:
	if target:
		_smooth = _smooth.lerp(target.global_position, clampf(delta * follow_speed, 0, 1) if delta > 0.0 else 1.0)
	var look := _smooth + look_offset
	global_transform = Transform3D(Basis.looking_at(-_offset()), Vector3.ZERO)
	var b := global_transform.basis
	var desired := look + _offset()
	# tamanho de uma célula em metros: size é a altura visível da tela
	var cell_w := size * cell_px.x / screen_px.y
	var cell_h := size * cell_px.y / screen_px.y
	# histerese do passo: só troca de célula quando o alvo se afasta mais que
	# snap_margin da célula atual. Arredondar direto faz a câmera alternar entre
	# duas células quando o alvo para perto do meio de uma (resíduo da suavização),
	# e a tela inteira "pisca" um passo para lá e para cá.
	var fr := desired.dot(b.x) / cell_w
	var fu := desired.dot(b.y) / cell_h
	var cr := cell_coord.x
	var cu := cell_coord.y
	if absf(fr - cr) > snap_margin or delta <= 0.0:
		cr = roundi(fr)
	if absf(fu - cu) > snap_margin or delta <= 0.0:
		cu = roundi(fu)
	cell_coord = Vector2i(cr, cu)
	var f := desired.dot(b.z)
	global_position = b.x * (cr * cell_w) + b.y * (cu * cell_h) + b.z * f
