# Backlog (polimento e decisões para depois da fatia vertical)

Pedidos registrados durante a fatia vertical que ficam para o polimento (M8) ou para a produção.

| # | Pedido | Onde | Notas |
|---|---|---|---|
| 1 | **Ícones de itens normais**, não em arte ASCII. A carta, por exemplo, é difícil de ler. | HUD: aviso "OBTIDO", barra de itens, inventário | Revisa a decisão anterior (contêiner comum, itens em ASCII). Ícones desenhados (pixel art ou vetor pequeno) na camada nítida; o glifo em caixinha pode ficar só na barra rápida, se ainda ajudar. |
| 2 | **Mundo contínuo, sem bordas e sem telas de load.** O jogo inteiro acontece num mundo só, carregado em chunks. | Arquitetura (`tecnico/arquitetura.md` §8) | Ver a decisão abaixo. Hoje cada região é uma cena com limites invisíveis e troca de cena (prólogo → ponte). |
| 3 | **A espada some ao bloquear e atacar.** | Render/animação | Provável: a lâmina fica de lado para a câmera (2 cm de espessura) ou dentro da célula de 4 px de outro material na defesa cruzada e no golpe. Caminhos: lâmina mais larga no eixo da câmera, material próprio com contorno forte, ou rastro mais longo. |

## Decisão: mundo contínuo em chunks

- O mundo é dividido em chunks (ex.: 64 × 64 m) carregados e descarregados em segundo plano (`ResourceLoader.load_threaded_request`) conforme a distância de Aren. Nenhuma tela de load durante o jogo; só o título.
- As regiões do roteiro (Campos de Veyr, Ponte de Arken, Estrada das Cinzas, Lúmen…) viram áreas contínuas de um mesmo mapa; as "salas" de cada região continuam existindo como áreas de gatilho (nomes, música, cartografia).
- Bordas: sem paredes invisíveis no limite do mundo. O que não pode ser atravessado é geografia (mar, falésias, rio largo) ou narrativa (a grade de Garran).
- Estado por chunk (baús abertos, variantes de mundo) já vive em flags globais (`NarrativeState`), então descarregar um chunk não perde nada.
- Transições do roteiro que pedem corte (prólogo → ano 16) continuam sendo cortes de cena: são saltos no tempo, não viagens.
- O filtro ASCII, o pisoteio da grama e o mapa de sombras das árvores precisam seguir Aren (texturas centradas nele, não na região), e a cartografia passa a ter um mapa por região do roteiro sobre o mesmo mundo.
