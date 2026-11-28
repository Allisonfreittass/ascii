## Dados de um golpe (tecnico/combate.md §1). Todo golpe tem antecipação, janela
## ativa e recuperação; a hitbox é ligada e desligada por trilha de animação
## gerada a partir destes tempos (combat_rig.gd), nunca por temporizador.
class_name AttackData
extends Resource

@export var nome: StringName
@export var antecipacao := 0.4   # s
@export var ativa := 0.15
@export var recuperacao := 0.4
@export var dano := 10
@export var dano_equilibrio := 10
@export var custo_estamina := 15
## Desenha o aviso na camada nítida (glifo piscando na origem do golpe).
@export var aviso := false
@export_group("Extras")
## Distância do centro da hitbox à frente do atacante (0 = centrada nele).
@export var alcance := 1.4
@export var tamanho := Vector3(1.6, 1.6, 1.4)
## Quanto o atacante avança durante a janela ativa (m).
@export var avanco := 0.3
## Empurrão no alvo (m/s).
@export var empurrao := 0.0
## Atravessa a defesa e derruba o equilíbrio de quem defende (chute).
@export var quebra_defesa := false
## Se errar, a recuperação ganha este tempo extra, vulnerável (golpe de cima).
@export var punicao_se_errar := 0.0
## Pose de animação (combat/attack_poses.gd).
@export var pose: StringName = &"corte"
## Próximo golpe do combo se o ataque for apertado de novo no fim deste.
@export var combo_next: StringName = &""

func total() -> float:
	return antecipacao + ativa + recuperacao
