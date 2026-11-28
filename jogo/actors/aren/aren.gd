## Aren (provisório): andar em 3/4 relativo à câmera.
extends CharacterBody3D

@export var speed := 4.5
@export var camera_rig: Node3D

func _physics_process(delta: float) -> void:
	var input := Input.get_vector("mover_esquerda", "mover_direita", "mover_cima", "mover_baixo")
	var dir := Vector3(input.x, 0, input.y)
	if camera_rig:
		var yaw := camera_rig.global_rotation.y
		dir = dir.rotated(Vector3.UP, yaw)
	if dir.length() > 0.01:
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		look_at(global_position + dir, Vector3.UP)
	else:
		velocity.x = move_toward(velocity.x, 0, speed * 8 * delta)
		velocity.z = move_toward(velocity.z, 0, speed * 8 * delta)
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	move_and_slide()
