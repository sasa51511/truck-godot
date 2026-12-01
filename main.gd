extends Node3D
# Truck game v2: real GLB truck, PBR road/grass, HDRI sky, forests. Built in code.
const TILE := 40.0
const NT := 14
var truck: Node3D
var cam: Camera3D
var speed := 0.0
var demo_tt := 0.0
var demo_tz := 0.0
var gas := false
var brake := false
var steer := 0.0
var lbl: Label
var tiles: Array = []
var kl := false
var kr := false
var wsteer := 0.0
var camview := 0
var cab_pos := Vector3(-0.5, 2.7, -4.0)
var wheel_ui
var dial

func _tex(p: String) -> Texture2D:
	if ResourceLoader.exists(p):
		return load(p)
	return null

func _ready() -> void:
	env = Environment.new()
	var sky := Sky.new()
	var sm: Material
	var hdr := _tex("res://assets/sky.hdr")
	if hdr:
		var pm := PanoramaSkyMaterial.new()
		pm.panorama = hdr
		sm = pm
	else:
		var psm := ProceduralSkyMaterial.new()
		psm.sky_top_color = Color(0.25, 0.45, 0.8)
		sm = psm
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.95, 0.72, 0.55)
	env.fog_density = 0.0045
	env.fog_sky_affect = 0.45
	env.glow_enabled = true
	env.glow_intensity = 0.4
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-11, -25, 0)
	sun.light_color = Color(1.0, 0.6, 0.32)
	sun.light_energy = 2.4
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 140.0
	add_child(sun)

	var road_m := StandardMaterial3D.new()
	road_m.albedo_texture = _tex("res://assets/asphalt_d.jpg")
	road_m.normal_enabled = true
	road_m.normal_texture = _tex("res://assets/asphalt_n.jpg")
	road_m.uv1_scale = Vector3(2.0, 10.0, 1.0)
	road_m.roughness = 0.38
	road_m.metallic_specular = 0.9
	road_mat = road_m
	var grass_m := StandardMaterial3D.new()
	grass_m.albedo_texture = _tex("res://assets/grass_d.jpg")
	grass_m.albedo_color = Color(0.75, 0.95, 0.6)
	grass_m.normal_enabled = true
	grass_m.normal_texture = _tex("res://assets/grass_n.jpg")
	grass_m.uv1_scale = Vector3(40.0, 5.0, 1.0)
	grass_m.roughness = 1.0
	var line_m := StandardMaterial3D.new()
	line_m.albedo_color = Color(0.92, 0.92, 0.88)
	line_m.roughness = 0.6
	var edge_m := StandardMaterial3D.new()
	edge_m.albedo_color = Color(0.9, 0.9, 0.85)
	var rail_m := StandardMaterial3D.new()
	rail_m.albedo_color = Color(0.7, 0.72, 0.75)
	rail_m.metallic = 0.8
	rail_m.roughness = 0.35
	var hill_m := StandardMaterial3D.new()
	hill_m.albedo_color = Color(0.3, 0.42, 0.28)
	hill_m.roughness = 1.0
	var pole_m := StandardMaterial3D.new()
	pole_m.albedo_color = Color(0.35, 0.3, 0.26)
	var bush_mesh := SphereMesh.new()
	bush_mesh.radius = 0.9
	bush_mesh.height = 1.3
	bush_mesh.radial_segments = 8
	bush_mesh.rings = 4
	var bush_m := StandardMaterial3D.new()
	bush_m.albedo_color = Color(0.17, 0.36, 0.13)
	bush_m.roughness = 1.0
	var tree_mesh := _make_tree_mesh()
	var broad_mesh := _make_broad_mesh()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(NT):
		var t := Node3D.new()
		t.position = Vector3(0, 0, -i * TILE)
		add_child(t)
		tiles.append(t)
		var r := MeshInstance3D.new()
		var pr := PlaneMesh.new()
		pr.size = Vector2(9.0, TILE)
		r.mesh = pr
		r.material_override = road_m
		r.position.y = 0.02
		t.add_child(r)
		var g := MeshInstance3D.new()
		var pg := PlaneMesh.new()
		pg.size = Vector2(400.0, TILE)
		g.mesh = pg
		g.material_override = grass_m
		t.add_child(g)
		for sx in [-1, 1]:
			var e := MeshInstance3D.new()
			var be := BoxMesh.new()
			be.size = Vector3(0.18, 0.02, TILE)
			e.mesh = be
			e.material_override = edge_m
			e.position = Vector3(sx * 4.1, 0.04, 0)
			t.add_child(e)
			for k in range(8):
				var p := MeshInstance3D.new()
				var bp := BoxMesh.new()
				bp.size = Vector3(0.12, 0.7, 0.12)
				p.mesh = bp
				p.material_override = rail_m
				p.position = Vector3(sx * 5.4, 0.45, -TILE / 2.0 + k * 5.0 + 2.5)
				t.add_child(p)
			var rl := MeshInstance3D.new()
			var br := BoxMesh.new()
			br.size = Vector3(0.1, 0.32, TILE)
			rl.mesh = br
			rl.material_override = rail_m
			rl.position = Vector3(sx * 5.35, 0.7, 0)
			t.add_child(rl)
		for k in range(4):
			var d := MeshInstance3D.new()
			var bd := BoxMesh.new()
			bd.size = Vector3(0.15, 0.02, 3.0)
			d.mesh = bd
			d.material_override = line_m
			d.position = Vector3(0, 0.04, -TILE / 2.0 + k * 10.0 + 5.0)
			t.add_child(d)
		var bm := MultiMesh.new()
		bm.transform_format = MultiMesh.TRANSFORM_3D
		bm.mesh = bush_mesh
		var nb := 0 if i % 7 == 5 or i % 7 == 1 else 30
		bm.instance_count = nb
		for n in range(nb):
			var sd := 1.0 if rng.randf() < 0.5 else -1.0
			var bs := rng.randf_range(0.7, 1.8)
			bm.set_instance_transform(n, Transform3D(Basis().scaled(Vector3(bs, bs * 0.8, bs)), Vector3(sd * rng.randf_range(6.6, 14.0), 0.4, rng.randf_range(-TILE / 2.0, TILE / 2.0))))
		var bmi := MultiMeshInstance3D.new()
		bmi.multimesh = bm
		bmi.material_override = bush_m
		t.add_child(bmi)
		for hh in range(2):
			var hl := MeshInstance3D.new()
			var hs := SphereMesh.new()
			hs.radius = 1.0
			hs.height = 1.0
			hs.radial_segments = 14
			hs.rings = 6
			hl.mesh = hs
			hl.material_override = hill_m
			var hsd := -1.0 if hh == 0 else 1.0
			hl.scale = Vector3(rng.randf_range(60.0, 130.0), rng.randf_range(18.0, 50.0), rng.randf_range(40.0, 70.0))
			hl.position = Vector3(hsd * rng.randf_range(120.0, 200.0), -3.0, rng.randf_range(-TILE / 2.0, TILE / 2.0))
			t.add_child(hl)
		if i % 2 == 0:
			var pl := MeshInstance3D.new()
			var pb := CylinderMesh.new()
			pb.top_radius = 0.1
			pb.bottom_radius = 0.14
			pb.height = 9.0
			pb.radial_segments = 6
			pl.mesh = pb
			pl.material_override = pole_m
			pl.position = Vector3(7.2, 4.5, 0)
			t.add_child(pl)
			var arm := MeshInstance3D.new()
			var ab2 := BoxMesh.new()
			ab2.size = Vector3(2.2, 0.12, 0.12)
			arm.mesh = ab2
			arm.material_override = pole_m
			arm.position = Vector3(6.2, 8.8, 0)
			t.add_child(arm)
		if i % 7 == 2:
			_town_tile(t, rng, true)
		elif i % 7 == 3:
			_town_tile(t, rng, false)
		elif i % 7 == 5:
			_depot_tile(t, rng)
		elif i % 7 == 4:
			_bridge_tile(t, rng)
		elif i % 7 == 1:
			_tunnel_tile(t, rng)
		# roadside houses, palms and signs
		var house_cols := [Color(0.88, 0.8, 0.65), Color(0.92, 0.9, 0.85), Color(0.85, 0.62, 0.4), Color(0.78, 0.7, 0.58), Color(0.7, 0.8, 0.85)]
		for hn2 in range(0 if i % 7 == 2 or i % 7 == 3 or i % 7 == 4 or i % 7 == 1 else 2):
			var hside := 1.0 if rng.randf() < 0.5 else -1.0
			var hz := rng.randf_range(-TILE / 2.0, TILE / 2.0)
			var hx := hside * rng.randf_range(15.0, 30.0)
			var hw := rng.randf_range(5.0, 8.0)
			var hh2 := rng.randf_range(3.5, 7.5)
			var hd := rng.randf_range(5.0, 9.0)
			var hcol: Color = house_cols[rng.randi() % house_cols.size()]
			var hm := StandardMaterial3D.new()
			hm.albedo_color = hcol
			hm.roughness = 0.9
			var hbox := MeshInstance3D.new()
			var hb := BoxMesh.new()
			hb.size = Vector3(hw, hh2, hd)
			hbox.mesh = hb
			hbox.material_override = hm
			hbox.position = Vector3(hx, hh2 / 2.0, hz)
			t.add_child(hbox)
			var roof := MeshInstance3D.new()
			var rb := BoxMesh.new()
			rb.size = Vector3(hw + 0.4, 0.3, hd + 0.4)
			roof.mesh = rb
			var rm := StandardMaterial3D.new()
			rm.albedo_color = hcol.darkened(0.35)
			roof.material_override = rm
			roof.position = Vector3(hx, hh2 + 0.15, hz)
			t.add_child(roof)
			var wm := StandardMaterial3D.new()
			wm.albedo_color = Color(0.12, 0.16, 0.2)
			for wk in range(3):
				var win := MeshInstance3D.new()
				var wb := BoxMesh.new()
				wb.size = Vector3(0.1, 1.1, 0.9)
				win.mesh = wb
				win.material_override = wm
				win.position = Vector3(hx - hside * (hw / 2.0), hh2 * 0.55, hz - hd / 2.0 + (wk + 0.7) * hd / 3.2)
				t.add_child(win)
		var ptr := MultiMesh.new()
		ptr.transform_format = MultiMesh.TRANSFORM_3D
		var ptm := CylinderMesh.new()
		ptm.top_radius = 0.18
		ptm.bottom_radius = 0.3
		ptm.height = 7.0
		ptm.radial_segments = 6
		ptr.mesh = ptm
		ptr.instance_count = 8
		var pcr := MultiMesh.new()
		pcr.transform_format = MultiMesh.TRANSFORM_3D
		var pcm := SphereMesh.new()
		pcm.radius = 1.7
		pcm.height = 0.9
		pcm.radial_segments = 8
		pcm.rings = 3
		pcr.mesh = pcm
		pcr.instance_count = 8
		for n in range(8):
			var pside := 1.0 if rng.randf() < 0.5 else -1.0
			var pp := Vector3(pside * rng.randf_range(7.5, 12.0), 0, rng.randf_range(-TILE / 2.0, TILE / 2.0))
			var ph := rng.randf_range(0.8, 1.3)
			ptr.set_instance_transform(n, Transform3D(Basis().scaled(Vector3(1, ph, 1)), pp + Vector3(0, 3.5 * ph, 0)))
			pcr.set_instance_transform(n, Transform3D(Basis().rotated(Vector3.UP, rng.randf() * 3.0), pp + Vector3(0, 7.1 * ph, 0)))
		var ptn := MultiMeshInstance3D.new()
		ptn.multimesh = ptr
		var ptmat := StandardMaterial3D.new()
		ptmat.albedo_color = Color(0.42, 0.3, 0.2)
		ptn.material_override = ptmat
		t.add_child(ptn)
		var pcn := MultiMeshInstance3D.new()
		pcn.multimesh = pcr
		var pcmat := StandardMaterial3D.new()
		pcmat.albedo_color = Color(0.2, 0.45, 0.15)
		pcn.material_override = pcmat
		t.add_child(pcn)
		if i % 3 == 0:
			var sg := ["Cairo", "Tanta", "Mansoura", "Alexandria", "Suez", "Asyut", "Luxor", "Aswan"]
			var sm2 := StandardMaterial3D.new()
			sm2.albedo_color = Color(0.05, 0.4, 0.2)
			var pm2 := StandardMaterial3D.new()
			pm2.albedo_color = Color(0.5, 0.5, 0.52)
			for px in [7.0, 10.6]:
				var post := MeshInstance3D.new()
				var pb2 := BoxMesh.new()
				pb2.size = Vector3(0.14, 3.6, 0.14)
				post.mesh = pb2
				post.material_override = pm2
				post.position = Vector3(px, 1.8, 6.0)
				t.add_child(post)
			var board := MeshInstance3D.new()
			var bb := BoxMesh.new()
			bb.size = Vector3(4.2, 1.6, 0.1)
			board.mesh = bb
			board.material_override = sm2
			board.position = Vector3(8.8, 3.9, 6.0)
			t.add_child(board)
			var tx := Label3D.new()
			tx.text = "%s  %d km" % [sg[rng.randi() % sg.size()], 20 + rng.randi() % 400]
			tx.font_size = 64
			tx.pixel_size = 0.0075
			tx.modulate = Color(1, 1, 1)
			tx.position = Vector3(8.8, 3.9, 6.07)
			t.add_child(tx)
		var mm2 := MultiMesh.new()
		mm2.transform_format = MultiMesh.TRANSFORM_3D
		mm2.mesh = broad_mesh
		var n2 := 0 if i % 7 == 5 else 40
		mm2.instance_count = n2
		for n in range(n2):
			var side2 := 1.0 if rng.randf() < 0.5 else -1.0
			var s2 := rng.randf_range(0.9, 1.5)
			var b2 := Basis().rotated(Vector3.UP, rng.randf() * 6.28).scaled(Vector3(s2, s2 * rng.randf_range(0.9, 1.3), s2))
			mm2.set_instance_transform(n, Transform3D(b2, Vector3(side2 * rng.randf_range(13.0, 60.0), 0, rng.randf_range(-TILE / 2.0, TILE / 2.0))))
		var mi2 := MultiMeshInstance3D.new()
		mi2.multimesh = mm2
		mi2.material_override = _tree_mat()
		t.add_child(mi2)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = tree_mesh
		var n3 := 0 if i % 7 == 5 else 45
		mm.instance_count = n3
		for n in range(n3):
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			var x := side * (rng.randf_range(13.0, 70.0))
			var z := rng.randf_range(-TILE / 2.0, TILE / 2.0)
			var s := rng.randf_range(0.8, 1.7)
			var b := Basis().rotated(Vector3.UP, rng.randf() * 6.28).scaled(Vector3(s, s * rng.randf_range(0.9, 1.4), s))
			mm.set_instance_transform(n, Transform3D(b, Vector3(x, 0, z)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _tree_mat()
		t.add_child(mi)

	truck = Node3D.new()
	add_child(truck)
	var ps = null
	if ResourceLoader.exists("res://assets/truck.glb"):
		ps = load("res://assets/truck.glb")
	if ps:
		var m: Node3D = ps.instantiate()
		m.rotation.y = PI
		truck.add_child(m)
		var ab := _aabb(m, Transform3D.IDENTITY)
		print("TRUCK AABB ", ab)
		_find_glass(m)
		_names(m, 0)
		cab_pos = Vector3(-0.55, 2.75, -1.3)
		truck_model = m
		_apply_paint(m, PAINTS[paint_i][1])
		_make_trailer()
	_engine_setup()
	cam = Camera3D.new()
	cam.fov = 62
	cam.far = 500
	add_child(cam)
	var svp := SubViewport.new()
	svp.size = Vector2i(256, 160)
	svp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	svp_node = svp
	add_child(svp)
	rcam = Camera3D.new()
	rcam.fov = 55
	rcam.far = 300
	svp.add_child(rcam)
	var svp2 := SubViewport.new()
	svp2.size = Vector2i(256, 160)
	svp2.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(svp2)
	svp_node2 = svp2
	rcam2 = Camera3D.new()
	rcam2.fov = 55
	rcam2.far = 300
	svp2.add_child(rcam2)
	var vtex2 := svp2.get_texture()
	var vtex := svp.get_texture()
	dash = Node3D.new()
	cam.add_child(dash)
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.085, 0.085, 0.095)
	dm.roughness = 0.55
	var dm2 := StandardMaterial3D.new()
	dm2.albedo_color = Color(0.16, 0.16, 0.175)
	dm2.roughness = 0.75
	var dm3 := StandardMaterial3D.new()
	dm3.albedo_color = Color(0.24, 0.24, 0.26)
	dm3.roughness = 0.5
	# dashboard slab, sloped toward the driver
	var top := MeshInstance3D.new()
	var tb := BoxMesh.new()
	tb.size = Vector3(3.05, 0.46, 0.92)
	top.mesh = tb
	top.material_override = dm
	top.position = Vector3(0.1, -0.66, -1.02)
	top.rotation.x = 0.16
	dash.add_child(top)
	# padded top lip
	var lip := MeshInstance3D.new()
	var lb2 := BoxMesh.new()
	lb2.size = Vector3(3.05, 0.09, 0.24)
	lip.mesh = lb2
	lip.material_override = dm2
	lip.position = Vector3(0.1, -0.42, -1.33)
	lip.rotation.x = 0.10
	dash.add_child(lip)
	# instrument binnacle in front of the driver
	var bin := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(0.78, 0.15, 0.16)
	bin.mesh = bb
	bin.material_override = dm2
	bin.position = Vector3(-0.38, -0.40, -1.16)
	bin.rotation.x = 0.30
	dash.add_child(bin)
	for gx in [-0.60, -0.26]:
		var gauge := MeshInstance3D.new()
		var tq := TorusMesh.new()
		tq.inner_radius = 0.082
		tq.outer_radius = 0.104
		gauge.mesh = tq
		gauge.material_override = dm3
		gauge.position = Vector3(gx, -0.345, -1.06)
		gauge.rotation.x = 1.15
		dash.add_child(gauge)
		var face := MeshInstance3D.new()
		var cq := CylinderMesh.new()
		cq.top_radius = 0.082
		cq.bottom_radius = 0.082
		cq.height = 0.012
		cq.radial_segments = 20
		face.mesh = cq
		var fm := StandardMaterial3D.new()
		fm.albedo_color = Color(0.04, 0.05, 0.06)
		fm.emission_enabled = true
		fm.emission = Color(0.30, 0.48, 0.60)
		fm.emission_energy_multiplier = 0.55
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		face.material_override = fm
		face.position = Vector3(gx, -0.345, -1.055)
		face.rotation.x = 1.15
		dash.add_child(face)
		var needle := MeshInstance3D.new()
		var nb := BoxMesh.new()
		nb.size = Vector3(0.008, 0.062, 0.004)
		needle.mesh = nb
		var nm := StandardMaterial3D.new()
		nm.albedo_color = Color(1.0, 0.35, 0.2)
		nm.emission_enabled = true
		nm.emission = Color(1.0, 0.3, 0.15)
		nm.emission_energy_multiplier = 1.4
		needle.material_override = nm
		needle.position = Vector3(gx, -0.345, -1.048)
		needle.rotation = Vector3(0.0, 0.0, 0.7 if gx < -0.4 else -0.9)
		dash.add_child(needle)
	# center console with screen, vents and fuel bar
	var con := MeshInstance3D.new()
	var cb := BoxMesh.new()
	cb.size = Vector3(0.78, 0.34, 0.46)
	con.mesh = cb
	con.material_override = dm
	con.position = Vector3(0.62, -0.62, -1.05)
	dash.add_child(con)
	var scr := MeshInstance3D.new()
	var sq := QuadMesh.new()
	sq.size = Vector2(0.36, 0.21)
	scr.mesh = sq
	var scm := StandardMaterial3D.new()
	scm.albedo_color = Color(0.05, 0.10, 0.16)
	scm.emission_enabled = true
	scm.emission = Color(0.18, 0.48, 0.72)
	scm.emission_energy_multiplier = 0.8
	scm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	scr.material_override = scm
	scr.position = Vector3(0.62, -0.50, -1.26)
	scr.rotation.x = -0.22
	dash.add_child(scr)
	for vx in [0.42, 0.82]:
		var vt := MeshInstance3D.new()
		var vb := BoxMesh.new()
		vb.size = Vector3(0.12, 0.045, 0.03)
		vt.mesh = vb
		vt.material_override = dm3
		vt.position = Vector3(vx, -0.395, -1.30)
		dash.add_child(vt)
	var cl := MeshInstance3D.new()
	var cb2 := BoxMesh.new()
	cb2.size = Vector3(0.30, 0.055, 0.03)
	cl.mesh = cb2
	var clm := StandardMaterial3D.new()
	clm.albedo_color = Color(0.1, 0.5, 0.25)
	clm.emission_enabled = true
	clm.emission = Color(0.1, 0.7, 0.3)
	cl.material_override = clm
	cl.position = Vector3(0.62, -0.665, -1.29)
	dash.add_child(cl)
	var cabl := OmniLight3D.new()
	cabl.position = Vector3(0.1, -0.15, -0.85)
	cabl.light_color = Color(1.0, 0.85, 0.65)
	cabl.light_energy = 1.8
	cabl.omni_range = 3.0
	cabl.shadow_enabled = false
	dash.add_child(cabl)
	var cabl2 := OmniLight3D.new()
	cabl2.position = Vector3(0.62, -0.35, -0.95)
	cabl2.light_color = Color(0.55, 0.75, 1.0)
	cabl2.light_energy = 0.9
	cabl2.omni_range = 1.8
	cabl2.shadow_enabled = false
	dash.add_child(cabl2)
	# A-pillars, door tops and windshield header
	for sx in [-1, 1]:
		var pil := MeshInstance3D.new()
		var pb2 := BoxMesh.new()
		pb2.size = Vector3(0.075, 1.75, 0.10)
		pil.mesh = pb2
		pil.material_override = dm
		pil.position = Vector3(-0.98 if sx < 0 else 1.66, 0.18, -1.06)
		pil.rotation.z = 0.19 * sx
		dash.add_child(pil)
		var door := MeshInstance3D.new()
		var db := BoxMesh.new()
		db.size = Vector3(0.06, 0.62, 1.05)
		door.mesh = db
		door.material_override = dm
		door.position = Vector3(-1.16 if sx < 0 else 1.84, -0.60, -0.62)
		dash.add_child(door)
	var wshdr := MeshInstance3D.new()
	var hb3 := BoxMesh.new()
	hb3.size = Vector3(2.75, 0.17, 0.22)
	wshdr.mesh = hb3
	wshdr.material_override = dm
	wshdr.position = Vector3(0.34, 0.60, -1.24)
	dash.add_child(wshdr)
	# mirror monitors mounted on the pillars
	for sx in [-1, 1]:
		var mr := MeshInstance3D.new()
		var mb := QuadMesh.new()
		mb.size = Vector2(0.26, 0.38)
		mr.mesh = mb
		var mm2 := StandardMaterial3D.new()
		mm2.albedo_texture = vtex if sx < 0 else vtex2
		mm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mm2.cull_mode = BaseMaterial3D.CULL_DISABLED
		mm2.uv1_scale = Vector3(-1, 1, 1)
		mm2.uv1_offset = Vector3(1, 0, 0)
		mr.material_override = mm2
		mr.position = Vector3(-0.66 if sx < 0 else 1.40, 0.32, -1.02)
		mr.rotation.y = -sx * 0.42
		dash.add_child(mr)
		var frm := MeshInstance3D.new()
		var fb := BoxMesh.new()
		fb.size = Vector3(0.31, 0.43, 0.035)
		frm.mesh = fb
		frm.material_override = dm
		frm.position = mr.position + Vector3(0, 0, -0.035)
		frm.rotation.y = mr.rotation.y
		dash.add_child(frm)
	dash.visible = false
	_weather_setup()
	var ui := CanvasLayer.new()
	add_child(ui)
	_load()
	gate = Node3D.new()
	add_child(gate)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.96, 0.7, 0.05)
	gm.emission_enabled = true
	gm.emission = Color(0.5, 0.3, 0.0)
	for sx in [-1, 1]:
		var gp := MeshInstance3D.new()
		var gb := BoxMesh.new()
		gb.size = Vector3(0.6, 9.0, 0.6)
		gp.mesh = gb
		gp.material_override = gm
		gp.position = Vector3(sx * 6.5, 4.5, 0)
		gate.add_child(gp)
	var gt := MeshInstance3D.new()
	var gtb := BoxMesh.new()
	gtb.size = Vector3(14.0, 2.4, 0.5)
	gt.mesh = gtb
	gt.material_override = gm
	gt.position = Vector3(0, 8.4, 0)
	gate.add_child(gt)
	gate.visible = false
	hud = Label.new()
	hud.position = Vector2(1000, 150)
	hud.custom_minimum_size = Vector2(250, 0)
	hud.add_theme_stylebox_override("normal", _sbox(Color(0.05, 0.07, 0.1, 0.75), Color(0.3, 0.9, 0.4), 6))
	hud.add_theme_font_size_override("font_size", 20)
	hud.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	hud.add_theme_constant_override("outline_size", 6)
	ui.add_child(hud)
	toast_lbl = Label.new()
	toast_lbl.position = Vector2(300, 600)
	toast_lbl.add_theme_font_size_override("font_size", 34)
	toast_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	toast_lbl.add_theme_constant_override("outline_size", 8)
	ui.add_child(toast_lbl)
	menu_root = PanelContainer.new()
	menu_root.position = Vector2(60, 40)
	menu_root.size = Vector2(1160, 640)
	menu_root.mouse_filter = Control.MOUSE_FILTER_STOP
	menu_box = VBoxContainer.new()
	menu_box.add_theme_constant_override("separation", 10)
	menu_root.add_child(menu_box)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.05, 0.07, 0.97)
	sb.border_color = Color(0.98, 0.62, 0.1)
	sb.border_width_top = 5
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	menu_root.add_theme_stylebox_override("panel", sb)
	var ml := CanvasLayer.new()
	ml.layer = 5
	add_child(ml)
	ml.add_child(menu_root)
	_make_offers()
	_build_menu()
	lbl = Label.new()
	lbl.position = Vector2(30, 20)
	lbl.add_theme_font_size_override("font_size", 28)
	ui.add_child(lbl)
	wheel_ui = WheelCtl.new()
	wheel_ui.main = self
	wheel_ui.position = Vector2(50, 470)
	wheel_ui.size = Vector2(240, 240)
	ui.add_child(wheel_ui)
	dial = DialCtl.new()
	dial.main = self
	dial.position = Vector2(780, 520)
	dial.size = Vector2(320, 200)
	dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(dial)
	var pb1 := PedalCtl.new()
	pb1.main = self
	pb1.key = "brake"
	pb1.position = Vector2(1060, 540)
	pb1.size = Vector2(90, 150)
	ui.add_child(pb1)
	var pb2 := PedalCtl.new()
	pb2.main = self
	pb2.key = "gas"
	pb2.position = Vector2(1165, 500)
	pb2.size = Vector2(90, 190)
	ui.add_child(pb2)
	drive_ui = [wheel_ui, dial, pb1, pb2]
	var pill := PanelContainer.new()
	pill.position = Vector2(840, 14)
	pill.add_theme_stylebox_override("panel", _sbox(Color(0.05, 0.07, 0.1, 0.8), Color(0.3, 0.85, 0.35), 0))
	money_lbl = _lbl("", 26, Color.WHITE)
	pill.add_child(money_lbl)
	ui.add_child(pill)
	var ik := 0
	for kind in ["gear", "camera", "pause"]:
		var ib := MenuBtn.new()
		ib.main = self
		ib.kind = kind
		ib.rnd = true
		ib.position = Vector2(1000 + ik * 70, 8)
		ib.size = Vector2(58, 58)
		ui.add_child(ib)
		ik += 1
	var mn := MiniCtl.new()
	mn.main = self
	mn.position = Vector2(1120, 8)
	mn.size = Vector2(140, 140)
	mn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mn.position = Vector2(1130, 74)
	ui.add_child(mn)
	var items := [["jobs", "Jobs"], ["garage", "Garage"], ["house", "House"], ["company", "Company"], ["shop", "Shop"]]
	for i in range(items.size()):
		var mb := MenuBtn.new()
		mb.main = self
		mb.kind = items[i][0]
		mb.text = items[i][1]
		mb.position = Vector2(14, 120 + i * 58)
		mb.size = Vector2(190, 50)
		ui.add_child(mb)

var glass_nodes: Array = []
var hide_nodes: Array = []
var drive_ui: Array = []
var eng_play: AudioStreamGeneratorPlayback
var eng_ph := 0.0
var eng_ph2 := 0.0
var eng_noise := 0.0
var eng_noise2 := 0.0
var eng_ph3 := 0.0
var fx_env := 0.0
var fx_hz := 60.0
var aud_rms := 0.0
var aud_eng := 0.0
var aud_wind := 0.0
var aud_rain := 0.0
var aud_t := 0.0
var aud_peak_eng := 0.0
var aud_peak_wind := 0.0
var aud_peak_rain := 0.0
var aud_peak_rms := 0.0
var dash: Node3D
const CITIES := [["Cairo", 30.04, 31.24], ["Alexandria", 31.20, 29.92], ["Tanta", 30.79, 31.00], ["Mansoura", 31.04, 31.38], ["Suez", 29.97, 32.55], ["Asyut", 27.18, 31.18], ["Luxor", 25.69, 32.64], ["Aswan", 24.09, 32.90]]
const CARGO := ["Vegetables", "Cement", "Bricks", "Furniture", "Fruit", "Steel", "Fuel", "Flour", "Ceramics", "Electronics"]
var money := 500
var fuel := 100.0
var city := 0
var jobs_done := 0
var job: Dictionary = {}
var z0 := 0.0
var tleft := 0.0
var menu_open := true
var menu_root: Control
var menu_box: VBoxContainer
var menu_msg := "Welcome, driver. Pick a load."
var hud: Label
var offers: Array = []
var gate: Node3D
var toast_t := 0.0
var toast_lbl: Label

func _km(a: int, b: int) -> float:
	var la1: float = deg_to_rad(CITIES[a][1])
	var la2: float = deg_to_rad(CITIES[b][1])
	var dl: float = deg_to_rad(CITIES[b][2] - CITIES[a][2])
	var dla: float = la2 - la1
	var h: float = sin(dla / 2.0) * sin(dla / 2.0) + cos(la1) * cos(la2) * sin(dl / 2.0) * sin(dl / 2.0)
	return 6371.0 * 2.0 * asin(sqrt(h))

var env: Environment
var sun: DirectionalLight3D
var svp_node: SubViewport
var svp_node2: SubViewport
var rcam2: Camera3D
var rain: CPUParticles3D
var heads: Array = []
var wmode := 0
var weather_t := 0.0
var night_c := 0.0
var rain_c := 0.0
var road_mat: StandardMaterial3D
var cond := 100.0
var engine_lv := 0
var tune_lv := 0
var tier := 0
var drivers := 0
var mk := 0
var tier_root: Node3D
var cars: Array = []
var crash_cd := 0.0
var prem := false
const TIERS := [["Standard", 0], ["Heavy Hauler", 3000], ["Long Haul Pro", 7000]]
var paint_i := 0
var energy := 100.0
var page := "jobs"
var truck_model: Node3D
const PAINTS := [["Red", Color(0.75, 0.08, 0.08)], ["Blue", Color(0.08, 0.2, 0.7)], ["White", Color(0.9, 0.9, 0.9)], ["Black", Color(0.06, 0.06, 0.07)], ["Green", Color(0.08, 0.5, 0.18)], ["Orange", Color(0.95, 0.45, 0.05)], ["Gold", Color(0.85, 0.65, 0.12)], ["Silver", Color(0.62, 0.64, 0.68)]]

func _weather_setup() -> void:
	rain = CPUParticles3D.new()
	rain.amount = 1400
	rain.lifetime = 0.9
	rain.local_coords = false
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(14, 0.2, 14)
	rain.direction = Vector3(0, -1, 0)
	rain.spread = 2.0
	rain.gravity = Vector3(0, -12, 0)
	rain.initial_velocity_min = 22.0
	rain.initial_velocity_max = 26.0
	var rm := BoxMesh.new()
	rm.size = Vector3(0.012, 0.7, 0.012)
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.albedo_color = Color(0.75, 0.82, 0.95, 0.5)
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.material = rmat
	rain.mesh = rm
	rain.position = Vector3(0, 10, 0)
	rain.emitting = false
	cam.add_child(rain)
	for sx in [-1, 1]:
		var sl := SpotLight3D.new()
		sl.position = Vector3(sx * 0.8, 1.0, -2.7)
		sl.spot_range = 70.0
		sl.spot_angle = 32.0
		sl.light_energy = 0.0
		sl.light_color = Color(1.0, 0.95, 0.8)
		truck.add_child(sl)
		heads.append(sl)

func _weather(dt: float) -> void:
	weather_t += dt
	var tn := 0.0
	var tr := 0.0
	match wmode:
		0:
			tn = 1.0 if fmod(weather_t, 360.0) > 200.0 else 0.0
			tr = 1.0 if fmod(weather_t + 90.0, 300.0) < 70.0 else 0.0
		1:
			tn = 0.0
			tr = 0.0
		2:
			tn = 1.0
		3:
			tr = 1.0
		4:
			tn = 1.0
			tr = 1.0
	night_c = move_toward(night_c, tn, dt * 2.0)
	rain_c = move_toward(rain_c, tr, dt * 1.0)
	if env == null:
		return
	if int(weather_t * 2.0) != int((weather_t - dt) * 2.0) and int(weather_t) % 3 == 0:
		print("WEATHER wmode=", wmode, " night=", night_c, " rain=", rain_c, " exp=", env.tonemap_exposure, " bgmul=", env.background_energy_multiplier, " fogsky=", env.fog_sky_affect)
	env.background_energy_multiplier = lerpf(1.0, 0.02, night_c) * lerpf(1.0, 0.55, rain_c)
	env.ambient_light_energy = lerpf(0.7, 0.12, night_c) * lerpf(1.0, 0.7, rain_c)
	env.fog_light_color = Color(0.95, 0.72, 0.55).lerp(Color(0.04, 0.05, 0.09), night_c).lerp(Color(0.45, 0.48, 0.52) * (1.0 - 0.8 * night_c), rain_c * 0.7)
	env.fog_density = 0.0045 + rain_c * 0.006
	env.fog_sky_affect = lerpf(0.45, 1.0, night_c)
	env.tonemap_exposure = lerpf(1.0, 0.45, night_c)
	sun.light_energy = lerpf(2.4, 0.04, night_c) * lerpf(1.0, 0.35, rain_c)
	for h in heads:
		h.light_energy = night_c * 14.0 + rain_c * 3.0
	if win_mat != null:
		win_mat.emission_energy_multiplier = night_c * 2.0
	rain.emitting = rain_c > 0.05
	rain.position = Vector3(0, 10, 0)
	if road_mat:
		road_mat.roughness = lerpf(0.38, 0.12, rain_c)

func _vmax() -> float:
	var v := 28.0 + engine_lv * 3.0 + tier * 8.0
	if cond < 25.0:
		v *= 0.7
	if energy < 15.0:
		v *= 0.75
	return v

func _open_page(k: String) -> void:
	page = k
	menu_open = true
	menu_msg = ""
	_build_menu()
	menu_root.visible = true

func _page_btn(txt: String, cb: Callable, w: float = 520.0) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(w, 74)
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_stylebox_override("normal", _sbox(Color(0.13, 0.16, 0.2, 0.95), Color(0.98, 0.62, 0.1), 8))
	b.add_theme_stylebox_override("hover", _sbox(Color(0.2, 0.24, 0.3, 0.95), Color(1.0, 0.75, 0.2), 8))
	b.add_theme_stylebox_override("pressed", _sbox(Color(0.98, 0.62, 0.1, 0.95), Color(1, 1, 1), 8))
	b.pressed.connect(cb)
	return b

func _spend(cost: int, ok_msg: String) -> bool:
	if money < cost:
		menu_msg = "Not enough money (%d EGP needed)." % cost
		_build_menu()
		return false
	money -= cost
	menu_msg = ok_msg
	_save()
	return true

func _build_page() -> void:
	var title := page.to_upper()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 24)
	top.add_child(_lbl(title, 40, Color(0.98, 0.7, 0.2)))
	var mm := _lbl(menu_msg, 22, Color(0.75, 0.9, 0.8))
	mm.custom_minimum_size = Vector2(600, 0)
	mm.autowrap_mode = TextServer.AUTOWRAP_WORD
	top.add_child(mm)
	menu_box.add_child(top)
	menu_box.add_child(_lbl("EGP %d     Condition %d%%     Energy %d%%     Engine Lv %d     Tuning Lv %d     Truck: %s" % [money, int(cond), int(energy), engine_lv + 1, tune_lv + 1, TIERS[tier][0]], 22, Color(0.55, 0.9, 0.6)))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 20)
	g.add_theme_constant_override("v_separation", 16)
	menu_box.add_child(g)
	if page == "garage":
		var rc := int(ceil((100.0 - cond) * 4.0))
		g.add_child(_page_btn("Repair  (%d EGP)" % rc, func():
			if rc == 0:
				menu_msg = "Truck is already in perfect shape."
				_build_menu()
			elif _spend(rc, "Truck repaired."):
				cond = 100.0
				_build_menu()))
		var uc := 800 * (engine_lv + 1)
		g.add_child(_page_btn("Upgrade engine  (%d EGP)" % uc if engine_lv < 3 else "Engine maxed", func():
			if engine_lv >= 3:
				return
			if _spend(uc, "Engine upgraded: top speed +11 km/h."):
				engine_lv += 1
				_build_menu()))
		g.add_child(_page_btn("Paint: %s  (150 EGP)" % PAINTS[paint_i][0], func():
			if _spend(150, "Fresh paint job."):
				paint_i = (paint_i + 1) % (PAINTS.size() if prem else 6)
				_apply_paint(truck_model, PAINTS[paint_i][1])
				_build_menu()))
		var tc := 600 * (tune_lv + 1)
		g.add_child(_page_btn("Tuning: turbo  (%d EGP)" % tc if tune_lv < 3 else "Tuning maxed", func():
			if tune_lv >= 3:
				return
			if _spend(tc, "Turbo installed: faster acceleration."):
				tune_lv += 1
				_build_menu()))
	elif page == "house":
		g.add_child(_page_btn("Sleep  (energy to 100%)", func():
			energy = 100.0
			menu_msg = "You slept well."
			_save()
			_build_menu()))
		g.add_child(_page_btn("Eat  (40 EGP, +30 energy)", func():
			if _spend(40, "Tasty meal."):
				energy = minf(100.0, energy + 30.0)
				_build_menu()))
		g.add_child(_page_btn("Home  (stats)", func():
			menu_msg = "Jobs done: %d. Money: %d EGP. Home city: %s." % [jobs_done, money, CITIES[city][0]]
			_build_menu()))
		g.add_child(_page_btn("Coffee  (10 EGP, +10 energy)", func():
			if _spend(10, "Strong coffee."):
				energy = minf(100.0, energy + 10.0)
				_build_menu()))
	elif page == "shop":
		for ti in [1, 2]:
			var tcost: int = TIERS[ti][1]
			var tname: String = TIERS[ti][0]
			var owned: bool = tier >= ti
			g.add_child(_page_btn("%s  (owned)" % tname if owned else "Buy %s  (%d EGP)" % [tname, tcost], func(): _buy_tier(ti)))
		g.add_child(_page_btn("Premium paints: Gold, Silver  (owned)" if prem else "Premium paints: Gold, Silver  (400 EGP)", func(): _buy_prem()))
		g.add_child(_page_btn("Jerry can  (60 EGP, +30 fuel)", func():
			if _spend(60, "Fuel topped up."):
				fuel = minf(100.0, fuel + 30.0)
				_build_menu()))
	elif page == "company":
		g.add_child(_page_btn("Hire driver %d/3  (%d EGP)  +15%% pay" % [drivers, 2000 * (drivers + 1)] if drivers < 3 else "Drivers: 3/3 (max)", func(): _buy_driver()))
		g.add_child(_page_btn("Marketing lv %d/2  (%d EGP)  +10%% pay" % [mk, 1500 * (mk + 1)] if mk < 2 else "Marketing: max", func(): _buy_mk()))
		g.add_child(_lbl("Company: Sasa Transport", 26, Color(0.98, 0.7, 0.2)))
		g.add_child(_lbl("Pay bonus on every delivery: +%d%%   Jobs done: %d" % [int(15 * drivers + 10 * mk), jobs_done], 22, Color(0.8, 0.9, 0.8)))
	else:
		g.add_child(_lbl("Coming soon.", 30, Color(0.8, 0.85, 0.92)))
	menu_box.add_child(_page_btn("Back to Jobs", func():
		page = "jobs"
		_build_menu(), 300.0))

func _buy_tier(ti: int) -> void:
	var tcost: int = TIERS[ti][1]
	var tname: String = TIERS[ti][0]
	if tier >= ti:
		menu_msg = "You already own this truck or better."
		_build_menu()
	elif tier < ti - 1:
		menu_msg = "Buy the Heavy Hauler first."
		_build_menu()
	elif _spend(tcost, "New truck: %s. Faster and stronger." % tname):
		tier = ti
		_rebuild_tier()
		_save()
		print("BUY tier ", tier)
		_build_menu()

func _buy_prem() -> void:
	if prem:
		menu_msg = "Already unlocked. Use Garage > Paint."
		_build_menu()
	elif _spend(400, "Gold and Silver unlocked in Garage > Paint."):
		prem = true
		_save()
		print("BUY prem")
		_build_menu()

func _buy_driver() -> void:
	if drivers >= 3:
		return
	if _spend(2000 * (drivers + 1), "Driver hired: +15% pay on every delivery."):
		drivers += 1
		_save()
		print("BUY driver ", drivers)
		_build_menu()

func _buy_mk() -> void:
	if mk >= 2:
		return
	if _spend(1500 * (mk + 1), "Marketing campaign: +10% pay."):
		mk += 1
		_save()
		print("BUY mk ", mk)
		_build_menu()

func _tpart(sz: Vector3, pos: Vector3, col: Color, rough: float = 0.5, met: float = 0.0, glow: bool = false) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = met
	if glow:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 1.5
	mi.material_override = m
	mi.position = pos
	tier_root.add_child(mi)

func _tcyl(r: float, h: float, pos: Vector3, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	mi.mesh = c
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = 0.9
	m.roughness = 0.25
	mi.material_override = m
	mi.position = pos
	tier_root.add_child(mi)

func _rebuild_tier() -> void:
	if tier_root == null:
		tier_root = Node3D.new()
		truck.add_child(tier_root)
		hide_nodes.append(tier_root)
	for c in tier_root.get_children():
		c.queue_free()
	var chrome := Color(0.85, 0.87, 0.92)
	if tier >= 1:
		_tpart(Vector3(2.3, 0.24, 0.2), Vector3(0, 0.95, -1.75), chrome, 0.2, 0.9)
		_tpart(Vector3(0.14, 0.9, 0.14), Vector3(-0.85, 1.35, -1.72), chrome, 0.2, 0.9)
		_tpart(Vector3(0.14, 0.9, 0.14), Vector3(0.85, 1.35, -1.72), chrome, 0.2, 0.9)
		_tpart(Vector3(1.8, 0.16, 0.26), Vector3(0, 3.42, -1.2), Color(1.0, 0.92, 0.55), 0.3, 0.0, true)
		_tpart(Vector3(0.1, 0.45, 3.2), Vector3(-1.2, 0.7, 0.1), chrome, 0.3, 0.8)
		_tpart(Vector3(0.1, 0.45, 3.2), Vector3(1.2, 0.7, 0.1), chrome, 0.3, 0.8)
	if tier >= 2:
		_tcyl(0.11, 2.0, Vector3(-1.05, 3.0, 1.55), chrome)
		_tcyl(0.11, 2.0, Vector3(1.05, 3.0, 1.55), chrome)
		_tpart(Vector3(2.1, 0.7, 1.0), Vector3(0, 3.65, 0.6), Color(0.85, 0.65, 0.12), 0.35, 0.6)
		_tpart(Vector3(2.97, 0.22, 12.0), Vector3(0, 2.5, 7.8), Color(0.85, 0.65, 0.12), 0.35, 0.6)
		_tpart(Vector3(0.3, 0.12, 0.3), Vector3(-0.9, 3.9, -1.2), Color(1.0, 0.5, 0.1), 0.3, 0.0, true)
		_tpart(Vector3(0.3, 0.12, 0.3), Vector3(0.9, 3.9, -1.2), Color(1.0, 0.5, 0.1), 0.3, 0.0, true)

func _boxe(parent: Node3D, size: Vector3, pos: Vector3, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 2.0
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)

func _carwheel(parent: Node3D, pos: Vector3, r: float) -> void:
	var w := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = 0.3
	w.mesh = c
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.05, 0.055)
	w.material_override = m
	w.rotation.z = PI / 2.0
	w.position = pos
	parent.add_child(w)

func _cz(z: float) -> float:
	return 26.0 * sin(z / 320.0) + 5.0 * sin(z / 130.0)

func _cdz(z: float) -> float:
	return 26.0 / 320.0 * cos(z / 320.0) + 5.0 / 130.0 * cos(z / 130.0)

func _hz(z: float) -> float:
	return 5.0 * sin(z / 180.0) + 2.5 * sin(z / 70.0 + 0.6)

func _hdz(z: float) -> float:
	return 5.0 / 180.0 * cos(z / 180.0) + 2.5 / 70.0 * cos(z / 70.0 + 0.6)

var win_mat: StandardMaterial3D

func _mat(col: Color, glow: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.9
	if glow:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 1.2
	return m

func _mbox(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)

func _town_tile(t: Node3D, rng: RandomNumberGenerator, first: bool) -> void:
	if win_mat == null:
		win_mat = StandardMaterial3D.new()
		win_mat.albedo_color = Color(0.1, 0.14, 0.2)
		win_mat.emission_enabled = true
		win_mat.emission = Color(1.0, 0.85, 0.5)
		win_mat.emission_energy_multiplier = 0.0
	var cols := [Color(0.88, 0.82, 0.7), Color(0.93, 0.9, 0.84), Color(0.8, 0.58, 0.4), Color(0.72, 0.68, 0.6), Color(0.65, 0.75, 0.8), Color(0.85, 0.75, 0.55)]
	var wins: Array = []
	for side in [-1.0, 1.0]:
		for k in range(2):
			var lz := -10.0 + k * 20.0
			var lx: float = side * 6.6
			var post := MeshInstance3D.new()
			var pc := CylinderMesh.new()
			pc.top_radius = 0.12
			pc.bottom_radius = 0.18
			pc.height = 7.0
			pc.radial_segments = 6
			post.mesh = pc
			post.material_override = _mat(Color(0.24, 0.24, 0.27))
			post.position = Vector3(lx, 3.5, lz)
			t.add_child(post)
			var head := MeshInstance3D.new()
			var hbm := BoxMesh.new()
			hbm.size = Vector3(1.7, 0.26, 0.8)
			head.mesh = hbm
			var hmm := StandardMaterial3D.new()
			hmm.albedo_color = Color(1.0, 0.93, 0.72)
			hmm.emission_enabled = true
			hmm.emission = Color(1.0, 0.86, 0.55)
			hmm.emission_energy_multiplier = 3.5
			head.material_override = hmm
			head.position = Vector3(lx - side * 0.75, 7.0, lz)
			t.add_child(head)
			var ol := OmniLight3D.new()
			ol.position = Vector3(lx - side * 1.0, 6.7, lz)
			ol.light_color = Color(1.0, 0.86, 0.6)
			ol.light_energy = 3.4
			ol.omni_range = 26.0
			ol.shadow_enabled = false
			t.add_child(ol)
	for side in [-1.0, 1.0]:
		for k in range(4):
			if first and side > 0.0 and k >= 1:
				continue
			var w := rng.randf_range(8.0, 13.0)
			var h := rng.randf_range(9.0, 24.0)
			var d := rng.randf_range(8.0, 11.0)
			var x: float = side * (rng.randf_range(12.0, 15.0) + w / 2.0)
			var z := -TILE / 2.0 + k * 10.0 + 5.0
			var cm := _mat(cols[rng.randi() % cols.size()])
			_mbox(t, Vector3(w, h, d), Vector3(x, h / 2.0, z), cm)
			_mbox(t, Vector3(w + 0.5, 0.4, d + 0.5), Vector3(x, h + 0.2, z), _mat(Color(0.35, 0.33, 0.3)))
			var wx: float = x - side * (w / 2.0)
			for fl in range(int(h / 3.2)):
				for cc in range(int(w / 3.0)):
					wins.append(Vector3(wx, 2.2 + fl * 3.2, z - d / 2.0 + 1.5 + cc * 2.8 * (d / (2.8 * int(w / 3.0)))))
	var wm := MultiMesh.new()
	wm.transform_format = MultiMesh.TRANSFORM_3D
	var wmesh := BoxMesh.new()
	wmesh.size = Vector3(0.12, 1.4, 1.1)
	wm.mesh = wmesh
	wm.instance_count = wins.size()
	for n in range(wins.size()):
		wm.set_instance_transform(n, Transform3D(Basis(), wins[n]))
	var wmi := MultiMeshInstance3D.new()
	wmi.multimesh = wm
	wmi.material_override = win_mat
	t.add_child(wmi)
	if first:
		var gx := 10.0
		var cmat := _mat(Color(0.9, 0.9, 0.92))
		_mbox(t, Vector3(9.0, 0.4, 8.0), Vector3(gx + 4.5, 5.0, -4.0), _mat(Color(0.85, 0.1, 0.1)))
		for px in [gx + 1.0, gx + 8.0]:
			for pz in [-7.0, -1.0]:
				_mbox(t, Vector3(0.4, 5.0, 0.4), Vector3(px, 2.5, pz), cmat)
		_mbox(t, Vector3(1.0, 1.4, 0.8), Vector3(gx + 3.0, 0.7, -4.0), _mat(Color(0.2, 0.2, 0.22)))
		_mbox(t, Vector3(1.0, 1.4, 0.8), Vector3(gx + 6.5, 0.7, -4.0), _mat(Color(0.2, 0.2, 0.22)))
		_mbox(t, Vector3(5.0, 3.2, 6.0), Vector3(gx + 13.0, 1.6, -4.0), cmat)
		var lb := Label3D.new()
		lb.text = "PETROL"
		lb.font_size = 200
		lb.pixel_size = 0.016
		lb.modulate = Color(1, 1, 1)
		lb.outline_modulate = Color(0.5, 0.02, 0.02)
		lb.rotation.y = -PI / 2.0
		lb.position = Vector3(gx - 0.2, 5.9, -4.0)
		t.add_child(lb)
		var fl := OmniLight3D.new()
		fl.position = Vector3(gx + 4.0, 4.6, -4.0)
		fl.light_color = Color(1.0, 0.95, 0.85)
		fl.light_energy = 3.0
		fl.omni_range = 22.0
		fl.shadow_enabled = false
		t.add_child(fl)
		var strip := MeshInstance3D.new()
		var sbm := BoxMesh.new()
		sbm.size = Vector3(8.6, 0.12, 0.3)
		strip.mesh = sbm
		var smm := StandardMaterial3D.new()
		smm.albedo_color = Color(1, 1, 1)
		smm.emission_enabled = true
		smm.emission = Color(1.0, 0.95, 0.85)
		smm.emission_energy_multiplier = 2.5
		strip.material_override = smm
		strip.position = Vector3(gx + 4.5, 4.9, 0.05)
		t.add_child(strip)
	else:
		var mm := MeshInstance3D.new()
		var mc := CylinderMesh.new()
		mc.top_radius = 0.6
		mc.bottom_radius = 1.0
		mc.height = 26.0
		mm.mesh = mc
		mm.material_override = _mat(Color(0.93, 0.9, 0.82))
		mm.position = Vector3(-8.0, 13.0, 15.0)
		t.add_child(mm)
		var cap := MeshInstance3D.new()
		var cs := SphereMesh.new()
		cs.radius = 1.0
		cs.height = 2.4
		cap.mesh = cs
		cap.material_override = _mat(Color(0.2, 0.55, 0.35))
		cap.position = Vector3(-8.0, 27.0, 15.0)
		t.add_child(cap)

func _depot_tile(t: Node3D, rng: RandomNumberGenerator) -> void:
	var cols := [Color(0.62, 0.22, 0.16), Color(0.14, 0.32, 0.55), Color(0.18, 0.42, 0.25), Color(0.75, 0.45, 0.1), Color(0.5, 0.5, 0.52)]
	for side in [-1.0, 1.0]:
		var base: float = side * 7.0
		for k in range(3):
			for lv in range(3):
				var cc: Color = cols[rng.randi() % cols.size()]
				var cw := 6.2
				var ch := 2.6
				var cd := 2.45
				var cx: float = base + side * (cw / 2.0)
				var cz := -12.0 + k * 3.0
				_mbox(t, Vector3(cw, ch, cd), Vector3(cx, ch / 2.0 + lv * ch, cz), _mat(cc))
		var wb := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(11.0, 6.5, 9.0)
		wb.mesh = wm
		wb.material_override = _mat(Color(0.78, 0.76, 0.7))
		wb.position = Vector3(side * 22.0, 3.25, 12.0)
		t.add_child(wb)
		var wroof := MeshInstance3D.new()
		var rb := BoxMesh.new()
		rb.size = Vector3(11.6, 0.4, 9.6)
		wroof.mesh = rb
		wroof.material_override = _mat(Color(0.42, 0.44, 0.46))
		wroof.position = Vector3(side * 22.0, 6.7, 12.0)
		t.add_child(wroof)
		var door := MeshInstance3D.new()
		var db := BoxMesh.new()
		db.size = Vector3(0.15, 4.6, 5.4)
		door.mesh = db
		door.material_override = _mat(Color(0.55, 0.56, 0.58))
		door.position = Vector3(side * 16.6, 2.3, 12.0)
		t.add_child(door)
		for pz in [-13.0, -4.0]:
			var leg := MeshInstance3D.new()
			var lb := BoxMesh.new()
			lb.size = Vector3(0.5, 9.0, 0.5)
			leg.mesh = lb
			leg.material_override = _mat(Color(0.85, 0.68, 0.1))
			leg.position = Vector3(side * 18.0, 4.5, pz)
			t.add_child(leg)
		var beam := MeshInstance3D.new()
		var bb2 := BoxMesh.new()
		bb2.size = Vector3(0.6, 0.7, 9.6)
		beam.mesh = bb2
		beam.material_override = _mat(Color(0.85, 0.68, 0.1))
		beam.position = Vector3(side * 18.0, 9.2, -8.5)
		t.add_child(beam)
		var hoist := MeshInstance3D.new()
		var hb := BoxMesh.new()
		hb.size = Vector3(0.35, 2.4, 0.35)
		hoist.mesh = hb
		hoist.material_override = _mat(Color(0.3, 0.3, 0.32))
		hoist.position = Vector3(side * 18.0, 7.9, -8.5)
		t.add_child(hoist)
	var lb3 := Label3D.new()
	lb3.text = "DEPOT"
	lb3.font_size = 260
	lb3.pixel_size = 0.016
	lb3.modulate = Color(1, 0.92, 0.6)
	lb3.outline_modulate = Color(0.15, 0.1, 0.02)
	lb3.rotation.y = 0.0
	lb3.position = Vector3(-6.6, 6.6, 8.0)
	t.add_child(lb3)
	for side in [-1.0, 1.0]:
		for k in range(2):
			var lz := -12.0 + k * 16.0
			var lx: float = side * 6.6
			var post := MeshInstance3D.new()
			var pc := CylinderMesh.new()
			pc.top_radius = 0.12
			pc.bottom_radius = 0.18
			pc.height = 7.0
			pc.radial_segments = 6
			post.mesh = pc
			post.material_override = _mat(Color(0.24, 0.24, 0.27))
			post.position = Vector3(lx, 3.5, lz)
			t.add_child(post)
			var ol := OmniLight3D.new()
			ol.position = Vector3(lx - side * 1.0, 6.7, lz)
			ol.light_color = Color(1.0, 0.88, 0.65)
			ol.light_energy = 3.4
			ol.omni_range = 26.0
			ol.shadow_enabled = false
			t.add_child(ol)

func _make_car(kind: int, col: Color) -> Node3D:
	var n := Node3D.new()
	if kind == 0:
		_box(n, Vector3(1.8, 0.65, 4.2), Vector3(0, 0.65, 0), col)
		_box(n, Vector3(1.5, 0.55, 2.2), Vector3(0, 1.22, 0.3), Color(0.08, 0.1, 0.14))
		_box(n, Vector3(1.52, 0.08, 1.6), Vector3(0, 1.52, 0.3), col)
		for z in [-1.4, 1.4]:
			for x in [-0.95, 0.95]:
				_carwheel(n, Vector3(x, 0.33, z), 0.33)
		for x in [-0.6, 0.6]:
			_boxe(n, Vector3(0.4, 0.15, 0.06), Vector3(x, 0.7, -2.12), Color(1.0, 0.97, 0.85))
			_boxe(n, Vector3(0.4, 0.15, 0.06), Vector3(x, 0.7, 2.12), Color(0.9, 0.05, 0.05))
	else:
		_box(n, Vector3(2.5, 2.9, 6.6), Vector3(0, 2.1, 1.3), Color(0.9, 0.9, 0.88))
		_box(n, Vector3(2.4, 2.2, 2.1), Vector3(0, 1.7, -3.1), col)
		_box(n, Vector3(2.0, 0.8, 0.1), Vector3(0, 2.2, -4.1), Color(0.08, 0.1, 0.14))
		for z in [-3.1, 2.0, 3.4]:
			for x in [-1.2, 1.2]:
				_carwheel(n, Vector3(x, 0.5, z), 0.5)
		for x in [-0.8, 0.8]:
			_boxe(n, Vector3(0.4, 0.2, 0.06), Vector3(x, 0.9, -4.15), Color(1.0, 0.97, 0.85))
			_boxe(n, Vector3(0.4, 0.2, 0.06), Vector3(x, 0.9, 4.62), Color(0.9, 0.05, 0.05))
	return n

func _build_traffic() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in range(26):
		var oncoming: bool = i % 2 == 0
		var kind: int = 1 if rng.randf() < 0.3 else 0
		var colr := Color.from_hsv(rng.randf(), rng.randf_range(0.3, 0.85), rng.randf_range(0.5, 0.95))
		var c := _make_car(kind, colr)
		c.position = Vector3(-2.8 if oncoming else 2.8, 0.0, truck.position.z - rng.randf_range(25.0, 420.0))
		if oncoming:
			c.rotation.y = PI
		add_child(c)
		cars.append({"n": c, "on": oncoming, "v": rng.randf_range(14.0, 22.0) if oncoming else rng.randf_range(9.0, 15.0), "k": kind})

func _traffic(dt: float) -> void:
	if cars.is_empty():
		_build_traffic()
	crash_cd = maxf(0.0, crash_cd - dt)
	for d in cars:
		var n: Node3D = d["n"]
		var v: float = d["v"]
		n.position.z += (v if d["on"] else -v) * dt
		var zt: float = truck.position.z
		var nz: float = n.position.z
		var lane: float = -2.8 if d["on"] else 2.8
		n.position.x = _cz(nz) - _cz(zt) + lane
		n.position.y = _hz(nz) - _hz(zt)
		n.rotation.y = atan(_cdz(nz)) + (PI if d["on"] else 0.0)
		n.rotation.x = atan(-_hdz(nz)) * (-1.0 if d["on"] else 1.0)
		if n.position.z > truck.position.z + 50.0:
			n.position.z = truck.position.z - randf_range(200.0, 450.0)
		elif n.position.z < truck.position.z - 750.0:
			n.position.z = truck.position.z + 30.0
		var half: float = 2.1 if int(d["k"]) == 0 else 4.4
		if crash_cd <= 0.0 and absf(n.position.x - truck.position.x) < (1.45 + 0.95) and absf(n.position.z - (truck.position.z + 6.3)) < 8.0 + half:
			crash_cd = 2.5
			cond = maxf(0.0, cond - 8.0)
			speed *= 0.4
			_sfx("thud")
			_toast("Crash! Truck damaged.")

func _save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("g", "money", money)
	cf.set_value("g", "fuel", fuel)
	cf.set_value("g", "city", city)
	cf.set_value("g", "jobs", jobs_done)
	cf.set_value("g", "cond", cond)
	cf.set_value("g", "elv", engine_lv)
	cf.set_value("g", "tlv", tune_lv)
	cf.set_value("g", "tier", tier)
	cf.set_value("g", "drivers", drivers)
	cf.set_value("g", "mk", mk)
	cf.set_value("g", "prem", prem)
	cf.set_value("g", "paint", paint_i)
	cf.set_value("g", "energy", energy)
	cf.save("user://save.cfg")

func _load() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://save.cfg") == OK:
		money = cf.get_value("g", "money", 500)
		fuel = cf.get_value("g", "fuel", 100.0)
		city = cf.get_value("g", "city", 0)
		jobs_done = cf.get_value("g", "jobs", 0)
		cond = cf.get_value("g", "cond", 100.0)
		engine_lv = cf.get_value("g", "elv", 0)
		tune_lv = cf.get_value("g", "tlv", 0)
		tier = cf.get_value("g", "tier", 0)
		drivers = cf.get_value("g", "drivers", 0)
		mk = cf.get_value("g", "mk", 0)
		prem = cf.get_value("g", "prem", false)
		paint_i = cf.get_value("g", "paint", 0)
		energy = cf.get_value("g", "energy", 100.0)

func _make_offers() -> void:
	offers.clear()
	var idx: Array = []
	for i in range(CITIES.size()):
		if i != city:
			idx.append(i)
	idx.shuffle()
	for q in range(3):
		var ti: int = idx[q]
		var km := _km(city, ti)
		var d: int = int(clamp(round(km * 10.0 / 50.0) * 50.0, 1200.0, 6500.0))
		var tons: int = randi_range(4, 24)
		var pay: int = int(round(d / 5.0 * (0.45 + tons / 28.0) / 10.0) * 10.0) + randi_range(0, 4) * 10
		offers.append({"to": ti, "d": d, "tons": tons, "pay": pay, "t": int(d / 19.0) + 25, "cargo": CARGO[randi() % CARGO.size()]})

func _sbox(col: Color, border: Color, bw: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(14)
	s.border_color = border
	s.border_width_left = bw
	s.content_margin_left = 22
	s.content_margin_right = 18
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s

func _mk_btn(txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(620, 84)
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_stylebox_override("normal", _sbox(Color(0.13, 0.16, 0.2, 0.95), Color(0.98, 0.62, 0.1), 8))
	b.add_theme_stylebox_override("hover", _sbox(Color(0.2, 0.24, 0.3, 0.95), Color(1.0, 0.75, 0.2), 8))
	b.add_theme_stylebox_override("pressed", _sbox(Color(0.98, 0.62, 0.1, 0.95), Color(1, 1, 1), 8))
	b.add_theme_color_override("font_color", Color(0.93, 0.95, 0.98))
	b.add_theme_color_override("font_pressed_color", Color(0.05, 0.05, 0.05))
	b.pressed.connect(cb)
	menu_box.add_child(b)
	return b

func _open_menu(msg: String) -> void:
	menu_open = true
	page = "jobs"
	menu_msg = msg
	job = {}
	gate.visible = false
	_make_offers()
	_build_menu()
	menu_root.visible = true
	_save()

var sel := 0
var money_lbl: Label
func _lbl(txt: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l

func _build_menu() -> void:
	for c in menu_box.get_children():
		c.queue_free()
	sel = clampi(sel, 0, maxi(0, offers.size() - 1))
	if page != "jobs":
		_build_page()
		return
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 24)
	top.add_child(_lbl(CITIES[city][0].to_upper(), 40, Color(0.98, 0.7, 0.2)))
	var msgl := _lbl(menu_msg, 20, Color(0.75, 0.8, 0.88))
	msgl.autowrap_mode = TextServer.AUTOWRAP_WORD
	msgl.custom_minimum_size = Vector2(560, 0)
	msgl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(msgl)
	menu_box.add_child(top)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	menu_box.add_child(row)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	row.add_child(left)
	var mp := MapCtl.new()
	mp.main = self
	mp.custom_minimum_size = Vector2(600, 300)
	left.add_child(mp)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	left.add_child(tabs)
	for i in range(offers.size()):
		var o: Dictionary = offers[i]
		var ii := i
		var b := Button.new()
		b.text = "%s\n%d EGP" % [CITIES[o["to"]][0], o["pay"]]
		b.custom_minimum_size = Vector2(190, 74)
		b.add_theme_font_size_override("font_size", 22)
		var on := (i == sel)
		b.add_theme_stylebox_override("normal", _sbox(Color(0.2, 0.3, 0.45, 0.95) if on else Color(0.12, 0.14, 0.18, 0.95), Color(0.3, 0.8, 0.4) if on else Color(0.3, 0.32, 0.38), 6))
		b.add_theme_stylebox_override("hover", _sbox(Color(0.2, 0.3, 0.45, 0.95), Color(0.3, 0.8, 0.4), 6))
		b.add_theme_stylebox_override("pressed", _sbox(Color(0.3, 0.45, 0.65, 0.95), Color(1, 1, 1), 6))
		b.pressed.connect(func(): sel = ii; _build_menu())
		tabs.add_child(b)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(380, 0)
	var cs := _sbox(Color(0.08, 0.1, 0.14, 0.95), Color(0.3, 0.32, 0.4), 2)
	cs.set_corner_radius_all(16)
	card.add_theme_stylebox_override("panel", cs)
	row.add_child(card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	card.add_child(cv)
	cv.add_child(_lbl("Cargo Details", 26, Color(0.9, 0.93, 1.0)))
	if offers.size() > 0:
		var o2: Dictionary = offers[sel]
		cv.add_child(_lbl("%s (%d Tons)" % [o2["cargo"], o2["tons"]], 24, Color(1.0, 0.85, 0.5)))
		cv.add_child(_lbl("From: %s" % CITIES[city][0], 22, Color(0.8, 0.85, 0.92)))
		cv.add_child(_lbl("To: %s" % CITIES[o2["to"]][0], 22, Color(0.8, 0.85, 0.92)))
		cv.add_child(_lbl("Distance: %.1f km   Time: %ds" % [o2["d"] / 1000.0, o2["t"]], 20, Color(0.7, 0.75, 0.85)))
		cv.add_child(_lbl("Reward:", 22, Color(0.8, 0.85, 0.92)))
		cv.add_child(_lbl("EGP %d" % o2["pay"], 40, Color(0.5, 0.95, 0.35)))
	var acc := Button.new()
	acc.text = "Accept Job"
	acc.custom_minimum_size = Vector2(340, 70)
	acc.add_theme_font_size_override("font_size", 30)
	acc.add_theme_stylebox_override("normal", _sbox(Color(0.15, 0.62, 0.2), Color(0.5, 0.95, 0.4), 0))
	acc.add_theme_stylebox_override("hover", _sbox(Color(0.2, 0.72, 0.25), Color(0.5, 0.95, 0.4), 0))
	acc.add_theme_stylebox_override("pressed", _sbox(Color(0.1, 0.45, 0.14), Color(1, 1, 1), 0))
	acc.pressed.connect(func(): _start_job(sel))
	cv.add_child(acc)
	var need := int(ceil((100.0 - fuel) * 3.0))
	var rf := Button.new()
	rf.text = "Refuel (%d EGP)" % need
	rf.custom_minimum_size = Vector2(340, 52)
	rf.add_theme_font_size_override("font_size", 22)
	rf.add_theme_stylebox_override("normal", _sbox(Color(0.14, 0.16, 0.2), Color(0.98, 0.62, 0.1), 6))
	rf.pressed.connect(func(): _refuel())
	cv.add_child(rf)
	var st := _lbl("EGP %d    Fuel %d%%    Jobs %d" % [money, int(fuel), jobs_done], 20, Color(0.55, 0.9, 0.6))
	cv.add_child(st)

func _refuel() -> void:
	var need := int(ceil((100.0 - fuel) * 3.0))
	var c := mini(money, need)
	fuel = minf(100.0, fuel + c / 3.0)
	money -= c
	_open_menu("Fuel tank refilled." if c >= need else "Not enough money for a full tank.")

func _start_job(i: int) -> void:
	if fuel < 5.0:
		_open_menu("Out of fuel. Refuel first.")
		return
	job = offers[i]
	z0 = truck.position.z
	tleft = float(job["t"])
	gate.position = Vector3(0, 0, z0 - float(job["d"]))
	gate.visible = true
	menu_root.visible = false
	menu_open = false
	_sfx("hiss")
	_toast("Deliver %s to %s" % [job["cargo"], CITIES[job["to"]][0]])

func _toast(t: String) -> void:
	toast_lbl.text = t
	toast_t = 3.5

func _game_tick(dt: float) -> void:
	if money_lbl:
		money_lbl.text = "  EGP %d  +" % money
	if not job.is_empty():
		var travelled: float = z0 - truck.position.z
		var rem: float = float(job["d"]) - travelled
		tleft -= dt
		fuel = maxf(0.0, fuel - speed * dt * 0.0045 * (1.0 + float(job["tons"]) / 60.0))
		hud.text = "%s > %s\n%.1f km   %ds\nFuel %d%%" % [CITIES[city][0], CITIES[job["to"]][0], maxf(0.0, rem) / 1000.0, maxi(0, int(tleft)), int(fuel)]
		if rem <= 6.0:
			var late := tleft < 0.0
			var pay: int = int(float(job["pay"]) * (1.0 + 0.15 * drivers + 0.10 * mk)) / (2 if late else 1)
			money += pay
			jobs_done += 1
			city = job["to"]
			_sfx("chime")
			_open_menu(("Late, half pay: %d EGP" if late else "Delivered on time! +%d EGP") % pay)
			return
		if fuel <= 0.0 and speed < 1.0:
			var fee := mini(money, 100)
			money -= fee
			fuel = 20.0
			_open_menu("Out of fuel. Tow fee %d EGP." % fee)
	else:
		hud.text = "No active job\nFuel %d%%" % int(fuel)
	if toast_t > 0.0:
		toast_t -= dt
		toast_lbl.modulate.a = clampf(toast_t, 0.0, 1.0)
	else:
		toast_lbl.modulate.a = 0.0

var rcam: Camera3D
func _names(n: Node, d: int) -> void:
	if n is MeshInstance3D:
		var a: AABB = (n as MeshInstance3D).get_aabb()
		print("MESH ", n.name, " pos=", snapped((n as Node3D).global_position, Vector3(0.01, 0.01, 0.01)), " sz=", snapped(a.size, Vector3(0.01, 0.01, 0.01)))
	for c in n.get_children():
		_names(c, d + 1)
func _engine_setup() -> void:
	var p := AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = 22050.0
	gen.buffer_length = 0.25
	p.stream = gen
	p.volume_db = -4.0
	add_child(p)
	p.play()
	eng_play = p.get_stream_playback()
func _engine_fill() -> void:
	if eng_play == null:
		return
	var n := eng_play.get_frames_available()
	if n <= 0:
		return
	var rpm := 700.0 + clampf(speed / 28.0, 0.0, 1.0) * 1500.0 + (350.0 if gas else 0.0)
	var f := rpm / 60.0 * 2.0
	var spd := clampf(speed / 30.0, 0.0, 1.0)
	var rn := clampf(rain_c, 0.0, 1.0)
	var acc := 0.0
	var a_eng := 0.0
	var a_wind := 0.0
	var a_rain := 0.0
	for i in range(n):
		eng_ph += f / 22050.0
		eng_ph2 += (f * 0.5) / 22050.0
		eng_noise = lerp(eng_noise, randf() * 2.0 - 1.0, 0.25)
		var s := sin(eng_ph * TAU) * 0.45 + sin(eng_ph * 2.0 * TAU) * 0.25 + sin(eng_ph2 * TAU) * 0.35 + signf(sin(eng_ph * 0.5 * TAU)) * 0.08 + eng_noise * (0.1 + (0.1 if gas else 0.0))
		var amp := 0.28 + (0.18 if gas else 0.0)
		eng_noise2 = lerp(eng_noise2, randf() * 2.0 - 1.0, 0.05)
		var wind := eng_noise2 * (0.045 + spd * 0.30)
		var rainn := (randf() * 2.0 - 1.0) * rn * 0.12
		var fx := 0.0
		if fx_env > 0.002:
			eng_ph3 += fx_hz / 22050.0
			fx = sin(eng_ph3 * TAU) * fx_env * 0.45 + (randf() * 2.0 - 1.0) * fx_env * 0.22
			fx_env *= 0.99972
		var m := clampf(s * amp + wind + rainn + fx, -1.0, 1.0)
		acc += absf(m)
		a_eng += absf(s * amp)
		a_wind += absf(wind)
		a_rain += absf(rainn)
		eng_play.push_frame(Vector2(m, m))
	var inv := 1.0 / float(n)
	aud_rms = lerp(aud_rms, acc * inv, 0.25)
	aud_eng = lerp(aud_eng, a_eng * inv, 0.25)
	aud_wind = lerp(aud_wind, a_wind * inv, 0.25)
	aud_rain = lerp(aud_rain, a_rain * inv, 0.25)
	aud_peak_eng = maxf(aud_peak_eng, aud_eng)
	aud_peak_wind = maxf(aud_peak_wind, aud_wind)
	aud_peak_rain = maxf(aud_peak_rain, aud_rain)
	aud_peak_rms = maxf(aud_peak_rms, aud_rms)

func _sfx(kind: String) -> void:
	if kind == "thud":
		fx_env = 1.0
		fx_hz = 52.0
	elif kind == "hiss":
		fx_env = 0.5
		fx_hz = 1400.0
	else:
		fx_env = 0.45
		fx_hz = 880.0

func _apply_paint(n: Node, col: Color) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for i in range(mi.mesh.get_surface_count()):
			var mt := mi.mesh.surface_get_material(i)
			if mt and String(mt.resource_name) == "paint" and mt is StandardMaterial3D:
				var nm := (mt as StandardMaterial3D).duplicate() as StandardMaterial3D
				nm.albedo_color = col
				nm.metallic = 0.45
				nm.roughness = 0.28
				mi.set_surface_override_material(i, nm)
	for c in n.get_children():
		_apply_paint(c, col)

func _tbox(sz: Vector3, pos: Vector3, col: Color, rough: float = 0.6, met: float = 0.0) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "trl_box"
	var b := BoxMesh.new()
	b.size = sz
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = met
	mi.material_override = m
	mi.position = pos
	truck.add_child(mi)

func _make_trailer() -> void:
	_tbox(Vector3(2.9, 3.0, 12.6), Vector3(0, 2.75, 7.8), Color(0.9, 0.9, 0.88), 0.5)
	_tbox(Vector3(2.95, 0.12, 12.7), Vector3(0, 1.3, 7.8), Color(0.12, 0.12, 0.13))
	_tbox(Vector3(2.94, 0.5, 12.0), Vector3(0, 2.0, 7.8), Color(0.75, 0.08, 0.08), 0.4)
	_tbox(Vector3(2.0, 0.25, 12.4), Vector3(0, 1.0, 7.8), Color(0.08, 0.08, 0.09))
	_tbox(Vector3(2.3, 0.35, 0.1), Vector3(0, 1.45, 14.15), Color(0.9, 0.1, 0.1), 0.3)
	for z in [10.2, 11.4, 12.6]:
		for x in [-1.1, 1.1]:
			var w := MeshInstance3D.new()
			w.name = "trl_wheel"
			var c := CylinderMesh.new()
			c.top_radius = 0.5
			c.bottom_radius = 0.5
			c.height = 0.34
			w.mesh = c
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.05, 0.05, 0.055)
			m.roughness = 0.9
			w.material_override = m
			w.rotation.z = PI / 2.0
			w.position = Vector3(x, 0.5, z)
			truck.add_child(w)

func _find_glass(n: Node) -> void:
	if n is MeshInstance3D and not String(n.name).begins_with("wheel") and not String(n.name).begins_with("trl"):
		hide_nodes.append(n)
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for i in range(mi.mesh.get_surface_count()):
			var mt := mi.mesh.surface_get_material(i)
			if mt == null and mi.get_surface_override_material(i):
				mt = mi.get_surface_override_material(i)
			if mt and String(mt.resource_name).to_lower().contains("glass"):
				glass_nodes.append(mi)
				print("GLASS ", mi.name)
	for c in n.get_children():
		_find_glass(c)

func _aabb(n: Node, xf: Transform3D) -> AABB:
	var res := AABB()
	var first := true
	var stack := [[n, xf]]
	while stack.size() > 0:
		var it = stack.pop_back()
		var node: Node = it[0]
		var t: Transform3D = it[1]
		if node is Node3D:
			t = t * (node as Node3D).transform
		if node is MeshInstance3D:
			var a: AABB = t * (node as MeshInstance3D).get_aabb()
			if first:
				res = a
				first = false
			else:
				res = res.merge(a)
		for c in node.get_children():
			stack.push_back([c, t])
	return res

func _tree_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.95
	return m

func _add_part(st: SurfaceTool, mesh: Mesh, xf: Transform3D, col: Color, jit: float = 0.0) -> void:
	var arr := mesh.surface_get_arrays(0)
	var cols := PackedColorArray()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var h := 1.0
	for v in vs:
		h = max(h, abs(v.y) * 2.0)
	for i in range(vs.size()):
		var v := vs[i]
		var k := clampf(v.y / h + 0.5, 0.0, 1.0)
		cols.append(Color(col.r, col.g, col.b) * (0.55 + 0.6 * k))
		if jit > 0.0:
			var hs: float = float(hash(Vector3i(int(v.x * 50.0), int(v.y * 50.0), int(v.z * 50.0))) % 1000) / 1000.0
			vs[i] = v + Vector3(hs - 0.5, (hs * 3.7 - int(hs * 3.7)) - 0.5, (hs * 7.3 - int(hs * 7.3)) - 0.5) * jit
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_COLOR] = cols
	var tmp := ArrayMesh.new()
	tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	st.append_from(tmp, 0, xf)

func _make_tree_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tr := CylinderMesh.new()
	tr.top_radius = 0.18
	tr.bottom_radius = 0.28
	tr.height = 2.0
	tr.radial_segments = 6
	_add_part(st, tr, Transform3D(Basis(), Vector3(0, 1.0, 0)), Color(0.28, 0.2, 0.13))
	var greens := [Color(0.1, 0.32, 0.12), Color(0.14, 0.4, 0.14), Color(0.2, 0.46, 0.16)]
	for i in range(6):
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = 2.1 - i * 0.28
		c.height = 2.0
		c.radial_segments = 11
		c.rings = 2
		_add_part(st, c, Transform3D(Basis().rotated(Vector3.UP, i * 0.9), Vector3(0, 1.8 + i * 0.95, 0)), greens[i % 3], 0.55)
	st.generate_normals()
	return st.commit()

func _make_broad_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tr := CylinderMesh.new()
	tr.top_radius = 0.2
	tr.bottom_radius = 0.34
	tr.height = 3.2
	tr.radial_segments = 6
	_add_part(st, tr, Transform3D(Basis(), Vector3(0, 1.6, 0)), Color(0.3, 0.22, 0.15))
	var gc := [Color(0.22, 0.45, 0.14), Color(0.28, 0.52, 0.16), Color(0.18, 0.4, 0.13), Color(0.34, 0.55, 0.2)]
	var offs := [Vector3(0, 4.6, 0), Vector3(1.3, 3.9, 0.4), Vector3(-1.2, 4.0, -0.5), Vector3(0.3, 5.5, -0.9), Vector3(-0.4, 4.2, 1.3), Vector3(0.6, 3.6, -1.4)]
	for i in range(offs.size()):
		var s := SphereMesh.new()
		s.radius = 1.5 - (i % 3) * 0.15
		s.height = s.radius * 1.8
		s.radial_segments = 10
		s.rings = 6
		_add_part(st, s, Transform3D(Basis(), offs[i]), gc[i % 4], 0.5)
	st.generate_normals()
	return st.commit()

func _box(parent: Node3D, size: Vector3, pos: Vector3, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)

func _btn(ui: CanvasLayer, txt: String, pos: Vector2, key: String) -> void:
	var b := Button.new()
	b.text = txt
	b.position = pos
	b.custom_minimum_size = Vector2(150, 130)
	b.add_theme_font_size_override("font_size", 32)
	b.modulate = Color(1, 1, 1, 0.7)
	b.button_down.connect(func(): _pset(key, true))
	b.button_up.connect(func(): _pset(key, false))
	ui.add_child(b)

func _pset(k: String, v: bool) -> void:
	match k:
		"gas": gas = v
		"brake": brake = v
		"l": kl = v
		"r": kr = v

var demo_t0 := -1
var demo_n := 0
var plan_n := 5
func _bridge_tile(t: Node3D, rng: RandomNumberGenerator) -> void:
	var conc := Color(0.76, 0.75, 0.71)
	var conc_d := Color(0.6, 0.6, 0.58)
	_mbox(t, Vector3(150.0, 1.15, 10.4), Vector3(0, 8.6, 0), _mat(conc))
	_mbox(t, Vector3(150.0, 0.16, 8.2), Vector3(0, 9.22, 0), _mat(Color(0.22, 0.22, 0.24)))
	for sz in [-1.0, 1.0]:
		_mbox(t, Vector3(150.0, 1.15, 0.45), Vector3(0, 9.8, sz * 5.05), _mat(conc_d))
	_mbox(t, Vector3(19.2, 0.9, 10.8), Vector3(0, 8.0, 0), _mat(conc_d))
	for px in [-8.8, -30.0, 30.0, 54.0]:
		_mbox(t, Vector3(2.4, 8.0, 2.4), Vector3(px, 4.0, 0), _mat(conc_d))
	for c in [[-24.0, Color(0.8, 0.2, 0.2)], [18.0, Color(0.2, 0.35, 0.7)]]:
		_mbox(t, Vector3(2.0, 1.1, 4.4), Vector3(c[0], 9.85, 2.4), _mat(c[1]))
		_mbox(t, Vector3(1.8, 0.7, 2.2), Vector3(c[0], 10.65, 2.4), _mat(Color(0.15, 0.15, 0.18)))
	for gx in [-7.9, 7.9]:
		_mbox(t, Vector3(0.6, 7.8, 0.6), Vector3(gx, 3.9, 16.0), _mat(Color(0.55, 0.56, 0.58)))
	_mbox(t, Vector3(16.4, 0.6, 0.6), Vector3(0, 7.6, 16.0), _mat(Color(0.55, 0.56, 0.58)))
	_mbox(t, Vector3(7.6, 2.9, 0.2), Vector3(-3.9, 6.15, 15.9), _mat(Color(0.07, 0.34, 0.18)))
	_mbox(t, Vector3(7.6, 2.9, 0.2), Vector3(3.9, 6.15, 15.9), _mat(Color(0.07, 0.34, 0.18)))
	var sg1 := Label3D.new()
	sg1.text = "CAIRO 120"
	sg1.font_size = 120
	sg1.pixel_size = 0.0105
	sg1.modulate = Color(1, 1, 1)
	sg1.outline_modulate = Color(0.05, 0.1, 0.05)
	sg1.position = Vector3(-3.9, 6.15, 16.06)
	t.add_child(sg1)
	var sg2 := Label3D.new()
	sg2.text = "LUXOR 40"
	sg2.font_size = 120
	sg2.pixel_size = 0.0105
	sg2.modulate = Color(1, 1, 1)
	sg2.outline_modulate = Color(0.05, 0.1, 0.05)
	sg2.position = Vector3(3.9, 6.15, 16.06)
	t.add_child(sg2)
	for bz in [-17.5, -8.5, 8.5, 17.5]:
		for bx in [-6.15, 6.15]:
			_mbox(t, Vector3(0.45, 0.95, 7.8), Vector3(bx, 0.48, bz), _mat(Color(0.87, 0.86, 0.83)))

func _tunnel_tile(t: Node3D, rng: RandomNumberGenerator) -> void:
	var skip := int(OS.get_environment("TUNSKIP")) if OS.has_environment("TUNSKIP") else 0
	var conc := Color(0.7, 0.69, 0.66)
	var dark := Color(0.2, 0.2, 0.22)
	if skip & 2 == 0:
		_mbox(t, Vector3(0.85, 8.2, 40.0), Vector3(-6.4, 4.1, 0), _mat(conc))
		_mbox(t, Vector3(0.85, 8.2, 40.0), Vector3(6.4, 4.1, 0), _mat(conc))
	var dbg := OS.has_environment("TUNDBG")
	if not dbg:
		_mbox(t, Vector3(14.0, 0.9, 40.0), Vector3(0, 8.6, 0), _mat(conc))
	if skip & 4 == 0:
		_mbox(t, Vector3(0.2, 7.2, 39.0), Vector3(-5.95, 3.6, 0), _mat(dark))
		_mbox(t, Vector3(0.2, 7.2, 39.0), Vector3(5.95, 3.6, 0), _mat(dark))
	if not dbg:
		_mbox(t, Vector3(12.2, 0.25, 39.0), Vector3(0, 8.05, 0), _mat(dark))
	for pz in [-20.0, 20.0]:
		_mbox(t, Vector3(5.2, 11.0, 1.4), Vector3(-8.4, 5.5, pz), _mat(conc))
		_mbox(t, Vector3(5.2, 11.0, 1.4), Vector3(8.4, 5.5, pz), _mat(conc))
		_mbox(t, Vector3(6.6, 3.6, 1.4), Vector3(0, 9.2, pz), _mat(conc))
		_mbox(t, Vector3(13.2, 0.55, 1.7), Vector3(0, 7.35, pz), _mat(Color(0.87, 0.86, 0.82)))
	if not dbg:
		_mbox(t, Vector3(34.0, 3.2, 44.0), Vector3(0, 10.3, 0), _mat(Color(0.55, 0.5, 0.38)))
	for pz in [-20.0, 20.0]:
		_mbox(t, Vector3(1.0, 8.2, 0.55), Vector3(-6.9, 4.1, pz), _mat(Color(0.86, 0.85, 0.82)))
		_mbox(t, Vector3(1.0, 8.2, 0.55), Vector3(6.9, 4.1, pz), _mat(Color(0.86, 0.85, 0.82)))
		_mbox(t, Vector3(14.8, 1.0, 0.55), Vector3(0, 8.1, pz), _mat(Color(0.86, 0.85, 0.82)))
		_mbox(t, Vector3(9.0, 0.4, 0.3), Vector3(0, 7.4, pz - (0.9 if pz > 0.0 else -0.9)), _mat(Color(1.0, 0.92, 0.75), true))
	for k in range(5):
		_mbox(t, Vector3(1.7, 0.2, 0.55), Vector3(0, 7.95, -16.0 + k * 8.0), _mat(Color(1.0, 0.94, 0.78), true))
	for k in range(0 if skip & 1 != 0 else 3):
		var ol := OmniLight3D.new()
		ol.position = Vector3(0, 7.2, -12.0 + k * 12.0)
		ol.light_color = Color(1.0, 0.9, 0.72)
		ol.omni_range = 24.0
		ol.light_energy = 2.4
		t.add_child(ol)
	for hs in [-1.0, 1.0]:
		var md := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 1.0
		sp.height = 1.0
		sp.radial_segments = 14
		sp.rings = 6
		md.mesh = sp
		md.material_override = _mat(Color(0.63, 0.56, 0.42))
		md.scale = Vector3(rng.randf_range(12.0, 15.0), rng.randf_range(16.0, 22.0), rng.randf_range(24.0, 28.0))
		md.position = Vector3(hs * rng.randf_range(21.0, 23.0), -2.0, 0)
		t.add_child(md)

func _demo() -> void:
	var mn := OS.get_model_name().to_lower()
	if not (mn.contains("sdk") or mn.contains("emulator") or OS.has_feature("x86_64")):
		return
	if demo_t0 < 0:
		print("DEMO start model=", mn)
		money = 20000
		_buy_tier(1)
		_buy_tier(2)
		_buy_prem()
		_buy_driver()
		_buy_mk()
		paint_i = 6
		if truck_model != null:
			_apply_paint(truck_model, PAINTS[paint_i][1])
		menu_msg = "Welcome, driver. Pick a load."
	if demo_t0 < 0:
		demo_t0 = Time.get_ticks_msec()
	var t := (Time.get_ticks_msec() - demo_t0) / 1000.0
	if demo_t0 >= 0 and menu_open and (Time.get_ticks_msec() - demo_t0) / 1000.0 > 9.0 and demo_n >= 1 and demo_n <= plan_n:
		_start_job(0)
	var plan := [[6.0, 0, 0.0], [14.0, 2, 0.0], [20.0, 3, 0.0], [28.0, 0, 0.5], [36.0, 1, 0.5]]
	if demo_n < plan.size():
		var p = plan[demo_n]
		if t >= p[0]:
			camview = p[1]
			gas = demo_n >= 2
			wsteer = p[2]
			var img := get_viewport().get_texture().get_image()
			var er := img.save_png("user://s%d.png" % (demo_n + 1))
			print("DEMO saved ", demo_n + 1, " err=", er)
			demo_n += 1
	elif demo_n == plan.size() and t > 44.0:
		var img2 := get_viewport().get_texture().get_image()
		img2.save_png("user://s6.png")
		demo_n += 1
		_open_page("company")
	elif demo_n == plan.size() + 1 and t > 47.0:
		get_viewport().get_texture().get_image().save_png("user://s7.png")
		demo_n += 1
		_open_page("shop")
	elif demo_n == plan.size() + 2 and t > 50.0:
		get_viewport().get_texture().get_image().save_png("user://s8.png")
		demo_n += 1
		menu_root.visible = false
		menu_open = false
		page = "jobs"
		wmode = 4
		camview = 0
		gas = true
	elif demo_n == plan.size() + 3 and t > 60.0:
		get_viewport().get_texture().get_image().save_png("user://s9.png")
		demo_n += 1
		wmode = 2
		camview = 2
	elif demo_n == plan.size() + 4 and t > 66.0:
		get_viewport().get_texture().get_image().save_png("user://s10.png")
		print("MIRRORPOS rcam=", rcam.global_position, " truck=", truck.position, " cur=", rcam.current)
		demo_n += 1
	elif demo_n == plan.size() + 5 and t > 68.0:
		for d in drive_ui:
			d.visible = false
		_tp_town(16.0, 2)
		camview = 1
		wmode = 1
		gas = false
		brake = true
		wsteer = 0.0
		speed = 0.0
		demo_n += 1
	elif demo_n == plan.size() + 6 and t > 71.0:
		get_viewport().get_texture().get_image().save_png("user://s11.png")
		print("TOWN day truck=", truck.position)
		demo_n += 1
	elif demo_n == plan.size() + 7 and t > 72.5:
		_tp_town(32.0, 3)
		camview = 1
		wmode = 1
		demo_n += 1
	elif demo_n == plan.size() + 8 and t > 75.0:
		get_viewport().get_texture().get_image().save_png("user://s12.png")
		print("TOWN2 day truck=", truck.position)
		demo_n += 1
	elif demo_n == plan.size() + 9 and t > 76.5:
		_tp_town(24.0, 2)
		camview = 1
		wmode = 2
		demo_n += 1
	elif demo_n == plan.size() + 10 and t > 80.5:
		get_viewport().get_texture().get_image().save_png("user://s13.png")
		print("TOWN night truck=", truck.position, " night=", night_c)
		demo_n += 1
	elif demo_n == plan.size() + 11 and t > 78.0:
		_tp_town(6.0, 5)
		camview = 1
		wmode = 1
		demo_n += 1
	elif demo_n == plan.size() + 13 and t > 96.0:
		_tp_town(30.0, 4)
		camview = 1
		wmode = 1
		demo_n += 1
	elif demo_n == plan.size() + 14 and t > 106.0:
		get_viewport().get_texture().get_image().save_png("user://s15.png")
		print("BRIDGE truck=", truck.position)
		demo_n += 1
	elif demo_n == plan.size() + 15 and t > 108.0:
		_tp_town(25.0, 1)
		camview = 1 if OS.has_environment("TUNCHASE") else 2
		wsteer = 0.0
		wmode = 1
		gas = true
		speed = 28.0
		demo_tt = t
		demo_tz = truck.position.z - 25.0
		demo_n += 1
	elif demo_n == plan.size() + 16 and (truck.position.z < demo_tz + 15.0 or t > demo_tt + 90.0):
		get_viewport().get_texture().get_image().save_png("user://s16.png")
		print("TUNNEL1 entrance truck=", truck.position, " tile_z=", demo_tz, " speed=", speed)
		demo_n += 1
	elif demo_n == plan.size() + 17 and (truck.position.z < demo_tz or t > demo_tt + 100.0):
		get_viewport().get_texture().get_image().save_png("user://s17.png")
		print("TUNNEL2 middle truck=", truck.position, " tile_z=", demo_tz, " speed=", speed)
		demo_n += 1
	elif demo_n == plan.size() + 18 and (truck.position.z < demo_tz - 16.0 or t > demo_tt + 110.0):
		get_viewport().get_texture().get_image().save_png("user://s18.png")
		print("TUNNEL3 exit truck=", truck.position, " tile_z=", demo_tz, " speed=", speed)
		demo_n += 1
	elif demo_n == plan.size() + 12 and t > 94.0:
		get_viewport().get_texture().get_image().save_png("user://s14.png")
		print("DEPOT truck=", truck.position)
		print("AUDIOTEST peak eng=%.3f wind=%.3f rain=%.3f rms=%.3f" % [aud_peak_eng, aud_peak_wind, aud_peak_rain, aud_peak_rms])
		demo_n += 1

func _tp_town(ahead: float, want: int) -> void:
	var best := -1.0e9
	var zt: float = truck.position.z
	for i in range(tiles.size()):
		if i % 7 != want:
			continue
		var tz: float = (tiles[i] as Node3D).position.z
		if tz < zt - ahead and tz > best:
			best = tz
	if best > -1.0e8:
		truck.position.z = best + ahead
		truck.position.x = 0.0
		speed = 0.0
		z0 = truck.position.z
		crash_cd = 900.0
		toast_t = 0.0
		print("TP town want=", want, " from=", zt, " to=", truck.position.z)

func _process(dt: float) -> void:
	aud_t += dt
	if aud_t > 3.0:
		aud_t = 0.0
		print("AUDIO rms=%.3f eng=%.3f wind=%.3f rain=%.3f speed=%.1f wmode=%d" % [aud_rms, aud_eng, aud_wind, aud_rain, speed, wmode])
	_demo()
	if tier_root == null:
		_rebuild_tier()
	_traffic(dt)
	_weather(dt)
	_engine_fill()
	if menu_open:
		gas = false
		brake = true
	_game_tick(dt)
	if fuel <= 0.0:
		gas = false
	if speed > 1.0:
		cond = maxf(0.0, cond - speed * dt * 0.0006)
		energy = maxf(0.0, energy - dt * 0.012)
	if gas: speed = min(speed + (10.0 + tune_lv * 2.0 + tier * 3.0) * dt, _vmax())
	elif brake: speed = max(speed - 25.0 * dt, 0.0)
	else: speed = max(speed - 4.0 * dt, 0.0)
	var s := wsteer + (1.0 if kr else 0.0) - (1.0 if kl else 0.0)
	steer = lerp(steer, s, dt * 6.0)
	truck.position.x = clamp(truck.position.x + steer * speed * 0.12 * dt, -3.0, 3.0)
	truck.position.z -= speed * dt
	var zt := truck.position.z
	var c0 := _cz(zt)
	var h0 := _hz(zt)
	var head := atan(_cdz(zt))
	var pitch := atan(-_hdz(zt))
	truck.rotation = Vector3(pitch, head - steer * 0.04, 0.0)
	var hb := Basis(Vector3.UP, head)
	for t in tiles:
		if t.position.z > zt + 60.0:
			t.position.z -= TILE * NT
		var tz: float = t.position.z
		t.position.x = _cz(tz) - c0
		t.position.y = _hz(tz) - h0
		t.rotation = Vector3(atan(-_hdz(tz)), atan(_cdz(tz)), 0.0)
	if gate.visible and not job.is_empty():
		var gz: float = z0 - float(job["d"])
		gate.position = Vector3(_cz(gz) - c0, _hz(gz) - h0, gz)
		gate.rotation.y = atan(_cdz(gz))
	if camview == 0:
		cam.position = truck.position + hb * Vector3(truck.position.x * -0.4 + 13.0, 6.5, 24.0)
		cam.look_at(truck.position + hb * Vector3(0, 2.0, 2.0))
		cam.fov = 62
	elif camview == 3:
		cam.position = truck.position + hb * Vector3(-6.0, 2.3, -7.5)
		cam.look_at(truck.position + hb * Vector3(0.0, 1.9, 0.5))
		cam.fov = 62
	elif camview == 1:
		cam.position = truck.position + hb * Vector3(truck.position.x * -0.4, 11.0, 30.0)
		cam.look_at(truck.position + hb * Vector3(0, 1.0, -8.0))
		cam.fov = 62
	else:
		cam.position = truck.position + hb * cab_pos
		cam.rotation = Vector3(-0.05 + pitch, head - steer * 0.05, 0)
		cam.fov = 75
	dash.visible = camview == 2
	svp_node.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp_node2.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for hn in hide_nodes:
		hn.visible = camview != 2
	rcam.position = truck.position + hb * Vector3(-1.9, 2.8, -1.0)
	rcam.look_at(truck.position + hb * Vector3(-1.2, 1.0, 30.0))
	rcam2.position = truck.position + hb * Vector3(1.9, 2.8, -1.0)
	rcam2.look_at(truck.position + hb * Vector3(1.2, 1.0, 30.0))
	for gn in glass_nodes:
		gn.visible = camview != 2
	if wheel_ui:
		wheel_ui.queue_redraw()
	if dial:
		dial.queue_redraw()
	lbl.text = ""

class WheelCtl extends Control:
	var main
	var down := false
	var ang := 0.0
	func _gui_input(e) -> void:
		if e is InputEventScreenTouch or e is InputEventMouseButton:
			down = e.pressed
			if down:
				_setp(e.position)
			else:
				main.wsteer = 0.0
		elif (e is InputEventScreenDrag or e is InputEventMouseMotion) and down:
			_setp(e.position)
	func _setp(p: Vector2) -> void:
		var c := size / 2.0
		main.wsteer = clampf((p.x - c.x) / (size.x * 0.35), -1.0, 1.0)
	func _draw() -> void:
		var c := size / 2.0
		var r := size.x * 0.46
		ang = lerp(ang, main.steer * 1.6, 0.3)
		draw_set_transform(c, ang, Vector2.ONE)
		draw_arc(Vector2.ZERO, r, 0, TAU, 48, Color(0.08, 0.08, 0.09, 0.8), 22.0, true)
		draw_arc(Vector2.ZERO, r + 10, 0, TAU, 48, Color(0.5, 0.5, 0.52, 0.5), 2.0, true)
		draw_line(Vector2.ZERO, Vector2(-r, r * 0.3), Color(0.08, 0.08, 0.09, 0.85), 14.0)
		draw_line(Vector2.ZERO, Vector2(r, r * 0.3), Color(0.08, 0.08, 0.09, 0.85), 14.0)
		draw_line(Vector2.ZERO, Vector2(0, r), Color(0.08, 0.08, 0.09, 0.85), 14.0)
		draw_circle(Vector2.ZERO, r * 0.2, Color(0.16, 0.16, 0.18, 0.95))
		draw_rect(Rect2(-8, -r - 10, 16, 20), Color(0.95, 0.78, 0.1))

class DialCtl extends Control:
	var main
	func _draw() -> void:
		var c := Vector2(size.x / 2.0, size.y - 20.0)
		var r := 130.0
		draw_circle(c, r + 8, Color(0.05, 0.05, 0.06, 0.85))
		draw_arc(c, r, PI * 0.95, PI * 2.05, 40, Color(0.3, 0.3, 0.33), 4.0, true)
		for i in range(0, 11):
			var a := PI * 0.95 + (PI * 1.1) * i / 10.0
			var d := Vector2(cos(a), sin(a))
			draw_line(c + d * (r - 16), c + d * r, Color(0.9, 0.9, 0.9), 3.0)
		var kmh: float = main.speed * 3.6
		var a2 := PI * 0.95 + (PI * 1.1) * clampf(kmh / 140.0, 0.0, 1.0)
		var d2 := Vector2(cos(a2), sin(a2))
		draw_line(c, c + d2 * (r - 12), Color(1.0, 0.25, 0.15), 4.0)
		draw_circle(c, 9, Color(0.2, 0.2, 0.22))
		var f := ThemeDB.fallback_font
		draw_string(f, c + Vector2(-45, -45), "%d" % int(kmh), HORIZONTAL_ALIGNMENT_CENTER, 90, 40, Color.WHITE)
		var gtxt := "N"
		if kmh > 1.0:
			gtxt = "D%d" % clampi(1 + int(kmh / 17.0), 1, 8)
		draw_string(f, c + Vector2(34, -22), gtxt, HORIZONTAL_ALIGNMENT_LEFT, 44, 20, Color(0.3, 1.0, 0.4))
		draw_string(f, c + Vector2(-30, -22), "km/h", HORIZONTAL_ALIGNMENT_CENTER, 60, 16, Color(0.7, 0.8, 0.9))

class PedalCtl extends Control:
	var main
	var key := "gas"
	var down := false
	func _gui_input(e) -> void:
		if e is InputEventScreenTouch or e is InputEventMouseButton:
			down = e.pressed
			main.set(key, down)
			queue_redraw()
	func _draw() -> void:
		var col := Color(0.55, 0.57, 0.6, 0.95) if not down else Color(0.9, 0.5, 0.2, 0.95)
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.set_corner_radius_all(14)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var n := 8 if key == "gas" else 6
		for i in range(n):
			var y := 14.0 + i * (size.y - 28.0) / float(n)
			draw_line(Vector2(14, y), Vector2(size.x - 14, y), Color(0.15, 0.15, 0.17, 0.9), 4.0)

class MenuBtn extends Control:
	var main
	var kind := "jobs"
	var text := ""
	var rnd := false
	func _gui_input(e) -> void:
		if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:
			match kind:
				"camera":
					main.camview = (main.camview + 1) % 4
				"gear":
					main.wmode = (main.wmode + 1) % 5
					main._toast(["Weather: auto", "Weather: clear day", "Weather: night", "Weather: rain", "Weather: night rain"][main.wmode])
				"pause":
					if main.menu_open:
						return
					main._toast("Finish or cancel your job to open the menu")
				"jobs":
					if main.job.is_empty() and not main.menu_open:
						main._open_menu("Pick a load.")
					elif not main.menu_open:
						main._toast("Finish your current job first")
				_:
					if main.job.is_empty() and not main.menu_open:
						main._open_page(kind)
					elif not main.menu_open:
						main._toast("Finish your current job first")
	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.05, 0.07, 0.1, 0.78)
		sb.set_corner_radius_all(int(size.y / 2.0) if rnd else 12)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var c := Vector2(26, size.y / 2.0) if not rnd else size / 2.0
		var w := Color(0.92, 0.95, 1.0)
		match kind:
			"jobs":
				draw_rect(Rect2(c + Vector2(-12, -8), Vector2(24, 18)), w, false, 2.5)
				draw_rect(Rect2(c + Vector2(-5, -13), Vector2(10, 5)), w, false, 2.5)
			"garage":
				draw_polyline(PackedVector2Array([c + Vector2(-13, 10), c + Vector2(-13, -4), c + Vector2(0, -12), c + Vector2(13, -4), c + Vector2(13, 10)]), w, 2.5)
				draw_rect(Rect2(c + Vector2(-7, 0), Vector2(14, 10)), w, false, 2.5)
			"house":
				draw_polyline(PackedVector2Array([c + Vector2(-12, 4), c + Vector2(0, -10), c + Vector2(12, 4)]), w, 2.5)
				draw_rect(Rect2(c + Vector2(-8, 4), Vector2(16, 8)), w, false, 2.5)
			"company":
				draw_rect(Rect2(c + Vector2(-9, -12), Vector2(18, 24)), w, false, 2.5)
				for yy in range(3):
					draw_line(c + Vector2(-4, -6 + yy * 7), c + Vector2(4, -6 + yy * 7), w, 2.0)
			"shop":
				draw_polyline(PackedVector2Array([c + Vector2(-13, -10), c + Vector2(-8, -10), c + Vector2(-5, 6), c + Vector2(9, 6), c + Vector2(11, -4), c + Vector2(-7, -4)]), w, 2.5)
				draw_circle(c + Vector2(-3, 11), 2.5, w)
				draw_circle(c + Vector2(7, 11), 2.5, w)
			"gear":
				draw_arc(c, 10, 0, TAU, 24, w, 3.0)
				for k in range(8):
					var a := k * TAU / 8.0
					draw_line(c + Vector2(cos(a), sin(a)) * 10, c + Vector2(cos(a), sin(a)) * 15, w, 4.0)
			"camera":
				draw_rect(Rect2(c + Vector2(-14, -8), Vector2(28, 18)), w, false, 2.5)
				draw_circle(c + Vector2(0, 1), 5, w)
			"pause":
				draw_rect(Rect2(c + Vector2(-8, -10), Vector2(6, 20)), w)
				draw_rect(Rect2(c + Vector2(3, -10), Vector2(6, 20)), w)
		if text != "":
			draw_string(ThemeDB.fallback_font, Vector2(54, size.y / 2.0 + 8), text, HORIZONTAL_ALIGNMENT_LEFT, 130, 24, Color(0.95, 0.97, 1.0))

class MiniCtl extends Control:
	var main
	func _draw() -> void:
		var c := size / 2.0
		var r := size.x / 2.0 - 2.0
		draw_circle(c, r, Color(0.08, 0.12, 0.1, 0.9))
		draw_arc(c, r, 0, TAU, 40, Color(0.9, 0.93, 0.95), 3.0)
		draw_line(c + Vector2(0, r - 4), c + Vector2(0, -r + 6), Color(0.35, 0.37, 0.4), 12.0)
		if not main.job.is_empty():
			var pts := PackedVector2Array([c + Vector2(0, 14), c + Vector2(0, -8), c + Vector2(14, -26), c + Vector2(22, -r + 10)])
			draw_polyline(pts, Color(1.0, 0.82, 0.1), 5.0)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, 2), c + Vector2(9, 22), c + Vector2(-9, 22)]), Color(1.0, 0.25, 0.2))

class MapCtl extends Control:
	var main
	const OUT := [[25.0, 31.6], [29.0, 30.9], [31.0, 31.6], [32.3, 31.3], [34.2, 31.3], [34.9, 29.5], [34.3, 27.8], [33.2, 28.0], [33.5, 27.0], [35.5, 23.9], [36.9, 22.0], [25.0, 22.0]]
	func _p(lat: float, lon: float) -> Vector2:
		return Vector2((lon - 24.5) / 12.8 * size.x, (32.0 - lat) / 10.2 * size.y)
	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.1, 0.2, 0.32)
		sb.set_corner_radius_all(14)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var poly := PackedVector2Array()
		for q in OUT:
			poly.append(_p(q[1], q[0]))
		var tris := Geometry2D.triangulate_polygon(poly)
		if tris.size() > 0:
			draw_colored_polygon(poly, Color(0.62, 0.52, 0.34))
		var nile := [[31.24, 30.04], [31.2, 29.0], [30.8, 28.1], [31.18, 27.18], [31.7, 26.56], [32.72, 26.16], [32.64, 25.69], [32.9, 24.09]]
		var np := PackedVector2Array()
		for q in nile:
			np.append(_p(q[1], q[0]))
		draw_polyline(np, Color(0.2, 0.5, 0.75), 4.0)
		for i in range(CITIES.size()):
			var pp := _p(CITIES[i][1], CITIES[i][2])
			draw_circle(pp, 6.0 if i == main.city else 4.0, Color(1.0, 0.85, 0.2) if i == main.city else Color(0.9, 0.9, 0.9))
			draw_string(ThemeDB.fallback_font, pp + Vector2(8, 4), CITIES[i][0], HORIZONTAL_ALIGNMENT_LEFT, 120, 17, Color.WHITE)
		if main.offers.size() > 0:
			var o: Dictionary = main.offers[main.sel]
			var a := _p(CITIES[main.city][1], CITIES[main.city][2])
			var b := _p(CITIES[o["to"]][1], CITIES[o["to"]][2])
			var mid := (a + b) / 2.0 + Vector2(-26, 0)
			var rp := PackedVector2Array()
			for k in range(21):
				var tt := k / 20.0
				rp.append(a.lerp(mid, tt).lerp(mid.lerp(b, tt), tt))
			draw_polyline(rp, Color(1.0, 0.85, 0.1), 5.0)
			draw_circle(b, 8.0, Color(0.3, 0.9, 0.35))
