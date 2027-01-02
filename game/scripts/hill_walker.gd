class_name HillWalker
extends Node3D
## Villager walks (0.0.1.07): once Marrow has come to the glasshouse, they stroll the
## hillside now and then, stop by the things you've set down, and say what they think.
## Click them on a stroll to say hello: a little Roots, once a stroll.

const EVERY := 150.0        ## seconds between strolls
const SPEED := 0.85         ## metres a second along the walk
const PAUSE := 3.2          ## seconds spent at each dressed spot

var sim: Sim
var world: World
var hud: Hud
var who := "marrow"
var walking := false
var greeted := false
var _wait := 20.0
var _row := 0
var _a := 0.0               ## angle along the walk
var _dir := -1.0
var _turned := false
var _pause := 0.0
var _seen: Dictionary = {}  ## spot indexes already remarked on this stroll
var _fade := 0.0
var _move := 0.0
var _step := 0.0
var _body: Node3D
var _fig: VillagerBody
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _say: Label3D
var _say_t := 0.0
var _mats: Array[StandardMaterial3D] = []
var _rng := RandomNumberGenerator.new()


func setup(s: Sim, w: World, h: Hud) -> void:
	sim = s
	world = w
	hud = h
	_rng.randomize()
	_build()
	visible = false
	world.add_child(self)


func arrived() -> bool:
	return "marrow" in sim.s.lessons


func _mat(c: Color, rough := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	_mats.append(m)
	return m


func _part(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	m.rotation = rot
	parent.add_child(m)
	return m


## Marrow the beekeeper, as in the portraits: see scripts/villager_body.gd.
func _build() -> void:
	# The figure itself: scripts/villager_body.gd.
	var fig := VillagerBody.new()
	add_child(fig)
	fig.build_marrow_model()
	_fig = fig
	_body = fig
	_mats = fig.mats
	# What they say: a little line of warm text above the hat.
	_say = Label3D.new()
	_say.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_say.font_size = 64
	_say.pixel_size = 0.006
	_say.outline_size = 14
	_say.modulate = Color(1.0, 0.92, 0.72)
	_say.outline_modulate = Color(0.12, 0.07, 0.03, 0.9)
	_say.position = Vector3(0, 2.75, 0)
	_say.render_priority = 20
	_say.outline_render_priority = 19
	_say.no_depth_test = true
	_say.width = 900
	_say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_say.visible = false
	add_child(_say)


func _pos() -> Vector3:
	var d: float = World.HILL_ROWS[_row] + 1.3
	var p := Hillside.at(d + 0.42, _a)
	p.y = World._slope_y(World.HILL_ROWS[_row]) + 0.08
	return p


## Begins a stroll: in by the stair end of a walk, along to the far end, and back.
func start() -> void:
	var rows := [0, 1, 2]
	_row = rows[_rng.randi() % rows.size()]
	_a = World.HILL_A + World.HILL_HALF_A - 0.02
	_dir = -1.0
	_turned = false
	_pause = 0.0
	_seen.clear()
	greeted = false
	walking = true
	_fade = 0.0
	visible = true


func line(key: String) -> String:
	var lines: Dictionary = Game.text.get("hill_walk", {}).get(who, {})
	var pool: Array = lines.get(key, [])
	# A later act may change what is said in place of a pool ("hill_walk_after").
	var after: Dictionary = Game.text.get("hill_walk_after", {}).get(who, {}).get(key, {})
	if not after.is_empty() and sim != null and sim.tale.holds(String(after.get("when", ""))):
		pool = after.get("lines", pool)
	return "" if pool.is_empty() else str(pool[_rng.randi() % pool.size()])


func say(s: String) -> void:
	if s == "" or hud == null:     # no talking behind the main menu
		return
	_say.text = s
	_say.visible = true
	_say_t = 4.5


func advance(dt: float) -> void:
	if not arrived():
		visible = false
		return
	if not walking:
		_wait -= dt * (6.0 if world.hill_view else 1.0)
		if _wait <= 0.0:
			start()
		return
	var a0 := World.HILL_A - World.HILL_HALF_A + 0.02
	var a1 := World.HILL_A + World.HILL_HALF_A - 0.02
	var moving := _pause <= 0.0
	if moving:
		_a += _dir * dt * SPEED / (World.HILL_ROWS[_row] + 1.3)
		_step += dt * 7.0
		# Stop by anything set down on this walk.
		for k in 4:
			var i := _row * 4 + k
			var sa := World.HILL_A + (-0.405 + 0.27 * k)
			if not _seen.has(i) and absf(_a - sa) < 0.012:
				_seen[i] = true
				var kind: String = sim.orchard.o.dressing.get(str(i), "")
				if kind != "":
					_pause = PAUSE
					say(line(kind))
		if _a <= a0 and not _turned:
			_turned = true
			_dir = 1.0
			_seen.clear()
			if sim.orchard.o.dressing.is_empty():
				_pause = PAUSE
				say(line("bare"))
		elif _a >= a1 and _turned:
			walking = false
			_wait = EVERY * _rng.randf_range(0.8, 1.3)
	else:
		_pause -= dt
		_step = lerpf(_step, roundf(_step / PI) * PI, 1.0 - exp(-dt * 8.0))
	# Pose: along the walk, facing the way they go (or the thing they stopped for).
	var p := _pos()
	position = p
	var fwd := Hillside.at(1.0, _a + _dir * 0.01) - Hillside.at(1.0, _a)
	var look := fwd.normalized() if moving else -(p * Vector3(1, 0, 1)).normalized()
	_body.rotation.y = lerp_angle(_body.rotation.y, atan2(look.x, look.z), 1.0 - exp(-dt * 6.0))
	_move = move_toward(_move, 1.0 if moving else 0.0, dt * 4.0)
	_fig.pose(dt, _step, _move, clampf(_say_t, 0.0, 1.0) if _pause > 0.0 else 0.0)
	# Fade in at the stair, out at the end.
	_fade = move_toward(_fade, 1.0 if walking else 0.0, dt * 1.5)
	for m in _mats:
		var c := m.albedo_color
		var base_a: float = m.get_meta("a", c.a)
		m.set_meta("a", base_a)
		m.albedo_color = Color(c.r, c.g, c.b, base_a * _fade)
	visible = _fade > 0.01
	if _say_t > 0.0:
		_say_t -= dt
		_say.modulate.a = clampf(_say_t, 0.0, 1.0)
		_say.outline_modulate.a = clampf(_say_t, 0.0, 1.0) * 0.9
		if _say_t <= 0.0:
			_say.visible = false


func head_pos() -> Vector3:
	return global_position + Vector3(0, 1.8, 0)


## A hello on the walk: a little Roots, once a stroll.
func greet() -> void:
	if greeted:
		say(line("again"))
		return
	greeted = true
	sim.grow_roots(who, 1)
	say(line("hello"))
	hud.float_text(head_pos() + Vector3(0, 0.6, 0), "Roots +1 with Marrow", Color(0.6, 1.0, 0.75))
	Game.sfx.note(16, 0.14)
