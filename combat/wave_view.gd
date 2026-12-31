extends Node2D

const Embers = preload("res://combat/embers.gd")
const DETAILED_WAVES := 5
var waves: Array[Dictionary] = []
var reduced := false

func _draw() -> void:
	var detailed := 0
	for item in waves:
		var t: float = item.age/item.life
		var color := Color(item.color,minf(1,2.1*(1-t)))
		var detail: bool = item.radius>38 and not reduced and detailed<DETAILED_WAVES
		if detail:
			detailed += 1
		_wave(item,item.p.round(),color,t,detail)

func _wave(item: Dictionary,p: Vector2,color: Color,t: float,detail: bool) -> void:
	var a: float = item.aim-item.half
	var span: float = item.half*2
	var cone: bool = item.half<PI
	var radius: float = item.radius
	var u := 1.0-pow(1.0-t,4)
	# Damage is resolved immediately. Keep the true reach visible from the first cel.
	var edge := Color(color,color.a*0.68)
	draw_arc(p,radius,a,a+span,64,edge)
	if cone:
		for angle in [a,a+span]:
			var axis := Vector2.from_angle(angle)
			draw_line(p+axis*9,p+axis*radius,edge)
	if reduced:
		return
	var r := maxf(2,radius*(0.24+0.76*u))
	var count := 4 if cone else clampi(roundi(radius/17),3,7)
	if not detail:
		draw_arc(p,r,a,a+span,42,color,1)
		return
	if radius>=60 and item.element in [&"ice",&"earth",&"fire",&"poison",&"void",&"wind",&"dark"]:
		_element_front(item,p,color,t,r,a,span)
		return
	for j in count:
		var part := span/count
		var start := a+part*j
		var end := start+part
		var mid := (start+end)/2
		draw_arc(p,r,start+0.025,end-0.025,12,Color(color,color.a*0.32),4)
		draw_arc(p,r,start+0.04,end-0.07,12,color.lightened(0.34),1)
		draw_arc(p,r-4,mid-0.14,mid+0.05,6,edge,1)
		if radius>=60 and item.element in Embers.ROWS:
			var angle := mid+(1-u)*0.12
			var q := p+Vector2.from_angle(angle)*(r-9)
			var frame := clampi(int(t*10)-j%3,0,7)
			Embers.draw(self,q,item.element,8+frame,angle,color.a*0.74)

# The boundary stays in world space. Debris and tongues of flame are drawn
# independently of it, so pulses can be recognised by motion as well as hue.
func _element_front(item: Dictionary,p: Vector2,c: Color,t: float,r: float,a: float,span: float) -> void:
	var count := clampi(roundi(span*item.radius/34),5,16)
	var pale := c.lightened(0.58)
	var shadow := c.darkened(0.67)
	for i in count:
		var angle := a+span*(i+0.5)/count
		var axis := Vector2.from_angle(angle)
		var side := axis.orthogonal()
		var at := (p+axis*(r-5)).round()
		var delay := (i*7%5)*0.045
		var u := clampf((t-delay)*1.35,0,1)
		match item.element:
			&"ice",&"earth":
				if u<=0 or u>=1:
					continue
				var h := (14+i*7%15)*sin(PI*sqrt(u))
				if h<2:
					continue
				var tip := (at+axis*h*0.18+Vector2.UP*h).round()
				var foot := at+Vector2.DOWN*3
				var left := at+Vector2.LEFT*5
				var right := at+Vector2.RIGHT*5
				draw_colored_polygon([left,tip,right,foot],shadow)
				draw_colored_polygon([left,tip,foot],c)
				draw_line(left,tip,pale)
				draw_line(foot,tip,Color(pale,c.a*0.63))
				if item.element==&"earth":
					draw_polyline([p+axis*r*0.34,at-axis*21+side*6,at-axis*16-side*3,at],shadow,3)
			&"fire":
				var q := at-axis*(5+delay*86)
				var trail := axis*(10+16*(1-u))
				draw_line(q-trail,q,Color(c,c.a*0.38),3)
				Embers.draw(self,q,&"fire",int(u*7),angle,c.a)
				if i%2==0:
					Embers.draw(self,q-trail-side*6,&"fire",8+int(u*7),angle,c.a*0.7)
			&"poison":
				var q := p+axis*r*(0.48+delay*2.5)
				var width := 2+sin(PI*u)*(3+i%4)
				draw_arc(q,width,0,TAU,14,Color(c,c.a*0.65))
				draw_arc(q,width,PI,PI*1.4,5,pale,2)
				draw_circle((q+Vector2(4,-u*22)).round(),2,c)
			_:
				var inward: bool = item.element!=&"wind"
				var q: Vector2 = p+axis*(item.radius*(1-0.75*u) if inward else r)
				var tail := q+side*(15+12*u)
				draw_polyline([tail+axis*6,q.lerp(tail,0.5),q],Color(c,c.a*0.68),2)
				draw_line(q,q+side*7,pale)
				if i%4==0:
					Embers.draw(self,q,item.element,int(t*8),angle,c.a)
