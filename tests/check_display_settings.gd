extends SceneTree

func _initialize() -> void:
	var failures: Array[String] = []
	if ProjectSettings.get_setting("display/window/stretch/mode") != "canvas_items":
		failures.append("stretch mode should be canvas_items, got %s" % ProjectSettings.get_setting("display/window/stretch/mode"))
	if ProjectSettings.get_setting("display/window/stretch/aspect") != "expand":
		failures.append("stretch aspect should be expand, got %s" % ProjectSettings.get_setting("display/window/stretch/aspect"))
	if failures.is_empty():
		print("PASS: tests/check_display_settings.gd")
		quit(0)
	else:
		for f in failures:
			printerr("FAIL: %s" % f)
		quit(1)
