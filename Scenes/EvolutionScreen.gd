extends Control

@onready var card_left = $VBoxContainer/ChoiceContainer/HeroCard1
@onready var card_right = $VBoxContainer/ChoiceContainer/HeroCard2

func _ready():
	setup_evolution_choices()

func setup_evolution_choices():
	# 1. Find all heroes who CAN evolve
	var candidates = []
	var heroes_lowest_level: int = 9
	for slot in PlayerTeam.team_setup.keys():
		var data = PlayerTeam.team_setup[slot]
		# Only include if they have options and aren't at the end of the line
		if data.hero_level < heroes_lowest_level:
			heroes_lowest_level = data.hero_level
	
	for slot in PlayerTeam.team_setup.keys():
		var data = PlayerTeam.team_setup[slot]
		if data.hero_level == heroes_lowest_level and data.evolution_options.size() > 0:
			candidates.append({"slot": slot, "data": data})
	
	# 2. Shuffle to make it random
	candidates.shuffle()

	# 3. Handle 0, 1, or 2+ candidates
	if candidates.size() == 0:
		card_left.hide()
		card_right.hide()
		$VBoxContainer/Label.text = "ALL HEROES AT MAX LEVEL"
	elif candidates.size() == 1:
		display_hero(card_left, candidates[0])
		card_right.hide()
	else:
		display_hero(card_left, candidates[0])
		display_hero(card_right, candidates[1])
		
func display_hero(card_node, hero_info):
	var data = hero_info["data"]
	var slot = hero_info["slot"]
	
	# Set current info
	card_node.get_node("CurrentIcon").texture = data.texture
	card_node.get_node("CurrentName").text = data.name
	
	# Clear any old buttons from previous runs
	var button_container = card_node.get_node("EvoButtons")
	for child in button_container.get_children():
		child.queue_free()
	
	# Create a button for every evolution path this hero has
	for evo_data in data.evolution_options:
		var btn = Button.new()
		btn.text = "Evolve to " + evo_data.name
		# .bind() passes the slot and the new data to the function when clicked
		btn.pressed.connect(_on_evolution_chosen.bind(slot, evo_data))
		button_container.add_child(btn)

func _on_evolution_chosen(slot_name: String, new_hero_data: CharacterData):
	# Update the Autoload
	PlayerTeam.team_setup[slot_name] = new_hero_data
	
	# Optional: Play a sound or show a "Level Up!" flash
	print("Hero in slot ", slot_name, " evolved to ", new_hero_data.name)
	
	# Go back to the selection screen for the next battle
	get_tree().change_scene_to_file("res://Scenes/SelectionScreen.tscn")

func _on_skip_button_pressed():
	# Just go back, no changes made
	get_tree().change_scene_to_file("res://Scenes/SelectionScreen.tscn")
