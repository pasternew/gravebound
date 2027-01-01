extends SceneTree

const Pixels = preload("res://tools/pixels.gd")
const INK := "100d21"
const LIGHT := "fff0bc"
const BONE := "e2c29e"
const DIM := "8e6864"
const GOLD := "edac55"
const STEEL := "596181"
const PALE := "b0bfd0"
const MAGIC := "76ffe1"
var p: Pixels
var gait := 0.0
var bob := 0.0
var prep := 0.0
var strike := 0.0
var wave := 0.0
var slump := 0.0

const BARK := "77413d"
const RIND := "362134"
const SUN := "ca8051"
const NEEDLE := "15454a"
const MOSS := "357263"
const LEAF := "8bb16b"
const ACID := "e3ff7e"
const BLOOM := "bd3659"
const ROSE := "ff8264"

var cycle := 0.0
var flap := 0.0
var charge := 0.0

func _initialize() -> void:
	var atlas := Pixels.new(96*24,96*12)
	var preview := Pixels.new(96*6,96*6)
	preview.img.fill(Color("273048"))
	for k in 6:
		for state in 6:
			for i in 8:
				p = Pixels.new(96,96)
				var t := i/7.0
				cycle = i*TAU/8
				wave = sin(cycle)
				flap = cos(cycle*2)
				gait = wave if state==1 else 0
				# Damage resolves on entry to ATTACK. The rest of the row is follow-through.
				prep = smoothstep(0,1,t) if state==2 else 0
				strike = 1.0-smoothstep(0,0.95,t) if state==3 else 0
				charge = 1.0-t if k==1 and state==3 else 0
				slump = t*t if state==4 else (pow(1-t,2) if state==5 else 0)
				bob = roundf(wave-absf(gait)*2+prep*2-strike*2)
				var x := 48+strike*4-prep*3-5*slump
				var y := 79+bob+maxf(0,wave)*int(state==0)
				match k:
					0: fungus(x,y-16+slump*15)
					1: boar(x,y-12+slump*11)
					2: oak(x,y-24+slump*21,false)
					3: wasp(x,y-22+slump*20)
					4: lily(x,y-25+slump*22)
					5: oak(x,y-37+slump*35,true)
				if state in [4,5]:
					for n in 9:
						var u := x+sin(n*2.4)*(11+slump*16)
						var v := 76-(1.0-slump)*(8+n*4)
						p.line(u,v,u+wave*2,v-2,LEAF if n%3 else BLOOM)
				var bounds := p.img.get_used_rect()
				if not bounds.has_area() or bounds.position.x<=0 or bounds.end.x>=96 or bounds.position.y<=0:
					push_error("Clipped woodland sprite %d/%d/%d"%[k,state,i])
					quit(1)
					return
				var clip := 85-roundi(8*slump)
				var rect := Rect2i(0,0,96,clip)
				atlas.img.blit_rect(p.img,rect,Vector2i((state%3*8+i)*96,(k*2+state/3)*96))
				if i==[0,2,7,0,5,4][state]:
					preview.img.blend_rect(p.img,rect,Vector2i(state*96,k*96))
	atlas.save("res://art/grove.png")
	preview.img.resize(1152,1152,Image.INTERPOLATE_NEAREST)
	preview.save("res://captures/grove.png")
	print("Grove: 288 frames")
	quit()

func branch(x,y,u,v,r:int) -> void:
	p.line(x,y,u,v,INK,r+3)
	p.line(x,y,u,v,RIND,r+1)
	p.line(x-1,y-1,u-1,v-1,BARK,r-1)
	p.line(x-1,y-2,u-1,v-2,SUN,maxi(1,r/4))

func leaf(x,y,dx,dy,pink := false) -> void:
	var mid := Vector2(x+dx/2.0,y+dy/2.0)
	var n := Vector2(dx,dy).normalized().orthogonal()*3
	var tip := Vector2(x+dx,y+dy)
	p.poly([x,y,mid.x+n.x,mid.y+n.y,tip.x,tip.y,mid.x-n.x,mid.y-n.y],INK)
	p.line(x,y,mid.x,mid.y,"8f2353" if pink else NEEDLE,4)
	p.line(mid.x,mid.y,tip.x,tip.y,BLOOM if pink else MOSS,3)
	p.line(mid.x,mid.y-1,tip.x,tip.y-1,ROSE if pink else LEAF)

func eye(x,y,r:int,c:String) -> void:
	p.oval(x,y,r+2,r+1,INK)
	p.oval(x,y,r,r,c)
	p.dot(x,y-1,"ffffff")

func fungus(x,y) -> void:
	for s in [-1,1]:
		var fx: float = x+s*5+gait*s*4
		var fy: float = 78-maxf(0,s*gait)*5
		branch(x+s*3,y+5,fx,fy,3)
		p.line(fx,fy,fx+4,fy,INK,3)
		p.line(fx,fy-1,fx+3,fy-1,BONE)
		branch(x+s*3,y+4,x+s*10-strike*4,y+7-prep*6,3)
	# Tattered ruff and glowing spore sac.
	p.oval(x,y+4,8,9,INK)
	for i in range(-3,4):
		p.line(x+i,y+4,x+i*3,y+12-abs(i)+sin(i+cycle)*2,NEEDLE if i%2 else MOSS,2)
	p.oval(x,y+5,7,4,RIND)
	p.oval(x,y+4,6,3,BARK)
	p.box(x-2,y+4,4,2,GOLD)
	p.box(x,y+4,1,2,LIGHT)
	var hx: float = x-9+strike*25
	var hy: float = y+7-prep*14+strike*3
	branch(x-5,y+5,hx,hy,3)
	var edge := Vector2(1+strike*14-prep*12,-13+strike*11)
	var h := Vector2(hx,hy)
	p.line(hx,hy,hx+edge.x,hy+edge.y,INK,5)
	p.line(hx,hy,hx+edge.x,hy+edge.y,DIM,2)
	h += edge
	p.poly([h.x-4,h.y+2,h.x-3,h.y-6,h.x+5,h.y-9,h.x+9,h.y-6,h.x+2,h.y-4,h.x+2,h.y+2],INK)
	p.line(h.x-1,h.y,h.x-1,h.y-5,STEEL,3)
	p.line(h.x-1,h.y-5,h.x+5,h.y-8,PALE,2)
	p.line(h.x+5,h.y-8,h.x+8,h.y-6,LIGHT)
	p.oval(x+1,y,7,6,INK)
	for s in [-1,1]:
		p.line(x+2+s*2,y+1,x+2+s*5,y,ACID,2)
		p.dot(x+2+s*3,y,LIGHT)
		p.box(x+s*2,y+3,1,2,BONE)
	# Layered cap and pendant gills.
	p.oval(x,y-6,15,6,INK)
	p.oval(x,y-6,14,5,RIND)
	for j in range(-12,13,3):
		p.line(x+j*0.55,y-8,x+j,y-2-abs(j)/5,ROSE)
	p.oval(x-1,y-11,12,8,INK)
	p.oval(x-1,y-11,11,7,"68203e")
	p.oval(x-4,y-12,8,5,"ae2d41")
	p.oval(x-5,y-14,5,3,"e0513d")
	for j in range(-13,14):
		var dy: float = y-6+sin(j*0.6+wave*0.35)
		p.line(x+j,y-9,x+j,dy,"8a203a" if j>3 else "c73640")
		p.dot(x+j,dy,ROSE)
	for pos in [[-10,-10],[-6,-15],[-2,-11],[2,-16],[6,-10],[9,-7]]:
		p.oval(x+pos[0],y+pos[1],1,1,BONE)
		p.dot(x+pos[0],y+pos[1]-1,LIGHT)
	leaf(x-4,y-17,-7+wave*2,-5)
	leaf(x-4,y-17,4+wave,-6)

func boar(x,y) -> void:
	y += prep*2-charge*2
	for i in 4:
		var b := 1 if i%2 else -1
		var phase := gait*b if not charge else cos(cycle+i*2)
		var fx: float = x+(8 if i>1 else -9)+phase*6
		var fy := 79-maxf(0,phase)*5
		branch(fx-phase*5,y,fx,fy,3)
		p.line(fx,fy,fx+3,fy,INK,3)
		p.line(fx,fy-1,fx+2,fy-1,DIM)
	p.oval(x-1,y,16,9,INK)
	p.oval(x-2,y,14,7,NEEDLE)
	p.oval(x+4,y-4,10,7,INK)
	for j in 9:
		var u: float = x+9-j*2.4
		var v: float = y-10+j*0.7
		leaf(u,v+3,-5-j*0.55,-7+j*0.45+sin(cycle+j*0.35)*2)
		p.line(u,v+2,u-3,v+7,NEEDLE,4)
		p.line(u,v+3,u-2,v+6,MOSS)
	for s in range(4):
		p.line(x-10+s*4,y-1,x-8+s*4,y+5-abs(s-2),INK,3)
		p.line(x-11+s*4,y-1,x-9+s*4,y+4-abs(s-2),DIM)
	var h: float = x+10+charge*6
	var v: float = y-2+prep*6-strike*2
	p.poly([h-9,v-6,h-12,v-14,h,v-10,h+6,v-5,h+12,v+1,h+11,v+8,h-5,v+8,h-9,v+3],INK)
	p.poly([h-7,v-5,h-9,v-11,h,v-8,h+6,v-2,h+10,v+3,h+8,v+5,h-4,v+5],BARK)
	p.line(h-6,v-7,h+1,v-6,BONE,2)
	p.line(h+1,v-6,h+9,v+1,DIM,3)
	p.line(h+2,v-6,h+9,v+1,BONE)
	p.box(h+8,v,5,6,INK)
	p.box(h+8,v+1,4,2,SUN)
	eye(h,v-2,2,BLOOM)
	p.line(h-3,v-5,h+2,v-4,LIGHT)
	p.line(h-4,v-5,h-8,v-9,SUN)
	for j in [-2,9]:
		var u: float = h-3+j
		p.line(u,v+5,u+4,v+3,INK,5)
		p.line(u+4,v+3,u+5,v-2,INK,4)
		p.line(u,v+5,u+4,v+3,BONE,3)
		p.line(u+4,v+3,u+5,v-2,LIGHT,2)
		p.line(u+5,v-3,u+7,v-6,INK,3)
		p.line(u+5,v-3,u+7,v-6,LIGHT)

func wasp(x,y) -> void:
	y += wave*3-prep*2
	for s in [-1,1]:
		var u: float = x-15+s*11
		var v: float = y-17+s*flap*8
		var tip := Vector2(u-6,v-3)
		var wing := [x-3,y,u-8,v+3,tip.x,tip.y,u+2,v-5,u+6,v+1]
		p.poly(wing,INK)
		p.poly([x-3,y-2,u-6,v+3,tip.x+1,tip.y+1,u+1,v-4,u+5,v+1],Color("7891b1cc"))
		p.line(u+1,v-4,tip.x,tip.y,PALE)
		for j in 3:
			p.line(x-3,y,u-6+j*5,v+2,"4b577f")
		p.line(u-5,v+1,u+3,v-1,MAGIC)
		for j in 2:
			var leg: float = x+s*(3+j*5)
			branch(leg,y+2,leg-3,y+9+wave*2,2)
			p.line(leg-3,y+8+wave*2,leg+1,y+13+wave*2,BONE)
	p.oval(x-6,y,10,7,INK)
	p.oval(x-6,y,9,6,"a65935")
	p.oval(x-6,y-2,8,3,GOLD)
	for i in range(-10,-2,4):
		p.line(x+i,y-5,x+i-2,y+5,RIND,2)
	p.oval(x+4,y-2,8,8,INK)
	p.oval(x+4,y-3,7,6,"954457")
	p.line(x+1,y-6,x-3,y-13,INK,3)
	p.line(x+2,y-5,x-2,y-12,GOLD)
	p.line(x+5,y-7,x+10,y-14,INK,3)
	p.line(x+6,y-7,x+11,y-14,BONE)
	eye(x+7,y-3,3,ACID)
	p.line(x+1,y-8,x+6,y-6,SUN,2)
	p.line(x,y-7,x+2,y-1,INK,2)
	for j in 3:
		p.box(x+3+j*3,y+1,1,3,BONE)
	branch(x+6,y+3,x+18+strike*6,y+6,3)
	p.line(x+10,y+2,x+19+strike*6,y+5,LIGHT)
	for j in 3:
		p.line(x+13+j*3,y+4,x+10+j*3,y+1,BONE)
	p.line(x+17,y+5,x+24+strike*6,y+6,ACID)

func lily(x,y) -> void:
	for s in [-1,1]:
		branch(x,y+3,x+s*6,77,5)
		leaf(x,y+10,s*13,-7+wave*2)
		leaf(x,y+15,s*10,4)
		var u: float = x+s*(13+strike*6)
		var v: float = y+9-prep*12
		branch(x,y+9,u,v,2)
		for j in 3:
			p.line(u,v,u+s*(5-j*3),v-5+j,LEAF)
	for i in 10:
		var a := i*TAU/10+wave*0.13+prep*0.5
		var r := 14+strike*5-prep*3+sin(cycle+i*1.4)*2
		var tip := Vector2(x+cos(a)*r,y+sin(a)*r)
		var n := Vector2.from_angle(a).orthogonal()*4
		var mid := Vector2(x,y).lerp(tip,0.65)
		p.poly([x,y,mid.x+n.x,mid.y+n.y,tip.x,tip.y,mid.x-n.x,mid.y-n.y],INK)
		p.line(x,y,mid.x,mid.y,"732045",5)
		p.line(mid.x,mid.y,tip.x,tip.y,BLOOM,3)
		p.line(mid.x,mid.y,tip.x,tip.y,ROSE)
		p.dot(tip.x,tip.y,LIGHT)
	p.oval(x,y,9,9,INK)
	p.oval(x,y-1,7,7,"693261")
	for s in [-1,1]:
		p.line(x+s*7,y-4,x+s*2,y-7,BLOOM,2)
		for j in 3:
			p.line(x+s*(1+j*2),y+6,x+s*(1+j*2),y+3+j,BONE)
	eye(x+1,y-1,4,ACID)
	p.line(x+1,y-4,x+1,y+2,INK,2)
	p.dot(x+2,y-3,LIGHT)

func oak(x,y,big:bool) -> void:
	var size := 1.6 if big else 1.0
	for s in [-1,1]:
		var fx: float = x+s*(10+gait*5)*size
		var fy: float = 78-maxf(0,s*gait)*6
		branch(x+s*4,y+5,fx,fy,roundi(size*6))
		for toe in [-1,1]:
			branch(fx,fy-4,fx+toe*7,fy+1,3)
		var hx: float = x+s*(18+prep*1.5)*size+strike*4
		var hy: float = y+(7-prep*25+s*wave*2+strike*9)*size
		var elbow: float = x+s*15*size
		var lift: float = y+(2-prep*9+strike*7)*size
		branch(x+s*8*size,y-4*size,elbow,lift,roundi(size*6))
		branch(elbow,lift,hx,hy,roundi(size*7))
		for ridge in [-2,2]:
			p.line(elbow+ridge,lift,hx+ridge,hy-1,RIND)
			p.line(elbow+ridge-1,lift,hx+ridge-1,hy-1,SUN)
		if big:
			p.line(elbow-5,lift-2,elbow+5,lift-3,INK,4)
			p.line(elbow-5,lift-3,elbow+5,lift-4,GOLD,2)
			p.dot(elbow,lift-4,LIGHT)
		p.oval(hx,hy,6,6,INK)
		p.oval(hx,hy,5,5,BARK)
		for f in 3:
			var tip: float = hx+f*4-4+strike*2
			branch(hx+f*3-3,hy,tip,hy+6+f%2*3,3)
			p.line(tip,hy+6+f%2*3,tip+1,hy+9+f%2*3,BONE)
		p.line(hx-5,hy-2,hx+4,hy-2,GOLD,2)
		p.dot(hx,hy-2,LIGHT)
		for f in 4:
			leaf(x+s*8*size,y-4*size,s*(6+f*3),-10+f*3+wave)
		if big:
			branch(x+s*9,y-11,x+s*27,y-22,6)
			branch(x+s*27,y-22,x+s*31,y-33+wave,3)
			branch(x+s*21,y-18,x+s*19,y-32,3)
			branch(x+s*27,y-22,x+s*37,y-24,3)
			for j in range(3):
				leaf(x+s*26,y-25,s*(4+j*3),-10+j*2+wave)
			for k in 3:
				var a: float = x+s*(24+k*4)
				var b: float = y-17+k*2+wave
				p.line(a,y-22,a+wave*2,b,NEEDLE,2)
				p.dot(a+wave*2,b,LEAF)
			gem(x+s*24,y-18,3,MAGIC)
			p.line(x+s*24,y-14,x+s*24+wave,y-7,GOLD)
			p.line(x+s*24+wave,y-7,x+s*24+wave,y-3,LIGHT,2)
	p.oval(x,y,11*size,14*size,INK)
	p.oval(x,y,10*size,13*size,RIND)
	for i in range(-2,3):
		branch(x+i*4*size,y-9*size,x+i*3*size,y+10*size-abs(i)*2,4)
	for s in [-1,1]:
		p.line(x+s*9*size,y-6*size,x+s*2,y-4*size,INK,6)
		p.line(x+s*7*size,y-6*size,x+s*3,y-4*size,ACID if big else MAGIC,3)
		p.line(x+s*6*size,y-6*size,x+s*4,y-5*size,LIGHT)
		for j in 3:
			leaf(x+s*(2+j*2)*size,y-10*size,s*(2+j*3),-9+j*2+wave,big)
		leaf(x+s*8*size,y,s*3,9+wave)
	gem(x,y+5*size,6 if big else 4,BLOOM if big else MAGIC)
	# A split bone mask beneath the bark crown.
	for s in [-1,1]:
		var u: float = x+s*9*size
		p.line(x+s*2,y-8*size,u,y-11*size,INK,5)
		p.line(x+s*2,y-8*size,u,y-11*size,DIM,3)
		p.line(x+s*2,y-9*size,u,y-12*size,BONE)
		p.line(u,y-11*size,u+s*3,y-16*size,BONE,2)
		p.line(u,y-10*size,u-s*3,y-7*size,LIGHT)
		p.line(u-s*2,y-3*size,u-s*5,y+size,BONE,2)
		p.line(x+s*3,y-3*size,x+s*3,y+size,DIM,2)
		for j in 3:
			p.line(x+s*(6+j*3),y+5*size,x+s*(4+j*4),y+11*size+cos(cycle+j)*2,NEEDLE,3)
			p.line(x+s*(6+j*3),y+5*size,x+s*(4+j*4),y+10*size+cos(cycle+j)*2,MOSS)
	p.poly([x-3,y-10*size,x,y-14*size,x+3,y-10*size,x,y+1],BONE)
	p.line(x,y-7*size,x,y-11*size,GOLD,2)
	p.line(x,y-7*size,x,y-3*size,LIGHT)
	if big:
		for s in [-1,1]:
			p.line(x+s*3,y-15,x+s*5,y-26,INK,4)
			p.line(x+s*3,y-15,x+s*5,y-26,GOLD,2)
			p.line(x+s*5,y-26,x,y-31,GOLD)
		gem(x,y-23,4,BLOOM)
		p.dot(x,y-24,LIGHT)

func gem(x,y,r:int,c:String) -> void:
	p.poly([x-r-1,y,x,y-r-2,x+r+1,y,x,y+r+2],INK)
	p.poly([x-r,y,x,y-r,x+r,y,x,y+r],c)
	p.line(x-r,y,x,y-r,LIGHT)
	p.line(x,y+r,x+r,y,RIND)
	p.dot(x,y,LIGHT)
