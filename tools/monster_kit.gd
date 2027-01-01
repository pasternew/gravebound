extends RefCounted

const Pixels = preload("res://tools/pixels.gd")
var p
var t: float
var beat: float
var walk: float
var wind: float
var hit: float
var drop: float
var bank: int

func model(_id: int) -> void:
	pass

func bake(file: String, count: int, major := false) -> bool:
	var size := Vector2i(128,112) if major else Vector2i(96,96)
	var atlas := Pixels.new(size.x*24,size.y*count*2)
	for id in count:
		for i in 48:
			p = Pixels.new(size.x,size.y)
			bank = i/8
			t = (i%8)/7.0
			beat = (i%8)*TAU/8
			walk = sin(beat) if bank==1 else 0.0
			wind = smoothstep(0,1,t) if bank==2 else 0.0
			hit = 1-smoothstep(0,1,t) if bank==3 else 0.0
			drop = t*t if bank==4 else (pow(1-t,2) if bank==5 else 0.0)
			model(id)
			var bounds: Rect2i = p.img.get_used_rect()
			if not bounds.has_area() or bounds.position.y<=0 or bounds.position.x<=0 or bounds.end.x>=size.x:
				push_warning(str([file,id,i,bounds]))
			if drop>0:
				for x in size.x:
					var y := roundi(size.y-9-drop*(size.y-24))+x*7%9
					p.box(x,y,1,size.y-y,Color.TRANSPARENT)
					if x%4==0 and x>15 and x<size.x-15:
						p.dot(x,y-x%13,"ffb964")
			atlas.img.blit_rect(p.img,Rect2i(Vector2i.ZERO,size),Vector2i(i%24*size.x,(id*2+i/24)*size.y))
	atlas.save("res://art/"+file+".png")
	print("Baked ",file," ",count*48)
	return true
