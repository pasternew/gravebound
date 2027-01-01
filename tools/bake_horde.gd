extends SceneTree

const Pixels = preload("res://tools/pixels.gd")
const INK := "100d21"
const LIGHT := "fff0bc"
const BONE := "e2c29e"
const DIM := "8e6864"
const GOLD := "edac55"
const RUST := "994944"
const STEEL := "596181"
const PALE := "b0bfd0"
const RED := "f73949"
const MAGIC := "76ffe1"
const SKULL := [
	"...#####....",
	".##llwww##..",
	"#llwwwwwmd#.",
	"#lwwwmwwmm#.",
	"#wwmmmmmmd#.",
	"#mw###m###d#",
	"#d#rr#d#rr##",
	".#m##m#m##d#",
	"..#mw###wm#.",
	"..#lmwmwmd#.",
	"...#dmdmd#..",
	"....#####..."
]
const HELM := [
	".......gg......",
	".....##lg##....",
	"...##ppggss##..",
	"..#ppspsgsssh#.",
	".#psssshgshsh#.",
	".#sshhshghhhh#.",
	"#ggggggglggggg#",
	"#sh###hgg#####.",
	"#shhrr#gg#rr#..",
	"#sh###sgg###h#.",
	".#hsgshgsghsh#.",
	".#hhshsgshshh#.",
	"..##hshgshh##..",
	"....##hgh##....",
	"......###......"
]
const HOOD := [
	"......####....",
	"....##lppp#...",
	"...#ppppppp#..",
	"..#ppssppssp#.",
	".#psspplppssp#",
	".#sspplhhlpss#",
	"#psspl####lps#",
	"#sspl######lp#",
	"#spl#rr##rr#p#",
	"#ssh#rr##rr#h#",
	".#sh########h#",
	"..#h#mm##mm##.",
	"...##hhhh##...",
	".....####....."
]
var p: Pixels
var gait := 0.0
var bob := 0.0
var prep := 0.0
var strike := 0.0
var wave := 0.0
var slump := 0.0
var beat := 0.0
var released := false
var dying := false

func _initialize() -> void:
	var atlas := Pixels.new(96*24,96*12)
	var preview := Pixels.new(96*6,96*6)
	preview.img.fill(Color("273048"))
	for kind in 6:
		for state in 6:
			for i in 8:
				p = Pixels.new(96,96)
				var t := i/7.0
				beat = i*TAU/8
				released = state==3
				dying = state==4
				wave = sin(beat)
				gait = wave if state==1 or (kind==1 and released) else 0
				prep = smoothstep(0,1,t) if state==2 else 0
				# _execute applies damage as ATTACK starts. Lead with the contact pose.
				strike = 1.0-smoothstep(0.08,1.0,t) if released else 0
				slump = t if dying else (1-t if state==5 else 0)
				bob = roundf(wave-absf(gait)*2+prep*2-strike*3)
				if kind==1:
					hound()
				elif kind==5:
					king()
				else:
					humanoid(kind)
				if slump>0:
					remains(kind)
				var used := p.img.get_used_rect()
				assert(used.position.x>0 and used.position.y>0 and used.end.x<96 and (used.end.y<96 or slump>0),str([kind,state,i,used]))
				var clip := 84-roundi(11*slump)
				atlas.img.blit_rect(p.img,Rect2i(0,0,96,clip),Vector2i((state%3*8+i)*96,(kind*2+state/3)*96))
				if i==[1,3,7,0,4,5][state]:
					preview.img.blend_rect(p.img,Rect2i(0,0,96,clip),Vector2i(state*96,kind*96))
	preview.img.resize(1152,1152,Image.INTERPOLATE_NEAREST)
	preview.save("res://captures/horde.png")
	atlas.save("res://art/horde.png")
	print("PASS 288 enemy frames")
	quit()

func limb(a:Vector2,b:Vector2,tone:String,width:int) -> void:
	p.line(a.x,a.y,b.x,b.y,INK,width+2)
	p.line(a.x,a.y,b.x,b.y,tone,width)
	p.line(a.x-1,a.y-1,b.x-1,b.y-1,LIGHT if tone==BONE else PALE)

func gem(x,y,w,c) -> void:
	p.poly([x,y-w-1,x+w,y,x,y+w+1,x-w,y],INK)
	p.poly([x,y-w,x+w-1,y,x,y+w,x-w+1,y],c)
	p.line(x-1,y-1,x,y-w+2,LIGHT)

func mask(x,y,rows:Array,scale:int,cloth:String,trim:String,eyes:String) -> void:
	var colors := {"#":INK,"m":BONE,"d":DIM,"l":LIGHT,"w":"f6daaa","r":eyes,"s":cloth,"p":trim,"g":GOLD,"h":"352538"}
	for j in rows.size():
		for k in rows[j].length():
			var key: String = rows[j][k]
			if colors.has(key):
				p.box(x+k*scale,y+j*scale,scale,scale,colors[key])

func shoulder(x,y,s,w) -> void:
	p.oval(x,y,w,round(w*0.7),INK)
	p.oval(x,y-1,w-1,round(w*0.58),STEEL)
	p.line(x-w+1,y+1,x+w-1,y+1,GOLD,2)
	p.line(x-w+3,y-3,x+w-3,y-4,PALE,2)
	p.poly([x,y-3,x+s*w,y-w-5,x+s*w,y+2],"322544")
	p.line(x,y-3,x+s*w,y-w-5,GOLD)
	p.oval(x,y,2,2,RUST)
	p.dot(x,y,LIGHT)

func remains(kind:int) -> void:
	# The body breaks into hot fragments on death, rises from cold embers on spawn.
	var bounds := p.img.get_used_rect()
	var base := 81-roundi(11*slump)
	for y in range(bounds.position.y,bounds.end.y):
		for x in range(bounds.position.x,bounds.end.x):
			var c := p.img.get_pixel(x,y)
			if not c.a:
				continue
			var erosion := posmod((x/2)*13+(y/2)*7+x*y/8,41)
			if erosion<slump*36-6:
				p.dot(x,y,Color.TRANSPARENT)
			elif erosion<slump*36-4:
				p.dot(x,y,GOLD if dying else MAGIC)
	for j in (22 if kind==5 else 11):
		var u := fposmod(j*0.73+slump,1)
		var x := 48+(j*29%33-16)*(slump+0.6)
		var y := base-u*(26 if kind!=5 else 44)
		p.box(x,y,2,2,RUST if dying else "23858c")
		p.dot(x,y,LIGHT if dying else MAGIC)

func ghost_fire(x:float,y:float,h:int,hot:bool) -> void:
	for j in h:
		var w := int((h-j)*0.29)
		var cx := x+sin(beat+j*0.5)*j*0.34
		p.box(cx-w,y-j,w*2+1,1,"bf293c" if hot else "3866a0")
		if w>0:
			p.box(cx-w+1,y-j,w*2-1,1,"ff8f3c" if hot else MAGIC)
		if j<h/3:
			p.dot(cx,y-j,LIGHT)

func cloth(x:float,y:float,length:int,shade:String,edge:String) -> void:
	for i in 2:
		var tail := Vector2(x-length+i*6,y+i*6+sin(beat+i)*3+prep*4-strike*7)
		var mid := Vector2(x-length*0.53,y-3+i*4+cos(beat+i)*2)
		p.poly([x,y-2,mid.x,mid.y-2,tail.x,tail.y-1,tail.x+3,tail.y+1,tail.x+1,tail.y+4,mid.x,mid.y+3,x,y+4],INK)
		p.poly([x,y-1,mid.x,mid.y-1,tail.x+2,tail.y,tail.x+5,tail.y+1,tail.x+2,tail.y+3,mid.x,mid.y+2,x,y+3],shade)
		p.line(x,y-1,mid.x,mid.y-1,edge)
		p.line(mid.x,mid.y-1,tail.x+2,tail.y,edge)

func jewel(x:float,y:float,w:int,c:String) -> void:
	gem(x,y,w,c)
	p.poly([x,y-w+1,x+w-1,y,x,y+w-1],Color(c).darkened(0.29))
	p.poly([x-w+1,y,x,y+1,x,y+w-1],Color(c).darkened(0.5))
	p.line(x-1,y-w+2,x-w+2,y-1,Color(c).lightened(0.65))
	p.dot(x-1,y-1,LIGHT)

func humanoid(kind:int) -> void:
	var big := kind==2
	var mage := kind==4
	var archer := kind==3
	var x := 48+roundi(strike*6-prep*3+slump*6)
	var y := 62+bob+(0 if not big else -7)+roundi(slump*16)
	var robe := "4b3267" if mage else "20434a"
	var edge := "ae80d3" if mage else "61a98e"
	if big:
		y += strike*10
		cloth(x-3,y-16,26,"8b1739","df3950")
	elif mage:
		cloth(x-4,y-7,21,robe,edge)
	elif archer:
		for i in 3:
			var tip := Vector2(x-18+i*3,y-14-i*2)
			p.line(x-5,y,tip.x,tip.y,DIM,2)
			p.line(tip.x,tip.y,tip.x+3,tip.y+3,GOLD,2)
			p.dot(tip.x,tip.y,LIGHT)
		limb(Vector2(x-6,y),Vector2(x-12,y-9),RUST,5)
	else:
		cloth(x-4,y-5,21,"a31e42","f84a4c")
	for side:int in [-1,1]:
		var a := Vector2(x+side*4,y+2)
		var lift := maxf(0,cos(beat)*side*absf(gait))*9
		var b := Vector2(48+side*(6+6*gait+strike*4),78-lift)
		var knee := a.lerp(b,0.56)+Vector2(2+lift*0.5,0)
		limb(a,knee,STEEL if big else DIM,6 if big else 3)
		limb(knee,b,STEEL if big else BONE,6 if big else 3)
		p.box(knee.x-3,knee.y-1,6,3,INK)
		p.box(knee.x-2,knee.y-1,4,1,GOLD if big else RUST)
		p.oval(b.x+1,b.y,5 if big else 3,3,INK)
		p.box(b.x-2,b.y-2,6,2,DIM)
		p.box(b.x+1,b.y-2,3,1,PALE if big else BONE)
	if mage or archer:
		var w := 13 if mage else 9
		p.poly([x-5,y-8,x+6,y-8,x+w,y+15,x+2,y+13,x-4,y+18,x-w-3,y+15],INK)
		p.poly([x-4,y-8,x+5,y-8,x+w-1,y+13,x+2,y+11,x-4,y+16,x-w-1,y+14],robe)
		p.line(x-4,y-6,x-w,y+12,edge,2)
		p.line(x-1,y-6,x-4,y+13,edge)
		p.line(x+3,y,x+7,y+11,"1c1931",2)
		if mage:
			for i in 5:
				var hem := x-13+i*5+wave*2
				p.poly([hem-2,y+11,hem+1,y+16+sin(beat+i)*2,hem+3,y+10],robe)
				p.dot(hem,y+12,MAGIC)
		else:
			p.line(x-6,y-5,x+6,y+5,INK,4)
			p.line(x-6,y-5,x+6,y+5,RUST,2)
			p.dot(x+2,y+1,GOLD)
	else:
		p.oval(x,y,8 if not big else 12,9,INK)
		for j in 4:
			p.line(x-6,y-6+j*3,x,y-4+j*3,DIM,2)
			p.line(x+6,y-6+j*3,x,y-4+j*3,BONE,2)
		p.box(x,y-6,2,12,LIGHT)
	p.box(x-7,y+5,15,4,"431f31")
	p.box(x-7,y+5,15,1,GOLD)
	gem(x+1,y+6,3,GOLD)
	var arm := Vector2(x+12+strike*5,y-2-prep*(4 if archer else 8)+gait*2)
	limb(Vector2(x+5,y-5),arm,BONE,5 if big else 3)
	if mage:
		var top := arm+Vector2(4+strike*7,-18-wave*2)
		limb(arm+Vector2(-2,15),top,RUST,2)
		for side:int in [-1,1]:
			var prong := top+Vector2(6*side,-6)
			p.line(top.x,top.y+5,prong.x,prong.y,INK,4)
			p.line(top.x,top.y+5,prong.x,prong.y,GOLD,2)
			p.dot(prong.x,prong.y,LIGHT)
		ghost_fire(top.x,top.y-2,9+int(prep*6),false)
		jewel(top.x,top.y,5,MAGIC)
		var palm := Vector2(x-13,y+1-prep*6)
		p.oval(palm.x,palm.y,5,4,INK)
		p.oval(palm.x,palm.y-1,4,3,"6c4f9b")
		ghost_fire(palm.x,palm.y-3,7+int(6*prep),false)
	elif archer:
		var nock := arm-Vector2(13*prep+wave,0)
		for side:int in [-1,1]:
			var end := arm+Vector2(-3,side*14)
			var mid := arm+Vector2(4,side*8)
			p.line(end.x,end.y,nock.x,nock.y,LIGHT)
			limb(arm+Vector2(5,0),mid,RUST,2)
			limb(mid,end,RUST,2)
			p.box(end.x-1,end.y-1,3,2,GOLD)
		if not released:
			p.box(nock.x-1,nock.y-1,23,2,INK)
			p.box(nock.x,nock.y-1,21,1,GOLD)
			p.poly([nock.x+18,nock.y-3,nock.x+24,nock.y,nock.x+18,nock.y+2],PALE)
		limb(Vector2(x-7,y-4),nock,robe,3)
	else:
		var d := Vector2.from_angle(-1.16-prep*0.86+strike*1.60)
		var tip := arm+d*(14 if big else 19)
		limb(arm,tip,STEEL,4 if big else 3)
		if big:
			maul(tip,d)
		else:
			var guard := d.orthogonal()*5
			p.line(arm.x-guard.x,arm.y-guard.y,arm.x+guard.x,arm.y+guard.y,GOLD,2)
			p.line(arm.x+2,arm.y-1,tip.x+1,tip.y-1,PALE)
			p.dot(tip.x,tip.y,LIGHT)
		var wrist := Vector2(x-10,y+5-gait*4-prep*4)
		limb(Vector2(x-6,y-5),wrist,BONE,4)
		if big:
			shoulder(wrist.x,wrist.y,-1,6)
		else:
			buckler(wrist)
	if big:
		shoulder(x-9,y-7,-1,8)
		shoulder(x+8,y-7,1,7)
		mask(x-7,y-21,HELM,1,STEEL,PALE,RED)
		for i in 3:
			p.box(x-4+i*4,y+8,3,5,STEEL)
			p.box(x-4+i*4,y+9,3,1,GOLD)
	elif mage or archer:
		mask(x-6,y-18,HOOD,1,robe,edge,MAGIC if mage else "ffe777")
		gem(x,y-4,3,edge)
		if mage:
			for side:int in [-1,1]:
				p.poly([x+side*4,y-14,x+side*11,y-22,x+side*8,y-11],INK)
				p.line(x+side*5,y-13,x+side*10,y-20,GOLD)
			gem(x+1,y-15,3,MAGIC)
		else:
			p.line(x-4,y-7,x+6,y-7,edge,2)
			p.box(x-1,y-7,5,1,"366562")
	else:
		p.line(x-7,y-5,x+6,y-3,"c2344e",4)
		mask(x-4,y-16,SKULL,1,STEEL,PALE,RED)
		p.box(x-3,y-14,3,1,DIM)
		p.dot(x,y-13,DIM)

func buckler(at:Vector2) -> void:
	p.oval(at.x,at.y,7,8,INK)
	p.oval(at.x,at.y,6,7,RUST)
	p.oval(at.x,at.y,5,6,"39273e")
	for i in [-1,1]:
		p.box(at.x+i*3,at.y-4,1,9,STEEL)
		p.dot(at.x+i*4,at.y-5,GOLD)
		p.dot(at.x+i*4,at.y+5,GOLD)
	gem(at.x,at.y,4,"cc3446")

func maul(at:Vector2,d:Vector2) -> void:
	var n := d.orthogonal()
	for side:int in [-1,1]:
		var edge := at+n*8*side
		limb(at,edge,STEEL,8)
		p.line(edge.x-3*d.x,edge.y-3*d.y,edge.x+3*d.x,edge.y+3*d.y,GOLD,2)
		p.dot(edge.x,edge.y,LIGHT)
	jewel(at.x,at.y,5,RED)

func hound() -> void:
	var x := 48+roundi(strike*6-prep*4)
	var y := 70+bob+slump*9+roundf(prep*2-strike)
	for s in [-1,1]:
		for j in [-1,1]:
			var a := Vector2(x+s*7,y)
			var b := Vector2(x+s*9+j*(3+gait*5),79-maxf(0,s*gait*j)*4)
			limb(a,b,"702437",3)
			p.box(b.x,b.y,4,2,BONE)
	var tail := Vector2(x-26,y-9+cos(beat)*4)
	limb(Vector2(x-8,y),Vector2(x-18,y+2),RUST,3)
	limb(Vector2(x-18,y+2),tail,RUST,2)
	ghost_fire(tail.x,tail.y,8,true)
	p.oval(x,y,13,7,INK)
	p.oval(x,y-2,11,5,"9b2940")
	for i in 5:
		p.poly([x+i*4-12,y-3,x+i*4-16,y-10-i,x+i*4-6,y-5],"e44843")
		p.line(x+i*4-10,y-4,x+i*4-7,y+2,BONE,2)
	p.poly([x+2,y-2,x+4,y-15,x+10,y-10,x+14,y-14,x+15,y-4,x+21,y-2,x+20,y+4,x+9,y+6],INK)
	p.line(x+6,y-8,x+14,y-4,"e44843",3)
	p.box(x+11,y-4,4,2,"fff477")
	p.line(x+7,y-9,x+10,y-5,BONE,2)
	p.line(x+11,y-6,x+18,y-2,BONE,2)
	p.box(x+17,y-2,4,2,DIM)
	p.dot(x+18,y-2,BONE)
	p.line(x+1,y-10,x+6,y+4,INK,3)
	p.line(x+1,y-10,x+6,y+4,RUST)
	for i in 3:
		p.box(x+1+2*i,y-9+5*i,2,2,GOLD)
	var jaw := roundf((prep+strike)*4)
	p.poly([x+10,y+1,x+20,y+2,x+19,y+5+jaw,x+12,y+5],INK)
	p.line(x+11,y+2,x+19,y+3+jaw,RED)
	for i in 3:
		p.box(x+13+i*3,y,1,2+i%2,LIGHT)
		p.dot(x+14+i*2,y+3+jaw,BONE)
	for i in 3:
		p.dot(x-14+i*4,y-9-i+wave,GOLD)

func king() -> void:
	var x := 48+roundi(strike*3)
	var y := 46+bob+slump*16
	for s in [-1,1]:
		var edge: float = x+s*(24+wave*2)
		p.poly([x,y-7,x+s*17,y-5,edge,78,x+s*12,74,x+s*5,82,x,76],INK)
		p.poly([x,y-5,x+s*16,y-4,edge-s*2,76,x+s*12,71,x+s*6,80,x,74],"691937")
		p.line(x+s*11,y-3,edge-s*2,74,"ca2847",4)
		p.line(x+s*7,y,edge-s*6,72,GOLD,2)
		for i in 3:
			var hem: float = x+s*(5+i*5)+sin(beat+i)*2
			p.line(x+s*5,y+2,hem,72+i%2*2,"391531",2)
			p.dot(hem,75,GOLD)
	p.oval(x,y+5,15,16,INK)
	for j in 5:
		for s in [-1,1]:
			p.line(x,y+4*j,x+s*(12-j),y-4+4*j,DIM,4)
			p.line(x,y-1+4*j,x+s*(12-j),y-5+4*j,BONE,2)
	p.box(x-2,y-3,5,21,LIGHT)
	p.box(x-12,y+16,25,5,INK)
	p.box(x-10,y+17,21,2,GOLD)
	jewel(x,y+17,6,RED)
	for s in [-1,1]:
		var a := Vector2(x+s*16,y-3)
		var hand := Vector2(x+s*(25+strike*5),y+9-prep*11+wave*2+strike*7)
		limb(a,hand,BONE,6)
		shoulder(a.x,a.y,s,10)
		p.oval(hand.x,hand.y,6,5,INK)
		p.oval(hand.x,hand.y,5,4,STEEL)
		p.line(hand.x-4,hand.y-2,hand.x+4,hand.y-2,GOLD,2)
		if s==1:
			limb(hand+Vector2(-5,17),hand+Vector2(4,-22),RUST,3)
			for side in [-1,1]:
				p.line(hand.x+4,hand.y-18,hand.x+4+side*8,hand.y-32,GOLD,3)
			jewel(hand.x+4,hand.y-27,7,RED)
		else:
			ghost_fire(hand.x,hand.y-11,15+int(prep*7),false)
			jewel(hand.x,hand.y-10,6+int(prep*3),MAGIC)
		for j in 5:
			var bx: float = x+s*(4+j*3)
			var by := y+3-j+sin(j*PI/4)*3
			p.oval(bx,by,2,2,INK)
			p.box(bx-1,by-1,3,2,GOLD)
			p.dot(bx,by-1,LIGHT)
	mask(x-11,y-25,SKULL,2,STEEL,PALE,RED)
	p.box(x-13,y-25,27,6,INK)
	for i in range(-2,3):
		var a := x+i*6
		var b := y-38+absf(i)*2
		p.poly([a-4,y-21,a,b,a+4,y-21],GOLD)
		p.line(a,b,a,y-22,LIGHT)
		p.box(a-1,y-26,3,2,RUST)
		p.dot(a,b,RED)
	p.box(x-13,y-23,27,3,GOLD)
	gem(x,y-23,5,RED)
