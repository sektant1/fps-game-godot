extends Control

const Type = preload("res://src/ui/type.gd")
const ACCENT = Type.MINT
const MUTED = Type.QUIET
const PAPER = Type.PAPER
var inventory
var session: MatchState
var open := false
var dragging := -1
var hover := -1


func setup(bag, match_state):
	inventory = bag
	session = match_state
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	inventory.changed.connect(queue_redraw)
	sync()


func sync():
	visible = session.mode == MatchState.Mode.PLAYING


func factor():
	return minf(1.0, minf(size.x / 740, size.y / (550 if session.raid else 470)))


func row(i: int):
	return Rect2(-330, -131 + i * 78, 660, 72)


func hit(point: Vector2):
	for i in 4:
		if row(i).has_point((point - size / 2) / factor()):
			return i
	return -1


func handle(event: InputEvent):
	if event.is_action_pressed("inventory") or (open and event.is_action_pressed("ui_cancel")):
		open = not open
		inventory.trigger = false
		dragging = -1
		hover = -1
		get_tree().paused = open
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
		sync()
		queue_redraw()
		return true
	inventory.shortcut(event)
	if not open:
		return false
	if event is InputEventMouse:
		hover = hit(event.position)
		queue_redraw()
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if hover == 3:
					inventory.pickup()
				elif hover >= 0 and inventory.slots[hover] >= 0:
					dragging = hover
			elif dragging >= 0:
				if hover == dragging:
					inventory.equip(inventory.slots[hover])
				elif hover == 3:
					inventory.drop(inventory.slots[dragging])
				elif hover >= 0:
					inventory.swap(dragging, hover)
				dragging = -1
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and hover in [0, 1, 2]:
			inventory.drop(inventory.slots[hover])
	return true


func label(x, y, caption, points = 15, tint = PAPER):
	draw_string(
		Type.TITLE if points >= 20 else Type.BODY,
		Vector2(x, y),
		caption,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		points,
		tint
	)


func _draw():
	var active = inventory.active
	var near_id = inventory.nearby
	var nearby = (
		"V    TAKE    /    " + inventory.items[near_id].definition.display_name
		if near_id >= 0
		else ""
	)
	if not open:
		draw_set_transform(Vector2(size.x - 20, size.y - 20), 0, Vector2.ONE * factor())
		var status = "UNARMED"
		if active >= 0:
			var item = inventory.items[active]
			status = (
				"%s     %02d / %02d"
				% [item.definition.display_name, item.ammo, item.definition.capacity]
			)
		if session.raid and active >= 0:
			_raid_readout(inventory.items[active], nearby)
			return
		draw_rect(Rect2(-289, -39, 289, 39), Color("071005ee"))
		label(-276, -14, "TAB", 16, ACCENT)
		label(-222, -13, status, 16)
		if near_id >= 0:
			draw_rect(Rect2(-289, -81, 289, 39), Color("071005ee"))
			label(-276, -55, nearby, 15, ACCENT)
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("020702a9"))
	draw_set_transform(size / 2, 0, Vector2.ONE * factor())
	Type.panel(self, Rect2(-354, -214, 708, 472 if session.raid else 428))
	label(-330, -157, "INVENTORY", 32)
	if session.raid:
		draw_rect(Rect2(-330, 214, 660, 1), Color(ACCENT, .4))
		label(
			-330,
			241,
			"SCRAP   %d        CIRCUITS   %d        MEDS   %d" % session.raid.cargo,
			15,
			ACCENT
		)
	label(191, -160, "TAB   /   CLOSE", 14, ACCENT)
	for i in 3:
		var area = row(i)
		var id = inventory.slots[i]
		var selected = id >= 0 and active == id
		var y = area.position.y
		draw_rect(area, Color("294625") if hover == i or i == dragging else Color("122511"))
		if selected:
			draw_rect(Rect2(-330, y, 4, 72), ACCENT)
		label(-307, y + 45, "0%d" % (i + 1), 25, ACCENT if selected else MUTED)
		if id < 0:
			label(-241, y + 42, "EMPTY", 16, MUTED)
			continue
		var item = inventory.items[id]
		var spec = item.definition
		Type.weapon_icon(self, Vector2(-113, y + 21), id, ACCENT if selected else MUTED)
		label(-241, y + 32, spec.display_name.to_upper(), 21)
		label(-241, y + 55, item.fire_mode + "   /   " + spec.ammunition.caliber, 16, MUTED)
		if selected:
			label(3, y + 42, "EQUIPPED", 16, ACCENT)
		if session.raid:
			label(151, y + 29, "MAG %02d   + %d" % [item.magazine_rounds, int(item.chambered)], 16)
			label(3, y + 59, "Spare   %02d   %02d" % item.spares, 16, MUTED)
			label(
				151, y + 62, "Loose   %02d" % inventory.loose.get(spec.ammunition.id, 0), 16, MUTED
			)
		else:
			label(151, y + 34, "%02d   /   %02d" % [item.ammo, spec.capacity], 19)
		Type.meter(self, Rect2(151, y + 39, 152, 5), item.magazine_rounds, spec.capacity)
	draw_rect(row(3), Color("293e21") if hover == 3 else Color("0c1c0d"))
	label(
		-307,
		145,
		"DROP HERE" if dragging >= 0 else (nearby if near_id >= 0 else "GROUND    /    EMPTY"),
		16,
		ACCENT if near_id >= 0 or dragging >= 0 else MUTED
	)
	label(
		-330,
		200,
		"CLICK   Equip          DRAG   Move          RIGHT CLICK   Drop          1 – 3   Select",
		14,
		MUTED
	)


func _raid_readout(item: Weapon, nearby: String):
	var spec = item.definition
	var loose = inventory.loose.get(spec.ammunition.id, 0)
	Type.panel(self, Rect2(-336, -103, 336, 103))
	Type.meter(self, Rect2(-320, -39, 304, 5), item.magazine_rounds, spec.capacity)
	label(-320, -76, spec.display_name.to_upper(), 20)
	label(-138, -77, spec.ammunition.caliber, 14, MUTED)
	label(-64, -77, item.fire_mode, 14, ACCENT)
	var info = (
		"MAG %02d + %d   SPARE %02d  %02d   LOOSE %02d"
		% [item.magazine_rounds, int(item.chambered), item.spares[0], item.spares[1], loose]
	)
	draw_string(Type.DATA, Vector2(-320, -48), info, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, PAPER)
	var action = "TAB   Gear     P   Pack ammo"
	if spec.automatic:
		action += "     B   Fire mode"
	if inventory.packing:
		action = "Packing magazine    ·    P to stop"
	elif item.reload_time > 0:
		action = "Reloading" if not item.empty_reload else "Reloading empty weapon"
	elif item.ammo == 0:
		action = (
			"R   Reload"
			if item.spares.max() > 0
			else ("P   Pack spare" if loose > 0 else "Out of ammunition")
		)
	label(-320, -17, action, 15, ACCENT if item.ammo > 0 else Color("ffb471"))
	if nearby:
		draw_rect(Rect2(-336, -147, 336, 39), Type.PANEL)
		label(-320, -122, nearby, 15, ACCENT)
