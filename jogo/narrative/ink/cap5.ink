// CAPÍTULO 5 — A IGREJA INUNDADA (roteiro, Cap. 5). Catedral de Halven.
// Cena 1: Edran (termina com "# cena:luta_edran": o Chefe 3 começa).
// Finalização e escolha da insígnia (cap5_fim). Cena 2: os mapas de Mara.
// Técnicas: .claude/skills/roteiro-escolhas.

VAR cap5_edran = ""
VAR cap5_insignia = ""
VAR cap5_mapas = false

// ---------------------------------------------------------------- Cena 1
== cap5_edran ==
{cap5_edran != "": -> depois}
A água cobre os bancos até o assento. Livros boiam abertos, as páginas viradas para baixo.
Perto do altar, uma vela acesa. Um homem magro de túnica escura dobra um pano com cuidado demais.
Ainda usa a espada. # fala:EDRAN
Ainda há quem queira tomá-la. # fala:AREN
Então a guerra não terminou. # fala:EDRAN
Terminou. # fala:AREN
Você acredita nisso porque conseguiu sobreviver. # fala:EDRAN
Ele chega mais perto. A água não faz barulho em volta dele.
Eu lembro de você. O das rotas. # fala:EDRAN
Você desenhava caminhos para os outros morrerem. # fala:EDRAN
* [Desenhava caminhos para o exército.] # tend:fuga=1
  ~ cap5_edran = "exercito"
  Desenhava caminhos para o exército. # fala:AREN
  É assim que prefere lembrar? # fala:EDRAN
* [Desenhava. E eles morriam.] # tend:presenca=2
  ~ cap5_edran = "admitiu"
  Desenhava. E eles morriam. # fala:AREN
  Edran para. Por um instante parece que vai dizer outra coisa.
  Pelo menos você não mente para a água. # fala:EDRAN
* [Eu cumpria ordens. Você abençoava.] # tend:imposicao=2
  ~ cap5_edran = "acusou"
  Eu cumpria ordens. Você abençoava. # fala:AREN
  Abençoava os que iam. Ninguém me pediu para abençoar os que ficaram. # fala:EDRAN
- Por que você continua aqui? # fala:AREN
Alguém precisa lembrar o que aconteceu. # fala:EDRAN
Isso não significa que precisa continuar acontecendo. # fala:AREN
Edran sorri, discretamente. Prende no peito uma insígnia antiga da cruzada.
Você ainda pensa que pode escolher quando a guerra termina. # fala:EDRAN
A água em volta dos bancos se mexe. Os reflexos não acompanham os bancos. # cena:luta_edran
-> END
= depois
{cap5_insignia == "": A água em volta dos bancos se mexe de novo. Edran não diz nada. # cena:luta_edran}
{cap5_insignia != "": O altar está vazio. A vela ainda queima.}
-> END

// ---------------------------------------------------------------- Finalização
== cap5_fim ==
Edran cai de joelhos perto do altar. A água leva a vela dele, apagada.
Você acha que acabou? # fala:EDRAN
Não sei. # fala:AREN
Então por que continua? # fala:EDRAN
Porque ainda estou vivo. # fala:AREN
Edran olha para a água.
Isso nunca foi suficiente para mim. # fala:EDRAN
A insígnia se solta do peito dele e afunda até o degrau do altar. Aren a pega.
* [Guardar a insígnia.] # tend:imposicao=1
  ~ cap5_insignia = "guardou"
  Aren guarda a insígnia junto da carta. Pesa mais do que parece. # item:insignia_edran
* [Destruir a insígnia.] # tend:fuga=1
  ~ cap5_insignia = "destruiu"
  Aren dobra o metal na borda do altar até ele partir. Joga os pedaços na água.
  Edran fecha os olhos.
* [Deixar no altar.] # tend:presenca=2
  ~ cap5_insignia = "altar"
  Aren põe a insígnia no altar, ao lado da vela apagada.
  Edran olha para ela. Não pega.
  Alguém precisa lembrar. # fala:AREN
- -> END

// ---------------------------------------------------------------- Cena 2
== cap5_mapas ==
{cap5_mapas: Os mapas continuam na mesa, secos, presos com pedras. -> END}
Numa sala lateral, acima da linha da água, mapas marítimos presos na mesa com pedras.
Rotas de barcos pequenos. Baixios marcados. Correntes desenhadas com setas que viram no meio, como ela fazia.
Aren conhece a letra antes de ler as palavras.
No canto de um deles: "Farol de Salmar — manutenção concluída."
Ao lado, uma linha curta que termina num pequeno círculo.
Aren toca o papel.
Você continuou desenhando. # fala:AREN
~ cap5_mapas = true
Ele copia a costa no verso do mapa antigo, com cuidado para não errar as setas. # item:copia_mapa_mara
~ map_note("sala_lateral", "Farol de Salmar. A letra dela.", "pessoal")
-> END
