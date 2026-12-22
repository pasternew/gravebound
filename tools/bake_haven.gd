extends "res://tools/bake_court.gd"

func _initialize() -> void:
	p = Pixels.new(640,540,8331)
	p.img.fill(Color("1d2232"))
	for j in 50:
		for i in 23:
			var x := i*30+(j%2)*15
			var y := j*11
			var tone: String = ["333244","383749","323142","3d3947","463e48"][r(0,4)]
			p.box(x-14,y,29,10,tone)
			p.box(x-14,y,28,1,"535060")
			p.box(x-14,y,1,7,"504758")
			for k in 6:
				p.box(x+r(-14,13),y+r(2,9),r(1,3),1,"302e41")
	for j in [40,468]:
		for x in range(0,640,34):
			block(x,j+42,16,19,ROCK,2)
			block(x,j+24,16,5,ROCK,3)
	for x in [36,604]:
		for y in range(0,540,17):
			block(x,y,18,16,ROCK,2)
	for x in range(0,700,34):
		crown(x,31,r(18,42),r(0,2))
		crown(x,530,r(26,53),r(0,2))
	for side in [0,640]:
		for y in range(0,560,55):
			crown(side,y,37,r(0,2))
	for i in 1260:
		var x := r(53,590)
		var y := r(87,485)
		if x<111 or x>529 or y<122 or y>431:
			p.oval(x,y,r(1,3),r(0,1),LEAF[r(1,5)])
			if i%6==0:
				grass(x,y)
	for y in [103,439]:
		for x in [95,545]:
			pier(x,y,15,51)
			lantern(x,y-54)
	for x in [184,456]:
		house(x)
	for x in [252,388]:
		lantern(x,116)
	for x in [68,572]:
		for y in range(120,440,20):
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
		lantern(x,439)
	for x in [265,375]:
		for y in range(257,469,22):
			block(x,y,4,20,ROCK,2)
			diamond(x,y-10,2,"d59454")
	for x in [165,474]:
		for y in [437,444,451]:
			block(x,y,36,5,IRON,2)
		for s in [-30,30]:
			p.box(x+s,431,3,18,"b67645")
	for x in [114,219,420,525]:
		for y in range(243,302,9):
			p.box(x-5,y,11,8,IRON[1])
			p.box(x-4,y,8,7,IRON[2])
			p.box(x-4,y,1,7,IRON[3])
			p.box(x-4,y,7,1,IRON[4])
	for i in 5:
		var x: int = [174,466,166,474,532][i]
		var y: int = [146,146,365,365,230][i]
		var tone: String = ["813244","613866","145259","203560","593161"][i]
		p.box(x-36,y-14,73,28,"161426")
		p.box(x-34,y-13,69,26,tone)
		for s in [-1,1]:
			for j in range(-32,33,3):
				p.box(x+j,y+s*14,1,3,IRON[4])
			p.line(x-32,y+s*10,x+32,y+s*10,IRON[4])
			diamond(x+28*s,y,5,IRON[4])
			diamond(x+28*s,y,3,tone)
		if i>=2 and i<4:
			awning(x,y-55,tone,"48ceb2" if i==2 else "6b89be")
	for x in [276,362]:
		lantern(x,397)
	for x in [94,227,410,546]:
		for i in 3:
			var a: int = x+(i%2)*12
			var b := 298+r(-4,7)+7*i
			p.oval(a,b,10,4,"161322")
			block(a,b,7,15,IRON)
			p.line(a-6,b-1,a+6,b-14,IRON[3],2)
			p.line(a-6,b-14,a+6,b-2,IRON[3],2)
			p.box(a-6,b-14,11,1,IRON[4])
	for x in [295,343]:
		block(x,403,9,13,IRON)
		p.box(x-8,391,16,2,IRON[3])
		p.line(x-7,400,x+7,392,IRON[3],2)
		p.line(x-7,392,x+7,400,IRON[3],2)
	for x in [100,541]:
		for i in 4:
			var a: int = x+r(-12,10)
			var b := r(357,397)
			p.oval(a,b,6,2,"1a1b27")
			p.oval(a,b-2,5,1,LEAF[4])
			for j in 8:
				p.dot(a+r(-5,5),b-r(1,7),LEAF[r(3,6)])
	p.save("res://art/haven.png")
	p = Pixels.new(96*7,80*8)
	for i in 7:
		for j in 8:
			counter(48+i*96,69+j*80,i,j)
	p.save("res://art/bazaar.png")
	quit()

func awning(x:int,y:int,dark:String,light:String) -> void:
	p.box(x-49,y-40,98,51,IRON[1])
	for side in [-1,1]:
		block(x+side*47,y+12,4,54,IRON,2)
		diamond(x+side*47,y-43,5,IRON[4])
	for i in range(-4,5):
		var c := dark if i%2 else light
		var a := x+i*12
		p.poly([x+i*10-5,y-40,x+i*10+5,y-40,a+6,y-15,a-6,y-15],c)
		p.oval(a,y-15,6,6,IRON[0])
		p.oval(a,y-17,6,6,c)
		p.line(a-6,y-15,a+6,y-15,IRON[4])
	block(x,y-39,47,3,IRON,2)
	for i in range(-4,5):
		p.box(x+9*i-2,y-5,6,13,dark)
		p.box(x+9*i-1,y-9,3,6,light)
		p.box(x+9*i-2,y-4,5,2,"ffe4aa")

func counter(x:int,y:int,i:int,j:int) -> void:
	p.rng.seed = 380+i
	var black: String = IRON[0]
	var gold: String = IRON[4]
	var shine: String = IRON[5]
	var shift: int = [0,0,-1,-1,-1,0,0,0][j]
	var dark: String = ["81272f","782550","14666a","304476","4b2570","6b372d","614049"][i]
	var light: String = ["ff7631","f45c97","45ffc5","84bef8","c595ff","ee9521","d1b284"][i]
	p.oval(x,y,31,5,"151327aa")
	if i==5:
		for h in [-19,19]:
			block(x+h,y-2,14,21,IRON)
			for s in [-1,1]:
				p.line(x+h+s*10,y-20,x+h-s*10,y-4,IRON[3],3)
		p.oval(x,y-22,23,13,black)
		p.oval(x,y-22,21,11,dark)
		for h in range(-28,-20,3):
			p.line(x-16,y+h,x+16,y+h,IRON[3])
		block(x,y,22,22,IRON)
		p.box(x-21,y-20,43,3,gold)
		for s in [-1,1]:
			p.box(x+s*15-2,y-30,5,28,black)
			p.box(x+s*15-1,y-31,3,28,gold)
			p.box(x+s*15-1,y-27,3,5,shine)
		diamond(x,y-18,9,black)
		diamond(x,y-18,7,gold)
		diamond(x,y-18,5,black)
		diamond(x,y-18,3,"6afee0" if j<6 else "35ae9c")
		return
	if i==6:
		for s in [-1,1]:
			block(x+s*17,y,3,39,IRON)
		block(x,y-8,25,30,IRON)
		block(x,y-36,28,5,IRON,3)
		for h in [-17,-4,11]:
			var top := y-r(28,33)
			p.box(x+h-3,top,12,16,black)
			p.box(x+h-2,top,10,14+shift,"f5c984" if h!=11 else "d59968")
			for row in [3,6,9]:
				p.box(x+h,top+row,r(3,6),1,"895340")
			p.dot(x+h+2,top,black)
		diamond(x,y-38,5,black)
		diamond(x,y-38,3,gold)
		diamond(x+2,y-18,3,"c42035")
		return
	var a := y-38+shift
	for s in [-1,1]:
		block(x+s*5,y-1,4,12,IRON)
		p.line(x+s*9,a+8,x+s*14,y-19,black,10)
		p.line(x+s*9,a+8,x+s*14,y-19,dark,7)
	p.oval(x,a+14,11,14,black)
	p.oval(x,a+14,9,13,dark)
	for s in [-1,1]:
		p.line(x+s*7,a+6,x+s*3,a+20,light,2)
		p.oval(x+s*10,a+9,4,3,IRON[1])
		p.oval(x+s*10,a+8,4,2,gold if i!=3 else ROCK[5])
	p.oval(x,a,10,11,black)
	p.oval(x,a,8,9,"a3543d")
	p.oval(x-1,a-1,7,8,"f3a568")
	match i:
		0:
			p.oval(x,a+5,9,7,"6a2931")
			p.oval(x,a+7,7,7,"8c382e")
			for w in [-5,-1,3]:
				p.line(x+w,a+5,x+w+1,a+10,"bc582c",2)
			p.box(x-5,a-7,8,1,shine)
			p.box(x-8,a+3,16,2,"cd6e38")
			p.box(x-3,a+2,5,2,"f9bd71")
		1:
			p.oval(x+3,a-10,6,5,black)
			p.oval(x+3,a-10,5,4,"ce4226")
			p.line(x-4,a-8,x+11,a-14,gold)
			p.oval(x,a-5,10,5,"ad332c")
			p.oval(x-4,a-6,5,4,"ff7a28")
			for h in range(-5,12,3):
				p.oval(x-8,a+h,3,2,"c44626")
				p.dot(x-9,a+h,"ffbb58")
			diamond(x+6,a-5,3,shine)
		2:
			p.oval(x,a-5,17,5,black)
			p.oval(x,a-6,16,4,dark)
			p.poly([x-11,a-6,x-6,a-17,x+9,a-20,x+4,a-15,x+11,a-6],black)
			p.poly([x-9,a-6,x-5,a-16,x+5,a-18,x+2,a-15,x+9,a-6],"204e67")
			p.line(x-9,a-8,x+9,a-8,gold,2)
			diamond(x,a-8,3,light)
			for s in [-1,1]:
				p.line(x+s*8,a-2,x+s*9,a+10,"dddfee",3)
		3:
			p.oval(x,a-6,10,7,ROCK[4])
			p.line(x-9,a-4,x+9,a-4,ROCK[6],2)
			p.line(x,a-11,x,a+4,gold,3)
			for s in [-1,1]:
				p.line(x+s*9,a-4,x+s*8,a+8,ROCK[3],4)
				p.line(x+s*9,a-4,x+s*8,a+5,ROCK[5])
			p.box(x-6,a+3,13,6,ROCK[2])
			for w in range(-4,5,2):
				p.box(x+w,a+4,1,4,ROCK[4])
		4:
			p.oval(x,a-2,11,12,dark)
			p.oval(x,a+2,8,8,black)
			for s in [-1,1]:
				p.line(x,a-7,x+s*9,a,light,2)
			diamond(x,a-7,3,gold)
			diamond(x,a+10,4,light)
	for s in [-1,1]:
		p.box(x+s*4-2,a-1,4,3,black)
		if j!=6:
			p.box(x+s*4-1,a,2,2,light if i==4 else "331427")
			p.dot(x+s*4-1,a,shine)
	block(x,y,26,12,IRON)
	block(x,y-10,29,6,IRON,3)
	for h in [-21,21]:
		p.box(x+h-3,y-9,6,8,dark)
		diamond(x+h,y-6,2,gold)
	var h: int = [1,4,8,11,11,6,0,0][j]
	match i:
		0:
			p.poly([x-23,y-21,x+1,y-21,x-5,y-13,x-17,y-13],black)
			p.box(x-23,y-22,25,3,ROCK[5])
			p.line(x+12,y-19,x-5,y-23-h,gold,3)
			block(x-6,y-19-h,5,8,ROCK,3)
			if j==6:
				for k in 6:
					p.box(x-r(1,18),y-r(24,33),1,2,shine)
		1:
			for k in 3:
				p.box(x-21,y-17-k*4,17,4,[dark,light,"ffdbac"][k])
			for s in [-1,1]:
				p.line(x+9+s*4,y-15,x+9-s*4,y-29,ROCK[6],2)
				p.oval(x+9+s*4,y-15,2,2,gold)
		2:
			for k in [-19,0,18]:
				var c: String = ["e84967",light,"b283fc"][(k+20)/18]
				p.box(x+k-2,y-27,5,11,ROCK[5])
				p.oval(x+k,y-19,5,5,black)
				p.oval(x+k,y-18,4,3,c)
				p.dot(x+k-2,y-20,shine)
				p.dot(x+k,y-29-(j+k+24)%8,c)
		3:
			p.line(x+14,y-17,x-24,y-25,black,6)
			p.line(x+14,y-18,x-24,y-26,ROCK[5],4)
			p.line(x+14,y-19,x-24,y-27,"ffffff")
			p.line(x+7,y-14,x+10,y-25,gold,3)
		4:
			p.oval(x,y-16,9,3,gold)
			p.oval(x,y-24-h/3,7,7,black)
			p.oval(x,y-24-h/3,6,6,"7753d2")
			p.oval(x-2,y-26-h/3,3,3,light)
			p.dot(x-3,y-27-h/3,"ffffff")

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
