extends Node2D

const ARMS := preload("res://art/arms.png")
const Pose = preload("res://actors/poses.gd")
var fighter: Node
var hero: CharacterBody2D

func _draw() -> void:
	if not fighter or fighter.field.safe or hero.state==Pose.Motion.ROLL or hero.vitals.health<=0:
		return
	var d: Vector2 = fighter.direction
	var center := Vector2(0,-16)
	match fighter.phase:
		fighter.Phase.READY:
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
				var t: float = minf(1,fighter.elapsed/fighter.weapon.active)
				var arc := TAU if fighter.special else 2.4
				var side := 1 if d.x>=0 else -1
				var angle: float = d.angle()+side*(t-0.5)*arc
				var segments := 46 if fighter.special else 20
				var step := arc*0.72/segments
				for i in segments:
					var f := float(i)/segments
					var a: float = angle-side*f*arc*0.72
					var r := (64 if fighter.special else 48)-f*11
					var tint := Color("ffbc61") if fighter.heavy or fighter.combo==3 else Color("86eaff")
					draw_arc(center,r,a-step*0.6,a+step*0.6,3,Color(tint,(1-f)*0.84),2+5*(1-f))
					draw_arc(center,r+3,a-step*0.6,a+step*0.6,3,Color(Color.WHITE,1-f),1)
	if fighter.riposte_left>0:
		draw_arc(center,22,0,TAU,32,Color("ffdb68aa"))
