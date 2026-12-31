extends Node2D

const ARMS := preload("res://art/arms.png")
const Pose = preload("res://actors/poses.gd")
const A = preload("res://combat/arsenal.gd")
const K = A.Type
const SHEET := preload("res://art/arsenal.png")
const ELEMENTS := preload("res://combat/hurtbox.gd").TINT
const CENTER := Vector2(0,-16)
const INK := Color("141121")
const PEARL := Color("fff9e1")
const FIREARMS := [K.PISTOL,K.SHOTGUN,K.RIFLE]
const THRUSTS := [K.DAGGER,K.RAPIER,K.SPEAR,K.FIST,K.SHIELD]
const SPINS := [K.SWORD,K.KATANA,K.TWIN,K.POLEAXE,K.MACE,K.SCYTHE,K.HALBERD]
const BARREL := {K.CROSSBOW:19,K.PISTOL:19,K.SHOTGUN:28,K.RIFLE:33}
var fighter: Node
var hero: CharacterBody2D

func _draw() -> void:
	if not fighter or fighter.field.safe or hero.state==Pose.Motion.ROLL or hero.vitals.health<=0:
		return
	if hero.spells.cast_pose>0:
		# The school's own sigil already telegraphs release around the caster.
		var time: float = hero.spells.CAST_TIME-hero.spells.cast_pose
		if time<hero.spells.RELEASE:
			_glint(hero.view.grip(),2+floori(time/hero.spells.RELEASE*3),Color("9ddcd8"))
		return
	var d: Vector2 = fighter.direction
	if d.is_zero_approx():
		# Auto aim can select a target directly on top of the hero.
		d = Pose.heading(hero.facing)
	var kind: int = fighter.weapon.kind
	var reduced: bool = fighter.field.effects.reduced
	var tint := Color(ELEMENTS.get(fighter.weapon.element,A.HUES[kind]))
	var pulse := 0.0
	if fighter.phase==fighter.Phase.ACTIVE:
		# Restart on each contact, including multi-shot and alternating blades.
		# Use combat time so the edge stops at the impact frame during hit stop.
		pulse = clampf(fighter.elapsed/fighter.active_time()*fighter.forms.count-fighter.forms.index,0,1)
		if fighter.weapon.style==A.Weapon.Style.BLADE:
			_strike(kind,d,pulse,tint,reduced)
	if not A.BASE.has(kind):
		_equipment(kind,d,pulse,tint,reduced)
	elif fighter.phase==fighter.Phase.READY:
		var right := 1 if Pose.heading(hero.facing).x>=0 else -1
		var hand: Vector2 = hero.view.grip()
		var pivot: Vector2 = [Vector2(9,22),Vector2(19,17),Vector2(13,20)][fighter.weapon.style]
		var rect := Rect2(hand-Vector2(right*pivot.x,pivot.y),Vector2(right*32,32))
		if right<0:
			rect.position.x -= 32
		draw_texture_rect_region(ARMS,rect,Rect2(fighter.weapon.style*32,0,32,32))
	if fighter.phase==fighter.Phase.GUARD:
		_guard(d,reduced)
	if fighter.phase==fighter.Phase.WINDUP:
		if fighter.charge>0:
			_charge(fighter.charge,reduced)
		elif not reduced and (fighter.strong or fighter.special or fighter.weapon.rarity>=4):
			var windup: float = fighter.weapon.windup*(1.55 if fighter.strong or fighter.special else 1.0)
			var shine := Color("fc7564") if fighter.weapon.rarity>=5 else Color("ffc173")
			_glint(hero.view.grip(),1+floori(4*fighter.elapsed/windup),shine)
	if fighter.riposte_left>0:
		_glint(CENTER+d*31,3+floori(fighter.riposte_left*3),Color("ffae43"))

# Construct one continuous silhouette. The outer blade and inner wake share a taper.
func _ribbon(radius: float, head: float, sweep: float, width: float, tint: Color, detail: bool) -> void:
	var edge := PackedVector2Array()
	var body := PackedVector2Array()
	var rim := PackedVector2Array()
	var steps := clampi(ceili(absf(sweep)*radius/5),6,36)
	for i in steps+1:
		var u := float(i)/steps
		var v := Vector2.from_angle(head-sweep*u)
		var profile := sin(PI*pow(u,0.68))
		var r := radius*(1.0-0.19*u*u)-width*0.42*pow(1-u,5)
		var p := CENTER+v*r
		edge.append(p)
		if i>0 and i<steps:
			body.append(p-v*profile*width)
			rim.append(p-v*profile*minf(width*0.39,2.2))
	body.reverse()
	rim.reverse()
	draw_colored_polygon(edge+body,tint)
	draw_colored_polygon(edge+rim,Color(PEARL,tint.a))
	if detail:
		# Loose, broken lines inside the trailing edge catch the light.
		for i in range(2,steps-1):
			if i*3<steps or i*5>steps*4 or i==steps/2:
				continue
			var p := body[steps-1-i]
			var q := body[steps-2-i]
			draw_line(p+p.direction_to(CENTER)*3,q+q.direction_to(CENTER)*3,Color(tint,tint.a*0.65))

func _strike(kind: int,d: Vector2,t: float,tint: Color,reduced: bool) -> void:
	var heavy: bool = fighter.packet and fighter.packet.heavy
	var radius: float = fighter.weapon.reach*(1.35 if fighter.special else (1.18 if heavy else 1.0))
	var side := 1 if d.x>=0 else -1
	if fighter.forms.index%2:
		side *= -1
	if heavy and fighter.weapon.element==&"physical":
		tint = tint.lerp(Color("ffab50"),0.72)
	tint.a = (0.58 if reduced else 0.95)*(1-smoothstep(0.55,1.04,t))
	var width := (9.0 if heavy else 6.5)*(0.62 if reduced else 1.0)
	var ease := 1.0-(1-t)*(1-t)
	if kind in THRUSTS:
		var from := CENTER+d*(14+radius*t*0.45)
		var tip := CENTER+d*radius
		if kind in [K.FIST,K.SHIELD]:
			_ribbon(radius,d.angle()+0.78,1.56,width,tint,false)
		else:
			_splinter(from,tip,width*0.57,tint)
		if not reduced:
			for signum in [-1,1]:
				var drift: Vector2 = d.orthogonal()*signum*(4+t*6)
				_splinter(from+drift,tip+drift-d*radius*0.18,1.4,Color(tint,tint.a*0.72))
		return
	if kind in [K.HAMMER,K.GREAT]:
		# A plunging blow follows the head down to the contact point.
		var end := CENTER+d*radius*0.79
		_splinter(end+Vector2.UP*(34-t*17)-d*8,end+Vector2.DOWN*4,width,tint)
		if not reduced:
			for i in [-1,1]:
				var chip := Vector2(i*14,-9)*ease
				_splinter(end+chip,end+chip+Vector2(i*6,-5),2.0,tint)
		return
	var span := 1.19
	match kind:
		K.CLAW: span = 1.45
		K.WHIP: span = 0.52
		K.AXE: span = 1.55 if fighter.special else 0.95
		K.POLEAXE: span = 2.25
		K.MACE: span = 1.03
		K.HALBERD,K.SCYTHE: span = 1.95
		K.TWIN,K.KATANA: span = 1.28
	var spin: bool = kind==K.CHAIN or (fighter.special and kind in SPINS)
	var head := d.angle()+side*(TAU*t if spin else span*(0.18+0.82*ease))
	var sweep := side*(2.45 if spin else span*(1.18+0.48*sin(t*PI)))*(1-0.45*t*t)
	if kind==K.CLAW:
		for i in [-1,0,1]:
			_ribbon(radius+i*5,head-i*side*0.09,sweep,width*0.38,tint,false)
		return
	if kind in [K.WHIP,K.KATANA]:
		width *= 0.56
	if kind==K.WHIP:
		_splinter(CENTER+d*32,CENTER+d*radius,2.5,tint)
	_ribbon(radius,head,sweep,width,tint,not reduced)
	if not reduced and (heavy or spin or fighter.weapon.rarity>=4):
		var accent := Color("ff6559") if fighter.weapon.rarity>=5 else tint
		_ribbon(radius-width-6,head-sweep*0.19,sweep*0.63,2.4,Color(accent,tint.a*0.68),false)

func _splinter(a: Vector2,b: Vector2,width: float,tint: Color) -> void:
	if a.distance_squared_to(b)<1:
		return
	var spine := a.lerp(b,0.69)
	var n := a.direction_to(b).orthogonal()*width
	draw_colored_polygon([a,spine+n,b,spine-n],tint)
	draw_line(a.lerp(b,0.4),b,Color(PEARL,tint.a))

func _glint(p: Vector2,size: int,tint: Color) -> void:
	p = p.round()
	draw_rect(Rect2(p-Vector2(1,1),Vector2(3,3)),tint)
	draw_line(p-Vector2.UP*size,p+Vector2.UP*size,PEARL)
	draw_line(p-Vector2.RIGHT*size,p+Vector2.RIGHT*size,PEARL)

func _guard(d: Vector2,reduced: bool) -> void:
	var parry: bool = fighter.parry_left>0
	var tint := Color("ffd176") if parry else Color("87c9db")
	var arc := acos(0.25) # Matches Fighter.defend's facing check.
	var crest := (CENTER+d*26).round()
	for signum in [-1,1]:
		var tip := (CENTER+d.rotated(signum*arc)*25).round()
		var elbow := (CENTER+d.rotated(signum*arc*0.53)*25).round()
		var inset := (elbow-d.rotated(signum*arc*0.53)*(4 if parry else 3)).round()
		draw_colored_polygon([crest,elbow,tip,inset,crest-d*2],Color(tint,0.52))
		draw_polyline([crest,elbow,tip],tint)
		draw_rect(Rect2(tip-Vector2.ONE,Vector2(2,2)),PEARL)
	if parry and not reduced:
		_glint(crest,2+roundi(22*fighter.parry_left),tint)
	else:
		draw_rect(Rect2(crest-Vector2.ONE,Vector2(3,3)),INK)
		draw_rect(Rect2(crest,Vector2.ONE),PEARL)

func _charge(t: float,reduced: bool) -> void:
	var tint := Color("ffb354") if t>=0.6 else Color("89cdde")
	# The notch is the threshold for a heavy attack.
	draw_rect(Rect2(-12,4,24,4),INK)
	draw_rect(Rect2(-11,5,22,2),Color("b18258"))
	draw_rect(Rect2(-10,5,20,2),Color("655067"))
	draw_rect(Rect2(-10,5,roundi(20*t),2),tint.darkened(0.34))
	draw_rect(Rect2(-10,5,roundi(20*t),1),tint)
	draw_rect(Rect2(2,4,1,4),PEARL)
	if t>=0.6 and not reduced:
		_glint(hero.view.grip(),2+roundi(t*3),tint)

func _equipment(kind: int,d: Vector2,pulse: float,tint: Color,reduced: bool) -> void:
	if fighter.phase==fighter.Phase.STAGGER:
		return
	var row: int = fighter.pose_index()
	var at: Vector2 = hero.view.grip()
	var angle := -0.85
	var phase := row%12
	var side := 1 if d.x>=0 else -1
	if row<0:
		if Pose.heading(hero.facing).x<0:
			angle = PI-angle
	elif row>=36:
		angle = d.angle()-side*(0.0 if kind==K.SHIELD else 1.15)
	else:
		var active: bool = fighter.phase==fighter.Phase.ACTIVE
		var swing: float = [-0.38,-0.75,-1.2,-1.6,-0.32,0.16,0.78,1.08,1.18,0.93,0.72,0.53][phase]
		if active and (kind==K.CHAIN or (fighter.special and kind in SPINS)):
			swing = TAU*pulse*(-1 if fighter.forms.index%2 else 1)
		elif kind in THRUSTS or kind==K.KNIFE:
			swing *= 0.12
		elif kind in [K.HAMMER,K.GREAT,K.MACE]:
			swing = [-0.38,-0.94,-1.56,-2.0,-0.22,0.13,0.26,0.36,0.38,0.17,-0.12,-0.4][phase]
		elif kind in FIREARMS or kind==K.CROSSBOW:
			swing = 0.32 if phase in [9,10] else 0.0
			if active:
				var kick := 0.39 if kind==K.SHOTGUN else (0.08 if kind==K.CROSSBOW else 0.22)
				swing = -kick*sin(PI*sqrt(pulse))
				var tip: Vector2 = at+d.rotated(swing*side)*BARREL[kind]
				if kind==K.CROSSBOW or reduced:
					if pulse<0.35:
						_glint(tip,2,tint)
				else:
					_flash(tip,d.rotated(swing*side),kind,pulse,tint)
		elif kind in [K.WAND,K.BOOK,K.ORB]:
			swing *= 0.32
			if kind==K.WAND and active and pulse<0.48:
				_glint(at+d.rotated(swing*side)*18,3,tint)
		elif kind==K.BOOMERANG and phase in range(4,11):
			return
		elif active and kind in [K.TWIN,K.CLAW]:
			swing = (-0.60+1.82*pulse)*(-1 if fighter.forms.index%2 else 1)
		if fighter.master_move and (active or fighter.phase==fighter.Phase.RECOVER):
			swing *= 1.2
		angle = d.angle()+swing*side
	var source := Rect2(kind%6*64,kind/6*64,64,64)
	for hand in (2 if kind in [K.TWIN,K.FIST,K.CLAW,K.KNIFE] else 1):
		var point: Vector2 = hero.view.grip(true) if hand else at
		draw_set_transform(point.round(),angle+hand*side*1.1)
		draw_texture_rect_region(SHEET,Rect2(-16,-32,64,64),source)
		draw_set_transform(Vector2.ZERO)

func _flash(tip: Vector2,d: Vector2,kind: int,t: float,tint: Color) -> void:
	if t>0.68:
		return
	var length := (21.0 if kind==K.RIFLE else 13.0)*(1-0.94*t)
	var width := (6.0 if kind==K.SHOTGUN else 3.0)*(1-t)
	var n := d.orthogonal()
	_splinter(tip+d*length,tip,width,Color("ff852b"))
	for signum in [-1,1]:
		var spark: Vector2 = tip+d*length*0.31+n*signum*width
		_splinter(spark,spark+d*length*0.4+n*signum*(2+t*7),1.2,tint)
	_splinter(tip+d*length*0.72,tip,width*0.65,PEARL)
