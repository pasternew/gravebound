extends SceneTree

const Channel = preload("res://game/channel.gd")
var host := Channel.new()
var guest := Channel.new()
var a := []
var b := []

func _initialize() -> void:
	host.line.connect(func(line): a.append(line))
	guest.line.connect(func(line): b.append(line))
	assert(not Channel.local_address("8.8.8.8"))
	assert(not Channel.local_address("192.168.9.999"))
	assert(Channel.local_address("192.168.0.1"))
	assert(Channel.clean("тест\nПривет")=="тестПривет")
	host.start("",true)
	guest.start("127.0.0.1")
	for i in 200:
		host.tick(0.01)
		guest.tick(0.01)
		if i==46:
			guest.send("Привет из убежища")
		if i==98:
			host.send("Вперёд на погост")
		OS.delay_msec(4)
	print(a,b)
	var ok := host.connected and guest.connected and a.size()>=4 and b.size()>=4
	for log in [a,b]:
		ok = ok and log[-2].ends_with("Привет из убежища") and log[-1].ends_with("Вперёд на погост")
	host.close()
	guest.close()
	print("Channel: ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
