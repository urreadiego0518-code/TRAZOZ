extends SceneTree
## Prueba de humo FASE 1: carga main.tscn y verifica que la estructura
## del mundo existe y que las colisiones están construidas.
## Ejecutar: godot --headless -s res://tests/smoke_phase1.gd
##
## Nota: espera un fotograma antes de assertar porque @onready y _ready
## se reparten al entrar al árbol, no de forma síncrona en add_child().

const MAIN_SCENE := "res://scenes/world/main.tscn"


func _init() -> void:
	var main: Node = load(MAIN_SCENE).instantiate()
	root.add_child(main)
	_run(main)


func _run(main: Node) -> void:
	await process_frame
	await process_frame
	var failures: PackedStringArray = []

	# 1. Entorno e iluminación.
	if main.get_node_or_null("WorldEnvironment") == null:
		failures.append("Falta WorldEnvironment")
	var sun := main.get_node_or_null("Sun") as DirectionalLight3D
	if sun == null or not sun.shadow_enabled:
		failures.append("Sol sin sombras")

	# 2. Islas: 2 instancias con colisión construida.
	var islands := main.get_node("Islands").get_children()
	if islands.size() != 2:
		failures.append("Se esperaban 2 islas, hay %d" % islands.size())
	for island in islands:
		var body := island.get_node_or_null("Body") as StaticBody3D
		if body == null:
			failures.append("%s sin StaticBody3D" % island.name)
			continue
		var col := body.get_node("Collision") as CollisionShape3D
		if col.shape == null or not (col.shape is CylinderShape3D):
			failures.append("%s sin colisión cilíndrica" % island.name)
		var grass := body.get_node("Grass") as MeshInstance3D
		if grass.mesh == null:
			failures.append("%s sin malla de césped" % island.name)
		var rock := body.get_node("Rock") as MeshInstance3D
		if rock.mesh == null or rock.position.y >= 0.0:
			failures.append("%s roca mal colgada" % island.name)

	# 3. Anclajes: 4 con orbe, área de detección y posición válida.
	var anchors := main.get_node("Anchors").get_children()
	if anchors.size() != 4:
		failures.append("Se esperaban 4 anclajes, hay %d" % anchors.size())
	var posiciones: Array[Vector3] = []
	for anchor in anchors:
		if not (anchor is AnchorPoint):
			failures.append("%s no es AnchorPoint" % anchor.name)
			continue
		var orb := anchor.get_node_or_null("Orb") as MeshInstance3D
		if orb == null or orb.mesh == null:
			failures.append("%s sin orbe" % anchor.name)
		if anchor.get_node_or_null("DetectArea") == null:
			failures.append("%s sin DetectArea" % anchor.name)
		posiciones.append(anchor.get_anchor_position())
	var unicas := {}
	for p in posiciones:
		unicas[p] = true
	if unicas.size() != posiciones.size():
		failures.append("Anclajes superpuestos")

	# 4. Cámara: la del jugador activa; DebugCamera queda como respaldo inactivo.
	var cam := main.get_node_or_null("DebugCamera") as Camera3D
	if cam == null:
		failures.append("DebugCamera ausente (respaldo)")
	var active := main.get_viewport().get_camera_3d()
	if active == null or not active.name.ends_with("Camera3D"):
		failures.append("Ninguna cámara activa")
	elif active == cam:
		failures.append("DebugCamera sigue activa: debe mandar la del jugador")

	if failures.is_empty():
		print("SMOKE_OK: FASE 1 estructural - todo presente")
	else:
		for f in failures:
			print("SMOKE_FAIL: " + f)
	quit(1 if not failures.is_empty() else 0)
