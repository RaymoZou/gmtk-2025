extends RefCounted

# Button label formatting shared by the upgrade buttons — costs inline, because
# tooltips don't exist on touch. Pure statics only, so it can be unit-tested
# headlessly: godot --headless --path . --script res://tests/test_ui_text.gd
static func upgrade_button_text(label: String, current, cost: int) -> String:
	return "%s: %s (cost $%d)" % [label, str(current), cost]
