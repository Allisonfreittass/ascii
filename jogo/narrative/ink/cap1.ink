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
