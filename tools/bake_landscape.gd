extends SceneTree

const Pixels = preload("res://tools/pixels.gd")
const GROUND := ["503939","2a3338","335982","462a37","28204d"]
const HIGHLIGHT := ["bf7951","67c7ad","83e1f3","e24e23","ae57dd"]
const DARK := "100d1c"
var p
var zone: int

func r(a:int,b:int) -> int:
	return p.pick(a,b)

func _initialize() -> void:
	for i in 5:
		zone = i
		p = Pixels.new(896,544,500+i)
		flooring()
		match i:
			0: village()
			1: tombs()
			2: winter()
			3: citadel()
			4: abyss()
		lighting()
		p.save("res://art/frontier_%d.png"%zone)
		print("Baked ",zone)
	quit()

func flooring() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = zone+80
	noise.frequency = 0.019
	var stone := Color(GROUND[zone])
	for y in 544:
		for x in 896:
			var n := noise.get_noise_2d(x,y)
			var c := stone.lerp(Color("110c22"),clampf(0.13+snappedf(n,0.12)*0.43,0,0.65))
			p.dot(x,y,c)
	for j in 35:
		for i in 26:
			var x := i*36+(j%2)*18
			var y := j*16
			if zone==2 or x>=895 or y>=543:
				continue
			if zone==0 and minf(absf(x-444),absf(y-272))>r(36,80):
				continue
			if zone==4 and Vector2(x-448,(y-288)*1.6).length()>r(165,300):
				continue
			var c: Color = p.img.get_pixel(x,y)
			if zone==0:
				x += r(-2,2)
				y += r(-1,1)
			p.box(x-17,y-7,35,15,c.darkened(0.23))
			p.box(x-16,y-7,33,13,c.lightened(0.022))
			p.box(x-17,y-6,35,11,c)
			p.box(x-13,y-7,r(2,17),1,c.lightened(0.054))
			if r(0,8)==0:
				p.line(x-4,y-8,x+4,y,c.darkened(0.3))
				p.line(x+4,y,x-5,y+6,c.darkened(0.3))
	for i in 4700:
		var x := r(1,894)
		var y := r(1,542)
		var c: Color = p.img.get_pixel(x,y)
		p.oval(x,y,r(1,5),r(0,1),c.lightened(0.042) if i%2 else c.darkened(0.16))
	if zone!=0:
		for j in [54,59,86,88]:
			for i in 350:
				var a := i*TAU/350.0
				p.line(448+cos(a)*j*1.35,288+sin(a)*j*0.84,448+cos(a+0.02)*j*1.35,288+sin(a+0.02)*j*0.84,stone.lightened(0.075))
		for j in [4,8,6,8,5][zone]:
			var n:int = [4,8,6,8,5][zone]
			var a: float = j*TAU/n-PI/2
			var b: float = a+TAU*(2 if zone==4 else 1)/n
			if zone==2:
				for s in [-1,1]:
					var d := a+s*0.68
					p.line(448,288,448+cos(a)*115,288+sin(a)*72,stone.lightened(0.10),2)
					p.line(448+cos(a)*50,288+sin(a)*32,448+cos(a)*50+cos(d)*34,288+sin(a)*32+sin(d)*22,stone.lightened(0.1),2)
			elif zone==3:
				p.line(448+cos(a)*115,288+sin(a)*72,448+cos(a+TAU*3/8)*115,288+sin(a+TAU*3/8)*72,stone.lerp(Color("f65131"),0.19),2)
			else:
				p.line(448+cos(a)*115,288+sin(a)*72,448+cos(b)*115,288+sin(b)*72,stone.lightened(0.08),2)
			p.line(448+cos(a)*65,288+sin(a)*41,448+cos(a)*94,288+sin(a)*59,stone.darkened(0.22),3)
			p.oval(448+cos(a)*98,288+sin(a)*61,5,4,stone.lerp(Color(HIGHLIGHT[zone]),0.25))

func lighting() -> void:
	for y in 544:
		for x in 896:
			var d := Vector2((x-448)*0.61,y-284).length()
			var c: Color = p.img.get_pixel(x,y)
			p.dot(x,y,c.darkened(clampf((d-150)/390.0,0,0.75)))
	for x in [154,294,602,742]:
		for y in [88,475]:
			var glow := Color(["ff832d","67ffc0","95ebff","ff7325","db52fd"][zone])
			if zone in [0,1,3]:
				p.box(x-6,y-4,13,22,DARK)
				p.box(x-7,y+11,15,3,"743841")
				p.box(x-9,y+3,19,3,"a05e49")
				p.box(x-8,y-7,17,11,"693343")
				p.box(x-5,y-7,11,11,glow)
				p.box(x-2,y-6,4,8,"fff7ac")
				p.box(x-9,y-9,19,3,DARK)
				p.box(x-4,y-13,9,4,DARK)
			for i in range(-48,49):
				for j in range(-44,45):
					var a := maxf(0,1-Vector2(i,j).length()/45.0)
					var c:Color = p.img.get_pixel(x+i,y+j)
					p.dot(x+i,y+j,c+glow*(a*a*0.43))

func village() -> void:
	for i in 520:
		var x := r(10,886)
		var y := r(20,532)
		if abs(x-448)<96 or abs(y-280)<80:
			continue
		p.oval(x,y,6,2,"332436")
		for j in 4:
			p.line(x,y,x+r(-6,6),y-r(2,6),"795044")
		if i%6==0:
			p.box(x-3,y-3,3,2,"d67838")
	for x in [36,165,310,448,586,731,860]:
		var y := r(87,106)
		p.oval(x,y-2,76,15,"241c29")
		p.box(x-57,y-69,116,70,DARK)
		for j in range(0,109,7):
			p.box(x-54+j,y-57,6,53,["6d433b","55323a","805040"][r(0,2)])
		for i in [-1,1]:
			var u:int = x+i*39
			p.line(x+i*53,y-49,x+i*11,y-1,"271828",5)
			p.box(u-11,y-39,22,25,DARK)
			for j in 4:
				p.box(u-8+j%2*9,y-36+j/2*10,7,9,["ff9545","ffc05a","30192d"][r(0,2)])
			p.line(u-12,y-26,u+11,y-19,"49283a",4)
			p.box(u-14,y-14,28,3,"ae6750")
		p.box(x-15,y-43,31,43,DARK)
		p.box(x-11,y-40,13,37,"472936")
		p.box(x-5,y-20,2,2,"ffb43a")
		p.box(x-21,y-2,43,5,"754041")
		p.box(x-24,y+3,49,3,"4b2e31")
		for row in 9:
			var half := 27+row*5
			var top := y-105+row*6
			p.box(x-half,top,half*2,9,DARK)
			for j in range(-half+1,half-8,10):
				p.box(x+j,top,9,6,["41223a","84333a","612c3e","622934"][r(0,3)])
				p.box(x+j,top+5,9,1,"a8513f")
		p.poly([x-33,y-52,x,y-86,x+33,y-52],DARK)
		p.poly([x-26,y-52,x,y-78,x+26,y-52],"6d4441")
		p.line(x,y-80,x,y-50,DARK,4)
		p.line(x-30,y-54,x,y-86,"cc7044",2)
	for x in range(0,904,12):
		var y := r(458,473)
		p.box(x,y,11,88,DARK)
		p.box(x+1,y+1,8,72,"653343")
		p.box(x+1,y+1,2,72,"a4533e")
		p.poly([x,y,x+5,y-8,x+10,y],"884c46")
	p.box(0,481,896,8,"301c2c")
	for i in 2:
		for y in range(140,560,71):
			var x := r(34,48)+i*816
			for j in 38:
				var xx := x+r(-38,38)
				var yy := y+r(-44,22)
				p.oval(xx,yy,17,13,"23182c")
				p.oval(xx,yy-5,16,11,["551c32","933235","b34d33"][j%3])
				p.oval(xx-4,yy-10,6,2,"c86334")

func masonry(y:int,rows:int) -> void:
	for j in rows:
		for i in 30:
			var x := i*32-16*(j%2)
			var top := y+j*13
			p.box(x,top,32,13,DARK)
			p.box(x+1,top+1,30,11,Color(GROUND[zone]).lightened(r(0,10)*0.013))
			p.box(x+2,top+1,28,1,"806079" if zone==3 else "5c6e70")

func tombs() -> void:
	masonry(0,8)
	masonry(462,7)
	for x in range(0,932,112):
		p.oval(x,48,41,43,"596167")
		p.oval(x,48,36,39,"202030")
		p.box(x-39,50,78,54,"333442")
		p.oval(x,48,32,34,DARK)
		p.box(x-32,49,64,53,DARK)
		for j in 4:
			for i in 5:
				var u := x-24+i*12
				var v := 42+j*16
				p.oval(u,v,5,5,"696b68")
				p.oval(u,v-2,4,3,"9f9483")
				p.box(u-3,v-1,2,2,DARK)
				p.box(u+1,v-1,2,2,DARK)
				p.box(u-2,v+5,5,2,"837463")
			p.box(x-31,50+j*16,62,2,"4b4959")
		for y in [92,540]:
			for j in 4:
				p.box(x+44+j*6,y-95,5,95,["343244","626273","464556","222031"][j])
			for j in 3:
				p.box(x+45-j*3,y-12+j*5,22+j*6,5,"777178")
				p.box(x+45-j*3,y-11+j*5,22+j*6,4,"343044")
	for i in [0,832]:
		p.box(i,0,64,544,DARK)
		for j in 11:
			var y := j*55
			p.box(i+10,y,45,49,"404352")
			p.box(i+14,y+3,37,42,"222435")
			p.line(i+31,y+10,i+31,y+35,"6e7980",4)
			p.line(i+22,y+17,i+40,y+17,"6e7980",4)
	for x in range(2,896,26):
		p.box(x,462,25,6,"495762")
		p.box(x,462,25,1,"829282")
		p.box(x,472,25,r(7,22),"1b1e2d")

func winter() -> void:
	for i in 140:
		var x := r(6,885)
		var y := r(113,452)
		for j in 4:
			var xx := x+r(-32,32)
			var yy := y+r(-13,13)
			p.line(x,y,xx,yy,"243c69")
			p.line(x,y+1,xx,yy+1,"416d98")
			x = xx
			y = yy
	for i in 190:
		var x := r(0,896)
		var y := r(34,98) if i<100 else r(520,590)
		if i%4==0:
			x = r(12,48)+(i%8/4)*832
			y = r(80,544)
		p.oval(x,y,r(30,58),13,"6094bf")
		p.oval(x-4,y-8,32,12,"9dc7d7")
		var h := r(20,83)
		var w := r(8,21)
		var k := x+r(-16,16)
		p.poly([x-w,y-9,k,y-h,x+w,y-8,x,y+1],"2c569a")
		p.poly([x-w,y-9,k,y-h,x,y],"4db5d7")
		p.poly([x-w,y-9,k,y-h,x-w/2,y-14],"b4fcff")
		p.line(x+w,y-8,k,y-h,"91e6fa")
		p.line(x-w,y-9,x,y,"ccfbff")
		p.line(x,y,x+w,y-8,"7ce4ff")

func citadel() -> void:
	masonry(0,8)
	masonry(465,8)
	for s in [0,1]:
		for y in range(0,544,2):
			var x: int = s*813
			p.box(x,y,83,2,["b8341d","e85d1a","fa9b27"][r(0,2)])
			for j in 6:
				p.oval(x+r(0,80),y,r(3,12),2,"481629")
		for x in range(0,897,56):
			var y: int = 98+s*417
			p.box(x,y-58,38,64,DARK)
			p.box(x+3,y-59,32,57,"794048")
			p.box(x+8,y-48,22,47,"39192b")
			p.box(x+1,y-60,36,5,"cb6151")
			p.box(x+15,y-43,8,35,"dc4d25")
			p.box(x+17,y-39,4,30,"ffaa35")
			p.box(x-3,y-9,44,9,DARK)
			p.box(x-1,y-9,40,2,"c24832")
	for x in [110,222,334,558,670,782]:
		p.poly([x-21,0,x+21,0,x+21,60,x,88,x-21,60],"a12428")
		p.poly([x-14,0,x+13,0,x+13,58,x,76,x-14,58],"680f28")
		for s in [-1,1]:
			p.line(x,24,x+9*s,46,"ff9850",3)
			p.line(x,62,x+9*s,46,"ff9850",3)

func abyss() -> void:
	for x in 896:
		for y in 544:
			var d := maxf(absf(x-448)/361.0,absf(y-283)/178.0)
			if d<1.0:
				continue
			var n := sin((x+y*0.7)/38.0)+cos((y-x*0.8)/58.0)
			var c := Color("0d0a23").lerp(Color("75299d"),clampf(n*0.3,0,1))
			if d<1.04:
				c = Color("7a39a3") if d<1.016 else Color("2a1146")
			p.dot(x,y,c)
	for i in 3000:
		var x := r(0,895)
		var y := r(0,543)
		if x>99 and x<797 and y>124 and y<449:
			continue
		p.dot(x,y,"e3acff")
		if i%17==0:
			p.box(x-2,y,5,1,"e6bdf6")
			p.box(x,y-3,1,7,"e6bdf6")
	for x in [96,222,335,561,674,800]:
		for y in [86,534]:
			p.poly([x-26,y-28,x,y-86,x+26,y-28,x,y+19],DARK)
			p.poly([x-19,y-27,x,y-65,x+19,y-27,x,y+9],"481868")
			p.line(x-25,y-29,x,y+17,"dc77fa",2)
			p.line(x+25,y-29,x,y+17,"dc77fa",2)
	for j in 4:
		p.oval(448,48,85-j*8,57-j*7,["140d2a","63338f","c472fb","140b29"][j])
	p.poly([385,48,425,28,471,28,511,48,471,68,425,68],"f29eff")
	p.oval(448,48,24,22,"85258d")
	p.oval(448,48,8,20,"0e0a1f")
	p.oval(437,40,6,5,"fff7fc")
