## Como o filtro ASCII desenha um material (uma linha da tabela de
## tecnico/render-ascii.md §4). Vive dentro de materials.tres.
extends Resource

enum Mode { GRADE, PASSAGEM, VAZIO }

@export var name := ""
## grade: glifos na grade; passagem: o pixel da cena passa direto, só com a
## paleta; vazio: não desenha nada (fundo).
@export var mode: Mode = Mode.GRADE
## Tamanho da célula em relação à célula base (0.5, 1 ou 2).
@export_enum("0.5:0", "1:1", "2:2") var cell_size := 1
## Glifos do menos ao mais denso. São reordenados pela tinta medida no atlas.
@export var ramp := " .:-=+*#"
@export_group("Exposição")
## Luminância que vira "vazio" e a que vira "cheio".
@export var black := 0.015
@export var white := 0.35
## Curva aplicada ao valor normalizado (<1 clareia os médios).
@export var gamma := 1.0
## Valor mínimo depois da curva: o material nunca some no escuro.
@export_range(0.0, 1.0) var min_value := 0.0
@export_group("Cor")
@export var tint := Color(0.5, 0.5, 0.5)
## Quanto a cor do material puxa a cor da cena.
@export_range(0.0, 1.0) var tint_strength := 0.35
## Ganho sobre a cor da cena.
@export var gain := 2.2
## Quanto a paleta da região tinge o resultado.
@export_range(0.0, 1.0) var palette_strength := 0.4
@export_group("Efeitos")
## Arestas direcionais (| _ / \) em quebras de profundidade e troca de material.
@export var edges := true
## Personagem: abre um halo escuro em volta e emite brilho.
@export var halo := false
## Cor do brilho (bloom) emitido em volta; preto = sem brilho.
@export var glow := Color(0, 0, 0)
## Recebe o reflexo planar (água).
@export var reflective := false
## Altura do plano que reflete (o reflexo planar é do rio, em -0,6; poças no
## chão ficam em 0 e o filtro desloca a leitura pela diferença).
@export var reflect_height := -0.6
## Água parada (0..1): o reflexo deixa de ondular e fica mais forte, como um
## espelho (poças e a Lagoa Parada). Vai no mat_glow.w.
@export_range(0.0, 1.0) var mirror := 0.0

func cell_scale() -> float:
	return [0.5, 1.0, 2.0][cell_size]
