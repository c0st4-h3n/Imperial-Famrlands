extends RefCounted




const MGR = preload("res://scripts/minigames/registry.gd")



static func start(st: RefCounted, id: String) -> String:
	if not MGR.LIST.has(id):
		return "invalido"
	return st.mg_start(id, MGR.info(id), true)



static func make(st: RefCounted, id: String, preview: = false, seed: = -1) -> Control:
	var mg: Control = MGR.script_of(id).new()
	mg.name = ("preview_" if preview else "minigame_") + id
	mg.st = st
	var harvest: int = int(st.counters.get("harvest", 0)) if st.get("counters") is Dictionary else 0
	mg.ctx = {"palace": st.palace_level(), "level": 1, "island": st.island, "featured": ( not preview) and MGR.featured(st.now) == id, 
		"seed": seed if seed >= 0 else int(st.now) + harvest}
	if preview:
		mg.ctx["preview"] = true
	return mg



static func finish(st: RefCounted, id: String, result: Dictionary) -> Dictionary:
	return st.mg_finish(id, result, MGR.featured(st.now) == id)



static func progress(st: RefCounted, id: String) -> Dictionary:
	var all: Variant = st.get("mg_progress")
	if typeof(all) != TYPE_DICTIONARY:
		return {}
	var p: Variant = (all as Dictionary).get(id, {})
	return p if typeof(p) == TYPE_DICTIONARY else {}


static func stars(p: Dictionary) -> int:
	var s: Variant = p.get("stars", {})
	var n: = 0
	if typeof(s) == TYPE_DICTIONARY:
		for k: Variant in s:
			n += clampi(int(s[k]), 0, 3)
	return n


static func tickets(p: Dictionary) -> int:
	return int(p.get("tickets", 0))
