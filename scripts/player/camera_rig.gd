class_name CameraRig
extends Node3D
## Cámara en tercera persona (FASE 2).
##
## Estructura: CameraRig (yaw) > SpringArm3D (pitch + distancia con
## colisión) > Camera3D. Es hijo directo del Player, así que lo sigue
## exactamente (sin vibración por interpolación).
##
## El ratón se captura al iniciar; Esc lo libera y cualquier clic lo
## vuelve a capturar. La FASE 4 convertirá Esc en el menú de pausa.

@export var mouse_sensitivity: float = 0.0025
## Límite superior del brazo: cámara alta mirando hacia abajo.
@export var min_pitch: float = deg_to_rad(-45.0)
## Límite inferior del brazo: cámara baja mirando hacia arriba.
@export var max_pitch: float = deg_to_rad(60.0)

@onready var _arm: SpringArm3D = $SpringArm
@onready var _camera: Camera3D = $SpringArm/Camera3D

var mouse_captured: bool = false


func _ready() -> void:
	# El brazo no debe chocar con el propio cuerpo del jugador.
	_arm.add_excluded_object(get_parent().get_rid())
	capture_mouse()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and mouse_captured:
		# Ratón a la derecha (+x) → yaw disminuye → la vista gira a la derecha.
		rotation.y -= event.relative.x * mouse_sensitivity
		_arm.rotation.x = clampf(
			_arm.rotation.x - event.relative.y * mouse_sensitivity,
			min_pitch, max_pitch
		)
	elif event.is_action_pressed(&"pause"):
		if mouse_captured:
			release_mouse()
		else:
			capture_mouse()
	elif event is InputEventMouseButton and event.pressed and not mouse_captured:
		# Clic con el ratón libre: recaptura para volver al juego.
		capture_mouse()


func capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	mouse_captured = true


func release_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	mouse_captured = false
