extends Node3D


const L = preload("res://scripts/lib.gd")
const N: = 32


static func cell_center(x: float, y: float) -> Vector3:
	return Vector3(x - N / 2.0, 0, y - N / 2.0)



static func footprint_center(x: int, y: int, size: Vector2i) -> Vector3:
	return Vector3(x + size.x / 2.0 - N / 2.0, 0, y + size.y / 2.0 - N / 2.0)


static func world_to_cell(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x + N / 2.0)), int(floor(p.z + N / 2.0)))


func build(land: Dictionary, green: = Color(0.42, 0.76, 0.26)) -> void :
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dirs: = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for c: Vector2i in land:
		var o: = cell_center(c.x, c.y)
		var p00: = o
		var p10: = o + Vector3(1, 0, 0)
		var p01: = o + Vector3(0, 0, 1)
		var p11: = o + Vector3(1, 0, 1)
		st.set_color(green)
		st.set_uv(Vector2(1, 3))
		L._tri(st, p00, p10, p11, Vector3.UP)
		L._tri(st, p00, p11, p01, Vector3.UP)

		for d: Vector2i in dirs:
			if land.has(c + d):
				continue
			var a: Vector3
			var b: Vector3
			if d.x == 1:
				a = p10;b = p11
			elif d.x == -1:
				a = p00;b = p01
			elif d.y == 1:
				a = p01;b = p11
			else:
				a = p00;b = p10
			var out: = Vector3(d.x, 0, d.y)
			var down: = Vector3(0, -3.2, 0)
			st.set_uv(Vector2(0, 0))
			L._tri(st, a, b, b + down, out)
			L._tri(st, a, b + down, a + down, out)

			var a1: = a + down
			var b1: = b + down
			var a2: = Vector3(a.x * 0.8, -7.0 - _jag(a), a.z * 0.8)
			var b2: = Vector3(b.x * 0.8, -7.0 - _jag(b), b.z * 0.8)
			var a3: = Vector3(a.x * 0.38, -11.5 - _jag(a) * 1.5, a.z * 0.22)
			var b3: = Vector3(b.x * 0.38, -11.5 - _jag(b) * 1.5, b.z * 0.22)
			var mid: = (a + b) * 0.5
			var rad: = Vector3(mid.x, 0, mid.z).normalized() - Vector3(0, 0.6, 0)
			L._tri(st, a1, b1, b2, rad)
			L._tri(st, a1, b2, a2, rad)
			L._tri(st, a2, b2, b3, rad)
			L._tri(st, a2, b3, a3, rad)
			L._tri(st, a3, b3, Vector3(0, -16.0, 0), rad)
	st.generate_normals()
	var tm: = ShaderMaterial.new()
	tm.shader = load("res://shaders/terrain.gdshader")
	tm.set_shader_parameter("noise_tex", L.noise_tex())
	var top: = MeshInstance3D.new()
	top.mesh = st.commit()
	top.material_override = tm
	add_child(top)


static func _jag(p: Vector3) -> float:
	return fposmod(sin(p.x * 12.9898 + p.z * 78.233) * 43758.5453, 1.0) * 2.2
