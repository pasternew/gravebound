extends "res://tools/bake_court.gd"

const ASH := ["0e0c1c","171528","262440","35314c","514864","786481","ae93a0"]
const GILT := ["190f24","322037","55313e","975043","da884b","ffd378"]

func _initialize() -> void:
	p = Pixels.new(128,112,51)
	arch(64,101)
	p.save("res://art/arch.png")
	p = Pixels.new(64,80,89)
	standard()
	p.save("res://art/training.png")
	p = Pixels.new(896,544,362)
	grounds()
	p.save("res://art/necropolis.png")
	print("PASS necropolis art")
	quit()

func arch(x:int,y:int) -> void:
	p.oval(x,y-48,36,39,ASH[0])
	p.box(x-36,y-48,73,48,ASH[0])
	# Moonlit pines in the pass beyond the iron gate.
	for j in 71:
		var w := mini(26,9+j)
		p.box(x-w,y-76+j,2*w+1,1,Color("92b3bb").lerp(Color("16213d"),j/70.0))
	p.oval(x+6,y-55,8,8,"ffe4ac")
	p.oval(x+8,y-57,7,7,"95a6b0")
	for i in 39:
		var a := r(-24,24)
		var b := y-31+i/2
		var h := r(6,23)+int(abs(a)*0.45)
		p.poly([x+a-6,b,x+a,b-h,x+a+6,b],["47536d","303853","1c233c","11172c"][mini(3,i/10)])
		p.box(x+a,b,2,14,"162139")
	p.poly([x-21,y,x-5,y-33,x+5,y-33,x+22,y],"3b455d")
	for i in 15:
		p.box(x+r(-6,4),y-31+i*2,r(3,8),1,"73859a")
	for i in range(-20,21,5):
		p.box(x+i,y-67,2,9+abs(i)/2,ASH[0])
		diamond(x+i,y-58+abs(i)/2,2,ASH[0])
	for i in 15:
		var a := PI+i*PI/15.0
		var b := a+PI/15-0.02
		var pts := []
		for v in [Vector2(a,41),Vector2(b,41),Vector2(b,25),Vector2(a,25)]:
			pts.append_array([x+cos(v.x)*v.y,y-44+sin(v.x)*v.y])
		p.poly(pts,ROCK[r(2,3)])
		p.line(pts[0],pts[1],pts[2],pts[3],ROCK[5])
		p.line(pts[6],pts[7],pts[4],pts[5],GILT[4])
	for side in [-1,1]:
		var a: int = x+side*35
		for i in 5:
			block(a,y-9*i,9,8,ROCK,r(2,3))
		for dy in [0,7,41,46]:
			block(a,y-dy,12,5,ROCK,3)
		block(a,y-51,8,4,GILT,3)
		p.poly([a-8,y-55,a,y-75,a+8,y-55],ASH[1])
		p.line(a-6,y-56,a,y-72,ROCK[4],2)
		diamond(a,y-73,3,GILT[4])
		var banner: int = a+side*15
		p.poly([banner-6,y-51,banner+6,y-51,banner+6,y-16,banner,y-9,banner-6,y-16],"5c1432")
		p.box(banner-5,y-50,3,33,"af2941")
		p.box(banner-8,y-53,17,2,"bd8054")
		diamond(banner,y-34,5,GILT[4])
		diamond(banner,y-34,3,"68142f")
		p.box(banner,y-44,1,20,"ffce71")
		p.box(a-4,y-35,9,14,IRON[0])
		p.box(a-3,y-33,7,10,"ea642b")
		p.box(a-2,y-31,5,6,"ffe182")
		p.box(a-6,y-36,13,3,IRON[3])
		p.box(a-5,y-23,11,2,IRON[4])
	for i in 3:
		block(x,y-i*3,26-i*2,3,ROCK)
	diamond(x,y-81,12,ASH[0])
	diamond(x,y-81,10,GILT[4])
	diamond(x,y-81,8,GILT[1])
	p.oval(x,y-82,5,4,"ffe9be")
	p.box(x-3,y-79,7,3,"dbaa79")
	for side in [-1,1]:
		p.oval(x+side*2,y-82,1,1,ASH[1])
		p.box(x+side,y-78,1,2,GILT[2])

func standard() -> void:
	for x in [22,42]:
		block(x,73,4,43,IRON)
		block(x,74,7,5,ROCK)
	for i in 4:
		block(32,32+i*7,20,7,IRON)
	for s in [-1,1]:
		p.line(32-s*14,55,32+s*13,22,ASH[0],6)
		p.line(32-s*14,55,32+s*13,22,ROCK[4],4)
		p.line(32-s*12,54,32+s*13,22,"ffefc3",2)
		p.line(32-s*16,43,32-s*4,52,IRON[4],3)
		diamond(32-s*15,56,3,IRON[4])
	diamond(32,39,5,GILT[4])
	diamond(32,39,3,"991f37")
	moss(33,74,19)

func grounds() -> void:
	p.img.fill(Color("0c0b1c"))
	var noise := FastNoiseLite.new()
	noise.frequency = 0.021
	for j in 39:
		for i in 34:
			var x := i*28+(j%2)*14
			var y := 14*j
			var d := Vector2((x-448)*0.58,y-288).length()
			var c := Color("1a162c").lerp(Color("404565"),clampf(0.94-d/288+noise.get_noise_2d(x,y)*0.29+r(-5,5)*0.02,0,1))
			p.box(x-13,y,27,13,c)
			p.box(x-13,y,26,1,c.lightened(0.09))
			p.box(x-12,y+1,1,9,c.lightened(0.04))
			for k in 6:
				p.box(x+r(-12,10),y+r(2,11),r(1,4),1,c.darkened(0.13))
			if r(0,5)==0:
				p.line(x-6,y,x,y+6,"1a182d")
				p.line(x,y+6,x-2,y+12,"1a182d")
	for radius in [184,174,152,146,101,96,59,56]:
		for i in 120:
			var a := i*TAU/120
			var b := (i+1)*TAU/120
			var x: float = 448+cos(a)*radius
			var y: float = 288+sin(a)*radius*0.68
			p.line(x,y,448+cos(b)*radius,288+sin(b)*radius*0.68,"756074" if radius%2==0 else "1e1a31",2)
			if radius==174 and i%5==0:
				var u := a+PI/12
				p.line(x,y,448+cos(u)*97,288+sin(u)*66,"72546a")
				diamond(x,y,7,ASH[1])
				diamond(x,y,5,"aa755e")
				diamond(x,y,3,"2a1b37")
				p.dot(x,y,"ebba7f")
	for side in [-1,1]:
		for i in 6:
			p.line(448+side*13,265+i*7,448+side*(87-i*12),246+i*11,"866476",4)
	p.line(448,218,448,350,"9c7267",5)
	diamond(448,263,18,"c98e65")
	diamond(448,263,14,ASH[2])
	diamond(448,263,7,"916375")
	for i in 2300:
		var x := r(55,841)
		var y := r(80,495)
		if x<154 or x>742 or y<165 or y>408:
			p.oval(x,y,r(1,4),1,["17182e","2d2941","47405c","71263c"][r(0,3)])
			if i%6==0:
				grass(x,y)
	for y in [101,509]:
		for x in range(0,910,36):
			for i in 3:
				block(x,y-i*12,17,11,ASH)
			block(x,y-36,18,5,ASH,3)
			for k in range(-14,17,7):
				p.box(x+k,y-64,2,25,ASH[0])
				diamond(x+k,y-64,3,ASH[0])
				p.dot(x+k,y-66,"bf8755")
		for x in range(64,895,96):
			pier(x,y,17,69)
			block(x,y-72,15,4,GILT,3)
			p.poly([x-12,y-76,x,y-102,x+12,y-76],ASH[1])
			diamond(x,y-52,7,ASH[0])
			diamond(x,y-52,5,"7b3896")
			diamond(x,y-52,2,"f69ce0")
	for x in [71,825]:
		for y in range(89,510,17):
			block(x,y,16,16,ASH)
		for y in range(136,504,85):
			pier(x,y,21,61)
			lantern(x,y-48)
	for i in 75:
		var x := r(1,895)
		var y := r(1,545)
		if i%3==0:
			y = 550
		else:
			x = 5 if i%2 else 891
		crown(x,y,39,r(0,1))
	for x in [126,242,654,770]:
		for y in [106,465]:
			for j in 12:
				var a: int = x+r(-13,13)
				var b: int = y+r(-4,2)
				var h := r(4,12)
				p.box(a,b-h,3,h,"c5937c")
				p.box(a,b-h,1,h,"ffe6af")
				p.oval(a+1,b-h-2,1,2,"ff844a")
				p.dot(a+1,b-h-2,"ffffcd")
