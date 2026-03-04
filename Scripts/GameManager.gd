extends Node

var current_level: int = 1
var retries_left: int = 5

func player_died():
	retries_left -= 1
	if retries_left <= 0:
		print("Game Over")
	else:
		# Restart current level
		get_tree().reload_current_scene()

func level_complete():
	current_level += 1
	if current_level > 20:
		print("You Win!")
