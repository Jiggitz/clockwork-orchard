extends SceneTree
## Films Bink moving, as a sheet of stills from one side, on a stand-in for her planter and
## the floor. Prints how far any planted paw slipped and how far a leg fell short of it.
## usage: godot --path game --rendering-driver opengl3 -s tests/bink_film.gd -- --do=down --out=x.png
##   --do=   walk trot turn down home spot near pounce rear sit stand trip, or any BinkPlay
##           pose with --sit=1 to do it sitting, or play:<id> for a whole game of hers
##   --flat (no shadows, to tell a shadow from a fault) --from=0.0 --step=0.08 --n=16 --cols=8 --side=1.57 --dist=3.4 --px=300 --look=head

const RATE := 60.0
var arg := {"do": "walk", "out": "bink_film.png", "from": "0", "step": "0.08", "n": "16", "cols": "8", "side": "-1.57", "dist": "3.4", "px": "300", "sit": "0", "up": "0.35", "look": "", "seed": "1"}


class Stage extends Node3D:
	var season_id := "autumn"
	var dusk := 0.0
	var catcher = null


func _initialize() -> void:
	_go()


func _go() -> void:
	for a: String in OS.get_cmdline_user_args():
		arg[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	await process_frame
	seed(int(arg.seed))
	var px := int(arg.px)
	var vp := SubViewport.new()
	vp.size = Vector2i(px, px)
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(vp)
	var stage := Stage.new()
	vp.add_child(stage)
	_scenery(stage)
	var cam := Camera3D.new()
	cam.fov = 24
	stage.add_child(cam)
	var body: GDScript = load("res://scripts/bink.gd")
	var b = body.new()
	stage.add_child(b)
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.8, 0.6, 0.3)
	b.play = load("res://scripts/bink_play.gd").new()
	b.play.setup(b, stage, brass, brass, SphereMesh.new(), brass)
	b.play.quiet = true
	b.play._rng.seed = int(arg.seed)
	await process_frame
	cam.current = true
	var you := Vector3(-4.5, 2.6, 8.0)     # where the player looks from
	b.advance(0.01, you)
	b._wait = 1.0e7
	for i in 60:
		b.advance(1.0 / RATE, you)
	_start(b, str(arg.do))
	var n := int(arg.n)
	var cols := int(arg.cols)
	var sheet := Image.create(px * cols, px * ceili(float(n) / cols), false, Image.FORMAT_RGB8)
	var t := 0.0
	var shot := 0
	var was := []
	var slip := 0.0
	var short := 0.0
	var spent := 0
	var ticks := 0
	var last := ""
	var marks := ""
	while shot < n:
		if t + 0.0001 >= float(arg.from) + shot * float(arg.step):
			var at: Vector3 = b.global_position + Vector3(0, -0.05, 0)
			if arg.look == "head":
				at = b._skel.global_transform * b._skel.get_bone_global_pose(b._bones.head).origin + Vector3(0, 0.05, 0)
			var yaw: float = b.rotation.y + float(arg.side)
			if arg.side == "you":
				yaw = atan2(you.x - at.x, you.z - at.z)
			cam.look_at_from_position(at + Vector3(sin(yaw), float(arg.up), cos(yaw)) * float(arg.dist), at)
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			await process_frame
			await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i(0, 0, px, px), Vector2i(shot % cols * px, shot / cols * px))
			shot += 1
		var t0 := Time.get_ticks_usec()
		b.advance(1.0 / RATE, you)
		spent += Time.get_ticks_usec() - t0
		ticks += 1
		t += 1.0 / RATE
		var now := []
		for i in 4:
			now.append(b.motion.paw[i] if b.motion.down[i] and (i > 1 or b.motion._held[i] < 0.01) else null)
			if not was.is_empty() and was[i] != null and now[i] != null:
				slip = maxf(slip, (was[i] as Vector3).distance_to(now[i]))
		was = now
		var st := "%s %s" % [b.motion.verb, b.motion.stage]
		if st != last:
			marks += "  %.2f %s" % [t, st]
			last = st
		if b.motion.miss > short + 0.004:
			print("      slipped short %.3f at %.2f s: paw %d, %s %s" % [b.motion.miss, t, b.motion.miss_paw, b.motion.verb, b.motion.stage])
		short = maxf(short, b.motion.miss)
	sheet.save_png(str(arg.out))
	print("      steps:" + marks)
	print("%s: planted paws slipped %.4f m at most, legs fell %.4f m short; %.0f us a frame; ends %s %s" % [arg.do, slip, short, float(spent) / ticks, b.motion.verb, b.motion.pos.snappedf(0.01)])
	quit()


func _start(b, what: String) -> void:
	var m = b.motion
	b._sit = float(arg.sit)
	match what:
		"stand":
			pass
		"sit":
			b._seated = true
		"walk", "trot":
			m.put(Vector3(-2, 0, 4), PI * 0.5)
			m.walk(Vector3(9, 0, 4), float(arg.get("speed", "0.55" if what == "walk" else "1.6")))
		"turn":
			m.put(Vector3(-2, 0, 4), PI * 0.5)
			m.turn(-PI * 0.4)
		"down":
			b.leap_down(Vector3(cos(b.angle), 0, sin(b.angle)) * 2.3)
		"home":
			m.put(Vector3(cos(b.angle), 0, sin(b.angle)) * 2.3, 0.5)
			b.leap_home(b.angle, atan2(-3.5, 7.5))
		"spot":
			b.angle = 1.95
			m.put(b._spot(1.95), m.yaw)
			b._go_to(2.85, atan2(-3.5, 7.5))
		"near":
			b._go_to(1.95, atan2(-3.5, 7.5))
		"pounce":
			m.put(Vector3(-1.0, 0, 2.6), PI * 0.5)
			m.jump(Vector3(-0.3, 0, 2.6), 0.13, 0.62, INF, 1.0)
		"rear":
			b.cheer()
		"trip":
			b.away = true
		_:
			if what.begins_with("play:"):
				b.play.start(what.substr(5))
			else:
				m.put(Vector3(-1.2, 0, 2.6), 0.0)
				b.play.running = "shot"
				b.play._steps = [{"k": "pose", "p": what, "t": float(arg.get("dur", "1000")), "sit": float(arg.sit)}]


func _scenery(stage: Node3D) -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.70, 0.74, 0.72)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.95, 0.97, 1.0)
	env.environment.ambient_light_energy = 1.0
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-1.1, 0.5, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = not arg.has("flat")
	stage.add_child(sun)
	# The floor, ruled in half metres so a slipping paw shows, and the planter's outline.
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	img.fill(Color(0.62, 0.58, 0.50))
	for i in 64:
		for k in 2:
			img.set_pixel(i, k, Color(0.35, 0.32, 0.28))
			img.set_pixel(k, i, Color(0.35, 0.32, 0.28))
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = ImageTexture.create_from_image(img)
	fm.uv1_scale = Vector3(80, 80, 1)
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	var floor_at := MeshInstance3D.new()
	floor_at.mesh = plane
	floor_at.material_override = fm
	stage.add_child(floor_at)
	var lathe: GDScript = load("res://scripts/meshes.gd")
	var pot := MeshInstance3D.new()
	pot.mesh = lathe.lathe([Vector2(1.18, 0.02), Vector2(1.14, 0.35), Vector2(1.38, 0.98), Vector2(1.50, 1.03), Vector2(1.43, 1.10), Vector2(1.36, 1.03), Vector2(1.28, 0.96), Vector2(0.9, 0.97), Vector2(0.0, 1.0)], 56)
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.50, 0.36, 0.25)
	pm.cull_mode = BaseMaterial3D.CULL_DISABLED
	pot.material_override = pm
	stage.add_child(pot)
