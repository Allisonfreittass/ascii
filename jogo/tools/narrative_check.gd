## Garantias do cálculo dos finais (tecnico/estado-narrativo.md §6), com
## partidas sintéticas montadas a partir dos pontos de virada (§5).
## Uso: godot --headless --path jogo -- --narrative-test
## (roda dentro do jogo: o NarrativeState depende dos autoloads)
extends RefCounted

const NS := preload("res://core/narrative_state.gd")
var ok := 0
var fail := 0

func check(name: String, cond: bool, extra := "") -> void:
	if cond:
		ok += 1
	else:
		fail += 1
	print("FINAIS %s  %s  %s" % ["OK   " if cond else "FALHA", name, extra])

func ch(id: String, cap: String, pesos: Dictionary) -> Dictionary:
	return {"id": id, "cap": cap, "pesos": pesos}

const PROMESSAS := {"esperar": {"imposicao": 1}, "viver": {"fuga": 1}, "escolher": {"presenca": 1}}

## Partida "presente": uma escolha leve de presença por capítulo e os pontos
## de virada no lado da presença.
func base_presente(promessa: String) -> Array:
	var log := [ch("prologo.promessa", "prologo", PROMESSAS[promessa])]
	for cap in ["cap1", "cap2", "cap3", "cap4", "cap5", "cap6", "cap7", "cap8"]:
		log.append(ch(cap + ".cotidiano", cap, {"presenca": 1}))
	log.append(ch("cap3.neris", "cap3", {"presenca": 3}))
	log.append(ch("cap4.seris", "cap4", {"presenca": 3}))
	log.append(ch("cap8.ultima", "cap8", {"presenca": 2}))
	return log

func base_dura(promessa: String) -> Array:
	var log := [ch("prologo.promessa", "prologo", PROMESSAS[promessa])]
	for cap in ["cap1", "cap2", "cap3", "cap4", "cap5", "cap6", "cap7", "cap8"]:
		log.append(ch(cap + ".cotidiano", cap, {"imposicao": 1} if cap.ends_with("1") or cap.ends_with("3") or cap.ends_with("5") or cap.ends_with("7") else {"fuga": 1}))
	log.append(ch("cap3.neris", "cap3", {"imposicao": 3}))
	log.append(ch("cap6.porto", "cap6", {"fuga": 3}))
	log.append(ch("cap6.insistir", "cap6", {"imposicao": 3}))
	log.append(ch("cap8.ultima", "cap8", {"imposicao": 2}))
	return log

func run(ns: Node) -> int:
	var fl_bom := {"cap3.neris_respeitou": true, "cap6.insistiu_relacionamento": false}
	var fl_neutro := {"cap3.neris_respeitou": false, "jogo": 1}
	for p in PROMESSAS:
		# cada final é alcançável a partir de qualquer promessa do prólogo
		var f4: String = ns.compute_ending(base_presente(p), fl_bom, "sozinha")
		var f2: String = ns.compute_ending(base_presente(p), fl_bom, "com_alguem")
		var f1: String = ns.compute_ending(base_presente(p), fl_neutro, "sozinha")
		var f3: String = ns.compute_ending(base_dura(p), fl_neutro, "sozinha")
		check("promessa '%s' alcança o Final IV" % p, f4.begins_with("IV"), f4)
		check("promessa '%s' alcança o Final II" % p, f2.begins_with("II "), f2)
		check("promessa '%s' alcança o Final I" % p, f1.begins_with("I "), f1)
		check("promessa '%s' alcança o Final III" % p, f3.begins_with("III"), f3)
	# nenhuma escolha isolada leva ao Final III: numa partida presente, trocar
	# qualquer uma escolha pelo seu oposto mais duro (peso 3) não basta
	var base := base_presente("escolher")
	var flips := 0
	for i in base.size():
		for dura in [{"imposicao": 3}, {"fuga": 3}]:
			var log := base.duplicate(true)
			log[i] = ch(log[i].id, log[i].cap, dura)
			if ns.compute_ending(log, fl_bom, "sozinha").begins_with("III"):
				flips += 1
	check("nenhuma escolha isolada leva ao Final III", flips == 0, "%d trocas levaram" % flips)
	# Final IV nunca com mara_vida == com_alguem (varre partidas aleatórias)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var iv_com := 0
	for n in 400:
		var log := []
		for cap in ns.CAPITULOS:
			for k in rng.randi_range(0, 3):
				var t: String = ns.TENDENCIAS[rng.randi() % 3]
				log.append(ch("%s.%d" % [cap, k], cap, {t: rng.randi_range(1, 3)}))
		if log.is_empty():
			continue
		if ns.compute_ending(log, fl_bom, "com_alguem").begins_with("IV"):
			iv_com += 1
	check("Final IV nunca com Mara 'com alguém'", iv_com == 0, "%d de 400" % iv_com)
	# tendência é calculada do log (mudar um peso muda o resultado sem tocar no save)
	var tb: Dictionary = ns.tendencies_by_chapter([ch("a", "cap1", {"presenca": 2}), ch("b", "cap1", {"fuga": 1}), ch("c", "cap2", {"presenca": 1})])
	check("tendências por capítulo somam o log", tb.cap1.presenca == 2 and tb.cap1.fuga == 1 and tb.cap2.presenca == 1)
	check("dominante exige 20% de vantagem", NS.dominant({"imposicao": 10.0, "fuga": 9.0, "presenca": 0.0}) == "misto" \
		and NS.dominant({"imposicao": 12.0, "fuga": 9.0, "presenca": 0.0}) == "imposicao")
	# ---- partidas com as escolhas escritas de verdade (pesos iguais aos do Ink)
	# Aren presente: medo no portão, segura a mão, conta de Oren a Elian, dá o
	# ombro, respeita Neris, protege os moradores, promete as cartas, desenha o círculo.
	var presente := [ch("prologo.medo", "prologo", {"presenca": 1}), ch("prologo.mao", "prologo", {"presenca": 1}),
		ch("cap2.confessou", "cap2", {"presenca": 2}), ch("cap2.ombro", "cap2", {"presenca": 1}),
		ch("cap3.neris", "cap3", {"presenca": 3}), ch("cap4.seris", "cap4", {"presenca": 3}),
		ch("cap6.ouvir", "cap6", {"presenca": 1}), ch("cap8.cartas", "cap8", {"presenca": 3}), ch("cap8.circulo", "cap8", {"presenca": 1})]
	var f_bom: String = ns.compute_ending(presente, fl_bom, "sozinha")
	check("caminho presente leva ao final bom (IV)", f_bom.begins_with("IV"), f_bom)
	# começou mal (prometeu as neves, foi sem pegar nada, "fiz o que precisava")
	# e mudou depois: ainda chega ao final bom
	var mudou := [ch("prologo.neves", "prologo", {"imposicao": 1}), ch("prologo.nada", "prologo", {"fuga": 1}),
		ch("cap2.precisava", "cap2", {"imposicao": 1}), ch("cap3.neris", "cap3", {"presenca": 3}),
		ch("cap4.seris", "cap4", {"presenca": 3}), ch("cap6.ouvir", "cap6", {"presenca": 1}),
		ch("cap8.cartas", "cap8", {"presenca": 3}), ch("cap8.circulo", "cap8", {"presenca": 1})]
	var f_mudou: String = ns.compute_ending(mudou, fl_bom, "sozinha")
	check("quem começa mal e muda ainda chega ao final bom", f_mudou.begins_with("IV"), f_mudou)
	# presente o jogo todo, mas no fim decide ficar e cobrar: não cai no III sozinho
	var tropeco := presente.duplicate(true)
	tropeco[7] = ch("cap8.ficar", "cap8", {"imposicao": 3})
	var f_trop: String = ns.compute_ending(tropeco, fl_bom, "sozinha")
	check("uma última decisão ruim não leva ao Final III", not f_trop.begins_with("III"), f_trop)
	print("FINAIS resultado: %d ok, %d falhas" % [ok, fail])
	return fail
