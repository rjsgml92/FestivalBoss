extends SceneTree
## Original hand-pixeled animation cels. Run explicitly to rebuild the editable sources.
const ROOT := "res://assets/sprites/"
const PALETTE := {
	"K":"101028","N":"232041","D":"373564","B":"52568b","L":"8493ce",
	"S":"b4d5f8","I":"e0f7ff","W":"fffdf0","p":"b55658","s":"f39871","f":"ffdbab",
	"t":"085473","a":"00889c","v":"0bc9cc","c":"55ffe4","z":"bdfff5",
	"h":"834136","r":"d57129","g":"ffb634","Y":"ffed83",
	"u":"372876","b":"3752bd","e":"4786ec","j":"cc3156"
}
const HAIR := [
	".............KK....KKK",
	"..........KKKIK.KKKIK",
	".......KKKWSIIKKIIISKKKKK",
	".....KKWWWWWWWWWWWWWWIIK",
	"....KIIWWWWWISWWWWWIISKK",
	"..KKIIIWWWIIWWIWWWWIIIISK",
	"KKWWIIWWIIWWWWIWWWWWSIIISK",
	".KSIWWIISWWWIIISWWIISIWWIIK",
	".KLIWSLIWWIISWWLSIIWISIWIK",
	"KSSSLSIWWISBIWISKSSIISSIIK",
	"KLSLSIWWSSBWWISKDKLSSIILSK",
	".KLLSWSSLBWSSKDDDKLSLLKLK",
	".KBLSSLKBSLLKpppppKKDKpKK",
	"KBBLSLBKKKBKssfffsssfffpK",
	"KDBBLBssKKsfffffffffffsK",
	".KBDLBsfKfffffffffffffsK",
	"..KNLBssKfffffffffffffsK",
	"..KDBDKpKssffffffffffsK",
	".KKNDNBKKssfffffffffsK",
	"....KNDBKppssssssssK",
	"......KKKKKpppppKKK",
]
const BACK := [
	"KKLSSIWWISBIWISKSSIIILSIK",
	"KLBLSIWSLBSWSSKBSSIISLLK",
	"KBBLSISLBSSISBISILSLBSLK",
	".KBLSLKBSSLSBLLSLLBBLBLK",
	"KKBLBBLSLLLBLBBLBBBDLDDK",
	"KBLDKLLBBDDLBDDBBDDLBDK",
	"KDNDLBDBDDDBDDDDKDBBDK",
	".KKDBDNNBDNKNDBNKDNDK",
	"..KDDNNNKDNNKNNKKNKK",
	".KKKNNKKKNNKKKKKKK",
	"....KKK..KKK",
	"..........K",
]
const COAT := [
	".....KKKKKKKKKKK",
	"....KLLBIDDDDLSSK",
	"...KBBNDIWIINNDBBK",
	"..KLBKNKBYIKNKKNBK",
	"..KDNKNNKSKNNKKKDK",
	"..KNKDBNKSKgNDKKKK",
	"..KKKDNKKWKNNDBK",
	"...KBDKKKggKKKDK",
	"..KBDKSIKKKKgKNBK",
	".KLBKSIBK..KDKKLK",
	"KLKKIIKK....KSKKK",
	"KKSILK.......KK",
	"KSILK",
	"KKKK"
]
const COAT_BACK := [
	".....KKKKKKKKKKK",
	"....KLLBBBBBBLLLK",
	"...KBBBDNKKNNDBBBK",
	"..KLBKNNKYYKNNKNBK",
	"..KDNKNKgccgKNKKDK",
	"..KNKBDNKvvKNDKKKK",
	"..KKKBDDNKKNDDBK",
	"...KBDKKKKKKKKDK",
	"..KBDKSIBNNNSKNBK",
	".KLBKSIBKNNKDKKLK",
	"KLKKIIKK.KKKISKLK",
	"KKIILK....KKKSKK",
	"KSILK.......KKK",
	"KKKK"
]
const BOOT := [
	".KKKKKK",
	".KBDDNK",
	".KNNNNK",
	".KKggKK",
	".KDDDNK",
	".KNNKNKK",
	"KDDNNNLBK",
	"KcSSSSIIK",
	".KKKKKKK"
]
const COLLAR := [
	".KKKKKKKKKKKKKKKK",
	"KzcvvaaacccccvvazK",
	"KavczccccvvvvaatK",
	".KtatavvvaaaattK",
	"..KtttttvvtttKK",
	"...KKKKKttKKK",
	"........KK"
]
var layers: Array[Image]
var palette: Dictionary

func blank(size: Vector2i, count: int) -> void:
	layers.clear()
	for i in count:
		layers.append(Image.create_empty(size.x,size.y,false,Image.FORMAT_RGBA8))

func ink(layer: int, x: int, y: int, rows: Array) -> void:
	var image := layers[layer]
	for i in rows.size():
		for k in rows[i].length():
			var ch: String = rows[i][k]
			if ch != "." and k+x >= 0 and k+x < image.get_width() and y+i < image.get_height():
				image.set_pixel(x+k,y+i,palette[ch])

func student(row: int, pose: int) -> Array:
	blank(Vector2i(48,48),4)
	# Pose 10 kneels on one knee, a hand on the front knee, ready to stand up.
	var dip: int = [0,1,0,1,2,3,1,2,0,4,6][pose]
	var lean: int = [0,0,1,1,3,4,-1,-2,-3,5,1][pose]
	var stride: int = [0,0,3,-2,3,4,1,2,-3,6,4][pose]
	var x := 24 + lean
	# Short school tie and the small bag behind the near shoulder.
	if row != 0:
		ink(0,x-13,25+dip,["..KKKKKK",".KNBBBNK","KNBDDDNK","KBDDNNNK","KDDDNNK","KNDDNNK",".KKKKK"])
	ink(1,16-stride,35-(2 if pose in [2,5,8] else 0),BOOT)
	if pose == 10:
		# The other shin rests on the floor: only the knee shows under the coat.
		ink(1,25+stride,39,[".KKKKK","KDBBDNK","KNDDNNK",".KKKKK"])
	else:
		ink(1,25+stride,35-(2 if pose in [3,9] else 0),BOOT)
	ink(1,x-10,24+dip,COAT_BACK if row==2 else COAT)
	ink(1,x-11,30+dip,[".KKKKK","KgggYK","KNNDBK","KNNNNK",".KKKK"])
	ink(1,x+5,29+dip,["KKKKKK","KBLBBK","KNNDDK","KgggYK","KNNDBK",".KKKK"])
	if pose == 8:
		ink(1,x-13,28,[".KKKKK","KBBBDDK","KSSDKK",".KKKK"])
	elif pose == 9:
		ink(1,x+9,31,["KKKKKK","KBBBBDK","KSSSKK",".KKKK"])
	var left := x - 13 + (1 if row==1 else 0)
	var hair_colors := {"I":"B","W":"L","S":"D","L":"N","B":"N","D":"K"}
	var hair := HAIR.map(func(line: String):
		var shaded := ""
		for character in line:
			shaded += hair_colors.get(character,character)
		return shaded)
	ink(2,left,4+dip,hair)
	if row==2:
		ink(2,left,13+dip,BACK.map(func(line: String): return line.replace("I","D").replace("S","D").replace("W","B").replace("L","N")))
		# Hair spikes, rim and the back of the two enamel clasps.
		ink(2,left+18,13+dip,["DNNNDDNK","DNNNDNK","DNNNNDK","NDDDDNK","NNNDNKK","NDNDNK","DDNNK","NKNNK","KKKK","KKK","KK","K"])
	else:
		var eye := ["KKKK","KWBK","KbvK","KccK",".KK."] if pose != 7 else ["....","K...","KKKK","...."]
		ink(2,left+(16 if row==1 else 11),17+dip,eye)
		if row==0:
			ink(2,left+21,17+dip,eye)
		else:
			ink(2,left+9,16+dip,["LBBK","BBDK","DBDK","BDK","NK"])
		ink(2,left+(21 if row==1 else 17),22+dip,["pp"])
	ink(3,x-9,23+dip,COLLAR.map(func(line: String): return line.replace("z","I").replace("c","L").replace("v","B").replace("a","D").replace("t","N")))
	if row != 2:
		ink(3,x+1,25+dip,[".IjI","..j.","..j.","..K."])
	return layers.duplicate()

## Knocked flat on the back: the dazed front cel turned a quarter, head toward +x,
## settled on the floor line under the foot point (24, 44).
func lying() -> Array:
	var turned: Array[Image] = []
	var box := Rect2i()
	for cel: Image in student(0,7):
		var r: Image = cel.duplicate()
		r.rotate_90(CLOCKWISE)
		turned.append(r)
		var used := r.get_used_rect()
		if used.has_area():
			box = used if not box.has_area() else box.merge(used)
	var shift := Vector2i(24 - box.get_center().x, 45 - box.end.y)
	var out := []
	for r in turned:
		var moved := Image.create_empty(48,48,false,Image.FORMAT_RGBA8)
		moved.blit_rect(r,Rect2i(Vector2i.ZERO,r.get_size()),shift)
		out.append(moved)
	return out

## Second struggle cel: head and shoulders one pixel higher. Swapping A and B trembles.
func lying_raised() -> Array:
	var out := []
	for cel: Image in lying():
		var raised := Image.create_empty(48,48,false,Image.FORMAT_RGBA8)
		for y in 48:
			for x in 48:
				var c := cel.get_pixel(x,y)
				if c.a > 0.0:
					raised.set_pixel(x, y - (1 if x >= 24 and y > 0 else 0), c)
		out.append(raised)
	return out

## Toppling: the dazed cel sheared row by row, head toward +x like the lying cels,
## then centred on the foot point so nothing leaves the 48 px cel.
func toppling() -> Array:
	var wide: Array[Image] = []
	var box := Rect2i()
	for cel: Image in student(0,7):
		var tipped := Image.create_empty(96,48,false,Image.FORMAT_RGBA8)
		for y in 48:
			var shift := 24 + roundi((44 - y) * 0.4)
			for x in 48:
				var c := cel.get_pixel(x,y)
				if c.a > 0.0:
					tipped.set_pixel(x + shift, y, c)
		wide.append(tipped)
		var used := tipped.get_used_rect()
		if used.has_area():
			box = used if not box.has_area() else box.merge(used)
	var out := []
	for tipped in wide:
		var cel := Image.create_empty(48,48,false,Image.FORMAT_RGBA8)
		cel.blit_rect(tipped,Rect2i(box.get_center().x - 24,0,48,48),Vector2i.ZERO)
		out.append(cel)
	return out

func sword() -> Array:
	blank(Vector2i(64,23),3)
	# Spine and two bevels. The grip pivot is (8, 11), tip (63, 11).
	for i in range(14,64):
		var n := mini(4,1+(63-i)/4)
		if i < 23: n -= 1
		if i == 63: n = 0
		for j in range(-n,n+1):
			var shade := "K"
			if absi(j)<n:
				if j<0: shade = "W" if j==-n+1 else ("I" if j<-2 else "S")
				if j==0: shade = "L" if i>26 else "D"
				if j>0: shade = "I" if j==n-1 else "B"
				if n>3 and j==-1: shade="t"
				if n>3 and i+j in [32,33,36,49,50]: shade="W" if j<0 else "I"
			layers[0].set_pixel(i,11+j,palette[shade])
	ink(1,0,9,[".KKKKKKKKKKKKKK","KLDNNDNDNDNDDDK","KBDDDDDDDDDNNNK",".KKKKKKKKKKKKKK"])
	ink(1,12,7,[".KKK","KLDK","KBDK","KBDK","KBDK","KBDK","KNDK",".KKK"])
	ink(2,21,10,["SS.L..S","..S.L.S"])
	return layers.duplicate()

func word(value: int, length: int = 2) -> PackedByteArray:
	var data := PackedByteArray()
	for i in length:
		data.append((value >> (8*i)) & 255)
	return data

func chunk(code: int, payload: PackedByteArray) -> PackedByteArray:
	return word(payload.size()+6,4)+word(code)+payload

func export_cels(key: String, frames: Array, columns: int, names: Array) -> void:
	var size: Vector2i = frames[0][0].get_size()
	var sheet := Image.create_empty(size.x*columns, size.y*(frames.size()/columns),false,Image.FORMAT_RGBA8)
	var data := PackedByteArray()
	for i in frames.size():
		var chunks := PackedByteArray()
		var count := names.size()
		if i == 0:
			for item: String in names:
				var label := item.to_utf8_buffer()
				var meta := word(3)+word(0,10)+word(255,4)+word(label.size())+label
				chunks.append_array(chunk(0x2004,meta))
			count *= 2
		for j in names.size():
			var cel: Image = frames[i][j]
			var origin := Vector2i(i%columns,i/columns)*size
			sheet.blend_rect(cel,Rect2i(Vector2i.ZERO,size),origin)
			var info := word(j)+word(0,4)+word(255,1)+word(2)+word(0,7)+word(size.x)+word(size.y)
			chunks.append_array(chunk(0x2005,info+cel.get_data().compress(FileAccess.COMPRESSION_DEFLATE)))
		var head := word(chunks.size()+16,4)+word(0xf1fa)+word(count)+word(100)+word(0)+word(count,4)
		data.append_array(head+chunks)
	var header := word(128+data.size(),4)+word(0xa5e0)+word(frames.size())+word(size.x)+word(size.y)+word(32)+word(1,4)+word(100)
	header.resize(128)
	header[34] = 1
	header[35] = 1
	var out := FileAccess.open(ROOT+key+".aseprite",FileAccess.WRITE)
	out.store_buffer(header+data)
	out.close()
	if sheet.save_png(ROOT+key+".png") != OK:
		push_error("Failed to save "+key)
	print("Drew ",key," ",sheet.get_size()," frames ",frames.size())

func _initialize() -> void:
	for token in PALETTE:
		palette[token] = Color(PALETTE[token])
	var frames := []
	for row in 3:
		for pose in 14:
			match pose:
				11: frames.append(lying())
				12: frames.append(lying_raised())
				13: frames.append(toppling())
				_: frames.append(student(row,pose))
	export_cels("duelist",frames,14,["School bag","Uniform & shoes","Hair","Collar & tie"])
	export_cels("prism_edge",[sword()],1,["Steel edge","Grip & guard","Etching"])
	quit()
