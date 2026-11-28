## Telemetria de combate (autoload "Telemetry", tecnico/combate.md §4).
## Acumula por capítulo como o jogador luta. O Homem que Voltou (Chefe 4) lê
## isso para montar o estilo de luta. Nunca altera a dificuldade de nada.
extends Node

var capitulo := "cap1"
var data := {}
var in_combat := false
var _last_enemy_end := -1.0
var _clock := 0.0

func _ready() -> void:
	Events.player_action.connect(_on_action)
	Events.enemy_attack_ended.connect(func(_e): _last_enemy_end = _clock)

func _cap() -> Dictionary:
	if not data.has(capitulo):
		data[capitulo] = {"ataques": 0, "segundos_combate": 0.0, "paciencia_soma": 0.0, "paciencia_n": 0,
			"esquivas": 0, "defesas": 0, "recuo": 0.0, "ataques_abertura": 0, "dialogo_interrompido": 0}
	return data[capitulo]

func _process(delta: float) -> void:
	_clock += delta
	# em combate: algum inimigo está no grupo "em_combate" (o cérebro entra e sai)
	var now := get_tree().get_node_count_in_group("em_combate") > 0
	if now != in_combat:
		in_combat = now
		Events.combat_state.emit(now)
	if in_combat:
		_cap().segundos_combate += delta

func _on_action(action: String, info: Dictionary) -> void:
	var c := _cap()
	match action:
		"ataque_leve", "ataque_pesado":
			c.ataques += 1
			if _last_enemy_end >= 0.0:
				c.paciencia_soma += _clock - _last_enemy_end
				c.paciencia_n += 1
				_last_enemy_end = -1.0
			if info.get("na_abertura", false):
				c.ataques_abertura += 1
		"esquiva":
			c.esquivas += 1
		"defesa":
			c.defesas += 1

## O jogador reporta, por quadro em combate, se está se afastando do inimigo mais próximo.
func report_movement(away: bool, delta: float) -> void:
	if in_combat and away:
		_cap().recuo += delta

## Métricas da tabela de combate.md §4.
func metrics(cap := "") -> Dictionary:
	var c: Dictionary = data.get(cap if cap != "" else capitulo, {})
	if c.is_empty():
		return {}
	return {
		"agressao": c.ataques / maxf(c.segundos_combate, 1.0),
		"paciencia": c.paciencia_soma / maxf(c.paciencia_n, 1),
		"esquiva_vs_defesa": float(c.esquivas) / maxf(c.defesas, 1),
		"recuo": c.recuo,
		"ataque_na_abertura": float(c.ataques_abertura) / maxf(c.ataques, 1),
		"dialogo_interrompido": c.dialogo_interrompido,
	}

func to_dict() -> Dictionary:
	return {"capitulo": capitulo, "data": data.duplicate(true)}

func from_dict(d: Dictionary) -> void:
	capitulo = d.get("capitulo", capitulo)
	data = d.get("data", {}).duplicate(true)
