extends "res://tests/combat.gd"

const A = preload("res://combat/arsenal.gd")
const K = A.Type
const CELL := Vector2i(154,108)
var contacts: Array = []
var sheet: Image
var full_fx := false

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	field = world.arena
	hero = world.player
	stats = hero.vitals
	fighter = hero.combat
	target = field.units[0]
	other = field.units[1]
	isolate_combat()
	for action in ["heavy","move_left","move_right","move_up","move_down","sprint","pause","interact","zoom_view","roll"]:
		Input.action_release(action)
		InputMap.action_erase_events(action)
	physics_frame.connect(_physics_process_mouse)
	pin_mouse = true
	scene.play()
	await ticks(60)
	var dressed := "--dressed" in OS.get_cmdline_user_args()
	full_fx = "--full-fx" in OS.get_cmdline_user_args()
	if dressed:
		for id in ["helm","vest","mantle","pants","shoes","pack"]:
			if not hero.bag.cells.has(id):
				expect(hero.bag.add(id),"add "+id)
			expect(hero.bag.activate(hero.bag.cells.find(id)),"wear "+id)
		expect(hero.view.dressed,"composite weapon test")
	target.vitals.max_health = 1000
	target.box.resolved.connect(_collect)
	expect(hero.view.sprite_frames.get_frame_count("arsenal")==352,"weapon pose atlas")
	var cues := {}
	for audio in fighter.forms.sounds.values():
		cues[hash(audio.data)] = true
	expect(cues.size()==27,"distinct weapon samples")
	var moves := ["strike","special"]
	if "--all" in OS.get_cmdline_user_args():
		moves.append_array(["heavy","charge"])
	for move in moves:
		for kind in 30:
			await exercise(kind,move)
		if video:
			DirAccess.make_dir_recursive_absolute("res://captures")
			var prefix := "dressed_" if dressed else "arsenal_"
			if full_fx:
				prefix = "full_"+prefix
			expect(sheet.save_png("res://captures/"+prefix+move+".png")==OK,"write contact sheet")
	world.travel(true)
	expect(fighter.forms.waves.is_empty() and hero.spells.allies.is_empty() and live_bolts()==0,"clean arena")
	field.sound.silence()
	OS.delay_msec(130)
	print("Arsenal: ",30*moves.size()," attacks, ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)

func _collect(hit, result: StringName, amount: float) -> void:
	if result==&"hit" and amount>0 and not hit.minion:
		contacts.append(hit)

func exercise(kind: int, move: String) -> void:
	var tag: String = A.TITLES[kind]+" "+move
	var alt := move=="special"
	var action := "strike" if move=="charge" else move
	world.travel(true)
	expect(fighter.select_class(kind) and fighter.weapon.kind==kind,tag+" select")
	world.travel(false)
	expect(not fighter.select_class((kind+1)%30),tag+" no rearm in combat")
	fighter.cooldowns.fill(0.0)
	fighter.rng.seed = 923
	field.effects.reduced = not full_fx
	# Put the target in the intended contact band. Keep the others out of the way.
	var reach: int = {K.WHIP:90,K.SPEAR:86,K.ORB:77,K.BOOMERANG:74,K.CHAIN:76 if alt else 45}.get(kind,35)
	target.home = hero.position+Vector2(reach,0)
	target.restore()
	for i in range(1,field.units.size()):
		var unit: Node = field.units[i]
		unit.home = hero.position+Vector2(-162,i*39)
		unit.restore()
	stats.health = 60
	stats.stamina = 70
	stats.rest_delay = 1.5
	contacts.clear()
	await ticks(3)
	aim_at = hero.get_canvas_transform()*(target.position-Vector2(0,16))
	Input.action_press(action)
	await ticks(2)
	expect(fighter.phase==P.WINDUP and target.vitals.health==1000 and not contacts,tag+" prepare")
	if move!="charge":
		Input.action_release(action)
	for i in 65:
		if fighter.phase==P.ACTIVE:
			break
		await ticks(1)
	Input.action_release(action)
	expect(fighter.phase==P.ACTIVE and fighter.special==alt and fighter.heavy==(move!="strike"),tag+" release")
	expect(hero.view.animation==(&"combat" if A.BASE.has(kind) else &"arsenal") and hero.view.frame/8==fighter.weapon.style*12+4,tag+" first damage pose")
	if alt:
		expect(fighter.cooldowns[fighter.weapon.style]>0,tag+" cooldown")
	if fighter.weapon.style==2:
		expect(stats.mana<100,tag+" mana")
	elif move!="strike":
		expect(stats.stamina<70,tag+" stamina")
	if move=="charge":
		expect(fighter.charge==1,tag+" full charge")
	if move in ["strike","special"]:
		check_release(kind,alt,tag)
	if video:
		await ticks(maxi(1,roundi(fighter.active_time()*23)))
		await capture_cell(kind)
	# Reverse travel and orbit are longer than a standard recovery.
	var budget := 86 if kind in [K.ORB,K.BOOMERANG,K.CHAIN] else 54
	if full_fx:
		# Critical and multi-hit attacks can freeze combat several times.
		# Count simulated combat ticks and still fail on a stuck hit stop.
		for i in budget+40:
			if field.freeze<=0:
				budget -= 1
			await ticks(1)
			if budget==0:
				break
		expect(budget==0,tag+" hit stop ended")
	else:
		await ticks(budget)
	expect(fighter.phase==P.READY and fighter.pose_index()==-1 and not fighter.packet,tag+" recovery")
	expect(not fighter.forms.waves and target.vitals.health<1000 and contacts.size()>0,tag+" hit and expiry")
	if not contacts:
		return
	expect(contacts[0].weapon_kind==kind,tag+" weapon attribution")
	if move in ["strike","special"]:
		check_contacts(kind,alt,tag)

func check_release(kind: int, alt: bool, tag: String) -> void:
	match kind:
		K.SWORD,K.GREAT,K.WHIP:
			expect(fighter.packet.radial==(alt or kind!=K.SWORD),tag+" sweep geometry")
		K.HAMMER:
			expect(fighter.forms.waves.size()==1 and fighter.forms.waves[0].mode=="quake",tag+" tremor")
		K.CHAIN:
			expect(fighter.forms.waves.size()==int(alt),tag+" chain orbit")
		K.SHIELD:
			expect(hero.hurtbox.conditions.has("shield")==alt,tag+" barrier")
		K.BOW:
			expect(live_bolts()==(5 if alt else 1),tag+" arrows")
		K.SHOTGUN:
			expect(live_bolts()==(7 if alt else 5) and hero.hurtbox.impulse.x<0,tag+" pellets and recoil")
		K.STAFF:
			expect(live_bolts()==int(not alt),tag+" nova or projectile")
		K.WAND:
			expect(live_bolts()==(3 if alt else 1),tag+" sparks")
		K.BOOK:
			expect(hero.spells.allies.size()==(2 if alt else 0),tag+" summons")
		K.ORB,K.BOOMERANG:
			expect(fighter.forms.waves.size()==(3 if alt else 1),tag+" waves")
		K.KNIFE:
			expect(live_bolts()==(12 if alt else 2),tag+" throws")

func check_contacts(kind: int, alt: bool, tag: String) -> void:
	var hit = contacts[0]
	var n := contacts.size()
	match kind:
		K.KATANA: expect(hit.element==&"blood" and (not alt or hit.duration>=4),tag+" bleed")
		K.DAGGER: expect(not alt or (hit.critical and hit.status==&"poison"),tag+" poison")
		K.TWIN: expect(n==(4 if alt else 2),tag+" cuts")
		K.RAPIER: expect(hit.pierce==1 and n==(3 if alt else 1),tag+" thrusts")
		K.AXE: expect(hit.sunder==(4 if alt else 1.5),tag+" armor break")
		K.POLEAXE: expect(n==(2 if alt else 1),tag+" spins")
		K.MACE: expect((hit.status==&"stun")==alt,tag+" stun")
		K.HAMMER: expect(n==2 and contacts[1].element==&"earth",tag+" impact and shock")
		K.SPEAR: expect(hit.pierce==1 if alt else hit.damage>fighter.weapon.damage,tag+" spear tip")
		K.HALBERD: expect((hit.push<0)==alt and hit.element==&"ice",tag+" pull")
		K.SCYTHE: expect(stats.health>60 and hit.vamp>0,tag+" leech")
		K.WHIP: expect((hit.status==&"burn")==alt,tag+" lash")
		K.FIST: expect(n==3 if alt else stats.stamina>=73,tag+" punches")
		K.CLAW: expect(n==(2 if alt else 1) and (hit.status==&"bleed")==alt,tag+" claws")
		K.CROSSBOW: expect(hit.targets>1 and (hit.pierce==1)==alt,tag+" penetrating bolt")
		K.PISTOL: expect(n==(3 if alt else 1),tag+" bursts")
		K.SHOTGUN: expect(n>=4,tag+" close spread")
		K.RIFLE: expect(not alt or (hit.critical and hit.status==&"silence"),tag+" sniper")
		K.WAND: expect((hit.element==&"lightning")==alt,tag+" fork")
		K.BOOK: expect(hit.element==&"dark",tag+" dark spell")
		K.BOOMERANG: expect(n==2 and contacts[0]==contacts[1],tag+" one hit each way")
		K.RUNE: expect(n==2 and hit.element!=contacts[1].element,tag+" hybrid strike")
		K.SWORD,K.GREAT,K.SHIELD,K.STAFF: expect(n==1,tag+" one impact")

func capture_cell(kind: int) -> void:
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var scale_factor := frame.get_width()/640
	var size := CELL*scale_factor
	if kind==0:
		sheet = Image.create(size.x*6,size.y*5,false,frame.get_format())
	var corner := Vector2i(hero.get_global_transform_with_canvas().origin)-Vector2i(48,70)
	var dest := Vector2i(kind%6*size.x,kind/6*size.y)
	sheet.blit_rect(frame,Rect2i(corner*scale_factor,size),dest)
