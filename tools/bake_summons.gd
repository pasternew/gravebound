extends SceneTree

# 7 rows, five strips of eight frames: entry, idle, pursuit/charge, hit, dissolution.
const Pixels := preload("res://tools/pixels.gd")
const W := 88
const H := 72
const X := 44
const Y := 60
const INK := "100d20"
const BONE := "eacfa1"
const IVORY := "fff6d6"
const BRASS := "be7643"
const GOLD := "ffcf75"
const MINT := "76ffda"
const FIRE := ["ce93ff","ff5256","bcff55","899fff","ce93ff","ffca57","bcff55"]
const SHADE := ["7342b4","ab1e42","4c9958","6556e6","7342b4","dc6035","4c9958"]
var source := Image.new()
var p: Pixels
var wave: float
var phase: float
var impact: float
var charge: float
var chase: float
var fire: String
var shade: String

func _initialize() -> void:
	var err := source.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/horde.png"))
	if err!=OK:
		quit(1)
		return
	var atlas := Pixels.new(W*40,H*7)
	for row in 7:
		fire = FIRE[row]
		shade = SHADE[row]
		for bank in 5:
			for i in 8:
				p = Pixels.new(W,H)
				phase = TAU*i/8.0
				wave = sin(phase)
				impact = [1.0,1.0,0.9,0.75,0.53,0.32,0.13,0.04][i] if bank==3 else 0.0
				charge = (i+1)/8.0 if bank==2 and row>=4 else 0.0
				chase = 1.0 if bank==2 and row<4 else 0.0
				match row:
					0: revenant(bank,i)
					1: vulture()
					2: beetle()
					3: seer()
					4: watch()
					5: beacon()
					6: sting()
				if row>=4:
					channel(i)
				if bank==0 or bank==4:
					veil(i,bank==0)
				var rect := p.img.get_used_rect()
				if not rect.has_area() or not Rect2i(1,1,W-2,H-2).encloses(rect):
					print("FAIL summon ",[row,bank,i,rect])
					quit(1)
					return
				atlas.img.blit_rect(p.img,Rect2i(0,0,W,H),Vector2i((bank*8+i)*W,row*H))
	atlas.save("res://art/summons.png")
	print("PASS 280 summons")
	quit()

# The core is always aligned with the projectile origin.
func channel(i: int) -> void:
	var y := Y-16
	var r := 3+roundi(charge*3+impact*4)
	p.oval(X,y,r,r,"160e2c")
	p.oval(X,y,r-1,r-1,shade)
	p.oval(X,y,r-2,r-2,fire)
	p.oval(X-1,y-1,maxi(0,r-4),maxi(0,r-4),IVORY)
	if charge>0:
		for j in 6:
			var a := j*TAU/6+phase*0.5
			var d := Vector2.from_angle(a)
			var m := Vector2(X,y)+d*(9+12*(1-charge))
			p.line(m.x,m.y,m.x+d.x*3,m.y+d.y*3,shade)
			p.dot(m.x,m.y,IVORY)
	elif impact>0:
		var span := roundi(impact*17)
		p.line(X-span,y,X+span,y,fire)
		p.line(X,y-span,X,y+span,fire)
		p.line(X-0.61*span,y,X+0.61*span,y,IVORY,2)
		p.line(X,y-0.61*span,X,y+0.61*span,IVORY)
		for j in 7:
			var a := j*TAU/7+0.32
			var m := Vector2(X,y)+Vector2.from_angle(a)*(9+i*2)
			p.dot(m.x,m.y,fire)

func veil(i: int, arrival: bool) -> void:
	var amount := (i+1)/8.0 if arrival else 1.0-(i+1)/8.0
	var top := p.img.get_used_rect().position.y
	var cut := roundi(lerpf(Y,top-3,amount))
	for y in range(top,cut+3):
		for x in range(1,W-1):
			if p.img.get_pixel(x,y).a==0:
				continue
			var d := y-cut+(x*13+y*7)%5-2
			if d<0:
				p.dot(x,y,Color.TRANSPARENT)
			elif d<=1:
				p.dot(x,y,fire if d==1 else IVORY)
	for j in 15:
		var a := j*TAU/15+phase/3
		var x := X+cos(a)*(12+8*(1-amount))
		var h := Y+sin(a)*5
		p.line(x,h,x+sin(a)*2,h,fire if j%3 else IVORY)
		var rise := (j*13+i*3)%30
		p.line(x,h-rise,x,h-rise-1,shade)
		p.dot(x,h-rise-1,fire)

func revenant(bank: int, i: int) -> void:
	# The original skeleton's blow peaks on frames 3-4. Start there on contact.
	var f := 8+i if bank==2 else i
	if bank==3:
		f = 24+[3,4,5,5,6,6,7,7][i]
	var frame := source.get_region(Rect2i((f%24)*96+4,f/24*96+20,W,H))
	var head := frame.get_used_rect().position.y
	for y in range(head,Y+2):
		for x in range(1,W-1):
			var c := frame.get_pixel(x,y)
			if c.a==0:
				continue
			match c.to_html(false):
				"f73949": c = Color(MINT)
				"c2344e": c = Color("3eaa9e")
				"596181": c = Color(shade)
				"b0bfd0": c = Color(fire)
			p.dot(x,y,c)
	var sx := X+roundi(impact*6)
	for j in range(3):
		var y := Y-25+j*3
		var dx := 15+j*3
		p.line(sx-6,y,sx-dx,y-4+wave*2,INK,4)
		p.line(sx-6,y,sx-dx,y-4+wave*2,"245365",2)
		p.line(sx-6,y-1,sx-dx,y-5+wave*2,"67dfc9")
		p.dot(sx-dx-3,y-6+wave*2,fire)
	for k in 4:
		p.dot(sx-6+k*4,head-5+sin(phase+k)*2,fire)

func vulture() -> void:
	var x := X+roundi(8*impact)
	var y := Y-24+roundi(2*wave+6*impact)
	for s: int in [-1,1]:
		var elbow := x+s*(14+roundi(3*chase))
		var h := y-10+roundi(wave*6)
		var tip := elbow+s*12
		var tip_h := h-2+roundi(wave*13)
		p.poly([x,y-1,elbow,h-3,tip,tip_h,x+s*12,h+9,x,y+7],INK)
		for j in 5:
			var u := elbow-s*j*2
			var v := h+j
			var tx := tip-s*j*3
			var ty := tip_h+j*4
			p.poly([u-s*5,v+1,u,v-3,tx+s,ty-2,tx,ty+1,u,v+5],INK)
			p.poly([u-s*3,v+2,u,v-1,tx,ty,u,v+3],"79213f" if j%2 else "4d1e3b")
			p.line(u,v-2,tx-s,ty-1,fire if j<2 else shade)
		p.line(x,y-2,elbow,h-2,"6d193a",4)
		p.line(x,y-4,elbow,h-4,"f78063")
		p.line(x,y-3,elbow,h-3,shade)
		p.line(elbow-s,h-3,elbow+s*2,h-6,BONE)
		var foot := x+s*4+roundi(5*impact)
		p.line(x+s*3,y+5,foot,y+10,INK,3)
		p.line(foot,y+9,foot+3,y+8,BRASS)
		p.line(foot+2,y+9,foot+4,y+10,GOLD)
	for j in 4:
		p.line(x-2,y+3,x-13+j*2,y+7+j*2,INK,4)
		p.line(x-2,y+3,x-13+j*2,y+7+j*2,shade)
	p.stamp(x-8,y-11,[
		"..........#####......",
		"........##lwwww##....",
		".......#lwddwwwwb##..",
		".......#wd###bbwlll#.",
		"......#ww#rrr#bwwwwl#",
		"......#wd###db###bbw#",
		"......#ddbwwb#...#db#",
		"....###brr#bdw#...##.",
		"..##lld#rb#..##......",
		".#wllwwdrbwd##.......",
		"#dwbbwwwwlwwld#......",
		".#dwdrbwdbwdd#.......",
		".#dsrrsdddrs#........",
		".#sdsrsrrrsb#........",
		".#bssdrsrrs#.........",
		"..#bsdssdsd#.........",
		"...#bsdsbs#..........",
		"....##bbb#...........",
		"......###............"
	],{"#":INK,"l":IVORY,"w":BONE,"b":"43223a","d":"a3695c","r":fire,"s":shade})
	p.dot(x+2,y-7,IVORY)
	if impact>0.4:
		p.line(x+5,y-5,x+11,y-4,BRASS)
		p.dot(x+12,y-5,IVORY)

func beetle() -> void:
	var x := X+roundi(impact*9)
	var y := Y-10+roundi(wave-3*impact)
	for s: int in [-1,1]:
		for j in 3:
			var a := x+s*(12+j*2)+roundi(3*chase*sin(phase+j*2))
			var h := y-2+j*3
			var lift := 4*chase*maxf(0,s*sin(phase+j*2))
			p.line(x+s*4,y+j*2,a,h,INK,4)
			p.line(a,h,a+s*2,Y-lift,INK,3)
			p.line(a,h,a+s*2,Y-1-lift,"428472")
			p.line(a-s*4,h-2,a,h,BRASS,2)
			p.dot(a,h-1,GOLD)
		var spread := 4+roundi(impact*9+wave*2)
		p.poly([x,y-4,x+s*(10+spread),y-spread-7,x+s*12,y-spread+2,x+s*7,y+3],INK)
		p.poly([x,y-4,x+s*(9+spread),y-spread-6,x+s*10,y-spread+1,x+s*7,y],"486e54")
		p.line(x,y-5,x+s*(8+spread),y-spread-5,fire)
	p.stamp(x-11,y-13,[
		"........##b#...........",
		"......##gbbg##.........",
		"....##ygg##bgb##.......",
		"...#yg#lla#gaaab#......",
		"..#gg#lllma#ammmb#.....",
		".#yg#lmaamm#gaaad#.....",
		".#g#amlddam#gmdadb#....",
		"#b#acldllam#bdamdb#....",
		"#g#amldldamb#dddb#.....",
		"#b#ammadambggbbgg####..",
		"#gb#ammmbgy#bb#gybbgg#.",
		".#ggbbbbgg#amm#b###abb#",
		".#bbggggb#amdd##lll#db#",
		"..#d#bb#ag#dddb#ll#ddb#",
		"...#d#b#a#bbbggb##bgg#.",
		"....##d##ggbb##bb##db#.",
		"......#######..######.."
	],{"#":INK,"d":"223447","m":"2c6554","a":shade,"l":fire,"b":"8e4d37","g":GOLD,"y":IVORY,"c":"69cec3"})
	for j in 2:
		var h := y+j*3
		var tip := x+18+roundi(impact*5)
		p.line(x+9,h,tip,h+2,INK,4)
		p.line(tip,h+2,tip-2,h-3,INK,3)
		p.line(x+10,h,tip,h+1,BRASS,2)
		p.line(tip,h+1,tip-2,h-3,BONE)
		p.dot(tip-2,h-3,fire)
	p.dot(x+5,y-1,IVORY)

func seer() -> void:
	var x := X+roundi(impact*6)
	var y := Y-24+roundi(wave*2)
	for j in 6:
		var a := x-8+j*3
		var b := a+roundi(sin(phase+j)*5-chase*6)
		var u := Y-6+roundi(3*sin(phase+j*2))
		p.poly([a-3,y-3,a+4,y-3,b+2,u-5,b-3,u,b-1,u-7],INK)
		p.poly([a-2,y,a+1,y,b,u-5,b-3,u-1,b-2,u-8],"453488")
		p.line(a-2,y+6,b-2,u-5,shade)
		p.dot(b-3,u+2,fire)
	for s: int in [-1,1]:
		var reach := 13+roundi(11*impact) if s>0 else 13
		var a := x+s*reach
		var h := y+roundi(3*cos(phase+s)+2-6*impact)
		p.poly([x,y-3,x+s*9,y-7,a,h-2,a-s*4,h+11,x,y+3],INK)
		p.line(x+s*3,y-3,a-s*2,h-2,"443085",4)
		p.line(x+s*3,y-5,a-s*2,h-4,"9183ef")
		for j in 3:
			p.line(a-2*s,h,a+4*s,h+j*3-4,INK,3)
			p.line(a+4*s,h+j*3-4,a+6*s,h+j*3-2,INK,2)
			p.line(a,h,a+4*s,h+j*3-4,"978bcb")
			p.dot(a+6*s,h+j*3-2,fire)
		p.line(x+s*5,y-7,x+s*10,y-15,INK,4)
		p.line(x+s*10,y-15,x+s*8,y-21,INK,3)
		p.line(x+s*5,y-7,x+s*10,y-15,GOLD)
		p.line(x+s*10,y-15,x+s*8,y-21,BONE)
	p.stamp(x-8,y-16,[
		"......#####......",
		"....##fflfm##....",
		"...#ffmglgmmm#...",
		"..#fmmggbggmaa#..",
		".#fmagb###bgmaa#.",
		".#mmgb#####bgma#.",
		"#fag###fff###gaa#",
		"#mg##ffl#fff##ga#",
		"#mg###ff#ff###ba#",
		"#agb###fff###bga#",
		"#aag#########gaa#",
		".#abg#######gba#.",
		"#maabgb###bgbaa#.",
		"#fmaabbgbgbbaam#.",
		".#gfmmaa#aaammg#.",
		"..#bgfmtmtmfgb#..",
		"...##bbflfbb##...",
		".....##tft##.....",
		".......#g#......."
	],{"#":INK,"l":IVORY,"b":BRASS,"g":GOLD,"a":"322354","m":shade,"f":fire,"t":MINT})
	if impact>0:
		p.line(x+3,y-9,x+6+impact*9,y-9,fire)
		p.dot(x+4,y-9,IVORY)

func plinth() -> void:
	for j in range(3):
		var w := 14-j*3
		var h := Y-j*4
		p.box(X-w,h-3,2*w+1,6,INK)
		p.box(X-w+1,h-2,2*w-1,3,"403045")
		p.box(X-w+1,h-2,2*w-1,1,"967875")
		p.box(X-w+1,h-2,w-3,1,BONE)
		for s: int in [-1,1]:
			p.line(X+s*w,h-2,X+s*(w-2),h,BRASS,2)
			p.dot(X+s*w,h-3,GOLD)
			p.dot(X+s*(w-5),h,shade)
	p.stamp(X-4,Y-8,[
		"...#g#...",
		"..#gbg#..",
		".#gbfbg#.",
		"#gbflfbb#",
		".#gbfbb#.",
		"..#gbb#..",
		"...#b#...",
		"....#...."
	],{"#":INK,"b":BRASS,"g":GOLD,"f":fire,"l":IVORY})

func watch() -> void:
	plinth()
	var y := Y-28+roundi(wave*1.5-4*impact+charge*2)
	for s: int in [-1,1]:
		var a := X+s*13
		p.line(X+s*5,y+4,a,y-2,INK,6)
		p.line(a,y-2,a+s*2,y-12,INK,4)
		p.line(X+s*5,y+4,a,y-3,"9e6b5b",4)
		p.line(a,y-3,a+s*2,y-12,BONE,2)
		for j in 3:
			p.line(a-s*2,y-1-j*3,a+s,y-j*3,BRASS)
			p.dot(a-s*2,y-1-j*3,IVORY)
			var h := Y-10-j*3
			p.line(X,h,X+s*(9+j),h-3,INK,5)
			p.line(X,h-1,X+s*(9+j),h-4,"986050",3)
			p.line(X,h-2,X+s*(9+j),h-5,BONE)
			p.line(X+s*(9+j),h-5,X+s*(10+j),h-8,IVORY)
		for j in 6:
			p.dot(a,y+j*2+1,GOLD)
			p.dot(a+s,y+j*2+2,BRASS)
		p.oval(a,y+14,2,3,INK)
		p.oval(a,y+14,1,2,fire)
	for j in 7:
		var x := X+j*2-6
		var h := y-13-roundi(4*sin(phase+j*1.3))
		p.line(x,y-3,x+wave*3,h,shade,3)
		p.line(x,y-3,x+wave*2,h+3,fire)
	p.stamp(X-9,y-9,[
		"......#######......",
		"....##lllwwww##....",
		"...#llwwdwdwwwd#...",
		"..#lwddwwdwwwwbd#..",
		"..#lwwwwdwwwwwwd#..",
		".#wwwwwwg#gwwwddb#.",
		".#dwwwwgb#bgwwddb#.",
		".#bgwwgb###bgwwgb#.",
		"..#bbgb##f##bggb#..",
		"..#w####bwb####d#..",
		".#wd#fff#w#fff#bd#.",
		".#db##ff#d#ff##db#.",
		"..#ww###b#b###wd#..",
		"...#bdwd###dwwb#...",
		"....#wddwbwdwd#....",
		"....#wd#dwd#wd#....",
		".....#b#b#b#b#.....",
		"......#.#.#.#......"
	],{"#":INK,"l":IVORY,"w":BONE,"b":"764350","d":"af7864","g":GOLD,"f":fire})

func beacon() -> void:
	plinth()
	var y := Y-26+roundi(wave-3*impact)
	var width := roundi(impact*5+charge*4)
	for s: int in [-1,1]:
		for j in 5:
			var a := X+s*(14+j*2+width)
			var h := y+10-j*5-width
			var u := X+s*(5+j)
			p.poly([u,y+13-j*3,u,y+4-j*3,a,h-7,a-s*3,h+2],INK)
			p.poly([u,y+11-j*3,u,y+5-j*3,a-s,h-4,a-s*4,h+1],"98615a")
			p.line(u,y+6-j*3,a-s,h-5,GOLD,2)
			p.line(u,y+5-j*3,a-s,h-6,IVORY)
		p.line(X+s*4,y+9,X+s*14,y-6,INK,5)
		p.line(X+s*4,y+9,X+s*14,y-6,BRASS,3)
		p.line(X+s*4,y+8,X+s*14,y-7,GOLD)
	for j in 16:
		var a := j*TAU/16+phase/16
		var v := Vector2.from_angle(a)
		var r := 11+charge*3
		p.line(X+v.x*r,y+v.y*r,X+v.x*(r+3),y+v.y*(r+3),fire)
	p.stamp(X-7,y-21,[
		".......#.......",
		"......#l#......",
		"......#g#......",
		".....#gwg#.....",
		".....#gbg#.....",
		"....#glbbg#....",
		"....#glwbg#....",
		"....#glwbg#....",
		"....#glwbg#....",
		"....#glbbg#....",
		"....#glbbg#....",
		"....#glwbg#....",
		"....#glwbg#....",
		"....#glwbg#....",
		".##.#glwbg#.##.",
		"#lg##glbbg##gl#",
		"#ggb#ggggg#bgg#",
		".#blggbbbgggb#.",
		"..#bgbfffbbg#..",
		"...#gfflffg#...",
		"....#flwlf#....",
		"....#gflfg#....",
		"....#bgfgb#....",
		"....#bgwgb#....",
		".....#gwg#.....",
		".....#gbg#.....",
		".....#gbg#.....",
		".....#gbg#.....",
		".....#gbg#....."
	],{"#":INK,"l":IVORY,"w":BONE,"b":BRASS,"g":GOLD,"f":fire})

func sting() -> void:
	var y := Y-22+roundi(wave-4*impact+charge*2)
	for s: int in [-1,1]:
		for j in 3:
			var x := X+s*(16+j*2)
			var h := Y-2-j*9+roundi(wave*2)
			var a := X+s*(8+j*2)
			p.poly([X,Y-1,a,h-3,x,h-8,x-s*3,h+3,X+s*7,Y+1],INK)
			p.poly([X,Y-2,a,h-2,x-s,h-6,x-s*4,h+1,X+s*6,Y],"21504c")
			p.line(X,Y-1,x-s,h-6,shade)
			p.line(a,h-3,x-s,h-7,"90c255")
			p.dot(a,h-4,fire)
		for j in 2:
			var h := y-j*7
			var a := X+s*(12-j*2)
			var tip := a+s*(4+roundi(3*charge))
			p.line(X,h+5,a,h-2,INK,7)
			p.line(a,h-2,tip,h-12,INK,4)
			p.line(X,h+5,a,h-2,"90314c",5)
			p.line(a,h-2,tip,h-12,"d45d54",2)
			p.line(a-s,h-4,tip-s,h-12,GOLD)
			p.dot(tip,h-13,IVORY)
	p.stamp(X-10,y-14,[
		".......#######.......",
		".....##lllgggg##.....",
		"....#llgggaagaag#....",
		"...#gggaafgaaaabb#...",
		"..#ggaafgaaadgaadb#..",
		".#gaagdadaaadaadab#..",
		".#gad#aaadaa#daadab#.",
		"#gabd##ada#d##dabbbd#",
		"#dab#gg###g###gg#bbd#",
		"#bb#glggbbgbbgglg#bb#",
		".##gllwlgwwwglwllg##.",
		".#glwwwwwwwwwwwwwbg#.",
		".#b#w#bw#bw#bw#bw#b#.",
		".##.w.#w.#w.#w.#w.##.",
		"......#...#...#......"
	],{"#":INK,"l":IVORY,"w":BONE,"b":"753042","d":"3d2130","a":"245247","g":shade,"f":fire})
	p.oval(X,Y-9,10,6,INK)
	for j in 5:
		var a := X-8+j*4
		p.line(a,Y-12,a+1,Y-16,BONE)
		p.line(a,Y-10,a+2,Y-7,"be4e48",3)
		p.dot(a,Y-11,GOLD)
		p.line(a,Y-5,a-2,Y,"245247",3)
		p.line(a,Y-6,a-2,Y,shade)
	for s: int in [-1,1]:
		var x := X+s*10
		p.line(x,y-3,x,y+1+wave*2,fire)
		p.dot(x,y+5+wave*4*s,fire)
