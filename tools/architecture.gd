extends RefCounted


static func arch(fill):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 40:
		var x = -2.5 + i * 5.0 / 40
		var xx = -2.5 + (i + 1) * 5.0 / 40
		var y = 4.0 + 3.6 * pow(maxf(0, 1 - absf(x) / 2.5), 0.65)
		var yy = 4.0 + 3.6 * pow(maxf(0, 1 - absf(xx) / 2.5), 0.65)
		var a = Vector3(x, y, 0.08)
		var b = Vector3(xx, yy, 0.08)
		var c = Vector3(xx, 8.3 if fill else yy + 0.22, 0.08)
		var d = Vector3(x, 8.3 if fill else y + 0.22, 0.08)
		for point in [a, b, c, a, c, d]:
			st.add_vertex(point)
		for point in [
			a + Vector3(0, 0, -0.22),
			d + Vector3(0, 0, -0.22),
			c + Vector3(0, 0, -0.22),
			a + Vector3(0, 0, -0.22),
			c + Vector3(0, 0, -0.22),
			b + Vector3(0, 0, -0.22)
		]:
			st.add_vertex(point)
		for point in [
			a, a + Vector3(0, 0, -0.22), b + Vector3(0, 0, -0.22), a, b + Vector3(0, 0, -0.22), b
		]:
			st.add_vertex(point)
	st.generate_normals()
	return st.commit()
