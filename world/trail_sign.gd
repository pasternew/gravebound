extends Node2D

const Art = preload("res://world/threshold.gd")
var reduced := false
var key := "E"
var nearby := false
var clock := 0.0

func _process(dt: float) -> void:
	clock += dt
	queue_redraw()

func _draw() -> void:
	var ink := Color("140f22")
	draw_rect(Rect2(-13,-3,25,6),Color("0c0a18ad"))
	draw_rect(Rect2(-4,-41,9,44),ink)
	draw_rect(Rect2(-2,-40,5,40),Color("905039"))
	draw_rect(Rect2(-2,-40,2,38),Color("db9451"))
	for i in 8:
		var w := mini(i,7-i)
		draw_rect(Rect2(-20,-34+2*i,35+2*w,2),ink)
		if w:
			draw_rect(Rect2(-18,-34+2*i,30+2*w,2),Color("ad6b3f") if i==1 else Color("663827"))
	for i in 3:
		draw_rect(Rect2(-11-2*i,-32+3*i,4+4*i,3),Color("6befac"))
	for i in 5:
		draw_rect(Rect2(7+mini(i,4-i)*2,-32+i*2,4,2),Color("ffdb82"))
	if not reduced:
		Art.air(self,Vector2(19+cos(clock*2)*8,-34+sin(clock*3)*5),Art.Air.MOTH,int(clock*48),0.93)
	var at := Vector2(-46 if nearby else -36,-46)
	var title := key+"   Забытый лес" if nearby else "Забытый лес"
	draw_string_outline(ThemeDB.fallback_font,at,title,0,-1,12,4,ink)
	draw_string(ThemeDB.fallback_font,at,title,0,-1,12,Color("96f6c6"))
