extends RefCounted

# A separate text channel. No MultiplayerAPI, RPC calls or game state replication.
const PORT := 28754
const SIZE := 120
signal line(text: String)
var link: ENetMultiplayerPeer
var hosting := false
var recent := {}
var connected := false
var waiting := 0.0

func close() -> void:
	if link:
		link.close()
		link = null
	connected = false
	hosting = false
	recent.clear()

func start(ip := "", loopback_only := false) -> void:
	if link:
		line.emit("Сначала выйдите из канала через /leave")
		return
	if ip and not local_address(ip):
		line.emit("Укажите IPv4 в локальной сети")
		return
	link = ENetMultiplayerPeer.new()
	hosting = ip==""
	if hosting and loopback_only:
		link.set_bind_ip("127.0.0.1")
	var err := link.create_server(PORT,7) if hosting else link.create_client(ip,PORT)
	if err!=OK:
		close()
		line.emit("Не удалось открыть канал")
		return
	waiting = 0
	connected = hosting
	if hosting:
		link.peer_connected.connect(func(id):
			var peer := link.get_peer(id)
			if not peer or not local_address(peer.get_remote_address()):
				link.disconnect_peer(id)
				return
			line.emit("К каналу подключился игрок"))
		link.peer_disconnected.connect(func(id):
			recent.erase(id)
			line.emit("Игрок покинул канал"))
	line.emit("Канал открыт  ·  UDP %d"%PORT if hosting else "Подключение…")

static func local_address(ip: String) -> bool:
	if not ip.is_valid_ip_address() or ip.contains(":"):
		return false
	var parts := ip.split(".")
	return ip=="127.0.0.1" or ip.begins_with("192.168.") or ip.begins_with("10.") or (ip.begins_with("172.") and int(parts[1]) in range(16,32))

static func clean(txt: String, limit := SIZE) -> String:
	var out := ""
	for ch in txt.left(limit):
		var code := ch.unicode_at(0)
		if code>=32 and code<127 or code in range(1024,1280) or code in [183,8211,8212,8230]:
			out += ch
	return out.strip_edges()

func send(txt: String) -> void:
	txt = clean(txt)
	if not txt:
		return
	if not link:
		line.emit("Я  ·  "+txt)
	elif not connected:
		line.emit("Подождите подключения")
	elif hosting:
		_broadcast("Хозяин  ·  "+txt)
	else:
		link.set_target_peer(1)
		if link.put_packet(txt.to_utf8_buffer())!=OK:
			line.emit("Сообщение не отправлено")

func _broadcast(txt: String) -> void:
	line.emit(txt)
	link.set_target_peer(0)
	link.put_packet(txt.to_utf8_buffer())

func tick(dt: float) -> void:
	if not link:
		return
	link.poll()
	var status := link.get_connection_status()
	waiting += dt
	if status==MultiplayerPeer.CONNECTION_DISCONNECTED or (not connected and waiting>8):
		close()
		line.emit("Соединение закрыто")
		return
	if status!=MultiplayerPeer.CONNECTION_CONNECTED:
		return
	if not connected:
		connected = true
		line.emit("Вы в канале")
	for i in mini(32,link.get_available_packet_count()):
		var sender := link.get_packet_peer()
		var packet := link.get_packet()
		if packet.size()>512:
			continue
		var txt := packet.get_string_from_utf8()
		if hosting:
			txt = clean(txt)
			var now := Time.get_ticks_msec()
			if txt and now-recent.get(sender,-500)>=350:
				recent[sender] = now
				_broadcast("Страж %04d  ·  "%(sender%10000)+txt)
		elif sender==1:
			line.emit(clean(txt,SIZE+24))
