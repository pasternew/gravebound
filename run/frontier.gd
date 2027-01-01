extends Node2D

const Regions = preload("res://world/regions.gd")
const INK := Color("180f22")
const SAFE := Color("79ffce")
const WARN := Color("ff6736")
var run: Node
var zone := -1
var clock := 0.0
var age := 0.0
var marker := Vector2.ZERO
var hint := ""
var silenced := false
var tolls := 0
var souls: Array[Dictionary] = []
var fences: Array[StaticBody2D] = []
var phase := -1
var chill := 0.0
var interval := 0.0
var direction := 0
var vents: Array[float] = []
var cracks := {}
var radius := 0.0

func begin() -> void:
	reset()
	zone = run.zone
	show()

func reset() -> void:
	rest()
	zone = -1
	hide()

func rest() -> void:
	souls.clear()
	for wall in fences:
		wall.queue_free()
	fences.clear()
	vents.clear()
	cracks.clear()
	hint = ""
	phase = -1
	age = 0
	clock = 0
	chill = 0
	interval = 0
	queue_redraw()

func wave_start() -> void:
	rest()
	silenced = false
	tolls = 0
	marker = Vector2(-130 if run.wave%2 else 130,42 if run.wave<=2 else -58)
	if zone==3:
		_plan_vents()
	elif zone==4:
		marker = Vector2.ZERO
		radius = 172

func fallen(actor: Node) -> void:
	if zone==1 and actor.kind!=run.K.KING:
		souls.append({"pos":actor.position-position,"life":4.5})

func tick(dt: float) -> void:
	clock += dt
	age += dt
	var p: Vector2 = run.field.hero.position-position
	match zone:
		0: _bell(p)
		1: _crypt(p,dt)
		2: _frost(p,dt)
		3: _foundry(p)
		4: _void(p,dt)
	queue_redraw()

func _crypt(p: Vector2,dt: float) -> void:
	for i in range(souls.size()-1,-1,-1):
		var soul := souls[i]
		soul.life -= dt
		if p.distance_to(soul.pos)<27:
			run.field.hero.vitals.heal(4)
			run.field.effects.wave(position+soul.pos,23,SAFE)
			souls.remove_at(i)
		elif soul.life<=0:
			# Summons never leave another soul or grant loot.
			if run.field.units.size()<11:
				run.spawn(1,position+soul.pos,false,true)
			souls.remove_at(i)
	hint = "Соберите души   ·   %d"%souls.size() if souls else ""

func _ice_wall(point: Vector2) -> void:
	if run.field.hero.position.distance_to(position+point)<38:
		return
	var wall := StaticBody2D.new()
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 16
	collision.shape = shape
	wall.add_child(collision)
	wall.position = point
	add_child(wall)
	fences.append(wall)

func _frost(p: Vector2,dt: float) -> void:
	if run.stage==run.Stage.BOSS and phase!=run.boss.phase:
		phase = run.boss.phase
		for side in [-1,1]:
			_ice_wall(Vector2(side*(60+phase*66),[76,-45,10][phase]))
	if clock>=10:
		clock = 0
		marker = -marker
	var warm := p.distance_to(marker)<64
	chill = maxf(0,chill+dt*(-5 if warm else 1))
	hint = "У огня" if warm else "Холод   %d%%   ·   К жаровне"%int(chill*100/8)
	if chill>=8:
		chill = 3
		run.field.hero.hurtbox.conditions.apply("freeze",0.48)
		run.field.hero.vitals.hurt(10)

func _plan_vents() -> void:
	direction = (run.wave+int(age/4))%2
	var p: Vector2 = run.field.hero.position-position
	var center := p.x if direction==0 else p.y
	vents.clear()
	cracks.clear()
	var limit := 335.0 if direction==0 else 151.0
	for offset in [0,-126,126]:
		if offset==0 or absf(center+offset)<=limit:
			vents.append(clampf(center+offset,-limit,limit))

func _foundry(p: Vector2) -> void:
	if clock>=4:
		clock = 0
		_plan_vents()
	var delay := 3.2-clock
	hint = "Выброс через %.1f с"%delay if delay>0 else "Лава"
	if delay<=0 and not vents.is_empty():
		var hit := false
		for v in vents:
			if absf((p.x if direction==0 else p.y)-v)<27:
				hit = true
		if interval==0:
			run.field.sound.play(&"break",0.6)
			interval = 1
		if hit and interval==1 and run.field.hero.vitals.invulnerable<=0:
			interval = 2
			run.field.hero.hurtbox.conditions.apply("burn",1.3,3)
			run.field.hero.vitals.hurt(15)
	else:
		interval = 0

func _void(p: Vector2,dt: float) -> void:
	var depth: int = run.boss.phase if run.stage==run.Stage.BOSS else 0
	marker = Vector2(sin(clock*0.43)*125,sin(clock*0.72)*58)
	radius = 172-minf(42,age*2)-depth*14
	var outside := p.distance_to(marker)>radius
	interval = maxf(0,interval-dt)
	hint = "Вернитесь в круг!" if outside else "Разлом   ·   %d м"%int(radius/10)
	if outside and interval<=0:
		interval = 0.9
		run.field.hero.vitals.hurt(9+depth*3)

func _bell(p: Vector2) -> void:
	if silenced:
		return
	var near := p.distance_to(marker)<36
	hint = run.world.get_parent().preferences.key_label("interact")+"   Заглушить колокол" if near else "До звона   %d с"%ceili(9-clock)
	if near and Input.is_action_just_pressed("interact"):
		silenced = true
		run.field.sound.play(&"gate")
		run.field.hero.hurtbox.conditions.apply("shield",15,18)
		run.field.effects.wave(position+marker,45,SAFE)
		hint = "Тишина   ·   Щит +18"
	elif clock>=9:
		clock = 0
		tolls += 1
		run.field.sound.play(&"warning",0.7)
		run.field.effects.wave(position+marker,95,WARN)
		for side in [-1,1]:
			if run.field.units.size()<12:
				run.spawn(1 if side<0 else 0,position+marker+Vector2(side*30,0),false,true)
		if tolls>=2:
			silenced = true
			hint = "Последний звон"

func _draw() -> void:
	if zone<0 or run.stage not in [run.Stage.WAVE,run.Stage.BOSS]:
		return
	var tint: Color = Regions.COLOR[zone]
	if zone==1:
		for soul in souls:
			var q: Vector2 = soul.pos
			draw_arc(q,17,-PI/2,-PI/2+TAU*soul.life/4.5,26,SAFE if soul.life>1 else WARN,2)
			q.y -= 7+sin(age*4)*3
			draw_circle(q,10,Color(tint,0.18))
			draw_rect(Rect2(q-Vector2(3,5),Vector2(6,9)),SAFE)
			draw_rect(Rect2(q-Vector2(1,7),Vector2(2,8)),Color.WHITE)
	elif zone==2:
		for wall in fences:
			var q := wall.position
			draw_circle(q,17,INK)
			for j in 3:
				var x := q+Vector2(10*j-10,3)
				var tip := x+Vector2(j*7-7,-32 if j==1 else -22)
				draw_colored_polygon([x-Vector2(8,0),tip,x+Vector2(8,0)],Color("408fce"))
				draw_colored_polygon([x-Vector2(8,0),tip,x],Color("c4ffff"))
		draw_circle(marker,64,Color("ff993922"))
		draw_arc(marker,64,0,TAU,48,Color("ffb966"),2)
		for i in 4:
			draw_circle(marker+Vector2(0,-7),32-i*6,Color("ff831827"))
		for i in 7:
			var h := 6+absf(sin(i+age*7))*14
			draw_rect(Rect2(marker+Vector2(i*3-10,-h),Vector2(3,h)),Color("ff722e") if i%2 else Color("fff489"))
		draw_rect(Rect2(marker-Vector2(14,0),Vector2(28,6)),INK)
	elif zone==3:
		for v in vents:
			_draw_vent(v)
	elif zone==4:
		for i in 6:
			draw_arc(marker,radius+i*4,0,TAU,68,Color(tint,0.5/(i+1)),4)
		for i in 16:
			var d := Vector2.from_angle(i*PI/8+clock*0.12)
			draw_line(marker+d*radius,marker+d*(radius-8),tint,2)
	if zone==0:
		if silenced:
			return
		draw_arc(marker,34,-PI/2,-PI/2+TAU*(1-clock/9),44,WARN if clock>6 else tint,2)
		draw_rect(Rect2(marker-Vector2(12,31),Vector2(24,4)),INK)
		for s in [-1,1]:
			draw_rect(Rect2(marker+Vector2(10*s-2,-30),Vector2(4,31)),Color("83402b"))
		draw_circle(marker+Vector2(0,-8),3,tint)
		for i in 8:
			var w: int = [2,4,6,6,6,7,9,10][i]
			var q := marker+Vector2(-w,2*i-25)
			draw_rect(Rect2(q,Vector2(w*2,2)),tint.darkened(0.06*i))
			draw_rect(Rect2(q+Vector2(2,0),Vector2(2,2)),Color("fff1ba"))

func _draw_vent(center: float) -> void:
	# Use the actual arena extent and the same perpendicular axis as _foundry.
	var origin: Vector2 = run.bounds.position-position
	var p := Vector2(center,origin.y) if direction==0 else Vector2(origin.x,center)
	var axis := Vector2.DOWN if direction==0 else Vector2.RIGHT
	var across := axis.orthogonal()
	var length: float = run.bounds.size.y if direction==0 else run.bounds.size.x
	var active := clock>=3.2
	var t := minf(1,clock/3.2)
	var heat := Color("ff6c3a").lerp(Color("ffe893"),t*t)
	var fill := Color("e12a19").lerp(Color("ff5a1a"),t)
	draw_line(p,p+axis*length,Color(fill,0.48 if active else 0.08+0.1*t),54)
	for s in [-1,1]:
		var edge: Vector2 = p+across*27*s
		draw_line(edge,edge+axis*length,INK,3)
		draw_line(edge,edge+axis*length,heat if active else WARN)
		var lip: Vector2 = edge-across*roundf(22*(1-t)+2)*s
		draw_line(lip,lip+axis*length,Color(heat,0.58),2)
	if run.field.effects.reduced:
		return
	# A stable fracture opens in the floor. Only the hot core and sparks move.
	var key := Vector2(center,direction)
	if not cracks.has(key):
		cracks[key] = _fracture(p,axis,length,512+roundi(center)+direction*13)
	var shape: Dictionary = cracks[key]
	var seam: PackedVector2Array = shape.seam
	for fork in shape.forks:
		draw_polyline(fork,Color("b53521") if active else INK,4 if active else 2)
		draw_polyline(fork,heat if active else Color("dd514589"),2 if active else 1)
	draw_polyline(seam,Color("ff681861") if active else Color("2b0b2380"),12 if active else 4)
	draw_polyline(seam,Color("ff983f") if active else Color(WARN,0.5+t*0.5),5 if active else 1)
	if active:
		draw_polyline(seam,heat,2)
		for i in range(1,seam.size(),2):
			var rise := (int(clock*28)+i*7)%19
			draw_rect(Rect2(seam[i]+Vector2(i%23-11,-rise),Vector2(2,3)),heat)

func _fracture(p: Vector2,axis: Vector2,length: float,offset: int) -> Dictionary:
	var across := axis.orthogonal()
	var seam := PackedVector2Array()
	var forks := []
	var offsets := [-2,6,-4,1,9,-3,-8,3,0,-7,2,4,-1]
	var distances := [8,17,13,9,19,13,16,5,12,9,10]
	var step := 0.0
	var i := offset
	while true:
		var point := p+axis*step+across*float(offsets[i%offsets.size()])
		seam.append(point)
		if i%4==0 and step>20 and step<length-20:
			var side := 1 if i%8==0 else -1
			var root := point+across*6*side+axis*7
			var tip := p+axis*(step+4)+across*19*side
			forks.append(PackedVector2Array([point,root,tip,tip+axis*9+across*3*side]))
		if step>=length:
			break
		step = minf(length,step+float(distances[i%distances.size()]))
		i += 1
	return {"seam":seam,"forks":forks}
