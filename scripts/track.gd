extends Path3D

class_name Track

@export var bus_scene : PackedScene
@export var bus_path_scene : PackedScene
@onready var mesh : MeshInstance3D = $LoopMap0/loop0/Loop1

const BUS_SPAWN_OFFSET : float = 100.0

func _ready() -> void:
	spawn_bus(BUS_SPAWN_OFFSET)

# 1) add child PathFollow3D
# 2) add bus scene as child of PathFollow3D
# the offset is how many units along the path the bus should spawn
func spawn_bus(offset: float) -> void:
	var path = bus_path_scene.instantiate() as BusPath
	add_child(path)
	path.progress = offset
	var bus_instance = bus_scene.instantiate() as Bus
	path.add_child(bus_instance)
	path.bus = bus_instance
