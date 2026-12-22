extends "res://tools/bake_combat.gd"

const Wardrobe = preload("res://actors/wardrobe.gd")
const GOLD := "eca145"
const LIGHT := "fff0b0"
const SILVER := "c4e6f4"
const IRON := "566888"
const NIGHT := "241b35"
const JADE := "63ffce"
const CRIMSON := "df3847"
const BROWN := "743833"
const SKIN := "c27942"
const PURPLE := "9551d1"
var book := Wardrobe.new()
var sheet := Image.create_empty(2048,2048,false,Image.FORMAT_RGBA8)
var found := {}
var line := PackedInt32Array()
var next_layer := 0
var cursor := Vector2i.ZERO
var tallest := 0
var mirrored := false
var blink := false

func _initialize() -> void:
	for row in Wardrobe.BODY_ROWS:
		var motion := 0
		var index := row
		action = -1
		if row>=38:
			action = row-38
			index = action%8
		else:
			while motion<3 and row>=Pose.START[motion+1]:
				motion += 1
			index -= Pose.START[motion]
		for d in 8:
			mirrored = Pose.heading(d).x<0
			blink = motion==0 and index==6
			line = PackedInt32Array()
			next_layer = 0
			paint(motion,index,d)
			assert(line.size()==next_layer)
			var near_side := -1 if face.x<=0 else 1
			var hand := joints(near_side,false)[1]
			var other := joints(-near_side,false)[1]
			if mirrored:
				hand.x = 63-hand.x
				other.x = 63-other.x
			book.primary.append(hand-Pose.PIVOT)
			book.secondary.append(other-Pose.PIVOT)
			grip = hand
			book.layers.append(line)
			if action>=0:
				for arm_row in ([action,action+14,action+22] if action in range(36,44) else [action]):
					canvas = Pixels.new(96,96)
					armament(arm_row,Pose.heading(d))
					if book.weapons.is_empty():
						book.weapons.resize(528)
					book.weapons[arm_row*8+d] = store(canvas.img)
		if row%10==0:
			print("Baked ",row," / ",Wardrobe.BODY_ROWS)
	var used := sheet.get_region(Rect2i(0,0,2048,cursor.y+tallest))
	book.png = used.save_png_to_buffer()
	var err := ResourceSaver.save(book,"res://art/wardrobe.res",ResourceSaver.FLAG_COMPRESS)
	print("Wardrobe atlas ",used.get_size()," • ",found.size()," unique sprites, result ",err)
	quit(err)

func store(img: Image) -> Vector2i:
	var rect := img.get_used_rect()
	if not rect.has_area():
		return Vector2i(-1,0)
	var crop := img.get_region(rect)
	var key := crop.get_data()
	var id: int = found.get(key,-1)
	if id<0 or book.regions[id].size!=rect.size:
		if cursor.x+rect.size.x>sheet.get_width():
			cursor = Vector2i(0,cursor.y+tallest)
			tallest = 0
		if cursor.y+rect.size.y>sheet.get_height():
			var bigger := Image.create_empty(sheet.get_width(),sheet.get_height()*2,false,sheet.get_format())
			bigger.blit_rect(sheet,Rect2i(Vector2i.ZERO,sheet.get_size()),Vector2i.ZERO)
			sheet = bigger
		id = book.regions.size()
		book.regions.append(Rect2i(cursor,rect.size))
		sheet.blit_rect(img,rect,cursor)
		found[key] = id
		cursor.x += rect.size.x
		tallest = maxi(tallest,rect.size.y)
	return Vector2i(id,rect.position.x+128*rect.position.y)

func begin(slot: int) -> void:
	assert(line.size()==next_layer)
	var length: int = 4+(2*Wardrobe.PIECES[slot].size() if slot>=0 else 0)
	next_layer += length
	line.append(slot)
	line.append(length)
	p = Pixels.new(64,64)

func layer() -> void:
	if mirrored:
		p.img.flip_x()
	var item := store(p.img)
	line.append(item.x)
	line.append(item.y)
	p.img.fill(Color.TRANSPARENT)

func stone(c: Vector2, color: String, r := 2) -> void:
	p.oval(c.x,c.y,r+1,r+1,INK)
	p.oval(c.x,c.y,r,r,GOLD)
	p.oval(c.x,c.y,r-1,r-1,color)
	p.dot(c.x,c.y-1,LIGHT)

func limb(side: int, leg: bool) -> void:
	var pair := joints(side,leg)
	var a := pair[0]
	var b := pair[1]
	begin(-1)
	super.limb(side,leg)
	layer()
	if leg:
		begin(4)
		layer()
		for id in Wardrobe.PIECES[4]:
			trousers(id,a,b,side)
			layer()
		begin(5)
		layer()
		for id in Wardrobe.PIECES[5]:
			shoe(id,b)
			layer()
	else:
		begin(1)
		layer()
		for id in Wardrobe.PIECES[1]:
			var sleeve: String = {"linen":"c48a51","tunic":"6047bf","vest":"275446"}[id]
			var elbow := a.lerp(b,0.64 if id!="vest" else 0.18)
			p.line(a.x,a.y,elbow.x,elbow.y,sleeve,5)
			p.line(a.x-2,a.y,elbow.x-2,elbow.y,LIGHT if id=="linen" else "96b7bf")
			layer()
		begin(3)
		layer()
		for id in Wardrobe.PIECES[3]:
			shoulder(id,a)
			layer()
		begin(6)
		layer()
		for id in Wardrobe.PIECES[6]:
			glove(id,b)
			layer()

func trousers(id: String,a: Vector2,b: Vector2,side: int) -> void:
	var mid := a.lerp(b,0.56).round()
	p.line(a.x,a.y,b.x,b.y,"232540",5)
	match id:
		"pants":
			p.line(a.x-1,a.y,b.x-1,b.y,"48587e",3)
			p.line(a.x-2,a.y,b.x-2,b.y,"798ba4")
			p.box(mid.x-2,mid.y-1,4,2,BROWN)
			p.dot(mid.x-1,mid.y-1,GOLD)
		"kilt":
			p.line(a.x,a.y,mid.x+side,mid.y,"4d1930",8)
			p.line(a.x,a.y,mid.x+side,mid.y,"ab263a",6)
			p.line(a.x-1,a.y,mid.x+side-1,mid.y,"541e34",2)
			p.box(mid.x+side-3,mid.y-2,6,1,"602036")
			p.box(mid.x+side-3,mid.y+1,6,1,GOLD)
			p.dot(mid.x+side+1,mid.y,LIGHT)
		"greaves":
			p.line(a.x,a.y,b.x,b.y,"2a5299",5)
			for k in 3:
				var c := a.lerp(b,0.3+k*0.21)
				p.box(c.x-3,c.y-2,6,3,INK)
				p.box(c.x-2,c.y-2,5,2,"829abc")
				p.box(c.x-2,c.y-2,3,1,SILVER)

func shoe(id: String,b: Vector2) -> void:
	var t := (b+face*2).round()
	var x := t.x
	var y := t.y
	var up := -1 if cos(tilt)<0 else 1
	match id:
		"boots":
			p.box(b.x-3,b.y-5*up,7,3,INK)
			p.box(b.x-3,b.y-4*up,6,2,GOLD)
			p.oval(x,y,4,3,INK)
			p.oval(x,y,3,2,IRON)
			p.box(x-2,y-up,5,1,SILVER)
			p.line(x-2,y+up,x+3,y+up,"263653")
		"shoes":
			p.oval(x,y,3,3,INK)
			p.oval(x,y,3,2,BROWN)
			p.box(x-2,y-up,5,2,SKIN)
			p.box(x-1,y-up,2,1,LIGHT)
			p.line(x-2,y+2*up,x+2,y+2*up,"371c2a")
		"wisp":
			var tip := t+face*3
			p.line(x,y,tip.x,tip.y-2*up,NIGHT,6)
			p.line(x,y,tip.x,tip.y-2*up,"149e9f",4)
			p.line(x-2,y,tip.x,tip.y-3*up,JADE)
			for k in 2:
				p.line(b.x-1,b.y-(1+k)*up,b.x-5+k,b.y-(3+k*2)*up,SILVER)

func glove(id: String,b: Vector2) -> void:
	var x := b.x
	var y := b.y
	var up := -1 if cos(tilt)<0 else 1
	match id:
		"gloves":
			p.oval(x,y,3,3,INK)
			p.oval(x,y,2,2,IRON)
			p.box(x-2,y-2,4,1,SILVER)
			p.box(x-2,y+1,4,1,"a74c37")
			p.dot(x,y,GOLD)
		"mitts":
			p.oval(x,y,4,4,INK)
			p.oval(x,y,3,3,"a3294a")
			p.oval(x-1,y-1,2,1,CRIMSON)
			p.box(x-3,y-up*3,7,2,"cc976b")
			p.box(x-3,y-up*3,5,1,LIGHT)
		"thunder":
			p.oval(x,y,4,4,NIGHT)
			p.oval(x,y,3,3,PURPLE)
			p.box(x-3,y-3,6,1,SILVER)
			p.line(x+1,y-2,x-1,y,GOLD)
			p.line(x+1,y,x-1,y+2,LIGHT)

func shoulder(id: String,a: Vector2) -> void:
	var x := a.x
	var y := a.y
	p.oval(x,y-1,5,4,INK)
	match id:
		"mail":
			p.oval(x,y-1,4,3,IRON)
			p.box(x-3,y-3,7,2,"99b3ce")
			p.box(x-3,y-3,4,1,SILVER)
			p.box(x-3,y+1,7,1,GOLD)
		"hide":
			p.oval(x,y-1,4,3,BROWN)
			p.box(x-3,y-3,6,2,SKIN)
			for k in [-2,1]:
				p.dot(x+k,y,GOLD)
		"ribs":
			p.oval(x,y-1,4,3,"90233e")
			p.line(x-3,y+1,x,y-4,LIGHT,2)
			p.line(x+1,y-3,x+4,y,"d9b795",2)
			p.dot(x,y,CRIMSON)

func torso() -> void:
	var c := joint(0,0,17)
	var x := c.x
	var y := c.y
	var up := -1 if cos(tilt)<0 else 1
	var rear := cos(tilt)*face.y - sin(tilt)*0.82 < -0.3
	begin(1)
	super.torso()
	layer()
	for id in Wardrobe.PIECES[1]:
		var shades: Array = {"linen":["74443e","b77a4a","ffce80"],"tunic":["372563","574db3","958dff"],"vest":["133342","286152","62a66d"]}[id]
		p.oval(x,y,7,8,INK)
		p.oval(x,y,6,7,shades[0])
		p.oval(x-1,y-up,5,6,shades[1])
		p.line(x-4,y-up*3,x-4,y+up*2,shades[2])
		if not rear:
			for side in [-1,1]:
				p.line(x+4*side,y-5*up,x,y-up,shades[2],2)
			if id=="vest":
				p.line(x,y-up,x,y+up*3,BROWN,3)
				p.dot(x,y,LIGHT)
				p.dot(x,y+up*2,GOLD)
			if id=="tunic":
				stone(c-Vector2(0,2*up),JADE)
		p.box(x-6,y+3*up,13,2,NIGHT)
		p.box(x-2,y+3*up,4,2,GOLD)
		layer()
	begin(3)
	layer()
	for id in Wardrobe.PIECES[3]:
		p.oval(x,y,6,6,INK)
		match id:
			"mail":
				p.oval(x,y,5,5,IRON)
				for k in 3:
					var v := y+up*(k*3-4)
					p.line(x-5,v,x,v+up*2,SILVER,2)
					p.line(x,v+up*2,x+5,v,"8b98b9",2)
					p.dot(x,v+up*2,LIGHT)
				p.box(x-4,y+5*up,9,1,GOLD)
			"hide":
				p.oval(x,y,5,5,BROWN)
				p.box(x-4,y-4,9,7,"a54c33")
				p.line(x-5,y-4*up,x+4,y+3*up,"3a2034",4)
				for i in 4:
					p.dot(x-5+i*3,y+(-4+i*2)*up,LIGHT)
				p.box(x-4,y+4*up,9,1,SKIN)
			"ribs":
				p.oval(x,y,5,5,"91223d")
				p.line(x,y-5*up,x,y+5*up,LIGHT,2)
				for k in 3:
					for side in [-1,1]:
						var v := y+up*(k*3-3)
						p.line(x,v,x+4*side,v-up,LIGHT)
						p.dot(x+5*side,v,"cc9f7b")
				p.oval(x,y,1,1,"ff5360")
		layer()
	begin(2)
	layer()
	for id in Wardrobe.PIECES[2]:
		var shade: String = {"cloak":"2f99a1","mantle":"ce3046","frost":"a2e3ff"}[id]
		var at := joint(0,1,22)
		p.oval(at.x,at.y,8,3,INK)
		p.oval(at.x,at.y,7,2,shade)
		p.line(at.x-4,at.y+up,at.x+5,at.y+up,"4f3d71" if id=="frost" else NIGHT)
		if id=="frost":
			for k in range(-6,7,3):
				p.oval(at.x+k,at.y,2,2,SILVER)
				p.dot(at.x+k,at.y-up,"ffffff")
		layer()
	begin(8)
	layer()
	for id in Wardrobe.PIECES[8]:
		if not rear:
			var side := 1 if id=="quiver" else -1
			p.line(x+side*5,y-up*5,x+side*3,y+up*2,BROWN,2)
			p.box(x+side*4-1,y,2,2,GOLD)
		layer()
	begin(9)
	layer()
	for id in Wardrobe.PIECES[9]:
		if id=="scarf":
			var collar := joint(0,2,22)
			var end := joint(0,-14-absf(step)*0.7,16+sin(phase)*2)
			if absf(face.x)<0.3:
				end.x -= 9
				end.y += up*5
			end.y = clampf(end.y,5,59)
			p.line(collar.x,collar.y,end.x,end.y,INK,6)
			p.line(collar.x,collar.y,end.x,end.y,"cd6328",4)
			p.line(collar.x,collar.y-up,end.x,end.y-up,LIGHT,2)
			for k in [0.66,0.84]:
				var q := collar.lerp(end,k)
				p.line(q.x,q.y-2,q.x,q.y+1,NIGHT)
			p.box(collar.x-7,collar.y-2,14,4,GOLD)
			p.box(collar.x-5,collar.y+up,10,1,LIGHT)
		elif not rear and id=="amulet":
			for side in [-1,1]:
				p.line(x+side*4,y-4*up,x,y,GOLD)
			stone(c,CRIMSON)
		elif id=="ring":
			p.oval(x+2,y+up*3,2,2,GOLD)
			p.oval(x+2,y+up*3,1,1,"50dcff")
			p.dot(x+1,y+up*3-1,"ffffff")
		layer()

func cloak() -> void:
	var at := joint(0,-3,23)
	var wind := (12.0 if running else 6.0)+absf(step)*0.4
	var edge := joint(0,-wind*(1-fold)-5,6+absf(step)*0.55+fold*11)
	edge.x += roundf(1.7*sin(phase+0.6))
	if face.y < -0.5 and not rolling:
		edge.y -= 4
	var up := -1 if cos(tilt)<0 else 1
	begin(2)
	super.cloak()
	layer()
	for id in Wardrobe.PIECES[2]:
		var tones: Array = {"cloak":["102d40","185668","30abb0","a6f2d8"],"mantle":["411731","902341","f24a41","ffca61"],"frost":["1d365b","2e6794","69bde4","ccfcff"]}[id]
		var x := at.x
		var y := at.y
		var u := edge.x
		var v := edge.y
		var w := (8 if running else 10)-fold*4
		for side in [-1,1]:
			var wing: bool = id=="mantle"
			var tip: float = clampf(u+side*(w+(4 if wing else 0)),3,60)
			var peak := v-up*(6 if wing else 0)
			if id=="frost":
				var start := at+Vector2(side*3,0)
				var tail := edge+Vector2(side*(w-1),side*2+up*2)
				p.line(start.x,start.y,tail.x,tail.y,NIGHT,6)
				p.line(start.x,start.y,tail.x,tail.y,tones[2],4)
				p.line(start.x-side,start.y,tail.x-side,tail.y,tones[3])
				p.oval(tail.x,tail.y,2,2,SILVER)
				tip = lerpf(tip,x,0.35)
				peak = lerpf(y,v,0.55)
			p.poly([x-2*side,y-1,x+side*7,y-1,tip,peak,u+side*4,peak+up*4,u-side,peak],INK)
			p.poly([x,y,x+side*6,y,tip-side,peak,u+side*4,peak+up*3,u,peak-up],tones[0])
			p.poly([x,y+up,x+side*5,y,tip-2*side,peak,u+side*4,peak+up],tones[1])
			p.line(x+5*side,y,tip-side,peak,tones[2],2)
			p.line(tip-side,peak,u+4*side,peak+up*3,tones[3])
			if wing:
				for k in 3:
					var root_pt := at+Vector2(side*(5+k),1+k*2)
					var barb := root_pt+Vector2(side*(9-k*2),up*(-5+k*3))
					p.line(root_pt.x,root_pt.y,barb.x,barb.y,tones[0],4)
					p.line(root_pt.x,root_pt.y,barb.x,barb.y,tones[2],2)
					p.dot(barb.x,barb.y,tones[3])
		layer()
	begin(8)
	layer()
	for id in Wardrobe.PIECES[8]:
		var c := joint(0,-8,17)
		var x := c.x
		var y := c.y
		match id:
			"pack":
				p.oval(x,y,7,7,INK)
				p.box(x-6,y-5,13,11,BROWN)
				p.box(x-6,y-5,12,6,SKIN)
				p.box(x-4,y-6,9,2,GOLD)
				for side in [-1,1]:
					p.box(x+side*5-1,y+1,3,4,"9e5034")
					p.dot(x+side*5,y+2,LIGHT)
				stone(c,JADE)
				p.box(x-2,y+4,5,1,NIGHT)
			"quiver":
				for k in 3:
					var tip := joint(-16+k*3,-12,28+k*3)
					tip.y = clampf(tip.y,6,58)
					p.line(x,y,tip.x,tip.y,INK,3)
					p.line(x,y,tip.x,tip.y,GOLD)
					p.line(tip.x,tip.y,tip.x-2,tip.y-3*up,JADE,2)
					p.dot(tip.x-2,tip.y-3*up,LIGHT)
				p.line(x+2,y+6*up,x-2,y-5*up,INK,8)
				p.line(x+2,y+6*up,x-2,y-5*up,"974631",6)
				p.line(x+1,y+5*up,x-3,y-4*up,SKIN,2)
				p.line(x-2,y+2*up,x+4,y,INK,2)
				p.line(x-2,y+2*up,x+4,y,GOLD)
				p.dot(x+1,y+up,LIGHT)
				p.box(x-5,y-5*up,7,2,GOLD)
				p.box(x-2,y+4*up,7,1,GOLD)
			"lantern":
				p.oval(x,y-6*up,3,4,GOLD)
				p.oval(x,y-6*up,2,3,NIGHT)
				p.box(x-5,y-6,11,13,INK)
				p.box(x-4,y-4,9,9,"22736c")
				p.oval(x,y,3,4,JADE)
				p.oval(x,y+up,1,2,"f5ffd6")
				for k in [-4,3]:
					p.box(x+k,y-4,1,9,SKIN)
					p.box(x-4,y+k,9,1,GOLD)
		layer()

func head() -> void:
	var c := joint(0,fold*6,31-fold*5)
	var view := face.y*cos(tilt)-sin(tilt)
	var rows: Array = BACK if view< -0.27 else (SIDE if view<0.32 else (QUARTER if face.x>0.3 else FRONT))
	var up := -1 if cos(tilt)< -0.1 else 1
	var x := c.x
	var y := c.y
	var shift := 0 if rows==FRONT else (3 if rows==QUARTER else 5)
	var side := shift==5
	if up<0:
		rows = rows.duplicate()
		rows.reverse()
	var sx := x+shift
	begin(0)
	super.head()
	eyelids()
	layer()
	for id in Wardrobe.PIECES[0]:
		var shades: Array = {"hood":["562934","813835","b85b35","e49848","ffcf78","fff0ac"],"helm":["2b2546","393a59","616d91","8694ad","bddbec","efffff"],"crown":["231731","27314c","2b6765","3e9791","71d5ac","c0ffd2"]}[id]
		var palette := HOOD.duplicate()
		for i in 6:
			palette[["s","d","m","w","l","a"][i]] = shades[i]
		p.stamp(x-8,y-8,rows,palette)
		match id:
			"hood":
				p.line(x-6,y-up*3,x-1,y-up*9,INK,2)
				p.line(x-6,y-up*3,x-1,y-up*9,GOLD)
				if view>= -0.27:
					p.line(sx-4,y+up,sx,y-2*up,GOLD)
					p.line(sx,y-2*up,sx+(2 if side else 4),y,GOLD)
					p.dot(sx,y-up,LIGHT)
				else:
					p.line(x-3,y,x,y+3*up,GOLD)
					p.line(x,y+3*up,x+3,y,GOLD)
			"helm":
				for signum in [-1,1]:
					var end := Vector2(x+signum*12,clampf(y-up*9,4,59))
					p.line(x+signum*5,y-up*2,end.x,end.y,INK,5)
					p.line(x+signum*5,y-up*2,end.x,end.y,SKIN,3)
					p.line(x+signum*6,y-up*4,end.x,end.y,LIGHT)
					p.line(end.x,end.y,end.x,clampf(y-up*12,2,61),GOLD,2)
				p.line(x-7,y,x+7,y,INK,4)
				p.line(x-7,y-up,x+7,y-up,SILVER,2)
				if view>= -0.27:
					p.line(sx,y-6*up,sx,y+6*up,IRON,3)
					p.line(sx,y-5*up,sx,y+4*up,SILVER)
					p.box(sx-(3 if side else 5),y+5*up,6 if side else 10,2,IRON)
					for i in range(-2,3,2):
						p.line(sx+i,y+5*up,sx+i,y+7*up,NIGHT)
			"crown":
				for k in range(-2,3):
					var px := x+k*3
					var py := clampf(y-up*(12 if k==0 else (10 if abs(k)==2 else 8)),3,60)
					p.line(px,y-3*up,px+k,py,INK,4)
					p.line(px,y-3*up,px+k,py,GOLD,2)
					p.dot(px+k,py,LIGHT)
				p.box(x-7,y-up*4,15,3,"97422e")
				p.box(x-7,y-up*4,15,1,GOLD)
				stone(Vector2(x+shift*0.5,y-3*up),JADE)
		eyelids()
		layer()
	begin(7)
	layer()
	for id in Wardrobe.PIECES[7]:
		if id=="hartmask":
			for signum in [-1,1]:
				if side and signum>0 and view>= -0.27:
					continue
				var branch: int = x+signum*9
				var tip := clampf(y-10*up,4,59)
				p.line(x+signum*5,y,branch,y-5*up,INK,4)
				p.line(x+signum*5,y,branch,y-5*up,BROWN,2)
				p.line(branch,y-5*up,branch+signum*2,tip,GOLD,2)
				p.line(branch,y-5*up,branch-signum*2,tip+2*up,LIGHT)
				p.dot(branch+signum*2,tip,JADE)
		if view>= -0.27:
			var width := 4 if side else 6
			var y0 := y+4*up
			match id:
				"hartmask":
					p.oval(sx,y0,width,5,NIGHT)
					p.oval(sx,y0,width-1,4,"876145")
					p.line(sx,y0-4*up,sx,y0+5*up,LIGHT,3)
					for s in [-1,1]:
						var ex: int = sx+s*(width-3)
						p.line(ex,y0-up,ex+s*2,y0-3*up,NIGHT,3)
						p.line(ex,y0-up,ex+s,y0-2*up,JADE)
					p.dot(sx,y0+4*up,NIGHT)
					p.dot(sx,y0-4*up,JADE)
				"mask":
					p.oval(sx,y0,width,4,NIGHT)
					for signum in [-1,1]:
						if side and signum>0:
							continue
						var px: float = sx+signum*(width-2)
						p.line(px,y0,px+signum*2,y0-4*up,GOLD,2)
						p.line(px,y0,sx,y0+3*up,PURPLE,3)
						p.line(px,y0-up,px-signum,y0,"ff79e5",2)
					p.dot(sx,y0+up,SILVER)
				"plague":
					var tip := Vector2(sx+shift*1.35,y0+up*(3 if side else 6))
					p.oval(sx,y0,width,4,"d0ab71")
					p.line(sx,y0+up,tip.x,tip.y,INK,4)
					p.line(sx,y0,tip.x,tip.y,"775352",2)
					p.dot(tip.x,tip.y,LIGHT)
					for signum in [-1,1]:
						if side and signum>0:
							continue
						var px: float = sx+signum*(width-3)
						p.oval(px,y0-up,2,2,NIGHT)
						p.oval(px,y0-up,1,1,JADE)
				"veil":
					p.line(sx-width,y0+up,sx+width,y0+up,"761830",4)
					p.line(sx-width,y0,sx+width,y0,CRIMSON,2)
					p.line(sx-width,y0,sx,y0+up*2,"ff7751")
					p.dot(sx,y0+up*3,CRIMSON)
		if id=="veil" and (shift or view< -0.27):
			var back := x-6 if face.x>0.3 else x
			for i in 2:
				var tx := back-8+i*3
				var ty := y+up*(4+i*4+roundf(sin(phase)*2))
				p.line(back,y+up*4,tx,ty,"811635",3)
				p.line(back,y+up*3,tx,ty,CRIMSON)
		layer()

func eyelids() -> void:
	if blink:
		for y in range(19,28):
			for x in range(21,44):
				if p.img.get_pixel(x,y)==Color(HOOD.e):
					p.dot(x,y,HOOD.x)
