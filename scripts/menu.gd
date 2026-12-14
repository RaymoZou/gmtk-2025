extends Control

# Set this in the inspector once the policy page is hosted publicly
# (e.g. GitHub Pages, from privacy-policy/index.html). The same URL goes into
# Play Console's privacy policy field. Blank = the button stays disabled.
@export var privacy_policy_url := ""

# Ui autoload, by path rather than identifier: keeps this script loadable in
# headless test context, where autoload identifiers don't exist.
@onready var _ui: Control = get_node("/root/Ui")

func _ready() -> void:
	%PlayButton.pressed.connect(_on_play_pressed)
	%PrivacyButton.pressed.connect(_on_privacy_pressed)
	%PrivacyButton.disabled = _privacy_url().is_empty()
	# the menu is the app's first screen: keep the in-game HUD out of it
	_ui.visible = false

func _on_play_pressed() -> void:
	_ui.visible = true
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_privacy_pressed() -> void:
	var url := _privacy_url()
	if url.is_empty():
		push_warning("menu: privacy_policy_url not set (inspector) - host privacy-policy/index.html and paste the URL")
		return
	OS.shell_open(url)

func _privacy_url() -> String:
	return privacy_policy_url.strip_edges()
