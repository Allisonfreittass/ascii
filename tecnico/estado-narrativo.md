# Estado narrativo

Implementa a Parte VIII do roteiro: tendências, consequências em três níveis e finais. Autoload `NarrativeState`, com o diálogo em Ink.

## 1. Três camadas de estado

| Camada | O que guarda | Exemplo |
|---|---|---|
| **Flags** | Fatos que aconteceram. Valores simples. | `cap1.soldado = "ajudou"`, `cap1.estandarte = "enterrado"` |
| **Log de escolhas** | Cada escolha com capítulo, pesos de tendência e momento | `{id: "neris.pressionar", cap: 3, pesos: {imposicao: 2}}` |
| **Tendências** | Derivadas do log; nunca editadas à mão | `imposicao`, `fuga`, `presenca` por capítulo |

A regra mais importante: **tendência é calculada a partir do log, não somada diretamente.** Assim dá para mudar pesos durante o balanceamento sem invalidar saves.

## 2. Convenção de nomes de flags

`<capitulo>.<assunto>` em minúsculas, sem acento: `prologo.promessa`, `cap1.oren_registro`, `cap3.neris_respeitou`, `cap4.seris_resolucao`.

Valores possíveis ficam documentados num único arquivo, `narrative/flags.md`, gerado a partir das declarações `VAR` dos arquivos Ink.

## 3. Pesos das escolhas

Cada opção de diálogo ou ação relevante recebe pesos. Em Ink, por tags:

```ink
* [Espere por mim.] # tend:imposicao=1
  ~ prologo_promessa = "esperar"
* [Viva como quiser. Eu volto quando puder.] # tend:fuga=1
  ~ prologo_promessa = "viver"
* [Queria poder escolher isso com você.] # tend:presenca=1
  ~ prologo_promessa = "escolher"
```

O `InkBridge` lê as tags `tend:` da opção escolhida e emite `Events.choice_made(id, pesos)`.

Ações fora do diálogo também pesam. Por exemplo, atacar um NPC neutro dá `imposicao=2`, e sair de uma conversa pela distância dá `fuga=1`. Essas ações emitem o mesmo evento a partir do código.

**Escala:** 1 = leve, 2 = clara, 3 = definidora. Poucas escolhas devem valer 3: os pontos de virada listados em §5.

## 4. Padrão, não ato isolado

O roteiro pede que o jogo interprete padrões. O cálculo:

- Para cada capítulo, somam-se os pesos de cada tendência.
- O **padrão atual** é uma média móvel ponderada dos últimos três capítulos (pesos 0,5 / 0,3 / 0,2, do mais recente ao mais antigo).
- O **padrão dominante** é a tendência com maior valor, desde que supere a segunda por pelo menos 20%. Senão, o padrão é "misto".

Contexto pode inverter um peso. Exemplo: usar força para proteger os moradores na luta com Seris pesa `presenca`, não `imposicao`. Isso é decidido no dado da escolha, nunca no cálculo.

## 5. Pontos de virada

Escolhas com peso 3, que mais influenciam os finais:

| Momento | Opção | Peso |
|---|---|---|
| Cap. 3, Neris | Pressionar | imposição 3 |
| Cap. 3, Neris | Aceitar a recusa | presença 3 |
| Cap. 4, Seris | Proteger os moradores ou recuar | presença 3 |
| Cap. 6, Cena 4 | Omitir Porto Velho | fuga 3 |
| Cap. 6, Cena 5 | Insistir sobre o relacionamento de Mara | imposição 3 |
| Cap. 8 | Última decisão (ver §6) | conforme a opção |

## 6. Cálculo dos finais

```
mara_vida = estado inicial da vida de Mara (ver abaixo)
padrao    = padrão dominante dos capítulos 6–8
geral     = padrão dominante do jogo inteiro

se padrao ∈ {imposicao, fuga} e geral ∈ {imposicao, fuga}:
    → Final III — O homem que não mudou
senão se mara_vida == "com_alguem":
    → Final II — Ela seguiu em frente
senão se padrao == presenca e geral ∈ {presenca, misto}
        e cap3.neris_respeitou e não cap6.insistiu_relacionamento:
    → Final IV — Uma tentativa
senão:
    → Final I — Uma pessoa desconhecida
```

**Estado inicial da vida de Mara.** O roteiro diz que a vida atual dela "não é inteiramente determinada por Aren". Para respeitar isso, `mara_vida` (`"sozinha"` ou `"com_alguem"`) é definido **no início de um novo jogo** e não muda depois. As falas do Cap. 6, Cena 5 dependem desse valor. **[decisão sua]** Pode ser sorteado (cada partida é diferente e o jogador não consegue "ganhar" Mara) ou fixo por design.

Garantias que o cálculo precisa cumprir (testes automatizados):

- Nenhuma escolha isolada leva ao Final III.
- Existe ao menos um caminho para cada final a partir de qualquer escolha do prólogo.
- O Final IV nunca é alcançável quando `mara_vida == "com_alguem"`.

## 7. Integração com Ink

- Um arquivo `.ink` por capítulo, compilados num único JSON pelo plugin.
- Variáveis Ink espelham as flags (`VAR cap1_estandarte = ""`). O `InkBridge` sincroniza nos dois sentidos ao iniciar e terminar cada conversa.
- Funções externas do Ink chamam o jogo, por exemplo `EXTERNAL map_add(id)` e `EXTERNAL tendencia_dominante()`.
- Personagem e retrato vêm de tags na linha: `# fala:MARA`.
- Não existe medidor visível em nenhuma tela.

## 8. Sinais diegéticos

Implementação do §35 do roteiro:

| Sinal | Onde | Como |
|---|---|---|
| Fala dos NPCs | Ink | Funções `saudacao()` com variações por `tendencia_dominante()` |
| Anotações do mapa | `Cartography` | O tom da anotação automática segue o padrão atual (ver `cartografia.md` §5) |
| Postura em repouso | Animação de Aren | Três animações de idle; troca na entrada de cada região |

## 9. Ferramenta de depuração

Um painel só em builds de desenvolvimento (tecla F9): flags, log de escolhas, tendências por capítulo e o final que seria calculado agora. Indispensável para testar os quatro finais sem jogar tudo.

## 10. Implementação (M3)

**Decisões:** o Ink roda num **interpretador próprio em GDScript** (`jogo/narrative/ink_story.gd`), que lê os `.ink` direto, sem .NET nem godot-ink; dá para trocar pelo runtime oficial depois, porque os arquivos seguem a sintaxe do Ink. **`mara_vida` é sorteada** a cada novo jogo.

| Arquivo | O que faz |
|---|---|
| `jogo/narrative/ink_story.gd` | Subconjunto do Ink: `VAR`/`CONST`/`EXTERNAL`, nós e subnós, texto com tags, `{var}` e `{cond: a\|b}`, opções `*`/`+` com `[ ]` e condição, pontos de encontro `-`, `->` desvios, `~` atribuições e chamadas, blocos `{cond:` … `- else:` … `}`, contagem de visitas. **Não** tem opções aninhadas, túneis, threads e listas |
| `jogo/narrative/ink/*.ink` | Diálogos (hoje: `prologo.ink`) |
| `jogo/narrative/ink_bridge.gd` | Autoload `InkBridge`: espelha variáveis ↔ flags (`prologo_promessa` ↔ `prologo.promessa`); tags `tend:` → `record_choice`; `fala:`, `item:`, `cena:`; funções EXTERNAL (`tendencia_dominante`, `map_add`) |
| `jogo/core/narrative_state.gd` | Flags, log de escolhas, tendências **calculadas do log** (por capítulo, média móvel 0,5/0,3/0,2, dominante com 20% de vantagem), `compute_ending()` (§6), `finish_game()` grava o final no perfil |
| `jogo/core/save_system.gd` | Save automático em JSON (versão 1) no descanso, na chegada a um capítulo, nas escolhas e ao resolver um chefe; sem save manual. A cena guarda o próprio estado (`save_scene_state`) |
| `jogo/core/profile.gd` | Entre partidas: finais alcançados e configurações |
| `jogo/ui/dialogue/dialogue_box.gd` | Caixa de diálogo em estilo terminal: texto letra a letra, locutor colorido, opções numeradas (1–9, ↑↓, E) |
| `jogo/world/prologo/` | O prólogo jogável (cenas 1 a 3) |
| `jogo/ui/title/` | Título com cena viva (céu de pôr do sol em fogo) e menu: Continuar · Novo jogo · Configurações · Sair. Depois do Final IV, o fundo muda (Aren e Mara olhando o pôr do sol) e aparece "Novo jogo +" |

**Painel de depuração:** F4 (o F9 já alterna a cena crua): flags, escolhas, tendências por capítulo, padrão atual, dominante e o final calculado agora.

**Testes:**

```
godot --headless --path jogo --script res://tools/ink_check.gd         # interpretador e prólogo (23)
godot --headless --path jogo -- --narrative-test                      # garantias dos finais (16)
godot --path jogo -- --scene=prologo --shot=/tmp/p.png --story=1 --save-test   # prólogo inteiro e save
godot --path jogo -- --continue-test                                  # reabre e confere o que voltou
godot --path jogo -- --scene=titulo --shot=/tmp/t.png [--titulo-final]
```

As garantias de §6 passam: cada final é alcançável a partir de qualquer promessa; nenhuma escolha isolada leva ao Final III; o Final IV nunca acontece com Mara "com alguém".

**Sobre o texto:** as falas de Mara e Aren no prólogo são o roteiro palavra por palavra; só as falas dos objetos da cena 1 são provisórias. Reescrever é editar `jogo/narrative/ink/prologo.ink`.

**Ainda falta:** o `narrative/flags.md` gerado dos `VAR`; as falas dos objetos da cena 1 são provisórias (o roteiro só lista os objetos); os demais capítulos em Ink.
