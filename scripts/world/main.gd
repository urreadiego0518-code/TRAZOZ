extends Node3D
## Escena principal de TRAZOS (FASE 1).
## Orquesta el mundo: islas, anclajes y la cámara de revisión.
##
## La cámara que hay aquí es TEMPORAL: sirve para mirar la isla mientras
## no existe personaje (FASE 2 la reemplaza por la cámara en tercera persona).

@onready var _debug_camera: Camera3D = $DebugCamera


func _ready() -> void:
	_debug_camera.look_at(Vector3.ZERO)
