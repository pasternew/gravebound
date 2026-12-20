extends Node2D

var items: Array[Dictionary] = []
var reduced := false

func burst(at: Vector2, color: Color, count: int) -> void:
	queue_redraw()
	if reduced:
		count = 2
	for i in count:
		var v := Vector2.from_angle(randf()*TAU)*randf_range(42,138)
		items.append({"p":at+Vector2(0,-16),"v":v,"color":color,"age":0.0,"life":randf_range(0.13,0.3),"type":0})

func number(at: Vector2, text: String, color: Color, big := false) -> void:
	queue_redraw()
	items.append({"p":at+Vector2(randf_range(-6,6),-56),"v":Vector2(0,-30),"color":color,"age":0.0,"life":0.65,"type":1,"text":text,"size":15 if big else 11})

func wave(at: Vector2, radius: float, color: Color) -> void:
	queue_redraw()
	items.append({"p":at,"v":Vector2.ZERO,"color":color,"age":0.0,"life":0.27,"type":2,"radius":radius})

func advance(dt: float) -> void:
	if items.is_empty():
		return
	for i in range(items.size()-1,-1,-1):
		var effect := items[i]
		effect.age += dt
		effect.p += effect.v*dt
		if effect.type==0:
			effect.v.y += 230*dt
		if effect.age>=effect.life:
			items.remove_at(i)
	queue_redraw()

func _draw() -> void:
	for item in items:
		var t: float = item.age/item.life
		var color := Color(item.color,minf(1,2.1*(1-t)))
		var p: Vector2 = item.p.round()
		match item.type:
			0: draw_line(p,p-item.v*0.04,color,2)
			1:
				var font := ThemeDB.fallback_font
				p.x -= roundf(font.get_string_size(item.text,HORIZONTAL_ALIGNMENT_LEFT,-1,item.size).x*0.5)
				draw_string_outline(font,p,item.text,HORIZONTAL_ALIGNMENT_LEFT,-1,item.size,4,Color(Color("160d22"),color.a))
				draw_string(font,p,item.text,HORIZONTAL_ALIGNMENT_LEFT,-1,item.size,color)
			2:
				var radius: float = maxf(2,item.radius*(1-pow(1-t,3)))
				draw_arc(p,radius,0,TAU,48,color,2 if not reduced else 1)
				draw_arc(p,radius*0.85,0,TAU,48,Color(color,color.a*0.4))
				if item.radius>38 and not reduced:
					for i in 12:
						var axis := Vector2.from_angle(i*TAU/12+t*0.34)
						var cross := axis.orthogonal()
						var tip := p+axis*radius
						var tail := p+axis*radius*0.68
						draw_line(tip,tail,Color(color,color.a*0.55),2)
						for side in [-1,1]:
							draw_line(tip,tip-axis*6+side*cross*5,color)
							draw_line(tail,tail+axis*5+side*cross*3,color)
