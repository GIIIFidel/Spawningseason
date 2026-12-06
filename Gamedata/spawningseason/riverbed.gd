extends Node3D

const POOLS := [Vector2(-2.65,-2.5),Vector2(2.5,-7),Vector2(-2.15,-9.5)]
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var bed_material: ShaderMaterial
var water: MeshInstance3D

func height(x: float,z: float) -> float:
	var bank := absf(x-1.1*sin(z*0.13))-4.6
	return -1.35 + 0.24*noise.get_noise_2d(x*3,z*3) + clampf(bank,0,7)*0.83

func surface_material(source: Shader) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = source
	return mat

func _ready():
	rng.seed = 3619
	noise.frequency = 0.19
	var terrain := SurfaceTool.new()
	terrain.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(-64,17):
		for x in range(-18,19):
			var y := height(x,z)
			var shade := clampf(0.48+0.5*noise.get_noise_2d(x*2,z*2),0,1)
			terrain.set_color(Color("30433e").lerp(Color("928166"),shade) if y<1.9 else Color("304837").lerp(Color("686c40"),shade))
			terrain.add_vertex(Vector3(x,y,z))
	for row in 80:
		for col in 36:
			var i := row*37+col
			for idx in [i,i+1,i+37,i+1,i+38,i+37]:
				terrain.add_index(idx)
	terrain.generate_normals()
	var bed := MeshInstance3D.new()
	bed.mesh = terrain.commit()
	bed_material = surface_material(preload("res://riverbed.gdshader"))
	bed.material_override = bed_material
	add_child(bed)
	var rock := SphereMesh.new()
	rock.radial_segments = 9
	rock.rings = 4
	var pebbles := batch(rock,9000)
	for i in pebbles.instance_count:
		var x := rng.randf_range(-9,9)
		var z := rng.randf_range(-50,12)
		var size := rng.randf_range(0.11,0.56)
		place(pebbles,i,Vector3(x,height(x,z),z),Vector3(size*1.6,size*0.73,size),Color("5c695d").lerp(Color("b7a380"),rng.randf()))
	var rocks := batch(rock,POOLS.size())
	for i in POOLS.size():
		var p: Vector2 = POOLS[i]
		place(rocks,i,Vector3(p.x,-0.83,p.y-1),Vector3(2.2,1.4,1.5),Color("66705e"))
	var pine := CylinderMesh.new()
	pine.top_radius = 0
	pine.bottom_radius = 0.5
	pine.height = 1
	pine.radial_segments = 8
	var branches := batch(pine,960)
	for tree in 320:
		var x := rng.randf_range(10,17)*(-1 if tree%2 else 1)
		var z := rng.randf_range(-60,14)
		var h := rng.randf_range(2.5,6.2)
		for layer in 3:
			var width := h*(0.53-0.095*layer)
			place(branches,tree*3+layer,Vector3(x,height(x,z)+h*(0.35+0.22*layer),z),Vector3(width,h*0.68,width),Color("1e423a").lerp(Color("54755a"),rng.randf()*0.7))
	var grass := batch(pine,2200)
	for group in 440:
		var x := rng.randf_range(-7,7)
		var z := rng.randf_range(-40,10)
		for blade in 5:
			var dx := x+rng.randf_range(-0.16,0.16)
			var h := rng.randf_range(0.2,0.65)
			place(grass,group*5+blade,Vector3(dx,height(dx,z)+h*0.47,z+0.04*blade),Vector3(0.075,h,0.075),Color("617d42"))
	water = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(25,80)
	plane.subdivide_width = 75
	plane.subdivide_depth = 180
	water.mesh = plane
	water.position = Vector3(0,1.42,-24)
	water.material_override = surface_material(preload("res://water.gdshader"))
	add_child(water)

func batch(mesh: PrimitiveMesh, count: int) -> MultiMesh:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mesh.material = mat
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_colors = true
	instances.mesh = mesh
	instances.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = instances
	add_child(node)
	return instances

func place(batch_mesh: MultiMesh,i: int,pos: Vector3,size: Vector3,tint: Color):
	var basis := Basis(Vector3.UP,rng.randf()*TAU)*Basis.from_scale(size)
	batch_mesh.set_instance_transform(i,Transform3D(basis,pos))
	batch_mesh.set_instance_color(i,tint)

func set_river_time(seconds: float):
	bed_material.set_shader_parameter("river_time",seconds)
	water.material_override.set_shader_parameter("river_time",seconds)

