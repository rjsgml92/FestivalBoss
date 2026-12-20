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
	var dip: int = [0,1,0,1,2,3,1,2][pose]
	var lean: int = [0,0,1,1,3,4,-1,-2][pose]
	var stride: int = [0,0,3,-2,3,4,1,2][pose]
	var x := 24 + lean
	# Two independently waving scarf ends on the far shoulder.
	for i in 22:
		var y := 25 + dip + roundi(2.5*sin(i*0.27+float(pose)*1.6)) + (0 if pose in [2,3,4,5] else i/5)
		ink(0,x-4-i,y+5,["K","a","t","K"] if i < 14 else ["K","a","K"])
	for i in 24:
		var y := 22 + dip + roundi(2.0*sin(i*0.31+float(pose)*1.6)) - (i/5 if pose in [2,3,4,5] else 0)
		ink(0,x-4-i,y,["K","c","v","a","t","K"] if i<18 else ["K","c","v","K"])
	ink(1,16-stride,35-(2 if pose in [2,5] else 0),BOOT)
	ink(1,25+stride,35-(2 if pose==3 else 0),BOOT)
	ink(1,x-10,24+dip,COAT_BACK if row==2 else COAT)
	ink(1,x-11,30+dip,[".KKKKK","KgggYK","KNNDBK","KNNNNK",".KKKK"])
	ink(1,x+5,29+dip,["KKKKKK","KBLBBK","KNNDDK","KgggYK","KNNDBK",".KKKK"])
	var left := x - 13 + (1 if row==1 else 0)
	ink(2,left,4+dip,HAIR)
	if row==2:
		ink(2,left,13+dip,BACK)
		# Hair spikes, rim and the back of the two enamel clasps.
		ink(2,left+18,13+dip,["ISSLBBLK","SSLLDBK","SLBBBDK","LBBBDNK","BBBDNKK","BDNDNK","DDNNK","NKNNK","KKKK","KKK","KK","K"])
		ink(2,left+3,15+dip,["KYYK","KggrK",".KrggK","..KKYK"])
	else:
		var eye := ["KKKK","KWBK","KbvK","KccK",".KK."] if pose != 7 else ["....","K...","KKKK","...."]
		ink(2,left+(16 if row==1 else 11),17+dip,eye)
		if row==0:
			ink(2,left+21,17+dip,eye)
		else:
			ink(2,left+9,16+dip,["LBBK","BBDK","DBDK","BDK","NK"])
		ink(2,left+4,15+dip,["KYYK","KggrK",".KrggK","..KKYK"])
		ink(2,left+5,20+dip,["KcK","KvK",".K"])
		ink(2,left+(21 if row==1 else 17),22+dip,["pp"])
	ink(3,x-9,23+dip,COLLAR)
	ink(3,x-8,24+dip,[".KKK.","KYggK","KgzrK",".KrK.","..K.."])
	return layers.duplicate()

func sword() -> Array:
	blank(Vector2i(64,23),3)
	# Spine and two bevels. The grip pivot is (8, 11), tip (63, 11).
	for i in range(14,64):
		var n := mini(6,1+(63-i)/3)
		if i < 23: n -= 1
		if i == 63: n = 0
		for j in range(-n,n+1):
			var shade := "K"
			if absi(j)<n:
				if j<0: shade = "W" if j==-n+1 else ("I" if j<-2 else "S")
				if j==0: shade = "c" if i>26 else "v"
				if j>0: shade = "c" if j==n-1 else ("b" if j<=2 else "e")
				if n>3 and j==-1: shade="t"
				if n>3 and i+j in [32,33,36,49,50]: shade="W" if j<0 else "I"
			layers[0].set_pixel(i,11+j,palette[shade])
	ink(0,18,8,["..KKKKK","KKgYYggKKK","KrrrrrrgggKK","KtvzzzzvttttKK","KttttttKKKKK","KKgggKK","..KKKK"])
	ink(1,0,8,["..KKK........KKKK",".KYggKKKKKKKKKggK","KYcYhBDBDBDBDrYgK","KgvghNDNDNDNNrgYK",".KrhKKKKKKKKKKrrK","..KK..........KK"])
	for top in [true,false]:
		var wing := ["..........KK",".......KKKYK","....KKKYWgK","..KKYWWggK","KKYggggrK","KgggrrKK","KrrhKK","KKhKK"]
		if not top: wing.reverse()
		ink(1,11,0 if top else 15,wing)
	ink(2,11,5,["....KKK","...KYYgK","..KYgggrK",".KggKKKggK","KYgKczvKrgK","KgrKzWcKrgK","KgrKvcvKrgK",".KrKavaKrK","..KrKKKrK","...KgggK","....KrK",".....K"])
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
		for pose in 8:
			frames.append(student(row,pose))
	export_cels("duelist",frames,8,["Ribbon","Coat & boots","Silver hair","Scarf"])
	export_cels("prism_edge",[sword()],1,["Facets","Wing guard","Turquoise"])
	quit()
