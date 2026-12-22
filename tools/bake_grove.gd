extends "res://tools/bake_horde.gd"

const BARK := "874333"
const RIND := "492431"
const SUN := "ed8644"
const NEEDLE := "15454a"
const MOSS := "3b9673"
const LEAF := "b3da6b"
const ACID := "e3ff7e"
const BLOOM := "ea427a"
const ROSE := "ff9c91"

func _initialize() -> void:
	var atlas := Pixels.new(96*24,96*12)
	var preview := Pixels.new(96*6,96*6)
	preview.img.fill(Color("273048"))
	for k in 6:
		for state in 6:
			for i in 8:
				p = Pixels.new(96,96)
				var t := i/7.0
				wave = sin(i*TAU/8)
				gait = wave if state==1 else 0
				prep = t if state==2 else (1-t*3 if state==3 and i<3 else 0)
				strike = sin(t*PI) if state==3 else 0
				slump = t if state==4 else (1-t if state==5 else 0)
				bob = roundf(wave-absf(gait)*2+prep*2-strike*3)
				var x := 48+strike*5-prep*3
				var y := 79+bob
				match k:
					0: fungus(x,y-16+slump*15)
					1: fox(x,y-12+slump*11)
					2: oak(x,y-24+slump*21,false)
					3: wasp(x,y-22+slump*20)
					4: lily(x,y-25+slump*22)
					5: oak(x,y-37+slump*35,true)
				var clip := 84-roundi(8*slump)
				var rect := Rect2i(0,0,96,clip)
				atlas.img.blit_rect(p.img,rect,Vector2i((state%3*8+i)*96,(k*2+state/3)*96))
				if i==4:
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
		branch(x+s*3,y+6,x+s*(4+gait*4),78-maxf(0,s*gait)*4,4)
		branch(x+s*3,y+4,x+s*10+strike*8,y+7-prep*10,3)
	p.oval(x,y+3,7,9,INK)
	p.oval(x,y+3,6,8,"e3ac68")
	p.oval(x+2,y,5,5,RIND)
	for s in [-1,1]:
		eye(x+2+s*3,y+1,1,ACID)
	p.oval(x,y-6,13,5,INK)
	p.oval(x,y-6,12,4,ROSE)
	p.oval(x,y-10,11,8,INK)
	p.oval(x,y-10,10,7,"a82045")
	p.oval(x-2,y-12,7,5,"f24745")
	p.box(x-10,y-9,21,3,"df3342")
	for k in [-7,0,7]:
		p.oval(x+k,y-14+abs(k)*0.55,2,1,LIGHT)
	leaf(x-4,y-15,-6+wave*2,-6)

func fox(x,y) -> void:
	for s in [-1,1]:
		branch(x+s*7,y,x+s*9+gait*5*s,79-maxf(0,s*gait)*5,3)
	for j in 3:
		leaf(x-8,y,-12-j*2,-4-j*5+wave*3)
	p.oval(x,y,13,7,INK)
	p.oval(x,y-1,12,5,"387679")
	p.oval(x-1,y-3,9,3,"78c19c")
	for j in range(3):
		leaf(x-j*4,y-4,-6,-5-j)
	var h: float = x+10+strike*5
	p.poly([h-8,y,h-8,y-15,h,y-9,h+5,y-14,h+6,y-5,h+12,y-2,h+4,y+3,h-4,y+3],INK)
	p.poly([h-6,y-1,h-7,y-12,h,y-7,h+4,y-11,h+5,y-4,h+10,y-2,h+3,y+1],LIGHT)
	eye(h+2,y-4,2,BLOOM)
	p.line(h+6,y+1,h+5,y+4,LIGHT,2)

func wasp(x,y) -> void:
	for s in [-1,1]:
		var u: float = x-11+s*6
		var v: float = y-12-s*wave*6
		p.oval(u,v,6,8,INK)
		p.oval(u,v,5,7,"82b2be")
		p.line(u-1,v-6,x-3,y,LIGHT)
		branch(x+s*4,y+3,x+s*8,y+10+wave*2,2)
	p.oval(x-6,y,10,7,INK)
	p.oval(x-6,y,9,6,GOLD)
	for i in range(-10,-2,4):
		p.line(x+i,y-5,x+i-2,y+5,RIND,2)
	p.oval(x+4,y-2,8,8,INK)
	p.oval(x+4,y-3,7,6,"954457")
	eye(x+7,y-3,3,ACID)
	branch(x+6,y+3,x+18+strike*6,y+6,3)
	p.line(x+10,y+2,x+19+strike*6,y+5,LIGHT)

func lily(x,y) -> void:
	for s in [-1,1]:
		branch(x,y+3,x+s*6,77,5)
		leaf(x,y+10,s*13,-7+wave*2)
		leaf(x,y+15,s*10,4)
	for i in 8:
		var a := i*TAU/8+wave*0.15
		leaf(x,y,cos(a)*(13+strike*6),sin(a)*(14+strike*5),true)
	p.oval(x,y,8,9,INK)
	p.oval(x,y-1,6,7,"693261")
	eye(x+1,y-1,4,ACID)
	p.line(x+1,y-3,x+1,y+1,INK,2)

func oak(x,y,big:bool) -> void:
	var size := 1.6 if big else 1.0
	for s in [-1,1]:
		var fx: float = x+s*(10+gait*5)*size
		var fy: float = 78-maxf(0,s*gait)*6
		branch(x+s*4,y+5,fx,fy,roundi(size*6))
		for toe in [-1,1]:
			branch(fx,fy-4,fx+toe*7,fy+1,3)
		var hx: float = x+s*19*size+strike*5
		var hy: float = y+(8-prep*21+s*wave*2)*size
		branch(x+s*8*size,y-4*size,hx,hy,roundi(size*7))
		for f in 3:
			branch(hx+f*3-3,hy,hx+f*4-4,hy+7+f%2*4,3)
		for f in 4:
			leaf(x+s*8*size,y-4*size,s*(6+f*3),-10+f*3+wave)
		if big:
			branch(x+s*9,y-11,x+s*27,y-22,6)
			branch(x+s*27,y-22,x+s*31,y-33+wave,3)
			branch(x+s*21,y-18,x+s*19,y-32,3)
			branch(x+s*27,y-22,x+s*37,y-24,3)
			for j in range(3):
				leaf(x+s*26,y-25,s*(4+j*3),-10+j*2+wave)
			gem(x+s*24,y-18,3,MAGIC)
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
	p.line(x,y-7*size,x,y-11*size,GOLD,2)
