extends CanvasLayer









const L = preload("res://scripts/lib.gd")
const Ui = preload("res://scripts/game/ui.gd")

const SCENES: = {"park": "res://park.tscn", "island": "res://game.tscn"}
const TEXT: = {"park": "Indo para o Parque do Festival", "island": "Voltando para a ilha"}

static var carry: = {}
static var busy: = false
static var island_cam: = {}

var to: = ""
var close_k: = 0.0
var prog: = 0.0
var shown_prog: = 0.0
var t: = 0.0
var screen: Control


static func take(where: String) -> Dictionary:
	if carry.get("to", "") != where:
		return {}
	var c: = carry
	carry = {}
	return c


func go(from: Node, where: String, st: RefCounted, clock: float, save_path: String, test: bool) -> void :
	busy = true

	from.process_mode = Node.PROCESS_MODE_DISABLED
	to = where
	name = "loading"
	layer = 120
	var tree: = from.get_tree()
	tree.root.add_child(self)
	_build()
	var parent: = from.get_parent()
	var idx: = from.get_index()
	var was_current: = tree.current_scene == from
	await _tween_close(1.0, 0.45)
	prog = 0.2
	carry = {"to": where, "st": st, "clock": clock, "save": save_path, "test": test}

	parent.remove_child(from)
	from.queue_free()
	await tree.process_frame
	await tree.process_frame
	prog = 0.4
	await tree.process_frame
	var scn: PackedScene = load(SCENES[where])
	var node: = scn.instantiate()
	if node.has_signal("progress"):
		node.connect("progress", func(p: float) -> void : prog = 0.4 + p * 0.6)
	parent.add_child(node)
	parent.move_child(node, min(idx, parent.get_child_count() - 1))
	if was_current:
		tree.current_scene = node
	if node.has_signal("built") and not bool(node.get("is_built")):
		await node.built
	prog = 1.0
	await tree.process_frame
	await tree.create_timer(0.35).timeout
	await _tween_close(0.0, 0.4)
	busy = false
	queue_free()


func _tween_close(goal: float, sec: float) -> void :
	var tw: = create_tween()
	tw.tween_property(self, "close_k", goal, sec).set_trans(Tween.TRANS_BACK if goal > 0.5 else Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if goal > 0.5 else Tween.EASE_IN)
	await tw.finished


func _build() -> void :
	screen = Control.new()
	screen.name = "loading_screen"
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_STOP
	screen.draw.connect(_draw_screen)
	add_child(screen)


func _process(d: float) -> void :
	t += d
	shown_prog = move_toward(shown_prog, prog, d * 1.6)
	if screen:
		screen.queue_redraw()



const CURTAIN: = Color(0.86, 0.2, 0.25)
const FLAGS: = [Color(0.95, 0.3, 0.3), Color(1.0, 0.78, 0.2), Color(0.3, 0.7, 0.95), Color(0.45, 0.8, 0.35), Color(0.75, 0.45, 0.9)]


func _draw_screen() -> void :
	var c: = screen
	var sz: = c.size
	var k: = close_k
	if k <= 0.001:
		return

	c.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.45, 0.75, 0.98, clampf(k, 0.0, 1.0)))
	for i in 6:
		var cx: = fmod(i * 260.0 + t * (18.0 + i * 4.0), sz.x + 300.0) - 150.0
		var cy: = 120.0 + (i % 3) * 170.0
		var col: = Color(1, 1, 1, 0.9 * clampf(k, 0.0, 1.0))
		for b in 4:
			c.draw_circle(Vector2(cx + b * 38.0 - 57.0, cy - (14.0 if b == 1 or b == 2 else 0.0)), 34.0 + (10.0 if b == 1 else 0.0), col)

	var half: = sz.x * 0.5
	var w: = half * k + 2.0
	for side in 2:
		var x0: = 0.0 if side == 0 else sz.x - w
		c.draw_rect(Rect2(x0, 0, w, sz.y), CURTAIN)

		var n: = 7
		for p in n:
			var px: = x0 + (p + 0.5) * w / n
			c.draw_rect(Rect2(px - 4.0, 0, 8.0, sz.y), CURTAIN.darkened(0.18))
		c.draw_rect(Rect2(x0 + (w - 10.0 if side == 0 else 0.0), 0, 10.0, sz.y), Color(0.98, 0.74, 0.12))

	c.draw_rect(Rect2(0, 0, sz.x, 34), Color(0.6, 0.12, 0.16))
	var step: = 54.0
	var count: = int(sz.x / step) + 1
	for i in count:
		var x: = i * step + 4.0
		var sway: = sin(t * 3.0 + i * 0.7) * 4.0
		var fc: Color = FLAGS[i % FLAGS.size()]
		c.draw_colored_polygon(PackedVector2Array([Vector2(x, 30), Vector2(x + 46, 30), Vector2(x + 23 + sway, 30 + 44 * k)]), fc)
	c.draw_line(Vector2(0, 31), Vector2(sz.x, 31), Ui.INK, 3.0)
	if k < 0.9:
		return
	var a: = clampf((k - 0.9) * 10.0, 0.0, 1.0)
	var mid: = sz * 0.5

	c.draw_circle(mid + Vector2(0, -20), 190, Color(1.0, 0.92, 0.6, 0.22 * a))
	c.draw_circle(mid + Vector2(0, -20), 140, Color(1.0, 0.95, 0.7, 0.28 * a))

	var font: = L.font(800)
	var txt: String = TEXT.get(to, "Carregando")
	var dots: = ".".repeat(int(t * 3.0) % 4)
	var tw: = font.get_string_size(txt + "...", HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	var plate: = Rect2(mid.x - tw * 0.5 - 30.0, mid.y + 70.0, tw + 60.0, 70.0)
	c.draw_style_box(Ui.sbox(Ui.PAPER, Ui.INK, 22, 4), plate)
	c.draw_string(font, Vector2(plate.position.x + 30.0, plate.position.y + 50.0), txt + dots, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(Ui.INK, a))

	var bar: = Rect2(mid.x - 220.0, mid.y + 166.0, 440.0, 30.0)
	c.draw_style_box(Ui.sbox(Color(0.3, 0.1, 0.1), Ui.INK, 15, 3), bar)
	var fillw: = maxf(30.0, (bar.size.x - 8.0) * shown_prog)
	c.draw_style_box(Ui.sbox(Ui.GOLD, Ui.GOLD.darkened(0.4), 12, 0), Rect2(bar.position + Vector2(4, 4), Vector2(fillw, bar.size.y - 8.0)))

	var hop: = absf(sin(t * 5.0))
	var sq: = 1.0 + (0.22 if hop < 0.18 else -0.06)
	var base: = Vector2(mid.x, mid.y + 40.0)
	var y: = base.y - hop * 110.0
	c.draw_set_transform(Vector2(mid.x, y), sin(t * 2.5) * 0.15, Vector2(sq, 1.0 / sq))
	c.draw_circle(Vector2(0, -50), 54, Color(0.35, 0.2, 0.05, a))
	c.draw_circle(Vector2(0, -50), 50, Color(1.0, 0.86, 0.25, a))
	c.draw_circle(Vector2(-38, -44), 18, Color(1.0, 0.75, 0.15, a))
	c.draw_circle(Vector2(38, -44), 18, Color(1.0, 0.75, 0.15, a))
	for e in [Vector2(-17, -64), Vector2(19, -62)]:
		c.draw_circle(e, 14, Color(1, 1, 1, a))
		c.draw_circle(e + Vector2(3 + sin(t * 7.0) * 3.0, 2), 6.5, Color(0.08, 0.05, 0.05, a))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-12, -44), Vector2(12, -44), Vector2(0, -28)]), Color(1.0, 0.5, 0.1, a))

	c.draw_colored_polygon(PackedVector2Array([Vector2(-20, -92), Vector2(20, -92), Vector2(4, -140)]), Color(0.3, 0.7, 0.95, a))
	c.draw_circle(Vector2(4, -140), 8, Color(1.0, 0.3, 0.35, a))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	c.draw_set_transform(base, 0.0, Vector2(1.0 - hop * 0.4, 0.25))
	c.draw_circle(Vector2.ZERO, 46, Color(0, 0, 0, 0.25 * a))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
