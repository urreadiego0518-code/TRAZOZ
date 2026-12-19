class_name Player
extends CharacterBody3D
## Movimiento en tercera persona (FASE 2).
##
## Responsabilidades: física (gravedad, salto, suelo), desplazamiento
## relativo a la cámara y giro visual hacia la dirección de movimiento.
## NO controla la cámara: eso es trabajo de CameraRig (hijo de este nodo).

const WALK_SPEED: float = 4.0
const SPRINT_SPEED: float = 7.5
## Qué tan rápido alcanza la velocidad objetivo (peso exponencial).
const ACCELERATION: float = 10.0
## Control reducido en el aire: permite virar pero no acelerar igual.
const AIR_CONTROL: float = 0.4
const JUMP_VELOCITY: float = 4.5

@onready var _camera_rig: CameraRig = $CameraRig
@onready var _visual: Node3D = $Visual

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _physics_process(delta: float) -> void:
	_apply_gravity(delta)
	_handle_jump()
	_handle_horizontal_movement(delta)
	_face_movement_direction(delta)
	move_and_slide()


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta


func _handle_jump() -> void:
	if is_on_floor() and Input.is_action_just_pressed(&"jump"):
		velocity.y = JUMP_VELOCITY


func _handle_horizontal_movement(delta: float) -> void:
	# Input en pantalla: +y = hacia atrás. Con forward = -Z local.
	var input_vec: Vector2 = Input.get_vector(
		&"move_left", &"move_right", &"move_forward", &"move_back"
	)
	# Rotar el input por el yaw de la cámara: adelante = lo que mira la cámara.
	var direction: Vector3 = Basis(Vector3.UP, _camera_rig.rotation.y) * Vector3(
		input_vec.x, 0.0, input_vec.y
	)

	var speed: float = SPRINT_SPEED if Input.is_action_pressed(&"sprint") else WALK_SPEED
	var target: Vector3 = direction * speed

	var control: float = 1.0 if is_on_floor() else AIR_CONTROL
	var weight: float = 1.0 - exp(-ACCELERATION * control * delta)
	velocity.x = lerpf(velocity.x, target.x, weight)
	velocity.z = lerpf(velocity.z, target.z, weight)


func _face_movement_direction(delta: float) -> void:
	var horizontal := Vector2(velocity.x, velocity.z)
	if horizontal.length_squared() < 0.01:
		return
	# La malla mira -Z: para que -Z apunte a `direction`, yaw = atan2(-x, -z).
	var target_yaw: float = atan2(-horizontal.x, -horizontal.y)
	_visual.rotation.y = lerp_angle(_visual.rotation.y, target_yaw, 1.0 - exp(-12.0 * delta))
