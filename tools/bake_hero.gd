extends SceneTree

const Pixels = preload("res://tools/pixels.gd")
const Pose = preload("res://actors/poses.gd")
const M = Pose.Motion
const INK := "0b0c1b"
const HOOD := {
	"#":INK,"s":"544458","d":"827075","m":"b59584","w":"e8c99a",
	"l":"fff0c2","x":"1c1524","g":"ff9344","e":"fff783","a":"d47544"
}
const FRONT := [
	".......###.......",
	".....##lll##.....",
	"....#llwwwmw#....",
	"...#lwwmmwmmm#...",
	"..#lwwwmwwwwmd#..",
	"..#wwmlwllwmmd#..",
	".#lwmwlmddmwmds#.",
	".#wwlls####swwd#.",
	".#mwl#xxxxxx#md#.",
	"#dwm#x######x#md#",
	"#mw#xx######xx#d#",
	"#lm#xge####egx#s#",
	"#wm#xgg####ggx#s#",
	".#md#xxxxxxxx#d#.",
	"..#sd##ssss##s#..",
	"...##daaamd###..."
]
const QUARTER := [
	"......####.......",
	"....##wlll##.....",
	"...#lwwwwwwm#....",
	"..#lwwmmwwwll#...",
	"..#wwmwwllwwwm#..",
	".#lwmwwmmdmwlwm#.",
	".#wwmwmddddmwlm#.",
	"#mmwwmdds###slwd#",
	"#dwwmmss#xxx##md#",
	"#mwwmds#x####x#d#",
	"#lwmds#xx#####xs#",
	"#wwmd#xxge####eg#",
	".#mmd#xxgg####gg#",
	"..#dds#xxxxxxxx#.",
	"...#ssdd##sss##..",
	"....###aaaaa##..."
]
const SIDE := [
	"......####.......",
	"....##wlll##.....",
	"...#lwwwwwwl#....",
	"..#lwwmmwwwlw#...",
	"..#wmwwllllwww#..",
	".#lwmwwmmmmmwlm#.",
	".#wwwwmddddmmwlm#",
	"#mwmwmddssssdmwl#",
	"#dwwmmdss###sdmw#",
	"#mwwmdsds#xx####.",
	"#lwmmdmds#xx###..",
	"#wwmdmmd#xxge##..",
	".#mmddds#xxgg###.",
	"..#ddds#xxxxxx#..",
	"...#ssss##sss#...",
	"....####aaaa##..."
]
const BACK := [
	".......###.......",
	".....##lll##.....",
	"....#lwwwwww#....",
	"...#lwwmwwmwm#...",
	"..#lwmmwwmwwmd#..",
	"..#wwmwwwwmmmd#..",
	".#lwwwwwmmwwmds#.",
	".#wwmwwmmmwwmds#.",
	".#mwmmmwmwmmmds#.",
	"#dwwmmdmmmdmddds#",
	"#mwmmdmmmdmddsds#",
	"#lmdddmmdmdssdss#",
	"#wmdsdmdmdssdds#.",
	".#mdssdddsddds#..",
	"..#sdsdddddss#...",
	"...###dss###.....",
	"......###........"
]
const CAPE := ["391931","69203b","a72a43","de4147","ff7846"]
const STEEL := ["27233b","3e415b","68748c","9faab1","e0d9ba"]
var p: Pixels
var face: Vector2
var step := 0.0
var lift := 0.0
var lean := 0.0
var height := 0.0
var fold := 0.0
var tilt := 0.0
var running := false
var rolling := false
var phase := 0.0
var action := -1
var grip := Vector2.ZERO

func _initialize() -> void:
	var sheet := Pixels.new(512,64*38)
	for motion in Pose.COUNTS.size():
		for i in Pose.COUNTS[motion]:
			for d in 8:
				p = Pixels.new(64,64)
				paint(motion,i,d)
				var rect := p.img.get_used_rect()
				assert(rect.position.x > 0 and rect.end.x < 64 and rect.position.y > 0 and rect.end.y < 64)
				sheet.img.blit_rect(p.img,Rect2i(0,0,64,64),Vector2i(d,i+Pose.START[motion])*64)
	sheet.save("res://art/warden.png")
	print("Baked 304 warden poses")
	quit()

func paint(motion: int, i: int, d: int) -> void:
	face = Pose.heading(d)
	var mirror := face.x < 0
	face.x = absf(face.x)
	var idle := motion == M.IDLE
	running = motion == M.RUN
	rolling = motion == M.ROLL
	phase = TAU*i/Pose.COUNTS[motion]
	step = 0 if idle or rolling else sin(phase)*(8.0 if running else 5.0)
	lift = 0 if idle or rolling else (4 if running else 2)
	lean = 0 if idle else (4 if running else 1)
	height = sin(phase)*0.8 if idle else (1.0-absf(sin(phase)))*(3 if running else 1.6)
	fold = 0
	tilt = 0
	if rolling:
		tilt = [0,0.28,0.78,1.4,2.1,2.74,3.37,4.0,4.75,5.55,6.03,TAU][i]
		fold = [0.2,0.52,0.86,1,1,1,1,1,1,0.82,0.49,0.18][i]
		height = -fold*5.0
		lean = 2
	var far := 1 if face.x <= 0 else -1
	if action>=0:
		var pose := action%12
		var thrust := sin(PI*pose/11.0)
		lean = [-2,-3,-4,-3,2,6,7,6,4,2,1,0][pose] if action<12 else thrust*2
		height = -thrust*2
		step = thrust*4
		if action>=36:
			lean = -1 if action<44 else -sin((action-43)*PI/6)*6
			height = -2 if action<44 else lean*0.52
			step = 3
	var rear := cos(tilt)*face.y - sin(tilt)*0.82 < -0.3
	if not rear:
		cloak()
	if sin(tilt)*face.y < 0:
		head()
	limb(far,true)
	limb(-far,true)
	var frontal := face.y > 0.9 and not rolling
	if not frontal:
		limb(far,false)
	torso()
	if frontal:
		limb(far,false)
	if rear:
		cloak()
	limb(-far,false)
	if sin(tilt)*face.y >= 0:
		head()
	if idle and i == 6:
		for y in range(19,28):
			for x in range(21,44):
				if p.img.get_pixel(x,y) == Color(HOOD.e):
					p.dot(x,y,HOOD.x)
	if mirror:
		p.img.flip_x()
		if action>=0:
			grip.x = 63-grip.x

# Tilt is a somersault around the lateral body axis. Depth is foreshortened.
func joint(lateral: float, forward: float, up: float) -> Vector2:
	var h := up - 18.0
	var depth := forward*cos(tilt)+h*sin(tilt)
	var z := h*cos(tilt)-forward*sin(tilt)
	var right := Vector2(-face.y,face.x)
	var q := right*lateral + face*(depth+lean*up/32)
	return Vector2(32+q.x,34-height+q.y*0.61-z).round()

func joints(side: int, leg: bool) -> PackedVector2Array:
	var swing := step*side
	var raised := maxf(0,cos(phase)*side)*lift - (0.0 if rolling else height)
	var a: Vector2
	var b: Vector2
	if leg:
		a = joint(side*3,0,14)
		b = joint(side*3.4,swing+fold*5,3+raised+fold*6)
	else:
		a = joint(side*7,0,22)
		b = joint(side*(8-fold*2),1-swing*0.85+fold*6,13+absf(step)*0.48+fold*10)
		if action>=0:
			var near_side := -1 if face.x<=0 else 1
			var i := action%12
			var extend := sin(PI*i/11.0)
			if side==near_side:
				if action<12:
					b = joint(side*6,[-1,-3,-4,-3,3,9,13,11,8,6,3,2][i],16+7*sin(i*0.45))
				elif action<24:
					b = joint(side*4,7+extend*9,16+extend*6+(6 if face.y < -0.5 else 0))
				elif action<36:
					b = joint(side*7,4+extend*6,14+extend*10)
				elif action<44:
					b = joint(side*5,9,18+sin(i*0.5)*3)
				grip = b
			elif action>=12 and action<24:
				b = joint(side*3,6-extend*7,15+extend*6)
	return PackedVector2Array([a,b])

func limb(side: int, leg: bool) -> void:
	var points := joints(side,leg)
	var a := points[0]
	var b := points[1]
	p.line(a.x,a.y,b.x,b.y,INK,7)
	p.line(a.x,a.y,b.x,b.y,STEEL[0],5)
	p.line(a.x-1,a.y-1,b.x-1,b.y-1,STEEL[1],3)
	if not leg:
		p.oval(a.x,a.y,4,4,INK)
		p.oval(a.x,a.y-1,3,3,STEEL[2])
		p.box(a.x-2,a.y-3,4,1,STEEL[4])
		p.box(a.x-3,a.y,7,2,STEEL[1])
		p.box(a.x-3,a.y+2,6,1,"b26b40")
		p.box(a.x-2,a.y+2,3,1,"f5bd68")
	var toe := b + (face*1.6 if leg else Vector2.ZERO)
	p.oval(toe.x,toe.y,3,3,INK)
	p.oval(toe.x,toe.y-1,2,2,"673c39")
	p.box(toe.x-2,toe.y-2,4,1,"b4774b")
	p.box(toe.x-2,toe.y,5,1,"372336")
	p.box(b.x-2,b.y-4,5,2,"855144")
	p.box(b.x-2,b.y-4,3,1,"eab366")

func torso() -> void:
	var b := joint(0,0,17)
	p.oval(b.x,b.y,7,8,INK)
	p.oval(b.x,b.y,6,7,STEEL[1])
	for i in 3:
		p.box(b.x-5,b.y-4+i*3,11,2,STEEL[2])
		p.box(b.x-4,b.y-4+i*3,5,1,STEEL[3])
	p.line(b.x-4,b.y-5,b.x+4,b.y+3,"532639",3)
	p.line(b.x-4,b.y-6,b.x+4,b.y+2,"b3673c")
	p.box(b.x-6,b.y+2,13,4,"351c2d")
	p.box(b.x-6,b.y+2,12,1,"a7613c")
	p.box(b.x-1,b.y+2,3,3,"efae56")
	p.dot(b.x,b.y+3,INK)
	p.box(b.x-6,b.y+6,10,1,CAPE[2])
	p.oval(b.x,b.y-6,8,3,INK)
	p.oval(b.x,b.y-6,7,2,CAPE[3])
	p.box(b.x-5,b.y-5,10,2,CAPE[1])
	p.box(b.x-3,b.y-5,6,1,CAPE[4])
	p.oval(b.x,b.y-4,1,1,"ffdc7f")

func cloak() -> void:
	var a := joint(0,-3,23)
	var trail := (11.0 if running else 4.0) + absf(step)*0.52
	var b := joint(0,-trail*(1-fold)-6,6+absf(step)*0.6+fold*11)
	b.x += roundf(1.7*sin(phase+0.6))
	var x := b.x + roundi(sin(phase - 0.6))
	var y := b.y + roundi(cos(phase))
	if face.y < -0.5 and not rolling:
		y -= 5 if face.y < -0.9 else 3
	var w := (7 if running else 11)-fold*4
	p.poly([a.x-7,a.y-2,a.x+7,a.y-2,x+w,y+1,x+2,y+4,x-2,y+2,x-w,y+3],INK)
	p.poly([a.x-6,a.y-1,a.x+6,a.y-1,x+w-1,y,x+2,y+3,x-2,y+1,x-w+1,y+2],CAPE[1])
	p.poly([a.x-5,a.y,a.x+4,a.y,x+4,y,x-2,y-2,x-w+1,y+1],CAPE[2])
	p.line(a.x-4,a.y,x-w+1,y,CAPE[3],2)
	if face.y < -0.5 and not rolling:
		var j := roundi(lerpf(a.x,b.x,0.5))
		var v := roundi(lerpf(a.y,b.y,0.5))
		p.line(j,v-4,j,v+4,"ffaf62")
		p.line(j-3,v-1,j+3,v-1,"ef834c")
		p.oval(j,v-1,2,2,CAPE[1])
		p.oval(j,v-1,1,1,"ffd887")
	p.line(a.x+2,a.y+2,x+2,y-2,CAPE[3])
	p.line(x-w+1,y,x-3,y-1,"e5844b")
	p.line(x+2,y+1,x+w-1,y-1,"dc6346")
	var end := joint(1,-trail-7+fold*11,18+sin(phase)*2+fold*2)
	if absf(face.x) > 0.4:
		p.line(a.x,a.y,end.x,end.y,CAPE[0],5)
		p.line(a.x,a.y,end.x,end.y-1,CAPE[3],3)
		p.line(a.x,a.y-1,end.x,end.y-2,CAPE[4])

func head() -> void:
	var center := joint(0,fold*6,31-fold*5)
	var view := face.y*cos(tilt)-sin(tilt)
	var rows := FRONT
	if view < -0.27:
		rows = BACK
	elif view < 0.32:
		rows = SIDE
	elif absf(face.x)>0.3:
		rows = QUARTER
	var x := center.x-8
	var y := center.y-8
	if cos(tilt) < -0.1:
		rows = rows.duplicate()
		rows.reverse()
	p.stamp(x,y,rows,HOOD)
	if view < -0.27 and absf(face.x)>0.3:
		p.line(x+11,y+3,x+14,y+11,"c29d7e",2)
		p.line(x+12,y+6,x+14,y+10,"ffe9ae")
