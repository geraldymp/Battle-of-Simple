extends Node2D
class_name Unit

# This allows us to drag a CharacterData resource here
@export var data: CharacterData 

# Variables to track current state
var current_hp: int
var is_enemy: bool = false
var current_mana: int = 0

# References to the child nodes we just created
@onready var sprite = $Sprite2D
@onready var hp_label = $HPLabel
@onready var mana_bar = $ManaBar # Path to your new bar

func _ready():
	# Add the unit to a group so the BattleManager can find it
	add_to_group("units")
	if data:
		setup_unit()

func setup_unit():
	current_hp = data.hp
	sprite.texture = data.texture
	if mana_bar:
		mana_bar.max_value = data.max_mana
		mana_bar.value = 0
	update_ui()

func update_ui():
	hp_label.text = str(current_hp, " / ", data.hp)
	
func gain_mana(amount: int):
	current_mana = min(current_mana + amount, data.max_mana)
	
	if mana_bar:
		mana_bar.value = current_mana
	
	if current_mana >= data.max_mana:
		modulate = Color(1.5, 1.5, 2.5) # Blue-ish glow

func take_damage(amount: int):
	# Damage math: Attack minus Defense (minimum 1 damage)
	var damage_taken = max(1, amount - data.defense)
	current_hp -= damage_taken
	gain_mana(15)
	spawn_damage_number(damage_taken)
	
	# Update the label immediately
	update_ui()
	
	# Check if dead
	if current_hp <= 0:
		die()
		
func spawn_damage_number(amount: int):
	var label = Label.new()
	label.text = str(amount)
	label.modulate = Color.RED
	add_child(label)
	
	# Animate it floating up and disappearing
	var tween = create_tween()
	tween.tween_property(label, "position", Vector2(0, -50), 0.5)
	tween.parallel().tween_property(label, "modulate:a", 0, 0.5)
	tween.tween_callback(label.queue_free)

func die():
	# You can add a death particle effect here later!
	queue_free()
	
func heal(amount: int):
	current_hp += amount
	# Ensure they don't go over their maximum HP
	if current_hp > data.hp:
		current_hp = data.hp
	
	update_ui()
	# Optional: Flash green briefly
	var t = create_tween()
	t.tween_property(self, "modulate", Color.GREEN, 0.1)
	t.tween_property(self, "modulate", Color.WHITE, 0.1)

func spawn_heal_number(amount: int):
	var label = Label.new()
	label.text = "+" + str(amount)
	label.modulate = Color.GREEN # Green for healing!
	add_child(label)
	
	var tween = create_tween()
	tween.tween_property(label, "position", Vector2(0, -60), 0.7)
	tween.parallel().tween_property(label, "modulate:a", 0, 0.7)
	tween.tween_callback(label.queue_free)
