extends RefCounted




const L = preload("res://scripts/lib.gd")

const WOOD: = Color(0.66, 0.44, 0.26)
const DARK: = Color(0.4, 0.26, 0.16)
const CREAM: = Color(0.99, 0.94, 0.82)
const WHITE: = Color(0.98, 0.97, 0.94)
const INK: = Color(0.08, 0.05, 0.06)
const GOLD: = Color(1.0, 0.78, 0.15)
const RED: = Color(0.9, 0.22, 0.2)
const BLUE: = Color(0.25, 0.55, 0.95)
const GREEN: = Color(0.35, 0.72, 0.28)
const GRASS: = Color(0.45, 0.76, 0.32)
const STONE: = Color(0.93, 0.83, 0.66)
const FLAGS: = [Color(0.95, 0.28, 0.3), Color(1.0, 0.8, 0.2), Color(0.3, 0.68, 0.98), Color(0.5, 0.82, 0.35), Color(0.8, 0.45, 0.92)]


static func planks(c: = WOOD) -> ShaderMaterial:
	return L.mat(c, {"p": L.P_PLANKS, "c2": c.darkened(0.35), "s": 2.0})


static func glow(c: Color) -> ShaderMaterial:
	return L.mat(c, {"emit": 0.9, "rim": 0.2})


static func eyes(parent: Node3D, pos: Vector3, r: float, gap: float) -> void :
	for sx in [-1.0, 1.0]:
		L.part(parent, L.sph(r, 10), L.mat(WHITE, {"gloss": 0.5}), pos + Vector3(sx * gap, 0, 0))
		L.part(parent, L.sph(r * 0.5, 8), L.mat(INK, {"gloss": 1.0, "rim": 0.0}), pos + Vector3(sx * gap + sx * r * 0.15, - r * 0.1, r * 0.72))



# ---------------------------------------------------------------- planta da praça
# Ângulos em graus medidos a partir de -Z, no sentido horário visto de cima
# (a = 0 aponta para a roda-gigante, a = 180 para a entrada).
const PLAZA_R: = 5.2        # praça do chafariz
const LAWN_R: = 10.3        # gramado interno (entre a praça e o anel)
const RING_R0: = 10.3       # caminho de pedra em anel: borda interna
const RING_R1: = 13.7       # ... borda externa
const STALL_R: = 15.6       # centro das barracas
const FENCE_R: = 20.5       # cerca viva / cerquinha
const WHEEL_Z: = -28.5      # roda-gigante, fora da cerca, no fim do caminho norte
const SPOKES: = [0.0, 90.0, 180.0, 270.0]   # caminhos radiais
# 12 vagas de 30° entre os caminhos; a de 195° (ao lado da entrada) é a carrocinha de pipoca.
const SLOTS: = [225.0, 255.0, 285.0, 315.0, 345.0, 15.0, 45.0, 75.0, 105.0, 135.0, 165.0]
const CART_A: = 195.0
const RING_LAMPS: = [30.0, 60.0, 90.0, 120.0, 150.0, 210.0, 240.0, 270.0, 300.0, 330.0]
const PATH_W: = 3.2
const SIGN_Y: = 6.5          # centro da placa com o nome da barraca


static func at(a_deg: float, r: float, y: = 0.0) -> Vector3:
	var a: = deg_to_rad(a_deg)
	return Vector3(sin(a) * r, y, - cos(a) * r)


# Transform de uma peça "deitada" ao longo do raio a_deg, centrada em r.
static func radial(a_deg: float, r: float, y: = 0.0) -> Transform3D:
	var a: = deg_to_rad(a_deg)
	return Transform3D(Basis(Vector3.UP, - a), at(a_deg, r, y))


# Pontos por onde os bichos passeiam: o anel de pedra e os caminhos radiais.
static func walk_point(rng: RandomNumberGenerator, from: Vector3) -> Vector3:
	var a0: = rad_to_deg(atan2(from.x, - from.z))
	var r0: = Vector2(from.x, from.z).length()
	if r0 < RING_R0 - 0.5:
		# no gramado/praça: volta ao anel por um caminho radial
		var sp: float = SPOKES[rng.randi() % SPOKES.size()]
		return at(sp + rng.randf_range(-6.0, 6.0), rng.randf_range(RING_R0 + 0.6, RING_R1 - 0.6))
	var near_spoke: = -1.0
	for sp: float in SPOKES:
		if absf(wrapf(a0 - sp, -180.0, 180.0)) < 9.0:
			near_spoke = sp
	if near_spoke >= 0.0 and rng.randf() < 0.35:
		# entra no caminho radial até a praça do chafariz
		return at(near_spoke + rng.randf_range(-3.0, 3.0), rng.randf_range(PLAZA_R - 1.0, PLAZA_R + 2.5))
	var step: = rng.randf_range(18.0, 40.0) * (1.0 if rng.randf() < 0.5 else -1.0)
	return at(a0 + step, rng.randf_range(RING_R0 + 0.7, RING_R1 - 0.7))


static func _flat_box(parent: Node3D, m: Material, xf: Transform3D, size: Vector3) -> void:
	var mi: = L.part(parent, L.rbox(size, 0.04), m)
	mi.transform = xf


static func ground(casters: Node3D, flat: Node3D) -> void :
	var stone: = L.mat(STONE, {"p": L.P_BRICKS, "c2": STONE.darkened(0.18), "s": 0.9})
	# grama até o horizonte (uma só peça: não custa desenho a mais)
	L.part(flat, L.cyl(95.0, 95.0, 0.4, 48), L.mat(GRASS, {"p": L.P_MOTTLE, "c2": GRASS.darkened(0.15), "s": 0.4}), Vector3(0, -0.2, 0))
	# anel de pedra (o gramado interno fica por cima, um dedinho mais alto)
	L.part(flat, L.cyl(RING_R1, RING_R1, 0.12, 64), stone, Vector3(0, 0.0, 0))
	L.part(flat, L.cyl(LAWN_R, LAWN_R, 0.12, 64), L.mat(GRASS.lightened(0.08), {"p": L.P_MOTTLE, "c2": GRASS.darkened(0.05), "s": 0.7}), Vector3(0, 0.02, 0))
	# praça do chafariz
	L.part(flat, L.cyl(PLAZA_R, PLAZA_R, 0.12, 48), L.mat(Color(0.95, 0.66, 0.42), {"p": L.P_BRICKS, "c2": Color(0.82, 0.5, 0.3), "s": 1.2}), Vector3(0, 0.05, 0))
	L.part(flat, L.cyl(PLAZA_R + 0.25, PLAZA_R + 0.25, 0.1, 48), L.mat(STONE.darkened(0.12)), Vector3(0, 0.04, 0))
	# caminhos radiais (praça -> anel)
	for sp: float in SPOKES:
		var mid: = (PLAZA_R + LAWN_R) * 0.5
		_flat_box(flat, stone, radial(sp, mid, 0.035), Vector3(PATH_W * 0.8, 0.12, LAWN_R - PLAZA_R + 0.6))
	# saída sul (entrada do parque) e norte (roda-gigante)
	_flat_box(flat, stone, radial(180.0, 26.0, 0.0), Vector3(PATH_W, 0.12, 25.0))
	_flat_box(flat, stone, radial(0.0, (RING_R1 + absf(WHEEL_Z)) * 0.5, 0.0), Vector3(PATH_W, 0.12, absf(WHEEL_Z) - RING_R1 + 1.0))
	L.part(flat, L.cyl(4.0, 4.0, 0.12, 32), stone, Vector3(0, 0.0, WHEEL_Z + 3.0))
	# calçadinha na frente de cada barraca e da carrocinha
	for a: float in SLOTS + [CART_A]:
		_flat_box(flat, stone, radial(a, RING_R1 + 0.6, 0.0), Vector3(3.0, 0.12, 2.0))

	var r: = RandomNumberGenerator.new()
	r.seed = 77
	var crowns: Array = []
	var trunks: Array = []
	var bushes: Array = []
	var add_tree: = func(p: Vector3, s: float) -> void:
		trunks.append(Transform3D(Basis().scaled(Vector3(s, s, s)), p))
		crowns.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s * 1.1, s * 1.25, s * 1.1)), p + Vector3(0, 2.1 * s, 0)))
	# bosque fora da cerca (vários anéis, mais ralo longe)
	for i in 150:
		var a: = r.randf() * TAU
		var d: = r.randf_range(FENCE_R + 2.0, 40.0) if i < 95 else r.randf_range(40.0, 75.0)
		var p: = Vector3(sin(a) * d, 0, - cos(a) * d)
		if absf(p.x) < 4.5 and p.z > 0.0:
			continue
		if absf(p.x) < 9.5 and p.z < -15.0 and p.z > -37.0:
			continue
		add_tree.call(p, r.randf_range(1.2, 2.1))
	# moitas encostadas na cerca, por fora
	for i in 70:
		var a: = r.randf_range(0.0, 360.0)
		if absf(wrapf(a, -180.0, 180.0)) < 10.0 or absf(a - 180.0) < 10.0:
			continue
		var p: = at(a, FENCE_R + r.randf_range(0.8, 1.8), 0.2)
		var s: = r.randf_range(0.7, 1.2)
		bushes.append(Transform3D(Basis().scaled(Vector3(s * 1.3, s, s * 1.3)), p))
	# Fase 7: bosque, moitas e cerca em fatias (um MultiMesh por fatia de 45°):
	# um MultiMesh só cobre o anel todo e nunca sai da tela
	var parent: = flat.get_parent()
	var sect: = L.cell_sector(8, 0.0, 1000.0)
	var spec: = [
		["arvores_troncos", L.cyl(0.18, 0.26, 2.0, 8), planks(DARK), trunks],
		["arvores_copas", L.sph(1.0, 12), L.mat(Color(0.3, 0.66, 0.26), {"p": L.P_MOTTLE, "c2": Color(0.22, 0.52, 0.2), "s": 1.3, "wind": 0.02}), crowns],
		["moitas", L.sph(1.0, 10), L.mat(Color(0.38, 0.72, 0.3), {"p": L.P_MOTTLE, "c2": Color(0.28, 0.6, 0.24), "s": 1.5}), bushes]]
	for sp: Array in spec:
		var k: = 0
		for mi: MultiMeshInstance3D in L.multimesh_split(parent, sp[1], sp[2], sp[3], sect):
			mi.name = "%s_%d" % [sp[0], k]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if sp[0] == "arvores_troncos":
				mi.position.y = 1.0
			k += 1
	_fence(casters, flat)
	_gardens(flat)




# Cerquinha branca em volta do parque, aberta na entrada e no caminho da roda.
static func _fence(casters: Node3D, flat: Node3D) -> void:
	var white: = L.mat(WHITE)
	var pickets: Array = []
	var gap: = 8.5
	for side in 2:
		var a0: = gap if side == 0 else 180.0 + gap
		var a1: = 180.0 - gap if side == 0 else 360.0 - gap
		var n: = int((a1 - a0) / 1.4)
		for i in n + 1:
			var a: = lerpf(a0, a1, float(i) / n)
			pickets.append(radial(a, FENCE_R, 0.45))
		# trilhos: segmentos retos entre postes grossos
		var seg: = 6
		var posts: = int((a1 - a0) / seg)
		for i in posts + 1:
			var a: = lerpf(a0, a1, float(i) / posts)
			L.part(casters, L.rbox(Vector3(0.24, 1.15, 0.24), 0.06), white, at(a, FENCE_R, 0.57))
			if i < posts:
				var b: = lerpf(a0, a1, float(i + 1) / posts)
				var pa: = at(a, FENCE_R)
				var pb: = at(b, FENCE_R)
				for h: float in [0.35, 0.75]:
					var mi: = L.part(flat, L.rbox(Vector3(0.08, 0.1, pa.distance_to(pb)), 0.03), white)
					mi.transform = Transform3D(Basis.looking_at(pb - pa, Vector3.UP), (pa + pb) * 0.5 + Vector3(0, h, 0))
	var k: = 0
	for mm: MultiMeshInstance3D in L.multimesh_split(flat.get_parent(), L.rbox(Vector3(0.16, 0.9, 0.06), 0.03), white, pickets, L.cell_sector(8, 0.0, 1000.0)):
		mm.name = "cerca_%d" % k
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		k += 1
	# portal da entrada
	var red: = L.mat(RED, {"p": L.P_STRIPES, "c2": WHITE, "s": 1.6})
	for sx in [-1.0, 1.0]:
		L.part(casters, L.cyl(0.2, 0.24, 4.6, 10), red, Vector3(sx * 2.3, 2.3, FENCE_R))
		L.part(casters, L.sph(0.32, 12), L.mat(GOLD, {"gloss": 0.8}), Vector3(sx * 2.3, 4.8, FENCE_R))
	L.part(casters, L.rbox(Vector3(5.4, 0.9, 0.2), 0.12), L.mat(Color(0.86, 0.2, 0.25)), Vector3(0, 4.3, FENCE_R))
	L.part(casters, L.rbox(Vector3(5.0, 0.62, 0.24), 0.1), L.mat(CREAM), Vector3(0, 4.3, FENCE_R))
	for sz in [-1.0, 1.0]:
		var lbl: = Label3D.new()
		lbl.name = "placa_portal"
		lbl.text = "Parque do Festival"
		lbl.font = L.font(800)
		lbl.font_size = 56
		lbl.pixel_size = 0.0065
		lbl.modulate = Color(0.45, 0.08, 0.1)
		lbl.outline_size = 0
		lbl.position = Vector3(0, 4.3, FENCE_R + sz * 0.13)
		lbl.rotation.y = 0.0 if sz > 0 else PI
		lbl.double_sided = false
		lbl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		casters.get_parent().add_child(lbl)


# Canteiros de flores e bancos nos gramados internos.
static func _gardens(flat: Node3D) -> void:
	var soil: = L.mat(Color(0.5, 0.33, 0.22), {"p": L.P_MOTTLE, "c2": Color(0.4, 0.25, 0.16), "s": 2.0})
	var edge: = L.mat(STONE.darkened(0.08))
	var leaf: = L.mat(Color(0.28, 0.6, 0.26))
	var r: = RandomNumberGenerator.new()
	r.seed = 9
	var petals: = [Color(1.0, 0.45, 0.6), Color(1.0, 0.85, 0.25), Color(0.75, 0.5, 1.0), Color(1.0, 0.98, 0.95), Color(1.0, 0.55, 0.3)]
	for k in 4:
		var base: = 45.0 + 90.0 * k
		for off: float in [-24.0, 24.0]:
			var c: = at(base + off, 7.4)
			L.part(flat, L.cyl(1.05, 1.1, 0.26, 20), edge, c + Vector3(0, 0.13, 0))
			L.part(flat, L.cyl(0.92, 0.92, 0.1, 20), soil, c + Vector3(0, 0.27, 0))
			for i in 9:
				var a: = r.randf() * TAU
				var d: = sqrt(r.randf()) * 0.72
				var fp: = c + Vector3(cos(a) * d, 0.42, sin(a) * d)
				L.part(flat, L.sph(0.11, 8), leaf, fp - Vector3(0, 0.08, 0), Vector3.ZERO, Vector3(1.3, 0.6, 1.3))
				L.part(flat, L.sph(0.12, 8), L.mat(petals[(i + k) % petals.size()], {"rim": 0.4}), fp + Vector3(0, 0.05, 0))
		# banco virado para o caminho de pedra
		# (fora do eixo das barracas, para não tapar a vista da câmera do chafariz)
		var bp: = at(base + 15.0, LAWN_R - 0.9)
		var bench: = L.pivot(flat, bp)
		bench.rotation.y = - deg_to_rad(base + 15.0) + PI
		L.part(bench, L.rbox(Vector3(1.8, 0.1, 0.5), 0.04), planks(), Vector3(0, 0.5, 0))
		L.part(bench, L.rbox(Vector3(1.8, 0.45, 0.08), 0.04), planks(), Vector3(0, 0.85, -0.24), Vector3(-10, 0, 0))
		for sx in [-0.75, 0.75]:
			L.part(bench, L.rbox(Vector3(0.1, 0.5, 0.45), 0.03), L.mat(Color(0.2, 0.32, 0.28)), Vector3(sx, 0.25, 0))




static func stall(casters: Node3D, flat: Node3D, id: String, c: Color, title: String) -> Node3D:
	var s: = Node3D.new()
	s.name = "barraca_" + id
	casters.add_child(s)
	var awn: = L.mat(c, {"p": L.P_STRIPES, "c2": WHITE, "s": 2.2})
	var wood: = planks()

	L.part(s, L.rbox(Vector3(3.0, 1.0, 1.0), 0.08), wood, Vector3(0, 0.5, 0.75))
	L.part(s, L.rbox(Vector3(3.08, 0.3, 1.06), 0.08), awn, Vector3(0, 0.82, 0.75))
	L.part(s, L.rbox(Vector3(3.2, 0.12, 1.2), 0.05), planks(DARK), Vector3(0, 1.04, 0.75))

	L.part(s, L.rbox(Vector3(3.0, 2.6, 0.18), 0.06), awn, Vector3(0, 1.3, -0.8))
	for sx in [-1.0, 1.0]:
		L.part(s, L.cyl(0.09, 0.11, 3.0, 8), L.mat(WHITE), Vector3(sx * 1.45, 1.5, 1.2))
		L.part(s, L.cyl(0.09, 0.11, 3.0, 8), L.mat(WHITE), Vector3(sx * 1.45, 1.5, -0.8))
		L.part(s, L.rbox(Vector3(0.12, 1.4, 1.9), 0.04), wood, Vector3(sx * 1.45, 0.7, 0.2))

	L.part(s, L.rbox(Vector3(3.5, 0.14, 2.7), 0.06), awn, Vector3(0, 3.05, 0.25), Vector3(-14, 0, 0))
	for i in 8:
		var x: = -1.6 + i * (3.2 / 7.0)
		L.part(s, L.sph(0.22, 10), L.mat(c if i % 2 == 0 else WHITE), Vector3(x, 2.66, 1.58), Vector3.ZERO, Vector3(1, 0.8, 0.5))

	# placa alta: a câmera do chafariz (Fase 6) vê a barraca de frente, quase na
	# altura do balcão, e a placa precisa ficar acima dos mascotes
	L.part(s, L.rbox(Vector3(2.6, 0.72, 0.14), 0.07), L.mat(CREAM), Vector3(0, SIGN_Y, -0.55))
	L.part(s, L.rbox(Vector3(2.76, 0.86, 0.1), 0.07), L.mat(c), Vector3(0, SIGN_Y, -0.63))
	for sx in [-1.0, 1.0]:
		L.part(s, L.cyl(0.05, 0.05, SIGN_Y - 3.2, 6), L.mat(WHITE), Vector3(sx * 1.0, (SIGN_Y + 3.2) * 0.5, -0.68))
	var lbl: = Label3D.new()
	lbl.text = title
	lbl.font = L.font(800)
	lbl.font_size = 64
	lbl.pixel_size = 0.0055
	lbl.modulate = c.darkened(0.55)
	lbl.outline_size = 0
	lbl.width = 440
	lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	lbl.position = Vector3(0, SIGN_Y, -0.47)
	lbl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Fase 7: mede só no tamanho 64 e escala (a largura é proporcional ao
	# tamanho). Medir em cada tamanho rasterizava as letras em até 9 tamanhos:
	# 50–400 ms por barraca, o maior engasgo da entrada da vilinha. A folga de
	# 1,5 px cobre o arredondamento (dá o mesmo tamanho que antes em todas).
	var w64: = L.font(800).get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x
	var fs: = 64
	while fs > 30 and w64 * fs / 64.0 > 2.4 / 0.0055 + 1.5:
		fs -= 4
	lbl.font_size = fs
	s.add_child(lbl)

	var m: = Node3D.new()
	m.name = "mascote"
	flat.add_child(m)
	mascot(m, id, c)

	m.set_meta("follow", s)

	return s



static func mascot(m: Node3D, id: String, c: Color) -> void :
	match id:
		"pesca":

			var f: = L.pivot(m, Vector3(0, 4.75, 0.4), Vector3(0, 0, 18))
			L.part(f, L.sph(0.5, 14), L.mat(Color(0.35, 0.75, 0.98), {"p": L.P_SPOTS, "c2": Color(0.2, 0.5, 0.85), "s": 3.0, "gloss": 0.4}), Vector3.ZERO, Vector3.ZERO, Vector3(1.5, 0.95, 0.65))
			L.part(f, L.prism([Vector2(0, 0), Vector2(-0.6, 0.45), Vector2(-0.6, -0.45)], 0.12), L.mat(Color(1.0, 0.55, 0.2)), Vector3(-0.65, 0, 0))
			L.part(f, L.prism([Vector2(-0.2, 0), Vector2(0.2, 0), Vector2(0, 0.35)], 0.08), L.mat(Color(1.0, 0.55, 0.2)), Vector3(0, 0.42, 0))
			eyes(f, Vector3(0.45, 0.12, 0.2), 0.13, 0.0)
			L.part(f, L.torus(0.06, 0.12), L.mat(Color(0.9, 0.3, 0.35)), Vector3(0.74, -0.12, 0), Vector3(0, 0, 90))

			L.part(m, L.cyl(0.03, 0.05, 2.6, 6), planks(DARK), Vector3(-1.1, 2.1, 1.0), Vector3(-10, 0, -35))
			L.part(m, L.sph(0.13, 8), L.mat(RED), Vector3(-0.2, 1.4, 1.3))
		"catapulta":

			var y: = L.pivot(m, Vector3(0.95, 3.4, 0.5))
			L.part(y, L.cyl(0.1, 0.12, 1.0, 8), planks(), Vector3(0, 0.5, 0))
			for sx in [-1.0, 1.0]:
				L.part(y, L.cyl(0.08, 0.1, 0.9, 8), planks(), Vector3(sx * 0.28, 1.3, 0), Vector3(0, 0, - sx * 25))
			L.part(y, L.rbox(Vector3(0.9, 0.08, 0.08), 0.03), L.mat(Color(0.9, 0.25, 0.3)), Vector3(0, 1.55, 0.25))
			L.part(y, L.sph(0.4, 14), L.mat(CREAM, {"p": L.P_SPOTS, "c2": Color(0.92, 0.82, 0.65), "s": 4.0}), Vector3(0, 1.6, 0.55), Vector3.ZERO, Vector3(0.82, 1.05, 0.82))
			eyes(y, Vector3(0, 1.72, 0.85), 0.09, 0.12)
			L.part(m, L.sph(0.32, 12), L.mat(CREAM), Vector3(-0.9, 1.4, 1.0), Vector3.ZERO, Vector3(0.82, 1.05, 0.82))
			L.part(m, L.sph(0.32, 12), L.mat(Color(1.0, 0.55, 0.15), {"p": L.P_RIBS, "c2": Color(0.9, 0.4, 0.1), "s": 3.0}), Vector3(0.9, 1.4, 1.0))
		"sobrevivente":

			var sc: = L.pivot(m, Vector3(0, 3.4, 0.2))
			L.part(sc, L.cyl(0.07, 0.07, 2.0, 6), planks(DARK), Vector3(0, 0.8, 0))
			L.part(sc, L.cyl(0.06, 0.06, 1.8, 6), planks(DARK), Vector3(0, 1.2, 0), Vector3(0, 0, 90))
			L.part(sc, L.rbox(Vector3(0.9, 0.8, 0.4), 0.15), L.mat(Color(0.35, 0.55, 0.85), {"p": L.P_STRIPES, "c2": Color(0.85, 0.3, 0.25), "s": 4.0}), Vector3(0, 1.15, 0))
			L.part(sc, L.sph(0.38, 12), L.mat(Color(0.93, 0.8, 0.5), {"p": L.P_STRAW, "c2": Color(0.8, 0.62, 0.3), "s": 3.0}), Vector3(0, 1.85, 0))
			eyes(sc, Vector3(0, 1.92, 0.3), 0.1, 0.13)
			L.part(sc, L.cyl(0.0, 0.55, 0.6, 12), L.mat(Color(0.75, 0.55, 0.25), {"p": L.P_STRAW, "c2": Color(0.6, 0.4, 0.2), "s": 3.0}), Vector3(0, 2.38, 0))
			L.part(sc, L.cyl(0.75, 0.75, 0.06, 14), L.mat(Color(0.75, 0.55, 0.25)), Vector3(0, 2.1, 0))
			for sx in [-1.0, 1.0]:
				L.part(sc, L.sph(0.14, 8), L.mat(Color(0.98, 0.82, 0.3), {"p": L.P_STRAW, "s": 4.0}), Vector3(sx * 0.95, 1.2, 0))
		"cozinha":

			var p: = L.pivot(m, Vector3(0, 3.75, 0.5))
			L.part(p, L.cyl(0.6, 0.5, 0.75, 16), L.mat(Color(0.3, 0.3, 0.34), {"gloss": 0.6}), Vector3(0, 0.38, 0))
			L.part(p, L.cyl(0.55, 0.55, 0.06, 16), L.mat(Color(0.95, 0.45, 0.2)), Vector3(0, 0.74, 0))
			for sx in [-1.0, 1.0]:
				L.part(p, L.torus(0.06, 0.14), L.mat(Color(0.3, 0.3, 0.34)), Vector3(sx * 0.66, 0.55, 0), Vector3(90, 0, 0))
			for i in 3:
				L.part(p, L.sph(0.22 + i * 0.06, 10), L.mat(WHITE, {"rim": 0.5}), Vector3(-0.15 + i * 0.15, 1.0 + i * 0.35, 0))
			L.part(p, L.cyl(0.04, 0.04, 1.2, 6), planks(), Vector3(0.25, 1.0, 0), Vector3(0, 0, -25))

			L.part(m, L.cyl(0.25, 0.25, 0.35, 12), L.mat(WHITE), Vector3(-0.9, 1.3, 1.0))
			L.part(m, L.sph(0.33, 12), L.mat(WHITE), Vector3(-0.9, 1.6, 1.0), Vector3.ZERO, Vector3(1, 0.7, 1))
		"carrocas":

			var k: = L.pivot(m, Vector3(0, 3.65, 0.4), Vector3(0, 20, 0))
			L.part(k, L.rbox(Vector3(1.5, 0.55, 0.9), 0.1), L.mat(Color(0.95, 0.45, 0.2), {"p": L.P_PLANKS, "c2": Color(0.75, 0.3, 0.12), "s": 3.0}), Vector3(0, 0.65, 0))
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					L.part(k, L.cyl(0.3, 0.3, 0.12, 14), L.mat(DARK), Vector3(sx * 0.5, 0.32, sz * 0.5), Vector3(90, 0, 0))
					L.part(k, L.cyl(0.1, 0.1, 0.14, 8), L.mat(GOLD), Vector3(sx * 0.5, 0.32, sz * 0.5), Vector3(90, 0, 0))
			L.part(k, L.prism([Vector2(0.0, 0.35), Vector2(0.0, -0.35), Vector2(0.45, 0.0)], 0.1), L.mat(GOLD), Vector3(0.35, 1.25, 0.0))
			L.part(k, L.rbox(Vector3(0.5, 0.22, 0.1), 0.04), L.mat(GOLD), Vector3(0.0, 1.25, 0.0))
		"dado":

			for i in 2:
				var dd: = L.pivot(m, Vector3(-0.5 + i * 1.05, 4.15 + i * 0.1, 0.4), Vector3(15 + i * 20, 25 - i * 50, 10))
				L.part(dd, L.rbox(Vector3(0.8, 0.8, 0.8), 0.14), L.mat(WHITE), Vector3.ZERO)
				var pips: = [[Vector3(0, 0, 0.41)], [Vector3(0.41, 0.2, 0.2), Vector3(0.41, -0.2, -0.2)], [Vector3(0.2, 0.41, 0.2), Vector3(0, 0.41, 0), Vector3(-0.2, 0.41, -0.2)]]
				for face: Array in pips:
					for pp: Vector3 in face:
						L.part(dd, L.sph(0.08, 8), L.mat(RED), pp, Vector3.ZERO, Vector3(1, 1, 1) - pp.abs().normalized() * 0.55)
		"bando":

			var cr: = L.pivot(m, Vector3(0, 3.95, 0.3))
			L.part(cr, L.cyl(0.55, 0.5, 0.45, 16), L.mat(GOLD, {"gloss": 0.7}), Vector3(0, 0.22, 0))
			for i in 6:
				var a: = TAU * i / 6.0
				L.part(cr, L.cyl(0.0, 0.14, 0.4, 6), L.mat(GOLD, {"gloss": 0.7}), Vector3(sin(a) * 0.5, 0.62, cos(a) * 0.5))
				L.part(cr, L.sph(0.07, 6), L.mat(RED), Vector3(sin(a) * 0.53, 0.25, cos(a) * 0.53))
			for i in 3:
				var ch: = L.pivot(m, Vector3(-0.9 + i * 0.9, 1.28, 1.05))
				L.part(ch, L.sph(0.22, 10), L.mat(Color(1.0, 0.88, 0.3)), Vector3.ZERO)
				L.part(ch, L.cyl(0.0, 0.06, 0.12, 6), L.mat(Color(1.0, 0.5, 0.1)), Vector3(0, -0.02, 0.24), Vector3(90, 0, 0))
				eyes(ch, Vector3(0, 0.08, 0.16), 0.06, 0.08)
		"cercadinho":

			var b: = L.pivot(m, Vector3(-0.6, 3.6, 0.4))
			var cells: = [[0, 0, GREEN], [1, 0, GREEN], [2, 0, GREEN], [2, 1, GREEN], [0, 1, Color(1.0, 0.7, 0.2)], [0, 2, Color(1.0, 0.7, 0.2)], [1, 1, Color(0.4, 0.65, 1.0)]]
			for cc: Array in cells:
				L.part(b, L.rbox(Vector3(0.52, 0.52, 0.52), 0.1), L.mat(cc[2]), Vector3(cc[0] * 0.56, cc[1] * 0.56 + 0.3, 0))

			L.part(m, L.sph(0.32, 12), L.mat(WHITE, {"p": L.P_SPOTS, "c2": Color(0.9, 0.88, 0.86), "s": 5.0}), Vector3(1.0, 1.4, 1.0), Vector3.ZERO, Vector3(1.2, 1, 1))
			L.part(m, L.sph(0.16, 10), L.mat(INK.lightened(0.15)), Vector3(1.3, 1.5, 1.2))
		"resgate":

			var p: = L.pivot(m, Vector3(0, 3.7, 0.4), Vector3(0, 0, -20))
			L.part(p, L.cyl(0.08, 0.08, 1.6, 8), L.mat(GOLD, {"gloss": 0.7}), Vector3(0, 0.8, 0))
			L.part(p, L.torus(0.1, 0.24), L.mat(GOLD, {"gloss": 0.7}), Vector3(0, 1.75, 0), Vector3(90, 0, 0))
			L.part(m, L.sph(0.34, 12), glow(Color(1.0, 0.4, 0.1)), Vector3(0.8, 4.0, 0.4), Vector3.ZERO, Vector3(1, 1.2, 1))
			L.part(m, L.sph(0.3, 12), L.mat(Color(0.75, 0.56, 0.3), {"p": L.P_SPOTS, "c2": Color(0.55, 0.38, 0.2), "s": 6.0}), Vector3(-0.8, 3.95, 0.4))
		"expedicao":

			var lp: = L.pivot(m, Vector3(-0.3, 3.65, 0.4))
			L.part(lp, L.cyl(0.3, 0.35, 0.1, 10), L.mat(DARK), Vector3(0, 0.05, 0))
			L.part(lp, L.cyl(0.24, 0.24, 0.6, 10), glow(Color(1.0, 0.82, 0.35)), Vector3(0, 0.4, 0))
			L.part(lp, L.cyl(0.05, 0.38, 0.3, 10), L.mat(DARK), Vector3(0, 0.85, 0))
			L.part(lp, L.torus(0.05, 0.12), L.mat(DARK), Vector3(0, 1.08, 0), Vector3(90, 0, 0))
			for i in 2:
				var mx: = 0.6 + i * 0.5
				L.part(m, L.cyl(0.09, 0.11, 0.4 + i * 0.2, 8), L.mat(CREAM), Vector3(mx, 3.85 + i * 0.1, 0.4))
				L.part(m, L.sph(0.3 - i * 0.05, 12), L.mat(Color(0.9, 0.25, 0.3), {"p": L.P_DOTS, "c2": WHITE, "s": 5.0}), Vector3(mx, 4.08 + i * 0.2, 0.4), Vector3.ZERO, Vector3(1, 0.6, 1))
		"combo":

			L.part(m, L.cyl(0.0, 0.3, 1.0, 10), L.mat(Color(1.0, 0.5, 0.1), {"p": L.P_RIBS, "c2": Color(0.85, 0.35, 0.05), "s": 4.0}), Vector3(-0.8, 4.2, 0.4), Vector3(180, 0, 15))
			L.part(m, L.sph(0.22, 8), L.mat(GREEN), Vector3(-0.85, 4.8, 0.4), Vector3.ZERO, Vector3(0.8, 1.2, 0.8))
			L.part(m, L.sph(0.42, 14), L.mat(Color(0.95, 0.2, 0.15), {"gloss": 0.5}), Vector3(0.05, 4.05, 0.45))
			L.part(m, L.cyl(0.0, 0.2, 0.15, 6), L.mat(GREEN), Vector3(0.05, 4.48, 0.45))
			L.part(m, L.cap(0.24, 1.0), L.mat(Color(1.0, 0.85, 0.25), {"p": L.P_DOTS, "c2": Color(0.95, 0.7, 0.1), "s": 7.0}), Vector3(0.85, 4.2, 0.4), Vector3(0, 0, -12))
			eyes(m, Vector3(0.05, 4.12, 0.84), 0.09, 0.13)
		_:
			L.part(m, L.sph(0.5, 12), L.mat(c), Vector3(0, 4.1, 0.4))



static func follow_mascots(flat: Node3D) -> void :
	for m: Node in flat.get_children():
		if m.has_meta("follow"):
			var s: Node3D = m.get_meta("follow")
			(m as Node3D).transform = s.transform
			m.remove_meta("follow")



static func _lamp(casters: Node3D, flat: Node3D, p: Vector3) -> Vector3:
	var iron: = L.mat(Color(0.2, 0.32, 0.28), {"gloss": 0.4})
	L.part(casters, L.cyl(0.08, 0.12, 3.2, 8), iron, p + Vector3(0, 1.6, 0))
	L.part(casters, L.cyl(0.22, 0.26, 0.16, 10), iron, p + Vector3(0, 0.08, 0))
	L.part(flat, L.sph(0.3, 12), glow(Color(1.0, 0.86, 0.45)), p + Vector3(0, 3.4, 0))
	L.part(flat, L.cyl(0.05, 0.3, 0.18, 10), iron, p + Vector3(0, 3.72, 0))
	return p + Vector3(0, 3.3, 0)


static func plaza(casters: Node3D, flat: Node3D, stalls: Dictionary) -> void :
	follow_mascots(flat)
	_fountain(casters, flat)
	# Fase 6: a câmera mora em cima do chafariz, então o mastro, os postes da
	# praça e os varais que saíam dele ficariam colados na lente: saíram.
	var ring: = {}
	for a: float in RING_LAMPS:
		ring[a] = _lamp(casters, flat, at(a, RING_R1 + 0.3))

	var flags: = {}
	# varal de bandeirinhas de placa em placa, por cima do vão entre barracas
	# vizinhas (na altura dos olhos, na frente delas, cortaria a vista da câmera)
	var ids: = stalls.keys()
	for i in ids.size():
		var sa: Node3D = stalls[ids[i]]["node"]
		var sb: Node3D = stalls[ids[(i + 1) % ids.size()]]["node"]
		if sa.position.distance_to(sb.position) > STALL_R * 0.6:
			continue
		var pa: = sa.transform * Vector3(1.38, SIGN_Y + 0.38, -0.6)
		var pb: = sb.transform * Vector3(-1.38, SIGN_Y + 0.38, -0.6)
		# o lado "direito" de uma é o mais perto da outra
		if (sa.transform * Vector3(-1.38, 0, 0)).distance_to(sb.position) < (sa.transform * Vector3(1.38, 0, 0)).distance_to(sb.position):
			pa = sa.transform * Vector3(-1.38, SIGN_Y + 0.38, -0.6)
			pb = sb.transform * Vector3(1.38, SIGN_Y + 0.38, -0.6)
		_string(flat, pa, pb, 0.9, flags, i)
	var tri: = L.prism([Vector2(-0.2, 0.0), Vector2(0.2, 0.0), Vector2(0.0, -0.42)], 0.03)
	for k: int in flags:
		var mm: = L.multimesh(flat.get_parent(), tri, L.mat(FLAGS[k], {"flag": 0.12, "foff": 0.25, "rim": 0.4}), flags[k])
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mm.name = "bandeirinhas_%d" % k
	_cart(casters, flat)


static func _fountain(casters: Node3D, flat: Node3D) -> void:
	var st: = L.mat(Color(0.9, 0.88, 0.84), {"p": L.P_BRICKS, "c2": Color(0.75, 0.72, 0.68), "s": 1.6})
	var rim: = L.mat(CREAM)
	var water: = L.mat(Color(0.35, 0.72, 0.98), {"gloss": 0.9, "emit": 0.12, "rim": 0.6})
	L.part(casters, L.cyl(2.45, 2.55, 0.62, 36), st, Vector3(0, 0.36, 0))
	L.part(casters, L.cyl(2.62, 2.62, 0.14, 36), rim, Vector3(0, 0.72, 0))
	L.part(flat, L.cyl(2.3, 2.3, 0.08, 36), water, Vector3(0, 0.66, 0))
	L.part(casters, L.cyl(0.42, 0.6, 1.4, 14), st, Vector3(0, 1.3, 0))
	L.part(casters, L.cyl(1.2, 0.5, 0.38, 24), rim, Vector3(0, 2.05, 0))
	L.part(flat, L.cyl(1.05, 1.05, 0.06, 24), water, Vector3(0, 2.22, 0))
	L.part(casters, L.cyl(0.22, 0.32, 0.7, 12), st, Vector3(0, 2.55, 0))
	L.part(casters, L.cyl(0.6, 0.25, 0.22, 16), rim, Vector3(0, 2.95, 0))


# Carrocinha de pipoca na vaga ao lado da entrada.
static func _cart(casters: Node3D, flat: Node3D) -> void:
	var c: = L.pivot(casters, at(CART_A, STALL_R - 0.6))
	c.name = "carrocinha_pipoca"
	var front: = - c.position.normalized()
	c.rotation.y = atan2(front.x, front.z)
	var stripes: = L.mat(RED, {"p": L.P_STRIPES, "c2": WHITE, "s": 2.2})
	L.part(c, L.rbox(Vector3(2.0, 1.0, 1.1), 0.1), stripes, Vector3(0, 0.95, 0))
	for sx in [-1.0, 1.0]:
		L.part(c, L.cyl(0.42, 0.42, 0.12, 16), L.mat(DARK), Vector3(sx * 1.08, 0.45, 0), Vector3(0, 0, 90))
		L.part(c, L.cyl(0.14, 0.14, 0.16, 8), L.mat(GOLD), Vector3(sx * 1.08, 0.45, 0), Vector3(0, 0, 90))
		for sz in [-1.0, 1.0]:
			L.part(c, L.cyl(0.05, 0.05, 1.5, 6), L.mat(WHITE), Vector3(sx * 0.9, 2.2, sz * 0.48))
	L.part(c, L.rbox(Vector3(1.3, 0.85, 0.85), 0.06), L.mat(CREAM), Vector3(0, 1.88, 0))
	var pop: = L.mat(Color(1.0, 0.93, 0.6), {"p": L.P_SPOTS, "c2": Color(1.0, 0.8, 0.3), "s": 6.0})
	for i in 9:
		L.part(flat, L.sph(0.2, 8), pop, c.position + c.basis * Vector3(-0.45 + (i % 3) * 0.45, 2.32 + (i / 3) * 0.06, -0.25 + (i / 3) * 0.25))
	L.part(c, L.rbox(Vector3(2.4, 0.14, 1.5), 0.06), stripes, Vector3(0, 3.0, 0))
	L.part(c, L.sph(0.22, 10), L.mat(GOLD, {"gloss": 0.8}), Vector3(0, 3.2, 0))
	var lbl: = Label3D.new()
	lbl.name = "placa_pipoca"
	lbl.text = "Pipoca"
	lbl.font = L.font(800)
	lbl.font_size = 64
	lbl.pixel_size = 0.006
	lbl.modulate = Color(0.55, 0.08, 0.1)
	lbl.outline_size = 10
	lbl.outline_modulate = WHITE
	lbl.position = c.position + c.basis * Vector3(0, 1.0, 0.58)
	lbl.rotation.y = c.rotation.y
	lbl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	casters.get_parent().add_child(lbl)




# ---------------------------------------------------------------- vida (coisas que mexem)
# Tudo aqui é MultiMesh (um desenho por material) com as posições recalculadas
# a cada quadro: balões balançando, gotas do chafariz e os mascotes que acenam
# na porta das barracas.

const BALLOON_STALLS: = ["pesca", "dado", "cozinha", "bando", "carrocas", "sobrevivente"]


static func _mm(parent: Node3D, nm: String, mesh: Mesh, m: Material, count: int) -> MultiMesh:
	var xf: Array = []
	for i in count:
		xf.append(Transform3D())
	var mi: = L.multimesh(parent, mesh, m, xf)
	mi.name = nm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# as instâncias se mexem: um AABB folgado evita sumir na borda da tela
	mi.custom_aabb = AABB(Vector3(-60, -2, -60), Vector3(120, 20, 120))
	return mi.multimesh


static func life(parent: Node3D, stalls: Dictionary) -> Dictionary:
	var g: = {"balloons": [], "greeters": [], "mm": {}}
	var mms: Dictionary = g["mm"]
	var unit: = L.sph(1.0, 12)
	# balões: âncora no mundo + ponto de cima (relativo à âncora)
	var bl: Array = g["balloons"]
	for id: String in BALLOON_STALLS:
		if not stalls.has(id):
			continue
		var s: Node3D = stalls[id]["node"]
		for b in 3:
			var top: = Vector3(1.55 + b * 0.25, 4.2 + b * 0.45, 1.25 - b * 0.15)
			var anchor: = Vector3(1.45, 2.9, 1.2)
			bl.append({"a": s.transform * anchor, "off": s.basis * (top - anchor), "c": (b + id.length()) % FLAGS.size(), "ph": bl.size() * 1.7})
	var cart: = at(CART_A, STALL_R - 0.6)
	for b in 6:
		var ang: = TAU * b / 6.0
		var off: = Vector3(cos(ang) * 0.45, 2.0 + (b % 2) * 0.4, sin(ang) * 0.45)
		bl.append({"a": cart + Vector3(0, 3.1, 0) - cart.normalized() * 0.3, "off": off, "c": b % FLAGS.size(), "ph": bl.size() * 1.3})
	var per_c: = {}
	for b: Dictionary in bl:
		per_c[b["c"]] = int(per_c.get(b["c"], 0)) + 1
	for k: int in per_c:
		mms["balao_%d" % k] = _mm(parent, "baloes_%d" % k, unit, L.mat(FLAGS[k], {"gloss": 0.6}), per_c[k])
	mms["fio"] = _mm(parent, "baloes_fios", L.cyl(1.0, 1.0, 1.0, 4), L.mat(WHITE), bl.size())
	# gotas do chafariz: duas quedas (bacia de cima -> do meio -> tanque). A câmera
	# mora em cima do chafariz (Fase 6) e as gotas ficariam coladas na lente:
	# continuam existindo, mas escondidas.
	mms["gota"] = _mm(parent, "chafariz_gotas", L.sph(1.0, 6), L.mat(Color(0.7, 0.9, 1.0), {"emit": 0.5, "rim": 0.6}), 36)
	(parent.get_node("chafariz_gotas") as Node3D).visible = false
	# mascotes na porta
	var gl: Array = g["greeters"]
	var i: = 0
	for id: String in stalls:
		var s: Node3D = stalls[id]["node"]
		var xf: = s.transform * Transform3D(Basis(Vector3.UP, 0.35), Vector3(-2.25, 0.0, 1.35))
		gl.append({"xf": xf, "shirt": i % FLAGS.size(), "ph": i * 1.37, "id": id})
		i += 1
	var shirts: = {}
	for gg: Dictionary in gl:
		shirts[gg["shirt"]] = int(shirts.get(gg["shirt"], 0)) + 1
	for k: int in shirts:
		mms["roupa_%d" % k] = _mm(parent, "mascotes_roupa_%d" % k, unit, L.mat(FLAGS[k], {"p": L.P_DOTS, "c2": WHITE, "s": 5.0}), shirts[k])
	mms["pele"] = _mm(parent, "mascotes_pele", unit, L.mat(Color(1.0, 0.86, 0.68), {"rim": 0.4}), gl.size() * 7)
	mms["olho"] = _mm(parent, "mascotes_olhos", unit, L.mat(WHITE, {"gloss": 0.5}), gl.size() * 2)
	mms["tinta"] = _mm(parent, "mascotes_tinta", unit, L.mat(INK, {"gloss": 1.0, "rim": 0.0}), gl.size() * 5)
	mms["chapeu"] = _mm(parent, "mascotes_chapeu", L.cyl(0.0, 1.0, 1.0, 10), L.mat(GOLD, {"p": L.P_STRIPES, "c2": RED, "s": 4.0}), gl.size())
	animate(g, 0.0)
	return g


static func _ell(p: Vector3, s: Vector3, b: = Basis()) -> Transform3D:
	return Transform3D(b * Basis.from_scale(s), p)


static func animate(g: Dictionary, t: float) -> void:
	var mms: Dictionary = g["mm"]
	# balões
	var cnt: = {}
	var fio: MultiMesh = mms["fio"]
	var bi: = 0
	for b: Dictionary in g["balloons"]:
		var ph: float = b["ph"]
		var off: Vector3 = b["off"]
		var sway: = Basis(Vector3.FORWARD, sin(t * 1.3 + ph) * 0.12) * Basis(Vector3.RIGHT, sin(t * 0.9 + ph * 1.7) * 0.1)
		var a: Vector3 = b["a"]
		var top: = a + sway * off
		var k: int = b["c"]
		var key: = "balao_%d" % k
		var n: int = cnt.get(key, 0)
		cnt[key] = n + 1
		(mms[key] as MultiMesh).set_instance_transform(n, _ell(top, Vector3(0.3, 0.35, 0.3), Basis(Vector3.FORWARD, sin(t * 1.3 + ph) * 0.12)))
		var dir: = top - a
		var up: = dir.normalized()
		var side: = up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		fio.set_instance_transform(bi, Transform3D(Basis(side * 0.012, dir * 0.94, up.cross(side) * 0.012), a + dir * 0.47))
		bi += 1
	# gotas
	var gota: MultiMesh = mms["gota"]
	for i in 36:
		var tier: = i % 2
		var dir_a: = TAU * float(int(i / 2.0) % 6) / 6.0 + tier * 0.5
		var u: = fposmod(t * 0.8 + float(int(i / 12.0)) / 3.0, 1.0)
		var r0: = 0.55 if tier == 0 else 1.15
		var r1: = 1.0 if tier == 0 else 2.05
		var y0: = 2.98 if tier == 0 else 2.2
		var y1: = 2.24 if tier == 0 else 0.7
		var r: = lerpf(r0, r1, u)
		var y: = y0 + (y1 - y0) * u * u + 0.35 * 4.0 * u * (1.0 - u)
		gota.set_instance_transform(i, _ell(Vector3(cos(dir_a) * r, y, sin(dir_a) * r), Vector3.ONE * (0.07 + 0.03 * (1.0 - u))))
	# mascotes acenando
	var ci: = {"pele": 0, "olho": 0, "tinta": 0, "chapeu": 0}
	for gg: Dictionary in g["greeters"]:
		var xf: Transform3D = gg["xf"]
		var ph: float = gg["ph"]
		var bob: = absf(sin(t * 2.6 + ph)) * 0.05
		var lean: = Basis(Vector3.FORWARD, sin(t * 1.3 + ph) * 0.06)
		var put: = func(key: String, p: Vector3, s: Vector3, b: = Basis()) -> void:
			var idx: int = ci.get(key, 0)
			ci[key] = idx + 1
			(mms[key] as MultiMesh).set_instance_transform(idx, xf * _ell(lean * (p + Vector3(0, bob, 0)), s, lean * b))
		var rk: = "roupa_%d" % int(gg["shirt"])
		var rn: int = ci.get(rk, 0)
		ci[rk] = rn + 1
		(mms[rk] as MultiMesh).set_instance_transform(rn, xf * _ell(lean * Vector3(0, 0.58 + bob, 0), Vector3(0.42, 0.5, 0.4), lean))
		put.call("pele", Vector3(0, 1.24, 0), Vector3(0.34, 0.32, 0.32))
		for sx: float in [-1.0, 1.0]:
			put.call("pele", Vector3(sx * 0.24, 1.5, -0.02), Vector3(0.12, 0.12, 0.08))
			put.call("olho", Vector3(sx * 0.12, 1.29, 0.26), Vector3(0.085, 0.1, 0.06))
			put.call("tinta", Vector3(sx * 0.12, 1.28, 0.315), Vector3(0.045, 0.05, 0.03))
			put.call("tinta", Vector3(sx * 0.18, 0.07, 0.08), Vector3(0.15, 0.08, 0.2))
			# braço: o de fora (sx = -1) acena de tempos em tempos
			var up_k: = clampf(sin(t * 0.8 + ph) * 2.5 + 0.8, 0.0, 1.0) if sx < 0.0 else 0.0
			var ang: = lerpf(0.35, 2.55, up_k) + up_k * 0.4 * sin(t * 10.0 + ph)
			var sh: = Vector3(sx * 0.36, 0.86, 0.0)
			var dir: = Vector3(sx * sin(ang), - cos(ang), 0.0)
			put.call("pele", sh + dir * 0.24, Vector3(0.09, 0.27, 0.09), Basis(Vector3.BACK, PI + sx * ang))
			put.call("pele", sh + dir * 0.52, Vector3(0.12, 0.12, 0.12))
		put.call("tinta", Vector3(0, 1.13, 0.31), Vector3(0.07, 0.035, 0.03))
		put.call("chapeu", Vector3(0, 1.72, 0), Vector3(0.2, 0.42, 0.2), Basis(Vector3.FORWARD, 0.15))



static func _string(parent: Node3D, a: Vector3, b: Vector3, sag: float, flags: Dictionary, color0: int) -> void :
	var segs: = 8
	var pts: Array = []
	for i in segs + 1:
		var t: = float(i) / segs
		pts.append(a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0))
	var cm: = L.mat(Color(0.95, 0.92, 0.85))
	for i in segs:
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[i + 1]
		var mid: = (p0 + p1) * 0.5
		var mi: = L.part(parent, L.cyl(0.025, 0.025, 1.0, 4), cm, mid)
		var dir: = (p1 - p0)
		var up: = dir.normalized()
		var side: = up.cross(Vector3.UP if absf(up.y) < 0.95 else Vector3.RIGHT).normalized()
		var fwd: = side.cross(up).normalized()
		mi.basis = Basis(side, up * dir.length(), fwd)
	var count: = int(a.distance_to(b) / 0.75)
	for i in count:
		var t: = (i + 0.5) / count
		var p: = a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		var dx: = (b - a)
		dx.y = 0.0
		dx = dx.normalized() if dx.length() > 0.01 else Vector3.RIGHT
		var bz: = dx.cross(Vector3.UP).normalized()
		var k: int = (color0 + i) % FLAGS.size()
		if not flags.has(k):
			flags[k] = []
		flags[k].append(Transform3D(Basis(dx, Vector3.UP, bz), p))



static func ferris_wheel(parent: Node3D) -> Dictionary:
	var base: = Node3D.new()
	base.name = "roda_gigante"
	base.position = Vector3(0, 0, WHEEL_Z)
	parent.add_child(base)
	var legs: = Node3D.new()
	base.add_child(legs)
	var hub_y: = 8.0
	var leg_m: = L.mat(Color(0.95, 0.95, 0.98), {"gloss": 0.4})
	for sz in [-1.0, 1.0]:
		for sx in [-1.0, 1.0]:
			var foot: = Vector3(sx * 3.4, 0, sz * 1.3)
			var top: = Vector3(0, hub_y, sz * 0.75)
			var mi: = L.part(legs, L.cyl(0.18, 0.24, 1.0, 8), leg_m, (foot + top) * 0.5)
			var up: = (top - foot)
			var side: = up.normalized().cross(Vector3.FORWARD).normalized()
			mi.basis = Basis(side, up, side.cross(up).normalized())
	L.part(legs, L.cyl(0.3, 0.3, 1.9, 12), L.mat(GOLD, {"gloss": 0.6}), Vector3(0, hub_y, 0), Vector3(90, 0, 0))
	L.part(legs, L.rbox(Vector3(9.0, 0.4, 3.4), 0.12), L.mat(Color(0.86, 0.2, 0.25), {"p": L.P_STRIPES, "c2": WHITE, "s": 1.5}), Vector3(0, 0.2, 0))
	L.bake(legs)
	shadow_proxy(legs)
	var wheel: = Node3D.new()
	wheel.name = "roda"
	wheel.position = Vector3(0, hub_y, 0)
	base.add_child(wheel)
	var r: = 6.0
	var rim: = L.mat(Color(0.95, 0.35, 0.55), {"gloss": 0.4})
	for sz in [-0.55, 0.55]:
		L.part(wheel, L.torus(r - 0.12, r + 0.12), rim, Vector3(0, 0, sz), Vector3(90, 0, 0))
		L.part(wheel, L.torus(2.0, 2.18), L.mat(GOLD), Vector3(0, 0, sz), Vector3(90, 0, 0))
	var spoke: = L.mat(WHITE)
	var bulbs: = glow(Color(1.0, 0.9, 0.5))
	for i in 10:
		var a: = TAU * i / 10.0
		for sz in [-0.55, 0.55]:
			L.part(wheel, L.cyl(0.06, 0.06, r, 6), spoke, Vector3(cos(a), sin(a), 0) * r * 0.5 + Vector3(0, 0, sz), Vector3(0, 0, rad_to_deg(a) - 90.0))
	for i in 20:
		var a: = TAU * (i + 0.5) / 20.0
		L.part(wheel, L.sph(0.16, 8), bulbs, Vector3(cos(a), sin(a), 0) * r + Vector3(0, 0, 0.6))
	L.part(wheel, L.sph(0.55, 14), L.mat(RED, {"gloss": 0.6}), Vector3(0, 0, 0.9))
	L.bake(wheel)
	shadow_proxy(wheel)

	var cab: = L.rbox(Vector3(1.1, 1.0, 1.0), 0.25)
	var gs: Array = []
	for k in 2:
		var xf: Array = []
		for i in 5:
			xf.append(Transform3D())
		var mm: = L.multimesh(base, cab, L.mat(FLAGS[k * 2] if k == 0 else BLUE, {"p": L.P_STRIPES, "c2": WHITE, "s": 2.5}), xf)
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gs.append(mm.multimesh)
	place_gondolas(wheel, gs)
	return {"wheel": wheel, "gondolas": gs}


static func place_gondolas(wheel: Node3D, gs: Array) -> void :
	var n: = 10
	for i in n:
		var a: = TAU * i / n + wheel.rotation.z
		var p: = wheel.position + Vector3(cos(a), sin(a), 0) * 6.0 + Vector3(0, -0.75, 0)
		var mm: MultiMesh = gs[i % 2]
		mm.set_instance_transform(int(i / 2.0), Transform3D(Basis(Vector3.FORWARD, sin(a * 3.0) * 0.05), p))



static func marker(parent: Node3D) -> Node3D:
	var m: = Node3D.new()
	m.name = "seta"
	parent.add_child(m)
	L.part(m, L.cyl(0.0, 0.42, 0.6, 12), glow(GOLD), Vector3(0, 0, 0), Vector3(180, 0, 0))
	L.part(m, L.cyl(0.18, 0.18, 0.5, 10), glow(GOLD), Vector3(0, 0.5, 0))
	L.bake(m)
	for c: Node in m.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m




# Sombra barata: para cada malha mesclada que projeta sombra, uma cópia só de
# posições (uma superfície, material único) que só desenha no mapa de sombra; a
# original para de projetar. Fase 7: uma por pedaço (antes, uma para tudo, que
# nunca era descartada pelo culling).
static func shadow_proxy(root: Node3D) -> void :
	for n: Node in root.get_children():
		var mi: = n as MeshInstance3D
		if mi == null or mi.mesh == null or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var verts: = PackedVector3Array()
		var norms: = PackedVector3Array()
		var idx: = PackedInt32Array()
		var nxf: = Transform3D(mi.transform.basis, Vector3.ZERO)
		for si in mi.mesh.get_surface_count():
			var arr: = mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var base: = verts.size()
			verts.append_array(mi.transform * v)
			norms.append_array(nxf * (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array))
			var ii: Variant = arr[Mesh.ARRAY_INDEX]
			var at: = idx.size()
			if ii == null or (ii as PackedInt32Array).is_empty():
				idx.resize(at + v.size())
				for k in v.size():
					idx[at + k] = base + k
			else:
				var pi: PackedInt32Array = ii
				idx.resize(at + pi.size())
				for k in pi.size():
					idx[at + k] = base + pi[k]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if verts.is_empty():
			continue
		var a: = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = verts
		a[Mesh.ARRAY_NORMAL] = norms
		a[Mesh.ARRAY_INDEX] = idx
		var m: = ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var out: = MeshInstance3D.new()
		out.name = "sombra_" + str(mi.name)
		out.mesh = m
		out.material_override = L.mat(Color(1, 1, 1))
		out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		root.add_child(out)
