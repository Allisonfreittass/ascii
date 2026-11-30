# Trilhas gravadas: seções de calma e clímax

As trilhas do usuário (`jogo/audio/*.mp3`) crescem ao longo da faixa: começo calmo, um meio longo e o clímax no fim, com alguns vales calmos no meio. O jogo não toca a faixa do começo ao fim: toca **a seção que combina com o momento** e fica em laço dentro dela até o momento mudar (transição de 3 s entre seções; `audio/sound.gd`, `SECTIONS`).

## Como as seções foram medidas

Intensidade (RMS) a cada 2 s com `ffmpeg astats`, suavizada em 10 s. Cada caractere abaixo é 2 s (de `' '` silêncio a `@` mais forte):

```
ambinteacao   =%%##%#+##**##**%%######%%###**%#######%#%##*+#%##%###%###%*##%##%###%%###+==%######%###%##%%%%%%#+##%#%%***#+-
boss1         +**+****+#****#**###**##*###########*###%%########%#####%###%####%####%##%##%#%%%#%%%%%%%%%%%%%%%@%%*-
boss2         :+******+##+===******##**#**##*#**#####**############*##########%##%#######%#*#%#####%%%%%%##+:---=%%%*-
boss3         +=:*+==**+**+**+*******#***###*###*#############*####==*#############################%#####%##%%#+*#*.
boss4         -++===###*#*+#####*+###%#*####%##%##%%#%#+##**==#%##%##%%%%%#%%%%%%%@#%%@%%%%@@%@%@%*#*#++=##=
```

## Seções (segundos)

| Faixa | abertura | meio | clímax | pausa |
|---|---|---|---|---|
| boss1 (Garran) | 0–28 | 30–136 | 138–196 | 6–28 |
| boss2 (Seris) | 0–16 | 16–118 | 120–182 | 186–200 (a quebra antes do fim) |
| boss3 (Edran) | 0–24 | 26–118 | 120–192 | 96–106 (o vale `==`) |
| boss4 (o Homem que Voltou) | 0–20 | 22–112 | 114–164 | 90–100 (o vale `==`) |
| ambientação | calmo 0–120 | alerta 198–224 | tenso 166–202 | |

## Quando cada seção toca

- **abertura:** ao entrar na arena (com Garran, durante a conversa). Dura até a luta começar, ou 14 s.
- **meio:** a luta começou (a barra do chefe aparece cheia depois de pelo menos 6 s de abertura).
- **clímax:** o chefe passou da metade da vida (`Events.boss_bar` com fração ≤ 0,5). Fica em laço até o fim da luta.
- **pausa:** um vale calmo, com volta sozinha para a seção de antes: a figura parada no meio da luta (Cap. 7: "a música também espera"), Seris pedindo distância (Cap. 4).
- **ambientação:** calma explorando. Briga com inimigos comuns: o trecho **alerta** (198–224 s: tem corpo, mas bem menos brilho e percussão que o tenso; medido com `highpass=f=3000` + `astats`). O **tenso** (rápido, empolgado) só no perigo de verdade: 4 ou mais inimigos lutando, ou Aren com menos de 35% da vida (sai com 3 ou menos e 45%, para não trocar a cada golpe). Pedido do usuário: "usa um trecho mais contido pra inimigos comuns".
- Chefe resolvido ou Aren caído: volta à ambientação calma.

Seris, Edran e a figura agora mandam a vida pela `Events.boss_bar` a cada golpe (Garran já mandava). Teste: `--musica-test`.

**Arquivos de seção:** cada seção é um arquivo próprio em `jogo/audio/secoes/<faixa>_<seção>.mp3`, cortado da faixa sem recodificar (`ffmpeg -ss A -to B -i faixa.mp3 -c copy`). O jogo toca sempre do começo de um arquivo curto: pular para o meio de um MP3 custa ~0,5 ms por segundo de faixa na thread principal (80 ms para chegar ao clímax), um soluço visível no meio da luta. O laço também volta ao começo do arquivo, com transição.

Para trocar os tempos (faixa nova, outra mixagem): medir de novo com o comando de `ffmpeg` acima, editar `SECTIONS` em `audio/sound.gd` e cortar os arquivos de seção de novo.
