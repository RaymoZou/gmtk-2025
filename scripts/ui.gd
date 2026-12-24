# all inclusive script for managing ui - may break down into individual components later
extends Control

const UiText = preload("res://scripts/ui_text.gd")

@onready var money_text : RichTextLabel = %MoneyLabel
@onready var selectable_display : VBoxContainer = %SelectableDisplay # vbox
@onready var satisfaction_label : RichTextLabel = %SatisfactionLabel
@export var curr_selected : Node = null
var _office_heading: Label
var _office_button: Button
var _office_status: Label

func _ready() -> void:
	GameManager.money_updated.connect(_on_money_updated)
	GameManager.satisfaction_updated.connect(_on_satisfaction_updated)
	GameManager.game_over.connect(_on_game_over)
	SignalBus.passenger_dropped_off.connect(_on_passenger_dropped_off)
	SignalBus.selected.connect(_on_selected)
	SignalBus.bus_updated.connect(render_bus_info) # Update bus info when bus state changes
	SignalBus.station_updated.connect(render_station_info) # Update station info when capacity is increased

# creates a button to display in the UI
func create_ui_button(text: String, tooltip: String, pressed_func: Callable) -> Button:
	var button = Button.new()
	button.text = text
	button.tooltip_text = tooltip
	button.pressed.connect(pressed_func)
	return button

# hit-test the camera uses so drags that start on the HUD never pan the map
func is_point_over_hud(pos: Vector2) -> bool:
	for node in [get_node("VBoxContainer"), get_node("GameOver")]:
		var ctrl := node as Control
		if ctrl.visible and ctrl.get_global_rect().has_point(pos):
			return true
	return false

func clear_selectable_display():
	for child in selectable_display.get_children():
		selectable_display.remove_child(child)
		child.queue_free()

# NOTE: assumes only one track, need to edit this function in the feature once we need to support multiple tracks
func render_general_info():
	clear_selectable_display()
	var label = RichTextLabel.new()
	label.text = "Select a bus, station, or the Fleet Office"
	label.fit_content = true
	selectable_display.add_child(label)

func render_office_info(office: FleetOffice) -> void:
	clear_selectable_display()
	_office_heading = Label.new()
	_office_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	selectable_display.add_child(_office_heading)
	_office_button = create_ui_button("Buy Bus — $%d" % FleetOffice.BUS_COST,
			"Put a new bus into service on the loop.", office.buy_bus)
	selectable_display.add_child(_office_button)
	_office_status = Label.new()
	_office_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	selectable_display.add_child(_office_status)
	_refresh_office_info(office)

func _refresh_office_info(office: FleetOffice) -> void:
	var count := office.track.bus_count()
	_office_heading.text = "Fleet Office · %d %s in service" % [count, "bus" if count == 1 else "buses"]
	var has_money := GameManager.money >= FleetOffice.BUS_COST
	var has_room := has_money and office.track.find_bus_spawn_offset() >= 0.0
	_office_button.disabled = not has_room
	_office_status.text = "No room on the loop yet." if has_money and not has_room else ""
	_office_status.visible = not _office_status.text.is_empty()

func _process(_delta: float) -> void:
	if curr_selected is FleetOffice and selectable_display.is_visible_in_tree():
		_refresh_office_info(curr_selected)

# call the render functions below when the state of the stations or buses change
func render_station_info(station: Station):
	clear_selectable_display()
	var capacity_button = create_ui_button(UiText.upgrade_button_text("capacity", station.capacity, Station.CAPACITY_COST), "Current capacity is %d. Cost to increase capacity: $%d." % [station.capacity, Station.CAPACITY_COST], station.increase_capacity)
	capacity_button.disabled = GameManager.money < Station.CAPACITY_COST
	selectable_display.add_child(capacity_button)

func render_bus_info(bus : Bus):
	clear_selectable_display()
	
	# speed button
	var speed_button = create_ui_button(UiText.upgrade_button_text("speed", bus.speed, Bus.SPEED_COST), "Current speed is %d. Cost to increase speed: $%d." % [bus.speed, Bus.SPEED_COST], bus.increase_speed)
	speed_button.disabled = GameManager.money < Bus.SPEED_COST
	selectable_display.add_child(speed_button)

	# capacity button
	var capacity_button = create_ui_button(UiText.upgrade_button_text("capacity", bus.capacity, Bus.CAPACITY_COST), "Current capacity is %d. Cost to increase capacity: $%d." % [bus.capacity, Bus.CAPACITY_COST], bus.increase_capacity)
	capacity_button.disabled = GameManager.money < Bus.CAPACITY_COST
	selectable_display.add_child(capacity_button)

	# loading time button
	var loading_time_button = create_ui_button(UiText.upgrade_button_text("loading time", bus.loading_time, Bus.LOADING_TIME_COST), "Current loading time is %d. Cost to decrease loading time: $%d." % [bus.loading_time, Bus.LOADING_TIME_COST], bus.decrease_loading_time)
	loading_time_button.disabled = GameManager.money < Bus.LOADING_TIME_COST
	selectable_display.add_child(loading_time_button)

func render_selected():
	if curr_selected is Station:
		render_station_info(curr_selected as Station)
	elif curr_selected is Bus:
		render_bus_info(curr_selected as Bus)
	elif curr_selected is FleetOffice:
		render_office_info(curr_selected as FleetOffice)
	else:
		render_general_info()

func _on_selected(object : Node):
	curr_selected = object
	# print(curr_selected)
	render_selected()

func _on_passenger_dropped_off(_money : int, satisfaction: int):
	satisfaction_label.text = "Passenger satisfaction (last drop off): %d" % satisfaction
 
func _on_money_updated(amount : int):
	# print("ui: updated money with %d" % amount)
	money_text.text = "Money: [color=yellow]$%d[/color]" % amount
	if curr_selected is FleetOffice:
		_refresh_office_info(curr_selected)
	else:
		render_selected()

func _on_satisfaction_updated(amount: int):
	satisfaction_label.text = "Satisfaction level: %d" % amount
	
func _on_game_over():
	get_node("VBoxContainer").visible = false
	get_node("GameOver").visible = true
	
