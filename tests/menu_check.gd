extends Node

# Boots with the DEFAULT main scene (whatever the project points at), so this
# check verifies the app's real entry point. tests/run_menu_check.sh attaches
# it as an extra autoload in a throwaway copy of the project.

var results: Array[String] = []
var failures: Array[String] = []

class CaptureLogger extends Logger:
	var warnings: Array[String] = []
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, editor_notify: bool, error_type: int, script_backtraces: Array) -> void:
		if error_type == Logger.ERROR_TYPE_WARNING:
			warnings.append(code)

var capture := CaptureLogger.new()

func say(s: String) -> void:
	print("MENUCHECK| ", s)

func verdict(scenario: String, ok: bool, detail: String) -> void:
	results.append("%-58s %s  %s" % [scenario, ("PASS" if ok else "FAIL"), detail])
	if not ok:
		failures.append(scenario)

func pf(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func touch_tap(pos: Vector2, scale: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.index = 0
		ev.pressed = pressed
		ev.position = pos * scale
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await pf(2)

func _ready() -> void:
	# watchdog: a coroutine that dies mid-run must fail the check, not hang it
	get_tree().create_timer(90.0).timeout.connect(func() -> void:
		printerr("FAIL: menu check watchdog fired (coroutine died before finishing)")
		get_tree().quit(1))
	await get_tree().process_frame
	await get_tree().process_frame
	_run()

func _finish() -> void:
	say("================ MENU CHECK SUMMARY ================")
	for l in results:
		say(l)
	if failures.is_empty():
		print("PASS: tests/menu_check.gd (%d/%d scenarios)" % [results.size(), results.size()])
		get_tree().quit(0)
	else:
		for f in failures:
			printerr("FAIL: %s" % f)
		get_tree().quit(1)

func _run() -> void:
	OS.add_logger(capture)
	await pf(2)
	var scale := Vector2(get_window().size) / get_viewport().get_visible_rect().size

	# SC01: the project must boot into the menu.
	var scene := get_tree().current_scene
	var scene_name := "<none>"
	if scene != null:
		scene_name = str(scene.name)
	verdict("SC01 boots to the menu scene", scene != null and scene_name == "Menu", "current=%s" % scene_name)
	if scene == null:
		_finish()
		return

	var title: Label = scene.get_node_or_null("VBox/Title")
	var play: Button = scene.get_node_or_null("VBox/PlayButton")
	var privacy: Button = scene.get_node_or_null("VBox/PrivacyButton")
	verdict("SC02 title 'The Bus Loop' and both buttons exist",
		title != null and play != null and privacy != null
			and title.text == "The Bus Loop"
			and play.text == "Play" and privacy.text == "Privacy Policy",
		"title=%s play=%s privacy=%s" % [str(title), str(play), str(privacy)])
	if play == null or privacy == null:
		# nothing left to tap - exit with the failures recorded so far
		_finish()
		return

	var ui := get_node("/root/Ui") as Control

	# SC04: with no URL set, the privacy button is visibly inert.
	verdict("SC04 privacy button disabled while url is blank", privacy.disabled,
		"disabled=%s" % str(privacy.disabled))

	# SC04b: the guard itself - calling the handler with a blank url must warn
	# (captured by the logger) and must not leave the menu.
	scene._on_privacy_pressed()
	await pf(2)
	verdict("SC04b blank url handler warns and stays on menu",
		capture.warnings.size() > 0 and get_tree().current_scene == scene,
		"warnings=%s current=%s" % [str(capture.warnings), str(get_tree().current_scene.name)])

	# SC05: the in-game HUD must not paint over the menu.
	verdict("SC05 in-game HUD (Ui autoload) hidden on menu", not ui.visible,
		"visible=%s" % str(ui.visible))

	# SC06: tapping empty menu space must not crash or wake the HUD.
	var empty := Vector2(scale.x * 0.1, get_viewport().get_visible_rect().size.y * 0.9)
	await touch_tap(empty, Vector2.ONE)
	await pf(3)
	verdict("SC06 tap on empty menu space: no crash, HUD stays hidden",
		not ui.visible and get_tree().current_scene == scene,
		"visible=%s current=%s" % [str(ui.visible), str(get_tree().current_scene.name)])

	# SC03: touch tap on Play enters the game and brings the HUD back.
	await touch_tap(play.get_global_rect().get_center(), scale)
	await pf(6)
	var next := get_tree().current_scene
	verdict("SC03 Play tap switches to game, HUD visible again",
		next != null and next.name == "Main" and ui.visible,
		"current=%s ui.visible=%s" % [next.name if next != null else "<null>", str(ui.visible)])

	_finish()
