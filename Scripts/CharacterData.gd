extends Resource
class_name CharacterData

enum SkillType { SINGLE_HEAVY, COLUMN_STRIKE, BACKSTAB, AREA_HEAL }

@export_group("Visuals")
@export var name: String = "New Unit"
@export var texture: Texture2D

@export_group("Base Stats")
@export var hp: int = 100
@export var attack: int = 20
@export var defense: int = 5
@export var speed: int = 10
@export var combat_value: int = 1 # For enemies
@export var max_mana: int = 100
@export var skill_type: SkillType
@export var skill_power: int = 50 # Base damage/heal for the skill

@export_group("Evolution")
@export var hero_level: int = 1 # 1, 2, or 3
@export var evolution_options: Array[CharacterData] = []
