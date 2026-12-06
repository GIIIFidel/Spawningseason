extends Node3D

# Elliptical cross sections from snout to caudal peduncle.
const SECTIONS := [
	Vector3(-0.77,0.045,0.06), Vector3(-0.69,0.16,0.14),
	Vector3(-0.51,0.235,0.22), Vector3(-0.25,0.245,0.23),
	Vector3(0.02,0.215,0.20), Vector3(0.35,0.145,0.145),
	Vector3(0.62,0.069,0.085), Vector3(0.78,0.035,0.064)
]
var skin := SurfaceTool.new()
func _ready():
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 24
	for i in SECTIONS.size():
		var section: Vector3 = SECTIONS[i]
		for j in sides:
			var a := TAU*j/sides
			var up := sin(a)
			var tint := Color("cec4a1").lerp(Color("556653"),smoothstep(-0.75,0.76,up))
			if i>=2 and up>0.25 and (i*3+j*5)%7<2:
				tint = tint.darkened(0.32)
			skin.set_color(tint)
			skin.add_vertex(Vector3(cos(a)*section.y,up*section.z,section.x))
	for i in SECTIONS.size()-1:
		for j in sides:
			var k := (j+1)%sides
			for index in [i*sides+j,(i+1)*sides+j,i*sides+k,i*sides+k,(i+1)*sides+j,(i+1)*sides+k]:
				skin.add_index(index)
	skin.generate_normals()
	var model := MeshInstance3D.new()
	model.mesh = skin.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.45
	model.material_override = mat
	add_child(model)
