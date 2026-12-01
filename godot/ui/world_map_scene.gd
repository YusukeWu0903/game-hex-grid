extends Node3D
var materials = {}
var world: Node3D
var town: Node3D
var flags = {}
var landmarks = {}
var sites = preload("res://core/catalog.gd").data().landmarks
var town_places = {"barracks":Vector3(-3.4,0,-0.5),"tavern":Vector3(3.3,0,-0.6)}
var ring: MeshInstance3D
func material(color: String) -> StandardMaterial3D:
	if not materials.has(color):
		var m = StandardMaterial3D.new()
		m.albedo_color = Color(color)
		m.roughness = 1.0
		materials[color] = m
	return materials[color]
func shape(parent, mesh: Mesh, pos: Vector3, color: String) -> MeshInstance3D:
	var node = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material(color)
	node.position = pos
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node
func box(parent, pos: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	var mesh = BoxMesh.new()
	mesh.size = size
	return shape(parent,mesh,pos,color)
func cone(parent, pos: Vector3, radius: float, height: float, color: String, top: float = 0.0) -> MeshInstance3D:
	var mesh = CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 6
	return shape(parent,mesh,pos,color)
func road(parent, a: Vector3, b: Vector3, width: float, color: String, y: float = 0.04) -> void:
	var center = (a+b)/2.0
	center.y = y
	var node = box(parent,center,Vector3(width,0.05,a.distance_to(b)),color)
	node.rotation.y = atan2(b.x-a.x,b.z-a.z)
func tree(parent, at: Vector3, scale_value: float = 1.0) -> void:
	box(parent,at+Vector3(0,0.35*scale_value,0),Vector3(0.15,0.7,0.15)*scale_value,"69553d")
	cone(parent,at+Vector3(0,1.05*scale_value,0),0.65*scale_value,1.5*scale_value,"3d6250")
	cone(parent,at+Vector3(0,1.65*scale_value,0),0.46*scale_value,1.15*scale_value,"597951")
func house(parent, at: Vector3, size_value: float, roof: String) -> void:
	box(parent,at+Vector3(0,0.55*size_value,0),Vector3(1.5,1.1,1.3)*size_value,"d9ccab")
	var top = cone(parent,at+Vector3(0,1.35*size_value,0),1.2*size_value,0.9*size_value,roof)
	top.mesh.radial_segments = 4
	top.rotation.y = PI/4.0
	box(parent,at+Vector3(0,0.32*size_value,0.66*size_value),Vector3(0.4,0.64,0.04)*size_value,"66513c")
	box(parent,at+Vector3(0.45*size_value,0.7*size_value,0.67*size_value),Vector3(0.26,0.28,0.05)*size_value,"e8ba63")
func flag(parent, at: Vector3, color: String) -> MeshInstance3D:
	box(parent,at+Vector3(0,1.1,0),Vector3(0.08,2.2,0.08),"dccaa6")
	return box(parent,at+Vector3(0.4,1.9,0),Vector3(0.8,0.5,0.06),color)
func _ready() -> void:
	for id in sites:
		landmarks[id] = Vector3(sites[id].x,0,sites[id].z)
	world = Node3D.new()
	add_child(world)
	town = Node3D.new()
	add_child(town)
	terrain_slice()
	model_parent = world
	var city = landmarks.town
	for placement in [Vector3(-0.9,0,-0.5),Vector3(0.8,0,-0.65),Vector3(-1.25,0,0.65)]:
		miniature(city + placement,0.40 if placement.x > 0 else 0.34,placement.x * 0.18,placement.x < 0)
	for dx in [-1.65,1.65]:
		watchtower(city+Vector3(dx,0,0.95))
	for dx in [-1.1,1.1]:
		detail_box(city+Vector3(dx,0.32,0.95),Vector3(1.05,0.64,0.28),"9c967e",1)
	flag(world,city+Vector3(0,0,0.8),"477b9c")
	for id in sites:
		var at = landmarks[id]
		match sites[id].model:
			"tower":
				rally_keep(at)
			"ruin":
				treasure_ruin(at)
			"bridge":
				stone_bridge(at)
				miniature(at+Vector3(2.8,0,-0.65),0.29,-0.28,true)
			"outpost":
				miniature(at,0.43,0.15,false)
				watchtower(at+Vector3(-1.0,0,-0.55))
				for i in 8:
					round_detail(at+Vector3(-1.45+i*0.22,0.3,-0.94),0.12,0.6,"785d45",-1,3)
		if id!="town": flags[id] = flag(world,at+Vector3(-1,0,0.5),"7c827d")
	var mesh = TorusMesh.new()
	mesh.inner_radius = 1.2
	mesh.outer_radius = 1.32
	mesh.rings = 24
	mesh.ring_segments = 6
	ring = shape(world,mesh,Vector3(0,0.18,0),"ecd08b")
	ring.hide()
	model_parent = town
	build_town()
	town.hide()
# Shared, static procedural materials keep the slice self-contained and inexpensive.
var painted_materials = {}
func painted(kind: int, color: String) -> ShaderMaterial:
	var key = str(kind)+color
	if not painted_materials.has(key):
		var m = ShaderMaterial.new()
		m.shader = preload("res://ui/painted_surface.gdshader")
		m.set_shader_parameter("surface_kind",kind)
		m.set_shader_parameter("base_color",Color(color))
		painted_materials[key] = m
	return painted_materials[key]
func detail_box(at: Vector3, size_value: Vector3, color: String, kind: int = 0) -> MeshInstance3D:
	var node = box(model_parent,at,size_value,color)
	node.material_override = painted(kind,color)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return node
func round_detail(at: Vector3, radius: float, height: float, color: String, top: float = -1.0, kind: int = 0) -> MeshInstance3D:
	var node = cone(model_parent,at,radius,height,color,radius if top<0 else top)
	node.mesh.radial_segments = 16
	node.material_override = painted(kind,color)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return node
func beam(a: Vector3, b: Vector3, width: float, color: String = "68503b") -> void:
	var node = detail_box((a+b)*0.5,Vector3(width,a.distance_to(b),width),color,3)
	node.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
func roof(at: Vector3, width: float, depth: float, rise: float, color: String) -> void:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points = [Vector3(-width/2,0,-depth/2),Vector3(width/2,0,-depth/2),Vector3(0,rise,-depth/2),Vector3(-width/2,0,depth/2),Vector3(width/2,0,depth/2),Vector3(0,rise,depth/2)]
	for index in [0,2,3,3,2,5,2,1,5,5,1,4]: st.add_vertex(points[index])
	st.generate_normals()
	var node = shape(model_parent,st.commit(),at,color)
	node.material_override = painted(2,color)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var gable = SurfaceTool.new()
	gable.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in [0,1,2,3,5,4]: gable.add_vertex(points[index])
	gable.generate_normals()
	var face = shape(model_parent,gable.commit(),at,"d8c6a1")
	face.material_override = painted(0,"d8c6a1")
	for z in [-depth/2,depth/2]:
		beam(at+Vector3(0,0,z),at+Vector3(0,rise,z),0.10)
	for z in [-depth/2,depth/2]:
		beam(at+Vector3(-width/2,0,z),at+Vector3(0,rise,z),0.13)
		beam(at+Vector3(width/2,0,z),at+Vector3(0,rise,z),0.13)
	beam(at+Vector3(0,rise,-depth/2-0.08),at+Vector3(0,rise,depth/2+0.08),0.18)
func window_frame(at: Vector3) -> void:
	detail_box(at,Vector3(0.62,0.68,0.08),"493c31",3)
	detail_box(at+Vector3(0,0,0.05),Vector3(0.46,0.52,0.04),"eac888")
	for x in [-0.31,0,0.31]: detail_box(at+Vector3(x,0,0.09),Vector3(0.055,0.7,0.07),"725641",3)
	detail_box(at+Vector3(0,0,0.09),Vector3(0.6,0.055,0.06),"725641",3)
	detail_box(at+Vector3(0,-0.38,0.05),Vector3(0.78,0.1,0.22),"bca984",1)
func building(at: Vector3, tavern: bool) -> void:
	var w = 3.0 if tavern else 3.4
	var d = 2.4
	var h = 2.1 if tavern else 2.35
	var roof_color = "b35e3e" if tavern else "537c8b"
	detail_box(at+Vector3(0,0.15,0),Vector3(w+0.25,0.3,d+0.24),"a39b7e",1)
	detail_box(at+Vector3(0,h/2+0.25,0),Vector3(w,h,d),"e0cda3")
	detail_box(at+Vector3(0,0.55,0),Vector3(w+0.06,0.5,d+0.06),"b7aa8d",1)
	for x in [-w/2,0,w/2]: detail_box(at+Vector3(x,h/2+0.3,d/2+0.03),Vector3(0.13,h,0.14),"76553d",3)
	for y in [0.85,h+0.2]: detail_box(at+Vector3(0,y,d/2+0.04),Vector3(w+0.15,0.13,0.14),"76553d",3)
	for z in [-d/2,0,d/2]: detail_box(at+Vector3(w/2+0.03,h/2+0.3,z),Vector3(0.14,h,0.13),"76553d",3)
	detail_box(at+Vector3(w/2+0.04,1.5,0),Vector3(0.14,0.13,d),"76553d",3)
	roof(at+Vector3(0,h+0.3,0),w+0.65,d+0.6,1.2,roof_color)
	# Front gable plaster and crossed timber.
	var g = detail_box(at+Vector3(0,h+0.54,0),Vector3(w*0.48,0.45,d-0.08),"dbc59b")
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	detail_box(at+Vector3(0,0.8,d/2+0.10),Vector3(0.78,1.25,0.13),"514235",3)
	for x in [-0.32,0,0.32]: detail_box(at+Vector3(x,0.8,d/2+0.18),Vector3(0.035,1.2,0.02),"9a7851",3)
	round_detail(at+Vector3(0.23,0.83,d/2+0.23),0.065,0.07,"c8a259")
	for x in [-1.0,1.0]: window_frame(at+Vector3(x,1.5,d/2+0.07))
	for i in range(3): detail_box(at+Vector3(0,0.08+i*0.07,d/2+0.6-i*0.15),Vector3(1.1,0.15,0.35),"beb394",1)
	detail_box(at+Vector3(-w*0.28,h+1.1,-0.6),Vector3(0.48,1.4,0.48),"a48d73",1)
	detail_box(at+Vector3(-w*0.28,h+1.83,-0.6),Vector3(0.64,0.16,0.64),"d5c09a",1)
	if tavern:
		var awning = detail_box(at+Vector3(0,1.98,d/2+0.55),Vector3(2.25,0.10,1.1),"c6a56d")
		awning.rotation.x = 0.16
		for x in [-1.0,1.0]: beam(at+Vector3(x,0.15,d/2+1.0),at+Vector3(x,1.85,d/2+1.0),0.08)
		beam(at+Vector3(w/2,2.15,0.5),at+Vector3(w/2+0.75,2.15,0.5),0.09)
		detail_box(at+Vector3(w/2+0.55,1.8,0.5),Vector3(0.65,0.5,0.13),"74513b",3)
		# Gold tankard on the hanging sign, readable without text.
		detail_box(at+Vector3(w/2+0.55,1.8,0.59),Vector3(0.22,0.28,0.04),"dfbd73")
		for x in [-0.9,0.9]: barrel(at+Vector3(x,0,d/2+1.25))
	else:
		for x in [-1.25,1.25]:
			detail_box(at+Vector3(x,1.35,d/2+0.18),Vector3(0.38,0.95,0.04),"3f718c")
			beam(at+Vector3(x-0.1,1.12,d/2+0.22),at+Vector3(x+0.1,1.59,d/2+0.22),0.035,"e3cd95")
		beam(at+Vector3(-1.3,0.2,d/2+1.2),at+Vector3(-1.3,1.4,d/2+1.2),0.09)
		beam(at+Vector3(-0.5,0.2,d/2+1.2),at+Vector3(-0.5,1.4,d/2+1.2),0.09)
		beam(at+Vector3(-1.5,1.1,d/2+1.2),at+Vector3(-0.3,1.1,d/2+1.2),0.09)
		for x in [-1.2,-0.9,-0.6]: beam(at+Vector3(x,0.15,d/2+1.15),at+Vector3(x,1.65,d/2+1.15),0.035,"bcc5bd")
func barrel(at: Vector3) -> void:
	round_detail(at+Vector3(0,0.3,0),0.25,0.6,"94724a",-1,3)
	for y in [0.1,0.48]: round_detail(at+Vector3(0,y,0),0.26,0.055,"525b58")
func leafy_tree(at: Vector3, size_value: float = 1.0) -> void:
	beam(at,at+Vector3(0,1.5*size_value,0),0.22*size_value)
	for offset in [Vector3(-0.43,1.65,0),Vector3(0.45,1.85,0.1),Vector3(0,2.2,-0.25)]:
		var mesh = SphereMesh.new()
		mesh.radius = 0.82*size_value;mesh.height = 1.25*size_value
		mesh.radial_segments=12;mesh.rings=6
		var node=shape(model_parent,mesh,at+offset*size_value,"779154")
		node.material_override=painted(4,"75914d" if offset.x<0 else "91a65e")
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
func build_town() -> void:
	detail_box(Vector3(0,-0.65,0),Vector3(15,1.2,11),"8c7a5c",1)
	detail_box(Vector3(0,-0.05,0),Vector3(15.1,0.18,11.1),"81945a",4)
	# Broad stone streets and bordered planting beds.
	detail_box(Vector3(0,0.055,0),Vector3(2.7,0.08,10.9),"c2b491",1)
	detail_box(Vector3(0,0.06,1.25),Vector3(13.8,0.08,2.8),"c2b491",1)
	for x in [-1.45,1.45]: detail_box(Vector3(x,0.12,0),Vector3(0.16,0.16,10.7),"d5c9a8",1)
	for x in [-6.8,6.8]:
		detail_box(Vector3(x,0.8,-1),Vector3(0.4,1.6,8.5),"b2ac8f",1)
		detail_box(Vector3(x,1.64,-1),Vector3(0.55,0.15,8.6),"d8cba9",1)
	detail_box(Vector3(0,0.8,-4.8),Vector3(14,1.6,0.4),"b2ac8f",1)
	detail_box(Vector3(0,1.64,-4.8),Vector3(14,0.15,0.55),"d8cba9",1)
	for x in range(-6,7,2): detail_box(Vector3(x,1.85,-4.8),Vector3(0.65,0.45,0.6),"c8bda0",1)
	building(town_places.barracks,false)
	building(town_places.tavern,true)
	for x in [-5.7,5.7]:
		leafy_tree(Vector3(x,0,3.1),1.0)
		leafy_tree(Vector3(x,0,-3.6),0.8)
	# Gate towers and joined lintel; camera remains exactly the prior angle.
	for x in [-1.95,1.95]:
		detail_box(Vector3(x,1.15,4.3),Vector3(1.0,2.3,1.0),"b9b194",1)
		detail_box(Vector3(x,2.28,4.3),Vector3(1.15,0.18,1.15),"e0ceaa",1)
		roof(Vector3(x,2.4,4.3),1.4,1.4,0.65,"537c8b")
		detail_box(Vector3(x,1.45,4.82),Vector3(0.17,0.6,0.05),"454d44")
	beam(Vector3(-1.5,2.0,4.3),Vector3(1.5,2.0,4.3),0.22)
	# Fountain: stone coping, water surface and tiered pedestal.
	round_detail(Vector3(0,0.16,-2.5),1.0,0.3,"bcb99a",-1,1)
	round_detail(Vector3(0,0.33,-2.5),0.85,0.08,"609ca2",-1,5)
	var rim=TorusMesh.new();rim.inner_radius=0.84;rim.outer_radius=1.02;rim.rings=24;rim.ring_segments=8
	var coping=shape(town,rim,Vector3(0,0.36,-2.5),"dcd1b0")
	coping.material_override=painted(1,"dcd1b0")
	round_detail(Vector3(0,0.65,-2.5),0.17,0.8,"c7c0a1",-1,1)
	round_detail(Vector3(0,0.99,-2.5),0.46,0.12,"ddd0ab",-1,1)
	round_detail(Vector3(0,1.1,-2.5),0.1,0.2,"7db5b4")
	# Deterministic flowers, shrubs and modest props; no per-frame animation.
	var rng=RandomNumberGenerator.new();rng.seed=871
	for i in range(32):
		var side=-1.0 if i%2==0 else 1.0
		var at=Vector3(side*rng.randf_range(2.5,6.3),0.06,rng.randf_range(3.1,4.8))
		round_detail(at+Vector3(0,0.09,0),0.13,0.16,"788a46",0.05,4)
		if i%3==0: round_detail(at+Vector3(0,0.19,0),0.08,0.08,"dfbb82" if i%2==0 else "d5a6a1",0.04)
	for x in [-5.4,5.4]:
		detail_box(Vector3(x,0.45,1.95),Vector3(0.85,0.12,0.35),"92734c",3)
		for dx in [-0.3,0.3]: detail_box(Vector3(x+dx,0.24,1.95),Vector3(0.1,0.45,0.3),"685840",3)
func set_view(in_town: bool) -> void:
	world.visible = not in_town
	town.visible = in_town
func select(id: String) -> void:
	ring.visible = landmarks.has(id)
	if ring.visible: ring.position = landmarks[id]+Vector3(0,0.18,0)
func update_flags(progress: Dictionary) -> void:
	for id in flags:
		var color = "477b9c" if progress.get(id,{}).get("completed",false) else ("c5a04f" if preload("res://core/campaign.gd").unlocked(id,progress) else "7c827d")
		flags[id].material_override = material(color)

var crossing: Vector3
var model_parent: Node3D

func miniature(at: Vector3, factor: float, angle: float, tavern: bool) -> void:
	var group = Node3D.new()
	world.add_child(group)
	group.position = at
	group.scale = Vector3.ONE * factor
	group.rotation.y = angle
	model_parent = group
	building(Vector3.ZERO,tavern)
	model_parent = world

func watchtower(at: Vector3) -> void:
	round_detail(at+Vector3.UP*0.58,0.40,1.16,"ad9e82",-1,1)
	round_detail(at+Vector3.UP*1.19,0.47,0.16,"c3b593",-1,1)
	round_detail(at+Vector3.UP*1.50,0.52,0.55,"596d76",0,2)
	detail_box(at+Vector3(0,0.85,0.395),Vector3(0.09,0.30,0.02),"403d36")

func rally_keep(at: Vector3) -> void:
	round_detail(at+Vector3.UP*0.13,1.1,0.26,"988b73",1.03,1)
	round_detail(at+Vector3.UP*1.21,0.96,1.94,"a99b81",0.8,1)
	round_detail(at+Vector3.UP*2.24,0.84,0.24,"b3a78d",1.03,1)
	round_detail(at+Vector3.UP*2.39,1.04,0.14,"cfba95",-1,1)
	for i in 12:
		var angle = TAU*i/12
		var radial = Vector3(sin(angle),0,cos(angle))
		var merlon = detail_box(at+radial*0.91+Vector3.UP*2.61,Vector3(0.29,0.36,0.24),"b6a88d",1)
		merlon.rotation.y = angle
		if i%3 == 0:
			var slit = detail_box(at+radial*0.88+Vector3.UP*1.33,Vector3(0.1,0.4,0.045),"423d32")
			slit.rotation.y = angle
	detail_box(at+Vector3(0,0.55,0.93),Vector3(0.5,0.85,0.12),"604936",3)
	for i in 3:
		detail_box(at+Vector3(0,0.05+i*0.05,1.36-i*0.14),Vector3(0.78,0.10+i*0.09,0.2),"b3a387",1)
	round_detail(at+Vector3.UP*2.99,0.045,1.12,"6b5136",-1,3)
	detail_box(at+Vector3(0.34,3.31,0),Vector3(0.65,0.36,0.055),"506f84")
	detail_box(at+Vector3(0.18,3.31,0.032),Vector3(0.065,0.34,0.01),"c8af76")

func treasure_ruin(at: Vector3) -> void:
	# Stepped island plinth reaches the channel bed even along the eroded bank.
	for i in 3:
		detail_box(at+Vector3(0,-0.43+i*0.4,0),Vector3(2.92-i*0.19,0.56 if i==0 else 0.43,2.32-i*0.19),"9a927a",1)
	var floor_y = 0.585
	for side in [-1,1]:
		var base = at+Vector3(side*0.81,floor_y,-0.38)
		detail_box(base+Vector3.UP*0.12,Vector3(0.61,0.24,0.68),"b4aa8d",1)
		round_detail(base+Vector3.UP*0.68,0.25,1.0,"b6ac91",0.22,1)
		detail_box(base+Vector3.UP*1.24,Vector3(0.54,0.2,0.57),"c5b899",1)
	# A chipped crown, with the arch springing from both surviving columns.
	for i in 11:
		var angle = PI*(i+0.5)/11
		var arch = detail_box(at+Vector3(0.81*cos(angle),floor_y+1.31+0.79*sin(angle),-0.38),Vector3(0.25,0.32 if i!=4 else 0.22,0.44),"b4a68a",1)
		arch.rotation.z = angle-PI*0.5
	var stump = at+Vector3(-0.93,floor_y,0.63)
	round_detail(stump+Vector3.UP*0.18,0.22,0.36,"968f79",-1,1)
	var drum = round_detail(stump+Vector3(0.38,0.20,-0.07),0.18,0.44,"aca58c",-1,1)
	drum.rotation.z = 1.32
	var chest = at+Vector3(0.28,floor_y+0.19,0.44)
	detail_box(chest,Vector3(0.74,0.38,0.47),"865c37",3)
	detail_box(chest+Vector3.UP*0.20,Vector3(0.78,0.11,0.49),"a27b48",3)
	for dx in [-0.24,0.24]:
		detail_box(chest+Vector3(dx,0.035,0),Vector3(0.07,0.46,0.50),"ba9b56")
	detail_box(chest+Vector3(0,0.07,0.247),Vector3(0.12,0.13,0.04),"d4b467")

func stone_bridge(at: Vector3) -> void:
	# Ring of individual voussoirs leaves the water visible through the arch.
	for dz in [-0.55,0.55]:
		for i in 19:
			var angle = PI * (i+0.5)/19.0
			var block = detail_box(at+Vector3(1.5*cos(angle),-0.60+1.18*sin(angle),dz),Vector3(0.36,0.39,0.23),"b6aa8c",1)
			block.rotation.z = atan2(-1.18*cos(angle),1.5*sin(angle))
	for i in range(-10,11):
		var x = i*0.20
		var y = 0.12+0.52*maxf(0,1.0-pow(x/2.0,2))
		detail_box(at+Vector3(x,y,0),Vector3(0.22,0.14,1.26),"bcab8a",1)
		for dz in [-0.62,0.62]:
			detail_box(at+Vector3(x,y+0.19,dz),Vector3(0.22,0.32,0.14),"aa9d83",1)

func river_x(z: float) -> float:
	return crossing.x + 0.42*(z-crossing.z)+0.25*sin((z-crossing.z)*0.9)

func terrain_point(x: float,z: float) -> Vector3:
	var bank = smoothstep(0.58,1.16,absf(x-river_x(z)))
	var ridge = smoothstep(4.8,7.6,-z)*(1.2+0.6*cos(x*1.8)+0.5*sin(x*0.76+z))
	return Vector3(x,lerpf(-0.82,0.0,bank)+ridge*bank,z)

func terrain_slice() -> void:
	model_parent = world
	for id in sites:
		if sites[id].model == "bridge": crossing = landmarks[id]
	detail_box(Vector3(0,-1.30,0),Vector3(24,0.92,16),"857256",1)
	var surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in 64:
		for ix in 96:
			var x = ix*0.25-12
			var z = iz*0.25-8
			for offset in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				surface.add_vertex(terrain_point(x+offset.x*0.25,z+offset.y*0.25))
	surface.generate_normals()
	var hills = shape(world,surface.commit(),Vector3.ZERO,"86915f")
	hills.material_override = painted(4,"86915f")
	var cliffs = SurfaceTool.new()
	cliffs.begin(Mesh.PRIMITIVE_TRIANGLES)
	for endpoints in [[Vector2(-12,-8),Vector2(12,-8),96],[Vector2(12,-8),Vector2(12,8),64],[Vector2(12,8),Vector2(-12,8),96],[Vector2(-12,8),Vector2(-12,-8),64]]:
		for j in endpoints[2]:
			var a: Vector2 = endpoints[0].lerp(endpoints[1],float(j)/endpoints[2])
			var b: Vector2 = endpoints[0].lerp(endpoints[1],float(j+1)/endpoints[2])
			var top_a = terrain_point(a.x,a.y)
			var top_b = terrain_point(b.x,b.y)
			var low_a = Vector3(a.x,-0.86,a.y)
			var low_b = Vector3(b.x,-0.86,b.y)
			for vertex in [top_b,top_a,low_a,top_b,low_a,low_b]: cliffs.add_vertex(vertex)
	cliffs.generate_normals()
	var edge = shape(world,cliffs.commit(),Vector3.ZERO,"968569")
	edge.material_override = painted(0,"968569")
	var water = box(world,Vector3(0,-0.52,0),Vector3(23.98,0.04,15.98),"62968d")
	water.material_override = painted(5,"62968d")
	var routes = []
	for id in sites:
		for target in sites[id].links:
			var a: Vector3 = landmarks[id]
			var b: Vector3 = landmarks[target]
			if routes.has([b,a]): continue
			routes.append([a,b])
			var last = a
			for j in range(1,17):
				var t = j/16.0
				var next = a.lerp(b,t)
				next += Vector3(b.z-a.z,0,a.x-b.x).normalized()*sin(t*PI)*0.67
				var mid = (last+next)*0.5
				if absf(mid.x-river_x(mid.z))>0.96:
					road(world,last,next,0.48,"c7b48a",0.035)
				last = next
	var rng = RandomNumberGenerator.new()
	rng.seed = 426
	for i in 135:
		var at = terrain_point(rng.randf_range(-11.5,11.5),rng.randf_range(-7.7,7.6))
		if absf(at.x-river_x(at.z))<1.5: continue
		var clear = true
		for pos in landmarks.values():
			if at.distance_to(pos)<2.2: clear=false
		for route in routes:
			if Geometry3D.get_closest_point_to_segment(at,route[0],route[1]).distance_to(at)<1.35: clear=false
		if clear: tree(world,at,rng.randf_range(0.42,0.89))
