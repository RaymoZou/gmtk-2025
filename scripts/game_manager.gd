extends Node

const STARTING_MONEY : int = 100
const SATISFACTION_LEVEL_GOAL: int = 1500

var stations: Array[Station] = []

var money: int = STARTING_MONEY
var satisfaction_rating: int = 0
@export var selected: Node # currently selected item (bus, station, etc.)

signal money_updated(amount : int)
signal satisfaction_updated(amount: int)
signal game_over

func _ready() -> void:
	money_updated.emit(money)
	SignalBus.passenger_dropped_off.connect(_on_passenger_dropped_off)
	SignalBus.bus_updated.connect(_on_bus_updated)

func _on_bus_updated(_bus: Bus) -> void:
	money_updated.emit(money)

func _on_passenger_dropped_off(fare: int, satisfaction: int) -> void:
	money += fare
	satisfaction_rating += satisfaction
	money_updated.emit(money)
	satisfaction_updated.emit(satisfaction_rating)
	
	# if satisfaction_rating >= SATISFACTION_LEVEL_GOAL:
		# game_over.emit()
		
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		SignalBus.selected.emit(null)
