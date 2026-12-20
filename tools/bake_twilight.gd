extends "res://tools/bake_court.gd"

func _initialize() -> void:
	p = Pixels.new(640,360,104)
	for y in 360:
		var col := Color("15122f").lerp(Color("764877"),minf(1,y/140.0)).lerp(Color("ff915d"),clampf((y-130)/90.0,0,1))
		p.box(0,y,640,1,col)
	for i in 560:
		p.dot(r(10,637),r(0,164),["89638c","fdc697","bc86ab"][r(0,2)])
	for k in range(91,46,-1):
		for j in 145:
			var a := j*TAU/145
			var at := Vector2i(469+cos(a)*k,102+sin(a)*k)
			p.oval(at.x,at.y,2,2,p.img.get_pixelv(at).lerp(Color("ffbd84"),0.027))
	p.oval(469,102,52,52,"ffc282")
	p.oval(469,100,50,50,"ffebbb")
	for i in 66:
		var x := r(15,640)
		var y := r(43,185)
		var c: String = ["9c5e85","71426f","df7b83"][r(0,2)]
		for j in 4:
			p.oval(x+r(-21,21),y+j*2,r(8,41),r(0,1),c)
	for level in 3:
		var c: String = ["945379","563865","382c52"][level]
		for i in 45:
			var x := r(-40,660)
			var y := r(103,192)+level*33
			p.poly([x-102,300,x-42,y+66,x-22,y+56,x,y,x+51,y+64,x+104,300],c)
			p.poly([x-22,y+56,x,y,x+4,y+11,x-7,y+44],Color(c).lightened(0.06))
	for j in 10:
		var x := 384+j*14
		var h := r(120,186)
		spire(x,h,7)
	for data in [[397,136,9],[483,115,10],[450,104,14],[424,124,11],[461,140,8],[440,151,8],[502,158,7]]:
		spire(data[0],data[1],data[2])
	for i in 3:
		for x in 640:
			var y := roundi(241+i*26+sin(x*0.021+i*2)*16+cos(x*0.06)*4)
			var c: String = ["493259","27213e","161529"][i]
			p.box(x,y,1,100,c)
			if r(0,6)==0:
				var h := r(7,33)+i*4
				for j in 4:
					p.poly([x-2-j,y-h/2+j*4,x,y-h+j*4,x+2+j,y-h/2+j*4],c)
	for x in 640:
		var y := roundi(299+sin(x*0.032)*8+cos(x*0.019)*8)
		p.box(x,y,1,80,"100f20")
		p.box(x,y,1,r(1,6),"43314a")
		if r(0,4)==0:
			grass(x,y)
	tree(616,291,-1)
	grave(571,303)
	grave(365,291)
	lantern(512,308)
	for x in range(80,650,37):
		crown(x,370,r(21,46),0)
	for x in range(570,670,24):
		crown(x,47,r(25,58),1)
		crown(x-56,11,45,0)
	for x in 410:
		var a := smoothstep(410,219,x)*0.97
		for y in 360:
			p.dot(x,y,p.img.get_pixel(x,y).lerp(Color("0c0b19"),a))
	p.save("res://art/twilight.png")
	quit()

func spire(x,y,w) -> void:
	p.box(x-w,y,w*2,245-y,"251934")
	p.box(x-w,y,w-1,240-y,"392442")
	p.box(x-w-2,y,w*2+4,4,"1d1833")
	p.poly([x-w-3,y,x-w/2,y-9,x,y-w*4,x+w/2,y-10,x+w+3,y],"21162e")
	p.line(x-w-3,y,x,y-4*w,"cf6271")
	p.line(x,y-w*4,x,y-w*4-12,"160f24")
	p.poly([x,y-w*4-12,x+16,y-w*4-8,x,y-w*4-6],"922644")
	for j in 4:
		for s in [-1,1]:
			var a := r(0,4)
			p.box(x+s*4,y+7+j*15,2,r(4,9),"ff9951" if a==0 else "180f29")
