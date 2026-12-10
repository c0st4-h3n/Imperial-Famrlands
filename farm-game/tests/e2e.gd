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
