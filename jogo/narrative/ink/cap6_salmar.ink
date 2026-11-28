// CAPÍTULO 6 — A PESSOA QUE MARA SE TORNOU (roteiro, Cap. 6). Costa de Salmar.
// Moradores (quatro perspectivas), Cena 1 (o farol), Cena 2 (a vida de Mara),
// Cena 3 (a carta, com os ecos), Cena 4 (o que Aren fez), Cena 5 (cap6.ink:
// cap6_passado) e Cena 6 (o silêncio, os dois mapas).
// cap6_mara é o roteador na casa de Mara: leva à próxima cena que falta.
// Técnicas: .claude/skills/roteiro-escolhas.

VAR cap6_farol = ""
VAR cap6_vida = false
VAR cap6_carta = false
VAR cap6_contou = 0
VAR cap6_porto_velho = false
VAR cap6_aren = false
VAR cap6_noite = false

// ---------------------------------------------------------------- Moradores
== cap6_pescador ==
Um pescador remenda uma rede com os dentes e as mãos ao mesmo tempo.
A do farol? Ela conhece o mar melhor do que muita gente que nasceu aqui. # fala:PESCADOR
-> END

== cap6_crianca ==
Uma criança desenha na areia com um graveto. Uma linha curta, um pequeno círculo no fim.
Ela me ensinou a desenhar mapas. # fala:CRIANÇA
Quando não sabe o que tem num lugar, faz assim. # fala:CRIANÇA
Ela aponta o círculo e volta a desenhar.
-> END

== cap6_comerciante ==
A comerciante pesa sal numa balança torta e não se dá o trabalho de endireitar.
A Mara? É teimosa. # fala:COMERCIANTE
Ela devolve o troco a outro freguês antes de terminar.
Mas costuma estar certa. # fala:COMERCIANTE
-> END

== cap6_companheira ==
Uma mulher da idade de Mara olha a armadura dele e entende antes de perguntar.
Você é o das cartas. # fala:MULHER
Não confunda a pessoa que ela foi com a pessoa que é agora. # fala:MULHER
-> END

// ---------------------------------------------------------------- Cena 1
== cap6_farol ==
{cap6_farol != "": Mara ajusta a lente. Não se vira. -> END}
No alto do farol, uma mulher de mangas arregaçadas ajusta um mecanismo de engrenagens.
Ela percebe que tem alguém na escada. Não corre. Não sorri.
Só olha.
Você demorou. # fala:MARA
~ luz_conhecida("farol_salmar")
Aren não consegue responder de imediato.
Sim. # fala:AREN
O vento passa pelas grades do farol.
Não sabia se voltaria. # fala:MARA
Eu também não. # fala:AREN
Isso parece uma resposta honesta. # fala:MARA
Aren olha em volta. Mapas, instrumentos, coisas que ele não reconhece.
Você mora aqui? # fala:AREN
Trabalho aqui. # fala:MARA
E antes? # fala:AREN
Antes eu morava em outro lugar. # fala:MARA
Ela volta à engrenagem.
O que veio procurar? # fala:MARA
* [A guerra não me deixou voltar.] # tend:fuga=1
  ~ cap6_farol = "guerra"
  A guerra não me deixou voltar. # fala:AREN
  A guerra acabou há dois anos. # fala:MARA
  Eu sei. # fala:AREN
  Então não foi apenas a guerra. # fala:MARA
* [Achei que, se voltasse sem ter vencido, tudo teria sido em vão.] # tend:imposicao=1
  ~ cap6_farol = "vencer"
  Achei que, se voltasse sem ter vencido, tudo teria sido em vão. # fala:AREN
  Mara fica em silêncio.
  E venceu? # fala:MARA
  Não. # fala:AREN
  Então passou todo esse tempo tentando justificar uma coisa que nem aconteceu? # fala:MARA
* [Eu escolhi não olhar para trás. Estava errado.] # tend:presenca=1
  ~ cap6_farol = "escolhi"
  Eu escolhi não olhar para trás. Estava errado. # fala:AREN
  Mara olha para ele.
  Isso é diferente de dizer que não podia. # fala:MARA
* [Não vim pedir que você me perdoe.] # tend:presenca=2
  ~ cap6_farol = "verdade"
  Não vim pedir que você me perdoe. Vim porque precisava parar de fugir da verdade. # fala:AREN
  E o que espera de mim? # fala:MARA
  Não sei. # fala:AREN
  Pelo menos começamos com alguma coisa verdadeira. # fala:MARA
- Ela fecha a tampa da engrenagem.
A casa é ali embaixo. Desça quando quiser. # fala:MARA
-> END

// ---------------------------------------------------------------- Na casa: roteador
== cap6_mara ==
{not cap6_vida: -> cap6_vida_cena}
{not cap6_carta: -> cap6_carta_cena}
{not cap6_aren: -> cap6_aren_cena}
{cap6_passado == "": -> cap6_passado}
{cap6_noite and not cap7_inicio: -> cap7_inicio}
{cap7_inicio and not cap7_fim: Mara aponta a estrada da costa, para oeste, e volta ao trabalho. -> END}
Mara arruma os instrumentos na prateleira, um por um.
A casa de hóspedes fica ali do lado. A porta não tranca. # fala:MARA
-> END

// ---------------------------------------------------------------- Cena 2
== cap6_vida_cena ==
Mara mostra a casa sem cerimônia. Mapas incompletos presos na parede, ferramentas, cartas, uma bússola desmontada na mesa.
Eu atravessei o cerco. Fiquei em Lúmen mais dois anos. # fala:MARA
Depois não aguentei mais encontrar lugares que pareciam existir só para me lembrar. # fala:MARA
Trabalhei em outros portos. Conheci gente. Amei de novo. Perdi algumas pessoas. Fiz amigos. # fala:MARA
Ela fala sem pausa, como quem já contou para si mesma muitas vezes.
Durante muito tempo, achei que estava esperando você. # fala:MARA
E depois? # fala:AREN
Depois percebi que estava esperando uma coisa que não sabia mais reconhecer. # fala:MARA
* [Você deixou de me amar?] # tend:imposicao=1
  Você deixou de me amar? # fala:AREN
  Não foi assim. # fala:MARA
* [Não dizer nada.] # silencio # tempo:9 # tend:presenca=1
  Aren não diz nada.
  Mara espera. Depois continua, como se ele tivesse perguntado.
- Ela olha para o mar pela janela.
Algumas coisas não desaparecem. Só deixam de organizar a nossa vida. # fala:MARA
~ cap6_vida = true
Aren não responde.
-> END

// ---------------------------------------------------------------- Cena 3
== cap6_carta_cena ==
Aren mostra a carta que recebeu. Mara reconhece a própria letra.
Pensei que tivesse se perdido. # fala:MARA
Recebi tarde. # fala:AREN
Eu sei. # fala:MARA
Por que escreveu aquilo? # fala:AREN
Porque não queria que você voltasse procurando uma versão minha que já não existia. # fala:MARA
Você achava que eu faria isso? # fala:AREN
Eu não sabia o que você faria. Mas sabia o que eu precisava dizer. # fala:MARA
Mara devolve a carta.
{prologo_promessa == "neves": Você prometeu as primeiras neves. Eu contei. Parei no quinto inverno. Não porque cansei. Porque percebi que estava contando por você.} # fala:MARA
{prologo_promessa == "nao_espere": Você me disse para não esperar. Eu esperei assim mesmo. Demorei anos para entender que você tinha razão, e que isso não era um presente.} # fala:MARA
{prologo_promessa == "medo": Na noite do portão, você disse que tinha medo. Foi nisso que eu me segurei. Não na promessa. No medo. Era a única coisa sua que eu sabia que era verdade.} # fala:MARA
{prologo_promessa == "silencio": Você não respondeu, naquela noite. Durante muito tempo eu completei a frase por você. Cada ano de um jeito.} # fala:MARA
{prologo_gesto == "bussola": Aren tira a bússola do bolso e põe na mesa, entre os dois. Mara não a pega de volta.}
{prologo_gesto == "bussola": Ela já sabe o seu caminho. O meu, eu aprendi sem ela.} # fala:MARA
Você ainda tem o mapa? # fala:MARA
Aren mostra o mapa antigo. Mara passa o dedo pela estrada que termina no mar.
Você guardou. # fala:MARA
Sempre. # fala:AREN
Foi por ele que te levaram. # fala:MARA
Eu sei. # fala:AREN
Eu nunca soube se você foi junto com o mapa ou se o mapa foi junto com você. # fala:MARA
Aren não responde. Desta vez, ela não espera.
Eu não guardei o meu. # fala:MARA
Ela abre uma gaveta e tira um mapa novo da costa, muito mais detalhado.
Fiz esse depois que vim para cá. # fala:MARA
Você mudou tudo. # fala:AREN
O lugar mudou. # fala:MARA
Nem tudo. # fala:AREN
Não. Mas muita coisa. # fala:MARA
~ cap6_carta = true
-> cap6_neris

// ---------------------------------------------------------------- Cena 4
== cap6_aren_cena ==
Mara põe duas canecas na mesa e não senta.
Me conta da cruzada. # fala:MARA
Não o resumo. # fala:MARA
-> contar
= contar
* [Contar de Oren, que ficou na estrada.] # tend:presenca=1
  ~ cap6_contou = cap6_contou + 1
  Aren conta da noite em que Oren ficou para trás. Não suaviza.
  Mara não interrompe.
  -> contar
* [Contar dos mapas que ele desenhou para o exército.] # tend:presenca=1
  ~ cap6_contou = cap6_contou + 1
  Aren conta das rotas. Dos vaus que ele achou e por onde passaram coisas que ele não quer descrever.
  -> contar
* [Contar das decisões na retirada.] # tend:presenca=1
  ~ cap6_contou = cap6_contou + 1
  Aren conta quem foi deixado e quem decidiu. Ele decidiu algumas vezes.
  -> contar
* [Contar de Porto Velho, no ano 10, a poucas horas de Lúmen.] # tend:presenca=2
  ~ cap6_contou = cap6_contou + 1
  ~ cap6_porto_velho = true
  Aren conta. As horas. A estrada que ele não pegou.
  Mara fecha os olhos e abre de novo. Não diz nada.
  -> contar
* [Contar das cartas que escreveu e não mandou.] # tend:presenca=1
  ~ cap6_contou = cap6_contou + 1
  Aren conta. Ela ri uma vez, curto, sem alegria.
  Então nós dois fizemos isso. # fala:MARA
  -> contar
* [Parar aqui.] # tend:fuga=1
  -> fim
* ->
  -> fim
= fim
{not cap6_porto_velho && cap4_seris != "derrotou": Mara já sabe de Porto Velho. A Seris passou por Salmar. Ela não o corrige. Só espera que ele termine.}
Eu acredito que você sofreu. # fala:MARA
Pausa.
Isso não muda o que você fez comigo. # fala:MARA
Eu sei. # fala:AREN
Não sei se sabe. # fala:MARA
Aren olha para o mapa.
Talvez eu tenha passado tanto tempo tentando voltar que esqueci que você também estava indo para algum lugar. # fala:AREN
~ cap6_aren = true
Mara não responde.
-> END

// ---------------------------------------------------------------- Cena 6
== cap6_noite ==
{not cap6_aren: A mesa da casa de hóspedes está vazia. -> END}
{cap6_noite: Os dois mapas continuam lado a lado. Ninguém mexeu neles. -> END}
Na casa de hóspedes, uma mesa com dois mapas lado a lado. Mara deixou ali sem dizer nada.
Um é o antigo: o que os dois desenharam no ano 2, com a estrada que termina no mar.
O outro é dela. Só dela.
* [Olhar o antigo.]
  A letra dele e a dela, misturadas. Os três lugares: a casa, o campo, o mar.
  {prologo_circulo: No canto, o círculo que ele deixou.|No canto, a mancha cinza de um círculo apagado.}
* [Olhar o novo.]
  Correntes, baixios, um farol. Círculos em quase todo lugar onde ela ainda não sabia.
- Aren põe os dois mapas um sobre o outro, contra a luz da vela.
~ cap6_noite = true
Onde o mapa antigo terminava no mar, o novo continua. Há caminhos ali, agora. Vários. # cena:noite_mapas
-> END
