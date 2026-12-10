extends Node

# Cenários ponta a ponta: carrega game.tscn como filho, aperta botões pelo
# nome do nó e confere o resultado.
#   FARM_E2E=<cenário>  boot | park | mg | mgall | travel | travel_far
#   FARM_MG=<id>        minigame do cenário "mg"
#   FARM_OUT=<pasta>    se definido, shot(nome) salva <pasta>/<nome>.png
# Rodar: tools/t.sh e2e <cenário>

const MG = preload("res://scripts/minigames/registry.gd")
const D = preload("res://scripts/game/data.gd")
const Flow = preload("res://scripts/park/flow.gd")
const GAME_SCENE: = "res://game.tscn"
const MG_TIMEOUT: = 120.0

var sc: = ""
var out_dir: = ""
var mg_want: = ""
var passed: = 0
var failed: = 0
var mg_result: = {}
var mg_got_result: = false
var times: = {}


func _ready() -> void:
	sc = OS.get_environment("FARM_E2E")
	if sc == "":
		sc = "boot"
	out_dir = OS.get_environment("FARM_OUT")
	mg_want = OS.get_environment("FARM_MG")
	# o jogo abre FARM_MG sozinho no modo teste; aqui quem abre é o cenário
	OS.set_environment("FARM_MG", "")
	if OS.get_environment("FARM_TEST") == "":
		OS.set_environment("FARM_TEST", "1")
	if out_dir != "":
		DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _run() -> void:
	print("E2E: cenário '%s'" % sc)
	await load_game()
	match sc:
		"boot":
			await sc_boot()
		"park":
			await sc_park()
		"mg":
			ok(MG.LIST.has(mg_want), "FARM_MG='%s' é um minigame conhecido" % mg_want)
			if MG.LIST.has(mg_want):
				await run_mg(mg_want)
		"mgall":
			for id: String in MG.ids():
				await run_mg(id)
			var parts: = []
			for id: String in times:
				parts.append("%s %.1fs" % [id, times[id]])
			print("E2E mgall tempos: " + ", ".join(parts))
		"travel":
			await sc_travel()
		"travel_far":
			await sc_travel_far()
		_:
			# cenário novo: basta criar func sc_<nome>() -> void no fim do arquivo
			if has_method("sc_" + sc):
				await call("sc_" + sc)
			else:
				ok(false, "cenário desconhecido: " + sc)
	await finish()


# ---------------------------------------------------------------- utilidades

func ok(cond: bool, msg: String) -> bool:
	if cond:
		passed += 1
	else:
		failed += 1
		printerr("  FALHOU: " + msg)
	return cond


func finish() -> void:
	for c: Node in get_children():
		c.queue_free()
	await frames(3)
	print("E2E %s: %d passaram, %d falharam" % [sc + ((" " + mg_want) if sc == "mg" else ""), passed, failed])
	get_tree().quit(1 if failed > 0 else 0)


func frames(n: = 1) -> void:
	for i in n:
		await get_tree().process_frame


func secs(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func wait_until(cond: Callable, timeout: float) -> bool:
	var t0: = Time.get_ticks_msec()
	while not cond.call():
		if (Time.get_ticks_msec() - t0) / 1000.0 > timeout:
			return false
		await get_tree().process_frame
	return true


func game() -> Node:
	return get_node_or_null("Game")


func park() -> Node:
	return get_node_or_null("Park")


func find(nm: String, from: Node = null) -> Node:
	var root: Node = from if from != null else get_tree().root
	return _find(root, nm)


func _find(n: Node, nm: String) -> Node:
	for c: Node in n.get_children():
		if c.is_queued_for_deletion():
			continue
		if c.name == nm:
			return c
		var r: = _find(c, nm)
		if r != null:
			return r
	return null


func shown(nm: String) -> bool:
	var n: = find(nm)
	return n is CanvasItem and (n as CanvasItem).is_visible_in_tree()


func press(nm: String) -> bool:
	var b: = find(nm)
	if not ok(b is BaseButton, "botão '%s' existe" % nm):
		return false
	var bb: = b as BaseButton
	if not ok(bb.is_visible_in_tree() and not bb.disabled, "botão '%s' visível e ativo" % nm):
		return false
	bb.pressed.emit()
	await frames(2)
	return true


func shot(nm: String) -> void:
	if out_dir == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img: = get_viewport().get_texture().get_image()
	if img == null:
		return
	var path: = out_dir.path_join(nm + ".png")
	img.save_png(path)
	print("  foto: " + path)


func load_game() -> void:
	var g: Node = load(GAME_SCENE).instantiate()
	add_child(g)
	ok(g.name == "Game", "cena game.tscn carregada")
	await frames(3)
	ok(bool(g.get("booted")), "jogo iniciou (booted)")
	ok(g.get("st") != null and not g.st.centre().is_empty(), "estado com palácio")


func hud_ok(what: String) -> void:
	ok(shown("hud"), "HUD visível (%s)" % what)
	for b: String in ["btn_shop", "btn_hub", "btn_map"]:
		ok(shown(b), "%s visível (%s)" % [b, what])


# ---------------------------------------------------------------- boot

func sc_boot() -> void:
	var g: = game()
	await secs(1.5)
	hud_ok("boot")
	var lbl: = find("val_moedas") as Label
	ok(lbl != null and lbl.text.strip_edges() != "", "contador de moedas preenchido")
	ok(g.island != null and g.island.is_inside_tree(), "ilha 3D montada")
	ok(not get_viewport().disable_3d, "3D ligado")
	ok(await wait_until(func() -> bool: return g.world_idle(), 60.0), "mundo ocioso (ilhas vizinhas montadas)")
	await shot("boot")
	if await press("btn_shop"):
		ok(shown("shop"), "loja abriu")
		await shot("boot_loja")
		await press("btn_shop_close")
		ok(not shown("shop"), "loja fechou")
	if await press("btn_map"):
		ok(shown("mapa"), "mapa abriu")
		ok(find("map_card_central") != null, "mapa lista a Ilha Central")
		await shot("boot_mapa")
		await press("btn_map_close")
		ok(not shown("mapa"), "mapa fechou")
	await secs(1.0)
	ok(g.st.now > 0.0, "relógio do jogo andando")


# ---------------------------------------------------------------- parque

func sc_park() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	await press("btn_hub")
	ok(await wait_until(func() -> bool: return park() != null and bool(park().is_built) and not Flow.busy, 90.0), "parque carregou")
	var p: = park()
	if p == null:
		return
	ok(game() == null, "ilha saiu da árvore")
	ok(p.st == st, "estado levado para o parque")
	ok(shown("btn_park_back"), "botão de voltar visível")
	await shot("park")
	for id: String in p.ORDER:
		p.open_card(id)
		await secs(0.35)
		ok(shown("park_card"), "cartão de %s aberto" % id)
		var nm: = p.card_name as Label
		ok(nm != null and nm.text == MG.info(id)["name"], "cartão mostra o nome de %s" % id)
		ok(shown("btn_park_play"), "botão Jogar de %s" % id)
		await shot("park_" + id)
		await press("btn_park_close")
		ok(not shown("park_card"), "cartão de %s fechado" % id)
	await press("btn_park_back")
	ok(await wait_until(func() -> bool: return game() != null and bool(game().booted) and not Flow.busy, 90.0), "voltou para a ilha")
	var g2: = game()
	if g2 == null:
		return
	ok(park() == null, "parque saiu da árvore")
	ok(g2.st == st, "mesmo estado de volta na ilha")
	await secs(0.5)
	hud_ok("volta do parque")
	await shot("park_volta")


# ---------------------------------------------------------------- minigames

func _on_mg_finished(r: Dictionary) -> void:
	mg_result = r
	mg_got_result = true


func run_mg(id: String) -> void:
	var g: = game()
	var t0: = Time.get_ticks_msec()
	print("  minigame %s..." % id)
	mg_result = {}
	mg_got_result = false
	ok(g.open_minigame(id, true), "%s: abriu" % id)
	await frames(2)
	if g.mg_shell == null:
		return
	if g.mg_node == null:
		ok(shown("btn_lv_next"), "%s: tela de fases" % id)
		await shot("mg_%s_fases" % id)
		await press("btn_lv_next")
	ok(await wait_until(func() -> bool: return g.mg_node != null, 5.0), "%s: partida começou" % id)
	var node: Control = g.mg_node
	if node == null:
		g.mg_close()
		return
	node.finished.connect(_on_mg_finished)
	node.autoplay()
	await secs(1.0)
	await shot("mg_%s_jogo" % id)
	var done: = await wait_until(func() -> bool: return mg_got_result, MG_TIMEOUT)
	ok(done, "%s: terminou em até %ds" % [id, int(MG_TIMEOUT)])
	if not done:
		if is_instance_valid(node):
			node.quit()
		await frames(3)
	var r: = mg_result
	if done:
		ok(r.get("win") is bool, "%s: resultado tem win" % id)
		ok(r.get("rewards") is Dictionary, "%s: resultado tem rewards" % id)
		ok(r.get("score") is int or r.get("score") is float, "%s: resultado tem score" % id)
		ok(r.get("level") is int and int(r["level"]) >= 1, "%s: resultado tem level" % id)
		ok(r.get("stars") is int and int(r["stars"]) >= 0 and int(r["stars"]) <= 3, "%s: estrelas 0..3" % id)
		ok(not r.get("quit", false), "%s: robô jogou até o fim (sem desistir)" % id)
		for k: Variant in r.get("rewards", {}):
			ok(k in D.RES and int(r["rewards"][k]) > 0, "%s: prêmio '%s' é recurso conhecido" % [id, k])
		ok(g.st.mg_progress.has(id), "%s: progresso registrado" % id)
		ok(int(g.st.mg_last.get("level", -1)) == int(r.get("level", 0)), "%s: mg_last da fase jogada" % id)
		print("    %s: win=%s score=%s estrelas=%s prêmios=%s" % [id, r.get("win"), r.get("score"), r.get("stars"), r.get("rewards")])
		ok(await wait_until(func() -> bool: return shown("end_card"), 5.0), "%s: tela de fim" % id)
		await secs(0.5)
		await shot("mg_%s_fim" % id)
		await press("btn_end_exit")
	else:
		if g.mg_shell != null:
			g.mg_close()
	ok(await wait_until(func() -> bool: return g.mg_shell == null and g.mg_node == null, 5.0), "%s: voltou para a fazenda" % id)
	await frames(3)
	ok(not get_viewport().disable_3d, "%s: 3D religado" % id)
	ok(g.mg_id == "", "%s: mg_id limpo" % id)
	hud_ok("depois de " + id)
	times[id] = (Time.get_ticks_msec() - t0) / 1000.0


# ---------------------------------------------------------------- viagem

func _go(g: Node, to: String, timeout: float) -> bool:
	if not await press("btn_map"):
		return false
	ok(shown("mapa"), "mapa abriu")
	if not await press("map_ir_" + to):
		await press("btn_map_close")
		return false
	var arrived: = await wait_until(func() -> bool: return g.st.island == to and not g.traveling, timeout)
	ok(arrived, "chegou em %s (de %s)" % [to, g.st.island])
	await secs(0.5)
	if shown("dlg_fechar"):
		await press("dlg_fechar")
	ok(await wait_until(func() -> bool: return g.world_idle(), 60.0), "mundo ocioso em %s" % to)
	return arrived


func sc_travel() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(1.0)
	ok(await wait_until(func() -> bool: return g.world_idle(), 60.0), "mundo ocioso")
	var nb: Array = st.neighbors("central")
	if not ok(not nb.is_empty(), "central tem ponte aberta (use FARM_SANDBOX=1)"):
		return
	var to: String = nb[0]
	if await _go(g, to, 90.0):
		ok(st.centre()["kind"] == "posto", "posto imperial em %s" % to)
		hud_ok("em " + to)
		await shot("travel_" + to)
	if await _go(g, "central", 180.0):
		ok(not st.palace().is_empty(), "palácio de volta na central")
		hud_ok("de volta à central")
		await shot("travel_volta")


# Viagem longa: uma ilha que não é vizinha da central (o caminho passa por
# outra ilha) e volta pelo mapa. Fora da bateria padrão: hoje reproduz o bug
# do mapa (game.gd _map_rows com D.ISLANDS[""] longe da central).
func sc_travel_far() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(1.0)
	ok(await wait_until(func() -> bool: return g.world_idle(), 60.0), "mundo ocioso")
	var far: = ""
	for id: String in D.ISLAND_ORDER:
		if id != "central" and st.parent_of(id) != "central" and st.bridge_open(id):
			far = id
			break
	if not ok(far != "", "existe ilha aberta fora da vizinhança da central (use FARM_SANDBOX=1)"):
		return
	if await _go(g, far, 180.0):
		hud_ok("em " + far)
		await shot("travel_" + far)
	if await _go(g, "central", 180.0):
		hud_ok("de volta à central")


# ---------------------------------------------------------------- vilinha (Parque do Festival)
# Câmera livre, praça redesenhada e orçamento de desenhos do parque.

const VL_BUDGET_OPEN: = 250   # desenhos por quadro na vista aberta
const VL_BUDGET_NEAR: = 250   # ... perto de uma barraca (sem o cartão)


# Abre o parque a partir da ilha e devolve o nó do parque (ou null).
func _vl_open_park() -> Node:
	await secs(0.5)
	await press("btn_hub")
	ok(await wait_until(func() -> bool: return park() != null and bool(park().is_built) and not Flow.busy, 90.0), "parque carregou")
	var p: = park()
	if p != null:
		await secs(1.2)
	return p


# Desenhos do quadro (média de alguns quadros).
func _vl_draws(n: = 8) -> int:
	var tot: = 0
	for i in n:
		await RenderingServer.frame_post_draw
		tot += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	return int(round(float(tot) / n))


func _vl_touch(i: int, pos: Vector2, down: bool) -> void:
	var ev: = InputEventScreenTouch.new()
	ev.index = i
	ev.position = pos
	ev.pressed = down
	get_viewport().push_input(ev)


func _vl_move(i: int, from: Vector2, to: Vector2) -> void:
	var ev: = InputEventScreenDrag.new()
	ev.index = i
	ev.position = to
	ev.relative = to - from
	get_viewport().push_input(ev)


# Arrasta um dedo de a até b em passos (um quadro por passo).
func _vl_drag(a: Vector2, b: Vector2, steps: = 10, release: = true) -> void:
	_vl_touch(0, a, true)
	await frames(1)
	var prev: = a
	for k in steps:
		var cur: = a.lerp(b, float(k + 1) / steps)
		_vl_move(0, prev, cur)
		prev = cur
		await frames(1)
	if release:
		_vl_touch(0, b, false)
		await frames(1)


# Dois dedos: de (a0, a1) até (b0, b1).
func _vl_two(a0: Vector2, a1: Vector2, b0: Vector2, b1: Vector2, steps: = 10) -> void:
	_vl_touch(0, a0, true)
	_vl_touch(1, a1, true)
	await frames(1)
	var p0: = a0
	var p1: = a1
	for k in steps:
		var t: = float(k + 1) / steps
		var c0: = a0.lerp(b0, t)
		var c1: = a1.lerp(b1, t)
		_vl_move(0, p0, c0)
		_vl_move(1, p1, c1)
		p0 = c0
		p1 = c1
		await frames(1)
	_vl_touch(1, b1, false)
	_vl_touch(0, b0, false)
	await frames(1)


func _vl_tap(pos: Vector2) -> void:
	_vl_touch(0, pos, true)
	await frames(2)
	_vl_touch(0, pos, false)
	await frames(2)


func _vl_cam_close(p: Node, c: Dictionary, tol: = 0.25) -> bool:
	var t: Vector3 = c["target"]
	return absf(wrapf(float(p.yaw) - float(c["yaw"]), -PI, PI)) < 0.03 and absf(float(p.pitch) - float(c["pitch"])) < 0.03 \
		and absf(float(p.dist) - float(c["dist"])) < tol * 4.0 and (p.target as Vector3).distance_to(t) < tol


func sc_vilinha_arrasto() -> void:
	var p: = await _vl_open_park()
	if p == null:
		return
	var c: = Vector2(560, 420)
	var g0: Vector3 = p.ground_at(c)
	var t0: Vector3 = p.target
	await _vl_drag(c, c + Vector2(220, -60), 12, false)
	ok((p.target as Vector3).distance_to(t0) > 2.0, "arrastar um dedo move a câmera (%.1f m)" % (p.target as Vector3).distance_to(t0))
	var g1: Vector3 = p.ground_at(c + Vector2(220, -60))
	ok(Vector2(g1.x - g0.x, g1.z - g0.z).length() < 1.2, "o chão acompanha o dedo (erro %.2f m)" % Vector2(g1.x - g0.x, g1.z - g0.z).length())
	ok(absf(float(p.goal_yaw)) < 0.001 and absf(float(p.goal_pitch) - float(p.HOME_PITCH)) < 0.001, "arrastar um dedo não gira nem inclina")
	_vl_touch(0, c + Vector2(220, -60), false)
	await frames(1)
	var t_rel: Vector3 = p.target
	await secs(0.25)
	ok((p.target as Vector3).distance_to(t_rel) > 0.05, "inércia: continua deslizando depois de soltar")
	await secs(2.0)
	ok((p.cam_vel as Vector3).length() < 0.2, "inércia freia até parar")
	ok(not shown("park_card"), "arrastar não abriu cartão")
	# limite nas bordas: arrasta muito para um lado
	for k in 8:
		await _vl_drag(Vector2(300, 600), Vector2(900, 150), 6)
	await secs(1.0)
	var flat: = Vector2((p.target as Vector3).x, (p.target as Vector3).z).length()
	ok(flat <= float(p.BOUND) + 0.01, "câmera presa dentro do parque (%.1f <= %.1f)" % [flat, float(p.BOUND)])
	await shot("vilinha_borda")
	# dois dedos girando
	var y0: float = p.goal_yaw
	await _vl_two(Vector2(540, 360), Vector2(740, 360), Vector2(640 - 100 * cos(0.6), 360 - 100 * sin(0.6)), Vector2(640 + 100 * cos(0.6), 360 + 100 * sin(0.6)))
	ok(absf(wrapf(float(p.goal_yaw) - y0, -PI, PI)) > 0.4, "dois dedos giram a câmera")
	# dois dedos subindo juntos: inclina, e respeita os limites
	var pt0: float = p.goal_pitch
	await _vl_two(Vector2(540, 300), Vector2(740, 300), Vector2(540, 420), Vector2(740, 420))
	ok(float(p.goal_pitch) > pt0 + 0.1 or float(p.goal_pitch) >= float(p.PITCH_MAX) - 0.001, "dois dedos inclinam a câmera")
	for k in 4:
		await _vl_two(Vector2(540, 100), Vector2(740, 100), Vector2(540, 650), Vector2(740, 650))
	ok(absf(float(p.goal_pitch) - float(p.PITCH_MAX)) < 0.001, "inclinação máxima respeitada")
	for k in 4:
		await _vl_two(Vector2(540, 650), Vector2(740, 650), Vector2(540, 100), Vector2(740, 100))
	ok(absf(float(p.goal_pitch) - float(p.PITCH_MIN)) < 0.001, "inclinação mínima respeitada")
	ok(not shown("park_card"), "gestos de dois dedos não abriram cartão")


func sc_vilinha_pinca() -> void:
	var p: = await _vl_open_park()
	if p == null:
		return
	var d0: float = p.goal_dist
	await _vl_two(Vector2(590, 380), Vector2(690, 380), Vector2(440, 380), Vector2(840, 380))
	ok(float(p.goal_dist) < d0 * 0.6, "pinça abrindo aproxima (%.1f -> %.1f)" % [d0, float(p.goal_dist)])
	var d1: float = p.goal_dist
	await _vl_two(Vector2(440, 380), Vector2(840, 380), Vector2(600, 380), Vector2(680, 380))
	ok(float(p.goal_dist) > d1 * 1.5, "pinça fechando afasta")
	for k in 4:
		await _vl_two(Vector2(620, 380), Vector2(660, 380), Vector2(240, 380), Vector2(1040, 380))
	ok(absf(float(p.goal_dist) - float(p.DIST_MIN)) < 0.001, "aproximação mínima respeitada")
	await secs(1.0)
	await shot("vilinha_perto")
	var ev: = InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_WHEEL_DOWN
	ev.pressed = true
	ev.position = Vector2(640, 360)
	var d2: float = p.goal_dist
	get_viewport().push_input(ev)
	await frames(2)
	ok(float(p.goal_dist) > d2, "roda do mouse afasta")
	ok(not shown("park_card"), "pinça não abriu cartão")


func sc_vilinha_toque() -> void:
	var p: = await _vl_open_park()
	if p == null:
		return
	var id: = "bando"
	var sp: Vector2 = p.stall_screen(id)
	ok(Rect2(Vector2(80, 80), Vector2(1120, 560)).has_point(sp), "barraca %s na tela (%s)" % [id, sp])
	ok(p.stall_at(sp) == id, "toque em cima da barraca acha %s" % id)
	# arrasto curto que passa do limite: não abre
	await _vl_drag(sp, sp + Vector2(40, 0), 4)
	await secs(0.4)
	ok(not shown("park_card"), "arrasto em cima da barraca não abre o cartão")
	await secs(1.5)
	sp = p.stall_screen(id)
	# toque longo: não abre
	_vl_touch(0, sp, true)
	await secs(0.7)
	_vl_touch(0, sp, false)
	await frames(2)
	ok(not shown("park_card"), "toque demorado não abre o cartão")
	# toque curto: abre e voa até a barraca
	await _vl_tap(sp)
	ok(shown("park_card") and p.sel == id, "toque curto abre o cartão de %s" % id)
	await secs(1.4)
	var s2: Vector2 = p.stall_screen(id)
	ok(s2.x > 0.0 and s2.x < 720.0 and s2.y > 0.0 and s2.y < 720.0, "câmera voou até a barraca (fica à esquerda do cartão: %s)" % s2)
	for b: String in ["btn_park_play", "btn_park_shop", "btn_park_colecao", "btn_park_missoes", "btn_park_desafio", "btn_park_close"]:
		ok(shown(b), "botão %s no cartão" % b)
	await shot("vilinha_cartao")
	# toque enquanto a câmera desliza só segura a câmera
	await press("btn_park_close")
	p.overview()
	await secs(1.5)
	await _vl_drag(Vector2(540, 460), Vector2(740, 400), 4, true)
	ok((p.cam_vel as Vector3).length() > 3.0, "câmera deslizando depois de um arrasto rápido (%.1f m/s, alvo %s, card %s)" % [(p.cam_vel as Vector3).length(), p.target, shown("park_card")])
	sp = p.stall_screen(id)
	await _vl_tap(sp)
	ok(not shown("park_card"), "toque que segura a câmera deslizando não abre barraca")


func sc_vilinha_volta() -> void:
	var p: = await _vl_open_park()
	if p == null:
		return
	# passeia: arrasta, gira e aproxima um pouco
	await _vl_drag(Vector2(640, 500), Vector2(560, 420), 8)
	await _vl_two(Vector2(540, 360), Vector2(740, 360), Vector2(560, 300), Vector2(720, 420))
	await _vl_two(Vector2(590, 380), Vector2(690, 380), Vector2(560, 380), Vector2(720, 380))
	await secs(2.0)
	var saved: Dictionary = p.cam_state()
	var id: = ""
	for cand: String in p.ORDER:
		var sp: Vector2 = p.stall_screen(cand)
		if Rect2(Vector2(60, 90), Vector2(1100, 540)).has_point(sp) and p.stall_at(sp) == cand:
			id = cand
			break
	if not ok(id != "", "alguma barraca tocável na vista"):
		return
	await _vl_tap(p.stall_screen(id))
	ok(shown("park_card") and p.sel == id, "abriu %s" % id)
	await secs(1.5)
	ok(not _vl_cam_close(p, saved), "câmera saiu de onde estava")
	await press("btn_park_close")
	await secs(2.0)
	ok(_vl_cam_close(p, saved), "fechar devolve a câmera de onde saiu")
	# trocar de barraca com o cartão aberto e fechar: volta à vista original
	p.open_card("pesca")
	await secs(0.6)
	p.open_card("expedicao")
	await secs(0.6)
	await press("btn_park_close")
	await secs(2.0)
	ok(_vl_cam_close(p, saved), "trocar de barraca e fechar também devolve a câmera")


func sc_vilinha_frente() -> void:
	var p: = await _vl_open_park()
	if p == null:
		return
	const Props = preload("res://scripts/park/park_props.gd")
	for id: String in p.ORDER:
		var s: Node3D = p.stalls[id]["node"]
		var front: = s.global_transform.basis.z.normalized()
		var to_c: = - Vector3(s.global_position.x, 0, s.global_position.z).normalized()
		ok(front.dot(to_c) > 0.95, "%s de frente para o centro (%.2f)" % [id, front.dot(to_c)])
		# a frente dá no caminho de pedra
		var door: = s.global_position + front * 1.8
		var rr: = Vector2(door.x, door.z).length()
		ok(rr > Props.RING_R0 and rr < Props.RING_R1 + 0.6, "%s abre para o anel de pedra (r=%.1f)" % [id, rr])
		var lbl: Label3D = null
		for ch: Node in s.get_children():
			if ch is Label3D:
				lbl = ch
		ok(lbl != null and lbl.text == MG.info(id)["name"], "%s tem placa com o nome" % id)
		# a barraca não fica em cima de um caminho radial
		var a: = rad_to_deg(atan2(s.global_position.x, - s.global_position.z))
		for sp: float in Props.SPOKES:
			ok(absf(wrapf(a - sp, -180.0, 180.0)) > 10.0, "%s fora do caminho radial %d" % [id, int(sp)])
	ok(p.life.get("greeters", []).size() == p.ORDER.size(), "um mascote acenando em cada barraca")
	ok(p.animals.size() >= 4, "bichos passeando (%d)" % p.animals.size())
	# bichos andam pelos caminhos
	var rng: = RandomNumberGenerator.new()
	rng.seed = 5
	var bad: = 0
	var from: = Props.at(40.0, 12.0)
	for k in 200:
		var q: Vector3 = Props.walk_point(rng, from)
		var r: = Vector2(q.x, q.z).length()
		var on_ring: = r >= Props.RING_R0 and r <= Props.RING_R1
		var on_spoke: = false
		for sp: float in Props.SPOKES:
			if absf(wrapf(rad_to_deg(atan2(q.x, - q.z)) - sp, -180.0, 180.0)) < 8.0 and r <= Props.RING_R1:
				on_spoke = true
		if not (on_ring or on_spoke):
			bad += 1
		from = q
	ok(bad == 0, "pontos de passeio dos bichos ficam nos caminhos (%d fora)" % bad)
	await secs(3.0)
	var moved: = 0
	for b: Node3D in p.animals:
		var r: = Vector2(b.position.x, b.position.z).length()
		if r > 1.0:
			moved += 1
	ok(moved == p.animals.size(), "bichos no parque")


func sc_vilinha_desenhos() -> void:
	var p: = await _vl_open_park()
	if p == null:
		return
	await secs(1.0)
	var d_open: = await _vl_draws()
	print("  desenhos vista aberta: %d (orçamento %d)" % [d_open, VL_BUDGET_OPEN])
	ok(d_open <= VL_BUDGET_OPEN, "vista aberta: %d desenhos <= %d" % [d_open, VL_BUDGET_OPEN])
	await shot("vista_aberta")
	var worst: = 0
	for k in 4:
		p.goal_yaw = wrapf(k * PI * 0.5 + 0.4, -PI, PI)
		p.goal_pitch = [0.74, 0.55, 0.75, 0.4][k]
		p.goal_dist = [50.0, 40.0, 30.0, 26.0][k]
		p.goal_target = [Vector3(0, 1, -4), Vector3(6, 1, 4), Vector3(-8, 1, -6), Vector3(0, 1, 12)][k]
		await secs(1.6)
		var dd: = await _vl_draws()
		worst = maxi(worst, dd)
		print("  desenhos vista girada %d: %d" % [k, dd])
		ok(dd <= VL_BUDGET_OPEN, "vista girada %d: %d desenhos <= %d" % [k, dd, VL_BUDGET_OPEN])
		await shot("girada_%d" % k)
	for id: String in ["pesca", "dado", "sobrevivente", "expedicao"]:
		p.focus(id)
		await secs(1.6)
		var dn: = await _vl_draws()
		print("  desenhos perto de %s (sem cartão): %d" % [id, dn])
		ok(dn <= VL_BUDGET_NEAR, "perto de %s: %d desenhos <= %d" % [id, dn, VL_BUDGET_NEAR])
		p.open_card(id)
		await secs(1.2)
		print("  desenhos perto de %s (com cartão e prévia ao vivo): %d" % [id, await _vl_draws()])
		await shot("perto_" + id)
		await press("btn_park_close")
		await secs(0.8)


# Passeio para o gif: grava quadros (FARM_OUT/passeio_NNN.png) enquanto a câmera livre anda.
func sc_vilinha_passeio() -> void:
	var p: = await _vl_open_park()
	if p == null:
		return
	var n: = [0]
	var grab: = func() -> void:
		if out_dir == "":
			return
		await RenderingServer.frame_post_draw
		var img: = get_viewport().get_texture().get_image()
		img.resize(640, 360, Image.INTERPOLATE_BILINEAR)
		img.save_png(out_dir.path_join("passeio_%03d.png" % n[0]))
		n[0] += 1
	var hold: = func(s: float) -> void:
		var t0: = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < int(s * 1000.0):
			await grab.call()
			await frames(2)
	await hold.call(0.6)
	# aproxima com pinça
	for k in 3:
		await _vl_two(Vector2(600, 380), Vector2(680, 380), Vector2(540, 380), Vector2(740, 380), 4)
		await grab.call()
	await hold.call(0.6)
	# anda pela praça arrastando
	for k in 6:
		await _vl_drag(Vector2(640, 560), Vector2(640, 380), 5)
		await grab.call()
	await hold.call(0.8)
	# gira com dois dedos
	for k in 6:
		var a: = 0.25
		await _vl_two(Vector2(540, 360), Vector2(740, 360), Vector2(640 - 100 * cos(a), 360 - 100 * sin(a)), Vector2(640 + 100 * cos(a), 360 + 100 * sin(a)), 4)
		await grab.call()
	await hold.call(0.6)
	for k in 5:
		await _vl_drag(Vector2(500, 560), Vector2(560, 400), 5)
		await grab.call()
	await hold.call(1.0)
	# toca numa barraca
	var id: = ""
	for cand: String in p.ORDER:
		var sp: Vector2 = p.stall_screen(cand)
		if Rect2(Vector2(100, 120), Vector2(1080, 500)).has_point(sp) and p.stall_at(sp) == cand:
			id = cand
			break
	if id != "":
		await _vl_tap(p.stall_screen(id))
		await hold.call(2.0)
		await press("btn_park_close")
		await hold.call(1.8)
	print("  quadros do passeio: %d" % n[0])
	ok(n[0] > 0 or out_dir == "", "gravou quadros")
