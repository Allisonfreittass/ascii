## Configuração completa do filtro: um AsciiMaterialDef por ID de material
## (índice = ID, ver tecnico/render-ascii.md §4) e uma paleta por região.
extends Resource

## 0..24 no estado direto (24*80+79 = 1999, exato em float16); 25..31 no lado
## negativo (ascii_common: state_encode). O ID vai como id/32 (exato até 31).
const MAX_MATERIALS := 32

## Índice = ID de material. Entradas vazias usam o material 2 (pedra).
@export var materials: Array[Resource] = []
## Paleta por região: luminância (0..1) → cor. Assada numa LUT no início.
@export var palettes: Array[Gradient] = []
@export var palette_names: PackedStringArray = []
## Região inicial.
@export var region := 0

func get_def(id: int) -> Resource:
	if id < materials.size() and materials[id] != null:
		return materials[id]
	return materials[2]
