## Poses procedurais dos golpes e reações. Cada golpe tem uma pose de
## preparação (fim da antecipação) e uma de impacto (fim da janela ativa); a
## fase do golpe (0..3, trilha .:atk_phase) interpola neutra → preparação →
## impacto → neutra. Canais em graus (lunge e crouch em metros):
## torso_y, torso_x, sh_r_x, sh_r_z, el_r_x, sword_x, sword_z, sh_l_x, sh_l_z,
## el_l_x, thigh_r, knee_r, thigh_l, knee_l, lunge, crouch, spin, roll.
## O impacto passa um pouco do ponto (overshoot) e segura um instante antes de
## voltar: é o "peso" do golpe.
extends RefCounted

const POSES := {
	&"corte": [
		{"torso_y": 45, "torso_x": 6, "sh_r_x": 65, "sh_r_z": 75, "el_r_x": 55, "sword_x": 85, "sh_l_x": 25, "el_l_x": 50,
			"thigh_l": 18, "knee_l": 22, "thigh_r": -8, "knee_r": 14, "crouch": -0.05},
		{"torso_y": -50, "torso_x": -10, "sh_r_x": 80, "sh_r_z": -25, "el_r_x": 5, "sword_x": 98, "sh_l_x": -10, "el_l_x": 30,
			"thigh_l": 34, "knee_l": 30, "thigh_r": -18, "knee_r": 10, "lunge": 0.22, "crouch": -0.1},
	],
	&"corte_reverso": [
		{"torso_y": -50, "torso_x": 4, "sh_r_x": 75, "sh_r_z": -35, "el_r_x": 40, "sword_x": 95, "sh_l_x": 20,
			"thigh_l": 10, "knee_l": 18, "thigh_r": 6, "knee_r": 16, "crouch": -0.06},
		{"torso_y": 45, "torso_x": -8, "sh_r_x": 70, "sh_r_z": 70, "el_r_x": 15, "sword_x": 90, "sh_l_x": 30, "el_l_x": 40,
			"thigh_r": 30, "knee_r": 28, "thigh_l": -14, "knee_l": 12, "lunge": 0.2, "crouch": -0.1},
	],
	&"corte_largo": [
		{"torso_y": 65, "sh_r_x": 70, "sh_r_z": 80, "el_r_x": 40, "sword_x": 85, "sh_l_x": 30, "crouch": -0.06},
		{"torso_y": -75, "sh_r_x": 85, "sh_r_z": -30, "el_r_x": 0, "sword_x": 95, "crouch": -0.1, "lunge": 0.2},
	],
	&"pesado": [
		{"torso_x": 16, "torso_y": 15, "sh_r_x": 175, "sh_r_z": 10, "el_r_x": 60, "sword_x": 165, "sh_l_x": 155, "el_l_x": 60,
			"thigh_l": 10, "knee_l": 15, "thigh_r": -10, "knee_r": 20},
		{"torso_x": -38, "sh_r_x": 40, "el_r_x": 0, "sword_x": 72, "sh_l_x": 38, "el_l_x": 10, "crouch": -0.2, "lunge": 0.32,
			"thigh_l": 45, "knee_l": 55, "thigh_r": -25, "knee_r": 25},
	],
	&"estocada": [
		{"torso_y": 30, "torso_x": 8, "sh_r_x": 25, "el_r_x": 115, "sword_x": 100, "sh_l_x": 45, "el_l_x": 70,
			"thigh_r": -12, "knee_r": 30, "thigh_l": 10, "knee_l": 25, "crouch": -0.1},
		{"torso_y": -20, "torso_x": -22, "sh_r_x": 90, "el_r_x": 0, "sword_x": 90, "sh_l_x": -20,
			"thigh_l": 45, "knee_l": 40, "thigh_r": -25, "knee_r": 8, "lunge": 0.45, "crouch": -0.16},
	],
	&"chute": [
		{"thigh_r": 45, "knee_r": 85, "torso_x": 10, "sh_l_x": 30, "sh_r_x": 30},
		{"thigh_r": 80, "knee_r": 5, "torso_x": 15},
	],
	&"investida": [
		{"torso_x": -25, "crouch": -0.15, "sh_l_x": 70, "el_l_x": 60, "sh_r_x": 20},
		{"torso_x": -20, "sh_l_x": 85, "el_l_x": 30, "lunge": 0.2},
	],
	&"varredura": [
		{"torso_y": 70, "sh_r_x": 90, "sh_r_z": 80, "sh_l_x": 90, "sh_l_z": -60, "el_r_x": 0, "sword_x": 90, "crouch": -0.1},
		{"spin": -360, "torso_y": -20, "sh_r_x": 90, "sh_r_z": 80, "sword_x": 90},
	],
	&"rolamento": [
		{"crouch": -0.4, "torso_x": -45, "roll": -60, "sh_l_x": 60, "sh_r_x": 60, "el_r_x": 80, "thigh_l": 70, "knee_l": 100, "thigh_r": 70, "knee_r": 100},
		{"crouch": -0.45, "torso_x": -40, "roll": -300, "sh_l_x": 60, "sh_r_x": 60, "thigh_l": 80, "knee_l": 110, "thigh_r": 80, "knee_r": 110},
	],
	&"esquiva": [
		{"crouch": -0.25, "torso_x": -35, "sh_l_x": 30, "sh_r_x": 30},
		{"crouch": -0.3, "torso_x": -40, "sh_l_x": 45, "sh_r_x": 45, "el_r_x": 60},
	],
}
## Poses mantidas (não têm fase): peso 0..1 controlado pelo estado.
const HOLD := {
	# defesa cruzada: espada na horizontal à frente do peito, mão esquerda na lâmina
	&"defesa": {"sh_r_x": 68, "sh_r_z": -50, "el_r_x": 82, "sword_x": 92, "sword_z": 92, "torso_y": 12, "torso_x": -6, "crouch": -0.1,
		"thigh_l": 14, "knee_l": 22, "knee_r": 18},
	&"curar": {"crouch": -0.3, "torso_x": -22, "sh_l_x": 60, "el_l_x": 100, "sh_r_x": 15, "el_r_x": 30},
	&"golpeado": {"torso_x": 30, "torso_y": 18, "crouch": -0.08, "sh_l_x": -20, "sh_r_x": -15, "el_r_x": 35, "thigh_l": -10, "knee_r": 20},
	&"atordoado": {"torso_x": 28, "crouch": -0.18, "sh_l_x": 5, "sh_r_x": 5, "el_r_x": 20, "sword_x": 20},
	&"abaixado": {"torso_x": -55, "crouch": -0.42, "sh_l_x": 70, "el_l_x": 20, "sh_r_x": 30},
	# sentado no chão, encostado (tela de título): pernas à frente, braços no colo
	&"sentado": {"crouch": -0.62, "torso_x": -14, "thigh_l": 82, "knee_l": 18, "thigh_r": 74, "knee_r": 40,
		"sh_l_x": 28, "el_l_x": 50, "sh_r_x": 22, "el_r_x": 46, "sword_x": 0},
	# sentado de pernas cruzadas, de costas para a câmera, olhando o horizonte
	&"sentado_cruzado": {"crouch": -0.66, "torso_x": 6, "thigh_l": 85, "knee_l": 120, "thigh_r": 85, "knee_r": 120,
		"sh_l_x": 30, "el_l_x": 40, "sh_r_x": 30, "el_r_x": 40},
	&"caido": {"torso_x": -80, "crouch": -0.72, "sh_l_x": 25, "sh_r_x": 20, "thigh_l": 70, "knee_l": 110, "thigh_r": 70, "knee_r": 110},
	&"morto": {"sword_x": 10},
}

static func _ease(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)

## Saída rápida com um leve passar do ponto (o golpe "chega" com força).
static func _ease_out_back(t: float) -> float:
	var c := 1.4
	var u := t - 1.0
	return 1.0 + (c + 1.0) * u * u * u + c * u * u

## Valores dos canais na fase (0..3) de um golpe.
static func sample(pose: StringName, phase: float) -> Dictionary:
	var p: Array = POSES.get(pose, POSES[&"corte"])
	var wind: Dictionary = p[0]
	var hit: Dictionary = p[1]
	var out := {}
	var keys := {}
	for k in wind:
		keys[k] = true
	for k in hit:
		keys[k] = true
	for k in keys:
		var a := float(wind.get(k, 0.0))
		var spinlike: bool = k == "spin" or k == "roll"
		var b := float(hit.get(k, a if not spinlike else 0.0))
		var v := 0.0
		if phase < 1.0:
			v = a * _ease(phase)
		elif phase < 2.0:
			if k == "roll":
				v = lerpf(a, b, phase - 1.0)
			elif k == "spin":
				v = b * (phase - 1.0)
			else:
				v = lerpf(a, b, _ease_out_back(phase - 1.0))
		elif phase < 2.3:
			v = b if not spinlike else (b if k == "roll" else 0.0)  # segura o impacto um instante
		else:
			if k == "roll":
				v = lerpf(b, -360.0, _ease(clampf((phase - 2.3) / 0.7, 0.0, 1.0)))
			else:
				v = lerpf(b, 0.0, _ease(clampf((phase - 2.3) / 0.7, 0.0, 1.0))) if not spinlike else 0.0
		out[k] = v
	return out
