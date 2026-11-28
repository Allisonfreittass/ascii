# Teste da fatia vertical (M8)

Teste com 5 pessoas que não conhecem o projeto. O objetivo é responder as perguntas de `fatia-vertical.md` §5. Não é um teste de dificuldade nem de bugs: é para saber se o jogo comunica sem explicação.

## Preparação

- Computador com o jogo aberto na tela de título, som ligado (fones de ouvido de preferência), tela cheia em 1920×1080.
- Apague os saves antigos (`~/Library/Application Support/Godot/app_userdata/O Último Mapa/`, a pasta `saves/` e o arquivo `perfil.json`) para cada pessoa começar do zero.
- O jogo grava sozinho um registro da sessão em `.../O Último Mapa/teste/sessao_<data>.json`. Nada sai do computador.
- O observador senta ao lado, com esta folha, e **não fala** durante o jogo. Tecla **F6** marca um momento na linha do tempo do registro (algo para perguntar depois).

## Roteiro

1. Diga só: "É um jogo sobre um homem voltando para casa. Jogue como quiser, eu não posso ajudar. Pode pensar em voz alta." Mostre os controles impressos (linha de atalhos da HUD).
2. Deixe jogar de 25 a 40 minutos, do título até depois de Garran (ou até 45 minutos).
3. Anote: onde a pessoa parou, o que comentou em voz alta, onde se perdeu, onde morreu.
4. Entrevista curta logo depois (abaixo). Grave as respostas com as palavras da pessoa.

## Entrevista (uma pergunta por item de §5)

1. **Mapa.** "Você abriu o mapa? O que eram as duas camadas? Por que elas são diferentes?" (Sem dizer "antigo" e "atual" antes da resposta.)
2. **Garran.** "Como você venceu (ou por que perdeu) o porta-estandarte? Teve um momento em que ele ficava aberto?"
3. **A luz.** "Você reparou em alguma luz no caminho? O que achou dela?" Se sim: "Ela aparecia na água?"
4. **A capela.** "O que você escreveu no livro da capela? Por quê?"
5. **A imagem.** "A imagem em caracteres cansou em algum momento? Quando?"
6. Livre: "Qual momento você lembraria amanhã?"

## Folha de observação

| Pessoa | Duração | Abriu o mapa? | Puniu Garran sozinho? | Comentou a luz? | Capela: o quê / por quê | Cansaço | Notas (F6) |
|---|---|---|---|---|---|---|---|
| 1 | | | | | | | |
| 2 | | | | | | | |
| 3 | | | | | | | |
| 4 | | | | | | | |
| 5 | | | | | | | |

## Juntar os números

Depois das cinco sessões:

```
godot --headless --path jogo --script res://tools/playtest_report.gd
```

Imprime uma linha por sessão (minutos, aberturas do mapa, janelas de Garran abertas e punidas, segundos com a luz da torre na tela, o registro da capela, mortes) e uma linha por pergunta de §5. Os números apontam; a resposta vem da entrevista.

## O que fazer com o resultado

| Sinal | Resposta (fatia-vertical.md §4) |
|---|---|
| Ninguém explica a diferença dos mapas | Diferenças mais visíveis na tela do mapa; a fala "Não era assim." mais cedo |
| Menos de 3 punem a janela de Garran | Aviso mais forte na camada nítida; janela mais longa na primeira vez |
| Ninguém comenta a luz | Luz mais isolada (anel vazio maior), passar perto dela na estrada |
| Não lembram o que escreveram na capela | O texto do livro mais tempo na tela; eco na estrada mais claro |
| A imagem cansa antes de 30 min | Densidade menor em áreas abertas; mais pausa (silêncio, céu) entre trechos |
