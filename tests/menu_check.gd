extends Node

# Boots with the DEFAULT main scene (whatever the project points at), so this
# check verifies the app's real entry point. tests/run_menu_check.sh attaches
# it as an extra autoload in a throwaway copy of the project.

var results: Array[String] = []
var failures: Array[String] = []

func say(s: String) -> void:
	print("MENUCHECK| ", s)

func verdict(scenario: String, ok: bool, detail: String) -> void:
	results.append("%-58s %s  %s" % [scenario, ("PASS" if ok else "FAIL"), detail])
	if not ok:
		failures.append(scenario)

func pf(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func mouse_tap(pos: Vector2, scale: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = pos * scale
		ev.global_position = pos * scale
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await pf(2)

func _ready() -> void:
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
	await pf(2)
	var scale := Vector2(get_window().size) / get_viewport().get_visible_rect().size

	# SC01: the project must boot into the menu.
	var scene_name := get_tree().current_scene.name
	verdict("SC01 boots to the menu scene", scene_name == "Menu", "current=%s" % scene_name)

	var menu := get_tree().current_scene
	var play: Button = menu.get_node_or_null("VBox/PlayButton")
	var privacy: Button = menu.get_node_or_null("VBox/PrivacyButton")
	verdict("SC02 Play and Privacy Policy buttons exist",
		play != null and privacy != null and play.text == "Play" and privacy.text == "Privacy Policy",
		"play=%s privacy=%s" % [str(play), str(privacy)])
	if play == null or privacy == null:
		# nothing left to tap - exit with the failures recorded so far
		_finish()
		return

	# SC04 comes before SC03 so the scene-switch ends the run.
	await mouse_tap(privacy.get_global_rect().get_center(), scale)
	await pf(3)
	verdict("SC04 privacy tap with empty url: no crash, still on menu",
		get_tree().current_scene == menu and is_instance_valid(menu),
		"current=%s" % get_tree().current_scene.name)

	await mouse_tap(play.get_global_rect().get_center(), scale)
	await pf(6)
	verdict("SC03 Play tap switches to the game scene",
		get_tree().current_scene != null and get_tree().current_scene.name == "Main",
		"current=%s" % (get_tree().current_scene.name if get_tree().current_scene else "<null>"))

	_finish()
