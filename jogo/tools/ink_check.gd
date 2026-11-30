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
	# ---- Cap. 2 (Elian) e Cap. 8 (última decisão): todos os ramos chegam ao fim
	var files := ["res://narrative/ink/prologo.ink", "res://narrative/ink/cap2.ink", "res://narrative/ink/cap8.ink"]
	var elian := ["precisava", "evitou", "confessou", "silencio"]
	for pick in 4:
		var s5 := InkStory.new()
		s5.load_files(files)
		check("cap2 sem erros de leitura", s5.errors().is_empty(), str(s5.errors()))
		s5.variables["cap1_oren_registro"] = "justificativa" if pick == 0 else ""
		s5.start("cap2_elian")
		var r6 := run(s5, [pick, pick % 3])
		check("Elian %d grava %s" % [pick, elian[pick]], s5.get_variable("cap2_elian") == elian[pick], str(s5.get_variable("cap2_elian")))
		check("Elian %d termina a cena" % pick, r6.tags.has("cena:fim_elian"))
		check("Elian %d lembra a capela só com justificativa" % pick, (pick == 0) == r6.lines.has("Vi o que você escreveu na capela. A tinta ainda estava fresca."))
		s5.start("cap6_oren")
		var e6 := run(s5, [])
		check("eco de Elian %d no Cap. 6" % pick, e6.lines.size() >= 1 and not e6.lines.has(""), str(e6.lines))
	var decis := ["ficar", "cartas", "partir", "silencio"]
	var proms := ["neves", "nao_espere", "medo", "silencio"]
	for pick in 4:
		var s7 := InkStory.new()
		s7.load_files(files)
		s7.variables["prologo_promessa"] = proms[pick]
		s7.variables["prologo_circulo"] = pick % 2 == 0
		s7.start("cap8_ultima")
		var r8 := run(s7, [pick, 0])
		check("Cap. 8 %d grava %s" % [pick, decis[pick]], s7.get_variable("cap8_decisao") == decis[pick])
		check("Cap. 8 %d lembra a promessa '%s'" % [pick, proms[pick]], r8.lines.any(func(l): return l.begins_with("Da última vez")))
		check("Cap. 8 %d só uma lembrança" % pick, r8.lines.filter(func(l): return l.begins_with("Da última vez")).size() == 1)
		check("Cap. 8 %d chega ao final" % pick, r8.tags.has("cena:final"))
		check("Cap. 8 %d círculo coerente com o prólogo" % pick, r8.lines.has("Você deixou um.") == (pick % 2 == 1))
	# ---- Cap. 2, a Estrada das Cinzas: aldeia, mapas queimados, abrigo, viajantes, mina
	var cfiles := ["res://narrative/ink/prologo.ink", "res://narrative/ink/cap1.ink", "res://narrative/ink/cap2.ink", "res://narrative/ink/cap4.ink",
		"res://narrative/ink/estrada_veyr.ink", "res://narrative/ink/cap2_estrada.ink"]
	var cz := InkStory.new()
	cz.load_files(cfiles)
	check("cap2 estrada sem erros de leitura", cz.errors().is_empty(), str(cz.errors()))
	cz.start("cap2_posto_mapas")
	check("posto: só os mapas não fecham a cena", run(cz, []).lines.size() >= 2 and cz.get_variable("cap2_mapas") == false)
	cz.start("cap2_posto_registro")
	run(cz, [])
	cz.start("cap2_posto_mesa")
	var rmesa := run(cz, [0])
	check("posto: as três coisas levam ao entendimento e gravam cap2_mapas", cz.get_variable("cap2_mapas") == true and rmesa.lines.any(func(l): return l.contains("PORTO")) and rmesa.lines.has("Alguém usou."))
	cz.variables["cap4_seris"] = "derrotou"
	cz.start("cap4_depois")
	check("eco no Cap. 4: Seris ouve dos mapas", run(cz, [0]).lines.any(func(l): return l.contains("mapas da ocupação")))
	for pick in 3:
		var al := InkStory.new()
		al.load_files(cfiles)
		al.start("cap2_aldeia_moradora")
		var ral := run(al, [pick])
		check("aldeia %d: o nome é de quem mora" % pick, al.get_variable("cap2_aldeia") == ["novo", "dois", "nenhum"][pick] and ral.lines.has("Agora pertence a quem mora."))
	var ab := InkStory.new()
	ab.load_files(cfiles)
	ab.start("cap2_abrigo")
	var rab := run(ab, [])
	check("abrigo: a cena do roteiro e o fim sem conclusão", ab.get_variable("cap2_abrigo") == true and rab.lines.has("Então talvez esteja indo para o lugar errado."))
	ab.start("cap2_abrigo")
	check("abrigo: depois, uma linha", run(ab, []).lines.size() == 1)
	for case in [["", "Ainda não. Tem um homem nela."], ["morreu", "Abriu."]]:
		var vj := InkStory.new()
		vj.load_files(cfiles)
		vj.variables["cap1_garran_fim"] = case[0]
		vj.start("cap2_viajantes")
		var rvj := run(vj, [1])
		check("viajantes: a ponte (%s) e o aviso" % case[1], rvj.lines.has(case[1]) and vj.get_variable("cap2_viajantes") == "aviso")
	var mn := InkStory.new()
	mn.load_files(cfiles)
	mn.start("cap2_mina")
	check("mina: a caixa dá pão e um ponto", run(mn, []).tags.has("ponto:cinzas_mina"))
	# ---- Porto Velho com gente
	var pfiles := ["res://narrative/ink/prologo.ink", "res://narrative/ink/cap4.ink", "res://narrative/ink/cap4_porto.ink"]
	var pk := InkStory.new()
	pk.load_files(pfiles)
	check("porto com gente sem erros de leitura", pk.errors().is_empty(), str(pk.errors()))
	for case in [["", "Ela não morde. Corta."], ["derrotou", "Dormiu"]]:
		var px := InkStory.new()
		px.load_files(pfiles)
		px.variables["cap4_seris"] = case[0]
		px.start("cap4_peixeira")
		check("peixeira: antes e depois de Seris (%s)" % case[0], run(px, []).lines.any(func(l): return l.contains(case[1])))
	for pick in 3:
		var ck := InkStory.new()
		ck.load_files(pfiles)
		ck.start("cap4_criancas")
		run(ck, [pick])
		check("crianças %d grava" % pick, ck.get_variable("cap4_criancas") == ["caiu", "corrigiu", "passou"][pick])
		ck.start("cap4_criancas")
		check("crianças %d: a volta é uma linha" % pick, run(ck, []).lines.size() == 1)
	pk.start("cap4_operarios")
	check("operários: ninguém morreu aqui", run(pk, []).lines.has("Ninguém morreu aqui. A gente perguntou."))
	pk.start("cap4_barco")
	check("barco: o bilhete e um ponto", run(pk, []).tags.has("ponto:porto_barco"))
	# ---- Estrada de Veyr (o caminho até a ponte)
	var vfiles := ["res://narrative/ink/prologo.ink", "res://narrative/ink/cap1.ink", "res://narrative/ink/estrada_veyr.ink"]
	var vk := InkStory.new()
	vk.load_files(vfiles)
	check("estrada de Veyr sem erros de leitura", vk.errors().is_empty(), str(vk.errors()))
	for kn in ["veyr_marco", "veyr_carroca", "veyr_cavalo", "veyr_abrigo", "veyr_mapas", "veyr_ruina", "veyr_defesa", "veyr_calo", "veyr_brenna"]:
		vk.start(kn)
		var rk := run(vk, [])
		check("veyr: %s chega ao fim" % kn, rk.lines.size() >= 1)
	vk.start("veyr_carroca")
	check("veyr: a carroça, de novo, é curta", run(vk, []).lines.size() == 1)
	vk.start("veyr_calo")
	check("veyr: Calo lembra a dica do estandarte", run(vk, []).lines.any(func(l): return l.contains("estandarte")))
	var vm := InkStory.new()
	vm.load_files(vfiles)
	vm.start("veyr_mapas")
	check("veyr: os mapas dão um ponto de exploração", run(vm, []).tags.has("ponto:veyr_mapas"))
	for case in [[0, "seguiu"], [1, "tomou"]]:   # sem host, as opções com tem_item() somem
		var vo := InkStory.new()
		vo.load_files(vfiles)
		vo.start("veyr_odile")
		var ro := run(vo, [case[0]])
		check("veyr: Odile, %s" % case[1], vo.get_variable("veyr_acampamento") == case[1] and (case[1] != "tomou" or ro.tags.has("item:bandagens")))
		vo.variables["cap1_garran_fim"] = "morreu"
		vo.start("veyr_brenna")
		var rb := run(vo, [])
		check("veyr: Brenna na ponte lembra (%s)" % case[1], rb.lines.has("Você é o que levou as bandagens.") == (case[1] == "tomou"))
	# ---- Histórias secundárias (§30–34) e o epílogo secreto (§28)
	var sfiles := ["res://narrative/ink/prologo.ink", "res://narrative/ink/cap1.ink", "res://narrative/ink/cap2.ink", "res://narrative/ink/cap3.ink", "res://narrative/ink/secundarias.ink"]
	var dest := ["familia", "remetente", "tumulo", "guardou"]
	var fim_knot := {"familia": "sec_irmao", "remetente": "sec_mae", "tumulo": "sec_tumulo"}
	for pick in 4:
		var se := InkStory.new()
		se.load_files(sfiles)
		check("secundárias sem erros de leitura", se.errors().is_empty(), str(se.errors()))
		se.start("sec_mensageiro")
		var rse := run(se, [pick])
		check("entrega %s: grava, dá a carta e conta da caixa" % dest[pick], se.get_variable("sec_entrega") == dest[pick] and rse.tags.has("item:carta_ivar") and se.get_variable("sec_caixa") == true)
		if fim_knot.has(dest[pick]):
			se.start(fim_knot[dest[pick]])
			run(se, [])
		check("entrega %s: chega ao fim" % dest[pick], se.get_variable("sec_entrega_fim") == true)
	var sy := InkStory.new()
	sy.load_files(sfiles)
	sy.variables["cap3_ysra"] = true
	sy.start("cap3_ysra")
	check("Ysra sem caixa: a fala de sempre", run(sy, []).lines.size() == 1)
	sy.variables["sec_caixa"] = true
	sy.start("cap3_ysra")
	var rsy := run(sy, [1])
	check("Ysra: a caixa e a carta do ano 8", sy.get_variable("sec_carta") == true and rsy.tags.has("item:carta_aren"))
	var sp := InkStory.new()
	sp.load_files(sfiles)
	sp.start("sec_conselheira")
	run(sp, [])
	sp.start("sec_conselheira")
	check("ponte: sem ouvir ninguém, ela pede o arquivo e o cais", run(sp, []).lines.size() == 1 and sp.get_variable("sec_ponte") == "")
	sp.variables["cap3_ysra"] = true
	sp.start("cap3_ysra")
	run(sp, [])
	sp.variables["cap1_capela_lida"] = true
	sp.start("sec_velho")
	var rvelho := run(sp, [])
	check("ponte: o registro e o velho (eco da capela)", sp.get_variable("sec_ponte_registro") == true and sp.get_variable("sec_ponte_sobrevivente") == true and rvelho.lines.has("Se parar, todos morrem."))
	for pick in 4:
		var sp2 := InkStory.new()
		sp2.load_files(sfiles)
		for v in ["sec_ponte_pedido", "sec_ponte_registro", "sec_ponte_sobrevivente"]:
			sp2.variables[v] = true
		sp2.start("sec_conselheira")
		run(sp2, [pick])
		check("ponte: decisão %d" % pick, sp2.get_variable("sec_ponte") == ["tudo", "salvamento", "retirada", "nada"][pick])
		sp2.start("sec_conselheira")
		check("ponte: a placa depois (%d)" % pick, run(sp2, []).lines.size() == 1)
	for pick in 3:
		var sc := InkStory.new()
		sc.load_files(sfiles)
		sc.start("sec_cartografo")
		var rc := run(sc, [pick])
		check("cartógrafo %d: a frase do mapa" % pick, rc.lines.has("Para ajudar alguém a encontrar o que procura. Às vezes, isso já é suficiente.") and sc.get_variable("sec_cartografo") != "")
		var sj := InkStory.new()
		sj.load_files(sfiles)
		sj.start("sec_janelas")
		run(sj, [pick])
		check("janelas %d grava" % pick, sj.get_variable("sec_janelas") == ["consertou", "conversou", "disse"][pick])
	for pick in 3:
		var ss := InkStory.new()
		ss.load_files(sfiles)
		ss.variables["cap2_elian"] = "confessou"
		ss.start("cap2_elian")
		run(ss, [])
		check("soldado: Elian pede por Hask (%d)" % pick, ss.get_variable("sec_soldado_pedido") == true)
		ss.start("sec_hask")
		run(ss, [0])
		ss.start("cap2_elian")
		run(ss, [pick])
		check("soldado: Hask achado, Elian ouve (%d)" % pick, ss.get_variable("sec_soldado") == ["contou", "vivo", "mentiu"][pick])
	for case in [[true, 0, "entregou"], [false, 0, "farol"], [false, 2, "guardou"]]:
		var ep := InkStory.new()
		ep.load_files(sfiles)
		ep.variables["sec_mara_aceita"] = case[0]
		ep.variables["cap1_oren_registro"] = "nome"
		ep.start("epilogo_carta")
		var rep := run(ep, [case[1], 1])
		check("epílogo: carta %s e Oren reescrito" % case[2], ep.get_variable("epilogo_destino") == case[2] and ep.get_variable("epilogo_oren") == "reescreveu" and rep.lines.has("Só sei que estou cansado de continuar indo embora."))
	# ---- Os finais (§24–27) e a última cena (§29)
	var ffiles := files + ["res://narrative/ink/finais.ink"]
	var last_line := {"final_I": "Também.", "final_II": "Você sempre gostou de registrar caminhos.", "final_III": "Decidindo o que eu deveria sentir.",
		"final_IV": "Posso prometer que não vou usar essa promessa para decidir por você."}
	for kn in ["final_I", "final_II", "final_II_luz", "final_III", "final_III_aurora", "final_IV"]:
		var fs := InkStory.new()
		fs.load_files(ffiles)
		check("finais sem erros de leitura", fs.errors().is_empty(), str(fs.errors()))
		fs.variables["prologo_gesto"] = "bussola"
		fs.start(kn)
		var rr := run(fs, [])
		check("%s chega ao fim (cena:final_fim)" % kn, rr.tags.has("cena:final_fim") and rr.lines.size() >= 2)
		if last_line.has(kn):
			check("%s tem a fala do roteiro" % kn, rr.lines.has(last_line[kn]))
	var us := InkStory.new()
	us.load_files(ffiles)
	us.start("ultima_cena")
	var ru := run(us, [])
	check("última cena: o espaço em branco e os créditos", ru.lines.has("Deixa o espaço em branco.") and ru.tags.has("cena:creditos"))
	# ---- Cap. 3: guarda e Neris
	var files3 := files + ["res://narrative/ink/cap3.ink", "res://narrative/ink/cap6.ink"]
	var procura := ["mara", "casa", "nao_sei", "entender"]
	for pick in 4:
		var g := InkStory.new()
		g.load_files(files3)
		check("cap3/cap6 sem erros de leitura", g.errors().is_empty(), str(g.errors()))
		g.start("cap3_guarda")
		var rg := run(g, [pick])
		check("guarda %d grava %s" % [pick, procura[pick]], g.get_variable("cap3_procura") == procura[pick])
		check("guarda %d diz que Mara saiu" % pick, rg.lines.has("As pessoas não costumam ficar esperando para sempre."))
		g.start("cap3_neris")
		var rn := run(g, [])
		check("Neris lembra a guarda só em 'mara' e 'entender'", rn.lines.any(func(l): return l.begins_with("A guarda do portão")) == (pick == 0 or pick == 3))
	# Neris: cada caminho, inclusive perguntar e depois decidir
	var casos := [[[0], "pressionou", false], [[2], "medo", true], [[3], "aceitou", true], [[1, 2], "aceitou", true], [[1, 0], "pressionou", false]]
	for c in casos:
		var n := InkStory.new()
		n.load_files(files3)
		n.start("cap3_neris")
		var rr := run(n, c[0])
		check("Neris %s → %s, respeitou %s" % [str(c[0]), c[1], c[2]], n.get_variable("cap3_neris") == c[1] and n.get_variable("cap3_neris_respeitou") == c[2], "%s %s" % [n.get_variable("cap3_neris"), n.get_variable("cap3_neris_respeitou")])
		if (c[0] as Array).size() == 2:
			check("perguntar some da lista depois de usado", rr.chosen.size() == 2)
		n.start("cap6_neris")
		var en := run(n, [])
		check("eco de Neris (%s) no Cap. 6" % c[1], en.lines.size() >= 1)
	# ---- Cap. 3, Cenas 2–4: casa antiga, Ysra, Tovan
	var casa := ["entrar", "arvore", "foi"]
	for pick in 3:
		var h := InkStory.new()
		h.load_files(files3)
		h.start("cap3_casa")
		run(h, [pick])
		check("casa %d grava %s" % [pick, casa[pick]], h.get_variable("cap3_casa") == casa[pick])
		h.start("cap3_arvore")
		var ra := run(h, [0])
		check("árvore só mostra o círculo se não insistiu em entrar (%s)" % casa[pick], ra.lines.any(func(l): return l.contains("pequeno círculo")) == (pick == 1))
		h.start("cap3_casa")
		var rv := run(h, [])
		check("casa %d tem eco na volta" % pick, rv.lines.size() == 1)
	for pick in 2:
		var y := InkStory.new()
		y.load_files(files3)
		y.start("cap3_ysra")
		var ry := run(y, [pick])
		check("Ysra %d fala da oficina e marca a visita" % pick, y.get_variable("cap3_ysra") == true and ry.lines.any(func(l): return l.contains("oficina")))
	var porto := ["demolir", "preservar", "nada"]
	for pick in 3:
		var t := InkStory.new()
		t.load_files(files3)
		t.start("cap3_tovan")
		run(t, [pick])
		check("Tovan %d grava %s" % [pick, porto[pick]], t.get_variable("cap3_porto") == porto[pick])
		t.start("cap3_tovan")
		check("Tovan %d tem eco na volta" % pick, run(t, []).lines.size() == 1)
	# ---- Cap. 3, Cena 6: as cartas (segunda visita a Neris)
	var p1 := InkStory.new()
	p1.load_files(files3)
	p1.start("cap3_neris")
	run(p1, [0])
	p1.start("cap3_neris")
	var rp2 := run(p1, [])
	check("pressionou: segunda visita sem cartas", p1.get_variable("cap3_cartas") == "" and rp2.lines.any(func(l): return l.contains("trancada")))
	var gestos := ["devolveu", "guardou", "releu"]
	for pick in 3:
		var c3 := InkStory.new()
		c3.load_files(files3)
		c3.start("cap3_neris")
		run(c3, [3])
		c3.start("cap3_neris")
		var rc := run(c3, [pick])
		check("cartas %d: lê a última e grava %s" % [pick, gestos[pick]], c3.get_variable("cap3_cartas") == gestos[pick] and rc.lines.any(func(l): return l.contains("disposto a ficar")))
		check("cartas %d: Neris indica Salmar" % pick, c3.get_variable("cap3_salmar") == true and rc.lines.any(func(l): return l.contains("Salmar")))
		c3.start("cap3_neris")
		check("cartas %d: terceira visita é curta" % pick, run(c3, []).lines.size() == 1)
		c3.start("cap6_neris")
		var e6 := run(c3, [])
		check("cartas %d: eco no Cap. 6 coerente" % pick, e6.lines.any(func(l): return l.contains("levou uma")) == (pick == 1))
	# ---- Cap. 4: barricada, depois do confronto, memorial, Tovan
	var files4 := files3 + ["res://narrative/ink/cap4.ink"]
	var resp := ["ordens", "sei", "silencio"]
	for pick in 3:
		var b4 := InkStory.new()
		b4.load_files(files4)
		check("cap4 sem erros de leitura", b4.errors().is_empty(), str(b4.errors()))
		b4.start("cap4_barricada")
		var rb := run(b4, [pick])
		check("barricada %d grava %s" % [pick, resp[pick]], b4.get_variable("cap4_resposta") == resp[pick])
		check("barricada %d manda passar pelos armazéns" % pick, rb.lines.any(func(l): return l.contains("Pelos armazéns")))
		b4.start("cap4_tovan")
		check("Tovan antes do confronto não dá a rota", run(b4, []).lines.size() == 1 and b4.get_variable("cap4_edran") == false)
	for res in ["derrotou", "protegeu", "correntes", "recuou"]:
		var d4 := InkStory.new()
		d4.load_files(files4)
		d4.variables["cap4_seris"] = res
		d4.start("cap4_depois")
		var rd := run(d4, [2])
		check("depois (%s) tem cena" % res, rd.lines.size() >= 2)
		d4.start("cap4_tovan")
		var rt := run(d4, [])
		check("depois (%s): Tovan entrega Edran" % res, d4.get_variable("cap4_edran") == true and rt.lines.any(func(l): return l.contains("Edran")))
	var mem := ["registrou", "completou", "leu"]
	for pick in 3:
		var m4 := InkStory.new()
		m4.load_files(files4)
		m4.start("cap4_memorial")
		run(m4, [pick])
		check("memorial %d grava %s" % [pick, mem[pick]], m4.get_variable("cap4_memorial") == mem[pick])
		m4.start("cap4_memorial")
		check("memorial %d tem volta curta" % pick, run(m4, []).lines.size() == 1)
	# ---- Cap. 5: Edran, finalização (insígnia), mapas de Mara
	var files5 := files4 + ["res://narrative/ink/cap5.ink"]
	var ed := ["exercito", "admitiu", "acusou"]
	for pick in 3:
		var e5 := InkStory.new()
		e5.load_files(files5)
		check("cap5 sem erros de leitura", e5.errors().is_empty(), str(e5.errors()))
		e5.start("cap5_edran")
		var re := run(e5, [pick])
		check("Edran %d grava %s e começa a luta" % [pick, ed[pick]], e5.get_variable("cap5_edran") == ed[pick] and re.tags.has("cena:luta_edran"))
		e5.start("cap5_edran")
		check("Edran %d tem volta curta" % pick, run(e5, []).lines.size() == 1)
	var ins := ["guardou", "destruiu", "altar"]
	for pick in 3:
		var f5 := InkStory.new()
		f5.load_files(files5)
		f5.start("cap5_fim")
		var rf := run(f5, [pick])
		check("insígnia %d: %s" % [pick, ins[pick]], f5.get_variable("cap5_insignia") == ins[pick] and rf.lines.has("Porque ainda estou vivo."))
		check("insígnia %d: item só se guardou" % pick, rf.tags.has("item:insignia_edran") == (pick == 0))
	var m5 := InkStory.new()
	m5.load_files(files5)
	m5.start("cap5_mapas")
	var rmm := run(m5, [])
	check("mapas de Mara: Salmar, a cópia e a frase", m5.get_variable("cap5_mapas") == true and rmm.tags.has("item:copia_mapa_mara") and rmm.lines.has("Você continuou desenhando."))
	m5.start("cap5_mapas")
	check("mapas de Mara: volta curta", run(m5, []).lines.size() == 1)
	# ---- Cap. 6 (Salmar): farol, roteador da casa, carta com ecos, o que Aren fez, noite
	var files6 := files5 + ["res://narrative/ink/cap6.ink", "res://narrative/ink/cap6_salmar.ink", "res://narrative/ink/cap7.ink"]
	var far := ["guerra", "vencer", "escolhi", "verdade"]
	for pick in 4:
		var f6 := InkStory.new()
		f6.load_files(files6)
		check("cap6 sem erros de leitura", f6.errors().is_empty(), str(f6.errors()))
		f6.start("cap6_farol")
		var rf6 := run(f6, [pick])
		check("farol %d grava %s e começa com 'Você demorou.'" % [pick, far[pick]], f6.get_variable("cap6_farol") == far[pick] and rf6.lines[0].begins_with("No alto") and rf6.lines.has("Você demorou."))
	for prom in ["neves", "nao_espere", "medo", "silencio"]:
		var c6 := InkStory.new()
		c6.load_files(files6)
		c6.variables["prologo_promessa"] = prom
		c6.variables["prologo_gesto"] = "bussola"
		c6.start("cap6_mara")
		run(c6, [0])
		check("casa: primeiro a vida de Mara (%s)" % prom, c6.get_variable("cap6_vida") == true and c6.get_variable("cap6_carta") == false)
		c6.start("cap6_mara")
		var rc6 := run(c6, [])
		check("casa: depois a carta, com um eco da promessa (%s)" % prom, c6.get_variable("cap6_carta") == true and rc6.lines.filter(func(l): return l.contains("noite do portão") or l.contains("primeiras neves") or l.contains("não esperar") or l.contains("Você não respondeu")).size() == 1)
		check("casa: a bússola volta e ela não pega (%s)" % prom, rc6.lines.has("Ela já sabe o seu caminho. O meu, eu aprendi sem ela."))
	for case in [[[3, 5], true], [[0, 5], false]]:
		var a6 := InkStory.new()
		a6.load_files(files6)
		a6.variables["cap6_vida"] = true
		a6.variables["cap6_carta"] = true
		a6.variables["cap4_seris"] = "recuou"
		a6.start("cap6_mara")
		var ra6 := run(a6, case[0])
		check("o que Aren fez: contou Porto Velho = %s" % case[1], a6.get_variable("cap6_aren") == true and a6.get_variable("cap6_porto_velho") == case[1])
		check("o que Aren fez: Mara já sabe se ele calou (Seris passou)", ra6.lines.any(func(l): return l.contains("Seris passou")) == (not case[1]))
	var n6 := InkStory.new()
	n6.load_files(files6)
	n6.start("cap6_noite")
	check("noite antes da conversa: mesa vazia", run(n6, []).lines.size() == 1)
	n6.variables["cap6_aren"] = true
	n6.start("cap6_noite")
	var rn6 := run(n6, [0])
	check("noite: os dois mapas e o fim do capítulo", n6.get_variable("cap6_noite") == true and rn6.tags.has("cena:noite_mapas"))
	# ---- Cap. 7: introdução pelo roteador de Mara, a estrada, a figura, a insígnia
	for pick in 3:
		var i7 := InkStory.new()
		i7.load_files(files6)
		for v in ["cap6_vida", "cap6_carta", "cap6_aren", "cap6_noite"]:
			i7.variables[v] = true
		i7.variables["cap6_passado"] = "x"
		i7.start("cap6_mara")
		var ri7 := run(i7, [pick])
		check("cap7: depois da noite, Mara pergunta (opção %d)" % pick, i7.get_variable("cap7_inicio") == true and ri7.lines.has("O que vai fazer agora?") and ri7.lines.has("Caminhos são mais fáceis."))
		i7.start("cap6_mara")
		check("cap7: depois, Mara aponta a estrada", run(i7, []).lines.size() == 1)
	var p7 := InkStory.new()
	p7.load_files(files6)
	p7.start("cap7_placa")
	var rp7 := run(p7, [])
	check("cap7: a placa leva aos passos", p7.get_variable("cap7_placa") == true and rp7.tags.has("cena:passos"))
	p7.start("cap7_placa")
	check("cap7: a placa, de novo, é curta", run(p7, []).lines.size() == 1)
	for pick in 2:
		var t7 := InkStory.new()
		t7.load_files(files6)
		t7.start("cap7_arvore")
		run(t7, [pick])
		check("cap7: a árvore grava %d" % pick, t7.get_variable("cap7_arvore") == ["riscou", "deixou"][pick])
	p7.start("cap7_figura")
	var rf7 := run(p7, [])
	check("cap7: entrada da figura termina em 'Então termine.' e na luta", p7.get_variable("cap7_visto") == true and rf7.lines.has("Você sempre diz isso.") and rf7.tags.has("cena:luta_figura"))
	p7.start("cap7_figura")
	var rf7b := run(p7, [])
	check("cap7: depois de cair, a entrada é curta", rf7b.lines.size() == 2 and rf7b.tags.has("cena:luta_figura"))
	var ins_c7 := ["guardou", "deixou", "enterrou"]
	for pick in 3:
		var e7 := InkStory.new()
		e7.load_files(files6)
		e7.variables["cap7_parado"] = "esperou" if pick == 0 else "atacou"
		e7.start("cap7_fim")
		var re7 := run(e7, [pick])
		check("cap7: insígnia %s, volta ao farol" % ins_c7[pick], e7.get_variable("cap7_insignia") == ins_c7[pick] and e7.get_variable("cap7_fim") == true and re7.tags.has("cena:volta_farol") and re7.tags.has("item:insignia_aren") == (pick == 0))
		check("cap7: eco de ter esperado (%s)" % ins_c7[pick], re7.lines.has("Desta vez ela não levanta.") == (pick == 0))
	# ---- Cap. 6, Cena 5: as duas vidas de Mara e a insistência
	for vida in ["sozinha", "com_alguem"]:
		for first in 3:
			for second in 3:
				var m := InkStory.new()
				m.load_files(files3)
				m.variables["jogo_mara_vida"] = vida
				m.start("cap6_passado")
				var rm := run(m, [first, second])
				var tudo := " ".join(rm.lines)
				var coerente: bool = tudo.contains("Estou.") or tudo.contains("Eu ainda estou com ele") or tudo.contains("Ainda não pede") if vida == "com_alguem" else not (tudo.contains("Estou.") or tudo.contains("Eu ainda estou com ele") or tudo.contains("Ainda não pede"))
				if first != 1 or vida == "com_alguem":
					check("Mara %s, %d/%d: fala coerente com a vida dela" % [vida, first, second], coerente, tudo.substr(0, 80))
				check("Mara %s, %d/%d: insistir marca a flag só na opção 2" % [vida, first, second], m.get_variable("cap6_insistiu_relacionamento") == (second == 1))
				check("Mara %s, %d/%d: termina na frase dela" % [vida, first, second], rm.lines.back() == "Não vivi esses anos só para que você tivesse uma resposta quando voltasse.")
	print("INK resultado: %d ok, %d falhas" % [ok, fail])
	quit(0 if fail == 0 else 1)
