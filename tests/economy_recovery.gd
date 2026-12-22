extends "res://tests/market.gd"

const Board = preload("res://run/contracts.gd")
const J = Board.Job

func boot_game() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	bag = hero.bag
	town = world.town
	isolate_combat()
	scene.play()
	await ticks(55)

func economy() -> Dictionary:
	return {
		"bag":bag.snapshot(), "town":town.snapshot(), "jobs":world.contracts.snapshot(),
		"career":hero.career.snapshot(), "looks":hero.looks.duplicate(), "dry":world.run.loot.dry
	}

func prepare_backup() -> void:
	bag.add("gold",1200)
	for id in ["bone","dust","soul","shard","ore"]:
		bag.add(id,25)
	var coins: int = bag.gold
	town.act(2,0,find_row(2,0,"heal"))
	expect(bag.gold<coins and bag.total("heal")==3,"buy potion")
	coins = bag.gold
	town.act(2,1,find_row(2,1,"heal"))
	expect(bag.gold>coins and bag.total("heal")==2,"sell potion")
	town.act(3,3,0)
	expect(town.levels[3]==2,"open new blueprint")
	town.act(3,2,find_row(3,2,"wand"))
	expect(bag.total("wand")==1,"craft wand")
	var index: int = bag.bag_index("wand")
	expect(bag.craft(index,0) and bag.craft(index,1,2),"temper and enchant")
	expect(bag.upgrades[index].plus==1 and bag.upgrades[index].enchant==2,"lightning wand +1")
	town.act(5,1,find_row(5,1,"wand",1))
	expect(bag.total("wand")==0 and town.vault.size()==1,"store unique wand")
	expect(bag.activate(bag.bag_index("blade")) and bag.craft(bag.BAG+10,0),"temper equipped blade")
	var board = world.contracts
	board.act(J.SEAL)
	board.act(J.ORE)
	world.travel(false,true)
	world.run.loot.grab({"id":"ore","amount":3})
	world.run.loot.place_chest()
	world.run.loot.near = true
	world.run.loot.open()
	world.travel(true)
	coins = bag.gold
	board.act(J.SEAL)
	expect(bag.gold==coins+Board.GOLD[J.SEAL] and board.progress[J.SEAL]==2,"story reward paid")
	expect(board.progress[J.ORE]==3,"active job progress")

func run() -> void:
	await boot_game()
	DirAccess.make_dir_recursive_absolute("res://captures")
	var path := "res://captures/recovery_%s_%d_"%[OS.get_process_id(),Time.get_ticks_usec()]
	var profile := Profile.new()
	profile.setup(world,path)
	prepare_backup()
	var backup := economy()
	expect(profile.dirty and profile.save() and profile.sequence==1,"first complete save")
	town.act(5,0,find_row(5,0,"wand",1))
	town.act(3,3,0)
	world.contracts.act(J.ELITE)
	expect(bag.total("wand")==1 and town.vault.is_empty() and town.levels[3]==3,"second state differs")
	expect(profile.dirty and profile.save() and profile.sequence==2,"second complete save")
	var latest := path+"0.sav"
	expect(profile.read_slot(latest).get("serial")==2,"newest slot verified before corruption")
	var file := FileAccess.open(latest,FileAccess.READ_WRITE)
	if file:
		file.seek_end(-1)
		var byte := file.get_8()
		file.seek_end(-1)
		file.store_8(byte ^ 1)
		file.close()
	expect(profile.read_slot(latest).is_empty(),"changed payload rejected")
	world.arena.sound.silence()
	await boot_game()
	var recovered := Profile.new()
	recovered.setup(world,path)
	expect(recovered.enabled and recovered.sequence==1 and not recovered.warning.is_empty(),"automatic fallback on restart")
	var actual := economy()
	for key in backup:
		expect(actual[key]==backup[key],"rollback "+key)
	var coins: int = bag.gold
	world.contracts.act(J.SEAL)
	expect(bag.gold==coins and hero.career.snapshot()==backup.career,"no duplicate reward")
	town.act(5,0,find_row(5,0,"wand",1))
	town.act(5,0,0)
	var slot: int = bag.bag_index("wand")
	expect(slot>=0 and bag.total("wand")==1 and town.vault.is_empty(),"withdraw once after rollback")
	expect(slot>=0 and bag.upgrades[slot]==backup.town.vault[0].mods,"upgrades intact")
	for i in 2:
		expect(DirAccess.remove_absolute(path+str(i)+".sav")==OK,"remove isolated slot")
	world.arena.sound.silence()
	OS.delay_msec(100)
	print("Economy recovery: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
