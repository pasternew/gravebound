extends "res://ui/panel.gd"

# Keep the ornamentation on the same integer grid as the 640 × 360 game.
const VELVET := Color("191625")
const BRASS := Color("bc8056")
const OXIDE := Color("47303a")

func bevel(r: Rect2, cut: int, color: Color) -> void:
	var x := r.position.x
	var y := r.position.y
	var w := r.end.x
	var h := r.end.y
	draw_colored_polygon([Vector2(x+cut,y),Vector2(w-cut,y),Vector2(w,y+cut),Vector2(w,h-cut),
		Vector2(w-cut,h),Vector2(x+cut,h),Vector2(x,h-cut),Vector2(x,y+cut)],color)

func frame(rect: Rect2, tint := TRIM, bg := VELVET) -> void:
	var large := rect.size.y>100
	var cut := 9 if large else 5
	bevel(rect,cut,INK)
	bevel(rect.grow(-1),cut-1,tint.darkened(0.25))
	bevel(rect.grow(-2),cut-2,INK)
	bevel(rect.grow(-3),cut-2,bg)
	draw_rect(Rect2(rect.position.x+cut,rect.position.y+1,rect.size.x-2*cut,1),tint)
	draw_rect(Rect2(rect.position.x+cut,rect.position.y+3,rect.size.x-2*cut,1),Color(tint,0.24))
	if large:
		for sx in [-1,1]:
			for sy in [-1,1]:
				var x := rect.position.x+6 if sx==1 else rect.end.x-6
				var y := rect.position.y+6 if sy==1 else rect.end.y-6
				for axis in [Vector2(sx,0),Vector2(0,sy)]:
					var a := Vector2(x,y)-Vector2(sx,sy)*3
					draw_line(a+axis*5,a+axis*21,tint.darkened(0.2))
					draw_line(a+axis*6+Vector2(sx,sy),a+axis*10+Vector2(sx,sy),tint)
				gem(x,y,4,tint)

func button(txt: String, rect: Rect2, hot: bool) -> void:
	var c := rect.get_center().floor()
	var hue := GOLD if hot else BRASS
	frame(rect,hue,Color("662c37") if hot else Color("322033"))
	draw_rect(Rect2(rect.position.x+5,rect.position.y+4,rect.size.x-10,c.y-rect.position.y-4),Color(hue,0.11 if hot else 0.05))
	middle(txt,c.x,c.y+4,12,CREAM if hot else GOLD,rect.size.x-6)
	if hot:
		for sign_x in [-1,1]:
			var x: int = c.x+sign_x*(rect.size.x/2-3)
			gem(x,c.y,5,INK)
			gem(x,c.y,4,hue)

func filigree(x: int, y: int, half_width: int, hue := BRASS) -> void:
	draw_rect(Rect2(x-half_width,y,half_width*2,1),Color(hue,0.48))
	for side in [-1,1]:
		draw_rect(Rect2(x-7+side*16,y,14,1),hue)
		gem(x+side*8,y,2,hue)
	gem(x,y,5,INK)
	gem(x,y,4,hue)

# Distant lancet windows, buttresses, and split pinnacles against layers of mist.
func _spire(x: int, floor_y: int, h: int, sky: Color, stone: Color, side: int) -> void:
	var y := floor_y-h
	draw_rect(Rect2(x-4,y+19,9,h-19),stone)
	draw_rect(Rect2(x-3,y+20,2,h-20),stone.lerp(sky,0.09))
	draw_rect(Rect2(x-5,y+17,11,3),stone)
	draw_rect(Rect2(x-4,y+18,9,1),stone.lerp(sky,0.22))
	draw_rect(Rect2(x,y,1,20),stone)
	draw_rect(Rect2(x-1,y+3,3,1),stone)
	for i in 4:
		draw_rect(Rect2(x-i-1,y+7+i*3,i*2+3,3),stone)
		draw_rect(Rect2(x+side*(i+1),y+7+i*3,1,3),stone.lerp(sky,0.28))
	for s in [-1,1]:
		draw_rect(Rect2(x+s*5,y+14,1,5),stone)
		draw_rect(Rect2(x+s*2,y+22,1,4),sky)
		draw_rect(Rect2(x+s*5,y+30,1,maxi(1,h-30)),stone)
	if h>34:
		draw_rect(Rect2(x-4,y+28,9,1),stone.lerp(sky,0.17))
		draw_rect(Rect2(x,y+31,1,3),sky)

func abbey(rect: Rect2, tint: Color, variant := 0, eclipse := false, full := false) -> void:
	var x := int(rect.position.x)
	var y := int(rect.position.y)
	var w := int(rect.size.x)
	var h := int(rect.size.y)
	var horizon := INK.lerp(tint,0.47)
	for i in 12:
		draw_rect(Rect2(x,y+i*h/12,w,(i+1)*h/12-i*h/12),INK.lerp(horizon,i/11.0))
	for i in 23:
		var p := Vector2(x+5+(i*47+variant*7)%(w-10),y+3+(i*29+i*i)%(h/2))
		draw_rect(Rect2(p,Vector2.ONE),Color(tint,0.32 if i%4 else 0.78))
	var moon := Vector2(x+(w-42 if variant%2 else 42),y+h/3)
	draw_circle(moon,14,Color(tint,0.08))
	draw_circle(moon,11,Color(tint,0.16))
	draw_circle(moon,9,tint.lerp(CREAM,0.44))
	if not full:
		draw_circle(moon+(Vector2.ZERO if eclipse else Vector2(4,-3)),8,INK if eclipse else INK.lerp(tint,0.18))
	for i in 16:
		var cloud := Rect2(x+3+(i*71+variant*11)%(w-33),y+h/3+(i*13)%(h/3),8+i*11%22,1+i%2)
		draw_rect(cloud,Color(horizon,0.38))
	for side in [-1,1]:
		var edge := x if side==1 else x+w
		var seed: int = variant*3+side+1
		var foot := y+h
		var haze := INK.lerp(tint,0.18)
		_spire(edge+side*46,foot,32+seed%7,tint.darkened(0.33),haze,side)
		for i in 14:
			var roof := 6+(11*i+seed)%13
			var wall: int = edge+side*(4+i*6)
			draw_rect(Rect2(wall-3,foot-roof,6,roof),haze)
			if i%3:
				draw_rect(Rect2(wall,foot-roof+3,1,2),tint.darkened(0.33))
		_spire(edge+side*29,foot,36+seed%11,tint,INK,side)
		_spire(edge+side*14,foot,h-2-seed%8,tint,INK,side)
		for i in 6:
			var roof := 24-i*3
			var wall: int = edge+side*(5+i*6)
			draw_rect(Rect2(wall-4,foot-roof,8,roof),INK)
			draw_rect(Rect2(wall,foot-roof+4,1,3),horizon)
	draw_rect(Rect2(x,y+h-4,w,4),INK)

func reliquary(center: Vector2, r: int, tint: Color) -> void:
	draw_circle(center,r+3,INK)
	draw_circle(center,r+2,tint.darkened(0.43))
	draw_circle(center,r+1,INK)
	draw_circle(center,r-2,tint.darkened(0.24))
	draw_circle(center,r-3,INK.lerp(tint,0.09))
	for i in 16:
		var d := Vector2.from_angle(TAU*i/16.0)
		draw_line((center+d*(r-5)).round(),(center+d*(r-12)).round(),Color(tint,0.23))
		if i%2==0:
			var p := (center+d*r).round()
			gem(p.x,p.y,4,INK)
			gem(p.x,p.y,3,tint)
