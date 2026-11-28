# O Último Mapa

RPG de exploração com combate difícil e estética de ASCII generativo. Um cartógrafo volta para casa depois de uma cruzada perdida para descobrir quem a mulher que amava precisou se tornar.

## Documentos

### Roteiro
- [`roteiro/o-ultimo-mapa.md`](roteiro/o-ultimo-mapa.md): roteiro narrativo principal, v1.1.
- [`roteiro/correcoes-v1.1.md`](roteiro/correcoes-v1.1.md): o que mudou desde a v1.0 e por quê.
- [`roteiro/revisao-v1.2.md`](roteiro/revisao-v1.2.md): revisão completa, despedida reescrita e o que falta escrever.

### Técnico
- [`tecnico/arquitetura.md`](tecnico/arquitetura.md): visão geral, motor, estrutura do projeto e fluxo de dados. **Comece por aqui.**
- [`tecnico/render-ascii.md`](tecnico/render-ascii.md): o filtro que transforma a cena 3D em caracteres.
- [`tecnico/estado-narrativo.md`](tecnico/estado-narrativo.md): flags, tendências, diálogo em Ink e o cálculo dos finais.
- [`tecnico/cartografia.md`](tecnico/cartografia.md): o mapa que Aren desenha.
- [`tecnico/combate.md`](tecnico/combate.md): combate, telemetria e chefes.
- [`tecnico/nivel-ponte-arken.md`](tecnico/nivel-ponte-arken.md): grafo, ritmo, arena de Garran, baús, itens e HUD da Ponte de Arken.

### Produção
- [`producao/fatia-vertical.md`](producao/fatia-vertical.md): escopo, marcos e critérios de pronto da primeira versão jogável (prólogo, capítulo 1 e o Porta-Estandarte).

## Decisões em aberto

As três estão detalhadas em `roteiro/correcoes-v1.1.md`, marcadas com **[decisão sua]**:

1. A ocupação de Porto Velho com Aren a poucas horas de Lúmen.
2. O lugar do Chefe 4: uma estrada parecida com a do prólogo ou a mesma estrada.
3. O estado inicial da vida de Mara, sorteado ou fixo (ver `tecnico/estado-narrativo.md`, §6).
