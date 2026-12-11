extends "res://scripts/minigames/base.gd"





const INFO: = {"name": "Cercadinho", "genre": "block puzzle", "level": 1, "island": "", 
	"desc": "Encaixe as cercas no pasto. Linha ou coluna cheia some e vira prêmio.", 
	"cost": {"energia": 1}, "hint": "moedas e grãos"}

const N: = 8
const SHAPES: = [
	[[0, 0]], [[0, 0], [1, 0]], [[0, 0], [0, 1]], [[0, 0], [1, 0], [2, 0]], [[0, 0], [0, 1], [0, 2]], 
	[[0, 0], [1, 0], [0, 1], [1, 1]], [[0, 0], [1, 0], [2, 0], [1, 1]], [[0, 0], [0, 1], [1, 1]], [[0, 0], [1, 0], [1, 1]], 
	[[0, 0], [1, 0], [2, 0], [3, 0]], [[0, 0], [0, 1], [0, 2], [0, 3]], [[0, 0], [0, 1], [0, 2], [1, 2]], 
	[[1, 0], [1, 1], [0, 2], [1, 2]], [[0, 0], [1, 0], [2, 0], [0, 1], [0, 2]], 
	[[0, 0], [1, 0], [2, 0], [0, 1], [1, 1], [2, 1], [0, 2], [1, 2], [2, 2]], 
]
const CELL: = 62.0
const SPR = preload("res://scripts/minigames/sprites.gd")
const MAX_MOVES_AUTO: = 24

var grid: Array = []
var tray: Array = [null, null, null]
var score: = 0
var lines: = 0
var combo: = 0
var moves: = 0
var flash: Array = []
var flash_t: = 0.0
var canvas: Control
var score_lbl: Label
var info_lbl: Label
var drag: = -1
var drag_pos: = Vector2.ZERO
var grab: = Vector2.ZERO
var board_o: = Vector2.ZERO
var tray_rects: Array = []
var sb_cell: StyleBoxFlat
var sb_fence: StyleBoxFlat
var sb_gold: StyleBoxFlat
var sb_slot: StyleBoxFlat
var sb_frame: StyleBoxFlat
var sb_frame_ia: StyleBoxTexture
var t_grama: Texture2D
var t_cerca: Texture2D



static func empty_grid() -> Array:
	var g: = []
	g.resize(N * N)
	g.fill(false)
	return g


static func fits(g: Array, shape: Array, x: int, y: int) -> bool:
	for c: Array in shape:
		var cx: int = x + c[0]
		var cy: int = y + c[1]
		if cx < 0 or cy < 0 or cx >= N or cy >= N or g[cy * N + cx]:
			return false
	return true


static func any_fit(g: Array, shape: Array) -> bool:
	for y in N:
		for x in N:
			if fits(g, shape, x, y):
				return true
	return false



static func place_on(g: Array, shape: Array, x: int, y: int) -> Dictionary:
	for c: Array in shape:
		g[(y + c[1]) * N + x + c[0]] = true
	var rows: = []
	var cols: = []
	for i in N:
		var full_r: = true
		var full_c: = true
		for j in N:
			if not g[i * N + j]:
				full_r = false
			if not g[j * N + i]:
				full_c = false
		if full_r:
			rows.append(i)
		if full_c:
			cols.append(i)
	var cleared: = []
	for r: int in rows:
		for j in N:
			cleared.append(r * N + j)
	for c2: int in cols:
		for j in N:
			cleared.append(j * N + c2)
	for k: int in cleared:
		g[k] = false
	return {"cells": shape.size(), "rows": rows.size(), "cols": cols.size(), "cleared": cleared}


static func points(res: Dictionary, combo_now: int) -> int:
	var n: int = res["rows"] + res["cols"]
	return res["cells"] + n * 10 * max(1, combo_now)


static func rewards_for(final_score: int, final_lines: int) -> Dictionary:
	return {"moedas": min(200, int(final_score / 10.0)), "graos": min(60, final_lines * 3)}



static func best_move(g: Array, shapes: Array) -> Array:
	var best: = []
	var best_v: = -1.0
	for i in shapes.size():
		if shapes[i] == null:
			continue
		for y in N:
			for x in N:
				if not fits(g, shapes[i], x, y):
					continue
				var copy: = g.duplicate()
				var r: = place_on(copy, shapes[i], x, y)
				var v: float = (r["rows"] + r["cols"]) * 100.0 + shapes[i].size() * 2.0 + y * 0.5 - x * 0.1
				if v > best_v:
					best_v = v
					best = [i, x, y]
	return best



func build() -> void :
	grid = empty_grid()
	sb_cell = Ui.sbox(Color(0.47, 0.74, 0.33), Color(0.36, 0.6, 0.24), 6, 1)
	sb_fence = Ui.sbox(Color(0.66, 0.44, 0.25), Color(0.36, 0.23, 0.12), 7, 2)
	sb_gold = Ui.sbox(Ui.GOLD, Color(0.66, 0.45, 0.06), 7, 2)
	sb_slot = Ui.sbox(Ui.PAPER, Ui.INK, 18, 3)
	sb_frame = Ui.sbox(Color(0.54, 0.35, 0.2), Ui.INK, 18, 4)
	t_grama = SPR.tex("cercadinho", "grama")
	t_cerca = SPR.tex("cercadinho", "cerca")
	var mt: Texture2D = SPR.tex("cercadinho", "moldura")
	if mt != null:
		sb_frame_ia = StyleBoxTexture.new()
		sb_frame_ia.texture = mt
		sb_frame_ia.draw_center = false
		sb_frame_ia.set_texture_margin_all(20)
	canvas = Control.new()
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	canvas.draw.connect(_paint)
	canvas.gui_input.connect(_input_board)
	body.add_child(canvas)
	var side: = VBoxContainer.new()
	side.position = Vector2(46, 30)
	side.add_theme_constant_override("separation", 6)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(side)
	side.add_child(Ui.label("Pontos", 20, Ui.PAPER, 700))
	score_lbl = Ui.label("0", 54, Ui.GOLD, 800)
	side.add_child(score_lbl)
	info_lbl = Ui.label("", 18, Ui.PAPER, 700)
	info_lbl.custom_minimum_size = Vector2(230, 0)
	info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(info_lbl)
	var take: = Ui.button("Recolher prêmio", Ui.GREEN, 20)
	take.name = "btn_mg_take"
	take.custom_minimum_size = Vector2(220, 52)
	take.pressed.connect( func(): _end(true))
	side.add_child(take)
	_new_tray()
	_update_labels()
	set_process(true)


func _process(d: float) -> void :
	if flash_t > 0.0:
		flash_t -= d
		if flash_t <= 0.0:
			flash.clear()
		canvas.queue_redraw()


func _layout() -> void :
	var sz: = canvas.size
	var bw: = CELL * N
	board_o = Vector2(sz.x * 0.5 - bw * 0.5 + 20, (sz.y - bw) * 0.5 + 4)
	tray_rects.clear()
	for i in 3:
		tray_rects.append(Rect2(board_o.x + bw + 40, board_o.y + i * (bw / 3.0) + 6, 230, bw / 3.0 - 12))


func _new_tray() -> void :
	for i in 3:
		tray[i] = SHAPES[rng.randi() % SHAPES.size()]


func _update_labels() -> void :
	score_lbl.text = str(score)
	var rw: = rewards_for(score, lines)
	info_lbl.text = "Linhas: %d\nPrêmio agora: %d moedas e %d grãos" % [lines, rw["moedas"], rw["graos"]]


func _paint() -> void :
	_layout()
	var bw: = CELL * N
	canvas.draw_style_box(sb_frame, Rect2(board_o - Vector2(14, 14), Vector2(bw + 28, bw + 28)))
	if sb_frame_ia != null:
		canvas.draw_style_box(sb_frame_ia, Rect2(board_o - Vector2(18, 18), Vector2(bw + 36, bw + 36)))
	for y in N:
		for x in N:
			var r: = Rect2(board_o + Vector2(x, y) * CELL + Vector2(2, 2), Vector2(CELL - 4, CELL - 4))
			var k: = y * N + x
			if k in flash:
				canvas.draw_style_box(sb_gold, r)
			elif grid[k]:
				_fence_cell(r)
			elif t_grama != null:
				canvas.draw_texture_rect(t_grama, r, false)
			else:
				canvas.draw_style_box(sb_cell, r)

	for i in 3:
		var tr: Rect2 = tray_rects[i]
		canvas.draw_style_box(sb_slot, tr)
		if tray[i] == null or i == drag:
			continue
		var c: = 34.0
		var ext: = _extent(tray[i])
		var o: = tr.get_center() - Vector2(ext.x, ext.y) * c * 0.5
		var dim: bool = not any_fit(grid, tray[i])
		for cell: Array in tray[i]:
			_fence_cell(Rect2(o + Vector2(cell[0], cell[1]) * c + Vector2(1.5, 1.5), Vector2(c - 3, c - 3)), dim)

	if drag >= 0:
		var at: = _drop_cell()
		if fits(grid, tray[drag], at.x, at.y):
			for cell: Array in tray[drag]:
				var gr: = Rect2(board_o + Vector2(at.x + cell[0], at.y + cell[1]) * CELL + Vector2(4, 4), Vector2(CELL - 8, CELL - 8))
				canvas.draw_rect(gr, Color(1, 1, 1, 0.35))
		for cell: Array in tray[drag]:
			_fence_cell(Rect2(drag_pos - grab + Vector2(cell[0], cell[1]) * CELL + Vector2(2, 2), Vector2(CELL - 4, CELL - 4)))


func _fence_cell(r: Rect2, dim: = false) -> void :
	if t_cerca != null and t_grama != null:
		canvas.draw_texture_rect(t_grama, r, false, Color(0.86, 0.9, 0.8) if not dim else Color(0.6, 0.6, 0.6))
		SPR.draw_fit(canvas, t_cerca, r.grow(-r.size.x * 0.06), Color.WHITE if not dim else Color(0.6, 0.6, 0.6, 0.75))
		return
	canvas.draw_style_box(sb_fence, r)
	var col: = Color(0.42, 0.27, 0.15, 0.5 if dim else 1.0)
	canvas.draw_line(r.position + Vector2(5, r.size.y * 0.35), r.position + Vector2(r.size.x - 5, r.size.y * 0.35), col, 2.0)
	canvas.draw_line(r.position + Vector2(5, r.size.y * 0.68), r.position + Vector2(r.size.x - 5, r.size.y * 0.68), col, 2.0)
	if dim:
		canvas.draw_rect(r, Color(0.2, 0.2, 0.2, 0.45))


static func _extent(shape: Array) -> Vector2i:
	var e: = Vector2i.ZERO
	for c: Array in shape:
		e.x = max(e.x, c[0] + 1)
		e.y = max(e.y, c[1] + 1)
	return e



func grab_for(shape: Array) -> Vector2:
	var ext: = _extent(shape)
	return Vector2(ext.x, ext.y) * CELL * 0.5 + Vector2(0, CELL * 0.8)


func _drop_cell() -> Vector2i:
	var p: = (drag_pos - grab - board_o) / CELL
	return Vector2i(roundi(p.x), roundi(p.y))


func _input_board(ev: InputEvent) -> void :
	if done:
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			for i in 3:
				if tray[i] != null and (tray_rects[i] as Rect2).has_point(ev.position):
					drag = i
					drag_pos = ev.position
					var ext: = _extent(tray[i])
					grab = Vector2(ext.x, ext.y) * CELL * 0.5 + Vector2(0, CELL * 0.8)
					canvas.queue_redraw()
					return
		elif drag >= 0:
			var at: = _drop_cell()
			var i: = drag
			drag = -1
			if fits(grid, tray[i], at.x, at.y):
				play(i, at.x, at.y)
			canvas.queue_redraw()
	elif ev is InputEventMouseMotion and drag >= 0:
		drag_pos = ev.position
		canvas.queue_redraw()



func play(i: int, x: int, y: int) -> bool:
	if done or tray[i] == null or not fits(grid, tray[i], x, y):
		return false
	var r: = place_on(grid, tray[i], x, y)
	moves += 1
	var n: int = r["rows"] + r["cols"]
	combo = combo + 1 if n > 0 else 0
	score += points(r, combo)
	lines += n
	if n > 0:
		flash = r["cleared"]
		flash_t = 0.35
	tray[i] = null
	if tray.all( func(t: Variant) -> bool: return t == null):
		_new_tray()
	_update_labels()
	canvas.queue_redraw()
	if not tray.any( func(t: Variant) -> bool: return t != null and any_fit(grid, t)):
		set_title("Cercadinho · sem espaço!")
		await wait(0.8)
		_end(true)
	return true


func _end(win: bool) -> void :
	finish(win and score > 0, rewards_for(score, lines), score)


func autoplay() -> void :
	await wait(0.6)
	while not done and moves < MAX_MOVES_AUTO:
		var mv: = best_move(grid, tray)
		if mv.is_empty():
			break

		var i: int = mv[0]
		var ext: = _extent(tray[i])
		grab = Vector2(ext.x, ext.y) * CELL * 0.5 + Vector2(0, CELL * 0.8)
		drag = i
		var from: Vector2 = (tray_rects[i] as Rect2).get_center()
		var to: Vector2 = board_o + Vector2(mv[1], mv[2]) * CELL + grab
		for k in 8:
			drag_pos = from.lerp(to, (k + 1) / 8.0)
			canvas.queue_redraw()
			await get_tree().process_frame
		drag = -1
		await play(i, mv[1], mv[2])
		await wait(0.25)
	if not done:
		_end(true)
