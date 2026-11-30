// PARTE VII — HISTÓRIAS SECUNDÁRIAS (roteiro §30–34) e o epílogo secreto (§28).
// Pequenas histórias independentes, espalhadas pelo mundo contínuo
// (world/stream/side_stories.gd põe as pessoas e os objetos):
//   §30 A última entrega — o mensageiro na Estrada das Cinzas (cemitério); a
//       carta de Ivar vai para o irmão (Porto Velho), a mãe (Lúmen), o túmulo
//       ou fica com Aren; o mensageiro conta da caixa no arquivo de Ysra.
//   §31 O nome da ponte — a conselheira em Lúmen; o registro com Ysra e o
//       velho do cais de Porto Velho (a retirada de Varn); quem decide são os
//       moradores.
//   §32 O cartógrafo cego — em Lúmen.
//   §33 A casa das janelas acesas — na Estrada das Cinzas.
//   §34 O soldado que não voltou — Elian (a carroça) e Hask (Porto Velho).
//   §28 A carta sem resposta — a caixa de Ysra e, depois do final, a carta.
// Técnicas: .claude/skills/roteiro-escolhas.

VAR sec_entrega = ""
VAR sec_entrega_fim = false
VAR sec_caixa = false
VAR sec_carta = false
VAR sec_ponte_pedido = false
VAR sec_ponte_registro = false
VAR sec_ponte_sobrevivente = false
VAR sec_ponte = ""
VAR sec_cartografo = ""
VAR sec_janelas = ""
VAR sec_soldado_pedido = false
VAR sec_soldado_achou = false
VAR sec_soldado = ""
VAR sec_mara_aceita = false
VAR epilogo_destino = ""
VAR epilogo_oren = ""

// ================================================================ §30 A última entrega
== sec_mensageiro ==
{sec_entrega != "": -> depois}
Um homem com uma bolsa de couro atravessada no peito anda devagar pela beira da estrada. A bolsa está cheia. Ele tira uma carta, lê o nome, guarda de novo.
Você é do exército? # fala:MENSAGEIRO
Era. # fala:AREN
Então talvez saiba onde fica a companhia de Varn. # fala:MENSAGEIRO
Ele estende o envelope. O nome: IVAR, DA COMPANHIA DE VARN.
Aren conhece o nome. Ivar disse uma vez que o caminho era seguro. Foi Aren quem desenhou o caminho.
Ivar morreu há nove anos. # fala:AREN
Eu sei. # fala:MENSAGEIRO
Ele não guarda a carta. Fica com ela na mão, entre os dois.
Eu sei de quase todos. Continuo carregando. Não sei o que se faz com elas. # fala:MENSAGEIRO
Quem mandou foi a mãe. Mora em Lúmen. O irmão trabalha no cais de Porto Velho e não sabe que a carta existe. # fala:MENSAGEIRO
* [Levar ao irmão, em Porto Velho.] # tend:presenca=1
  ~ sec_entrega = "familia"
  Eu levo ao irmão. # fala:AREN
  Ele vai querer saber por que ela escreveu para um morto. # fala:MENSAGEIRO
* [Devolver à mãe, em Lúmen.] # tend:presenca=1
  ~ sec_entrega = "remetente"
  Devolvo à mãe. Alguém tem que dizer a ela até onde a carta foi. # fala:AREN
  O mensageiro abaixa os olhos. Ele nunca teve coragem de bater naquela porta.
* [Deixar no túmulo, no cemitério da estrada.] # tend:imposicao=1
  ~ sec_entrega = "tumulo"
  Ele está ali atrás. Deixo com ele. # fala:AREN
  Então é lá que ela chega. # fala:MENSAGEIRO
* [Guardar.] # tend:fuga=1
  ~ sec_entrega = "guardou"
  ~ sec_entrega_fim = true
  Deixa comigo. # fala:AREN
  O mensageiro não pergunta para quê.
- O mensageiro entrega a carta e ajeita a bolsa no ombro. Fica mais leve de um lado só. # item:carta_ivar
Depois do cerco, deixei uma caixa no arquivo de Lúmen. As cartas que eu não consegui entregar. Ninguém foi buscar. # fala:MENSAGEIRO
Talvez tenha alguma com o seu nome. # fala:MENSAGEIRO
~ sec_caixa = true
Ele segue pela estrada, para o leste, lendo o próximo envelope.
-> END
= depois
{sec_entrega_fim: O mensageiro conta as cartas da bolsa. Uma a menos.|O mensageiro aponta com o queixo o bolso onde Aren guardou a carta. Não diz nada.}
-> END

== sec_irmao ==
{sec_entrega == "familia" and not sec_entrega_fim: -> entrega}
{sec_entrega_fim and sec_entrega == "familia": O irmão de Ivar amarra cordas no cais. A carta continua por dentro da camisa, fechada. -> END}
Um homem amarra cordas no cais e não levanta os olhos.
Trabalho não falta. Falta gente. # fala:HOMEM DO CAIS
-> END
= entrega
Aren mostra o envelope. O homem lê o nome do irmão e limpa as mãos na calça antes de pegar.
É a letra da minha mãe. # fala:HOMEM DO CAIS
Ele não abre.
Ela escrevia toda semana. Pensei que tivesse parado. # fala:HOMEM DO CAIS
Ele guarda a carta por dentro da camisa e volta para as cordas. Amarra uma devagar e erra o nó.
~ usar_item("carta_ivar")
~ sec_entrega_fim = true
-> END

== sec_mae ==
{sec_entrega == "remetente" and not sec_entrega_fim: -> entrega}
{sec_entrega_fim and sec_entrega == "remetente": A mãe de Ivar varre a porta. Na janela, a carta, de pé contra o vidro. -> END}
Uma mulher varre a porta de casa. Varre de novo o que já varreu.
-> END
= entrega
Aren devolve o envelope. A mulher reconhece a própria letra antes de pegar.
Chegou até onde? # fala:MULHER
Até um homem que carrega todas as que não chegaram. # fala:AREN
Ela passa o dedo no nome do filho.
Então foi mais longe do que eu. # fala:MULHER
Ela entra e deixa a porta aberta. Depois de um tempo, Aren entende que não é um convite.
~ usar_item("carta_ivar")
~ sec_entrega_fim = true
-> END

== sec_tumulo ==
{sec_entrega == "tumulo" and not sec_entrega_fim: -> deixar}
Uma tábua com um nome cortado a faca: IVAR. Alguém prendeu um raminho seco embaixo.
{sec_entrega == "tumulo": Sob a pedra, ao pé da tábua, o canto de um envelope.}
-> END
= deixar
Uma tábua com um nome cortado a faca: IVAR.
Aren põe a carta sob a pedra, ao pé da tábua, onde a chuva não leva.
Chegou. Tarde, como todas.
~ usar_item("carta_ivar")
~ sec_entrega_fim = true
-> END

// ---------------------------------------------------------------- Ysra: a caixa e o registro
== sec_ysra ==
{sec_ponte_pedido and not sec_ponte_registro: -> ponte}
{sec_caixa and not sec_carta: -> caixa}
Ysra levanta os olhos do livro e volta a ele. Já disse o que podia.
-> END
= caixa
O mensageiro deixou uma caixa aqui. Cartas que não chegaram. # fala:AREN
Ysra pensa um tempo. Depois busca, no fundo da sala, uma caixa de madeira com o tampo empenado.
Ninguém pediu. Você é o primeiro. # fala:YSRA
Aren procura. Nomes, nomes, nomes. A maioria de gente que ele nunca vai conhecer.
Uma letra irregular. A dele. Ano 8. Para Mara, em Lúmen.
Nunca chegou.
* [Ler agora.]
  Aren abre. Lê a primeira linha e fecha de novo. Não é para ser lida aqui.
* [Guardar sem abrir.]
  Aren guarda a carta fechada, junto do mapa.
- Ysra anota alguma coisa no livro. Não pergunta o quê. # item:carta_aren
~ sec_carta = true
-> END
= ponte
Ysra traz um livro de capa verde antes de Aren terminar de pedir. Já sabia.
Ano 9. Antes do cerco fechar, o comandante Arken tirou as carroças da cidade pela ponte velha. Crianças, velhos, doentes. # fala:YSRA
Quatrocentos e doze nomes. Alguns ainda moram aqui. # fala:YSRA
Ela vira a página. A seguinte está em branco.
O resto não está nos livros. Está nas pessoas. # fala:YSRA
~ sec_ponte_registro = true
-> END

// ================================================================ §31 O nome da ponte
== sec_conselheira ==
{sec_ponte != "": -> fim}
{sec_ponte_pedido: -> volta}
Uma mulher com uma pasta de papéis embaixo do braço para Aren no meio da rua.
Você era da cruzada. Conheceu o comandante Arken? # fala:CONSELHEIRA
De nome. E de ordens. # fala:AREN
A ponte velha, depois dos Campos de Veyr, tem o nome dele. Metade da cidade quer arrancar a placa. A outra metade quer pôr flores. # fala:CONSELHEIRA
Ninguém sabe o que ele fez. Só o que cada um lembra. # fala:CONSELHEIRA
Os registros do cerco estão com a Ysra. E tem um velho no cais de Porto Velho que estava na retirada de Varn. # fala:CONSELHEIRA
A decisão é nossa. Mas a gente queria decidir sabendo. # fala:CONSELHEIRA
~ sec_ponte_pedido = true
-> END
= volta
{not sec_ponte_registro or not sec_ponte_sobrevivente: Ainda falta ouvir alguém? O arquivo e o cais. # fala:CONSELHEIRA}
{not sec_ponte_registro or not sec_ponte_sobrevivente: -> END}
Então? O que ele fez? # fala:CONSELHEIRA
* [Contar tudo: os que ele tirou da cidade e os que deixou na estrada.] # tend:presenca=2
  ~ sec_ponte = "tudo"
  Aren conta as carroças e conta Varn. Não escolhe qual pesa mais.
  Ela escreve as duas coisas na mesma folha, uma embaixo da outra.
  Vai ser uma reunião comprida. # fala:CONSELHEIRA
* [Contar só o salvamento.] # tend:fuga=1
  ~ sec_ponte = "salvamento"
  Aren fala das carroças e dos quatrocentos e doze nomes. Não fala de Varn.
  Ela respira aliviada. Aren não corrige.
  Então a placa fica. # fala:CONSELHEIRA
* [Contar só a retirada.] # tend:imposicao=1
  ~ sec_ponte = "retirada"
  Aren fala de Varn. Do grito. Não fala das carroças que saíram antes do cerco fechar.
  Então ela cai. # fala:CONSELHEIRA
* [Dizer que não cabe a ele.] # tend:fuga=1
  ~ sec_ponte = "nada"
  Não cabe a mim dizer. # fala:AREN
  Cabia a você contar. Decidir é que não. # fala:CONSELHEIRA
- -> END
= fim
{sec_ponte == "tudo": A reunião ainda não terminou. Dizem que a placa nova vai ter o nome dele e, embaixo, o dos que ficaram na estrada.}
{sec_ponte == "salvamento": Pintaram de novo a placa da ponte. Alguém pôs flores.}
{sec_ponte == "retirada": Arrancaram a placa da ponte. Ficou o prego.}
{sec_ponte == "nada": A conselheira ainda carrega a pasta. Está mais grossa.}
-> END

== sec_velho ==
{not sec_ponte_pedido or sec_ponte_sobrevivente: Um velho remenda velas no chão do cais. Canta baixo, sem letra. -> END}
Um velho remenda uma vela no chão do cais. Quando Aren fala em Arken, a agulha para.
Eu estava na retirada de Varn. # fala:VELHO
Chovia. A coluna andava e quem caía ficava. Ele passava a cavalo gritando a mesma coisa. # fala:VELHO
Se parar, todos morrem. # fala:VELHO
{cap1_capela_lida: Aren já ouviu essa frase. Na capela, dentro da própria cabeça.}
Ele tinha razão. Por isso é pior. # fala:VELHO
A agulha volta a entrar na lona.
~ sec_ponte_sobrevivente = true
-> END

// ================================================================ §32 O cartógrafo cego
== sec_cartografo ==
{sec_cartografo != "": O velho continua desenhando de memória. Uma linha da costa saiu torta. Ele não corrige. -> END}
Um velho desenha num papel grosso de olhos abertos, sem ver. Os dedos da mão esquerda medem a distância entre as linhas.
Você cheira a estrada. # fala:CARTÓGRAFO
Venho do oeste. # fala:AREN
Então me descreve a Estrada das Cinzas. Faz vinte anos que não passo por lá. # fala:CARTÓGRAFO
* [Descrever as rotas: distâncias, vaus, o que é seguro.] # tend:imposicao=1
  ~ sec_cartografo = "rotas"
  Aren dá as distâncias certas. O velho desenha, satisfeito, e não pergunta mais nada.
* [Descrever o que mudou: os campos queimados, as casas vazias.] # tend:presenca=1
  ~ sec_cartografo = "mudou"
  O velho para a mão no meio de uma linha.
  Eu desenhei aquilo verde. # fala:CARTÓGRAFO
* [Descrever as pessoas: Elian, a carroça, o cemitério.] # tend:presenca=2
  ~ sec_cartografo = "pessoas"
  O velho não desenha enquanto Aren fala. Só escuta.
- Um mapa não mostra tudo que existe. # fala:CARTÓGRAFO
Então para que serve? # fala:AREN
Para ajudar alguém a encontrar o que procura. Às vezes, isso já é suficiente. # fala:CARTÓGRAFO
-> END

// ================================================================ §33 A casa das janelas acesas
== sec_janelas ==
{sec_janelas != "": -> depois}
Todas as janelas da casa estão acesas, até as que dão para o campo vazio.
Um homem troca a vela de uma janela por outra nova.
A gente deixava uma luz para quem chegasse tarde. # fala:HOMEM
Minha mulher chegava sempre tarde. Do mercado, da casa da irmã. Da cruzada, não chegou. # fala:HOMEM
Ele acende a vela nova com a velha.
Continuo acendendo. Já não sei se é para ela ou para mim. # fala:HOMEM
A moldura da janela do canto está podre. A vela de lá apaga com o vento.
* [Consertar a moldura.] # tend:presenca=1
  ~ sec_janelas = "consertou"
  Aren corta uma tábua, prega, calafeta com barro. Leva a tarde.
  A vela do canto para de tremer.
  O homem não agradece. Acende mais uma.
* [Só conversar.] # tend:presenca=1
  ~ sec_janelas = "conversou"
  Aren fica. Falam da estrada, do preço do sal, de nada.
  Quando ele vai embora, as janelas continuam acesas atrás dele.
* [Dizer que ela não vai voltar.] # tend:imposicao=2
  ~ sec_janelas = "disse"
  Ela não vai voltar. # fala:AREN
  Eu sei. # fala:HOMEM
  Ele acende a vela assim mesmo.
- -> END
= depois
{sec_janelas == "consertou": A janela do canto continua firme. A vela não treme.|A janela do canto apaga com o vento. O homem acende de novo.}
-> END

// ================================================================ §34 O soldado que não voltou
// (Elian: cap2_elian leva para cá depois da primeira conversa)
== sec_soldado ==
{sec_soldado != "": -> fim}
{sec_soldado_achou: -> contar}
{sec_soldado_pedido: Hask. No cais de Porto Velho, se estiver vivo. Uma cicatriz no queixo. # fala:ELIAN}
{sec_soldado_pedido: -> END}
Elian bate o pino da roda, duas vezes, como quem bate numa porta.
Tinha um da companhia que saiu vivo de Varn. Hask. Me carregou um pedaço do caminho. # fala:ELIAN
Ouvi dizer que trabalha no cais de Porto Velho. Nunca voltou para Varn. # fala:ELIAN
Se você passar por lá... só quero saber se ele está vivo. # fala:ELIAN
~ sec_soldado_pedido = true
-> END
= contar
Elian para o martelo quando vê Aren.
E então? # fala:ELIAN
* [Contar onde ele está.] # tend:presenca=1
  ~ sec_soldado = "contou"
  Está vivo. No cais de Porto Velho. Não quer voltar. # fala:AREN
  Elian fica com o martelo parado.
  Então eu sei onde ir, se um dia precisar. # fala:ELIAN
  Ele não vai.
* [Dizer que está vivo, sem dizer onde.] # tend:presenca=1
  ~ sec_soldado = "vivo"
  Está vivo. Pediu para não dizer onde. # fala:AREN
  Elian ri, curto.
  É bem dele. # fala:ELIAN
* [Dizer que não o encontrou.] # tend:fuga=1
  ~ sec_soldado = "mentiu"
  Não encontrei. # fala:AREN
  Elian volta ao pino. As batidas ficam mais fortes.
- -> END
= fim
Elian bate o pino da roda, duas vezes. Não levanta os olhos.
-> END

== sec_hask ==
{not sec_soldado_pedido: Um homem com uma cicatriz no queixo carrega sacos de sal. Não para. -> END}
{sec_soldado_achou: Hask carrega sacos de sal. Acena com a cabeça, uma vez. -> END}
Um homem com uma cicatriz no queixo carrega sacos de sal. Para quando ouve o nome de Elian.
Ele ainda tem a perna? # fala:HASK
Uma. A outra é de madeira. # fala:AREN
Hask larga o saco no chão.
Diz que estou vivo. Só isso. # fala:HASK
Não volto para Varn. Lá todo mundo sabe quem eu carreguei e quem eu larguei. # fala:HASK
* [Ele não precisa saber onde você está.] # tend:presenca=1
  Hask assente devagar, como quem não esperava ser ouvido.
* [Ele perguntou por você. Vá ver ele.] # tend:imposicao=1
  Hask pega o saco de novo.
  Você também não voltou para casa, cartógrafo. # fala:HASK
- Ele volta ao trabalho. Carrega o saco até o fim do cais.
~ sec_soldado_achou = true
-> END

// ================================================================ §28 A carta sem resposta
// Depois do final, se Aren achou a própria carta na caixa de Ysra e guardou o
// mapa antigo (prologo_mapa). A escolha não muda o final.
== epilogo_carta ==
Aren tira do casaco a carta que nunca chegou. A letra irregular, a dele, do ano 8.
Tenho medo de voltar e descobrir que você não esperou.
Tenho mais medo de que você tenha esperado por alguém que eu já não sou.
Às vezes penso que, se conseguir desenhar o caminho de volta, tudo ficará como antes.
Mas os mapas não mostram o que acontece com as pessoas enquanto estamos longe.
Não sei se você ainda me ama.
Não sei se ainda sou capaz de amar sem pedir alguma coisa em troca.
Só sei que estou cansado de continuar indo embora.
* {sec_mara_aceita} [Entregar a carta a Mara.]
  ~ epilogo_destino = "entregou"
  Mara olha o envelope um tempo antes de pegar. Não abre na frente dele.
* [Deixá-la no farol.]
  ~ epilogo_destino = "farol"
  Aren deixa a carta no parapeito da lanterna, presa com uma pedra. A luz passa por cima dela a cada volta.
* [Queimá-la.]
  ~ epilogo_destino = "queimou"
  Aren acende a ponta na vela. O papel demora a pegar. Depois vai depressa.
* [Guardá-la.]
  ~ epilogo_destino = "guardou"
  Aren dobra a carta pelas mesmas marcas e guarda junto do mapa.
- O que ele nunca conseguiu dizer fica onde ele deixou.
{cap1_oren_registro != "": -> oren}
-> END
= oren
No mapa antigo, perto de Varn, uma anotação com a letra de Aren: "Local onde Oren morreu."
* [Manter.]
  ~ epilogo_oren = "manteve"
  Aren deixa como está.
* [Reescrever: "Oren chamou meu nome aqui."]
  ~ epilogo_oren = "reescreveu"
  ~ map_note("capela", "Oren chamou meu nome aqui.", "pessoal")
  Aren risca a anotação e escreve outra embaixo. A letra sai mais firme do que ele esperava.
* [Apagar.]
  ~ epilogo_oren = "apagou"
  Aren passa o polegar até a tinta virar uma mancha cinza.
- -> END
