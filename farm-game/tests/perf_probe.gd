extends RefCounted

# Medidor de desempenho reutilizável (Fase 7). Usado pelos cenários e2e
# sc_perf3d_* (e por quem mais quiser): mede N quadros de uma tela e guarda uma
# linha com médias/picos; no fim imprime a tabela e, se houver base salva,
# a comparação antes → depois.
#
#   var P = PerfProbe.new(get_tree())
#   await P.sample("ilha_ociosa", 90)          # mede 90 quadros parados
#   await P.watch("ida_parque", func(): ...)   # mede quadros enquanto a função roda (picos de transição)
#   P.report()                                 # imprime a tabela e salva o JSON
#
# Variáveis de ambiente:
#   FARM_PERF_OUT=<arquivo.json>   onde salvar as linhas desta rodada
#   FARM_PERF_BASE=<arquivo.json>  rodada anterior para comparar (antes → depois)
#
# Colunas (por quadro): ms = tempo de parede entre quadros (no lavapipe inclui a
# rasterização por software: serve só para comparar e para achar picos);
# proc = tempo de todos os _process (scripts) do quadro; fis = idem da física
# (Performance.TIME_PROCESS não serve: no 4.4 inclui o desenho);
# rcpu = CPU do motor para montar/enviar o quadro (cull, listas, comandos);
# dc/obj/prim = draw calls, objetos e primitivas do quadro (inclui passes de
# sombra); nos = nós na árvore; proc_n = nós com _process/_physics_process ligado.

var tree: SceneTree
var rows: Array = []
var vp_rid: RID
var clock: Node
var verbose: = OS.get_environment("FARM_PERF_FRAMES") != ""   # imprime cada quadro
var tracks: = {}   # nome -> Callable lido a cada quadro (média vai para a linha)


# Acompanha um número qualquer (ex.: o proc_ms da ilha) nas próximas medições.
func track(name: String, f: Callable) -> void:
	tracks[name] = f


func _init(t: SceneTree) -> void:
	tree = t
	clock = preload("res://tests/perf_clock.gd").new()
	clock.name = "perf_clock"
	tree.root.add_child(clock)
	vp_rid = tree.root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp_rid, true)


static func _stat(a: Array) -> Dictionary:
	if a.is_empty():
		return {"avg": 0.0, "p95": 0.0, "max": 0.0}
	var s: = a.duplicate()
	s.sort()
	var tot: = 0.0
	for v: float in s:
		tot += v
	return {"avg": tot / s.size(), "p95": float(s[mini(s.size() - 1, int(s.size() * 0.95))]), "max": float(s[-1])}


# Conta nós e quantos deles têm _process/_physics_process ativo (dentro da árvore).
func census() -> Dictionary:
	var n: = 0
	var pn: = 0
	var stack: Array[Node] = [tree.root]
	while not stack.is_empty():
		var x: Node = stack.pop_back()
		n += 1
		if x.can_process() and (x.is_processing() or x.is_physics_processing()):
			pn += 1
		for c: Node in x.get_children():
			stack.append(c)
	return {"nos": n, "proc_n": pn}


func _frame(acc: Dictionary, t_prev: int) -> int:
	await RenderingServer.frame_post_draw
	var now: = Time.get_ticks_usec()
	acc["ms"].append((now - t_prev) / 1000.0)
	acc["proc"].append(clock.proc_us / 1000.0)
	acc["fis"].append(clock.phys_us / 1000.0)
	acc["rcpu"].append(RenderingServer.viewport_get_measured_render_time_cpu(vp_rid) + RenderingServer.get_frame_setup_time_cpu())
	acc["dc"].append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
	acc["obj"].append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)))
	acc["prim"].append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)))
	for k: String in tracks:
		if not acc.has(k):
			acc[k] = []
		acc[k].append(float(tracks[k].call()))
	if verbose:
		print("    quadro %3d  ms %7.1f  proc %7.1f  rcpu %6.1f  dc %4d" % [acc["ms"].size(), acc["ms"][-1], acc["proc"][-1], acc["rcpu"][-1], int(acc["dc"][-1])])
	return now


func _new_acc() -> Dictionary:
	return {"ms": [], "proc": [], "fis": [], "rcpu": [], "dc": [], "obj": [], "prim": []}


func _finish(label: String, acc: Dictionary, extra: Dictionary = {}) -> Dictionary:
	if acc["ms"].is_empty():
		return {}
	var row: = {"tela": label, "quadros": acc["ms"].size()}
	for k: String in ["ms", "proc", "fis", "rcpu"]:
		var s: = _stat(acc[k])
		row[k] = s["avg"]
		row[k + "_max"] = s["max"]
		row[k + "_p95"] = s["p95"]
	for k: String in ["dc", "obj", "prim"]:
		row[k] = _stat(acc[k])["avg"]
	for k: String in tracks:
		if acc.has(k):
			row[k] = _stat(acc[k])["avg"]
	row.merge(census())
	row["mem_mb"] = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	row["vram_mb"] = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	row.merge(extra, true)
	rows.append(row)
	print("  perf %-22s ms %6.1f (máx %6.1f)  proc %5.2f (máx %6.2f)  fis %5.2f  rcpu %5.2f  dc %5.0f  obj %5.0f  prim %7.0f  nós %5d  proc_n %4d" % [
		label, row["ms"], row["ms_max"], row["proc"], row["proc_max"], row["fis"], row["rcpu"], row["dc"], row["obj"], row["prim"], row["nos"], row["proc_n"]])
	return row


# Mede n quadros da tela como está (pula 2 quadros para assentar).
func sample(label: String, n: = 60, extra: Dictionary = {}) -> Dictionary:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var acc: = _new_acc()
	var t: = Time.get_ticks_usec()
	for i in n:
		t = await _frame(acc, t)
	return _finish(label, acc, extra)


# Mede todos os quadros enquanto `job` (uma função com await) roda; bom para
# transições: o que importa é o pior quadro (ms_max) e o proc_max.
func watch(label: String, job: Callable, extra: Dictionary = {}) -> Dictionary:
	var acc: = _new_acc()
	var state: = {"done": false}
	var runner: = func() -> void:
		# começa dentro de um quadro (depois do process_frame), para o custo do
		# que a função faz cair na conta do quadro medido
		await tree.process_frame
		await job.call()
		state["done"] = true
	runner.call()
	var t: = Time.get_ticks_usec()
	var guard: = 0
	while not state["done"] and guard < 20000:
		t = await _frame(acc, t)
		guard += 1
	return _finish(label, acc, extra)


static func _tris(m: Mesh) -> int:
	if m == null:
		return 0
	var t: = 0
	for i in m.get_surface_count():
		var arr: = m.surface_get_arrays(i)
		if arr.is_empty():
			continue
		var idx: Variant = arr[Mesh.ARRAY_INDEX]
		t += (idx.size() if idx != null and idx.size() > 0 else arr[Mesh.ARRAY_VERTEX].size()) / 3
	return t


# Raio-X da cena 3D: agrupa as malhas visíveis pelo nome do pai e lista as que
# mais pesam (triângulos, quantas instâncias/draws, se fazem sombra, se são
# transparentes). Bom para achar o que vale mesclar/MultiMesh.
func xray(root: Node, top: = 25, cam: Camera3D = null) -> Array:
	var planes: Array = cam.get_frustum() if cam else []
	var groups: = {}
	var mats: = {}
	var stack: Array[Node] = [root]
	var tot_tris: = 0
	var tot_draw: = 0
	while not stack.is_empty():
		var x: Node = stack.pop_back()
		for c: Node in x.get_children():
			stack.append(c)
		if not (x is GeometryInstance3D) or not (x as Node3D).is_visible_in_tree():
			continue
		var gi: = x as GeometryInstance3D
		if not planes.is_empty():
			var bb: = gi.global_transform * gi.get_aabb()
			var inside: = true
			for pl: Plane in planes:
				if pl.distance_to(bb.get_center()) > bb.size.length() * 0.5:
					inside = false
					break
			if not inside:
				continue
			if gi.visibility_range_end > 0.0 and cam.global_position.distance_to(bb.get_center()) > gi.visibility_range_end + gi.visibility_range_end_margin:
				continue
		var tris: = 0
		var draws: = 0
		var mesh: Mesh = null
		if gi is MeshInstance3D:
			mesh = (gi as MeshInstance3D).mesh
			tris = _tris(mesh)
			draws = mesh.get_surface_count() if mesh else 0
		elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh:
			var mm: = (gi as MultiMeshInstance3D).multimesh
			mesh = mm.mesh
			var n: = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
			tris = _tris(mesh) * n
			draws = mesh.get_surface_count() if mesh else 0
		else:
			draws = 1
		# agrupa pelo filho direto da raiz (+ o nó nomeado mais próximo)
		var top_n: Node = gi
		var named: = ""
		while top_n.get_parent() != null and top_n.get_parent() != root:
			if named == "" and not str(top_n.name).begins_with("@") and not str(top_n.name).begins_with("_"):
				named = str(top_n.name)
			top_n = top_n.get_parent()
		var key: = "%s/%s %s" % [str(top_n.name), named, gi.get_class().replace("Instance3D", "")]
		var gr: Dictionary = groups.get(key, {"n": 0, "tris": 0, "draws": 0, "sombra": 0, "alfa": 0})
		gr["n"] += 1
		gr["tris"] += tris
		gr["draws"] += draws
		if gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			gr["sombra"] += tris
		var m: Material = gi.material_override
		if m == null and gi is MeshInstance3D and mesh and mesh.get_surface_count() > 0:
			m = (gi as MeshInstance3D).get_active_material(0)
		if m != null:
			mats[m.get_instance_id()] = true
			if m is BaseMaterial3D and (m as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				gr["alfa"] += 1
			elif m is ShaderMaterial and (m as ShaderMaterial).shader and "blend_" in (m as ShaderMaterial).shader.code:
				gr["alfa"] += 1
		groups[key] = gr
		tot_tris += tris
		tot_draw += draws
	var list: = []
	for k: String in groups:
		var g: Dictionary = groups[k]
		g["grupo"] = k
		list.append(g)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["tris"] > b["tris"])
	print("  XRAY %s: %d triângulos %s, %d superfícies, %d materiais distintos" % [root.name, tot_tris, "no quadro da câmera" if cam else "visíveis (sem culling)", tot_draw, mats.size()])
	for g: Dictionary in list.slice(0, top):
		print("    %-48s n %4d  tris %7d  draws %4d  tris_sombra %7d  alfa %3d" % [g["grupo"], g["n"], g["tris"], g["draws"], g["sombra"], g["alfa"]])
	return list


const COLS: = [["ms", "%.1f"], ["ms_max", "%.0f"], ["proc", "%.2f"], ["proc_max", "%.1f"], ["fis", "%.2f"], ["rcpu", "%.2f"], ["dc", "%.0f"], ["obj", "%.0f"], ["prim", "%.0f"], ["nos", "%d"], ["proc_n", "%d"]]


static func _cell(fmt: String, v: Variant) -> String:
	return fmt % (int(v) if fmt == "%d" else float(v))


# Imprime a tabela (com antes → depois se FARM_PERF_BASE existir) e salva o JSON.
func report() -> void:
	var base: = {}
	var bp: = OS.get_environment("FARM_PERF_BASE")
	if bp != "" and FileAccess.file_exists(bp):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(bp))
		if parsed is Array:
			for r: Variant in parsed:
				if r is Dictionary:
					base[str(r.get("tela", ""))] = r
	var head: = "| tela |"
	var sep: = "|---|"
	for c: Array in COLS:
		head += " %s |" % c[0]
		sep += "---|"
	print("\nPERF TABELA" + (" (antes → depois; base %s)" % bp if not base.is_empty() else ""))
	print(head)
	print(sep)
	for r: Dictionary in rows:
		var line: = "| %s |" % r["tela"]
		var b: Dictionary = base.get(r["tela"], {})
		for c: Array in COLS:
			var now: = _cell(c[1], r.get(c[0], 0))
			line += " %s |" % (("%s → %s" % [_cell(c[1], b[c[0]]), now]) if b.has(c[0]) else now)
		print(line)
	var out: = OS.get_environment("FARM_PERF_OUT")
	if out != "":
		var f: = FileAccess.open(out, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(rows, "\t"))
			print("PERF salvo em " + out)
	if is_instance_valid(clock):
		clock.queue_free()
