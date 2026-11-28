## Itens do jogo. Os de história vêm do roteiro (roteiro/o-ultimo-mapa.md);
## as melhorias e suprimentos seguem tecnico/combate.md (cura escassa, estamina
## curta: Aren está desgastado).
## glifo: um caractere (barra de itens, como as runas da referência).
## icone: arte ASCII (a HUD desenha o ícone em fonte monoespaçada; só o
## contêiner da HUD é interface comum).
extends RefCounted

enum Tipo { HISTORIA, MELHORIA, SUPRIMENTO }

const ITEMS := {
	"carta_mara": {
		"glifo": "&",
		"nome": "A última carta de Mara",
		"tipo": Tipo.HISTORIA,
		"descricao": "Chegou quando ele já estava longe demais para responder. Ele ainda não a releu.",
		"icone": [" _______ ", "|\\     /|", "| \\___/ |", "|_______|"],
	},
	"mapa_lumen": {
		"glifo": "#",
		"nome": "Mapa de Lúmen",
		"tipo": Tipo.HISTORIA,
		"descricao": "Desenhado com Mara antes da partida. As estradas não são mais as mesmas.",
		"icone": [" ________ ", "|~ /\\  ~ |", "| /  \\_x |", "|~~__/  ~|", " '------' "],
	},
	"carta_sem_destinatario": {
		"glifo": "?",
		"nome": "Carta sem destinatário",
		"tipo": Tipo.HISTORIA,
		"descricao": "Endereçada a um soldado morto há nove anos. Alguém ainda espera por ela.",
		"icone": [" _______ ", "|\\  x  /|", "| \\___/ |", "|___?___|"],
	},
	"bandagens": {
		"glifo": "+",
		"nome": "Bandagens",
		"tipo": Tipo.SUPRIMENTO,
		"descricao": "Poucas e lentas de usar. Reabastecem só em abrigos.",
		"icone": ["  ___  ", " / _ \\ ", "| (+) |", " \\___/ "],
		"cura": 1,
	},
	"correia_reforcada": {
		"glifo": "~",
		"nome": "Correia reforçada",
		"tipo": Tipo.MELHORIA,
		"descricao": "Couro de um arreio de cavalaria. A armadura pesa menos nos ombros: mais estamina.",
		"icone": ["         ", "[==o====]", "  |   |  ", "         "],
		"bonus": {"estamina": 0.15},
	},
	"pedra_amolar": {
		"glifo": "=",
		"nome": "Pedra de amolar",
		"tipo": Tipo.MELHORIA,
		"descricao": "Gasta de um lado. A espada desgastada volta a cortar: mais dano.",
		"icone": ["  ____  ", " /____\\ ", " \\____/ ", "        "],
		"bonus": {"dano": 0.1},
	},
}

static func get_item(id: String) -> Dictionary:
	return ITEMS.get(id, {})
