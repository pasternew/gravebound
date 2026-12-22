extends "res://tools/bake_court.gd"

const MOSS := ["090e1e","0d1d2c","0c303a","124446","16615a","21826b","4aa47d","89c988"]
const BARK := ["09091a","191527","2b2332","45303a","704342","ab6954"]
const SLATE := ["0b0b1a","16142b","24203a","383051","524369","7a6c88","bab1ae"]
var deep := false
var light: String

func _initialize() -> void:
	var floors := ["forest","roots","hollow","heartwood","thicket"]
	for level in floors.size():
		deep = level in [1,2,3]
		p = Pixels.new(896,544,8121+level)
		light = ["ffb546","5ce8ff","b8ff6a","ff944f","7affc3"][level]
		soil()
		if deep:
			crypt()
		else:
			grove()
		if level==3:
			heart()
		else:
			door()
		if level in [2,4]:
			for j in 35:
				var x := r(94,794)
				var y := 115 if j%2 else 451
				var signum := 1 if j%2 else -1
				bough(Vector2(x,y-signum*16),Vector2(x+r(-90,90),y+signum*r(30,85)),r(5,11),r(-14,14))
				foliage(x,y-signum*12,r(12,22),r(1,3))
		for i in 210:
			var x := r(10,886)
			var y := r(0,543)
			if x<100 or x>796 or y<122 or y>445:
				gleam(x,y,r(3,8),light,0.27)
				p.dot(x,y,light)
		p.save("res://art/"+floors[level]+".png")
	print("PASS Forgotten Forest")
	quit()

func heart() -> void:
	# The heart chamber is sealed by a living tree instead of a staircase.
	deep = false
	for side in [-1,1]:
		for i in 12:
			var start := Vector2(448+side*r(5,42),r(40,84))
			var end := Vector2(448+side*r(78,338),r(87,179))
			bough(start,end,r(9,24),r(-24,31))
			bough(Vector2(end.x,534),Vector2(448+side*r(12,287),r(404,466)),r(14,32),r(-28,29))
			bough(Vector2(448+side*r(21,104),-10),Vector2(448+side*r(2,38),118),r(12,26),r(-25,22))
		for i in 16:
			foliage(448+side*r(87,344),r(12,57),r(22,52),r(1,3))
	for i in 3:
		diamond(448,69,32-i*6,["160e20","d38951","421728"][i])
	diamond(448,69,15,"ff742f")
	diamond(448,69,9,"fff2aa")
	gleam(448,69,97,light,0.93)
	for i in 200:
		var a := i*TAU/200
		var rad := r(108,150)
		var x := int(448+cos(a)*rad)
		var y := int(288+sin(a)*rad*0.59)
		p.line(x,y,x+2,y-1,"aa6643",2)
		if i%12==0:
			gleam(x,y,18,light,0.25)

func gleam(x:int,y:int,size:int,hex:String,strength:float) -> void:
	var color := Color(hex)
	for j in range(maxi(0,y-size),mini(544,y+size)):
		for i in range(maxi(0,x-size),mini(896,x+size)):
			var amount := 1.0-Vector2(i-x,j-y).length()/size
			if amount>0:
				p.dot(i,j,p.img.get_pixel(i,j)+color*(amount*amount*strength))

func soil() -> void:
	var n := FastNoiseLite.new()
	n.frequency = 0.029
	var pal := ["0e0e1e","161428","1d1b32","23233c","292943","30304d","373555"] if deep else ["0b1021","101b2c","122636","15343e","194047","1f4d4e","275956"]
	for y in 544:
		for x in 896:
			var d := Vector2((x-448)*0.6,y-288).length()
			var value := 5.2+n.get_noise_2d(x,y)*1.6+n.get_noise_2d(x*0.25,y*0.32)*2.1-d/87.0
			p.dot(x,y,pal[clampi(int(value),0,6)])
	for j in range(-14,15):
		for i in range(-17,18):
			var x := 448+i*26+(j%2)*13
			var y := 288+j*14
			var path := minf(absf(x-448+sin(y/59.0)*41),absf(y-288+sin(x/67.0)*38)*1.3)
			if not deep and (path>r(12,58) or r(0,4)==1):
				continue
			var c := p.img.get_pixel(clampi(x,0,895),y)
			c = c.lerp(Color("544861" if deep else "73615b"),r(5,19)*0.01)
			if deep:
				p.box(x-13,y-7,26,14,c.darkened(0.35))
				p.box(x-12,y-6,25,12,c)
				p.box(x-11,y-6,r(9,22),1,c.lightened(0.045))
				if r(0,7)==0:
					p.line(x-6,y-6,x+2,y-2,c.darkened(0.44))
					p.line(x+2,y-2,x,y+2,c.darkened(0.44))
			else:
				var w := r(6,12)
				var h := r(3,6)
				p.oval(x,y+2,w,h,c.darkened(0.45))
				p.poly([x-w,y-h+2,x+w-3,y-h,x+w,y+2,x+w-4,y+h,x-w+1,y+h],c)
				p.box(x-w+2,y-h+1,w,1,c.lightened(0.08))
	for i in 4600:
		var x := r(0,895)
		var y := r(0,543)
		var c := p.img.get_pixel(x,y)
		p.box(x,y,r(1,5),r(1,2),c.darkened(0.13) if i%2 else c.lightened(0.043))
		if not deep and i%6==0:
			p.oval(x,y,4,1,c.darkened(0.33))
			for j in 3:
				p.line(x+j,y,x+j*3-2,y-r(2,5),c.lerp(Color("69ae78"),0.22))
			if i%30==0:
				p.box(x,y-4,2,2,"b18a51")

# Tapered cross sections follow a bent trunk, each ridge has a lit upper edge.
func bough(a:Vector2,b:Vector2,w:int,curve:float) -> void:
	var perp := a.direction_to(b).orthogonal()
	if perp.y>0:
		perp *= -1
	var steps := ceili(a.distance_to(b)*2)+1
	var pal := SLATE if deep else BARK
	for i in steps:
		var t := float(i)/steps
		var pos := a.lerp(b,t)+perp*(sin(PI*t)*curve+sin(TAU*t)*w*0.22)
		var width := w*(1.0-t*0.93)
		for k in range(-ceili(width),ceili(width)+1):
			var z := k/width
			var shade := 2+z*1.6+sin(z*13+t*6)*0.86
			var tone := 0 if absf(z)>0.93 else clampi(roundi(shade),1,5)
			var pixel := pos+perp*k
			p.box(pixel.x,pixel.y,2,2,pal[tone])

func foliage(x:int,y:int,w:int,tone:int) -> void:
	p.oval(x,y,w,w*0.59,MOSS[tone])
	for i in 33:
		var a := i*TAU/33
		var u := x+cos(a)*w*0.88
		var v := y+sin(a)*w*0.53
		var sz := r(3,9)
		var k := tone+r(0,1)
		p.oval(u,v,sz,sz*0.77,MOSS[k])
		if i<16:
			p.box(u,v,1,r(6,24),MOSS[k])
		for j in 7:
			var m := u+r(-sz,sz)
			var l := v-r(0,sz)
			p.line(m,l,m+2,l-1,MOSS[k+r(0,2)],2)

func grove() -> void:
	for i in 95:
		var x := r(0,895)
		p.line(x,0,x+r(-20,20),r(55,102),MOSS[r(0,2)],r(4,17))
	for i in 14:
		var x := i*69+r(-15,15)
		var y := r(74,108)
		for j in 6:
			bough(Vector2(x,y-17),Vector2(x+r(-52,52),y+r(2,19)),r(5,13),r(-8,8))
		for j in 3:
			bough(Vector2(x+j*7-7,y-8),Vector2(x+r(-45,45),-41),r(11,21),r(-24,24))
		arch_lamp(x+11,y-6)
	for side in [0,1]:
		for i in 6:
			var x := r(22,54) if side==0 else r(842,874)
			var y := 99+i*76
			for j in 4:
				bough(Vector2(x,y-13),Vector2(x+(1-side*2)*r(38,89),y+r(-27,37)),r(6,14),r(-16,16))
			bough(Vector2(x,y),Vector2(x+r(-30,30),y-159),32,r(-20,20))
			foliage(x,y-105,54,r(1,3))
			arch_lamp(x+(1-side*2)*28,y-8)
	for i in 24:
		foliage(i*39,r(0,28),r(34,56),r(1,3))
	for i in 15:
		bough(Vector2(i*64,530),Vector2(i*64+r(-47,47),r(441,462)),19,r(-23,23))
	for i in 51:
		foliage(i*19,r(475,498),r(21,36),r(2,4))
		foliage(i*19,r(508,532),r(37,53),r(0,1))
	for i in 12:
		arch_lamp(89+i*63+r(-13,13),r(464,492))
	# Filtered light from openings in the canopy.
	for beam in [233,251,282,324,574,603,619,743]:
		var span := r(6,23)
		var h := r(145,285)
		for y in range(24,h):
			var middle: int = beam-y/2
			for x in range(middle-span,middle+span):
				var opacity := (1.0-float(y)/h)*(1.0-absf(x-middle)/span)
				p.dot(x,y,p.img.get_pixel(x,y)+Color("c2d8ab")*(opacity*0.14))

func arch_lamp(x:int,y:int) -> void:
	for i in 4:
		var u := x+r(-8,8)
		var h := r(4,11)
		p.box(u,y-h,2,h,"be8957")
		p.oval(u,y-h,h/2,2,"a73c26")
		p.oval(u,y-h-1,h/2-1,2,"ff9932")
		p.box(u-1,y-h-2,2,1,"fff1ac")
	gleam(x,y-7,34,light,0.44)

func crypt() -> void:
	for j in 8:
		for i in 26:
			block(i*38+j%2*19,110-j*15,19,15,SLATE,r(1,2))
	for side in [0,1]:
		for j in 25:
			block(46+804*side,111+j*16,47,16,SLATE,r(1,2))
	for i in 25:
		for j in 5:
			block(i*38+j%2*19,472+j*16,19,16,SLATE,r(1,2))
	for i in 27:
		var x := r(0,895)
		bough(Vector2(x,-8),Vector2(x+r(-102,102),r(74,128)),r(6,19),r(-30,30))
		bough(Vector2(x,550),Vector2(x+r(-102,102),r(441,498)),r(8,21),r(-30,30))
	for side in [0,1]:
		for j in 12:
			bough(Vector2(896*side,j*40+44),Vector2(97+702*side,j*40+r(10,102)),r(8,21),r(-13,13))
		for j in 4:
			monolith(68+760*side,j*94+206)
	for i in [153,290,606,743]:
		monolith(i,106)
		monolith(i,523)
	for radius in [102,108,136,140]:
		for i in 520:
			var a := i*TAU/520
			p.box(448+radius*cos(a),288+radius*0.59*sin(a),2,1,"504662")
	for i in 16:
		var a := i*TAU/16
		diamond(448+122*cos(a),288+72*sin(a),4,"605d7c")
		diamond(448+122*cos(a),288+72*sin(a),2,"213445")
	for side in [-1,1]:
		for pair in [[0,0,50,-23],[50,-23,54,-34],[24,-11,32,-40],[0,9,36,23],[36,23,60,21],[14,14,24,34],[0,0,0,28],[0,28,8,42],[0,-5,13,-24],[13,-24,0,-43]]:
			p.line(448+side*pair[0],288+pair[1],448+side*pair[2],288+pair[3],"504665",3)
	diamond(448,287,8,"645378")
	diamond(448,287,5,"2a2441")

func monolith(x:int,y:int) -> void:
	block(x,y,23,9,SLATE,3)
	block(x,y-9,19,57,SLATE,2)
	block(x,y-66,23,8,SLATE,3)
	p.box(x-10,y-62,21,49,SLATE[0])
	diamond(x,y-43,8,light)
	diamond(x,y-43,6,SLATE[0])
	p.line(x,y-41,x,y-21,light,2)
	p.line(x-6,y-32,x+6,y-26,light)
	gleam(x,y-38,43,light,0.45)

func door() -> void:
	p.oval(448,74,45,46,"08091a")
	p.box(404,74,89,34,"08091a")
	for i in 14:
		var w := i*2+9
		p.box(448-w,70+i*3,w*2,3,SLATE[1+i/5])
		p.box(448-w,70+i*3,w*2,1,SLATE[2+i/5])
	for side in [-1,1]:
		var x: int = 448+side*42
		monolith(x,109)
		bough(Vector2(x+side*12,74),Vector2(448-side*9,28),13,19)
		bough(Vector2(x+side*8,90),Vector2(x+side*48,116),12,-7)
	diamond(448,32,14,SLATE[0])
	diamond(448,32,10,light)
	diamond(448,32,8,SLATE[1])
	diamond(448,32,4,"fff5cf")
	gleam(448,32,63,light,0.58)
