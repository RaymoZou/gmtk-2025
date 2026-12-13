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
