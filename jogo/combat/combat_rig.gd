## Peças de combate de um lutador: Combatant, Hitbox e um AnimationPlayer cujas
## animações são geradas a partir de cada AttackData. Cada animação tem trilhas:
## - ".:atk_phase": 0 → 1 (fim da antecipação) → 2 (fim da ativa) → 3 (fim),
##   que a pose procedural lê (attack_poses.gd);
## - "Hitbox:active": liga na janela ativa e desliga depois (a regra de
##   combate.md: hitbox por trilha de animação, nunca por temporizador);
## - método "_attack_finished" no fim.
## A esquiva é uma animação do mesmo jeito, com a trilha "Combatant:invulneravel".
class_name CombatRig
extends RefCounted

const DODGE_TIME := 0.45
const DODGE_IFRAMES := Vector2(0.06, 0.36)

var combatant: Combatant
var hitbox: Hitbox
var player: AnimationPlayer
var attacks := {}   # nome → AttackData

func build(actor: CharacterBody3D, list: Array, stats := {}) -> void:
	combatant = Combatant.new()
	combatant.name = "Combatant"
	for k in stats:
		combatant.set(k, stats[k])
	actor.add_child(combatant)
	hitbox = Hitbox.new()
	hitbox.name = "Hitbox"
	hitbox.actor = actor
	actor.add_child(hitbox)
	player = AnimationPlayer.new()
	player.name = "AnimCombate"
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	actor.add_child(player)
	var lib := AnimationLibrary.new()
	for atk in list:
		attacks[atk.nome] = atk
		lib.add_animation(atk.nome, _attack_anim(atk))
	lib.add_animation(&"esquiva", _dodge_anim())
	player.add_animation_library(&"", lib)

func _attack_anim(atk: AttackData) -> Animation:
	var a := Animation.new()
	var t1 := atk.antecipacao
	var t2 := t1 + atk.ativa
	a.length = atk.total()
	var ph := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(ph, NodePath(".:atk_phase"))
	a.track_set_interpolation_type(ph, Animation.INTERPOLATION_LINEAR)
	a.track_insert_key(ph, 0.0, 0.0)
	a.track_insert_key(ph, t1, 1.0)
	a.track_insert_key(ph, t2, 2.0)
	a.track_insert_key(ph, a.length, 3.0)
	var hb := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(hb, NodePath("Hitbox:active"))
	a.value_track_set_update_mode(hb, Animation.UPDATE_DISCRETE)
	a.track_insert_key(hb, 0.0, false)
	a.track_insert_key(hb, t1, true)
	a.track_insert_key(hb, t2, false)
	var mt := a.add_track(Animation.TYPE_METHOD)
	a.track_set_path(mt, NodePath("."))
	a.track_insert_key(mt, a.length, {"method": &"_attack_finished", "args": []})
	return a

func _dodge_anim() -> Animation:
	var a := Animation.new()
	a.length = DODGE_TIME
	var ph := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(ph, NodePath(".:atk_phase"))
	a.track_insert_key(ph, 0.0, 0.0)
	a.track_insert_key(ph, 0.08, 1.0)
	a.track_insert_key(ph, 0.3, 2.0)
	a.track_insert_key(ph, DODGE_TIME, 3.0)
	var iv := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(iv, NodePath("Combatant:invulneravel"))
	a.value_track_set_update_mode(iv, Animation.UPDATE_DISCRETE)
	a.track_insert_key(iv, 0.0, false)
	a.track_insert_key(iv, DODGE_IFRAMES.x, true)
	a.track_insert_key(iv, DODGE_IFRAMES.y, false)
	var mt := a.add_track(Animation.TYPE_METHOD)
	a.track_set_path(mt, NodePath("."))
	a.track_insert_key(mt, DODGE_TIME, {"method": &"_dodge_finished", "args": []})
	return a
