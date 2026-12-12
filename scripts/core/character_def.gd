class_name CharacterDef
extends Resource
## Resource-based character definition (Section 3). Data lives in
## scripts/characters/character_database.gd and is materialised as
## CharacterDef resources so gameplay code never hard-codes a fighter.

@export var char_id: StringName = &"rama"
@export var display_name: String = "Rama"
@export var faction: String = "Dharma" ## Dharma | Adharma | Independent
@export var archetype: String = "archer" ## archer|swordsman|gada|grappler|illusion|heavy|agile|spear
@export var weapon: String = "Divine Bow"
@export var max_health: float = 1000.0
@export var max_stamina: float = 100.0
@export var move_speed: float = 6.0
@export var attack_damage: float = 10.0
@export var defence: float = 0.1 ## fraction reduced (0..0.6)
@export var attack_range: float = 2.6
@export var height_scale: float = 1.0
@export var bulk: float = 1.0
@export var knockback_resist: float = 0.0 ## 0..0.85
@export var primary_color: Color = Color(0.95, 0.55, 0.12)
@export var secondary_color: Color = Color(0.85, 0.65, 0.2)
@export var cloth_color: Color = Color(0.85, 0.35, 0.08)
@export var skin_tone: Color = Color(0.72, 0.5, 0.34)
@export var crown_style: int = 1 ## 0 none,1 royal mukut,2 warrior band,3 ten-headed,4 ascetic
@export var has_tail: bool = false
@export var special_1: String = "Special"
@export var special_2: String = "Secondary"
@export var special_3: String = "Third special (combo chain)"
@export var ultimate_name: String = "Ultimate"
@export var ai_style: String = "balanced"
@export var biography: String = ""
@export var combos: Array = [] ## Array of Dictionaries: {name, inputs, damage}
