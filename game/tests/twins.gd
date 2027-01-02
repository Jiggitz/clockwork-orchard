extends SceneTree
## Bell and Bram moving, as a sheet of stills, and a check that every act runs.
## usage: godot --path game --rendering-driver opengl3 -s tests/twins.gd -- --who=bell --do=walk --out=x.png
##   --do=   walk, or any of TwinBody.ACTS (haul walks too); "sheet" is one still of every act;
##           "all" checks every act and takes no picture
##   cart (Bram hauling, --who=bram), cart2 (set down, tarpaulin back), cart3 (lid up) show the handcart
##   --n=8 --step=0.12 --from=0.6 --yaw=35 (camera, degrees) --px=420 --dist=2.6 --at=0.5 (height looked at) --look=1

var arg := {"who": "bell", "do": "walk", "out": "twins.png", "n": "8", "step": "0.12", "from": "0.6", "yaw": "35", "px": "420", "dist": "2.6", "at": "0.5", "look": "0", "cols": "8"}


func _initialize() -> void:
	_go()


func _body(id: String) -> TwinBody:
	var b := TwinBody.new()
	b.who = id
	b._build(load("res://art/later/models/%s_rig.glb" % id))
	return b


func _go() -> void:
	for a: String in OS.get_cmdline_user_args():
		arg[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	await process_frame
	if arg.do == "all":
		var bad := 0
		for id: String in ["bell", "bram", "hesk", "wren"]:
			var b := _body(id)
			root.add_child(b)
			var ok: bool = b._sk.get_bone_count() == TwinBody.BONES.size()
			for n: String in TwinBody.BONES:
				ok = ok and b._sk.find_bone(n) >= 0
			print(("ok    " if ok else "FAIL  ") + id + " has all fifteen joints")
			bad += 0 if ok else 1
			for a: String in TwinBody.ACTS + ["walk"]:
				b.act = a if a != "walk" else "idle"
				var lo := 9.0
				for i in 160:
					if a in ["walk", "haul"]:
						b.walk(1.0 / 60.0, 1.1)
					b.advance(1.0 / 60.0)
					if i < 40:
						continue      # the change from the act before
					for f: String in ["foot_l", "foot_r"]:
						lo = minf(lo, b._sk.get_bone_global_pose(b._bone[f]).origin.y)
				# the ankle joint stands 0.085 above the ground: neither foot may sink or float far
				var fine := lo > 0.03 and lo < 0.14 and is_finite(lo)
				print(("ok    " if fine else "FAIL  ") + "%s: %s keeps the boots near the ground (lowest ankle %.3f)" % [id, a, lo])
				bad += 0 if fine else 1
			b.queue_free()
		print("RESULT: " + ("all good" if bad == 0 else "%d FAILED" % bad))
		quit(1 if bad else 0)
		return
	var px := int(arg.px)
	var H := int(px * float(arg.get("tall", "1.45")))
	var vp := SubViewport.new()
	vp.size = Vector2i(px, H)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.72, 0.74, 0.76)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.75
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	sun.shadow_enabled = true
	vp.add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(6, 6)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.42, 0.4, 0.38)
	floor_mi.material_override = fm
	vp.add_child(floor_mi)
	var b := _body(str(arg.who))
	vp.add_child(b)
	var cam := Camera3D.new()
	cam.fov = 30
	vp.add_child(cam)
	cam.current = true
	var a := deg_to_rad(float(arg.yaw))
	var at := Vector3(0, float(arg.at), 0)
	cam.look_at_from_position(Vector3(sin(a), 0.12, cos(a)) * float(arg.dist) + at, at)
	var act := str(arg.do)
	var cart: TwinCart = null
	if act.begins_with("cart"):
		# The arrival: Bram hauls the handcart, Bell walks beside it. cart2 = set down, tarpaulin
		# back; cart3 = the crate's lid up, Bell crouched at it.
		cart = TwinCart.new()
		vp.add_child(cart)
		cart.position = Vector3(0, 0, -0.86 - TwinCart.BED.z * 0.5)
		cart.set_label(str(arg.get("label", "")))
		cam.look_at_from_position(Vector3(sin(a), 0.2, cos(a)) * float(arg.dist) + Vector3(0, 0.45, -0.7), Vector3(0, 0.45, -0.7))
		var bell := _body("bram" if arg.who == "bell" else "bell")
		vp.add_child(bell)
		bell.position = Vector3(-0.62, 0, -0.75)
		bell.name = "other"
		if act == "cart":
			act = "haul"
		else:
			cart.tarp = float(arg.get("tarp", "1.0"))
			cart.lid = 1.0 if act == "cart3" else 0.0
			b.position = Vector3(0.5, 0, -1.36)
			bell.position = Vector3(-0.47, 0, -1.36)
			cam.look_at_from_position(Vector3(sin(a), 0.35, cos(a)) * float(arg.dist) + Vector3(0, 0.4, -1.0), Vector3(0, 0.4, -1.0))
			b.rotation.y = -PI / 2
			bell.rotation.y = PI / 2
			bell.act = "crouch" if act == "cart3" else "lean"
			act = "hang" if act == "cart2" else "lean"
	b.act = act if act != "walk" else "idle"
	if int(arg.look):
		b.look_at_point(Vector3(2.0, 1.3, 1.0))
	var acts: Array = TwinBody.ACTS if act == "sheet" else []
	if acts.size() > 0:
		arg.n = str(acts.size())
		arg.step = "1.4"
		arg.from = "1.4"
		b.act = acts[0]
	var n := int(arg.n)
	var cols := mini(n, int(arg.cols))
	var sheet := Image.create(px * cols, H * ceili(float(n) / cols), false, Image.FORMAT_RGB8)
	var t := 0.0
	var next := float(arg.from)
	var shot := 0
	while shot < n:
		if act in ["walk", "haul"]:
			b.walk(1.0 / 60.0, 1.1)
		if cart and act == "lean":
			b.hold("l", cart.crate_rim_at(1.0, -0.1))
			b.hold("r", cart.crate_rim_at(1.0, 0.1))
		if cart and act == "haul":
			b.hold("l", cart.grip_at(1.0))
			b.hold("r", cart.grip_at(-1.0))
		b.advance(1.0 / 60.0)
		if cart:
			var o: TwinBody = vp.get_node("other")
			if act == "haul":
				o.walk(1.0 / 60.0, 1.1)
				cart.roll(1.1 / 60.0)
			if o.act == "lean":      # her hands rest on the crate's rim
				o.hold("l", cart.crate_rim_at(-1.0, 0.1))
				o.hold("r", cart.crate_rim_at(-1.0, -0.1))
			o.advance(1.0 / 60.0)
		t += 1.0 / 60.0
		if t >= next:
			for k in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i(0, 0, px, H), Vector2i((shot % cols) * px, (shot / cols) * H))
			shot += 1
			next += float(arg.step)
			if shot < acts.size():
				b.act = acts[shot]
	sheet.save_png(str(arg.out))
	quit()
