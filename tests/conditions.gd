extends "res://tests/character.gd"

const Hit = preload("res://combat/strike.gd")

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	scene.play()
	world = scene.world
	hero = world.player
	stats = hero.vitals
	isolate_combat()
	await ticks(6)
	world.travel(false)
	var a: Node = world.sentries[0]
	var b: Node = world.sentries[1]
	var box: Area2D = a.box
	var c = box.conditions
	b.position = a.position+Vector2(42,0)
	var first := Hit.new(hero,Vector2.RIGHT,10,0)
	first.element = &"ice"
	first.targets = 5
	expect(box.receive(first) and not box.receive(first),"one packet cannot rehit")
	expect(c.has("slow"),"first ice slows")
	var second := Hit.new(hero,Vector2.RIGHT,10,0)
	second.element = &"ice"
	box.receive(second)
	expect(c.has("freeze") and c.pace()==0,"second ice freezes")
	var arc := Hit.new(hero,Vector2.RIGHT,20,0)
	arc.element = &"lightning"
	box.receive(arc)
	expect(not c.has("freeze") and b.vitals.health==121,"shatter jumps once")
	expect(not c.apply("stun",2),"hard control protection")
	await snap("shatter")
	c.clear()
	var before_shield: float = a.vitals.health
	c.apply("poison",1,4)
	c.apply("shield",2,4)
	c.apply("haste",0.4)
	c.tick(0.5,box)
	expect(not c.has("shield") and c.barrier==0 and a.vitals.health==before_shield,"poison consumes shield during tick")
	expect(not c.has("haste") and c.has("poison"),"effects after removed shield still tick")
	c.clear()
	for i in 12:
		c.apply("poison",1,2)
	expect(c.effects.poison.layers==3,"stack cap")
	var hp: float = a.vitals.health
	for i in 61:
		c.tick(1.0/60,box)
	expect(a.vitals.health==hp-12 and c.effects.is_empty(),"bounded dot expires")
	a.stun(1)
	a.stun(9)
	expect(a.disabled==1,"cannot refresh stun")
	a.restore()
	for key in ["burn","bleed","curse","weak","silence","fear","regen","haste","immune"]:
		expect(c.apply(key,0.2),"supports "+key)
		c.tick(0.3,box)
		expect(not c.has(key),"expires "+key)
	c.apply("shield",3,10)
	box.receive(Hit.new(hero,Vector2.RIGHT,20,0))
	expect(a.vitals.health==129 and c.barrier==0,"shield before health")
	c.apply("immune",2)
	expect(not box.receive(Hit.new(hero,Vector2.RIGHT,20,0)),"immune")
	world.travel(true)
	expect(c.effects.is_empty(),"travel clears")
	var fx: Node = world.arena.effects
	fx.reduced = false
	fx.burst(hero.position,Color.WHITE,1000)
	expect(fx.particles==200 and fx.items.size()==200,"visual work bounded")
	fx.advance(0.35)
	expect(fx.particles==0 and fx.items.is_empty(),"reclaim budget")
	fx.burst(hero.position,Color.WHITE,8)
	world.arena.clear()
	expect(fx.particles==0 and fx.items.is_empty(),"reset particles")
	world.arena.sound.silence()
	OS.delay_msec(120)
	print("Conditions: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
