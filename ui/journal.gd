extends "res://ui/panel.gd"

const Channel = preload("res://game/channel.gd")
const DB = preload("res://items/catalog.gd")
var channel := Channel.new()
var editor := LineEdit.new()
var lines: Array = []
var history: Array[String] = []
var index := 0
var scroll := 0
var hero: Node
var preview := 0.0
var last := ""

func setup(actor: Node) -> void:
	hero = actor
	channel.line.connect(chat)
	hero.bag.notice.connect(notify)
	editor.position = Vector2(26,299)
	editor.size = Vector2(381,30)
	editor.max_length = Channel.SIZE
	editor.placeholder_text = "Сообщение или /help"
	editor.add_theme_font_size_override("font_size",12)
	editor.add_theme_color_override("font_color",CREAM)
	editor.add_theme_color_override("caret_color",GOLD)
	for style in ["normal","focus","read_only"]:
		editor.add_theme_stylebox_override(style,StyleBoxEmpty.new())
	editor.context_menu_enabled = false
	add_child(editor)
	log_line("Enter  ·  отправить      Esc  ·  закрыть      /help  ·  команды",GOLD)
	hide()

func log_line(txt: String, tint := DIM) -> void:
	var buffer := ""
	for ch in txt:
		buffer += ch
		if buffer.length()>=24 and ThemeDB.fallback_font.get_string_size(buffer,0,-1,12).x>=373:
			var cut := buffer.rfind(" ")
			if cut<12:
				cut = buffer.length()
			lines.append([buffer.left(cut),tint])
			buffer = buffer.substr(cut).strip_edges()
	if buffer:
		lines.append([buffer,tint])
	while lines.size()>160:
		lines.pop_front()
	scroll = 0
	queue_redraw()

func chat(txt: String) -> void:
	log_line(txt,JADE)
	preview = 4
	last = txt.left(52)

func notify(txt: String, rank: int) -> void:
	log_line(txt,DB.COLORS[rank])

func open() -> void:
	show()
	index = history.size()
	scroll = 0
	editor.grab_focus()
	queue_redraw()

func dismiss() -> void:
	editor.release_focus()
	editor.clear()
	hide()

func submit() -> void:
	var msg := editor.text.strip_edges()
	editor.clear()
	if not msg:
		return
	history.append(msg)
	if history.size()>50:
		history.pop_front()
	index = history.size()
	var parts := msg.split(" ",false,1)
	var b = hero.bag
	match parts[0].to_lower():
		"/help":
			log_line("/stats  ·  герой      /loot  ·  добыча      /clear  ·  очистить",GOLD)
			log_line("/host  ·  открыть канал в доверенной локальной сети",GOLD)
			log_line("/join IPv4  ·  войти      /leave  ·  отключиться",GOLD)
		"/clear":
			lines.clear()
			preview = 0
			queue_redraw()
		"/stats":
			log_line("Уровень %d   Здоровье %d / %d   Броня %d   Урон %.1f"%[hero.level,hero.vitals.health,hero.vitals.max_health,hero.bonus("armor"),hero.career.weapon_power(hero.combat.weapon)],GOLD)
		"/loot":
			log_line("Золото %d   Кости %d   Кристаллы %d   Пыль %d"%[b.gold,b.total("bone"),b.total("shard"),b.total("dust")],GOLD)
		"/host": channel.start()
		"/join":
			if parts.size()==2:
				channel.start(parts[1])
			else:
				log_line("Введите /join и IPv4 хозяина канала",RED)
		"/leave":
			channel.close()
			log_line("Локальная история",GOLD)
		_:
			if msg.begins_with("/"):
				log_line("Неизвестная команда. Введите /help",RED)
			else:
				channel.send(msg)

var send_requested := false

func handle(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			scroll = clampi(scroll+(2 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -2),0,maxi(lines.size()-9,0))
			queue_redraw()
	if event is InputEventKey and event.pressed:
		if event.physical_keycode in [KEY_ENTER,KEY_KP_ENTER] and not event.echo:
			send_requested = true
		if event.keycode in [KEY_UP,KEY_DOWN]:
			index = clampi(index+(-1 if event.keycode==KEY_UP else 1),0,history.size())
			editor.text = history[index] if index<history.size() else ""
			editor.caret_column = editor.text.length()
		if event.keycode in [KEY_TAB,KEY_ENTER,KEY_UP,KEY_DOWN]:
			get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	channel.tick(dt)
	preview = maxf(0,preview-dt)

func _exit_tree() -> void:
	channel.close()

func _draw() -> void:
	frame(Rect2(10,98,412,241),TRIM,Color("141225"))
	label("ЧАТ",23,122,13,GOLD)
	label("Локальная сеть" if channel.connected else "Личная история",86,122,11,JADE)
	label("/help",365,122,11,DIM)
	for j in 9:
		var n := lines.size()-1-j-scroll
		if n<0:
			break
		label(lines[n][0],24,280-j*17,12,lines[n][1],384)
	frame(Rect2(19,293,394,38),GOLD,INK)
