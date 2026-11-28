## Testa o interpretador de Ink com o prólogo: percorre as três escolhas da
## despedida e confere variáveis, tags e eventos.
## Uso: godot --headless --path jogo --script res://tools/ink_check.gd
extends SceneTree

var ok := 0
var fail := 0

class Host:
	func tendencia_dominante() -> String:
		return "misto"

func check(name: String, cond: bool, extra := "") -> void:
	if cond:
		ok += 1
	else:
		fail += 1
	print("INK %s  %s  %s" % ["OK   " if cond else "FALHA", name, extra])

func run(s: InkStory, picks: Array) -> Dictionary:
	var lines := []
	var tags := []
	var chosen := []
	var k := 0
	for guard in 200:
		var r := s.next()
		if r.type == "line":
			lines.append(r.text)
			tags.append_array(r.tags)
		elif r.type == "choices":
			var i: int = picks[k] if k < picks.size() else 0
			k += 1
			var c := s.choose(i)
			chosen.append(c)
			tags.append_array(c.tags)
		else:
			break
	return {"lines": lines, "tags": tags, "chosen": chosen}

func _init() -> void:
	for pick in [0, 1, 2, 3]:
		var s := InkStory.new()
		s.host = Host.new()
		s.load_files(["res://narrative/ink/prologo.ink"])
		check("sem erros de leitura", s.errors().is_empty(), str(s.errors()))
		s.start("cena2_despedida")
		var r := run(s, [pick, pick % 3])
		var want: String = ["neves", "nao_espere", "medo", "silencio"][pick]
		var tend: String = ["tend:imposicao=1", "tend:fuga=1", "tend:presenca=1", "tend:fuga=1"][pick]
		check("escolha %d grava prologo_promessa=%s" % [pick, want], s.get_variable("prologo_promessa") == want, str(s.get_variable("prologo_promessa")))
		check("escolha %d traz a tag %s" % [pick, tend], r.chosen.size() == 2 and (r.chosen[0].tags as Array).has(tend), str(r.chosen.size()))
		check("gesto %d gravado" % pick, s.get_variable("prologo_gesto") == ["mao", "bussola", "nada"][pick % 3])
		check("escolha %d termina na partida" % pick, r.tags.has("cena:partida"), str(r.tags))
		check("escolha %d tem a cena inteira" % pick, r.lines.size() >= 12, "%d linhas" % r.lines.size())
		s.start("cap1_lembranca")
		var eco := run(s, [])
		check("eco da promessa %d no capítulo 1" % pick, eco.lines.size() >= 1, str(eco.lines))
	var s2 := InkStory.new()
	s2.load_files(["res://narrative/ink/prologo.ink"])
	s2.start("cena1_mara")
	var r2 := run(s2, [0])
	check("cena 1 dá o Mapa de Lúmen", r2.tags.has("item:mapa_lumen"))
	check("cena 1 marca prologo_mapa", s2.get_variable("prologo_mapa") == true)
	check("falas com locutor", r2.tags.has("fala:MARA") and r2.tags.has("fala:AREN"))
	s2.start("cena1_mara")
	var r3 := run(s2, [])
	check("conversa de novo vai para 'depois'", r3.lines.size() == 2 and r3.lines[0].begins_with("O sol"), str(r3.lines))
	check("círculo do mapa lembrado", s2.get_variable("prologo_circulo") == true)
	s2.start("cena1_arvore")
	run(s2, [])
	s2.start("cena1_arvore")
	var r4 := run(s2, [])
	check("contagem de visitas em condição", r4.lines.size() == 2, str(r4.lines))
	# interpolação e estado
	var s3 := InkStory.new()
	s3.load_source("VAR n = 2\nVAR nome = \"Aren\"\n== t ==\nOlá, {nome}. {n > 1: muitos|um}.\n~ n += 3\n-> END")
	s3.start("t")
	var r5 := run(s3, [])
	check("interpolação e condicional inline", r5.lines == ["Olá, Aren. muitos."], str(r5.lines))
	check("atribuição +=", s3.get_variable("n") == 5)
	var st := s3.state_to_dict()
	var s4 := InkStory.new()
	s4.load_source("VAR n = 0\n== t ==\n-> END")
	s4.state_from_dict(st)
	check("estado sobrevive ao save", s4.get_variable("n") == 5)
	print("INK resultado: %d ok, %d falhas" % [ok, fail])
	quit(0 if fail == 0 else 1)
