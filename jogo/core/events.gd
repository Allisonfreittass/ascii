## Barramento de eventos (tecnico/arquitetura.md §4). Os sistemas se falam
## por aqui; uma cena nunca chama outra diretamente.
extends Node

## O dono de uma luz habitada passou a ser conhecido: a luz entra no reflexo.
signal light_owner_known(id: String)
## Aren entrou pela primeira vez num lugar (região de nível). A HUD mostra o
## nome; a cartografia (M4) vai registrar a entrada.
signal place_discovered(id: String, title: String)
## Aren entrou na arena de um chefe.
signal boss_arena_entered(id: String)
## Um chefe foi resolvido (derrotado, poupado...). Abre caminhos e muda o mundo.
signal boss_resolved(id: String, outcome: String)
## Algo interativo ficou ao alcance (texto) ou saiu dele (texto vazio).
signal interaction_prompt(source: Object, text: String)
