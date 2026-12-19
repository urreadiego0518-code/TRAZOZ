class_name AnchorPoint
extends Node3D
## Punto de anclaje: orbe luminoso flotante donde el jugador puede empezar
## o cerrar un circuito. La FASE 1 solo lo muestra y lo hace latir; la
## detección de proximidad del trazado (FASE 3) leerá su posición global.
##
## El detector de trazos NUNCA cuelga de aquí: este nodo es pasivo.

@export var pulse_speed: float = 2.0
@export var pulse_amount: float = 0.12

@onready var _orb: MeshInstance3D = $Orb

var _time: float = 0.0


func _ready() -> void:
	# Semilla distinta por anclaje para que no latan todos al unísono.
	_time = float(get_index()) * 0.7


func _process(delta: float) -> void:
	_time += delta
	var scale_factor: float = 1.0 + sin(_time * pulse_speed) * pulse_amount
	_orb.scale = Vector3.ONE * scale_factor


## Posición mundial donde el trazado debe engancharse.
func get_anchor_position() -> Vector3:
	return _orb.global_position
