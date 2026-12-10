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
	# Parque: o botão Jogar do cartão começa a partida direto
	await press("btn_hub")
	ok(await wait_until(func() -> bool: return park() != null and bool(park().is_built) and not Flow.busy, 90.0), "parque carregou")
	var p: = park()
	if p == null:
		return
	p.open_card("bando")
	await secs(0.4)
	await press("btn_park_play")
	ok(p.mg_shell != null and p.mg_node != null, "Parque: Jogar começou a partida direto")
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
