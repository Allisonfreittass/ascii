## Hitbox de golpe. `active` é ligado e desligado pela trilha de animação do
## golpe (combat_rig.gd), nunca por código. Enquanto ativa, acerta cada corpo
## uma vez só.
class_name Hitbox
extends Area3D

var actor: Node3D
var attack: AttackData
var hits := 0
var _hit := {}
var _shape: CollisionShape3D

@export var active := false:
	set(v):
		if v and not active:
			_hit.clear()
			hits = 0
		active = v

func _ready() -> void:
	monitoring = true
	monitorable = false
	_shape = CollisionShape3D.new()
	_shape.shape = BoxShape3D.new()
	add_child(_shape)

## Ajusta a caixa ao golpe (feito ao começar o golpe, não ao ligar a hitbox).
func configure(atk: AttackData) -> void:
	attack = atk
	(_shape.shape as BoxShape3D).size = atk.tamanho
	_shape.position = Vector3(0, 0.0, -atk.alcance)

func _physics_process(_delta: float) -> void:
	if not active or attack == null:
		return
	for b in get_overlapping_bodies():
		if b == actor or _hit.has(b) or not b.has_method("receive_hit"):
			continue
		_hit[b] = true
		var r: String = b.receive_hit(attack, actor)
		if r != "" and r != "esquivou":
			hits += 1
		if actor and actor.has_method("_on_hit_landed"):
			actor._on_hit_landed(b, r)
