class_name BenchView
extends Node
## The Workbench in the glasshouse (0.0.1.13). The Schematic being built stands on Ottilie's
## bench, half made: a brass plate that gains its gears, post, spring and cap as the build
## goes on. When a small job waits (a loose screw, a gear to seat, a spring to wind) it
## glints, and a click lends a hand. The rules are in Sim (draw_schematic, help_bench).

const GOLD := Color(1.0, 0.86, 0.5)
## Where the build stands: on the bench top, left of the Ledger.
const AT := Vector3(-9.72, 1.47, -5.16)

var sim: Sim
var world: World
var hud: Hud
var root: Node3D
var parts: Array = []        ## [{node, at (0 to 1), spin}]
var glint: MeshInstance3D
var _t := 0.0
var _shown := 0.0


func setup(s: Sim, w: World, h: Hud) -> void:
	sim = s
	world = w
	hud = h
	root = Node3D.new()
	root.position = AT
	root.rotation.y = 0.75
	world.add_child(root)
	var brass := _metal(Color(0.86, 0.64, 0.28), 0.3)
	var copper := _metal(Color(0.80, 0.42, 0.24), 0.38)
	var steel := _metal(Color(0.70, 0.72, 0.74), 0.25)
	# The plate everything is built on.
	_part(_lathe([Vector2(0.0, 0.0), Vector2(0.27, 0.0), Vector2(0.27, 0.03), Vector2(0.24, 0.045), Vector2(0.0, 0.045)]), brass, Vector3.ZERO, 0.0, 0.0)
	# The big wheel, lying flat.
	_part(Meshes.gear(0.17, 14, 0.03), copper, Vector3(-0.04, 0.075, 0.02), 0.12, 0.5, true)
	# The post and its little wheel.
	_part(_lathe([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.022, 0.26), Vector2(0.0, 0.26)]), steel, Vector3(0.12, 0.045, -0.06), 0.3, 0.0)
	_part(Meshes.gear(0.09, 9, 0.025), brass, Vector3(0.12, 0.2, -0.06), 0.45, -1.1, true)
	# The spring, coiled beside the post.
	var coil: Array = []
	for i in 40:
		var a := i * 0.5
		coil.append(Vector3(cos(a) * 0.05, 0.05 + i * 0.004, sin(a) * 0.05))
	_part(Meshes.tube(coil, 0.008, 6), steel, Vector3(-0.1, 0.03, -0.11), 0.62, 0.0)
	# The cap that closes it.
	_part(_lathe([Vector2(0.0, 0.0), Vector2(0.11, 0.0), Vector2(0.1, 0.03), Vector2(0.05, 0.06), Vector2(0.0, 0.07)]), brass, Vector3(0.12, 0.3, -0.06), 0.85, 0.0)
	glint = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.6, 0.6)
	glint.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.no_depth_test = true
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 0.95, 0.7, 1))
	gr.set_color(1, Color(1, 0.8, 0.4, 0))
	tex.gradient = gr
	m.albedo_texture = tex
	glint.material_override = m
	glint.position = AT + Vector3(0, 0.3, 0)
	glint.visible = false
	world.add_child(glint)
	root.visible = false


func _metal(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.85
	m.roughness = rough
	return m


func _lathe(profile: Array) -> ArrayMesh:
	return Meshes.lathe(profile, 24, false)


func _part(mesh: Mesh, mat: Material, at: Vector3, from: float, spin: float, flat := false) -> void:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	n.position = at
	if flat:
		# Meshes.gear stands upright; lay it down on the plate.
		n.rotation.x = PI * 0.5
	root.add_child(n)
	parts.append({"node": n, "at": from, "spin": spin, "flat": flat})


func waiting() -> bool:
	return sim.bench_busy() and sim.bench_job != ""


func advance(dt: float) -> void:
	_t += dt
	var busy := sim.bench_busy()
	root.visible = busy
	glint.visible = waiting()
	if not busy:
		_shown = 0.0
		return
	_shown = lerpf(_shown, sim.bench_progress(), 1.0 - exp(-dt * 4.0))
	for p: Dictionary in parts:
		var n: MeshInstance3D = p.node
		# Each part drops into place as the build reaches it.
		var k := clampf((_shown - float(p.at)) / 0.06, 0.0, 1.0)
		n.visible = k > 0.0 or float(p.at) <= 0.0
		n.scale = Vector3.ONE * lerpf(0.4, 1.0, k if float(p.at) > 0.0 else 1.0)
		if float(p.spin) != 0.0:
			if p.flat:
				n.rotation.z += dt * float(p.spin)
			else:
				n.rotation.y += dt * float(p.spin)
	if glint.visible:
		glint.scale = Vector3.ONE * (0.8 + 0.35 * sin(_t * 3.0))


## "job" when a job waits there, "bench" when something is being built, else "".
func pick(mouse: Vector2) -> String:
	if not sim.bench_busy() or world.hill_view or world.cam.is_position_behind(AT):
		return ""
	var at := AT + Vector3(0, 0.15, 0)
	var d := world.cam.unproject_position(at).distance_to(mouse)
	if d > hud._pixel_radius(at, 0.34) + 10.0:
		return ""
	return "job" if waiting() else "bench"


func click(what: String) -> void:
	if what == "job" and sim.help_bench():
		world.sparks(AT + Vector3(0, 0.2, 0), GOLD)
		hud.float_text(AT + Vector3(0, 0.7, 0), "%d s sooner" % int(sim.bal.bench.job_seconds), GOLD)
		Game.sfx.tune([7, 12], 0.07, 0.3)
	elif hud.panel_open != "workbench":
		hud.toggle_panel("workbench")


func _exit_tree() -> void:
	if is_instance_valid(root):
		root.queue_free()
	if is_instance_valid(glint):
		glint.queue_free()
