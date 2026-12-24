extends Path3D

class_name Track

@export var bus_scene : PackedScene
@export var bus_path_scene : PackedScene
@onready var mesh : MeshInstance3D = $LoopMap0/loop0/Loop1

const BUS_SPAWN_OFFSET : float = 100.0
const BUS_SPAWN_CLEARANCE := 9.0 # Keep room around the bus as it enters service.
const BUS_SPAWN_SEARCH_STEP := 0.25

func _ready() -> void:
	spawn_bus(BUS_SPAWN_OFFSET)

# 1) add child PathFollow3D
# 2) add bus scene as child of PathFollow3D
# the offset is how many units along the path the bus should spawn
func spawn_bus(offset: float) -> Bus:
	if bus_path_scene == null or bus_scene == null:
		return null
	var path := bus_path_scene.instantiate() as BusPath
	add_child(path)
	path.progress = offset
	var bus_instance := bus_scene.instantiate() as Bus
	path.add_child(bus_instance)
	path.bus = bus_instance
	return bus_instance

func bus_count() -> int:
	return _bus_paths().size()

func find_bus_spawn_offset() -> float:
	var length := curve.get_baked_length()
	if length < 2.0 * BUS_SPAWN_CLEARANCE:
		return -1.0
	var paths := _bus_paths()
	if paths.is_empty():
		return 0.0
	paths.sort_custom(func(a: BusPath, b: BusPath): return a.progress < b.progress)

	var best_offset := -1.0
	var best_gap := 0.0
	for index in paths.size():
		var start := paths[index].progress
		var end := paths[index + 1].progress if index + 1 < paths.size() else paths[0].progress + length
		var gap := end - start
		if gap <= best_gap or gap < 2.0 * BUS_SPAWN_CLEARANCE:
			continue
		var candidate := _find_offset_in_gap(start, end, length, paths)
		if candidate >= 0.0:
			best_gap = gap
			best_offset = candidate
	return best_offset

func _find_offset_in_gap(start: float, end: float, length: float, paths: Array[BusPath]) -> float:
	var midpoint := (start + end) * 0.5
	# The midpoint usually wins, but bends and nearby road sections can block it.
	var steps := ceili((midpoint - start - BUS_SPAWN_CLEARANCE) / BUS_SPAWN_SEARCH_STEP)
	for step in range(steps + 1):
		var shift := minf(step * BUS_SPAWN_SEARCH_STEP, midpoint - start - BUS_SPAWN_CLEARANCE)
		var ahead := fposmod(midpoint + shift, length)
		if _has_spawn_clearance(ahead, paths):
			return ahead
		if step > 0:
			var behind := fposmod(midpoint - shift, length)
			if _has_spawn_clearance(behind, paths):
				return behind
	return -1.0

func _bus_paths() -> Array[BusPath]:
	var paths: Array[BusPath] = []
	for child in get_children():
		if child is BusPath and is_instance_valid(child.bus):
			paths.append(child)
	return paths

func _has_spawn_clearance(offset: float, paths: Array[BusPath]) -> bool:
	# Nearby stretches of track can be close in 3D despite being far apart on the loop.
	var template := paths[0].bus
	var collider: CollisionShape3D = template.get_node("CollisionShape3D")
	var half_size := (collider.shape as BoxShape3D).size * 0.5
	var pose := global_transform * curve.sample_baked_with_rotation(offset, true, true)
	var candidate := pose * template.transform * collider.transform
	var radius := Vector2(half_size.x * candidate.basis.x.length(),
			half_size.z * candidate.basis.z.length()).length()
	var footprint := PackedVector2Array()
	for path in paths:
		var other: CollisionShape3D = path.bus.get_node("CollisionShape3D")
		var delta := candidate.origin - other.global_position
		var distance_squared := Vector2(delta.x, delta.z).length_squared()
		if distance_squared < BUS_SPAWN_CLEARANCE * BUS_SPAWN_CLEARANCE:
			return false
		if distance_squared >= 4.0 * radius * radius:
			continue
		if footprint.is_empty():
			footprint = _footprint(candidate, half_size)
		if not Geometry2D.intersect_polygons(footprint, _footprint(other.global_transform, half_size)).is_empty():
			return false
	return true

func _footprint(pose: Transform3D, half_size: Vector3) -> PackedVector2Array:
	# All buses use the same box collider and the route is flat.
	var front_left := pose * Vector3(-half_size.x, 0.0, -half_size.z)
	var front_right := pose * Vector3(half_size.x, 0.0, -half_size.z)
	var rear_right := pose * Vector3(half_size.x, 0.0, half_size.z)
	var rear_left := pose * Vector3(-half_size.x, 0.0, half_size.z)
	return PackedVector2Array([Vector2(front_left.x, front_left.z), Vector2(front_right.x, front_right.z),
			Vector2(rear_right.x, rear_right.z), Vector2(rear_left.x, rear_left.z)])
