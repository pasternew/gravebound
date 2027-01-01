extends SceneTree

# In the arch the vanishing point is 25 px above the Warden's feet.
# Small wayshrines have their own outline and perspective at native scale.
const Pixels = preload("res://tools/pixels.gd")
const PALETTES := [
	["100f25","1a1c40","313669","3b6d90","39bcbd","7dfade","e9fff4"],
	["1b1125","361934","682942","b64d42","ef8a42","ffd877","fffacf"],
	["100924","281243","492076","7c3bab","b76adb","efadff","fff4ff"]
]
const FRAMES := 24
var sheet := Pixels.new(72*FRAMES,84*3+52*3+16*6+48)
var p
var c: Array

func _initialize() -> void:
	for theme in 3:
		c = PALETTES[theme]
		for f in FRAMES:
			var t := TAU*f/FRAMES
			p = Pixels.new(72,84)
			_vista(t)
			sheet.img.blit_rect(p.img,Rect2i(0,0,72,84),Vector2i(f*72,theme*84))
			p = Pixels.new(52,52)
			_way(t,theme)
			sheet.img.blit_rect(p.img,Rect2i(0,0,52,52),Vector2i(f*52,252+theme*52))
	for f in FRAMES:
		for kind in 6:
			p = Pixels.new(16,16)
			_air(TAU*f/FRAMES,kind)
			sheet.img.blit_rect(p.img,Rect2i(0,0,16,16),Vector2i(f*16,408+kind*16))
		p = Pixels.new(48,48)
		_raven(f)
		sheet.img.blit_rect(p.img,Rect2i(0,0,48,48),Vector2i(f*48,504))
	sheet.save("res://art/threshold.png")
	quit()

func _vista(t: float) -> void:
	# Recessed sky, stepped clouds, and a crescent behind the belfry.
	for j in 54:
		var r := roundi(sqrt(400-pow(maxi(0,20-j),2)))
		p.box(36-r,7+j,2*r+1,1,c[clampi((j+6)/10,1,4)])
	p.oval(42,24,8,8,c[5])
	p.oval(42,24,6,6,c[6])
	p.oval(39,22,6,6,c[2])
	for i in 16:
		var x := 21+i*13%26+roundi(sin(t+i)*4)
		var y := 18+i*17%22
		if i%3==0:
			p.box(x,y,4+i%5,1,c[3])
		else:
			p.dot(x,y,c[5 if sin(t+i)>0 else 4])
	for i in 7:
		var x := 20+i*5
		var y := 37+i*19%7
		p.poly([x-6,49,x,y-5,x+5,49],c[3])
	for tower in [[22,37,2],[28,24,3],[34,33,2],[48,30,2],[52,39,2]]:
		var x: int = tower[0]
		var y: int = tower[1]
		var w: int = tower[2]
		p.box(x-w,y+9,2*w+1,46-y,c[1])
		p.box(x+w,y+10,1,8,c[2])
		p.poly([x-w-1,y+10,x,y,x+w+1,y+10],c[0])
		p.line(x,y+2,x+w+1,y+10,c[2])
		p.box(x-1,y+11,1,3,c[5])
		p.dot(x+1,y+11,c[4])
		if w==3:
			p.box(x-1,y,3,1,c[0])
			p.box(x,y-2,1,5,c[0])
	for s: int in [-1,1]:
		for i in 5:
			var x := 36+s*(6+3*i)
			p.poly([x-5,61,x,48-i*3,x+5,61],c[0])
			p.line(x,51-i*2,x-s*4,45-i*2,c[0])
	# Broken causeway reflected in the rippling pool.
	for i in 16:
		var w := 1+roundi(i*i*0.06)
		p.box(36-w,46+i,2*w+1,1,c[2 if i%3 else 3])
		p.dot(36-w+2,46+i,c[4])
	for i in 13:
		var w := 24-i
		p.box(36-w,62+i,2*w+1,1,Color(c[3],(13-i)*0.053))
		p.box(31+sin(i*5+t)*6,62+i,3+i%8,1,Color(c[5],(13-i)*0.061))
	for i in 3:
		p.box(17+i,61+i,39-2*i,1,c[5-i])
	for s: int in [-1,1]:
		for j in 56:
			var r := sqrt(441-pow(maxi(0,21-j),2))
			var x := 36+s*roundi(r)
			var u := sin(t*2+j*0.27+s)
			p.box(x-1,j+6,3,1,c[4])
			p.dot(x,j+6,c[6 if u>0.45 else 5])
			if j>8:
				p.dot(x-s*roundi(3+u*1.5),j+6,c[4 if u>0 else 3])
				if j>25 and u>0:
					p.dot(x+s*3,j+6,c[5])
		for i in 8:
			var a := fposmod(i*0.31+t/TAU,1)
			var x := 36+s*roundi(16+sin(i+a*TAU)*8)
			var y := 62-roundi(41*a)
			p.box(x,y,1,2,c[4])
			p.dot(x,y,c[6])
			if sin(t+i*3)>0.9:
				p.dot(x-1,y,c[5])
				p.dot(x+1,y,c[5])

func _way(t: float,theme: int) -> void:
	p.oval(26,41,23,6,"130e22ab")
	p.oval(26,40,20,5,"554256")
	p.oval(26,39,18,4,c[1])
	p.oval(26,39,15,3,c[4])
	p.oval(26,39,12,2,c[2])
	for j in 35:
		var r := roundi(sqrt(1-pow((j-17)/17.0,2))*13)
		p.box(26-r,j+5,2*r+1,1,c[0])
		for i in range(-r+1,r):
			var d := Vector2(i,(j-17)*0.74)
			var band := d.length()+sin(d.angle()*3-t+d.length()*0.64)*1.6
			p.dot(26+i,5+j,c[clampi(int(band*0.4)-1,0,4)])
	for s: int in [-1,1]:
		for j in 35:
			var x := 26+s*roundi(sqrt(1-pow((j-17)/17.0,2))*13)
			p.dot(x,j+5,c[5 if sin(j*0.3+t*2)>0 else 4])
		var x: int = 26+s*17
		p.poly([x-4,40,x,14,x+4,40],"130f23")
		p.line(x,19,x-s*2,36,"716078",2)
		p.line(x,19,x+s*2,35,"44364e")
		p.box(x-4,35,9,5,"201932")
		p.box(x-3,36,7,1,"a17867")
		p.box(x-1,30,3,1,"df985d")
		p.box(x-3,22,7,2,"bc7959")
		p.dot(x,23,"ffe696")
		p.box(x,25,1,3,c[5])
		p.poly([x-2,17,x,11,x+2,17,x,20],c[4])
		p.box(x,14,1,3,c[6])
		for i in 4:
			var f := fposmod(i*0.23+t/TAU,1)
			p.dot(x+sin(i+f*5)*4,16-f*14,c[5])
	var y := 21+roundi(sin(t)*1.5)
	if theme==2:
		p.oval(26,y,6,3,c[5])
		p.oval(26,y,2,3,c[1])
		p.dot(27,y-1,c[6])
	else:
		var s := -1 if theme==0 else 1
		for k in [-3,3]:
			for d in [-1,1]:
				p.line(26,y+k+s*2,26+d*5,y+k-s*2,c[4],3)
				p.line(26,y+k+s*2,26+d*5,y+k-s*2,c[6])

func _air(t: float,kind: int) -> void:
	match kind:
		0: # Silk moth, wings fold along the body.
			var span := 2+roundi(2*sin(t))
			for s: int in [-1,1]:
				p.poly([8,8,8+s*(span+1),4,8+s*span,9,8,10],"7fc4bd")
				p.line(8,8,8+s*(span+1),4,"fff2ca")
				p.box(8+s*maxi(span-1,1),9,1,2,"dfad74")
			p.box(8,7,1,4,"664154")
			p.dot(8,7,"ffeaa4")
		1: # A turning beech leaf.
			var v := Vector2.from_angle(t)*4
			var n := v.orthogonal()*cos(t*2)*0.62
			var o := Vector2(8,8)
			var a := o-v
			var b := o+v
			p.poly([a.x,a.y,8+n.x,8+n.y,b.x,b.y,8-n.x,8-n.y],"a83543")
			p.line(a.x,a.y,b.x,b.y,"ef8047" if n.x>0 else "ca4b35")
			p.dot(a.x,a.y,"ffcc6f")
		2:
			for i in 4:
				var d := Vector2.from_angle(t/4+i*PI/2)*3
				p.line(8,8,8+d.x,8+d.y,"9bd4f3")
			p.dot(8,8,"fffaff")
		3:
			for i in 7:
				var x := 8+sin(t*2+i*0.6)*i/4
				p.box(x,10-i,2,1,"ff7135" if i<4 else "c74239")
				if i<4:
					p.dot(x,10-i,"ffdf80")
		4: # Spirit taper
			for j in 10:
				var x := 8+sin(t*2+j*0.7)*j/4
				var w := maxi(0,roundi((9-j)*0.34))
				p.box(x-w,12-j,w*2+1,1,"338298")
				p.dot(x,12-j,"b8fff1" if j<6 else "60f4d2")
		5:
			for i in 6:
				var a := t+i*TAU/6
				p.line(8+cos(a)*3,8+sin(a)*4,8+cos(a+0.65)*4,8+sin(a+0.65)*5,"b28bd3")
			p.box(8,7,1,3,"fff5cc")
			p.box(7,8,3,1,"f1bbff")

func _raven(f: int) -> void:
	var fly := f>=12
	var t := TAU*(f%12)/12
	var peck := 0 if fly else maxi(0,roundi(6*sin(t)))
	var y := 25+roundi(sin(t)*1.5) if fly else 25
	var black := "100d20"
	var blue := "393454"
	var edge := "676589"
	var tip := "a4a1b6"
	# Tail fan, folded feet and the far wing.
	for i in 3:
		p.line(21,y-1+i,7+i,y+i*2,black,2)
	p.line(9,y,18,y-1,blue)
	if not fly:
		for x in [21,26]:
			p.line(x,y+3,x-1,y+7,black)
			p.box(x-2,y+7,5,1,black)
			p.dot(x+2,y+7,edge)
	else:
		p.poly([19,y,26,y-2,28+cos(t)*6,y-13*cos(t+0.5),17,y-4],blue)
	p.oval(23,y,9,5,black)
	p.oval(24,y-2,7,3,blue)
	p.line(19,y-4,25,y-5,edge)
	var x := 29+peck/2+int(fly)*4
	var head := y-6+peck*2+int(fly)*3
	p.line(26,y-1,x,head,black,6)
	p.oval(x,head,5,4,black)
	p.line(x-3,head-3,x+1,head-4,edge)
	p.line(x-4,head-2,x,head-3,blue)
	p.poly([x+4,head-1,x+10,head+1+peck/2,x+4,head+2],black)
	p.line(x+4,head-1,x+9,head+1+peck/2,tip)
	p.dot(x+2,head-1,"f4c477")
	p.dot(x+2,head,"8c423c")
	if fly:
		var bend := Vector2(22+4*sin(t),y-10*cos(t))
		for i in 6:
			var point := Vector2(6+i*2+4*sin(t-0.8),y-(14+i)*cos(t-0.8))
			p.poly([18,y+1,bend.x,bend.y,point.x,point.y,point.x+3,point.y+1,27,y+1],black)
			p.line(bend.x,bend.y,point.x,point.y,blue)
			p.dot(point.x,point.y,edge)
		p.line(26,y-1,bend.x,bend.y,edge)
	else:
		for i in 3:
			p.line(24,y-2+i*2,14+i*2,y+1+i,black,3)
			p.line(24,y-3+i*2,14+i*2,y+i,edge if i==0 else blue)
		p.line(18,y-2,22,y-3,tip)
