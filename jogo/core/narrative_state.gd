## Estado narrativo (autoload "NarrativeState"), tecnico/estado-narrativo.md.
## Três camadas:
## - flags: fatos ("cap1.garran_fim" = "morreu");
## - log de escolhas: cada escolha com capítulo, pesos de tendência e momento;
## - tendências: SEMPRE calculadas a partir do log (nunca somadas à mão), para
##   o balanceamento poder mudar pesos sem invalidar saves.
## Também guarda mara_vida (sorteada no novo jogo, nunca muda) e os registros
## mostrados no inventário.
extends Node

const ItemDB := preload("res://core/item_db.gd")
const TENDENCIAS := ["imposicao", "fuga", "presenca"]
const CAPITULOS := ["prologo", "cap1", "cap2", "cap3", "cap4", "cap5", "cap6", "cap7", "cap8"]
## Média móvel dos últimos três capítulos (do mais recente ao mais antigo).
const PESOS_MEDIA := [0.5, 0.3, 0.2]

var flags := {}
var choices: Array[Dictionary] = []     # log de escolhas
var capitulo := "cap1"
var mara_vida := ""
## Registros (aba do inventário): o que aconteceu, em ordem.
var registros: Array[Dictionary] = []
var derrotados := 0

func _ready() -> void:
	Events.place_discovered.connect(func(_id, title): if title != "": _log("lugar", "Chegou a %s." % title))
	Events.actor_died.connect(_on_died)
	Events.boss_resolved.connect(_on_boss)
	Inventory.item_added.connect(func(id, n): _log("item", "Encontrou: %s." % ItemDB.get_item(id).get("nome", id)))
	if mara_vida == "":
		mara_vida = "sozinha" if randf() < 0.5 else "com_alguem"

## Novo jogo: limpa tudo e sorteia a vida de Mara (decisão: sorteada por partida).
func new_game() -> void:
	flags.clear()
	choices.clear()
	registros.clear()
	derrotados = 0
	capitulo = "prologo"
	mara_vida = "sozinha" if randf() < 0.5 else "com_alguem"
	flags["jogo.mara_vida"] = mara_vida
	Cartography.reset()
	Atributos.reset()

# ---------------------------------------------------------------- flags
func set_flag(key: String, value: Variant) -> void:
	if flags.get(key) == value:
		return
	flags[key] = value
	Events.flag_changed.emit(key, value)

func get_flag(key: String, default: Variant = null) -> Variant:
	return flags.get(key, default)

# ---------------------------------------------------------------- escolhas
## Registra uma escolha com pesos ({"presenca": 1}). Vem do InkBridge (tags
## "tend:") ou do código (ex.: atacar um NPC neutro = imposicao 2).
func record_choice(id: String, pesos: Dictionary, texto := "") -> void:
	var p := {}
	for k in pesos:
		if TENDENCIAS.has(k):
			p[k] = int(pesos[k])
	choices.append({"id": id, "cap": capitulo, "pesos": p, "texto": texto, "t": Time.get_unix_time_from_system()})
	Events.choice_made.emit(id, p)
	if texto != "":
		_log("escolha", "Disse: “%s”" % texto)

## Soma dos pesos por capítulo: {"cap1": {"imposicao": 2, ...}}.
func tendencies_by_chapter(log_override: Array = []) -> Dictionary:
	var src: Array = log_override if not log_override.is_empty() else choices
	var out := {}
	for c in src:
		var cap: String = c.cap
		if not out.has(cap):
			out[cap] = {"imposicao": 0, "fuga": 0, "presenca": 0}
		for k in c.pesos:
			out[cap][k] += int(c.pesos[k])
	return out

## Média móvel ponderada dos últimos 3 capítulos com escolhas, até `ate`.
func current_pattern(ate := "", log_override: Array = []) -> Dictionary:
	var by := tendencies_by_chapter(log_override)
	var last := CAPITULOS.find(ate if ate != "" else capitulo)
	var caps := []
	for i in range(last, -1, -1):
		if by.has(CAPITULOS[i]):
			caps.append(CAPITULOS[i])
		if caps.size() == 3:
			break
	var out := {"imposicao": 0.0, "fuga": 0.0, "presenca": 0.0}
	for i in caps.size():
		for k in out:
			out[k] += by[caps[i]][k] * PESOS_MEDIA[i]
	return out

## Soma de tudo (o padrão do jogo inteiro).
func total_pattern(log_override: Array = []) -> Dictionary:
	var by := tendencies_by_chapter(log_override)
	var out := {"imposicao": 0.0, "fuga": 0.0, "presenca": 0.0}
	for cap in by:
		for k in out:
			out[k] += by[cap][k]
	return out

## Tendência dominante: a maior, se superar a segunda em 20%; senão "misto".
static func dominant(p: Dictionary) -> String:
	var keys := p.keys()
	keys.sort_custom(func(a, b): return p[a] > p[b])
	var first: float = p[keys[0]]
	var second: float = p[keys[1]]
	if first <= 0.0:
		return "misto"
	if first >= second * 1.2 and first > second:
		return keys[0]
	return "misto"

func tendencia_dominante() -> String:
	return dominant(current_pattern())

## Padrão dominante só dos capítulos 6 a 8.
func late_pattern(log_override: Array = []) -> Dictionary:
	var src: Array = log_override if not log_override.is_empty() else choices
	var late := src.filter(func(c): return CAPITULOS.find(c.cap) >= 6)
	if late.is_empty():
		return {"imposicao": 0.0, "fuga": 0.0, "presenca": 0.0}
	return total_pattern(late)

## Final que seria calculado agora (estado-narrativo.md §6).
func compute_ending(log_override: Array = [], flags_override: Dictionary = {}, mara_override := "") -> String:
	var fl: Dictionary = flags_override if not flags_override.is_empty() else flags
	var mv: String = mara_override if mara_override != "" else mara_vida
	var padrao := dominant(late_pattern(log_override))
	var geral := dominant(total_pattern(log_override))
	var duro := ["imposicao", "fuga"]
	if duro.has(padrao) and duro.has(geral):
		return "III — O homem que não mudou"
	if mv == "com_alguem":
		return "II — Ela seguiu em frente"
	if padrao == "presenca" and (geral == "presenca" or geral == "misto") \
			and fl.get("cap3.neris_respeitou", false) and not fl.get("cap6.insistiu_relacionamento", false):
		return "IV — Uma tentativa"
	return "I — Uma pessoa desconhecida"

## Fim de jogo: calcula o final, grava no perfil (o título muda depois do
## final feliz) e devolve o final. Chamado pela cena final (capítulo 8).
func finish_game() -> String:
	var f := compute_ending()
	set_flag("jogo.final", f)
	Profile.reach_ending(f)
	return f

# ---------------------------------------------------------------- registros
func _on_died(actor: Node) -> void:
	if actor.is_in_group("jogador"):
		_log("morte", "Aren caiu e voltou ao fogo.")
	elif actor.name != "Garran":
		derrotados += 1
		_log("combate", "Derrubou um desertor (%d)." % derrotados)

func _on_boss(id: String, outcome: String) -> void:
	if id == "garran":
		_log("chefe", "Garran: %s." % ("morreu pela espada" if outcome == "morreu" else ("sucumbiu aos ferimentos" if outcome == "sucumbiu" else outcome)))

func _log(tipo: String, texto: String) -> void:
	var sky := get_tree().get_first_node_in_group("tempo")
	var quando: String = ("dia %d, %s" % [sky.day, sky.clock_text()]) if sky else ""
	registros.append({"tipo": tipo, "texto": texto, "quando": quando})

# ---------------------------------------------------------------- save
func to_dict() -> Dictionary:
	return {"flags": flags.duplicate(true), "choices": choices.duplicate(true), "capitulo": capitulo,
		"mara_vida": mara_vida, "registros": registros.duplicate(true), "derrotados": derrotados}

func from_dict(d: Dictionary) -> void:
	flags = d.get("flags", {}).duplicate(true)
	choices.assign(d.get("choices", []))
	for c in choices:  # o JSON devolve números como float
		for k in c.pesos:
			c.pesos[k] = int(c.pesos[k])
	capitulo = d.get("capitulo", "cap1")
	mara_vida = d.get("mara_vida", mara_vida)
	registros.assign(d.get("registros", []))
	derrotados = int(d.get("derrotados", 0))
