extends SceneTree
## Pictures of Bink's 3D body on a plain stand: every mood from the front, and all round.
## usage: godot --path game -s tests/bink_sheet.gd -- --out=sheet.png

func _initialize() -> void:
	_go()


func _go() -> void:
	var out := "bink_sheet.png"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	var vp := SubViewport.new()
	vp.size = Vector2i(640, 640)
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.66, 0.64)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.93, 1.0)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.6, 0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 24
	vp.add_child(cam)
	var bink := BinkBody.new()
	vp.add_child(bink)
	var floor_at := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.7
	disc.bottom_radius = 0.7
	disc.height = 0.02
	floor_at.mesh = disc
	floor_at.position.y = BinkBody.STAND - 0.01
	bink.add_child(floor_at)
	bink.on_stand()
	bink._placed = true
	await process_frame
	cam.current = true
	# mood, camera turn about her, height, distance, what she's doing
	var shots := [["neutral", 0.0, 0.25, 1.5, "face"], ["happy", 0.0, 0.1, 1.5, "face"], ["worried", 0.0, 0.1, 1.5, "face"],
		["determined", 0.0, 0.1, 1.5, "face"], ["sad", 0.0, 0.1, 1.5, "face"], ["happy", 0.0, 0.1, 1.5, "talk"],
		["neutral", 0.0, 0.5, 3.0, ""], ["neutral", PI / 2, 0.3, 3.0, ""], ["neutral", PI / 2, 0.2, 3.0, "sit"],
		["neutral", -0.5, 0.3, 3.0, "sit"], ["happy", 0.0, 0.2, 3.0, "hop"], ["neutral", 0.3, 0.2, 3.0, "sit"]]
	var sheet := Image.create(640 * 4, 640 * 3, false, Image.FORMAT_RGB8)
	for i in shots.size():
		var q: Array = shots[i]
		bink.feel(q[0])
		bink.talking = q[4] == "talk"
		for k in 45:
			bink._wait = 5.0
			bink._seated = q[4] == "sit"
			bink._blink_wait = 5.0
			bink._blink = 0.0
			bink._ruffle_wait = 5.0
			bink.advance(0.033, bink.global_position + Vector3(0, 0.3, 5))
		if q[4] == "hop":
			bink._seated = false
			bink._sit = 0.0
			bink.motion.jump(bink.motion.pos + BinkMotion.ahead(bink.motion.yaw) * 0.5, 0.2, 0.2)
			for k in 60:
				bink.advance(0.016, bink.global_position + Vector3(0, 0.3, 5))
				if bink.motion.flying() and bink.motion.vel.y < 0.3:
					break
		if q[4] == "talk":
			bink._open = 1.0
			bink._jaw(1.0)
		var aim := bink.global_position + (Vector3(0, 0.22, 0) if q[4] in ["face", "talk"] else Vector3(0, 0.02, 0))
		if q[4] in ["face", "talk"]:
			aim = bink._skel.global_transform * (bink._skel.get_bone_global_pose(bink._bones.head).origin + Vector3(0, 0.12, 0.05))
		cam.position = aim + Vector3(sin(q[1]), 0, cos(q[1])) * q[3] + Vector3(0, q[2], 0)
		cam.look_at(aim)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(img, Rect2i(0, 0, 640, 640), Vector2i(i % 4 * 640, i / 4 * 640))
	sheet.save_png(out)
	quit()
