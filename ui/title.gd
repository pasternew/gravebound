extends "res://ui/panel.gd"

const BG := preload("res://art/twilight.png")
const HOME := ["Создать героя","Управление","Настройки","Выйти"]
var page := 0
var active := 0
var time := 0.0
var logo := preload("res://ui/crest.gd").new()
var game: Node
var saved := false

func setup(parent: Node) -> void:
	game = parent
	logo.position = Vector2(158,90)
	logo.emblem_only = true
	add_child(logo)
	hide()

func open(next := 0) -> void:
	saved = false
	show()
	page = next
	active = 0
	logo.visible = page==0
	queue_redraw()

func rows() -> Array:
	match page:
		3: return ["Остаться","Выйти"]
		4: return ["Сохранить сейчас","Назад"] if game.profile.enabled else ["Назад"]
		5: return ["Отмена","Восстановить"]
		6: return ["Остаться","Выйти без записи"]
	if game.started:
		var paused := ["Продолжить","Управление","Настройки","Сохранение"]
		if game.world.arena.safe and not game.world.travelling:
			paused.append("В главное меню")
		return paused+["Выйти"]
	if game.profile.manual_at and game.profile.enabled:
		return ["Продолжить","Управление","Настройки","Восстановить","Выбор героя","Выйти"]
	if game.profile.sequence:
		return ["Продолжить","Управление","Настройки","Выбор героя","Выйти"]
	if game.profile.warning:
		return ["Выбор героя","Управление","Настройки","Выйти"]
	return HOME

func area(i: int) -> Rect2:
	match page:
		3: return Rect2(218,175+39*i,204,34)
		4,5,6: return Rect2(218,198+39*i,204,34)
	if rows().size()==6:
		return Rect2(61,148+31*i,194,30)
	if rows().size()==5:
		return Rect2(61,160+35*i,194,32)
	return Rect2(61,166+39*i,194,34)

func back() -> void:
	if page:
		open()
	elif game.started:
		game.play()

func choose(i: int) -> void:
	game.world.arena.sound.play(&"menu")
	match page:
		0:
			match rows()[i]:
				"Продолжить": game.play()
				"Создать героя": game.heroes.open(0)
				"Выбор героя": game.heroes.open()
				"В главное меню":
					if not game.profile.dirty or game.profile.save():
						get_tree().reload_current_scene()
				"Сохранение": open(4)
				"Восстановить": open(5)
				"Выйти": open(3)
				_:
					hide()
					game.preferences.open(2-i)
		3:
			if i==1:
				if game.profile.enabled and game.profile.dirty and not game.profile.save():
					open(6)
					return
				get_tree().quit()
			else:
				open()
		4:
			if i==0 and game.profile.enabled:
				saved = game.profile.save(true)
				if saved:
					active = 1
			else:
				open()
		5:
			if i==0:
				open()
			elif game.profile.load_manual():
				game.play()
		6:
			if i==0:
				open()
			else:
				game.profile.enabled = false
				get_tree().quit()
	queue_redraw()

func handle(event: InputEvent) -> void:
	if event is InputEventMouse:
		for i in rows().size():
			if area(i).has_point(event.position):
				active = i
				if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
					choose(i)
				return
	if event.is_action_pressed("ui_down"):
		active = (active+1)%rows().size()
	elif event.is_action_pressed("ui_up"):
		active = posmod(active-1,rows().size())
	elif event.is_action_pressed("ui_accept"):
		choose(active)

func _process(dt: float) -> void:
	if visible:
		if not game.world.arena.effects.reduced:
			time += dt
		queue_redraw()

func _stamp(seconds: int) -> String:
	if seconds<=0 or seconds>253402300799:
		return "нет даты"
	var local := Time.get_datetime_dict_from_unix_time(seconds+Time.get_time_zone_from_system().bias*60)
	return "%02d.%02d.%04d   %02d:%02d" % [local.day,local.month,local.year,local.hour,local.minute]

func _draw() -> void:
	draw_texture(BG,Vector2.ZERO)
	var hero: Node = game.world.player
	var tex: Texture2D = hero.view.outfit_texture(hero.view.appearance,int(time*6)%8,6)
	draw_texture_rect(tex,Rect2(374,196,128,128),false)
	for i in 26:
		draw_circle(Vector2(512,272),i+sin(time*5)*2+3,Color("ff742708"))
	for j in 59:
		var y := fposmod(j*33-time*(5+j%15),343)
		var x := 274+j*81%361+sin(j+time)*6
		draw_rect(Rect2(round(x),round(y),2,1),Color(GOLD,0.5+0.45*sin(j+time*2)))
	if page==0 and (game.started or game.profile.sequence):
		frame(Rect2(320,304,237,27),TRIM,Color("141021ee"))
		gem(334,317,4,JADE)
		middle("%s   ·   Ур. %d"%[hero.hero_name,hero.level],442,322,12,CREAM,203)
	if page!=0:
		draw_rect(Rect2(0,0,640,360),Color("0c091589"))
		frame(Rect2(156,55,328,236),GOLD)
	if page==3:
		middle("Выйти из игры?",320,99,16,GOLD)
		middle("Следующий вход — в убежище.",320,127,12,CREAM,308)
		middle("Временные дары исчезнут.",320,144,12,CREAM,308)
	elif page==4:
		var profile = game.profile
		middle("Прогресс сохранён" if saved else "Сохранение",320,87,16,JADE if saved else GOLD,300)
		for i in 2:
			var y := 115+21*i
			gem(183,y-4,3,JADE if i else GOLD)
			label(["Последняя запись","Ручная копия"][i],194,y,12,CREAM)
			middle(_stamp([profile.saved_at,profile.manual_at][i]),395,y,11,JADE,145)
		if not profile.enabled:
			middle("Исходные файлы оставлены без изменений.",320,168,12,RED,306)
		elif game.world.arena.safe:
			middle("После загрузки вы вернётесь на это место.",320,165,12,CREAM,306)
			middle("Автосохранение не заменяет ручную копию.",320,182,11,DIM,306)
		else:
			middle("Загрузка вернёт в поселение без даров.",320,165,12,CREAM,306)
			middle("Потеряете половину незащищённых материалов.",320,182,11,RED,306)
	elif page==5:
		middle("Вернуть ручную копию?",320,90,16,GOLD,300)
		middle(_stamp(game.profile.manual_at),320,121,13,JADE,300)
		middle("Поздние изменения будут отменены.",320,152,12,CREAM,300)
		middle("Продолжите игру с момента записи.",320,173,12,DIM,300)
	elif page==6:
		middle("Не удалось сохранить",320,95,16,RED,300)
		middle("При выходе последние изменения",320,132,12,CREAM,300)
		middle("будут потеряны.",320,152,12,CREAM,300)
	if game.profile.warning:
		var tint := JADE if game.profile.warning.begins_with("Загружена") else RED
		frame(Rect2(143,333,354,25),TRIM)
		middle(game.profile.warning,320,350,12,tint,344)
	for i in rows().size():
		var txt: String = rows()[i]
		button(txt,area(i),active==i)
