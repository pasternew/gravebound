extends RefCounted

var source: Node2D
var incarnation := 0
var direction: Vector2
var damage: float
var push: float
var critical := false
var heavy := false
var pierce := 0.0
var element := &"physical"
var weapon_kind := -1
var status: StringName
var duration := 2.0
var vamp := 0.0
var ability := false
var minion := false
var secondary := false
var targets := 1
var splash := 0.0
var sunder := 0.0
var radial := false
var center := Vector2.ZERO
var struck := {}

func _init(actor: Node2D, heading: Vector2, power: float, impulse: float) -> void:
	source = actor
	incarnation = actor.get_meta("incarnation",0)
	direction = heading.normalized()
	damage = power
	push = impulse

func remaining() -> bool:
	return struck.size() < targets
