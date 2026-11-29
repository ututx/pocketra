

class_name ControlGroups
extends Control

signal group_selected(index: int, count: int)
signal group_focused(index: int)
signal group_assigned(index: int, count: int)

const SLOTS := 5
const LONG_PRESS := 0.35
const DOUBLE_TAP := 0.3

var world: ProtoWorld
var groups: Array = []
var slot_h := 44.0
var slot_w := 44.0


var step := 44.0
var _press_slot := -1
var _press_time := 0.0
var _press_pos := Vector2.ZERO
var _assigned := false
var _last_tap_slot := -1
var _last_tap_time := -10.0
var _icons := {}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for _i in SLOTS:
		groups.append([])


	layout_slots(0.0)


func layout_slots(max_height: float) -> void:
	slot_h = Dp.px(HudTheme.GROUP_BTN_H_DP)
	slot_w = Dp.px(HudTheme.GROUP_BTN_W_DP)
	var gap := Dp.px(HudTheme.GROUP_GAP_DP)
	step = maxf(slot_h + gap, HudTheme.min_touch_px())
	if max_height > 0.0:
		step = clampf(max_height / float(SLOTS), slot_h + gap, step)
	var w := maxf(slot_w, HudTheme.min_touch_px())
	size = Vector2(w, step * SLOTS)


	set_meta("hit_pad", Vector2((w - slot_w) / 2.0, (step - slot_h) / 2.0))


func _slot_at(p: Vector2) -> int:
	if p.x < 0 or p.x > size.x or p.y < 0:
		return -1
	var i := int(p.y / step)
	if i < 0 or i >= SLOTS:
		return -1
	return i


func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_press_slot = _slot_at(e.position)
			_press_time = Time.get_ticks_msec() / 1000.0
			_press_pos = e.position
			_assigned = false
			if _press_slot >= 0:
				accept_event()
		else:
			var slot := _press_slot
			_press_slot = -1
			if slot < 0 or _assigned:
				return
			var now := Time.get_ticks_msec() / 1000.0
			if slot == _last_tap_slot and now - _last_tap_time < DOUBLE_TAP:
				_last_tap_slot = -1
				if not groups[slot].is_empty():
					world.select_units(groups[slot])
					group_focused.emit(slot)
			else:
				_last_tap_slot = slot
				_last_tap_time = now
				group_selected.emit(slot, world.select_units(groups[slot]))
			accept_event()
	elif e is InputEventScreenDrag and _press_slot >= 0:
		if e.position.distance_to(_press_pos) > Dp.px(12):
			_press_slot = -1


func _process(_delta: float) -> void:
	if _press_slot >= 0 and not _assigned and Time.get_ticks_msec() / 1000.0 - _press_time >= LONG_PRESS:
		_assigned = true

		assign(_press_slot)

	for g in groups:
		for i in range(g.size() - 1, -1, -1):
			if not g[i].alive:
				g.remove_at(i)
	queue_redraw()


func _draw() -> void:
	var font := HudTheme.font()

	var fs := int(Dp.px(12))


	for i in SLOTS:
		var r := Rect2((size.x - slot_w) / 2.0, i * step + (step - slot_h) / 2.0, slot_w, slot_h)
		var n: int = groups[i].size()
		var pressed := i == _press_slot
		var occupied := n > 0


		var tint := Color(1.0, 1.0, 1.0, 1.0)
		if pressed:
			tint = Color(1.2, 1.12, 0.85, 1.0)
		elif not occupied:
			tint = Color(0.55, 0.55, 0.52, 0.85)
		HudTheme.draw_plate(self, r, tint)
		if occupied or pressed:
			draw_rect(r.grow(-1.0), HudTheme.GOLD, false, maxf(1.0, Dp.px(2.0)))

		var tc := HudTheme.GOLD if (pressed or occupied) else HudTheme.BORDER_DIM
		var label := str(i + 1)
		if n > 0:

			var icon := _icon_for(groups[i][0].type)
			if icon != null:
				var ir := Rect2(r.position + Vector2(2, 2), r.size - Vector2(4, 4))
				draw_texture_rect(icon, ir, false, Color(0.6, 0.75, 1.0) if not pressed else Color(1, 1, 0.8))
			# 中文时用深色条盖住图标上烘焙的英文名，改画中文名 + 数量；
			# 英文/德文沿用图标自带的烘焙文字
			if Lang.is_zh() and FileAccess.file_exists("res://i18n/cameos_zh/%s.png" % str(groups[i][0].type + "icon")):
				# 图标本身已带中文名，只标数量
				var small1 := int(maxf(8.0, Dp.px(8)))
				var cnt1 := "×%d" % n
				var w1 := font.get_string_size(cnt1, HORIZONTAL_ALIGNMENT_LEFT, -1, small1).x
				draw_rect(Rect2(r.position.x + (r.size.x - w1) / 2.0 - Dp.px(2), r.end.y - small1 - Dp.px(4),
						w1 + Dp.px(4), small1 + Dp.px(3)), Color(0, 0, 0, 0.85), true)
				draw_string(font, Vector2(r.position.x + (r.size.x - w1) / 2.0, r.end.y - Dp.px(3)),
						cnt1, HORIZONTAL_ALIGNMENT_LEFT, -1, small1, HudTheme.TEXT)
			elif Lang.is_zh():
				# 中文：深色条盖住图标上烘焙的英文名，改画中文名 + 数量
				var strip_h := Dp.px(11)
				var strip := Rect2(r.position.x, r.end.y - strip_h, r.size.x, strip_h)
				var uname := Names.of_key(str(groups[i][0].type), str(groups[i][0].type))
				HudTheme.draw_nameplate(self, strip, "%s ×%d" % [uname, n], 8.0)
			else:
				# 英文/德文：沿用图标自带的烘焙文字，只标数量
				var small0 := int(maxf(8.0, Dp.px(8)))
				var cnt0 := "×%d" % n
				var w0 := font.get_string_size(cnt0, HORIZONTAL_ALIGNMENT_LEFT, -1, small0).x
				draw_string(font, Vector2(r.position.x + (r.size.x - w0) / 2.0, r.end.y - Dp.px(3)),
						cnt0, HORIZONTAL_ALIGNMENT_LEFT, -1, small0, HudTheme.TEXT)
		else:
			var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
			draw_string(font, Vector2(r.position.x + (r.size.x - tw) / 2.0, r.position.y + r.size.y / 2.0 + fs / 2.5), label,
					HORIZONTAL_ALIGNMENT_LEFT, -1, fs, tc)


func select(i: int) -> void:
	if i < 0 or i >= SLOTS:
		return
	group_selected.emit(i, world.select_units(groups[i]))


func focus(i: int) -> void:
	if i < 0 or i >= SLOTS or groups[i].is_empty():
		return
	world.select_units(groups[i])
	group_focused.emit(i)


func assign(i: int) -> void:
	if i < 0 or i >= SLOTS:
		return
	var list: Array = groups[i].duplicate() if world.additive_select else []
	for u in world.selection:
		if u.alive and not world.types[u.type].get("building", false) and not list.has(u):
			list.append(u)
	groups[i] = list
	group_assigned.emit(i, list.size())


func group_of(u) -> int:
	for i in SLOTS:
		if groups[i].has(u):
			return i
	return -1


func _icon_for(type: String) -> ImageTexture:
	if _icons.has(type):
		return _icons[type]
	var atlas := world.atlas()
	var tex: ImageTexture = null
	if atlas != null and atlas.sprite_frame_count.has(type + "icon"):
		tex = atlas.make_rgba_texture(type + "icon", 0, 0)
	_icons[type] = tex
	return tex
