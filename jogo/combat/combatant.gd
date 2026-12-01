## Vida, estamina e equilíbrio de um lutador (tecnico/combate.md §1).
## - Estamina: ataque, esquiva e defesa consomem; recupera só depois de ~0,6 s
##   sem agir. 0 em estamina_max = não usa estamina (inimigos).
## - Equilíbrio: golpes pesados derrubam; ao zerar, o lutador fica atordoado
##   (janela de punição).
## - Defesa: reduz o dano e gasta estamina; nos primeiros 0,15 s é perfeita
##   (sem dano e devolve estamina). Sem contra-ataque automático.
## - Vulnerável: dano ×1,5 e equilíbrio ×2 (Garran abaixado pegando o estandarte).
class_name Combatant
extends Node

signal health_changed(frac: float)
signal stamina_changed(frac: float)
signal staggered
signal died(attack: AttackData)

@export var vida_max := 100.0
@export var equilibrio_max := 40.0
@export var estamina_max := 100.0
@export var regen_estamina := 55.0
@export var atraso_regen := 0.6
@export var regen_equilibrio := 10.0
@export var janela_defesa_perfeita := 0.15
## Postura com escudo: arco da defesa (produto com a frente), custo de
## estamina por dano e quanto do dano passa.
var defesa_arco := -0.15
var defesa_custo := 1.0
var defesa_fura := 0.1

var vida := 100.0
var equilibrio := 40.0
var estamina := 100.0
## bônus de melhorias (fração, ex.: 0.15 = +15%)
var bonus_estamina := 0.0
var invulneravel := false
var vulneravel := false
var defendendo := false
var dead := false
var _since_action := 99.0
var _defesa_t := 99.0

func _ready() -> void:
	reset()

func reset() -> void:
	vida = vida_max
	equilibrio = equilibrio_max
	estamina = max_estamina()
	dead = false
	invulneravel = false
	vulneravel = false
	defendendo = false
	health_changed.emit(1.0)
	stamina_changed.emit(1.0)

func max_estamina() -> float:
	return estamina_max * (1.0 + bonus_estamina)

func uses_stamina() -> bool:
	return estamina_max > 0.0

## Gasta estamina para uma ação. Precisa ter algum sobrando para começar.
func spend(cost: float) -> bool:
	if not uses_stamina():
		return true
	if estamina <= 0.5:
		return false
	estamina -= cost
	_since_action = 0.0
	stamina_changed.emit(estamina / max_estamina())
	return true

func start_block() -> void:
	defendendo = true
	_defesa_t = 0.0

func stop_block() -> void:
	defendendo = false

func heal(amount: float) -> void:
	vida = minf(vida + amount, vida_max)
	health_changed.emit(vida / vida_max)

func _process(delta: float) -> void:
	_since_action += delta
	_defesa_t += delta
	if uses_stamina() and _since_action > atraso_regen and not defendendo and estamina < max_estamina():
		estamina = minf(estamina + regen_estamina * delta, max_estamina())
		stamina_changed.emit(estamina / max_estamina())
	if not dead:
		equilibrio = minf(equilibrio + regen_equilibrio * delta, equilibrio_max)

func _facing(attacker: Node3D) -> bool:
	var me := get_parent() as Node3D
	var fwd := -me.global_transform.basis.z
	var to := attacker.global_position - me.global_position
	to.y = 0.0
	# a defesa cobre o arco da frente (≈ 200°)
	return to.length() < 0.01 or fwd.dot(to.normalized()) > defesa_arco

## Recebe um golpe. Devolve: "esquivou", "defesa_perfeita", "defendeu",
## "quebrou_defesa", "desequilibrou", "acertou", "morreu".
func take_hit(atk: AttackData, attacker: Node3D, mult := 1.0) -> String:
	if dead:
		return ""
	if invulneravel:
		return "esquivou"
	var dmg := float(atk.dano) * mult
	var poise := float(atk.dano_equilibrio)
	if vulneravel:
		dmg *= 1.5
		poise *= 2.0
	var result := "acertou"
	if defendendo and _facing(attacker):
		if atk.quebra_defesa:
			defendendo = false
			equilibrio = 0.0
			result = "quebrou_defesa"
			dmg *= 0.5
		elif _defesa_t <= janela_defesa_perfeita:
			estamina = minf(estamina + 20.0, max_estamina())
			stamina_changed.emit(estamina / max_estamina())
			return "defesa_perfeita"
		else:
			if uses_stamina():
				estamina -= dmg * defesa_custo
				_since_action = 0.0
			if uses_stamina() and estamina < 0.0:
				estamina = 0.0
				defendendo = false
				equilibrio = 0.0
				dmg *= 0.6
				result = "quebrou_defesa"
			else:
				dmg *= defesa_fura
				poise *= 0.25
				result = "defendeu"
			stamina_changed.emit(maxf(estamina, 0.0) / maxf(max_estamina(), 1.0))
	vida -= dmg
	equilibrio -= poise
	health_changed.emit(maxf(vida, 0.0) / vida_max)
	if vida <= 0.0:
		vida = 0.0
		dead = true
		died.emit(atk)
		return "morreu"
	if equilibrio <= 0.0:
		equilibrio = equilibrio_max
		staggered.emit()
		if result == "acertou":
			result = "desequilibrou"
	return result
