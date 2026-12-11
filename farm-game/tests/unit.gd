extends Node

# Testes de lógica (headless): economia do estado, saves, registro de minigames.
# Rodar: tools/t.sh unit

const State = preload("res://scripts/game/state.gd")
const D = preload("res://scripts/game/data.gd")
const MG = preload("res://scripts/minigames/registry.gd")
const Shell = preload("res://scripts/minigames/shell.gd")
const Park = preload("res://scripts/park/park.gd")

const T0: = 1000000.0

var passed: = 0
var failed: = 0
var cur: = ""


func _ready() -> void:
	var only: = OS.get_environment("FARM_UNIT")
	var names: Array = []
	for m: Dictionary in get_method_list():
		var n: String = m["name"]
		if n.begins_with("test_") and (only == "" or n.contains(only)):
			names.append(n)
	names.sort()
	for n: String in names:
		cur = n
		var before: = failed
		call(n)
		print(("  ok   " if failed == before else "  FALHOU ") + n)
	print("UNIT: %d passaram, %d falharam" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)


func ok(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		printerr("    [%s] falhou: %s" % [cur, msg])


func eq(a: Variant, b: Variant, msg: String) -> void:
	ok(typeof(a) == typeof(b) and a == b or (a is int or a is float) and (b is int or b is float) and is_equal_approx(float(a), float(b)), "%s (obtido %s, esperado %s)" % [msg, str(a).left(160), str(b).left(160)])


# Igualdade "de save": int == float de mesmo valor (o JSON vira tudo float) e
# chave ausente == contêiner vazio. Devolve o caminho da 1ª diferença ou "".
func diff(a: Variant, b: Variant, path: = "") -> String:
	if (a is int or a is float) and (b is int or b is float):
		return "" if is_equal_approx(float(a), float(b)) else path
	if typeof(a) != typeof(b):
		return path + " (tipos)"
	if a is Dictionary:
		for k: Variant in (a as Dictionary).keys() + (b as Dictionary).keys():
			var va: Variant = a.get(k, {} if b.get(k) is Dictionary else [] if b.get(k) is Array else null)
			var vb: Variant = b.get(k, {} if a.get(k) is Dictionary else [] if a.get(k) is Array else null)
			var r: = diff(va, vb, path + "/" + str(k))
			if r != "":
				return r
		return ""
	if a is Array:
		if a.size() != b.size():
			return path + " (tamanho)"
		for i in a.size():
			var r: = diff(a[i], b[i], path + "/" + str(i))
			if r != "":
				return r
		return ""
	return "" if a == b else path


func fresh() -> RefCounted:
	var s: RefCounted = State.new()
	s.new_game(T0)
	s.tutorial = 99
	return s


func free_spot(s: RefCounted, kind: String) -> Vector2i:
	var cells: Array = s.land.keys()
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return Vector2(a - Vector2i(16, 16)).length() < Vector2(b - Vector2i(16, 16)).length())
	for c: Vector2i in cells:
		if s.can_place(kind, c.x, c.y, 0):
			return c
	return Vector2i(-999, -999)


func rich(s: RefCounted, big: = false) -> void:
	if big:
		s.sandbox = true
		s.tick(s.now)
		return
	for k: String in D.RES:
		s.res[k] = 0
	s.res["moedas"] = 100000
	for k: String in ["madeira", "pedra", "graos", "milho"]:
		s.res[k] = 90


func build(s: RefCounted, kind: String) -> int:
	var c: = free_spot(s, kind)
	var err: String = s.buy(kind, c.x, c.y, 0)
	ok(err == "", "buy(%s) -> '%s'" % [kind, err])
	if err != "":
		return 0
	var id: int = s.next_id - 1
	s.tick(s.now + float(D.ITEMS[kind].get("time", 0)) * 2.0 + 1.0)
	return id


func first_of(s: RefCounted, kind: String) -> int:
	for id: int in s.items:
		if s.items[id]["kind"] == kind:
			return id
	return 0


# ---------------------------------------------------------------- novo jogo

func test_new_game() -> void:
	var s: = fresh()
	for k: String in D.START:
		eq(s.res[k], D.START[k], "recurso inicial " + k)
	ok(not s.palace().is_empty(), "palácio existe")
	eq(s.count("cabana"), 2, "duas cabanas iniciais")
	eq(s.builders_total(), 2, "dois castores")
	eq(s.builders_busy(), 0, "castores livres")
	eq(s.decrees.size(), 3, "três decretos")
	eq(s.mg_energy, D.MG_ENERGY_MAX, "energia cheia")
	eq(s.island, "central", "começa na ilha central")
	eq(s.palace_level(), 1, "palácio nível 1")
	eq(s.era(), 1, "era 1")
	var obs: = 0
	for it: Dictionary in s.items.values():
		if D.ITEMS[it["kind"]]["cat"] == "obs":
			obs += 1
	ok(obs > 0 and obs <= 30, "obstáculos espalhados (%d)" % obs)
	var s2: = fresh()
	eq(JSON.stringify(s2.to_dict()), JSON.stringify(s.to_dict()), "new_game determinístico para a mesma semente")


func test_land_regions() -> void:
	var s: = fresh()
	eq(s.region_count(), 1 + D.RING1 + D.RING2, "contagem de regiões")
	ok(s.land.size() > 0 and s.land.size() < s.all_land.size(), "só a região 0 aberta")
	eq(s.open_region(0), "invalido", "região 0 já aberta")
	eq(s.open_region(99), "invalido", "região inexistente")
	var far: = 1 + D.RING1
	eq(s.open_region(far), "longe", "anel externo não alcançável")
	var c0: Dictionary = s.region_cost()
	eq(c0["moedas"], D.REGION_BASE["moedas"], "custo base da faixa")
	rich(s)
	var before: int = s.land.size()
	var err: String = s.open_region(1)
	eq(err, "", "abrir faixa 1")
	ok(s.land.size() > before, "terreno cresceu")
	var c1: Dictionary = s.region_cost()
	eq(c1["moedas"], D.REGION_BASE["moedas"] + D.REGION_STEP["moedas"], "custo sobe por faixa")
	eq(c1["pedra"], D.REGION_STEP["pedra"], "pedra entra no custo")


# ---------------------------------------------------------------- recursos

func test_resources_and_caps() -> void:
	var s: = fresh()
	eq(s.cap("moedas"), 9999999, "moedas sem teto")
	eq(s.cap("graos"), D.BASE_CAP, "teto sem silo")
	eq(s.add_res("graos", 1000), D.BASE_CAP - D.START["graos"], "add_res respeita teto")
	eq(s.res["graos"], D.BASE_CAP, "grãos no teto")
	eq(s.add_res("graos", -1000), -D.BASE_CAP, "add_res não fica negativo")
	eq(s.res["graos"], 0, "grãos zerados")
	ok(s.can_afford({"moedas": 150}), "pode pagar 150")
	ok(not s.can_afford({"moedas": 151}), "não pode 151")
	eq(s.missing({"madeira": 1, "moedas": 99999}), "moedas", "missing aponta o que falta")
	s.pay({"moedas": 50})
	eq(s.res["moedas"], 100, "pay desconta")
	s.sandbox = true
	eq(s.cap("graos"), 9999, "sandbox: teto 9999")
	s.tick(s.now + 1.0)
	eq(s.res["moedas"], 99999, "sandbox enche moedas")
	eq(s.res["pedra"], 2000, "sandbox enche estoque")


func test_silo_raises_cap() -> void:
	var s: = fresh()
	rich(s)
	build(s, "silo")
	eq(s.cap("graos"), D.BASE_CAP + D.CAP_PER_STORE, "silo aumenta teto de grãos")
	eq(s.cap("madeira"), D.BASE_CAP, "silo não muda celeiro")


func test_prices() -> void:
	var s: = fresh()
	eq(s.price_of("graos"), D.PRICE["graos"], "preço tabelado")
	eq(s.price_of("nada_disso"), 0, "preço desconhecido = 0")
	for rid: String in D.RECIPES:
		ok(s.price_of(rid) > 0, "receita %s tem preço" % rid)
	ok(s.price_of("farinha") > s.price_of("graos"), "farinha vale mais que grãos")
	eq(s.buy_price("madeira"), D.PRICE["madeira"] * D.BUY_MARKUP, "preço de compra com ágio")
	var rf: Dictionary = s.refund_of("galinheiro")
	eq(rf["madeira"], int(D.ITEMS["galinheiro"]["cost"]["madeira"] * D.REFUND), "reembolso é metade")


# ---------------------------------------------------------------- construção

func test_buy_and_build() -> void:
	var s: = fresh()
	eq(s.buy("palacio", 0, 0, 0), "invalido", "palácio não se compra")
	eq(s.buy("obs_pedra", 0, 0, 0), "invalido", "obstáculo não se compra")
	var c: = free_spot(s, "canteiro")
	var mad: int = s.res["madeira"]
	eq(s.buy("canteiro", c.x, c.y, 0), "", "compra canteiro")
	eq(s.buy("canteiro", c.x, c.y, 0), "ocupado", "mesma célula ocupada")
	eq(s.res["madeira"], mad - D.ITEMS["canteiro"]["cost"]["madeira"], "custo pago")
	var id: int = s.next_id - 1
	eq(s.items[id]["job"], "build", "em obra")
	eq(s.builders_busy(), 1, "um castor ocupado")
	eq(s.count_built("canteiro"), 0, "obra não conta como construída")
	s.tick(s.now + 100.0)
	eq(s.items[id]["job"], "", "obra concluída")
	eq(s.counters["built"], 1, "contador built")
	eq(s.builders_busy(), 0, "castor livre")


func test_builders_and_limits() -> void:
	var s: = fresh()
	rich(s, true)
	var a: = free_spot(s, "galinheiro")
	eq(s.buy("galinheiro", a.x, a.y, 0), "", "1ª obra")
	var b: = free_spot(s, "silo")
	eq(s.buy("silo", b.x, b.y, 0), "", "2ª obra")
	var c: = free_spot(s, "banca")
	eq(s.buy("banca", c.x, c.y, 0), "castores", "sem castor livre")
	s.tick(s.now + 1000.0)
	c = free_spot(s, "banca")
	eq(s.buy("banca", c.x, c.y, 0), "", "banca depois das obras")
	s.tick(s.now + 1000.0)
	var d: = free_spot(s, "banca")
	eq(s.buy("banca", d.x, d.y, 0), "limite", "limite de uma banca")
	eq(s.limit("canteiro"), D.ITEMS["canteiro"]["limit"][0], "limite por nível do palácio")


func test_move_demolish_stash() -> void:
	var s: = fresh()
	rich(s)
	var id: = build(s, "galinheiro")
	var it: Dictionary = s.items[id]
	var dest: = free_spot(s, "galinheiro")
	eq(s.move(id, dest.x, dest.y, 1), "", "mover")
	eq(s.item_at(dest), id, "grade atualizada")
	var obs: = 0
	for oid: int in s.items:
		if D.ITEMS[s.items[oid]["kind"]]["cat"] == "obs":
			obs = oid
	eq(s.move(obs, dest.x, dest.y, 0), "invalido", "obstáculo não se move")
	var mad: int = s.res["madeira"]
	eq(s.demolish(id), "", "demolir")
	ok(not s.items.has(id), "item removido")
	eq(s.res["madeira"], mad + int(D.ITEMS["galinheiro"]["cost"]["madeira"] * D.REFUND), "reembolso na demolição")
	eq(s.demolish(first_of(s, "cabana")), "invalido", "cabana não se demole")
	var p: = free_spot(s, "flores")
	eq(s.buy("flores", p.x, p.y, 0), "", "decoração")
	var fid: int = s.next_id - 1
	eq(s.counters["decor"], 1, "contador decor")
	eq(s.stash_item(fid), "", "guardar decoração")
	eq(s.stash.get("flores", 0), 1, "no baú")
	var moedas: int = s.res["moedas"]
	eq(s.buy("flores", p.x, p.y, 0), "", "recolocar do baú")
	eq(s.res["moedas"], moedas, "do baú é grátis")
	eq(s.stash["flores"], 0, "baú esvaziou")


func test_clear_obstacle() -> void:
	var s: = fresh()
	s.res["moedas"] = 1000
	var id: = 0
	for oid: int in s.items:
		if s.items[oid]["kind"] == "obs_tronco":
			id = oid
	if id == 0:
		var c: = free_spot(s, "obs_tronco")
		id = s._add("obs_tronco", c.x, c.y, 0)["id"]
	var mad: int = s.res["madeira"]
	eq(s.clear(id), "", "limpar tronco")
	eq(s.clear(id), "invalido", "já em limpeza")
	s.tick(s.now + 60.0)
	ok(not s.items.has(id), "tronco removido")
	eq(s.res["madeira"], mad + D.ITEMS["obs_tronco"]["yield"]["madeira"], "rendeu madeira")
	eq(s.counters["clear"], 1, "contador clear")


func test_palace_upgrade() -> void:
	var s: = fresh()
	eq(s.upgrade_palace(), "falta_madeira", "sem recursos")
	# o custo (120 de madeira) passa do teto sem celeiro (100): usa o modo sandbox
	s.sandbox = true
	s.tick(s.now)
	eq(s.upgrade_palace(), "", "evoluir palácio")
	eq(s.palace()["job"], "upgrade", "palácio em obra")
	s.tick(s.now + float(D.PALACE[1]["time"]) + 1.0)
	eq(s.palace_level(), 2, "palácio nível 2")
	s.palace()["level"] = D.PALACE.size()
	eq(s.upgrade_palace(), "maximo", "nível máximo")
	eq(s.era(), D.ERAS.size(), "última era")


# ---------------------------------------------------------------- produção

func test_crops() -> void:
	var s: = fresh()
	var id: = build(s, "canteiro")
	eq(s.plant(id, "abacaxi_inexistente"), "invalido", "cultura inválida")
	eq(s.plant(id, "repolho"), "bloqueado", "repolho exige nível 2")
	var m: int = s.res["moedas"]
	eq(s.plant(id, "cenoura"), "", "plantar cenoura")
	eq(s.res["moedas"], m - D.CROPS["cenoura"]["seed"], "semente paga")
	eq(s.plant(id, "trigo"), "invalido", "canteiro ocupado")
	eq(s.crop_stage(s.items[id]), 0, "broto")
	eq(s.harvest(id), "verde", "ainda verde")
	s.tick(s.now + D.CROPS["cenoura"]["t"] * 0.5)
	eq(s.crop_stage(s.items[id]), 1, "crescendo")
	s.tick(s.now + D.CROPS["cenoura"]["t"])
	eq(s.crop_stage(s.items[id]), 2, "maduro")
	var g: int = s.res["graos"]
	eq(s.harvest(id), "", "colher")
	eq(s.res["graos"], g + D.CROPS["cenoura"]["out"]["graos"], "grãos colhidos")
	eq(s.items[id]["crop"], "", "canteiro livre")
	eq(s.counters["harvest"], 1, "contador harvest")
	eq(s.plant(id, "trigo"), "", "replantar")
	eq(s.uproot(id), "", "arrancar")
	eq(s.items[id]["crop"], "", "arrancado")


func test_animals() -> void:
	var s: = fresh()
	eq(s.buy_animal("galinha"), "sem_casa", "sem galinheiro")
	rich(s)
	var home: = build(s, "galinheiro")
	eq(s.buy_animal("galinha"), "", "comprar galinha")
	eq(s.animals_in(home).size(), 1, "galinha em casa")
	var a: Dictionary = s.animals[0]
	eq(s.animal_state(a), "fome", "com fome")
	eq(s.collect(home), "nada", "nada para coletar")
	var milho: int = s.res["milho"]
	eq(s.feed(home), "", "alimentar")
	eq(s.res["milho"], milho - 1, "milho gasto")
	eq(s.animal_state(a), "produzindo", "produzindo")
	s.tick(s.now + D.ANIMALS["galinha"]["t"] + 1.0)
	eq(s.animal_state(a), "pronto", "pronto")
	eq(s.collect(home), "", "coletar")
	eq(s.res["ovos"], 1, "um ovo")
	s.res["graos"] = 100
	for i in 2:
		eq(s.buy_animal("galinha"), "", "mais galinhas")
	eq(s.buy_animal("galinha"), "sem_casa", "galinheiro lotado (cap 3)")


func test_market() -> void:
	var s: = fresh()
	eq(s.sell("graos", 10), "sem_banca", "sem banca")
	build(s, "banca")
	var m: int = s.res["moedas"]
	eq(s.sell("graos", 10), "", "vender grãos")
	eq(s.res["moedas"], m + 10 * s.price_of("graos"), "moedas recebidas")
	eq(s.sell("graos", 100000), "falta_graos", "sem grãos suficientes")
	eq(s.sell("graos", 0), "invalido", "quantidade zero")
	eq(s.buy_res("graos", 1), "invalido", "grãos não se compram")
	s.res["moedas"] = 10000
	s.res["madeira"] = 0
	eq(s.buy_res("madeira", 5), "", "comprar madeira")
	eq(s.res["madeira"], 5, "madeira comprada")
	eq(s.res["moedas"], 10000 - 5 * s.buy_price("madeira"), "moedas pagas")
	eq(s.buy_res("madeira", 500), "cheio", "sem espaço")


func test_workshop_craft() -> void:
	var s: = fresh()
	rich(s)
	var id: = build(s, "moinho")
	var rid: String = s.recipes_of("moinho")[0]
	ok(s.is_workshop("moinho"), "moinho é oficina")
	ok(not s.is_workshop("silo"), "silo não é oficina")
	for k: String in D.RECIPES[rid]["in"]:
		s.res[k] = 90
	eq(s.craft(id, rid), "", "produzir " + rid)
	eq(s.take(id), "nada", "nada pronto")
	s.tick(s.now + s.craft_time(s.items[id], rid) + 1.0)
	eq(s.items[id]["shelf"].size(), 1, "na prateleira")
	eq(s.take(id), "", "retirar")
	eq(s.res[rid], D.RECIPES[rid]["out"], "produto no estoque")
	var full: = 0
	while s.craft(id, rid) == "":
		full += 1
	eq(full, s.slots_of(s.items[id]), "fila enche nos slots")


func test_decrees() -> void:
	var s: = fresh()
	var d: Dictionary = s.decrees[0]
	ok(not s.decree_text(d).is_empty(), "texto do decreto")
	eq(s.claim(7), "invalido", "índice inválido")
	var tpl: Dictionary = D.DECREES[d["tpl"]]
	if tpl["type"] == "deliver":
		s.res[tpl["item"]] = 0
	else:
		s.counters[tpl["key"]] = d["base"]
	eq(s.claim(0), "incompleto", "decreto incompleto")
	if tpl["type"] == "deliver":
		s.res[tpl["item"]] = d["need"]
	else:
		s.counters[tpl["key"]] = d["base"] + d["need"]
	ok(s.decree_done(d), "decreto cumprido")
	s.res["moedas"] = 0
	eq(s.claim(0), "", "resgatar")
	eq(s.res["moedas"], int(d["reward"].get("moedas", 0)), "recompensa paga")
	eq(s.counters["decrees"], 1, "contador decrees")
	eq(s.decrees.size(), 3, "novo decreto gerado")


func test_helpers() -> void:
	var s: = fresh()
	eq(s.buy_helper("xyz"), "invalido", "ajudante inválido")
	eq(s.buy_helper("cachorro"), "bloqueado", "exige palácio 2")
	s.palace()["level"] = 2
	s.res["moedas"] = 1000
	s.res["ovos"] = 10
	eq(s.buy_helper("cachorro"), "", "comprar cachorro")
	eq(s.buy_helper("cachorro"), "limite", "só um")
	ok(is_equal_approx(s.bonus_mul("animal_speed"), 0.8), "bônus multiplicativo")


# ---------------------------------------------------------------- tempo / offline

func test_tick_spawn_and_offline() -> void:
	var s: = fresh()
	var n0: int = s.items.size()
	s.tick(s.now + D.SPAWN_EVERY * 3.0 + 1.0)
	ok(s.items.size() >= n0, "obstáculos podem surgir")
	var c: = free_spot(s, "canteiro")
	s.buy("canteiro", c.x, c.y, 0)
	var r: Dictionary = s.offline_report(s.now + 3600.0)
	eq(r["away"], 3600.0, "tempo fora")
	eq(r["obras"], 1, "uma obra terminou fora")


# ---------------------------------------------------------------- energia do festival

func test_energy_max() -> void:
	var s: = fresh()
	eq(s.mg_energy_max(), 5, "energia máx = 5 sem barraca")
	var c: = free_spot(s, "festival")
	eq(s.buy("festival", c.x, c.y, 0), "", "comprar barraca")
	eq(s.mg_energy_max(), 5, "barraca em obra não conta")
	s.tick(s.now + 100.0)
	eq(s.festivals_built(), 1, "uma barraca")
	eq(s.mg_energy_max(), 5 + 1, "energia máx = 5 + 1")
	s.islands["pantano"] = {"items": [{"kind": "festival", "job": ""}, {"kind": "festival", "job": "build"}]}
	s._fest_other = -1
	eq(s.mg_energy_max(), 5 + 2, "barraca de outra ilha conta, em obra não")
	eq(D.MG_ENERGY_MAX, 5, "constante base")
	eq(D.MG_FESTIVAL_BONUS, 1, "bônus por barraca")


func test_energy_regen_and_start() -> void:
	var s: = fresh()
	var info: = {"cost": {"energia": 1}}
	eq(s.mg_can(info), "sem_festival", "sem barraca na central")
	eq(s.mg_can(info, true), "", "open_all ignora barraca")
	eq(s.mg_can({"level": 3}, false), "sem_festival", "barraca vem antes do nível")
	build(s, "festival")
	eq(s.mg_can({"level": 3}), "bloqueado", "nível do palácio")
	eq(s.mg_can({"island": "pantano"}), "outra_ilha", "outra ilha")
	eq(s.mg_start("dado", info), "", "iniciar")
	eq(s.mg_energy, 4, "energia 5 - 1 (máx 6, começa em 5)")
	eq(s.mg_stats["dado"]["plays"], 1, "plays")
	s.mg_energy = 0
	eq(s.mg_can(info), "sem_energia", "sem energia")
	eq(s.mg_can({"cost": {"moedas": 999999}}), "falta_moedas", "custo em moedas")
	s.mg_energy_at = s.now
	s.tick(s.now + D.MG_ENERGY_EVERY * 2.0 + 5.0)
	eq(s.mg_energy, 2, "regenera 1 a cada 15 min")
	ok(s.mg_energy_left() > 0.0 and s.mg_energy_left() <= D.MG_ENERGY_EVERY, "tempo até a próxima")
	s.tick(s.now + D.MG_ENERGY_EVERY * 100.0)
	eq(s.mg_energy, s.mg_energy_max(), "não passa do máximo")
	eq(s.mg_energy_left(), 0.0, "cheia: nada a esperar")


# ---------------------------------------------------------------- progresso de minigame

func test_mg_finish_rewards() -> void:
	var s: = fresh()
	s.res["moedas"] = 0
	var got: Dictionary = s.mg_finish("dado", {"win": true, "score": 50, "rewards": {"moedas": 30, "inexistente": 5}})
	eq(got, {"moedas": 30}, "só recursos válidos")
	eq(s.res["moedas"], 30, "moedas somadas")
	eq(s.mg_stats["dado"]["wins"], 1, "vitória contada")
	eq(s.mg_stats["dado"]["best"], 50, "recorde")
	var got2: Dictionary = s.mg_finish("dado", {"win": false, "score": 10, "rewards": {"moedas": 30}}, true)
	eq(got2["moedas"], 60, "evento da semana dobra")
	eq(s.mg_stats["dado"]["best"], 50, "recorde mantido")
	eq(s.mg_stats["dado"]["wins"], 1, "derrota não conta")


func test_mg_progress_tickets() -> void:
	var s: = fresh()
	s.mg_finish("combo", {"win": true, "level": 1, "stars": 3, "score": 100})
	eq(s.mg_stars("combo", 1), 3, "3 estrelas")
	eq(s.mg_tickets("combo"), 3 * State.MG_TICKETS_STAR + State.MG_TICKETS_WIN, "fichas: estrelas + vitória")
	eq(s.mg_last["new_stars"], 3, "estrelas novas")
	ok(not s.mg_last["record"], "primeira vez não é recorde")
	s.mg_finish("combo", {"win": true, "level": 1, "stars": 2, "score": 200})
	eq(s.mg_stars("combo", 1), 3, "estrelas não caem")
	eq(s.mg_last["tickets"], State.MG_TICKETS_RECORD + State.MG_TICKETS_WIN, "recorde + vitória")
	ok(s.mg_last["record"], "recorde marcado")
	s.mg_finish("combo", {"win": false, "level": 2, "stars": 3, "score": 5, "tickets": 99})
	eq(s.mg_stars("combo", 2), 0, "derrota não dá estrela")
	eq(s.mg_last["tickets"], State.MG_TICKETS_GAME_MAX, "fichas do jogo limitadas a 10")
	eq(s.mg_stars_total("combo"), 3, "total de estrelas")
	s.mg_finish("combo", {"win": true, "level": 0, "score": 5})
	eq(s.mg_last["tickets"], State.MG_TICKETS_WIN, "sem fase: só vitória")


func test_mg_ticket_packs() -> void:
	var s: = fresh()
	eq(State.MG_COIN_PACKS.size(), 3, "três pacotes de moedas")
	var want: = [[1, 400], [5, 1800], [12, 4000]]
	for i in 3:
		eq(int(State.MG_COIN_PACKS[i]["n"]), want[i][0], "pacote %d: quantidade" % i)
		eq(int(State.MG_COIN_PACKS[i]["price"]), want[i][1], "pacote %d: preço" % i)
	s.res["moedas"] = 400 + 1800 + 4000
	eq(s.mg_buy_tickets_with_coins("pesca", 0), "", "pacote 1 por índice")
	eq(s.mg_tickets("pesca"), 1, "+1")
	eq(s.res["moedas"], 1800 + 4000, "400 moedas")
	eq(s.mg_buy_tickets_with_coins("pesca", "saquinho"), "", "pacote 5 por id")
	eq(s.mg_tickets("pesca"), 6, "+5")
	eq(s.res["moedas"], 4000, "1800 moedas")
	eq(s.mg_buy_tickets_with_coins("pesca", 2), "", "pacote 12")
	eq(s.mg_tickets("pesca"), 18, "+12")
	eq(s.res["moedas"], 0, "4000 moedas")
	eq(s.mg_buy_tickets_with_coins("pesca", 0), "falta_moedas", "sem moedas")
	eq(s.mg_tickets("pesca"), 18, "nada mudou")
	eq(s.mg_buy_tickets_with_coins("pesca", 7), "nada", "pacote inválido")
	eq(s.mg_buy_tickets_with_coins("pesca", "xx"), "nada", "id inválido")
	eq(s.mg_iap_credit("pesca", "iap_sacola"), "", "crédito IAP")
	eq(s.mg_tickets("pesca"), 18 + 25, "+25")
	eq(s.mg_iap_credit("pesca", "xx"), "nada", "IAP inválido")


func test_mg_shop_and_equip() -> void:
	var s: = fresh()
	var shop: = [{"id": "isca", "kind": "boost", "price": 2, "n": 3}, {"id": "vara", "kind": "perm", "price": 5},
		{"id": "chapeu", "kind": "skin", "slot": "cabeca", "price": 1}]
	eq(s.mg_shop_buy("pesca", "vara", shop), "sem_fichas", "sem fichas")
	s.mg_prog("pesca")["tickets"] = 20
	eq(s.mg_shop_buy("pesca", "nada", shop), "nada", "item inexistente")
	eq(s.mg_shop_buy("pesca", "isca", shop), "", "reforço")
	eq(s.mg_shop_buy("pesca", "isca", shop), "", "reforço de novo")
	eq(s.mg_inv("pesca", "isca"), 6, "inventário 2x3")
	eq(s.mg_shop_buy("pesca", "vara", shop), "", "permanente")
	eq(s.mg_shop_buy("pesca", "vara", shop), "ja_tem", "já tem")
	eq(s.mg_shop_buy("pesca", "chapeu", shop), "", "visual")
	eq(s.mg_prog("pesca")["equip"].get("cabeca", ""), "chapeu", "visual equipado")
	eq(s.mg_tickets("pesca"), 20 - 2 - 2 - 5 - 1, "fichas gastas")
	eq(s.mg_equip("pesca", "cabeca", "coroa"), "bloqueado", "equipar sem ter")
	eq(s.mg_equip("pesca", "cabeca", ""), "", "desequipar")
	ok(not s.mg_prog("pesca")["equip"].has("cabeca"), "slot vazio")
	s.mg_finish("pesca", {"win": true, "level": 1, "used": {"isca": 4}})
	eq(s.mg_inv("pesca", "isca"), 2, "itens usados saem do inventário")
	s.mg_finish("pesca", {"win": true, "level": 1, "used": {"isca": 9}})
	eq(s.mg_inv("pesca", "isca"), 0, "inventário não fica negativo")
	ok(not s.mg_prog("pesca")["meta"]["inv"].has("isca"), "item zerado some")


func test_mg_progress_sanitize() -> void:
	var s: = fresh()
	s.mg_progress_from({"pesca": {"stars": {"1": 9, "0": 2, "2": -1, "03": 2}, "best": {"1": 40, "-1": 3}, "tickets": -5,
		"unlocked": ["vara", "vara"], "equip": {"cabeca": "coroa", "mao": "vara"}, "meta": {"inv": {"isca": 0, "boia": 2}, "x": 1}},
		"lixo": 5})
	var p: Dictionary = s.mg_progress["pesca"]
	eq(p["stars"], {"1": 3, "3": 2}, "estrelas limpas")
	eq(p["best"], {"1": 40}, "recordes limpos")
	eq(p["tickets"], 5 * State.MG_MIGRATE_PER_STAR, "fichas não negativas (+ migração da Fase 5: 5 estrelas)")
	eq(p["unlocked"], ["vara"], "desbloqueios sem duplicata")
	eq(p["equip"], {"mao": "vara"}, "equipamento só do que tem")
	eq(p["meta"]["inv"], {"boia": 2}, "inventário sem zeros")
	eq(p["meta"]["x"], 1, "meta preservada")
	ok(not s.mg_progress.has("lixo"), "entrada inválida ignorada")
	s.mg_stats = {"combo": {"plays": 3, "wins": 3, "best": 1}}
	s.mg_progress_from({})
	eq(s.mg_stars_total("combo"), 3, "migração: vitórias antigas do combo viram estrelas")


# ---------------------------------------------------------------- ilhas

func test_bridges_and_travel() -> void:
	var s: = fresh()
	ok(D.ISLAND_ORDER.size() > 1, "pacotes de ilhas carregados")
	eq(s.open_bridge("central"), "invalido", "central não tem ponte")
	eq(s.open_bridge("pantano"), "bloqueado", "palácio baixo")
	eq(s.open_bridge("alien"), "longe", "pai fechado")
	eq(s.travel("pantano"), "sem_ponte", "sem ponte")
	s.palace()["level"] = D.PALACE.size()
	s.sandbox = true
	s.tick(s.now)
	eq(s.open_bridge("pantano"), "", "ponte do pântano")
	ok(s.bridge_open("pantano"), "ponte aberta")
	ok("pantano" in s.neighbors("central"), "vizinho da central")
	ok(s.islands.has("pantano"), "ilha pré-gerada")
	eq(s.open_bridge("pantano"), "invalido", "ponte repetida")
	var items_c: int = s.items.size()
	eq(s.travel("pantano"), "", "viajar")
	eq(s.island, "pantano", "no pântano")
	eq(s.centre()["kind"], "posto", "posto imperial")
	ok(s.last_arrival["first"], "primeira visita")
	eq(s.palace_level(), D.PALACE.size(), "nível do palácio vale fora da central")
	ok(s.islands.has("central"), "central guardada")
	var peek: RefCounted = s.peek("central")
	eq(peek.items.size(), items_c, "peek vê a central")
	eq(s.travel("central"), "", "voltar")
	eq(s.island, "central", "na central")
	eq(s.items.size(), items_c, "itens da central restaurados")
	eq(s.travel("central"), "invalido", "já está aqui")


func test_save_roundtrip() -> void:
	var s: = fresh()
	rich(s)
	var cid: = build(s, "canteiro")
	s.plant(cid, "trigo")
	build(s, "galinheiro")
	s.buy_animal("galinha")
	var mid: = build(s, "moinho")
	s.res["graos"] = 90
	s.craft(mid, s.recipes_of("moinho")[0])
	s.stash["flores"] = 2
	s.mg_finish("pesca", {"win": true, "level": 2, "stars": 2, "score": 77, "progress_meta": {"diario": [1, 2]}})
	s.mg_prog("pesca")["unlocked"].append("vara")
	s.mg_prog("pesca")["equip"]["mao"] = "vara"
	s.helpers["cachorro"] = true
	s.tips["mapa"] = true
	s.palace()["level"] = D.PALACE.size()
	s.sandbox = true
	s.tick(s.now)
	s.open_bridge("pantano")
	s.travel("pantano")
	s.travel("central")
	s.sandbox = false
	var a: = JSON.stringify(s.to_dict())
	var parsed: Variant = JSON.parse_string(a)
	ok(parsed is Dictionary, "JSON válido")
	var t: RefCounted = State.new()
	ok(t.from_dict(parsed), "from_dict aceita")
	var b: = JSON.stringify(t.to_dict())
	eq(diff(JSON.parse_string(a), JSON.parse_string(b)), "", "ida e volta preserva o save")
	var u: RefCounted = State.new()
	u.from_dict(JSON.parse_string(b))
	eq(JSON.stringify(u.to_dict()), b, "segundo carregamento é idêntico ao primeiro")
	eq(t.mg_stars("pesca", 2), 2, "progresso de minigame salvo")
	eq(t.mg_prog("pesca")["equip"], {"mao": "vara"}, "equipamento salvo")
	ok(t.bridges.has("pantano"), "ponte salva")
	ok(t.islands.has("pantano"), "ilha salva")
	eq(t.travel("pantano"), "", "viajar depois de carregar")
	ok(not t.from_dict({"v": 2}), "versão desconhecida rejeitada")
	t.tick(t.now + 10000.0)
	var c: RefCounted = State.new()
	ok(c.from_dict(JSON.parse_string(JSON.stringify(t.to_dict()))), "salvar de novo")


func test_save_ignores_unknown() -> void:
	var s: = fresh()
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	d["items"].append({"id": 999, "kind": "coisa_removida", "x": 0, "y": 0, "rot": 0, "job": "", "job_end": 0, "level": 1, "crop": "", "planted": 0})
	d["helpers"].append("dragao")
	d["bridges"].append("atlantida")
	d["island"] = "atlantida"
	var t: RefCounted = State.new()
	ok(t.from_dict(d), "carrega save com lixo")
	eq(t.items.size(), s.items.size(), "item desconhecido ignorado")
	ok(not t.helpers.has("dragao"), "ajudante desconhecido ignorado")
	ok(t.bridges.is_empty(), "ponte desconhecida ignorada")
	eq(t.island, "central", "ilha desconhecida vira central")


# ---------------------------------------------------------------- registro

func test_registry_ids() -> void:
	var ids: Array = MG.ids()
	eq(ids.size(), 11, "11 minigames")
	for id: String in ids:
		ok(MG.TICKETS.has(id), "%s tem ficha em TICKETS" % id)
		ok(id in Park.ORDER, "%s tem barraca no parque" % id)
	eq(MG.TICKETS.size(), ids.size(), "TICKETS sem sobra")
	eq(Park.ORDER.size(), ids.size(), "parque sem sobra")
	ok(MG.OPEN_ALL, "OPEN_ALL ligado")


func test_registry_decls() -> void:
	for id: String in MG.ids():
		var sc: GDScript = MG.script_of(id)
		ok(sc != null and sc.can_instantiate(), "%s: script carrega" % id)
		var inf: Dictionary = MG.info(id)
		for k: String in ["name", "genre", "desc"]:
			ok(str(inf.get(k, "")) != "", "%s: INFO.%s" % [id, k])
		ok(int(inf.get("level", 1)) >= 1 and int(inf.get("level", 1)) <= D.PALACE.size(), "%s: nível válido" % id)
		for k: String in inf.get("cost", {}):
			ok(k == "energia" or k in D.RES, "%s: custo %s conhecido" % [id, k])
		var tk: Dictionary = MG.ticket(id)
		ok(str(tk.get("name", "")) != "" and str(tk.get("plural", "")) != "" and tk.get("color") is Color, "%s: ficha completa" % id)
		var lv: Array = MG.levels(id)
		ok(lv.size() >= 1, "%s: tem fases" % id)
		eq(MG.level_count(id), lv.size(), "%s: level_count" % id)
		var ws: Array = MG.worlds(id)
		ok(ws.size() >= 1, "%s: tem mundos" % id)
		var nxt: = 1
		for w: Dictionary in ws:
			eq(int(w["from"]), nxt, "%s: mundo %s começa onde o anterior parou" % [id, w.get("name", "?")])
			ok(int(w["to"]) >= int(w["from"]), "%s: mundo não vazio" % id)
			nxt = int(w["to"]) + 1
		eq(nxt - 1, lv.size(), "%s: mundos cobrem todas as fases" % id)
		eq(MG.world_of(id, lv.size()), ws.size() - 1, "%s: última fase no último mundo" % id)
		var shop: Array = MG.shop(id)
		var seen: = {}
		for it: Dictionary in shop:
			ok(str(it.get("id", "")) != "", "%s: item da loja com id" % id)
			ok(not seen.has(it["id"]), "%s: id %s único" % [id, it["id"]])
			seen[it["id"]] = true
			ok(int(it.get("price", -1)) >= 0, "%s: %s com preço" % [id, it["id"]])
			ok(str(it.get("kind", "perm")) in ["boost", "skin", "mecanica", "perm", "upgrade", "gear"], "%s: %s tipo conhecido (%s)" % [id, it["id"], it.get("kind", "perm")])
		ok(Shell.level_open(id, lv.size(), {}, true), "%s: OPEN_ALL abre a última fase" % id)
		if lv.size() > 1:
			ok(not Shell.level_open(id, 2, {}, false), "%s: fase 2 trancada sem estrela" % id)


func test_registry_shop_buy_real() -> void:
	var s: = fresh()
	for id: String in MG.ids():
		var shop: Array = MG.shop(id)
		if shop.is_empty():
			continue
		var it: Dictionary = shop[0]
		s.mg_prog(id)["tickets"] = int(it.get("price", 0))
		eq(s.mg_shop_buy(id, it["id"]), "", "%s: compra %s pela loja do registro" % [id, it["id"]])
		eq(s.mg_tickets(id), 0, "%s: fichas gastas" % id)


func test_registry_featured() -> void:
	var week: = 604800.0
	var seen: = {}
	for i in MG.ids().size():
		var f: String = MG.featured(i * week + 10.0)
		ok(f in MG.ids(), "destaque é um minigame")
		seen[f] = true
		eq(MG.featured(i * week + 10.0), MG.featured(i * week + week - 10.0), "destaque fixo na semana")
	eq(seen.size(), MG.ids().size(), "destaque roda por todos")


# ---------------------------------------------------------------- simulações dos minigames

func test_sim_carrocas() -> void:
	var C: GDScript = MG.script_of("carrocas")
	for sd in 8:
		var cars: Array = C.gen_level(6, 8, sd + 1)
		ok(cars.size() > 0, "carroças geradas (semente %d)" % sd)
		ok(C.solvable(6, cars), "fase solúvel (semente %d)" % sd)


func test_sim_resgate() -> void:
	var R: GDScript = MG.script_of("resgate")
	for i in R.LEVELS.size():
		var lv: Dictionary = R.LEVELS[i]
		eq(R.solve(lv, lv["order"]), "salvo", "resgate fase %d resolvida pela ordem do gabarito" % i)


func test_sim_dado() -> void:
	var Dd: GDScript = MG.script_of("dado")
	for sd in 5:
		var r: Dictionary = Dd.simulate(sd + 1)
		ok(Dd.over(r["run"]), "partida termina (semente %d)" % sd)
		for k: String in Dd.rewards_for(r["run"].get("total", {})):
			ok(k in D.RES, "dado: prêmio %s é recurso" % k)


func test_sim_catapulta() -> void:
	var Cp: GDScript = MG.script_of("catapulta")
	var wins: = 0
	for fi in mini(3, Cp.levels().size()):
		var r: Dictionary = Cp.play_headless(fi, 7)
		ok(r.has("win") and int(r["used"]) >= 1, "catapulta forte %d simulado" % fi)
		if r["win"]:
			wins += 1
	ok(wins >= 1, "robô vence algum dos primeiros fortes (%d)" % wins)


# ---------------------------------------------------------------- moldura (Fase 5)

func test_moldura_pimenta() -> void:
	var s: = fresh()
	eq(s.mg_pimenta_max("dado"), 0, "começa sem Pimenta")
	s.mg_run_finish("dado", {"win": false, "score": 5}, false, s.mg_run_new("dado"))
	eq(s.mg_pimenta_max("dado"), 0, "derrota não abre")
	s.mg_run_finish("dado", {"win": true, "score": 5}, false, s.mg_run_new("dado"))
	eq(s.mg_pimenta_max("dado"), 1, "1ª vitória abre a Pimenta 1")
	eq(int(s.mg_last["pimenta_open"]), 1, "fim de partida avisa")
	s.mg_run_finish("dado", {"win": true, "score": 5}, false, s.mg_run_new("dado", false, 0))
	eq(s.mg_pimenta_max("dado"), 1, "vencer abaixo da máxima não abre a próxima")
	s.mg_set_pimenta("dado", 1)
	eq(s.mg_pimenta_sel("dado"), 1, "escolha guardada")
	var r: Dictionary = s.mg_run_new("dado")
	eq(int(r["pimenta"]), 1, "partida usa a escolha")
	var before: int = s.mg_tickets("dado")
	s.mg_run_finish("dado", {"win": true, "score": 5, "tickets": 4}, false, r)
	eq(s.mg_pimenta_max("dado"), 2, "vencer na máxima abre a próxima")
	eq(s.mg_tickets("dado") - before - int(s.mg_last["tickets"]) + int(s.mg_last["tickets"]), int(s.mg_last["tickets"]), "fichas somadas")
	eq(int(s.mg_last["tickets_run"]), int(round((4 + State.MG_TICKETS_WIN) * 1.25)), "Pimenta 1 multiplica as fichas")
	s.mg_set_pimenta("dado", 9)
	eq(s.mg_pimenta_sel("dado"), 2, "escolha limitada à máxima aberta")
	for i in 10:
		s.mg_run_finish("dado", {"win": true}, false, s.mg_run_new("dado", false, s.mg_pimenta_max("dado")))
	eq(s.mg_pimenta_max("dado"), State.MG_PIMENTA_MAX, "para na Pimenta 5")
	ok(State.mg_pimenta_mult(5) > State.mg_pimenta_mult(1), "Pimenta maior paga mais")
	# a faixa sorteada sobe com a Pimenta
	var lo0: = 999
	var hi0: = 0
	var lo5: = 999
	for sd in 60:
		var a: int = MG.pick_level("sobrevivente", sd, 0)
		var b: int = MG.pick_level("sobrevivente", sd, 5)
		lo0 = mini(lo0, a)
		hi0 = maxi(hi0, a)
		lo5 = mini(lo5, b)
		ok(a >= 1 and b <= MG.level_count("sobrevivente"), "fase dentro do jogo")
	ok(hi0 < lo5, "Pimenta 5 sorteia fases depois da Pimenta 0 (%d < %d)" % [hi0, lo5])
	eq(MG.pick_level("dado", 3, 4), 1, "jogo de fase única sempre roda a 1")
	eq(MG.pick_level("pesca", 77, 2), MG.pick_level("pesca", 77, 2), "mesma semente, mesma fase")


func test_moldura_upgrades() -> void:
	var s: = fresh()
	for id: String in MG.ids():
		var ups: Array = MG.upgrades(id)
		ok(ups.size() >= 2 and ups.size() <= 3, "%s: 2 ou 3 melhorias genéricas" % id)
		for u: Dictionary in ups:
			ok((u["prices"] as Array).size() == (u["effects"] as Array).size(), "%s: %s preço e efeito por nível" % [id, u["id"]])
	eq(s.mg_up_level("cozinha", MG.UP_BOLSO), 0, "sem nível")
	ok(not s.mg_buy_upgrade("cozinha", MG.UP_BOLSO), "sem fichas não compra")
	s.mg_prog("cozinha")["tickets"] = 100
	ok(s.mg_buy_upgrade("cozinha", MG.UP_BOLSO), "compra nível 1")
	eq(s.mg_up_level("cozinha", MG.UP_BOLSO), 1, "nível 1")
	eq(s.mg_tickets("cozinha"), 100 - 6, "preço do nível 1")
	eq(s.mg_up_price("cozinha", MG.UP_BOLSO), 14, "preço do nível 2")
	ok(s.mg_buy_upgrade("cozinha", MG.UP_BOLSO), "nível 2")
	ok(s.mg_buy_upgrade("cozinha", MG.UP_BOLSO), "nível 3")
	ok(not s.mg_buy_upgrade("cozinha", MG.UP_BOLSO), "não passa do máximo")
	eq(s.mg_up_price("cozinha", MG.UP_BOLSO), -1, "máximo")
	eq(s.mg_shop_buy("cozinha", MG.UP_BOLSO), "ja_tem", "loja antiga respeita o máximo")
	eq(s.mg_tickets("cozinha"), 100 - 6 - 14 - 28, "fichas gastas")
	eq(s.mg_shop_buy("cozinha", MG.UP_CESTO), "", "loja antiga compra melhoria")
	eq(s.mg_up_level("cozinha", MG.UP_CESTO), 1, "melhoria pela loja antiga vira nível")
	# efeitos pelo adaptador
	var r: Dictionary = s.mg_run_new("cozinha")
	eq(int(r["ups"][MG.UP_BOLSO]), 3, "ctx.run leva as melhorias")
	var t0: int = s.mg_tickets("cozinha")
	s.res["moedas"] = 0
	var got: Dictionary = s.mg_run_finish("cozinha", {"win": true, "score": 1, "rewards": {"moedas": 100}}, false, r)
	eq(int(got["moedas"]), 110, "Cesto Maior: +10% no prêmio")
	eq(s.mg_tickets("cozinha") - t0, int(s.mg_last["tickets"]), "fichas do fim batem com o saldo")
	ok(int(s.mg_last["tickets_run"]) >= State.MG_TICKETS_WIN + 3, "Bolso Fundo nível 3: +3 por vitória")
	# Kit de Partida: consumível grátis que não fica se não usar
	var boost: String = MG.first_boost("pesca")
	ok(boost != "", "pesca tem consumível")
	s.mg_prog("pesca")["tickets"] = 50
	ok(s.mg_buy_upgrade("pesca", MG.UP_KIT), "compra o kit")
	var r2: Dictionary = s.mg_run_new("pesca")
	eq(s.mg_inv("pesca", boost), 1, "kit entrega 1 no começo")
	s.mg_run_finish("pesca", {"win": false}, false, r2)
	eq(s.mg_inv("pesca", boost), 0, "kit não usado não fica")
	var r3: Dictionary = s.mg_run_new("pesca")
	s.mg_run_finish("pesca", {"win": false, "used": {boost: 1}}, false, r3)
	eq(s.mg_inv("pesca", boost), 0, "kit usado também não deixa sobra")


func test_moldura_missoes_por_dia() -> void:
	var s: = fresh()
	var day: int = s.mg_day()
	var a: Array = s.mg_missions("bando")
	eq(a.size(), 3, "3 missões")
	var stats: = {}
	for m: Dictionary in a:
		ok(not stats.has(m["stat"]), "stats diferentes no mesmo dia")
		stats[m["stat"]] = true
	eq(s.mg_missions_for("bando", day).map(func(m: Dictionary) -> String: return m["id"]), a.map(func(m: Dictionary) -> String: return m["id"]), "mesma semente do dia, mesmas missões")
	var diff_day: = false
	for d in range(1, 12):
		if s.mg_missions_for("bando", day + d).map(func(m: Dictionary) -> String: return m["id"]) != a.map(func(m: Dictionary) -> String: return m["id"]):
			diff_day = true
	ok(diff_day, "missões trocam com o dia")
	# progresso
	s.mg_run_finish("bando", {"win": true, "score": 50}, false, s.mg_run_new("bando"))
	var any_prog: = false
	for m: Dictionary in s.mg_missions("bando"):
		if int(m["got"]) > 0:
			any_prog = true
	ok(any_prog, "partida conta nas missões")
	# missão declarada pelo jogo / stats do jogo
	var t: = fresh()
	t.mg_prog("dado")["meta"]["missions"] = {"day": t.mg_day(), "list": [
		{"id": "x", "text": "Junte 5 ovos", "stat": "ovos", "goal": 5, "got": 0, "done": false, "reward": 7, "mode": "sum"}]}
	var tk0: int = t.mg_tickets("dado")
	t.mg_run_finish("dado", {"win": false, "stats": {"ovos": 3}}, false, t.mg_run_new("dado"))
	eq(int(t.mg_missions("dado")[0]["got"]), 3, "stat do jogo soma")
	t.mg_run_finish("dado", {"win": false, "stats": {"ovos": 4}}, false, t.mg_run_new("dado"))
	ok(t.mg_missions("dado")[0]["done"], "missão cumprida")
	eq(int(t.mg_missions("dado")[0]["got"]), 5, "progresso para no alvo")
	eq(t.mg_last["missions_done"].size(), 1, "fim de partida lista a missão")
	eq(t.mg_tickets("dado") - tk0, 7, "recompensa paga uma vez")
	t.mg_run_finish("dado", {"win": false, "stats": {"ovos": 9}}, false, t.mg_run_new("dado"))
	eq(t.mg_tickets("dado") - tk0, 7, "não paga de novo")
	t.now += 86400.0
	ok(not t.mg_missions("dado")[0]["done"] or t.mg_missions("dado")[0]["id"] != "x", "dia seguinte troca a lista")
	eq(int(t.mg_prog("dado")["meta"]["missions"]["day"]), t.mg_day(), "lista do dia novo")


func test_moldura_desafio_do_dia() -> void:
	var s: = fresh()
	var r1: Dictionary = s.mg_run_new("carrocas", true)
	var r2: Dictionary = s.mg_run_new("carrocas", true)
	eq(int(r1["seed"]), int(r2["seed"]), "semente fixa no dia")
	eq(int(r1["seed"]), s.mg_daily_seed("carrocas", s.mg_day()), "semente é a do dia")
	ok(int(r1["seed"]) != s.mg_daily_seed("carrocas", s.mg_day() + 1), "outro dia, outra semente")
	ok(int(r1["seed"]) != s.mg_daily_seed("bando", s.mg_day()), "outro jogo, outra semente")
	ok(r1["daily"], "marcada como desafio")
	ok(not s.mg_daily_won("carrocas"), "ainda não venceu")
	var t0: int = s.mg_tickets("carrocas")
	s.res["moedas"] = 0
	s.mg_run_finish("carrocas", {"win": false}, false, r1)
	eq(int(s.mg_last["daily_bonus"]), 0, "derrota não paga")
	s.mg_run_finish("carrocas", {"win": true}, false, r2)
	eq(int(s.mg_last["daily_bonus"]), State.MG_DAILY_TICKETS, "1ª vitória paga")
	ok(s.mg_daily_won("carrocas"), "marcado em meta.daily")
	eq(s.mg_prog("carrocas")["meta"]["daily"], {"day": s.mg_day(), "won": true}, "formato do contrato")
	ok(int(s.res["moedas"]) >= State.MG_DAILY_COINS, "moedas extras")
	var t1: int = s.mg_tickets("carrocas")
	s.mg_run_finish("carrocas", {"win": true}, false, s.mg_run_new("carrocas", true))
	eq(int(s.mg_last["daily_bonus"]), 0, "2ª vitória do dia não paga extra")
	ok(t1 > t0, "fichas ganhas")
	s.mg_run_finish("carrocas", {"win": true}, false, s.mg_run_new("carrocas", false))
	eq(int(s.mg_last["daily_bonus"]), 0, "partida normal não é desafio")
	s.now += 86400.0
	ok(not s.mg_daily_won("carrocas"), "novo dia, novo desafio")


func test_moldura_migracao() -> void:
	var s: = fresh()
	var old: = {"pesca": {"stars": {"1": 3, "2": 2, "5": 1}, "best": {"1": 40}, "tickets": 4, "unlocked": ["vara_reforcada", "boia_patinho"],
		"equip": {"skin": "boia_patinho"}, "meta": {"inv": {"minhocao": 2}, "dex": {"lambari": {"n": 1, "kg": 0.1}}}},
		"combo": {"stars": {}, "best": {}, "tickets": 0, "unlocked": [], "equip": {}, "meta": {}}}
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	d["mg_progress"] = old
	var t: RefCounted = State.new()
	ok(t.from_dict(d), "carrega save antigo")
	eq(t.mg_tickets("pesca"), 4 + 6 * State.MG_MIGRATE_PER_STAR, "cada estrela antiga vira 2 fichas")
	ok(t.mg_prog("pesca")["meta"]["migrated5"], "marca migrated5")
	eq(t.mg_prog("pesca")["unlocked"], ["vara_reforcada", "boia_patinho"], "compras antigas ficam")
	eq(t.mg_prog("pesca")["equip"], {"skin": "boia_patinho"}, "equipado fica")
	eq(t.mg_inv("pesca", "minhocao"), 2, "consumíveis ficam")
	eq(t.mg_stars_total("pesca"), 6, "estrelas antigas preservadas")
	ok(t.mg_col_owned("pesca").has("peixe_lambari"), "Peixedex antigo vira coleção")
	# segunda carga não converte de novo
	var u: RefCounted = State.new()
	u.from_dict(JSON.parse_string(JSON.stringify(t.to_dict())))
	eq(u.mg_tickets("pesca"), 4 + 6 * State.MG_MIGRATE_PER_STAR, "migração só uma vez")
	# progresso novo nasce migrado (estrelas novas não viram fichas de novo)
	var n: = fresh()
	n.mg_finish("dado", {"win": true, "level": 1, "stars": 3})
	var tk: int = n.mg_tickets("dado")
	var v: RefCounted = State.new()
	v.from_dict(JSON.parse_string(JSON.stringify(n.to_dict())))
	eq(v.mg_tickets("dado"), tk, "save desta versão não migra")
	# vitórias antiquíssimas do combo (sem progresso) viram estrelas e depois fichas
	var w: = fresh()
	var dd: Dictionary = JSON.parse_string(JSON.stringify(w.to_dict()))
	dd["mg_stats"] = {"combo": {"plays": 4, "wins": 4, "best": 9}}
	dd["mg_progress"] = {}
	var x: RefCounted = State.new()
	x.from_dict(dd)
	eq(x.mg_tickets("combo"), 4 * State.MG_MIGRATE_PER_STAR, "vitórias antigas do combo também migram")


func test_moldura_best_run() -> void:
	var s: = fresh()
	eq(s.mg_best_run("bando"), {}, "sem recorde")
	s.mg_run_finish("bando", {"win": true, "score": 100, "time": 61.0, "bosses": 1}, false, s.mg_run_new("bando"))
	var b: Dictionary = s.mg_best_run("bando")
	eq(int(b["score"]), 100, "1º recorde")
	eq(int(b["bosses"]), 1, "chefes")
	ok(is_equal_approx(float(b["time"]), 61.0), "tempo")
	ok(not s.mg_last["record_run"], "1ª partida não grita recorde batido")
	s.mg_run_finish("bando", {"win": false, "score": 80}, false, s.mg_run_new("bando"))
	eq(int(s.mg_best_run("bando")["score"]), 100, "pior não troca")
	ok(not s.mg_last["record_run"], "sem recorde")
	s.mg_set_pimenta("bando", 1)
	s.mg_run_finish("bando", {"win": true, "score": 150, "time": 30.0}, false, s.mg_run_new("bando"))
	ok(s.mg_last["record_run"], "recorde batido")
	eq(int(s.mg_best_run("bando")["score"]), 150, "novo recorde")
	eq(int(s.mg_best_run("bando")["pimenta"]), 1, "guarda a Pimenta")
	s.mg_run_finish("bando", {"win": false, "score": 999, "quit": true}, false, s.mg_run_new("bando"))
	eq(int(s.mg_best_run("bando")["score"]), 150, "desistência não vale recorde")


func test_moldura_colecao() -> void:
	var s: = fresh()
	for id: String in ["pesca", "sobrevivente", "expedicao", "combo"]:
		ok(not MG.collection(id).is_empty(), "%s tem coleção inicial" % id)
	ok(MG.collection("dado").is_empty(), "dado: coleção chega depois")
	# peça reportada pelo jogo
	var t0: int = s.mg_tickets("pesca")
	s.mg_run_finish("pesca", {"win": false, "col": ["peixe_lambari", "peixe_lambari", "inexistente"]}, false, s.mg_run_new("pesca"))
	eq(s.mg_last["col_new"], ["peixe_lambari"], "peça nova (sem repetir nem inventar)")
	eq(s.mg_tickets("pesca") - t0, State.MG_TICKETS_COL, "peça nova dá ficha")
	ok(s.mg_prog("pesca")["meta"]["col"].has("peixe_lambari"), "meta.col")
	s.mg_run_finish("pesca", {"win": false, "col": ["peixe_lambari"]}, false, s.mg_run_new("pesca"))
	eq(s.mg_last["col_new"], [], "repetida não conta")
	# adaptador: meta antigo ganhou peça na partida
	s.mg_run_finish("sobrevivente", {"win": false, "progress_meta": {"alm": {"0": 3, "4": 1}}}, false, s.mg_run_new("sobrevivente"))
	eq((s.mg_last["col_new"] as Array).size(), 2, "almanaque novo vira peça")
	s.mg_run_finish("expedicao", {"win": false, "progress_meta": {"relics": ["cantil"]}}, false, s.mg_run_new("expedicao"))
	eq(s.mg_last["col_new"], ["reliquia_cantil"], "relíquia nova vira peça")


# ---------------------------------------------------------------- loja com vitrine (loja)

const Shop = preload("res://scripts/minigames/shop.gd")
const ShopArt = preload("res://scripts/minigames/shop_art.gd")

const LOJA_UP: = {"id": "up_teste", "name": "Melhoria de Teste", "kind": "upgrade", "prices": [2, 3, 5],
	"effects": ["+5% de algo", "+10% de algo", "+15% de algo"]}


func test_loja_abas() -> void:
	# Fase 6: todo jogo ganha a aba Equipamentos (Trevo e Lupa + os do jogo)
	eq(Shop.tabs_for("sobrevivente", MG.shop("sobrevivente")), ["herois", "equip", "sempre"], "sobrevivente: heróis, equipamentos e para sempre")
	eq(Shop.tabs_for("combo", MG.shop("combo")), ["equip", "sempre", "consum", "visual"], "combo: equipamentos, para sempre, consumíveis, visuais")
	eq(Shop.tabs_for("pesca", MG.shop("pesca")), ["equip", "sempre", "consum", "visual"], "pesca: equipamentos, para sempre (melhorias da moldura), consumíveis, visuais")
	eq(Shop.tabs_for("expedicao", MG.shop("expedicao")), ["equip", "sempre", "consum"], "expedição: relíquias e mochila são equipamento; melhorias da moldura em para sempre")
	eq(Shop.tab_of("sobrevivente", {"id": "heroi_vaca", "kind": "skin", "slot": "heroi"}), "herois", "slot heroi vai para Heróis")
	eq(Shop.tab_of("x", {"id": "a", "kind": "boost"}), "consum", "boost = consumível")
	eq(Shop.tab_of("x", {"id": "a", "kind": "skin"}), "visual", "skin = visual")
	eq(Shop.tab_of("x", {"id": "a", "kind": "mecanica"}), "equip", "mecânica = equipamento")
	eq(Shop.tab_of("x", {"id": "a", "kind": "perm"}), "sempre", "perm = para sempre")
	eq(Shop.tab_of("x", LOJA_UP), "sempre", "upgrade sem aba = para sempre")
	eq(Shop.tab_of("x", {"id": "a", "kind": "upgrade", "tab": "equip"}), "equip", "aba explícita manda")
	eq(Shop.tab_of("x", {"id": "a", "kind": "boost", "tab": "lixo"}), "consum", "aba inválida é ignorada")
	for id: String in MG.ids():
		var shop: Array = MG.shop(id)
		var n: = 0
		for t: String in Shop.tabs_for(id, shop):
			var inn: Array = Shop.items_in(id, shop, t)
			ok(not inn.is_empty(), "%s: aba %s mostrada só se tiver item" % [id, t])
			n += inn.size()
		eq(n, shop.size(), "%s: todo item cai em exatamente uma aba" % id)


func test_loja_arte_e_numeros() -> void:
	for id: String in MG.ids():
		for it: Dictionary in MG.shop(id):
			# Fase 6: o jogo pode desenhar os próprios itens (draw_shop_item)
			ok(ShopArt.has_art(id, String(it["id"])) or ShopArt.game_draws_items(id), "%s/%s tem desenho próprio" % [id, it["id"]])
			ok(not Shop.changes(fresh(), id, it).is_empty(), "%s/%s mostra o que muda" % [id, it["id"]])
	eq(ShopArt.art_name("x", "nada", "boost"), "_frasco", "consumível sem desenho vira frasco")
	eq(ShopArt.art_name("x", "nada", "perm"), "_coroa", "para sempre sem desenho vira coroa")
	eq(ShopArt.art_name("x", "nada", "mecanica"), "_caixa", "mecânica sem desenho vira caixa")
	var s: = fresh()
	var vaca: Dictionary = Shop.find_item(MG.shop("sobrevivente"), "heroi_vaca")
	var rows: Array = Shop.changes(s, "sobrevivente", vaca)
	ok(["Vida", "100", "160"] in rows, "Vaca-Tanque: vida 100 -> 160 (%s)" % str(rows))
	ok(["Couro", "0%", "30%"] in rows, "Vaca-Tanque: couro 0% -> 30%")
	s.mg_prog("sobrevivente")["equip"]["heroi"] = "heroi_pato"
	s.mg_prog("sobrevivente")["unlocked"].append("heroi_pato")
	rows = Shop.changes(s, "sobrevivente", vaca)
	ok(["Vida", "75", "160"] in rows, "compara com o herói equipado (Pato: 75)")
	var vara: Dictionary = Shop.find_item(MG.shop("pesca"), "vara_reforcada")
	eq(Shop.changes(s, "pesca", vara), [["Faixa verde", "100%", "125%"]], "vara: faixa verde 100% -> 125%")


func test_loja_compra() -> void:
	var s: = fresh()
	var shop: Array = MG.shop("pesca")
	var mi: Dictionary = Shop.find_item(shop, "minhocao")
	var vr: Dictionary = Shop.find_item(shop, "vara_reforcada")
	var pt: Dictionary = Shop.find_item(shop, "boia_patinho")
	eq(Shop.buy(s, "pesca", mi, shop), "sem_fichas", "sem fichas não compra")
	ok(not Shop.status(s, "pesca", mi, shop)["afford"], "status: não dá para pagar")
	s.mg_prog("pesca")["tickets"] = 40
	ok(Shop.status(s, "pesca", mi, shop)["afford"], "status: dá para pagar")
	eq(Shop.buy(s, "pesca", mi, shop), "", "consumível comprado")
	eq(Shop.buy(s, "pesca", mi, shop), "", "consumível de novo")
	var sm: Dictionary = Shop.status(s, "pesca", mi, shop)
	eq(sm["stock"], 4, "estoque x4")
	eq(sm["action"], "buy", "consumível sempre pode comprar mais")
	eq(Shop.buy(s, "pesca", vr, shop), "", "mecânica comprada")
	eq(Shop.buy(s, "pesca", vr, shop), "ja_tem", "mecânica não compra duas vezes")
	var sv: Dictionary = Shop.status(s, "pesca", vr, shop)
	ok(sv["owned"] and sv["action"] == "owned" and not sv["equipped"], "mecânica: comprada, sem equipar")
	eq(Shop.toggle_equip(s, "pesca", vr), "nada", "mecânica não tem espaço para equipar")
	eq(Shop.buy(s, "pesca", pt, shop), "", "visual comprado")
	ok(Shop.status(s, "pesca", pt, shop)["equipped"], "visual comprado já vem equipado")
	eq(Shop.toggle_equip(s, "pesca", pt), "", "tirar o visual")
	ok(not Shop.status(s, "pesca", pt, shop)["equipped"], "visual guardado")
	eq(Shop.toggle_equip(s, "pesca", pt), "", "equipar de novo")
	eq(s.mg_prog("pesca")["equip"].get("skin", ""), "boia_patinho", "equip salvo no slot skin")
	eq(s.mg_tickets("pesca"), 40 - 4 - 4 - 14 - 12, "fichas gastas certinho")
	var sh2: Array = MG.shop("sobrevivente")
	s.mg_prog("sobrevivente")["tickets"] = 100
	eq(Shop.buy(s, "sobrevivente", Shop.find_item(sh2, "heroi_vaca"), sh2), "", "herói comprado")
	eq(s.mg_prog("sobrevivente")["equip"].get("heroi", ""), "heroi_vaca", "herói equipado no slot heroi")
	eq(Shop.buy(s, "sobrevivente", {}, sh2), "nada", "item vazio")


func test_loja_upgrade() -> void:
	var s: = fresh()
	var shop: Array = MG.shop("sobrevivente") + [LOJA_UP]
	var st0: Dictionary = Shop.status(s, "sobrevivente", LOJA_UP, shop)
	eq(st0["tab"], "sempre", "upgrade na aba Para sempre")
	eq([st0["level"], st0["max"], st0["price"], st0["action"]], [0, 3, 2, "upgrade"], "nível 0/3, preço 2")
	eq(Shop.changes(s, "sobrevivente", LOJA_UP)[0], ["Nível", "0/3", "1/3"], "o que muda: nível 0 -> 1")
	eq(Shop.changes(s, "sobrevivente", LOJA_UP)[1], ["Efeito", "nada ainda", "+5% de algo"], "o que muda: efeito")
	s.mg_prog("sobrevivente")["tickets"] = 9
	eq(Shop.buy(s, "sobrevivente", LOJA_UP, shop), "", "nível 1")
	eq(Shop.buy(s, "sobrevivente", LOJA_UP, shop), "", "nível 2")
	eq(Shop.level_of(s, "sobrevivente", "up_teste"), 2, "meta.up guarda o nível")
	eq(s.mg_tickets("sobrevivente"), 4, "2 + 3 fichas gastas")
	eq(Shop.changes(s, "sobrevivente", LOJA_UP)[1], ["Efeito", "+10% de algo", "+15% de algo"], "efeito antes -> depois")
	eq(Shop.buy(s, "sobrevivente", LOJA_UP, shop), "sem_fichas", "nível 3 custa 5")
	s.mg_prog("sobrevivente")["tickets"] = 5
	eq(Shop.buy(s, "sobrevivente", LOJA_UP, shop), "", "nível 3")
	eq(Shop.status(s, "sobrevivente", LOJA_UP, shop)["action"], "max", "no máximo")
	eq(Shop.buy(s, "sobrevivente", LOJA_UP, shop), "maximo", "não passa do máximo")
	eq(s.mg_tickets("sobrevivente"), 0, "fichas zeradas")
	ok(not "up_teste" in s.mg_prog("sobrevivente")["unlocked"], "upgrade não vai para unlocked")
	var t: RefCounted = State.new()
	ok(t.from_dict(JSON.parse_string(JSON.stringify(s.to_dict()))), "save carrega")
	eq(Shop.level_of(t, "sobrevivente", "up_teste"), 3, "nível do upgrade sobrevive ao save")


func test_loja_bloqueio() -> void:
	var s: = fresh()
	var base: = {"id": "base", "name": "Base", "kind": "perm", "price": 1}
	var trava: = {"id": "trava", "name": "Trava", "kind": "perm", "price": 1, "needs": "base"}
	var pim: = {"id": "pim", "name": "Pim", "kind": "boost", "price": 1, "pimenta": 2}
	var shop: = [base, trava, pim]
	s.mg_prog("pesca")["tickets"] = 10
	var st1: Dictionary = Shop.status(s, "pesca", trava, shop)
	ok(st1["locked"], "precisa da Base")
	eq(st1["lock_text"], "Precisa de Base", "texto da trava")
	eq(Shop.buy(s, "pesca", trava, shop), "bloqueado", "bloqueado não compra")
	eq(s.mg_tickets("pesca"), 10, "nada gasto")
	eq(Shop.buy(s, "pesca", base, shop), "", "compra a Base")
	ok(not Shop.status(s, "pesca", trava, shop)["locked"], "destravou")
	eq(Shop.buy(s, "pesca", trava, shop), "", "compra a Trava")
	ok(Shop.status(s, "pesca", pim, shop)["locked"], "precisa da Pimenta 2")
	s.mg_prog("pesca")["meta"]["pimenta_max"] = 2
	ok(not Shop.status(s, "pesca", pim, shop)["locked"], "Pimenta 2 aberta destrava")


# ---------------------------------------------------------------- progressão (Fase 6)

const Prog = preload("res://scripts/minigames/prog.gd")
const PROG_ROSTER7: = [
	{"id": "h1", "name": "Um", "rarity": "comum", "lock": {}, "base": {"hp": 100.0}, "growth": {"hp": 10.0},
		"powers": {5: {"id": "p5", "name": "P5", "desc": "."}, 10: {"id": "p10", "name": "P10", "desc": "."}}},
	{"id": "h2", "name": "Dois", "rarity": "comum", "lock": {"lvl": 3}, "base": {"hp": 90.0}, "growth": {"hp": 9.0}},
	{"id": "h3", "name": "Três", "rarity": "raro", "lock": {"lvl": 5}, "base": {"hp": 80.0}, "growth": {"hp": 8.0}},
	{"id": "h4", "name": "Quatro", "rarity": "raro", "lock": {"pimenta": 2}, "base": {"hp": 80.0}, "growth": {"hp": 8.0}},
	{"id": "h5", "name": "Cinco", "rarity": "raro", "lock": {"boss": "rei"}, "base": {"hp": 80.0}, "growth": {"hp": 8.0}},
	{"id": "h6", "name": "Seis", "rarity": "epico", "lock": {"lvl": 12, "col": 3}, "base": {"hp": 70.0}, "growth": {"hp": 7.0}},
	{"id": "h7", "name": "Sete", "rarity": "epico", "lock": {"lvl": 20}, "base": {"hp": 70.0}, "growth": {"hp": 7.0}},
]


func test_prog_xp_niveis() -> void:
	eq(Prog.level_of(0), 1, "começa no nível 1")
	eq(Prog.xp_total(1), 0, "nível 1 = 0 XP")
	for l in range(1, 30):
		ok(Prog.xp_need(l) > 0, "nível %d tem custo" % l)
		ok(Prog.xp_need(l + 1) >= Prog.xp_need(l) or l + 1 == 30, "curva não desce (%d)" % l)
		eq(Prog.level_of(Prog.xp_total(l + 1)), l + 1, "xp_total(%d) chega no nível" % (l + 1))
		eq(Prog.level_of(Prog.xp_total(l + 1) - 1), l, "um XP a menos fica no %d" % l)
	eq(Prog.xp_need(30), 0, "30 é o máximo")
	eq(Prog.level_of(999999), 30, "não passa de 30")
	eq(Prog.level_bar(Prog.xp_total(4) + 7), [7, Prog.xp_need(4)], "barra dentro do nível")
	var six_min: = Prog.match_xp(360.0, true, 0, 0)
	ok(six_min > Prog.match_xp(360.0, false, 0, 0), "vitória dá mais XP")
	ok(Prog.match_xp(360.0, true, 3, 2) > six_min, "Pimenta e chefes dão mais XP")
	ok(float(six_min) / Prog.xp_need(1) > 0.3, "partida de 6 min passa de 1/3 do 1º nível")
	ok(float(six_min) / Prog.xp_need(20) < 0.15, "e bem menos que isso lá no nível 20")
	eq([Prog.slots(1), Prog.slots(5), Prog.slots(6), Prog.slots(12), Prog.slots(30)], [1, 1, 2, 3, 3], "espaços de equipamento abrem em 1, 6, 12")
	var s: = fresh()
	var r: Dictionary = s.mg_add_xp("pesca", Prog.xp_total(3) + 5)
	eq([r["plv_from"], r["plv_to"]], [1, 3], "mg_add_xp sobe 2 níveis")
	eq(s.mg_plv("pesca"), 3, "plv guardado")


func test_prog_trilha() -> void:
	# a Pescaria ganhou ROSTER/GEAR na Fase 6 (onda 1): aqui ela volta a ser o
	# jogo "genérico" (mascote + equipamentos comuns) para testar a Trilha padrão
	Prog.override_roster["pesca"] = [Prog.DEFAULT_HERO]
	Prog.override_gear["pesca"] = []
	var tr: Array = Prog.trail("pesca")
	eq(tr.size(), 30, "30 níveis na Trilha")
	for l in range(2, 31):
		ok(String(tr[l - 1].get("kind", "")) in ["fichas", "bau", "cartas", "equip", "visual"], "nível %d tem recompensa conhecida" % l)
	eq(tr[9], {"kind": "bau", "tier": "epico"}, "nível 10 dá baú épico")
	eq(String(tr[29]["kind"]), "visual", "nível 30 dá o Pedestal de Ouro")
	eq(tr[1], {"kind": "equip", "gear": "gear_trevo"}, "Trevo aparece no nível da trava dele")
	var ts: Array = Prog.trail("sobrevivente")
	eq(ts[2], {"kind": "cartas", "hero": "heroi_vaca", "n": 6}, "Vaca-Tanque aparece no nível 3")
	var s: = fresh()
	eq(s.mg_trail_pending("pesca"), [], "nada pendente no nível 1")
	s.mg_add_xp("pesca", Prog.xp_total(5))
	eq(s.mg_trail_pending("pesca"), [2, 3, 4, 5], "níveis 2 a 5 pendentes")
	var t0: int = s.mg_tickets("pesca")
	eq(String(s.mg_trail_claim("pesca", 2)["kind"]), "equip", "pega o equipamento")
	eq(s.mg_gear_lv("pesca", "gear_trevo"), 1, "Trevo nível 1 ganho")
	ok("gear_trevo" in s.mg_gear_eq("pesca"), "e já equipado no espaço livre")
	eq(s.mg_trail_claim("pesca", 2), {}, "não pega duas vezes")
	eq(s.mg_trail_claim("pesca", 9), {}, "não pega nível não alcançado")
	s.mg_trail_claim("pesca", 3)
	eq((s.mg_p6("pesca")["chests"] as Array).size(), 1, "baú da Trilha guardado")
	s.mg_trail_claim("pesca", 4)
	eq(s.mg_gear_lv("pesca", "gear_lupa"), 1, "Lupa do nível 4")
	s.mg_add_xp("pesca", Prog.xp_total(6) - s.mg_xp("pesca"))
	s.mg_trail_claim("pesca", 6)
	eq(s.mg_tickets("pesca"), t0 + int(tr[5]["n"]), "fichas da Trilha")
	var t: RefCounted = State.new()
	ok(t.from_dict(JSON.parse_string(JSON.stringify(s.to_dict()))), "save carrega")
	eq(t.mg_trail_pending("pesca"), [5], "trilha recebida sobrevive ao save")
	eq(t.mg_plv("pesca"), 6, "nível sobrevive ao save")
	Prog.override_roster.erase("pesca")
	Prog.override_gear.erase("pesca")
	eq(t.mg_gear_eq("pesca"), ["gear_trevo"], "equipados sobrevivem ao save (Lupa ficou guardada: 1 espaço até o nível 6)")


func test_prog_baus_e_cartas() -> void:
	eq(Prog.chest_tier(false, 0, 0), "comum", "derrota = comum")
	eq(Prog.chest_tier(true, 1, 0), "raro", "vitória com chefe = raro")
	eq(Prog.chest_tier(true, 2, 3), "epico", "vitória, chefes e Pimenta = épico")
	Prog.override_roster["pesca"] = PROG_ROSTER7
	var s: = fresh()
	var m: Dictionary = s.mg_p6("pesca")
	for tier: String in ["comum", "raro", "epico"]:
		var c: Dictionary = Prog.roll_chest("pesca", m, tier, 7, s.mg_lock_ctx("pesca"))
		var n: = 0
		for k: String in c["cards"]:
			n += int(c["cards"][k])
			ok(k == "h1" or k == "h2", "%s: cartas só do liberado ou do próximo (%s)" % [tier, k])
		ok(n >= 1, "%s: tem cartas" % tier)
		ok(int(c["fichas"]) >= int(Prog.CHEST[tier]["fichas"][0]), "%s: tem fichas" % tier)
	eq(Prog.roll_chest("pesca", m, "raro", 99, {}), Prog.roll_chest("pesca", m, "raro", 99, {}), "mesma semente, mesmo baú")
	var t0: int = s.mg_tickets("pesca")
	s.mg_chest_add("pesca", "epico", "teste")
	var got: Dictionary = s.mg_chest_open("pesca")
	eq(s.mg_tickets("pesca"), t0 + int(got["fichas"]) + int(got["fichas_extra"]), "fichas do baú somadas")
	ok(s.mg_hero_cards("pesca", "h1") > 0 or s.mg_hero_cards("pesca", "h2") > 0, "cartas entraram")
	eq(s.mg_chest_open("pesca"), {}, "fila vazia")
	for i in 14:
		s.mg_chest_add("pesca", "comum")
	eq((s.mg_p6("pesca")["chests"] as Array).size(), 12, "fila de baús limitada a 12")
	# herói no máximo troca carta por ficha
	m["heroes"]["h1"] = {"lv": 10, "cards": 0}
	var t1: int = s.mg_tickets("pesca")
	eq(s.mg_cards_add("pesca", {"h1": 10}), 5, "10 cartas sobrando = 5 fichas")
	eq(s.mg_tickets("pesca"), t1 + 5, "fichas creditadas")
	# jogo sem ROSTER: herói-padrão genérico, sem quebrar
	Prog.override_roster.erase("pesca")
	var s2: = fresh()
	eq(Prog.roster("cercadinho")[0]["id"], "mascote", "sem ROSTER usa o mascote")
	s2.mg_chest_add("cercadinho", "raro")
	var g2: Dictionary = s2.mg_chest_open("cercadinho")
	ok(int(g2["cards"].get("mascote", 0)) > 0, "baú dá cartas do mascote")
	eq(s2.mg_hero_sel("cercadinho"), "mascote", "mascote escolhido")


func test_prog_custos_e_subir() -> void:
	eq(Prog.UP_CARDS, [2, 4, 8, 12, 20, 30, 50, 80, 120], "cartas para subir")
	eq(Prog.up_cost(1), {"cards": 2, "fichas": Prog.UP_FICHAS[0]}, "1 -> 2")
	eq(Prog.up_cost(10), {}, "10 é o máximo")
	var f: = 0
	for i in 9:
		ok(i == 0 or int(Prog.UP_FICHAS[i]) > f, "fichas crescentes")
		f = int(Prog.UP_FICHAS[i])
	var h: Dictionary = Prog.hero_def("sobrevivente", "espantalho")
	eq(Prog.hero_stats(h, 1)["hp"], 100.0, "vida base")
	eq(Prog.hero_stats(h, 4)["hp"], 124.0, "vida cresce 8 por nível")
	eq(Prog.look_stage(2), 0, "visual muda só no 3")
	eq([Prog.look_stage(3), Prog.look_stage(5), Prog.look_stage(7), Prog.look_stage(10)], [1, 2, 3, 4], "visuais 3, 5, 7, 10")
	eq(Prog.hero_powers(h, 4)[0]["on"], false, "poder do 5 trancado no 4")
	eq(Prog.hero_powers(h, 5)[0]["on"], true, "poder do 5 liberado")
	var s: = fresh()
	var id: = "sobrevivente"
	eq(s.mg_hero_lv(id, "espantalho"), 1, "o primeiro herói começa no nível 1")
	eq(s.mg_hero_up(id, "espantalho"), "sem_cartas", "sem cartas")
	s.mg_cards_add(id, {"espantalho": 5})
	eq(s.mg_hero_up(id, "espantalho"), "sem_fichas", "sem fichas")
	s.mg_prog(id)["tickets"] = 10
	eq(s.mg_hero_up(id, "espantalho"), "", "sobe")
	eq([s.mg_hero_lv(id, "espantalho"), s.mg_hero_cards(id, "espantalho"), s.mg_tickets(id)], [2, 3, 10 - Prog.UP_FICHAS[0]], "nível 2, cartas e fichas gastas")
	eq(s.mg_hero_up(id, "heroi_vaca"), "bloqueado", "trancado não sobe")
	var info: Dictionary = s.mg_hero_info(id, "espantalho")
	eq(info["next_stats"]["hp"], 116.0, "próximo nível mostrado")
	s.mg_p6(id)["heroes"]["espantalho"]["lv"] = 10
	eq(s.mg_hero_up(id, "espantalho"), "maximo", "não passa do 10")


func test_prog_travas() -> void:
	Prog.override_roster["pesca"] = PROG_ROSTER7
	var s: = fresh()
	var id: = "pesca"
	eq(s.mg_heroes_refresh(id), [], "nada liberado no começo")
	var miss: Array = Prog.lock_missing({"lvl": 12, "col": 3}, s.mg_lock_ctx(id), id)
	eq(miss, ["Nível 12 do jogador", "Junte 3 peças da coleção"], "o que falta, em frases")
	eq(Prog.lock_missing({"boss": "rei"}, {}, id), ["Vença o chefe Rei"], "chefe sem nome declarado")
	eq(Prog.boss_name("sobrevivente", "corvo_rei"), "Corvo-Rei", "nome do chefe declarado")
	s.mg_add_xp(id, Prog.xp_total(5))
	eq(s.mg_heroes_refresh(id), ["h2", "h3"], "nível 5 libera h2 e h3")
	s.mg_prog(id)["meta"]["pimenta_max"] = 2
	eq(s.mg_heroes_refresh(id), ["h4"], "Pimenta 2 libera h4")
	var run: Dictionary = s.mg_run_new(id)
	s.mg_run_finish(id, {"win": true, "rewards": {}, "score": 10, "level": 1, "time": 200.0, "bosses": ["rei"]}, false, run)
	eq(int(s.mg_p6(id)["bosses"].get("rei", 0)), 1, "chefe vencido guardado")
	ok(s.mg_hero_lv(id, "h5") >= 1, "vencer o chefe libera h5")
	eq(s.mg_hero_info(id, "h7")["missing"], ["Nível 20 do jogador"], "h7 ainda falta o nível")
	eq(s.mg_hero_select(id, "h7"), "bloqueado", "não escolhe trancado")
	eq(s.mg_hero_select(id, "h3"), "", "escolhe liberado")
	eq(s.mg_hero_sel(id), "h3", "escolhido")
	Prog.override_roster.erase(id)


func test_prog_migracao() -> void:
	var s: = fresh()
	var p: Dictionary = s.mg_prog("sobrevivente")
	p["unlocked"] = ["heroi_vaca", "heroi_pato", "perm_vida"]
	p["equip"] = {"heroi": "heroi_pato"}
	p["meta"] = {"up": {"up_bolso": 2}, "migrated5": true}
	var raw: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var t: RefCounted = State.new()
	ok(t.from_dict(raw), "save antigo carrega")
	eq(t.mg_hero_lv("sobrevivente", "heroi_vaca"), 1, "Vaca-Tanque comprada vira herói nível 1")
	eq(t.mg_hero_lv("sobrevivente", "heroi_pato"), 1, "Pato-Ninja comprado vira herói nível 1 (mesmo com trava)")
	eq(t.mg_hero_lv("sobrevivente", "espantalho"), 1, "Espantalho grátis")
	eq(t.mg_hero_sel("sobrevivente"), "heroi_pato", "herói equipado vira o escolhido")
	eq(t.mg_up_level("sobrevivente", "up_bolso"), 2, "melhorias continuam")
	ok("perm_vida" in t.mg_prog("sobrevivente")["unlocked"], "compras para sempre continuam")
	eq(t.mg_plv("sobrevivente"), 1, "nível do jogador começa em 1")
	ok(bool(t.mg_p6("sobrevivente")["migrated6"]), "migração marcada")
	# loja antiga ainda vende o herói: comprar libera na tela de Heróis
	var u: = fresh()
	u.mg_prog("sobrevivente")["tickets"] = 50
	eq(u.mg_shop_buy("sobrevivente", "heroi_vaca"), "", "compra a Vaca na loja")
	eq(u.mg_hero_lv("sobrevivente", "heroi_vaca"), 1, "Vaca liberada")
	eq(u.mg_hero_sel("sobrevivente"), "heroi_vaca", "e escolhida")
	eq(u.mg_hero_select("sobrevivente", "espantalho"), "", "volta para o Espantalho")
	ok(not u.mg_prog("sobrevivente")["equip"].has("heroi"), "slot antigo limpo para o herói grátis")


func test_prog_equip() -> void:
	var s: = fresh()
	var id: = "sobrevivente"
	eq(s.mg_gear_buy(id, "gear_botas"), "bloqueado", "Botas precisam do nível 3")
	eq(s.mg_gear_info(id, "gear_botas")["missing"], ["Nível 3 do jogador"], "o que falta")
	eq(s.mg_gear_buy(id, "gear_chapeu"), "sem_fichas", "sem fichas")
	s.mg_prog(id)["tickets"] = 200
	eq(s.mg_gear_buy(id, "gear_chapeu"), "", "compra nível 1")
	eq(s.mg_gear_eq(id), ["gear_chapeu"], "primeiro já entra no espaço")
	for i in 4:
		eq(s.mg_gear_buy(id, "gear_chapeu"), "", "sobe nível %d" % (i + 2))
	eq(s.mg_gear_lv(id, "gear_chapeu"), 5, "nível 5")
	eq(s.mg_gear_buy(id, "gear_chapeu"), "maximo", "não passa do 5")
	eq(200 - s.mg_tickets(id), 5 + 10 + 18 + 30 + 45, "preços somados")
	s.mg_add_xp(id, Prog.xp_total(12))
	eq(s.mg_gear_buy(id, "gear_botas"), "", "Botas liberadas")
	eq(s.mg_gear_eq(id), ["gear_chapeu", "gear_botas"], "2º espaço livre no nível 12")
	eq(s.mg_gear_buy(id, "gear_trevo"), "", "Trevo")
	eq(s.mg_gear_eq(id).size(), 3, "3 espaços")
	s.mg_prog(id)["meta"]["pimenta_max"] = 1
	eq(s.mg_gear_buy(id, "gear_ima"), "", "Ímã")
	eq(s.mg_gear_equip(id, "gear_ima"), "sem_espaco", "4º não cabe")
	eq(s.mg_gear_equip(id, "gear_trevo", false), "", "tira o Trevo")
	eq(s.mg_gear_equip(id, "gear_ima"), "", "entra o Ímã")
	var run: Dictionary = s.mg_run_new(id)
	eq(run["hero"]["id"], "espantalho", "herói da partida")
	eq(run["hero"]["stats"]["hp"], 160.0, "vida 100 + chapéu nível 5 (+60)")
	eq(run["hero"]["stats"]["magnet"], 140.0, "ímã 120 + ímã nível 1 (+20)")
	eq(run["gear"], [{"id": "gear_chapeu", "level": 5}, {"id": "gear_botas", "level": 1}, {"id": "gear_ima", "level": 1}], "equipamentos na partida")
	# Trevo equipado aumenta o XP da partida
	var s2: = fresh()
	s2.mg_p6("pesca")["gear"]["gear_trevo"] = 5
	s2.mg_gear_equip("pesca", "gear_trevo")
	var r2: Dictionary = s2.mg_run_new("pesca")
	s2.mg_run_finish("pesca", {"win": true, "rewards": {}, "score": 1, "level": 1, "time": 360.0, "xp": 100}, false, r2)
	eq(int(s2.mg_last["xp"]), 130, "Trevo nível 5: +30% de XP")
	# vitrine: equipamento na aba Equipamentos, sobe e equipa pela loja
	var shop: Array = MG.shop(id)
	var it: Dictionary = Shop.find_item(shop, "gear_chapeu")
	eq(String(it["kind"]), "gear", "item da loja tipo gear")
	eq(Shop.tab_of(id, it), "equip", "aba Equipamentos")
	var st0: Dictionary = Shop.status(s2, id, it, shop)
	eq([st0["level"], st0["max"], st0["action"], st0["price"]], [0, 5, "upgrade", 5], "status do equipamento novo")
	s2.mg_prog(id)["tickets"] = 20
	eq(Shop.buy(s2, id, it, shop), "", "compra pela vitrine")
	ok(Shop.status(s2, id, it, shop)["equipped"], "equipado")
	eq(Shop.toggle_equip(s2, id, it), "", "tira pela vitrine")
	ok(not Shop.status(s2, id, it, shop)["equipped"], "desequipado")
	eq(Shop.changes(s2, id, it)[0], ["Nível", "1/5", "2/5"], "o que muda: nível")


func test_prog_fim_de_partida() -> void:
	var s: = fresh()
	var id: = "sobrevivente"
	var run: Dictionary = s.mg_run_new(id)
	eq(String(run["hero"]["id"]), "espantalho", "ctx.run.hero")
	ok(run["gear"] is Array, "ctx.run.gear")
	var t0: int = s.mg_tickets(id)
	s.mg_run_finish(id, {"win": true, "rewards": {}, "score": 50, "level": 1, "time": 360.0, "bosses": 1}, false, run)
	var last: Dictionary = s.mg_last
	eq(int(last["xp"]), Prog.match_xp(360.0, true, 0, 1), "XP calculado pela moldura")
	eq(String(last["chest_tier"]), "raro", "vitória com chefe = baú raro")
	eq(int(last["chest_idx"]), 0, "baú na fila")
	eq(s.mg_tickets(id), t0 + int(last["tickets"]), "baú não mexe nas fichas antes de abrir")
	var got: Dictionary = s.mg_chest_open(id, int(last["chest_idx"]))
	eq(String(got["tier"]), "raro", "abre o baú do fim")
	ok(int(got["fichas"]) > 0, "deu fichas")
	var run2: Dictionary = s.mg_run_new(id)
	s.mg_run_finish(id, {"win": false, "rewards": {}, "score": 0, "level": 1, "quit": true}, false, run2)
	ok(not s.mg_last.has("xp"), "desistir não dá XP nem baú")
	eq((s.mg_p6(id)["chests"] as Array).size(), 0, "fila vazia")


# n8: robô de balanço. Mostra a tabela (FARM_UNIT=prog_balanco para ver).
func test_prog_balanco() -> void:
	var rows: Array = []
	for cfg: Array in [["sobrevivente", "3 heróis (Espantalho)"], ["pesca", "7 heróis (roster de teste)"]]:
		var gid: String = cfg[0]
		if gid == "pesca":
			Prog.override_roster["pesca"] = PROG_ROSTER7
		var acc: = {}
		var seeds: = 4
		for sd in seeds:
			var s: = fresh()
			var r: Dictionary = Prog.simulate(s, gid, 260, 11 + sd)
			for k: Variant in r["plv"]:
				acc["plv%d" % int(k)] = float(acc.get("plv%d" % int(k), 0.0)) + float(r["plv"][k]) / seeds
			for k: Variant in r["heroes"]:
				acc[str(k)] = float(acc.get(str(k), 0.0)) + float(r["heroes"][k]) / seeds
		rows.append([cfg[1], acc])
		Prog.override_roster.erase("pesca")
	print("    BALANÇO (média de 4 robôs, partidas até o marco):")
	for row: Array in rows:
		var a: Dictionary = row[1]
		var parts: = []
		for k: String in ["plv5", "plv10", "plv20", "plv30"]:
			parts.append("nível %s: %s" % [k.substr(3), str(snappedf(float(a.get(k, -1)), 0.1)) if a.has(k) else "—"])
		print("      %s | %s" % [row[0], ", ".join(parts)])
		var hp: = []
		var ks: Array = a.keys()
		ks.sort()
		for k: String in ks:
			if k.contains("@") and not k.ends_with("@1"):
				hp.append("%s %s" % [k, str(snappedf(float(a[k]), 0.1))])
		print("        heróis: " + ", ".join(hp))
	var a3: Dictionary = rows[0][1]
	var a7: Dictionary = rows[1][1]
	ok(float(a3.get("plv10", 999)) >= 10.0 and float(a3.get("plv10", 999)) <= 22.0, "nível 10 do jogador em ~15 partidas (%s)" % a3.get("plv10", "nunca"))
	ok(float(a3.get("plv30", 999)) >= 110.0 and float(a3.get("plv30", 999)) <= 200.0, "nível 30 em ~150 partidas (%s)" % a3.get("plv30", "nunca"))
	ok(float(a7.get("h1@10", 999)) >= 60.0 and float(a7.get("h1@10", 999)) <= 150.0, "herói comum no 10 em ~100 partidas com 7 heróis (%s)" % a7.get("h1@10", "nunca"))


# ---------------------------------------------------------------- Pescaria (Fase 6, onda 1)

const PSC = preload("res://scripts/minigames/pesca_dados.gd")


func _psc_kit(hid: String, lv: = 1, gear: = {}, pim: = 0) -> Dictionary:
	var h: Dictionary = PSC.hero_def(hid)
	var P: GDScript = load("res://scripts/minigames/prog.gd")
	var pw: Array = []
	for p: Dictionary in P.hero_powers(h, lv):
		if p["on"]:
			pw.append(p["id"])
	return PSC.make_kit({"id": hid, "stats": P.hero_stats(h, lv), "powers": pw}, gear, pim)


func test_psc_semente() -> void:
	var k: = PSC.default_kit()
	var a: Dictionary = PSC.gen_run(4242, 1, 6, k, {"dex_n": 10})
	var b: Dictionary = PSC.gen_run(4242, 1, 6, k, {"dex_n": 10})
	eq(JSON.stringify(a), JSON.stringify(b), "mesma semente = mesma rota")
	var diff: = 0
	for sd in 8:
		if JSON.stringify(PSC.gen_run(100 + sd, 1, 6, k)) != JSON.stringify(a):
			diff += 1
	eq(diff, 8, "sementes diferentes = rotas diferentes")
	var r1: Dictionary = PSC.sim_run(a, k, 4242)
	var r2: Dictionary = PSC.sim_run(b, k, 4242)
	eq(r1["catches"].size(), r2["catches"].size(), "robô: mesma partida, mesmos peixes")
	eq(r1["win"], r2["win"], "robô: mesmo resultado")
	# duração: 5..10 min -> 5..10 pontos, o último é o chefe final
	for m in [5, 7, 10]:
		var run: Dictionary = PSC.gen_run(77, 0, m, k)
		eq(PSC.spot_count(run), m, "%d min = %d pontos" % [m, m])
		eq(String(run["spots"][-1]["boss_kind"]), "final", "último ponto é o chefe final")
		ok(String(run["spots"][-1]["boss"]) in PSC.BOSS_ORDER, "chefe final válido")
	var run10: Dictionary = PSC.gen_run(78, 5, 10, k)
	var mids: = 0
	for sp: Dictionary in run10["spots"]:
		if sp["boss_kind"] == "meio":
			mids += 1
	eq(mids, 1, "partida longa tem chefe do meio")
	# variedade: águas e eventos mudam entre partidas
	var waters: = {}
	var events: = {}
	for sd in 40:
		for sp: Dictionary in PSC.gen_run(sd * 31, 2, 8, k)["spots"]:
			waters[int(sp["water"])] = true
			events[String(sp["event"])] = true
	ok(waters.size() >= 6, "várias águas sorteadas (%d)" % waters.size())
	ok(events.has("cardume") and events.has("tempestade"), "eventos cardume e tempestade aparecem")


func test_psc_conteudo() -> void:
	eq(PSC.ROSTER.size(), 7, "7 pescadores")
	var names: = []
	var rar: = {}
	for h: Dictionary in PSC.ROSTER:
		names.append(h["name"])
		rar[h["rarity"]] = int(rar.get(h["rarity"], 0)) + 1
		ok(h["powers"].has(5) and h["powers"].has(10), "%s tem poderes 5 e 10" % h["id"])
		for st: String in ["forca", "faixa", "sorte", "reflexo", "calma"]:
			ok(h["base"].has(st), "%s tem %s" % [h["id"], st])
	eq(names, ["Pato Pescador", "Urso", "Lontra", "Garça", "Pinguim", "Gato", "Capivara"], "nomes aprovados")
	ok((PSC.ROSTER[0]["lock"] as Dictionary).is_empty(), "o 1º é grátis")
	eq(rar, {"comum": 3, "raro": 2, "epico": 2}, "raridades misturadas")
	var lock_kinds: = {}
	for h: Dictionary in PSC.ROSTER:
		for k: String in h["lock"]:
			lock_kinds[k] = true
	ok(lock_kinds.size() >= 4, "travas variadas (%s)" % str(lock_kinds.keys()))
	eq(PSC.GEAR.size(), 20, "20 equipamentos")
	var slots: = {}
	for g: Dictionary in PSC.GEAR:
		slots[g["slot"]] = int(slots.get(g["slot"], 0)) + 1
		eq((g["prices"] as Array).size(), 5, "%s: 5 preços" % g["id"])
		eq((g["effects"] as Array).size(), 5, "%s: 5 efeitos" % g["id"])
		eq((g["fx"] as Array).size(), 5, "%s: 5 valores" % g["id"])
	eq(slots, {"vara": 6, "isca": 8, "barco": 4, "molinete": 1, "rede": 1}, "6 varas, 8 iscas, 4 barcos, molinete, rede")
	eq(PSC.gear_def("barco_gelo")["lock"], {"lvl": 10}, "Quebra-Gelo trava no nível 10")
	eq(PSC.dex_total(), 45, "45 espécies")
	eq(PSC.BOSS_ORDER.size(), 7, "7 chefes")
	for b: String in ["polvo_ladrao", "enguia_eletrica", "baleia_dorminhoca"]:
		ok(not PSC.species(b).is_empty() and PSC.BOSS_NAMES.has(b), "chefe novo %s" % b)
	eq(PSC.WATERS.size(), 8, "8 águas (4 de bônus)")
	var cat: Array = MG.collection("pesca")
	eq(cat.size(), 45, "coleção com 45 peças")
	ok(cat[0]["id"] == "peixe_lambari", "ids da coleção compatíveis com a Peixedex antiga")
	ok(MG.run_mode("pesca"), "Pescaria em RUN_MODE")
	ok(MG.missions("pesca").size() >= 6, "missões da Pescaria")


func test_psc_herois_jeito() -> void:
	var pato: = _psc_kit("pato")
	var urso: = _psc_kit("urso")
	var lontra: = _psc_kit("lontra")
	var garca: = _psc_kit("garca")
	var gato: = _psc_kit("gato")
	var capi: = _psc_kit("capivara")
	var ping: = _psc_kit("pinguim")
	ok(int(pato["lines"]) > int(urso["lines"]), "Pato: linha extra")
	ok(float(urso["drag"]) > 0.0 and float(urso["gain"]) > float(pato["gain"]) and float(urso["zone"]) < float(pato["zone"]), "Urso: puxa forte, faixa menor")
	ok(float(lontra["start"]) > float(pato["start"]) and float(lontra["dive"]) < 1.0, "Lontra: mergulha junto")
	ok(float(garca["peck"]) > 0.0 and float(garca["bite"]) > float(pato["bite"]), "Garça: bica peixe raso")
	ok(float(gato["rare"]) > float(pato["rare"]) * 1.4 and int(gato["night_vision"]) == 1, "Gato: atrai raros, enxerga no escuro")
	ok(int(capi["calm"]) == 1 and float(capi["wind"]) == 0.0 and float(capi["loss"]) < float(pato["loss"]), "Capivara: linha estável")
	ok(float(ping["boat"][PSC.W_GELO]) > 0.0, "Pinguim: gelo aparece")
	# poderes 5 e 10 fazem efeito
	eq(int(_psc_kit("pato", 5)["free_escape"]), 1, "Pato 5: escape grátis")
	ok(float(_psc_kit("pato", 10)["boss_floor"]) > 0.3, "Pato 10: chefe começa no marco")
	eq(int(_psc_kit("urso", 5)["patada"]), 1, "Urso 5: patada")
	ok(float(_psc_kit("urso", 10)["boss_gain"]) > 1.2, "Urso 10: abraço")
	ok(float(_psc_kit("lontra", 5)["rare"]) > float(lontra["rare"]) * 1.5, "Lontra 5: mergulho fundo")
	ok(float(_psc_kit("lontra", 10)["treasure"]) > 0.0, "Lontra 10: tesouro")
	ok(float(_psc_kit("garca", 5)["peck_rare"]) > 0.0, "Garça 5: bica raros")
	eq(int(_psc_kit("garca", 10)["school_double"]), 1, "Garça 10: revoada")
	ok(float(_psc_kit("pinguim", 5)["grav"]) < 1.0, "Pinguim 5: escorrega")
	eq(int(_psc_kit("pinguim", 10)["ice_king"]), 1, "Pinguim 10: rei do gelo")
	ok(float(_psc_kit("gato", 5)["bite_rare"]) > 1.0, "Gato 5: ronronar")
	eq(int(_psc_kit("gato", 10)["lines"]), int(gato["lines"]) + 2, "Gato 10: sete vidas")
	ok(float(_psc_kit("capivara", 5)["timeout"]) > 1.0, "Capivara 5: zen")
	ok(float(_psc_kit("capivara", 10)["fizzle"]) > 0.0, "Capivara 10: amiga")
	# Pinguim 10: toda partida tem gelo
	for sd in 10:
		ok(int(PSC.gen_run(sd, 0, 6, _psc_kit("pinguim", 10))["spots"][1]["water"]) == PSC.W_GELO, "Rei do Gelo: ponto de gelo (%d)" % sd)
	# Garça bica: em 400 peixes comuns, ~35% vêm sem briga
	var r: = RandomNumberGenerator.new()
	r.seed = 3
	var n: = 0
	for i in 400:
		if PSC.peck(PSC.species("lambari"), garca, r):
			n += 1
	ok(n > 100 and n < 180, "bicada da Garça (%d/400)" % n)
	ok(not PSC.peck(PSC.species("lambari"), pato, r), "Pato não bica")


func test_psc_equip_efeito() -> void:
	var base: = _psc_kit("pato")
	ok(float(_psc_kit("pato", 1, {"vara_bambu": 5})["zone"]) > float(base["zone"]) * 1.2, "Vara de Bambu aumenta a faixa")
	ok(float(_psc_kit("pato", 1, {"vara_fibra": 3})["gain"]) > float(base["gain"]), "Vara de Fibra enche mais")
	eq(int(_psc_kit("pato", 1, {"vara_mestre": 3})["boss_chances"]), 4, "Vara do Mestre 3: chance extra")
	ok(float(_psc_kit("pato", 1, {"vara_arpao": 5})["finish_at"]) < 0.9, "Vara-Arpão finaliza antes")
	ok(float(_psc_kit("pato", 1, {"isca_milho": 4})["wait"]) < 0.7, "Milho: mordida mais cedo")
	ok(float(_psc_kit("pato", 1, {"isca_dourada": 2})["coin"]) > 1.2, "Isca Dourada: moedas")
	eq(int(_psc_kit("pato", 1, {"rede": 5})["net"]), 3, "Rede 5: +3 peixes no cardume")
	ok(float(_psc_kit("pato", 1, {"molinete": 1})["auto_gain"]) > 0.0, "Molinete puxa sozinho")
	# molinete na briga: com o peixe fora da faixa a barra cai menos
	var f: = PSC.species("lambari")
	var spot: = {"water": 0, "mod": "", "event": "", "ramp": 0.0}
	var drop: = func(k: Dictionary) -> float:
		var r: = RandomNumberGenerator.new()
		r.seed = 9
		var fg: Dictionary = PSC.fight_new(f, r, spot, k)
		fg["zone"]["h"] = 0.0
		for i in 30:
			PSC.fight_step(fg, false, PSC.DT, r)
		return float(fg["prog"])
	ok(float(drop.call(_psc_kit("pato", 1, {"molinete": 5}))) > float(drop.call(base)) + 0.05, "molinete segura a barra")
	# barcos mudam onde se pesca
	var count_w: = func(k: Dictionary, w: int) -> int:
		var n: = 0
		for sd in 60:
			for sp: Dictionary in PSC.gen_run(sd, 0, 8, k)["spots"]:
				if int(sp["water"]) == w and sp["boss_kind"] == "":
					n += 1
		return n
	eq(int(count_w.call(base, PSC.W_GELO)), 0, "sem Quebra-Gelo não tem gelo")
	ok(int(count_w.call(_psc_kit("pato", 1, {"barco_gelo": 3}), PSC.W_GELO)) > 20, "Quebra-Gelo libera o gelo")
	ok(int(count_w.call(_psc_kit("pato", 1, {"barco_balao": 3}), PSC.W_NUVENS)) > int(count_w.call(base, PSC.W_NUVENS)) * 3, "Balão leva às nuvens")
	ok(int(count_w.call(_psc_kit("pato", 1, {"barco_traineira": 3}), PSC.W_MAR)) > int(count_w.call(base, PSC.W_MAR)), "Traineira vai ao mar")
	# raros: Camarão
	var wr0: Dictionary = PSC.rarity_weights(spot, base)
	var wr1: Dictionary = PSC.rarity_weights(spot, _psc_kit("pato", 1, {"isca_camarao": 5}))
	ok(float(wr1["rara"]) > float(wr0["rara"]) * 1.5, "Camarão: mais raros")


func test_psc_travas() -> void:
	var k: = PSC.default_kit()
	var guia: = func(dex_n: int) -> bool:
		for sd in 120:
			var run: Dictionary = PSC.gen_run(sd, 2, 10, k, {"dex_n": dex_n})
			if run["final_boss"] == "enguia_eletrica" or run["mid_boss"] == "enguia_eletrica":
				return true
		return false
	ok(not guia.call(0), "Enguia não aparece sem a Peixedex")
	ok(not guia.call(22), "Enguia não aparece com 22 espécies")
	ok(guia.call(23), "Enguia aparece com a Peixedex pela metade")
	eq(PSC.dex_count({"lambari": {}}, {"peixe_bagre": true, "peixe_lambari": true, "xx": true}), 2, "conta espécies do dex e da coleção")
	eq(int(PSC.make_kit({"id": "pato"}, {}, 3)["lines"]), int(PSC.make_kit({"id": "pato"}, {}, 0)["lines"]) - 1, "Pimenta 3 tira uma linha")
	ok(float(PSC.make_kit({"id": "pato"}, {}, 5)["speed"]) > float(PSC.make_kit({"id": "pato"}, {}, 0)["speed"]), "Pimenta acelera os peixes")


func test_psc_chefes() -> void:
	var k: = PSC.default_kit()
	var spot: = {"water": 5, "mod": "", "event": "", "ramp": 0.5}
	var r: = RandomNumberGenerator.new()
	r.seed = 1
	# Polvo: com o peixe fora da faixa o tentáculo rouba barra
	var fg: Dictionary = PSC.fight_new(PSC.species("polvo_ladrao"), r, spot, k, "final")
	fg["prog"] = 0.6
	fg["floor"] = 0.0
	fg["zone"]["y"] = 0.0
	fg["f"]["y"] = 0.9
	fg["sp"]["tell"] = 0.01
	eq(PSC.boss_special(fg, 0.05, r), "roubo", "Polvo rouba")
	ok(float(fg["prog"]) < 0.5, "barra roubada")
	# Enguia: choque encolhe a faixa
	var fe: Dictionary = PSC.fight_new(PSC.species("enguia_eletrica"), r, spot, k, "final")
	fe["sp"]["tell"] = 0.01
	eq(PSC.boss_special(fe, 0.05, r), "choque", "Enguia dá choque")
	ok(float(fe["zone"]["h"]) < float(fe["zone"]["h0"]), "faixa encolheu")
	# Baleia: dorme e acorda
	var fb: Dictionary = PSC.fight_new(PSC.species("baleia_dorminhoca"), r, spot, k, "final")
	eq(String(fb["sp"]["state"]), "sleep", "Baleia começa dormindo")
	var woke: = false
	for i in 200:
		if PSC.boss_special(fb, 0.05, r) == "acordou":
			woke = true
			break
	ok(woke, "Baleia acorda")
	# Capivara 10: metade dos golpes falha
	var kc: = _psc_kit("capivara", 10)
	var fails: = 0
	for i in 200:
		var f2: Dictionary = PSC.fight_new(PSC.species("enguia_eletrica"), r, spot, kc, "final")
		f2["sp"]["tell"] = 0.01
		if PSC.boss_special(f2, 0.05, r) == "falhou":
			fails += 1
	ok(fails > 60 and fails < 140, "Amiga de Todos: golpes falham (%d/200)" % fails)
	# todos os chefes podem ser vencidos pelo robô
	for b: String in PSC.BOSS_ORDER:
		var wins: = 0
		for sd in 6:
			if PSC.sim_fight(PSC.species(b), sd, {"water": PSC.BOSS_HOME[b], "mod": "", "event": "", "ramp": 0.6}, k, "final")["ok"]:
				wins += 1
		ok(wins >= 2, "chefe %s vencível (%d/6)" % [b, wins])


func test_psc_partida_robo() -> void:
	var wins: = 0
	var bosses: = 0
	for sd in 12:
		var k: = _psc_kit("pato", 3)
		var run: Dictionary = PSC.gen_run(500 + sd, 0, 5, k, {"dex_n": 0})
		var res: Dictionary = PSC.sim_run(run, k, 500 + sd)
		if res["win"]:
			wins += 1
			ok(run["final_boss"] in res["bosses"], "vitória = chefe final pescado")
		bosses += (res["bosses"] as Array).size()
		ok(float(res["time"]) > 150.0 and float(res["time"]) < 700.0, "duração do robô %d s" % int(res["time"]))
	ok(wins >= 7, "robô vence a Pimenta 0 quase sempre (%d/12)" % wins)
	# Pimenta 5 com herói fraco é bem mais difícil
	var w5: = 0
	for sd in 12:
		var k5: = _psc_kit("pato", 1, {}, 5)
		if PSC.sim_run(PSC.gen_run(900 + sd, 5, 10, k5), k5, 900 + sd)["win"]:
			w5 += 1
	ok(w5 < wins, "Pimenta 5 é mais difícil (%d < %d)" % [w5, wins])
	# prêmios e estatísticas
	var cs: = [{"f": PSC.species("lambari"), "kg": 0.2, "w": 0}, {"f": PSC.species("pacu"), "kg": 5.0, "w": 7}]
	var rw: Dictionary = PSC.rewards_for(cs)
	eq(rw, {"peixe": 1, "moedas": 200}, "água das nuvens paga dobrado")
	var st: Dictionary = PSC.run_stats(cs, [], 2)
	eq(int(st["peixes"]), 2, "stats: peixes")
	eq(int(st["lendas"]), 1, "stats: lendas")
	eq(int(st["bonus"]), 1, "stats: água de bônus")
	ok(not st.has("chefes"), "chefes vem da moldura (não duplica)")


# ================================================================ Expedição (Fase 6)

const ExpSim = preload("res://scripts/minigames/expedicao_sim.gd")
const ExpG = preload("res://scripts/minigames/expedicao.gd")
const ExpD = preload("res://scripts/minigames/expedicao_dados.gd")
const ExpP = preload("res://scripts/minigames/prog.gd")


func _exp_hero(hid: String, lv: int, powers: = true) -> Dictionary:
	var def: = ExpG.hero_def(hid)
	var pw: = []
	if powers:
		for p: Dictionary in ExpP.hero_powers(def, lv):
			if p["on"]:
				pw.append(String(p["id"]))
	return {"id": hid, "name": def["name"], "level": lv, "stats": ExpP.hero_stats(def, lv), "powers": pw}


func _exp_team() -> Array:
	return [ExpSim.unit_for("galinha", 1, "Galinha"), ExpSim.unit_for("vaca", 1, "Vaca")]


# taxa de vitória do robô em n sementes
func _exp_wins(hid: String, lv: int, pim: int, n: int, powers: = true, gear: = {}) -> int:
	var w: = 0
	for s in n:
		var r: = RandomNumberGenerator.new()
		r.seed = s * 13 + 1
		var rn: = ExpSim.bot_run({"seed": s * 101 + 5, "pim": pim, "minutes": 5 + pim, "plv": 1 + lv,
			"hero": _exp_hero(hid, lv, powers), "gear": gear, "companions": _exp_team()}, r)
		if rn["won"]:
			w += 1
	return w


func test_exp_semente() -> void:
	var o: = {"seed": 4242, "pim": 2, "minutes": 7, "plv": 5, "hero": _exp_hero("galinha_paladina", 3), "companions": _exp_team()}
	var a: = ExpSim.new_run(o)
	var b: = ExpSim.new_run(o)
	eq(a["map"], b["map"], "mesma semente, mesmo mapa")
	eq([a["dungeon"], a["clima"], a["mini"], a["final"]], [b["dungeon"], b["clima"], b["mini"], b["final"]], "mesma masmorra/clima/chefes")
	var diff: = false
	for s in 6:
		var o2: = o.duplicate()
		o2["seed"] = 4242 + 1 + s
		if ExpSim.new_run(o2)["map"] != a["map"]:
			diff = true
	ok(diff, "semente diferente muda o mapa")
	var r1: = RandomNumberGenerator.new()
	r1.seed = 9
	var r2: = RandomNumberGenerator.new()
	r2.seed = 9
	var x: = ExpSim.bot_run(o, r1)
	var y: = ExpSim.bot_run(o, r2)
	eq([x["won"], x["rooms"], x["kills"], x["gold"], x["relics"], x["bosses"]], [y["won"], y["rooms"], y["kills"], y["gold"], y["relics"], y["bosses"]], "mesma semente, mesma partida inteira")
	# corrida: 2 andares, chefe do meio e chefe final; duração cresce com a Pimenta
	eq(a["map"].size(), 2, "dois andares")
	for act: Array in a["map"]:
		var last: Array = act[act.size() - 1]
		eq(String(last[0]["type"]), "chefe", "andar termina em chefe")
	eq(String(a["map"][1][a["map"][1].size() - 1][0]["boss"]), String(a["final"]), "chefe final no fim")
	ok(ExpSim.steps_for(10) > ExpSim.steps_for(5), "Pimenta alta = corrida mais longa")
	ok(ExpD.ENEMIES[a["final"]]["boss"] and ExpD.ENEMIES[a["mini"]]["boss"], "os dois chefes são chefes")


func test_exp_dificuldade() -> void:
	var rn: = ExpSim.new_run({"seed": 5, "pim": 0, "hero": _exp_hero("galinha_paladina", 1)})
	var x0: float = ExpSim.room_x(rn)
	rn["step"] = 3
	var x1: float = ExpSim.room_x(rn)
	rn["act"] = 1
	var x2: float = ExpSim.room_x(rn)
	ok(x0 < x1 and x1 < x2, "dificuldade sobe ao longo da corrida (%.2f %.2f %.2f)" % [x0, x1, x2])
	var p5: = ExpSim.new_run({"seed": 5, "pim": 5, "hero": _exp_hero("galinha_paladina", 1)})
	ok(float(p5["mods"]["e_hp"]) > float(rn["mods"]["e_hp"]) * 1.8 and float(p5["mods"]["e_atk"]) > float(rn["mods"]["e_atk"]) * 1.5, "Pimenta 5 deixa os bichos bem mais fortes")
	var w0: = _exp_wins("galinha_paladina", 1, 0, 24)
	var w5: = _exp_wins("galinha_paladina", 1, 5, 24)
	print("    expedição: Galinha nível 1 vence %d/24 na Pimenta 0 e %d/24 na Pimenta 5" % [w0, w5])
	ok(w0 >= 14, "Pimenta 0 é vencível (%d/24)" % w0)
	ok(w5 < w0 and w5 <= 8, "Pimenta 5 é bem mais difícil (%d/24)" % w5)


func test_exp_roster_gear() -> void:
	var ro: Array = ExpG.ROSTER
	eq(ro.size(), 7, "7 heróis")
	eq(ro[0]["lock"], {}, "o primeiro é grátis")
	var rar: = {}
	var locks: = {}
	var power_ids: = []
	for h: Dictionary in ro:
		rar[h["rarity"]] = int(rar.get(h["rarity"], 0)) + 1
		for k: Variant in (h["lock"] as Dictionary):
			locks[str(k)] = true
		ok((h["base"] as Dictionary).has("hp") and (h["base"] as Dictionary).has("dano"), "%s: atributos base" % h["id"])
		ok(not (h["growth"] as Dictionary).is_empty(), "%s: crescimento" % h["id"])
		var ats: = []
		for p: Dictionary in ExpP.hero_powers(h, 10):
			ats.append(int(p["at"]))
			power_ids.append(String(p["id"]))
			ok(bool(p["on"]), "%s: poder %s ligado no 10" % [h["id"], p["id"]])
		ok(not ExpP.hero_powers(h, 4)[0]["on"], "%s: poder desligado antes do 5" % h["id"])
		eq(ats, [5, 10], "%s: poderes no 5 e no 10" % h["id"])
		var s1: Dictionary = ExpP.hero_stats(h, 1)
		var s10: Dictionary = ExpP.hero_stats(h, 10)
		ok(float(s10["hp"]) > float(s1["hp"]), "%s: cresce com o nível" % h["id"])
	ok(int(rar.get("comum", 0)) == 3 and int(rar.get("raro", 0)) == 2 and int(rar.get("epico", 0)) == 2, "raridades 3/2/2 (%s)" % rar)
	for k: String in ["lvl", "boss", "pimenta", "col"]:
		ok(locks.has(k), "trava do tipo %s" % k)
	# todo poder é tratado pela simulação
	var src: = FileAccess.get_file_as_string("res://scripts/minigames/expedicao_sim.gd")
	for pid: String in power_ids:
		ok(src.contains("\"%s\"" % pid), "poder %s tem efeito no código" % pid)
	var gn: Node = ExpG.new()
	ok(gn.has_method("draw_hero") and gn.has_method("draw_shop_item"), "draw_hero e draw_shop_item")
	gn.free()
	var gear: Array = ExpG.GEAR
	eq(gear.size(), 13, "13 equipamentos")
	var locked: = 0
	var slots: = {}
	for g: Dictionary in gear:
		eq((g["prices"] as Array).size(), 5, "%s: 5 preços" % g["id"])
		eq((g["effects"] as Array).size(), 5, "%s: 5 efeitos" % g["id"])
		slots[g["slot"]] = true
		if not (g.get("lock", {}) as Dictionary).is_empty():
			locked += 1
		ok(ExpSim.WEAPON_OF.has(g["id"]) or src.contains("\"%s\"" % g["id"]), "%s tem efeito no código" % g["id"])
	ok(locked >= 6, "parte dos equipamentos tem trava (%d)" % locked)
	eq(slots.size(), 3, "armas, pergaminhos e mascotes")
	var gl: = []
	for g: Dictionary in ExpP.gear_list("expedicao"):
		gl.append(g["id"])
	for g: Dictionary in gear:
		ok(g["id"] in gl, "prog enxerga %s" % g["id"])
	eq(ExpG.BOSS_NAMES.size(), 9, "9 chefes nomeados")
	for b: String in ExpD.BOSS_ORDER:
		ok(ExpG.BOSS_NAMES.has(b), "chefe %s com nome" % b)
	ok(ExpD.RELICS.size() == 24, "24 relíquias")
	ok(ExpD.ENEMY_ORDER.size() >= 21, "inimigos antigos + novos (%d)" % ExpD.ENEMY_ORDER.size())


func test_exp_poderes() -> void:
	var tot_on: = 0
	var tot_off: = 0
	for hid: String in ["galinha_paladina", "porco_barbaro", "coruja_maga", "ovelha_curandeira"]:
		var on: = _exp_wins(hid, 10, 4, 20, true)
		var off: = _exp_wins(hid, 10, 4, 20, false)
		tot_on += on
		tot_off += off
	print("    expedição: heróis nível 10 na Pimenta 4: com poderes %d/80, sem poderes %d/80" % [tot_on, tot_off])
	ok(tot_on > tot_off + 4, "poderes ajudam de verdade (%d x %d)" % [tot_on, tot_off])
	# Bolso Fundo: a Raposa não deixa o gambá roubar
	var rn: = ExpSim.new_run({"seed": 3, "hero": _exp_hero("raposa_ladina", 10), "relics": ["cantil"]})
	var r: = RandomNumberGenerator.new()
	r.seed = 1
	ExpSim.fight(rn, [ExpSim.make_foe("gamba", 1.0, false, rn["mods"])], r)
	ok("cantil" in rn["relics"], "Bolso Fundo protege a relíquia")


func test_exp_equipamento() -> void:
	var rn: = ExpSim.new_run({"seed": 3, "hero": _exp_hero("galinha_paladina", 1), "gear": {"arma_espada": 1}})
	var d1: = float(rn["mods"]["hero_dmg"])
	rn["gear"] = {"arma_espada": 5}
	ExpSim.calc_mods(rn)
	var d5: = float(rn["mods"]["hero_dmg"])
	ok(d1 > 0.0 and d5 > d1, "espada: nível 5 bate mais que nível 1 (%.2f > %.2f)" % [d5, d1])
	rn["gear"] = {"arma_machado": 5}
	ExpSim.calc_mods(rn)
	ok(float(rn["mods"]["hero_dmg"]) < d5, "arma de outra classe ajuda menos")
	for pair: Array in [["perg_fogo", "fire"], ["perg_cura", "perg_cura"], ["perg_escudo", "shield"], ["masc_pintinho", "pintinho"], ["masc_vagalume", "vagalume"]]:
		var a: = ExpSim.new_run({"seed": 3, "hero": _exp_hero("galinha_paladina", 1), "gear": {pair[0]: 1}})
		var b: = ExpSim.new_run({"seed": 3, "hero": _exp_hero("galinha_paladina", 1), "gear": {pair[0]: 5}})
		ok(float(b["mods"][pair[1]]) > float(a["mods"][pair[1]]) and float(a["mods"][pair[1]]) > 0.0, "%s cresce com o nível" % pair[0])
	var full: = {"arma_espada": 5, "perg_fogo": 5, "masc_pintinho": 5}
	var w0: = _exp_wins("galinha_paladina", 1, 3, 24)
	var w1: = _exp_wins("galinha_paladina", 1, 3, 24, true, full)
	print("    expedição: Galinha nível 1, Pimenta 3: sem equipamento %d/24, com equipamento 5 %d/24" % [w0, w1])
	ok(w1 > w0 + 3, "equipamento muda o jogo (%d x %d)" % [w1, w0])


func test_exp_travas() -> void:
	var cor: = ExpG.hero_def("coruja_maga")
	eq(cor["lock"], {"boss": "conde"}, "Coruja abre vencendo o Conde Corvão")
	ok(not ExpP.lock_missing(cor["lock"], {"bosses": {}}, "expedicao").is_empty(), "Coruja trancada sem o Conde")
	ok(ExpP.lock_missing(cor["lock"], {"bosses": {"conde": 1}}, "expedicao").is_empty(), "Coruja livre depois do Conde")
	ok(not 3 in ExpSim.dungeons_open(19), "Castelo das Nuvens fechado antes do nível 20")
	ok(3 in ExpSim.dungeons_open(20), "Castelo das Nuvens abre no nível 20")
	var any_c: = false
	for s in 40:
		if ExpSim.pick_dungeon(s, 20) == 3:
			any_c = true
		ok(ExpSim.pick_dungeon(s, 5) != 3, "masmorra trancada não sai")
	ok(any_c, "Castelo aparece no nível 20")
	# relíquias do castelo só caem lá
	var rn: = ExpSim.new_run({"seed": 1, "dungeon": 0, "hero": _exp_hero("galinha_paladina", 1)})
	ok(not "harpa" in ExpSim.relic_pool(rn), "Harpa não cai fora do castelo")


func test_exp_bichos_novos() -> void:
	var seen: = {}
	for kind: String in ["cogumelo", "abelha", "tatu_bomba", "gamba", "tartaruga", "vespa", "pavao", "cabra", "nuvem", "lesma"]:
		ok(ExpD.ENEMIES.has(kind) and String(ExpD.ENEMIES[kind].get("ai", "")) != "", "%s tem comportamento" % kind)
		seen[ExpD.ENEMIES[kind]["ai"]] = true
	ok(seen.size() >= 10, "10 comportamentos diferentes")
	for b: String in ["rainha_aranha", "dragao_lama", "lich_corvo"]:
		ok(ExpD.ENEMIES[b]["boss"], "%s é chefe" % b)
	# invocador
	var rn: = ExpSim.new_run({"seed": 3, "hero": _exp_hero("vaca_guardia", 1)})
	var r: = RandomNumberGenerator.new()
	r.seed = 2
	var q: = ExpSim.fight(rn, [ExpSim.make_foe("cogumelo", 2.0, false, rn["mods"]), ExpSim.make_foe("tartaruga", 2.0, false, rn["mods"])], r)
	var sum: = false
	for ev: Dictionary in q:
		if ev["type"] == "summon":
			sum = true
	ok(sum, "Cogumelo invoca esporos")
	# ladrão: rouba, foge se demorar e devolve se cair antes
	rn = ExpSim.new_run({"seed": 3, "hero": _exp_hero("vaca_guardia", 1), "relics": ["cantil"]})
	r.seed = 4
	var gb: = ExpSim.make_foe("gamba", 1.0, false, rn["mods"])
	gb["hp"] = 9999
	gb["max"] = 9999
	q = ExpSim.fight(rn, [gb], r)
	var stole: = false
	for ev: Dictionary in q:
		if String(ev.get("text", "")).contains("roubou"):
			stole = true
	ok(stole, "Gambá rouba relíquia")
	ok(not "cantil" in rn["relics"] and "cantil" in rn["lost"], "gambá que foge leva a relíquia")
	rn = ExpSim.new_run({"seed": 3, "hero": _exp_hero("vaca_guardia", 1), "relics": ["cantil"]})
	var g2: = ExpSim.make_foe("gamba", 1.0, false, rn["mods"])
	g2["stolen"] = "cantil"
	(rn["relics"] as Array).erase("cantil")
	rn["held"].append("cantil")
	ExpSim._foe_down({"rn": rn, "team": rn["team"], "foes": [g2], "m": rn["mods"], "out": [], "r": r, "sh": 0, "rnd": 1}, 0)
	ok("cantil" in rn["relics"] and int(rn["stats"]["gamba"]) == 1, "relíquia volta quando o gambá cai")
	# bomba: explode se não cair a tempo
	rn = ExpSim.new_run({"seed": 3, "hero": _exp_hero("ovelha_curandeira", 1)})
	r.seed = 5
	var hp0: = int(rn["team"][0]["hp"])
	var tatu: = ExpSim.make_foe("tatu_bomba", 4.0, false, rn["mods"])
	tatu["hp"] = 9999
	tatu["max"] = 9999
	q = ExpSim.fight(rn, [tatu], r)
	var boom: = false
	for ev: Dictionary in q:
		if String(ev.get("text", "")).contains("explodiu"):
			boom = true
	ok(boom, "Tatu-Bomba explode")
	ok(int(rn["team"][0]["hp"]) < hp0, "explosão machuca")


func test_exp_colecao_missoes() -> void:
	var col: Array = ExpG.collection()
	var ids: = {}
	for c: Dictionary in col:
		ids[c["id"]] = true
	eq(ids.size(), col.size(), "coleção sem repetidos")
	eq(col.size(), 24 + ExpD.ENEMY_ORDER.size() + 9, "relíquias + bichos + chefes")
	for k: String in ["reliquia_harpa", "bicho_gamba", "chefe_lich_corvo"]:
		ok(ids.has(k), "coleção tem %s" % k)
	var r: = RandomNumberGenerator.new()
	r.seed = 3
	var rn: = ExpSim.bot_run({"seed": 77, "hero": _exp_hero("porco_barbaro", 10), "companions": _exp_team()}, r)
	for c: String in rn["col"]:
		ok(ids.has(c), "peça ganha %s existe" % c)
	for ms: Dictionary in ExpG.missions():
		ok(String(ms["stat"]) in ["chefes", "vitorias", "partidas"] or (rn["stats"] as Dictionary).has(ms["stat"]), "missão %s tem estatística" % ms["id"])
	if rn["won"]:
		ok(String(rn["final"]) in rn["bosses"], "vitória = chefe final derrubado")
	var res: = ExpSim.run_result(rn)
	ok(res.has("rewards") and res.has("score") and res.has("stars"), "resultado completo")


# ---------------------------------------------------------------- Feira do Combo (Fase 6, prefixo cmb)

const CMB = preload("res://scripts/minigames/combo.gd")
const CMBF = preload("res://scripts/minigames/combo_fases.gd")
const CMB_STAGE: = {"kind": "board", "k": 5, "pragas": {"corvo": 4, "caixote": 2}, "gelo": 6, "cadeado": 3,
	"meta": {"tomate": 20, "corvo": 4}, "moves": 20}


func _cmb_hero(hid: String, lv: int) -> Dictionary:
	var h: = Prog.hero_def("combo", hid)
	var pw: = []
	for p: Dictionary in Prog.hero_powers(h, lv):
		if p["on"]:
			pw.append(p["id"])
	return {"id": hid, "level": lv, "stats": Prog.hero_stats(h, lv), "powers": pw}


func _cmb_specials(b: RefCounted) -> int:
	var n: = 0
	for i in 64:
		if b.s[i] != CMB.S_NONE:
			n += 1
	return n


func test_cmb_semente_partida() -> void:
	ok(CMB.RUN_MODE and MG.run_mode("combo"), "combo é RUN_MODE")
	var a: Dictionary = CMBF.make_run(4242, 1, 6)
	var b: Dictionary = CMBF.make_run(4242, 1, 6)
	eq(JSON.stringify(a), JSON.stringify(b), "mesma semente = mesma partida")
	var differ: = false
	for sd in [1, 2, 3, 4, 5]:
		if JSON.stringify(CMBF.make_run(sd, 1, 6)["stages"]) != JSON.stringify(a["stages"]):
			differ = true
	ok(differ, "sementes diferentes sorteiam partidas diferentes")
	eq((CMBF.make_run(9, 0, 5)["stages"] as Array).size(), 6, "5 minutos: 4 tabuleiros + 2 chefes")
	eq((CMBF.make_run(9, 0, 10)["stages"] as Array).size(), 8, "10 minutos: 6 tabuleiros + 2 chefes")
	var st: Array = a["stages"]
	eq(String(st[-1]["kind"]), "boss", "termina no chefe")
	ok(bool(st[-1]["final"]), "último chefe é o final")
	var mids: = 0
	for s: Dictionary in st.slice(0, st.size() - 1):
		if String(s["kind"]) == "boss":
			mids += 1
			ok(String(s["boss"]) in CMBF.MID_BOSSES, "chefe do meio vem da lista")
	eq(mids, 1, "um chefe intermediário")
	ok(String(a["mid"]) != String(a["final"]), "chefes diferentes no meio e no fim")
	# dificuldade: Pimenta sobe a vida do chefe e tira corações
	var p0: Dictionary = CMBF.make_run(77, 0, 5)
	var p5: Dictionary = CMBF.make_run(77, 5, 5)
	ok(int(p5["stages"][-1]["meta"]["chefe"]) > int(p0["stages"][-1]["meta"]["chefe"]), "Pimenta 5: chefe com mais vida")
	ok(int(p5["stages"][0]["moves"]) < int(p0["stages"][0]["moves"]), "Pimenta 5: menos jogadas")
	eq(int(p5["hearts"]), 2, "Pimenta 5: 2 corações")
	eq(int(p0["hearts"]), 3, "Pimenta 0: 3 corações")
	# ao longo da partida as metas crescem (mesmo tema em etapa tardia pede mais)
	var r: = RandomNumberGenerator.new()
	r.seed = 1
	var e0: Dictionary = CMBF.board_stage("gelo", 0.0, 0, r, 0)
	var e1: Dictionary = CMBF.board_stage("gelo", 1.0, 0, r, 5)
	ok(int(e1["meta"]["gelo"]) > int(e0["meta"]["gelo"]), "dificuldade cresce na partida")
	# variedade: em 12 partidas aparecem vários temas e os 6 chefes
	var themes: = {}
	var bosses: = {}
	for sd in 30:
		var rr: Dictionary = CMBF.make_run(100 + sd, 3, 8)
		for s: Dictionary in rr["stages"]:
			themes[String(s["theme"])] = true
			if s.has("boss"):
				bosses[String(s["boss"])] = true
	ok(themes.size() >= 10, "temas variados (%d)" % themes.size())
	eq(bosses.size(), 6, "os 6 chefes aparecem")
	# bênçãos: oferta pela semente, sem repetir as que não empilham
	eq(CMBF.offer_for(5, 2, []), CMBF.offer_for(5, 2, []), "oferta de bênçãos pela semente")
	eq((CMBF.offer_for(5, 2, []) as Array).size(), 3, "3 bênçãos por vez")
	ok(not "carga" in CMBF.offer_for(5, 2, ["carga"]), "bênção que não empilha não volta")
	var taken: = ["carga", "galinha", "bomba4", "ouro", "menos_cor", "praga_jogada", "chefe_dano", "carga_cheia"]
	for b2: String in CMBF.offer_for(8, 1, taken):
		ok(bool(CMBF.BENCAOS[b2].get("stack", false)), "só sobram as que empilham (%s)" % b2)


func test_cmb_roster_gear() -> void:
	var ids: = []
	var rar: = {}
	var locks: = {}
	for h: Dictionary in CMB.ROSTER:
		ids.append(String(h["id"]))
		rar[h["rarity"]] = int(rar.get(h["rarity"], 0)) + 1
		for k: Variant in h["lock"]:
			locks[k] = true
		ok(h["powers"].has(5) and h["powers"].has(10), "%s: poderes no 5 e no 10" % h["id"])
		for k: String in ["carga", "forca", "jogadas"]:
			ok(h["base"].has(k), "%s: atributo %s" % [h["id"], k])
		var s1: Dictionary = Prog.hero_stats(h, 1)
		var s10: Dictionary = Prog.hero_stats(h, 10)
		ok(float(s10["carga"]) < float(s1["carga"]), "%s: barra enche mais rápido no 10" % h["id"])
	eq(ids, ["galinha", "vaca", "porco", "abelha", "coelho", "pato", "imperador"], "os 7 heróis pedidos")
	eq(rar, {"comum": 3, "raro": 3, "epico": 1}, "raridades misturadas")
	ok((CMB.ROSTER[0]["lock"] as Dictionary).is_empty(), "o 1º é grátis")
	for k: String in ["lvl", "col", "pimenta", "boss"]:
		ok(locks.has(k), "trava por %s" % k)
	eq(Prog.hero_def("combo", "imperador")["lock"], {"boss": "corvo_rei_p2"}, "Imperador: vencer o Corvo-Rei na Pimenta 2")
	eq(Prog.boss_name("combo", "corvo_rei_p2"), "Corvo-Rei na Pimenta 2", "nome da trava do Imperador")
	for b: String in ["corvo_rei", "porco", "raposa", "rato_rei", "formiga_rainha", "bode"]:
		ok(CMB.BOSS_NAMES.has(b) and CMB.BOSSES.has(b), "chefe %s declarado" % b)
	var gids: = []
	for g: Dictionary in CMB.GEAR:
		gids.append(String(g["id"]))
		eq((g["prices"] as Array).size(), 5, "%s: 5 preços" % g["id"])
		eq((g["effects"] as Array).size(), 5, "%s: 5 efeitos" % g["id"])
		var pr: Array = g["prices"]
		for i in 4:
			ok(int(pr[i + 1]) > int(pr[i]), "%s: preço sobe" % g["id"])
	ok(gids.has("gear_hex") and gids.has("gear_buracos") and gids.has("gear_girassol") and gids.has("gear_melancia"), "tabuleiros e peças novas na loja")
	eq(Prog.gear_def("combo", "gear_hex")["lock"], {"lvl": 15}, "colmeia no nível 15 do jogador")
	eq(String(Prog.gear_def("combo", "gear_hex").get("slot", "")), String(Prog.gear_def("combo", "gear_buracos").get("slot", "")), "um tabuleiro por vez")
	eq(String(Prog.trail("combo")[14].get("gear", "")), "gear_hex", "Trilha: colmeia no nível 15")
	# loja antiga continua (saves) e os visuais novos entram
	for it: String in ["galinha_bomba", "mais5", "chuva", "skin_noite", "bilhete", "visual_chapeu", "visual_doce"]:
		ok(not MG.item("combo", it).is_empty(), "loja tem %s" % it)
	# coleção e missões
	var col: Array = MG.collection("combo")
	var cids: = {}
	for c: Dictionary in col:
		cids[String(c["id"])] = true
	eq(cids.size(), col.size(), "coleção sem repetir")
	for k: String in ["bicho_lesma", "bicho_toupeira", "bicho_joaninha", "bicho_formiga", "chefe_bode", "esp_girassol"]:
		ok(cids.has(k), "coleção tem %s" % k)
	var stats: = {}
	for m: Dictionary in MG.missions("combo"):
		stats[String(m["stat"])] = true
	for k: String in ["pragas", "poderes", "especiais", "colheitas"]:
		ok(stats.has(k), "missão de %s" % k)
	eq(CMB.report_bosses(["corvo_rei", "bode"], 1), ["corvo_rei", "bode"], "Corvo-Rei na Pimenta 1")
	eq(CMB.report_bosses(["corvo_rei"], 2), ["corvo_rei_p2"], "Corvo-Rei na Pimenta 2 abre o Imperador")
	var lk: Dictionary = Prog.hero_def("combo", "imperador")["lock"]
	ok(not Prog.lock_missing(lk, {"plv": 30, "bosses": {"corvo_rei": 3}, "pim_max": 5}).is_empty(), "Corvo-Rei sem Pimenta 2 não abre")
	ok(Prog.lock_ok(lk, {"plv": 1, "bosses": {"corvo_rei_p2": 1}}), "Corvo-Rei na Pimenta 2 abre")


func test_cmb_poderes() -> void:
	var meta: = {"tomate": 30, "corvo": 4}
	for hid: String in ["galinha", "vaca", "porco", "abelha", "coelho", "pato", "imperador"]:
		var b: = CMB.make_board(CMB_STAGE, 99)
		b.record = false
		var before: = JSON.stringify(b.snap())
		var h: = _cmb_hero(hid, 1)
		CMB.hero_power(b, hid, h["powers"], int(floor(float(h["stats"]["forca"]))))
		ok(JSON.stringify(b.snap()) != before, "%s: o poder mexe no tabuleiro" % hid)
		ok(int(b.got.get("colheitas", 0)) > 0 or _cmb_specials(b) > 0, "%s: colhe ou cria especiais" % hid)
		ok(CMB.has_move(b), "%s: tabuleiro continua jogável" % hid)
	# poderes do nível 5 e 10 fazem diferença
	var g1: = CMB.make_board(CMB_STAGE, 5)
	var g2: = CMB.make_board(CMB_STAGE, 5)
	g1.record = false
	g2.record = false
	CMB.hero_power(g1, "galinha", [], 2)
	CMB.hero_power(g2, "galinha", ["ninhada", "ovo_ouro"], 2)
	ok(int(g2.got.get("colheitas", 0)) > int(g1.got.get("colheitas", 0)), "galinha: Ninhada + Ovo de Ouro colhem mais")
	var p1: = CMB.make_board(CMB_STAGE, 6)
	eq(int(CMB.hero_power(p1, "porco", [], 1)["moves"]), 0, "porco sem Barriga Cheia: sem jogadas")
	var p2: = CMB.make_board(CMB_STAGE, 6)
	eq(int(CMB.hero_power(p2, "porco", ["barriga_cheia"], 1)["moves"]), 2, "porco: Barriga Cheia dá +2 jogadas")
	var c2: = CMB.make_board(CMB_STAGE, 6)
	eq(int(CMB.hero_power(c2, "coelho", ["pulo"], 2)["moves"]), 2, "coelho: Pulo Esperto dá +2 jogadas")
	# porco come a cor que a meta pede
	var pc: = CMB.make_board({"k": 5, "meta": {"uva": 30}}, 8)
	pc.record = false
	CMB.hero_power(pc, "porco", [], 1)
	ok(int(pc.got.get("uva", 0)) >= 8, "porco come as uvas da meta (%d)" % int(pc.got.get("uva", 0)))
	# vaca: Rio de Leite tira mais vida do chefe
	var boss: = {"k": 5, "boss": "porco", "meta": {"chefe": 999}}
	var v1: = CMB.make_board(boss, 3)
	var v2: = CMB.make_board(boss, 3)
	v1.record = false
	v2.record = false
	CMB.hero_power(v1, "vaca", [], 1)
	CMB.hero_power(v2, "vaca", ["rio_leite"], 1)
	ok(int(v2.got["chefe"]) > int(v1.got["chefe"]), "vaca: Rio de Leite dobra o dano (%d > %d)" % [int(v2.got["chefe"]), int(v1.got["chefe"])])
	# pato: Dilúvio derrete todo o gelo
	var d: = CMB.make_board({"k": 5, "gelo": 20, "lodo": 3, "meta": {"gelo": 20}}, 4)
	d.record = false
	CMB.hero_power(d, "pato", ["diluvio"], 4)
	var ice: = 0
	for i in 64:
		ice += d.ice[i]
	eq(ice, 0, "pato: Dilúvio derrete todo o gelo")
	# imperador dobra os especiais; com Decreto estoura tudo
	var im: = CMB.board_from(["0 1 2 3 4 0 1 2", "1 2 3 4 0 1 2 3", "2 3 4b 0 1 2 3 4", "3 4 0 1 2 3 4 0",
		"4 0 1 2 3 4 0 1", "0 1 2 3 4 0 1h 2", "1 2 3 4 0 1 2 3", "2 3 4 0 1 2 3 4"])
	im.record = false
	CMB.hero_power(im, "imperador", [], 2)
	eq(_cmb_specials(im), 4, "imperador: 2 especiais viram 4")
	var im2: = CMB.board_from(["0 1 2 3 4 0 1 2", "1 2 3 4 0 1 2 3", "2 3 4b 0 1 2 3 4", "3 4 0 1 2 3 4 0",
		"4 0 1 2 3 4 0 1", "0 1 2 3 4 0 1h 2", "1 2 3 4 0 1 2 3", "2 3 4 0 1 2 3 4"])
	im2.record = false
	CMB.hero_power(im2, "imperador", ["decreto"], 2)
	ok(int(im2.got.get("colheitas", 0)) >= 20, "imperador: Decreto estoura os especiais")
	# abelha: transforma na cor da meta; Pote de Mel cria regadores
	var ab: = CMB.make_board({"k": 5, "meta": {"milho": 40}}, 12)
	ab.record = false
	CMB.hero_power(ab, "abelha", ["mel", "colmeia"], 6)
	ok(int(ab.got.get("milho", 0)) >= 6, "abelha: poliniza milhos para a meta (%d)" % int(ab.got.get("milho", 0)))
	# coroa (passivo do Imperador): especial tira o dobro do chefe
	var k1: = CMB.board_from(["0 1 2 3 4 0 1 2", "1 2 3 4 0 1 2 3", "2 3 4 0 1 2 3 4", "3 4 0 1 2 3 4 0",
		"4 0 1 2 3 4 0 1", "0 1 2 3 4 0 1 2", "1 2 3 4 0 1 2 3", "2h 3 2 2 1 2 3 4"])
	k1.boss = "porco"
	k1.goal = {"chefe": 999}
	k1.got = {"chefe": 0}
	var k2: RefCounted = k1.copy()
	k2.crown = true
	k1.record = false
	k2.record = false
	ok(CMB.play(k1, 56, 57, 1), "coroa: jogada vale")
	CMB.play(k2, 56, 57, 1)
	ok(int(k2.got["chefe"]) > int(k1.got["chefe"]), "coroa: especiais tiram mais vida do chefe")


func test_cmb_tabuleiros() -> void:
	# colmeia: 6 vizinhos, combina na diagonal
	var h: = CMB.board_from(["0 1 2 3 4 0 1 2", "1 2 3 4 0 1 2 3", "2 3 4 0 1 2 3 4", "3 4 0 1 2 3 4 0",
		"4 0 1 2 3 4 0 1", "0 1 2 3 4 0 1 2", "1 2 3 4 0 1 2 3", "2 3 4 0 1 2 3 4"], 5, true)
	eq(CMB.nbrs(h, 3 * 8 + 3).size(), 6, "colmeia: 6 vizinhos")
	eq(CMB.nbrs(CMB.board_from(["0 1 2 3 4 0 1 2", "1 2 3 4 0 1 2 3", "2 3 4 0 1 2 3 4", "3 4 0 1 2 3 4 0",
		"4 0 1 2 3 4 0 1", "0 1 2 3 4 0 1 2", "1 2 3 4 0 1 2 3", "2 3 4 0 1 2 3 4"]), 27).size(), 4, "quadrado: 4 vizinhos")
	# diagonal "\" a partir de (2,2): (3,2)->(4,3)? coluna par desce 0, ímpar desce 1
	var d1: = CMB.step(h, 2 * 8 + 2, 1, 1)
	eq(d1, 2 * 8 + 3, "colmeia: diagonal da coluna par")
	eq(CMB.step(h, d1, 1, 1), 3 * 8 + 4, "colmeia: diagonal da coluna ímpar")
	eq(CMB.step(h, CMB.step(h, d1, 1, 1), 1, -1), d1, "colmeia: volta pelo mesmo caminho")
	h.c[2 * 8 + 2] = 4
	h.c[2 * 8 + 3] = 4
	h.c[3 * 8 + 4] = 4
	eq(CMB.line_at(h, 2 * 8 + 3), 3, "colmeia: trio na diagonal")
	var g: Array = CMB.find_groups(h)
	ok(not g.is_empty(), "colmeia: acha o grupo diagonal")
	# um tabuleiro de verdade com hexágonos: joga até o fim sem travar
	var hs: = CMB.make_board({"k": 5, "hex": true, "meta": {"tomate": 20}}, 31)
	hs.record = false
	ok(CMB.find_groups(hs).is_empty() and CMB.has_move(hs), "colmeia nasce sem trio e com jogada")
	for k in 15:
		var mv: Array = CMB.robot_move(hs, {"tomate": 20})
		ok(not mv.is_empty() and CMB.play(hs, mv[0], mv[1]), "colmeia: jogada %d" % k)
	ok(int(hs.got.get("tomate", 0)) > 0, "colmeia: colheu")
	# buracos: nada entra, nada cai dentro
	var bb: = CMB.make_board({"k": 5, "holes": "miolo", "meta": {"tomate": 20}}, 32)
	bb.record = false
	ok(bb.hole[3 * 8 + 3] and bb.c[3 * 8 + 3] == -1, "buraco vazio")
	ok(not CMB.swap_ok(bb, 3 * 8 + 2, 3 * 8 + 3), "não troca com buraco")
	for k in 12:
		var mv: Array = CMB.robot_move(bb, {"tomate": 20})
		CMB.play(bb, mv[0], mv[1])
	var empty_hole: = true
	for xy: Array in CMBF.HOLES["miolo"]:
		var i: int = int(xy[1]) * 8 + int(xy[0])
		empty_hole = empty_hole and bb.c[i] == -1 and bb.s[i] == 0
	ok(empty_hole, "buracos continuam vazios depois de 12 jogadas")
	var full: = true
	for i in 64:
		if not bb.hole[i] and bb.o[i] == 0 and bb.c[i] < 0 and bb.s[i] == 0:
			full = false
	ok(full, "o resto do tabuleiro fica cheio")
	# opções da partida vindas do equipamento
	var rh: Dictionary = CMBF.make_run(3, 0, 5, CMB.run_opts({"gear_hex": 1}))
	ok(bool(rh["stages"][0].get("hex", false)), "Tabuleiro Colmeia: partida hexagonal")
	var rb: Dictionary = CMBF.make_run(3, 0, 5, CMB.run_opts({"gear_buracos": 2}))
	ok(String(rb["stages"][0].get("holes", "")) != "", "Tabuleiro Esburacado: buracos")
	var r0: Dictionary = CMBF.make_run(3, 0, 5)
	for k: String in r0["stages"][0]["meta"]:
		ok(int(rb["stages"][0]["meta"][k]) < int(r0["stages"][0]["meta"][k]), "esburacado: meta menor (%s)" % k)


func test_cmb_equipamentos() -> void:
	var b: = CMB.board_from(["0 1 2 3 4 0 1 2", "1 2 3 4 0 1 2 3", "2 3 4 0 1 2 3 4", "3 4 0 1 2 3 4 0",
		"4 0 1 2 3 4 0 1", "0 1 2 3 4 0 1 2", "1 2 3 4 0 1 2 3", "2 3 4 0 1 2 3 4"])
	var four: = {"runs": [{"cells": [0, 1, 2, 3], "h": true, "d": 0}], "cells": {0: true, 1: true, 2: true, 3: true}, "color": 0}
	var cross: = {"runs": [{"cells": [0, 1, 2], "h": true, "d": 0}, {"cells": [0, 8, 16], "h": false, "d": 1}], "cells": {}, "color": 0}
	eq(CMB.special_for(four, b), CMB.S_ROW, "4 em linha: regador")
	b.p_gir = 1.0
	eq(CMB.special_for(four, b), CMB.S_GIRASSOL, "Semente de Girassol: vira girassol")
	eq(CMB.special_for(cross, b), CMB.S_BOMB, "cruz: espantalho")
	b.p_mel = 1.0
	eq(CMB.special_for(cross, b), CMB.S_MELANCIA, "Melancia Explosiva: vira melancia")
	b.bomb4 = true
	eq(CMB.special_for(four, b), CMB.S_BOMB, "bênção Pólvora: 4 vira espantalho")
	# girassol limpa as diagonais, melancia 5x5
	var gb: = CMB.board_from(["0 1 2 3 4 0 1 2", "1 2 3 4 0 1 2 3", "2 3 4 0 1 2 3 4", "3 4 0 1g 2 3 4 0",
		"4 0 1 2 3 4 0 1", "0 1 2 3 4 0 1 2", "1 2 3 4 0 1 2 3", "2 3 4 0 1 2 3 4"])
	gb.record = false
	CMB.resolve(gb, [3 * 8 + 3], {}, [], [], 1)
	eq(int(gb.got["colheitas"]), 14, "girassol: X inteiro (14 casas)")
	var mb: = CMB.board_from(["0 1 2 3 4 0 1 2", "1 2 3 4 0 1 2 3", "2 3 4 0 1 2 3 4", "3 4 0 1m 2 3 4 0",
		"4 0 1 2 3 4 0 1", "0 1 2 3 4 0 1 2", "1 2 3 4 0 1 2 3", "2 3 4 0 1 2 3 4"])
	mb.record = false
	CMB.resolve(mb, [3 * 8 + 3], {}, [], [], 1)
	eq(int(mb.got["colheitas"]), 25, "melancia: 5x5")
	# números dos equipamentos
	var hero: = _cmb_hero("galinha", 1)
	eq(CMB.extra_moves(hero, {}, []), 0, "sem nada: 0 jogadas extras")
	eq(CMB.extra_moves(hero, {"gear_chapeu": 5}, ["jogadas"]), 7, "Chapéu 5 + Saco de Sementes")
	eq(CMB.start_hearts(0, {"gear_chapeu": 3}), 4, "Chapéu 3: +1 coração")
	ok(CMB.charge_need(hero, {"gear_buracos": 5}, []) < CMB.charge_need(hero, {}, []), "esburacado: barra mais rápida")
	ok(CMB.charge_need(hero, {}, ["carga"]) < CMB.charge_need(hero, {}, []), "Torcida: barra mais rápida")
	eq(CMB.start_charge({"gear_cesto": 5}, []), 0.6, "Cesto 5: barra começa em 60%")
	var sb: = CMB.stage_board(CMB_STAGE, hero, {"gear_regador": 5}, ["galinha"])
	var specials: = {}
	for i in 64:
		specials[sb.s[i]] = int(specials.get(sb.s[i], 0)) + 1
	eq(int(specials.get(CMB.S_ROW, 0)) + int(specials.get(CMB.S_COL, 0)), 3, "Regador 5: 3 regadores")
	eq(int(specials.get(CMB.S_BOMB, 0)), 1, "Regador 5: e um espantalho")
	eq(int(specials.get(CMB.S_GALINHA, 0)), 1, "Ninho Explosivo: galinha-bomba")
	# Espantalho de Guarda: vassourada numa praga
	var gs: = CMB.make_board({"k": 5, "pragas": {"corvo": 2}, "meta": {"corvo": 2}}, 7)
	gs.record = false
	ok(CMB.guard_sweep(gs) >= 0 and int(gs.got.get("corvo", 0)) == 1, "vassourada espanta um corvo")


func test_cmb_pragas_chefes() -> void:
	var rows: = ["0 1 2 3 4 0 1 2", "1 2 3 4 0 1 2 3", "2 3 S 0 1 2 3 4", "3 4 0 1 2 3 4 0",
		"4 0 1 2 M 4 0 1", "0 1 2 3 4 0 1 2", "1 F 3 4 0 1 2 3", "2 3 4 0 1 2 3 4"]
	var b: = CMB.board_from(rows)
	b.record = false
	b.goal = {"tomate": 10}
	b.got = {"tomate": 5}
	b.hit = {}
	b.turn = 1
	CMB.pests_act(b)
	var lodo: = 0
	for i in 64:
		if b.lock[i] == 2:
			lodo += 1
	eq(lodo, 1, "lesma espalha lodo")
	eq(int(b.got["tomate"]), 4, "formiga rouba da meta")
	ok(b.o[4 * 8 + 4] != CMB.O_TOUPEIRA, "toupeira pula no turno par e some com uma colheita")
	var at: = -1
	for i in 64:
		if b.o[i] == CMB.O_TOUPEIRA:
			at = i
	CMB.pests_act(b)
	ok(at >= 0 and b.o[at] == CMB.O_TOUPEIRA, "no turno ímpar a toupeira descansa")
	ok(int(b.got.get("roubadas", 0)) >= 1, "toupeira conta a roubada")
	# lesma acertada não espalha
	var b2: = CMB.board_from(rows)
	b2.record = false
	b2.hit = {"lesma": true}
	CMB._lesmas(b2)
	var l2: = 0
	for i in 64:
		if b2.lock[i] == 2:
			l2 += 1
	eq(l2, 0, "lesma acertada não espalha lodo")
	# joaninha voa (turno ímpar) e solta quando a peça é combinada
	var j: = CMB.make_board({"k": 5, "joaninha": 4, "meta": {"joaninha": 4}}, 21)
	j.record = false
	var before: = JSON.stringify(j.lock)
	j.turn = 0
	j.hit = {}
	CMB.pests_act(j)
	ok(JSON.stringify(j.lock) != before, "joaninha voa para a vizinha")
	# chefes novos
	var rr: = CMB.board_from(["0 1 2 3 4 0 1 2", "1 2h 3 4 0 1 2 3", "2 3 4 0 1 2 3 4", "3 4 0 1b 2 3 4 0",
		"4 0 1 2 3 4 0 1", "0 1 2 3 4 0 1 2", "1 2 3 4 0 1 2 3", "2 3 4 0 1 2 3 4"])
	rr.record = false
	rr.boss = "rato_rei"
	rr.got = {"chefe": 50}
	rr.boss_t = 2
	CMB.boss_act(rr)
	eq(_cmb_specials(rr), 0, "Rato Rei rói os especiais")
	eq(int(rr.got["chefe"]), 26, "Rato Rei se cura roendo")
	var fr: = CMB.make_board({"k": 5, "boss": "formiga_rainha", "meta": {"chefe": 100}}, 3)
	fr.record = false
	fr.boss_t = 2
	CMB.boss_act(fr)
	var ants: = 0
	for i in 64:
		if fr.o[i] == CMB.O_FORMIGA:
			ants += 1
	eq(ants, 2, "Formiga Rainha chama 2 formigas")
	fr.got = {"chefe": 40}
	CMB._formigas(fr)
	eq(int(fr.got["chefe"]), 32, "formigas curam a rainha")
	var bo: = CMB.make_board({"k": 5, "boss": "bode", "meta": {"chefe": 100}}, 3)
	bo.record = false
	bo.boss_t = 2
	var ice0: = 0
	for i in 64:
		ice0 += bo.ice[i]
	ok(not CMB.boss_act(bo).is_empty(), "Bode dá cabeçada")
	var ice1: = 0
	for i in 64:
		ice1 += bo.ice[i]
	ok(ice1 > ice0, "cabeçada congela casas")
	ok(CMB.has_move(bo), "tabuleiro continua jogável depois da cabeçada")
	var fast: = CMB.make_board({"k": 5, "boss": "bode", "fast": true, "meta": {"chefe": 100}}, 3)
	eq(CMB.boss_every(fast), 2, "Pimenta 4+: chefe ataca mais cedo")


func test_cmb_robo_partida() -> void:
	var h: = _cmb_hero("galinha", 1)
	var a: Dictionary = CMB.robot_run(2024, 0, 5, h)
	var b: Dictionary = CMB.robot_run(2024, 0, 5, h)
	eq(JSON.stringify(a), JSON.stringify(b), "robô: mesma semente, mesma partida")
	var wins: = 0
	var moves: = 0
	for sd in 4:
		var r: Dictionary = CMB.robot_run(500 + sd * 13, 0, 5, h)
		if r["win"]:
			wins += 1
			eq((r["bosses"] as Array).size(), 2, "vitória = venceu os 2 chefes")
		moves += int(r["moves"])
		ok(int(r["powers"]) >= 2, "herói soltou o poder (%d)" % int(r["powers"]))
	ok(wins >= 3, "Pimenta 0 com herói nível 1: robô vence quase sempre (%d/4)" % wins)
	ok(moves / 4 >= 40 and moves / 4 <= 110, "partida de ~5 minutos: %d jogadas" % (moves / 4))
	var hard: = 0
	for sd in 4:
		if CMB.robot_run(500 + sd * 13, 5, 10, h)["win"]:
			hard += 1
	ok(hard < wins, "Pimenta 5 é mais difícil (%d < %d)" % [hard, wins])



# ---------------------------------------------------------------- Espantalho Sobrevivente (Fase 6)

const EspG = preload("res://scripts/minigames/sobrevivente.gd")
const EspSim = preload("res://scripts/minigames/sobrevivente_sim.gd")
const EspPL = preload("res://scripts/minigames/sobrevivente_partida.gd")


# roda a primeira noite do plano por `secs` segundos com o robô
func _esp_run(hid: String, hlv: int, pw: Array, gear: Dictionary, secs: float, pim: = 0, seed: = 5) -> RefCounted:
	var s: RefCounted = EspSim.new(seed)
	s.fx_on = false
	s.setup_hero(hid, EspG.hero_stats_for(hid, hlv, gear), pw, gear, [], pim, hlv)
	var nt: Dictionary = EspPL.plan(seed, pim, 5)["nights"][0].duplicate()
	nt["t"] = 999.0
	nt["goal"] = "sobreviva"
	s.start_night(nt)
	var i: = 0
	while not s.over and s.clock < secs:
		if not s.choices.is_empty():
			s.choose(EspG.robot_pick(s))
		if i % 2 == 0:
			s.move = EspG.robot_dir(s)
		s.step(0.05)
		i += 1
	return s


func _esp_sig(s: RefCounted) -> String:
	return "%d|%.2f|%d|%s" % [s.kills, s.hp, s.level, str(s.hits)]


func test_esp_semente() -> void:
	var a: Dictionary = EspPL.plan(42, 2, 7)
	eq(a, EspPL.plan(42, 2, 7), "mesma semente = mesmo plano")
	ok(str(EspPL.plan(43, 2, 7)) != str(a), "outra semente = outro plano")
	var kinds: = {}
	for n: Dictionary in a["nights"]:
		kinds[String(n.get("goal", ""))] = true
	ok(kinds.has("chefe"), "plano tem chefe do meio")
	eq(String(a["nights"][-1]["goal"]), "chefe", "termina no chefe final")
	ok(a["mid"] != a["final"], "chefe do meio diferente do final")
	ok(EspPL.plan(1, 0, 10)["nights"].size() > EspPL.plan(1, 0, 5)["nights"].size(), "partida mais longa = mais noites")
	var r1: Dictionary = EspG.robot_run(77, 1, 6, "espantalho", 5, {"arma_garfo": 2}, 1.0, 0.05, 200.0)
	var r2: Dictionary = EspG.robot_run(77, 1, 6, "espantalho", 5, {"arma_garfo": 2}, 1.0, 0.05, 200.0)
	eq([r1["clock"], r1["kills"], r1["level"], r1["hp"]], [r2["clock"], r2["kills"], r2["level"], r2["hp"]], "mesma semente = mesma partida")
	var p0: Dictionary = EspPL.plan(42, 0, 5)
	var p5: Dictionary = EspPL.plan(42, 5, 10)
	ok(float(p5["nights"][0]["d0"]) > float(p0["nights"][0]["d0"]), "Pimenta começa mais difícil")


func test_esp_roster_e_equip() -> void:
	var ids: = []
	var rar: = {}
	for h: Dictionary in EspG.ROSTER:
		ids.append(h["id"])
		rar[h["rarity"]] = true
		ok(h["powers"].has(5) and h["powers"].has(10), "%s tem poder no 5 e no 10" % h["id"])
		ok(EspSim.HERO_START.has(String(h["id"])), "%s tem arma inicial" % h["id"])
		ok(Prog.hero_stats(h, 10)["hp"] > Prog.hero_stats(h, 1)["hp"], "%s cresce com o nível" % h["id"])
	eq(ids, ["espantalho", "heroi_vaca", "heroi_pato", "galinha", "porco", "bode", "coruja"], "7 heróis")
	ok(rar.has("comum") and rar.has("raro") and rar.has("epico"), "raridades variadas")
	eq(EspG.ROSTER[0]["lock"], {}, "o primeiro é livre")
	eq(EspG.hero_def("coruja")["lock"], {"lvl": 12}, "Coruja no nível 12")
	eq(EspG.hero_def("bode")["lock"], {"boss": "javali_ferro"}, "Bode: vencer o Javali de Ferro")
	eq(Prog.lock_missing(EspG.hero_def("bode")["lock"], {}, "sobrevivente"), ["Vença o chefe Javali de Ferro"], "frase da trava do Bode")
	var armas: = 0
	for g: Dictionary in EspG.GEAR:
		eq(g["prices"].size(), 5, "%s: 5 preços" % g["id"])
		eq(g["effects"].size(), 5, "%s: 5 efeitos" % g["id"])
		ok(ShopArt.has_art("sobrevivente", String(g["id"])), "%s: desenho" % g["id"])
		if String(g["id"]).begins_with("arma_"):
			armas += 1
			ok(EspSim.ALL_WEAPONS.has(EspSim.GEAR_WEAPON[g["id"]]), "%s vira arma do jogo" % g["id"])
	eq(armas, 8, "8 armas na loja")
	for g: Dictionary in EspG.GEAR:
		if g["id"] == "arma_pimenta":
			eq(g["lock"], {"pimenta": 3}, "lança-chamas na Pimenta 3")
	eq(EspG.BOSS_NAMES.size(), 6, "6 chefes declarados")
	eq(EspG.collection().size(), 18, "coleção com as 18 pragas")
	ok(EspG.missions().size() >= 6, "missões")
	ok(MG.script_of("sobrevivente").has_method("draw_hero") and ShopArt.game_draws_items("sobrevivente"), "desenha heróis e itens")


func test_esp_poderes_funcionam() -> void:
	for h: Dictionary in EspG.ROSTER:
		var hid: = String(h["id"])
		var base: = _esp_sig(_esp_run(hid, 10, [], {}, 70.0))
		for lvp: int in [5, 10]:
			var pid: = String(h["powers"][lvp]["id"])
			ok(_esp_sig(_esp_run(hid, 10, [pid], {}, 70.0)) != base, "%s: poder %s muda a partida" % [hid, pid])
	var semp: RefCounted = _esp_run("porco", 10, [], {}, 70.0)
	var comp: RefCounted = _esp_run("porco", 10, ["banquete"], {}, 70.0)
	ok(comp.max_hp > semp.max_hp, "Banquete aumenta a vida máxima do Porco")


func test_esp_equip_funciona() -> void:
	var s: RefCounted = EspSim.new(3)
	s.setup_hero("espantalho", EspG.hero_stats_for("espantalho", 1, {}), [], {}, [], 0, 1)
	ok(not s.lv.has("foice"), "sem foice sem o equipamento")
	var s2: RefCounted = EspSim.new(3)
	s2.setup_hero("espantalho", EspG.hero_stats_for("espantalho", 1, {"arma_foice": 3}), [], {"arma_foice": 3}, [], 0, 1)
	eq(int(s2.lv.get("foice", 0)), 2, "foice nível 3 na loja = começa no nível 2")
	ok(s2.wmul("foice") > s.wmul("foice"), "nível na loja dá mais dano")
	var s3: RefCounted = EspSim.new(3)
	s3.setup_hero("espantalho", EspG.hero_stats_for("espantalho", 1, {"arma_foice": 5}), [], {"arma_foice": 5}, [], 0, 1)
	eq(s3.max_lv("foice"), 4, "nível 5 na loja libera o nível 4 da arma")
	ok(EspG.hero_stats_for("espantalho", 1, {"gear_chapeu": 3})["hp"] > EspG.hero_stats_for("espantalho", 1, {})["hp"], "chapéu dá vida")
	var sem: = _esp_sig(_esp_run("espantalho", 3, [], {}, 60.0))
	for g: String in ["arma_garfo", "arma_abobora", "arma_espiga", "arma_foice", "arma_regador", "arma_sino", "arma_pimenta"]:
		ok(_esp_sig(_esp_run("espantalho", 3, [], {g: 1}, 60.0)) != sem, "%s muda a partida" % g)


func test_esp_pimenta() -> void:
	var a: RefCounted = _esp_run("espantalho", 5, [], {}, 60.0, 0)
	var b: RefCounted = _esp_run("espantalho", 5, [], {}, 60.0, 5)
	ok(b.pim_hp > a.pim_hp and b.pim_dmg > a.pim_dmg, "Pimenta deixa pragas mais fortes")
	ok(b.hp / b.max_hp < a.hp / a.max_hp, "Pimenta 5 machuca mais (%.2f < %.2f)" % [b.hp / b.max_hp, a.hp / a.max_hp])
	var fraco: Dictionary = EspG.robot_run(11, 0, 5, "galinha", 1, {})
	ok(bool(fraco["won"]), "herói nível 1 vence na Pimenta 0")
	ok(fraco["clock"] >= 240.0 and fraco["clock"] <= 600.0, "partida de 4 a 10 min (%.0fs)" % fraco["clock"])
	eq(fraco["bosses"].size(), 2, "vence chefe do meio e final")


# Fase 7 (arte da pesca): todo peixe, herói sem vara e item da loja tem sprite
const PescaSPR = preload("res://scripts/minigames/sprites.gd")


func test_pesca_sprites_ia() -> void:
	for f: Dictionary in PSC.all_fish():
		ok(PescaSPR.tex("pesca", "f_" + String(f["id"])) != null, "sprite do peixe %s" % f["id"])
	for hid: String in ["pato", "urso", "lontra", "garca", "pinguim", "gato", "capivara"]:
		for st in 5:
			ok(PescaSPR.tex("pesca", "h_%s_%d_sv" % [hid, st]) != null, "herói sem vara %s_%d" % [hid, st])
	for it: String in ["vara_bambu", "vara_fibra", "vara_carbono", "vara_telescopica", "vara_mestre", "vara_arpao", "isca_minhoca",
			"isca_milho", "isca_camarao", "isca_grilo", "isca_queijo", "isca_brilho", "isca_lula", "isca_dourada", "barco_canoa",
			"barco_traineira", "barco_gelo", "barco_balao", "molinete", "rede", "vara_reforcada", "boia_sino", "minhocao", "linha_aco", "boia_patinho"]:
		ok(PescaSPR.tex("pesca", "loja_" + it) != null, "sprite da loja %s" % it)
