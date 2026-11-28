---
name: roteiro-escolhas
description: Use ao escrever ou revisar roteiro, cenas, diálogos e escolhas do jogo O Último Mapa (arquivos roteiro/*.md e jogo/narrative/ink/*.ink): quando uma escolha "não tem peso", "não emociona", parece óbvia ou certa/errada, quando uma cena precisa de mais emoção, ou ao revisar consistência do roteiro.
---

# Escolhas com peso e cenas que emocionam — O Último Mapa

Fontes: as regras de estrutura vêm das skills `dialogue-systems` e `visual-novel` (gamedev-skills/awesome-gamedev-agent-skills). As técnicas de emoção **não estão em nenhuma skill pública**; são ofício de roteiro (escrita para teatro, cinema e jogos narrativos), registradas aqui como guia do projeto.

## 1. Antes da escolha: fazer o jogador se importar

- **Calor antes da perda.** Uma despedida só dói se o jogador viveu um momento bom com a pessoa. Dê uma cena curta de intimidade antes (uma piada interna, um ritual, um gesto que se repete depois).
- **Objeto com memória.** Um objeto físico (o mapa, a bússola, o círculo que Mara desenha) carrega a emoção melhor que uma fala. Faça ele aparecer antes, no meio e depois.
- **Subtexto.** As personagens não dizem o que sentem; dizem outra coisa. "Antes das primeiras neves?" é uma pergunta sobre medo, não sobre o calendário.

## 2. A escolha em si

- **Sem resposta certa.** Cada opção protege uma coisa e sacrifica outra. Se uma opção é claramente a "boa", não é escolha. Teste: para cada opção, escreva o que ela custa. Se não custa nada, reescreva.
- **Opções são o que Aren faria, não rótulos de virtude.** Nada de "Ser honesto" / "Mentir". Use a frase dele, curta, com a voz dele.
- **O silêncio é uma opção.** Aren é evasivo; não responder é uma resposta. Use tempo (`# tempo:N` + `# silencio` no Ink): se o jogador hesita, a hesitação vira a escolha. O jogo marca o tempo com algo da cena (a corneta do exército), nunca com um cronômetro numérico.
- **Gesto depois da fala.** Uma segunda escolha pequena e física (segurar a mão, pegar o objeto, ir embora) fecha a cena e pesa mais que palavras.
- **No máximo 4 opções.** 3 ou 4, cada uma uma postura diferente (as tendências do jogo: imposição, fuga, presença). Nunca duas opções que significam a mesma coisa.

## 3. Depois da escolha: cobrar

- **A outra pessoa reage, e a reação custa.** Mara não aprova nem reprova; ela muda um pouco (para de sorrir, guarda o objeto, olha o portão). Mostre a reação no corpo, não em julgamento.
- **Eco imediato.** Na próxima cena ou capítulo, uma linha lembra o que foi dito (diferente para cada opção).
- **Eco tardio.** Toda escolha importante volta palavra por palavra num momento grande (Cap. 6: Mara lembra a frase exata). Regra da skill `visual-novel`: "pelo menos uma fala posterior reage visivelmente". Escolha sem eco parece falsa.
- **Custo no trânsito, não no nó.** Pesos de tendência ficam na opção, não num nó revisitável (regra da `dialogue-systems`).

## 4. Ritmo da cena

- Falas curtas na tensão; uma pausa (linha de narração sem fala) antes da escolha.
- A última linha da cena é imagem, não explicação ("Ela não acena." em vez de "Ela está triste.").
- Não explique a emoção depois que ela aconteceu.

## 5. Revisão de consistência (sempre que mexer no roteiro)

- A premissa (Parte I) bate com as cenas? Ex.: "prometeu voltar antes das primeiras neves" precisa existir como escolha ou fato.
- Objetos: quem fica com o quê em cada ramo (o mapa fica com Aren em todos os ramos, porque o Cap. 6 depende disso).
- Toda variável do Ink tem um lugar onde é lida. Liste no fim da revisão as que não têm.

## 6. Verificação

```
godot --headless --path jogo --script res://tools/ink_check.gd   # todos os ramos chegam ao fim, variáveis e tags certas
```

Jogue a cena com cada opção (`--story=N`) e confira que a reação e o eco mudam. Peça ao usuário para jogar: emoção se mede jogando, não lendo.
