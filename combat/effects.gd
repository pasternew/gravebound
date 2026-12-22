extends Node2D

var items: Array[Dictionary] = []
var reduced := false
const PARTICLE_BUDGET := 200
const DETAILED_WAVES := 5
const Sigils = preload("res://combat/sigils.gd")
var seals := 0
var particles := 0

func clear() -> void:
	items.clear()
	seals = 0
	particles = 0
	queue_redraw()

func sigil(id: int, at: Vector2, d: Vector2, color: Color, release: bool, life: float) -> void:
	if reduced or seals>=4:
		return
	seals += 1
	items.append({"p":at,"v":Vector2.ZERO,"color":color,"age":0.0,"life":life,"type":4,
		"id":id,"aim":d.angle(),"release":release})
	queue_redraw()

func bolt(a: Vector2,b: Vector2,tint: Color) -> void:
	var points := PackedVector2Array()
	for i in 9:
		var p := a.lerp(b,i/8.0)-Vector2(0,16)
		if i>0 and i<8 and not reduced:
			p += Vector2(randf_range(-6,6),randf_range(-6,6))
		points.append(p.round())
	items.append({"p":a,"v":Vector2.ZERO,"color":tint,"age":0.0,"life":0.2,"type":3,"path":points})
	queue_redraw()

func burst(at: Vector2, color: Color, count: int) -> void:
	if reduced:
		count = 2
	count = mini(count,PARTICLE_BUDGET-particles)
	if count<=0:
		return
	particles += count
	queue_redraw()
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
			if effect.type==0:
				particles -= 1
			elif effect.type==4:
				seals -= 1
			items.remove_at(i)
	queue_redraw()

func _draw() -> void:
	var detailed := 0
	for item in items:
		var t: float = item.age/item.life
		var color := Color(item.color,minf(1,2.1*(1-t)))
		var p: Vector2 = item.p.round()
		match item.type:
			4:
				if not reduced:
					var lines := Sigils.geometry(item.id,item.release,t,item.aim)
					draw_set_transform(p)
					draw_multiline(lines,Color(color,color.a*0.26),3)
					draw_multiline(lines,color.lightened(0.25),1)
					draw_set_transform(Vector2.ZERO)
			3:
				if not reduced:
					draw_polyline(item.path,Color(color,color.a*0.38),5)
				draw_polyline(item.path,color,2)
				draw_polyline(item.path,Color(Color.WHITE,color.a),1)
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
				if item.radius>38 and not reduced and detailed<DETAILED_WAVES:
					detailed += 1
					var lines := PackedVector2Array()
					var branches := PackedVector2Array()
					for i in 12:
						var axis := Vector2.from_angle(i*TAU/12+t*0.34)
						var cross := axis.orthogonal()
						var tip := p+axis*radius
						var tail := p+axis*radius*0.68
						lines.append(tip)
						lines.append(tail)
						for side in [-1,1]:
							branches.append(tip)
							branches.append(tip-axis*6+side*cross*5)
							branches.append(tail)
							branches.append(tail+axis*5+side*cross*3)
					draw_multiline(lines,Color(color,color.a*0.55),2)
					draw_multiline(branches,color,1)
