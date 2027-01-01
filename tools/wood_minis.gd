extends "res://tools/monster_kit.gd"

const BLACK := "100c21"
const WOOD := ["32152b","71363b","aa5a42","ef9d61"]
const IVORY := ["644053","aa775f","e3b378","fff0b8"]
const MOSS := ["142435","184846","268469","9cdb69"]
const BLOOD := ["401331","85213c","cf3651","ff8258"]
const PLUM := ["271737","493054","8f477f","e381b8"]
const STEEL := ["1c1831","383154","625775","9fa3ba"]
const ICE := "63ffe4"
const HONEY := "ffcf52"
const WHITE := "fff8ce"

func model(id: int) -> void:
	var x := 46+roundi(walk*2+hit*3-wind*2)
	var y := 56+roundi(sin(beat)*1.3-absf(walk)*2+wind*3+drop*9)
	match id:
		0: fungus(x,y)
		1: mantis(x,y)
		2: hart(x,y)
		3: tusker(x,y)
		4: roots(x,y)
		5: shrine(x,y)
		6: huntsman(x,y)
		7: hornet(x,y)
		8: blossom(x,y)
		9: owl(x,y)

# Edge shadow, face, broad secondary highlight and single-pixel glint.
func shell(x,y,w,h,pal):
	p.oval(x,y,w+1,h+1,BLACK)
	p.oval(x,y,w,h,pal[0])
	p.oval(x,y-1,w-1,h-1,pal[1])
	p.oval(x-1,y-2,w-2,h-2,pal[2])
	p.line(x-w+2,y-2,x-2,y-h,pal[3])
	p.box(x-1,y-h,2,1,WHITE)

func rod(x: float,y: float,u: float,v: float,w: int,pal):
	p.line(x,y,u,v,BLACK,w+3)
	p.line(x,y,u,v,pal[1],w)
	p.line(x-1,y-1,u-1,v-1,pal[3])

func thorn(x: float,y: float,u: float,v: float,w: int,pal):
	var n := Vector2(v-y,x-u).normalized()
	var a := Vector2(x,y)+n*w
	var b := Vector2(x,y)-n*w
	p.poly([x,y,a.x,a.y,u,v,b.x,b.y],pal[1])
	p.poly([x,y,a.x,a.y,u,v],pal[2])
	p.line(a.x,a.y,u,v,BLACK)
	p.line(b.x,b.y,u,v,BLACK)
	p.line(x,y,u,v,pal[3])

func spark(x,y,color):
	p.oval(x,y,4,4,BLACK)
	p.oval(x,y,3,3,color)
	p.box(x-1,y-2,2,4,WHITE)
	p.dot(x+2,y+1,PLUM[1])

func eye(x,y,color):
	p.box(x-3,y-2,7,5,BLACK)
	p.box(x-2,y,5,2,color)
	p.dot(x+1,y,WHITE)

func boots(x: int,y: int,pal):
	for s: int in [-1,1]:
		var u := x+s*7+roundi(s*walk*5)
		var v := 77-roundi(maxf(0,s*cos(beat))*absf(walk)*5)
		rod(x+s*4,y,u,v-1,5,pal)
		shell(u+1,v,5,3,pal)
		p.line(u-2,v+2,u+6,v+2,BLACK,2)

func fungus(x: int,y: int):
	boots(x,y,WOOD)
	shell(x,y+3,11,12,MOSS)
	for j in 4:
		p.line(x-8,y+1+j*3,x+4,y+4+j*3,BLACK,2)
		p.line(x-8,y+j*3,x+4,y+3+j*3,WOOD[3])
	# Hook on an articulated vine. The forearm uncurls at contact.
	var u := x+16+roundi(hit*17-wind*9)
	var v := y+7-roundi(hit*10+wind*17)
	rod(x+4,y+2,u,v,4,WOOD)
	rod(u,v+4,u+2,v-10,3,IVORY)
	thorn(u+2,v-9,u+10,v-5,4,IVORY)
	shell(u,v,4,5,MOSS)
	shell(x-10,y+4,7,9,WOOD)
	shell(x-12,y+4,4,5,BLOOD)
	p.oval(x+2,y-7,10,9,BLACK)
	for i in [-3,6]:
		eye(x+i,y-6,HONEY)
	for i in 5:
		thorn(x-5+i*3,y-2,x-4+i*3,y+2+i%2*3,2,IVORY)
	var h := y-11-roundi(wind*4)
	shell(x,h,20,5,IVORY)
	for j in 10:
		p.line(x-17+j*4,h+1,x-15+j*3,h+4,WOOD[1])
	shell(x-2,h-5,16,10,BLOOD)
	p.oval(x,h-2,21,4,BLOOD[1])
	for i in 7:
		p.oval(x-15+i*5,h-4-i*7%9,2,1,IVORY[3])
		p.dot(x-16+i*5,h-3-i*7%9,BLOOD[0])
	thorn(x-7,h-15,x-16,h-22+sin(beat)*2,4,MOSS)

func mantis(x: int,y: int):
	for s: int in [-1,1]:
		var foot := x+s*18+s*walk*5
		rod(x,y+5,x+s*16,y-1,3,MOSS)
		rod(x+s*16,y-1,foot,78,2,MOSS)
		p.line(foot-1,79,foot+3,79,IVORY[2])
		thorn(x-3,y-8,x-24,62+s*10+sin(beat)*4,6,PLUM)
	for j in 4:
		shell(x-j*2,y-3+j*4,5+j,5,MOSS)
		p.box(x-j*2,y-5+j*4,2,3,HONEY)
	for s: int in [-1,1]:
		var a := x+s*14+hit*13
		var b := y-6-wind*12+s*sin(beat)*3
		rod(x,y,a,b,3,MOSS)
		var u := a+s*7+hit*4
		var v := b+17-wind*23-hit*7
		rod(a,b,u,v,3,PLUM)
		shell(u,v,4,4,MOSS)
		thorn(u,v,u+5+hit*1,v-18+hit*13,5,IVORY)
		for i in 3:
			p.dot(u+2+i,v-4-i*3,BLOOD[2])
		p.line(x+4,y-16,x+s*9,y-27+s*sin(beat)*3,MOSS[3])
	shell(x+3,y-12,9,7,MOSS)
	for i in [-2,9]:
		spark(x+i,y-11,HONEY)
	thorn(x+3,y-9,x+5,y-3,3,IVORY)

func paws(x: int,y: int,pal):
	for i in 4:
		var u := x-14+i%2*26+i/2*5
		var d := walk*(1 if i in [0,3] else -1)
		rod(u,y,u+d*5-3,70,4,pal)
		rod(u+d*5-3,70,u+d*9,77-absf(d)*3,3,pal)
		p.box(u+d*9-2,76-absf(d)*3,6,4,BLACK)
		p.box(u+d*9,76-absf(d)*3,3,2,pal[3])

func hart(x: int,y: int):
	paws(x,y,STEEL)
	thorn(x-14,y,x-27,y-9+sin(beat)*5,5,IVORY)
	shell(x-3,y,17,9,STEEL)
	for j in 6:
		p.line(x-11+j*4,y-5,x-15+j*4,y+3,BLACK,3)
		p.line(x-11+j*4,y-6,x-15+j*4,y+1,IVORY[2])
	var u := x+13+hit*4-wind*5
	var v := y-14+hit*13-wind*4
	rod(x+8,y,u,v,10,STEEL)
	for s: int in [-1,1]:
		var a := u+s*11
		var b := v-7
		rod(u,v-2,a,b,3,WOOD)
		for j in 3:
			var z := a-j*s*5
			var tip := z+s*(5-j)+hit*2
			rod(z,b+j*2,tip,b-8-j*2,2,WOOD)
			p.box(tip-1,b-10-j*2,2,3,ICE)
	shell(u,v,8,8,IVORY)
	thorn(u,v+3,u+11,v+14,6,IVORY)
	p.box(u+8,v+10,3,3,BLACK)
	eye(u+3,v,ICE)
	for j in 3:
		thorn(x+10+j*3,y,x+11+j*3,y+13-j*3,3,MOSS)

func tusker(x: int,y: int):
	paws(x-3,y+4,WOOD)
	for j in 6:
		thorn(x-17+j*5,y-7,x-25+j*5-wind*4,y-16-j*2+hit*9,5,BLOOD)
	for j in 4:
		var a := x-13+j*8
		shell(a,y+1,10,14,STEEL)
		p.line(a-5,y-8,a-6,y+6,BLACK,3)
		for k in 3:
			p.box(a-7,y-7+k*5,2,2,HONEY)
	var u := x+16+hit*5
	var v := y+2+wind*6-hit*7
	shell(u,v,11,12,WOOD)
	p.oval(u+9,v+5,7,5,BLACK)
	p.oval(u+9,v+4,6,4,BLOOD[1])
	for i in [9,13]:
		p.box(u+i,v+3,2,3,BLACK)
	eye(u+3,v-1,HONEY)
	thorn(u-6,v-7,u-11,v-17,5,STEEL)
	thorn(u+2,v+8,u+11,v+12,5,IVORY)
	thorn(u+10,v+10,u+17+hit*2,v-4,4,IVORY)
	spark(x-12,y+1,HONEY)

func roots(x: int,y: int):
	boots(x,y,WOOD)
	for s: int in [-1,1]:
		var a := x+s*17
		var b := y-12+sin(beat+s)*2
		rod(x,y-3,a,b,7,WOOD)
		rod(a,b,a+s*6,b-14,3,WOOD)
		for j in 3:
			thorn(a+s*(6-j*3),b-6-j*4,a+s*(14-j*3),b-14-j*3,4,MOSS)
		var u := x+s*20+hit*8
		var v := y+8+hit*4-wind*20+s*walk*5
		rod(a,b+8,u,v,8,WOOD)
		shell(u,v,8,10,WOOD)
		for i in 3:
			p.line(u-5+i*4,v-3,u-4+i*4,v+7,WOOD[0],2)
			p.box(u-4+i*4,v-2,2,5,IVORY[2])
		spark(a,b,ICE)
	shell(x,y,13,16,WOOD)
	for i in 6:
		p.line(x-10+i*4,y-10,x-8+i*4,y+10,WOOD[0],2)
		p.dot(x-8+i*4,y+9,MOSS[3])
	for s: int in [-1,1]:
		thorn(x+s*4,y-11,x+s*10,y-25,5,IVORY)
		p.line(x+s*2,y-3,x+s*9,y-9,BLACK,5)
		p.line(x+s*2,y-4,x+s*8,y-8,ICE,2)
		thorn(x+s*4,y+3,x+s*7,y+16,4,MOSS)
	spark(x,y+5,ICE)
	p.box(x-1,y-18,3,8,IVORY[3])

func shrine(x: int,y: int):
	# The chapel's stained glass brightens as the snail rings its bell.
	for j in 10:
		var u := x-21+j*5
		var v := 73+sin(beat+j)*2
		shell(u,v,6,5,MOSS)
	var a := x-3
	var b := y+2
	shell(a,b,17,16,STEEL)
	for i in 20:
		var r := i*0.53
		var q := i*0.56
		p.box(a+cos(q)*r-1,b+sin(q)*r-1,3,3,IVORY[1])
		p.dot(a+cos(q)*r,b+sin(q)*r,IVORY[3])
	for s: int in [-1,1]:
		var z := a+s*10
		p.box(z-4,b-19,8,12,BLACK)
		p.box(z-2,b-17,4,10,STEEL[2])
		p.box(z-1,b-16,2,6,HONEY)
		thorn(z,b-18,z,b-29,5,BLOOD)
	p.box(a-6,b-22,13,14,BLACK)
	thorn(a,b-21,a,b-35,8,BLOOD)
	p.box(a-3,b-35,7,1,IVORY[3])
	p.box(a,b-38,1,7,IVORY[3])
	var swing := sin(beat)*(2+wind*2)+hit*4
	shell(a+swing,b-16,4,4,IVORY)
	p.box(a+swing-5,b-13,11,2,HONEY)
	p.dot(a+swing,b-10,WHITE)
	var u := x+19+hit*10
	var v := y+3-wind*9
	rod(x+13,72,u,v,9,MOSS)
	shell(u,v,8,7,MOSS)
	for s: int in [-1,1]:
		rod(u+s*3,v-2,u+s*5,v-11+s*3,2,MOSS)
		spark(u+s*5,v-11+s*3,HONEY)
	p.line(u+2,v+2,u+7,v+1,BLACK,2)

func huntsman(x: int,y: int):
	boots(x,y,STEEL)
	for i in 6:
		thorn(x-5,y-7,x-28+i*4,70+sin(beat+i)*4,6,STEEL)
	shell(x,y+3,10,13,WOOD)
	for j in 4:
		p.line(x-7,y+j*3,x+7,y-3+j*3,WOOD[0],3)
		p.dot(x-4,y+j*3,HONEY)
	shell(x+1,y-11,10,10,STEEL)
	thorn(x+6,y-11,x+18,y-6,5,IVORY)
	eye(x+4,y-13,ICE)
	for i in 3:
		thorn(x-5,y-14,x-17+i*5,y-20-i*4+sin(beat)*2,3,MOSS)
	var u := x+18+hit*3
	var v := y-1-wind*3
	var pull := x+6-wind*14+hit*13
	rod(x+3,y,u,v,4,WOOD)
	rod(x-8,y+4,pull,v,4,STEEL)
	for s: int in [-1,1]:
		rod(u,v,u-6,v+s*18,2,IVORY)
		p.line(u-6,v+s*18,pull,v,ICE)
		thorn(u-5,v+s*16,u-12,v+s*21,3,MOSS)
	p.line(pull,v,u+9,v,WHITE)
	thorn(u+6,v,u+14,v,3,IVORY)
	spark(u,v,ICE)

func hornet(x: int,y: int):
	y += roundi(sin(beat)*3)
	for s: int in [-1,1]:
		for i in 2:
			var u := x-15+s*10-i*6
			var v := y-18+sin(beat*3)*10+i*6
			thorn(x,y,u,v,9-i*3,STEEL)
			p.line(u+2,v+4,x-3,y-4,ICE)
			p.dot(u+3,v+6,WHITE)
	for i in 4:
		var a := x-18+i*5
		var b := y+sin(beat+i)*2+i*2
		shell(a,b,5,5+i,IVORY if i%2 else STEEL)
	thorn(x-20,y,x-31,y+5,4,IVORY)
	for j in 3:
		rod(x-5+j*5,y+8,x-12+j*7,76-j+sin(beat+j)*3,2,WOOD)
	shell(x+3,y+1,10,10,BLOOD)
	shell(x+13,y-4,10,9,IVORY)
	for i in [10,18]:
		thorn(x+i,y-9,x+i+5,y-19,3,STEEL)
		spark(x+i,y-4,BLOOD[3])
	var u := x+17-wind*6+hit*7
	var v := y+10
	rod(x-2,v,u,v,6,STEEL)
	for j in 3:
		p.box(u-j*5,v-4,2,8,HONEY)
	thorn(u,v,u+12,v,4,MOSS)
	p.line(u,v,u+10,v,ICE)

func blossom(x: int,y: int):
	var a := x+sin(beat)*4
	var b := y-8-wind*5
	rod(x-3,76,x-10,61,6,MOSS)
	rod(x-10,61,a,b,6,MOSS)
	for s: int in [-1,1]:
		for j in 3:
			thorn(x,77,x+s*(24-j*6),72-j*6+sin(beat+j)*2,5,MOSS)
	for i in 10:
		var q := TAU*i/10+sin(beat)*0.14+wind*0.3
		var r := 21+3*(i%2)-wind*6+hit*5
		var u := a+cos(q)*r
		var v := b+sin(q)*r*0.83
		thorn(a,b,u,v,8,PLUM if i%2 else BLOOD)
		p.box(u-1,v-1,2,2,HONEY)
	shell(a,b,11,11,BLOOD)
	p.oval(a,b,8,8,BLACK)
	for i in 9:
		var q := TAU*i/9+beat
		p.box(a+cos(q)*8-1,b+sin(q)*8-1,2,2,IVORY[3])
	spark(a+hit*3,b,ICE)
	p.box(a-1+hit*3,b-3,2,6,MOSS[0])

func owl(x: int,y: int):
	boots(x,y,IVORY)
	shell(x,y+3,11,15,PLUM)
	for s: int in [-1,1]:
		for i in 6:
			var u := x+s*(28-i*3+hit*4)
			var v := y+9+i*2+sin(beat)*3-wind*23-hit*14
			thorn(x+s*7,y-8,u,v,6,STEEL if i%2 else PLUM)
			p.line(u,v,u-s*3,v-2,IVORY[2],2)
		shell(x+s*9,y+1,5,6,IVORY)
		for j in 3:
			thorn(x+s*4,y+5+j*3,x+s*7,y+11+j*3,3,PLUM)
	shell(x,y-10,13,11,STEEL)
	for s: int in [-1,1]:
		thorn(x+s*7,y-14,x+s*15,y-27,6,IVORY)
		shell(x+s*6,y-10,6,6,IVORY)
		spark(x+s*6,y-10,HONEY)
	thorn(x,y-8,x+1,y-1,4,IVORY)
	spark(x,y+5,ICE)
	for j in 3:
		var q := beat+j*TAU/3
		var a := x+cos(q)*(23+wind*4)
		var b := y-20+sin(q)*8
		p.oval(a,b,2,2,PLUM[2])
		p.box(a,b-2,1,5,ICE)
		p.dot(a,b,WHITE)
