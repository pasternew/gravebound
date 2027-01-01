extends SceneTree

const Pixels = preload("res://tools/pixels.gd")
const INK := "0d091a"
const BONE := "ffedbb"
const PALETTES := [
	["241324","502131","87383a","bc5a36","e59848","ffcf71","fff5cc"],
	["141125","272039","413451","525073","47918a","6af7bd","eeffcd"],
	["111533","232657","374e85","4f81be","75c6e9","affaff","faffff"],
	["1a1021","382034","643039","993d32","ee6038","ffba49","fff2ab"],
	["170e2b","34163d","572473","8543ae","bc6edf","ef9aff","fff3df"]
]
var p
var c: Array
var beat: float
var coil: float
var hit: float
var breath: int
var stride: float
var sway: int

func _initialize() -> void:
	var atlas := Pixels.new(128*16,112*15)
	for z in 5:
		c = PALETTES[z]
		for i in 48:
			var bank := i/8
			var f := i%8
			var t := f/7.0
			beat = TAU*f/8
			coil = t*t if bank==2 else 0.0
			hit = pow(1-t,2) if bank==3 else 0.0
			stride = sin(beat) if bank==1 else 0.0
			var fall := t*t if bank==4 else (pow(1-t,2) if bank==5 else 0.0)
			breath = roundi(sin(beat)*2+absf(stride)*2-coil*6+hit*8+fall*17)
			sway = roundi(2*stride+hit*6-coil*3)
			p = Pixels.new(128,112)
			match z:
				0: bell()
				1: widow()
				2: glacier()
				3: marshal()
				4: eclipse()
			if fall>0:
				# Dissolve upwards from the hem in individual flakes.
				for x in 128:
					var edge := 102-roundi(95*fall)+x*13%11
					for y in range(edge,112):
						p.dot(x,y,Color.TRANSPARENT)
					if x%3==0 and x>20 and x<108 and edge>14:
						p.dot(x,edge-3-x%7,c[5])
			var used: Rect2i = p.img.get_used_rect()
			if used.position.x<=0 or used.end.x>=128 or used.position.y<=0:
				push_error(str([z,i,used]))
				quit(1)
				return
			atlas.img.blit_rect(p.img,Rect2i(0,0,128,112),Vector2i(i%16*128,(z*3+i/16)*112))
	atlas.save("res://art/lords.png")
	print("Baked 240 lord frames")
	quit()

func plate(x:int,y:int,w:int,h:int) -> void:
	p.oval(x,y,w+1,h+1,INK)
	p.oval(x,y,w,h,c[1])
	p.oval(x-1,y-1,w-1,h-1,c[2])
	p.oval(x-2,y-2,w-3,h-3,c[3])
	p.line(x-w+2,y-2,x-2,y-h,c[4])
	p.box(x-3,y-h,3,1,c[5])
	p.dot(x-w+2,y-1,c[6])
	p.line(x+2,y+h-1,x+w-1,y+2,c[0])

func shard(x:int,y:int,u:int,v:int,w:int) -> void:
	p.poly([x-w-2,y,u,v-2,x+w+2,y,x,y+5],INK)
	p.poly([x-w,y,u,v,x+w,y,x,y+3],c[2])
	p.poly([x-w,y,u,v,x,y-2],c[4])
	p.line(x-w,y,u,v,c[5])
	p.line(x,y,u,v,c[3])
	p.box(u,v,1,3,c[6])

func jewel(x:int,y:int,r:int) -> void:
	for i in range(-r,r+1):
		var w := r-absi(i)
		p.box(x-w-1,y+i,2*w+3,1,INK)
		p.box(x-w,y+i,2*w+1,1,c[4])
		p.box(x-w,y+i,w+1,1,c[5])
	p.box(x-1,y-2,2,3,c[6])

func chain(x:int,y:int,u:int,v:int) -> void:
	p.line(x,y,u,v,INK,3)
	var n := maxi(1,int(Vector2(x-u,y-v).length()/4))
	for i in n:
		var a := lerpf(x,u,float(i)/n)
		var b := lerpf(y,v,float(i)/n)
		p.box(a-1,b,3,2,"915951")
		p.dot(a-1,b,BONE)

func bell() -> void:
	var x := 64+sway
	var y := 47+breath
	for s: int in [-1,1]:
		var u := x+s*roundi(36+sin(beat)*3+hit*7)
		var v := y+roundi(12+sin(beat+s)*5-coil*17)
		chain(x+10*s,y-9,u,v)
		plate(u,v,6,7)
		p.box(u-3,v+3,7,9,INK)
		p.box(u-7,v+5,15,4,INK)
		p.box(u-6,v+6,13,2,c[4])
		p.dot(u,v+10,c[5])
		# Torn cassock and peaked side turrets.
		for i in 5:
			var a := x+s*(8+3*i)
			var b := 92-i%3*4+roundi(sin(beat+i)*3)
			p.poly([x,y,a+s*6,b-6,a,b,a-s*7,b-9],INK)
			p.line(a,y+17,a,b-7,c[2],3)
		shard(x+s*13,y-6,x+s*17,y-28,5)
	plate(x,y-14,9,10)
	p.box(x-1,y-34,3,15,c[4])
	p.box(x-5,y-31,11,3,c[5])
	p.box(x,y-34,1,12,BONE)
	# Fluted bronze bell with broken ribs and suspended clapper.
	plate(x+roundi(sin(beat)*7),y+32,5,6)
	for j in 41:
		var w := 11+roundi(pow(j/40.0,3)*13)
		var b := y-11+j
		p.box(x-w-2,b,2*w+5,1,INK)
		for k in range(-w,w+1):
			var d := float(k)/w
			var tone := 1+int(3*(1-absf(d+0.35)))
			if j in [1,5,31,36,40]:
				tone += 2
			if j in [3,6,32,37]:
				tone -= 2
			p.dot(x+k,b,c[clampi(tone,0,6)])
	for s: int in [-1,1]:
		p.line(x+s*8,y-4,x+s*13,y+18,c[1],3)
		p.line(x+s*8,y-4,x+s*13,y+18,c[5])
		for i in 3:
			p.box(x+s*(4+i*5),y+22,2,2,BONE)
	p.oval(x,y+4,8,10,INK)
	for s: int in [-1,1]:
		p.line(x+s*2,y+4,x+s*6,y+1,c[4],3)
		p.line(x+s*2,y+4,x+s*5,y+2,c[6])
	jewel(x,y+14,4)

func widow() -> void:
	var x := 64+sway
	var y := 62+breath
	plate(x,y-19,20,23)
	for s: int in [-1,1]:
		for j in 3:
			p.line(x,y-28+j*6,x+s*12,y-34+j*6,c[0],4)
			p.line(x,y-28+j*6,x+s*12,y-34+j*6,c[4])
		for i in 4:
			var lift := sin(beat+i*2+s)*3+stride*(5 if i%2 else -5)
			var a := x+s*(26+i*6)
			var b := y-33+12*i+roundi(lift-coil*9)
			var u := 64+s*(54-i*6)+roundi(stride*4)
			var v := 72+i*7+roundi(minf(lift,0)-coil*5)
			p.line(x+s*8,y+i*3-7,a,b,INK,9)
			p.line(x+s*8,y+i*3-8,a,b,c[2],5)
			p.line(x+s*8,y+i*3-10,a,b-2,c[4])
			p.poly([a-5,b,a+5,b,u,v],INK)
			p.line(a,b,u,v,INK,3)
			p.line(a-s*2,b,u,v-4,c[3])
			plate(a,b,4,5)
			p.dot(a,b-2,c[6])
			p.line(a,b+3,a-s*6,b+9,c[1],2)
	plate(x,y,18,15)
	for s: int in [-1,1]:
		for j in 3:
			var a := x+s*(4+j*5)
			var b := y-j*3
			p.oval(a,b,4-j,4-j,INK)
			p.oval(a,b,3-j,3-j,c[5])
			p.dot(a-1,b-1,c[6])
		var u := x+s*roundi(5+coil*8)
		p.poly([x+s*13,y+4,x+s*15,y+16,u,y+24,x+s*5,y+6],INK)
		p.poly([x+s*12,y+7,x+s*12,y+15,u,y+22,x+s*7,y+9],BONE)
		p.line(x+s*11,y+8,u,y+20,c[4])
		shard(x+s*9,y-10,x+s*14,y-23,3)
	jewel(x,y-14,5)

func glacier() -> void:
	var x := 64+sway
	var y := 50+breath
	for s: int in [-1,1]:
		for i in 5:
			shard(x+s*(6+i*4),y+7,x+s*(8+i*8),y-32+i*6+roundi(sin(beat+i)*3),7)
		plate(x+s*13,83+roundi(stride*5*s),9,8)
		var u := x+s*34
		var v := y+roundi(20-coil*30+stride*s*6)
		plate(u-s*8,y+1,12,11)
		plate(u,v,12,13)
		for i in 4:
			p.line(u-9+i*5,v+1,u-9+i*5,v+8,c[1],2)
			p.box(u-8+i*5,v,3,3,c[5])
		shard(u,y-4,u+s*9,y-17,5)
	plate(x,y+10,20,19)
	for i in 4:
		var u := x-12+i*8
		shard(u,y+19,u+3,y+35-i%2*6,4)
	plate(x,y-6,15,14)
	p.oval(x,y-4,12,7,c[0])
	for s: int in [-1,1]:
		p.line(x+s*3,y-4,x+s*10,y-7,c[5],4)
		p.line(x+s*4,y-4,x+s*9,y-6,c[6])
		for i in 3:
			shard(x+s*i*5,y+3,x+s*i*4,y+22-i*4,4)
	jewel(x,y-13,5)

func marshal() -> void:
	var x := 64+sway
	var y := 46+breath
	for s: int in [-1,1]:
		plate(x+s*12,81+roundi(stride*s*6),9,9)
		p.poly([x,y-5,x+s*24,y+5,x+s*30,90,x,80],c[0])
		p.line(x+s*18,y+6,x+s*29,89,c[3],2)
	plate(x,y+13,20,18)
	for s: int in [-1,1]:
		for j in 4:
			p.line(x+s*3,y+11+j*5,x+s*16,y+6+j*4,INK,4)
			p.line(x+s*3,y+10+j*5,x+s*16,y+5+j*4,c[4])
		plate(x+s*21,y,12,11)
		for i in 3:
			shard(x+s*(14+i*6),y-5,x+s*(14+i*8),y-18+i*3,3)
		var a := x+s*roundi(32+hit*5)
		var b := y+roundi(17-coil*16+stride*s*4)
		p.line(a,b+12,a,b-25,INK,6)
		p.line(a,b+11,a,b-25,c[3],3)
		plate(a,b,7,7)
		var h := b-21+roundi(hit*23)
		p.box(a-13,h-9,27,18,INK)
		for j in 4:
			p.box(a-11+j*6,h-7,5,14,c[2])
			p.box(a-10+j*6,h-7,3,10,c[4])
			p.box(a-10+j*6,h-7,3,2,c[6])
		for side: int in [-1,1]:
			var edge := a+side*11
			p.box(edge-1,h-8,3,16,c[1])
			p.line(edge,h-6,edge,h+4,"957276")
			p.dot(edge,h-6,BONE)
			p.line(a,h+6,edge,h+2,c[1],2)
			p.box(edge-1,h-9,3,2,c[5])
		p.box(a-9,h-2,19,5,c[0])
		jewel(a,h,5)
	plate(x,y-7,12,13)
	for s: int in [-1,1]:
		p.line(x+s*2,y-5,x+s*10,y-9,INK,6)
		p.line(x+s*2,y-5,x+s*9,y-8,c[5],2)
		shard(x+s*8,y-15,x+s*16,y-32,4)
		p.box(x+s*4,y,2,6,INK)
	jewel(x,y+13,6)
	for s: int in [-1,1]:
		for j in 4:
			var a := x+s*(j+1)*2
			p.box(a,y-2,1,8-j,c[0])
			p.dot(a,y-j,c[5])
		p.line(x+s*3,y-16,x+s*10,y-11,c[5])
		p.line(x+s*4,y-15,x+s*11,y-10,"9b6660")
		for j in 3:
			var b := x+s*(5+5*j)
			p.line(b,y+23-j,b+s*2,y+32-j,c[0],4)
			p.line(b,y+23-j,b+s*2,y+30-j,c[3])
			p.dot(b,y+25-j,c[5])
	jewel(x,y-13,3)

func eclipse() -> void:
	var x := 64+sway
	var y := 48+breath
	for s: int in [-1,1]:
		for i in 7:
			var a := x+s*(17+i*5)
			var b := y+roundi(sin(beat+i)*4-i*5+hit*30)
			p.poly([x,y-9,a,b-4,a-s*6,b+14,x,y+19],INK)
			p.line(x+s*10,y+10,a,b,c[2],4)
			p.line(x+s*11,y+8,a,b,c[4])
			p.dot(a,b,c[6])
		for i in 4:
			var a := x+s*(8+i*5)
			var b := y+roundi(sin(beat+i)*5+34-i*3)
			p.poly([x,y,a+s*5,y+8,a,b,a-s*6,b-9],c[0])
			p.line(a+s*4,y+12,a,b,c[3])
		for i in 5:
			var a := beat+PI*i/5
			jewel(x+s*roundi(36*cos(a)),y+s*roundi(32*sin(a)),3)
	plate(x,y,23,23)
	p.oval(x,y,20,20,INK)
	for i in 36:
		var a := TAU*i/36+beat/9
		var q := Vector2.from_angle(a)
		p.line(x+q.x*19,y+q.y*19,x+q.x*22,y+q.y*22,c[1])
		p.dot(x+q.x*21,y+q.y*21,c[5] if i%3==0 else c[3])
	for s: int in [-1,1]:
		for i in 3:
			var a := x+s*(22+i*4)
			var b := y+roundi(sin(beat+s+i)*4+20-i*4)
			chain(a,b-14,a+s*4,b+4)
			jewel(a+s*4,b+5,2)
	for j in range(-18,19):
		var h := roundi((1-absf(j)/18)*11*(1-0.75*coil))
		p.box(x+j,y-h,1,h*2+1,c[5])
		if h>3:
			p.box(x+j,y-h+2,1,h*2-3,c[6])
	p.oval(x,y,7,10,c[3])
	for i in 14:
		var a := i*TAU/14
		p.line(x+cos(a)*4,y+sin(a)*6,x+cos(a)*6,y+sin(a)*9,c[4])
	p.oval(x,y,4,10,INK)
	p.box(x-3,y-6,3,4,c[6])
	for s: int in [-1,1]:
		shard(x+s*11,y-16,x+s*16,y-32,4)
	jewel(x,y-23,6)
	jewel(x,y+23,5)
