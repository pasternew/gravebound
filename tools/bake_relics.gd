extends "res://tools/bake_court.gd"

const DARK := "130f22"
const G := "eb9b40"
const Y := "ffea98"
const B := "904132"
const M := "60ffe7"
const W := "fff3df"
const S := "9cb0cd"
const H := "444d70"

func jewel(x,y,w,c) -> void:
	p.poly([x,y-w-2,x+w+1,y,x,y+w+2,x-w-1,y],DARK)
	p.poly([x,y-w-1,x+w,y,x,y+w+1,x-w,y],c)
	p.line(x-w+1,y,x,y-w,W)
	p.dot(x,y,W)

func _initialize() -> void:
	var atlas := Pixels.new(256,128)
	for i in 30:
		p = Pixels.new(32,32)
		icon(i)
		var src := p.img.duplicate() as Image
		for x in 32:
			for y in 32:
				var pos := Vector2i(x,y)
				var c := src.get_pixelv(pos)
				if c.a==0:
					continue
				for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN,Vector2i(1,1)]:
					if src.get_pixelv(pos+d).a==0:
						p.dot(x+d.x,y+d.y,DARK)
				if src.get_pixel(x,y-1).a==0:
					c = c.lightened(0.27)
				elif src.get_pixel(x,y+1).a==0:
					c = c.darkened(0.4)
				p.dot(x,y,c.darkened(maxf(0,(x+y-29)*0.015)))
		atlas.img.blit_rect(p.img,Rect2i(0,0,32,32),Vector2i(i%8,i/8)*32)
	atlas.save("res://art/relics.png")
	quit()

func icon(i: int) -> void:
	match i:
		0,2:
			if i==2:
				p.poly([12,9,21,9,28,28,17,25,11,28,3,26],"287575")
				for k in 4:
					p.line(14+k,13,6+k*6,25,"35ac91")
			var y := 16 if i==0 else 10
			var w := 10 if i==0 else 7
			p.oval(16,y,w,w+1,"8e4a35" if not i else "39ac96")
			p.oval(16,y+2,w-2,w-2,DARK)
			for s in [-1,1]:
				p.line(16+s*(w-1),y,16+s*(w+1),y+w,B if not i else "195267",3)
				p.line(16,y-w+2,16+s*w,y,Y)
				p.line(16+s*w,y+w,16,y+w-2,G,2)
			jewel(16,y+w-1,2,M)
		1,3,17:
			var c: String = {1:"c69369",3:"7a97b6",17:"6454c3"}[i]
			p.poly([5,8,12,5,16,10,20,5,26,8,23,17,23,27,9,27,9,17],c)
			for s in [-1,1]:
				var x: int = 16+s*9
				p.line(x,10,x+s*2,19,H if i==3 else c,6)
				p.line(x-2,11,x+s*2-2,18,S if i==3 else Y)
				p.line(16,12,16+s*6,6,Y)
				if i==3:
					p.oval(x,10,5,5,H)
					p.oval(x-1,9,4,3,S)
					for k in 3:
						p.line(16,16+k*3,16+s*6,13+k*3,DARK,2)
						p.line(16,15+k*3,16+s*6,12+k*3,W)
			p.box(9,22,15,3,B)
			p.box(13,22,6,2,Y)
			if i==17:
				p.line(16,10,16,26,G,2)
				jewel(16,14,3,M)
		4,5,18:
			for j in 2:
				var x := 9+j*12
				var y := 7-j*3
				if i==4:
					p.box(6,4,20,9,H)
					p.box(6,5,20,3,B)
					p.box(14,5,5,3,Y)
					p.line(x+2,12,x,26,H,8)
					p.line(x,12,x-2,24,S)
					p.line(x-3,21,x+3,19,DARK)
				else:
					if i==18:
						y += 7
					p.box(x-3,y,9,24-y,B if i==18 else H)
					p.oval(x-1,25,6,3,"c47748" if i==18 else S)
					p.box(x-7,27,13,2,DARK)
					p.box(x-4,y,11,4,G)
					p.line(x-3,y+1,x+5,y+1,Y)
					p.line(x-2,y+5,x-2,22,"d2dbed")
					p.line(x-3,21,x+5,18,B,2)
					p.box(x+1,19,3,2,G)
		6:
			p.oval(16,17,8,7,B)
			for j in 4:
				var x := 10+j*4
				p.line(x,15,x+1,6+abs(j-1)*2,H,4)
				p.box(x-1,8+abs(j-1)*2,3,5,S)
			p.line(6,13,10,20,S,4)
			p.box(10,22,13,6,H)
			p.box(10,22,13,2,G)
			jewel(16,19,3,"ff4b32")
		7,13:
			p.oval(16,15,10,11,"7445ad" if i==7 else H)
			p.poly([7,13,25,13,22,24,16,28,10,24],S if i==13 else "af68bb")
			for s in [-1,1]:
				p.line(16+s*7,12,16+s*12,4,G,3)
				p.line(16+s*3,16,16+s*8,14,DARK,4)
				p.line(16+s*3,16,16+s*6,15,M)
				if i==13:
					p.line(16+s*7,8,16+s*9,13,W,2)
					p.line(16+s*4,20,16+s*5,25,H,2)
			p.line(16,6,16,21,G,3)
			jewel(16,11,2,"ff4f43")
		8:
			p.oval(16,9,5,5,B)
			p.oval(16,9,3,3,DARK)
			p.box(6,10,21,17,B)
			p.box(4,17,4,9,G)
			p.box(25,17,4,9,G)
			p.oval(16,12,11,6,"cd7642")
			p.box(11,19,11,7,"bd673b")
			for x in [9,20]:
				p.box(x,8,3,13,"612737")
				p.box(x,15,3,3,Y)
			jewel(16,13,2,M)
		9,14:
			for r1 in [11,9,8]:
				p.oval(16,15,r1,r1,B if r1==11 else (Y if r1==9 else DARK))
			if i==14:
				for s in [-1,1]:
					p.line(16,18,16+11*s,9,G,2)
				jewel(16,19,8,G)
				jewel(16,19,5,"ff4725")
			else:
				p.oval(16,8,7,5,G)
				jewel(16,8,4,"5abeff")
		10,19:
			p.line(6,26,24,8,B,4)
			p.poly([11,18,23,5,28,3,26,10,14,22],S if i==19 else "ff5028")
			p.line(11,18,26,4,W,2)
			p.line(14,19,25,8,"577fc0" if i==19 else Y)
			p.line(5,15,17,27,G,3)
			if i==10:
				p.line(5,15,4,10,Y,2)
				p.line(17,27,22,28,Y,2)
			jewel(11,21,2,M)
			p.box(3,26,4,3,Y)
		11:
			p.line(4,5,26,27,S)
			for j in 2:
				var x := 4 if j==0 else 26
				var y := 5 if j==0 else 27
				p.line(x,y,21,10,B,4)
				p.line(x,y,21,10,Y)
			p.line(6,25,27,4,S,2)
			p.poly([22,5,28,3,26,10],W)
			jewel(21,10,3,"ff673a")
		12:
			p.line(5,27,22,9,B,3)
			p.line(4,27,21,9,Y)
			p.oval(21,10,7,7,G)
			jewel(21,10,6,"a956e7")
			jewel(21,10,3,M)
			p.line(10,18,14,22,G,2)
		15:
			p.poly([3,8,10,14,11,8,16,3,21,8,22,14,29,8,25,25,7,25],G)
			p.box(6,18,21,6,B)
			p.box(6,19,21,2,Y)
			for x in [8,24]:
				jewel(x,19,2,M)
			jewel(16,16,6,Y)
			jewel(16,16,4,"ff3526")
		16:
			for s in [-1,1]:
				for j in 4:
					p.line(16+s*5,10+j*3,16+s*(12-j),4+j*7,"eb5341",4)
					p.line(16+s*5,10+j*3,16+s*(12-j),3+j*7,Y)
			p.poly([11,9,21,9,24,25,16,29,8,25],"942344")
			jewel(16,13,4,G)
		20,21,22,23:
			var c: Color = Color(["ef284b","417cff","2ad47d","ff923a"][i-20])
			var w: int = [10,8,7,11][i-20]
			p.box(12,4,9,10,S)
			p.box(11,4,11,4,B)
			p.box(11,7,11,2,Y)
			p.oval(16,19,w,9,S)
			p.oval(16,19,w-1,8,H)
			p.oval(16,21,w-1,6,c.darkened(0.35))
			p.oval(16,19,w-2,4,c)
			p.line(17-w,18,21-w,15,W,2)
			p.box(15,24,5,1,c)
			if i==23:
				jewel(17,20,3,Y)
		24:
			p.line(8,24,23,9,"e7bf98",5)
			p.line(8,23,23,8,W)
			for j in [7,22]:
				p.oval(j,29-j,3,3,W)
				p.oval(j+3,32-j,3,3,"dbc098")
		25,26:
			for j in range(3 if i==25 else 7):
				var x: int = [9,22,16][j%3] if i==25 else r(6,26)
				var y := 18 if i==25 else r(9,23)
				jewel(x,y,7 if i==25 else 3,"8052db" if i==25 else M)
			if i==25:
				p.poly([11,15,17,3,21,13,16,27],"a16dfa")
				p.line(17,4,14,15,W)
		27:
			for j in 4:
				var x := 11+j%2*9
				p.oval(x,23-j*4,7,4,B)
				p.oval(x,21-j*4,7,3,G)
				p.line(x-4,20-j*4,x+2,19-j*4,Y)
		28,29:
			p.box(3,14,26,13,B)
			p.box(4,15,24,4,DARK)
			p.box(4,24,24,2,G)
			var y := 5 if i==29 else 9
			p.box(3,y,26,7,"b55230")
			for x in [4,24]:
				p.box(x,y,4,7,G)
				p.box(x,18,4,8,G)
			p.box(4,y,24,1,Y)
			if i==29:
				p.box(4,12,24,6,DARK)
			else:
				jewel(16,17,4,Y)
				p.box(15,16,2,4,DARK)
