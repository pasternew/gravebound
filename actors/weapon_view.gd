extends Node2D

const ARMS := preload("res://art/arms.png")
const Pose = preload("res://actors/poses.gd")
const A = preload("res://combat/arsenal.gd")
const GRIPS = preload("res://combat/arsenal_grips.gd")
const SHEET := preload("res://art/arsenal.png")
var fighter: Node
var hero: CharacterBody2D

func _draw() -> void:
	if not fighter or fighter.field.safe or hero.state==Pose.Motion.ROLL or hero.vitals.health<=0:
		return
	var d: Vector2 = fighter.direction
	var kind: int = fighter.weapon.kind
	if hero.spells.cast_pose>0:
		var progress: float = 1-hero.spells.cast_pose/0.32
		draw_arc(Vector2(0,-18),14+progress*13,-PI/2,-PI/2+TAU*progress,24,Color("98fff5"),2)
		return
	if not A.BASE.has(kind):
		draw_equipment(kind,d)
	var center := Vector2(0,-16)
	match fighter.phase:
		fighter.Phase.READY:
			if not A.BASE.has(kind):
				return
			var right := 1 if Pose.heading(hero.facing).x>=0 else -1
			var hand := Vector2(right*8,-13)
			var pivot: Vector2 = [Vector2(9,22),Vector2(19,17),Vector2(13,20)][fighter.weapon.style]
			var rect := Rect2(hand-Vector2(right*pivot.x,pivot.y),Vector2(right*32,32))
			if right<0:
				rect.position.x -= 32
			draw_texture_rect_region(ARMS,rect,Rect2(fighter.weapon.style*32,0,32,32))
		fighter.Phase.GUARD:
			var tint := Color("fff7a4") if fighter.parry_left>0 else Color("76cee7")
			draw_arc(center,24,d.angle()-1.28,d.angle()+1.28,24,Color(tint,0.5),4)
			draw_arc(center,26,d.angle()-1.28,d.angle()+1.28,24,tint)
		fighter.Phase.WINDUP:
			if fighter.charge>0:
				draw_arc(center,23,-PI/2,-PI/2+TAU*fighter.charge,28,Color("ffe370"),2)
		fighter.Phase.ACTIVE:
			if fighter.weapon.style==0:
				var t: float = minf(1,fighter.elapsed/fighter.active_time())
				var arc := TAU if fighter.special else 2.4
				if kind in [5,10,15,17]:
					arc = 0.4
				var side := 1 if d.x>=0 else -1
				var angle: float = d.angle()+side*(t-0.5)*arc
				var segments := 46 if fighter.special else 20
				var step := arc*0.72/segments
				for i in segments:
					var f := float(i)/segments
					var a: float = angle-side*f*arc*0.72
					var r: float = fighter.weapon.reach*(1.2 if fighter.special else 0.9)-f*11
					var tint := Color("ffbc61") if fighter.heavy or fighter.combo==3 else Color("86eaff")
					if not A.BASE.has(kind):
						tint = Color(A.HUES[kind])
					draw_arc(center,r,a-step*0.6,a+step*0.6,3,Color(tint,(1-f)*0.84),2+5*(1-f))
					draw_arc(center,r+3,a-step*0.6,a+step*0.6,3,Color(Color.WHITE,1-f),1)
	if fighter.riposte_left>0:
		draw_arc(center,22,0,TAU,32,Color("ffdb68aa"))

func draw_equipment(kind: int,d: Vector2) -> void:
	var row: int = fighter.pose_index()
	if fighter.phase==fighter.Phase.STAGGER:
		return
	var at := Vector2(8,-13)
	var angle := -0.85
	var phase := row%12
	var side := 1 if d.x>=0 else -1
	if row<0:
		if Pose.heading(hero.facing).x<0:
			at.x *= -1
			angle = PI-angle
	elif row>=36:
		at = GRIPS.HAND[36+row%8][Pose.direction(d)]
		angle = d.angle()-side*(0.0 if kind==17 else 1.15)
	else:
		at = GRIPS.HAND[row][Pose.direction(d)]
		angle = d.angle()
		var swing: float = [-0.38,-0.75,-1.2,-1.6,-0.65,-0.1,0.44,1.08,1.18,0.93,0.72,0.53][phase]
		if kind in [3,5,10,15,17,27]:
			at += d*([0,-2,-4,-5,2,6,9,7,5,2,0,0][phase])
			swing *= 0.12
		elif kind in [1,8,9]:
			swing *= 1.28
		elif kind in [19,20,21,22]:
			at -= d*([0,0,0,0,5,3,1,0,0,0,0,0][phase])
			swing = -0.18 if phase==4 else (0.32 if phase in [9,10] else 0.0)
		elif kind in [24,25,26]:
			swing *= 0.32
		elif kind in [14,12,7] and fighter.special:
			swing = TAU*phase/12.0
		elif kind==28 and phase in range(5,11):
			return
		angle += swing*side*(1.2 if fighter.master_move else 1.0)
		if phase in [4,5] and kind in [19,20,21,22,24]:
			var tip := at+d*(37 if kind==22 else 22)
			draw_circle(tip,6,Color(A.HUES[kind],0.5))
			draw_line(tip,tip+d*9,Color.WHITE,3)
	var source := Rect2(kind%6*64,kind/6*64,64,64)
	for hand in (2 if kind in [4,15,16,27] else 1):
		var other := Vector2(-at.x,at.y-3) if row<0 else Vector2(-side*6,clampf(at.y-3,-22,-12))
		draw_set_transform(at.round() if not hand else other.round(),angle+hand*side*1.1)
		draw_texture_rect_region(SHEET,Rect2(-16,-32,64,64),source)
		draw_set_transform(Vector2.ZERO)
