extends Resource

enum Style { BLADE, BOW, STAFF }
@export var id: StringName
@export var title: String
@export var style: Style
@export_range(0,29) var kind := 0
@export var vamp := 0.0
@export var status: StringName
@export var duration := 0.0
@export var cue: StringName = &"sword"
@export var damage := 20.0
@export var windup := 0.12
@export var active := 0.1
@export var recovery := 0.2
@export var reach := 52.0
@export var speed := 0.0
@export var critical := 0.16
@export var multiplier := 1.8
@export var penetration := 0.0
@export var targets := 3
@export var push := 100.0
@export var mana := 0.0
@export var special_cost := 24.0
@export var cooldown := 1.5
@export var element: StringName = &"physical"
@export var passive: StringName
@export var rarity := 0
@export_range(0,20) var rank := 0
@export var evolution := -1
