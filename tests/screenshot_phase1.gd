extends SceneTree
## Captura una captura de pantalla de main.tscn para revisión visual.
## Ejecutar: godot -s res://tests/screenshot_phase1.gd
## (no en --headless: necesita render real)

const MAIN_SCENE := "res://scenes/world/main.tscn"
const OUT_PATH := "res://docs/phase1_preview.png"


func _init() -> void:
	var main: Node = load(MAIN_SCENE).instantiate()
	root.add_child(main)
	_shot(main)


func _shot(main: Node) -> void:
	await process_frame
	await process_frame
	await process_frame
	var img: Image = root.get_texture().get_image()
	var err: Error = img.save_png(OUT_PATH)
	if err == OK:
		print("SHOT_OK: " + ProjectSettings.globalize_path(OUT_PATH))
	else:
		print("SHOT_FAIL: error %d" % err)
	quit(0)
