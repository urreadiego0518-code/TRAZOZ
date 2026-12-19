extends SceneTree
## Prueba del sistema de caída/respawn (incremento FASE 2).
## Ejecutar: godot --headless -s res://tests/smoke_respawn.gd
##
## Provoca una caída intencional, verifica reaparición en SpawnPoint,
## movilidad inmediata tras el respawn y ausencia de bucle infinito.

const MAIN_SCENE := "res://scenes/world/main.tscn"
const FLOOR_Y: float = 1.45
const EPS: float = 0.15


func _init() -> void:
	var main: Node = load(MAIN_SCENE).instantiate()
	root.add_child(main)
	_run(main)


func _run(main: Node) -> void:
	await _frames(60)
	var failures: PackedStringArray = []

	var player := main.get_node_or_null("Player") as CharacterBody3D
	var respawn := main.get_node_or_null("Player/Respawn") as FallRespawn
	var spawn := main.get_node_or_null("SpawnPoint") as Marker3D
	if player == null or respawn == null or spawn == null:
		failures.append("Faltan Player, Respawn o SpawnPoint")
		_report(failures)
		return

	if respawn.fall_limit_y >= spawn.global_position.y:
		failures.append("fall_limit_y (%.2f) no está bajo el SpawnPoint (%.2f)"
			% [respawn.fall_limit_y, spawn.global_position.y])

	# 1. Caída intencional: teletransporte bajo el límite con velocidad.
	player.global_position = Vector3(spawn.global_position.x, respawn.fall_limit_y - 15.0, spawn.global_position.z)
	player.velocity = Vector3(0, -20, 0)

	# 2. Debe reaparecer en SpawnPoint (y no en el aire ni dentro del suelo).
	var respawned := false
	for i in 120:
		await physics_frame
		if respawn.get_respawn_count() >= 1:
			respawned = true
			break
	if not respawned:
		failures.append("No detectó la caída (count=0)")
		_report(failures)
		return
	var pos: Vector3 = player.global_position
	var d: float = pos.distance_to(spawn.global_position)
	if d > 0.01:
		failures.append("Reapareció a %.3f m del SpawnPoint: %s" % [d, pos])
	if pos.y > FLOOR_Y + 1.0:
		failures.append("Reapareció flotando: y=%.2f" % pos.y)
	if pos.y < FLOOR_Y - EPS:
		failures.append("Reapareció dentro del suelo: y=%.2f" % pos.y)

	# 3. Estado físico: velocidad a cero y aterriza limpio.
	if player.velocity.length_squared() > 0.0001:
		failures.append("Velocity no se reseteó: %s" % player.velocity)
	for i in 60:
		if player.is_on_floor():
			break
		await physics_frame
	if not player.is_on_floor():
		failures.append("No aterriza tras el respawn")
	if absf(player.global_position.y - FLOOR_Y) > EPS:
		failures.append("Altura final %.2f, esperada %.2f" % [player.global_position.y, FLOOR_Y])

	# 4. Movilidad inmediata: caminar (30 frames = duración de referencia).
	var z0: float = player.global_position.z
	_press(&"move_forward")
	await _frames(30)
	_release(&"move_forward")
	var walk_dist: float = z0 - player.global_position.z
	if walk_dist < 0.3:
		failures.append("No puede caminar tras respawn")

	# 5. Movilidad inmediata: sprint (misma duración que caminar).
	z0 = player.global_position.z
	_press(&"move_forward")
	_press(&"sprint")
	await _frames(30)
	_release(&"move_forward")
	_release(&"sprint")
	var sprint_dist: float = z0 - player.global_position.z
	if sprint_dist <= walk_dist * 1.15:
		failures.append("Sprint tras respawn: %f vs caminar %f" % [sprint_dist, walk_dist])

	# 6. Movilidad inmediata: salto.
	for i in 60:
		if player.is_on_floor():
			break
		await physics_frame
	_press(&"jump")
	await _frames(3)
	_release(&"jump")
	var peak: float = player.global_position.y
	await _frames(10)
	peak = maxf(peak, player.global_position.y)
	if peak < FLOOR_Y + 0.5:
		failures.append("No salta tras respawn: pico %.2f" % peak)

	# 7. Sin bucle: el contador no debe seguir subiendo en reposo.
	var count_before: int = respawn.get_respawn_count()
	await _frames(90)
	if respawn.get_respawn_count() != count_before:
		failures.append("Bucle de respawn: %d → %d"
			% [count_before, respawn.get_respawn_count()])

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


func _report(failures: PackedStringArray) -> void:
	if failures.is_empty():
		print("SMOKE_OK: respawn correcto, movilidad inmediata, sin bucles")
	else:
		for f in failures:
			print("SMOKE_FAIL: " + f)
	quit(1 if not failures.is_empty() else 0)
