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
	var atlas := Pixels.new(256,224)
	for i in 53:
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
		47: # Freshly hewn logs
			for base in [Vector2i(16,25),Vector2i(8,21),Vector2i(11,14)]:
				var x: int = base.x
				var y: int = base.y
				p.line(x,y,x+10,y-9,"562532",9)
				p.line(x,y,x+10,y-9,"995137",7)
				p.line(x-1,y-2,x+9,y-11,"e49349",2)
				p.oval(x,y,4,4,B)
				p.oval(x,y,3,3,Y)
				p.oval(x,y,2,2,G)
				p.dot(x,y,B)
			p.poly([15,17,14,9,7,6,9,13],"6cc251")
			p.line(9,8,15,16,"266a55")
		48: # Stitched pelt
			p.poly([5,6,10,3,13,7,19,7,23,3,28,8,24,14,24,19,29,25,24,28,19,24,14,27,9,24,4,27,6,18,8,13],B)
			p.poly([7,6,10,5,14,9,20,8,23,5,26,8,21,15,25,24,17,22,10,23,11,13],"cc7138")
			p.line(10,6,14,11,Y,2)
			p.line(14,11,19,10,Y)
			p.line(11,20,23,7,B)
			for j in 4:
				p.line(11+j*3,17-j*3,14+j*3,20-j*3,Y)
		49: # Ash sword
			p.line(5,27,21,11,B,4)
			p.poly([10,17,18,7,29,3,26,12,15,22],"4c776b")
			p.poly([10,17,20,7,29,3,17,16],Y)
			p.line(14,18,26,6,"e59c3e",2)
			p.line(6,13,19,26,G,3)
			p.line(5,10,6,14,"7cde6a",3)
			p.line(18,25,22,26,"7cde6a",3)
			jewel(12,20,3,M)
			jewel(5,27,1,Y)
		50: # Thorn bow
			p.line(3,8,23,28,Y)
			for s in [0,1]:
				for i2 in 12:
					var x := 4+i2*2
					var y := 8+roundi(20.0*i2/11.0-10*sin(PI*i2/11.0))
					p.oval(x,y,2-s,2-s,B if s==0 else "6ecb60")
					if i2 in [3,5,7,9] and s==0:
						p.line(x,y,x+3,y-4,"e44870",2)
			p.line(5,25,25,6,G,2)
			p.poly([20,6,29,2,26,11,24,7],W)
			jewel(19,10,2,"ff3066")
		51: # Oak staff
			p.line(5,27,21,11,B,5)
			p.line(4,26,20,10,G,2)
			for j in 3:
				p.line(7+j*3,22-j*3,10+j*3,25-j*3,"348e70",2)
			p.oval(20,11,9,8,"246451")
			for j in 5:
				p.oval(13+j*3,10-roundi(5*sin(j*0.8)),3,3,"84d358")
			p.line(16,16,12,10,Y,2)
			p.line(17,16,26,12,G,2)
			jewel(20,10,4,M)
		52: # Antler mask
			for s in [-1,1]:
				var x: int = 16+s*11
				p.line(16+s*3,16,x,9,B,5)
				p.line(x,10,x+s,3,G,3)
				p.line(x,11,x-s*5,5,Y,2)
				p.dot(x+s,3,M)
			p.poly([6,14,16,9,26,14,23,20,19,22,18,29,14,29,13,22,8,20],"966345")
			p.poly([11,13,16,10,21,13,16,26],Y)
			for s in [-1,1]:
				p.line(16+s*3,19,16+s*7,15,DARK,5)
				p.line(16+s*3,18,16+s*6,16,M,2)
				p.dot(16+s,26,DARK)
			jewel(16,12,2,"43e9af")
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
		30: # Lunar ore
			for j in 3:
				var x: int = [17,9,20][j]
				var y: int = [11,20,20][j]
				p.poly([x-7,y+3,x-5,y-3,x+1,y-7,x+7,y-4,x+8,y+5,x-3,y+6],H)
				p.poly([x-7,y+3,x-5,y-3,x+1,y-7,x+5,y-4,x-2,y+2],S)
				p.line(x-4,y-2,x+1,y-6,W)
				p.line(x-2,y+3,x+6,y-3,M)
				p.line(x-2,y+4,x+6,y+4,DARK)
		31: # Wandering soul
			p.poly([4,12,10,16,16,3,17,12,24,7,23,16,28,12,25,24,16,29,7,24],"6843b8")
			p.poly([7,16,13,19,17,8,18,18,25,13,21,24,15,27,10,24],"2399bb")
			p.oval(16,20,6,5,M)
			p.oval(15,19,4,3,W)
			for x in [13,18]:
				p.box(x,19,2,3,"25436d")
			p.line(9,7,9,10,M)
			p.dot(24,4,W)
		32: # Eight-pointed royal relic
			for side in [-1,1]:
				p.line(16,16,16+side*9,7,B,4)
				p.line(16,16,16+side*9,25,B,4)
			p.poly([4,16,13,13,16,3,19,13,28,16,19,19,16,29,13,19],G)
			p.line(16,5,16,25,Y)
			p.line(6,16,26,16,Y)
			jewel(16,16,6,Y)
			jewel(16,16,4,"ea4434")
		33: # Forest vest with cross lacing
			p.poly([7,5,12,4,16,12,20,4,25,5,23,11,26,15,24,28,17,26,16,23,14,26,7,28,6,15,9,11],"225248")
			for s in [-1,1]:
				p.line(16+s*6,7,16+s*5,25,"348260",3)
				p.line(16+s*8,6,16+s*6,11,"63b57a")
				p.line(16+s*5,5,16,15,"915136",2)
				p.line(16+s*5,5,16,13,Y)
				p.line(16+s*8,20,16+s*5,22,"142e36")
				for k in 3:
					p.line(16+s*2,15+k*3,16-s*2,17+k*3,"e8b575")
		34: # Fur-lined ice mantle
			p.poly([8,10,23,10,29,27,23,24,20,29,16,15,11,29,9,23,3,25],"305cac")
			for s in [-1,1]:
				p.line(16+s*5,12,16+s*9,23,"5ca9e9",3)
				p.line(16+s*7,12,16+s*11,24,"b4f4ff")
			p.poly([4,14,8,8,24,8,28,14,23,13,22,18,16,14,10,18,9,14],"63bcf5")
			p.oval(16,8,9,4,"254073")
			for k in 9:
				var x := 6+k*2
				var y := 10-absi(k-4)
				p.oval(x,y,3,3,"8fbee4")
				p.oval(x,y-1,2,2,W)
			jewel(16,13,3,M)
		35: # Leather cuirass with bandolier
			p.poly([6,8,11,5,15,10,21,5,26,8,23,17,23,27,8,27,8,17],B)
			for j in 3:
				p.line(9,16+j*4,22,16+j*4,"62273a",3)
				p.line(9,15+j*4,22,15+j*4,"e69b4a")
			for s in [-1,1]:
				p.oval(16+s*9,10,5,4,"b55633")
				p.line(16+s*7,7,16+s*12,10,"ffba56")
			p.line(23,7,8,25,"4c2031",4)
			p.line(22,6,7,24,"97543c")
			for k in 5:
				p.box(20-k*3,9+k*3,2,2,Y)
		36: # Ribbed crimson cuirass
			p.poly([5,8,10,6,16,10,22,6,27,8,23,15,22,25,16,29,10,25,9,15],"981f42")
			for s in [-1,1]:
				var x: int = 16+s*10
				p.oval(x,10,4,4,"bd3145")
				p.line(x,9,x+s*2,4,"eee2bd",2)
				for j in 4:
					p.line(16,14+j*3,16+s*(8-j),11+j*3,"672039",2)
					p.line(16,13+j*3,16+s*(8-j),10+j*3,"ffe6ba",2)
					p.dot(16+s*(7-j),11+j*3,W)
			p.line(16,11,16,24,"bc9e87",2)
			jewel(16,12,3,"ff4e3e")
		37: # Highland kilt
			for x in [10,21]:
				p.box(x-3,18,6,10,H)
				p.line(x-2,18,x-2,27,S)
			p.poly([8,5,23,5,28,23,5,23],"ab2f39")
			for j in 4:
				p.line(10+j*4,8,8+j*5,22,"63233a",2)
				p.line(11+j*4,8,9+j*5,22,"e95539")
			for j in 3:
				p.line(8-j,12+j*4,24+j,12+j*4,"592439",2)
				p.line(8-j,13+j*4,24+j,13+j*4,"ea8744")
			p.box(7,5,18,5,"482233")
			p.box(13,5,6,5,G)
			p.box(14,6,4,3,"643541")
			p.line(14,6,17,6,Y)
		38: # Overlapping plate greaves
			p.box(6,4,20,7,"34437a")
			p.box(6,5,20,2,G)
			for x in [10,22]:
				p.box(x-4,9,8,19,"243269")
				p.line(x-3,9,x-3,26,"488aff",2)
				for j in 3:
					var y := 11+j*5
					p.poly([x-5,y-2,x+4,y-2,x+3,y+2,x,y+5,x-4,y+2],H)
					p.poly([x-4,y-2,x+3,y-2,x+2,y+1,x,y+3,x-3,y+1],S)
					p.line(x-4,y-2,x-1,y+1,W)
					p.dot(x,y+2,Y)
			jewel(16,6,2,"37c2ff")
		39: # Winged spectral boots
			for j in 2:
				var x := 8+12*j
				var y := 24-4*j
				p.poly([x-2,y-13,x+5,y-15,x+5,y+3,x-3,y+3,x-6,y-1,x-1,y-2],"158ea9")
				p.line(x-1,y-11,x-1,y-2,M)
				p.line(x-5,y-2,x-2,y+1,M,2)
				p.line(x-3,y-11,x+4,y-12,Y,2)
				for n in 3:
					p.line(x+3,y-8+n*3,x+8-n,y-13+n*4,"3ed5d0",2)
					p.line(x+3,y-9+n*3,x+8-n,y-14+n*4,W)
				jewel(x+2,y-4,2,M)
		40: # Winter mittens
			for j in 2:
				var x := 9+14*j
				var y := 14-3*j
				p.oval(x,y,5,7,"a11d3d")
				p.oval(x-4,y+2,2,3,"dd3e4c")
				p.line(x-2,y-4,x+2,y-5,"ef6173")
				p.line(x-2,y-3,x-2,y,"e33c52")
				for n in 4:
					p.oval(x-4+3*n,y+8+n%2,2,2,"c89687")
					p.oval(x-4+3*n,y+7+n%2,2,1,W)
				p.line(x-4,y+4,x+4,y+4,G)
				p.dot(x,y+2,Y)
		41: # Storm gauntlet
			p.oval(16,16,9,8,"523399")
			for j in 4:
				var x := 10+j*4
				var y := 5+absi(j-1)
				p.line(x,13,x+1,y,DARK,5)
				p.line(x,13,x+1,y,"9667ff",3)
				p.box(x,y,2,2,W)
				p.box(x-1,y+3,3,1,"433076")
			p.line(5,13,10,20,"805ce5",4)
			p.line(4,11,5,15,"d5beff")
			p.poly([7,21,24,21,26,28,6,28],"392466")
			p.line(7,22,24,22,G,2)
			p.poly([17,11,22,11,18,15,22,15,13,24,15,18,11,18],G)
			p.line(18,11,13,17,Y)
			p.line(19,16,15,20,Y)
		42: # Plague mask
			p.poly([3,14,10,6,20,4,28,11,25,22,17,25,6,19],"c9a072")
			p.line(5,12,12,7,Y,2)
			p.line(17,7,23,10,"95604b")
			for x in [10,22]:
				p.oval(x,14,5,5,"67333b")
				p.oval(x,14,4,4,DARK)
				p.oval(x,14,3,3,"168467")
				p.oval(x-1,13,1,1,"aaff91")
			p.poly([15,12,20,17,15,24,6,29,11,22],"342538")
			p.line(16,14,12,22,"855054",2)
			p.line(12,21,9,25,"b6825d")
			for x in [11,13,15]:
				p.dot(x,35-x,Y)
		43: # Knotted outlaw bandana
			p.poly([20,13,22,7,29,3,27,10,23,14,29,20,24,19],"ad193e")
			p.line(23,10,27,6,"ff6745")
			p.poly([4,10,12,13,21,11,25,16,18,21,15,28,6,20],"981331")
			p.poly([4,10,13,12,20,10,23,14,14,23,6,18],"db2340")
			p.line(5,11,13,14,"ff7652",2)
			p.line(13,14,20,12,"ff7652")
			p.line(7,16,13,18,"b4173b")
			p.line(13,19,20,15,"ff593a")
			jewel(22,13,2,Y)
		44: # Archer's quiver
			for k in 3:
				var x := 13+k*6
				var y := 5+absi(k-1)*2
				p.line(x,y,x-5,18,G,2)
				p.line(x,y,x-2,y+4,S,4)
				p.line(x+1,y-2,x-2,y+4,W)
			p.poly([9,10,23,15,15,28,6,26],"5b2b33")
			p.line(11,14,7,24,"a15a3a",2)
			p.line(9,11,23,16,G,3)
			p.line(8,10,23,15,Y)
			p.line(6,25,15,27,G,2)
			jewel(14,19,2,"a5ec84")
		45: # Spirit lantern
			p.oval(16,7,4,4,G)
			p.oval(16,7,2,2,DARK)
			p.poly([6,12,26,12,23,25,9,25],"146951")
			p.oval(16,19,6,6,"16bd75")
			p.poly([12,18,15,20,18,13,18,18,21,17,19,23,13,23],"bcff9f")
			p.oval(16,21,2,2,W)
			p.poly([5,13,10,8,22,8,27,13],"a44b2e")
			for s in [-1,1]:
				p.line(16+s*8,12,16+s*6,25,G,2)
				p.line(16+s*4,12,16+s*3,25,"925131")
				p.line(16+s*5,9,16+s*9,12,Y)
			p.line(6,13,26,13,Y)
			p.box(8,25,17,3,"a94d2f")
			p.line(8,25,24,25,Y)
			jewel(16,10,2,"45ffe5")
		46: # Striped pilgrim's scarf
			p.poly([17,13,24,10,28,22,25,21,24,26,20,22],"cd6830")
			p.poly([11,13,19,16,15,24,7,29,8,25,4,26],"ec9b34")
			p.line(13,17,9,24,Y,2)
			for j in 2:
				p.line(8+j*2,20-j*2,14+j*2,24-j*2,"713435")
				p.line(21,19-j*2,26,17-j*2,"683130")
			p.oval(15,11,11,7,"ce682c")
			p.oval(15,10,10,6,"ffc043")
			p.oval(15,9,8,4,"813136")
			p.oval(15,9,6,3,DARK)
			p.line(6,12,13,15,Y,2)
			p.line(13,15,21,13,Y)
