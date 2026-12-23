extends "res://ui/panel.gd"

const DB = preload("res://items/catalog.gd")
const HOME := Rect2(205,273,230,34)
var run: Node
var age := 0.0
var initial_xp := 0
var initial_mastery := 0
var initial_seals := 0
var xp := 0
var victory := false
var hover := false

func start() -> void:
	initial_xp = run.field.hero.xp
	initial_mastery = run.world.chronicle.data.mastery
	initial_seals = run.world.chronicle.data.seals
	hide()

func reveal() -> void:
	if visible:
		return
	var hero: Node = run.field.hero
	victory = run.stage==run.Stage.WON
	xp = hero.xp-initial_xp+run.world.chronicle.data.mastery-initial_mastery
	for level in range(run.level_base,hero.level):
		xp += hero.career.required(level)
	age = 1.0 if run.field.effects.reduced else 0.0
	hover = false
	show()
	queue_redraw()

func _process(dt: float) -> void:
	if not is_visible_in_tree() or get_tree().paused:
		return
	var hot := HOME.has_point(get_local_mouse_position())
	if age<1.0 or hot!=hover:
		hover = hot
		age = minf(1,age+dt)
		queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or get_tree().paused or run.world.travelling or run.delay>0:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and HOME.has_point(event.position):
		get_viewport().set_input_as_handled()
		run.world._transfer(true)

func _draw() -> void:
	var hero: Node = run.field.hero
	var accent := GOLD if victory else RED
	var progress := 1.0-pow(1.0-minf(1,age*2.7),3)
	draw_rect(Rect2(0,0,640,360),Color("070615cd"))
	draw_set_transform(Vector2(0,roundf(12*(1-progress))))
	frame(Rect2(107,33,426,292),accent,Color("141021"))
	# Use the actual arena as a banner, even for an unfinished descent.
	var banner := Rect2(114,40,412,72)
	draw_texture_rect_region(run.world.terrain.texture,banner,Rect2(242,32,412,72),Color("665272"))
	draw_rect(banner,Color("09071868"))
	for side in [-1,1]:
		var edge: int = 320+side*206
		draw_line(Vector2(edge,112),Vector2(320+side*24,112),accent)
		gem(edge,112,4,accent)
		gem(320+side*24,112,3,accent)
		draw_line(Vector2(320+side*132,58),Vector2(320+side*85,58),accent)
		gem(320+side*85,58,3,accent)
	var location: String = run.Regions.NAMES[run.zone].to_upper() if run.zone>=0 else ("ЗАБЫТЫЙ ЛЕС" if run.forest else "БЕЗМОЛВНЫЙ ПОГОСТ")
	middle(location,320,62,11,accent,166)
	var title := "Древень повержен" if run.forest else "Король костей повержен"
	if run.zone>=0:
		title = "Победа   ·   "+run.Lords.boss_name(run.zone)
	middle(title if victory else "Забег окончен",320,91,20,CREAM,380)
	var elapsed := "%02d:%02d" % [int(run.elapsed/60),int(run.elapsed)%60]
	var gold: int = hero.bag.gold-run.loot.starting_gold
	var values := [str(run.kills),str(run.elites),elapsed,"%+d"%gold,"%+d"%xp]
	for i in values.size():
		var x := 158+i*81
		middle(["Враги","Элита","Время","Золото","Опыт"][i],x,134,11,DIM,76)
		middle(values[i],x,155,14,[CREAM,CREAM,CREAM,GOLD,JADE][i],76)
		if i<4:
			draw_line(Vector2(x+40,128),Vector2(x+40,155),Color("513349"))
	frame(Rect2(128,168,384,68),TRIM,Color("21182a"))
	var trophy = DB.ITEMS.get(run.loot.trophy) if victory else null
	var tint: Color = DB.COLORS[trophy.rarity] if trophy else JADE
	var center := Vector2(173,202)
	draw_circle(center,27,INK)
	draw_arc(center,25,0,TAU,32,tint)
	if trophy:
		DB.icon(self,trophy.icon,center,40+roundi(6*sin(PI*progress)))
		label("Трофей    ·    "+DB.RANKS[trophy.rarity],213,197,11,tint,287)
		label(trophy.title,213,218,14,CREAM,287)
	else:
		var portrait: Texture2D = hero.view.outfit_texture(hero.view.appearance,0,2)
		draw_texture_rect_region(portrait,Rect2(153,182,40,40),Rect2(20,9,24,24))
		label(hero.hero_name+"   ·   Ур. %d"%hero.level,213,197,12,CREAM,287)
		label("Снаряжение и опыт сохранены",213,218,11,tint,287)
	var ready: int = run.world.contracts.ready_count()
	var status := "Готово к сдаче заданий   ·   %d"%ready if ready else "Уровень героя   ·   %d"%hero.level
	if not ready and hero.level>run.level_base:
		status = "Уровень героя    %d   →   %d"%[run.level_base,hero.level]
	if run.delve.mode==2:
		status = "Этаж %d   ·   Рекорд %d"%[run.delve.depth,run.world.chronicle.data.depth]
	elif not victory and run.delve.mode==3 and run.elapsed>=run.delve.TIME_LIMIT:
		status = "Время вышло"
	var earned: int = run.world.chronicle.data.seals-initial_seals
	if earned>0:
		status += "    ·    Печати +%d"%earned
	middle(status,320,258,12,JADE if ready or hero.level>run.level_base else DIM,380)
	button("E    Вернуться в убежище",HOME,hover and run.delay<=0)
	if run.delay>0:
		draw_rect(Rect2(HOME.position.x+8,302,roundf(214*(1.0-run.delay/0.45)),2),accent)
	draw_set_transform(Vector2.ZERO)
