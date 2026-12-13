extends SceneTree

const CameraScript = preload("res://scripts/camera.gd")

func _initialize() -> void:
	var failures: Array[String] = []

	# pinch_zoom_factor
	if not is_equal_approx(CameraScript.pinch_zoom_factor(100.0, 200.0), 0.5):
		failures.append("pinch: spreading (100->200) must give factor 0.5 (zoom in)")
	if not is_equal_approx(CameraScript.pinch_zoom_factor(200.0, 100.0), 2.0):
		failures.append("pinch: closing (200->100) must give factor 2.0 (zoom out)")
	if not is_equal_approx(CameraScript.pinch_zoom_factor(50.0, 0.0), 50.0):
		failures.append("pinch: zero current distance must be guarded (treated as 1.0)")

	# pan_delta: finger right 100px, camera size 80, base canvas height 648
	if not is_equal_approx(CameraScript.pan_delta(Vector2(100, 0), 80.0, 648.0).x, -80.0 * 100.0 / 648.0):
		failures.append("pan: finger right must move content right (negative h_offset)")
	if not is_equal_approx(CameraScript.pan_delta(Vector2(100, 0), 80.0, 648.0).y, 0.0):
		failures.append("pan: horizontal drag must not change v_offset")
	if not is_equal_approx(CameraScript.pan_delta(Vector2(0, 100), 80.0, 648.0).y, 80.0 * 100.0 / 648.0):
		failures.append("pan: finger down must move content down (positive v_offset)")
	var at_80 := CameraScript.pan_delta(Vector2(50, 0), 80.0, 648.0).x
	var at_160 := CameraScript.pan_delta(Vector2(50, 0), 160.0, 648.0).x
	if not is_equal_approx(at_160, at_80 * 2.0):
		failures.append("pan: drag distance must scale with camera size")

	if failures.is_empty():
		print("PASS: tests/test_camera_math.gd")
		quit(0)
	else:
		for f in failures:
			printerr("FAIL: %s" % f)
		quit(1)
