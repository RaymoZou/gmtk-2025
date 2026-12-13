extends Camera3D

const MAX_ZOOM_IN : int = 10
const MAX_ZOOM_OUT : int = 200
const ZOOM_AMOUNT : int = 10
const PAN : float = 40

# Pure gesture math, also unit-tested headlessly via preload.
# Zoom factor for one pinch frame: spread (curr > prev) -> factor < 1
# -> camera size shrinks -> zoom in. Pinch together -> factor > 1 -> zoom out.
static func pinch_zoom_factor(prev_dist: float, curr_dist: float) -> float:
	return prev_dist / maxf(curr_dist, 1.0)

# Camera frustum offset delta for one one-finger drag frame; content follows
# the finger. Scaled by camera size over canvas height so panning feels the
# same at every zoom level and every screen resolution.
static func pan_delta(relative: Vector2, cam_size: float, viewport_height: float) -> Vector2:
	return Vector2(-relative.x, relative.y) * (cam_size / viewport_height)

func _process(delta : float) -> void:
	if Input.is_action_just_released("scroll_up") and size > MAX_ZOOM_IN:
		size -= ZOOM_AMOUNT
		
	if Input.is_action_just_released("scroll_down") and size <= MAX_ZOOM_OUT:
		size += ZOOM_AMOUNT
		
	if Input.is_action_pressed("ui_right"):
		h_offset += PAN * delta
		
	if Input.is_action_pressed("ui_left"):
		h_offset -= PAN * delta

	if Input.is_action_pressed("ui_up"):
		v_offset += PAN * delta

	if Input.is_action_pressed("ui_down"):
		v_offset -= PAN * delta

# --- touch gesture state ---
var _touches : Dictionary = {}              # touch index -> latest position
var _pinch_prev_dist : float = 0.0         # finger distance last pinch frame
var _gesture_blocked : bool = false         # first finger landed on the HUD
# Ui autoload, by path rather than identifier: keeps this script loadable in
# headless test context, where autoload identifiers don't exist.
@onready var _ui := get_node("/root/Ui")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_on_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_on_drag(event as InputEventScreenDrag)

func _on_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		if _touches.is_empty():
			_gesture_blocked = _ui.is_point_over_hud(event.position)
		if _gesture_blocked:
			return
		_touches[event.index] = event.position
		if _touches.size() == 2:
			_pinch_prev_dist = _touch_distance()
	else:
		_touches.erase(event.index)
		if _touches.is_empty():
			_gesture_blocked = false
			_pinch_prev_dist = 0.0
		elif _touches.size() >= 2:
			# a lift can end a pinch while fingers remain down (e.g. a third
			# finger leaves): re-anchor so the next drag frame can't snap
			_pinch_prev_dist = _touch_distance()

func _on_drag(event: InputEventScreenDrag) -> void:
	if _gesture_blocked or not _touches.has(event.index):
		return
	_touches[event.index] = event.position
	if _touches.size() >= 2:
		var curr := _touch_distance()
		if _pinch_prev_dist > 1.0 and curr > 1.0:   # degenerate pinch guard
			size = clampf(size * pinch_zoom_factor(_pinch_prev_dist, curr), MAX_ZOOM_IN, MAX_ZOOM_OUT)
		_pinch_prev_dist = curr
	elif _touches.size() == 1:
		var d := pan_delta(event.relative, size, get_viewport().get_visible_rect().size.y)
		h_offset += d.x
		v_offset += d.y

func _touch_distance() -> float:
	var pts := _touches.values()
	if pts.size() < 2:
		return 0.0
	return (pts[0] as Vector2).distance_to(pts[1] as Vector2)
