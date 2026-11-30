// ESTRADA DE VEYR — o caminho até a ponte (Cap. 1, antes dos Campos de Veyr).
// world/greybox/estrada_veyr.gd põe as coisas e as pessoas no mapa.
// O acampamento: três pessoas, três ideias sobre a ponte (atravessar, não
// atravessar, cuidar de quem ficou); um pedido com três respostas.
// Técnicas: .claude/skills/roteiro-escolhas.

VAR veyr_acampamento = ""
VAR veyr_carroca = false
VAR veyr_cavalo = false
VAR veyr_abrigo = false
VAR veyr_mapas = false
VAR veyr_ruina = false
VAR veyr_calo = false
VAR cap1_garran_fim = ""

// ---------------------------------------------------------------- o caminho
== veyr_marco ==
Um marco de pedra na beira da estrada. "PONTE DE ARKEN — 1 LÉGUA."
Embaixo, riscado a faca, mais novo: "NÃO PASSA NINGUÉM."
-> END

== veyr_carroca ==
{veyr_carroca: A carroça continua de lado. Os barris estão vazios. -> END}
Uma carroça de abastecimento do exército, tombada na valeta. Os barris foram abertos a machado.
No banco, preso num prego, um papel de requisição: "Para a guarnição da ponte. Assinado: Garran, porta-estandarte."
Ninguém entregou. Ninguém voltou para buscar.
No fundo de um barril, um rolo de pano limpo que os saqueadores não quiseram. # item:bandagens
~ veyr_carroca = true
As marcas de pés saem da estrada para oeste, no meio do capim.
-> END

== veyr_cavalo ==
{veyr_cavalo: O cavalo continua onde caiu. O alforje está vazio. -> END}
Um cavalo morto há muito tempo, deitado de lado. O alforje ainda está preso na sela.
Dentro, um pão endurecido e um bilhete: "Se alguém achar, a ponte está fechada. Vá pelo vau do moinho." # item:pao_duro
~ veyr_cavalo = true
-> END

== veyr_abrigo ==
{veyr_abrigo: A caixa está vazia. Alguém dormiu aqui faz pouco tempo. -> END}
Uma lona esticada entre dois paus, uma caixa embaixo. Dentro, ataduras dobradas com cuidado.
Quem deixou pensava em quem viria depois. # item:bandagens
~ veyr_abrigo = true
-> END

// ---------------------------------------------------------------- o acampamento
== veyr_brenna ==
{cap1_garran_fim != "": -> ponte}
{veyr_acampamento != "": Brenna amarra a trouxa de novo, mais apertado. Olha para o norte. -> END}
Uma mulher com uma trouxa nas costas, pronta para partir há dias.
Meu filho está em Lúmen. Faz dois anos que não vejo. # fala:BRENNA
A ponte é o único caminho com a carroça. E aquele homem não deixa ninguém passar. # fala:BRENNA
Ela olha para a espada de Aren. Não pede nada. Só olha.
-> END
= ponte
Brenna atravessa a ponte devagar, com a trouxa nas costas. Para no meio, onde o homem ficava.
{veyr_acampamento == "tomou": Você é o que levou as bandagens.} # fala:BRENNA
{veyr_acampamento == "tomou": Ela segue sem esperar resposta.}
{veyr_acampamento != "tomou": Dois anos.} # fala:BRENNA
{veyr_acampamento != "tomou": Ela não agradece. Atravessa.}
-> END

== veyr_calo ==
{veyr_calo: Calo afia uma faca que já está afiada.}
{veyr_calo: Quando ele se abaixa, olhe o estandarte.} # fala:CALO
{veyr_calo: -> END}
Um homem com o uniforme da cruzada sem as insígnias. As costuras onde elas ficavam ainda aparecem.
Eu estava na guarnição da ponte. Fui embora numa noite de chuva. # fala:CALO
Garran ficou. Ele ainda acha que a guerra não acabou. # fala:CALO
Não atravesse. Ou, se for, olhe o estandarte. # fala:CALO
Quando ele se abaixa para pegar, fica aberto. Uns dois respiros. # fala:CALO
~ veyr_calo = true
-> END

== veyr_odile ==
{veyr_acampamento != "": -> depois}
Uma mulher de mangas arregaçadas ferve água numa panela amassada.
Tem um rapaz com febre na barraca. Ferida de lança, malcuidada. # fala:ODILE
Acabaram as ataduras. Você tem cara de quem carrega. # fala:ODILE
* {tem_item("bandagens")} [Dar uma bandagem.] # tend:presenca=1
  ~ veyr_acampamento = "ajudou"
  ~ usar_item("bandagens")
  Aren entrega o rolo. Odile não agradece: já está na barraca.
  De lá de dentro: Tem um tubo de mapas perto da pedra grande, a oeste. Era de um dos seus. # fala:ODILE
* {not tem_item("bandagens")} [Dizer que não tem.]
  ~ veyr_acampamento = "seguiu"
  Não tenho. # fala:AREN
  Ela olha o cinto dele, depois a cara. Acredita, ou finge.
* [Seguir sem se envolver.] # tend:fuga=1
  ~ veyr_acampamento = "seguiu"
  Aren não responde. Odile volta para a panela.
* [Tomar os suprimentos deles.] # tend:imposicao=2
  ~ veyr_acampamento = "tomou"
  Aren abre a caixa ao lado da barraca. Calo põe a mão na faca e não tira.
  Leva. A guerra também levava. # fala:ODILE
  Aren leva. # item:bandagens
- -> END
= depois
{veyr_acampamento == "ajudou": A febre do rapaz baixou. Odile não diz isso: Aren ouve ele pedindo água.}
{veyr_acampamento == "seguiu": Odile troca a água da panela. O rapaz geme na barraca.}
{veyr_acampamento == "tomou": Odile não levanta os olhos quando Aren passa.}
-> END

// ---------------------------------------------------------------- desvios
== veyr_mapas ==
{veyr_mapas: O tubo de couro está vazio, encostado na pedra. -> END}
Encostado na pedra, um tubo de couro de cartógrafo do exército. O dono não está por perto. Faz tempo que não está.
Dentro, um mapa do vale, a lápis. A ponte riscada com um X. Uma trilha a oeste, pela serra, que não existe mais.
Aren conhece a letra. Não lembra o nome.
~ veyr_mapas = true
~ map_note("estrada_veyr", "Um cartógrafo passou antes. Não chegou.", "pessoal")
Aren guarda o mapa junto do dele. # ponto:veyr_mapas
-> END

== veyr_ruina ==
{veyr_ruina: O baú está aberto. A torre continua caída, apontando para a estrada. -> END}
Um baú de campanha embaixo das pedras da torre, a tampa empenada.
Dentro, pão duro e uma faixa de pano vermelho da cruzada, dobrada. Ninguém voltou para buscar. # item:pao_duro
~ veyr_ruina = true
Da base da torre, a estrada aparece inteira lá embaixo, até a ravina. # ponto:veyr_torre
-> END

== veyr_defesa ==
Um estandarte rasgado num mastro fincado no chão. Em volta, flechas cravadas no capim, todas viradas para o sul.
Para quem vinha da estrada. Para quem vinha como Aren.
-> END
