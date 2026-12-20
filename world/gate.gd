extends Node2D

var haven := true
var clock := 0.0
var nearby := false

func _process(dt: float) -> void:
	clock += dt
	queue_redraw()

func _draw() -> void:
	var color := Color("58fce0") if haven else Color("ffbf64")
	var core := Vector2(0,-29)
	draw_set_transform(core,0,Vector2(0.69,1))
	for i in range(34,0,-1):
		var t := float(i)/34
		draw_circle(Vector2.ZERO,i,Color("141832").lerp(color,0.12+0.4*pow(t,4)))
	for j in 3:
		var a := clock*1.7+j*TAU/3
		draw_arc(Vector2.ZERO,31,a,a+1.6,32,color,2)
		draw_arc(Vector2.ZERO,25,a,a+0.87,18,Color(color,0.4))
	draw_set_transform(Vector2.ZERO)
	for side in [-1,1]:
		var x: int = 26*side
		draw_rect(Rect2(x-4,-46,9,47),Color("181528"))
		draw_rect(Rect2(x-3,-46,6,41),Color("575166"))
		draw_rect(Rect2(x-1,-40,2,30),color)
		for y in [-47,-9,-3]:
			draw_rect(Rect2(x-6,y,13,4),Color("211c31"))
			draw_rect(Rect2(x-5,y,11,2),Color("be8555"))
	for i in 14:
		var p := Vector2(sin(i*11+clock)*14,-fposmod(i*17+clock*17,54)-4)
		draw_rect(Rect2(p.round(),Vector2(1,2)),color)
	var mid := core+Vector2(0,round(sin(clock*2)*2))
	for i in [9,6,3]:
		draw_colored_polygon([mid+Vector2.UP*i,mid+Vector2.RIGHT*i*0.69,mid+Vector2.DOWN*i,mid+Vector2.LEFT*i*0.69],Color("181528") if i==6 else color)
	if nearby:
		var text := "E   ·   Тренировочный двор" if haven else "E   ·   Убежище"
		var font := ThemeDB.fallback_font
		var pt := Vector2(-round(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x/2),-71)
		draw_string_outline(font,pt,text,HORIZONTAL_ALIGNMENT_LEFT,-1,11,4,Color("100e20"))
		draw_string(font,pt,text,HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("ffdda5"))
