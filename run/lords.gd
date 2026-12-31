extends RefCounted

const WarningArt = preload("res://run/telegraph.gd")

const NAMES := ["Звонарь пустоши","Королева пауков","Ледяной титан","Маршал горна","Владыка бездны"]
const KIN := [
	["Косарь","Бешеный пёс","Мясник","Егерь","Плакальщица"],
	["Могильщик","Костегрыз","Саркофаг","Арбалетчик","Инок"],
	["Изморозь","Полярный волк","Ледолом","Снежница","Вьюжник"],
	["Клеймёный","Искатель золы","Литейщик","Бомбардир","Пиромант"],
	["Осколок","Пасть","Чёрный рыцарь","Комета","Око"]
]
const GLOW := [Color("ffbf4b"),Color("4bfacc"),Color("7adeff"),Color("ff633d"),Color("dd74ff")]
const METAL := [Color("ad492a"),Color("559078"),Color("5975c2"),Color("923641"),Color("6948a9")]
const HEX := [&"bleed",&"poison",&"slow",&"burn",&"weak"]
const CYCLE := [[0,1,2,0],[1,2,0,1],[2,1,0,2,0]]

static func boss_name(zone: int) -> String:
	return NAMES[zone]

static func movement(z: int, elapsed: float, distance: float) -> Vector2:
	match z:
		0: return Vector2(1.3 if fmod(elapsed,2.4)<1.3 else 0.62,0.12)
		1: return Vector2(0.9,-0.5 if distance>130 else 0.5)
		2: return Vector2(1.0,cos(elapsed*1.65))
		3: return Vector2(1.42 if distance<96 else 0.94,0)
	return Vector2(0.68+0.68*sin(elapsed*4),0.7)

# One plan drives both prediction and release. Aims are locked on windup.
static func plan(actor: Node, action: int) -> Dictionary:
	var z: int = actor.zone
	var p: int = actor.phase
	var major: bool = actor.kind==actor.Kind.KING
	var d: Vector2 = actor.aim
	var side := d.orthogonal()
	var target: Vector2 = actor.mark
	var traps := []
	var rays := []
	var extras := ""
	var count := 2+p if major else 1
	if not major:
		return technique(actor,z,d,side,target)
	match z:
		0: # Clapper sweep, twin bell peals, villagers answering the bell.
			if action==0:
				for i in range(-count,count+1):
					traps.append([target+side*i*49,28,0.5+0.11*(i+count)])
			elif action==1:
				extras = "shock"
				for i in 3+p:
					traps.append([target+d*(i-1)*60,30,0.85+i*0.19])
			else:
				extras = "call"
				for i in range(-count,count+1):
					rays.append(d.rotated(i*0.27))
		1: # Hatch eggs, tighten a snare, leap and spray venom.
			if action==0:
				extras = "call"
				for i in 4+p:
					traps.append([target+d.rotated(TAU*i/(4+p))*89,35,0.69])
			elif action==1:
				for i in range(-count,count+1):
					traps.append([target+d*i*51,27,0.55+0.22*(count-absi(i))])
			else:
				extras = "warp"
				for i in 8+p*2:
					rays.append(d.rotated(TAU*i/(8+p*2)))
		2: # Glacial fork, snowflake, shattering ice prison.
			if action==0:
				for i in range(-count,count+1):
					rays.append(d.rotated(0.15*i))
			elif action==1:
				for i in 6:
					for j in count:
						traps.append([target+d.rotated(i*TAU/6)*(43+j*45),23,0.63+0.18*j])
			else:
				for i in range(1,8+p):
					traps.append([target+d.rotated(i*TAU/(8+p)+p)*76,27,0.65])
				traps.append([target,53,1.31])
		3: # Alternating cannon lanes, hot rivets, hammer strike.
			if action==0:
				for i in range(-count,count+1):
					for j in range(-1,2):
						traps.append([target+d*55*i+side*64*j,28,0.57+0.32*abs(j)])
			elif action==1:
				for i in range(-count,count+1):
					traps.append([target+side*i*51,26,0.54+0.14*absi(i)])
				rays.append(d)
			else:
				extras = "shock"
				traps.append([target,47+p*6,0.82])
		4: # Twin spirals, star collapse, a rift behind the target.
			if action==0:
				for i in 2*count+1:
					var a := d.rotated(i*1.61)
					traps.append([target+a*(i*14),24,0.49+i*0.14])
					if major:
						rays.append(a)
			elif action==1:
				for i in 5+p:
					traps.append([target+d.rotated(i*TAU/(5+p))*109,40,0.55])
				traps.append([target,72,1.24])
			else:
				extras = "warp"
				for i in range(-count,count+1):
					rays.append(d.rotated(i*0.24))
				traps.append([target,49,0.78])
	return {"traps":traps,"rays":rays,"extra":extras,"web":z==1 and action==1}

static func technique(actor: Node,z: int,d: Vector2,side: Vector2,target: Vector2) -> Dictionary:
	var traps := []
	var rays := []
	var extra := ""
	var origin: Vector2 = actor.position
	match actor.kind:
		0: # Sweeps, grave spikes, narrowing ice, embers, blink.
			match z:
				0:
					for i in [-1,0,1]: traps.append([target+side*i*44,24,0.5+i*0.1])
				1:
					for i in 4: traps.append([target-d*(2-i)*37,21,0.42+i*0.15])
				2:
					for i in [-2,2,-1,1]: traps.append([target+side*i*34,22,1.1-abs(i)*0.25])
				3:
					for i in 3: traps.append([target,23+i*13,0.45+i*0.48])
				4:
					extra = "warp"
					traps.append([target,33,0.68])
		1: # Hunting lanes
			for i in 3+z:
				var offset: int = [0,22,-32,41,-48][z]
				traps.append([origin.lerp(target,float(i+1)/(3+z))+side*offset*(-1 if i%2 else 1),19+z,0.42+i*0.13])
			if z==1: extra = "warp"
			if z==4: rays.append(d)
		2: # Wardens deny the area around themselves.
			if z==0: extra = "shock"
			for i in 4+z:
				var axis := d.rotated(TAU*i/(4+z))
				traps.append([origin+axis*(52+z*9),26,0.65+0.07*i])
				if z==3 and i%2==0: rays.append(axis)
			if z==1: extra = "guard"
		3:
			for angle in [[-0.18,0,0.18],[-0.09,0.09],[-0.48,-0.24,0,0.24,0.48],[0],[-0.6,-0.2,0.2,0.6]][z]:
				rays.append(d.rotated(angle))
			if z==3:
				for i in [-1,0,1]: traps.append([target+d*i*55,30,0.7+i*0.16])
			if z==4: extra = "warp"
		4:
			match z:
				0: extra = "haste"
				1: extra = "heal"
				2: extra = "guard"
				3:
					for i in 6: rays.append(d.rotated(i*TAU/6))
				4:
					for i in 5: traps.append([target+side.rotated(i*TAU/5)*65,26,0.55])
			traps.append([target,36+z*3,0.85])
	return {"traps":traps,"rays":rays,"extra":extra,"web":z==1 and actor.kind==4}

static func cast(actor: Node, attack: Dictionary) -> void:
	var major: bool = actor.kind==actor.Kind.KING
	for shape in attack.traps:
		actor.director.rune(actor,shape[0],shape[1],shape[2],(16+actor.phase*2 if major else 11)+actor.zone*2,&"slow" if attack.web else HEX[actor.zone])
	for direction in attack.rays:
		actor._shoot(direction,12 if major else 8,165+actor.phase*20+actor.zone*7)
	match attack.extra:
		"guard","heal","haste":
			for ally in actor.field.units:
				if ally==actor or ally.get_script()!=actor.get_script() or ally.kind==actor.Kind.KING or ally.position.distance_to(actor.position)>126:
					continue
				match attack.extra:
					"guard": ally.box.conditions.apply("shield",3,16)
					"heal": ally.vitals.heal(18)
					"haste": ally.box.conditions.apply("haste",3)
				actor.field.effects.bolt(actor.position,ally.position,GLOW[actor.zone])
		"shock": actor.director.shock(actor,actor.position,actor.phase)
		"call": actor.director.summon(actor.phase)
		"warp":
			var room: Rect2 = actor.director.bounds.grow(-actor.radius)
			actor.field.effects.wave(actor.position,38,GLOW[actor.zone])
			actor.position = (actor.mark+actor.aim*115).clamp(room.position,room.end)
			actor.field.effects.wave(actor.position,38,GLOW[actor.zone])
	actor.field.sound.play(&"break" if actor.zone in [0,3] else &"staff",0.57+actor.zone*0.12)

static func preview(actor: Node, layer: Node2D, attack: Dictionary, t: float, simple: bool) -> void:
	var target: Vector2 = actor.mark-actor.position
	if attack.web and not simple:
		for i in 8:
			layer.draw_line(target,target+Vector2.from_angle(i*PI/4)*42,Color("d4ffeb78"))
		for r in [16,29,41]:
			layer.draw_arc(target,r,0,TAU,9,Color("d4ffeb66"))
	for shape in attack.traps:
		WarningArt.preview(layer,shape[0]-actor.position,shape[1])
	for direction in attack.rays:
		WarningArt.ray(layer,direction,t,actor.SHOT_REACH,simple)
	if attack.extra=="shock":
		WarningArt.timer(layer,Vector2.ZERO,actor.director.ring_radius(actor.phase),t)
	if attack.extra=="warp":
		var room: Rect2 = actor.director.bounds.grow(-actor.radius)
		var at: Vector2 = (actor.mark+actor.aim*115).clamp(room.position,room.end)
		WarningArt.arrival(layer,at-actor.position,24,t,GLOW[actor.zone])
