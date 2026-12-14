extends Control

# Set this in the inspector once privacy-policy.html is hosted publicly
# (e.g. GitHub Pages). The same URL goes into Play Console's privacy policy
# field. Empty = the button warns and does nothing.
@export var privacy_policy_url := ""

func _ready() -> void:
	%PlayButton.pressed.connect(_on_play_pressed)
	%PrivacyButton.pressed.connect(_on_privacy_pressed)

func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_privacy_pressed() -> void:
	if privacy_policy_url.is_empty():
		push_warning("menu: privacy_policy_url not set (inspector) - host privacy-policy.html and paste the URL")
		return
	OS.shell_open(privacy_policy_url)
