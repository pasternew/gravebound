extends SceneTree

func _initialize() -> void:
	for file in ["crypt_minis","wood_minis","wild_minis","sovereigns"]:
		if OS.get_cmdline_user_args() and not file in OS.get_cmdline_user_args():
			continue
		var source := load("res://tools/"+file+".gd")
		if not source or not source.can_instantiate():
			quit(1)
			return
		source.new().bake(file,13 if file=="sovereigns" else 10,file=="sovereigns")
	quit()
