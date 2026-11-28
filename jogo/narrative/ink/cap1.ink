// CAPÍTULO 1 — O CAMINHO DE VOLTA (roteiro, revisão v1.2)
// Cena 1: o homem na estrada. Cena 4: o mapa incompleto. Registros no mapa.
// Funções do jogo: map_add(id, nivel, fonte), map_note(id, texto, tom),
// tom_atual() ("militar" | "neutro" | "pessoal"), tem_item(id), usar_item(id).
// Técnicas: .claude/skills/roteiro-escolhas. Cartografia: tecnico/cartografia.md.

VAR cap1_soldado = ""

EXTERNAL map_add(id, nivel, fonte)
EXTERNAL map_note(id, texto, tom)
EXTERNAL tom_atual()
EXTERNAL tem_item(id)
EXTERNAL usar_item(id)
EXTERNAL luz_conhecida(id)

// ---------------------------------------------------------------- Cena 1
== cap1_soldado ==
{cap1_soldado != "": -> depois}
Ei... você. Não continue andando. # fala:SOLDADO
Um soldado sentado contra uma pedra. Uma flecha atravessou a lateral dele.
Está ferido. # fala:AREN
Percebeu rápido. # fala:SOLDADO
* {tem_item("bandagens")} [Ajudar. (usa uma bandagem)] # tend:presenca=1
  ~ usar_item("bandagens")
  ~ cap1_soldado = "ajudou"
  Aren corta a haste da flecha e amarra a bandagem. A única que tinha.
  Por que parou? # fala:SOLDADO
  Você estava no caminho. # fala:AREN
  Não foi isso que perguntei. # fala:SOLDADO
  Aren não responde.
  Tem um vau no moinho velho, a leste. As pedras da ponte caída ainda seguram um homem. # fala:SOLDADO
  ~ map_add("vau_moinho", 1, "npc:soldado")
* {tem_item("bandagens")} [Ajudo. Se me disser um caminho seguro.] # tend:imposicao=1
  ~ usar_item("bandagens")
  ~ cap1_soldado = "negociou"
  Ajudo. Se me disser um caminho seguro. # fala:AREN
  O soldado olha para a bandagem na mão dele, depois para o rosto.
  Vau do moinho, a leste. Pelas pedras da ponte caída. # fala:SOLDADO
  ~ map_add("vau_moinho", 1, "npc:soldado")
  Aren amarra a bandagem. Os dois não dizem mais nada.
  É um bom negócio, não é? # fala:SOLDADO
* {not tem_item("bandagens")} [Sentar com ele um pouco.] # tend:presenca=1
  ~ cap1_soldado = "ficou"
  Aren não tem nada para a ferida. Senta na pedra ao lado.
  Você não tem nem um pano. # fala:SOLDADO
  Não. # fala:AREN
  E ficou assim mesmo. # fala:SOLDADO
  Ele ri, e a risada vira tosse.
  Vau do moinho, a leste. Para o caso de você precisar de um caminho que ninguém usa. # fala:SOLDADO
  ~ map_add("vau_moinho", 1, "npc:soldado")
* [Seguir em frente.] # tend:fuga=1
  ~ cap1_soldado = "ignorou"
  Aren passa por ele.
  Claro. # fala:SOLDADO
  Ele não chama de novo.
- -> END
= depois
{cap1_soldado == "ignorou": O soldado está de olhos fechados. Não abre quando Aren passa.}
{cap1_soldado == "ajudou" || cap1_soldado == "negociou": A bandagem já está escura, mas segura.}
{cap1_soldado == "ficou": Ainda aqui.} # fala:SOLDADO
-> END

// ---------------------------------------------------------------- Cena 4
// Na primeira vez que Aren abre o mapa.
== cap1_mapa_incompleto ==
Aren abre o mapa antigo. A letra de Mara ainda está nas margens.
As estradas estão diferentes. Uma ponte foi destruída. Um povoado desapareceu. Uma nova rota surgiu.
Não era assim. # fala:AREN
Ele pega o carvão e risca uma linha por cima da antiga: a estrada que acabou de andar.
-> END

// ---------------------------------------------------------------- Registros
// As opções seguem o tom atual de Aren (cartografia.md §5); o jogador escolhe
// entre elas, mas não escolhe o tom. Não escrever mantém a anotação de Mara.
== cap1_registro_moinho ==
No mapa antigo, ao lado da ponte, a letra de Mara: "Ponte do Moinho. Atravessamos aqui na chuva."
Da ponte, sobraram dois pilares e as pedras do fundo.
* {tom_atual() == "militar"} [Travessia perdida. Sem valor tático.]
  ~ map_note("ruinas_moinho", "Travessia perdida. Sem valor tático.", "militar")
* {tom_atual() == "militar"} [Ponte destruída. Rota inútil.]
  ~ map_note("ruinas_moinho", "Ponte destruída. Rota inútil.", "militar")
* {tom_atual() == "neutro"} [Destruída. Contornar.]
  ~ map_note("ruinas_moinho", "Destruída. Contornar.", "neutro")
* {tom_atual() == "neutro"} [Ponte do Moinho. Caiu.]
  ~ map_note("ruinas_moinho", "Ponte do Moinho. Caiu.", "neutro")
* {tom_atual() == "pessoal"} [Caiu. Atravessamos aqui, uma vez.]
  ~ map_note("ruinas_moinho", "Caiu. Atravessamos aqui, uma vez.", "pessoal")
* {tom_atual() == "pessoal"} [A chuva levou a ponte. A gente, não.]
  ~ map_note("ruinas_moinho", "A chuva levou a ponte. A gente, não.", "pessoal")
* [Não escrever nada.]
  Aren fecha o carvão. A letra de Mara continua sozinha ao lado da ponte.
- -> END

// ---------------------------------------------------------------- Escolha posterior (Garran)
// Roteiro, Cap. 1, §13: "O local muda visualmente conforme a decisão."
// A variante do mundo lê cap1_estandarte (world/props/world_variant.gd).
VAR cap1_estandarte = ""

== cap1_estandarte ==
O estandarte está no chão da ponte, ao lado de Garran. As tiras com os nomes ainda estão costuradas na barra.
O vento levanta a ponta do tecido e larga de novo.
* [Levar o estandarte.] # tend:imposicao=1
  ~ cap1_estandarte = "levado"
  Aren dobra o estandarte e prende no cinto. O mastro fica vazio. A corda bate contra a madeira.
  # item:estandarte_garran
* [Deixá-lo onde está.]
  ~ cap1_estandarte = "deixado"
  Aren levanta o estandarte e o amarra de novo no mastro, rasgado como está.
  Ninguém mais vai defender a ponte. Ele fica lá mesmo assim.
* [Enterrar Garran com ele.] # tend:presenca=1
  ~ cap1_estandarte = "enterrado"
  Aren cava ao pé do mastro até as mãos doerem. Enrola Garran no estandarte.
  Cobre com as pedras da mureta. Não diz nada sobre ele. Não sabe o que diria.
* [Tirar os nomes e guardá-los.] # tend:presenca=1
  ~ cap1_estandarte = "nomes_guardados"
  Aren corta as tiras uma a uma com a ponta da espada. São mais nomes do que pareciam.
  Prende o estandarte de volta no mastro, sem eles.
  # item:nomes_costurados
- -> END

// ---------------------------------------------------------------- Cena 3: a capela
// À noite, nomes gravados nas paredes; o de Oren entre eles. Flashback que o
// jogador não controla. O livro de registros: o que ele escreve fica no mundo
// (e volta no epílogo, roteiro §28). Lido também por Elian (cap2.ink).
VAR cap1_oren_registro = ""
VAR cap1_capela_lida = false

== cap1_capela ==
{cap1_oren_registro != "": -> registro}
Nomes riscados nas paredes, com faca, com carvão, com pregos. Alguns por cima de outros.
Aren procura sem saber o que procura.
OREN. As letras são tortas. Quem escreveu não conhecia ele.
# efeito:flashback
Chuva. Lama até os joelhos. A coluna recuando pela estrada.
Aren! Não me deixe aqui! # fala:OREN
Aren olha para trás.
Se parar, todos morrem! # fala:COMANDANTE
Aren continuou marchando.
# efeito:fim_flashback
Num prego, um bilhete novo, sem poeira: "Tomas, da torre, ainda acende a luz para os que não voltaram."
~ luz_conhecida("torre_arken")
No púlpito, um livro de registros aberto. A última linha diz: "Oren, da companhia de Varn. Ficou na estrada."
* [Acrescentar: "Ninguém podia voltar por ele."]
  ~ cap1_oren_registro = "justificativa"
  Aren escreve devagar, com a letra que usa nos mapas.
  A frase fica embaixo do nome, maior do que ele.
* [Escrever só o nome, de novo, com a letra dele.]
  ~ cap1_oren_registro = "nome"
  Aren escreve OREN embaixo do que já está escrito. Só isso.
  Agora são duas letras diferentes para o mesmo homem.
* [Fechar o livro.]
  ~ cap1_oren_registro = "nada"
  Aren fecha o livro. Não escreve nada.
- ~ cap1_capela_lida = true
-> END
= registro
{cap1_oren_registro == "justificativa": No livro, embaixo de "Oren, da companhia de Varn", a letra de Aren: "Ninguém podia voltar por ele." A tinta já secou.}
{cap1_oren_registro == "nome": No livro, OREN duas vezes: uma com a letra de outro, uma com a dele.}
{cap1_oren_registro == "nada": O livro está fechado. Ninguém abriu desde que ele passou.}
-> END

// Registro da capela no mapa (cartografia.md §5: o exemplo da tabela de tom).
== cap1_registro_capela ==
A capela de Veyr. No mapa antigo, Mara desenhou uma cruz pequena e escreveu "sino bonito".
* {tom_atual() == "militar"} [Posição sem valor tático.]
  ~ map_note("capela", "Posição sem valor tático.", "militar")
* {tom_atual() == "neutro"} [Evitar.]
  ~ map_note("capela", "Evitar.", "neutro")
* {tom_atual() == "pessoal"} [Oren está aqui.]
  ~ map_note("capela", "Oren está aqui.", "pessoal")
* [Capela. Nomes nas paredes.]
  ~ map_note("capela", "Capela. Nomes nas paredes.", "neutro")
- -> END
