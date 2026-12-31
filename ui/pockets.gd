extends "res://ui/hud_art.gd"

const DB = preload("res://items/catalog.gd")
const Sigil = preload("res://ui/sigils.gd")
var world: Node
var journal: Node
var bag
var timer := 0.0
var text := ""
var rank := 0
var progress := -1
var previewing := false
var refresh := 0.0
var hover := -1
var minimap := preload("res://ui/minimap.gd").new()
var temporary_xp := 0.0
var temporary_level := 1
var notice_icon := -1
var item_icons := {}
var preferences
var spell_hover := -1
const SHORTCUTS := ["Герой и оружие","Дерево навыков","Рюкзак и кузница","Карта поселения","Журнал заданий"]

func _key(action: String) -> String:
	var key: String = preferences.key_label(action)
	return "Spc" if key=="Пробел" else key

func shortcut_at(point: Vector2) -> int:
	if not world.arena.safe or not world.player.enabled or world.travelling:
		return -1
	if preferences.minimap and minimap.HOME.has_point(point):
		return 3
	for i in 2:
		if Rect2(468-i*42,8,39,39).has_point(point):
			return 3+i
	for i in 3:
		if Rect2(510+i*42,8,39,39).has_point(point):
			return i
	return -1

func setup(court: Node, logbook: Node) -> void:
	world = court
	preferences = court.get_parent().preferences
	minimap.setup(court)
	add_child(minimap)
	for item in DB.ITEMS.values():
		item_icons[item.title] = item.icon
	journal = logbook
	bag = world.player.bag
	bag.changed.connect(queue_redraw)
	bag.notice.connect(notify)
	world.player.progress_changed.connect(queue_redraw)

func notify(txt: String, tier: int) -> void:
	if timer>0 and tier<rank:
		return
	text = txt
	notice_icon = item_icons.get(txt.get_slice("  ",1),-1)
	timer = 2
	rank = tier
	queue_redraw()

func _process(dt: float) -> void:
	if get_tree().paused:
		return
	var current := shortcut_at(get_local_mouse_position())
	if current!=hover:
		hover = current
		queue_redraw()
	refresh -= dt
	if refresh<=0:
		refresh = 0.08
		spell_hover = -1
		var point := get_local_mouse_position()
		if not world.arena.safe and Rect2(9,317,144,36).has_point(point):
			spell_hover = int((point.x-9)/36)
		queue_redraw()
	var draft = world.player.draft
	var fraction := clampf(float(draft.xp)/draft.required(),0,1)
	if temporary_level!=draft.level:
		temporary_level = draft.level
		temporary_xp = 0
	if temporary_xp!=fraction:
		temporary_xp = fraction if world.arena.effects.reduced else move_toward(temporary_xp,fraction,dt*2.7)
		queue_redraw()
	var value := ceili(bag.lock*14)
	if timer>0 or progress!=value or journal.preview>0 or previewing or visible!=world.player.enabled:
		previewing = journal.preview>0
		timer = maxf(0,timer-dt)
		progress = value
		visible = world.player.enabled
		queue_redraw()

func _draw() -> void:
	if world.arena.safe:
		_shortcuts()
	else:
		_action_bar()
		_quick_items()
	if timer>0:
		_notice()
	if journal.preview>0 and not journal.visible:
		draw_rect(Rect2(9,281,376,25),Color("100e1ee9"))
		label(journal.last,16,298,11,JADE,363)

func _quick_items() -> void:
	for i in 4:
		var id: String = bag.cells[bag.QUICK+i]
		var x := 506+32*i
		var count: int = bag.total(id) if id else 0
		bezel(Rect2(x,321,30,31),BRASS if count else SLATE)
		if id:
			DB.icon(self,DB.ITEMS[id].icon,Vector2(x+15,336),24,Color(1,1,1,1 if count else 0.3))
			if progress>0:
				draw_rect(Rect2(x+3,349-progress,24,progress),Color("0c0b1bc5"))
				draw_rect(Rect2(x+3,349-progress,24,1),BRASS)
			var amount := str(count)
			var width := mini(27,amount.length()*6+3)
			cut_plate(Rect2(x+30-width,340,width,12),2,SHADOW)
			middle(amount,x+30-width/2,349,9,CREAM if count else RED,width)
		keycap(_key("quick_"+str(i)),x,321,GOLD)

func _notice() -> void:
	var limit := 200 if world.arena.safe else 232
	var size := 11
	var width := ceili(ThemeDB.fallback_font.get_string_size(text,0,-1,size).x)
	while width>limit and size>9:
		size -= 1
		width = ceili(ThemeDB.fallback_font.get_string_size(text,0,-1,size).x)
	width = mini(limit,width)
	var lifetime := 1.0 if world.arena.effects.reduced else minf(1.0,minf(timer*4,(2-timer)*8))
	var tint := Color(DB.COLORS[rank],lifetime)
	var x := 10-roundi((1-lifetime)*12)
	var indent := 30 if notice_icon!=-1 else 14
	var y := 65
	if world.arena.safe:
		x = 305-(width+indent+8)/2
		y = 11
	var box := Rect2(x,y,width+indent+8,22)
	cut_plate(box,3,Color(INK,0.94*lifetime))
	draw_rect(Rect2(x,y+3,2,16),tint)
	if notice_icon!=-1:
		DB.icon(self,notice_icon,Vector2(x+16,y+11),20,Color(Color.WHITE,lifetime))
	else:
		draw_circle(Vector2(x+8,y+11),2,tint)
	if rank>=2:
		draw_rect(Rect2(x+3,y,box.size.x-6,1),Color(tint,lifetime*0.65))
		if not world.arena.effects.reduced:
			for i in 6:
				var phase := fposmod((2-timer)*1.4+i*0.31,1)
				var spark := Vector2(x+6+fmod(i*43,box.size.x-8),y+2-8*phase)
				draw_rect(Rect2(spark.round(),Vector2(2,2)),Color(tint,tint.a*(1-phase)))
	label(text,x+indent,y+15,size,tint,width)

func _shortcuts() -> void:
	var h: Node = world.player
	for i in 2:
		var x := 487-i*42
		bezel(Rect2(x-18,8,36,36),GOLD if hover==3+i else BRASS,Color("432939") if hover==3+i else INK)
		if i==0:
			draw_arc(Vector2(x,26),12,0,TAU,32,GOLD)
			draw_colored_polygon([Vector2(x-6,32),Vector2(x+6,17),Vector2(x+3,28)],JADE)
			gem(x,26,3,GOLD)
		else:
			draw_texture_rect_region(preload("res://art/bazaar.png"),Rect2(x-15,12,30,27),Rect2(593,18,62,54))
			if world.contracts.ready_count():
				gem(x+14,13,4,JADE)
		keycap(_key("settlement" if i==0 else "contracts"),x-18,34,GOLD)
	for i in 3:
		var x := 529+i*42
		bezel(Rect2(x-18,8,36,36),GOLD if i==hover else BRASS,Color("432939") if i==hover else INK)
		if i==1:
			Sigil.draw(self,34,Vector2(x,26))
		else:
			DB.icon(self,10 if i==0 else DB.ITEMS["pack"].icon,Vector2(x,25),30)
		var key: String = preferences.key_label(["growth","skills","inventory"][i])
		keycap(key,x-18,34,GOLD)
		if (i==0 and h.career.points()) or (i==1 and h.tree.available()):
			gem(x+15,13,4,JADE)
	if hover>=0:
		var y := 241 if hover==3 and minimap.hovered else 51
		frame(Rect2(473,y,160,27),TRIM,INK)
		middle(SHORTCUTS[hover],553,y+18,11,CREAM)

func _action_bar() -> void:
	var h: Node = world.player
	var status = h.hurtbox.conditions
	var silenced: bool = status.has("silence")
	for i in 4:
		var id: int = h.career.loadout[i]
		var x := 27+i*36
		var wait: float = h.spells.cooldowns[id]
		var tint := Color(Sigil.Boons.HUES[id/6])
		var ready: bool = not silenced and h.vitals.mana>=h.spells.mana(id) and wait==0
		bezel(Rect2(x-17,317,34,34),GOLD if i==spell_hover else (tint if ready else BRASS),INK)
		var center := Vector2(x,334)
		Sigil.draw(self,id,center)
		if not ready:
			draw_circle(center,14,Color("0a081ac9"))
		if wait>0:
			cooldown_ring(center,1-wait/h.spells.cooldown(id),tint)
			middle(str(ceili(wait)),x,338,12,CREAM,26)
		elif silenced:
			draw_line(center+Vector2(-7,7),center+Vector2(7,-7),RED,2)
		elif not ready:
			# Distinguish insufficient mana from an active cooldown.
			gem(x,334,4,Color("559fe8"))
		keycap(_key("spell_"+str(i)),x-17,341,GOLD)
		if i==spell_hover and journal.preview<=0:
			frame(Rect2(9,265,186,49),tint)
			label(h.spells.BOOK[id][0],18,284,12,CREAM,168)
			label("%d маны   ·   %.1f с"%[h.spells.mana(id),h.spells.cooldown(id)],18,302,11,JADE)
	if world.run.stage!=world.run.Stage.OFF:
		var draft = h.draft
		cut_plate(Rect2(230,336,180,17),6,Color("0b0b18ea"))
		draw_rect(Rect2(279,342,82,5),Color("47305c"))
		var width := roundi(82*temporary_xp)
		draw_rect(Rect2(279,342,width,5),Color("a16ade"))
		draw_rect(Rect2(279,342,width,1),Color("efc7ff"))
		label("Дар %d"%draft.level,238,348,10,CREAM,40)
		middle("%d/%d"%[draft.xp,draft.required()],384,348,10,CREAM,44)
	var index := 0
	for key in status.effects:
		var color := Color(status.COLORS[key])
		var p := Vector2(12+90*(index%2),90+18*(index/2))
		cut_plate(Rect2(p,Vector2(88,16)),3,Color("100c1ee6"))
		draw_texture_rect(status.badge(key),Rect2(p+Vector2(2,3),Vector2(10,10)),false)
		var caption: String = status.NAMES[key]
		if key=="shield":
			caption += " "+str(ceili(status.barrier))
		elif status.effects[key].layers>1:
			caption += " ×%d"%status.effects[key].layers
		label(caption,p.x+14,p.y+12,10,color,57)
		label(str(ceili(status.effects[key].time)),p.x+67,p.y+12,10,CREAM,17,HORIZONTAL_ALIGNMENT_RIGHT)
		index += 1
