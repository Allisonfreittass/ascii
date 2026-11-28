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

# ---------- combate (tecnico/combate.md)
## Ação do jogador em combate (telemetria e inimigos que punem repetição).
## action: ataque_leve, ataque_pesado, esquiva, defesa, cura. info: detalhes
## (lado da esquiva, se foi na abertura...).
signal player_action(action: String, info: Dictionary)
## Um inimigo terminou um golpe (paciência, na telemetria).
signal enemy_attack_ended(enemy: Node)
## Entrou ou saiu de combate.
signal combat_state(in_combat: bool)
## Um lutador morreu.
signal actor_died(actor: Node)
## Aviso de golpe na camada nítida: glifo piscando na origem.
signal telegraph(source: Node3D, world_pos: Vector3, duration: float)
## Legenda na tela (falas de chefe, até o Ink do M3).
signal subtitle(speaker: String, text: String, duration: float)
## Barra de chefe: frac < 0 esconde.
signal boss_bar(boss_name: String, frac: float)
## O jogador levou dano (vinheta vermelha).
signal player_damaged(amount: float)
## Os nomes costurados no estandarte caíram (Garran, terceira queda).
signal names_revealed(world_pos: Vector3, names: PackedStringArray)
## Cena cinematográfica (golpe final): faixas pretas, HUD some.
signal cinematic(on: bool)

# ---------- narrativa (tecnico/estado-narrativo.md)
## Uma escolha narrativa foi feita (pesos de tendência).
signal choice_made(id: String, pesos: Dictionary)
## Uma flag mudou (variantes de mundo reavaliam).
signal flag_changed(key: String, value: Variant)
## Conversa começou / terminou (a HUD abre a caixa de diálogo).
signal dialogue_started(knot: String)
signal dialogue_ended(knot: String)
## Evento de história vindo de tag "# cena:x" no Ink (transições do prólogo).
signal story_event(kind: String, value: String)
## O jogo foi salvo (a HUD mostra um aviso discreto).
signal game_saved(reason: String)
