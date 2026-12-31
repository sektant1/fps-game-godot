extends RefCounted

const TITLE = preload("res://art/type/Rajdhani-Bold.ttf")
const BODY = preload("res://art/type/Rajdhani-SemiBold.ttf")
const DATA = preload("res://art/type/FiraCode-Medium.ttf")
const PAPER = Color("dcffd1")
const QUIET = Color("9abb96")
const MINT = Color("9aff72")
const PANEL = Color("061008f7")


static func panel(canvas: CanvasItem, area: Rect2):
	canvas.draw_rect(area, PANEL)
	for y in range(2, int(area.size.y), 4):
		canvas.draw_rect(
			Rect2(area.position + Vector2(0, y), Vector2(area.size.x, 1)), Color(MINT, 0.036)
		)
	canvas.draw_rect(area, Color(MINT, .32), false)
	for side in [0, 1]:
		var p = area.position if side == 0 else area.end
		var direction = 1 if side == 0 else -1
		canvas.draw_line(p, p + Vector2(16 * direction, 0), MINT, 2)
		canvas.draw_line(p, p + Vector2(0, 12 * direction), MINT, 2)


static func meter(canvas: CanvasItem, area: Rect2, count: int, capacity: int):
	var step = area.size.x / capacity
	var ink = MINT if count * 4 > capacity else Color("ffbe69")
	for i in capacity:
		var start = roundf(step * i)
		var width = maxf(1, roundf(step * (i + 1)) - start - 1)
		canvas.draw_rect(
			Rect2(area.position + Vector2(start, 0), Vector2(width, area.size.y)),
			ink if i < count else Color("324830")
		)


static func weapon_icon(canvas: CanvasItem, origin: Vector2, id: int, ink: Color):
	var shapes = [
		[
			"        ##    ##",
			"        ########",
			"          #  #",
			" ####   ##############         ##",
			" ###############################",
			" ####  ###  #########",
			" #     # ##  ##    #",
			"      ##          # #",
			"                 #   #"
		],
		[
			"            ####",
			"             ##     #",
			"         ############",
			"   ##################  ##",
			"   #    #################",
			"   #   ####   #######",
			"   ####  ## ### ##",
			"        ##      ##",
			"        ##      ##",
			"                ##"
		],
		[
			"          #         #",
			"          ###########",
			"          ###########",
			"          ###########",
			"           ### # #",
			"          #######",
			"          ###",
			"         ####",
			"         ####"
		]
	]
	var y = 0
	for row in shapes[id]:
		for x in row.length():
			if row[x] == "#":
				canvas.draw_rect(Rect2(origin + Vector2(x * 3, y), Vector2(3, 3)), ink)
		y += 3
