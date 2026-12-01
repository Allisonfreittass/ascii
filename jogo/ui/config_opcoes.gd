## As opções de configuração (Profile.config), usadas pela tela de título e
## pelo menu de pausa. A última linha é sempre "Voltar".
extends RefCounted

const TEXTO_VEL := [[0.6, "lenta"], [1.0, "normal"], [1.7, "rápida"], [99.0, "instantânea"]]
const VOLTAR := 7

static func items() -> Array:
	var c := Profile.config
	var vel := "normal"
	for t in TEXTO_VEL:
		if is_equal_approx(float(t[0]), float(c.texto)):
			vel = t[1]
	return [["Tela cheia", "sim" if c.tela_cheia else "não"], ["VSync", "ligado" if c.vsync else "desligado"],
		["Velocidade do texto", vel], ["Volume", "%d%%" % roundi(float(c.get("volume", 0.8)) * 100)],
		["Música", "%d%%" % roundi(float(c.get("musica", 0.7)) * 100)],
		["Intensidade do ASCII", "%d%%" % roundi(float(c.get("ascii", 0.3)) * 100)],
		["Caracteres", ["grandes", "médios", "pequenos"][clampi(int(c.get("celula", 1)), 0, 2)]], ["Voltar", ""]]

## Muda a opção `sel` na direção `dir` (-1, +1; 0 = avançar), aplica e salva.
## Devolve false se a linha é "Voltar" (quem chamou fecha a tela).
static func change(sel: int, dir: int) -> bool:
	var c := Profile.config
	var d := dir if dir != 0 else 1
	match sel:
		0:
			c.tela_cheia = not c.tela_cheia
		1:
			c.vsync = not c.vsync
		2:
			var idx := 1
			for i in TEXTO_VEL.size():
				if is_equal_approx(float(TEXTO_VEL[i][0]), float(c.texto)):
					idx = i
			c.texto = TEXTO_VEL[posmod(idx + dir, TEXTO_VEL.size())][0]
		3:
			c.volume = clampf(snappedf(float(c.get("volume", 0.8)) + 0.1 * d, 0.1), 0.0, 1.0)
		4:
			c.musica = clampf(snappedf(float(c.get("musica", 0.7)) + 0.1 * d, 0.1), 0.0, 1.0)
		5:
			c.ascii = clampf(snappedf(float(c.get("ascii", 0.3)) + 0.1 * d, 0.1), 0.0, 1.0)
		6:
			c.celula = posmod(int(c.get("celula", 1)) + d, 3)
		VOLTAR:
			return false
	Profile.apply_config()
	Profile.save()
	return true
