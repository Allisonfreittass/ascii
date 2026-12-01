# Estado do projeto (para continuar em outra conversa)

Atualizado em 2026-11-30. Leia este arquivo primeiro; ele aponta para o resto.

## Onde estamos

A **fatia vertical** (`producao/fatia-vertical.md`) está feita na parte do código: M0 a M8 marcados como feitos. Só falta o **teste com 5 pessoas** (M8), que é feito por quem cuida do projeto, com o guia `producao/teste-m8.md`.

O que existe e roda: prólogo (Lúmen, a despedida de Mara, título) → Cap. 1 na Ponte de Arken (campos, bosque, lagoa espelhada com peixes, capela, abrigo, platô Alto de Veyr, ruínas do moinho pelo vau, arena de Garran, margem norte). Filtro ASCII, combate, narrativa em Ink com escolhas que levam aos finais, cartografia com mapa antigo e atual (tela ilustrada em pergaminho), mundo que muda com as escolhas, som sintetizado, arte low-poly procedural, bordas naturais.

## Combinados (seguir sempre)

- Commits **sem coautor** (sem a linha `Co-Authored-By`), e push para `main` em https://github.com/Allisonfreittass/ascii.git logo depois.
- Jogo fixo em **1920×1080**.
- **Só GDScript** (Godot 4.7.2, sem .NET). Ink pelo interpretador próprio (`jogo/narrative/ink_story.gd`).
- A vida de Mara é sorteada a cada jogo novo; as escolhas de Aren podem levá-lo ao final bom (Final IV).
- **Mundo contínuo**: sem telas de load nem paredes invisíveis; bordas são geografia (`tecnico/arquitetura.md` §8).
- **Cenário pelo roteiro:** cada ambiente tem que parecer o que o roteiro descreve (um campo de batalha parece um campo de batalha de verdade), com o máximo de detalhe onde Aren está.
- Skills do projeto: `.claude/skills/combate-espada` e `.claude/skills/roteiro-escolhas`.
- Binário do Godot nesta máquina: `/Users/allisonfreitas/Downloads/Godot.app/Contents/MacOS/Godot`.

## Testes (rodar depois de mexer)

Todos em `jogo/README.md` ("Captura automática"). A bateria usada até aqui:

```
godot --path jogo -- --shot=/tmp/x.png --combat-test      # 12 ok
godot --path jogo -- --shot=/tmp/x.png --block-test
godot --path jogo -- --shot=/tmp/x.png --kill-test
godot --path jogo -- --shot=/tmp/x.png --finisher
godot --path jogo -- --shot=/tmp/x.png --carto-test       # 12 ok
godot --path jogo -- --shot=/tmp/x.png --world-test=A     # e =B
godot --path jogo -- --shot=/tmp/x.png --audio-test       # 14 ok
godot --path jogo -- --shot=/tmp/x.png --playtest-test    # 5 ok
godot --path jogo -- --shot=/tmp/x.png --hud-test
godot --path jogo -- --shot=/tmp/x.png --ford-test
godot --path jogo -- --shot=/tmp/x.png --edge-test
godot --path jogo -- --shot=/tmp/x.png --alto-test
godot --path jogo -- --shot=/tmp/x.png --pond-test
godot --path jogo -- --narrative-test                      # 19 ok
godot --headless --path jogo --script res://tools/ink_check.gd    # 156 ok
godot --headless --path jogo --script res://tools/level_check.gd  # 10 salas, 9 momentos
godot --path jogo -- --shot=/tmp/x.png --scene=prologo --story=1
```

Cuidados: os testes que fazem Aren andar por tempo podem falhar se a máquina estiver lenta (uma vez o `--carto-test` falhou numa bateria e passou nas três seguintes). Rode de novo sozinho antes de concluir que quebrou. Com a janela sem foco, o macOS não redesenha: capturas podem sair velhas e `--bench` avisa "medida inválida". O `--save-test` antigo imprime `gravado: false` quando rodado sozinho (espera vir do prólogo); use `--continue-test`.

## Próximos passos (em ordem)

1. **Teste com 5 pessoas** (`producao/teste-m8.md`); juntar os números com `tools/playtest_report.gd`.
2. **Ajustes pelo resultado** (tabela no fim de `producao/teste-m8.md`).
3. **Mundo contínuo em chunks** (backlog item 2; `tecnico/arquitetura.md` §8): 1ª e 2ª etapas feitas (Estrada das Cinzas em chunks com lugares do Cap. 2, mapa próprio, pisoteio em qualquer lugar, muralhas e portão de Lúmen); Cap. 3 completo (Lúmen, cenas 1 a 6). Cap. 4 completo: Porto Velho, as cenas e a luta com Seris com as quatro resoluções (`--porto-test`, `--seris-test`). Cap. 5 completo: Catedral de Halven, Edran (Chefe 3, ilusões no reflexo), a insígnia e os mapas de Mara (`--edran-test`). Cap. 6 completo: Salmar, o farol, o reencontro e as seis cenas (`--salmar-test`). Cap. 7 completo: a estrada antiga, o Homem que Voltou (Chefe 4, estilo pela telemetria, a parada) e a insígnia (`--figura-test`); cair no mundo contínuo levanta ali perto. Cap. 8 completo: a última conversa no farol, os quatro finais com direção própria, a última cena e os créditos (`--final-test`). A história principal joga do prólogo aos créditos. Histórias secundárias (§30–34) e o epílogo secreto (§28) feitos (`--side-test`). Estrada de Veyr e atributos feitos (backlog 21; pesquisa em `producao/pesquisa-mundo-vivo.md`): o Cap. 1 agora começa ~400 m antes da ponte, com acampamento, encontros, desvios e mirante (`--veyr-test`); pontos em força, destreza, velocidade e fôlego aplicados na fogueira (`--attr-test`). Estrada das Cinzas com gente feita: as cenas 2 a 4 do Cap. 2 (aldeia, mapas queimados, abrigo na tempestade), viajantes, saqueadores e a mina (`--cinzas-vida-test`). Porto Velho com gente feito: o bairro dos pescadores, as crianças, os operários, o braseiro, os desertores dos túneis e o barco (`--porto-vida-test`). Gráficos, 1ª passada pelas referências (salvas em `producao/referencias/`; `tecnico/render-ascii.md` §15): grama verde e densa com orvalho e flores só na ponta, sombras de nuvem, chão verde-escuro, nuvens no reflexo e névoa baixa sobre a água. 2ª passada de gráficos (`tecnico/render-ascii.md` §16): atlas com 60 glifos e rampas ricas, textura nas massas, copas coloridas com folhas, moitas, brilhos e espuma na cachoeira, lua com crateras, grama que clareia de dia e a correção do chão do mundo contínuo (estava virado para baixo e sem sol). 3ª passada (pedido do usuário, nesta ordem): personagens com aço e mais glifos, rochas com estratos e musgo, vida no mundo (fumaça, pássaros, gente que vira para Aren) e três tipos de inimigo comum (espadachim, lanceiro, brutamontes). Cenário pelo roteiro (`tecnico/render-ascii.md` §17): Campos de Veyr como campo de batalha, lavouras abandonadas na Estrada das Cinzas, obras em Lúmen, cinza e objetos religiosos boiando em Halven, praia rochosa e falésia em Salmar. Mapa (M) redesenhado como carta de cartógrafo (`tecnico/cartografia.md` §10) e objetivo do HUD por capítulo (backlog 20). Mapas pintados (§11): as 7 regiões pintadas no Gemini (`jogo/pintados/`), reveladas pelo que Aren conhece e por onde ele anda (`--mapa-pintado-test`). Halven e costa de Salmar com gente feito (`--costa-vida-test`): em Halven o canto onde Edran vive (cama, livros secando, fogareiro de descanso) e a mulher que traz pão dos túneis; na costa o velho das redes com o braseiro, a salgadeira no varal de peixe, crianças na beira da água, o pescador do cesto e um barco ancorado. Tempo por lugar feito (`tecnico/render-ascii.md` §18, `--tempo-test`). Rotina por hora feita (`tecnico/arquitetura.md` §10, `--rotina-test`). Ajustes visuais feitos (`tecnico/render-ascii.md` §19): sulcos das lavouras marcados, borda da cinza e da serra oeste recortadas (sem régua), espuma que escurece de noite, lua menor sobre o mar de Salmar. Mapa antigo pintado feito (as 7 regiões, tecla A no mapa). Polimento dos personagens feito (backlog 22, `tecnico/render-ascii.md` §20–21): corpos de verdade com esqueleto (Quaternius, CC0) animados pelo nosso código, roupas da época das cruzadas (malha e sobreveste; túnica, capuz, vestido e véu) e cada pessoa diferente da outra. Menu de pausa no Esc feito (`tecnico/arquitetura.md` §11, `--pausa-test`): Continuar, Configurações e Salvar e sair para o título. Próximo: o playtest com 5 pessoas.
4. **Depois da fatia** (`fatia-vertical.md` §6): exploração de Lúmen, depois Seris e o Chefe 2.
5. Opcional: Cap. 1, Cena 2 (a carroça).

Arte de terreno alto: ver `tecnico/arquitetura.md` §8 ("Terreno alto"). Para conferir visual, compare a captura em ASCII com `--raw` (imagem crua): se a crua está boa e a ASCII não, o problema é o material do filtro, não a geometria.

Ideias guardadas para depois: `producao/backlog.md`, seção "Ideias de direção" (cena de revelação do mundo inteiro, com referência em `producao/referencias/`).

## Mapa dos documentos

| Assunto | Arquivo |
|---|---|
| História, personagens, finais | `roteiro/o-ultimo-mapa.md` (v1.2; revisão em `roteiro/revisao-v1.2.md`) |
| Marcos e critérios | `producao/fatia-vertical.md` |
| Pedidos feitos e pendentes | `producao/backlog.md` |
| Teste com pessoas | `producao/teste-m8.md` |
| Arquitetura, variantes, mundo contínuo | `tecnico/arquitetura.md` |
| Filtro ASCII e reflexo | `tecnico/render-ascii.md` |
| Combate | `tecnico/combate.md` |
| Cartografia e mapa ilustrado | `tecnico/cartografia.md` |
| Estado narrativo, Ink, finais | `tecnico/estado-narrativo.md` |
| Como rodar, controles, flags de teste, som | `jogo/README.md` |
