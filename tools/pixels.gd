extends RefCounted

var img: Image
var rng := RandomNumberGenerator.new()
var colors := {}

func _init(w: int, h: int, seed_value := 139) -> void:
	img = Image.create_empty(w,h,false,Image.FORMAT_RGBA8)
	rng.seed = seed_value

func pick(a: int, b: int) -> int:
	return rng.randi_range(a,b)

func ink(c) -> Color:
	if c is Color:
		return c
	if not colors.has(c):
		colors[c] = Color(c)
	return colors[c]

func dot(x,y,c) -> void:
	var p := Vector2i(roundi(x),roundi(y))
	if p.x >= 0 and p.x < img.get_width() and p.y >= 0 and p.y < img.get_height():
		img.set_pixelv(p,ink(c))

func box(x,y,w,h,c) -> void:
	img.fill_rect(Rect2i(roundi(x),roundi(y),roundi(w),roundi(h)),ink(c))

func line(x,y,x2,y2,c,thick := 1) -> void:
	var n := maxi(1,ceili(maxf(absf(x2-x),absf(y2-y))))
	for i in n+1:
		var t := float(i)/n
		box(lerpf(x,x2,t)-floori(thick*0.5),lerpf(y,y2,t)-floori(thick*0.5),thick,thick,c)

func oval(x,y,w,h,c) -> void:
	w = roundi(w)
	h = roundi(h)
	for j in range(-h,h+1):
		var r := roundi(w * sqrt(1.0-pow(j/(h+0.25),2)))
		box(x-r,y+j,r*2+1,1,c)

func poly(points: Array, c) -> void:
	var top := img.get_height()
	var bottom := 0
	for i in range(1,points.size(),2):
		top = mini(top,floori(points[i]))
		bottom = maxi(bottom,ceili(points[i]))
	for y in range(top,bottom+1):
		var cuts := PackedFloat32Array()
		for i in range(0,points.size(),2):
			var a: float = points[i-1]
			var b: float = points[i+1]
			if (a <= y and b > y) or (b <= y and a > y):
				cuts.append(lerpf(points[i-2],points[i],(y-a)/(b-a)))
		cuts.sort()
		for i in range(0,cuts.size(),2):
			box(cuts[i],y,roundi(cuts[i+1])-roundi(cuts[i])+1,1,c)

func stamp(x,y,rows: Array,palette: Dictionary) -> void:
	for j in rows.size():
		var row: String = rows[j]
		for i in row.length():
			if palette.has(row[i]):
				dot(x+i,y+j,palette[row[i]])

func save(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err := img.save_png(path)
	assert(err == OK,error_string(err))
