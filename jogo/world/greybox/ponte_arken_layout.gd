## Grafo de salas e ritmo da Ponte de Arken (método da skill de level design:
## grafo com o que cada saída exige e o que cada sala dá, e uma lista de
## momentos com intensidade). A cena usa as salas para as regiões (nomes e
## arena); tools/level_check.gd verifica alcance e ritmo.
##
## Caminho crítico: campo → abrigo → arena → margem norte.
## Caminho dourado (o que a maioria faz): campo → bosque → lagoa → abrigo →
## arena → margem norte → lago da cachoeira.
## Desvios opcionais (bosque, lagoa) voltam ao campo e pagam o desvio com um item.
extends RefCounted

const START := "campo"
## Onde o capítulo continua (a cidade está fechada; a saída é pela margem norte).
const GOAL := "margem_norte"

## exits: {to, needs?}. Saídas são de mão única a menos que a volta esteja
## escrita na outra sala. grants: itens (ids de core/item_db.gd) ou
## "flag:nome" para estados do mundo.
const ROOMS := {
	"campo": {
		"title": "Campos de Veyr",
		"rect": Rect2(-14, 12.6, 28, 24.4),
		"exits": [{"to": "bosque"}, {"to": "lagoa"}, {"to": "abrigo"}, {"to": "capela"}, {"to": "ruinas_moinho", "needs": "mapa:vau_moinho"}],
		# o soldado ferido relata o vau (cartografia: passagem só abre no mapa)
		"grants": ["mapa:vau_moinho"],
	},
	"bosque": {
		"title": "Bosque das Carroças",
		"rect": Rect2(-30, 15, 16, 14),
		"exits": [{"to": "campo"}],
		"grants": ["pedra_amolar"],
	},
	"lagoa": {
		"title": "A Lagoa Parada",
		"rect": Rect2(12, 13, 14, 12),
		"exits": [{"to": "campo"}, {"to": "alto"}],
		"grants": ["carta_sem_destinatario"],
	},
	# platô a leste da lagoa (M8): sobe-se pelos degraus; lá de cima se vê a
	# ponte, a torre e a lagoa espelhada
	"alto": {
		"title": "Alto de Veyr",
		"rect": Rect2(28, 14, 9, 14),
		"exits": [{"to": "lagoa"}],
		"grants": ["moedas"],
	},
	"capela": {
		"title": "Capela de Veyr",
		"rect": Rect2(7.6, 26.6, 4.8, 4.8),
		"exits": [{"to": "campo"}],
		"grants": [],
	},
	"ruinas_moinho": {
		"title": "Ruínas da Ponte do Moinho",
		"rect": Rect2(18.8, -1.4, 4.4, 4.0),
		"exits": [{"to": "campo"}],
		"grants": [],
	},
	"abrigo": {
		"title": "Abrigo",
		"rect": Rect2(-10, 7, 9, 5.6),
		"exits": [{"to": "campo"}, {"to": "arena"}],
		"grants": ["bandagens"],
	},
	"arena": {
		"title": "Ponte de Arken",
		"rect": Rect2(-6, -4.5, 12, 9),
		"boss": "garran",
		"exits": [{"to": "abrigo"}, {"to": "margem_norte", "needs": "flag:garran_resolvido"}],
		"grants": ["flag:garran_resolvido"],
	},
	"margem_norte": {
		"title": "Margem Norte",
		"rect": Rect2(-20, -9.3, 40, 1.6),
		"exits": [{"to": "arena", "needs": "flag:garran_resolvido"}, {"to": "lago_cachoeira"}],
		"grants": [],
	},
	"lago_cachoeira": {
		"title": "Queda de Arken",
		"rect": Rect2(-23, -14, 3.5, 7),
		"exits": [{"to": "margem_norte"}],
		"grants": ["correia_reforcada"],
	},
}

## Ritmo no caminho dourado: intensidade 0..1 e tipo.
const BEATS := [
	{"room": "campo", "type": "teach", "intensity": 0.2},
	{"room": "bosque", "type": "explore", "intensity": 0.3},
	{"room": "lagoa", "type": "explore", "intensity": 0.25},
	{"room": "alto", "type": "explore", "intensity": 0.2},
	{"room": "capela", "type": "memory", "intensity": 0.5},
	{"room": "abrigo", "type": "rest", "intensity": 0.05},
	{"room": "arena", "type": "climax", "intensity": 1.0},
	{"room": "margem_norte", "type": "release", "intensity": 0.3},
	{"room": "lago_cachoeira", "type": "reward", "intensity": 0.25},
]
