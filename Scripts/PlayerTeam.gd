extends Node

var knight_res = load("res://Resources/Heroes/Lv1/Knight.tres")
var archer_res = load("res://Resources/Heroes/Lv1/Archer.tres")
var mage_res = load("res://Resources/Heroes/Lv1/Mage.tres")
var monk_res = load("res://Resources/Heroes/Lv1/Monk.tres")
var priest_res = load("res://Resources/Heroes/Lv1/Priest.tres")

var team_setup: Dictionary = {}

func initialize_starter_team():
	team_setup.clear()
	# Load your 5 Lv1 .tres files
	var starters = [knight_res,archer_res, mage_res, monk_res, priest_res]
	
	# Place them on the bench slots 1-5
	for i in range(starters.size()):
		var slot_name = "Bench_" + str(i + 1)
		print('slot_name', slot_name)
		team_setup[slot_name] = starters[i]

# Helper to remove a hero from the "hand" when placed
#func mark_hero_as_placed(hero_data: CharacterData):
	#available_heroes.erase(hero_data)
#
## Helper to put a hero back in "hand" if the player clicks them on the grid
#func mark_hero_as_available(hero_data: CharacterData):
	#if not available_heroes.has(hero_data):
		#available_heroes.append(hero_data)
