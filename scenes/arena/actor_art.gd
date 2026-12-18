class_name ActorArt
extends RefCounted

const PALETTE := {
	"#": Color("10162d"), "b": Color("243557"), "B": Color("425e84"),
	"w": Color("fff6e0"), "s": Color("b4ccdf"), "h": Color("ffe1ae"),
	"r": Color("da8668"), "t": Color("24c4be"), "T": Color("81ffe2"),
	"g": Color("ff9d49"), "G": Color("ffe473"), "p": Color("bfc1e2")
}
const STUDENT := [
	"     ####     ",
	"   ##BBbb##   ",
	"  #BbBBbbbb#  ",
	"  #bbbbbb#b#  ",
	"  #bb#bb#hh#  ",
	"  ##hhh#h#h#  ",
	"  #rhh#hh#h#  ",
	"   ##rhhhh#   ",
	"  #TTttttt##  ",
	" #tt#TTTt#t#  ",
	" #bt#bbbt#hh# ",
	" #bh#bBbb###  ",
	"  ##bb#bb#    ",
	"   #bb#bb#    ",
	"   #ww#ww#    ",
	"   #######    "
]
const TEACHER := [
	"       ##          ",
	"    ####b######    ",
	"   #BBbbbBBbbB#    ",
	"  #BBbbbbbbbbb##   ",
	"  #bbbb#bb#bbbb#   ",
	"  #bb#hh##hh#bb#   ",
	"  #b##########b#   ",
	"  #b#GGG##GGG#b#   ",
	"  #r#ggg##ggg#r#   ",
	"   #h###hh###h#    ",
	"    #rhhhhhhr#     ",
	"   ##w#rrr#w##     ",
	"  #www#bgb#www#    ",
	"  #wsww#g#wwsw#    ",
	" #sw#sw#g#ws#ws#   ",
	" #ww#sw#b#ws####   ",
	" #hh#ww#b#w#bTTb#  ",
	"  ###sw#b#w#bbbb#  ",
	"   #sww#b#w#bbbb#  ",
	"   #ww#bbb#w####   ",
	"   ###bb#bb###     ",
	"     #bb#bb#       ",
	"    #BBb#bBB#      ",
	"    #########      "
]


static func sprite(canvas: Node2D, rows: Array, bounce: int, flash: bool) -> void:
	var origin := Vector2(-rows[0].length(), -rows.size() * 2 - bounce)
	for y in rows.size():
		for x in rows[y].length():
			var key: String = rows[y][x]
			if key != " ":
				var color: Color = Color("ff837b") if flash and key != "#" else PALETTE[key]
				canvas.draw_rect(Rect2(origin + Vector2(x, y) * 2, Vector2(2, 2)), color)


static func shadow(canvas: Node2D, width: int) -> void:
	canvas.draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.32))
	canvas.draw_circle(Vector2.ZERO, width, Color("080e24aa"))
	canvas.draw_set_transform(Vector2.ZERO)


static func student(canvas: Node2D, bounce: int, flash: bool) -> void:
	shadow(canvas, 14)
	sprite(canvas, STUDENT, bounce, flash)
	canvas.draw_line(Vector2(-8, 2), Vector2(8, 2), Color("68ffde"), 2)


static func teacher(canvas: Node2D, open: bool, flash: bool) -> void:
	shadow(canvas, 20)
	sprite(canvas, TEACHER, -3 if open else 0, flash)
	if open:
		for x in [-21, 21]:
			canvas.draw_line(Vector2(x, -24), Vector2(x, -15), Color("ffec74"), 3)
			canvas.draw_rect(Rect2(x - 1, -12, 3, 3), Color("ffec74"))
