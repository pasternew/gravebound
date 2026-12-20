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

func _initialize() -> void:
	var atlas := Pixels.new(96*24,96*12)
	for kind in 6:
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
				if kind==1:
					hound()
				elif kind==5:
					king()
				else:
					humanoid(kind)
				var used := p.img.get_used_rect()
				assert(used.position.x>0 and used.position.y>0 and used.end.x<96 and (used.end.y<96 or slump>0),str([kind,state,i,used]))
				var clip := 84-roundi(11*slump)
				atlas.img.blit_rect(p.img,Rect2i(0,0,96,clip),Vector2i((state%3*8+i)*96,(kind*2+state/3)*96))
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

func humanoid(kind:int) -> void:
	var big := kind==2
	var mage := kind==4
	var archer := kind==3
	var x := 48+roundi(strike*6-prep*3+slump*6)
	var y := 62+bob+(0 if not big else -7)+roundi(slump*16)
	var robe := "4d257b" if mage else "225046"
	var edge := "bc7cee" if mage else "73b578"
	for side in [-1,1]:
		var a := Vector2(x+side*4,y+2)
		var b := Vector2(48+side*(6+4*gait),78-maxf(0,gait*side)*5)
		limb(a,b,STEEL if big else BONE,6 if big else 3)
		p.oval(b.x+1,b.y,5 if big else 3,3,INK)
		p.box(b.x-2,b.y-2,6,2,DIM)
	if mage or archer:
		var w := 13 if mage else 9
		p.poly([x-5,y-8,x+6,y-8,x+w,y+15,x+2,y+13,x-4,y+18,x-w-3,y+15],INK)
		p.poly([x-4,y-8,x+5,y-8,x+w-1,y+13,x+2,y+11,x-4,y+16,x-w-1,y+14],robe)
		p.line(x-4,y-6,x-w,y+12,edge,2)
		p.line(x-1,y-6,x-4,y+13,edge)
		p.line(x+3,y,x+7,y+11,"1c1931",2)
		if mage:
			for i in 5:
				p.dot(x-15+i*6,y+16+wave*3,MAGIC)
	else:
		p.oval(x,y,8 if not big else 12,9,INK)
		for j in 4:
			p.line(x-6,y-6+j*3,x,y-4+j*3,DIM,2)
			p.line(x+6,y-6+j*3,x,y-4+j*3,BONE,2)
		p.box(x,y-6,2,12,LIGHT)
	p.box(x-7,y+5,15,4,"431f31")
	p.box(x-7,y+5,15,1,GOLD)
	gem(x+1,y+6,3,GOLD)
	var arm := Vector2(x+10+strike*(2 if big else 6),y-2-prep*8)
	limb(Vector2(x+5,y-5),arm,BONE,5 if big else 3)
	if mage:
		limb(arm+Vector2(-1,15),arm+Vector2(3,-17),RUST,2)
		gem(arm.x+3,arm.y-20-wave*2,5,MAGIC)
		p.oval(x-12,y+1,4,4,"2e2354")
		p.oval(x-12,y,2,2,MAGIC)
	elif archer:
		for side in [-1,1]:
			var end := arm+Vector2(-3,side*13)
			p.line(end.x,end.y,arm.x-prep*10,arm.y,LIGHT)
			limb(arm+Vector2(4,0),end,RUST,2)
		p.line(arm.x-prep*10,arm.y,arm.x+9,arm.y,GOLD)
		p.oval(arm.x+10,arm.y,2,1,PALE)
		limb(Vector2(x-7,y-4),arm-Vector2(prep*10,0),robe,3)
	else:
		var d := Vector2.from_angle(-1.16-prep*0.81+strike*1.52)
		var tip := arm+d*(18 if big else 17)
		limb(arm,tip,STEEL,4 if big else 3)
		if big:
			p.oval(tip.x,tip.y,8,7,INK)
			p.oval(tip.x,tip.y,7,6,STEEL)
			p.box(tip.x-6,tip.y-3,13,3,PALE)
			gem(tip.x,tip.y,4,RUST)
		else:
			p.line(arm.x-4,arm.y-3,arm.x+4,arm.y+1,GOLD,2)
		limb(Vector2(x-6,y-5),Vector2(x-9,y+6-gait*4),BONE,4)
	if big:
		shoulder(x-9,y-7,-1,8)
		shoulder(x+8,y-7,1,7)
		mask(x-7,y-21,HELM,1,STEEL,PALE,RED)
	elif mage or archer:
		mask(x-6,y-18,HOOD,1,robe,edge,MAGIC if mage else "ffe777")
		gem(x,y-4,3,edge)
	else:
		p.line(x-7,y-5,x+6,y-3,"c2344e",4)
		mask(x-4,y-16,SKULL,1,STEEL,PALE,RED)

func hound() -> void:
	var x := 48+roundi(strike*6-prep*4)
	var y := 70+bob+slump*9
	for s in [-1,1]:
		for j in [-1,1]:
			var a := Vector2(x+s*7,y)
			var b := Vector2(x+s*9+j*(3+gait*5),79-maxf(0,s*gait*j)*4)
			limb(a,b,"702437",3)
			p.box(b.x,b.y,4,2,BONE)
	p.line(x-9,y,x-21,y-8+gait*4,INK,5)
	p.line(x-10,y-2,x-21,y-10+gait*4,RED,2)
	p.oval(x,y,13,7,INK)
	p.oval(x,y-2,11,5,"9b2940")
	for i in 5:
		p.poly([x+i*4-12,y-3,x+i*4-16,y-10-i,x+i*4-6,y-5],"e44843")
		p.line(x+i*4-10,y-4,x+i*4-7,y+2,BONE,2)
	p.poly([x+2,y-2,x+4,y-15,x+10,y-10,x+14,y-14,x+15,y-4,x+21,y-2,x+20,y+4,x+9,y+6],INK)
	p.line(x+6,y-8,x+14,y-4,"e44843",3)
	p.box(x+11,y-4,4,2,"fff477")
	p.box(x+12,y+1,8,1,RED)
	p.box(x+14,y,2,4,LIGHT)

func king() -> void:
	var x := 48+roundi(strike*3)
	var y := 46+bob+slump*16
	for s in [-1,1]:
		var edge: float = x+s*(24+wave*2)
		p.poly([x,y-7,x+s*17,y-5,edge,78,x+s*12,74,x+s*5,82,x,76],INK)
		p.poly([x,y-5,x+s*16,y-4,edge-s*2,76,x+s*12,71,x+s*6,80,x,74],"691937")
		p.line(x+s*11,y-3,edge-s*2,74,"ca2847",4)
		p.line(x+s*7,y,edge-s*6,72,GOLD,2)
	p.oval(x,y+5,15,16,INK)
	for j in 5:
		for s in [-1,1]:
			p.line(x,y+4*j,x+s*(12-j),y-4+4*j,DIM,4)
			p.line(x,y-1+4*j,x+s*(12-j),y-5+4*j,BONE,2)
	p.box(x-2,y-3,5,21,LIGHT)
	p.box(x-12,y+16,25,5,INK)
	p.box(x-10,y+17,21,2,GOLD)
	gem(x,y+17,6,RED)
	for s in [-1,1]:
		var a := Vector2(x+s*16,y-3)
		var hand := Vector2(x+s*(25+strike*5),y+9-prep*14+wave*2)
		limb(a,hand,BONE,6)
		shoulder(a.x,a.y,s,10)
		p.oval(hand.x,hand.y,6,5,INK)
		p.oval(hand.x,hand.y,5,4,STEEL)
		p.line(hand.x-4,hand.y-2,hand.x+4,hand.y-2,GOLD,2)
		if s==1:
			limb(hand+Vector2(-5,21),hand+Vector2(4,-22),RUST,3)
			for side in [-1,1]:
				p.line(hand.x+4,hand.y-18,hand.x+4+side*8,hand.y-32,GOLD,3)
			gem(hand.x+4,hand.y-27,7,RED)
		else:
			gem(hand.x,hand.y-10,6+int(prep*3),MAGIC)
	mask(x-11,y-25,SKULL,2,STEEL,PALE,RED)
	p.box(x-13,y-25,27,6,INK)
	for i in range(-2,3):
		var a := x+i*6
		var b := y-38+absf(i)*2
		p.poly([a-4,y-21,a,b,a+4,y-21],GOLD)
		p.line(a,b,a,y-22,LIGHT)
	p.box(x-13,y-23,27,3,GOLD)
	gem(x,y-23,5,RED)
