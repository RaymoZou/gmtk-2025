extends Node

# Headless interaction check. tests/run_input_check.sh boots this as an EXTRA
# AUTOLOAD in a throwaway copy of the project, so it runs with the real game,
# real autoloads and the real Input -> Window -> Viewport pipeline (GUI,
# physics picking, _unhandled_input), and injects synthetic mouse/touch
# events. It pins the behaviors the touch-controls plan cares about; a plain
# `--script` test cannot do this because autoloads don't exist there.

var cam: Camera3D
var ui: Control
var gm: Node
var bus: Area3D
var station: Station
var sel_log: Array = []
var vr: Rect2
var scale := Vector2.ONE
var results: Array[String] = []
var failures: Array[String] = []


func say(s: String) -> void:
	print("INPUTCHECK| ", s)


func verdict(scenario: String, ok: bool, detail: String) -> void:
	results.append("%-62s %s  %s" % [scenario, ("PASS" if ok else "FAIL"), detail])
	if not ok:
		failures.append(scenario)


func pf(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


# canvas -> window coordinates (what Input.parse_input_event expects)
func w(p: Vector2) -> Vector2:
	return p * scale


func touch(idx: int, pressed: bool, pos: Vector2) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.pressed = pressed
	ev.position = w(pos)
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func drag(idx: int, pos: Vector2, rel: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = idx
	ev.position = w(pos)
	ev.relative = rel * scale
	ev.screen_relative = rel * scale
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func mouse_btn(pressed: bool, pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = w(pos)
	ev.global_position = w(pos)
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func touch_tap(canvas_pos: Vector2, hold := 2) -> void:
	touch(0, true, canvas_pos)
	await pf(hold)
	touch(0, false, canvas_pos)
	await pf(3)


func mouse_click(canvas_pos: Vector2, hold := 2) -> void:
	mouse_btn(true, canvas_pos)
	await pf(hold)
	mouse_btn(false, canvas_pos)
	await pf(3)


func sel_is(n: Node) -> bool:
	return ui.curr_selected == n and sel_log.size() > 0 and sel_log[sel_log.size() - 1] == n


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	SignalBus.selected.connect(func(o): sel_log.append(o))
	_run()


func _finish() -> void:
	say("================ INPUT CHECK SUMMARY ================")
	for l in results:
		say(l)
	if failures.is_empty():
		print("PASS: tests/input_check.gd (%d/%d scenarios)" % [results.size(), results.size()])
		get_tree().quit(0)
	else:
		for f in failures:
			printerr("FAIL: %s" % f)
		get_tree().quit(1)


func _run() -> void:
	ui = get_node("/root/Ui")
	gm = get_node("/root/GameManager")
	cam = get_viewport().get_camera_3d()
	var stations := get_tree().root.find_children("*", "Area3D", true, false).filter(func(n): return n is Station)
	var buses := get_tree().root.find_children("*", "Area3D", true, false).filter(func(n): return n is Bus)
	station = stations[0]
	bus = buses[0]

	# Phone-like window (20:9) so the expand stretch is exercised too.
	get_window().size = Vector2i(2400, 1080)
	await pf(3)
	vr = get_viewport().get_visible_rect()
	scale = Vector2(get_window().size) / vr.size
	say("window=%s canvas=%s scale=%s" % [str(get_window().size), str(vr.size), str(scale)])

	var st_pos: Vector2 = cam.unproject_position(station.global_position)
	var ground := Vector2(vr.size.x * 0.8, vr.size.y * 0.5)
	var hud_pos := Vector2(150, vr.size.y * 0.7)
	var a := Vector2(vr.size.x * 0.45, vr.size.y * 0.5)
	var b := a + Vector2(200, 0)

	# --- selection (mouse path unchanged) ---
	sel_log.clear()
	await mouse_click(st_pos)
	verdict("SC01 mouse click on station selects it", sel_is(station), "selected=%s" % str(ui.curr_selected))
	sel_log.clear()
	await mouse_click(ground)
	verdict("SC02 mouse click on ground deselects", ui.curr_selected == null and sel_log == [null], "emits=%s" % str(sel_log))

	# --- selection (touch path, emulated mouse) ---
	sel_log.clear()
	await touch_tap(st_pos)
	verdict("SC03 touch tap on station selects it", sel_is(station), "selected=%s" % str(ui.curr_selected))
	sel_log.clear()
	await touch_tap(ground)
	verdict("SC04 touch tap on ground deselects", ui.curr_selected == null and sel_log == [null], "emits=%s" % str(sel_log))

	# --- drags never select ---
	sel_log.clear()
	await touch_tap(st_pos)
	sel_log.clear()
	touch(0, true, st_pos)
	await pf(2)
	for i in 10:
		drag(0, st_pos + Vector2(15 * (i + 1), 0), Vector2(15, 0))
	await pf(2)
	touch(0, false, st_pos + Vector2(150, 0))
	await pf(3)
	verdict("SC05 press station, drag off, release off: no select", not sel_is(station), "emits=%s" % str(sel_log))
	sel_log.clear()
	touch(0, true, st_pos + Vector2(150, 0))
	await pf(2)
	for i in 10:
		drag(0, st_pos + Vector2(150 - 15 * (i + 1), 0), Vector2(-15, 0))
	await pf(2)
	touch(0, false, st_pos)
	await pf(3)
	verdict("SC06 press ground, drag onto station, release: no select", not sel_is(station), "emits=%s" % str(sel_log))

	# --- one-finger pan: content follows the finger ---
	var units_per_px: float = cam.size / vr.size.y
	var h0 := cam.h_offset
	var v0 := cam.v_offset
	touch(0, true, ground)
	await pf(2)
	for i in 10:
		drag(0, ground + Vector2(10 * (i + 1), 0), Vector2(10, 0))
	await pf(2)
	touch(0, false, ground + Vector2(100, 0))
	await pf(3)
	verdict("SC07 drag +100px right pans content with finger",
		absf(cam.h_offset - h0 + 100.0 * units_per_px) < 0.01 and absf(cam.v_offset - v0) < 0.001,
		"dh=%.4f expected -%.4f" % [cam.h_offset - h0, 100.0 * units_per_px])
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	await pf(1)

	# --- HUD guard ---
	h0 = cam.h_offset
	v0 = cam.v_offset
	touch(0, true, hud_pos)
	await pf(2)
	for i in 10:
		drag(0, hud_pos + Vector2(10 * (i + 1), 0), Vector2(10, 0))
	await pf(2)
	touch(0, false, hud_pos + Vector2(100, 0))
	await pf(3)
	verdict("SC08 drag starting on HUD panel: no pan",
		absf(cam.h_offset - h0) < 0.001 and absf(cam.v_offset - v0) < 0.001,
		"dh=%.4f dv=%.4f" % [cam.h_offset - h0, cam.v_offset - v0])
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	await pf(1)

	# --- pinch zoom ---
	var s0 := cam.size
	h0 = cam.h_offset
	v0 = cam.v_offset
	touch(0, true, a)
	await pf(2)
	touch(1, true, b)
	await pf(2)
	for i in 10:
		drag(1, b + Vector2(10 * (i + 1), 0), Vector2(10, 0))
	await pf(2)
	touch(1, false, b + Vector2(100, 0))
	await pf(2)
	touch(0, false, a)
	await pf(2)
	verdict("SC09 pinch spread 200->300px: size 80 -> 53.33, no pan",
		absf(cam.size - 80.0 * 200.0 / 300.0) < 0.01 and absf(cam.h_offset - h0) < 0.001 and absf(cam.v_offset - v0) < 0.001,
		"size=%s" % str(cam.size))
	cam.size = 80.0
	await pf(1)

	s0 = cam.size
	touch(0, true, a)
	await pf(2)
	touch(1, true, b + Vector2(100, 0))
	await pf(2)
	for i in 10:
		drag(1, b + Vector2(100 - 10 * (i + 1), 0), Vector2(-10, 0))
	await pf(2)
	touch(1, false, b)
	await pf(1)
	touch(0, false, a)
	await pf(2)
	verdict("SC10 pinch close 300->200px: size 80 -> 120", absf(cam.size - 120.0) < 0.01, "size=%s" % str(cam.size))
	cam.size = 80.0
	await pf(1)

	# --- degenerate pinch: two fingers on the same point ---
	s0 = cam.size
	touch(0, true, a)
	await pf(2)
	touch(1, true, a)
	await pf(2)
	drag(1, a + Vector2(30, 0), Vector2(30, 0))
	await pf(2)
	drag(1, a + Vector2(32, 0), Vector2(2, 0))
	await pf(2)
	touch(1, false, a + Vector2(32, 0))
	await pf(1)
	touch(0, false, a)
	await pf(2)
	verdict("SC11 degenerate same-point landing: no snap to extremes",
		cam.size >= 10.0 and cam.size <= 200.0 and absf(cam.size - s0) < 0.01 * s0 * 30.0,
		"size %s -> %s" % [str(s0), str(cam.size)])
	cam.size = 80.0
	await pf(1)

	# --- three fingers: lifting one must re-anchor, not snap ---
	s0 = cam.size
	touch(0, true, a)
	await pf(2)
	touch(1, true, b)
	await pf(2)
	touch(2, true, b + Vector2(60, 0))
	await pf(2)
	touch(0, false, a)
	await pf(2)
	drag(1, b + Vector2(1, 0), Vector2(1, 0))
	await pf(2)
	touch(1, false, b + Vector2(1, 0))
	await pf(1)
	touch(2, false, b + Vector2(60, 0))
	await pf(2)
	verdict("SC12 3 fingers, lift first, 1px drag: no zoom jump",
		absf(cam.size - s0) < 5.0, "size %s -> %s" % [str(s0), str(cam.size)])
	cam.size = 80.0
	await pf(1)

	# --- tap a moving bus quickly (release must still land on it) ---
	sel_log.clear()
	var bp: Vector2 = cam.unproject_position(bus.global_position)
	touch(0, true, bp)
	await pf(6)
	touch(0, false, bp)
	await pf(3)
	verdict("SC14 tap on moving bus (100ms hold): selected", sel_is(bus), "selected=%s" % str(ui.curr_selected))
	sel_log.clear()
	await touch_tap(ground)

	# --- accepted behaviors, pinned so they change only deliberately ---
	sel_log.clear()
	await touch_tap(st_pos)
	sel_log.clear()
	touch(0, true, ground)
	await pf(2)
	for i in 10:
		drag(0, ground + Vector2(10 * (i + 1), 0), Vector2(10, 0))
	await pf(2)
	touch(0, false, ground + Vector2(100, 0))
	await pf(3)
	verdict("SC15 ground drag clears selection at finger lift (accepted)",
		ui.curr_selected == null, "emits=%s" % str(sel_log))
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	await pf(1)

	sel_log.clear()
	await touch_tap(st_pos)
	sel_log.clear()
	touch(0, true, a)
	await pf(2)
	touch(1, true, b)
	await pf(2)
	drag(1, b + Vector2(20, 0), Vector2(20, 0))
	await pf(2)
	touch(1, false, b + Vector2(20, 0))
	await pf(2)
	touch(0, false, a)
	await pf(3)
	verdict("SC16 pinch clears selection at finger lift (accepted)", ui.curr_selected == null, "emits=%s" % str(sel_log))
	cam.size = 80.0
	await pf(1)

	# --- HUD buttons work by touch and show costs ---
	sel_log.clear()
	await touch_tap(st_pos)
	await pf(2)
	var sd: VBoxContainer = ui.get_node("VBoxContainer/PanelContainer/SelectableDisplay")
	var btn: Button = null
	for c in sd.get_children():
		if c is Button:
			btn = c
			break
	verdict("SC13 upgrade button rendered (needs a selected station)", btn != null, "children=%s" % str(sd.get_children().map(func(c): c.get_class())))
	if btn == null:
		_finish()
		return
	var m0: int = gm.money
	var c0: int = station.capacity
	verdict("SC13 upgrade button shows cost inline", btn.text.contains("(cost $"), "text='%s'" % btn.text)
	await touch_tap(btn.get_global_rect().get_center())
	await pf(2)
	verdict("SC13 touch tap on upgrade button fires pressed",
		gm.money == m0 - Station.CAPACITY_COST and station.capacity == c0 + 1,
		"money %d->%d capacity %d->%d" % [m0, gm.money, c0, station.capacity])

	_finish()
