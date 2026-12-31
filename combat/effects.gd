extends Node2D

var items: Array[Dictionary] = []
var reduced := false
const PARTICLE_BUDGET := 200
const Ground = preload("res://combat/wave_view.gd")
const Sigils = preload("res://combat/sigils.gd")
const Embers = preload("res://combat/embers.gd")
const IMPACT_LIMIT := 20
const TEXT_LIMIT := 32
enum FX { SPARK, NUMBER, WAVE, ARC, SEAL, CONTACT, RISE }
var seals := 0
var particles := 0
var impacts := 0
var labels: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var ground: Ground

func _ready() -> void:
	# Put area effects beneath the actors. Contacts and text stay in front.
	ground = Ground.new()
	ground.z_as_relative = false
	ground.z_index = -1
	add_child(ground)
	for item in items:
		if item.type==FX.WAVE:
			ground.waves.append(item)

func clear() -> void:
	items.clear()
	seals = 0
	particles = 0
	impacts = 0
	labels.clear()
	if ground:
		ground.waves.clear()
		ground.queue_redraw()
	queue_redraw()

func sigil(id: int, at: Vector2, d: Vector2, color: Color, release: bool, life: float) -> void:
	if reduced or seals>=4:
		return
	seals += 1
	items.append({"p":at,"v":Vector2.ZERO,"color":color,"age":0.0,"life":life,"type":FX.SEAL,
		"id":id,"aim":d.angle(),"release":release})
	queue_redraw()

func bolt(a: Vector2,b: Vector2,tint: Color) -> void:
	var points := PackedVector2Array()
	for i in 9:
		var p := a.lerp(b,i/8.0)-Vector2(0,16)
		if i>0 and i<8 and not reduced:
			p += Vector2(rng.randf_range(-6,6),rng.randf_range(-6,6))
		points.append(p.round())
	items.append({"p":a,"v":Vector2.ZERO,"color":tint,"age":0.0,"life":0.2,"type":FX.ARC,"path":points})
	queue_redraw()

func burst(at: Vector2, color: Color, count: int) -> void:
	if reduced:
		return
	count = mini(count,PARTICLE_BUDGET-particles)
	if count<=0:
		return
	particles += count
	queue_redraw()
	for i in count:
		var v := Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(42,138)
		items.append({"p":at+Vector2(0,-16),"v":v,"color":color,"age":0.0,"life":rng.randf_range(0.13,0.3),"type":FX.SPARK})

func contact(at: Vector2, element: StringName, direction: Vector2, forceful: bool) -> void:
	if reduced or impacts>=IMPACT_LIMIT:
		return
	impacts += 1
	items.append({"p":at+Vector2(0,-16),"v":Vector2.ZERO,"color":Color.WHITE,"age":0.0,
		"life":0.29 if forceful else 0.21,"type":FX.CONTACT,"element":element,"aim":direction.angle()})
	queue_redraw()

func rise(at: Vector2, tint: Color, level_up: bool) -> void:
	if reduced:
		return
	items.append({"p":at,"v":Vector2.ZERO,"color":tint,"age":0.0,
		"life":0.76 if level_up else 0.48,"type":FX.RISE,"level_up":level_up})
	queue_redraw()

func number(at: Vector2, text: String, color: Color, big := false, target: Node2D = null) -> void:
	# Separate simultaneous hits without moving the label far from its target.
	if labels.size()>=TEXT_LIMIT:
		if not big:
			return
		var oldest := labels.pop_front() as Dictionary
		items.erase(oldest)
	var height := 51
	if target and target.has_method("bar_height"):
		height = target.bar_height()+27
	var origin := at+Vector2(0,-height)
	var where := origin
	for offset in [Vector2.ZERO,Vector2(11,-14),Vector2(-17,-25),Vector2(17,-32)]:
		where = origin+offset
		var free_space := true
		for other in labels:
			var delta: Vector2 = other.p-where
			if absf(delta.x)<23 and absf(delta.y)<13:
				free_space = false
				break
		if free_space:
			break
	var label := {"p":where,"v":Vector2.ZERO,"color":color,"age":0.0,"life":0.65,
		"type":FX.NUMBER,"text":text,"size":15 if big else 11,"start":where}
	labels.append(label)
	items.append(label)
	queue_redraw()

func wave(at: Vector2, radius: float, color: Color, element: StringName = &"", aim := 0.0, half := PI) -> void:
	var item := {"p":at,"v":Vector2.ZERO,"color":color,"age":0.0,"life":0.32,
		"type":FX.WAVE,"radius":radius,"element":element,"aim":aim,"half":half}
	items.append(item)
	if ground:
		ground.waves.append(item)
		ground.reduced = reduced
		ground.queue_redraw()

func advance(dt: float) -> void:
	if items.is_empty():
		return
	if ground and not ground.waves.is_empty():
		ground.reduced = reduced
		ground.queue_redraw()
	for i in range(items.size()-1,-1,-1):
		var effect := items[i]
		effect.age += dt
		effect.p += effect.v*dt
		if effect.type==FX.SPARK:
			effect.v.y += 230*dt
		elif effect.type==FX.NUMBER:
			var t: float = effect.age/effect.life
			effect.p = effect.start-Vector2(0,6*t if reduced else 24*t*(2-t))
		if effect.age>=effect.life:
			match effect.type:
				FX.SPARK: particles -= 1
				FX.SEAL: seals -= 1
				FX.CONTACT: impacts -= 1
				FX.NUMBER: labels.erase(effect)
				FX.WAVE:
					if ground:
						ground.waves.erase(effect)
			items.remove_at(i)
	queue_redraw()

func _draw() -> void:
	for item in items:
		var t: float = item.age/item.life
		var color := Color(item.color,minf(1,2.1*(1-t)))
		var p: Vector2 = item.p.round()
		match item.type:
			FX.CONTACT:
				if not reduced:
					Embers.draw(self,p,item.element,8+int(8*t),item.aim,color.a)
			FX.RISE:
				if not reduced:
					_rise(p,color,t,item.level_up)
			FX.SEAL:
				if not reduced:
					var lines := Sigils.geometry(item.id,item.release,t,item.aim)
					draw_set_transform(p)
					draw_multiline(lines,Color(color,color.a*0.26),3)
					draw_multiline(lines,color.lightened(0.25),1)
					draw_set_transform(Vector2.ZERO)
			FX.ARC:
				if not reduced:
					draw_polyline(item.path,Color(color,color.a*0.38),5)
				draw_polyline(item.path,color,2)
				draw_polyline(item.path,Color(Color.WHITE,color.a),1)
			FX.SPARK:
				if not reduced:
					draw_line(p,(p-item.v*(1-t)*0.05).round(),color,1)
					draw_rect(Rect2(p,Vector2.ONE*2),color.lightened(0.47))
	# Floating text stays above flashes and arcs, even on multi-target hits.
	var font := ThemeDB.fallback_font
	for label in labels:
		var p: Vector2 = label.p.round()
		var color := Color(label.color,minf(1,2.1*(1-label.age/label.life)))
		p.x -= roundf(font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.size).x*0.5)
		draw_string_outline(font,p,label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.size,4,Color(Color("160d22"),color.a))
		draw_string(font,p,label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.size,color)

func _rise(p: Vector2,tint: Color,t: float,level_up: bool) -> void:
	var count := 10 if level_up else 5
	for i in count:
		var u := clampf(t*1.45-0.15*(i%3),0,1)
		if u<=0 or u>=1:
			continue
		var a := i*TAU/count
		var height := 58 if level_up else 35
		var q := (p+Vector2(cos(a)*(15+7*u),sin(a)*6-u*height)).round()
		var c := Color(tint,sin(u*PI))
		var size := roundi(1+sin(u*PI)*2)
		draw_line(q,q+Vector2.DOWN*(11 if level_up else 4),Color(c,c.a*0.48))
		draw_line(q-Vector2.UP*size,q+Vector2.UP*size,c)
		draw_line(q-Vector2.RIGHT*(size-1),q+Vector2.RIGHT*(size-1),c)
		draw_rect(Rect2(q,Vector2.ONE),c.lightened(0.8))
	if level_up:
		Embers.draw(self,p-Vector2(0,47+14*t),&"gold",int(t*8),0,tint.a)
