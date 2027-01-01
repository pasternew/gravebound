extends "res://ui/progression_art.gd"

signal closed
const Arsenal = preload("res://combat/arsenal.gd")
const Sigil = preload("res://ui/sigils.gd")
const Boons = preload("res://progression/boons.gd")
const DB = preload("res://items/catalog.gd")
const Pose = preload("res://actors/poses.gd")
const TABS := ["Герой","Арсенал","Умения"]
const EXIT := Rect2(587,18,32,29)
const BUY := Rect2(404,296,201,34)
const CRESTS := [10,11,12,20,22,27]
const HALF := Color("292035")
var hero: Node
var career
var spells
var mouse := Vector2(-1,-1)
var page := 0
var focus := 0
var hover := -1
var confirm := false
var message := ""
var arm_order: Array[int] = []
var glow := preload("res://ui/focus_glow.gd").new()
var portrait_cycle := 0.0
var portrait_row := 0

func setup(actor: Node) -> void:
	hero = actor
	career = actor.career
	spells = actor.spells
	hide()

func open() -> void:
	show()
	_switch(0)

func _process(dt: float) -> void:
	if is_visible_in_tree():
		var reduced: bool = hero.combat.field.effects.reduced
		glow.update(self,hover if hover>=0 else focus,dt,reduced)
		if page==0:
			portrait_cycle = 0.0 if reduced else fposmod(portrait_cycle+dt/1.35,1.0)
			var row := int(portrait_cycle*Pose.COUNTS[Pose.Motion.IDLE])
			if portrait_row!=row:
				portrait_row = row
				queue_redraw()

func _key_name(i: int) -> String:
	return hero.combat.field.get_parent().get_parent().preferences.key_label("spell_%d"%i)

func _switch(i: int) -> void:
	page = posmod(i,3)
	mouse = Vector2(-1,-1)
	focus = [0,hero.combat.weapon.kind,career.loadout[0]/6+career.loadout[0]%6*10][page]
	if page==1:
		_sort_arms()
		focus = arm_order.find(hero.combat.weapon.kind)
	hover = -1
	message = ""
	confirm = false
	queue_redraw()

func _sort_arms() -> void:
	# Focus and hover are grid positions, while practice and upgrades use class IDs.
	arm_order.clear()
	var scores: Array[int] = []
	for kind in Arsenal.TITLES.size():
		arm_order.append(kind)
		var slot: int = hero.bag.slot_for(kind)
		var rarity: int = hero.bag.rarity_at(slot)
		var plus: int = hero.bag.upgrades[slot].plus
		scores.append((rarity*21+plus)*101+hero.mastery(kind))
	arm_order.sort_custom(func(a,b): return a<b if scores[a]==scores[b] else scores[a]>scores[b])

func _slot(i: int) -> Rect2:
	match page:
		0: return Rect2(28,85+41*i,346,40)
		1: return Rect2(30+i%6*58,73+i/6*52,54,49)
		_: return Rect2(30+i%10*35,87+i/10*39,33,36)

func _tab(i: int) -> Rect2:
	return Rect2(23+119*i,17,115,31)

func _key(i: int) -> Rect2:
	return Rect2(410+48*i,248,45,43)

func _bind(i: int) -> void:
	if career.equip_spell(_spell(focus),i):
		hero.combat.field.sound.play(&"gate")
		message = "Назначено на "+_key_name(i)
	else:
		message = "Только в убежище"

func _buy() -> void:
	if not hero.combat.field.safe:
		message = "Только в убежище"
		return
	if page==0:
		if career.points()==(hero.level-1)*3:
			return
		if not confirm:
			confirm = true
			return
		career.reset()
		confirm = false
	elif page==1:
		if not hero.combat.select_class(arm_order[focus]):
			return
	elif not career.study(_spell(focus)):
		message = "Проверьте уровень и золото" if career.ranks[_spell(focus)]<5 else "Высший ранг"
		return
	hero.combat.field.sound.play(&"level")
	message = ["Очки возвращены","Оружие выбрано","Ранг повышен"][page]

func _allocate(multi: bool) -> void:
	confirm = false
	var count := mini(5,mini(career.points(),60-career.attributes[focus])) if multi else 1
	if career.allocate(focus,count):
		message = ""
		hero.combat.field.sound.play(&"gate",1.3)
	else:
		message = "Недостаточно очков" if not career.points() else "Предел характеристики"

func handle(event: InputEvent) -> void:
	var count: int = [6,30,60][page]
	if event is InputEventMouse:
		mouse = event.position
		hover = -1
		for i in count:
			if _slot(i).has_point(mouse):
				hover = i
				break
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			if EXIT.has_point(mouse):
				closed.emit()
				return
			if BUY.has_point(mouse) and not event.double_click:
				_buy()
			elif hover>=0:
				message = ""
				focus = hover
				if page==0 and mouse.x>=334:
					_allocate(event.shift_pressed)
				elif page==1 and event.double_click:
					_buy()
			else:
				for i in 3:
					if _tab(i).has_point(mouse):
						_switch(i)
				if page==2:
					for i in 4:
						if _key(i).has_point(mouse):
							_bind(i)
	elif (event is InputEventKey or event is InputEventJoypadButton) and event.pressed and not event.is_echo():
		mouse = Vector2(-1,-1)
		hover = -1
		var step: int = [1,6,10][page]
		if page==2:
			for i in 4:
				if event.is_action_pressed("spell_%d"%i):
					_bind(i)
					queue_redraw()
					return
		if event is InputEventJoypadButton:
			match event.button_index:
				JOY_BUTTON_LEFT_SHOULDER: _switch(page-1)
				JOY_BUTTON_RIGHT_SHOULDER: _switch(page+1)
				JOY_BUTTON_B: closed.emit()
				JOY_BUTTON_A:
					if page==0:
						_allocate(false)
					else:
						_buy()
				JOY_BUTTON_Y:
					if page==0:
						_buy()
				JOY_BUTTON_DPAD_LEFT: focus = posmod(focus-1,count)
				JOY_BUTTON_DPAD_RIGHT: focus = (focus+1)%count
				JOY_BUTTON_DPAD_UP: focus = posmod(focus-step,count)
				JOY_BUTTON_DPAD_DOWN: focus = (focus+step)%count
			queue_redraw()
			return
		var key: int = event.physical_keycode
		match key:
			KEY_1,KEY_2,KEY_3: _switch(key-KEY_1)
			KEY_LEFT: focus = posmod(focus-1,count)
			KEY_RIGHT: focus = (focus+1)%count
			KEY_UP: focus = posmod(focus-step,count)
			KEY_DOWN: focus = (focus+step)%count
			KEY_SPACE,KEY_ENTER:
				if page==0:
					_allocate(event.shift_pressed)
				else:
					_buy()
			KEY_R:
				if page==0:
					_buy()
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0,0,640,360),Color("0c0715d9"))
	frame(Rect2(10,8,620,344),GOLD)
	for i in 3:
		button(TABS[i],_tab(i),i==page or _tab(i).has_point(mouse))
	button("×",EXIT,EXIT.has_point(mouse))
	gem(405,32,5,JADE)
	label("УР. %d"%hero.level,417,37,12,CREAM)
	DB.icon(self,27,Vector2(495,32),24)
	label(str(hero.bag.gold),510,37,12,GOLD,68)
	frame(Rect2(19,52,365,289),TRIM,Color("141122"))
	frame(Rect2(391,52,227,289),TRIM,Color("181426"))
	var shown := focus if hover<0 else hover
	match page:
		0: _attributes()
		1: _weapons(arm_order[shown])
		2: _book(_spell(shown))
	if message:
		frame(Rect2(184,330,272,27),TRIM,INK)
		middle(message,320,348,11,JADE,255)

func _attributes() -> void:
	label("ХАРАКТЕРИСТИКИ",37,75,12,GOLD)
	label("Свободно   %d"%career.points(),230,75,12,JADE,135,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 6:
		var r := _slot(i)
		var y := 100+41*i
		var hot := i==hover or (hover<0 and i==focus)
		bevel(r.grow(-1),6,Color("462836") if hot else BASE)
		if hot:
			draw_rect(Rect2(29,y-8,2,26),GOLD)
		draw_circle(Vector2(51,y+5),17,BRASS if hot else OXIDE)
		draw_circle(Vector2(51,y+5),16,INK)
		DB.icon(self,CRESTS[i],Vector2(51,y+5),30+glow.lift(i))
		label(career.ATTRIBUTES[i],73,y,12,GOLD if hot else CREAM)
		label(career.EFFECTS[i],73,y+15,10,DIM,228)
		middle(str(career.attributes[i]),311,y+8,15,JADE,40)
		button("+",Rect2(336,y-11,34,32),hot and career.points()>0)
	abbey(Rect2(398,60,213,70),Color("cd8c9b"),1)
	var portrait: Texture2D = hero.view.outfit_texture(hero.view.appearance,portrait_row,1)
	draw_texture_rect_region(portrait,Rect2(402,60,78,69),Rect2(19,12,26,23))
	bevel(Rect2(476,66,129,56),8,Color("100d1dea"))
	middle(glow.fit(hero.hero_name,15,124),540,85,15,GOLD,124)
	var need: int = career.required(hero.level)
	middle("Высший уровень" if hero.level==100 else "%d / %d опыта"%[hero.xp,need],540,103,11,CREAM,123)
	draw_rect(Rect2(486,109,108,5),HALF)
	draw_rect(Rect2(486,109,108 if hero.level==100 else 108*hero.xp/need,5),Color("c89afa"))
	var v: Node = hero.vitals
	for i in 3:
		var x := 418+i*66
		DB.icon(self,20+i,Vector2(x,146),26)
		middle(str(int([v.max_health,v.max_mana,v.max_stamina][i])),x+27,151,12,JADE,37)
	middle("Броня  %d   ·   Крит  %d%%"%[hero.bonus("armor"),roundi(career.crit_chance(hero.combat.weapon)*100)],504,174,12,CREAM,193)
	filigree(504,185,91)
	middle("Контракты",504,205,13,GOLD)
	for i in 3:
		var y := 224+18*i
		label(career.JOBS[i],411,y,11,CREAM)
		label("%d/%d"%[career.jobs[i],career.GOALS[i]],504,y,11,JADE,35,HORIZONTAL_ALIGNMENT_RIGHT)
		label("+%d XP"%career.REWARDS[i],545,y,11,DIM,51,HORIZONTAL_ALIGNMENT_RIGHT)
	middle("Очки навыков   %d"%hero.tree.available(),504,283,12,JADE,198)
	button("Подтвердить сброс" if confirm else "Сбросить очки",BUY,confirm or BUY.has_point(mouse))

func _weapons(id: int) -> void:
	middle("Редкость   ›   Закалка   ›   Мастерство",201,68,10,GOLD,336)
	var equipped: Array = hero.bag.equipped_kinds()
	for i in arm_order.size():
		var kind := arm_order[i]
		var slot: int = hero.bag.slot_for(kind)
		var plus: int = hero.bag.upgrades[slot].plus
		var r := _slot(i)
		var c := r.get_center()
		var tint: Color = DB.COLORS[hero.bag.rarity_at(slot)]
		frame(r,GOLD if i==focus else (JADE if i==hover else tint.darkened(0.55)),INK.lerp(tint,0.17 if i in [focus,hover] else 0.06))
		Arsenal.icon(self,kind,c-Vector2(0,2),36+glow.lift(i,6))
		draw_rect(Rect2(r.position.x+6,r.end.y-5,r.size.x-12,2),tint)
		var level := str(hero.mastery(kind))
		draw_rect(Rect2(r.position.x+4,r.end.y-16,level.length()*6+2,11),INK)
		label(level,r.position.x+5,r.end.y-7,10,CREAM)
		if plus:
			draw_rect(Rect2(r.end.x-25,r.end.y-16,21,11),INK)
			label("+%d"%plus,r.end.x-28,r.end.y-7,10,GOLD,23,HORIZONTAL_ALIGNMENT_RIGHT)
		if kind in equipped:
			gem(r.end.x-7,r.position.y+7,4,JADE)
	var weapon = hero.bag.make_class(id)
	var rank: int = hero.mastery(id)
	var color := Color(Arsenal.HUES[id])
	var title: String = Arsenal.TITLES[id]
	if weapon.rank>0:
		title += " +%d"%weapon.rank
	middle(title,504,80,16,color,200)
	var source_slot: int = hero.bag.slot_for(id)
	var rarity: int = hero.bag.rarity_at(source_slot)
	var provenance := ""
	if source_slot<hero.bag.END:
		var region := DB.region(hero.bag.cells[source_slot])
		if region:
			provenance = "  ·  "+DB.REGIONS[region]
	reliquary(Vector2(504,107),22,color)
	Arsenal.icon(self,id,Vector2(504,107),48)
	middle(DB.RANKS[rarity]+provenance,504,142,10,DB.COLORS[rarity],198)
	middle("Урон %d   ·   Крит %d%%"%[roundi(career.weapon_power(weapon)),roundi(career.crit_chance(weapon)*100)],504,158,12,CREAM,206)
	middle(Arsenal.PASSIVES[id],504,177,11,DIM,206)
	middle(Arsenal.ACTS[id],504,196,13,GOLD,206)
	filigree(504,204,89,color)
	middle("Мастерство   %d / 100"%rank,504,220,12,JADE,200)
	var text := "Высший ранг" if rank==100 else "До нового ранга   ·   %d"%(career.threshold(rank+1)-career.practice[id])
	middle(text,504,235,10,DIM,206)
	for i in 4:
		var threshold: int = [10,25,50,100][i]
		var unlock: String = ["Серия IV","Урон +10%","Рывок","Ответ"][i]
		middle("%d  %s"%[threshold,unlock],456+i%2*98,256+i/2*18,11,JADE if rank>=threshold else DIM,96)
	button("В руках" if hero.combat.weapon.kind==id else "Взять оружие",BUY,BUY.has_point(mouse))

func _book(id: int) -> void:
	middle("Десять школ",202,75,13,GOLD)
	for i in 10:
		var band := Rect2(31+i*35,85,31,236)
		var tint := Color(Boons.HUES[i])
		bevel(band,7,INK.lerp(tint,0.06))
		gem(band.get_center().x,84,3,tint)
		gem(band.get_center().x,321,3,tint)
	for i in 60:
		var r := _slot(i)
		var n := i%10*6+i/10
		var chosen := _spell(focus)==n
		if chosen or n==id:
			frame(r,GOLD if chosen else JADE)
		Sigil.draw(self,n,r.get_center()-Vector2(0,glow.lift(i,2)))
		if n in career.loadout:
			gem(r.end.x-4,r.end.y-5,3,GOLD)
	var hue := Color(Boons.HUES[id/6])
	var row: Array = spells.BOOK[id]
	for side in [-1,1]:
		Sigil.draw(self,id,Vector2(428+76*(side+1),71),1)
	middle(spells.SCHOOLS[id/6],504,75,12,hue,196)
	middle(row[0],504,97,15,GOLD,210)
	middle(spells.DESCRIPTIONS[row[1]],504,116,12,CREAM,196)
	middle(spells.SIGNS[id/6],504,133,11,hue,196)
	filigree(504,141,87,hue)
	var power := roundi(spells.power(id)*career.outgoing(spells.ELEMENTS[id/6],-1,true,row[1] in ["call","turret"]))
	middle("Урон %d   ·   Мана %d"%[power,spells.mana(id)],504,155,12,CREAM,196)
	middle("Откат %.1f с   ·   Ранг %d/5"%[spells.cooldown(id),career.ranks[id]],504,172,11,CREAM,200)
	middle("Эхо активно" if hero.draft.evolved(spells.ELEMENTS[id/6]) else "Эхо требует пары даров",504,190,11,JADE if hero.draft.evolved(spells.ELEMENTS[id/6]) else DIM,206)
	if career.ranks[id]<5:
		middle("Ранг выше   ·   ур. %d   ·   %d зол."%[career.ranks[id]*3,career.ranks[id]*40],504,213,11,GOLD,210)
	filigree(504,220,87,hue)
	middle("Назначить умение",504,237,11,DIM,196)
	for i in 4:
		var r := _key(i)
		frame(r,JADE if r.has_point(mouse) else TRIM)
		Sigil.draw(self,career.loadout[i],r.get_center())
		label(_key_name(i),r.position.x+4,r.end.y-4,9,GOLD,38)
	button("Высший ранг" if career.ranks[_spell(focus)]>=5 else "Улучшить умение",BUY,BUY.has_point(mouse))

func _spell(index: int) -> int:
	return index%10*6+index/10
