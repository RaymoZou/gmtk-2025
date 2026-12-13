extends SceneTree

# The brief's version instantiates ui.tscn, but loading the scene compiles
# ui.gd, whose GameManager/SignalBus autoload references don't exist under
# `--script`. Anchors are declarative scene-file properties, so this check
# asserts them in the file text instead.
func _initialize() -> void:
	var failures: Array[String] = []
	var text := FileAccess.get_file_as_string("res://scenes/ui.tscn")

	var ui_block := _node_block(text, "UI")
	if ui_block == "":
		failures.append("UI root node block not found in scenes/ui.tscn")
	else:
		if not _has_line(ui_block, "anchor_right = 1.0") or not _has_line(ui_block, "anchor_bottom = 1.0"):
			failures.append("UI root must be full-rect (anchor_right/anchor_bottom == 1.0)")
		if ui_block.contains("offset_right = 330") or ui_block.contains("offset_bottom = 257"):
			failures.append("UI root must drop its fixed offsets (offset_right 330 / offset_bottom 257)")

	var vbox_block := _node_block(text, "VBoxContainer")
	if vbox_block == "":
		failures.append("VBoxContainer node block not found in scenes/ui.tscn")
	else:
		if not _has_line(vbox_block, "anchor_bottom = 1.0") or not _has_line(vbox_block, "offset_bottom = -25.0"):
			failures.append("VBoxContainer must anchor to screen bottom (anchor_bottom 1.0, offset_bottom -25)")

	if failures.is_empty():
		print("PASS: tests/check_ui_layout.gd")
		quit(0)
	else:
		for f in failures:
			printerr("FAIL: %s" % f)
		quit(1)

func _node_block(text: String, node_name: String) -> String:
	var header := '[node name="%s"' % node_name
	var start := text.find(header)
	if start < 0:
		return ""
	var end := text.find("\n[", start + header.length())
	if end < 0:
		end = text.length()
	return text.substr(start, end - start)

func _has_line(block: String, line: String) -> bool:
	for l in block.split("\n"):
		if l.strip_edges() == line:
			return true
	return false
