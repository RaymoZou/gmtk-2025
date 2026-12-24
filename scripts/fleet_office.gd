extends Area3D
class_name FleetOffice

const BUS_COST := 250

@export var track: Track
@export var highlight_material: Material

@onready var _building: MeshInstance3D = $Building

var _pressed_here := false

func _ready() -> void:
	input_event.connect(_on_input_event)
	mouse_exited.connect(func(): _pressed_here = false)
	SignalBus.selected.connect(_on_selected)

func buy_bus() -> bool:
	if GameManager.money < BUS_COST:
		return false
	var offset := track.find_bus_spawn_offset()
	if offset < 0.0 or track.spawn_bus(offset) == null:
		return false
	GameManager.money -= BUS_COST
	GameManager.money_updated.emit(GameManager.money)
	return true

func _on_input_event(_camera: Node, event: InputEvent, _position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressed_here = true
		elif _pressed_here:
			_pressed_here = false
			SignalBus.selected.emit(self)

func _on_selected(object: Node) -> void:
	_building.material_overlay = highlight_material if object == self else null
