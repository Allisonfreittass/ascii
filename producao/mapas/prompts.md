# Mapas pintados (Gemini ou ChatGPT)

Cada região ganha um mapa pintado à mão. No jogo, a imagem fica escondida
(pergaminho em branco) e vai aparecendo conforme Aren desenha: o que ele só
ouviu falar aparece fraco e borrado, o que ele percorreu aparece inteiro. Os
nomes, a agulha de Aren e o círculo do lugar continuam no jogo (o ChatGPT erra
nomes em português e o nome só deve aparecer quando Aren conhece o lugar).

## Como fazer

1. Comece pela **Ponte de Arken** (`guias/1_ponte_arken.png`).
2. No Gemini (ou no ChatGPT), anexe a guia e cole o **prompt base** com o bloco da região.
3. Peça ajustes até gostar. Esse primeiro vira a referência de estilo.
4. Nas outras regiões, anexe **duas imagens**: a guia da região e o mapa da
   Ponte de Arken pronto, e acrescente ao prompt:
   *"Use a segunda imagem só como referência de estilo (traço, cores, papel e
   símbolos). A forma do terreno vem da primeira imagem."*
5. Salve cada resultado em `pintados/<regiao>.png` (os nomes estão abaixo).
6. Se quiser o mapa velho, peça a versão antiga na mesma conversa e salve em
   `pintados/<regiao>_antigo.png`.

Não precisa recortar nada: a guia já está na tela que o ChatGPT gera (o branco
em volta é sobra). `guias/recortes.txt` diz onde a região está em cada tela, e o
jogo recorta sozinho.

## Prompt base

```text
Pinte um mapa regional de fantasia medieval, como um cartógrafo viajante teria desenhado à mão em pergaminho, visto de cima.

ESTILO
- Tinta sépia e marrom com aquarela suave e dessaturada (verdes musgo, ocres, azul-acinzentado na água), sobre pergaminho envelhecido com manchas e fibras.
- Símbolos de cartografia antiga: árvores desenhadas uma a uma (copas redondas e pinheiros), montes e serras com hachuras do lado da sombra, linhas de costa repetidas em volta da água, ondinhas desenhadas na água, estradas como linhas sinuosas, pontes, casinhas pequenas com telhado, muralhas como linhas grossas com ameias, ruínas como paredes quebradas, lavouras com sulcos paralelos.
- Traço solto e humano, com pequenas imperfeições, como desenhado a pé, não por computador.
- Clima de pós-guerra: chão queimado em manchas de cinza e carvão, construções em ruína.

REGRAS IMPORTANTES
- NÃO escreva nenhum texto, letra, número ou nome no mapa.
- NÃO desenhe moldura, rosa dos ventos, escala, faixa de título nem personagens. Só o terreno, até a borda da imagem.
- Siga EXATAMENTE a imagem-guia anexa. Cada cor da guia é um tipo de terreno, no mesmo lugar e na mesma forma:
  azul = água (rio, mar, lagoa)
  verde-escuro = árvores e mata
  verde-claro = campo aberto, capim
  amarelo-ocre = lavoura abandonada
  marrom = morro, terreno alto
  marrom quase preto = chão queimado
  cinza-azulado = rocha, penhasco, paredão de pedra
  bege-acinzentado = chão de pedra, calçamento, praça, pátio
  laranja = estrada de terra, ou madeira (ponte, cais, piso de tábuas)
  vermelho = construções e muralhas
  branco puro = sobra fora da região: pinte como continuação natural do terreno vizinho.
- Não mova, não espelhe e não acrescente rios, lagos, costas ou estradas que não estão na guia. O norte é para cima.
- Mesma proporção da imagem-guia.
- A guia é só a planta: nenhuma área de cor chapada dela pode sobrar no mapa pronto; tudo vira desenho e aquarela sobre o pergaminho.

REGIÃO
[cole aqui o bloco da região]
```

**Versão antiga** (opcional, na mesma conversa, depois do mapa pronto):

```text
Agora pinte a versão de 14 anos antes, no mesmo lugar e na mesma forma: sem ruínas, sem chão queimado, sem as construções da guerra (descritas no bloco da região). Traço mais simples e mais leve, tinta mais desbotada, como um primeiro rascunho feito a dois por um casal jovem de cartógrafos. Mesmas regras: nenhum texto.
```

## Blocos das regiões

### 1. Ponte de Arken — `guias/1_ponte_arken.png` → `pintados/ponte_arken.png`

```text
Ponte de Arken e Campos de Veyr. Um rio largo corta o mapa de oeste a leste, no meio. Sobre ele, uma grande ponte de pedra fortificada (a forma bege no meio do rio), que leva ao norte a uma cidade murada: a muralha é a linha vermelha comprida ao longo da margem norte, e dentro dela há casas e uma praça de pedra. A oeste, junto à margem norte, uma cachoeira despenca no rio. Uma estrada sai da margem norte para nordeste. Ao sul do rio, os Campos de Veyr: capim aberto com árvores esparsas, um caminho de terra que desce da ponte para o sul, as ruínas de um moinho com uma pequena ponte de madeira e um vau a leste, uma lagoa parada com um píer de madeira, um bosque com carroças abandonadas a oeste, uma capelinha ao sul e um morro baixo a leste. Restos de uma batalha recente pelo campo.
Na versão antiga: sem o abrigo dos soldados, sem o píer e sem o vau marcado; o moinho ainda inteiro.
```

### 2. Estrada de Veyr — `guias/2_estrada_veyr.png` → `pintados/estrada_veyr.png`

```text
Estrada de Veyr: um vale comprido e estreito de norte a sul, cercado por paredões de rocha dos dois lados (as faixas cinza-azuladas) e serras altas por fora (marrom). Uma estrada de terra serpenteia pelo fundo do vale do sul até o norte, onde uma ravina funda corta o caminho (a faixa no alto). Pelo vale: capim, árvores esparsas, colinas. Ao longo da estrada, de sul para norte: as defesas improvisadas de uma ponte com covas de soldados, uma torre de vigia caída em ruínas (o anel de pedras), uma carroça tombada, um acampamento de refugiados com fogueira e um mirante numa elevação.
Na versão antiga: só a estrada e o vale; sem acampamento, sem torre caída, sem defesas, sem carroça.
```

### 3. Estrada das Cinzas — `guias/3_estrada_cinzas.png` → `pintados/estrada_cinzas.png`

```text
Estrada das Cinzas: uma região larga e queimada pela guerra, de oeste a leste. Ao norte, a serra (borda de rocha no alto). Ao sul, um rio estreito no fundo de uma garganta (a borda de baixo). Uma estrada de terra corre perto do rio, de oeste a leste, até a muralha de uma cidade grande no extremo leste (as construções vermelhas na direita, com a muralha como linha vermelha vertical). Entre a estrada e a serra: morros, outeiros de pedra, grandes manchas de chão queimado, árvores esparsas, quatro lavouras abandonadas (amarelo-ocre). Pontos ao longo do caminho, de oeste para leste: um posto militar arruinado, uma carroça parada à beira da estrada, uma pequena aldeia de casas pobres, um cemitério de beira de estrada com cruzes, uma casa solitária, as ruínas de um povoado de pedra (Cardo) e uma mina de ferro inundada na encosta (a cratera com água).
Na versão antiga: sem chão queimado, lavouras vivas e cultivadas, o povoado de Cardo inteiro, a mina seca e em funcionamento, sem o posto militar e sem o cemitério; a cidade a leste com uma muralha menor.
```

### 4. Lúmen — `guias/4_lumen.png` → `pintados/lumen.png`

```text
Lúmen, a cidade natal: planta de uma cidade murada, vista de cima, com quarteirões de casas e telhados (as massas vermelhas), ruas e praças de pedra (bege) entre eles. A muralha corre pelo lado oeste (linha vermelha vertical, com torres). Ao sul, o rio, com um porto de cais de madeira e barcos. Uma rua principal entra pelo portão a oeste e atravessa a cidade; outra desce até o porto. Uma árvore numa pracinha. Entre as construções: uma casa antiga, uma oficina e um grande arquivo de pedra.
Na versão antiga: uma cidade bem menor, cercada por uma muralha velha que pegava menos da metade da área; o porto era um cais só; sem a oficina e sem o arquivo.
```

### 5. Porto Velho — `guias/5_porto_velho.png` → `pintados/porto_velho.png`

```text
Porto Velho: uma beira-rio de oeste a leste. O rio na borda sul. Uma trilha corre junto ao rio e um cais comprido de madeira acompanha a margem. A oeste, um morro (marrom, cercado de rocha) por onde a trilha passa vinda da cidade. No meio, um largo de pedra com quatro grandes armazéns enfileirados, ligados por passarelas de madeira. Ao norte do largo, a ponta de uma catedral alagada (a água cercada de vermelho no alto). Perto dos armazéns, um pequeno memorial de pedra. A leste, uma barricada fecha a trilha e, depois dela, a margem está alagada (a água à direita), junto a um paredão de rocha. Há túneis sob um armazém velho, perto da barricada.
Na versão antiga: armazéns de um porto comercial, sem memorial, sem barricada, e a passagem do leste seca.
```

### 6. Catedral de Halven — `guias/6_halven.png` → `pintados/halven.png`

```text
Catedral de Halven, vista de cima como uma planta: uma catedral grande e retangular (paredes vermelhas) cuja nave está alagada (o azul dentro das paredes), com bancos e destroços boiando. O altar fica na ponta norte da nave (o bloco vermelho no alto). Do lado leste, uma sala lateral com piso de madeira (o laranja). Em volta da catedral, um pátio de pedra e campo seco, e uma encosta de rocha ao norte.
Na versão antiga: a catedral não existia; no lugar, uma baixada de campo seco com uma trilha.
```

### 7. Costa de Salmar — `guias/7_salmar.png` → `pintados/salmar.png`

```text
Costa de Salmar: o mar ocupa todo o norte (azul), com ondas desenhadas, rochas no mar e um barco. A praia de areia corre de oeste a leste ao longo da costa. A leste, um promontório alto de rocha e terra (marrom) que avança até o mar, com um farol de pedra no topo (o círculo laranja) e uma casa perto dele, sobre a falésia. No meio, uma vila de pescadores com casinhas espalhadas (os quadrados vermelhos), algumas árvores e o capim da costa. A oeste, uma estrada antiga de terra chega pela costa até a vila. Ao sul, montanhas de rocha fecham a região, com uma passagem estreita no meio da borda de baixo (o trecho bege).
Na versão antiga: o farol apagado, a vila menor (metade das casas) e sem a casa perto do farol.
```
