extends "res://tests/character.gd"

const Board = preload("res://run/contracts.gd")
const J = Board.Job
const K = Board.K
var board
var director

func hunt(kind: int, elite := false, summoned := false) -> void:
	var enemy = director.spawn(kind,director.START+Vector2.RIGHT*120,elite,summoned)
	enemy.vitals.hurt(99999)
	var count: int = director.kills
	director.defeated(enemy)
	expect(director.kills==count,"one event per generation")
	enemy.release()

func claim(i: int) -> void:
	var gold: int = hero.bag.gold
	var xp: int = hero.xp
	var level: int = hero.level
	expect(board.rows()[i].action=="Забрать награду","ready %d"%i)
	board.act(i)
	expect(hero.bag.gold==gold+Board.GOLD[i] and (hero.level>level or hero.xp>xp),"income %d"%i)
	board.act(i)
	expect(hero.bag.gold==gold+Board.GOLD[i],"cannot farm %d"%i)

func king(seconds: float, hit: bool) -> void:
	world.travel(false,true)
	director.wave = 4
	director._next_wave()
	if hit:
		stats.invulnerable = 0
		stats.hurt(2)
	director.elapsed = seconds
	director.boss.vitals.hurt(99999)
	await ticks(3)
	expect(director.stage==director.Stage.FINALE,"victory recorded")
	world.travel(true)

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	stats = hero.vitals
	board = world.contracts
	director = world.run
	isolate_combat()
	scene.play()
	await ticks(60)
	expect(board.rows().size()==11 and board.valid({}),"legacy profile")
	for row in board.rows():
		expect(hero.bag.DB.ITEMS.has(row.id) and row.description.length()<=100,"valid row")
	for i in [-1,1,2,11]:
		board.act(i)
	expect(board.snapshot().is_empty(),"locked or unknown jobs")
	for i in [J.SEAL,J.ARCHERS,J.HOUNDS,J.ORE,J.SPEED,J.FLAWLESS]:
		board.act(i)
	var empty: Dictionary = board.snapshot()
	hero.bag.add("ore",100)
	expect(board.snapshot()==empty,"trade not credited")
	world.travel(false,true)
	director.delay = 500
	hunt(K.HOUND,true,true)
	expect(board.snapshot()==empty,"summons not credited")
	for n in 4:
		hunt(K.ARCHER)
	for n in 8:
		hunt(K.HOUND)
	var loot = director.loot
	loot.place_chest()
	loot.near = true
	loot.open()
	loot.grab({"id":"ore","amount":8})
	expect(board.ready_count()==4,"four jobs ready")
	var ready: Dictionary = board.snapshot()
	board.act(J.SEAL)
	expect(board.snapshot()==ready,"cannot claim outside haven")
	world.travel(true)
	expect(board.restore({}) and board.restore(ready) and board.ready_count()==4,"restored ready")
	for invalid in [{1:0},{3:5},{0:-1},{2:"fake"},{11:0},{"wrong":1}]:
		expect(not board.restore(invalid) and board.snapshot()==ready,"reject invalid")
	for i in [J.SEAL,J.ARCHERS,J.HOUNDS,J.ORE]:
		claim(i)
	expect(board.progress[J.HOUNDS]==0 and board.progress[J.SEAL]==2,"repeatable and one-shot")
	board.act(J.ELITE)
	world.travel(false,true)
	for n in 3:
		hunt(K.WARDEN,true)
	director.lose()
	world.travel(true)
	claim(J.ELITE)
	board.act(J.KING)
	await king(91.0,true)
	expect(board.ready_count()==1,"slow and wounded")
	claim(J.KING)
	await king(89.0,false)
	expect(board.ready_count()==2,"fresh challenges")
	claim(J.SPEED)
	claim(J.FLAWLESS)
	expect(board.valid(board.snapshot()) and board.ready_count()==0,"all complete")
	world.arena.sound.silence()
	OS.delay_msec(100)
	print("Contracts: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
