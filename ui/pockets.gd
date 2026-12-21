extends "res://ui/panel.gd"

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

func setup(court: Node, logbook: Node) -> void:
	world = court
	journal = logbook
	bag = world.player.bag
	bag.changed.connect(queue_redraw)
	bag.notice.connect(notify)
	world.player.progress_changed.connect(queue_redraw)

func notify(txt: String, tier: int) -> void:
	if timer>0 and tier<rank:
		return
	text = txt
	timer = 2
	rank = tier
	queue_redraw()

func _process(dt: float) -> void:
	refresh -= dt
	if not world.arena.safe and refresh<=0:
		refresh = 0.1
		queue_redraw()
	var value := ceili(bag.lock*14)
	if timer>0 or progress!=value or journal.preview>0 or previewing or visible!=world.player.enabled:
		previewing = journal.preview>0
		timer = maxf(0,timer-dt)
		progress = value
		visible = world.player.enabled
		queue_redraw()

func _draw() -> void:
	if not world.arena.safe:
		_action_bar()
		for i in 4:
			var id: String = bag.cells[bag.QUICK+i]
			var x := 510+31*i
			frame(Rect2(x,321,30,31))
			if id:
				DB.icon(self,DB.ITEMS[id].icon,Vector2(x+15,336),24,Color(1,1,1,1 if bag.total(id) else 0.3))
				if progress>0:
					draw_rect(Rect2(x+3,349-progress,24,progress),Color("0c0b1bc5"))
				label(str(bag.total(id)),x+18,348,10,CREAM)
			label(str(i+3),x+3,332,9,GOLD)
	if timer>0:
		var width := ceili(ThemeDB.fallback_font.get_string_size(text,0,-1,11).x)
		draw_rect(Rect2(11,70,width+12,20),Color("110b1bde"))
		label(text,16,84,11,DB.COLORS[rank])
	if journal.preview>0 and not journal.visible:
		draw_rect(Rect2(9,323,376,25),Color("100e1ee9"))
		label(journal.last,16,340,11,JADE,363)

func _action_bar() -> void:
	var h: Node = world.player
	for i in 4:
		var id: int = h.career.loadout[i]
		var x := 27+i*36
		var wait: float = h.spells.cooldowns[id]
		var tint := Color(Sigil.Boons.HUES[id/6])
		var ready: bool = h.vitals.mana>=h.spells.mana(id) and wait==0
		frame(Rect2(x-18,317,36,36),tint if ready else TRIM)
		Sigil.draw(self,id,Vector2(x,335))
		if not ready:
			draw_rect(Rect2(x-15,320,30,30),Color("120d21bf"))
		if wait>0:
			middle(str(ceili(wait)),x,339,12,CREAM,30)
		label(h.spells.KEYS[i],x-15,349,9,GOLD)
	if world.run.stage!=world.run.Stage.OFF:
		var draft = h.draft
		frame(Rect2(237,335,166,17),Color("805998"))
		draw_rect(Rect2(261,341,132.0*draft.xp/draft.required(),5),Color("c296ff"))
		middle(str(draft.level),250,348,11,CREAM,24)
	var status = h.hurtbox.conditions
	var index := 0
	for key in status.effects:
		var color := Color(status.COLORS[key])
		var p := Vector2(12+90*(index%4),95+18*(index/4))
		draw_rect(Rect2(p,Vector2(89,17)),Color("100c1edb"))
		gem(p.x+7,p.y+8,4,color)
		label(status.NAMES[key],p.x+14,p.y+12,10,color,57)
		label(str(ceili(status.effects[key].time)),p.x+67,p.y+12,10,CREAM,21,HORIZONTAL_ALIGNMENT_RIGHT)
		index += 1
