extends Node

@export_group("Setup")
@export var player_slots: Node2D  # Assign 'PlayerGrid' in Inspector
@export var enemy_slots: Node2D   # Assign 'EnemyGrid' in Inspector
@export var unit_scene: PackedScene # Drag 'Unit.tscn' here
@export var current_stage: Label # Drag 'Unit.tscn' here

@onready var enemy_generator = $"../EnemyGenerator"


# Game State
var is_battle_active: bool = false

func _ready():
	# Optional: Add a tiny delay to make sure the scene is 100% ready
	await get_tree().create_timer(1).timeout
	current_stage.text = "Stage: "+ str(GameState.current_level)
	#"Heroes: " + str(PlayerTeam.team_setup.size()) + "/5"
	start_new_battle()

func start_new_battle():
	clear_battlefield()
	spawn_player_team()
	spawn_enemy_wave(GameState.current_level)
	is_battle_active = true
	run_battle_loop()

func clear_battlefield():
	for unit in get_tree().get_nodes_in_group("units"):
		unit.queue_free()

func spawn_player_team():
	for slot_name in PlayerTeam.team_setup.keys():
		var data = PlayerTeam.team_setup[slot_name]
		spawn_unit(data, slot_name, false)

func spawn_enemy_wave(level_num: int):
	var budget = 1 + (level_num) 

	# Special Boss Levels
	if level_num % 5 == 0:
		budget += 5 

	var enemies_to_spawn = enemy_generator.get_wave_for_budget(int(budget))
	
	# The Slot Logic (Fills Front Row first)
	var available_slots = ["C1", "C2", "C3", "B1", "B2", "B3", "A1", "A2", "A3"]
	
	for i in range(min(enemies_to_spawn.size(), available_slots.size())):
		spawn_unit(enemies_to_spawn[i], available_slots[i], true)

func spawn_unit(data: CharacterData, slot_name: String, is_enemy: bool):
	var new_unit = unit_scene.instantiate()
	new_unit.data = data
	new_unit.is_enemy = is_enemy
	
	var parent_node = enemy_slots if is_enemy else player_slots
	var slot = parent_node.get_node(slot_name)
	
	slot.add_child(new_unit)
	new_unit.position = Vector2.ZERO # Center on Marker
	
# --- ------------ --- #
# --- BATTLE LOGIC --- #
# --- ------------ --- #
func run_battle_loop():
	while is_battle_active:
		var combatants = get_tree().get_nodes_in_group("units")
		
		# 1. Safety Sort (Only sort units that still exist)
		combatants.sort_custom(func(a, b): 
			return a.data.speed > b.data.speed
		)
		
		for unit in combatants:
			# Check if the unit was killed by someone earlier in this same turn
			if not is_instance_valid(unit) or unit.is_queued_for_deletion():
				continue
			
			# Double check HP just to be safe
			if unit.current_hp <= 0:
				continue

			await execute_unit_turn(unit)
			
			if check_battle_end():
				return

func execute_unit_turn(attacker: Unit):
#	1 Check for Special Power
	if attacker.current_mana >= attacker.data.max_mana:
		await execute_special_power(attacker)
		# Reset mana after the power is finished
		attacker.current_mana = 0
		if attacker.mana_bar:
			attacker.mana_bar.value = 0
		attacker.modulate = Color(1, 1, 1) # Reset the "Full Mana" glow
		return # End turn here so they don't attack twice

#	2 Proceed to Normal Attack
	var target = find_target_to_attack(attacker)
	if target:
		# Visual Lunge
		await animate_bump(attacker, target)
		# Logic Hit
		if is_instance_valid(target) and not target.is_queued_for_deletion():
			target.take_damage(attacker.data.attack)
			attacker.gain_mana(25)
		else:
			print("Target disappeared during the jump!")
		# Wait a moment so the player can see what happened
		await get_tree().create_timer(0.4).timeout

func execute_special_power(attacker: Unit):
	var type = attacker.data.skill_type
	await animate_special_charge(attacker)
	match type:
		attacker.data.SkillType.COLUMN_STRIKE:
			await skill_column_strike(attacker)
		
		attacker.data.SkillType.BACKSTAB:
			await skill_backstab(attacker)
			
		attacker.data.SkillType.AREA_HEAL:
			await skill_area_heal(attacker)
			
		_: # Default: Just a heavy hit
			var target = find_target_to_attack(attacker)
			if target:
				target.take_damage(attacker.data.attack * 2)
	
func find_target_to_attack(attacker: Unit, backstab: bool = false) -> Unit:
	# 1. Get the starting column (1, 2, or 3)
	var my_slot = attacker.get_parent().name # e.g., "E2"
	var my_col = int(my_slot.right(1)) # e.g. get "2" from "E2"
	
	# 2. Define the opponent column based on where the unit is
	# Always target the same column, then from lowest to biggest column
	var col_priority = []
	if my_col == 2:
		col_priority = [2, 1, 3] # Center, then Left, then Right
	elif my_col == 1:
		col_priority = [1, 2, 3] # Left, then Center, then Right
	else: # my_col == 3
		col_priority = [3, 2, 1] # Right, then Center, then Left
	
	# 3. Determine row search (Front to Back)
	var rows_to_check = []
	if attacker.is_enemy:
		if backstab:
			rows_to_check = ["F", "E", "D"]
		else:
			rows_to_check = ["D", "E", "F"]
	else:
		if backstab:
			rows_to_check = ["A", "B", "C"]
		else:
			rows_to_check = ["C", "B", "A"]

	var target_grid = player_slots if attacker.is_enemy else enemy_slots
	
	# 4. Nested Loop: Check each column in priority, and each row in that column
	for col in col_priority:
		for row in rows_to_check:
			var slot_name = row + str(col)
			var slot = target_grid.get_node_or_null(slot_name)
			
			if slot and slot.get_child_count() > 0:
				var potential_target = slot.get_child(0)
				if is_instance_valid(potential_target) and potential_target.current_hp > 0:
					return potential_target
					
	return null # No enemies left on board

func skill_column_strike(attacker: Unit):
	var my_slot = attacker.get_parent().name
	var target_col = my_slot.right(1) # Hits the column directly in front
	
	var target_grid = player_slots if attacker.is_enemy else enemy_slots
	var rows = ["A", "B", "C"] if not attacker.is_enemy else ["D", "E", "F"]
	
	for row in rows:
		var slot = target_grid.get_node_or_null(row + target_col)
		if slot and slot.get_child_count() > 0:
			var target = slot.get_child(0)
			target.take_damage(attacker.data.skill_power)
			# Add a visual effect here later!
	await get_tree().create_timer(0.5).timeout
	
func skill_backstab(attacker: Unit):
	var target = find_target_to_attack(attacker, true)
	if is_instance_valid(target) and not target.is_queued_for_deletion():
		await animate_jump_to(attacker, target)
		target.take_damage(attacker.data.skill_power)
	else:
		print("Target dissapeared")

func animate_jump_to(attacker: Unit, target: Unit):
	var tween = create_tween()
	var original_pos = attacker.global_position
	# We target a spot slightly in front of the victim
	var target_pos = target.global_position + Vector2(0, 30 if attacker.is_enemy else -30)
	
	# 1. The Jump Up and Across
	# We use set_trans(Tween.TRANS_QUAD) and set_ease(Tween.EASE_OUT) for a natural arc
	tween.tween_property(attacker, "global_position", target_pos, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	# 2. Add a height offset to make it look like a jump
	# We do this by tweening the sprite child specifically so the unit's logic stays on the grid
	var sprite = attacker.get_node("Sprite2D")
	var jump_height = create_tween()
	jump_height.tween_property(sprite, "position:y", -100, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	jump_height.tween_property(sprite, "position:y", 0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	
	await tween.finished
	
	# --- Trigger the Hit here if you want (Optional) ---
	
	# 3. Return to Original Position
	await get_tree().create_timer(0.1).timeout
	var return_tween = create_tween()
	return_tween.tween_property(attacker, "global_position", original_pos, 0.1)
	await return_tween.finished
	
func skill_area_heal(caster: Unit):
	# 1. Determine which team to heal (the attacker's own team)
	var allies = []
	for unit in get_tree().get_nodes_in_group("units"):
		if unit.is_enemy == caster.is_enemy:
			allies.append(unit)
	
	# 2. Visual: Make the caster glow green or expand
	var tween = create_tween()
	tween.tween_property(caster, "modulate", Color.GREEN, 0.2)
	tween.tween_property(caster, "modulate", Color.WHITE, 0.3)
	
	# 3. Apply healing to every ally
	for ally in allies:
		if is_instance_valid(ally) and ally.current_hp > 0:
			var heal_amount = caster.data.skill_power
			ally.heal(heal_amount)
			
			# Visual effect on the healed unit
			ally.spawn_heal_number(heal_amount)
	
	await get_tree().create_timer(0.6).timeout

func animate_special_charge(unit: Unit):
	var tween = create_tween()
	# Shake and turn white/bright
	tween.tween_property(unit, "modulate", Color(5, 5, 5), 0.1) 
	tween.tween_property(unit, "position", unit.position + Vector2(0, -20), 0.2)
	tween.tween_property(unit, "modulate", Color(1, 1, 1), 0.2)
	await tween.finished

func animate_bump(attacker: Unit, target: Unit):
	var tween = create_tween()
	var start_pos = attacker.position
	# Move 40 pixels toward the target
	var dir = (target.global_position - attacker.global_position).normalized()
	var impact_pos = start_pos + (dir * 40)
	
	tween.tween_property(attacker, "position", impact_pos, 0.1)
	tween.tween_property(attacker, "position", start_pos, 0.2)
	await tween.finished

# --- WIN/LOSS CONDITIONS ---

func check_battle_end() -> bool:
	var heroes = []
	var enemies = []
	
	for u in get_tree().get_nodes_in_group("units"):
		if u.is_enemy: enemies.append(u)
		else: heroes.append(u)
	
	if enemies.size() == 0:
		win_level()
		return true
	if heroes.size() == 0:
		lose_battle()
		return true
		
	return false

func win_level():
	is_battle_active = false
	GameState.current_level += 1
	print("Level Complete! Next: ", GameState.current_level)
	await get_tree().create_timer(1.5).timeout
	
	if GameState.current_level <= 20:
		get_tree().change_scene_to_file("res://Scenes/EvolutionScreen.tscn")
	else:
		print("GAME CLEAR!")

func lose_battle():
	is_battle_active = false
	GameState.retries -= 1
	print("Defeat! Retries left: ", GameState.retries)
	if GameState.retries > 0:
		# Go to SelectionScreen to make different setup
		await get_tree().create_timer(1.5).timeout
		get_tree().change_scene_to_file("res://Scenes/SelectionScreen.tscn")
	else:
		print("GAME OVER")
		PlayerTeam.current_level = 1 # Reset for next attempt
		PlayerTeam.retries = 3
		get_tree().change_scene_to_file("res://Scenes/SelectionScreen.tscn")
