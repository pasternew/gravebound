extends "res://ui/panel.gd"

const DB = preload("res://items/catalog.gd")
var world: Node
var journal: Node
var bag
var timer := 0.0
var text := ""
var rank := 0
var progress := -1
var previewing := false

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
	var value := ceili(bag.lock*14)
	if timer>0 or progress!=value or journal.preview>0 or previewing or visible!=world.player.enabled:
		previewing = journal.preview>0
		timer = maxf(0,timer-dt)
		progress = value
		visible = world.player.enabled
		queue_redraw()

func _draw() -> void:
	if not world.arena.safe:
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
