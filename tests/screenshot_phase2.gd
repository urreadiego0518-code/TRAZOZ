extends SceneTree
## Captura la vista del personaje sobre la isla (cámara del jugador).
## Ejecutar: godot -s res://tests/screenshot_phase2.gd (no en --headless)

const MAIN_SCENE := "res://scenes/world/main.tscn"
const OUT_PATH := "res://docs/phase2_preview.png"


func _init() -> void:
	var main: Node = load(MAIN_SCENE).instantiate()
	root.add_child(main)
	_shot(main)


func _shot(main: Node) -> void:
	# Esperamos a que el jugador aterrice y la cámara estabilice.
	for i in 90:
		await physics_frame
	var active_cam := root.get_camera_3d()
	print("CAM_ACTIVA: %s" % (active_cam.get_path() if active_cam else "NINGUNA"))
	# Pitch negativo = brazo arriba mirando hacia abajo (encuadra al jugador).
	var rig := main.get_node("Player/CameraRig") as Node3D
	rig.rotation.y = 0.5
	var arm := rig.get_node("SpringArm") as SpringArm3D
	arm.rotation.x = -0.5
	await process_frame
	await process_frame
	var img: Image = root.get_texture().get_image()
	var err: Error = img.save_png(OUT_PATH)
	if err == OK:
		print("SHOT_OK: " + ProjectSettings.globalize_path(OUT_PATH))
	else:
		print("SHOT_FAIL: error %d" % err)
	quit(0)
