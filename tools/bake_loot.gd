extends SceneTree
# 40 px cells, pivot at (20,35). Two opening sequences and a strip of
# miniatures for the ground layer. The brass lip stays at the hinge.
const Pixels = preload("res://tools/pixels.gd")
const INK := "100f1d"
const S := 40
var sheet := Pixels.new(8*S,3*S)
var p
var palette := {
	"#":INK,"_":"282033","d":"4a2937","w":"773a37","r":"a3503c","s":"ce7450",
	"b":"603530","t":"ac6033","g":"e59b46","y":"ffd67b","*":"fff9cd",
	"i":"343345","m":"54556a","h":"858698","f":"cac7b8",
	"v":"193338","u":"226054","l":"478567","a":"97bd72"
}

func _initialize() -> void:
	for row in 3:
		for frame in 8:
			p = Pixels.new(S,S)
			if row==2:
				detail(frame)
			else:
				coffer(frame,row==1)
			sheet.img.blit_rect(p.img,Rect2i(0,0,S,S),Vector2i(frame,row)*S)
	sheet.save("res://art/loot.png")
	quit()

func coffer(frame: int, forest: bool) -> void:
	var gem := "77ffdb" if forest else "ffae3a"
	var deep := "19837a" if forest else "d04121"
	p.oval(20,34,19,3,"100a1f83")
	p.oval(20,34,16,2,"110c1ead")
	p.stamp(4,21,[
		"#################################",
		"#hmmmmmmmmmmmmmmmmmmmmmmmmmmmmmi#",
		"#m_____________________________i#",
		"#_wrwwwrsrwwwrrwwwrwswrwwrwwwwd_#",
		"#_wddwwwddwwwwdwwddwwwdddwwwddd_#",
		"#_dddd__________________________#",
		"#_wrwwwrrwwwwwwwwwwwrwwwwrwwwww_#",
		"#_wwwwwwwddwdwwdwwwwwwwwwwddddd_#",
		"#_d__dddddddddddddddddddddddddd_#",
		"#tgggggggtggggggggtggggggggggggt#",
		"#btttttttbttttttttbttttttttttttb#",
		"#i_____________________________i#",
		" ################################",
	],palette)
	for x in [4,12,26,34]:
		p.stamp(x-1,22,[
			"#ygt#","#tgb#","#imi#","#igi#","#ihi#","#imi#",
			"#imi#","#ygt#","#gtb#","#tgb#","#bib#"," ### "
		],palette)
	for x in [8,30]:
		p.dot(x,25,"ffbe59")
		p.dot(x,29,"a75c3b")
	p.stamp(16,22,[
		"#########","#gtgtgtb#"," #ittti# "," #tgggt# "," #tg#gb# ","  #b#b#  ","   ###   "
	],palette)
	# Rim, rear wall, then a velvet-lined floor exposed as the lid swings.
	p.box(4,14,33,8,INK)
	p.box(5,15,31,6,"a35839")
	p.box(7,16,27,5,"311726")
	p.box(8,17,25,4,INK)
	if frame in [1,2,3,4,5,6]:
		var light: float = [0.0,0.4,0.85,1.0,0.94,0.54,0.19][frame]
		p.box(7,17,27,4,Color(INK).lerp(Color(deep),light))
		p.box(9,18,23,3,Color(INK).lerp(Color(gem),light))
		p.box(13,19,15,2,Color(INK).lerp(Color("fffbe6"),light))
	p.box(5,21,31,1,"d48340")
	p.box(8,21,11,1,"ffd589")
	var lip: int = [21,20,17,13,8,4,6,7][frame]
	if frame<=2:
		p.stamp(4,lip-10,[
			"   ###########################   ",
			"  #tgggggggggggggggggggggggggt#  ",
			" #gsrrrrsrrrrrsrrrrrrrsrrrsrrrt# ",
			" #twrrrrwwrrwwwwwrrwwwrrrwwwwwb# ",
			"#b___ddddddddddddddddddddddddd_b#",
			"#grrrwwwrrrwrwwrrrrrwwrrwrwwrwwt#",
			"#twwwwwwwwdwwwwwddwwwwwwwwwwwddb#",
			"#b_____________________________b#",
			"#ygggggggggggggggggggggggggggggt#",
			"#ttttttttttttttttttttttttttttttb#",
			"#################################"
		],palette)
		for x in [4,12,26,34]:
			p.stamp(x-1,lip-10,[
				" ### ","#ygg#","#fhg#","#mhi#","#imi#","#hmi#","#igi#","#ihi#","#ygt#","#gtb#"," ### "
			],palette)
	else:
		p.box(4,lip,33,17-lip,INK)
		p.box(5,lip+1,31,15-lip,"955536")
		p.box(6,lip+2,29,13-lip,"4e2330")
		if lip<12:
			p.box(8,lip+3,25,12-lip,"261628")
			p.box(9,lip+4,23,1,"672e36")
			for x in [8,31]:
				p.stamp(x,lip+3,["gt","t "],palette)
		p.box(5,lip+1,31,1,"ffc476")
		for x in [4,12,26,34]:
			p.stamp(x-1,lip,["#####","#ygb#","#gtb#"," ### "],palette)
		for x in [11,26]:
			p.stamp(x,15,["#####","#hmi#","#imi#"," ### "],palette)
	# Hammered brass escutcheon. The flame is set into the movable half.
	var lock_y := lip-6 if frame<3 else lip-3
	p.stamp(15,lock_y,[
		"    ###    ","   #ygg#   ","  #ygitb#  ","##ygiiitb##",
		"#gti###itg#"," #bi###ib# ","  #ti#ib#  ","   #gtb#   ","    ###    "
	],palette)
	p.oval(20,lock_y+5,1,2,deep)
	p.box(20,lock_y+3,1,3,gem)
	p.dot(20,lock_y+4,"fffddb")
	p.dot(19,lock_y+4,gem)
	if forest:
		p.stamp(3,24,[
			"  vv   vlv    ","  vuv vlav vlv","vlvuvalulvvlav",
			"valuluvv  vv v"," vvulv        ","  vuvu        ","  vlv         "
		],palette)
		p.stamp(28,lip-4 if frame<3 else lip,[
			"   v  vlvv", "v vavvlauu","laluvvlvv ","ululuvvvv ",
			" vvv vlav ","     vuv  ","      vv  "
		],palette)

func detail(frame: int) -> void:
	if frame<6:
		crest(frame)
	if frame<3:
		# Coins, a roll, and a small hoard.
		var coin := [" ##### ","#y**yg#","#gyygt#"," #ttb# ","  ###  "]
		if frame==2:
			for i in 4:
				p.stamp(14,20-2*i,coin,palette)
			p.stamp(10,21,coin,palette)
		for i in range(frame+1):
			p.stamp(17+frame,20-2*i,coin,palette)
		if frame==2:
			p.stamp(16,22,coin,palette)
	elif frame<7:
		var r: int = [1,3,4,2][frame-3]
		p.box(20-r+1,20,2*r-1,1,"ffffff")
		p.box(20,20-r,1,2*r+1,"ffffff")
		if r==4:
			p.box(19,19,3,3,"ffffff")
	else:
		p.oval(20,20,8,2,"100d2190")
		p.oval(20,20,5,1,"0f0c1cbe")

# Monochrome enamel for in-game tinting, increasing rank left to right.
func crest(rank: int) -> void:
	var wings := [
		["...",".#.","#*#",".#."],
		["....#....","###.*.###","#**#*#**#",".##***##.","...###..."],
		[".#....#....#.", "#*#..#*#..#*#", ".#**#*d*#**#.", "..#mm#*#mm#..","...##.*.##...",".....###....."],
		[".#.....#.....#.", "#*##..#*#..##*#", ".#**##*d*##**#.", "#mm**#ddd#**mm#", ".###mm#*#mm###.", "....##***##....","......###......"],
		[".#..#....#....#..#.", "#*##*#..#*#..#*##*#", ".#***###*d*###***#.", "..#mm**#d*d#**mm#..", ".#****mm#d#mm****#.", "..####mm#*#mm####..", "......##***##......","........###........"],
		[".#...#....#....#...#.", "#*#.#*#..#*#..#*#.#*#", "#***#**##***##**#***#", ".#mm***#*d*d*#***mm#.", "#***##mm#*d*#mm##***#", ".##****m##*##m****##.", "...###mm#***#mm###...", "......###m*m###......",".........###........."]
	]
	var rows: Array = wings[rank]
	p.stamp(20-int(rows[0].length()/2),9-rows.size(),rows,{"#":INK,"d":"392539","m":"9a86a0","*":"ffffff"})
