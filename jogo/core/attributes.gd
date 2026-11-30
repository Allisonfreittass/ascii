## Atributos de Aren (autoload "Atributos"; pedido do usuário + relatório de
## pesquisa em producao/pesquisa-mundo-vivo.md §4). Quatro atributos com
## pontos ganhos no caminho e aplicados num lugar seguro (a fogueira):
##   força       +2,5% de dano por ponto (até 10; depois +1%)
##   destreza    golpes 1,5% mais rápidos por ponto (até 10; depois +0,5%)
##   velocidade  +1,5% de movimento e +1% de distância da esquiva (até 10; depois metade)
##   fôlego      +4% de estamina e +1% de recuperação por ponto (até 10; depois metade)
## Uns 24 pontos no jogo inteiro, de três fontes que não dependem só de matar:
##   história    +3 por chefe resolvido (lutando ou não): Garran, Seris, Edran, a figura;
##   tarefas     +1 por história secundária concluída e por ajudar quem pede
##               (flags em TASK_FLAGS; o Ink também pode dar com # ponto:id);
##   exploração  +1 a cada 4 lugares descobertos.
## Os pontos não se perdem ao morrer. Ganhar um ponto avisa na legenda.
extends Node

const ATRS := ["forca", "destreza", "velocidade", "folego"]
const NOMES := {"forca": "Força", "destreza": "Destreza", "velocidade": "Velocidade", "folego": "Fôlego"}
const BOSSES := ["garran", "seris", "santo", "homem_que_voltou"]
## flag → id da tarefa (vale quando a flag fica verdadeira ou com texto)
const TASK_FLAGS := {
	"cap1.soldado": "soldado_ferido", "sec.entrega_fim": "entrega", "sec.ponte": "ponte", "sec.cartografo": "cartografo",
	"sec.janelas": "janelas", "sec.soldado": "soldado", "veyr.acampamento": "acampamento", "cap2.viajantes": "viajantes", "cap4.criancas": "criancas",
}
const PLACES_PER_POINT := 4
## respostas que não contam como ajuda (passar reto ou tomar à força)
const NAO_CONTA := ["ignorou", "seguiu", "tomou", "passou", "corrigiu"]

var pontos := 0                 # para distribuir
var niveis := {"forca": 0, "destreza": 0, "velocidade": 0, "folego": 0}
var ganhos := {}                # id → pontos (cada fonte vale uma vez)
var lugares := {}               # lugares descobertos (para a exploração)
var silencioso := false         # testes

func _ready() -> void:
	Events.boss_resolved.connect(func(id, _o): if BOSSES.has(id): award("chefe_" + id, 3))
	Events.place_discovered.connect(_on_place)
	Events.flag_changed.connect(_on_flag)
	Events.story_event.connect(func(k, v): if k == "ponto": award("ink_" + v, 1))

func reset() -> void:
	pontos = 0
	niveis = {"forca": 0, "destreza": 0, "velocidade": 0, "folego": 0}
	ganhos.clear()
	lugares.clear()

func total() -> int:
	var t := 0
	for k in niveis:
		t += int(niveis[k])
	return t + pontos

## Dá n pontos pela fonte `id` (uma vez só).
func award(id: String, n := 1) -> void:
	if ganhos.has(id):
		return
	ganhos[id] = n
	pontos += n
	if not silencioso:
		Events.subtitle.emit("", ("Um ponto" if n == 1 else "%d pontos" % n) + " para distribuir. (Na fogueira.)", 3.0)
	SaveSystem.request_save("ponto")

func _on_place(id: String, _t: String) -> void:
	if id == "" or lugares.has(id):
		return
	lugares[id] = true
	if lugares.size() % PLACES_PER_POINT == 0:
		award("explorar_%d" % (lugares.size() / PLACES_PER_POINT), 1)

func _on_flag(key: String, value: Variant) -> void:
	if not TASK_FLAGS.has(key):
		return
	var done := false
	if value is bool:
		done = value
	elif value is String:
		done = value != "" and not NAO_CONTA.has(str(value))
	if done:
		award("tarefa_" + TASK_FLAGS[key], 1)

## Aplica uma distribuição {atributo: n} (o painel da fogueira). Devolve false
## se não há pontos.
func spend(dist: Dictionary) -> bool:
	var n := 0
	for k in dist:
		n += int(dist[k])
	if n <= 0 or n > pontos:
		return false
	for k in dist:
		niveis[k] = int(niveis[k]) + int(dist[k])
	pontos -= n
	apply_to_player()
	SaveSystem.request_save("atributos")
	return true

# ------------------------------------------------------------------ efeitos

## Ganho com retorno decrescente: `per` por ponto até 10, metade depois.
static func _curve(lv: int, per: float, after := 0.5) -> float:
	var a := mini(lv, 10)
	var b := maxi(lv - 10, 0)
	return a * per + b * per * after

func dano_mult(lv := -1) -> float:
	var l: int = niveis.forca if lv < 0 else lv
	return 1.0 + _curve(l, 0.025, 0.4)

func golpe_vel(lv := -1) -> float:
	var l: int = niveis.destreza if lv < 0 else lv
	return 1.0 + _curve(l, 0.015, 0.33)

func move_mult(lv := -1) -> float:
	var l: int = niveis.velocidade if lv < 0 else lv
	return 1.0 + _curve(l, 0.015)

func esquiva_mult(lv := -1) -> float:
	var l: int = niveis.velocidade if lv < 0 else lv
	return 1.0 + _curve(l, 0.01)

func estamina_bonus(lv := -1) -> float:
	var l: int = niveis.folego if lv < 0 else lv
	return _curve(l, 0.04)

func regen_mult(lv := -1) -> float:
	var l: int = niveis.folego if lv < 0 else lv
	return 1.0 + _curve(l, 0.01)

static func _pct(x: float) -> String:
	var v := x * 100.0
	if absf(v - roundf(v)) < 0.05:
		return "%d%%" % roundi(v)
	return ("%.1f%%" % v).replace(".", ",")

## Texto curto do efeito de um atributo num nível (o painel mostra o atual e o próximo).
func efeito(atr: String, lv: int) -> String:
	match atr:
		"forca":
			return "dano +" + _pct(dano_mult(lv) - 1.0)
		"destreza":
			return "golpes " + _pct(golpe_vel(lv) - 1.0) + " mais rápidos"
		"velocidade":
			return "passo +" + _pct(move_mult(lv) - 1.0) + ", esquiva +" + _pct(esquiva_mult(lv) - 1.0)
		"folego":
			return "estamina +" + _pct(estamina_bonus(lv)) + ", recupera +" + _pct(regen_mult(lv) - 1.0)
	return ""

## Leva os atributos para o corpo de Aren (aren.gd lê o resto na hora).
func apply_to_player() -> void:
	var pl := get_tree().get_first_node_in_group("jogador")
	if pl == null or pl.get("rig") == null:
		return
	pl.apply_attributes()

func to_dict() -> Dictionary:
	return {"pontos": pontos, "niveis": niveis.duplicate(), "ganhos": ganhos.duplicate(), "lugares": lugares.duplicate()}

func from_dict(d: Dictionary) -> void:
	reset()
	pontos = int(d.get("pontos", 0))
	var nv: Dictionary = d.get("niveis", {})
	for k in ATRS:
		niveis[k] = int(nv.get(k, 0))
	ganhos = d.get("ganhos", {}).duplicate()
	lugares = d.get("lugares", {}).duplicate()
