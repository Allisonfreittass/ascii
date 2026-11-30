## Itens do jogo. Os de história vêm do roteiro (roteiro/o-ultimo-mapa.md);
## as melhorias e suprimentos seguem tecnico/combate.md (cura escassa, estamina
## curta: Aren está desgastado).
## glifo: um caractere (barra de itens, como as runas da referência).
## icone: arte ASCII (a HUD desenha o ícone em fonte monoespaçada; só o
## contêiner da HUD é interface comum).
extends RefCounted

enum Tipo { HISTORIA, MELHORIA, SUPRIMENTO }

const ITEMS := {
	"carta_ivar": {
		"glifo": "=",
		"nome": "Carta para Ivar",
		"tipo": Tipo.HISTORIA,
		"descricao": "Da mãe dele, em Lúmen, para um soldado que morreu há nove anos. Nunca foi aberta.",
		"icone": [" ___ ", "|\\_/|", "|___|"],
	},
	"carta_aren": {
		"glifo": "=",
		"nome": "Carta do ano 8",
		"tipo": Tipo.HISTORIA,
		"descricao": "A letra irregular de Aren, para Mara, em Lúmen. Ficou numa caixa no arquivo de Ysra. Nunca chegou.",
		"icone": [" ___ ", "|\\_/|", "|_8_|"],
	},
	"insignia_aren": {
		"glifo": "+",
		"nome": "Insígnia da cruzada",
		"tipo": Tipo.HISTORIA,
		"descricao": "A de Aren. Ele tirou do peito na estrada antiga e não pendurou de novo.",
		"icone": [" .+. ", "| + |", " '-' "],
	},
	"insignia_edran": {
		"glifo": "+",
		"nome": "Insígnia do capelão",
		"tipo": Tipo.HISTORIA,
		"descricao": "A cruz da cruzada, gasta de tanto ser tocada. Edran não a pediu de volta.",
		"icone": [" _+_ ", "( + )", " '-' "],
	},
	"copia_mapa_mara": {
		"glifo": "~",
		"nome": "Cópia do mapa de Mara",
		"tipo": Tipo.HISTORIA,
		"descricao": "A costa de Salmar, copiada no verso do mapa antigo. As setas das correntes viram no meio, como ela fazia.",
		"icone": [" ______ ", "|~ ~ o |", "|  ~ ~ |", " '----' "],
	},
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
	"bussola_mara": {
		"nome": "A bússola de Mara",
		"glifo": "*",
		"tipo": Tipo.HISTORIA,
		"descricao": "Ela deu para ele não errar o caminho de volta. A agulha ainda treme antes de achar o norte.",
		"icone": ["  ___  ", " / N \\ ", "|  *  |", " \\___/ "],
	},
	"estandarte_garran": {
		"nome": "Estandarte de Garran",
		"glifo": "F",
		"tipo": Tipo.HISTORIA,
		"descricao": "Rasgado, com os nomes ainda costurados. Ninguém mais vai defender a ponte.",
		"icone": [" |~~~~ ", " |~~~~ ", " |~    ", " |     "],
	},
	"nomes_costurados": {
		"nome": "Nomes costurados",
		"glifo": "%",
		"tipo": Tipo.HISTORIA,
		"descricao": "Tiras de pano do estandarte de Garran. Mais nomes do que pareciam.",
		"icone": [" ===== ", " ===== ", " ===== "],
	},
	"carta_sem_destinatario": {
		"glifo": "?",
		"nome": "Carta sem destinatário",
		"tipo": Tipo.HISTORIA,
		"descricao": "Endereçada a um soldado morto há nove anos. Alguém ainda espera por ela.",
		"icone": [" _______ ", "|\\  x  /|", "| \\___/ |", "|___?___|"],
	},
	"pao_duro": {
		"nome": "Pão duro",
		"glifo": "o",
		"tipo": Tipo.SUPRIMENTO,
		"descricao": "Pão de campanha, duro como pedra. Cura pouco, mas cura.",
		"icone": ["  ____  ", " /....\\ ", "(......)", " \\____/ "],
		"cura": 1,
	},
	"moedas": {
		"nome": "Moedas cunhadas",
		"glifo": "$",
		"tipo": Tipo.HISTORIA,
		"descricao": "Moedas da cruzada, com o rosto de um rei que morreu. Os desertores ainda as guardam.",
		"icone": ["  ___  ", " /(o)\\ ", " \\___/ "],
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

## Equipamento de Aren (o que ele veste; aba por peça no inventário).
## material: "chip" da referência (glifos + nome do material).
const EQUIP := [
	{"slot": "Arma", "nome": "Espada desgastada", "glifo": "/", "material": "@%. Aço gasto", "defesa": 0,
		"descricao": "A lâmina da cruzada. Treze anos de uso: o fio volta com pedra de amolar, a guarda não.",
		"icone": ["   o   ", "  =|=  ", "   |   ", "   |   ", "   |   ", "   V   "]},
	{"slot": "Elmo", "nome": "Elmo fechado", "glifo": "^", "material": "#%: Ferro", "defesa": 6,
		"descricao": "Elmo pontudo de ferro com fenda e respiro. A cruz do topo foi refeita com arame.",
		"icone": ["   +   ", "  /^\\  ", " |---| ", " |=-=| ", " |___| "]},
	{"slot": "Ombros", "nome": "Ombreiras de placa", "glifo": "*", "material": "#%: Ferro", "defesa": 4,
		"descricao": "Duas lâminas sobrepostas em cada ombro. Uma é de outro homem.",
		"icone": [" __   __ ", "(  ) (  )", " ~~   ~~ "]},
	{"slot": "Peito", "nome": "Cota e sobreveste", "glifo": "+", "material": "&o, Malha", "defesa": 10,
		"descricao": "Cota de malha sob a sobreveste branca da ordem, com a cruz vermelha costurada à mão.",
		"icone": [" _____ ", "|  +  |", "| -+- |", "|  +  |", " \\___/ "]},
	{"slot": "Manoplas", "nome": "Manoplas de placa", "glifo": "z", "material": "#%: Ferro", "defesa": 3,
		"descricao": "Os dedos rangem. A esquerda segura a carta há semanas.",
		"icone": [" ___ ", "|||||", "\\___/"]},
	{"slot": "Pernas", "nome": "Grevas", "glifo": "~", "material": "#%: Ferro", "defesa": 5,
		"descricao": "Grevas e joelheiras de placa sobre calças de malha.",
		"icone": [" | | ", " o o ", " | | ", " | | "]},
	{"slot": "Botas", "nome": "Sapatos de placa", "glifo": ">", "material": "=-. Couro", "defesa": 2,
		"descricao": "Couro por dentro, placa por cima. Pesados na lama.",
		"icone": ["  |  |  ", " _|  |_ ", "(__)(__)"]},
	{"slot": "Capa", "nome": "Capa vermelha", "glifo": "§", "material": "$s. Lã tingida", "defesa": 1,
		"descricao": "Lã tingida de vermelho, desbotada pelo sol de outras terras.",
		"icone": [" _____ ", "/     \\", "|     |", "|_/\\_|"]},
	{"slot": "Escudo", "nome": "Escudo em amêndoa", "glifo": "°", "material": "Oo. Carvalho", "defesa": 6,
		"descricao": "Carvalho e couro, cruz pintada. Vai nas costas enquanto ele carrega a carta.",
		"icone": [" _____ ", "|  +  |", "| -+- |", " \\ + / ", "  \\_/  "]},
]

## Antes da cruzada (prólogo): Aren ainda é só cartógrafo.
const EQUIP_PROLOGO := [
	{"slot": "Corpo", "nome": "Gibão de viagem", "glifo": "+", "material": "&o, Lã", "defesa": 0,
		"descricao": "Lã marrom, cotovelos remendados. Roupa de quem anda muito e luta pouco.",
		"icone": [" _____ ", "| ::: |", "| ::: |", " \\___/ "]},
	{"slot": "Cinto", "nome": "Cinto com estojo", "glifo": "=", "material": "=-. Couro", "defesa": 0,
		"descricao": "Um estojo de couro com carvão, régua e um compasso torto.",
		"icone": ["[==o==]", "  |#|  "]},
	{"slot": "Caderno", "nome": "Caderno de mapas", "glifo": "#", "material": "Oo. Papel", "defesa": 0,
		"descricao": "As páginas do fim ainda estão em branco.",
		"icone": [" ______ ", "|~ ~ ~ |", "|  ~ ~ |", "|______|"]},
	{"slot": "Botas", "nome": "Botas gastas", "glifo": ">", "material": "=-. Couro", "defesa": 0,
		"descricao": "Couro fino. Conhecem toda estrada até o mar.",
		"icone": ["  |  |  ", "(__)(__)"]},
]

## Equipamento conforme o momento da história.
static func equip_list(capitulo: String) -> Array:
	return EQUIP_PROLOGO if capitulo == "prologo" else EQUIP

static func defesa_total(capitulo := "") -> int:
	var t := 0
	for e in equip_list(capitulo):
		t += int(e.defesa)
	return t

static func get_item(id: String) -> Dictionary:
	return ITEMS.get(id, {})
