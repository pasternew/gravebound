extends "res://ui/panel.gd"

# Shared by the field HUD and the five town shortcuts, in 640 × 360 canvas pixels.
const BRASS := Color("ad7852")
const SLATE := Color("292335")
const SHADOW := Color("090912")

func cut_plate(rect: Rect2, cut: int, color: Color) -> void:
	var a := rect.position
	var b := rect.end
	draw_colored_polygon([
		Vector2(a.x+cut,a.y),Vector2(b.x-cut,a.y),Vector2(b.x,a.y+cut),Vector2(b.x,b.y-cut),
		Vector2(b.x-cut,b.y),Vector2(a.x+cut,b.y),Vector2(a.x,b.y-cut),Vector2(a.x,a.y+cut)
	],color)

func bezel(rect: Rect2, rim: Color, inset := BASE) -> void:
	cut_plate(rect,5,SHADOW)
	cut_plate(rect.grow(-1),4,rim.darkened(0.26))
	cut_plate(rect.grow(-2),4,inset)
	draw_rect(Rect2(rect.position+Vector2(5,1),Vector2(rect.size.x-10,1)),rim)
	for side in [rect.position.x+4,rect.end.x-8]:
		draw_rect(Rect2(side,rect.position.y+2,4,1),rim.lightened(0.26))

func keycap(key: String, x: int, y: int, tint := CREAM) -> void:
	if key.is_empty():
		return
	if key=="Пробел":
		key = "Spc"
	var width := clampi(ceili(ThemeDB.fallback_font.get_string_size(key,0,-1,9).x)+4,11,29)
	cut_plate(Rect2(x,y,width,12),2,SHADOW)
	label(key,x,y+9,9,tint,width,HORIZONTAL_ALIGNMENT_CENTER)

func cooldown_ring(p: Vector2, fraction: float, color: Color) -> void:
	const START := -PI*0.5
	# Leave the crest and its key readable even for a very long cooldown.
	draw_arc(p,13,0,TAU,48,SHADOW,2)
	if fraction>0:
		var end := START+TAU*clampf(fraction,0,1)
		draw_arc(p,13,START,end,48,color,2)
		draw_rect(Rect2((p+Vector2.from_angle(end)*13).round()-Vector2.ONE,Vector2(2,2)),CREAM)
