## Perfil do jogador (autoload "Profile"): o que vale entre partidas.
## - finais alcançados (o título muda depois do final feliz; "Novo jogo +");
## - configurações (tela cheia, vsync, velocidade do texto).
## Fica separado do save: começar um novo jogo apaga o save, não o perfil.
extends Node

const PATH := "user://perfil.json"
## O final que conta como "feliz" para a tela de título.
const FINAL_FELIZ := "IV"

var finais: Array[String] = []
var config := {"tela_cheia": false, "vsync": true, "texto": 1.0, "volume": 0.8, "ascii": 0.3, "celula": 1, "musica": 0.7}

func _ready() -> void:
	if FileAccess.file_exists(PATH):
		var d: Variant = JSON.parse_string(FileAccess.open(PATH, FileAccess.READ).get_as_text())
		if d is Dictionary:
			finais.assign(d.get("finais", []))
			for k in d.get("config", {}):
				config[k] = d.config[k]
	apply_config()

func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"finais": finais, "config": config}, "\t"))

## Registra um final ("IV — Uma tentativa" ou só "IV").
func reach_ending(final: String) -> void:
	var id := final.split(" ")[0]
	if not finais.has(id):
		finais.append(id)
		save()

func happy_ending_reached() -> bool:
	return finais.has(FINAL_FELIZ)

func apply_config() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if config.tela_cheia else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if config.vsync else DisplayServer.VSYNC_DISABLED)
	if is_inside_tree():
		get_tree().call_group("ascii_view", "apply_style")
	var snd := get_node_or_null("/root/Sound")
	if snd:
		snd.apply_volume()
