extends RefCounted

# Desenho dos bichos novos da Fase 6 (10 inimigos com jeito próprio, o
# Esporinho invocado e os 3 chefes novos), dos ícones das relíquias novas e do
# cenário do Castelo das Nuvens. Funções estáticas que recebem `a`, o
# expedicao_arte.gd em uso (cv, t, ball, eye, poly...).

const Ui = preload("res://scripts/game/ui.gd")
const INK: = Color(0.2, 0.1, 0.07)


static func draw(a: Variant, c: Vector2, r: float, kind: String, look: Vector2) -> bool:
	var cv: CanvasItem = a.cv
	var t: float = a.t
	match kind:
		"cogumelo":
			# pé de cogumelo com cara de mago e chapéu de pintinhas
			a.ell(c + Vector2(0, r * 0.35), r * 0.55 + 3, r * 0.65 + 3, INK)
			a.ell(c + Vector2(0, r * 0.35), r * 0.55, r * 0.65, Color(0.98, 0.93, 0.8))
			var hat: = PackedVector2Array()
			for k in 20:
				var an: = PI + k * PI / 19.0
				hat.append(c + Vector2(cos(an) * r * 1.15, sin(an) * r * 0.95 - r * 0.1))
			hat.append(c + Vector2(r * 1.15, -r * 0.05))
			a.poly(hat, Color(0.85, 0.22, 0.22), 3.5)
			for k2 in 4:
				cv.draw_circle(c + Vector2(-r * 0.6 + k2 * r * 0.4, -r * (0.55 + 0.2 * (k2 % 2))), r * 0.13, Color(1, 1, 1))
			a.eye(c + Vector2(-r * 0.22, r * 0.2), r * 0.17, look)
			a.eye(c + Vector2(r * 0.18, r * 0.18), r * 0.15, look)
			cv.draw_arc(c + Vector2(0, r * 0.5), r * 0.18, 0.3, PI - 0.3, 8, INK, 3.0)
			# varinha com faísca
			cv.draw_line(c + Vector2(-r * 0.8, r * 0.7), c + Vector2(-r * 1.2, -r * 0.1), INK, 5.0)
			var sp: = c + Vector2(-r * 1.22, -r * 0.18)
			cv.draw_circle(sp, r * 0.14 + 2.0 * sin(t * 8.0), Color(0.75, 1.0, 0.5))
			return true
		"esporo":
			a.ball(c, r * 0.8, Color(0.95, 0.85, 0.7))
			a.poly(PackedVector2Array([c + Vector2(-r * 0.85, -r * 0.2), c + Vector2(0, -r * 1.0), c + Vector2(r * 0.85, -r * 0.2)]), Color(0.85, 0.25, 0.25), 3.0)
			cv.draw_circle(c + Vector2(0, -r * 0.55), r * 0.12, Color(1, 1, 1))
			a.eye(c + Vector2(-r * 0.22, r * 0.05), r * 0.18, look)
			a.eye(c + Vector2(r * 0.2, r * 0.05), r * 0.16, look)
			return true
		"abelha":
			# abelha enfermeira: listras, touca com cruz e asinhas batendo
			var wing: = sin(t * 30.0) * 0.25
			for s: float in [-1.0, 1.0]:
				a.ell(c + Vector2(s * r * 0.35, -r * (0.95 + wing)), r * 0.32 + 3, r * 0.5 + 3, INK)
				a.ell(c + Vector2(s * r * 0.35, -r * (0.95 + wing)), r * 0.32, r * 0.5, Color(0.85, 0.95, 1.0, 0.9))
			a.ball(c, r * 0.85, Color(1.0, 0.82, 0.2))
			for k in 2:
				cv.draw_rect(Rect2(c + Vector2(-r * 0.15 + k * r * 0.42, -r * 0.8), Vector2(r * 0.2, r * 1.6)), Color(0.2, 0.15, 0.1, 0.85))
			a.box(Rect2(c + Vector2(-r * 0.4, -r * 1.05), Vector2(r * 0.8, r * 0.32)), Color(1, 1, 1), 2.5)
			cv.draw_rect(Rect2(c + Vector2(-r * 0.05, -r * 1.02), Vector2(r * 0.1, r * 0.26)), Color(0.9, 0.15, 0.15))
			cv.draw_rect(Rect2(c + Vector2(-r * 0.13, -r * 0.94), Vector2(r * 0.26, r * 0.1)), Color(0.9, 0.15, 0.15))
			a.eye(c + Vector2(-r * 0.45, -r * 0.15), r * 0.2, look)
			a.eye(c + Vector2(-r * 0.05, -r * 0.2), r * 0.18, look)
			a.tri(c + Vector2(r * 0.75, r * 0.1), c + Vector2(r * 1.2, r * 0.25), c + Vector2(r * 0.75, r * 0.4), Color(0.25, 0.2, 0.15))
			return true
		"tatu_bomba":
			# tatu enrolado com pavio aceso
			a.ball(c, r * 0.95, Color(0.65, 0.55, 0.45))
			for k in 4:
				cv.draw_arc(c + Vector2(r * 0.15, 0), r * (0.35 + k * 0.17), -PI * 0.6, PI * 0.6, 14, Color(0.45, 0.36, 0.28), 3.0)
			a.ell(c + Vector2(-r * 0.65, r * 0.15), r * 0.38 + 3, r * 0.3 + 3, INK)
			a.ell(c + Vector2(-r * 0.65, r * 0.15), r * 0.38, r * 0.3, Color(0.85, 0.7, 0.6))
			a.eye(c + Vector2(-r * 0.55, -r * 0.1), r * 0.16, look)
			cv.draw_line(c + Vector2(r * 0.2, -r * 0.9), c + Vector2(r * 0.5, -r * 1.35), INK, 4.0)
			var fl: = c + Vector2(r * 0.52, -r * 1.4)
			cv.draw_circle(fl, r * 0.16 + 3.0 * sin(t * 14.0), Color(1.0, 0.55, 0.1))
			cv.draw_circle(fl, r * 0.08, Color(1.0, 0.95, 0.5))
			return true
		"gamba":
			# gambá de máscara com saco de ladrão
			a.ell(c + Vector2(r * 0.8, -r * 0.4), r * 0.5 + 3, r * 0.75 + 3, INK)
			a.ell(c + Vector2(r * 0.8, -r * 0.4), r * 0.5, r * 0.75, Color(0.22, 0.2, 0.25))
			cv.draw_line(c + Vector2(r * 0.8, -r * 1.05), c + Vector2(r * 0.8, r * 0.2), Color(1, 1, 1), r * 0.16)
			a.ball(c, r * 0.82, Color(0.25, 0.22, 0.28))
			cv.draw_line(c + Vector2(-r * 0.1, -r * 0.8), c + Vector2(-r * 0.1, r * 0.4), Color(1, 1, 1), r * 0.14)
			cv.draw_rect(Rect2(c + Vector2(-r * 0.75, -r * 0.35), Vector2(r * 0.9, r * 0.28)), INK)
			a.eye(c + Vector2(-r * 0.55, -r * 0.22), r * 0.14, look)
			a.eye(c + Vector2(-r * 0.15, -r * 0.24), r * 0.13, look)
			cv.draw_circle(c + Vector2(-r * 0.8, r * 0.1), r * 0.1, Color(1.0, 0.6, 0.7))
			a.ell(c + Vector2(-r * 0.35, r * 0.9), r * 0.4 + 3, r * 0.35 + 3, INK)
			a.ell(c + Vector2(-r * 0.35, r * 0.9), r * 0.4, r * 0.35, Color(0.85, 0.75, 0.55))
			a.text(c + Vector2(-r * 0.35, r * 1.02), "$", int(maxf(10.0, r * 0.4)), Ui.GOLD, 2)
			return true
		"tartaruga":
			a.ell(c + Vector2(-r * 0.85, r * 0.2), r * 0.32 + 3, r * 0.28 + 3, INK)
			a.ell(c + Vector2(-r * 0.85, r * 0.2), r * 0.32, r * 0.28, Color(0.6, 0.8, 0.45))
			a.eye(c + Vector2(-r * 0.9, r * 0.1), r * 0.14, look)
			var sh: = PackedVector2Array()
			for k in 18:
				var an2: = PI + k * PI / 17.0
				sh.append(c + Vector2(cos(an2) * r * 0.95, sin(an2) * r * 0.85 + r * 0.45))
			a.poly(sh, Color(0.4, 0.62, 0.35), 3.5)
			for k3 in 3:
				var hc: = c + Vector2(-r * 0.45 + k3 * r * 0.45, -r * 0.05 - (k3 % 2) * r * 0.2)
				cv.draw_arc(hc, r * 0.2, 0, TAU, 6, Color(0.25, 0.45, 0.22), 3.0)
			# escudinho que ela distribui
			var bc: = c + Vector2(r * 0.85, -r * 0.6)
			a.poly(PackedVector2Array([bc + Vector2(-r * 0.25, -r * 0.25), bc + Vector2(r * 0.25, -r * 0.25), bc + Vector2(r * 0.25, r * 0.05), bc + Vector2(0, r * 0.3), bc + Vector2(-r * 0.25, r * 0.05)]), Color(0.6, 0.85, 1.0), 2.5)
			return true
		"vespa":
			var w2: = sin(t * 28.0) * 0.3
			for s2: float in [-1.0, 1.0]:
				a.ell(c + Vector2(s2 * r * 0.25, -r * (0.85 + w2)), r * 0.25 + 3, r * 0.45 + 3, INK)
				a.ell(c + Vector2(s2 * r * 0.25, -r * (0.85 + w2)), r * 0.25, r * 0.45, Color(0.9, 0.95, 1.0, 0.85))
			a.ell(c + Vector2(r * 0.55, r * 0.2), r * 0.6 + 3, r * 0.42 + 3, INK)
			a.ell(c + Vector2(r * 0.55, r * 0.2), r * 0.6, r * 0.42, Color(0.95, 0.65, 0.1))
			for k4 in 2:
				cv.draw_line(c + Vector2(r * (0.4 + k4 * 0.3), -r * 0.15), c + Vector2(r * (0.4 + k4 * 0.3), r * 0.55), INK, r * 0.12)
			a.tri(c + Vector2(r * 1.1, r * 0.1), c + Vector2(r * 1.5, r * 0.35), c + Vector2(r * 1.1, r * 0.4), Color(0.55, 0.25, 0.6))
			a.ball(c + Vector2(-r * 0.3, -r * 0.1), r * 0.55, Color(0.95, 0.65, 0.1))
			a.eye(c + Vector2(-r * 0.5, -r * 0.2), r * 0.17, look)
			a.eye(c + Vector2(-r * 0.15, -r * 0.25), r * 0.15, look)
			cv.draw_line(c + Vector2(-r * 0.6, -r * 0.6), c + Vector2(-r * 0.85, -r * 0.95), INK, 3.0)
			return true
		"pavao":
			# leque com olhos que giram (hipnose)
			for k5 in 9:
				var an3: = PI + 0.25 + k5 * (PI - 0.5) / 8.0
				var fp: = c + Vector2(r * 0.2, r * 0.1) + Vector2.from_angle(an3) * r * 1.15
				a.ell(fp, r * 0.22 + 3, r * 0.34 + 3, INK)
				a.ell(fp, r * 0.22, r * 0.34, Color(0.2, 0.6, 0.55))
				cv.draw_circle(fp, r * 0.12, Color(0.15, 0.3, 0.8))
				cv.draw_arc(fp, r * 0.07, t * 6.0, t * 6.0 + PI * 1.5, 8, Color(1, 0.9, 0.3), 2.0)
			a.ball(c, r * 0.6, Color(0.2, 0.45, 0.78))
			a.ball(c + Vector2(-r * 0.35, -r * 0.55), r * 0.33, Color(0.2, 0.45, 0.78))
			for k6 in 3:
				cv.draw_line(c + Vector2(-r * 0.35, -r * 0.85), c + Vector2(-r * 0.35 + (k6 - 1) * r * 0.15, -r * 1.15), INK, 2.5)
				cv.draw_circle(c + Vector2(-r * 0.35 + (k6 - 1) * r * 0.15, -r * 1.17), r * 0.06, Color(0.2, 0.6, 0.55))
			a.eye(c + Vector2(-r * 0.42, -r * 0.6), r * 0.12, look)
			a.tri(c + Vector2(-r * 0.62, -r * 0.55), c + Vector2(-r * 0.88, -r * 0.48), c + Vector2(-r * 0.62, -r * 0.42), Color(1.0, 0.75, 0.2))
			return true
		"cabra":
			# cabra brava: chifrões, sobrancelha franzida, fumaça pelo nariz
			a.ball(c, r * 0.85, Color(0.88, 0.85, 0.78))
			for s3: float in [-1.0, 1.0]:
				var hb: = c + Vector2(s3 * r * 0.35, -r * 0.7)
				a.poly(PackedVector2Array([hb, hb + Vector2(s3 * r * 0.5, -r * 0.5), hb + Vector2(s3 * r * 0.9, -r * 0.2), hb + Vector2(s3 * r * 0.55, -r * 0.3), hb + Vector2(s3 * r * 0.2, r * 0.05)]), Color(0.6, 0.5, 0.35), 2.5)
			a.eye(c + Vector2(-r * 0.32, -r * 0.15), r * 0.17, look)
			a.eye(c + Vector2(r * 0.1, -r * 0.17), r * 0.15, look)
			cv.draw_line(c + Vector2(-r * 0.55, -r * 0.45), c + Vector2(-r * 0.15, -r * 0.32), INK, 4.0)
			cv.draw_line(c + Vector2(r * 0.3, -r * 0.45), c + Vector2(-r * 0.05, -r * 0.33), INK, 4.0)
			a.ell(c + Vector2(-r * 0.2, r * 0.35), r * 0.3, r * 0.2, Color(1.0, 0.75, 0.75))
			a.tri(c + Vector2(-r * 0.3, r * 0.55), c + Vector2(-r * 0.2, r * 1.0), c + Vector2(-r * 0.1, r * 0.55), Color(0.85, 0.82, 0.75))
			for k7 in 2:
				var pf: = c + Vector2(-r * 0.75 - k7 * r * 0.2, r * 0.25 - k7 * r * 0.15 + sin(t * 5.0 + k7) * 3.0)
				cv.draw_circle(pf, r * (0.12 + k7 * 0.04), Color(1, 1, 1, 0.6))
			return true
		"nuvem":
			var col: = Color(0.72, 0.75, 0.86)
			for k8 in 5:
				var bc2: = c + Vector2(-r * 0.7 + k8 * r * 0.35, -r * 0.1 - (0.25 if k8 % 2 == 1 else 0.0) * r)
				cv.draw_circle(bc2, r * 0.45 + 3, INK)
			for k9 in 5:
				var bc3: = c + Vector2(-r * 0.7 + k9 * r * 0.35, -r * 0.1 - (0.25 if k9 % 2 == 1 else 0.0) * r)
				cv.draw_circle(bc3, r * 0.45, col)
			a.eye(c + Vector2(-r * 0.3, -r * 0.15), r * 0.17, look)
			a.eye(c + Vector2(r * 0.1, -r * 0.18), r * 0.15, look)
			cv.draw_arc(c + Vector2(-r * 0.1, r * 0.2), r * 0.18, PI + 0.4, TAU - 0.4, 8, INK, 3.0)
			if fmod(t, 1.6) < 0.25:
				a.poly(PackedVector2Array([c + Vector2(0, r * 0.3), c + Vector2(r * 0.25, r * 0.3), c + Vector2(r * 0.05, r * 0.7), c + Vector2(r * 0.25, r * 0.7), c + Vector2(-r * 0.15, r * 1.25), c + Vector2(-r * 0.02, r * 0.8), c + Vector2(-r * 0.2, r * 0.8)]), Color(1.0, 0.95, 0.3), 2.5)
			else:
				for k10 in 3:
					var dy: = fmod(t * 60.0 + k10 * 20.0, r * 0.8)
					cv.draw_line(c + Vector2(-r * 0.4 + k10 * r * 0.4, r * 0.35 + dy), c + Vector2(-r * 0.43 + k10 * r * 0.4, r * 0.45 + dy), Color(0.4, 0.6, 1.0), 3.0)
			return true
		"lesma":
			var body: = PackedVector2Array()
			for k11 in 16:
				var x: = -r * 1.1 + k11 * r * 2.2 / 15.0
				body.append(c + Vector2(x, r * 0.75 - absf(sin(k11 * 0.4 + t * 3.0)) * 3.0))
			for k12 in range(15, -1, -1):
				var x2: = -r * 1.1 + k12 * r * 2.2 / 15.0
				body.append(c + Vector2(x2, r * 0.75 - r * 0.45 * sin(PI * k12 / 15.0) - (r * 0.2 if k12 < 4 else 0.0)))
			a.poly(body, Color(0.78, 0.65, 0.88), 3.0)
			# casca em espiral
			a.ball(c + Vector2(r * 0.25, -r * 0.05), r * 0.6, Color(0.6, 0.4, 0.3))
			for k13 in 3:
				cv.draw_arc(c + Vector2(r * 0.25, -r * 0.05), r * (0.15 + k13 * 0.14), k13 * 1.5, k13 * 1.5 + PI * 1.4, 10, INK, 2.5)
			for s4: float in [0.0, 1.0]:
				var st0: = c + Vector2(-r * 0.85 + s4 * r * 0.2, r * 0.3)
				var st1: = st0 + Vector2(-r * 0.1, -r * 0.6)
				cv.draw_line(st0, st1, INK, 3.0)
				a.eye(st1, r * 0.13, look)
			for k14 in 3:
				cv.draw_circle(c + Vector2(r * 0.9 + k14 * r * 0.25, r * 0.85), r * 0.06, Color(0.78, 0.65, 0.88, 0.7))
			return true
		"rainha_aranha":
			var col2: = Color(0.42, 0.15, 0.45)
			for k15 in 4:
				for s5: float in [-1.0, 1.0]:
					var base: = c + Vector2(s5 * r * 0.4, r * (-0.1 + k15 * 0.18))
					var knee: = base + Vector2(s5 * r * (0.7 + 0.05 * k15), -r * (0.5 - k15 * 0.1) + sin(t * 6.0 + k15) * 3.0)
					var foot: = knee + Vector2(s5 * r * 0.35, r * 0.9)
					cv.draw_polyline(PackedVector2Array([base, knee, foot]), INK, 7.0)
					cv.draw_polyline(PackedVector2Array([base, knee, foot]), col2.lightened(0.2), 4.0)
			a.ell(c + Vector2(0, r * 0.35), r * 0.85 + 3, r * 0.7 + 3, INK)
			a.ell(c + Vector2(0, r * 0.35), r * 0.85, r * 0.7, col2)
			a.poly(PackedVector2Array([c + Vector2(0, r * 0.05), c + Vector2(r * 0.2, r * 0.35), c + Vector2(0, r * 0.7), c + Vector2(-r * 0.2, r * 0.35)]), Color(0.95, 0.2, 0.25), 2.0)
			a.ball(c + Vector2(0, -r * 0.45), r * 0.5, col2.lightened(0.1))
			for k16 in 3:
				a.eye(c + Vector2(-r * 0.25 + k16 * r * 0.25, -r * (0.5 + (0.08 if k16 == 1 else 0.0))), r * 0.11, look)
			a.crown(c + Vector2(0, -r * 1.02), r * 0.35)
			cv.draw_line(c + Vector2(-r * 0.15, -r * 0.15), c + Vector2(-r * 0.2, r * 0.05), Ui.PAPER, 3.0)
			cv.draw_line(c + Vector2(r * 0.15, -r * 0.15), c + Vector2(r * 0.2, r * 0.05), Ui.PAPER, 3.0)
			return true
		"dragao_lama":
			var mud: = Color(0.52, 0.37, 0.22)
			# asas de lama pingando
			for s6: float in [-1.0, 1.0]:
				var wb: = c + Vector2(s6 * r * 0.35, -r * 0.35)
				var fl2: = sin(t * 3.0) * 0.12
				a.poly(PackedVector2Array([wb, wb + Vector2(s6 * r * 0.9, -r * (0.9 + fl2)), wb + Vector2(s6 * r * 1.2, -r * 0.2), wb + Vector2(s6 * r * 0.8, -r * 0.1), wb + Vector2(s6 * r * 0.6, r * 0.2)]), mud.darkened(0.15), 3.0)
				for k17 in 2:
					var dp: = wb + Vector2(s6 * r * (0.7 + k17 * 0.3), r * (0.0 + fmod(t * 0.6 + k17 * 0.5, 1.0) * 0.5))
					cv.draw_circle(dp, r * 0.07, mud)
			a.ell(c + Vector2(0, r * 0.35), r * 0.95 + 3, r * 0.65 + 3, INK)
			a.ell(c + Vector2(0, r * 0.35), r * 0.95, r * 0.65, mud)
			a.ell(c + Vector2(0, r * 0.5), r * 0.55, r * 0.35, Color(0.78, 0.62, 0.4))
			a.ball(c + Vector2(-r * 0.55, -r * 0.35), r * 0.52, mud)
			a.ell(c + Vector2(-r * 0.95, -r * 0.2), r * 0.32 + 3, r * 0.22 + 3, INK)
			a.ell(c + Vector2(-r * 0.95, -r * 0.2), r * 0.32, r * 0.22, mud.lightened(0.1))
			cv.draw_circle(c + Vector2(-r * 1.08, -r * 0.27), r * 0.05, INK)
			for s7: float in [-1.0, 1.0]:
				a.tri(c + Vector2(-r * 0.55 + s7 * r * 0.2, -r * 0.8), c + Vector2(-r * 0.55 + s7 * r * 0.35, -r * 1.15), c + Vector2(-r * 0.55 + s7 * r * 0.05, -r * 0.85), Color(0.85, 0.8, 0.6))
			a.eye(c + Vector2(-r * 0.6, -r * 0.45), r * 0.16, look)
			for k18 in 3:
				cv.draw_circle(c + Vector2(r * (0.4 + k18 * 0.2), r * 0.95), r * 0.1, mud.darkened(0.2))
			# bafo de lama
			for k19 in 3:
				var bp: = c + Vector2(-r * 1.3 - k19 * r * 0.22, -r * 0.15 + sin(t * 4.0 + k19) * 4.0)
				cv.draw_circle(bp, r * (0.12 - k19 * 0.02), Color(mud, 0.7))
			return true
		"lich_corvo":
			# corvo esqueleto com manto e brilho verde
			var glow: = Color(0.35, 1.0, 0.75)
			cv.draw_circle(c, r * 1.15, Color(glow, 0.12 + 0.05 * sin(t * 3.0)))
			a.poly(PackedVector2Array([c + Vector2(-r * 0.7, -r * 0.2), c + Vector2(r * 0.7, -r * 0.2), c + Vector2(r * 0.95, r * 1.05), c + Vector2(0, r * 0.85), c + Vector2(-r * 0.95, r * 1.05)]), Color(0.2, 0.16, 0.28), 3.0)
			for s8: float in [-1.0, 1.0]:
				var wb2: = c + Vector2(s8 * r * 0.55, -r * 0.1)
				for k20 in 3:
					cv.draw_line(wb2, wb2 + Vector2(s8 * r * (0.7 + k20 * 0.15), -r * (0.6 - k20 * 0.35)), INK, 6.0)
					cv.draw_line(wb2, wb2 + Vector2(s8 * r * (0.7 + k20 * 0.15), -r * (0.6 - k20 * 0.35)), Color(0.92, 0.9, 0.82), 3.0)
			a.ball(c + Vector2(0, -r * 0.4), r * 0.55, Color(0.92, 0.9, 0.82))
			a.tri(c + Vector2(-r * 0.4, -r * 0.35), c + Vector2(-r * 1.15, -r * 0.2), c + Vector2(-r * 0.4, -r * 0.1), Color(0.8, 0.78, 0.7))
			for s9: float in [-1.0, 1.0]:
				cv.draw_circle(c + Vector2(s9 * r * 0.18 - r * 0.05, -r * 0.48), r * 0.15, INK)
				cv.draw_circle(c + Vector2(s9 * r * 0.18 - r * 0.05, -r * 0.48), r * 0.07, glow)
			a.crown(c + Vector2(0, -r * 1.02), r * 0.32)
			# filactério flutuando
			var ph: = c + Vector2(r * 0.95, -r * 0.6 + sin(t * 2.5) * 5.0)
			a.poly(PackedVector2Array([ph + Vector2(0, -r * 0.22), ph + Vector2(r * 0.15, 0), ph + Vector2(0, r * 0.22), ph + Vector2(-r * 0.15, 0)]), glow, 2.5)
			return true
	return false


# Ícones das relíquias novas (as 8 antigas continuam em expedicao_arte.gd).
static func relic(a: Variant, c: Vector2, r: float, id: String, col: Color) -> void:
	var cv: CanvasItem = a.cv
	var t: float = a.t
	match id:
		"queijo":
			a.poly(PackedVector2Array([c + Vector2(-r * 0.8, r * 0.5), c + Vector2(r * 0.8, r * 0.5), c + Vector2(r * 0.8, -r * 0.1), c + Vector2(-r * 0.8, -r * 0.6)]), col)
			for k in 3:
				cv.draw_circle(c + Vector2(-r * 0.35 + k * r * 0.4, r * 0.15 - (k % 2) * r * 0.2), r * 0.12, col.darkened(0.25))
		"sininho":
			a.poly(PackedVector2Array([c + Vector2(-r * 0.25, -r * 0.6), c + Vector2(r * 0.25, -r * 0.6), c + Vector2(r * 0.7, r * 0.5), c + Vector2(-r * 0.7, r * 0.5)]), col)
			cv.draw_circle(c + Vector2(sin(t * 6.0) * r * 0.15, r * 0.65), r * 0.18, INK)
		"sapo_pelucia":
			a.ball(c + Vector2(0, r * 0.15), r * 0.7, col)
			for s: float in [-1.0, 1.0]:
				a.ball(c + Vector2(s * r * 0.35, -r * 0.5), r * 0.25, col)
				cv.draw_circle(c + Vector2(s * r * 0.35, -r * 0.5), r * 0.1, INK)
			cv.draw_arc(c + Vector2(0, r * 0.15), r * 0.35, 0.3, PI - 0.3, 8, INK, 2.5)
		"torrao":
			a.poly(PackedVector2Array([c + Vector2(-r * 0.8, r * 0.4), c + Vector2(-r * 0.5, -r * 0.5), c + Vector2(r * 0.2, -r * 0.7), c + Vector2(r * 0.8, -r * 0.1), c + Vector2(r * 0.6, r * 0.6)]), col)
			cv.draw_line(c + Vector2(-r * 0.2, -r * 0.2), c + Vector2(r * 0.3, r * 0.2), col.darkened(0.3), 2.5)
		"carvao":
			a.poly(PackedVector2Array([c + Vector2(-r * 0.7, r * 0.3), c + Vector2(-r * 0.3, -r * 0.6), c + Vector2(r * 0.5, -r * 0.5), c + Vector2(r * 0.8, r * 0.2), c + Vector2(r * 0.1, r * 0.7)]), col)
			cv.draw_circle(c + Vector2(r * 0.1, 0), r * 0.25 + sin(t * 7.0) * 2.0, Color(1.0, 0.45, 0.1, 0.85))
		"cristal_canta":
			a.poly(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.45, -r * 0.1), c + Vector2(0, r * 0.9), c + Vector2(-r * 0.45, -r * 0.1)]), col)
			for k2 in 2:
				cv.draw_arc(c + Vector2(r * 0.6, -r * 0.3), r * (0.2 + k2 * 0.18), -0.8, 0.8, 6, Color(1, 1, 1, 0.8), 2.0)
		"vela":
			a.box(Rect2(c + Vector2(-r * 0.25, -r * 0.3), Vector2(r * 0.5, r * 1.0)), col, 2.5)
			a.ell(c + Vector2(0, -r * 0.6 + sin(t * 9.0) * 1.5), r * 0.15, r * 0.3, Color(1.0, 0.6, 0.1))
		"grimorio":
			a.box(Rect2(c + Vector2(-r * 0.7, -r * 0.55), Vector2(r * 1.4, r * 1.1)), col, 3.0)
			for k3 in 3:
				a.tri(c + Vector2(-r * 0.5 + k3 * r * 0.4, r * 0.55), c + Vector2(-r * 0.35 + k3 * r * 0.4, r * 0.25), c + Vector2(-r * 0.2 + k3 * r * 0.4, r * 0.55), Color(1, 1, 1))
			a.eye(c + Vector2(0, -r * 0.15), r * 0.2, Vector2(sin(t), 0))
		"coroa_lata":
			a.crown(c, r * 0.8)
		"anel":
			cv.draw_arc(c + Vector2(0, r * 0.15), r * 0.55, 0, TAU, 20, INK, 7.0)
			cv.draw_arc(c + Vector2(0, r * 0.15), r * 0.55, 0, TAU, 20, Ui.GOLD, 4.0)
			a.poly(PackedVector2Array([c + Vector2(0, -r * 0.85), c + Vector2(r * 0.25, -r * 0.55), c + Vector2(0, -r * 0.3), c + Vector2(-r * 0.25, -r * 0.55)]), col, 2.5)
		"mapa":
			a.poly(PackedVector2Array([c + Vector2(-r * 0.8, -r * 0.6), c + Vector2(r * 0.8, -r * 0.6), c + Vector2(r * 0.65, r * 0.6), c + Vector2(-r * 0.8, r * 0.6)]), col)
			cv.draw_dashed_line(c + Vector2(-r * 0.5, r * 0.3), c + Vector2(r * 0.3, -r * 0.2), Color(0.7, 0.2, 0.15), 2.5, 5.0)
			a.text(c + Vector2(r * 0.4, -r * 0.05), "x", int(maxf(10.0, r * 0.7)), Color(0.8, 0.15, 0.1))
		"bussola":
			a.ball(c, r * 0.75, col)
			cv.draw_circle(c, r * 0.55, Color(1, 0.97, 0.9))
			var an: = t * 2.5
			a.poly(PackedVector2Array([c + Vector2.from_angle(an) * r * 0.5, c + Vector2.from_angle(an + PI / 2) * r * 0.1, c - Vector2.from_angle(an) * r * 0.5, c - Vector2.from_angle(an + PI / 2) * r * 0.1]), Color(0.85, 0.15, 0.1), 1.5)
		"ovo_ouro":
			a.ell(c, r * 0.6 + 3, r * 0.8 + 3, INK)
			a.ell(c, r * 0.6, r * 0.8, col)
			a.ell(c + Vector2(-r * 0.2, -r * 0.3), r * 0.15, r * 0.25, Color(1, 1, 0.85, 0.8))
		"algodao":
			for k4 in 4:
				a.ball(c + Vector2(-r * 0.45 + k4 * r * 0.3, -(k4 % 2) * r * 0.25), r * 0.38, col)
		"pena_dourada":
			a.poly(PackedVector2Array([c + Vector2(r * 0.2, -r * 1.0), c + Vector2(r * 0.6, -r * 0.2), c + Vector2(-r * 0.3, r * 0.9), c + Vector2(-r * 0.35, r * 0.1)]), col)
			cv.draw_line(c + Vector2(r * 0.3, -r * 0.7), c + Vector2(-r * 0.5, r * 1.0), Color(0.75, 0.5, 0.1), 3.0)
		"harpa":
			cv.draw_arc(c + Vector2(r * 0.1, 0), r * 0.75, -PI * 0.5, PI * 0.5, 14, INK, 7.0)
			cv.draw_arc(c + Vector2(r * 0.1, 0), r * 0.75, -PI * 0.5, PI * 0.5, 14, Ui.GOLD, 4.0)
			cv.draw_line(c + Vector2(r * 0.1, -r * 0.75), c + Vector2(r * 0.1, r * 0.75), INK, 5.0)
			for k5 in 3:
				cv.draw_line(c + Vector2(r * 0.1, -r * 0.4 + k5 * r * 0.4), c + Vector2(r * 0.7, -r * 0.4 + k5 * r * 0.4), col.darkened(0.3), 2.0)
		_:
			a.ball(c, r * 0.7, col)


# Cenário do Castelo das Nuvens: céu, nuvens fofas, torres brancas e piso de nuvem.
static func castelo(a: Variant, ar: Rect2) -> void:
	var cv: CanvasItem = a.cv
	a._grad(Rect2(ar.position.x, ar.position.y, ar.size.x, 340 - ar.position.y), Color(0.45, 0.68, 0.95), Color(0.85, 0.92, 1.0))
	var x: = floorf(ar.position.x / 260.0) * 260.0 - 60.0
	var k: = 0
	while x < ar.end.x + 260.0:
		var tx: = x + 130.0
		var th: = 170.0 + (k % 3) * 30.0
		a.box(Rect2(tx - 34, 330 - th, 68, th), Color(0.96, 0.95, 1.0), 4.0)
		a.tri(Vector2(tx - 46, 330 - th), Vector2(tx, 330 - th - 70), Vector2(tx + 46, 330 - th), Color(0.55, 0.6, 0.95))
		cv.draw_line(Vector2(tx, 330 - th - 70), Vector2(tx, 330 - th - 100), INK, 3.0)
		a.poly(PackedVector2Array([Vector2(tx, 330 - th - 100), Vector2(tx + 30, 330 - th - 92), Vector2(tx, 330 - th - 84)]), Color(1.0, 0.75, 0.2), 2.0)
		a.box(Rect2(tx - 12, 330 - th + 40, 24, 36), Color(0.35, 0.45, 0.8), 3.0)
		for c2 in 4:
			var cc: = Vector2(x + c2 * 70.0, 70.0 + (c2 % 2) * 40.0 + (k % 2) * 30.0)
			cv.draw_circle(cc, 28.0, Color(1, 1, 1, 0.85))
			cv.draw_circle(cc + Vector2(26, 6), 22.0, Color(1, 1, 1, 0.85))
		x += 260.0
		k += 1
	a._grad(Rect2(ar.position.x, 330, ar.size.x, ar.end.y - 330), Color(0.95, 0.97, 1.0), Color(0.78, 0.84, 0.98))
	var bx: = floorf(ar.position.x / 90.0) * 90.0
	while bx < ar.end.x + 90.0:
		cv.draw_circle(Vector2(bx, 336), 34.0, Color(1, 1, 1))
		bx += 90.0
	cv.draw_rect(Rect2(ar.position.x, 400, ar.size.x, 6), Color(0.85, 0.75, 0.35, 0.8))
