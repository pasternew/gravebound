extends Node2D

var summary := preload("res://ui/run_summary.gd").new()

const WHITE := Color("fff3db")
const GOLD := Color("edb567")
const INK := Color("110e1ff0")
var run: Node

func _ready() -> void:
	hide()
	summary.run = run
	add_child(summary)
	summary.hide()
	visibility_changed.connect(_refresh)

func _refresh() -> void:
	if visible:
		summary.start()
	else:
		summary.hide()

func _process(_dt: float) -> void:
	if visible and run.stage in [run.Stage.WON,run.Stage.LOST] and not summary.visible:
		summary.reveal()

func label(text: String, y: int, size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var width := roundi(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x)
	var p := Vector2(320-width/2,y)
	draw_string_outline(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,3,INK)
	draw_string(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _draw() -> void:
	if not run or run.stage==run.Stage.OFF:
		return
	var state: int = run.stage
	if state in [run.Stage.WON,run.Stage.LOST]:
		return
	if state==run.Stage.BOSS and is_instance_valid(run.boss):
		var ratio: float = run.boss.vitals.health/run.boss.vitals.max_health
		draw_rect(Rect2(204,5,232,26),Color("0d0a1aaa"))
		var boss_title: String = run.boss.epithet
		if boss_title.is_empty():
			boss_title = "Древень" if run.forest else "Король костей"
		label(boss_title+"   ·   "+["I","II","III"][run.boss.phase],20,13,GOLD)
		draw_rect(Rect2(204,24,232,11),INK)
		draw_rect(Rect2(205,25,230,9),Color("b87950"),false)
		draw_rect(Rect2(207,27,round(226*ratio),5),Color("be273f"))
		draw_rect(Rect2(207,27,round(226*ratio),1),Color("fc7362"))
		for i in [1,2]:
			draw_rect(Rect2(207+75*i,26,2,7),GOLD)
	elif run.delve.mode in [1,2] and state in [run.Stage.WAVE,run.Stage.BREAK]:
		var route = run.delve
		label("%s   ·   %d"%[route.NAMES[route.mode],maxi(1,route.depth)],22,13,GOLD)
		if route.hint:
			label(route.hint,38,10,WHITE)
	elif run.zone>=0 and state in [run.Stage.WAVE,run.Stage.BREAK]:
		var count: int = run.Regions.DECKS[run.zone].size()
		var subtitle := "%d / %d"%[run.wave,count]
		if state==run.Stage.BREAK:
			subtitle = "Босс" if run.wave==count else "Волна %d"%[run.wave+1]
			subtitle += "   ·   %d"%ceili(run.delay)
		label(run.Regions.NAMES[run.zone]+"   ·   "+subtitle,23,12,run.Regions.COLOR[run.zone])
	elif run.forest and state in [run.Stage.WAVE,run.Stage.BREAK]:
		var trail = run.trail
		if trail.rest:
			label(trail.hint if trail.hint else "Привал   ·   "+trail.nameplate,24,12,GOLD)
		elif state==run.Stage.BREAK:
			label(trail.nameplate+"   ·   "+str(ceili(run.delay)),24,13,GOLD)
		else:
			label(trail.nameplate+"   ·   "+str(run.planned-run.spawned+run.total_active),23,12,WHITE)
			if run.wave==1 and trail.event==2 and not trail.thicket:
				label(trail.EVENTS[2],39,11,GOLD)
			if run.wave==3 and run.spawned==run.planned:
				for enemy in run.field.units:
					if enemy.elite and enemy.vitals.health>0:
						var guardian: String = enemy.epithet.get_slice(" · ",0) if enemy.epithet else "Страж корней"
						label("%s   ·   %d / %d"%[guardian,ceili(enemy.vitals.health),enemy.vitals.max_health],39,11,GOLD)
						break
	elif state==run.Stage.BREAK:
		var next := "Босс" if run.wave==4 else "Волна %d / 4"%(run.wave+1)
		label(next+"   ·   "+str(ceili(run.delay)),28,14,GOLD)
	elif state==run.Stage.WAVE:
		draw_rect(Rect2(228,10,184,19),Color("0d0a1aaa"))
		label("Волна %d / 4    ·    Осталось %d"%[run.wave,run.planned-run.spawned+run.total_active],24,12,WHITE)
	elif state==run.Stage.FINALE:
		return
	if run.zone>=0 and run.frontier.hint and state in [run.Stage.WAVE,run.Stage.BOSS]:
		label(run.frontier.hint,50 if state==run.Stage.BOSS or run.delve.hint else 39,11,WHITE)
	if run.delve.mode==3:
		label("Испытание   ·   %d с"%maxi(0,ceili(run.delve.TIME_LIMIT-run.elapsed)),65,11,GOLD)
	elif state==run.Stage.WAVE and run.omens.hint:
		label(run.omens.hint,57,10,GOLD)
	var camera: Camera2D = run.field.camera
	var occupied := {}
	for enemy in run.field.units:
		var pos: Vector2 = (enemy.position-camera.get_screen_center_position())*camera.zoom
		if absf(pos.x)<310 and absf(pos.y)<172:
			continue
		var d := pos.normalized()
		var p := Vector2(320,180)+d*minf(305/maxf(absf(d.x),0.01),164/maxf(absf(d.y),0.01))
		var key := Vector2i(p/13)
		if occupied.has(key):
			continue
		occupied[key] = true
		draw_colored_polygon([p+d*6,p-d*4+d.orthogonal()*4,p-d*4-d.orthogonal()*4],GOLD if enemy.elite else Color("ff765c"))
