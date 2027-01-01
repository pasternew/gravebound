extends "res://tools/monster_kit.gd"

const K := "100c1d"
const IV := "fff1c9"
const METAL := ["282035","49334b","926056","e59b51","ffe689"]
const STRAW := ["36182e","773137","ae5531","f2a34a","ffec98"]
const PLAGUE := ["161327","2e1b39","58335a","9e5177","fe9984"]
const BONE := ["2e1d35","5e3d4d","a17466","dbb285","fff1c9"]
const JADE := ["0f1e32","193947","257674","57dea6","daffbd"]
const ICE := ["121632","27386c","387dc0","77defa","e4ffff"]
const CORAL := ["1c1435","482664","854caa","d695f3","ffeaff"]
const LAVA := ["26101e","6d1b2a","ce3826","ff772f","fff082"]
const IRON := ["181225","322137","623243","b06050","f8af67"]
const VOID := ["1c102f","382052","7838a8","c667ed","ffdaff"]
var wx: int
var wy: int

func model(id: int) -> void:
	wx = 48+roundi(hit*5-wind*4+walk*2)
	wy = 52+roundi(2*sin(beat)+drop*8+hit*4-wind*3)
	match id:
		0: reaper()
		1: vicar()
		2: coffin()
		3: serpent()
		4: hart()
		5: medusa()
		6: wheel()
		7: salamander()
		8: ray()
		9: astral()

func disc(x:int,y:int,r:int,h:int,a:Array) -> void:
	p.oval(x,y,r+1,h+1,K)
	p.oval(x,y,r,h,a[0])
	p.oval(x,y-1,r-1,h-1,a[1])
	p.oval(x-1,y-2,r-2,h-2,a[2])
	p.line(x-r+2,y-2,x-1,y-h,a[3])
	p.dot(x-2,y-h+1,a[4])

func spike(x:int,y:int,u:int,v:int,r:int,a:Array) -> void:
	var dx := r if absi(v-y)>=absi(u-x) else 0
	var dy := r if dx==0 else 0
	p.poly([x-dx,y-dy,u,v,x+dx,y+dy],K)
	dx -= signi(dx)
	dy -= signi(dy)
	p.poly([x-dx,y-dy,u,v,x+dx,y+dy],a[1])
	p.poly([x-dx,y-dy,u,v,x,y+1],a[3])
	p.line(x,y,u,v,a[2])
	p.dot(u,v,a[4])

func eye(x:int,y:int,r:int,a:Array) -> void:
	p.oval(x,y,r+2,r+1,K)
	p.oval(x,y,r+1,r,a[3])
	p.box(x,y-r,1,r*2+1,a[0])
	p.dot(x-1,y-1,IV)

func joint(x:int,y:int,u:int,v:int,a:Array,w:=4) -> void:
	p.line(x,y,u,v,K,w+2)
	p.line(x,y,u,v,a[1],w)
	p.line(x-1,y-1,u-1,v-1,a[3])

func reaper() -> void:
	var x := wx
	var y := wy
	for s: int in [-1,1]:
		joint(x,y+5,48+s*7+roundi(walk*s*3),78-roundi(maxf(0,walk*s*5)),METAL)
		joint(x,y,x+s*19,y+roundi(s*wind*9),STRAW)
		for j in 5:
			var u := x+s*(3+j*3)
			var v := y+18+roundi(3*sin(beat+j))
			spike(x+s*5,y,u,v-j,5,STRAW)
			p.line(x+s*(17+j),y+s*wind*9,u+s*5,v-7,STRAW[2+j%3])
	disc(x,y,9,9,PLAGUE)
	for j in 3:
		p.line(x-7,y+1+3*j,x+7,y-2+3*j,STRAW[3])
	disc(x,y-10,9,8,STRAW)
	for s: int in [-1,1]:
		p.line(x+1+s*2,y-8,x+1+s*6,y-11,K,3)
		p.line(x+1+s*2,y-8,x+1+s*5,y-10,IV)
	p.poly([x-19,y-12,x-10,y-17,x-6,y-27,x+2,y-23,x+9,y-15,x+17,y-11],K)
	p.line(x-10,y-16,x+8,y-14,STRAW[2],3)
	p.line(x-16,y-13,x+15,y-12,STRAW[4])
	var u := x+roundi(15+hit*11-wind*13)
	var v := y-16+roundi(hit*17-wind*6)
	joint(x+12,y+18,u,v,METAL)
	p.poly([u-1,v+2,u-5,v-8,u+6,v-7,u+13,v+6,u+5,v-1],K)
	p.line(u-4,v-7,u+5,v-6,IV,2)
	p.line(u+5,v-6,u+12,v+5,BONE[3])

func vicar() -> void:
	var x := wx
	var y := wy
	for i in 8:
		var v := y-17+i*5+roundi(sin(beat+i*0.45)*4-wind*9)
		spike(x-4,y-7+i*2,x-25-i%3*3,v,6,PLAGUE)
	p.poly([x-14,79,x-8,y-10,x+7,y-13,x+15,78,x,74],K)
	for j in 5:
		p.line(x-5+j*2,y,x-11+j*6,77-absi(2-j),PLAGUE[1+j%2],3)
	p.line(x-6,y-2,x-4,74,METAL[3])
	p.line(x+5,y-2,x+9,73,METAL[3])
	disc(x,y-10,10,11,PLAGUE)
	p.line(x-6,y-10,x+5,y-16,K,4)
	eye(x+3,y-13,2,LAVA)
	spike(x+7,y-11,x+23,y-4+roundi(hit*7),6,BONE)
	p.box(x-4,y-28,2,12,METAL[3])
	p.box(x-8,y-25,10,2,IV)
	var a := sin(beat)*0.34+hit*1.3-wind*0.7
	var u := x+10+roundi(sin(a)*19)
	var v := y+roundi(cos(a)*19)
	joint(x-8,y+2,x+10,y,METAL)
	for i in 8:
		p.box(lerpf(x+10,u,i/8.0),lerpf(y,v,i/8.0),2,2,METAL[3])
	disc(u,v,6,6,METAL)
	p.box(u-5,v-2,11,3,K)
	for i in 4:
		p.box(u+i*3-5,v-2,2,2,LAVA[4])

func coffin() -> void:
	var x := wx
	var y := wy
	for s: int in [-1,1]:
		var u := x+s*(20+roundi(sin(beat)*3))
		joint(x,y+8,u,y,JADE,5)
		joint(u,y,u+s*3,73+roundi(walk*s*5),BONE)
		for i in 3:
			spike(u+s*(1+i*2),72,u+s*(4+i*2),79-roundi(walk*s*4),2,BONE)
	p.poly([x-9,79,x-16,y-11,x-9,y-22,x+8,y-22,x+16,y-11,x+10,79],K)
	for s: int in [-1,1]:
		var u := x+s*roundi(5+wind*8+hit*13+sin(beat))
		p.poly([u,y-17,u+s*6,y-22,u+s*13,y-12,u+s*9,76,u,74],METAL[1])
		p.line(u,y-16,u,74,METAL[4],2)
		p.line(u+s*5,y-20,u+s*10,y-12,METAL[3],2)
		p.line(u+s*10,y-12,u+s*7,73,METAL[2],3)
		for i in 7:
			var v := y-9+i*4
			spike(u,v,u-s*(3+i%2*2),v+2,2,BONE)
	eye(x,y-11,4,JADE)
	for i in 7:
		var a := beat+i*0.45
		disc(x+roundi(sin(a)*(2+hit*7)+i*hit*3),y+i*3,4,4,JADE)

func serpent() -> void:
	var x := wx
	var y := wy
	for i in 16:
		var a := beat+i*0.46
		var u := 44+roundi(sin(a)*9+(i-8)*1.6+hit*i*0.7)
		var v := 75-roundi(i*2.3)+roundi(cos(a)*4+drop*i*1.8-wind*i*0.5)
		spike(u-2,v,u-12,v-6,4,BONE)
		disc(u,v,6,4,BONE)
		p.box(u+4,v-1,3,3,JADE[3])
	x += 9+roundi(sin(beat+6.9)*9+hit*6)
	y += roundi(cos(beat+6.9)*4+drop*12-wind*5)-12
	disc(x,y,10,9,BONE)
	spike(x-4,y-4,x-14,y-15,5,BONE)
	p.box(x+1,y,15,5,BONE[3])
	p.box(x+13,y,3,3,K)
	eye(x+3,y-2,3,JADE)
	for i in 3:
		spike(x+6+i*4,y+4,x+6+i*4,y+11-i,2,BONE)
	joint(x,y+6,x+14,y+9+roundi(wind*6-hit*3),BONE,3)

func hart() -> void:
	var x := wx
	var y := wy+6
	for i in 4:
		var u := x-12+i*7
		var k := roundi(walk*5) if i%2 else -roundi(walk*5)
		joint(u,y,u-k,69,ICE)
		joint(u-k,69,u+k,78-maxi(0,k),ICE,3)
		p.box(u+k-1,78-maxi(0,k),5,2,K)
	disc(x-4,y,16,9,ICE)
	spike(x-16,y,x-28,y-11,5,ICE)
	var a := x+11+roundi(hit*6)
	var b := y-12+roundi(hit*10)
	joint(x+6,y,a,b,ICE,11)
	for j in 4:
		spike(a-2,b+j*4,a-17,b+j*5-9,5,ICE)
	for s: int in [-1,1]:
		var u := a+s*13
		var v := b-14+roundi(wind*s*5+hit*5)
		joint(a+s*3,b,u,v,ICE,3)
		for i in 3:
			spike(u-s*i*3,v+i*3,u-s*i*3+roundi(hit*7),v+i*3-9,3,ICE)
	disc(a,b,8,8,ICE)
	spike(a+3,b,a+9,b+13,6,BONE)
	eye(a+4,b-1,2,ICE)

func medusa() -> void:
	var x := wx
	var y := wy-6
	for i in 8:
		var u := x+i*4-14
		var v := y
		for j in 7:
			var a := x+i*4-14+roundi(sin(beat+i+j*0.65)*j+hit*j*3)
			var b := y+4*j+4+roundi(3*cos(beat+i)-wind*j)
			joint(u,v,a,b,CORAL if i%2 else ICE,2)
			u = a
			v = b
		p.oval(u,v,1,2,ICE[4])
	var r := 18+roundi(sin(beat)*2+wind*7)
	disc(x,y,r,15,CORAL)
	p.box(x-r,y+1,r*2+1,10,K)
	for i in 9:
		var u := x+roundi((i-4)*r*0.24)
		var v := y+roundi(sin(beat+i)*2)
		disc(u,v,4,4,ICE)
		p.dot(u,v,IV)
	for s: int in [-1,1]:
		spike(x+s*7,y-11,x+s*13,y-22,4,ICE)
	eye(x,y-6,4,ICE)

func wheel() -> void:
	var x := wx
	var y := wy+5
	var speed := 3 if bank==1 else 1
	for i in 12:
		var a := PI*i/6+beat*speed/12+hit*0.7-wind*0.3
		var u := x+roundi(cos(a)*20)
		var v := y+roundi(sin(a)*20)
		var radius := 24+roundi(wind*4)
		spike(u,v,x+roundi(cos(a+0.4)*radius),y+roundi(sin(a+0.4)*radius),6,METAL)
		joint(x,y,u,v,IRON)
		disc(u,v,5,5,IRON)
		p.box(u-1,v-1,3,3,LAVA[3])
	disc(x,y,12,12,LAVA)
	p.oval(x,y,8,8,K)
	for j in 5:
		var u := x-6+j*3
		p.box(u,y-7,2,14,IRON[2])
		p.box(u,y-4,1,7,LAVA[3])
	eye(x+1,y,4,LAVA)

func salamander() -> void:
	var x := wx
	var y := wy+8
	for i in 10:
		var u := x-26+roundi(i*1.8+sin(beat+i*0.4)*4)
		var v := y-22+roundi(i*2.8-wind*8)
		disc(u,v,3+i/3,4,IRON)
		spike(u,v,u-6,v-8,3,LAVA)
	disc(x,y,17,11,IRON)
	for i in 5:
		var u := x+i*6-13
		spike(u,y-7,u+3,y-20+roundi(sin(beat+i)*4),5,LAVA)
		p.line(u,y-6,u-4,y+5,LAVA[3],2)
	for s: int in [-1,1]:
		var u := x+s*13
		joint(u,y+4,u+s*4,76-roundi(walk*s*4),IRON,7)
		for i in 3:
			p.box(u+s*4+i*3,76-roundi(walk*s*4),2,3,METAL[4])
	var a := x+13+roundi(hit*6)
	var b := y-6-roundi(wind*5)
	disc(a,b,11,9,LAVA)
	spike(a-6,b-4,a-12,b-18,5,METAL)
	eye(a+3,b-3,2,LAVA)
	p.box(a,b+2,13,5,K)
	for i in 3:
		p.box(a+3+i*4,b+2,2,3,IV)
	joint(a,b+5,a+12,b+6+roundi(hit*6),LAVA)

func ray() -> void:
	var x := wx
	var y := wy
	for j in 11:
		var v := y+roundi(7*sin(beat+j*0.45)+j)
		p.oval(x-3*j,v,3,2,VOID[1])
		p.dot(x-3*j,v,VOID[4])
	for s: int in [-1,1]:
		var a := x-21-roundi(wind*6)
		var b := y+s*roundi(22+sin(beat)*5-hit*10)
		p.poly([x+14,y,a,b,x-8,y],K)
		for i in 6:
			var u := a+i*4+roundi(hit*9)
			var v := b-s*i*2
			spike(x+i,y+s*4,u,v,6,VOID)
			p.dot(u,v,IV)
		joint(x+9,y+s*4,x+19,y+s*13,VOID,3)
		spike(x+19,y+s*13,x+27,y+s*9,3,CORAL)
	disc(x,y,15,10,VOID)
	for s: int in [-1,1]:
		eye(x+6,y+s*4,2,CORAL)
	spike(x+13,y,x+24+roundi(hit*7),y,5,BONE)

func astral() -> void:
	var x := wx
	var y := wy
	for j in 3:
		var a := j*PI/3+beat*0.25+wind*0.6
		for i in 88:
			var theta := i*TAU/88
			var v := Vector2(cos(theta)*(23+hit*6),sin(theta)*10).rotated(a)
			p.box(x+v.x,y+v.y,2,2,METAL[2])
			p.dot(x+v.x,y+v.y,IV if i%4 else VOID[3])
	disc(x,y,11,11,VOID)
	eye(x,y,5,VOID)
	for i in 6:
		var a := i*PI/3+beat/3-wind*0.8
		var u := x+roundi(cos(a)*(22+hit*7))
		var v := y+roundi(sin(a)*(22+hit*7))
		disc(u,v,5,5,METAL)
		eye(u,v,2,VOID)
