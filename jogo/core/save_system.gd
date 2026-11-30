## Save automático (autoload "SaveSystem", arquitetura.md §6).
## Um JSON por slot com versão de esquema. Salva nos checkpoints (descanso na
## fogueira, chegada a um capítulo), nas escolhas narrativas e quando um chefe é
## resolvido. Não existe save manual: as escolhas precisam ter peso.
## O estado da cena (posição, hora, clima, baús abertos) é pedido à cena atual
## pelo método save_scene_state() / load_scene_state(d), se ela tiver.
extends Node

const VERSION := 1
const PATH := "user://saves/slot1.json"
const TEST_PATH := "user://saves/teste.json"
## Caminho em uso (os testes usam outro arquivo, para não tocar no save real).
var path := PATH

## Enquanto true, nada é salvo (capturas automáticas, testes).
var disabled := false
var last_saved_at := 0
var _pending := ""

func _ready() -> void:
	Events.boss_resolved.connect(func(_id, _o): request_save("chefe"))

func has_save() -> bool:
	return FileAccess.file_exists(path)

## Pede um save no fim do quadro (junta vários pedidos num só).
func request_save(reason: String) -> void:
	if disabled:
		return
	if _pending == "":
		_pending = reason
		_flush.call_deferred()

func _flush() -> void:
	var r := _pending
	_pending = ""
	save_now(r)

func save_now(reason := "") -> bool:
	if disabled:
		return false
	var scene := get_tree().current_scene
	var d := {
		"version": VERSION,
		"reason": reason,
		"saved_at": Time.get_datetime_string_from_system(),
		"scene": scene.scene_file_path if scene else "",
		"narrative": NarrativeState.to_dict(),
		"inventory": Inventory.to_dict(),
		"telemetry": Telemetry.to_dict(),
		"ink": InkBridge.to_dict(),
		"cartography": Cartography.to_dict(),
		"atributos": Atributos.to_dict(),
		"scene_state": scene.save_scene_state() if scene and scene.has_method("save_scene_state") else {},
	}
	DirAccess.make_dir_recursive_absolute("user://saves")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("save: não abriu %s" % path)
		return false
	f.store_string(JSON.stringify(d, "\t"))
	last_saved_at = Time.get_ticks_msec()
	Events.game_saved.emit(reason)
	return true

func read() -> Dictionary:
	if not has_save():
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text())
	if not (d is Dictionary) or int(d.get("version", 0)) != VERSION:
		push_warning("save: versão incompatível, ignorando")
		return {}
	return d

## Carrega os sistemas globais e devolve a cena e o estado de cena para aplicar.
func load_globals() -> Dictionary:
	var d := read()
	if d.is_empty():
		return {}
	NarrativeState.from_dict(d.get("narrative", {}))
	Inventory.from_dict(d.get("inventory", {}))
	Telemetry.from_dict(d.get("telemetry", {}))
	InkBridge.from_dict(d.get("ink", {}))
	Cartography.from_dict(d.get("cartography", {}))
	Atributos.from_dict(d.get("atributos", {}))
	return d

func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

## Estado de cena pendente: o título carrega e a cena aplica no _ready.
var pending_scene_state := {}

## Teste de save (--continue-test): depois de carregar, imprime o que voltou.
func report_after_load() -> void:
	await get_tree().create_timer(3.0).timeout
	var scene := get_tree().current_scene
	var aren := scene.find_child("Aren", true, false) if scene else null
	print("SAVE cena: %s" % (scene.scene_file_path if scene else "?"))
	print("SAVE promessa: %s  capítulo: %s  mara_vida: %s" % [NarrativeState.get_flag("prologo.promessa"), NarrativeState.capitulo, NarrativeState.mara_vida])
	print("SAVE escolhas: %s" % JSON.stringify(NarrativeState.choices.map(func(c): return [c.id, c.pesos])))
	print("SAVE itens: %s" % JSON.stringify(Inventory.order))
	print("SAVE posição de Aren: %s" % (str(aren.global_position) if aren else "?"))
	print("SAVE ink prologo_promessa: %s" % InkBridge.story.get_variable("prologo_promessa"))
	get_tree().quit()
