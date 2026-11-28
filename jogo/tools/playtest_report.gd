## Junta as sessões do teste da fatia (user://teste/*.json) e imprime, por
## pessoa e no total, os números que ajudam a responder producao/fatia-vertical.md §5.
## Uso: godot --headless --path jogo --script res://tools/playtest_report.gd [-- --dir=caminho]
extends SceneTree

func _init() -> void:
	var dir := "user://teste"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			dir = a.substr(6)
	var files := []
	var da := DirAccess.open(dir)
	if da:
		for f in da.get_files():
			if f.begins_with("sessao_") and f.ends_with(".json"):
				files.append(dir + "/" + f)
	files.sort()
	print("TESTE  %d sessões em %s" % [files.size(), ProjectSettings.globalize_path(dir)])
	var sessions := []
	for p in files:
		var d = JSON.parse_string(FileAccess.get_file_as_string(p))
		if d is Dictionary and float(d.get("duracao_s", 0.0)) >= 60.0:
			sessions.append([p.get_file(), d])
	if sessions.is_empty():
		print("TESTE  nenhuma sessão com mais de 1 minuto.")
		quit(0)
		return
	print("")
	print("%-28s %6s %6s %8s %10s %9s %8s %-14s %6s" % ["sessão", "min", "mapa", "mapa_s", "janelas", "punidas", "luz_s", "capela", "mortes"])
	var tot := {"min": 0.0, "mapa_abriu": 0, "puniu": 0, "luz10": 0, "capela": {}, "30min": 0}
	for s in sessions:
		var d: Dictionary = s[1]
		var g: Dictionary = d.garran
		var mins := float(d.duracao_s) / 60.0
		print("%-28s %6.1f %6d %8.0f %10d %9d %8.0f %-14s %6d" % [s[0], mins, d.mapa.aberturas, d.mapa.segundos,
			g.janelas, g.janelas_punidas, d.luz.segundos_na_tela, d.capela.registro if d.capela.registro != "" else "—", d.mortes])
		tot.min += mins
		if int(d.mapa.aberturas) > 0:
			tot.mapa_abriu += 1
		if int(g.janelas_punidas) > 0:
			tot.puniu += 1
		if float(d.luz.segundos_na_tela) >= 10.0:
			tot.luz10 += 1
		var reg: String = d.capela.registro if d.capela.registro != "" else "não chegou"
		tot.capela[reg] = tot.capela.get(reg, 0) + 1
		if mins >= 30.0:
			tot["30min"] += 1
	var n := sessions.size()
	print("")
	print("§5.1 mapa antigo × atual   %d de %d abriram o mapa (entrevista: entenderam a diferença e o porquê?)" % [tot.mapa_abriu, n])
	print("§5.2 janela de Garran      %d de %d puniram ao menos uma janela sem ajuda" % [tot.puniu, n])
	print("§5.3 luz na torre          %d de %d tiveram a luz na tela por 10 s ou mais (entrevista: comentaram? notaram o reflexo?)" % [tot.luz10, n])
	print("§5.4 capela                %s (entrevista: sabem dizer o que escreveram e por quê?)" % str(tot.capela))
	print("§5.5 cansaço               %d de %d jogaram 30 min ou mais; média %.0f min (entrevista: a imagem cansou?)" % [tot["30min"], n, tot.min / n])
	quit(0)
