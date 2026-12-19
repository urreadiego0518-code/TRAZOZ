class_name FloatingIsland
extends Node3D
## Isla flotante low-poly generada por código: disco de césped arriba,
## roca cónica debajo y colisión real solo en la superficie caminable.
##
## Todo el tamaño es por export: cada instancia de la escena puede tener
## su propio radio sin usar escalas (escalar cuerpos físicos da advertencias).

@export var radius: float = 7.0
@export_range(0.5, 4.0, 0.1) var deck_height: float = 1.2
@export var rock_depth: float = 5.0
## Número de lados del cilindro: bajo = look low-poly intencional.
@export_range(6, 32) var segments: int = 10

@onready var _grass: MeshInstance3D = $Body/Grass
@onready var _rock: MeshInstance3D = $Body/Rock
@onready var _collision: CollisionShape3D = $Body/Collision


func _ready() -> void:
	_build_deck_mesh()
	_build_rock_mesh()
	_build_collision()


## Altura absoluta de la superficie caminable (para posicionar cosas encima).
func get_deck_top_y() -> float:
	return global_position.y + deck_height * 0.5


func _build_deck_mesh() -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = deck_height
	mesh.radial_segments = segments
	mesh.rings = 1
	_grass.mesh = mesh


func _build_rock_mesh() -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.98
	mesh.bottom_radius = radius * 0.18
	mesh.height = rock_depth
	mesh.radial_segments = segments
	mesh.rings = 1
	_rock.mesh = mesh
	# La roca cuelga justo debajo del disco.
	_rock.position.y = -(deck_height * 0.5 + rock_depth * 0.5)


func _build_collision() -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = deck_height
	_collision.shape = shape
	_collision.position = Vector3.ZERO
