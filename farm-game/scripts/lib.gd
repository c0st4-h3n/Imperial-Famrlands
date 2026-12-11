extends RefCounted


const P_FLAT: = 0
const P_PLANKS: = 1
const P_SPOTS: = 2
const P_SHINGLES: = 3
const P_STRIPES: = 4
const P_MOTTLE: = 5
const P_BRICKS: = 6
const P_STRAW: = 7
const P_RIBS: = 8
const P_DOTS: = 9

static var _toon: Shader
static var _mats: = {}
static var _meshes: = {}


static var _fonts: = {}
static var _keep: = {}


static var _pending: Array = []


# Fase 7: carrega scripts/recursos numa thread e guarda (L.keep("scripts")) para
# a sessão toda. Os 11 minigames (~33 mil linhas) eram compilados de novo a cada
# entrada na vilinha (o info() das barracas os carrega e, ao voltar para a
# ilha, ninguém mais os segurava): ~600 ms de quadro travado no PC.
static func prefetch(paths: Array) -> void:
	var kept: = keep("scripts")
	for p: String in paths:
		if kept.has(p) or _pending.has(p):
			continue
		if ResourceLoader.has_cached(p):
			kept[p] = load(p)
		elif ResourceLoader.load_threaded_request(p) == OK:
			_pending.append(p)


# Chamar todo quadro (barato): recolhe o que a thread terminou.
static func prefetch_tick() -> void:
	if _pending.is_empty():
		return
	for p: String in _pending.duplicate():
		var s: = ResourceLoader.load_threaded_get_status(p)
		if s == ResourceLoader.THREAD_LOAD_LOADED:
			keep("scripts")[p] = ResourceLoader.load_threaded_get(p)
			_pending.erase(p)
		elif s != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_pending.erase(p)


# Dicionário com nome que dura a sessão inteira (lib.gd fica carregado por
# todas as cenas). Fase 7: cache de moldes/terrenos entre ilha e vilinha.
static func keep(name: String) -> Dictionary:
	if not _keep.has(name):
		_keep[name] = {}
	return _keep[name]



static func font(weight: = 800) -> Font:
	if not _fonts.has(weight):
		var path: = "res://fonts/baloo2-%d.woff2" % weight
		var f: FontFile
		if ResourceLoader.exists(path):

			f = load(path)
		else:
			f = FontFile.new()
			f.data = FileAccess.get_file_as_bytes(path)
		f.generate_mipmaps = true
		_fonts[weight] = f
	return _fonts[weight]


static func mat(color: Color, o: = {}) -> ShaderMaterial:
	if _toon == null:
		_toon = load("res://shaders/toon.gdshader")
	var key: = str(color, o)
	if _mats.has(key):
		return _mats[key]
	var m: = ShaderMaterial.new()
	m.shader = _toon
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("albedo2", o.get("c2", color.darkened(0.3)))
	m.set_shader_parameter("pattern", o.get("p", 0))
	m.set_shader_parameter("pscale", o.get("s", 1.0))
	m.set_shader_parameter("wind", o.get("wind", 0.0))
	m.set_shader_parameter("flag", o.get("flag", 0.0))
	m.set_shader_parameter("foff", o.get("foff", 0.0))
	m.set_shader_parameter("gloss", o.get("gloss", 0.0))
	m.set_shader_parameter("rim", o.get("rim", 0.3))
	m.set_shader_parameter("emit", o.get("emit", 0.0))
	m.set_shader_parameter("grad", o.get("grad", 0.22))
	m.set_shader_parameter("baked", o.get("baked", 0.0))
	m.set_shader_parameter("noise_tex", noise_tex())
	m.set_meta("spec", [color, o])
	_mats[key] = m
	return m


static var _noise: ImageTexture



static func noise_tex() -> ImageTexture:
	if _noise == null:
		var r: = RandomNumberGenerator.new()
		r.seed = 4242
		var img: = Image.create(64, 64, false, Image.FORMAT_R8)
		for y in 64:
			for x in 64:
				img.set_pixel(x, y, Color(r.randf(), 0, 0))
		_noise = ImageTexture.create_from_image(img)
	return _noise




# Mescla as peças estáticas (MeshInstance3D com material toon, sem script) de
# `root` numa malha só, uma superfície por material: centenas de nós viram
# poucos draw calls. Os filhos com script (bichos, moinhos...) são mesclados
# cada um por si.
# `cell` (opcional): Callable(caixa: AABB) -> chave (caixa da peça já no
# espaço de `root`); sem ele, vale a meta "bake_z" de `root` (pedaços ao longo
# de z, ver cell_z). As peças com a mesma
# chave vão para a mesma malha: em vez de UMA malha gigante (que nunca sai da
# tela), sai uma por pedaço, e a GPU deixa de desenhar (e de projetar sombra
# de) os pedaços fora da câmera. Usado nas pontes e na vilinha.
# Fase 7: monta os arrays direto (Transform3D * PackedVector3Array, nativo) em
# vez de passar vértice por vértice no SurfaceTool: ~10x mais rápido, menos
# engasgo ao montar a vilinha e os modelos da ilha. Mesmo resultado visual.
static func bake(root: Node3D, cell: = Callable()) -> void :
	var found: Array = []
	var groups: Array = []
	_collect(root, Transform3D.IDENTITY, found, groups)
	if not cell.is_valid() and root.has_meta("bake_z"):
		cell = cell_z(float(root.get_meta("bake_z")))
	var bins: = {}         # chave da célula -> {material -> bin}
	var cells: Array = []  # chaves na ordem em que apareceram
	for pair: Array in found:
		var mi: MeshInstance3D = pair[0]
		var xf: Transform3D = pair[1]
		var m: = mi.material_override as ShaderMaterial
		if m == null or not m.has_meta("spec") or mi.mesh == null or mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			continue
		var spec: Array = m.get_meta("spec")
		var o: Dictionary = spec[1]

		if o.get("flag", 0.0) > 0.0 or o.get("baked", 0.0) > 0.0:
			continue
		var ck: Variant = 0
		if cell.is_valid():
			ck = cell.call(xf * mi.mesh.get_aabb())
		if not bins.has(ck):
			bins[ck] = {"order": []}
			cells.append(ck)
		var per: Dictionary = bins[ck]
		if not per.has(m):
			per[m] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c0": PackedFloat32Array(), "c1": PackedFloat32Array(), "i": PackedInt32Array()}
			per["order"].append(m)
		_bake_add(per[m], mi.mesh.surface_get_arrays(0), xf)
		if mi.get_child_count() == 0:
			mi.get_parent().remove_child(mi)
			mi.queue_free()
		else:
			mi.mesh = null
	for ck: Variant in cells:
		var per2: Dictionary = bins[ck]
		var mesh: = ArrayMesh.new()
		var out: = MeshInstance3D.new()
		var order: Array = per2["order"]
		for m2: ShaderMaterial in order:
			var b: Dictionary = per2[m2]
			var a: = []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = b["v"]
			a[Mesh.ARRAY_NORMAL] = b["n"]
			a[Mesh.ARRAY_CUSTOM0] = b["c0"]
			a[Mesh.ARRAY_CUSTOM1] = b["c1"]
			a[Mesh.ARRAY_INDEX] = b["i"]
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, BAKE_FORMAT)
		out.mesh = mesh
		for i in order.size():
			var spec2: Array = order[i].get_meta("spec")
			var o2: Dictionary = spec2[1].duplicate()
			o2["baked"] = 1.0
			out.set_surface_override_material(i, mat(spec2[0], o2))
		if cell.is_valid():
			out.name = "pedaco_%s" % str(ck)
		# nível de detalhe por distância (metas "lod_begin"/"lod_end" do grupo)
		if root.has_meta("lod_end"):
			out.visibility_range_end = float(root.get_meta("lod_end"))
			out.visibility_range_end_margin = 4.0
		if root.has_meta("lod_begin"):
			out.visibility_range_begin = float(root.get_meta("lod_begin"))
			out.visibility_range_begin_margin = 4.0
		root.add_child(out)
	for g: Node3D in groups:
		bake(g)


# Pedaços de `step` ao longo de z (pontes: só os trechos na tela são desenhados).
static func cell_z(step: float) -> Callable:
	return func(b: AABB) -> int: return int(floor(b.get_center().z / step))


# Quadrados de `step` no chão (x/z).
static func cell_grid(step: float) -> Callable:
	return func(b: AABB) -> Vector2i:
		var c: = b.get_center()
		return Vector2i(int(floor(c.x / step)), int(floor(c.z / step)))


# Fatias de pizza em volta da origem (vilinha: a câmera fica no centro e só vê
# ~1/3 do anel). O que é enorme ou fica perto do centro vai para a fatia "c".
static func cell_sector(n: int, center_r: float, big: float) -> Callable:
	return func(b: AABB) -> Variant:
		var c: = b.get_center()
		if b.size.length() > big or Vector2(c.x, c.z).length() < center_r:
			return "c"
		return int(floor(fposmod(atan2(c.x, c.z), TAU) / (TAU / n))) % n


const BAKE_FORMAT: = (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)


# Junta uma peça (arrays da superfície 0) no balde: posição e normal já
# transformadas; CUSTOM0/CUSTOM1 guardam a posição/normal originais (o toon usa
# para o padrão da textura procedural ficar preso à peça).
static func _bake_add(b: Dictionary, arr: Array, xf: Transform3D) -> void :
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: Variant = arr[Mesh.ARRAY_INDEX]
	var vb: PackedVector3Array = b["v"]
	var base: = vb.size()
	vb.append_array(xf * verts)
	# normal: inversa transposta (escala não uniforme); o motor guarda a normal
	# em octaedro, que já normaliza o comprimento
	b["n"].append_array(Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO) * norms)
	b["c0"].append_array(verts.to_byte_array().to_float32_array())
	b["c1"].append_array(norms.to_byte_array().to_float32_array())
	var ib: PackedInt32Array = b["i"]
	var flip: = xf.basis.determinant() < 0.0
	var count: int = idx.size() if idx != null and idx.size() > 0 else verts.size()
	var at: = ib.size()
	ib.resize(at + count)
	if idx != null and idx.size() > 0:
		var ii: PackedInt32Array = idx
		if flip:
			for k in range(0, count, 3):
				ib[at + k] = ii[k] + base
				ib[at + k + 1] = ii[k + 2] + base
				ib[at + k + 2] = ii[k + 1] + base
		else:
			for k in count:
				ib[at + k] = ii[k] + base
	else:
		for k in range(0, count, 3):
			ib[at + k] = base + k
			ib[at + k + 1] = base + (k + 2 if flip else k + 1)
			ib[at + k + 2] = base + (k + 1 if flip else k + 2)






const LOD_TINY: = 0.5
const LOD_SMALL: = 1.2
const LOD_TINY_END: = 48.0
const LOD_SMALL_END: = 90.0
const LOD_FADE: = 8.0


static func lod_tag(root: Node3D, no_shadow: = false, min_end: = 0.0) -> void :
	_lod_walk(root, Transform3D.IDENTITY, no_shadow, min_end)


static func _lod_walk(node: Node, xf: Transform3D, no_shadow: bool, min_end: float) -> void :
	for c in node.get_children():
		if not (c is Node3D):
			continue
		var n: = c as Node3D
		var cx: = xf * n.transform
		if n is GeometryInstance3D and not (n is Label3D or n is CPUParticles3D or n is GPUParticles3D):
			var size: = (cx * (n as VisualInstance3D).get_aabb()).size
			var gi: = n as GeometryInstance3D
			lod_size(gi, maxf(size.x, maxf(size.y, size.z)), no_shadow)
			if gi.visibility_range_end > 0.0:
				gi.visibility_range_end = maxf(gi.visibility_range_end, min_end)
		_lod_walk(n, cx, no_shadow, min_end)



static func lod_size(gi: GeometryInstance3D, size: float, no_shadow: = false) -> void :
	if no_shadow or size < LOD_SMALL:
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if size < LOD_SMALL:
		gi.visibility_range_end = LOD_TINY_END if size < LOD_TINY else LOD_SMALL_END
		gi.visibility_range_end_margin = LOD_FADE
		gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


static func _collect(node: Node, xf: Transform3D, found: Array, groups: Array) -> void :
	for c in node.get_children():
		if not (c is Node3D) or c is Label3D or c is CPUParticles3D or c is MultiMeshInstance3D:
			continue
		var n: = c as Node3D
		# com script (anima sozinho) ou marcado com a meta "bake_group": mescla à parte
		if n.get_script() != null or n.has_meta("bake_group"):
			groups.append(n)
			continue
		var cx: = xf * n.transform
		if n is MeshInstance3D:
			found.append([n, cx])
		_collect(n, cx, found, groups)


static func sph(r: = 0.5, segs: = 16) -> Mesh:
	var key: = "s%f_%d" % [r, segs]
	if not _meshes.has(key):
		var m: = SphereMesh.new()
		m.radius = r
		m.height = r * 2.0
		m.radial_segments = segs
		m.rings = int(segs / 2.0)
		_meshes[key] = m
	return _meshes[key]


static func cyl(rt: float, rb: float, h: float, segs: = 12) -> Mesh:
	var key: = "c%f_%f_%f_%d" % [rt, rb, h, segs]
	if not _meshes.has(key):
		var m: = CylinderMesh.new()
		m.top_radius = rt
		m.bottom_radius = rb
		m.height = h
		m.radial_segments = segs
		m.rings = 1
		_meshes[key] = m
	return _meshes[key]


static func cap(r: float, h: float) -> Mesh:
	var key: = "k%f_%f" % [r, h]
	if not _meshes.has(key):
		var m: = CapsuleMesh.new()
		m.radius = r
		m.height = h
		m.radial_segments = 10
		m.rings = 4
		_meshes[key] = m
	return _meshes[key]


static func box(size: Vector3) -> Mesh:
	var key: = "b%s" % size
	if not _meshes.has(key):
		var m: = BoxMesh.new()
		m.size = size
		_meshes[key] = m
	return _meshes[key]


static func cloth(w: float, h: float) -> Mesh:
	var m: = BoxMesh.new()
	m.size = Vector3(w, h, 0.025)
	m.subdivide_width = 14
	return m


static func torus(inner: float, outer: float) -> Mesh:
	var m: = TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 24
	m.ring_segments = 12
	return m


static func part(parent: Node, mesh: Mesh, m: Material, pos: = Vector3.ZERO, rot: = Vector3.ZERO, scl: = Vector3.ONE) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


static func pivot(parent: Node, pos: = Vector3.ZERO, rot: = Vector3.ZERO) -> Node3D:
	var n: = Node3D.new()
	n.position = pos
	n.rotation_degrees = rot
	parent.add_child(n)
	return n


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void :

	if (b - a).cross(c - a).dot(out) > 0.0:
		st.add_vertex(a);st.add_vertex(c);st.add_vertex(b)
	else:
		st.add_vertex(a);st.add_vertex(b);st.add_vertex(c)



static func _axis_samples(h: float, r: float) -> Array:
	var inn: = h - r
	var pos: = [inn, h]
	if r >= 0.12:
		pos = [inn, inn + r * tan(deg_to_rad(15.0)), inn + r * tan(deg_to_rad(30.0)), h]
	elif r >= 0.045:
		pos = [inn, inn + r * tan(deg_to_rad(22.5)), h]
	var out: = []
	for i in range(pos.size() - 1, -1, -1):
		out.append( - pos[i])
	for i in pos.size():
		out.append(pos[i])
	return out



static func rbox(size: Vector3, r: float) -> ArrayMesh:
	var key: = "rb%s_%f" % [size, r]
	if _meshes.has(key):
		return _meshes[key]
	var h: = size * 0.5
	r = min(r, min(h.x, min(h.y, h.z)))
	var inner: = h - Vector3(r, r, r)
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face in 6:
		var ax: = int(face / 2.0)
		var sgn: = 1.0 if face % 2 == 0 else -1.0
		var ua: = (ax + 1) % 3
		var va: = (ax + 2) % 3
		var us: = _axis_samples(h[ua], r)
		var vs: = _axis_samples(h[va], r)
		var grid: = []
		var nrm: = []
		for i in us.size():
			var row: = []
			var nrow: = []
			for j in vs.size():
				var p: = Vector3.ZERO
				p[ax] = sgn * h[ax]
				p[ua] = us[i]
				p[va] = vs[j]
				var c: = p.clamp( - inner, inner)
				var n: = (p - c).normalized()
				row.append(c + n * r)
				nrow.append(n)
			grid.append(row)
			nrm.append(nrow)
		for i in us.size() - 1:
			for j in vs.size() - 1:
				var idx: = [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]
				if sgn > 0.0:
					idx = [[i, j], [i + 1, j + 1], [i + 1, j], [i, j], [i, j + 1], [i + 1, j + 1]]
				for k in idx:
					st.set_normal(nrm[k[0]][k[1]])
					st.add_vertex(grid[k[0]][k[1]])
	# indexado (vértices repetidos fundidos): o bake mantém o índice, e a GPU
	# processa ~3x menos vértices por caixa arredondada
	st.index()
	var m: = st.commit()
	_meshes[key] = m
	return m



static func lathe(profile: Array, segs: = 24, smooth: = true) -> ArrayMesh:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profile.size() - 1:
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[i + 1]
		var tang: = b - a
		for s in segs:
			var a0: = TAU * s / segs
			var a1: = TAU * (s + 1) / segs
			var am: = (a0 + a1) * 0.5
			var out: = Vector3(cos(am) * tang.y, - tang.x, sin(am) * tang.y)
			var p00: = Vector3(cos(a0) * a.x, a.y, sin(a0) * a.x)
			var p01: = Vector3(cos(a1) * a.x, a.y, sin(a1) * a.x)
			var p10: = Vector3(cos(a0) * b.x, b.y, sin(a0) * b.x)
			var p11: = Vector3(cos(a1) * b.x, b.y, sin(a1) * b.x)
			if a.x > 0.0001:
				_tri(st, p00, p01, p11, out)
			if b.x > 0.0001:
				_tri(st, p00, p11, p10, out)
	if smooth:
		st.index()
	st.generate_normals()
	return st.commit()



static func prism(poly: Array, depth: float) -> ArrayMesh:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cen: = Vector2.ZERO
	for p in poly:
		cen += p
	cen /= poly.size()
	var hz: = depth * 0.5
	var n: = poly.size()
	for i in n:
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		var mid: = (a + b) * 0.5 - cen
		var out: = Vector3(mid.x, mid.y, 0.0)
		var a0: = Vector3(a.x, a.y, - hz)
		var a1: = Vector3(a.x, a.y, hz)
		var b0: = Vector3(b.x, b.y, - hz)
		var b1: = Vector3(b.x, b.y, hz)
		_tri(st, a0, b0, b1, out)
		_tri(st, a0, b1, a1, out)
	for i in range(1, n - 1):
		var p0: Vector2 = poly[0]
		var p1: Vector2 = poly[i]
		var p2: Vector2 = poly[i + 1]
		_tri(st, Vector3(p0.x, p0.y, hz), Vector3(p1.x, p1.y, hz), Vector3(p2.x, p2.y, hz), Vector3(0, 0, 1))
		_tri(st, Vector3(p0.x, p0.y, - hz), Vector3(p1.x, p1.y, - hz), Vector3(p2.x, p2.y, - hz), Vector3(0, 0, -1))
	st.generate_normals()
	return st.commit()


static func multimesh(parent: Node, mesh: Mesh, m: Material, xforms: Array) -> MultiMeshInstance3D:
	var mm: = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mi: = MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	parent.add_child(mi)
	return mi





# Igual a multimesh(), mas reparte as instâncias em vários MultiMesh pela
# chave de `cell` (Callable(AABB) -> chave), para a GPU poder descartar os
# grupos fora da câmera. Devolve os nós criados.
static func multimesh_split(parent: Node, mesh: Mesh, m: Material, xforms: Array, cell: Callable) -> Array:
	var per: = {}
	var keys: Array = []
	var box: = mesh.get_aabb()
	for xf: Transform3D in xforms:
		var k: Variant = cell.call(xf * box)
		if not per.has(k):
			per[k] = []
			keys.append(k)
		per[k].append(xf)
	var out: Array = []
	for k: Variant in keys:
		out.append(multimesh(parent, mesh, m, per[k]))
	return out


static var _maq_mat: ShaderMaterial
static var _maq_src: = {}
const MAQ_FORMAT: = (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)\
| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)


static func maq_mat() -> ShaderMaterial:
	if _maq_mat == null:
		if _toon == null:
			_toon = load("res://shaders/toon.gdshader")
		var sh: = Shader.new()
		sh.code = _toon.code.replace("shader_type spatial;", "shader_type spatial;\n#define MAQUETE")
		_maq_mat = ShaderMaterial.new()
		_maq_mat.shader = sh
		_maq_mat.set_shader_parameter("noise_tex", noise_tex())
	return _maq_mat




static func maq_ready(mesh: Mesh, sfc: int, m: Material) -> ArrayMesh:
	var key: = "%d|%d|%d" % [mesh.get_instance_id(), sfc, m.get_instance_id()]
	if _maq_src.has(key):
		return _maq_src[key]
	var out: ArrayMesh = null
	if m.has_meta("spec") and ( not (mesh is ArrayMesh) or (mesh as ArrayMesh).surface_get_primitive_type(sfc) == Mesh.PRIMITIVE_TRIANGLES):
		var spec: Array = m.get_meta("spec")
		var col: Color = spec[0]
		var o: Dictionary = spec[1]
		var arr: = mesh.surface_get_arrays(sfc)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: = verts.size()
		var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var a: = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = verts
		a[Mesh.ARRAY_NORMAL] = norms
		if float(o.get("baked", 0.0)) > 0.0 and arr[Mesh.ARRAY_CUSTOM0] != null:
			a[Mesh.ARRAY_CUSTOM0] = arr[Mesh.ARRAY_CUSTOM0]
			a[Mesh.ARRAY_CUSTOM1] = arr[Mesh.ARRAY_CUSTOM1]
		else:
			a[Mesh.ARRAY_CUSTOM0] = verts.to_byte_array().to_float32_array()
			a[Mesh.ARRAY_CUSTOM1] = norms.to_byte_array().to_float32_array()
		var cols: = PackedColorArray()
		cols.resize(n)
		var lin: = col.srgb_to_linear()
		cols.fill(Color(lin.r, lin.g, lin.b, float(o.get("grad", 0.22))))
		a[Mesh.ARRAY_COLOR] = cols
		var c2: Color = (o.get("c2", col.darkened(0.3)) as Color).srgb_to_linear()
		a[Mesh.ARRAY_CUSTOM2] = _repeat4([c2.r, c2.g, c2.b, float(o.get("p", 0))], n)
		a[Mesh.ARRAY_CUSTOM3] = _repeat4([float(o.get("s", 1.0)), float(o.get("gloss", 0.0)), float(o.get("rim", 0.3)), float(o.get("emit", 0.0))], n)
		var idx: Variant = arr[Mesh.ARRAY_INDEX]
		if idx == null:
			var ii: = PackedInt32Array()
			ii.resize(n)
			for i in n:
				ii[i] = i
			idx = ii
		a[Mesh.ARRAY_INDEX] = idx
		out = ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, MAQ_FORMAT)
	_maq_src[key] = out
	return out



static func maq_clear() -> void :
	_maq_src.clear()


static func _repeat4(v: Array, n: int) -> PackedFloat32Array:
	var out: = PackedFloat32Array(v)
	while out.size() < n * 4:
		out.append_array(out.slice(0, mini(out.size(), n * 4 - out.size())))
	return out
