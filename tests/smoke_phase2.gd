extends SceneTree
## Prueba funcional FASE 2: movimiento, salto, gravedad, suelo y cámara.
## Ejecutar: godot --headless -s res://tests/smoke_phase2.gd
##
## Simula input real con InputEventAction/parse_input_event (mismo flujo
## que el ratón/teclado real; action_press() no dispara just_pressed) y observa
## en el CharacterBody3D durante varios fotogramas de física.

const MAIN_SCENE := "res://scenes/world/main.tscn"
## Piso de la isla principal: deck_height/2 = 0.6. La cápsula (h=1.7)
## debe reposar con el centro en 0.6 + 0.85 = 1.45.
const FLOOR_Y: float = 1.45
const EPS: float = 0.06


func _init() -> void:
	var main: Node = load(MAIN_SCENE).instantiate()
	root.add_child(main)
	_run(main)


func _run(main: Node) -> void:
	await _frames(5)
	var failures: PackedStringArray = []
	var player := main.get_node_or_null("Player") as CharacterBody3D
	if player == null:
		failures.append("Sin Player en main.tscn")
		_report(failures)
		return

	var cam_rig := player.get_node_or_null("CameraRig") as Node3D
	var arm := player.get_node_or_null("CameraRig/SpringArm") as SpringArm3D
	var cam := player.get_node_or_null("CameraRig/SpringArm/Camera3D") as Camera3D
	if cam_rig == null or arm == null or cam == null:
		failures.append("Jerarquía de cámara incompleta")
	else:
		if not cam.current:
			failures.append("La cámara del jugador no está activa")
		# El brazo debe excluir el cuerpo del jugador (no colisiona consigo).
		# Verificado por comportamiento: si colisionara, get_hit_length() ~ 0.
		if arm.get_hit_length() < 1.0:
			failures.append("SpringArm mide %f: choca con el propio jugador" % arm.get_hit_length())

	# 1. Aparición: cae y aterriza sobre la isla.
	await _frames(60)
	if not player.is_on_floor():
		failures.append("No aterriza tras caer (is_on_floor=false)")
	var landed_y: float = player.global_position.y
	if absf(landed_y - FLOOR_Y) > EPS:
		failures.append("Altura de reposo %f, esperada %f" % [landed_y, FLOOR_Y])

	# 2. Quieto: velocidad horizontal residual ~0.
	await _frames(30)
	if Vector2(player.velocity.x, player.velocity.z).length() > 0.2:
		failures.append("Se desliza estando quieto: %s" % player.velocity)

	# 3. Caminar hacia adelante (relativo a cámara, yaw=0 → -Z).
	var z0: float = player.global_position.z
	_press(&"move_forward")
	await _frames(45)
	_release(&"move_forward")
	var moved_forward: float = z0 - player.global_position.z
	if moved_forward < 1.0:
		failures.append("Adelante apenas avanzó: %f" % moved_forward)

	# 4. Sprint: recorrido con sprint > recorrido caminando (misma duración).
	# Reiniciamos posición para que no se salga de la isla (radio 7).
	player.global_position = Vector3(0, FLOOR_Y + 0.1, 2)
	player.velocity = Vector3.ZERO
	await _wait_floor(player)
	var x0: float = player.global_position.x
	_press(&"move_right")
	await _frames(45)
	_release(&"move_right")
	var walked: float = player.global_position.x - x0
	if walked < 0.5:
		failures.append("Derecha apenas avanzó: %f" % walked)

	_press(&"move_right")
	_press(&"sprint")
	await _frames(45)
	_release(&"move_right")
	_release(&"sprint")
	var sprinted: float = player.global_position.x - x0 - walked
	if sprinted <= walked * 1.15:
		failures.append("Sprint no diferencia: corrió %f vs caminó %f" % [sprinted, walked])

	# 5. Salto: sube, aterriza de nuevo y no atraviesa el suelo.
	player.global_position = Vector3(0, FLOOR_Y + 0.1, 2)
	player.velocity = Vector3.ZERO
	# Ojo: tras teletransportar hay que esperar a estar en suelo; si no,
	# is_on_floor() es false en el frame en que just_pressed está activo
	# y el salto nunca se dispara.
	await _wait_floor(player)
	_press(&"jump")
	await _frames(3)
	_release(&"jump")
	var peak_y: float = player.global_position.y
	await _frames(10)
	peak_y = maxf(peak_y, player.global_position.y)
	if peak_y < FLOOR_Y + 0.5:
		failures.append("Salto demasiado bajo: %f" % peak_y)
	var min_y: float = player.global_position.y
	for i in 90:
		await physics_frame
		min_y = minf(min_y, player.global_position.y)
		if not player.is_on_floor() and player.velocity.y < 0.0 and min_y < FLOOR_Y - EPS:
			break
	if min_y < FLOOR_Y - EPS - 0.2:
		failures.append("Atraviesa el suelo: y=%f" % min_y)
	if not player.is_on_floor():
		await _frames(60)
		if not player.is_on_floor():
			failures.append("No vuelve al suelo tras el salto")

	# 6. Cámara: límites verticales. Enviamos mouse motion extremo.
	var cam_pitch: float = (cam_rig.get_node("SpringArm") as Node3D).rotation.x
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(0, -100000)  # ratón arriba al límite
	Input.parse_input_event(motion)
	await _frames(3)
	var pitch_up: float = (cam_rig.get_node("SpringArm") as Node3D).rotation.x
	motion = InputEventMouseMotion.new()
	motion.relative = Vector2(0, 100000)  # ratón abajo al límite
	Input.parse_input_event(motion)
	await _frames(3)
	var pitch_down: float = (cam_rig.get_node("SpringArm") as Node3D).rotation.x
	if not (pitch_up > cam_pitch - 0.01 and pitch_up >= -1.0 and pitch_up <= 1.1):
		failures.append("Pitch sube mal: %f" % pitch_up)
	if not (pitch_down <= pitch_up + 0.01 and pitch_down >= -0.9 and pitch_down <= 0.2):
		failures.append("Pitch baja mal: %f" % pitch_down)

	# 7. Captura del ratón (estado interno; headless no tiene OS real).
	var rig_script := cam_rig
	if rig_script.get("mouse_captured") != true:
		failures.append("Ratón no capturado al iniciar")

	_report(failures)


func _press(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)


func _release(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = false
	Input.parse_input_event(ev)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


## Espera hasta 60 fotogramas a que el jugador toque suelo.
func _wait_floor(player: CharacterBody3D) -> void:
	for i in 60:
		if player.is_on_floor():
			return
		await physics_frame


func _report(failures: PackedStringArray) -> void:
	if failures.is_empty():
		print("SMOKE_OK: FASE 2 - movimiento, salto, suelo y cámara correctos")
	else:
		for f in failures:
			print("SMOKE_FAIL: " + f)
	quit(1 if not failures.is_empty() else 0)
