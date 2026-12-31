extends RefCounted

# Delayed traps have a faint outline before release. Armed traps and melee
# strikes keep their true boundary fixed while the bright edge fills clockwise.
const INK := Color("210e20d0")
const EDGE := Color("fc6152")
const HOT := Color("ffca77")
const BONE := Color("fff0c0")
const START := -PI/2
const AXES := [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]

static func preview(layer: Node2D, p: Vector2, r: float) -> void:
	layer.draw_arc(p,r,0,TAU,32,Color("3111258a"),3)
	layer.draw_arc(p,r,0,TAU,32,Color("ff786dce"))
	for axis in AXES:
		var at: Vector2 = (p+axis*r).round()
		layer.draw_line(at,at-axis*4,HOT,2)

static func timer(layer: Node2D, p: Vector2, r: float, t: float, start := START, span := TAU) -> void:
	var steps := clampi(ceili(r*span/5),12,96)
	layer.draw_arc(p,r,start,start+span,steps,INK,3)
	layer.draw_arc(p,r,start,start+span,steps,EDGE)
	if t>0:
		var end := start+span*t
		layer.draw_arc(p,r-1,start,end,maxi(3,ceili(steps*t)),HOT.lerp(BONE,t),2)
		var head := (p+Vector2.from_angle(end)*(r-1)).round()
		layer.draw_rect(Rect2(head-Vector2.ONE,Vector2(3,3)),BONE)

static func rune(layer: Node2D, p: Vector2, r: float, t: float, simple: bool) -> void:
	layer.draw_circle(p,r,Color(0.86,0.09,0.18,0.09+0.12*t*t))
	timer(layer,p,r,t)
	if simple:
		return
	# Four tapered teeth retreat into the rim as the seal arms.
	for axis in AXES:
		var at: Vector2 = (p+axis*(r-3)).round()
		var side: Vector2 = axis.orthogonal()*3
		var tip: Vector2 = at-axis*roundf(3+minf(8,r*0.24)*(1-t))
		layer.draw_colored_polygon([at-side,tip,at+side],Color("ad3141"))
		layer.draw_line(at,tip,HOT)

static func shock(layer: Node2D, p: Vector2, r: float, t: float, spent: bool, simple: bool) -> void:
	# A crest only damages once. Its outer ten pixels stop at the arena spell limit.
	var front := r*t
	var inner := maxf(0,front-10)
	var outer := minf(r,front+10)
	if spent:
		layer.draw_arc(p,maxf(1,front),0,TAU,80,Color("c07a6752"),2)
		return
	layer.draw_arc(p,r,0,TAU,96,Color("ff775280"))
	layer.draw_arc(p,(inner+outer)*0.5,0,TAU,96,Color("ed373a62"),outer-inner)
	layer.draw_arc(p,outer,0,TAU,96,INK,3)
	layer.draw_arc(p,outer,0,TAU,96,EDGE)
	layer.draw_arc(p,maxf(1,front),0,TAU,96,HOT,2)
	if simple or front<22:
		return
	for i in 16:
		var axis := Vector2.from_angle(i*TAU/16)
		var at := (p+axis*front).round()
		var side := axis.orthogonal()*3
		layer.draw_polyline([at-side,at+axis*minf(5,outer-front),at+side],BONE)

static func arrow(layer: Node2D, at: Vector2, d: Vector2, size: float) -> void:
	var tail := at-d*size
	var side := d.orthogonal()*size*0.7
	var points := PackedVector2Array([(tail-side).round(),at.round(),(tail+side).round()])
	layer.draw_polyline(points,INK,3)
	layer.draw_polyline(points,BONE)

static func ray(layer: Node2D, d: Vector2, t: float, reach: float, simple: bool) -> void:
	# Bolt visuals sit 16 pixels above the ray used for collision.
	var p := Vector2(0,-16)
	var start := p+d*10
	var end := p+d*reach
	if simple:
		layer.draw_line(start,end,Color(EDGE,0.46+0.38*t))
		return
	layer.draw_line(start,end,Color("36101c80"),3)
	layer.draw_line(start,end,Color(EDGE,0.52+0.38*t))
	var lead := p+d*(18+76*t)
	layer.draw_line(start,lead,HOT)
	arrow(layer,lead,d,5)

static func slash(layer: Node2D, d: Vector2, t: float) -> void:
	var a := acos(0.12)
	var start := d.angle()-a
	var fan := PackedVector2Array([Vector2.ZERO])
	for i in 21:
		fan.append(Vector2.from_angle(start+2*a*i/20)*40)
	layer.draw_colored_polygon(fan,Color(EDGE,0.09+t*0.12))
	for side in [-1,1]:
		layer.draw_line(Vector2.ZERO,d.rotated(side*a)*40,Color("ff71649a"))
	timer(layer,Vector2.ZERO,40,t,start,2*a)

static func charge(layer: Node2D, t: float, path: PackedVector2Array, radius: float) -> void:
	if path.size()==1:
		rune(layer,Vector2.ZERO,radius,t,true)
		return
	var lead := (0.25+0.75*t)*(path.size()-1)
	for i in range(1,path.size()):
		var a := path[i-1]
		var b := path[i]
		var d := a.direction_to(b)
		var side := d.orthogonal()*radius
		layer.draw_colored_polygon([a+side,b+side,b-side,a-side],Color(EDGE,0.1+t*0.08))
		for offset in [side,-side]:
			layer.draw_line(a+offset,b+offset,INK,3)
			layer.draw_line(a+offset,b+offset,EDGE)
			layer.draw_line(a+offset,a.lerp(b,t)+offset,HOT,2)
		if i==1:
			layer.draw_arc(a,radius,d.angle()+PI/2,d.angle()+1.5*PI,20,EDGE)
		if i==path.size()-1:
			layer.draw_arc(b,radius,d.angle()-PI/2,d.angle()+PI/2,20,EDGE)
		if lead>i-1 and lead<=i:
			var point := a.lerp(b,lead-i+1)
			arrow(layer,point,d,9)
			arrow(layer,point-d*11,d,9)

static func arrival(layer: Node2D, p: Vector2, r: float, t: float, tint: Color) -> void:
	for i in 4:
		var a := PI/2*i
		layer.draw_arc(p,r,a-0.62,a+0.62,10,Color(tint,0.4+t*0.6))
		var d: Vector2 = AXES[i]
		var q: Vector2 = (p+d*r).round()
		var across := d.orthogonal()*2
		layer.draw_colored_polygon([q+d*4,q+across,q-d*4,q-across],tint)
		layer.draw_rect(Rect2(q-Vector2.ONE,Vector2(2,2)),BONE)
