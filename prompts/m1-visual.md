# Prompt para o Claude Code — M1: visual do filtro ASCII

Você vai trabalhar no projeto Godot do jogo **O Último Mapa**, um RPG de exploração com estética de ASCII generativo. O objetivo desta tarefa é fechar o marco M1: fazer a cena de teste da Ponte de Arken ficar **legível e com o visual das referências**. Hoje o pipeline funciona, mas o resultado está longe do alvo: o personagem quase não aparece.

## Leia antes de mexer

1. `README.md` (índice do projeto).
2. `tecnico/arquitetura.md`, sobretudo §1: **o jogo não sabe que é ASCII**. Lógica, colisão e combate rodam em 3D comum; o ASCII é só a última etapa de renderização.
3. `tecnico/render-ascii.md`: a especificação do filtro. A nota no topo do §2 descreve a implementação atual.
4. `producao/fatia-vertical.md`, marco M1, com o critério de pronto.
5. `jogo/README.md` e todo o código em `jogo/render/ascii/` e `jogo/world/greybox/`.
6. **As imagens em `referencias/`.** Abra todas e olhe com atenção antes de planejar:
   - `personagem-grama.png`: o alvo principal.
   - `cachoeira-1.png` e `cachoeira-2.png`: água, pedra e escala.
   - `sombra-falsa-reflexo.png` e `reflexo-lua.png`: sombra falsa e reflexo.
   - `modo-visao-verde.png`: o modo de visão alternativo (já existe, tecla V).
   - `estado-atual-m1.png`: como está hoje, com o problema visível.
7. A biblioteca que anexei a esta conversa. Use-a como **referência de técnica**: rampas de caracteres ordenadas por densidade de tinta, camada de cor separada dos glifos, como os glifos são escolhidos. Só a adicione como dependência se ela rodar dentro do Godot sem atrapalhar a arquitetura. Se não rodar, porte as ideias para o shader.

## O que as referências mostram (e o filtro atual não faz)

Olhando `personagem-grama.png` de perto, o visual **não é um filtro uniforme**. Cada material recebe um tratamento diferente:

- **Personagem:** feito de glifos muito pequenos (células de ~4 px), brancos e densos, com brilho (bloom) suave. A silhueta é perfeitamente legível. A espada tem um brilho azulado próprio.
- **Grama:** não são caracteres numa grade. São traços finos de verdade, inclinados e com um ponto na ponta, em verde-azulado com variação de tom, sobre um fundo quase preto. O contraste vem do fundo escuro.
- **Fundo:** escuro e calmo, sem textura competindo com o personagem.
- **Sombra falsa:** um disco escuro sob o personagem, que limpa a grama em volta e destaca a silhueta.
- **Câmera:** bem mais próxima que a nossa. O personagem ocupa cerca de 1/4 da altura da tela.

## Diagnóstico do estado atual

- O personagem ocupa poucas células, com glifos grandes e escuros, e some no fundo.
- A grama vira `/ | \` na mesma grade de 8×14 px de tudo e fica apagada.
- A pedra vira blocos de `#` e `=` que competem com tudo.
- A cena está escura e azulada de forma chapada; a exposição não separa planos.
- Glifos ainda podem piscar quando a câmera anda (falta a histerese do §6 do `render-ascii.md`).
- Já foi tentado, numa versão que não chegou ao repositório: células de meio tamanho para personagens, halo escuro em volta deles, sombra falsa e câmera mais próxima. **Ajudou pouco sozinho.** O problema maior é tratar tudo com a mesma grade.

## Tarefas, em ordem

1. **Tratamento por material.** Generalize o filtro para que cada material tenha um modo de desenho, configurado num `Resource` (ex.: `render/ascii/materials.tres`) e não fixo no shader:
   - `grade`: glifos na grade, com tamanho de célula próprio (1×, 0,5× ou 2×).
   - `passagem`: o pixel da cena passa direto, só com a paleta aplicada. É o modo da grama, que deve ser geometria de traços finos com um ponto na ponta, em vez de caracteres.
   - `vazio`: não desenha nada (fundo, sombra falsa).
2. **Personagem legível.** Células de ~4 px, valor mínimo de brilho, halo escuro de uma célula, sombra falsa e bloom leve (via `WorldEnvironment` glow ou um passe no shader). Melhore a silhueta provisória de Aren (cabeça, ombros, manto, espada, carta na mão esquerda) com primitivas, sem modelagem externa.
3. **Grama como nas referências.** MultiMesh de lâminas finas (traço + ponto na ponta) com variação de inclinação e de tom, poucas dezenas de milhares de instâncias, com distância de corte. Fundo do chão quase preto.
4. **Câmera.** Mais próxima (personagem com ~1/4 da altura da tela), inclinação de 3/4. Mantenha o passo por célula.
5. **Exposição e paleta.** Exposição por material ou normalização, para separar personagem, grama, pedra e fundo. Paleta por região numa LUT, com uma noturna azulada (Ponte de Arken) e uma de dia nublado em ocre (para os Campos de Veyr, ainda sem cena).
6. **Histerese temporal** (`render-ascii.md` §6), para que nenhum glifo de fundo pisque com a câmera parada ou em movimento lento.
7. **Reflexo controlável** (`render-ascii.md` §7): reflexo planar da água com camadas, em que uma luz habitada desconhecida não aparece refletida.
8. **Opcional, só depois do resto:** um modo de comparação com dithering (padrão de pontos em vez de caracteres), alternado por tecla, para eu comparar com um estilo pixelado.

## Restrições

- Godot **4.7**, **somente GDScript** (sem C#/.NET nesta etapa).
- Não quebre a regra de §1 da arquitetura: nada de jogo pode depender do ASCII.
- Mantenha o metadado `ascii_material` como forma de marcar materiais e os IDs do `render-ascii.md` §4. Se mudar algo, atualize a tabela.
- Mantenha o harness de captura (`-- --shot=arquivo.png [--raw] [--vision] [--walk]`).
- Mantenha as teclas F9 (cena crua) e V (modo de visão).
- Orçamento: filtro ≤ 1,5 ms em 1080p numa GPU integrada de notebook.

## Como trabalhar

- Faça uma tarefa por vez, em commits pequenos.
- **Depois de cada mudança visual, gere uma captura com o harness, abra a imagem e compare lado a lado com `referencias/personagem-grama.png`.** Descreva o que melhorou e o que ainda falta antes de seguir. Não declare uma etapa pronta sem ter olhado a captura.
- Se uma ideia não melhorar a captura, desfaça e tente outra. Não acumule ajustes que não ajudaram.
- No fim, atualize `tecnico/render-ascii.md` (o que mudou e por quê) e `jogo/README.md` (novas teclas e parâmetros).

## Pronto quando

- Num print sem cor da cena da ponte, dá para apontar Aren, a espada, a ponte, a água e a muralha.
- Aren é o elemento mais legível da tela, em qualquer posição da cena.
- A grama lembra `personagem-grama.png`: traços finos com ponto, fundo escuro, variação de tom.
- Andando por 30 s, nenhum glifo de fundo pisca.
- 60 fps na minha máquina (MacBook Air). Me diga como medir e o que fazer se não bater.
