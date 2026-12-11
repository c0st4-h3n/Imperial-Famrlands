extends Node

# Relógio do medidor (tests/perf_probe.gd): mede quanto tempo os _process e
# _physics_process de todos os nós levam por quadro, sem contar o desenho.
# O sinal process_frame sai antes dos _process; este nó roda por último
# (process_priority enorme). Idem para a física.

var t0: = 0
var p0: = 0
var proc_us: = 0
var phys_us: = 0      # física do último quadro (soma dos passos)
var _phys_acc: = 0


func _ready() -> void:
	process_priority = 1 << 30
	process_physics_priority = 1 << 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().process_frame.connect(func() -> void: t0 = Time.get_ticks_usec())
	get_tree().physics_frame.connect(func() -> void: p0 = Time.get_ticks_usec())


func _process(_d: float) -> void:
	proc_us = Time.get_ticks_usec() - t0
	# os passos de física do quadro rodam antes do process: fecha a soma
	phys_us = _phys_acc
	_phys_acc = 0


func _physics_process(_d: float) -> void:
	_phys_acc += Time.get_ticks_usec() - p0
