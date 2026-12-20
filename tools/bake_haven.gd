extends "res://tools/bake_court.gd"

func _initialize() -> void:
	p = Pixels.new(640,360,8331)
	p.img.fill(Color("1d2232"))
	for j in 35:
		for i in 23:
			var x := i*30+(j%2)*15
			var y := j*11
			var tone: String = ["333244","383749","323142","3d3947","463e48"][r(0,4)]
			p.box(x-14,y,29,10,tone)
			p.box(x-14,y,28,1,"535060")
			p.box(x-14,y,1,7,"504758")
			for k in 6:
				p.box(x+r(-14,13),y+r(2,9),r(1,3),1,"302e41")
	for j in range(40,321,242):
		for x in range(0,640,34):
			block(x,j+42,16,19,ROCK,2)
			block(x,j+24,16,5,ROCK,3)
	for x in [36,604]:
		for y in range(0,360,17):
			block(x,y,18,16,ROCK,2)
	for x in range(0,700,34):
		crown(x,31,r(18,42),r(0,2))
		crown(x,368,r(26,53),r(0,2))
	for side in [0,640]:
		for y in range(0,400,55):
			crown(side,y,37,r(0,2))
	for i in 690:
		var x := r(53,590)
		var y := r(87,297)
		if x<111 or x>529 or y<122 or y>257:
			p.oval(x,y,r(1,3),r(0,1),LEAF[r(1,5)])
			if i%6==0:
				grass(x,y)
	for y in [103,257]:
		for x in [95,545]:
			pier(x,y,15,51)
			lantern(x,y-54)
	for x in [184,456]:
		house(x)
		for y in [266,273,280]:
			block(x,y,36,5,IRON,2)
		for s in [-30,30]:
			p.box(x+s,260,3,18,"b67645")
	for x in [252,388]:
		lantern(x,116)
	for x in [68,572]:
		for y in range(120,260,20):
			pier(x,y,9,16)
	for i in 24:
		var a := TAU*i/24
		var b := a+TAU/24-0.03
		var points := []
		for v in [Vector2(a,72),Vector2(b,72),Vector2(b,54),Vector2(a,54)]:
			points.append_array([320+cos(v.x)*v.y,184+sin(v.x)*v.y*0.68])
		p.poly(points,["63535a","5c5057","544957"][r(0,2)])
		p.line(points[0],points[1],points[2],points[3],"c68f5b")
		if i%3==0:
			diamond(320+cos(a)*55,184+sin(a)*37,4,"eabd70")
	for side in [-1,1]:
		for i in 4:
			p.line(320+side*7,180+4*i,320+side*(42-i*7),170+i*5,"bc855b",3)
	p.line(320,155,320,213,"cf9b66",3)
	p.line(308,168,332,168,"cf9b66",2)
	diamond(320,168,4,"ffe4aa")
	for x in [282,358]:
		pier(x,81,12,70)
		p.poly([x-9,9,x+9,9,x+9,54,x,65,x-9,54],"63203b")
		diamond(x,35,7,"d49954")
		diamond(x,35,5,"63203b")
		p.box(x-1,21,2,30,"ffcb73")
	for y in range(8,81,13):
		block(320,y,24,12,ROCK,3)
	for x in [112,528]:
		lantern(x,242)
	p.save("res://art/haven.png")
	quit()

func house(x: int) -> void:
	block(x,98,57,75,ROCK)
	for k in range(-54,55,18):
		block(x+k,94,8,48,IRON)
	for dx in [-34,34]:
		var a: int = x+dx
		p.box(a-12,44,25,32,IRON[0])
		p.box(a-10,46,21,26,"bd5832")
		for i in range(-8,9,6):
			for y in [49,61]:
				p.box(a+i,y,5,10,"ffbb58")
				p.box(a+i,y+5,5,5,"ffe587")
		p.box(a-13,74,27,4,IRON[3])
	p.oval(x,65,16,21,ROCK[0])
	block(x,92,16,30,IRON)
	for i in range(-12,14,4):
		p.box(x+i,60,1,31,IRON[1])
	for y in [68,83]:
		p.box(x-14,y,29,2,IRON[0])
	diamond(x+8,78,2,IRON[4])
	for i in 3:
		block(x,94+i*4,17+3*i,4,ROCK)
	for j in range(-1,5):
		for i in range(-6,7):
			var a := x+i*10+(j%2)*5
			var y := j*8
			p.oval(a,y,5,7,ROCK[0])
			p.oval(a,y-2,5,7,["333353","41425f","302e4d","3c3b59"][r(0,3)])
			p.line(a-3,y+1,a+2,y+2,ROCK[4])
	block(x,44,69,6,IRON)
	diamond(x,41,9,IRON[0])
	diamond(x,41,7,IRON[4])
	diamond(x,41,5,IRON[1])
	diamond(x,41,2,"68f3de")
