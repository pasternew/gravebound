extends RefCounted

# Five bodies per region. The crest determines movement and a second attack.
const BODY := [
	["Костяк","Гончая","Латник","Стрелок","Жрец"],
	["Лешак","Вепрь","Дубовик","Ловчий","Травница"]
]
const LORD := [
	["Костоправ","Зубоскал","Рыцарь","Снайпер","Пономарь"],
	["Боровик","Клык","Страж","Охотник","Оракул"]
]
const ORDER := [
	["пепла","тумана","цепей","склепа","плача","набатов","кургана","мороза","утраты","чумы"],
	["шипов","ивы","корней","лозы","крапивы","чащи","росы","янтаря","болот","грибницы"]
]
const TINT := [
	["ff8659","a2abff","ffd294","d791ff","ed667d","f9d551","ada695","72d5ff","f899ce","a0cd67"],
	["ed657c","b7eb8c","ebb85c","59ecbe","8fbe54","92bde8","82eafa","ff9040","cab4fa","e999ac"]
]
const STATUS := [
	[&"burn",&"slow",&"weak",&"curse",&"bleed",&"silence",&"weak",&"slow",&"curse",&"poison"],
	[&"bleed",&"weak",&"slow",&"poison",&"poison",&"slow",&"weak",&"burn",&"curse",&"silence"]
]
const PACE := [1.13,1.05,0.93,1.08,1.12,1.07,0.96,1.02,1.14,1.09]
const LIFE := [1.03,1.08,1.18,1.06,1.04,1.09,1.15,1.11,1.02,1.05]

static func title(forest: bool, kind: int, crest: int, elite: bool) -> String:
	var region := int(forest)
	return (LORD if elite else BODY)[region][kind]+" "+ORDER[region][crest]

static func course(crest: int, time: float, distance: float) -> Vector2:
	# Forward multiplier, lateral displacement.
	match crest:
		0: return Vector2(1.0,0.54*sin(time*4))
		1: return Vector2(0.65 if distance<85 else 1.0,0.68)
		2: return Vector2(0.55 if fmod(time,2.0)<0.8 else 1.4,0)
		3: return Vector2(1.0,-0.52 if distance>90 else 0.6)
		4: return Vector2(1.0,0.8*cos(time*2.7))
		5: return Vector2(0.72,0.76*signf(sin(time*2)))
		6: return Vector2(1.0,0.4 if distance>100 else 0.0)
		7: return Vector2(0.84+0.25*sin(time*5),-0.4)
		8: return Vector2(1.0,-0.72 if distance<110 else 0.0)
	return Vector2(0.8,0.42*sin(time*1.6))

# Telegraph and damage both use Director.rune. Positions are relative to the
# locked target so a dodge after the windup never moves the pattern.
static func footprints(actor: Node) -> Dictionary:
	var forest: bool = actor.forest
	var crest: int = actor.crest
	var axis: Vector2 = actor.aim.rotated(PI/2 if forest else 0.0)
	var side := axis.orthogonal()
	var points := [Vector2.ZERO]
	var size := 22
	match crest:
		0: points.append(axis*48)
		1: points = [-side*27,side*27]
		2: points.append_array([axis*52,-axis*52])
		3: points.append_array([side*47+axis*24,-side*47+axis*24])
		4: points.append_array([axis*37+side*37,-axis*37-side*37])
		5: points = [-axis*38,Vector2.ZERO,axis*38]
		6: size = 38
		7: points = [axis*32,side*32,-axis*32,-side*32]
		8: points = [side*32+axis*22,-side*32-axis*22,Vector2.ZERO]
		9: points.append(Vector2.ZERO)
	if actor.phase:
		points.reverse()
		size += 5
	return {"offsets":points,"radius":size}

static func cast(actor: Node) -> void:
	var forest: bool = actor.forest
	var crest: int = actor.crest
	var power: int = 6+int(actor.elite)*4+actor.phase*2
	var shape := footprints(actor)
	var points: Array = shape.offsets
	for i in points.size():
		var delay := 0.62+i*(0.46 if crest==9 else 0.13)
		actor.director.rune(actor,actor.mark+points[i],shape.radius,delay,power,STATUS[int(forest)][crest])

static func insignia(actor: Node, y: float) -> void:
	var crest: int = actor.crest
	var ink := Color("171021")
	var tint := Color(TINT[int(actor.forest)][crest])
	for s in [-1,1]:
		var pos := Vector2(s*(actor.radius+1),y*0.68)
		var delta := Vector2(s*(3+crest%5),-7 if crest<5 else 7)
		actor.draw_line(pos,pos+delta,ink,5)
		actor.draw_line(pos,pos+delta,tint,3)
		if actor.forest:
			actor.draw_line(pos+delta*0.5,pos+delta*0.5+Vector2(4*s,0),tint,2)
		if actor.phase:
			actor.draw_circle(pos+delta,3,Color.WHITE)
	# The underground guardian already has a persistent name and HP in the HUD.
	if actor.elite and not (actor.forest and actor.director.wave==3):
		var loc := Vector2(-60,y-21)
		var font := ThemeDB.fallback_font
		actor.draw_string_outline(font,loc,actor.epithet,HORIZONTAL_ALIGNMENT_CENTER,120,10,3,ink)
		actor.draw_string(font,loc,actor.epithet,HORIZONTAL_ALIGNMENT_CENTER,120,10,tint)
