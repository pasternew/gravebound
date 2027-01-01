extends "res://tools/monster_kit.gd"

const K := "0c0918"
const IVORY := "fff3c3"
const BRASS := "dc954b"
const SIDES := [-1,1]
const COLORS := [
	["251225","532436","9f3343","de6150","ffb355"],
	["191a30","393357","875893","98accc","90fff4"],
	["191a22","363e32","756442","d4a554","ffcc78"],
	["151627","254343","45806d","9fc561","d3ff8a"],
	["211224","52203a","913342","cc8043","ffc743"],
	["16152a","302537","554967","c6a37b","ff7e4b"],
	["15162a","243349","40636c","92b5a1","57ffd1"],
	["1c1224","49223e","733d6b","c96781","ffafc4"],
	["101732","273258","3c7299","6dc5dc","d5ffff"],
	["171631","403370","5756b7","9a96fa","99fcff"],
	["200f20","522131","b03529","f17228","fff27e"],
	["231424","4e2a3b","895050","cf8450","ffdc62"],
	["120e21","281940","532987","b853c1","ffa0ff"]
]
var c: Array
var x: int
var y: int

func model(id: int) -> void:
	c = COLORS[id]
	x = 64+roundi((hit*6-wind*3)+walk*2)
	y = 51+roundi(sin(beat)*2+drop*11+hit*6-wind*4)
	match id:
		0: knight()
		1: banshee()
		2: stag()
		3: hydra()
		4: furnace()
		5: rook()
		6: leviathan()
		7: moth()
		8: walrus()
		9: oracle()
		10: wyrm()
		11: smith()
		12: eclipse()

func shell(a:int,b:int,w:int,h:int) -> void:
	p.oval(a,b,w+1,h+1,K)
	p.oval(a,b,w,h,c[0])
	p.oval(a-1,b-1,w-1,h-1,c[1])
	p.oval(a-2,b-2,w-3,h-3,c[2])
	p.line(a-w+2,b-2,a-1,b-h+1,c[3])
	p.box(a-3,b-h+1,3,1,c[4])
	p.dot(a-w+1,b-1,IVORY)
	p.line(a+2,b+h-2,a+w-2,b+1,c[2])

func limb(a,b,u,v,w:int) -> void:
	p.line(a,b,u,v,K,w+3)
	p.line(a,b,u,v,c[1],w)
	p.line(a-1,b-1,u-1,v-1,c[3],1)

func blade(a,b,u,v,w:int) -> void:
	p.poly([a-w-2,b,u,v,a+w+2,b,a,b+4],K)
	p.poly([a-w,b,u,v,a+w,b,a,b+2],c[2])
	p.poly([a-w,b,u,v,a,b+1],c[3])
	p.line(a-w,b,u,v,c[4])
	p.line(a,b,u,v,c[1])
	p.dot(u,v,IVORY)

func ember(a,b,r:int) -> void:
	for j in range(-r,r+1):
		var w := r-absi(j)
		p.box(a-w-1,b+j,2*w+3,1,K)
		p.box(a-w,b+j,w*2+1,1,c[3])
		p.box(a-w,b+j,w+1,1,c[4])
	p.box(a-1,b-1,2,3,IVORY)

func gaze(a,b,span:int) -> void:
	for s: int in SIDES:
		p.line(a+s*2,b,a+s*span,b-3,K,6)
		p.line(a+s*2,b,a+s*span,b-3,c[4],2)
		p.dot(a+s*3,b,IVORY)

func chain(a,b,u,v) -> void:
	p.line(a,b,u,v,K,3)
	for i in 9:
		var q := Vector2(a,b).lerp(Vector2(u,v),i/8.0)
		p.box(q.x-1,q.y,3,2,BRASS)
		p.dot(q.x-1,q.y,IVORY)

func knight() -> void:
	# Riderless armour carrying a split execution sword.
	for s: int in SIDES:
		shell(x+s*12,86+s*walk*5,8,8)
		for i in 4:
			var a := x+s*(13+i*6)
			p.poly([x,y-13,a,y+22,a+s*roundi(6*sin(beat+i)),89-i%2*9,x,y+19],K)
			p.line(x,y-7,a,82-i%2*7,c[2],3)
	shell(x,y+6,20,19)
	for s: int in SIDES:
		for j in 4:
			p.line(x+s*3,y+8+j*4,x+s*14,y+j*4,K,4)
			p.line(x+s*3,y+7+j*4,x+s*14,y+j*4,BRASS)
		shell(x+s*20,y-3,11,9)
		blade(x+s*21,y-10,x+s*29,y-24,5)
	shell(x,y-14,11,13)
	gaze(x,y-12,8)
	for i in 5:
		p.box(x+i*3-6,y-9,1,7,K)
	var a := x+roundi(26+hit*11-wind*10)
	var b := y+roundi(14-19*wind)
	limb(x+16,y,a,b,7)
	for s: int in SIDES:
		blade(a+s*3,b-8,a+s*7+hit*9,b-37+hit*20,3)
	p.box(a-10,b-9,21,3,BRASS)
	ember(a,b-8,4)
	shell(x-23,y+14,13,16)
	for i in 12:
		var q := Vector2.from_angle(i*PI/6)
		p.box(x-24+q.x*11,y+13+q.y*13,2,2,BRASS)
	ember(x-23,y+14,8)

func banshee() -> void:
	for s: int in SIDES:
		for i in 6:
			var a := x+s*(11+5*i)
			var b := y+roundi(35-5*i+sin(beat+i)*6-hit*i*6)
			p.poly([x,y-22,a,b-13,a+s*5,b,x+s*9,y+17],c[0])
			p.line(x+s*4,y-19,a,b,c[2],2)
			p.line(a,b,a+s*4,b-6,c[4])
		var u := x+s*roundi(33+12*hit)
		var v := y-roundi(7+wind*17+sin(beat+s)*5)
		limb(x+s*10,y,u,v,4)
		for i in 4:
			p.line(u,v,u+s*(4+i*2),v-9+i*2,IVORY)
	shell(x,y-12,15,19)
	p.oval(x,y-9,10,15,K)
	gaze(x,y-12,7)
	for s: int in SIDES:
		for i in 5:
			var a := x+s*(10+i*3)
			var b := y+roundi(sin(beat+i)*6+25-i*4)
			p.line(x+s*9,y-16,a,b,c[2],2)
			p.line(x+s*10,y-16,a,b-7,c[3])
		chain(x+s*13,y-8,x+s*8,y+15)
	p.oval(x,y-3,4,3+6*hit,c[3])
	p.oval(x,y-3,3,2+6*hit,K)
	for i in 5:
		blade(x-10+i*5,y-23,x-14+i*7,y-35-i%2*6,3)
	ember(x,y+11,6)

func stag() -> void:
	for s: int in SIDES:
		for i in 2:
			var a := x+s*(12+10*i)
			limb(x+s*12,y+12,a+s*walk*7,89+walk*s*4,5)
			shell(a+s*walk*7,89+walk*s*4,5,4)
	shell(x,y+10,26,16)
	for s: int in SIDES:
		var b := y-12+roundi(10*hit-2*wind)
		var u := x+s*(38+roundi(sin(beat)*3))
		limb(x+s*7,b,u,b-13,5)
		for i in 4:
			var a := x+s*(15+i*7)
			limb(a,b-i*3,a+s*5,b-17-i*3,3)
			p.line(a+s*5,b-20-i*3,a+s*7,b-20-i*3,IVORY)
			if i%2:
				chain(a,b-i*3,a+sin(beat)*5,b+13)
				ember(a+sin(beat)*5,b+13,4)
		shell(x+s*13,b+9,8,9)
	shell(x,y-5+hit*10,12,18)
	gaze(x,y-5+hit*10,9)
	blade(x,y+hit*10,x,y+19+hit*10,7)
	for s: int in SIDES:
		chain(x+s*21,y+6,x+s*4,y+21)
		p.line(x+s*14,y-13,x+s*22,y-19,c[4],2)
		for i in 3:
			p.box(x+s*(5+i*2),y-12+i*3,1,3,K)
	ember(x,y-14+hit*10,4)
	ember(x,y+23,4)

func hydra() -> void:
	for i in 4:
		shell(x-18+i*12,84+sin(beat+i)*3,12,8)
	for i in 3:
		var s := i-1
		var u := x+s*31+roundi(sin(beat+i*2)*6)
		var v := y-16+absi(s)*13+roundi(hit*(19-i*4)-wind*5)
		for j in 10:
			var q := j/9.0
			var a := lerpf(x+s*8,u,q)+sin(q*PI*2+beat+i)*5
			var b := lerpf(81,v,q)
			shell(a,b,7,7)
		shell(u,v,12,10)
		blade(u,v-7,u+s*7,v-20,4)
		gaze(u,v,8)
		for d: int in SIDES:
			p.line(u+d*6,v+6,u+d*4,v+13+5*hit,IVORY,2)
		p.line(u,v+8,u+4,v+13+hit*15,c[4])

func furnace() -> void:
	# Walking pyre, burning prisoners behind iron bars.
	for s: int in SIDES:
		shell(x+s*16,87+walk*s*5,10,7)
		chain(x+s*16,y-12,x+s*35,y+22+sin(beat)*8)
		shell(x+s*35,y+22+sin(beat)*8,8,9)
	for i in 11:
		var a := x-20+i*4
		var b := y-26+roundi(sin(i+beat)*9-hit*9)
		blade(a,y,a+6,b,6)
	shell(x,y+7,24,25)
	p.oval(x,y+8,17,17,K)
	for j in 8:
		var a := x-14+j*4
		p.box(a,y+12,3,6,c[3])
		blade(a,y+16,a+sin(beat+j)*4,y+sin(beat+j)*8-wind*9,2)
		p.box(a-1,y-7,2,29,K)
		p.dot(a,y+21,BRASS)
	p.box(x-22,y-10,45,5,K)
	p.box(x-21,y-9,43,2,BRASS)
	gaze(x,y-7,10)
	ember(x,y+27,5)

func rook() -> void:
	for s: int in SIDES:
		var flap := sin(beat)*10+wind*12-hit*23
		for i in 8:
			var a := x+s*(17+4*i)
			var b := y+roundi(30-i*4-flap)
			blade(a,b-10,a-s*11,b+14,5)
			p.line(x,y-7,a,b-12,c[1],5)
			p.line(x,y-9,a,b-14,c[3])
		for j in 3:
			p.line(x+s*10,y+20,x+s*(8+5*j),y+33-j*2,BRASS,2)
	for s: int in SIDES:
		for j in 5:
			var u := x+s*(18+5*j)
			var v := y+roundi(4-2*j-6*sin(beat)-wind*6+hit*11)
			p.line(x+s*10,y-3,u,v,c[2],4)
			p.line(u,v,u-s*6,v+12,c[3],2)
			p.dot(u,v,IVORY)
	shell(x,y+2,16,23)
	shell(x,y-16,14,12)
	gaze(x,y-13,9)
	p.poly([x-7,y-11,x+7,y-11,x+3,y+6+hit*12],BRASS)
	p.line(x,y-11,x+3,y+4+hit*12,IVORY)
	for s: int in SIDES:
		blade(x+s*9,y-23,x+s*18,y-36,4)
		chain(x+s*14,y,x,y+19)
	ember(x,y+19,5)

func leviathan() -> void:
	for i in 16:
		var a := sin(beat)*0.35+i*0.38
		var u := x+roundi(cos(a)*33)
		var v := y+roundi(sin(a)*27+6)
		shell(u,v,6+i/4,7+i/4)
		p.line(u-4,v-5,u+3,v+3,c[3])
	var b := y-9+roundi(hit*7)
	shell(x,b,20,18)
	for s: int in SIDES:
		blade(x+s*13,b-9,x+s*27,b-27,6)
		p.line(x+s*13,b+4,x+s*8,b+24+hit*8,IVORY,3)
		for i in 4:
			p.box(x+s*(2+i*3),b+7,2,5,BRASS)
	gaze(x,b,13)
	ember(x,b-11,4)

func moth() -> void:
	for s: int in SIDES:
		var span := 29+roundi(cos(beat)*8+hit*5-wind*10)
		for i in 2:
			var a := x+s*(span-8*i)
			var b := y-17+i*39
			shell(a,b,12,16)
			p.poly([x,y,a,b-16,a,b+16],c[2])
			for j in 4:
				p.line(x,y,a,b-14+j*8,c[0])
			for j in 6:
				var angle := j*PI/5
				p.box(a+s*roundi(sin(angle)*10),b+roundi(cos(angle)*13),2,2,IVORY)
			p.oval(a,b,9,10,c[0])
			ember(a,b,6)
		p.line(x+s*5,y-13,x+s*17,y-34,c[4],2)
		ember(x+s*17,y-34,3)
	for j in 7:
		shell(x,y+23-j*6,6+j/2,6)
	gaze(x,y-13,7)

func walrus() -> void:
	shell(x,y+6,33,25)
	for s: int in SIDES:
		var a := x+s*33
		var b := y+22+roundi(s*walk*7-wind*17)
		shell(a,b,12,9)
		for i in 4:
			blade(a-7+5*i,b+3,a-7+5*i,b+12,2)
		for j in 3:
			blade(x+s*(14+6*j),y-6,x+s*(19+9*j),y-34+j*7,6)
	shell(x,y-5,22,19)
	gaze(x,y-4,14)
	for s: int in SIDES:
		p.poly([x+s*7,y+7,x+s*17,y+6,x+s*20,y+26,x+s*8,y+37,x+s*12,y+23],IVORY)
		p.line(x+s*15,y+11,x+s*17,y+26,c[3],2)
		for i in 4:
			p.line(x+s*5,y+6,x+s*24,y+2+i*4,c[4])
	shell(x,y+4,7,5)
	for s: int in SIDES:
		for i in 3:
			p.line(x+s*5,y-10-i*3,x+s*13,y-14-i*3,c[1],2)
		p.dot(x+s*3,y+4,K)
	ember(x,y-16,4)

func oracle() -> void:
	for i in 12:
		var a := beat/3+i*PI/6
		var u := x+roundi(cos(a)*35)
		var v := y+roundi(sin(a)*31)
		blade(u,v,u+cos(a)*10,v+sin(a)*10,4)
	for s: int in SIDES:
		blade(x+s*9,y+7,x+s*25,93,12)
		var u := x+s*roundi(23+hit*14)
		var v := y+roundi(3+sin(beat+s)*7-wind*17)
		chain(x+s*7,y-12,u,v)
		ember(u,v,7)
	shell(x,y+1,13,22)
	p.oval(x,y-8,10,12,K)
	ember(x,y-9,6)
	blade(x,y-19,x,y-38,7)
	for j in 4:
		ember(x,y+8+j*7,3)

func wyrm() -> void:
	for s: int in SIDES:
		var a := x+s*46
		var b := y-24+roundi(14*sin(beat)+hit*13)
		p.poly([x,y,a,b,a-s*4,y+19,x+s*23,y+9,x,y+21],c[2])
		for j in 4:
			limb(a,b,x+s*(9+j*11),y+9+j%2*10,2)
		limb(x,y,a,b,5)
		for j in 3:
			blade(x+s*(9+j*6),y-7,x+s*(15+j*9),y-35+j*6,5)
	shell(x,y+10,17,21)
	for j in 5:
		p.line(x-9,y+9+j*5,x+9,y+9+j*5,c[3],2)
	shell(x,y-5,17,14)
	gaze(x,y-5,11)
	p.oval(x,y+6,11,6+roundi(hit*7),K)
	for j in 5:
		p.box(x-8+4*j,y+3,2,4,IVORY)
	blade(x,y+7,x+3,y+16+26*hit,5)

func smith() -> void:
	for s: int in SIDES:
		shell(x+s*16,86+walk*s*4,9,8)
		var a := x+s*34
		var b := y+roundi(9+hit*13-wind*16+sin(beat+s)*6)
		limb(x+s*15,y,a,b,10)
		shell(a,b,11,12)
		for i in 3:
			blade(a-6+i*6,b+4,a-9+i*9,b+18,3)
	shell(x,y+4,23,24)
	for i in 12:
		var a := i*PI/6+beat/2
		var u := x+roundi(cos(a)*18)
		var v := y+7+roundi(sin(a)*18)
		p.box(u-3,v-3,7,7,K)
		p.box(u-2,v-2,5,5,BRASS)
		p.dot(u-1,v-1,IVORY)
	ember(x,y+7,11)
	shell(x,y-17,13,10)
	gaze(x,y-15,9)
	for i in 3:
		for j in 4:
			var v := y-34-j*2
			p.box(x-6+i*6+roundi(sin(beat+j+i)*2),v,2,2,c[4-j])
		p.box(x-7+i*6,y-35,4,12,K)
		p.box(x-6+i*6,y-34,2,10,c[3])

func eclipse() -> void:
	for i in 8:
		var a := i*PI/4+beat/4
		for j in 8:
			var b := a+sin(beat+i+j*0.38)*0.32+wind*0.6
			var u := x+roundi(cos(b)*(15+j*4+hit*6))
			var v := y+roundi(sin(b)*(11+j*3+hit*5))
			shell(u,v,7-j/2,7-j/2)
			p.dot(u,v,c[4])
	shell(x,y,20,21)
	for i in 24:
		var d := Vector2.from_angle(i*PI/12+beat/3)
		p.box(x+d.x*19-1,y+d.y*19-1,2,2,c[4])
	p.oval(x,y,16,17,K)
	for i in 10:
		var a := i*PI/5-beat/2
		var u := x+roundi(14*cos(a))
		var v := y+roundi(14*sin(a))
		p.poly([u-4,v,u+4,v,x+cos(a+0.6)*5,y+sin(a+0.6)*5],IVORY)
	ember(x,y,5+roundi(hit*3))
