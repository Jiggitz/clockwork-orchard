class_name CoilLook
extends Node3D
## Bell's coil on the Brass Apple (0.1.2.02): a short bronze bough leaning out of the fork
## toward the keeper, and on its end a copper-wound column under a brass crown ring. This
## is the look only; the rules are sim.coil. It is told how grown it is, how charged,
## whether a storm feeds it and whether its burst is running, and draws the rest: the glow
## in its three glass valves, the sparks that crawl on the crown ring, the long streamer a
## storm draws up out of it, and the arcs that run out along every branch in a burst.

const AZ := 1.86              ## round from the big gears' side, toward the keeper's left
const TILT := 0.95
const REACH := 2.0           ## the bough's length on a full tree of Ring 50
const COLUMN := 0.92
const TOP := 1.30             ## the crown ring's height over the bough's end
const SPARK := Color(0.62, 0.80, 1.0)

static var quality := 2       ## 0 to 2: how many sparks are drawn, and whether they light the tree

var built := false            ## whether it stands on the tree at all
var grown := 1.0              ## 0 to 1, as a branch grows with its Rings
var charge := 0.0             ## 0 to 1
var peak := false             ## holding full: the crown ring spits
var storm := false            ## a storm is feeding it
var burst := 0.0              ## seconds of burst left: arcs run along every branch

var _tree: ClockTree
var _body: Node3D             ## the bough and the coil, scaled as the tree grows
var _coil: Node3D             ## the column and what stands on the bough's end
var _arcs: MeshInstance3D
var _arc_mat: StandardMaterial3D
var _light: OmniLight3D
var _valves: Array[StandardMaterial3D] = []
var _ring_mat: ShaderMaterial
var _switch: Node3D
var _shown := 0.0
var _arc_t := 0.0
var _flash := 0.0             ## a throw or an arc: one bright beat
var _thrown := 0.0            ## the switch's blade, 0 up, 1 down
var _throw_to := 0.0
var _t := 0.0
var _rng := RandomNumberGenerator.new()


func _init(tree: ClockTree) -> void:
	_tree = tree
	_rng.seed = 77
	_body = Node3D.new()
	add_child(_body)
	_build()
	_arcs = MeshInstance3D.new()
	_arc_mat = StandardMaterial3D.new()
	_arc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_arc_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_arc_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_arc_mat.albedo_color = SPARK
	_arc_mat.vertex_color_use_as_albedo = true
	_arcs.material_override = _arc_mat
	_arcs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arcs.custom_aabb = AABB(Vector3(-12, -2, -12), Vector3(24, 22, 24))
	add_child(_arcs)
	_light = OmniLight3D.new()
	_light.light_color = SPARK
	_light.omni_range = 6.0
	_light.light_energy = 0.0
	_light.shadow_enabled = false
	_light.light_cull_mask = 1      # everything but the coil itself, which would only bleach
	add_child(_light)
	visible = false


func _dir() -> Vector3:
	return Vector3(cos(AZ) * sin(TILT), cos(TILT), sin(AZ) * sin(TILT)).normalized()


func _build() -> void:
	var bronze := ClockTree.metal(ClockTree.BRONZE, 0.36, 0.7)
	var brass := ClockTree.metal(ClockTree.BRASS, 0.22, 0.3, 1.4)
	var copper := ClockTree.metal(ClockTree.COPPER, 0.26, 0.35, 1.6)
	var d := _dir()
	# The bough: out of the fork, then turning upright to carry the coil.
	var pts: Array = []
	var end := d * REACH
	for i in 9:
		var t := i / 8.0
		pts.append(Vector3(0, -0.06, 0).lerp(end, t) + Vector3(0, 0.10 * sin(t * PI), 0))
	for i in range(1, 5):
		var t := i / 4.0
		pts.append(end + d * 0.16 * sin(t * PI * 0.5) + Vector3(0, 0.26 * (1.0 - cos(t * PI * 0.5)), 0))
	var bough := MeshInstance3D.new()
	bough.mesh = Meshes.tube(pts, 0.17, 10)
	bough.material_override = bronze
	_body.add_child(bough)
	var st := Meshes.begin()
	for at: float in [0.18, 0.55, 0.92]:
		var p: Vector3 = Vector3(0, -0.06, 0).lerp(end, at) + Vector3(0, 0.10 * sin(at * PI), 0)
		Meshes.lathe_into(st, [Vector2(0.17, -0.04), Vector2(0.2, -0.022), Vector2(0.2, 0.022), Vector2(0.17, 0.04)], Transform3D(ClockTree._along(d), p), 14)
	var bands := MeshInstance3D.new()
	bands.mesh = st.commit()
	bands.material_override = brass
	_body.add_child(bands)
	_coil = Node3D.new()
	_coil.position = pts[-1]
	_coil.scale = Vector3.ONE * 1.5
	_body.add_child(_coil)
	# The drum it stands on, with a ring of bolts.
	st = Meshes.begin()
	Meshes.lathe_into(st, [Vector2(0.0, -0.02), Vector2(0.30, -0.02), Vector2(0.34, 0.01), Vector2(0.34, 0.10), Vector2(0.31, 0.135), Vector2(0.22, 0.15), Vector2(0.0, 0.15)], Transform3D.IDENTITY, 28)
	for i in 10:
		var a := i * TAU / 10.0
		Meshes.lathe_into(st, [Vector2(0.0, 0.0), Vector2(0.022, 0.0), Vector2(0.022, 0.014), Vector2(0.012, 0.024), Vector2(0.0, 0.026)], Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.275, 0.135, sin(a) * 0.275)), 6)
	var drum := MeshInstance3D.new()
	drum.mesh = st.commit()
	drum.material_override = brass
	drum.layers = 2
	_coil.add_child(drum)
	st = Meshes.begin()
	# The crown ring: a fat brass ring, and a ball on a stalk above it.
	var ring: Array = []
	for i in 17:
		var a := i * TAU / 16.0
		ring.append(Vector2(0.27 + cos(a) * 0.105, TOP + sin(a) * 0.105))
	Meshes.lathe_into(st, ring, Transform3D.IDENTITY, 32)
	Meshes.lathe_into(st, [Vector2(0.0, TOP - 0.08), Vector2(0.17, TOP - 0.06), Vector2(0.18, TOP), Vector2(0.17, TOP + 0.06), Vector2(0.03, TOP + 0.09), Vector2(0.03, TOP + 0.22), Vector2(0.0, TOP + 0.22)], Transform3D.IDENTITY, 20)
	var ball: Array = []
	for i in 9:
		var a := -PI * 0.5 + i * PI / 8.0
		ball.append(Vector2(cos(a) * 0.075, TOP + 0.27 + sin(a) * 0.075))
	Meshes.lathe_into(st, ball, Transform3D.IDENTITY, 16)
	var top := MeshInstance3D.new()
	top.mesh = st.commit()
	_ring_mat = brass.duplicate()
	_ring_mat.set_shader_parameter("glow", SPARK)
	top.material_override = _ring_mat
	top.layers = 2
	_coil.add_child(top)
	# The column: fine copper wire wound close, a ridge to each turn, between two collars.
	var wound: Array = [Vector2(0.0, 0.15)]
	var turns := 34
	for i in turns * 2 + 1:
		wound.append(Vector2(0.118 + (0.012 if i % 2 == 1 else 0.0), 0.19 + COLUMN * i / float(turns * 2)))
	wound.append(Vector2(0.0, 0.19 + COLUMN))
	var col := MeshInstance3D.new()
	col.mesh = Meshes.lathe(wound, 24)
	col.material_override = copper
	col.layers = 2
	_coil.add_child(col)
	st = Meshes.begin()
	Meshes.lathe_into(st, [Vector2(0.10, 0.15), Vector2(0.155, 0.15), Vector2(0.155, 0.185), Vector2(0.135, 0.20), Vector2(0.10, 0.20)], Transform3D.IDENTITY, 20)
	Meshes.lathe_into(st, [Vector2(0.10, 0.18 + COLUMN), Vector2(0.135, 0.18 + COLUMN), Vector2(0.155, 0.195 + COLUMN), Vector2(0.155, 0.225 + COLUMN), Vector2(0.10, 0.225 + COLUMN)], Transform3D.IDENTITY, 20)
	# The heavy winding round its foot: three turns of thick copper pipe, rising as they go.
	var heavy: Array = []
	for i in 73:
		var a := i * TAU / 24.0
		heavy.append(Vector3(cos(a), 0, sin(a)) * lerpf(0.20, 0.29, i / 72.0) + Vector3(0, 0.185 + 0.11 * i / 72.0, 0))
	heavy.append(heavy[-1] + Vector3(0.0, -0.13, 0.03))
	var pipe := MeshInstance3D.new()
	pipe.mesh = Meshes.tube(heavy, 0.026, 8)
	pipe.material_override = copper
	_coil.add_child(pipe)
	var collars := MeshInstance3D.new()
	collars.mesh = st.commit()
	collars.material_override = brass
	_coil.add_child(collars)
	# Three glass valves round the drum: how bright they burn is how charged it is.
	for i in 3:
		var a := AZ + (i - 1) * 0.85     # on the keeper's side
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.55, 0.70, 0.85, 0.55)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.roughness = 0.08
		glass.emission_enabled = true
		glass.emission = SPARK
		glass.emission_energy_multiplier = 0.0
		_valves.append(glass)
		var bulb: Array = [Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.034, 0.03)]
		for k in 7:
			var b := -PI * 0.35 + k * PI * 0.85 / 6.0
			bulb.append(Vector2(cos(b) * 0.055, 0.10 + sin(b) * 0.07))
		bulb.append(Vector2(0.0, 0.172))
		var v := MeshInstance3D.new()
		v.mesh = Meshes.lathe(bulb, 14)
		v.material_override = glass
		v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var out := Vector3(cos(a), 0, sin(a))
		v.transform = Transform3D(Basis(Vector3.UP.cross(out).normalized(), 0.5) , out * 0.36 + Vector3(0, 0.03, 0))
		_coil.add_child(v)
		var socket := MeshInstance3D.new()
		socket.mesh = Meshes.lathe([Vector2(0.0, -0.03), Vector2(0.042, -0.03), Vector2(0.042, 0.012), Vector2(0.0, 0.012)], 12)
		socket.material_override = brass
		socket.transform = v.transform
		_coil.add_child(socket)
	# The knife switch on the drum's face: two posts and a blade with a wooden grip.
	var face := Vector3(cos(AZ + 2.1), 0, sin(AZ + 2.1))
	var sw := Node3D.new()
	sw.transform = Transform3D(Basis(Vector3.UP.cross(face).normalized(), Vector3.UP, face), face * 0.34 + Vector3(0, 0.02, 0))
	_coil.add_child(sw)
	st = Meshes.begin()
	Meshes.box_into(st, Vector3(0.15, 0.20, 0.02), Transform3D(Basis.IDENTITY, Vector3(0, 0.06, 0.01)))
	for y: float in [-0.01, 0.13]:
		Meshes.box_into(st, Vector3(0.022, 0.03, 0.05), Transform3D(Basis.IDENTITY, Vector3(-0.03, y, 0.04)))
		Meshes.box_into(st, Vector3(0.022, 0.03, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.03, y, 0.04)))
	var plate := MeshInstance3D.new()
	plate.mesh = st.commit()
	plate.material_override = brass
	sw.add_child(plate)
	_switch = Node3D.new()
	_switch.position = Vector3(0, -0.01, 0.045)
	sw.add_child(_switch)
	st = Meshes.begin()
	Meshes.box_into(st, Vector3(0.03, 0.17, 0.012), Transform3D(Basis.IDENTITY, Vector3(0, 0.085, 0)))
	var blade := MeshInstance3D.new()
	blade.mesh = st.commit()
	blade.material_override = copper
	_switch.add_child(blade)
	var grip := MeshInstance3D.new()
	grip.mesh = Meshes.lathe([Vector2(0.0, 0.0), Vector2(0.018, 0.0), Vector2(0.024, 0.03), Vector2(0.02, 0.075), Vector2(0.0, 0.08)], 10)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.20, 0.10, 0.06)
	wood.roughness = 0.6
	grip.material_override = wood
	grip.position = Vector3(0, 0.17, 0)
	_switch.add_child(grip)


## The middle of the crown ring, in the room.
func crown() -> Vector3:
	return _coil.global_transform * Vector3(0, TOP, 0)


## How big the crown ring is, for a click.
func crown_radius() -> float:
	return 0.6 * _body.scale.x


## The switch is thrown: the blade snaps down and comes back, and the coil flashes.
func throw_switch() -> void:
	_throw_to = 1.0
	_flash = 1.0


## It held too long and arced: one hard flash.
func arc() -> void:
	_flash = 1.0


## Stands at once as it is told to be, with no rising (a loaded orchard).
func settle() -> void:
	_shown = 1.0 if built else 0.0


func advance(dt: float) -> void:
	_t += dt
	_shown = move_toward(_shown, 1.0 if built else 0.0, dt / 2.4)
	visible = _shown > 0.0 and _tree.size() > 0.0
	if not visible:
		_light.light_energy = 0.0
		return
	# It rides the fork and grows with the tree, and with its own Rings.
	position = _tree.fork
	var up := 1.0 - pow(1.0 - _shown, 3.0)
	var k := lerpf(0.62, 1.0, clampf(grown, 0.0, 1.0)) * lerpf(0.6, 1.0, _tree.trunk_shown) * _tree.stout()
	_body.scale = Vector3.ONE * maxf(k * up, 0.001)
	_flash = maxf(0.0, _flash - dt * 2.2)
	_thrown = move_toward(_thrown, _throw_to, dt * (9.0 if _throw_to > 0.5 else 1.6))
	if _thrown >= 1.0:
		_throw_to = 0.0
	_switch.rotation.x = _thrown * 1.35
	var bursting := burst > 0.0
	var live := clampf(charge, 0.0, 1.0)
	for i in 3:
		# The valves light one after another as the charge climbs, and flicker when full.
		var lit := clampf(live * 3.0 - i, 0.0, 1.0)
		var shake := 1.0 + (0.25 * sin(_t * 31.0 + i * 2.1) if peak or bursting else 0.06 * sin(_t * 7.0 + i))
		_valves[i].emission_energy_multiplier = (0.1 + 1.6 * lit) * shake + 2.0 * _flash
	_ring_mat.set_shader_parameter("glow_power", 0.22 * live * live + (0.2 if peak else 0.0) + 1.2 * _flash + (0.45 if bursting else 0.0))
	_arc_t -= dt
	if _arc_t <= 0.0:
		_arc_t = _rng.randf_range(0.045, 0.085)
		_draw_arcs(live, bursting)
	_light.global_position = crown() + Vector3(0, 0.2, 0)
	var glow := 0.5 * live + (0.8 if peak else 0.0) + (2.2 if bursting else 0.0) + 3.0 * _flash + (0.5 if storm else 0.0)
	_light.light_energy = glow * _rng.randf_range(0.75, 1.0) * up if quality >= 1 else 0.0
	_light.omni_range = 4.0 * k + (5.0 * _tree.big if bursting else 0.0)


## A jagged path from a to b, as a spark runs: bent at the middle, then each half again.
func _bolt(a: Vector3, b: Vector3, rough: float, depth: int, into: Array) -> void:
	if depth == 0:
		into.append(b)
		return
	var mid := (a + b) * 0.5 + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * a.distance_to(b) * rough
	_bolt(a, mid, rough, depth - 1, into)
	_bolt(mid, b, rough, depth - 1, into)


func _ribbon(st: SurfaceTool, pts: Array, wide: float, heat: float) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := (b - a).normalized()
		var s1 := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var s2 := d.cross(s1)
		# Thinner toward the far end, where a spark gives out.
		var w0 := wide * lerpf(1.0, 0.35, i / float(pts.size() - 1))
		var w1 := wide * lerpf(1.0, 0.35, (i + 1) / float(pts.size() - 1))
		st.set_color(Color(heat, heat, heat, 1.0))
		for s: Vector3 in [s1, s2]:
			st.add_vertex(a - s * w0); st.add_vertex(a + s * w0); st.add_vertex(b + s * w1)
			st.add_vertex(a - s * w0); st.add_vertex(b + s * w1); st.add_vertex(b - s * w1)


func _draw_arcs(live: float, bursting: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := _body.scale.x * 1.5
	var mid := to_local(crown())
	var share := 0.5 if quality == 0 else 1.0
	var any := false
	# Sparks crawling on the crown ring: more of them, and longer, the fuller it is.
	var crawl := int(round((live * 3.0 + (3.0 if peak else 0.0) + 5.0 * _flash) * share))
	for i in crawl:
		var a := _rng.randf() * TAU
		var from := mid + Vector3(cos(a) * 0.37, _rng.randf_range(-0.06, 0.06), sin(a) * 0.37) * k
		var out := Vector3(cos(a), _rng.randf_range(-0.5, 0.9), sin(a)).normalized()
		var path: Array = [from]
		_bolt(from, from + out * k * _rng.randf_range(0.15, 0.3 + 0.5 * live + (0.4 if peak else 0.0)), 0.22, 3, path)
		_ribbon(st, path, 0.014 * k, 1.6)
		any = true
	# A storm draws a long streamer up out of the ball, toward the glass.
	if storm and _rng.randf() < 0.55:
		var from := mid + Vector3(0, 0.34, 0) * k
		var path: Array = [from]
		_bolt(from, from + Vector3(_rng.randf_range(-0.8, 0.8), _rng.randf_range(1.6, 3.2), _rng.randf_range(-0.8, 0.8)) * k, 0.16, 5, path)
		_ribbon(st, path, 0.026 * k, 2.2)
		for j in 2:
			var at: Vector3 = path[_rng.randi_range(6, 20)]
			var twig: Array = [at]
			_bolt(at, at + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0.1, 0.8), _rng.randf_range(-1, 1)) * 0.5 * k, 0.2, 3, twig)
			_ribbon(st, twig, 0.009 * k, 1.4)
		any = true
	# The burst: arcs leap from the crown ring to the boughs and run out along them.
	if bursting:
		for id: String in ClockTree.LIMBS:
			var l: ClockTree.Limb = _tree.limbs[id]
			if l.shown < 0.06:
				continue
			for n in int(round(3 * share)):
				var sg: ClockTree.Seg = l.segs[_rng.randi() % l.segs.size()]
				if sg.s < 0.5:
					continue
				var to: Vector3 = l.node.position - position + sg.end
				var path: Array = [mid]
				# By way of the fork's own boughs: first to the limb's root, then out along it.
				var root: Vector3 = l.node.position - position + l.segs[0].end
				_bolt(mid, root, 0.2, 4, path)
				_bolt(root, to, 0.13, 4, path)
				_ribbon(st, path, 0.022 * k, 1.5)
				any = true
	_arcs.mesh = st.commit() if any else null
