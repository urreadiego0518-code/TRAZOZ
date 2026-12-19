class_name FallRespawn
extends Node3D
## Detección de caída al vacío y reaparición (incremento FASE 2).
##
## Componente independiente: cuelga del Player pero NO toca player.gd
## ni camera_rig.gd. Solo lee la posición del cuerpo y, si cruza el
## límite, lo teletransporta al SpawnPoint con velocidad a cero.
##
## La cámara sigue sola: es hija del cuerpo y viaja con él.
##
## Anti-bucle: si el SpawnPoint estuviera a la altura del límite o más
## abajo, cada frame re-dispararía el respawn. Se valida en _ready y
## el sistema se desactiva con error en lugar de buclear.

## Altura mínima: por debajo de esto se cayó al vacío.
@export var fall_limit_y: float = -10.0
## Dónde reaparece (relativo a este nodo: Main/Player/Respawn → ../../SpawnPoint).
@export var spawn_path: NodePath = NodePath("../../SpawnPoint")

@onready var _body: CharacterBody3D = get_parent() as CharacterBody3D
@onready var _spawn: Marker3D = get_node_or_null(spawn_path)

var _respawn_count: int = 0


func _ready() -> void:
	if _spawn == null:
		push_error("FallRespawn: no existe SpawnPoint en '%s'" % spawn_path)
		set_physics_process(false)
		return
	if _spawn.global_position.y <= fall_limit_y:
		push_error(
			(
				"FallRespawn: SpawnPoint (y=%.2f) no está sobre fall_limit_y (y=%.2f). "
				+ "Bucle infinito evitado: sistema desactivado."
			)
			% [_spawn.global_position.y, fall_limit_y]
		)
		set_physics_process(false)


func _physics_process(_delta: float) -> void:
	if _body.global_position.y < fall_limit_y:
		_respawn()


func _respawn() -> void:
	# Teletransporte: posición de aparición + estado físico a cero.
	# is_on_floor() se reevalúa solo en el primer move_and_slide() tras
	# reposicionar; la física queda limpia sin tocar más estado.
	_body.global_position = _spawn.global_position
	_body.velocity = Vector3.ZERO
	_respawn_count += 1


## Contador para tests/telemetría.
func get_respawn_count() -> int:
	return _respawn_count
