extends SceneTree
# Eight cels of flight (left) and eight of impact (right). Keep the pivot at
# the centre of the cell. All drawing happens offline, never on a combat tick.
const Pixels = preload("res://tools/pixels.gd")
const SIZE := 40
const RAMPS := {
	"fire":["6c1d32","da3722","ff8426","ffdc54","fffac5"],
	"ice":["19305a","3151af","50baff","a3faff","f4ffff"],
	"lightning":["301762","6342bd","9674ff","d8bfff","ffffff"],
	"dark":["170f2b","371e65","7445bb","c294ff","fff2ff"],
	"blood":["410d28","831535","dc1e40","ff6254","ffe3b1"],
	"light":["844631","d88a39","ffbf41","fff28c","fffcef"],
	"earth":["382133","724034","b56542","ffb361","ffe3a8"],
	"wind":["103b54","206184","32aaae","72ebd7","edfff4"],
	"poison":["202b36","30563f","65af44","acf355","efffb4"],
	"void":["160f2c","461651","993694","f66fce","ffd4f6"],
	"arcane":["142248","275591","23baa9","75ffda","faffdd"],
	"steel":["302343","534d76","8999be","d3ecff","fffef5"],
	"gold":["803429","bf5d2f","ff9d39","ffdc68","fffce0"]
}
var sheet := Pixels.new(16*SIZE,RAMPS.size()*SIZE)
var g
var c: Array
var phase: float

func _initialize() -> void:
	var row := 0
	for key in RAMPS:
		c = RAMPS[key]
		for frame in 16:
			g = Pixels.new(SIZE,SIZE)
			phase = frame*TAU/8.0
			if frame<8:
				flight(key,frame)
			else:
				impact(key,frame-8)
			sheet.img.blit_rect(g.img,Rect2i(0,0,SIZE,SIZE),Vector2i(frame,row)*SIZE)
		row += 1
	sheet.save("res://art/embers.png")
	quit()

func streak(a: Vector2, b: Vector2, ink, width := 1) -> void:
	g.line(a.x,a.y,b.x,b.y,ink,width)

func glint(x: int, y: int, r: int) -> void:
	g.line(x-r,y,x+r,y,c[3])
	g.line(x,y-r-1,x,y+r+1,c[3])
	g.box(x-1,y,3,1,c[4])
	g.box(x,y-1,1,3,c[4])

func halo(p: Vector2, r: int) -> void:
	for i in range(r,3,-2):
		g.oval(p.x,p.y,i,i,Color(c[2],0.24*(1.0-i/float(r+2))))

func fork(a: Vector2, b: Vector2, bend: float) -> void:
	var n := (b-a).normalized().orthogonal()*bend
	var u := a.lerp(b,0.58)+n
	var v := a.lerp(b,0.46)-n
	for i in [2,4]:
		var w := 3 if i==2 else 1
		streak(a,u,c[i],w)
		streak(u,v,c[i],w)
		streak(v,b,c[i],w)

func shard(a: Vector2, b: Vector2, w: float) -> void:
	var n := a.direction_to(b).orthogonal()*w
	var m := a.lerp(b,0.33)
	g.poly([a.x,a.y,m.x+n.x,m.y+n.y,b.x,b.y,m.x-n.x,m.y-n.y],c[1])
	g.poly([a.x,a.y,m.x+n.x,m.y+n.y,b.x,b.y],c[3])
	streak(m+n,b,c[4])
	streak(a,m-n,c[2])

func spiral(p: Vector2, r: float, a: float, bend: float) -> void:
	var prev := p+Vector2.from_angle(a)*r
	for i in range(1,14):
		var point := p+Vector2.from_angle(a+i*0.15)*(r+bend*i/13.0)
		streak(prev,point,c[1+i/4],1 if i<7 else 2)
		prev = point

func flame(p: Vector2, height: int, angle: float, timing: float) -> void:
	var d := Vector2.from_angle(angle)
	var n := d.orthogonal()
	for j in height:
		var t := j/float(height)
		var mid := p+d*j+n*sin(t*6+timing)*t*3
		var w := roundi((1-t)*height*0.22)
		streak(mid-n*w,mid+n*w,c[2 if t<0.66 else 1])
		if w>0:
			streak(mid-n*(w-1),mid+n*(w-1),c[4 if t<0.28 else 3])

func flight(key: String, f: int) -> void:
	var p := Vector2(20,20)
	var sway := roundi(2*sin(phase))
	halo(p,12+sway)
	match key:
		"fire":
			for i in [-1,1,0]:
				flame(p+Vector2(3,i*3),15+sway-abs(i)*4,PI+i*0.13,phase+i*2)
			g.oval(23,20,3,4,c[3])
			g.oval(21,19,4,3,c[4])
		"ice":
			for i in [-1,1]:
				shard(p+Vector2(-10,i*(5+sway)),p+Vector2(1,i*3),1.8)
			shard(p+Vector2(-8,0),p+Vector2(11,0),5)
			glint(18+sway,18,2)
		"lightning":
			for i in 3:
				var axis := Vector2.from_angle(phase+i*TAU/3)
				fork(p,p+axis*(10+i),2+sin(i+phase))
			glint(20,20,3)
		"dark":
			for i in 3:
				flame(Vector2(19,17+i*3),12-i,PI+0.25,phase+i)
			g.stamp(15,14,["..aaaaaa...","abbbbbbbba.","abccbbbbbba","abbbbbbbbba","abbbbbbbbba","abbbaabaab.","abaadaada..",".abbaaabba.","..aabbbba..","...ababaa..","...a.a.a..."],{"a":c[0],"b":c[2],"c":c[3],"d":c[4]})
			g.dot(15+(f%5),10+sway,c[3])
		"blood":
			for i in [-1,1]:
				g.oval(8+sway,20+i*(3+f%4),2,1,c[2])
			g.poly([6,20,22,14,27,20,22,26],c[1])
			g.oval(22,20,5,5,c[2])
			g.oval(23,19,4,3,c[3])
			g.line(20+sway,18,24,18,c[4])
		"light","steel","gold":
			for i in 4:
				var axis := Vector2.from_angle(i*PI/2+phase/4)
				shard(p,p+axis*9,2)
			glint(20,20,7+sway)
		"earth":
			g.poly([12,16,21,12,27,17,26,23,19,28,13,24],c[0])
			g.poly([13,17,21,13,26,17,22,21,15,20],c[2])
			g.poly([15,20,22,21,19,26,14,23],c[1])
			fork(Vector2(20+sway,14),Vector2(21,25),2)
			g.box(9+sway,21,3,3,c[3])
		"wind":
			for i in 3:
				spiral(p,11,i*TAU/3+phase,-8)
		"poison":
			for i in 4:
				var q := p+Vector2.from_angle(i*1.7+phase)*5
				g.oval(q.x,q.y,i+2,i+2,c[1])
				g.oval(q.x,q.y,i+1,i+1,c[3])
				g.oval(q.x-1,q.y+1,i,i,c[2])
				g.line(q.x,q.y-i,q.x+1,q.y-i,c[4])
		"void":
			g.oval(20,20,8,8,c[2])
			g.oval(20,20,6,6,c[0])
			spiral(p,11,phase,-4)
			spiral(p,11,phase+PI,-4)
			g.line(19,20,21,20,c[4])
		"arcane":
			for i in [-1,1]:
				spiral(p,11,phase+i*PI/2,-4)
			for i in 4:
				var w := 6-i
				g.poly([20,20-w,20+w,20,20,20+w+1,20-w,20],c[i+1])

func impact(key: String, f: int) -> void:
	var p := Vector2(20,20)
	var t := f/7.0
	var r := 3.0+14*(1-pow(1-t,2))
	if f<5:
		halo(p,16-f*2)
	for i in 6:
		var a := i*TAU/6+0.28
		var d := Vector2.from_angle(a)
		var end := p+d*(r-i%3)
		var base := p+d*r*t
		match key:
			"fire":
				var q := Vector2(20+cos(a)*r*0.82,25-t*8+sin(a)*5)
				flame(q,roundi(13*(1-t))+1,-PI/2+cos(a)*0.3,phase+i)
			"ice","earth":
				shard(base,end,1+3*(1-t))
			"lightning":
				if f<6:
					fork(base,end,sin(i*13+f*4)*3)
			"wind","void","dark":
				if i%2==0:
					spiral(p,r-1,phase*0.6+a,-6*(1-t))
			"blood","poison":
				var q := end+Vector2(0,t*t if key=="blood" else -2*t)
				var w := roundi(3*(1-t))
				g.oval(q.x,q.y,w+1,w+1,c[1])
				g.oval(q.x,q.y-1,w,w,c[3])
				g.dot(q.x,q.y-w,c[4])
			_:
				streak(base,end,c[2],2)
				streak(base,end-d*2,c[4])
		if f>=3:
			g.dot(end.x,end.y,c[3])
	if f<4:
		glint(20,20,[5,11,7,3][f])
