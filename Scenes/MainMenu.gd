extends Control

func _ready():
	var title = $VBoxContainer/Title
	var buttons = [$VBoxContainer/BtnPlay, $VBoxContainer/BtnSettings, $VBoxContainer/BtnExit]
	$VBoxContainer/BtnPlay.pressed.connect(_on_BtnPlay_pressed)
	$VBoxContainer/BtnSettings.pressed.connect(_on_BtnSettings_pressed)
	$VBoxContainer/BtnExit.pressed.connect(_on_BtnExit_pressed)

	# Fade in title
	title.modulate.a = 0
	var t = create_tween()
	t.tween_property(title, "modulate:a", 1.0, 1.2).set_ease(Tween.EASE_OUT)

	# Fade in buttons only (no position tweening inside VBoxContainer)
	for i in buttons.size():
		var btn = buttons[i]
		btn.modulate.a = 0
		var bt = create_tween()
		bt.tween_interval(0.4 + i * 0.15)
		bt.tween_property(btn, "modulate:a", 1.0, 0.5)

func _on_BtnPlay_pressed():
	# Replace with your game scene path
	get_tree().change_scene_to_file("res://Scenes/SelectionScreen.tscn")

func _on_BtnSettings_pressed():
	get_tree().change_scene_to_file("res://scenes/Settings.tscn")

func _on_BtnExit_pressed():
	get_tree().quit()
