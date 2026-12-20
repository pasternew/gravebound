extends SceneTree

const Pixels = preload("res://tools/pixels.gd")
const ROCK = ["131529","21243a","323752","494e66","697086","9ba0a1","cec1a8"]
const IRON = ["0d1021","211c33","4c3643","985646","dd9952","ffe090"]
const LEAF = ["190f27","331432","551534","7e203d","a52b49","cf4053","fe7859"]
var p: Pixels

func _initialize() -> void:
	p = Pixels.new(1024,640)
	court()
	p.save("res://art/court.png")
	for i in 6:
		p = Pixels.new(160,160,3469+i*23)
		match i:
			0: grave(80,140)
			1: obelisk(80,140)
			2: lantern(80,140)
			3,4: tree(80,140,1 if i==3 else -1)
			5: tomb(80,140)
		p.save("res://art/prop%d.png" % i)
	print("Baked moon court")
	quit()

func r(a,b) -> int:
	return p.pick(a,b)

func court() -> void:
	var noise = FastNoiseLite.new()
	noise.frequency = 0.031
	noise.fractal_octaves = 4
	var pal = ["0f1428","141b32","18243c","1a2c41","1e3649","24404e","295253","32625e"]
	for y in 640:
		for x in 1024:
			var n = noise.get_noise_2d(x,y)*2.1 + noise.get_noise_2d(x*0.25,y*0.25)*3
			var distance = Vector2((x-512)*0.7,y-320).length()
			var tone = 4.8 + n + r(-5,5)*0.065 - distance/95
			p.dot(x,y,pal[clampi(int(tone),0,7)])
	for i in 10800:
		var x = r(0,1023)
		var y = r(0,639)
		var c = p.img.get_pixel(x,y)
		p.oval(x,y,r(1,5),r(0,2),c.lightened(0.026) if i%2 else c.darkened(0.12))
		if i%6 == 0:
			grass(x,y)
	# Broken paths lead to a circular crypt seal.
	for j in range(-18,19):
		for i in range(-20,21):
			var x = 512+i*24+posmod(j,2)*12
			var y = 320+j*11
			var d = Vector2((x-512)*0.75,y-320).length()
			if (minf(absf(x-512),absf(y-320)*1.5) < r(22,70) or d < 73) and r(1,10)>1:
				stone(x+r(-1,1),y,r(9,12),r(4,6))
	for i in 410:
		var x = r(98,926)
		var y = r(100,553)
		if Vector2(x-512,y-320).length()>122:
			stone(x,y,r(3,8),r(2,4))
	for i in 4:
		ring(99,326-i,"101429")
	ring(98,321,"687987")
	for i in 32:
		var a = i*TAU/32
		var b = a+TAU/32-0.017
		var points = []
		for v in [Vector2(a,97),Vector2(b,97),Vector2(b,79),Vector2(a,79)]:
			points.append_array([512+cos(v.x)*v.y,320+sin(v.x)*v.y*0.68])
		p.poly(points,["374454","323c54","3e495b","29374d"][r(0,3)])
		p.line(points[0],points[1],points[2],points[3],"667582")
		var t = a+0.09
		var x = 512+cos(t)*88
		var y = 320+sin(t)*60
		p.line(x-2,y-2,x+1,y+2,"172237",2)
		p.line(x,y-2,x+2,y,"549092")
		p.dot(x-1,y,"95efcb" if i%2 else "efb366")
	for radius in [77,74,56,52,29]:
		ring(radius,320,"58858a" if radius % 2 == 0 else "111b31")
	for i in 8:
		var a = TAU*i/8
		for side in [-1,1]:
			var u = a + side*0.16
			p.line(512+cos(a)*75,320+sin(a)*51,512+cos(u)*42,320+sin(u)*28,"637572")
			p.line(512+cos(a)*75,320+sin(a)*51,512+cos(u)*61,320+sin(u)*41,"a78b63")
		var x = 512+cos(a)*76
		var y = 320+sin(a)*52
		diamond(x,y,6,IRON[0])
		diamond(x,y,4,IRON[3])
		diamond(x,y,3,"122434")
		diamond(x,y,1,"8cfce6")
	for i in 520:
		var x = r(0,1023)
		var y = r(0,639)
		for j in r(1,7):
			var a = x+r(-18,18)
			var b = y+r(-10,10)
			p.line(a,b,a+r(0,3),b-1,LEAF[r(1,4)])
			if j==1:
				p.dot(a,b-1,LEAF[5])
	for y in [84,564]:
		for x in range(60,970,9):
			var h = r(24,30)
			p.box(x-1,y-h,3,h,IRON[0])
			p.line(x,y-h,x,y-6,IRON[2])
			diamond(x,y-h,3,IRON[0])
			p.dot(x,y-h-2,IRON[4])
		for dy in [0,-5,-19]:
			p.box(60,y+dy,905,4,IRON[0])
			p.box(60,y+dy,905,1,IRON[2])
		for x in range(64,970,64):
			pier(x,y,9,38)
	for x in [80,944]:
		for y in range(80,570,8):
			p.box(x-4,y-22,9,30,IRON[0])
			p.box(x-2,y-24,4,7,IRON[2])
			p.dot(x,y-24,IRON[4])
		for y in range(96,570,48):
			pier(x,y,9,38)
	for i in 190:
		var x = r(-20,1044)
		var y = r(-20,660)
		match i%4:
			0: x = r(0,39)
			1: x = r(985,1024)
			2: y = r(-10,39)
			3: y = r(601,668)
		crown(x,y,r(22,54),r(0,2))

func diamond(x,y,s,c) -> void:
	p.poly([x,y-s-1,x+s,y,x,y+s+1,x-s,y],c)

func ring(radius,y,c) -> void:
	var last = Vector2(512+radius,y)
	for i in range(1,129):
		var next = Vector2(512+cos(i*TAU/128)*radius,y+sin(i*TAU/128)*radius*0.68)
		p.line(last.x,last.y,next.x,next.y,c)
		last = next

func grass(x,y) -> void:
	for j in 4:
		var u = x+r(-5,5)
		var v = y-r(1,5)
		var d = r(-2,2)
		p.line(u,y,u+d,v,"132339")
		p.line(u+1,y-1,u+d+1,v,["214045","30545a","274751"][r(0,2)])
		if r(1,24)==1:
			p.dot(u+d+1,v,"83c8ad")

func stone(x,y,w,h) -> void:
	var tones = ["253145","2a394f","293549","263247","233442","233046"]
	p.oval(x,y+1,w,h,"10182b")
	p.oval(x,y,w,h,tones[r(0,5)])
	p.line(x-w*0.5,y-h+1,x+w*0.3,y-h+1,"3c4958")
	for i in 3:
		p.box(x+r(-w+1,w-1),y+r(-h+1,h-1),2,1,"233043")

func block(x,y,w,h,pal,base = 2) -> void:
	p.box(x-w-1,y-h-1,w*2+3,h+2,pal[0])
	p.box(x-w,y-h,w*2+1,h,pal[base])
	p.box(x-w+1,y-h,3,h,pal[base+1])
	p.box(x+w-4,y-h,5,h,pal[1])
	p.box(x-w,y-h,w*2+1,2,pal[base+1])
	p.box(x-w+2,y-h,w,1,pal[base+2])
	for i in int(w*h*0.045):
		p.box(x+r(-w,w-1),y-r(1,h-1),r(1,2),1,pal[base+r(-1,1)])

func pier(x,y,w,h) -> void:
	block(x,y,w-3,h,ROCK)
	block(x,y,w,6,ROCK)
	block(x,y-h+2,w,5,ROCK)
	block(x,y-h-3,w-3,3,ROCK,3)

func grave(x,y) -> void:
	p.oval(x,y-23,12,12,ROCK[0])
	p.oval(x,y-23,11,11,ROCK[4])
	p.oval(x,y-22,10,10,ROCK[2])
	block(x,y-3,12,21,ROCK)
	p.oval(x,y-22,8,8,ROCK[3])
	p.box(x-8,y-22,17,15,ROCK[3])
	p.box(x-2,y-27,4,12,ROCK[1])
	p.box(x-5,y-24,10,3,ROCK[1])
	p.box(x-1,y-27,1,9,ROCK[5])
	p.box(x-4,y-24,7,1,ROCK[5])
	p.line(x+10,y-26,x+6,y-19,ROCK[1])
	for i in 2:
		p.box(x-5,y-12+i*3,11-i*3,1,ROCK[1])
	block(x,y,16,5,ROCK)
	moss(x,y,15)

func tomb(x,y) -> void:
	for i in 3:
		block(x,y-i*7,31-i*2,8,ROCK)
	block(x,y-21,31,5,ROCK,3)
	for i in range(-1,2):
		diamond(x+16*i,y-13,6,ROCK[0])
		diamond(x+16*i,y-13,4,ROCK[3])
		diamond(x+16*i,y-13,2,IRON[4])
	moss(x,y,30)

func obelisk(x,y) -> void:
	pier(x,y,17,52)
	block(x,y-6,15,6,ROCK)
	block(x,y-12,13,4,ROCK,3)
	p.box(x-9,y-50,19,32,ROCK[1])
	for side in [-1,1]:
		p.line(x+side*7,y-50,x+side*7,y-21,ROCK[3])
		p.line(x+side*7,y-21,x,y-17,ROCK[3])
		p.line(x+side*4,y-56,x+side*18,y-72,IRON[0],4)
		p.line(x+side*4,y-56,x+side*18,y-72,IRON[4])
		p.line(x+side*18,y-72,x+side*17,y-80,IRON[3],2)
	diamond(x,y-65,15,ROCK[0])
	diamond(x,y-66,12,IRON[4])
	diamond(x,y-66,10,IRON[1])
	diamond(x,y-66,7,"237e86")
	diamond(x,y-67,4,"5df3cd")
	diamond(x,y-67,2,"e6ffcb")
	p.line(x,y-45,x,y-25,"367984",2)
	diamond(x,y-39,5,"489c9e")
	diamond(x,y-39,3,ROCK[1])
	p.dot(x,y-39,"87ffe1")
	moss(x,y,17)

func lantern(x,y) -> void:
	block(x,y,9,5,ROCK)
	block(x,y-5,6,4,ROCK)
	block(x,y-8,3,19,IRON)
	block(x,y-24,6,3,IRON,3)
	p.box(x-6,y-44,13,17,IRON[0])
	p.box(x-4,y-44,9,15,"d34428")
	p.box(x-3,y-42,7,12,"ff9531")
	p.box(x-2,y-40,4,9,"fff793")
	p.line(x-5,y-36,x+5,y-36,IRON[2])
	for side in [-1,1]:
		p.line(x+side*4,y-42,x+side*3,y-29,IRON[1])
	block(x,y-43,8,3,IRON,3)
	p.poly([x-9,y-46,x,y-55,x+9,y-46],IRON[0])
	p.line(x-8,y-46,x,y-54,ROCK[4])
	diamond(x,y-55,2,IRON[4])
	moss(x,y,8)

func moss(x,y,w) -> void:
	for j in 3:
		grass(x+r(-w,w),y+1)
	for j in 15:
		p.oval(x+r(-w,1),y-r(2,6),r(1,3),1,["19393d","325655","508069"][r(0,2)])

func tree(x,y,side) -> void:
	for i in 14:
		var dx = r(-36,36)
		var dy = r(-9,6)
		p.poly([x-9,y-26,x+dx,y+dy,x+6,y-9],IRON[0])
		p.line(x+dx,y+dy,x+side*4,y-20,IRON[2],2)
	for i in 11:
		var dx = r(-11,11)
		var k = x+side*8+dx
		p.line(x+dx,y-r(2,16),k,y-46,IRON[0],8)
		p.line(k,y-46,x+dx*4,y-83,IRON[0],7)
		p.line(x+dx,y-9,k,y-52,IRON[r(1,2)],2)
		p.line(k,y-52,x+dx*4,y-83,IRON[1],3)
	for i in 8:
		var a = i*TAU/8
		crown(x+roundi(cos(a)*36),y-75+roundi(sin(a)*17),r(24,34),r(0,1))
	crown(x+side*7,y-103,39,2)
	for i in 4:
		grass(x+r(-25,25),y)

func crown(x,y,w,tone) -> void:
	for j in 17:
		var dx = r(-w,w)
		var a = x+dx
		var b = y+r(-8,8)-j
		var s = r(6,14)
		p.oval(a,b+6,s,s-2,LEAF[tone])
		p.oval(a,b+2,s,s-2,LEAF[tone+1])
		p.oval(a,b,s-1,s-4,LEAF[tone+2])
		for k in 14:
			var u = a+r(-s,s)
			var v = b+r(-s,2)
			p.oval(u,v,r(1,3),r(0,2),LEAF[tone+r(1,3)])
			if k == 1:
				p.line(u,v,u+2,v-1,LEAF[tone+4])
