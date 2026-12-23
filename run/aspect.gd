extends Node2D

const Lords = preload("res://run/lords.gd")
const INK := Color("110e21")
const PALE := Color("fff7cf")

func slab(x: float, y: float, w: int, h: int, c: Color) -> void:
	draw_rect(Rect2(round(x),round(y),w,h),c)

func bar(a: Vector2, b: Vector2, w: int, c: Color) -> void:
	draw_line(a.round(),b.round(),INK,w+3)
	draw_line(a.round(),b.round(),c,w)

func _draw() -> void:
	var unit := get_parent()
	var z: int = unit.zone
	if z<0:
		return
	var accent: Color = Lords.GLOW[z]
	var base: Color = Lords.METAL[z]
	var light := base.lightened(0.42)
	var t: float = unit.elapsed
	var pulse: float = sin(t*3)
	var stage: int = unit.phase
	var strike: float = 1.0 if unit.state==unit.State.ATTACK else 0.0
	var wind: float = unit.age/unit.duration if unit.state==unit.State.WIND else 0.0
	var spider: bool = z==1 and unit.summoned
	if unit.kind!=unit.Kind.KING and not spider:
		var y: float = -unit.HEIGHT[unit.kind]+8+round(pulse)
		if unit.elite:
			y -= 5
		for s in [-1,1]:
			match z:
				0: bar(Vector2(0,y),Vector2(s*11,y+4),3,light)
				1: bar(Vector2(s*6,y+9),Vector2(s*13,y+1),2,accent)
				2: bar(Vector2(s*4,y+1),Vector2(s*8,y-5),3,accent)
				3: slab(s*6-3,y+1,6,6,base)
				4: draw_arc(Vector2(0,y+1),10,t+s*PI/2,t+s*PI/2+2,9,accent,2)
		slab(-2,y,4,3,accent)
		return
	var size := 0.36 if spider else 1.0
	draw_set_transform(Vector2(0,round((-32+3*pulse+strike*5)*size)),0,Vector2.ONE*size)
	for s in [-1,1]:
		for i in 3:
			if i<=stage:
				slab(s*(23+i*5),-30+7*i+sin(i+t*4)*4,3,4,accent)
		var hand := Vector2(s*(27+strike*8),4+sin(t*3+s)*4-wind*23+strike*10)
		match z:
			0:
				# Suspended bell with a moving iron clapper.
				bar(Vector2(s*10,-17),hand,6,base)
				for i in 4:
					slab(s*(10+i*4)-2,-18+i*5-wind*i*6,5,4,light)
				slab(hand.x-6,hand.y-3,12,16,INK)
				slab(hand.x-4,hand.y,8,11,light)
				slab(hand.x-7,hand.y+8,14,4,accent)
			1:
				for i in 4:
					var leg := sin(t*5+i*1.7+s)
					var knee := Vector2(s*(24+i*6),-30+i*10+leg*6)
					bar(Vector2(s*8,i*5),knee,5,base)
					bar(knee,Vector2(s*(51-i*5),24+leg*5),3,light)
					slab(knee.x-3,knee.y-3,6,6,accent)
			2:
				for i in 4:
					var tip := Vector2(s*(10+i*8),-46+i*10-wind*6)
					bar(Vector2(s*8,2),tip,8,base)
					bar(Vector2(s*8,2),tip,3,accent)
				slab(hand.x-10,hand.y,20,19,INK)
				slab(hand.x-8,hand.y,16,15,light)
				slab(hand.x-8,hand.y+11,16,3,accent)
			3:
				bar(Vector2(s*12,-8),hand,10,base)
				slab(hand.x-10,hand.y-29,20,16,INK)
				slab(hand.x-8,hand.y-27,16,12,light)
				bar(hand,hand+Vector2(0,-18),4,accent)
				for i in 3:
					slab(hand.x-7+i*6,hand.y-30,3,10,accent)
			4:
				for i in 5:
					var a: float = t*1.3+i*0.52+s*PI/2
					var p := Vector2(cos(a)*35,sin(a)*33)
					slab(p.x-5,p.y-5,10,10,INK)
					slab(p.x-3,p.y-3,6,6,accent)
				bar(Vector2(0,1),hand,5,base)
				draw_circle(hand,6,accent)
				draw_circle(hand,3,INK)
	for i in 14:
		var width: int = [11+i,24-absi(i-6)*2,26-i,25-i/2,24-absi(i-6)*2][z]
		slab(-width-2,-30+i*4,width*2+4,6,INK)
		slab(-width,-30+i*4,width*2,4,base if i%4 else base.darkened(0.28))
		slab(-width,-30+i*4,4,4,light)
		slab(width-6,-30+i*4,6,4,base.darkened(0.44))
	slab(-13,-22,26,19,INK)
	for s in [-1,1]:
		slab(s*6-4,-16,8,5,accent)
		slab(s*6-1,-16,3,4,PALE)
		if z==1:
			slab(s*4-2,-10,4,3,accent)
			slab(s*6-2,-4,4,11,PALE)
		if z==3:
			bar(Vector2(s*11,-25),Vector2(s*23,-39),6,light)
		if z==2:
			bar(Vector2(s*11,5),Vector2(0,17),4,accent)
	if z==0:
		slab(-26,18,52,5,accent)
		slab(-4+pulse*5,25,8,7,light)
	if z==4:
		draw_circle(Vector2(0,-8),19,INK)
		draw_circle(Vector2(0,-8),13,accent)
		slab(-4+unit.aim.x*5,-18,8,19,INK)
	slab(-4,4,8,9,accent)
	slab(-2,5,4,5,PALE)
	draw_set_transform(Vector2.ZERO)
