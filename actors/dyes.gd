extends RefCounted

# Hood shadow, folds, facing and highlights. Separate ramps keep pale cloth readable.
const NAMES := ["Янтарь","Лагуна","Аметист","Рубин","Мох","Иней"]
const RAMP := [
	["562934","813835","b85b35","e49848","ffcf78","fff0ac"],
	["132637","154359","167079","21b3ab","72f4d0","bafff8"],
	["2a183d","452360","723892","a371df","ddb4ff","fff0ff"],
	["3a172c","651936","ac2947","e44855","ff9082","ffdbb0"],
	["152a32","254136","427345","7eaa46","c9e177","fff8bd"],
	["233155","32507a","4881ba","86bbdc","c1eeff","ffffff"]
]
const EYES := [["ff9344","fff783"],["32cfbf","adfff5"],["c457ee","ffc8ff"],["fa2c55","ffd5ad"]]
const PLAIN := ["544458","827075","b59584","e8c99a","fff0c2","d47544"]
const CLOTH := ["74443e","b77a4a","ffce80","c48a51"]

static func palette(dye: int, eyes: int) -> Dictionary:
	var result := {}
	if dye:
		for shades in [RAMP[0],PLAIN,CLOTH]:
			for i in shades.size():
				var step: int = [1,2,4,3][i] if shades==CLOTH else i
				result[Color(shades[i]).to_abgr32()] = Color(RAMP[dye][step]).to_abgr32()
	if eyes:
		for i in 2:
			result[Color(EYES[0][i]).to_abgr32()] = Color(EYES[eyes][i]).to_abgr32()
	return result

static func tint(img: Image, colors: Dictionary) -> Image:
	if colors.is_empty():
		return img
	var bytes := img.get_data()
	var bounds := img.get_used_rect()
	for y in range(bounds.position.y,bounds.end.y):
		var start := (y*img.get_width()+bounds.position.x)*4
		for i in range(start,start+bounds.size.x*4,4):
			if bytes[i+3]:
				var key := bytes.decode_u32(i)
				if colors.has(key):
					bytes.encode_u32(i,colors[key])
	img.set_data(img.get_width(),img.get_height(),false,Image.FORMAT_RGBA8,bytes)
	return img
