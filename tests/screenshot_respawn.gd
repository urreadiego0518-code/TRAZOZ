extends SceneTree
## Captura del sistema de respawn: caída intencional + reaparición.
## Ejecutar: godot -s res://tests/screenshot_respawn.gd (no en --headless)

const MAIN_SCENE := "res://scenes/world/main.tscn"
const OUT_PATH := "res://docs/respawn_preview.png"


func _init() -> void:
	var main: Node = load(MAIN_SCENE).instantiate()
	root.add_child(main)
	_shot(main)


func _shot(main: Node) -> void:
	for i in 60:
		await physics_frame
	var player := main.get_node("Player") as CharacterBody3D
	var respawn := main.get_node("Player/Respawn") as FallRespawn

	# Caída intencional y espera del respawn.
	player.global_position = Vector3(
		respawn.get_parent().global_position.x,
		respawn.fall_limit_y - 15.0,
		4.0
	)
	player.velocity = Vector3(0, -20, 0)
	for i in 120:
		await physics_frame
		if respawn.get_respawn_count() >= 1:
			break
	# Esperar aterrizar y estabilizar.
	for i in 60:
		await physics_frame
	print("RESPAWN_COUNT: %d | POS: %s" % [respawn.get_respawn_count(), player.global_position])

	# Encuadre: brazo arriba mirando al jugador recién reaparecido.
	var rig := main.get_node("Player/CameraRig") as Node3D
	rig.rotation.y = 0.5
	var arm := rig.get_node("SpringArm") as SpringArm3D
	arm.rotation.x = -0.45
	await process_frame
	await process_frame
	var img: Image = root.get_texture().get_image()
	var err: Error = img.save_png(OUT_PATH)
	if err == OK:
		print("SHOT_OK: " + ProjectSettings.globalize_path(OUT_PATH))
	else:
		print("SHOT_FAIL: error %d" % err)
	quit(0)
