extends Node
class_name EnemyGenerator

# Organize your resources into arrays
@export var easy_enemies: Array[CharacterData]
@export var medium_enemies: Array[CharacterData]
@export var boss_enemies: Array[CharacterData]

func get_wave_for_budget(budget: int) -> Array[CharacterData]:
	var wave: Array[CharacterData] = []
	var remaining_budget = budget
	
	# Safety check to avoid infinite loops
	var attempts = 0 
	
	while remaining_budget > 0 and attempts < 20:
		attempts += 1
		var candidate: CharacterData
		
		# Pick enemy type based on remaining budget
		if remaining_budget >= 10 and boss_enemies.size() > 0 and randf() > 0.7:
			candidate = boss_enemies.pick_random()
		elif remaining_budget >= 3 and medium_enemies.size() > 0:
			candidate = medium_enemies.pick_random()
		else:
			candidate = easy_enemies.pick_random()
			
		if candidate.combat_value <= remaining_budget:
			wave.append(candidate)
			remaining_budget -= candidate.combat_value
		else:
			# If we can't afford a medium/hard, force easy or quit
			remaining_budget = 0 
			
	return wave
