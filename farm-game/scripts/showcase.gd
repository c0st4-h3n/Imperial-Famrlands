extends Node3D


const L = preload("res://scripts/lib.gd")
const Props = preload("res://scripts/props.gd")
const Main = preload("res://scripts/main.gd")
const Chicken = preload("res://scripts/chicken.gd")
const Cow = preload("res://scripts/cow.gd")
const Sheep = preload("res://scripts/sheep.gd")
const Pig = preload("res://scripts/pig.gd")
const Goose = preload("res://scripts/goose.gd")
const Scarecrow = preload("res://scripts/scarecrow.gd")
const Ufo = preload("res://scripts/ufo.gd")

var cam: Camera3D
var st: = 0.0
var segs: Array = []
var seg_i: = -1
var yaw0: = 0.5
var rate: = 0.12
var pitch: = 0.3
var dist: = 12.0
var target: = Vector3(0, 0.8, 0)
var last_state: = ""
var watch: Node


func _ready() -> void :
	var m: = Main.new()
	m._setup_env()
	for c in m.get_children():
		m.remove_child(c)
		add_child(c)
	cam = m.cam
	cam.attributes = null
	m.free()
	call("show_" + OS.get_environment("SHOW"))


func stage(r: float) -> void :
	L.part(self, L.lathe([Vector2(0.0, - r * 0.7), Vector2(r * 0.45, - r * 0.55), Vector2(r * 0.97, -0.6), Vector2(r * 0.97, -0.1)], 28), L.mat(Color(0.5, 0.3, 0.17), {"p": L.P_MOTTLE, "c2": Color(0.32, 0.18, 0.1), "s": 1.5, "grad": 0.5}))
	L.part(self, L.lathe([Vector2(r + 0.04, -0.34), Vector2(r + 0.04, -0.08), Vector2(r - 0.06, 0.0), Vector2(0.0, 0.0)], 28), L.mat(Color(0.42, 0.76, 0.26), {"p": L.P_MOTTLE, "c2": Color(0.33, 0.66, 0.2), "s": 1.2, "grad": 0.1}))
	var tx: Array = []
	var rg: = RandomNumberGenerator.new()
	rg.seed = 5
	for i in int(r * r * 6.0):
		var a: = rg.randf() * TAU
		var rr: = sqrt(rg.randf()) * (r - 0.2)
		tx.append(Transform3D(Basis(Vector3.UP, rg.randf() * TAU).scaled(Vector3(1, rg.randf_range(0.5, 1.2), 1)), Vector3(cos(a) * rr, 0, sin(a) * rr)))
	L.multimesh(self, Props.carrot_top_mesh(), L.mat(Color(0.36, 0.7, 0.24), {"wind": 0.1, "grad": 0.0}), tx).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func seg(t0: float, t1: float, enter: Callable, frame: = Callable()) -> void :
	segs.append([t0, t1, enter, frame])


func view(d: float, p_deg: float, ty: float, y0_deg: = 30.0, r: = 0.12) -> void :
	dist = d;pitch = deg_to_rad(p_deg);target = Vector3(0, ty, 0);yaw0 = deg_to_rad(y0_deg);rate = r


func _process(d: float) -> void :
	st += d
	for i in segs.size():
		if st >= segs[i][0] and st < segs[i][1]:
			if i != seg_i:
				seg_i = i
				segs[i][2].call()
			if segs[i][3].is_valid():
				segs[i][3].call(st - segs[i][0])
	if watch and watch.state != last_state:
		last_state = watch.state
		print("STATE %.2f %s" % [st, last_state])
	var yw: = yaw0 + st * rate
	cam.position = target + Vector3(sin(yw) * cos(pitch), sin(pitch), cos(yw) * cos(pitch)) * dist
	cam.look_at(target, Vector3.UP)


func circle_target(c: Node3D, r: float, period: float, state: String) -> Callable:
	return func(t: float):
		var a: float = floor(t / period) * 2.2
		c.target = Vector3(cos(a) * r, 0, sin(a) * r)
		if c.state == "idle":
			c.state = state
			c.timer = 9.0



func show_galinha() -> void :
	stage(3.0);view(7.4, 15, 0.75)
	var c: = Chicken.new()
	c.home_r = 2.2
	add_child(c)
	seg(0, 3, func(): c.state = "idle";c.timer = 9.0)
	seg(3, 7, func(): c.state = "walk", circle_target(c, 1.6, 1.4, "walk"))
	seg(7, 10, func(): c.body.rotation.z = 0.0;c.state = "peck";c.timer = 9.0)
	seg(10, 13, func(): c.body.rotation.x = 0.0;c.state = "panic";c.timer = 9.0;c.flap = 3.0;c.say("CÓCÓCÓ!!", 1.2))


func show_imperador() -> void :
	stage(2.2);view(7.2, 10, 1.15, 15.0, 0.06)
	var c: = Chicken.new()
	c.emperor = true
	add_child(c)
	seg(0, 4, func(): c.crown_slip = 0.07;c.timer = 9.0;c.state = "idle")
	seg(4, 8, func(): c.timer = 0.0)


func show_vaca() -> void :
	stage(3.4);view(9.0, 14, 1.1)
	var c: = Cow.new()
	c.home_r = 2.4
	add_child(c)
	seg(0, 3, func(): c.state = "idle";c.timer = 9.0)
	seg(3, 7.5, func(): c.state = "move", circle_target(c, 1.9, 1.5, "move"))
	seg(7.5, 11, func(): c.state = "idle";c.timer = 9.0, func(t: float):
		if (t > 0.6 and t < 0.65) or (t > 2.0 and t < 2.05):
			if c.y == 0.0:
				c.poke())


func show_ovelha() -> void :
	stage(3.2);view(8.0, 15, 0.75)
	var c: = Sheep.new()
	c.home_r = 2.3
	add_child(c)
	seg(0, 2.5, func(): c.state = "idle";c.timer = 9.0)
	seg(2.5, 8, func(): c.state = "roll", circle_target(c, 1.9, 1.8, "roll"))
	seg(8, 11, func(): c.state = "idle";c.timer = 9.0;c.poke())


func show_porco() -> void :
	stage(2.6);view(8.0, 20, 0.6, 10.0, 0.08)
	L.part(self, L.lathe([Vector2(1.6, 0.0), Vector2(1.4, 0.05), Vector2(0.0, 0.07)], 24), L.mat(Color(0.36, 0.22, 0.13), {"gloss": 0.9, "p": L.P_MOTTLE, "c2": Color(0.28, 0.16, 0.1), "s": 2.0}))
	var c: = Pig.new()
	add_child(c)
	seg(0, 4, func(): c.timer = 9.0)
	seg(4, 8.5, func(): c.poke(), func(t: float):
		c.timer = min(c.timer, 5.0)
		if t > 2.4 and t < 2.45 and c.state == "wallow":
			c.poke())


func show_gansos() -> void :
	stage(3.6);view(12.5, 17, 0.8, 20.0, 0.05)
	var gs: Array = []
	for i in 4:
		var g: = Goose.new()
		g.idx = i * 2
		g.leader = i == 0
		g.clumsy = i == 3
		g.radius = 2.3
		add_child(g)
		g.timer = 99.0
		gs.append(g)
	seg(0, 5, func(): pass)
	seg(5, 11, func(): gs[3].timer = 0.0)


func show_espantalho() -> void :
	stage(2.4);view(8.5, 10, 1.5, 20.0, 0.07)
	var c: = Scarecrow.new()
	add_child(c)
	seg(0, 3.5, func(): c.timer = 9.0)
	seg(3.5, 9, func(): c.timer = 0.0)


func show_ovni() -> void :
	stage(3.2);view(19.0, 6, 3.6, 25.0, 0.03)
	var c: = Cow.new()
	c.home_r = 0.6
	add_child(c)
	c.timer = 99.0
	var u: = Ufo.new()
	u.cows = [c]
	add_child(u)
	u.position = Vector3(16, 12, -14)
	u.timer = 0.4
	watch = u



func show_palacio() -> void :
	stage(3.2);view(13.0, 16, 2.0, 0.0, TAU / 7.0)
	add_child(Props.palace())


func show_celeiro() -> void :
	stage(3.2);view(12.0, 16, 1.6, 0.0, TAU / 7.0)
	add_child(Props.barn())


func show_silo() -> void :
	stage(2.0);view(10.5, 14, 1.7, 0.0, TAU / 6.0)
	add_child(Props.silo())


func show_moinho() -> void :
	stage(2.6);view(13.0, 14, 2.1, 0.0, TAU / 7.0)
	add_child(Props.windmill())


func show_poco() -> void :
	stage(1.8);view(7.0, 18, 0.9, 0.0, TAU / 6.0)
	add_child(Props.well())


func put(n: Node3D, p: Vector3, s: = 1.0) -> void :
	n.position = p
	n.scale *= s
	add_child(n)


func show_lavoura() -> void :
	stage(4.2);view(13.0, 20, 0.6, 0.0, TAU / 9.0)
	for i in 5:
		put(Props.sunflower(i * 0.5), Vector3(-2.2 + i * 0.55, 0, -1.6 - (i % 2) * 0.5))
	put(Props.pumpkin(1.9, 0.0), Vector3(1.9, 0, -1.3))
	put(Props.pumpkin(0.9, 2.0), Vector3(3.0, 0, -0.3))
	put(Props.pumpkin(0.7, 4.0), Vector3(1.2, 0, -0.1))
	for i in 4:
		put(Props.cabbage(1.3), Vector3(2.0 + (i % 2) * 0.8, 0, 1.4 + int(i / 2.0) * 0.8))
	var wx: Array = []
	var cx: Array = []
	var rg: = RandomNumberGenerator.new()
	rg.seed = 3
	for i in 130:
		wx.append(Transform3D(Basis(Vector3.UP, rg.randf() * TAU).scaled(Vector3(1.3, rg.randf_range(0.8, 1.25), 1.3)), Vector3(rg.randf_range(-3.3, -1.3), 0, rg.randf_range(0.3, 2.4))))
	L.multimesh(self, Props.wheat_mesh(), L.mat(Color(1.0, 0.82, 0.25), {"wind": 0.09, "rim": 0.5, "grad": 0.0, "p": L.P_MOTTLE, "c2": Color(0.9, 0.62, 0.12), "s": 6.0}), wx)
	for i in 4:
		for k in 4:
			cx.append(Transform3D(Basis(Vector3.UP, rg.randf() * TAU), Vector3(-0.6 + i * 0.42, 0, 1.2 + k * 0.42)))
	L.multimesh(self, Props.carrot_top_mesh(), L.mat(Color(0.3, 0.72, 0.25), {"wind": 0.12, "rim": 0.5}), cx)
	L.multimesh(self, L.sph(0.07, 8), L.mat(Color(1.0, 0.5, 0.1), {"gloss": 0.3}), cx)


func show_natureza() -> void :
	stage(4.2);view(13.5, 18, 1.2, 0.0, TAU / 9.0)
	put(Props.tree(0, 4), Vector3(-2.0, 0, -1.2))
	put(Props.tree(1, 9), Vector3(1.8, 0, -1.8))
	put(Props.tree(0, 11), Vector3(0.2, 0, -2.6))
	put(Props.rock(3), Vector3(2.6, 0, 0.8))
	put(Props.haystack(1.0), Vector3(-2.4, 0, 1.6))
	put(Props.sign_post("ZONA DE\nABDUÇÃO"), Vector3(0.9, 0, 1.6))
	var f: = Node3D.new()
	add_child(f)
	Props.fence(f, Vector3(-1.2, 0, 3.0), Vector3(2.4, 0, 2.6))
	var cl: = Props.cloud(2)
	cl.position = Vector3(0, 4.6, -1.0)
	cl.scale = Vector3.ONE * 0.8
	add_child(cl)
