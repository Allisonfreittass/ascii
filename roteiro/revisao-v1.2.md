# Revisão do roteiro — v1.2

Leitura completa de `o-ultimo-mapa.md` com a skill `.claude/skills/roteiro-escolhas`. O texto tem voz forte: frases curtas, subtexto e personagens que não existem para servir Aren. Os problemas são de estrutura de escolha, não de escrita.

## O que já foi feito nesta versão

| | Mudança |
|---|---|
| Prólogo, Cena 1 | Mara desenha o **círculo** (a marca dela) no espaço vazio do mapa; primeira escolha pequena (deixar ou apagar). O círculo já aparecia no Cap. 3 sem origem. |
| Prólogo, Cena 2 | Despedida reescrita: a **promessa das neves** da premissa vira opção; **silêncio com tempo** (três toques da corneta); cada opção com custo explícito; **gesto final** com a bússola. |
| Consistência | O mapa fica com Aren em todos os ramos (a v1.1 dava o mapa a Mara na Escolha C e o Cap. 6 quebrava). |
| Ecos | Uma linha de lembrança no Cap. 1 para cada resposta; Mara lembra a frase exata no Cap. 6, Cena 3; a bússola é devolvida ali. |
| Cronologia | A legenda da chegada dizia "ano 15"; o jogo acontece no ano 16 (a carta chegou no ano 15). |

## Problemas encontrados, por prioridade

### 1. ~~A última decisão principal não está escrita (Cap. 8)~~ — escrita (v1.2)
"O jogador recebe a última decisão principal" — mas o roteiro não diz quais são as opções, nem o texto. É o ponto de virada que mais pesa nos finais (`estado-narrativo.md` §5). **Proposta:** escrever com as mesmas técnicas da despedida: Mara pergunta algo que ecoa a noite do portão; opções que custam (ficar em Salmar e pedir nada / partir e mandar cartas / perguntar o que ela quer e aceitar a resposta / silêncio com o farol girando como relógio).

### 2. Escolhas listadas sem reação escrita
Várias escolhas aparecem só como lista, com "a resposta influencia o restante da relação", mas sem a fala de quem ouve:
- Cap. 2, Elian ("Lembro." / "Não quero falar sobre isso." / "Fiz o que precisava." / "Penso nela todos os dias.").
- Cap. 3, a guarda do portão e Neris (pressionar, perguntar, admitir medo, aceitar).
- Cap. 6, Cena 5 (perguntar se ela ainda está com essa pessoa / falar do relacionamento / só escutar).
- Cap. 7 e 5: insígnias (guardar, destruir, deixar).
Sem a reação e sem um eco depois, essas escolhas parecem falsas. **Escritos na v1.2:** Elian (eco no Cap. 6), a guarda (eco em Neris), Neris (eco no Cap. 6) e o Cap. 6, Cena 5 (as duas vidas de Mara e a insistência). Faltam as insígnias (Caps. 5 e 7). **Proposta:** para cada uma, escrever a reação no corpo do outro e marcar onde ela volta.

### 3. Falas repetidas que gastam o efeito
- **"Você demorou."** é a primeira fala de Mara no farol, a mais importante do jogo, e Ysra já diz a mesma coisa no Cap. 3. Sugestão para Ysra: "Treze anos. O arquivo tem registro de gente que voltou mais rápido de mais longe."
- ~~**"Não sei se sabe."** repetida no Cap. 8~~ — trocada por "Você aprendeu a dizer isso." / "Estou tentando aprender o que significa." (v1.2)

### 4. Ecos intencionais a preservar
- "Porque ainda não terminei." / "Você sempre diz isso." (prólogo) volta na figura do Cap. 7 ("Para terminar." / "Você sempre diz isso."). É o melhor eco do roteiro: manter, e a figura pode usar o tom exato de Mara.
- O círculo de Mara (prólogo → árvore do Cap. 3 → mapa novo do Cap. 6).
- No Final IV, "Posso prometer que não vou usar essa promessa para decidir por você" ganha força com a promessa do prólogo. **Proposta:** se a promessa foi A (neves), Mara responde: "Da última vez você prometeu as neves." Aren: "Por isso dessa vez prometo menos."

### 5. Calor antes da perda
O prólogo agora tem uma cena curta de intimidade (o círculo). O Cap. 6 começa direto no confronto; o Cena 6 ("O silêncio", os dois mapas na mesa) é o melhor respiro emocional do jogo e deveria vir antes de "O passado de Mara" (Cena 5), para o jogador chegar à revelação mais devagar. **Proposta:** trocar a ordem 5 ↔ 6, ou dividir a noite.

### 6. Pequenas
- Cap. 2, Elian: "Penso nela todos os dias." — "nela" é a noite, mas o jogador vai ler Mara. Se a ambiguidade não for intencional: "Penso naquela noite todos os dias."
- Final II: "Não é um convite. É apenas uma luz." — bonito; manter. Final III: "A luz se apaga quando amanhece" repete a imagem da luz. Bom como espelho; conferir que o Final II e o III nunca aparecem na mesma partida (não aparecem: finais exclusivos).

## Variáveis do Ink e onde são lidas

| Variável | Escrita | Lida |
|---|---|---|
| `prologo_promessa` | prólogo, despedida | Cap. 1 (lembrança), Cap. 6 Cena 3 (roteiro; ainda não está em Ink) |
| `prologo_gesto` | prólogo, gesto | Cap. 1 (bússola), Cap. 6 Cena 3 (roteiro) |
| `prologo_circulo` | prólogo, cena 1 | prólogo (`depois`); **sugestão:** Cap. 3, a árvore: se apagou, o círculo de Mara na árvore é o primeiro que ele vê inteiro |
| `prologo_mapa` | prólogo, cena 1 | prólogo |
| `cap2_elian`, `cap2_elian_gesto` | Cap. 2 | Cap. 6, Cena 4 (`cap6_oren`) |
| `cap3_procura` | Cap. 3, guarda | Cap. 3, Neris |
| `cap3_neris`, `cap3_neris_respeitou` | Cap. 3, Neris | Cap. 6 (`cap6_neris`); cálculo do Final IV |
| `cap6_passado`, `cap6_insistiu_relacionamento` | Cap. 6, Cena 5 | cálculo do Final IV |
| `cap8_decisao`, `cap8_gesto` | Cap. 8 | finais (pesos) |

## Garantia do final bom

As escolhas de Aren podem levá-lo ao Final IV. Testado em `--narrative-test` com os pesos reais das cenas escritas:
- um Aren presente (medo no portão, conta de Oren a Elian, respeita Neris, protege os moradores, promete as cartas) chega ao Final IV quando Mara está sozinha;
- quem começa mal (prometeu as neves, "fiz o que precisava") e muda depois também chega;
- uma única decisão ruim no Cap. 8 não leva ao Final III.

## Próximo passo sugerido
As escolhas das insígnias (Caps. 5 e 7) e a ordem das cenas 5 e 6 do Cap. 6 (item 5).
