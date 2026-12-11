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
	# Fase 5: sem tela de fases; Jogar começa direto. Se não começou, o balcão
	# abriu (ex.: sem energia) e o Jogar dele tenta de novo.
	if g.mg_node == null:
		ok(shown("btn_balcao_play"), "%s: balcão" % id)
		await shot("mg_%s_balcao" % id)
		await press("btn_balcao_play")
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


# ---------------------------------------------------------------- moldura (Fase 5)

func _mg_play_to_end(g: Node, label: String) -> bool:
	var node: Control = g.mg_node
	if not ok(node != null, "%s: partida rodando" % label):
		return false
	mg_got_result = false
	node.finished.connect(_on_mg_finished)
	node.autoplay()
	var done: = await wait_until(func() -> bool: return mg_got_result, MG_TIMEOUT)
	ok(done, "%s: partida terminou" % label)
	return done and await wait_until(func() -> bool: return shown("end_card"), 5.0)


# balcão -> Jogar direto -> fim -> Jogar de novo -> Pimenta aparece -> missões/coleção
func sc_moldura_fluxo() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	var id: = "cercadinho"
	ok(g.open_minigame(id, true, false, 0, "balcao"), "abriu no balcão")
	await frames(3)
	ok(shown("mg_balcao"), "balcão visível")
	ok(g.mg_node == null, "balcão não começa partida sozinho")
	for b: String in ["btn_balcao_play", "btn_balcao_shop", "btn_balcao_col", "btn_balcao_missoes", "btn_balcao_recorde", "btn_balcao_daily", "btn_balcao_exit"]:
		ok(shown(b), "balcão tem %s" % b)
	ok(find("lv_grid") == null and find("btn_lv_next") == null, "não existe mais tela de fases")
	ok(shown("pim_trancada") and find("pim_1") == null, "Pimenta trancada antes de vencer")
	await shot("moldura_balcao")
	await press("btn_balcao_play")
	ok(g.mg_node != null, "Jogar começou a partida direto")
	ok(g.mg_node != null and g.mg_node.ctx.get("run") is Dictionary, "ctx.run entregue ao jogo")
	if g.mg_node != null:
		var run: Dictionary = g.mg_node.ctx["run"]
		for k: String in ["seed", "pimenta", "daily", "ups", "minutes_target"]:
			ok(run.has(k), "ctx.run.%s" % k)
	var ended: = await _mg_play_to_end(g, id)
	ok(ended, "cartão de fim apareceu")
	await secs(1.5)
	await shot("moldura_fim")
	for nm: String in ["end_tempo", "end_chefes", "end_pontos", "end_fichas", "btn_end_retry", "btn_end_shop", "btn_end_exit"]:
		ok(shown(nm), "fim mostra %s" % nm)
	var won: bool = mg_result.get("win", false)
	if won:
		eq_ok(st.mg_pimenta_max(id), 1, "vitória abriu a Pimenta 1")
		ok(shown("end_pimenta_nova"), "fim avisa a Pimenta nova")
	ok(not st.mg_best_run(id).is_empty(), "recorde gravado")
	await press("btn_end_retry")
	ok(g.mg_node != null, "Jogar de novo começou outra partida direto")
	if g.mg_node != null:
		g.mg_node.quit()
	ok(await wait_until(func() -> bool: return shown("mg_balcao"), 5.0), "desistir volta ao balcão")
	if won:
		ok(shown("pim_1"), "seletor de Pimenta aparece depois de vencer")
		await press("pim_1")
		eq_ok(st.mg_pimenta_sel(id), 1, "Pimenta 1 escolhida")
		await shot("moldura_balcao_pimenta")
		await press("btn_balcao_play")
		ok(g.mg_node != null and int(g.mg_node.ctx["run"]["pimenta"]) == 1, "partida com Pimenta 1")
		if g.mg_node != null:
			g.mg_node.quit()
		await wait_until(func() -> bool: return shown("mg_balcao"), 5.0)
	await press("btn_balcao_missoes")
	ok(shown("mis_0") and shown("mis_2"), "missões abriram (3)")
	await shot("moldura_missoes")
	await press("btn_mis_back")
	await press("btn_balcao_col")
	ok(shown("col_em_breve"), "coleção vazia avisa que chega na próxima")
	await press("btn_col_back")
	await press("btn_balcao_exit")
	ok(await wait_until(func() -> bool: return g.mg_shell == null, 5.0), "saiu da moldura")
	await frames(3)
	hud_ok("depois da moldura")


func eq_ok(a: Variant, b: Variant, msg: String) -> bool:
	return ok(a == b, "%s (obtido %s, esperado %s)" % [msg, a, b])


# coleção com peças, loja, desafio do dia e entrada pelo Parque
func sc_moldura_telas() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	var id: = "pesca"
	st.mg_prog(id)["meta"]["dex"] = {"lambari": {"n": 2, "kg": 0.2}, "bagre": {"n": 1, "kg": 2.0}}
	ok(g.open_minigame(id, true, false, 0, "colecao"), "abriu direto na coleção")
	await frames(3)
	ok(shown("col_grid"), "coleção da Pescaria com grade")
	ok(find("col_peixe_lambari") != null, "peça do Peixedex antigo aparece")
	await shot("moldura_colecao")
	await press("btn_col_back")
	ok(shown("mg_balcao"), "voltou ao balcão")
	await press("btn_balcao_shop")
	ok(find("mg_shop_host") != null or shown("mg_shop"), "loja abriu")
	ok(find("shop_item_up_bolso") != null or find("mg_shop_host") != null, "melhoria genérica na vitrine")
	await shot("moldura_loja")
	if find("btn_shop_back") != null:
		await press("btn_shop_back")
	else:
		g.mg_shell.show_balcao()
		await frames(2)
	await press("btn_balcao_daily")
	ok(g.mg_node != null and bool(g.mg_node.ctx["run"]["daily"]), "desafio do dia começou")
	if g.mg_node != null:
		ok(int(g.mg_node.ctx["run"]["seed"]) == st.mg_daily_seed(id, st.mg_day()), "semente do dia")
		var ended: = await _mg_play_to_end(g, "pesca desafio")
		await secs(1.5)
		await shot("moldura_fim_desafio")
		if ended and mg_result.get("win", false):
			ok(st.mg_daily_won(id), "desafio vencido marcado")
	await press("btn_end_exit")
	ok(await wait_until(func() -> bool: return g.mg_shell == null, 5.0), "saiu")
	# Parque: o botão Jogar da prévia abre o balcão do jogo
	await press("btn_hub")
	ok(await wait_until(func() -> bool: return park() != null and bool(park().is_built) and not Flow.busy, 90.0), "parque carregou")
	var p: = park()
	if p == null:
		return
	p.open_card("bando")
	await secs(0.4)
	# Fase 6: o JOGAR da prévia abre o balcão (menu); a partida começa no JOGAR do menu
	await press("btn_park_play")
	# Fase 6: Jogar do Parque abre o menu do jogo; a partida começa no JOGAR dele
	ok(p.mg_shell != null and p.mg_node == null and shown("mg_balcao"), "Parque: Jogar abriu o menu sem começar")
	await press("btn_balcao_play")
	ok(p.mg_shell != null and p.mg_node != null, "Parque: JOGAR do menu começou a partida")
	if p.mg_node != null:
		p.mg_node.quit()
	ok(await wait_until(func() -> bool: return shown("mg_balcao"), 5.0), "Parque: desistir mostra o balcão")
	await press("btn_balcao_exit")
	ok(await wait_until(func() -> bool: return p.mg_shell == null, 5.0), "Parque: saiu da moldura")
	ok(p.play("bando", "missoes") and shown("mis_0"), "Parque: play(id, \"missoes\")")
	await press("btn_mis_back")
	await press("btn_balcao_exit")
	ok(p.play("bando", true) and (find("mg_shop_host") != null or shown("mg_shop")), "Parque: play(id, true) abre a loja")
	p.mg_close()
	await frames(3)


# Só prints (rode em várias resoluções): balcão cheio, coleção, missões, fim.
func sc_moldura_prints() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	var id: = "sobrevivente"
	var m: Dictionary = st.mg_prog(id)["meta"]
	m["pimenta_max"] = 3
	m["pimenta_sel"] = 2
	m["alm"] = {"0": 30, "1": 4, "4": 1, "6": 2}
	m["best_run"] = {"score": 18450, "time": 412.0, "bosses": 2, "pimenta": 2}
	st.mg_prog(id)["tickets"] = 37
	st.mg_prog(id)["meta"]["up"] = {"up_bolso": 2}
	ok(g.open_minigame(id, true, false, 0, "balcao"), "balcão")
	await secs(0.8)
	await shot("prints_balcao")
	await press("btn_balcao_col")
	await secs(0.3)
	await shot("prints_colecao")
	await press("btn_col_back")
	await press("btn_balcao_missoes")
	await secs(0.3)
	await shot("prints_missoes")
	await press("btn_mis_back")
	var last: = {"pimenta": 2, "mult": 1.5, "daily": false, "time": 437.0, "bosses": 2, "tickets": 23, "record_run": true,
		"col_new": ["praga_7", "praga_8"], "missions_done": [{"text": "Vença 1 partida", "reward": 3}, {"text": "Jogue 3 partidas", "reward": 3}],
		"pimenta_open": 3, "daily_bonus": 0}
	g.mg_shell.show_end({"win": true, "score": 19020}, {"moedas": 180, "milho": 12, "graos": 30}, last)
	await secs(1.6)
	ok(shown("end_card"), "cartão de fim")
	await shot("prints_fim")
	g.mg_shell.show_end({"win": false, "score": 3100}, {}, {"pimenta": 0, "time": 95.0, "bosses": 0, "tickets": 1})
	await secs(1.6)
	await shot("prints_fim_derrota")
	g.mg_close()
	await frames(3)


# ---------------------------------------------------------------- loja com vitrine (loja)
# A moldura nova ainda não existe neste branch: a vitrine (shop.gd) é montada
# direto por cima da moldura antiga do jogo, comprada, equipada e conferida no
# save. Com FARM_OUT tira foto de cada aba em 1280x720 e 1600x720 (20:9).

const LojaShop = preload("res://scripts/minigames/shop.gd")
const LOJA_UP_E2E: = {"id": "up_teste", "name": "Botina Turbo", "kind": "upgrade", "prices": [2, 3, 5],
	"effects": ["+5% de velocidade", "+10% de velocidade", "+15% de velocidade"], "art": "perm_botas"}

var loja_closed: = false


func _loja_open(id: String, extra: Array = []) -> Control:
	var g: = game()
	if g.mg_shell == null:
		ok(g.open_minigame(id, true), "%s: moldura aberta" % id)
		await frames(2)
	loja_closed = false
	var items: Array = MG.shop(id) + extra if not extra.is_empty() else []
	var shop: Control = LojaShop.build(g.st, id, func() -> void: loja_closed = true, items)
	g.mg_shell.add_child(shop)
	await frames(3)
	ok(shown("shop_stage"), "%s: palco da vitrine visível" % id)
	ok(shown("shop_grid"), "%s: grade de itens visível" % id)
	return shop


func _loja_close(id: String, shop: Control) -> void:
	await press("shop_back")
	await frames(2)
	ok(loja_closed, "%s: Voltar chamou on_close" % id)
	ok(not is_instance_valid(shop) or shop.is_queued_for_deletion(), "%s: vitrine se soltou" % id)
	game().mg_close()
	await frames(3)


func _loja_tabs(id: String, shop: Control, tag: String) -> void:
	for t: String in LojaShop.tabs_for(id, shop.items):
		if await press("shop_tab_" + t):
			await frames(2)
			var first: String = LojaShop.items_in(id, shop.items, t)[0]["id"]
			ok(shown("shop_item_" + first), "%s: aba %s mostra %s" % [id, t, first])
			ok(shop.sel == first, "%s: aba %s seleciona o primeiro item" % [id, t])
			await secs(0.25)
			await shot("loja_%s_%s_%s" % [id, t, tag])
	for t: String in LojaShop.TABS:
		if not t in LojaShop.tabs_for(id, shop.items):
			ok(find("shop_tab_" + t) == null, "%s: aba vazia %s escondida" % [id, t])


func _loja_pick(id: String, item: String) -> void:
	var it: Dictionary = LojaShop.find_item(MG.shop(id) + [LOJA_UP_E2E], item)
	await press("shop_tab_" + LojaShop.tab_of(id, it))
	await press("shop_item_" + item)
	ok((find("shop_sel_name") as Label).text == String(it.get("name", item)), "%s: palco mostra %s" % [id, item])


func _loja_window(sz: Vector2i) -> void:
	get_window().size = sz
	await frames(4)
	await secs(0.2)


func sc_loja_vitrine() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	for w: Vector2i in [Vector2i(1280, 720), Vector2i(1600, 720)]:
		await _loja_window(w)
		var tag: = "%dx%d" % [w.x, w.y]
		ok(absf(get_viewport().get_visible_rect().size.x - w.x) < 2.0, "tela lógica com %d de largura" % w.x)
		for id: String in ["sobrevivente", "pesca", "combo", "expedicao"]:
			var shop: = await _loja_open(id, [LOJA_UP_E2E] if id == "sobrevivente" else [])
			ok(shop.size.x > w.x - 4, "%s: vitrine em tela cheia (%d)" % [id, int(shop.size.x)])
			await _loja_tabs(id, shop, tag)
			await _loja_close(id, shop)
	await _loja_window(Vector2i(1280, 720))

	# ---- compras de verdade, conferidas no estado e no save
	st.mg_prog("sobrevivente")["tickets"] = 60
	var shop: = await _loja_open("sobrevivente", [LOJA_UP_E2E])
	await _loja_pick("sobrevivente", "heroi_pato")
	ok(shown("shop_buy") and not shown("shop_equip"), "herói não comprado: só Comprar")
	await press("shop_buy")
	eq_e2e(st.mg_prog("sobrevivente")["equip"].get("heroi", ""), "heroi_pato", "Pato-Ninja comprado e equipado")
	eq_e2e(st.mg_tickets("sobrevivente"), 36, "24 fichas gastas")
	ok((find("shop_tickets_n") as Label).text == "36", "saldo no topo atualizado")
	ok(shown("shop_equip") and (find("shop_equip") as Button).text == "Tirar", "botão Tirar no herói equipado")
	await press("shop_equip")
	ok(not st.mg_prog("sobrevivente")["equip"].has("heroi"), "Tirar desequipa o herói")
	await press("shop_equip")
	eq_e2e(st.mg_prog("sobrevivente")["equip"].get("heroi", ""), "heroi_pato", "Equipar de novo")
	await _loja_pick("sobrevivente", "up_teste")
	ok((find("shop_buy") as Button).text == "Comprar", "upgrade nível 0: Comprar")
	await press("shop_buy")
	ok((find("shop_buy") as Button).text == "Melhorar", "upgrade nível 1: Melhorar")
	await press("shop_buy")
	eq_e2e(int(st.mg_prog("sobrevivente")["meta"].get("up", {}).get("up_teste", 0)), 2, "upgrade no nível 2 (meta.up)")
	eq_e2e(st.mg_tickets("sobrevivente"), 31, "2 + 3 fichas do upgrade")
	await shot("loja_compra_upgrade")
	await _loja_pick("sobrevivente", "perm_vida")
	await press("shop_buy")
	ok("perm_vida" in st.mg_prog("sobrevivente")["unlocked"], "Chapéu de Couro comprado")
	ok(shown("shop_sel_state") and not shown("shop_buy"), "item para sempre comprado: 'Já é seu'")
	# trocar moedas por fichas
	st.res["moedas"] = 500
	await press("shop_more")
	ok(shown("shop_coins_layer"), "painel de moedas abriu")
	await shot("loja_moedas")
	await press("shop_coin_punhado")
	eq_e2e(st.mg_tickets("sobrevivente"), 31 - 8 + 1, "+1 ficha por 400 moedas")
	if not st.sandbox:
		eq_e2e(int(st.res["moedas"]), 100, "400 moedas gastas")
	await press("shop_coins_close")
	ok(not shown("shop_coins_layer"), "painel de moedas fechou")
	# sem fichas: avisa e não compra
	st.mg_prog("sobrevivente")["tickets"] = 0
	await _loja_pick("sobrevivente", "perm_arma")
	await press("shop_buy")
	ok(shown("shop_toast_box") and (find("shop_toast") as Label).text.begins_with("Faltam"), "aviso de fichas faltando")
	ok(not "perm_arma" in st.mg_prog("sobrevivente")["unlocked"], "sem fichas não compra")
	await _loja_close("sobrevivente", shop)

	st.mg_prog("pesca")["tickets"] = 40
	shop = await _loja_open("pesca")
	await _loja_pick("pesca", "minhocao")
	await press("shop_buy")
	await press("shop_buy")
	eq_e2e(st.mg_inv("pesca", "minhocao"), 4, "Minhocão: estoque x4")
	await _loja_pick("pesca", "boia_patinho")
	await press("shop_buy")
	eq_e2e(st.mg_prog("pesca")["equip"].get("skin", ""), "boia_patinho", "Boia de Patinho equipada")
	await _loja_close("pesca", shop)

	st.mg_prog("combo")["tickets"] = 40
	shop = await _loja_open("combo")
	await _loja_pick("combo", "bilhete")
	await press("shop_buy")
	ok("bilhete" in st.mg_prog("combo")["unlocked"], "Bilhete da Sorte comprado")
	await _loja_close("combo", shop)

	# save: ida e volta pelo JSON
	var t: RefCounted = load("res://scripts/game/state.gd").new()
	ok(t.from_dict(JSON.parse_string(JSON.stringify(st.to_dict()))), "save carrega")
	eq_e2e(String(t.mg_prog("sobrevivente")["equip"].get("heroi", "")), "heroi_pato", "save: herói equipado")
	eq_e2e(int(t.mg_prog("sobrevivente")["meta"].get("up", {}).get("up_teste", 0)), 2, "save: nível do upgrade")
	eq_e2e(t.mg_inv("pesca", "minhocao"), 4, "save: estoque do consumível")
	eq_e2e(String(t.mg_prog("pesca")["equip"].get("skin", "")), "boia_patinho", "save: visual equipado")
	ok("bilhete" in t.mg_prog("combo")["unlocked"], "save: item para sempre")
	hud_ok("depois da loja")


func eq_e2e(a: Variant, b: Variant, msg: String) -> void:
	ok(a == b or ((a is int or a is float) and (b is int or b is float) and is_equal_approx(float(a), float(b))), "%s (obtido %s, esperado %s)" % [msg, str(a), str(b)])


# Palco animado: quadros recortados do palco (para o gif) e retrato estreito.
func sc_loja_palco() -> void:
	await secs(0.5)
	for pair: Array in [["sobrevivente", "heroi_vaca"], ["sobrevivente", "heroi_pato"], ["combo", "galinha_bomba"], ["pesca", "boia_sino"], ["pesca", "boia_patinho"], ["expedicao", "lanterna"]]:
		var id: String = pair[0]
		var shop: = await _loja_open(id)
		await _loja_pick(id, pair[1])
		var stage: = find("shop_stage") as Control
		ok(stage != null and stage.size.x > 100.0, "%s: palco com tamanho" % id)
		var t0: float = shop.stage_t
		await secs(0.3)
		ok(shop.stage_t > t0, "%s: palco anima (tempo andando)" % id)
		if out_dir != "" and DisplayServer.get_name() != "headless":
			for k in 24:
				await RenderingServer.frame_post_draw
				var img: = get_viewport().get_texture().get_image()
				var r: = Rect2i(stage.get_global_rect())
				img.get_region(r).save_png(out_dir.path_join("palco_%s_%02d.png" % [pair[1], k]))
				await secs(0.06)
		await _loja_close(id, shop)
	# loja sem itens (jogo que ainda não tem SHOP): mensagem e troca de moedas
	var vazio: = await _loja_open("dado")
	ok(find("shop_tab_herois") == null and find("shop_tab_consum") == null, "dado: sem abas")
	ok((find("shop_sel_name") as Label).text != "", "dado: palco com aviso de loja vazia")
	ok(shown("shop_more"), "dado: dá para trocar moedas por fichas")
	await shot("loja_vazia_dado")
	await _loja_close("dado", vazio)
	await _loja_window(Vector2i(720, 1280))
	var shop2: = await _loja_open("sobrevivente")
	var stg: = find("shop_stage") as Control
	var sc2: = find("shop_scroll") as Control
	ok(stg.get_global_rect().end.y <= sc2.get_global_rect().position.y + 1.0, "retrato: palco em cima da lista")
	await secs(0.3)
	await shot("loja_retrato_sobrevivente")
	await _loja_close("sobrevivente", shop2)
	await _loja_window(Vector2i(1280, 720))


# ---------------------------------------------------------------- vilinha (Parque do Festival)
# Praça redesenhada e helpers de toque. Os cenários da câmera livre (arrasto,
# pinça, toque, volta, desenhos, passeio) foram trocados pelos sc_vila6_* da
# câmera parada no chafariz (Fase 6).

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


# ---------------------------------------------------------------- vila6 (Fase 6: câmera parada no chafariz)
# A câmera fica em cima do chafariz com altura, inclinação e zoom fixos; um dedo
# gira 360° com inércia e a vista encaixa de frente para a barraca mais próxima.
# Toque abre a PRÉVIA; o JOGAR dela abre o balcão (menu), não a partida.

func _v6_settle(p: Node, timeout: = 5.0) -> bool:
	return await wait_until(func() -> bool: return not bool(p.snapping) and not bool(p.dragging), timeout)


# A vista está parada de frente para alguma barraca? Devolve o id (ou "").
func _v6_on_stall(p: Node) -> String:
	for id: String in p.stall_a:
		if absf(p.angle_diff(float(p.look), float(p.stall_a[id]))) < 0.2:
			return id
	return ""


# Câmera no lugar: mesma posição, inclinação e campo de visão.
func _v6_fixed(p: Node) -> bool:
	var c: Camera3D = p.cam
	return c.position.distance_to(p.EYE) < 0.001 and absf(c.rotation.x - deg_to_rad(p.PITCH_DEG)) < 0.001 \
		and absf(c.rotation.z) < 0.001 and absf(c.fov - float(p.FOV)) < 0.001


func sc_vila6_giro() -> void:
	var p: = await _vl_open_park()
	if p == null:
		return
	ok(_v6_fixed(p), "câmera no chafariz, inclinação e zoom fixos")
	ok(Vector2(p.EYE.x, p.EYE.z).length() < 0.5 and float(p.EYE.y) > 2.5 and float(p.EYE.y) < 4.5, "olho no centro da praça, um pouco elevado (%s)" % p.EYE)
	var id0: = _v6_on_stall(p)
	ok(id0 != "" and p.facing == id0, "começa de frente para uma barraca (%s)" % id0)
	ok(shown("btn_park_facing") and (find("btn_park_facing") as Button).text.begins_with(MG.info(id0)["name"]), "nome da barraca em frente na tela")
	ok(shown("btn_park_arrow_l") and shown("btn_park_arrow_r"), "setinhas de girar nas bordas")
	# arrasto devagar e parado antes de soltar: a vista acompanha o dedo, sem inércia
	var l0: float = p.look
	await _vl_drag(Vector2(500, 420), Vector2(760, 430), 12, false)
	var want: = l0 - 260.0 * float(p.deg_per_px())
	ok(absf(float(p.look) - want) < 1.0, "arrastar gira com o dedo (%.1f°, esperado %.1f°)" % [float(p.look) - l0, want - l0])
	ok(_v6_fixed(p), "arrastar não anda, não inclina nem aproxima")
	await secs(0.3)
	var rel: float = p.look
	_vl_touch(0, Vector2(760, 430), false)
	await frames(1)
	ok(await _v6_settle(p), "a vista encaixa sozinha")
	var near: String = p.nearest_stall(rel)
	ok(_v6_on_stall(p) == near and p.facing == near, "encaixou de frente para a barraca mais próxima (%s; soltou em %.1f°)" % [near, wrapf(rel, 0, 360)])
	ok(absf(float(p.look) - rel) < 20.0, "sem inércia quando o dedo parou antes de soltar")
	ok(not shown("park_card"), "arrastar não abre a prévia")
	# arrasto rápido: a inércia leva a vista além de onde o dedo soltou
	var l1: float = p.look
	await _vl_drag(Vector2(820, 420), Vector2(520, 420), 3, true)
	var at_rel: float = p.look
	await frames(2)
	ok(absf(float(p.look) - at_rel) > 0.5, "inércia: continua girando depois de soltar (%.1f°)" % (float(p.look) - at_rel))
	ok(await _v6_settle(p), "a inércia freia e encaixa")
	ok(float(p.look) - l1 > (at_rel - l1) + 5.0, "girou além do arrasto (%.1f° > %.1f°)" % [float(p.look) - l1, at_rel - l1])
	ok(_v6_on_stall(p) != "", "parou de frente para uma barraca (%s)" % _v6_on_stall(p))
	# volta inteira: vários arrastos para o mesmo lado passam por todas as barracas
	var seen: = {}
	var total: = 0.0
	for k in 14:
		var a: float = p.look
		await _vl_drag(Vector2(940, 400), Vector2(540, 400), 8, false)
		await secs(0.3)
		_vl_touch(0, Vector2(540, 400), false)
		await frames(1)
		await _v6_settle(p)
		total += float(p.look) - a
		seen[p.facing] = true
	seen.erase("")
	ok(total >= 360.0, "dá a volta inteira (%.0f°)" % total)
	ok(seen.size() == p.ORDER.size(), "passou por todas as barracas (%d de %d)" % [seen.size(), p.ORDER.size()])
	# setinhas giram uma barraca
	var f0: String = p.facing
	await press("btn_park_arrow_r")
	await _v6_settle(p)
	ok(p.facing != f0 and p.facing != "" and p.angle_diff(float(p.stall_a[p.facing]), float(p.stall_a[f0])) > 0.0, "setinha da direita gira para a barraca da direita (%s -> %s)" % [f0, p.facing])
	await press("btn_park_arrow_l")
	await _v6_settle(p)
	ok(p.facing == f0, "setinha da esquerda volta")
	ok(not shown("park_card"), "giro não abriu a prévia")


func sc_vila6_fixa() -> void:
	var p: = await _vl_open_park()
	if p == null:
		return
	var l0: float = p.look
	var pos0: Vector3 = p.cam.global_position
	# pinça abrindo e fechando, giro e subida de dois dedos
	await _vl_two(Vector2(590, 380), Vector2(690, 380), Vector2(440, 380), Vector2(840, 380))
	await _vl_two(Vector2(440, 380), Vector2(840, 380), Vector2(600, 380), Vector2(680, 380))
	await _vl_two(Vector2(540, 300), Vector2(740, 300), Vector2(540, 460), Vector2(740, 460))
	await _vl_two(Vector2(540, 360), Vector2(740, 360), Vector2(640 - 100 * cos(0.6), 360 - 100 * sin(0.6)), Vector2(640 + 100 * cos(0.6), 360 + 100 * sin(0.6)))
	await _v6_settle(p)
	ok(_v6_fixed(p) and (p.cam.global_position as Vector3).distance_to(pos0) < 0.001, "dois dedos: sem pinça, sem andar, sem inclinar")
	ok(absf(float(p.look) - l0) < 0.5, "dois dedos não giram a vista (%.1f°)" % (float(p.look) - l0))
	# arrastar na vertical não inclina nem anda
	await _vl_drag(Vector2(640, 250), Vector2(645, 600), 10)
	await _v6_settle(p)
	ok(_v6_fixed(p) and absf(float(p.look) - l0) < 0.5, "arrastar na vertical não mexe na câmera")
	# roda do mouse, gesto de pinça e de arrastar do trackpad
	for b: int in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var ev: = InputEventMouseButton.new()
		ev.button_index = b
		ev.pressed = true
		ev.position = Vector2(640, 360)
		get_viewport().push_input(ev)
	var mg: = InputEventMagnifyGesture.new()
	mg.factor = 1.6
	mg.position = Vector2(640, 360)
	get_viewport().push_input(mg)
	var pg: = InputEventPanGesture.new()
	pg.delta = Vector2(5, 5)
	pg.position = Vector2(640, 360)
	get_viewport().push_input(pg)
	await frames(4)
	ok(_v6_fixed(p) and absf(float(p.look) - l0) < 0.5, "roda do mouse e gestos do trackpad não mexem na câmera")
	ok(not shown("park_card"), "nenhum gesto abriu a prévia")


func sc_vila6_previa() -> void:
	var p: = await _vl_open_park()
	if p == null:
		return
	var st: RefCounted = p.st
	var id: String = p.facing
	var sp: Vector2 = p.stall_screen(id)
	ok(Rect2(Vector2(200, 150), Vector2(880, 450)).has_point(sp), "barraca em frente no meio da tela (%s)" % sp)
	ok(p.stall_at(sp) == id, "toque em cima da barraca acha %s" % id)
	var r: Rect2 = p.stall_rect(id)
	ok(r.size.y > 260.0, "barraca em frente aparece grande (%.0f px de altura)" % r.size.y)
	# as vizinhas aparecem (pelo menos em parte)
	var vis: = 0
	for o: String in p.ORDER:
		if o == id:
			continue
		var ro: Rect2 = p.stall_rect(o)
		if ro.size.x > 0.0 and ro.intersects(Rect2(Vector2.ZERO, Vector2(1280, 720))):
			vis += 1
	ok(vis >= 2, "barracas vizinhas visíveis dos lados (%d)" % vis)
	# arrasto curto que passa do limite: não abre
	await _vl_drag(sp, sp + Vector2(40, 0), 4)
	await _v6_settle(p)
	ok(not shown("park_card"), "arrasto em cima da barraca não abre a prévia")
	# toque demorado: não abre
	sp = p.stall_screen(p.facing)
	_vl_touch(0, sp, true)
	await secs(0.7)
	_vl_touch(0, sp, false)
	await frames(2)
	ok(not shown("park_card"), "toque demorado não abre a prévia")
	# toque enquanto gira só segura a vista
	await _vl_drag(Vector2(900, 420), Vector2(500, 420), 3, true)
	await frames(1)
	ok(absf(float(p.look_vel)) > float(p.CAUGHT_VEL), "girando depois do arrasto rápido (%.0f°/s)" % float(p.look_vel))
	await _vl_tap(Vector2(640, 380))
	ok(not shown("park_card"), "toque que segura a vista girando não abre barraca")
	ok(await _v6_settle(p) and p.facing != "", "parou de frente para uma barraca")
	# toque curto: abre a prévia da barraca tocada
	id = p.facing
	if id == "":
		return
	st.mg_prog(id)["meta"]["plv"] = 7
	await _vl_tap(p.stall_screen(id))
	ok(shown("park_card") and p.sel == id, "toque curto abre a prévia de %s" % id)
	await secs(0.6)
	ok((find("park_card_name") as Label).text == MG.info(id)["name"], "prévia com o nome")
	ok((find("park_card_genre") as Label).text == MG.info(id)["genre"], "prévia com o gênero")
	ok((find("park_card_level") as Label).text == "Nível 7", "prévia com o nível do jogador (%s)" % (find("park_card_level") as Label).text)
	ok(p.preview_mg != null and is_instance_valid(p.preview_mg) and p.preview_vp.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "jogo rodando ao vivo na prévia")
	ok(shown("btn_park_play") and shown("btn_park_close"), "botões JOGAR e fechar")
	for b: String in ["btn_park_desafio", "btn_park_shop", "btn_park_colecao", "btn_park_missoes"]:
		ok(find(b) == null, "%s saiu da prévia (foi para o menu)" % b)
	ok(not shown("btn_park_arrow_l") and not shown("btn_park_facing"), "setinhas e nome somem com a prévia aberta")
	await _v6_settle(p)
	var bx: Vector2 = p.stall_screen(id)
	ok(bx.x > 60.0 and bx.x < 1280.0 - 560.0, "barraca à esquerda da prévia (x = %.0f)" % bx.x)
	# arrastar com a prévia aberta não gira
	var lk: float = p.look
	await _vl_drag(Vector2(300, 400), Vector2(500, 400), 6)
	ok(absf(float(p.look) - lk) < 0.5 and shown("park_card"), "com a prévia aberta o arrasto não gira")
	# outra barraca sem plv: Nível 1; o nome em frente também abre a prévia
	await press("btn_park_close")
	ok(await _v6_settle(p), "fechou e voltou ao giro")
	ok(not shown("park_card") and _v6_on_stall(p) == id, "fechar volta de frente para %s" % id)
	await press("btn_park_arrow_r")
	await _v6_settle(p)
	var id2: String = p.facing
	if st.mg_progress.has(id2):
		st.mg_progress[id2]["meta"].erase("plv")
	await press("btn_park_facing")
	ok(shown("park_card") and p.sel == id2, "tocar no nome em frente abre a prévia de %s" % id2)
	await secs(0.3)
	ok((find("park_card_level") as Label).text == "Nível 1", "sem nível salvo: Nível 1")
	# tocar no vazio (céu) fecha
	await _vl_tap(Vector2(200, 110))
	ok(not shown("park_card"), "toque fora fecha a prévia")
	await _v6_settle(p)
	ok(_v6_on_stall(p) == id2, "e a vista volta para a barraca")


func sc_vila6_jogar() -> void:
	var p: = await _vl_open_park()
	if p == null:
		return
	var st: RefCounted = p.st
	var id: String = p.facing
	await _vl_tap(p.stall_screen(id))
	ok(shown("park_card"), "prévia aberta")
	var e0: int = st.mg_energy
	await press("btn_park_play")
	await frames(3)
	ok(p.mg_shell != null, "JOGAR abriu a moldura do jogo")
	ok(p.mg_node == null, "JOGAR não começou a partida")
	ok(p.mg_shell != null and str(p.mg_shell.screen) == "balcao" and shown("mg_balcao"), "JOGAR abriu o balcão (menu) de %s" % id)
	ok(int(st.mg_energy) == e0, "energia não mudou (%d -> %d)" % [e0, int(st.mg_energy)])
	await shot("vila6_balcao")
	await press("btn_balcao_exit")
	ok(await wait_until(func() -> bool: return p.mg_shell == null, 5.0), "saiu do balcão")
	await frames(3)
	if shown("park_card"):
		await press("btn_park_close")
	ok(await _v6_settle(p), "fechar volta ao giro")
	ok(not shown("park_card") and _v6_on_stall(p) == id and shown("btn_park_arrow_r"), "de volta ao giro de frente para %s" % id)
	var l0: float = p.look
	await _vl_drag(Vector2(440, 420), Vector2(840, 420), 8, false)
	await secs(0.3)
	_vl_touch(0, Vector2(840, 420), false)
	await frames(1)
	await _v6_settle(p)
	ok(absf(float(p.look) - l0) > 10.0, "arrastar gira de novo depois de voltar (%.1f°)" % (float(p.look) - l0))


# Orçamento de desenhos (renderer Mobile) olhando para os 4 lados e para cada
# barraca; com FARM_OUT tira prints em 1280x720 e 1600x720 (vistas e prévia).
func sc_vila6_desenhos() -> void:
	var p: = await _vl_open_park()
	if p == null:
		return
	for w: Vector2i in [Vector2i(1280, 720), Vector2i(1600, 720)]:
		get_window().size = w
		await frames(4)
		await secs(0.3)
		var tag: = "%dx%d" % [w.x, w.y]
		var worst: = 0
		for d: Array in [[0.0, "roda"], [90.0, "leste"], [180.0, "entrada"], [270.0, "oeste"]]:
			p.spin_to(float(d[0]))
			ok(await _v6_settle(p) and absf(p.angle_diff(float(p.look), float(d[0]))) < 0.2, "%s girou para %s" % [tag, d[1]])
			await secs(0.4)
			var dd: = await _vl_draws()
			worst = maxi(worst, dd)
			print("  %s desenhos olhando %s (%.0f°): %d" % [tag, d[1], d[0], dd])
			ok(dd <= VL_BUDGET_OPEN, "%s olhando %s: %d desenhos <= %d" % [tag, d[1], dd, VL_BUDGET_OPEN])
			await shot("vila6_%s_%s" % [tag, d[1]])
		for id: String in p.ORDER:
			p.spin_to(float(p.stall_a[id]))
			ok(await _v6_settle(p) and p.facing == id, "%s de frente para %s" % [tag, id])
			var dn: = await _vl_draws(4)
			worst = maxi(worst, dn)
			ok(dn <= VL_BUDGET_OPEN, "%s de frente para %s: %d desenhos <= %d" % [tag, id, dn, VL_BUDGET_OPEN])
			if id in ["bando", "expedicao", "catapulta"]:
				await shot("vila6_%s_frente_%s" % [tag, id])
		print("  %s pior caso: %d desenhos" % [tag, worst])
		p.open_card("sobrevivente")
		await _v6_settle(p)
		await secs(1.2)
		print("  %s desenhos com a prévia ao vivo: %d" % [tag, await _vl_draws()])
		await shot("vila6_%s_previa" % tag)
		await press("btn_park_close")
		await _v6_settle(p)
	get_window().size = Vector2i(1280, 720)
	await frames(4)


# Quadros para o gif (FARM_OUT/giro_NNN.png): gira a vista e abre uma barraca.
func sc_vila6_gif() -> void:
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
		img.save_png(out_dir.path_join("giro_%03d.png" % n[0]))
		n[0] += 1
	var hold: = func(s: float) -> void:
		var t0: = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < int(s * 1000.0):
			await grab.call()
			await frames(1)
	var drag: = func(a: Vector2, b: Vector2, steps: int, fling: bool) -> void:
		_vl_touch(0, a, true)
		await frames(1)
		var prev: = a
		for k in steps:
			var cur: = a.lerp(b, float(k + 1) / steps)
			_vl_move(0, prev, cur)
			prev = cur
			await grab.call()
		if not fling:
			await secs(0.15)
		_vl_touch(0, b, false)
		await frames(1)
	await hold.call(0.6)
	await drag.call(Vector2(900, 420), Vector2(560, 420), 8, false)
	await hold.call(1.0)
	await drag.call(Vector2(900, 420), Vector2(500, 420), 4, true)
	await hold.call(1.8)
	await drag.call(Vector2(400, 420), Vector2(700, 420), 8, false)
	await hold.call(1.0)
	await _vl_tap(p.stall_screen(p.facing))
	await hold.call(2.4)
	await press("btn_park_close")
	await hold.call(1.4)
	print("  quadros do giro: %d" % n[0])
	ok(n[0] > 0 or out_dir == "", "gravou quadros")


# ---------------------------------------------------------------- progressão (Fase 6)
# Menu do jogo (balcão novo) sem gastar energia, Heróis, subir, equipar,
# partida com herói/equipamento, cartão de fim com baú abrindo e Trilha.
# Com FARM_OUT tira prints em 1280x720 e 1600x720.

const PROG_ID: = "sobrevivente"


func _prog_sizes() -> Array:
	return [Vector2i(1280, 720), Vector2i(1600, 720)] if out_dir != "" else [Vector2i(1280, 720)]


func _prog_state(st: RefCounted) -> void:
	var p: Dictionary = st.mg_prog(PROG_ID)
	p["tickets"] = 140
	st.mg_add_xp(PROG_ID, 1400)
	st.mg_prog(PROG_ID)["meta"]["pimenta_max"] = 2
	st.mg_prog(PROG_ID)["meta"]["pimenta_sel"] = 1
	st.mg_cards_add(PROG_ID, {"espantalho": 9, "heroi_vaca": 3, "heroi_pato": 2})
	st.mg_heroes_refresh(PROG_ID)


func sc_prog_menu() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	_prog_state(st)
	st.mg_energy = 3
	for w: Vector2i in _prog_sizes():
		await _loja_window(w)
		var tag: = "%dx%d" % [w.x, w.y]
		var e0: int = st.mg_energy
		ok(g.open_minigame(PROG_ID, false, true, 0, "balcao"), "abriu o menu (%s)" % tag)
		await frames(3)
		ok(shown("mg_balcao") and g.mg_node == null, "menu aberto, sem partida")
		eq_e2e(st.mg_energy, e0, "abrir o menu não gasta energia")
		for b: String in ["btn_balcao_play", "btn_balcao_herois", "btn_balcao_shop", "btn_balcao_col", "btn_balcao_missoes",
				"btn_balcao_trilha", "btn_balcao_recorde", "btn_balcao_daily", "btn_balcao_exit", "btn_balcao_nivel",
				"gear_slot_0", "gear_slot_1", "gear_slot_2", "balcao_heroi", "pim_1", "balcao_proximo"]:
			ok(shown(b), "menu tem %s (%s)" % [b, tag])
		var dock: = find("balcao_doca") as Control
		await secs(1.0)
		var r0: = (find("btn_balcao_play") as Control).get_global_rect()
		ok(get_viewport().get_visible_rect().encloses(r0), "JOGAR dentro da tela (%s)" % tag)
		ok(dock != null and get_viewport().get_visible_rect().encloses(dock.get_global_rect().grow(-1)), "doca inteira na tela (%s)" % tag)
		await shot("prog_menu_" + tag)
		await press("btn_balcao_play")
		ok(g.mg_node != null, "JOGAR do menu começou a partida")
		eq_e2e(st.mg_energy, e0 - 1, "só o JOGAR gasta energia")
		if g.mg_node != null:
			g.mg_node.quit()
		ok(await wait_until(func() -> bool: return shown("mg_balcao"), 5.0), "desistir volta ao menu")
		await press("btn_balcao_exit")
		ok(await wait_until(func() -> bool: return g.mg_shell == null, 5.0), "saiu")
	await _loja_window(Vector2i(1280, 720))
	# jogos ainda sem ROSTER: mascote genérico, cenário genérico, Heróis funcionando
	# (a Pescaria ganhou os 7 pescadores na Fase 6, onda 1: veja sc_psc_telas)
	for gid: String in ["cercadinho"]:
		ok(g.open_minigame(gid, true, false, 0, "balcao"), "%s: menu" % gid)
		await secs(1.0)
		ok(shown("balcao_heroi"), "%s: herói-padrão no menu" % gid)
		await shot("prog_menu_" + gid)
		await press("btn_balcao_herois")
		ok(shown("hero_card_mascote"), "%s: tela de Heróis com o mascote" % gid)
		await press("btn_heroes_back")
		await press("btn_balcao_exit")
		await wait_until(func() -> bool: return g.mg_shell == null, 5.0)
	# Parque: play(id) e play(id, "balcao") abrem o menu sem gastar
	await press("btn_hub")
	ok(await wait_until(func() -> bool: return park() != null and bool(park().is_built) and not Flow.busy, 90.0), "parque carregou")
	var p: = park()
	if p == null:
		return
	var e1: int = st.mg_energy
	ok(p.play(PROG_ID, "balcao"), "Parque: play(id, \"balcao\")")
	await frames(3)
	ok(shown("mg_balcao") and p.mg_node == null, "Parque: balcão sem partida")
	await press("btn_balcao_exit")
	await wait_until(func() -> bool: return p.mg_shell == null, 5.0)
	ok(p.play(PROG_ID), "Parque: play(id) (padrão \"play\")")
	await frames(3)
	ok(shown("mg_balcao") and p.mg_node == null, "Parque: \"play\" também abre o menu")
	eq_e2e(st.mg_energy, e1, "Parque: nada de energia gasta")
	await press("btn_balcao_play")
	ok(p.mg_node != null, "Parque: JOGAR do menu começa")
	eq_e2e(st.mg_energy, e1 - 1, "Parque: JOGAR gastou 1")
	if p.mg_node != null:
		p.mg_node.quit()
	await wait_until(func() -> bool: return shown("mg_balcao"), 5.0)
	p.mg_close()
	await frames(3)


func sc_prog_herois() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	_prog_state(st)
	# Pato-Ninja trancado (falta a Pimenta 1) para a tela mostrar o cadeado
	st.mg_prog(PROG_ID)["meta"]["pimenta_max"] = 0
	st.mg_prog(PROG_ID)["meta"]["pimenta_sel"] = 0
	st.mg_p6(PROG_ID)["heroes"]["heroi_pato"]["lv"] = 0
	for w: Vector2i in _prog_sizes():
		await _loja_window(w)
		var tag: = "%dx%d" % [w.x, w.y]
		if w.x > 1280:
			st.mg_add_xp(PROG_ID, 900)
			st.mg_hero_select(PROG_ID, "espantalho")
		ok(g.open_minigame(PROG_ID, true, false, 0, "balcao"), "menu")
		await frames(3)
		await press("btn_balcao_herois")
		ok(shown("mg_herois") and shown("heroes_grid"), "tela de Heróis")
		for h: String in ["espantalho", "heroi_vaca", "heroi_pato"]:
			ok(shown("hero_card_" + h), "carta do herói %s" % h)
		ok(shown("hero_panel") and shown("btn_hero_up") and shown("hero_stats"), "painel com atributos e Subir")
		await secs(0.6)
		await shot("prog_herois_" + tag)
		# trancado mostra o que falta
		if st.mg_hero_lv(PROG_ID, "heroi_pato") < 1:
			await press("hero_card_heroi_pato")
			ok(shown("hero_lock_title") and shown("hero_falta"), "Pato trancado mostra o que falta")
			await secs(0.3)
			await shot("prog_heroi_trancado_" + tag)
		# subir de nível
		await press("hero_card_espantalho")
		var lv0: int = st.mg_hero_lv(PROG_ID, "espantalho")
		if st.mg_hero_info(PROG_ID, "espantalho")["can_up"]:
			await press("btn_hero_up")
			eq_e2e(st.mg_hero_lv(PROG_ID, "espantalho"), lv0 + 1, "Espantalho subiu (%s)" % tag)
			await secs(0.35)
			await shot("prog_heroi_subindo_" + tag)
		await secs(1.0)
		# escolher a Vaca (liberada no nível 3)
		ok(st.mg_hero_lv(PROG_ID, "heroi_vaca") >= 1, "Vaca liberada pelo nível do jogador")
		await press("hero_card_heroi_vaca")
		await press("btn_hero_pick")
		eq_e2e(st.mg_hero_sel(PROG_ID), "heroi_vaca", "Vaca escolhida")
		await press("hero_look_10")
		await secs(0.4)
		await shot("prog_heroi_visual10_" + tag)
		await press("btn_heroes_back")
		ok(shown("mg_balcao"), "voltou ao menu")
		# equipar: compra na loja (aba Equipamentos) e confere o espaço
		await press("btn_balcao_shop")
		ok(await wait_until(func() -> bool: return shown("shop_grid"), 3.0), "loja abriu")
		await press("shop_tab_equip")
		await press("shop_item_gear_chapeu")
		if st.mg_gear_lv(PROG_ID, "gear_chapeu") == 0:
			await press("shop_buy")
			eq_e2e(st.mg_gear_lv(PROG_ID, "gear_chapeu"), 1, "Chapéu comprado (nível 1)")
		var gl0: int = st.mg_gear_lv(PROG_ID, "gear_chapeu")
		await press("shop_buy")
		eq_e2e(st.mg_gear_lv(PROG_ID, "gear_chapeu"), gl0 + 1, "Chapéu subiu um nível na loja")
		await secs(0.4)
		await shot("prog_loja_equip_" + tag)
		await press("shop_back")
		await frames(3)
		ok("gear_chapeu" in st.mg_gear_eq(PROG_ID), "equipado num espaço")
		await press("gear_slot_0")
		ok(shown("gear_picker") and shown("gear_row_gear_chapeu"), "seletor de equipamentos")
		await secs(0.3)
		await shot("prog_equip_escolher_" + tag)
		await press("gear_pick_gear_chapeu")
		ok(not "gear_chapeu" in st.mg_gear_eq(PROG_ID), "Tirar desequipa")
		await press("gear_pick_gear_chapeu")
		ok("gear_chapeu" in st.mg_gear_eq(PROG_ID), "Equipar de novo")
		await press("gear_pick_close")
		# Trilha
		await press("btn_balcao_trilha")
		ok(shown("mg_trilha") and find("trail_node_30") != null, "Trilha com 30 níveis")
		var pend: Array = st.mg_trail_pending(PROG_ID)
		ok(not pend.is_empty() and shown("trail_claim_%d" % int(pend[0])), "recompensa pendente com Pegar")
		await secs(0.8)
		await shot("prog_trilha_" + tag)
		if 3 in pend:
			await press("trail_claim_3")
			ok(3 in st.mg_p6(PROG_ID)["trail_claimed"], "pegou o nível 3")
			await secs(0.2)
		if shown("chest_fx"):
			await press("chest_ok")
		if shown("trail_claim_all"):
			await press("trail_claim_all")
			eq_e2e(st.mg_trail_pending(PROG_ID), [], "Pegar tudo")
		await press("btn_trail_back")
		# baús guardados abrem no menu
		if shown("btn_balcao_bau"):
			var n0: int = (st.mg_p6(PROG_ID)["chests"] as Array).size()
			await press("btn_balcao_bau")
			ok(shown("chest_fx"), "baú guardado abrindo")
			eq_e2e((st.mg_p6(PROG_ID)["chests"] as Array).size(), n0 - 1, "baú saiu da fila")
			await secs(1.3)
			await shot("prog_bau_menu_" + tag)
			await secs(1.2)
			await press("chest_ok")
		await press("btn_balcao_exit")
		await wait_until(func() -> bool: return g.mg_shell == null, 5.0)
	await _loja_window(Vector2i(1280, 720))
	var t: RefCounted = load("res://scripts/game/state.gd").new()
	ok(t.from_dict(JSON.parse_string(JSON.stringify(st.to_dict()))), "save carrega")
	eq_e2e(t.mg_hero_sel(PROG_ID), "heroi_vaca", "save: herói escolhido")
	ok("gear_chapeu" in t.mg_gear_eq(PROG_ID), "save: equipamento")


func sc_prog_partida() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	_prog_state(st)
	st.mg_hero_select(PROG_ID, "heroi_vaca")
	st.mg_p6(PROG_ID)["gear"]["gear_chapeu"] = 3
	st.mg_gear_equip(PROG_ID, "gear_chapeu")
	ok(g.open_minigame(PROG_ID, true, false, 0, "balcao"), "menu")
	await frames(3)
	await secs(0.9)
	await press("btn_balcao_play")
	ok(g.mg_node != null, "partida começou")
	if g.mg_node == null:
		return
	var run: Dictionary = g.mg_node.ctx["run"]
	eq_e2e(String(run["hero"]["id"]), "heroi_vaca", "ctx.run.hero.id")
	eq_e2e(float(run["hero"]["stats"]["hp"]), 160.0 + 32.0, "vida da Vaca nível 1 + Chapéu nível 3")
	ok({"id": "gear_chapeu", "level": 3} in run["gear"], "ctx.run.gear")
	eq_e2e(g.mg_node.hero_id(), "heroi_vaca", "jogo usa o herói escolhido")
	eq_e2e(int(g.mg_node.gear_level("gear_chapeu")), 3, "helper gear_level")
	ok(is_equal_approx(float(g.mg_node.sim.max_hp), 192.0 + (25.0 if g.mg_node.has_item("perm_vida") else 0.0)), "vida aplicada na partida (%s)" % g.mg_node.sim.max_hp)
	var xp0: int = st.mg_xp(PROG_ID)
	var ended: = await _mg_play_to_end(g, PROG_ID)
	ok(ended, "fim de partida")
	ok(st.mg_xp(PROG_ID) > xp0, "ganhou XP")
	ok(shown("end_xp") and shown("end_bau"), "cartão de fim com XP e baú")
	await secs(2.2)
	for w: Vector2i in _prog_sizes():
		await _loja_window(w)
		await secs(0.4)
		await shot("prog_fim_%dx%d" % [w.x, w.y])
	await _loja_window(Vector2i(1280, 720))
	var n0: int = (st.mg_p6(PROG_ID)["chests"] as Array).size()
	var c0: int = st.mg_hero_cards(PROG_ID, "espantalho") + st.mg_hero_cards(PROG_ID, "heroi_vaca") + st.mg_hero_cards(PROG_ID, "heroi_pato")
	await press("btn_end_bau")
	ok(shown("chest_fx"), "baú abrindo")
	eq_e2e((st.mg_p6(PROG_ID)["chests"] as Array).size(), n0 - 1, "baú do fim aberto")
	await secs(0.5)
	await shot("prog_bau_tremendo")
	await secs(0.75)
	await shot("prog_bau_abrindo")
	await secs(1.4)
	await shot("prog_bau_cartas")
	var c1: int = st.mg_hero_cards(PROG_ID, "espantalho") + st.mg_hero_cards(PROG_ID, "heroi_vaca") + st.mg_hero_cards(PROG_ID, "heroi_pato")
	ok(c1 > c0 or st.mg_hero_lv(PROG_ID, "espantalho") >= 10, "cartas entraram (%d -> %d)" % [c0, c1])
	await press("chest_ok")
	ok(shown("end_card") and find("btn_end_bau") == null, "volta ao cartão com o baú aberto")
	await press("btn_end_balcao")
	ok(shown("mg_balcao"), "menu")
	await press("btn_balcao_exit")
	ok(await wait_until(func() -> bool: return g.mg_shell == null, 5.0), "saiu")


# ---------------------------------------------------------------- Pescaria (Fase 6, onda 1)

const PSC_ID: = "pesca"
const PSC_HEROES: = ["pato", "urso", "lontra", "garca", "pinguim", "gato", "capivara"]


func _psc_state(st: RefCounted, hero: String, hlv: int, pim: = 0) -> void:
	var P: GDScript = load("res://scripts/minigames/prog.gd")
	st.mg_prog(PSC_ID)["tickets"] = 400
	st.mg_add_xp(PSC_ID, P.xp_total(12) - st.mg_xp(PSC_ID))
	st.mg_prog(PSC_ID)["meta"]["pimenta_max"] = maxi(pim, 2)
	st.mg_prog(PSC_ID)["meta"]["pimenta_sel"] = pim
	for h: String in PSC_HEROES:
		st.mg_p6(PSC_ID)["heroes"][h] = {"lv": hlv, "cards": 3}
	st.mg_hero_select(PSC_ID, hero)
	st.mg_energy = 20


func _psc_start(g: Node) -> Control:
	ok(g.open_minigame(PSC_ID, true, false, 0, "balcao"), "pesca: menu")
	await frames(3)
	await secs(0.6)
	await press("btn_balcao_play")
	ok(await wait_until(func() -> bool: return g.mg_node != null, 5.0), "pesca: partida começou")
	return g.mg_node


# partida inteira (robô) com herói nível 10 e equipamento: vence o chefe final
func sc_psc_partida() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	_psc_state(st, "lontra", 10)
	st.mg_p6(PSC_ID)["gear"]["vara_bambu"] = 3
	st.mg_p6(PSC_ID)["gear"]["molinete"] = 2
	st.mg_gear_equip(PSC_ID, "vara_bambu")
	st.mg_gear_equip(PSC_ID, "molinete")
	var won: = false
	for attempt in 2:
		var node: = await _psc_start(g)
		if node == null:
			return
		var run: Dictionary = node.ctx["run"]
		eq_e2e(String(run["hero"]["id"]), "lontra", "herói escolhido na partida")
		ok(is_equal_approx(float(node.kit["start"]), 0.4), "jeito da Lontra no kit")
		ok(float(node.kit["auto_gain"]) > 0.0 and float(node.kit["zone"]) > 1.1, "equipamentos no kit")
		eq_e2e(PSC_ID in MG.LIST, true, "registro")
		var fb: String = node.plan["final_boss"]
		ok(node.plan["spots"].size() == int(run["minutes_target"]), "pontos = minutos (%d)" % node.plan["spots"].size())
		mg_got_result = false
		node.finished.connect(_on_mg_finished)
		node.autoplay()
		await secs(2.0)
		await shot("psc_partida_%d_a" % attempt)
		await wait_until(func() -> bool: return mg_got_result or (is_instance_valid(node) and String(node.phase) == "briga" and bool(node.boss_cast)), MG_TIMEOUT)
		if not mg_got_result:
			await secs(0.3)
			await shot("psc_partida_%d_chefe" % attempt)
		ok(await wait_until(func() -> bool: return mg_got_result, MG_TIMEOUT), "partida terminou")
		ok(await wait_until(func() -> bool: return shown("end_card"), 5.0), "cartão de fim")
		await secs(1.2)
		await shot("psc_partida_%d_fim" % attempt)
		if mg_result.get("win", false):
			won = true
			ok(fb in (mg_result.get("bosses", []) as Array), "vitória com o chefe final pescado (%s)" % fb)
			ok((mg_result.get("col", []) as Array).size() >= 3, "peças da coleção reportadas")
			ok((mg_result.get("stats", {}) as Dictionary).has("peixes"), "estatísticas para as missões")
			ok(float(mg_result.get("time", 0.0)) > 120.0, "tempo da partida (%d s de jogo)" % int(mg_result.get("time", 0.0)))
		await press("btn_end_balcao")
		await frames(3)
		await press("btn_balcao_exit")
		await wait_until(func() -> bool: return g.mg_shell == null, 5.0)
		if won:
			break
	ok(won, "robô venceu o chefe final")


# Pimenta 5: partida longa (10 pontos), mais difícil; vai até o fim
func sc_psc_pimenta() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	_psc_state(st, "capivara", 10, 5)
	var node: = await _psc_start(g)
	if node == null:
		return
	eq_e2e(int(node.ctx["run"]["pimenta"]), 5, "Pimenta 5")
	eq_e2e(node.plan["spots"].size(), 10, "10 pontos na Pimenta 5")
	ok(int(node.lines) == int(node.kit["lines"]) and int(node.lines) <= 5, "linhas na Pimenta 5 (%d)" % node.lines)
	mg_got_result = false
	node.finished.connect(_on_mg_finished)
	node.autoplay()
	await secs(4.0)
	await shot("psc_pimenta5_jogo")
	ok(await wait_until(func() -> bool: return mg_got_result, MG_TIMEOUT), "partida da Pimenta 5 terminou")
	ok(not mg_result.get("quit", false), "jogou até o fim")
	print("    pesca pimenta 5: win=%s chefes=%s pontos=%s" % [mg_result.get("win"), mg_result.get("bosses"), mg_result.get("score")])
	ok(await wait_until(func() -> bool: return shown("end_card"), 5.0), "cartão de fim")
	await secs(1.2)
	await shot("psc_pimenta5_fim")
	await press("btn_end_exit")
	await wait_until(func() -> bool: return g.mg_shell == null, 5.0)


# prints de cada água, de cada chefe brigando, da Peixedex e do card de ponto
func sc_psc_aguas() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	_psc_state(st, "pato", 7)
	st.mg_prog(PSC_ID)["meta"]["dex"] = {"lambari": {"n": 3, "kg": 0.2}, "bagre": {"n": 1, "kg": 3.1}, "bacalhau": {"n": 1, "kg": 2.0},
		"polvo_ladrao": {"n": 1, "kg": 40.0}, "voador": {"n": 2, "kg": 0.5}, "pegaso": {"n": 1, "kg": 12.0}, "lanterna": {"n": 1, "kg": 0.6},
		"pirarucu": {"n": 1, "kg": 90.0}, "narval": {"n": 1, "kg": 100.0}}
	var node: = await _psc_start(g)
	if node == null:
		return
	await secs(1.0)
	await shot("psc_ponto_intro")
	var evs: = ["", "cardume", "tempestade", "", "", "cardume", "", ""]
	var mds: = ["", "", "", "noite", "chuva", "", "vento", ""]
	for w in 8:
		node.test_scene(w, "", String(evs[w]), String(mds[w]))
		await secs(0.8)
		await shot("psc_agua_%d" % w)
	var PDS: GDScript = load("res://scripts/minigames/pesca_dados.gd")
	for b: String in PDS.BOSS_ORDER:
		node.test_scene(int(PDS.BOSS_HOME[b]), b)
		ok(String(node.phase) == "briga" and bool(node.fight.get("boss", false)), "briga com %s" % b)
		await secs(3.2)
		await shot("psc_chefe_%s" % b)
	node.test_scene(5, "polvo_ladrao")
	node._to("chefe")
	await secs(0.6)
	await shot("psc_chefe_card")
	node._to("pronto")
	node.dex_open = true
	await secs(0.4)
	await shot("psc_peixedex")
	node.dex_open = false
	node.quit()
	await wait_until(func() -> bool: return shown("mg_balcao"), 5.0)
	await press("btn_balcao_exit")
	await wait_until(func() -> bool: return g.mg_shell == null, 5.0)


# tela de Heróis com os 7 nos níveis 1, 5 e 10, menu e loja
func sc_psc_telas() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	for lv: int in [1, 5, 10]:
		_psc_state(st, "pato", lv)
		ok(g.open_minigame(PSC_ID, true, false, 0, "balcao"), "menu (nível %d)" % lv)
		await frames(3)
		await secs(0.8)
		if lv == 10:
			await shot("psc_menu")
		await press("btn_balcao_herois")
		ok(shown("heroes_grid"), "tela de Heróis")
		for h: String in PSC_HEROES:
			ok(find("hero_card_" + h) != null, "carta %s" % h)
		await secs(0.6)
		await shot("psc_herois_nv%d" % lv)
		if lv == 10:
			for h: String in ["urso", "capivara"]:
				await press("hero_card_" + h)
				await secs(0.5)
				await shot("psc_heroi_%s_nv10" % h)
		await press("btn_heroes_back")
		await press("btn_balcao_exit")
		await wait_until(func() -> bool: return g.mg_shell == null, 5.0)
	# trancados mostram o que falta (Gato: Pimenta 2; Capivara: coleção)
	st.mg_p6(PSC_ID)["heroes"]["gato"]["lv"] = 0
	st.mg_p6(PSC_ID)["heroes"]["capivara"]["lv"] = 0
	st.mg_prog(PSC_ID)["meta"]["pimenta_max"] = 0
	ok(g.open_minigame(PSC_ID, true, false, 0, "balcao"), "menu")
	await frames(3)
	await press("btn_balcao_herois")
	await press("hero_card_capivara")
	ok(shown("hero_falta"), "Capivara trancada mostra o que falta")
	await secs(0.4)
	await shot("psc_heroi_trancado")
	await press("btn_heroes_back")
	# loja: aba de equipamentos com varas, iscas, barcos, molinete e rede
	await press("btn_balcao_shop")
	ok(await wait_until(func() -> bool: return shown("shop_grid"), 3.0), "loja abriu")
	await press("shop_tab_equip")
	for gid: String in ["vara_bambu", "isca_minhoca", "barco_gelo", "molinete", "rede"]:
		ok(find("shop_item_" + gid) != null, "loja tem %s" % gid)
	await secs(0.5)
	await shot("psc_loja_equip")
	await press("shop_item_barco_gelo")
	await secs(0.4)
	await shot("psc_loja_barco_gelo")
	var sc: Node = find("shop_scroll")
	if sc is ScrollContainer:
		(sc as ScrollContainer).scroll_vertical = 600
		await secs(0.4)
		await shot("psc_loja_equip_2")
		(sc as ScrollContainer).scroll_vertical = 1400
		await secs(0.4)
		await shot("psc_loja_equip_3")
	await press("shop_back")
	await frames(3)
	await press("btn_balcao_exit")
	await wait_until(func() -> bool: return g.mg_shell == null, 5.0)


# folhas de conferência: os 20 equipamentos e os 7 pescadores nos níveis 1/3/5/7/10
func sc_psc_folhas() -> void:
	await secs(0.5)
	var ART: GDScript = load("res://scripts/minigames/pesca_arte.gd")
	var PDS: GDScript = load("res://scripts/minigames/pesca_dados.gd")
	var layer: = CanvasLayer.new()
	layer.layer = 100
	get_tree().root.add_child(layer)
	var c: = Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(c)
	var font: Font = load("res://scripts/lib.gd").font(800)
	var page: = [0]
	c.draw.connect(func() -> void:
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(1.0, 0.96, 0.84))
		if page[0] == 0:
			for i in PDS.GEAR.size():
				var gid: String = PDS.GEAR[i]["id"]
				var r: = Rect2(20 + (i % 7) * 180, 20 + int(i / 7.0) * 230, 170, 170)
				c.draw_rect(r, Color(0.9, 0.85, 0.72))
				ok(ART.draw_shop_item(c, gid, r, 0.7), "desenho de %s" % gid)
				c.draw_string(font, Vector2(r.position.x, r.end.y + 24), String(PDS.GEAR[i]["name"]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color(0.2, 0.1, 0.07))
		else:
			var lvs: = [1, 3, 5, 7, 10]
			for hi in PDS.ROSTER.size():
				for li in lvs.size():
					var r: = Rect2(40 + li * 250, 10 + hi * 100, 98, 98)
					ART.draw_hero(c, String(PDS.ROSTER[hi]["id"]), int(lvs[li]), r, 0.5)
					c.draw_string(font, Vector2(r.end.x + 4, r.get_center().y), "%s nv%d" % [PDS.ROSTER[hi]["name"], lvs[li]], HORIZONTAL_ALIGNMENT_LEFT, 140, 14, Color(0.2, 0.1, 0.07))
	)
	await secs(0.3)
	await shot("psc_folha_itens")
	page[0] = 1
	c.queue_redraw()
	await secs(0.3)
	await shot("psc_folha_herois")
	layer.queue_free()


# ================================================================ Expedição (Fase 6)

const EXP_ID: = "expedicao"
const EXP_HEROES: = ["galinha_paladina", "vaca_guardia", "porco_barbaro", "ovelha_curandeira", "raposa_ladina", "coruja_maga", "bode_cacador"]


# jogador nível 12–19 (3 espaços de equipamento, Castelo ainda fechado)
func _exp_state(st: RefCounted, hid: String, lv: int, pim: int) -> void:
	var guard: = 0
	while st.mg_plv(EXP_ID) < 12 and guard < 200:
		st.mg_add_xp(EXP_ID, 50)
		guard += 1
	st.mg_prog(EXP_ID)["meta"]["pimenta_max"] = pim
	st.mg_prog(EXP_ID)["meta"]["pimenta_sel"] = pim
	st.mg_prog(EXP_ID)["tickets"] = 200
	st.mg_energy = 5
	st.mg_heroes_refresh(EXP_ID)
	st.mg_p6(EXP_ID)["heroes"][hid] = {"lv": lv, "cards": 0}
	st.mg_hero_select(EXP_ID, hid)


# Abre o balcão e começa a partida; devolve o nó do jogo
func _exp_start(g: Node) -> Control:
	ok(g.open_minigame(EXP_ID, true, false, 0, "balcao"), "expedição: menu")
	await frames(3)
	await secs(0.4)
	await press("btn_balcao_play")
	ok(await wait_until(func() -> bool: return g.mg_node != null, 5.0), "expedição: partida começou")
	return g.mg_node


# Joga no automático tirando fotos do mapa, de uma luta e do chefe final
func _exp_play(g: Node, tag: String) -> bool:
	var node: Control = g.mg_node
	mg_got_result = false
	node.finished.connect(_on_mg_finished)
	node.autoplay()
	var shots: = {}
	var t0: = Time.get_ticks_msec()
	while not mg_got_result and (Time.get_ticks_msec() - t0) / 1000.0 < MG_TIMEOUT:
		await get_tree().process_frame
		if not is_instance_valid(node):
			break
		var ph: = String(node.phase)
		var room: Dictionary = node.rn.get("room", {})
		var key: = ""
		if ph == "map" and not shots.has("mapa"):
			key = "mapa"
		elif ph == "fight" and String(room.get("type", "")) == "luta" and not shots.has("luta"):
			key = "luta"
		elif ph == "fight" and String(room.get("type", "")) == "chefe" and int(node.rn["act"]) == 1 and not shots.has("chefe"):
			key = "chefe"
		elif ph == "relic" and not shots.has("reliquia"):
			key = "reliquia"
		if key != "":
			shots[key] = true
			if key == "chefe":
				await secs(0.9)
			elif key == "luta":
				await secs(0.12)
			await shot("exp_%s_%s" % [tag, key])
	ok(mg_got_result, "expedição %s: partida terminou" % tag)
	var ended: = await wait_until(func() -> bool: return shown("end_card"), 5.0)
	ok(ended, "expedição %s: cartão de fim" % tag)
	return mg_got_result


func sc_exp_corrida() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	_exp_state(st, "porco_barbaro", 10, 0)
	for gid: String in ["arma_machado", "perg_fogo", "masc_pintinho"]:
		st.mg_p6(EXP_ID)["gear"][gid] = 5
		eq_e2e(st.mg_gear_equip(EXP_ID, gid), "", "equipou %s" % gid)
	var node: = await _exp_start(g)
	if node == null:
		return
	var run: Dictionary = node.ctx["run"]
	eq_e2e(String(run["hero"]["id"]), "porco_barbaro", "ctx.run.hero")
	eq_e2e(int(run["minutes_target"]), 5, "Pimenta 0 = 5 minutos")
	ok(node.has_power("furia_suina") and node.has_power("rodopio_lama"), "poderes do nível 5 e 10 ligados")
	eq_e2e(int(node.gear_level("arma_machado")), 5, "gear_level do Machado")
	ok(float(node.prev["mods"]["hero_dmg"]) > 0.3, "Machado no próprio herói aumenta o dano (%s)" % node.prev["mods"]["hero_dmg"])
	ok(float(node.prev["mods"]["fire"]) > 0.0 and int(node.prev["mods"]["pintinho"]) > 0, "pergaminho e mascote na partida")
	var b0: = int(st.mg_p6(EXP_ID)["bosses"].get(String(node.prev["final"]), 0))
	var fin: String = node.prev["final"]
	await _exp_play(g, "corrida")
	ok(bool(mg_result.get("win", false)), "venceu o chefe final (%s)" % fin)
	ok(fin in (mg_result.get("bosses", []) as Array), "finish manda o chefe final em bosses")
	ok(int(st.mg_p6(EXP_ID)["bosses"].get(fin, 0)) > b0, "chefe contado no progresso")
	await secs(1.5)
	await shot("exp_corrida_fim")
	g.mg_close()
	await frames(3)


func sc_exp_pimenta() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	_exp_state(st, "galinha_paladina", 1, 5)
	var node: = await _exp_start(g)
	if node == null:
		return
	eq_e2e(int(node.pimenta()), 5, "Pimenta 5")
	eq_e2e(int(node.ctx["run"]["minutes_target"]), 10, "Pimenta 5 = 10 minutos")
	ok(float(node.prev["mods"]["e_hp"]) >= 1.95, "bichos com muito mais vida (%s)" % node.prev["mods"]["e_hp"])
	ok(int(node.prev["steps"]) > 5, "corrida mais longa (%d salas por andar)" % int(node.prev["steps"]))
	await _exp_play(g, "pimenta")
	ok(mg_result.has("win") and mg_result.has("score"), "resultado da Pimenta 5")
	await secs(1.2)
	await shot("exp_pimenta_fim")
	g.mg_close()
	await frames(3)


class ExpGaleria extends Control:
	var t: = 0.0
	var font: Font

	func _process(d: float) -> void:
		t += d
		queue_redraw()

	func _draw() -> void:
		var G: GDScript = load("res://scripts/minigames/expedicao.gd")
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.97, 0.93, 0.82))
		var cw: = size.x / 7.0
		var ch: = (size.y - 40.0) / 3.0
		for i in 7:
			var hid: String = ["galinha_paladina", "vaca_guardia", "porco_barbaro", "ovelha_curandeira", "raposa_ladina", "coruja_maga", "bode_cacador"][i]
			for k in 3:
				var lv: int = [1, 5, 10][k]
				var r: = Rect2(i * cw + 6, 30 + k * ch + 4, cw - 12, ch - 8)
				draw_rect(r, Color(1, 1, 1, 0.6))
				G.draw_hero(self, hid, lv, r.grow(-10), t)
				draw_string(font, r.position + Vector2(8, 22), "nv %d" % lv, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.2, 0.1, 0.05))
			draw_string(font, Vector2(i * cw + 10, 22), hid.replace("_", " "), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.2, 0.1, 0.05))


func sc_exp_herois() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	# galeria: os 7 heróis nos níveis 1, 5 e 10
	var cl: = CanvasLayer.new()
	cl.layer = 100
	add_child(cl)
	var gal: = ExpGaleria.new()
	gal.font = ThemeDB.fallback_font
	gal.size = get_viewport().get_visible_rect().size
	cl.add_child(gal)
	await secs(0.6)
	await shot("exp_galeria_herois")
	cl.queue_free()
	await frames(2)
	# tela de Heróis de verdade
	_exp_state(st, "galinha_paladina", 1, 2)
	for hid: String in EXP_HEROES:
		if st.mg_hero_lv(EXP_ID, hid) < 1:
			st.mg_p6(EXP_ID)["heroes"][hid] = {"lv": 5, "cards": 3}
	ok(g.open_minigame(EXP_ID, true, false, 0, "balcao"), "menu")
	await frames(3)
	await press("btn_balcao_herois")
	for hid: String in EXP_HEROES:
		ok(shown("hero_card_" + hid), "carta %s" % hid)
	await secs(0.6)
	await shot("exp_tela_herois")
	await press("hero_card_coruja_maga")
	await press("hero_look_10")
	await secs(0.5)
	await shot("exp_coruja_visual10")
	await press("hero_card_bode_cacador")
	await secs(0.4)
	await shot("exp_bode_painel")
	await press("btn_heroes_back")
	g.mg_close()
	await frames(3)
	# Coruja trancada num save novo mostra o chefe que falta
	var t2: RefCounted = load("res://scripts/game/state.gd").new()
	t2.new_game(1000000.0)
	t2.mg_heroes_refresh(EXP_ID)
	eq_e2e(t2.mg_hero_lv(EXP_ID, "coruja_maga"), 0, "Coruja começa trancada")
	eq_e2e(t2.mg_hero_lv(EXP_ID, "galinha_paladina"), 1, "Galinha começa liberada")
	t2.mg_p6(EXP_ID)["bosses"]["conde"] = 1
	t2.mg_heroes_refresh(EXP_ID)
	eq_e2e(t2.mg_hero_lv(EXP_ID, "coruja_maga"), 1, "Coruja abre depois do Conde Corvão")


func sc_exp_loja() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	_exp_state(st, "galinha_paladina", 1, 2)
	var shop: = await _loja_open(EXP_ID)
	await press("shop_tab_equip")
	await secs(0.5)
	await shot("exp_loja_equip")
	for it: String in ["arma_espada", "perg_fogo", "masc_vagalume"]:
		await press("shop_item_" + it)
		await secs(0.4)
		await shot("exp_loja_" + it)
	await _loja_close(EXP_ID, shop)


# ---------------------------------------------------------------- Feira do Combo (Fase 6, prefixo cmb)

const CMB_ID: = "combo"
const CMB_HEROES: = ["galinha", "vaca", "porco", "abelha", "coelho", "pato", "imperador"]


func _cmb_state(st: RefCounted, plv_xp: int, pim: int, hero: String, hero_lv: int, gear: Dictionary) -> void:
	var p: Dictionary = st.mg_prog(CMB_ID)
	p["tickets"] = 400
	st.mg_add_xp(CMB_ID, plv_xp)
	p["meta"]["pimenta_max"] = pim
	p["meta"]["pimenta_sel"] = pim
	var hs: Dictionary = st.mg_p6(CMB_ID)["heroes"]
	hs[hero] = {"lv": hero_lv, "cards": 0}
	st.mg_heroes_refresh(CMB_ID)
	st.mg_hero_select(CMB_ID, hero)
	for gid: String in gear:
		st.mg_p6(CMB_ID)["gear"][gid] = int(gear[gid])
		st.mg_gear_equip(CMB_ID, gid)


func _cmb_open_play(g: Node) -> Control:
	ok(g.open_minigame(CMB_ID, true, false, 0, "balcao"), "combo: menu")
	await frames(3)
	await secs(0.4)
	await press("btn_balcao_play")
	ok(await wait_until(func() -> bool: return g.mg_node != null, 5.0), "combo: partida começou")
	return g.mg_node


# Joga a partida inteira no robô tirando fotos do tabuleiro, da escolha de bênção e dos chefes.
func _cmb_play(g: Node, node: Control, tag: String, timeout: float) -> bool:
	mg_got_result = false
	mg_result = {}
	node.finished.connect(_on_mg_finished)
	node.autoplay()
	var shots: = {}
	var left0: = {}
	var t0: = Time.get_ticks_msec()
	while not mg_got_result and (Time.get_ticks_msec() - t0) / 1000.0 < timeout:
		await frames(1)
		if not is_instance_valid(node):
			break
		var ph: String = node.phase
		var key: = ""
		# conta os quadros jogando em cada etapa; a foto sai uns quadros depois de começar
		if ph == "play" and node.bd != null:
			left0[node.si] = int(left0.get(node.si, 0)) + 1
		if ph == "play" and node.bd != null and int(left0[node.si]) >= 20:
			if node.is_boss():
				key = "chefe_final" if bool(node.cur_stage().get("final", false)) else "chefe_meio"
			elif node.si == 0:
				key = "tabuleiro"
		elif ph == "pick":
			key = "bencao"
		if key != "" and not shots.has(key):
			shots[key] = true
			await shot("cmb_%s_%s" % [tag, key])
	ok(mg_got_result, "%s: partida terminou (%.0fs)" % [tag, (Time.get_ticks_msec() - t0) / 1000.0])
	for k: String in ["tabuleiro", "bencao", "chefe_meio"]:
		ok(shots.has(k), "%s: passou por %s" % [tag, k])
	return mg_got_result


func sc_cmb_partida() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	_cmb_state(st, 900, 2, "galinha", 9, {"gear_chapeu": 3, "gear_regador": 3})
	var node: = await _cmb_open_play(g)
	if node == null:
		return
	ok(bool(node.RUN_MODE), "combo: modo partida")
	eq_e2e(String(node.hero["id"]), "galinha", "herói escolhido na partida")
	eq_e2e(int(node.run["pimenta"]), 2, "Pimenta 2")
	ok(node.stages.size() >= 6 and String(node.stages[-1]["kind"]) == "boss", "partida com tabuleiros e chefe final")
	ok(node.left >= int(node.stages[0]["moves"]), "Chapéu de Palha: jogadas extras")
	var done: = await _cmb_play(g, node, "partida", 200.0)
	if not done:
		return
	var r: = mg_result
	ok(bool(r.get("win", false)), "venceu o chefe final")
	var bosses: Array = r.get("bosses", [])
	eq_e2e(bosses.size(), 2, "2 chefes vencidos")
	ok(int(r.get("stars", 0)) >= 1, "estrelas")
	print("    combo: win=%s score=%s estrelas=%s chefes=%s" % [r.get("win"), r.get("score"), r.get("stars"), bosses])
	for b: Variant in bosses:
		ok(st.mg_p6(CMB_ID)["bosses"].has(String(b)), "chefe %s registrado" % b)
	ok(await wait_until(func() -> bool: return shown("end_card"), 5.0), "cartão de fim")
	await secs(2.0)
	await shot("cmb_partida_fim")
	await press("btn_end_balcao")
	await press("btn_balcao_exit")
	ok(await wait_until(func() -> bool: return g.mg_shell == null, 5.0), "saiu")


func sc_cmb_pimenta() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	_cmb_state(st, 5000, 5, "imperador", 10, {"gear_chapeu": 5, "gear_melancia": 4, "gear_hex": 2})
	var node: = await _cmb_open_play(g)
	if node == null:
		return
	eq_e2e(int(node.run["pimenta"]), 5, "Pimenta 5")
	eq_e2e(node.stages.size(), 8, "10 minutos: 6 tabuleiros + 2 chefes")
	eq_e2e(int(node.hearts0), 2 + 1, "Pimenta 5: 2 corações (+1 do Chapéu 5)")
	ok(bool(node.bd.hex), "Tabuleiro Colmeia na partida")
	ok(node.bd.crown, "Imperador: coroa ligada")
	ok(int(node.stages[-1]["meta"]["chefe"]) >= 780, "chefe final forte (%d)" % int(node.stages[-1]["meta"]["chefe"]))
	var done: = await _cmb_play(g, node, "pimenta5", 300.0)
	if done:
		print("    combo P5: win=%s score=%s chefes=%s" % [mg_result.get("win"), mg_result.get("score"), mg_result.get("bosses")])
		ok(await wait_until(func() -> bool: return shown("end_card"), 5.0), "cartão de fim")
		await secs(2.0)
		await shot("cmb_pimenta5_fim")
		await press("btn_end_balcao")
	await press("btn_balcao_exit")
	ok(await wait_until(func() -> bool: return g.mg_shell == null, 5.0), "saiu")


func sc_cmb_tabuleiros() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	for cfg: Array in [["esburacado", "pato", {"gear_buracos": 3}], ["colmeia", "abelha", {"gear_hex": 5, "gear_girassol": 5}]]:
		_cmb_state(st, 5000, 3, String(cfg[1]), 7, {})
		for gid: String in st.mg_gear_eq(CMB_ID).duplicate():
			st.mg_gear_equip(CMB_ID, gid, false)
		for gid: String in cfg[2]:
			st.mg_p6(CMB_ID)["gear"][gid] = int(cfg[2][gid])
			ok(st.mg_gear_equip(CMB_ID, gid) == "", "equipou %s" % gid)
		var node: = await _cmb_open_play(g)
		if node == null:
			return
		ok(bool(node.bd.hex) == (cfg[0] == "colmeia"), "%s: forma certa" % cfg[0])
		await secs(0.6)
		await shot("cmb_%s_inicio" % cfg[0])
		await press("btn_combo_play")
		eq_e2e(String(node.phase), "play", "%s: Jogar começa o tabuleiro" % cfg[0])
		await secs(1.2)
		await shot("cmb_%s_tabuleiro" % cfg[0])
		node.autoplay()
		await secs(5.0)
		await shot("cmb_%s_jogando" % cfg[0])
		node.quit()
		await wait_until(func() -> bool: return shown("mg_balcao"), 5.0)
		await press("btn_balcao_exit")
		await wait_until(func() -> bool: return g.mg_shell == null, 5.0)


func sc_cmb_herois() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	_cmb_state(st, 2000, 1, "galinha", 1, {})
	var hs: Dictionary = st.mg_p6(CMB_ID)["heroes"]
	for lv: int in [1, 5, 10]:
		for h: String in CMB_HEROES:
			hs[h] = {"lv": lv, "cards": 0}
		ok(g.open_minigame(CMB_ID, true, false, 0, "balcao"), "menu")
		await frames(3)
		await press("btn_balcao_herois")
		ok(shown("mg_herois"), "tela de Heróis")
		for h: String in CMB_HEROES:
			ok(shown("hero_card_" + h), "carta %s" % h)
		await secs(0.8)
		await shot("cmb_herois_nv%d" % lv)
		if lv == 10:
			for h: String in CMB_HEROES:
				await press("hero_card_" + h)
				await secs(0.5)
				await shot("cmb_heroi_%s_nv10" % h)
		await press("btn_heroes_back")
		await press("btn_balcao_exit")
		await wait_until(func() -> bool: return g.mg_shell == null, 5.0)
	# trancado: Imperador pede o Corvo-Rei na Pimenta 2
	hs["imperador"] = {"lv": 0, "cards": 0}
	ok(g.open_minigame(CMB_ID, true, false, 0, "balcao"), "menu")
	await frames(3)
	await press("btn_balcao_herois")
	await press("hero_card_imperador")
	ok(shown("hero_falta"), "Imperador trancado mostra o que falta")
	await secs(0.5)
	await shot("cmb_heroi_imperador_trancado")
	await press("btn_heroes_back")
	await press("btn_balcao_exit")
	await wait_until(func() -> bool: return g.mg_shell == null, 5.0)


func sc_cmb_loja() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	_cmb_state(st, 1500, 1, "galinha", 3, {"gear_regador": 2})
	var shop: = await _loja_open(CMB_ID)
	await _loja_tabs(CMB_ID, shop, "cmb")
	for it: String in ["gear_girassol", "gear_melancia", "gear_buracos", "gear_hex", "visual_chapeu"]:
		await _loja_pick(CMB_ID, it)
		await secs(0.3)
		await shot("cmb_loja_" + it)
	await _loja_close(CMB_ID, shop)



# ---------------------------------------------------------------- Espantalho Sobrevivente (Fase 6)

func _esp_state(st: RefCounted, hid: String, hlv: int, pim: int, gear: Dictionary) -> void:
	var id: = "sobrevivente"
	st.mg_prog(id)["tickets"] = 200
	st.mg_add_xp(id, 6000)
	st.mg_prog(id)["meta"]["pimenta_max"] = maxi(pim, 1)
	st.mg_prog(id)["meta"]["pimenta_sel"] = pim
	st.mg_heroes_refresh(id)
	var hs: Dictionary = st.mg_p6(id)["heroes"]
	if not hs.has(hid):
		hs[hid] = {"lv": 0, "cards": 0}
	hs[hid]["lv"] = hlv
	st.mg_hero_select(id, hid)
	for gid: String in gear:
		st.mg_p6(id)["gear"][gid] = int(gear[gid])
		st.mg_gear_equip(id, gid)


# espera algo da partida acontecer (sem passar do fim)
func _esp_wait(g: Node, cond: Callable, timeout: float) -> bool:
	return await wait_until(func() -> bool: return g.mg_node == null or mg_got_result or bool(cond.call(g.mg_node)), timeout)


func _esp_boss_on(n: Node) -> bool:
	var s: RefCounted = n.sim
	for i in s.e_kind.size():
		if s.alive(i) and s.is_boss(int(s.e_kind[i])):
			return true
	return false


# partida inteira até vencer o chefe final, com fotos
func sc_esp_partida() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	_esp_state(st, "espantalho", 10, 0, {"arma_garfo": 5, "gear_chapeu": 5, "arma_pimenta": 3})
	ok(g.open_minigame("sobrevivente", true, false, 0, "balcao"), "menu")
	await frames(3)
	await secs(0.8)
	await press("btn_balcao_play")
	var n: Node = g.mg_node
	if not ok(n != null, "partida começou"):
		return
	var run: Dictionary = n.ctx["run"]
	eq_e2e(int(run["hero"]["level"]), 10, "Espantalho nível 10")
	ok(n.sim.has_power("rei_da_horta") and n.sim.has_power("palha_dupla"), "poderes 5 e 10 ligados")
	ok(n.sim.lv.has("pimenta") and n.sim.lv.has("forcado"), "armas da loja na partida")
	ok(n.plan["nights"].size() >= 4, "plano com noites e 2 chefes")
	await secs(0.5)
	await shot("esp_intro")
	mg_got_result = false
	n.finished.connect(_on_mg_finished)
	n.autoplay()
	await _esp_wait(g, func(m: Node) -> bool: return m.phase == "play" and m.sim.clock > 25.0, 40.0)
	await shot("esp_noite")
	ok(await _esp_wait(g, func(m: Node) -> bool: return _esp_boss_on(m), 60.0), "chegou num chefe")
	await secs(0.5)
	await shot("esp_chefe_meio")
	await _esp_wait(g, func(m: Node) -> bool: return m.night_i == m.plan["nights"].size() - 1 and _esp_boss_on(m), 90.0)
	await secs(0.6)
	await shot("esp_chefe_final")
	var done: = await wait_until(func() -> bool: return mg_got_result, MG_TIMEOUT)
	ok(done, "partida terminou")
	ok(bool(mg_result.get("win", false)), "venceu o chefe final")
	eq_e2e((mg_result.get("bosses", []) as Array).size(), 2, "2 chefes vencidos (%s)" % str(mg_result.get("bosses", [])))
	ok(await wait_until(func() -> bool: return shown("end_card"), 6.0), "cartão de fim")
	await secs(1.5)
	await shot("esp_fim")
	await press("btn_end_balcao")
	await press("btn_balcao_exit")
	await wait_until(func() -> bool: return g.mg_shell == null, 5.0)


# Pimenta 5: mais difícil, partida mais longa, termina
func sc_esp_pimenta() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	_esp_state(st, "heroi_vaca", 10, 5, {"arma_foice": 5, "gear_chapeu": 5, "arma_sino": 4})
	ok(g.open_minigame("sobrevivente", true, false, 0, "balcao"), "menu")
	await frames(3)
	await secs(0.8)
	await press("btn_balcao_play")
	var n: Node = g.mg_node
	if not ok(n != null, "partida começou"):
		return
	eq_e2e(int(n.ctx["run"]["pimenta"]), 5, "Pimenta 5 na partida")
	ok(n.sim.pim_hp > 1.5, "pragas mais fortes")
	ok(n.plan["nights"].size() >= 6, "Pimenta 5 = partida mais longa (%d noites)" % n.plan["nights"].size())
	mg_got_result = false
	n.finished.connect(_on_mg_finished)
	n.autoplay()
	await _esp_wait(g, func(m: Node) -> bool: return m.night_i >= 2 and m.sim.clock > 20.0, 60.0)
	await shot("esp_pimenta5")
	ok(await wait_until(func() -> bool: return mg_got_result, MG_TIMEOUT), "partida terminou")
	print("  pimenta 5: venceu=%s chefes=%s" % [mg_result.get("win", false), mg_result.get("bosses", [])])
	await wait_until(func() -> bool: return shown("end_card"), 6.0)
	await press("btn_end_balcao")
	await press("btn_balcao_exit")
	await wait_until(func() -> bool: return g.mg_shell == null, 5.0)


# tela de Heróis com os 7 em níveis 1/5/10, visuais e a loja de armas
func sc_esp_herois() -> void:
	var g: = game()
	var st: RefCounted = g.st
	await secs(0.5)
	_esp_state(st, "espantalho", 10, 3, {})
	var lvs: = {"espantalho": 10, "heroi_vaca": 5, "heroi_pato": 1, "galinha": 10, "porco": 5, "bode": 1, "coruja": 10}
	for hid: String in lvs:
		st.mg_p6("sobrevivente")["heroes"][hid] = {"lv": lvs[hid], "cards": 3}
	ok(g.open_minigame("sobrevivente", true, false, 0, "balcao"), "menu")
	await frames(3)
	await secs(1.0)
	await shot("esp_menu")
	await press("btn_balcao_herois")
	for hid: String in lvs:
		ok(shown("hero_card_" + hid), "carta %s" % hid)
	await secs(0.6)
	await shot("esp_herois")
	for hid: String in ["espantalho", "heroi_vaca", "heroi_pato", "galinha", "porco", "bode", "coruja"]:
		await press("hero_card_" + hid)
		for at: int in [1, 5, 10]:
			await press("hero_look_%d" % at)
			await secs(0.3)
			await shot("esp_heroi_%s_%d" % [hid, at])
			await press("hero_look_%d" % at)
	await press("btn_heroes_back")
	await press("btn_balcao_shop")
	ok(await wait_until(func() -> bool: return shown("shop_grid"), 3.0), "loja abriu")
	await press("shop_tab_equip")
	await secs(0.4)
	await shot("esp_loja")
	for it: String in ["arma_foice", "arma_pimenta", "arma_sino"]:
		await press("shop_item_" + it)
		await secs(0.4)
		await shot("esp_loja_" + it)
	await press("shop_back")
	await frames(3)
	await press("btn_balcao_exit")
	await wait_until(func() -> bool: return g.mg_shell == null, 5.0)


# ---------------------------------------------------------------- perf2d (Fase 7): medição dos minigames 2D
# Mede menu (balcão), tela de Heróis, loja e a partida (robô) de cada minigame.
# Por trecho: CPU por quadro (TIME_PROCESS = scripts + _process + _draw adiados),
# p95/máximo (picos), quantos CanvasItems redesenharam por quadro (sinal draw),
# draw calls, primitivas, objetos de render, nós e quem mais redesenha/gasta.
#   FARM_PERF_GAMES=id1,id2   só esses jogos (padrão: os 11)
#   FARM_PERF_SECS=12         segundos de partida medidos (padrão 12)
#   FARM_PERF_MENUS=0         pula menu/heróis/loja (só a partida)
#   FARM_PERF_OUT=<arquivo>   também grava a tabela nesse arquivo
# Rodar: FARM_PERF_OUT=/tmp/x.txt tools/t.sh e2e perf2d
# Mesma semente fixa (PERF2D_SEED) em todas as rodadas, para comparar antes/depois.

const PERF2D_SEED: = 424242
var _p2_draws: = 0
var _p2_by: = {}
var _p2_cost: = {}
var _p2_last_us: = 0
var _p2_frame: = 0
var _p2_last_frame: = -1
var _p2_rows: = []
var _p2_t_begin: = 0
var _p2_cpu: = -1.0


# início do quadro: o 1º physics_frame/process_frame depois do último pre_draw
func _p2_begin() -> void:
	if _p2_t_begin == 0:
		_p2_t_begin = Time.get_ticks_usec()


# marcador que roda por último no _process: separa lógica (_process) de _draw
class P2Mark extends Node:
	var on_mark: Callable
	func _init(cb: Callable) -> void:
		on_mark = cb
		process_priority = 1 << 30
		process_mode = Node.PROCESS_MODE_ALWAYS
	func _process(_d: float) -> void:
		on_mark.call()


var _p2_proc: = 0.0


func _p2_mark() -> void:
	var now: = Time.get_ticks_usec()
	if _p2_t_begin != 0:
		_p2_proc = (now - _p2_t_begin) / 1000.0
	_p2_last_us = now
	_p2_last_frame = _p2_frame


# frame_pre_draw vem depois de _process, física e da fila de _draw adiados:
# o intervalo é o tempo de CPU da lógica (sem a renderização)
func _p2_end() -> void:
	if _p2_t_begin != 0:
		_p2_cpu = (Time.get_ticks_usec() - _p2_t_begin) / 1000.0
	_p2_t_begin = 0


func _p2_hook(n: Node) -> void:
	if n is CanvasItem and not n.is_connected("draw", _p2_on_draw):
		n.connect("draw", _p2_on_draw.bind(n))


func _p2_on_draw(n: Node) -> void:
	_p2_draws += 1
	var now: = Time.get_ticks_usec()
	var key: = _p2_key(n)
	_p2_by[key] = int(_p2_by.get(key, 0)) + 1
	# custo aproximado: tempo desde o desenho anterior no mesmo quadro (os
	# _draw adiados rodam em sequência na fila de mensagens)
	if _p2_last_frame == _p2_frame and _p2_last_us > 0:
		_p2_cost[key] = int(_p2_cost.get(key, 0)) + (now - _p2_last_us)
	_p2_last_us = now
	_p2_last_frame = _p2_frame


func _p2_key(n: Node) -> String:
	var s: Script = n.get_script()
	var sp: = s.resource_path.get_file() if s != null and s.resource_path != "" else n.get_class()
	return "%s:%s" % [sp, String(n.name).left(18)]


# mede n quadros (ou até cond() ser falsa) e guarda uma linha da tabela
func _p2_measure(label: String, nframes: int, cond: Callable = Callable()) -> void:
	_p2_by.clear()
	_p2_cost.clear()
	var pt: = []
	var wall: = []
	var dr: = []
	var dc: = 0.0
	var prim: = 0.0
	var objs: = 0.0
	var rc: = 0.0
	var ps: = 0.0
	var vp: = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var nodes0: = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	await get_tree().process_frame
	var t_prev: = Time.get_ticks_usec()
	var i: = 0
	while i < nframes:
		if cond.is_valid() and not cond.call():
			break
		_p2_draws = 0
		_p2_frame += 1
		_p2_cpu = -1.0
		await RenderingServer.frame_post_draw
		var tn: = Time.get_ticks_usec()
		wall.append((tn - t_prev) / 1000.0)
		t_prev = tn
		pt.append(maxf(_p2_cpu, 0.0))
		ps += _p2_proc
		rc += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
		dr.append(_p2_draws)
		dc += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		prim += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		objs += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		i += 1
	if i == 0:
		return
	var nodes1: = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	pt.sort()
	var avg: = 0.0
	for v: float in pt:
		avg += v
	avg /= pt.size()
	var dsum: = 0
	for v: int in dr:
		dsum += v
	var top: = _p2_by.keys()
	top.sort_custom(func(a: String, b: String) -> bool: return int(_p2_cost.get(a, 0)) > int(_p2_cost.get(b, 0)))
	var tops: = []
	for k: String in top.slice(0, 3):
		tops.append("%s x%d %.2fms/q" % [k, int(_p2_by[k]), int(_p2_cost.get(k, 0)) / 1000.0 / i])
	var row: = "%-26s %5d %7.2f %6.2f %7.2f %7.2f %6.2f %6.1f %7.0f %8.0f %6.0f %6d %+5d  %s" % [label, i, avg, ps / i,
		pt[int(pt.size() * 0.95)], pt[pt.size() - 1], rc / i, float(dsum) / i, dc / i, prim / i, objs / i,
		nodes1, nodes1 - nodes0, " | ".join(tops)]
	_p2_rows.append(row)
	print("PERF2D " + row)


func _p2_state(st: RefCounted, id: String) -> void:
	var p: Dictionary = st.mg_prog(id)
	p["tickets"] = 300
	var guard: = 0
	while st.mg_plv(id) < 12 and guard < 300:
		st.mg_add_xp(id, 50)
		guard += 1
	p["meta"]["pimenta_max"] = 2
	p["meta"]["pimenta_sel"] = 1
	st.mg_heroes_refresh(id)
	st.mg_energy = 20


func sc_perf2d() -> void:
	var g: = game()
	var st: RefCounted = g.st
	get_tree().node_added.connect(_p2_hook)
	var stack: = [get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		_p2_hook(n)
		stack.append_array(n.get_children())
	var want: = OS.get_environment("FARM_PERF_GAMES")
	var ids: Array = MG.ids() if want == "" else Array(want.split(","))
	var play_s: = float(OS.get_environment("FARM_PERF_SECS")) if OS.get_environment("FARM_PERF_SECS") != "" else 12.0
	await secs(0.5)
	get_tree().physics_frame.connect(_p2_begin)
	get_tree().process_frame.connect(_p2_begin)
	RenderingServer.frame_pre_draw.connect(_p2_end)
	add_child(P2Mark.new(_p2_mark))
	_p2_rows.append("%-26s %5s %7s %6s %7s %7s %6s %6s %7s %8s %6s %6s %5s  %s" % ["trecho", "quad", "cpu_ms", "proc", "p95", "max",
		"rcpu", "redes", "drawc", "prims", "objs", "nós", "Δnós", "quem mais desenha (nó x redesenhos, ms/quadro aprox.)"])
	await _p2_measure("parque (referência)", 30)
	for id: String in ids:
		_p2_state(st, id)
		ok(g.open_minigame(id, true, false, 0, "balcao"), "%s: menu" % id)
		await frames(3)
		await secs(0.8)
		var menus: = OS.get_environment("FARM_PERF_MENUS") != "0"
		if menus:
			await _p2_measure(id + " menu", 60)
			await shot("p2_%s_menu" % id)
		if menus and find("btn_balcao_herois") != null:
			await press("btn_balcao_herois")
			await secs(0.4)
			await _p2_measure(id + " heróis", 40)
			await shot("p2_%s_herois" % id)
			await press("btn_heroes_back")
			await secs(0.3)
		if menus and find("btn_balcao_shop") != null:
			await press("btn_balcao_shop")
			await secs(0.5)
			await _p2_measure(id + " loja", 40)
			await shot("p2_%s_loja" % id)
			if find("shop_back") != null:
				await press("shop_back")
			await secs(0.3)
		# partida com semente fixa (mesma montagem de game.mg_launch)
		var sh: Node = g.mg_shell
		var run: Dictionary = sh.new_run({"daily": false, "level": 0})
		run["seed"] = PERF2D_SEED
		run["level"] = 1 if MG.run_mode(id) else MG.pick_level(id, PERF2D_SEED, int(run["pimenta"]))
		var node: Control = MG.script_of(id).new()
		node.name = "minigame"
		node.st = st
		node.ctx = {"palace": st.palace_level(), "island": st.island, "featured": false}
		node.ctx.merge(sh.game_ctx(run), true)
		node.finished.connect(g._mg_done)
		g.mg_node = node
		sh.host_game(node)
		mg_got_result = false
		node.finished.connect(_on_mg_finished)
		await frames(2)
		node.autoplay()
		await secs(1.0)
		var fr: = 0
		var t0: = Time.get_ticks_msec()
		var part: = 0
		while not mg_got_result and (Time.get_ticks_msec() - t0) / 1000.0 < play_s:
			part += 1
			await _p2_measure("%s partida %d" % [id, part], 45, func() -> bool: return not mg_got_result)
			if part == 2 or part == 5:
				await shot("p2_%s_partida%d" % [id, part])
			fr += 1
		var bk: Node = node.get("_bake") if is_instance_valid(node) else null
		if bk != null:
			print("PERF2D %s atlas: %d desenhos em %d páginas (q=%.2f)" % [id, bk.map.size(), bk.pages.size(), bk.q])
		if not mg_got_result and is_instance_valid(node):
			node.quit()
		await wait_until(func() -> bool: return shown("end_card"), 6.0)
		await secs(0.6)
		await _p2_measure(id + " fim", 30)
		if find("btn_end_balcao") != null:
			await press("btn_end_balcao")
		await press("btn_balcao_exit")
		await wait_until(func() -> bool: return g.mg_shell == null, 5.0)
		await secs(0.3)
	var txt: = "\n".join(_p2_rows)
	print("PERF2D tabela:\n" + txt)
	var outp: = OS.get_environment("FARM_PERF_OUT")
	if outp != "":
		var f: = FileAccess.open(outp, FileAccess.WRITE)
		if f != null:
			f.store_string(txt + "\n")
			f.close()


# ---------------------------------------------------------------- perf3d (Fase 7)
# Medição das telas 3D/globais: ilha (parada, perto, longe, câmera andando),
# mapa, loja, ida e volta do parque, vilinha (parada, girando, prévia ao vivo)
# e viagem. Imprime a tabela; com FARM_PERF_BASE=<json> mostra antes → depois.
#   FARM_PERF_OUT=/tmp/x.json tools/t.sh e2e perf3d
# Qualidade: a padrão do celular (FARM_PERF_Q muda: 0 Baixa, 1 Média, 2 Alta).
const PerfProbe = preload("res://tests/perf_probe.gd")


func _perf3d_quality(g: Node) -> void:
	var q: = OS.get_environment("FARM_PERF_Q")
	if q != "":
		g.set_quality(int(q))
	elif g.has_method("mobile_quality"):
		g.set_quality(int(g.mobile_quality()))
	else:
		g.set_quality(1)


func sc_perf3d() -> void:
	var P: = PerfProbe.new(get_tree())
	var g: = game()
	await secs(1.0)
	ok(await wait_until(func() -> bool: return g.world_idle(), 90.0), "mundo ocioso")
	_perf3d_quality(g)
	print("PERF qualidade: %s, escala 3D %.2f, MSAA %d, tela %s" % [g._quality_label(), get_viewport().scaling_3d_scale, get_viewport().msaa_3d, get_viewport().get_visible_rect().size])
	await secs(1.0)
	if OS.get_environment("FARM_PERF_XRAY") != "":
		P.xray(g, 30, g.cam)
	await P.sample("ilha_ociosa", 90)
	g.cam_dist_goal = g.DIST_MIN
	await secs(1.0)
	await P.sample("ilha_perto", 60)
	g.cam_dist_goal = g.dist_max()
	await secs(1.0)
	if OS.get_environment("FARM_PERF_XRAY") != "":
		P.xray(g, 30, g.cam)
	await P.sample("ilha_longe", 60)
	g.cam_dist_goal = 40.0
	await secs(1.0)
	# câmera andando em círculo (arrasto contínuo)
	var c0: Vector3 = g.cam_target
	await P.watch("ilha_andando", func() -> void:
		for i in 90:
			var a: = i / 90.0 * TAU
			g.cam_target = c0 + Vector3(cos(a), 0, sin(a)) * 8.0
			g.cam_yaw = g.YAW + sin(a) * 0.4
			await get_tree().process_frame)
	g.cam_target = c0
	g.cam_yaw = g.YAW
	await secs(0.5)
	await P.watch("abre_mapa", func() -> void:
		await press("btn_map")
		await secs(0.6))
	await P.sample("mapa", 45)
	await press("btn_map_close")
	await P.watch("abre_loja", func() -> void:
		await press("btn_shop")
		await secs(0.6))
	await P.sample("loja", 45)
	await press("btn_shop_close")
	await secs(0.3)
	await P.watch("abre_loja_2", func() -> void:
		await press("btn_shop")
		await secs(0.3))
	await press("btn_shop_close")
	await secs(0.5)
	# minigame aberto em cima da ilha: quanto a ilha (escondida) ainda gasta
	P.track("ilha_ms", func() -> float: return float(g.proc_ms) if is_instance_valid(g) else 0.0)
	if ok(g.open_minigame("dado", true, false, 0, "balcao"), "balcão do dado abriu"):
		await secs(1.0)
		var row: Dictionary = await P.sample("mg_sobre_ilha", 60)
		print("PERF ilha escondida gasta %.3f ms/quadro (_process da ilha)" % float(row.get("ilha_ms", 0.0)))
		g.mg_close()
		await secs(0.5)
	P.tracks.clear()
	# ida para o parque: o pior quadro é o engasgo da troca de cena
	await P.watch("ida_parque", func() -> void:
		await press("btn_hub")
		await wait_until(func() -> bool: return park() != null and bool(park().is_built) and not Flow.busy, 90.0))
	var p: = park()
	if not ok(p != null, "parque carregou"):
		P.report()
		return
	await secs(1.0)
	if OS.get_environment("FARM_PERF_XRAY") != "":
		P.xray(p, 30, p.cam)
	await P.sample("vila_parada", 90)
	await P.watch("vila_girando", func() -> void:
		for i in 3:
			p.step(1)
			await secs(0.6))
	await _v6_settle(p)
	await P.watch("vila_abre_previa", func() -> void:
		p.open_card(p.facing)
		await secs(0.8))
	await P.sample("vila_previa", 90, {"previa": p.facing})
	p.close_card()
	await _v6_settle(p)
	await P.watch("volta_ilha", func() -> void:
		await press("btn_park_back")
		await wait_until(func() -> bool: return game() != null and bool(game().booted) and not Flow.busy, 90.0))
	g = game()
	if g == null:
		P.report()
		return
	await P.watch("ilha_assenta", func() -> void:
		await wait_until(func() -> bool: return g.world_idle(), 90.0))
	await secs(0.5)
	await P.sample("ilha_ociosa_2", 60)
	if OS.get_environment("FARM_PERF_TRAVEL") != "":
		var nb: Array = g.st.neighbors("central")
		if not nb.is_empty():
			await P.watch("viagem_ida", func() -> void:
				await _go(g, nb[0], 120.0))
			await P.sample("ilha_vizinha", 60)
	P.report()



# Fase 7 (arte da pesca): vitrine da pesca com os sprites de IA (abas e itens
# que vinham do shop_art genérico). FARM_E2E=pesca_arte, fotos com FARM_OUT.
func sc_pesca_arte() -> void:
	await secs(0.5)
	var shop: = await _loja_open("pesca")
	await _loja_tabs("pesca", shop, "ia")
	for it: String in ["vara_mestre", "barco_balao", "isca_lula", "boia_patinho", "minhocao"]:
		if not LojaShop.find_item(MG.shop("pesca"), it).is_empty():
			await _loja_pick("pesca", it)
			await secs(0.3)
			await shot("pesca_loja_" + it)
	await _loja_close("pesca", shop)
