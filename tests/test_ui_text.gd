extends SceneTree

const UiText = preload("res://scripts/ui_text.gd")

func _initialize() -> void:
	var failures: Array[String] = []
	if UiText.upgrade_button_text("speed", 20, 50) != "speed: 20 (cost $50)":
		failures.append("upgrade_button_text speed: got %s" % UiText.upgrade_button_text("speed", 20, 50))
	if UiText.upgrade_button_text("capacity", 6, 150) != "capacity: 6 (cost $150)":
		failures.append("upgrade_button_text capacity: got %s" % UiText.upgrade_button_text("capacity", 6, 150))
	if UiText.upgrade_button_text("loading time", 2.5, 100) != "loading time: 2.5 (cost $100)":
		failures.append("upgrade_button_text loading time: got %s" % UiText.upgrade_button_text("loading time", 2.5, 100))
	if failures.is_empty():
		print("PASS: tests/test_ui_text.gd")
		quit(0)
	else:
		for f in failures:
			printerr("FAIL: %s" % f)
		quit(1)
