extends Node2D

const Regalia = preload("res://run/regalia.gd")
const SHEET := preload("res://art/lords.png")
const Lords = preload("res://run/lords.gd")

func _draw() -> void:
	var unit := get_parent()
	var spider: bool = unit.zone==1 and unit.summoned
	if unit.kind!=unit.Kind.KING and not spider:
		Regalia.paint(self,unit)
		return
	if unit.zone<0:
		return
	# Reuse the actual motion bank and contact frame selected by Enemy.
	var frame: int = unit.sprite.frame%48
	var size := Vector2(48,42) if spider else Vector2(128,112)
	draw_set_transform(Vector2.ZERO,0,Vector2(-1 if unit.sprite.flip_h else 1,1))
	draw_texture_rect_region(SHEET,Rect2(-size.x/2,-size.y*6/7,size.x,size.y),
		Rect2(frame%16*128,(3*unit.zone+frame/16)*112,128,112))
	draw_set_transform(Vector2.ZERO)
	if spider or unit.phase==0 or unit.state==unit.State.FALL:
		return
	# Each phase releases another pair of fragments from the crown.
	var tint: Color = Lords.GLOW[unit.zone]
	for s: int in [-1,1]:
		for i in unit.phase:
			var lift := 0 if unit.field.effects.reduced else roundi(3*sin(unit.elapsed*4+s+i))
			var at := Vector2(s*(32+i*9),-72+lift+i*6)
			draw_rect(Rect2(at-Vector2(2,1),Vector2(5,3)),tint.darkened(0.4))
			draw_rect(Rect2(at-Vector2(1,3),Vector2(3,7)),tint)
			draw_rect(Rect2(at-Vector2(0,1),Vector2(1,3)),Color.WHITE)
