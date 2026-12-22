extends Node2D

const DB = preload("res://items/catalog.gd")

const WHITE := Color("fff3db")
const GOLD := Color("edb567")
const INK := Color("110e1ff0")
var run: Node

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
		var victory: bool = state==run.Stage.WON
		draw_rect(Rect2(0,0,640,360),Color("070615ad"))
		draw_rect(Rect2(160,88,320,184),INK)
		draw_rect(Rect2(164,92,312,176),Color("98593e"),false)
		for y in [92,268]:
			draw_line(Vector2(214,y),Vector2(426,y),GOLD)
			draw_colored_polygon([Vector2(314,y),Vector2(320,y-6),Vector2(326,y),Vector2(320,y+6)],GOLD)
		label("ЗАБЫТЫЙ ЛЕС" if run.forest else "БЕЗМОЛВНЫЙ ПОГОСТ",116,11,GOLD)
		var title := "Древень повержен" if run.forest else "Король костей повержен"
		label(title if victory else "Забег окончен",145,19,WHITE)
		var time := "%02d:%02d" % [int(run.elapsed/60),int(run.elapsed)%60]
		label("Враги  %d     Элита  %d     Время  %s"%[run.kills,run.elites,time],168,12,WHITE)
		var earned: int = run.field.hero.bag.gold-run.loot.starting_gold
		label("Золото  %+d"%earned,189,12,GOLD)
		if victory and run.loot.trophy:
			var gear = DB.ITEMS[run.loot.trophy]
			DB.icon(self,gear.icon,Vector2(210,210),26)
			label("Трофей  ·  "+gear.title,215,12,DB.COLORS[gear.rarity])
		else:
			label("Снаряжение сохранено",215,12,WHITE)
		label("E    Вернуться в убежище",247,12,GOLD)
		return
	if state==run.Stage.BOSS and is_instance_valid(run.boss):
		var ratio: float = run.boss.vitals.health/run.boss.vitals.max_health
		draw_rect(Rect2(204,5,232,26),Color("0d0a1aaa"))
		label(("Древень" if run.forest else "Король костей")+"   ·   "+["I","II","III"][run.boss.phase],20,13,GOLD)
		draw_rect(Rect2(204,24,232,11),INK)
		draw_rect(Rect2(205,25,230,9),Color("b87950"),false)
		draw_rect(Rect2(207,27,round(226*ratio),5),Color("be273f"))
		draw_rect(Rect2(207,27,round(226*ratio),1),Color("fc7362"))
		for i in [1,2]:
			draw_rect(Rect2(207+75*i,26,2,7),GOLD)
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
						label("Страж корней   ·   %d / %d"%[ceili(enemy.vitals.health),enemy.vitals.max_health],39,11,GOLD)
						break
	elif state==run.Stage.BREAK:
		var next := "Король костей" if run.wave==4 else "Волна %d / 4"%(run.wave+1)
		label(next+"   ·   "+str(ceili(run.delay)),28,14,GOLD)
	elif state==run.Stage.WAVE:
		draw_rect(Rect2(228,10,184,19),Color("0d0a1aaa"))
		label("Волна %d / 4    ·    Осталось %d"%[run.wave,run.planned-run.spawned+run.total_active],24,12,WHITE)
	elif state==run.Stage.FINALE:
		return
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
