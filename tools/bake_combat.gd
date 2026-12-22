extends "res://tools/bake_hero.gd"

var canvas: Pixels

func _initialize() -> void:
	var atlas := Pixels.new(96*8,96*66)
	for row in 66:
		action = row if row<50 else 36+(row-50)%8
		for d in 8:
			p = Pixels.new(64,64)
			canvas = Pixels.new(96,96)
			paint(M.IDLE,action%8,d)
			var dir := Pose.heading(d)
			var behind := dir.y < -0.5
			if not behind:
				body()
			armament(row,dir)
			if behind:
				body()
			var rect := canvas.img.get_used_rect()
			assert(rect.position.x>0 and rect.position.y>0 and rect.end.x<96 and rect.end.y<96)
			atlas.img.blit_rect(canvas.img,Rect2i(0,0,96,96),Vector2i(d,row)*96)
	atlas.save("res://art/actions.png")
	canvas = Pixels.new(96,32)
	sword(Vector2(9,22),Vector2(1,-1).normalized(),20)
	bow(Vector2(51,17),Vector2(1,-1).normalized(),13, false, 14)
	staff(Vector2(77,20),Vector2(1,-1).normalized(),11)
	canvas.save("res://art/arms.png")
	print("PASS baked 528 combat frames")
	quit()

func body() -> void:
	canvas.img.blend_rect(p.img,Rect2i(0,0,64,64),Vector2i(16,16))

func armament(row: int, dir: Vector2) -> void:
	var hand := grip+Vector2(16,16)
	var frame := row%12
	if row<12:
		var side := 1 if dir.x>=0 else -1
		var angle: float = [-0.4,-0.85,-1.34,-1.72,-1.02,-0.32,0.43,1.21,1.01,0.58,0.1,-0.32][frame]
		sword(hand,dir.rotated(side*angle),26)
	elif row<24:
		bow(hand,dir,[0,3,7,11,4,0,0,0,0,0,0,0][frame],frame<5,13)
	elif row<36:
		var angle: float = [-0.2,-0.3,-0.6,-0.85,-0.35,0.1,0.18,0.16,0.12,0,-0.1,-0.2][frame]
		staff(hand,Vector2(angle if dir.x<0 else -angle,-1).lerp(dir,0.48 if frame in [4,5,6,7] else 0.15).normalized(),17)
	elif row<44:
		sword(hand,Vector2(0.35+0.07*(row-36),-1).normalized(),23)
	elif row>=58:
		staff(hand,Vector2(0.12+0.05*(row-58),-1).normalized(),18)
	elif row>=50:
		bow(hand,dir.rotated((row-53)*0.07),0,false,15)

func stroke(a: Vector2,b: Vector2,c: String,w := 1) -> void:
	canvas.line(a.x,a.y,b.x,b.y,c,w)

func sword(at: Vector2, d: Vector2, length: float) -> void:
	var n := d.orthogonal()
	var guard := at+d*4
	var tip := at+d*length
	stroke(at-d*5,tip-d*3,INK,6)
	stroke(at-d*5,guard,"bb6740",2)
	stroke(guard,tip-d*2,"6998ab",4)
	stroke(guard+n,tip,"fffbdf",2)
	stroke(guard,tip-d*2,"b3e8ec")
	stroke(guard-n*6,guard+n*6,INK,4)
	stroke(guard-n*6,guard+n*6,"e29043",2)
	stroke(guard-n*4+d,guard+n*5+d,"ffea94")
	canvas.oval(guard.x,guard.y,2,2,"72404b")
	canvas.oval(guard.x,guard.y,1,1,"6affec")
	canvas.oval(at.x,at.y,2,2,"884541")
	canvas.dot(at.x,at.y-1,"ffd475")

func bow(at: Vector2, d: Vector2, pull: int, loaded: bool, length: float) -> void:
	var n := d.orthogonal()
	for side in [-1,1]:
		var elbow: Vector2 = at+n*side*length*0.65-d*2
		var tip: Vector2 = at+n*side*length-d*8
		stroke(tip,at-d*(4+pull),"fff0ba")
		stroke(at,elbow,INK,6)
		stroke(elbow,tip,INK,4)
		stroke(at,elbow,"9b4533",4)
		stroke(elbow,tip,"f4ac52",2)
		stroke(at+d,elbow+d,"ffde86")
		canvas.oval(tip.x,tip.y,1,1,"fff1a4")
	if loaded:
		stroke(at-d*(pull+4),at+d*11,"f0bf6a")
		stroke(at+d*9,at+d*11,"d5faff",3)
	canvas.oval(at.x,at.y,2,2,"512d40")

func staff(at: Vector2,d: Vector2,length: float) -> void:
	var tip := at+d*length
	stroke(at-d*12,tip,INK,5)
	stroke(at-d*12,tip,"ac6648",3)
	stroke(at-d*11,tip,"ffcc76")
	for side in [-1,1]:
		var end: Vector2 = tip+d.orthogonal()*side*5
		stroke(tip-d*7,end,INK,4)
		stroke(tip-d*7,end,"ed9950",2)
		stroke(end,end+d*4,"ffda85",2)
	canvas.oval(tip.x,tip.y,4,5,"123044")
	canvas.oval(tip.x,tip.y,3,4,"147f92")
	canvas.oval(tip.x-1,tip.y-1,2,3,"39f8d7")
	canvas.oval(tip.x-1,tip.y-2,1,1,"fffed7")
