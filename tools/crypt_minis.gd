extends "res://tools/monster_kit.gd"

const K := "100c1d"
const N := "24192e"
const O := "643c37"
const R := "c57c45"
const G := "ffcf76"
const B := "fff1bf"
const D := "9e725c"
const M := "475174"
const S := "a5bad0"
const MASK := [
	"...#####....",
	".##bbbbd##..",
	"#bwwbbbbbd#.",
	"#bwbbbdbbb#.",
	"#bbbdbbbbdb#",
	"#dd###bb####",
	".#d#ee#b#ee#",
	".#bb###b###.",
	"..##bbd#bb#.",
	"...#d#b#b##.",
	"...##d#b##..",
	".....###...."
]
var glow: String
var hue: String
var X: int
var Y: int

func model(id: int) -> void:
	glow = ["ff3449","65fff0","ff882e","b3ea65","ffb455","ff532e","82bcff","ff6495","fff6ac","c381ff"][id]
	hue = ["90233b","20576d","5c2733","306053","642b42","693137","303964","842753","8d323f","5a326e"][id]
	X = 46+roundi(hit*5-wind*3+walk*2)
	Y = 57+roundi(sin(beat)*1.7-absf(walk)*2+wind*3-hit*2+drop*14)
	match id:
		0: hangman()
		1: widow()
		2: boar()
		3: serpent()
		4: bier()
		5: foundry()
		6: raven()
		7: arbalest()
		8: patriarch()
		9: coven()

func skull(x:int,y:int) -> void:
	p.stamp(x-6,y-6,MASK,{"#":K,"w":"ffffff","b":B,"d":D,"e":glow})

func steel(x:int,y:int,w:int,h:int,c:String=M) -> void:
	p.oval(x,y,w+1,h+1,K)
	p.oval(x,y,w,h,N)
	p.oval(x-1,y-1,w-1,h-1,c)
	p.line(x-w+1,y-2,x-2,y-h,S if c==M else R)
	p.box(x-2,y-h,3,1,B)
	p.dot(x-w+1,y-1,B)
	p.line(x+1,y+h-1,x+w-1,y+1,O)
	p.dot(x+2,y+1,G)

func bone(x:int,y:int,u:int,v:int,w:int=3) -> void:
	p.line(x,y,u,v,K,w+2)
	p.line(x,y,u,v,D,w)
	p.line(x,y-1,u,v-1,B)

func link(x:int,y:int,u:int,v:int) -> void:
	p.line(x,y,u,v,K,3)
	var n := 1+int(Vector2(u-x,v-y).length()/4)
	for j in n:
		var a := lerpf(x,u,float(j)/n)
		var b := lerpf(y,v,float(j)/n)
		p.box(a-1,b-1,3,2,R)
		p.dot(a-1,b-1,G)

func boots(size:int) -> void:
	for s:int in [-1,1]:
		var a := X+s*size+roundi(s*walk*5)
		var b := 77-roundi(maxf(0,s*walk)*4)
		bone(X+s*4,Y+2,a-2,b-3,size-1)
		steel(a,b-7,size-2,5)
		p.box(a-size+1,b-3,size*2+2,7,K)
		p.box(a-size+2,b-2,size*2,4,M)
		p.box(a-size+2,b-2,size,1,G)

func ribs() -> void:
	p.oval(X,Y,9,11,K)
	p.line(X+2,Y-8,X+2,Y+7,D,3)
	for i in 4:
		for s:int in [-1,1]:
			var y := Y-7+i*3
			p.line(X+2,y,X+2+s*(8-i),y-2,D,2)
			p.line(X+2,y-1,X+2+s*(7-i),y-3,B)
	p.box(X-7,Y+5,15,4,O)
	p.box(X-7,Y+5,15,1,G)
	p.box(X,Y+4,5,5,K)
	p.box(X+1,Y+5,3,3,glow)

func shroud(x:int,y:int,w:int) -> void:
	for i in 7:
		var a := x-w+i*w/3+roundi(sin(beat+i)*2-4*hit)
		var b := 79-i%3*2-roundi(absf(walk)*3)
		p.poly([x-6,y,x+6,y,a+6,b-5,a,b,a-6,b-3],K)
		p.poly([x-4,y,x+3,y,a+3,b-5,a,b-2,a-4,b-5],hue)
		p.line(a+2,b-6,a-3,b-5,R)
		p.dot(a,b-4,G)

func hangman() -> void:
	boots(7)
	shroud(X-8,Y-4,9)
	ribs()
	var a := -1.17-wind*1.02+hit*1.46+sin(beat)*0.13
	var u := X+11+roundi(cos(a)*21)
	var v := Y+roundi(sin(a)*21)
	bone(X+7,Y-6,X+11,Y,5)
	p.line(X+9,Y+4,u,v,K,6)
	p.line(X+9,Y+4,u,v,R,3)
	for s:int in [-1,1]:
		var edge := Vector2.from_angle(a).orthogonal()*s
		var tip := Vector2(u,v)+edge*10
		var f := Vector2.from_angle(a)*9
		p.line(u,v,tip.x,tip.y,S,5)
		p.line(u,v,tip.x,tip.y,B,1)
		p.poly([u,v-2,tip.x+f.x,tip.y+f.y,tip.x+edge.x*2,tip.y+edge.y*2,tip.x-f.x,tip.y-f.y,u,v+2],K)
		p.line(tip.x+f.x*0.7,tip.y+f.y*0.7,tip.x-f.x*0.7,tip.y-f.y*0.7,M,6)
		p.line(tip.x+f.x*0.75,tip.y+f.y*0.75,tip.x-f.x*0.75,tip.y-f.y*0.75,B,2)
	steel(u,v,4,4,O)
	p.poly([X-12,Y-8,X-6,Y-30,X+6,Y-20,X+10,Y-9],K)
	p.poly([X-10,Y-10,X-5,Y-26,X+6,Y-17,X+8,Y-10],hue)
	skull(X+1,Y-14)
	p.line(X-5,Y-12,X+7,Y-9,hue,4)
	bone(X-9,Y-5,X+9,Y+5,4)
	steel(X-9,Y-6,7,6)
	steel(X+9,Y+5,4,4,O)

func widow() -> void:
	shroud(X,Y-8,13)
	for s:int in [-1,1]:
		var a := X+s*roundi(15+wind*7)+roundi(hit*7)
		var b := Y-7+roundi(s*sin(beat)*4-hit*6)
		bone(X+s*6,Y-7,a,b)
		var u := a+roundi(8+hit*9-wind*9)
		var v := b+s*roundi(16-hit*14)
		p.line(a,b,u,v,K,5)
		p.line(a,b,u,v,S,3)
		p.line(a-1,b,u-1,v,B)
		p.line(a-4,b,a+4,b,G,2)
		steel(a,b,3,3)
	ribs()
	for i in 4:
		var tip := X-19-i*2
		p.poly([X,Y-20,tip,Y-9+i*7+sin(beat+i)*3,X-5,Y+i*4],S)
		p.line(X-5,Y-17,tip,Y-9+i*7+sin(beat+i)*3,B)
	skull(X+1,Y-16)
	for i in 5:
		p.line(X-5+i*3,Y-19,X-6+i*4,Y-23-i%2*4,R,2)
		p.dot(X-6+i*4,Y-23-i%2*4,glow)

func boar() -> void:
	var y := Y+3
	for s:int in [-1,1]:
		for j in 2:
			var x := X+s*11
			var a := x+roundi((walk*7+hit*6)*s*(1-j*2))
			bone(x,y,a,75,4)
			steel(a,77,4,3)
	steel(X-4,y-2,17,12,hue)
	for j in 6:
		var a := X-17+5*j
		var b := y-15-j%3*3+roundi(wind*4+sin(beat+j)*2)
		p.poly([a-4,y-8,a-7,b,a+3,y-10],K)
		p.line(a-1,y-9,a-6,b+2,B,2)
		p.line(a,y-7,a+2,y+4,D,3)
		p.line(a,y-7,a+2,y+2,B)
	steel(X+10,y-3,11,11)
	var x := X+17
	var b := y+roundi(wind*5-hit*6)
	steel(x,b,9,8,O)
	p.box(x+3,b+2,11,6,K)
	p.box(x+3,b+2,10,3,R)
	p.box(x-2,b-2,7,3,K)
	p.box(x,b-2,4,2,glow)
	for i in 2:
		var a := x+3+i*6
		p.poly([a-3,b+8,a,b+8,a+7,b-8,a,b+3],B)
		p.line(a-3,b+7,a+2,b+1,D)

func serpent() -> void:
	var prev := Vector2(X-28,Y+8)
	for i in 15:
		var q := Vector2(X-26+i*3,Y+6+sin(beat+i*0.64)*5-i*0.48).round()
		p.line(prev.x,prev.y,q.x,q.y,K,9)
		steel(q.x,q.y,4,4,hue)
		p.dot(q.x,q.y+1,glow)
		prev = q
	for s:int in [-1,1]:
		var top := Y-22+roundi(7*sin(beat+s*0.45)+hit*9)
		for i in 4:
			var tip := X-23+i*6+s*7
			p.poly([X,Y,tip,top+i*2,tip+8,top-3+i*2],hue)
			bone(X,Y-2,tip,top+i*2,2)
	var u := X+19+roundi(hit*6)
	var v := Y-6+roundi(wind*4)
	bone(X+13,Y,u,v,6)
	steel(u,v,8,7,hue)
	p.line(u-4,v-4,u-10,v-12,G,2)
	p.box(u+2,v,11,4,K)
	p.box(u+3,v,10,2,B)
	p.line(u+2,v+4,u+11,v+4+hit*6,D,2)
	p.box(u+10,v+1,1,5,B)
	p.box(u+1,v-3,5,2,glow)

func bier() -> void:
	boots(9)
	var u := X-9
	var v := Y-11-roundi(wind*7)
	for i in 42:
		var w := mini(14,mini(6+i,52-i))
		var a := u+i/5
		p.box(a-w-1,v+i-18,2*w+3,1,K)
		p.box(a-w,v+i-18,w*2,1,O)
		for j in range(-w,w,5):
			p.box(a+j,v+i-18,2,1,N)
		p.dot(a-w,v+i-18,G)
		if i in [6,32]:
			p.box(a-w,v+i-18,w*2,2,R)
	p.line(u+1,v-9,u+5,v+6,G,3)
	p.line(u-5,v-5,u+8,v-5,G,2)
	for s:int in [-1,1]:
		link(u-7,v+3+s*7,u+13,v+3-s*7)
	steel(X+9,Y-1,11,13)
	skull(X+11,Y-12)
	var a := X+18+roundi(hit*10)
	var b := Y+5-roundi(wind*18)
	bone(X+5,Y-2,a,b,6)
	steel(X+3,Y-4,8,8,O)
	steel(a,b,8,8)
	for j in 4:
		p.box(a-4+j*3,b,2,6,R)
		p.dot(a-4+j*3,b,G)

func foundry() -> void:
	boots(9)
	for s:int in [-1,1]:
		var u := X+s*10
		var v := Y-21+roundi(s*sin(beat)*2)
		p.box(u-4,v,9,16,K)
		p.box(u-2,v,5,14,M)
		p.box(u-5,v,11,3,O)
		p.box(u-4,v,8,1,G)
		for j in 4:
			var q := v-2-j
			p.line(u-2+j,q,u+2,q-3-sin(beat*2+j)*3,glow,2)
		var a := X+s*20+roundi(hit*6)
		var b := Y+6+roundi(s*walk*5-wind*15)
		steel(a,b,8,10,O)
		for i in 3:
			p.box(a-5,b-6+i*5,10,3,K)
			p.box(a-4,b-6+i*5,8,1,G)
	steel(X,Y-5,15,18)
	p.box(X-8,Y-17,17,6,K)
	p.box(X-6,Y-15,13,2,G)
	p.box(X-1,Y-16,3,4,K)
	steel(X,Y+1,11,10,O)
	p.oval(X,Y+1,9,8,K)
	for i in range(-6,8,3):
		var h := roundi(8+cos(beat+i)*2+wind*3)
		p.box(X+i,Y+6-h,2,h,glow)
		p.box(X+i,Y+3,2,3,G)
		p.dot(X+i,Y+5,B)

func raven() -> void:
	boots(5)
	for i in 7:
		var u := X-28+i*2
		var v := Y-23+5*i+roundi(sin(beat+i*0.35)*4+hit*i)
		p.poly([X,Y-4,u,v,u+7,v+8,X-3,Y+8],K)
		p.line(X-3,Y-5,u+4,v+3,M,3)
		p.dot(u+3,v+2,S)
	shroud(X-2,Y-5,6)
	steel(X,Y-4,7,9,hue)
	skull(X+3,Y-16)
	p.poly([X-10,Y-22,X+3,Y-25,X+16,Y-14,X+5,Y-17,X-5,Y-14],K)
	p.line(X-6,Y-19,X+7,Y-20,M,3)
	p.line(X+6,Y-19,X+14,Y-15,G)
	var a := X+15+roundi(hit*5)
	var b := Y-4-roundi(wind*4)
	var hand := X+7-roundi(wind*14-hit*8)
	bone(X,Y-6,a,b)
	for s:int in [-1,1]:
		var tip := a-9
		p.line(a,b,a-3,b+s*12,K,5)
		p.line(a-3,b+s*12,tip,b+s*20,K,4)
		p.line(a,b,a-3,b+s*12,R,3)
		p.line(a-3,b+s*12,tip,b+s*20,G,2)
		p.line(tip,b+s*20,hand,b,S)
	if hit<0.1:
		p.line(hand,b,X+25,b,B)
		p.poly([X+20,b-4,X+29,b,X+20,b+4],glow)
	steel(hand,b,4,3)
	steel(X-5,Y-7,5,6)

func arbalest() -> void:
	for s:int in [-1,1]:
		for i in 3:
			var u := X+s*(14+i*5)
			var v := Y+roundi(sin(beat+i)*4+2*i)
			bone(X,Y+5,u,v,3)
			p.poly([u-3,v,u+4,v,u+s*5,81-absf(walk)*5],K)
			p.line(u,v,u+s*5,78-absf(walk)*5,M,2)
			steel(u,v,4,4,O)
	steel(X,Y+3,12,11,hue)
	steel(X-9,Y-6,11,10,M)
	skull(X,Y-14)
	p.box(X-9,Y-20,16,4,K)
	p.box(X-7,Y-19,14,2,R)
	for i in 3:
		p.line(X-6+i*4,Y-20,X-17+i*6,Y-28+sin(beat+i)*2,B,2)
	var a := X+19-roundi(hit*9)
	var b := Y-4-roundi(wind*4)
	p.box(a-26,b-4,36,9,K)
	p.box(a-25,b-2,35,4,O)
	p.box(a-23,b-2,33,1,G)
	for s:int in [-1,1]:
		bone(a,b,a-7,b+s*12)
		p.line(a-7,b+s*12,a-6-wind*12,b,glow)
	steel(a-12,b,5,5)
	p.box(a-13,b-1,3,3,glow)

func patriarch() -> void:
	shroud(X,Y-5,11)
	for s:int in [-1,1]:
		var a := X+s*17+roundi(hit*10)
		var b := Y+3-roundi(wind*16+sin(beat+s)*3)
		link(X,Y-6,a,b)
		bone(X,Y-4,a,b,4)
		if s==1:
			p.line(a,b-20,a,b+16,K,5)
			p.line(a,b-20,a,b+16,R,2)
			steel(a,b-18,6,7,O)
			p.box(a-1,b-23,3,10,G)
			p.box(a-4,b-20,9,2,B)
		else:
			link(a,b,a-3,b+13)
			steel(a-3,b+14,5,4,O)
		steel(a,b,4,4)
	ribs()
	skull(X+2,Y-13)
	p.poly([X-6,Y-16,X,Y-34,X+10,Y-23,X+9,Y-16],K)
	p.poly([X-4,Y-17,X,Y-31,X+8,Y-23,X+8,Y-17],hue)
	p.line(X,Y-31,X+2,Y-17,G,2)
	p.box(X-5,Y-19,15,2,G)
	p.dot(X+1,Y-23,B)

func coven() -> void:
	shroud(X,Y-10,9)
	p.oval(X,Y-9,11,15,K)
	p.oval(X,Y-11,10,12,hue)
	p.oval(X+2,Y-10,7,10,K)
	p.line(X,Y-10,X+6,Y-11,glow,2)
	p.box(X+2,Y-11,2,2,B)
	for s:int in [-1,1]:
		p.line(X+s*7,Y-15,X+s*14,Y-29,K,4)
		p.line(X+s*7,Y-15,X+s*14,Y-29,R,2)
		p.line(X+s*11,Y-22,X+s*17,Y-24,R)
		var a := X+s*13+roundi(hit*9)
		bone(X+s*5,Y,a,Y+6)
		steel(a,Y+6,4,4,O)
	for i in 3:
		var a := beat+TAU*i/3+wind*2
		var u := X+roundi(cos(a)*21+hit*12)
		var v := Y-4+roundi(sin(a)*20)
		for j in 6:
			var x := u-roundi(j*sin(a))
			p.box(x,v-4-j,2,2,hue if j>2 else glow)
		skull(u,v)
