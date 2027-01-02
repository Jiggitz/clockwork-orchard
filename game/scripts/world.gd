class_name World
extends Node3D
## The glasshouse, the valley, the light, the camera and everything that falls.

const DOME_R := 16.0
const RIBS := 16
const FLOOR_R := 16.5

const LOOKS := {
	"spring": {"top": Color(0.36, 0.60, 0.86), "mid": Color(0.93, 0.89, 0.78), "bot": Color(0.50, 0.47, 0.36), "sun": Color(1.0, 0.93, 0.78), "sun_e": 1.9, "amb": 0.75, "exp": 1.0, "fog": Color(0.86, 0.87, 0.80), "fog_d": 0.002,
		"grass": Color(0.30, 0.56, 0.22), "field": Color(0.62, 0.74, 0.34), "far": Color(0.45, 0.60, 0.48), "snow": 0.0, "frost": 0.0, "lit": 0.28, "mix": 0.12, "mote": Color(1.0, 0.86, 0.90), "clouds": 0.75, "heart": 2.4, "lamp": 0.7},
	"summer": {"top": Color(0.20, 0.50, 0.88), "mid": Color(0.98, 0.90, 0.70), "bot": Color(0.50, 0.45, 0.30), "sun": Color(1.0, 0.90, 0.68), "sun_e": 2.3, "amb": 0.8, "exp": 1.0, "fog": Color(0.90, 0.88, 0.74), "fog_d": 0.0016,
		"grass": Color(0.24, 0.50, 0.15), "field": Color(0.86, 0.74, 0.30), "far": Color(0.42, 0.58, 0.46), "snow": 0.0, "frost": 0.0, "lit": 0.30, "mix": 0.18, "mote": Color(1.0, 0.92, 0.65), "clouds": 0.45, "heart": 2.2, "lamp": 0.6},
	"autumn": {"top": Color(0.42, 0.40, 0.52), "mid": Color(0.96, 0.74, 0.52), "bot": Color(0.40, 0.31, 0.24), "sun": Color(1.0, 0.80, 0.56), "sun_e": 1.9, "amb": 0.7, "exp": 0.92, "fog": Color(0.80, 0.64, 0.50), "fog_d": 0.0024,
		"grass": Color(0.46, 0.44, 0.16), "field": Color(0.82, 0.48, 0.16), "far": Color(0.64, 0.48, 0.32), "snow": 0.0, "frost": 0.0, "lit": 0.34, "mix": 0.46, "mote": Color(1.0, 0.80, 0.50), "clouds": 0.8, "heart": 2.8, "lamp": 1.2},
	"winter": {"top": Color(0.035, 0.07, 0.15), "mid": Color(0.20, 0.30, 0.45), "bot": Color(0.09, 0.12, 0.18), "sun": Color(0.55, 0.72, 1.0), "sun_e": 0.85, "amb": 0.6, "exp": 1.12, "fog": Color(0.20, 0.29, 0.42), "fog_d": 0.0045,
		"grass": Color(0.40, 0.46, 0.50), "field": Color(0.50, 0.54, 0.58), "far": Color(0.30, 0.37, 0.48), "snow": 1.0, "frost": 1.0, "lit": 0.22, "mix": 0.30, "mote": Color(0.75, 0.90, 1.0), "clouds": 0.6, "heart": 5.0, "lamp": 2.4},
}

signal fruit_caught(golden: bool, at: Vector3, by_hand: bool, wiggling: bool)

var tree: ClockTree
var bink: BinkBody
var cam: Camera3D
var env: Environment
var sun: DirectionalLight3D
var heart: OmniLight3D
var core_mat: StandardMaterial3D
var ring: MeshInstance3D
var hatch_pos := Vector3(3.2, 0.1, 4.6)
var coil: CoilLook                ## Bell's coil on the tree (0.1.2.02), unseen until it is built
var twins: TwinsStage            ## Bell and Bram about their handcart (Act II; nothing in the demo)
var night_look: NightLook        ## the Long Night's gray, frost and sheltering townsfolk (0.1.2.04)
var riverside: Riverside          ## the landing, the ferryman's house, the footbridge and the Archive (0.1.2.03)
var night_stage: NightStage      ## the Long Night inside the glasshouse (Act II; nothing in the demo)
var river_stage: RiverStage      ## Hesk at his landing, Wren in the Archive (Act II; nothing in the demo)
var storm_cart: StormCart        ## the tinkers' handcart and the storm it comes in (0.1.2.01's ending)
var hatch_lid: Node3D           ## its lid, turning about the hinge on the far edge
var hillside: Hillside           ## the terraced plots below the glasshouse (0.0.1.07)
var hill_view := false          ## the Orchard view: the camera out over the hillside
var town: Hollowmere             ## the town in the valley (0.0.1.13)
var town_view := false          ## the Spyglass View: the camera down in Hollowmere
var town_yaw := 0.0             ## its own turn, tilt and distance, by drag and wheel
var town_pitch := 0.52
var town_dist := 30.0
var _town_yaw_goal := 0.0
var _town_pitch_goal := 0.52
var _town_dist_goal := 30.0
var _town := 0.0
var _pan := Vector3.ZERO             ## the keeper's own slide of the view (right button held)
var _pan_goal := Vector3.ZERO
var _pan_view := 0
var _town_focus := Vector3.INF       ## where the Spyglass View looks: the square, or a place town_look() named
var _town_focus_goal := Vector3.INF
var _sweep := 0.0               ## seconds left of the look out over the valley as a Thaw Ring opens
var _sweep_k := 0.0
var _sweep_rate := 0.0
const TOWN_Y := -8.7            ## Hollowmere stands on level ground
var follow: Node3D = null       ## screenshots: who the close-up camera follows
var hill_yaw := 0.0             ## the Orchard view's own turn, tilt and distance, by drag and wheel
var hill_pitch := 0.733
var hill_dist := 21.7
var hill_aside := 0.0          ## how much of the screen's right an open menu covers there (0 to 1), set by the Hud
var _aside := 0.0
var _hill_yaw_goal := 0.0
var _hill_pitch_goal := 0.733
var _hill_dist_goal := 21.7
var season_id := "spring"
var dusk := 0.0                 ## 0 day, 1 night: evening light, lanterns brighter
var dusk_goal := 0.0
var dusk_season := 0.0          ## evening drawing in at the end of each season, from Main
var sun_col_now := Color.WHITE
var sun_e_now := 1.0             ## the sun's strength after dusk, for SkiesView
var _hill := 0.0
var catcher: FruitCatcher        ## the Fruit Catcher's arm, once the schematic is drawn
var floor_seconds := 5.0         ## how long a fallen apple lies on the floor before it bursts
signal fruit_burst(golden: bool, at: Vector3)
var _dusk_shown := -1.0
var falling: Array = []
var look: Dictionary = {}
var goal: Dictionary = {}

var yaw := 0.57
var pitch := 0.15
var zoom := 1.0
var photo := false              ## the Camera Obscura's free camera is in charge
var photo_target := Vector3.ZERO
var photo_yaw := 0.0
var photo_pitch := 0.2
var photo_dist := 12.0
var turn_speed := 1.0
var invert := false
var drifting := false           ## the camera circling the glasshouse from outside, behind the main menu
var orbit := ORBIT_FROM         ## how far round the glasshouse it has come, in radians
const ORBIT_FROM := 0.12        ## first sight: Hollowmere and the low sun behind the glass
const ORBIT_SECONDS := 210.0    ## once round
const ORBIT_FAR := 41.0
const SKY_SUN := Vector3(-0.62, 0.34, -0.70)   ## where the painted sun stands in the sky
const MENU_THAW := 420.0        ## the whole valley in colour, hills and all
var menu_showcase := true       ## behind the menu: the showcase (true) or the orchard saved last
var _drift := 0.0
var _petal_share := 1.0
var rain_level := 2              ## the Rain setting, 0 to 2, for SkiesView, which owns the rain
var close_up := Vector3.ZERO      ## screenshots: a camera offset from Bink, or zero
## How thin winter lies, 0 the deep white winter to 1 a bare dusting: a winter that passes in a
## quarter of its time or less (Thaw Ring 3 on) leaves the grass showing through the snow.
var winter_thin := 0.0:
	set(v):
		if not is_equal_approx(v, winter_thin):
			winter_thin = v
			if is_node_ready() and not look.is_empty():
				_apply_look()
var stillness := 0.0            ## the Long Night: 0 the Thaw as it is, 1 the gray closed over everything outside the glass
## The fog sky: 0 clear, 1 the valley lying in pale mist under a pearl sky.
var mist := 0.0:
	set(v):
		if not is_equal_approx(v, mist):
			mist = v
			if is_node_ready() and not look.is_empty():
				_apply_look()
var _thaw_real := 0.0
var thaw_hold := false           ## pictures and tests: the Thaw stays where set_thaw(r, true) last put it
var photo_from := Vector3.ZERO  ## photo mode: stand exactly here instead of circling the target
var roof_look := Vector3.ZERO   ## a place on the roof to look up at for a moment: the Night Visitor arriving
var _roof_k := 0.0
var _roof_at := Vector3.ZERO
var _roof_fov := 42.0
var _roof_wide := 3.4
var _roof_from := Vector3.ZERO
## The new game intro (scripts/intro.gd) has the camera, the hour and the valley in hand.
var intro := false
var intro_at := Vector3.ZERO    ## where its camera stands, what it looks at, and how wide
var intro_look := Vector3.ZERO
var intro_fov := 42.0
var intro_flow := 1.0           ## how fast the river runs: 0 locks it
var at_desk := false            ## look at the Ledger on Ottilie's workbench
var _desk := 0.0
var _yaw_v := 0.0
var _yaw_to := 0.0              ## where the view is coming round to, for something Bink is pointing at
var _facing := false
var _pitch_goal := 0.15
var _zoom_goal := 1.0
var _size := 0.0
var _tall := 0.0
var _t := 0.0
var _flow := 0.0
var _thaw := 24.0
var _thaw_goal := 24.0
var _sky: ShaderMaterial
var _valley: Array[ShaderMaterial] = []
var _oaks: Array[ShaderMaterial] = []
var _dark_iron: StandardMaterial3D
## The keeper's room: 0 plain boards and furniture, 1 grain, boards, knots and pegs, 2 those
## with wear, scratches and relief that catches the light.
var room_quality := 2:
	set(to):
		room_quality = clampi(to, 0, 2)
		if _floor:
			_floor.set_shader_parameter("detail", room_quality)
		for m in _oaks:
			m.set_shader_parameter("detail", room_quality)
		if glasshouse:
			glasshouse.wall_detail(room_quality)
var roads: Roads                 ## the cart roads round and out of the valley
var _ground: ShaderMaterial
var _woods: Array[ShaderMaterial] = []
var _meadow: Array[MultiMeshInstance3D] = []    ## grass tufts, then wildflowers
const MEADOW_TUFTS := 30000
## The valley's own quality levels, each 0 (plain, cheapest), 1 or 2 (everything). Each can
## be changed at any time while the game runs.
## Trees: 0 flat colour, 1 dappled leaf and needle, 2 dappled and swaying in the wind.
## The Copper Willow hangs half, three quarters or all of its leaf chains to match.
var trees_quality := 2:
	set(to):
		trees_quality = clampi(to, 0, 2)
		for m in _woods:
			m.set_shader_parameter("detail", trees_quality)
		# The Copper Willow's leaf chains follow the same row: half, three quarters, all of them.
		CopperWillow.quality = trees_quality
		if hillside != null and hillside.willow != null:
			hillside.willow._show()
## Grass and wildflowers: 0 none, 1 half as thick and only close by, 2 thick, out to the far fields.
var grass_quality := 2:
	set(to):
		grass_quality = clampi(to, 0, 2)
		for mm in _meadow:
			mm.visible = grass_quality > 0
			mm.multimesh.visible_instance_count = -1 if grass_quality > 1 else mm.multimesh.instance_count / 2
			(mm.material_override as ShaderMaterial).set_shader_parameter("reach", 64.0 if grass_quality > 1 else 40.0)
## Mountains and ground: 0 plain painted ground, 1 rock, heath and snow caps, 2 those and the
## fine grain of the grass with flowers painted into the meadows.
var land_quality := 2:
	set(to):
		land_quality = clampi(to, 0, 2)
		if _ground:
			_ground.set_shader_parameter("detail", land_quality)
## River: 0 flat water with glints, 1 depth, foam and a pebbled shore, 2 those and running ripples that catch the light.
var water_quality := 2:
	set(to):
		water_quality = clampi(to, 0, 2)
		if _ground:
			_ground.set_shader_parameter("water", water_quality)
## Clouds: 0 thin painted streaks, 1 heaped clouds that drift, 2 heaped clouds with light and shade,
## 3 those with finer billows, softer shading and bright rims toward the sun.
var cloud_quality := 2:
	set(to):
		cloud_quality = clampi(to, 0, 3)
		if _sky:
			_sky.set_shader_parameter("cloud_detail", cloud_quality)
var glasshouse: Glasshouse       ## the dome: its frame, its glass and its crown
var _floor: ShaderMaterial
var _glass_light := 1.0         ## how strongly the stained glass colours the sunlight on the floor
var _motes: GPUParticles3D
var _snow: GPUParticles3D
var _snow_near: GPUParticles3D
var _petals: GPUParticles3D
var _lamps: Array[OmniLight3D] = []
var _lamp_mat: StandardMaterial3D
var _windows: StandardMaterial3D
var _hatch_light: OmniLight3D
var _spark_pool: Array[GPUParticles3D] = []
var _spark_i := 0
var _noise := FastNoiseLite.new()
var _apple: ArrayMesh
var _apple_mat: ShaderMaterial
var _gold_mat: ShaderMaterial
var _brass: ShaderMaterial
var _copper: ShaderMaterial
var _dark: ShaderMaterial
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 12
	_noise.seed = 5
	_noise.frequency = 0.018
	_brass = ClockTree.metal(ClockTree.BRASS, 0.26, 0.35)
	_copper = ClockTree.metal(ClockTree.COPPER, 0.34, 0.55)
	_dark = ClockTree.metal(Color(0.22, 0.15, 0.10), 0.5, 0.4)
	_build_light()
	_build_floor()
	_build_glasshouse()
	_build_planter()
	_build_props()
	_build_valley()
	hillside = Hillside.new()
	add_child(hillside)
	hillside.build(self)
	storm_cart = StormCart.new()
	add_child(storm_cart)
	storm_cart.build(self)
	twins = TwinsStage.new()
	add_child(twins)
	twins.build(self)
	town = Hollowmere.new()
	add_child(town)
	town.build(self)
	riverside = Riverside.new()
	add_child(riverside)
	riverside.build(self)
	river_stage = RiverStage.new()
	add_child(river_stage)
	river_stage.build(self)
	night_stage = NightStage.new()
	add_child(night_stage)
	night_stage.build(self)
	night_look = NightLook.new()
	add_child(night_look)
	night_look.build(self)
	tree = ClockTree.new()
	add_child(tree)
	coil = CoilLook.new(tree)
	tree.add_child(coil)
	bink = BinkBody.new()
	add_child(bink)
	_build_particles()
	_apple = Meshes.lathe(Meshes.apple_profile(), 18)
	_apple_mat = ClockTree.metal(Color(0.86, 0.36, 0.13), 0.2, 0.25, 2.0)
	_apple_mat.set_shader_parameter("glow", Color(0.9, 0.3, 0.05))
	_apple_mat.set_shader_parameter("glow_power", 0.5)
	_gold_mat = ClockTree.metal(Color(1.0, 0.82, 0.35), 0.12, 0.0)
	_gold_mat.set_shader_parameter("glow", Color(1.0, 0.75, 0.25))
	_gold_mat.set_shader_parameter("glow_power", 1.6)
	catcher = FruitCatcher.new()
	add_child(catcher)
	catcher.build(_brass, _copper, _apple, _apple_mat)
	bink.play = BinkPlay.new()
	bink.play.setup(bink, self, _brass, _copper, _apple, _apple_mat)
	catcher.visible = false
	catcher.netted.connect(func(golden: bool, at: Vector3) -> void:
		sparks(at, Color(1.0, 0.85, 0.4) if golden else Color(1.0, 0.6, 0.3))
		fruit_caught.emit(golden, at, false, false))
	ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.12
	tm.outer_radius = 1.18
	tm.rings = 64
	ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color(0.5, 0.95, 0.8)
	ring.material_override = rm
	ring.visible = false
	add_child(ring)
	cam = Camera3D.new()
	cam.fov = 42
	cam.far = 600
	add_child(cam)
	cam.make_current()


func _mesh(mesh: Mesh, mat: Material, pos := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	n.position = pos
	if not shadow:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


func _flat(c: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


# --- Light -------------------------------------------------------------------

func _build_light() -> void:
	_sky = ShaderMaterial.new()
	_sky.shader = preload("res://shaders/sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = _sky
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 1.0
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.15
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.set_glow_level(1, 0.5)
	env.set_glow_level(2, 1.0)
	env.set_glow_level(4, 0.8)
	env.ssao_radius = 0.8
	env.ssao_intensity = 1.6
	env.fog_enabled = true
	env.fog_aerial_perspective = 0.3
	env.fog_sky_affect = 0.0
	env.volumetric_fog_density = 0.0035
	env.volumetric_fog_length = 40.0
	env.volumetric_fog_anisotropy = 0.5
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 0.98
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.light_angular_distance = 1.0     # a wider sun: shadows soften as they fall further from what casts them
	sun.shadow_blur = 1.8
	add_child(sun)
	sun.look_at_from_position(Vector3(-13, 17, 11), Vector3(0, 3, 0))
	_sky.set_shader_parameter("sun_dir", SKY_SUN)
	heart = OmniLight3D.new()
	heart.light_color = Color(1.0, 0.68, 0.30)
	heart.omni_range = 9.0
	heart.omni_attenuation = 1.3
	heart.position = Vector3(0.0, 1.9, 1.5)
	add_child(heart)
	var rim := OmniLight3D.new()
	rim.light_color = Color(0.45, 0.88, 0.76)
	rim.light_energy = 1.2
	rim.omni_range = 14.0
	rim.position = Vector3(3.5, 7.5, -4.5)
	add_child(rim)


# --- Glasshouse ----------------------------------------------------------------

func _build_glasshouse() -> void:
	glasshouse = Glasshouse.new()
	add_child(glasshouse)
	glasshouse.build(_brass, _copper, _dark)


func _build_floor() -> void:
	_floor = ShaderMaterial.new()
	_floor.shader = preload("res://shaders/wood.gdshader")
	_mesh(Meshes.lathe([Vector2(FLOOR_R, -0.02), Vector2(FLOOR_R, 0.0), Vector2(0.0, 0.0)], 72), _floor)
	_mesh(Meshes.lathe([Vector2(17.6, -2.2), Vector2(17.1, -0.05), Vector2(16.4, 0.02)], 72), _flat(Color(0.34, 0.29, 0.24)))
	# A clock face set into the boards.
	var st := Meshes.begin()
	for r: float in [2.6, 4.55, 4.75]:
		Meshes.lathe_into(st, [Vector2(r - 0.045, 0.004), Vector2(r, 0.014), Vector2(r + 0.045, 0.004)], Transform3D.IDENTITY, 96)
	for i in 60:
		var a := TAU * i / 60.0
		var big := i % 5 == 0
		var ln := 1.2 if big else 0.22
		var xf := Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a), 0, sin(a)) * (4.4 - ln * 0.5) + Vector3(0, 0.005, 0))
		Meshes.box_into(st, Vector3(ln, 0.014, 0.11 if big else 0.035), xf)
	_mesh(st.commit(), _brass, Vector3.ZERO, false)


## Worked wood for furniture (shaders/oak.gdshader).
func _oak(c: Color, board := 0.22, polish := 0.5) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/oak.gdshader")
	m.set_shader_parameter("base", c)
	m.set_shader_parameter("board", board)
	m.set_shader_parameter("polish", polish)
	m.set_shader_parameter("detail", room_quality)
	_oaks.append(m)
	return m


## The workbench's own things: drawers, a rack of tools, a vise, rolled plans, an inkwell and a stool.
func _furnish_bench(xf: Transform3D) -> void:
	var w := Meshes.begin()
	var b := Meshes.begin()
	var iron := Meshes.begin()
	# Three drawers in the pedestal, each with a brass pull.
	for k in 3:
		var y := 0.62 + 0.27 * k
		Meshes.box_into(w, Vector3(0.96, 0.23, 0.04), Transform3D(Basis.IDENTITY, Vector3(-1.4, y, 0.67)))
		Meshes.lathe_into(b, [Vector2(0.045, 0), Vector2(0.035, 0.04), Vector2(0.05, 0.07), Vector2(0, 0.085)], Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-1.4, y, 0.69)), 10)
	# A stretcher between the legs, and brackets under the shelf.
	Meshes.box_into(w, Vector3(3.9, 0.1, 0.1), Transform3D(Basis.IDENTITY, Vector3(0, 0.3, -0.6)))
	for x: float in [-1.9, 0.0, 1.9]:
		Meshes.box_into(w, Vector3(0.07, 0.07, 0.42), Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(x, 2.24, -0.52)))
	# The tool rack on the back board: hammer, spanner, two screwdrivers, a file and calipers.
	Meshes.box_into(w, Vector3(2.3, 0.06, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.6, 2.12, -0.65)))
	Meshes.box_into(w, Vector3(0.05, 0.42, 0.05), Transform3D(Basis.IDENTITY, Vector3(-0.3, 1.86, -0.64)))
	Meshes.box_into(iron, Vector3(0.22, 0.09, 0.08), Transform3D(Basis.IDENTITY, Vector3(-0.3, 2.07, -0.62)))
	Meshes.box_into(iron, Vector3(0.045, 0.5, 0.03), Transform3D(Basis.IDENTITY, Vector3(0.05, 1.85, -0.65)))
	Meshes.lathe_into(iron, [Vector2(0.07, -0.01), Vector2(0.07, 0.01), Vector2(0.03, 0.012), Vector2(0.03, -0.012)], Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.05, 2.1, -0.65)), 6)
	for k in 2:
		var x := 0.35 + 0.22 * k
		Meshes.lathe_into(w, [Vector2(0.035, 0), Vector2(0.045, 0.08), Vector2(0.03, 0.17), Vector2(0, 0.18)], Transform3D(Basis.IDENTITY, Vector3(x, 1.96, -0.64)), 8)
		Meshes.tube_into(iron, [Vector3(x, 1.96, -0.64), Vector3(x, 1.68 - 0.06 * k, -0.64)], 0.012, 5)
	Meshes.box_into(iron, Vector3(0.05, 0.4, 0.015), Transform3D(Basis.IDENTITY, Vector3(0.85, 1.9, -0.65)))
	for s: float in [-1.0, 1.0]:
		Meshes.box_into(b, Vector3(0.02, 0.42, 0.015), Transform3D(Basis(Vector3.BACK, 0.16 * s), Vector3(1.15 + 0.035 * s, 1.88, -0.65)))
	Meshes.lathe_into(b, [Vector2(0.035, 0), Vector2(0.035, 0.02), Vector2(0, 0.02)], Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(1.15, 2.08, -0.66)), 8)
	# A vise at the bench's front corner.
	Meshes.box_into(iron, Vector3(0.32, 0.2, 0.12), Transform3D(Basis.IDENTITY, Vector3(-0.2, 1.57, 0.68)))
	Meshes.box_into(iron, Vector3(0.32, 0.2, 0.06), Transform3D(Basis.IDENTITY, Vector3(-0.2, 1.57, 0.82)))
	Meshes.tube_into(iron, [Vector3(-0.2, 1.52, 0.62), Vector3(-0.2, 1.52, 1.0)], 0.022, 6)
	Meshes.tube_into(b, [Vector3(-0.34, 1.52, 0.98), Vector3(-0.06, 1.52, 0.98)], 0.014, 5)
	# An inkwell with a quill, and a watchmaker's loupe.
	Meshes.lathe_into(b, [Vector2(0.07, 0), Vector2(0.085, 0.03), Vector2(0.07, 0.09), Vector2(0.035, 0.1), Vector2(0.035, 0.12), Vector2(0, 0.12)], Transform3D(Basis.IDENTITY, Vector3(0.05, 1.47, 0.42)), 12)
	Meshes.lathe_into(b, [Vector2(0.06, 0), Vector2(0.05, 0.07), Vector2(0.04, 0.075), Vector2(0, 0.075)], Transform3D(Basis.IDENTITY, Vector3(1.75, 1.47, 0.45)), 12)
	_mesh(w.commit(), _oak(Color(0.40, 0.23, 0.12), 0.3, 0.6)).transform = xf
	_mesh(b.commit(), _brass).transform = xf
	_mesh(iron.commit(), _dark_iron).transform = xf
	var quill := Meshes.begin()
	Meshes.quad(quill, Vector3(0.05, 1.56, 0.42), Vector3(0.09, 1.62, 0.44), Vector3(0.26, 1.95, 0.5), Vector3(0.16, 1.9, 0.47), Vector3(0, 0, 1))
	var feather := _flat(Color(0.93, 0.90, 0.84), 0.8)
	feather.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh(quill.commit(), feather).transform = xf
	# Rolled plans, tied with ribbon, and one spread out under the lamp.
	var paper := Meshes.begin()
	for k in 3:
		Meshes.lathe_into(paper, [Vector2(0.0, 0.0), Vector2(0.05 + 0.008 * k, 0.0), Vector2(0.05 + 0.008 * k, 0.8 - 0.1 * k), Vector2(0.0, 0.8 - 0.1 * k)], Transform3D(Basis(Vector3.BACK, PI / 2) * Basis(Vector3.RIGHT, 0.12 * k), Vector3(-0.9 + 0.02 * k, 1.53 + 0.02 * k, -0.3 + 0.13 * k)), 10)
	Meshes.box_into(paper, Vector3(0.9, 0.006, 0.6), Transform3D(Basis(Vector3.UP, 0.2), Vector3(1.55, 1.475, -0.25)))
	_mesh(paper.commit(), _flat(Color(0.78, 0.84, 0.88), 0.9)).transform = xf
	# A three-legged stool, pushed back.
	var stool := Meshes.begin()
	Meshes.lathe_into(stool, [Vector2(0.0, 0.92), Vector2(0.36, 0.92), Vector2(0.38, 0.96), Vector2(0.36, 1.0), Vector2(0.0, 1.0)], Transform3D.IDENTITY, 20)
	for k in 3:
		var a := TAU * k / 3.0
		Meshes.tube_into(stool, [Vector3(cos(a), 0, sin(a)) * 0.36, Vector3(cos(a) * 0.22, 0.93, sin(a) * 0.22)], 0.035, 6)
		Meshes.tube_into(stool, [Vector3(cos(a) * 0.31, 0.35, sin(a) * 0.31), Vector3(cos(a + TAU / 3.0) * 0.31, 0.35, sin(a + TAU / 3.0) * 0.31)], 0.02, 5)
	_mesh(stool.commit(), _oak(Color(0.42, 0.25, 0.13), 0.12, 0.5)).transform = xf * Transform3D(Basis.IDENTITY, Vector3(0.9, 0, 1.7))


## The tall clock's case: plinth and cornice mouldings, a glazed door on the pendulum, columns and finials.
func _furnish_clock(xf: Transform3D) -> void:
	var w := Meshes.begin()
	var b := Meshes.begin()
	for y: float in [0.52, 3.3, 4.88]:
		var wide := 1.62 if y < 4.0 else 1.9
		Meshes.box_into(w, Vector3(wide, 0.07, 0.98 if y < 4.0 else 1.1), Transform3D(Basis.IDENTITY, Vector3(0, y, 0)))
		Meshes.box_into(w, Vector3(wide - 0.14, 0.07, (0.98 if y < 4.0 else 1.1) - 0.1), Transform3D(Basis.IDENTITY, Vector3(0, y + (0.07 if y > 1.0 and y < 4.5 else -0.07), 0)))
	# The door: a frame, with the pendulum seen through its glass.
	for s: float in [-1.0, 1.0]:
		Meshes.box_into(w, Vector3(0.12, 2.3, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.36 * s, 1.95, 0.37)))
		Meshes.box_into(w, Vector3(0.84, 0.12, 0.05), Transform3D(Basis.IDENTITY, Vector3(0, 1.95 + 1.15 * s, 0.37)))
	Meshes.lathe_into(b, [Vector2(0.03, 0), Vector2(0.04, 0.03), Vector2(0, 0.045)], Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.36, 2.0, 0.4)), 8)
	# A panel in the plinth, and bun feet.
	Meshes.box_into(w, Vector3(1.0, 0.26, 0.04), Transform3D(Basis.IDENTITY, Vector3(0, 0.25, 0.46)))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			Meshes.lathe_into(w, [Vector2(0.0, -0.02), Vector2(0.11, 0.0), Vector2(0.13, 0.05), Vector2(0.09, 0.1), Vector2(0, 0.1)], Transform3D(Basis.IDENTITY, Vector3(0.6 * sx, -0.08, 0.33 * sz)), 10)
	# Columns at the corners of the hood, with brass caps.
	for s: float in [-1.0, 1.0]:
		Meshes.lathe_into(w, [Vector2(0.06, 3.38), Vector2(0.05, 3.5), Vector2(0.05, 4.62), Vector2(0.06, 4.74)], Transform3D(Basis.IDENTITY, Vector3(0.78 * s, 0, 0.46)), 10)
		for y: float in [3.36, 4.7]:
			Meshes.lathe_into(b, [Vector2(0.075, y), Vector2(0.08, y + 0.03), Vector2(0.065, y + 0.06)], Transform3D(Basis.IDENTITY, Vector3(0.78 * s, 0, 0.46)), 10)
	# A broken-arch pediment and three finials.
	for s: float in [-1.0, 1.0]:
		for k in 5:
			var t := k / 4.0
			Meshes.box_into(w, Vector3(0.2, 0.1, 0.9), Transform3D(Basis(Vector3.BACK, -0.5 * s * (1.0 - t)), Vector3(s * (0.82 - 0.16 * k), 4.98 + 0.3 * sin(t * PI * 0.5), 0)))
		Meshes.lathe_into(b, [Vector2(0.05, 0), Vector2(0.03, 0.05), Vector2(0.075, 0.12), Vector2(0.04, 0.2), Vector2(0, 0.3)], Transform3D(Basis.IDENTITY, Vector3(0.8 * s, 4.98, 0.3)), 10)
	Meshes.lathe_into(b, [Vector2(0.06, 0), Vector2(0.035, 0.06), Vector2(0.09, 0.15), Vector2(0.05, 0.26), Vector2(0, 0.4)], Transform3D(Basis.IDENTITY, Vector3(0, 5.24, 0.3)), 10)
	Meshes.box_into(w, Vector3(0.18, 0.28, 0.5), Transform3D(Basis.IDENTITY, Vector3(0, 5.1, 0.2)))
	# Brass spandrels in the corners of the dial, and two weights on their chains.
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			Meshes.lathe_into(b, [Vector2(0.085, 0.0), Vector2(0.03, 0.012), Vector2(0.0, 0.03)], Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.61 * sx, 4.0 + 0.61 * sy, 0.43)), 4)
		Meshes.tube_into(b, [Vector3(0.2 * sx, 3.2, 0.3), Vector3(0.2 * sx, 2.3 + 0.25 * sx, 0.3)], 0.008, 4)
		Meshes.lathe_into(b, [Vector2(0.0, 0.0), Vector2(0.055, 0.02), Vector2(0.055, 0.3), Vector2(0.0, 0.33)], Transform3D(Basis.IDENTITY, Vector3(0.2 * sx, 1.98 + 0.25 * sx, 0.3)), 10)
	_mesh(w.commit(), _oak(Color(0.36, 0.19, 0.10), 0.5, 0.85)).transform = xf
	_mesh(b.commit(), _brass).transform = xf
	# Dark inside the case, where the pendulum swings.
	var inside := Meshes.begin()
	Meshes.box_into(inside, Vector3(0.62, 2.2, 0.004), Transform3D(Basis.IDENTITY, Vector3(0, 1.95, 0.368)))
	_mesh(inside.commit(), _flat(Color(0.05, 0.03, 0.02), 0.9)).transform = xf


## What else a keeper's room gathers: crates, seed sacks, a watering can, and a rug by the bench.
func _furnish_room() -> void:
	var die := RandomNumberGenerator.new()
	die.seed = 77
	var crate := Meshes.begin()
	var iron := Meshes.begin()
	for q: Array in [[11.2, -5.6, 0.0, 0.95, 0.3], [11.0, -5.5, 0.9, 0.8, -0.2], [12.4, -0.6, 0.0, 0.9, 0.7], [1.2, -13.2, 0.0, 0.85, 0.1]]:
		var s: float = q[3]
		var xf := Transform3D(Basis(Vector3.UP, float(q[4])), Vector3(q[0], float(q[2]) + s * 0.5, q[1]))
		Meshes.box_into(crate, Vector3(s, s, s) * 0.94, xf)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				Meshes.box_into(crate, Vector3(0.09, s, 0.09), xf * Transform3D(Basis.IDENTITY, Vector3(sx, 0, sz) * (s * 0.5 - 0.045)))
			Meshes.box_into(crate, Vector3(s, 0.09, 0.05), xf * Transform3D(Basis.IDENTITY, Vector3(0, sx * (s * 0.5 - 0.045), s * 0.5)))
			Meshes.box_into(crate, Vector3(0.05, 0.09, s), xf * Transform3D(Basis.IDENTITY, Vector3(s * 0.5, sx * (s * 0.5 - 0.045), 0)))
		Meshes.box_into(crate, Vector3(0.08, s * 1.3, 0.04), xf * Transform3D(Basis(Vector3.BACK, 0.78), Vector3(0, 0, s * 0.5)))
	_mesh(crate.commit(), _oak(Color(0.52, 0.36, 0.20), 0.16, 0.1))
	# Seed sacks, slumped against the wall and each other.
	var sack := Meshes.begin()
	for q: Array in [[10.3, -7.6, 0.0], [10.9, -7.0, 0.5], [10.0, -6.9, 1.1], [-13.0, 4.3, 0.3]]:
		var xf := Transform3D(Basis(Vector3.UP, float(q[2])) * Basis(Vector3.RIGHT, die.randf_range(-0.12, 0.12)), Vector3(q[0], 0, q[1]))
		Meshes.lathe_into(sack, [Vector2(0.0, 0.0), Vector2(0.36, 0.03), Vector2(0.44, 0.28), Vector2(0.40, 0.62), Vector2(0.24, 0.86), Vector2(0.11, 0.92), Vector2(0.16, 1.04), Vector2(0.0, 1.0)], xf * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.8)), Vector3.ZERO), 20)
		Meshes.lathe_into(iron, [Vector2(0.115, 0.9), Vector2(0.13, 0.92), Vector2(0.115, 0.94)], xf * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.8)), Vector3.ZERO), 10)
	_mesh(sack.commit(), _flat(Color(0.62, 0.52, 0.36), 0.95))
	_mesh(iron.commit(), _flat(Color(0.34, 0.24, 0.14), 0.9))
	# A copper watering can by the pots.
	var can := Meshes.begin()
	var cxf := Transform3D(Basis(Vector3.UP, 0.9), Vector3(-11.4, 0, -6.6))
	Meshes.lathe_into(can, [Vector2(0.0, 0.0), Vector2(0.3, 0.0), Vector2(0.32, 0.05), Vector2(0.3, 0.6), Vector2(0.25, 0.66), Vector2(0.23, 0.62), Vector2(0.0, 0.62)], cxf, 20)
	Meshes.tube_into(can, [cxf * Vector3(0.28, 0.12, 0), cxf * Vector3(0.6, 0.5, 0), cxf * Vector3(0.78, 0.8, 0)], 0.045, 8)
	Meshes.lathe_into(can, [Vector2(0.05, 0.0), Vector2(0.12, 0.1), Vector2(0.0, 0.1)], cxf * Transform3D(Basis(Vector3.BACK, -0.9), Vector3(0.78, 0.8, 0)), 10)
	Meshes.tube_into(can, [cxf * Vector3(-0.28, 0.55, 0), cxf * Vector3(-0.5, 0.5, 0), cxf * Vector3(-0.5, 0.2, 0), cxf * Vector3(-0.3, 0.12, 0)], 0.025, 6)
	Meshes.tube_into(can, [cxf * Vector3(-0.2, 0.62, 0), cxf * Vector3(0.0, 0.85, 0), cxf * Vector3(0.2, 0.62, 0)], 0.022, 6)
	_mesh(can.commit(), _copper)
	# A worn rug before the bench: a red field, a gold border, and a fringe at each end.
	var rug := Meshes.begin()
	var rxf := Transform3D(Basis(Vector3.UP, 0.75), Vector3(-7.6, 0.012, -4.1))
	Meshes.box_into(rug, Vector3(4.4, 0.02, 2.4), rxf)
	_mesh(rug.commit(), _flat(Color(0.46, 0.34, 0.16), 0.95), Vector3.ZERO, false)
	var field := Meshes.begin()
	Meshes.box_into(field, Vector3(4.0, 0.024, 2.0), rxf)
	_mesh(field.commit(), _flat(Color(0.27, 0.08, 0.07), 0.95), Vector3.ZERO, false)
	var motif := Meshes.begin()
	Meshes.box_into(motif, Vector3(3.4, 0.028, 1.4), rxf)
	_mesh(motif.commit(), _flat(Color(0.40, 0.30, 0.15), 0.95), Vector3.ZERO, false)
	var gold := Meshes.begin()
	Meshes.box_into(gold, Vector3(3.1, 0.032, 1.1), rxf)
	_mesh(gold.commit(), _flat(Color(0.31, 0.09, 0.08), 0.95), Vector3.ZERO, false)
	var gear := _mesh(Meshes.gear(0.42, 12, 0.012, 6), _flat(Color(0.50, 0.37, 0.17), 0.9), Vector3.ZERO, false)
	gear.transform = rxf * Transform3D(Basis.IDENTITY, Vector3(0, 0.022, 0))
	var fringe := Meshes.begin()
	for s: float in [-1.0, 1.0]:
		for k in 30:
			Meshes.box_into(fringe, Vector3(0.14, 0.012, 0.03), rxf * Transform3D(Basis.IDENTITY, Vector3(s * 2.27, 0, -1.16 + k * 0.08)))
	_mesh(fringe.commit(), _flat(Color(0.58, 0.50, 0.36), 0.95), Vector3.ZERO, false)


## Fuller pots: a rolled rim and saucer for each, dark earth, and broad-leaved and flowering
## plants standing among the ferns.
func _more_plants(leaf_mat: StandardMaterial3D) -> void:
	var die := RandomNumberGenerator.new()
	die.seed = 91
	var clay := Meshes.begin()
	var earth := Meshes.begin()
	var leaves := Meshes.begin()
	var blooms := Meshes.begin()
	for i in 9:
		var a := 3.55 + i * 0.33
		var p := Vector3(cos(a), 0, sin(a)) * 13.6
		Meshes.lathe_into(clay, [Vector2(0.0, 0.0), Vector2(0.38, 0.0), Vector2(0.42, 0.05), Vector2(0.37, 0.06), Vector2(0.0, 0.05)], Transform3D(Basis.IDENTITY, p), 18)
		Meshes.lathe_into(earth, [Vector2(0.4, 0.6), Vector2(0.0, 0.66)], Transform3D(Basis.IDENTITY, p), 14)
		# Every other pot has a second plant: broad leaves with a fold down the middle, or a spray of flowers.
		var base := p + Vector3(0, 0.6, 0)
		if i % 3 == 1:
			for k in 13:
				var az := TAU * k / 13.0 + die.randf() * 0.4
				var d := Vector3(cos(az), 0, sin(az))
				var side := Vector3(-d.z, 0, d.x)
				var reach := die.randf_range(0.5, 1.0)
				var rise := die.randf_range(0.5, 1.2)
				var prev_c := base
				var prev_w := 0.02
				for j in 9:
					var t := (j + 1) / 9.0
					var c := base + d * reach * t + Vector3(0, rise * sin(t * 2.5), 0)
					var wd := 0.15 * pow(sin(t * PI), 0.8)
					var dip := Vector3(0, 0.02 * sin(t * PI), 0)
					for s: float in [-1.0, 1.0]:
						Meshes.quad(leaves, prev_c, prev_c + side * prev_w * s + dip, c + side * wd * s + dip, c, (Vector3.UP + side * 0.15 * s + d * 0.3).normalized())
					prev_c = c
					prev_w = wd
		elif i % 3 == 2:
			for k in 7:
				var az := TAU * k / 7.0 + die.randf() * 0.5
				var tip := base + Vector3(cos(az) * die.randf_range(0.2, 0.5), die.randf_range(0.8, 1.5), sin(az) * die.randf_range(0.2, 0.5))
				Meshes.tube_into(leaves, [base, base.lerp(tip, 0.5) + Vector3(0, 0.1, 0), tip], 0.014, 4)
				var col: Color = [Color(0.93, 0.42, 0.48), Color(0.98, 0.80, 0.32), Color(0.78, 0.60, 0.95)][i % 3 if k % 2 == 0 else (k % 3)]
				blooms.set_color(col)
				Meshes.lathe_into(blooms, [Vector2(0.0, -0.03), Vector2(0.09, 0.0), Vector2(0.07, 0.05), Vector2(0.0, 0.07)], Transform3D(Basis.IDENTITY, tip), 6, false)
	_mesh(clay.commit(), _flat(Color(0.50, 0.25, 0.15), 0.85))
	_mesh(earth.commit(), _flat(Color(0.10, 0.07, 0.05), 1.0))
	_mesh(leaves.commit(), leaf_mat)
	var petal := _flat(Color.WHITE, 0.7)
	petal.vertex_color_use_as_albedo = true
	_mesh(blooms.commit(), petal)


func _build_planter() -> void:
	_mesh(Meshes.lathe([Vector2(0.95, 0), Vector2(1.18, 0.02), Vector2(1.2, 0.12), Vector2(1.06, 0.18), Vector2(1.14, 0.35), Vector2(1.3, 0.7), Vector2(1.38, 0.98)], 56), _copper)
	var st := Meshes.begin()
	Meshes.lathe_into(st, [Vector2(1.28, 0.98), Vector2(1.36, 1.03), Vector2(1.43, 1.1), Vector2(1.5, 1.03), Vector2(1.46, 0.94), Vector2(1.36, 0.9)], Transform3D.IDENTITY, 64)
	Meshes.lathe_into(st, [Vector2(1.2, 0.3), Vector2(1.24, 0.35), Vector2(1.2, 0.4)], Transform3D.IDENTITY, 56)
	for i in 24:
		var a := TAU * i / 24.0
		Meshes.lathe_into(st, [Vector2(0.04, 0), Vector2(0.03, 0.025), Vector2(0, 0.035)], Transform3D(Basis(Quaternion(Vector3.UP, Vector3(cos(a), -0.25, sin(a)).normalized())), Vector3(cos(a), 0, sin(a)) * 1.345 + Vector3(0, 0.82, 0)), 8)
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		var ball := [Vector2(0.0, 0.0), Vector2(0.12, 0.05), Vector2(0.15, 0.13), Vector2(0.1, 0.22), Vector2(0, 0.25)]
		Meshes.lathe_into(st, ball, Transform3D(Basis.IDENTITY, Vector3(cos(a), 0, sin(a)) * 1.22), 12)
	_mesh(st.commit(), _brass)
	_mesh(Meshes.lathe([Vector2(1.36, 0.93), Vector2(0.9, 0.97), Vector2(0.0, 1.0)], 40), _flat(Color(0.10, 0.06, 0.035), 1.0))
	# The seed at the heart of the tree, under glass.
	core_mat = StandardMaterial3D.new()
	core_mat.albedo_color = Color(1.0, 0.75, 0.4)
	core_mat.emission_enabled = true
	core_mat.emission = Color(1.0, 0.62, 0.22)
	core_mat.emission_energy_multiplier = 2.4
	var at := Vector3(0.80, 1.2, 0.12)
	var seed_m := SphereMesh.new()
	seed_m.radial_segments = 20   # sized to how small it is on screen (the default is 64 by 32)
	seed_m.rings = 10
	seed_m.radius = 0.13
	seed_m.height = 0.34
	_mesh(seed_m, core_mat, at, false)
	var bell := _flat(Color(1.0, 0.95, 0.85, 0.16), 0.03)
	bell.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bell.rim_enabled = true
	_mesh(Meshes.lathe([Vector2(0.24, -0.22), Vector2(0.25, 0.1), Vector2(0.18, 0.27), Vector2(0.0, 0.35)], 24), bell, at, false)
	var foot := Meshes.begin()
	Meshes.lathe_into(foot, [Vector2(0.31, -0.3), Vector2(0.31, -0.22), Vector2(0.24, -0.18), Vector2(0.0, -0.18)], Transform3D.IDENTITY, 24)
	Meshes.lathe_into(foot, [Vector2(0.05, 0.34), Vector2(0.06, 0.4), Vector2(0.0, 0.46)], Transform3D.IDENTITY, 12)
	_mesh(foot.commit(), _brass, at)


func _build_props() -> void:
	_dark_iron = _flat(Color(0.13, 0.12, 0.12), 0.45, 0.8)
	# The locked hatch, with Ottilie's mark.
	var hb := Meshes.begin()
	Meshes.lathe_into(hb, [Vector2(1.02, 0.0), Vector2(1.06, 0.08), Vector2(1.16, 0.1), Vector2(1.24, 0.05), Vector2(1.26, 0.0)], Transform3D.IDENTITY, 48)
	for i in 12:
		var a := TAU * i / 12.0
		Meshes.lathe_into(hb, [Vector2(0.05, 0.08), Vector2(0.035, 0.12), Vector2(0, 0.13)], Transform3D(Basis.IDENTITY, Vector3(cos(a), 0, sin(a)) * 1.15), 8)
	var mark := Meshes.begin()
	for s: float in [-1.0, 1.0]:
		Meshes.box_into(mark, Vector3(0.09, 0.03, 0.78), Transform3D(Basis(Vector3.UP, 0.36 * s), Vector3(0.14 * s, 0.065, 0.0)))
	Meshes.lathe_into(mark, [Vector2(0.64, 0.055), Vector2(0.67, 0.075), Vector2(0.7, 0.055)], Transform3D.IDENTITY, 48)
	_mesh(hb.commit(), _brass, hatch_pos - Vector3(0, 0.1, 0))
	# The lid swings on a hinge at its far edge. It has only ever been seen to move in the intro.
	hatch_lid = Node3D.new()
	hatch_lid.position = hatch_pos + Vector3(0, -0.05, -1.04)
	add_child(hatch_lid)
	for part: MeshInstance3D in [_mesh(mark.commit(), _brass), _mesh(Meshes.lathe([Vector2(1.04, 0.05), Vector2(0.0, 0.05)], 40), _dark)]:
		part.reparent(hatch_lid, false)
		part.position = Vector3(0, -0.05, 1.04)
	_hatch_light = OmniLight3D.new()
	_hatch_light.light_color = Color(1.0, 0.6, 0.25)
	_hatch_light.omni_range = 2.6
	_hatch_light.position = hatch_pos + Vector3(0, 0.35, 0)
	add_child(_hatch_light)

	# Hanging lanterns.
	_lamp_mat = StandardMaterial3D.new()
	_lamp_mat.albedo_color = Color(1.0, 0.8, 0.5)
	_lamp_mat.emission_enabled = true
	_lamp_mat.emission = Color(1.0, 0.62, 0.25)
	var cage := Meshes.begin()
	var globes := Meshes.begin()
	for i in 6:
		var a := TAU * i / 6.0 + 0.35
		var p := Vector3(cos(a) * 9.5, 6.6 + 0.5 * sin(i * 2.4), sin(a) * 9.5)
		var xf := Transform3D(Basis.IDENTITY, p)
		Meshes.lathe_into(cage, [Vector2(0.0, 0.62), Vector2(0.1, 0.5), Vector2(0.3, 0.36), Vector2(0.3, 0.3)], xf, 16)
		Meshes.lathe_into(cage, [Vector2(0.3, -0.3), Vector2(0.26, -0.38), Vector2(0.0, -0.5)], xf, 16)
		for k in 6:
			var b := TAU * k / 6.0
			var q := p + Vector3(cos(b), 0, sin(b)) * 0.28
			Meshes.tube_into(cage, [q + Vector3(0, -0.32, 0), q + Vector3(0, 0.32, 0)], 0.018, 5)
		Meshes.tube_into(cage, [p + Vector3(0, 0.6, 0), p + Vector3(0, 6.4, 0)], 0.018, 5)
		Meshes.lathe_into(globes, [Vector2(0, -0.22), Vector2(0.15, -0.16), Vector2(0.2, 0.0), Vector2(0.15, 0.16), Vector2(0, 0.22)], xf, 16)
		if i % 2 == 0:
			var o := OmniLight3D.new()
			o.light_color = Color(1.0, 0.66, 0.32)
			o.omni_range = 9.0
			o.position = p
			add_child(o)
			_lamps.append(o)
	_mesh(cage.commit(), _brass)
	_mesh(globes.commit(), _lamp_mat, Vector3.ZERO, false)

	# Ottilie's workbench.
	var wood := _oak(Color(0.36, 0.20, 0.10), 0.24, 0.6)
	var st := Meshes.begin()
	Meshes.box_into(st, Vector3(4.2, 0.14, 1.5), Transform3D(Basis.IDENTITY, Vector3(0, 1.4, 0)))
	Meshes.box_into(st, Vector3(4.2, 1.5, 0.1), Transform3D(Basis.IDENTITY, Vector3(0, 2.2, -0.72)))
	Meshes.box_into(st, Vector3(4.2, 0.08, 0.42), Transform3D(Basis.IDENTITY, Vector3(0, 2.4, -0.5)))
	Meshes.box_into(st, Vector3(1.1, 0.9, 1.3), Transform3D(Basis.IDENTITY, Vector3(-1.4, 0.9, 0)))
	for x: float in [-1.95, 1.95]:
		for z: float in [-0.6, 0.6]:
			Meshes.box_into(st, Vector3(0.15, 1.4, 0.15), Transform3D(Basis.IDENTITY, Vector3(x, 0.7, z)))
	var bench_xf := Transform3D(Basis(Vector3.UP, 0.75), Vector3(-9.2, 0, -5.6))
	_mesh(st.commit(), wood).transform = bench_xf
	_furnish_bench(bench_xf)
	# The Apprentice's Ledger, lying open.
	var book := Meshes.begin()
	Meshes.box_into(book, Vector3(1.0, 0.04, 0.68), Transform3D(Basis.IDENTITY, Vector3(0.72, 1.49, 0.22)))
	_mesh(book.commit(), _flat(Color(0.36, 0.11, 0.08), 0.6)).transform = bench_xf
	var leaves := Meshes.begin()
	for s: float in [-1.0, 1.0]:
		Meshes.box_into(leaves, Vector3(0.46, 0.05, 0.6), Transform3D(Basis(Vector3.BACK, 0.07 * s), Vector3(0.72 + 0.235 * s, 1.54, 0.22)))
	_mesh(leaves.commit(), _flat(Color(0.93, 0.87, 0.72), 0.9)).transform = bench_xf
	var bits := Meshes.begin()
	for k in 5:
		var h := 0.3 + 0.12 * (k % 3)
		Meshes.lathe_into(bits, [Vector2(0.11, 0), Vector2(0.12, h * 0.6), Vector2(0.05, h * 0.8), Vector2(0.05, h), Vector2(0, h)], Transform3D(Basis.IDENTITY, Vector3(-1.7 + k * 0.42, 2.44, -0.5)), 14)
	Meshes.lathe_into(bits, [Vector2(0.28, 0), Vector2(0.24, 0.06), Vector2(0.05, 0.1), Vector2(0.04, 0.75), Vector2(0.26, 0.8), Vector2(0.06, 1.1), Vector2(0, 1.12)], Transform3D(Basis.IDENTITY, Vector3(1.5, 1.47, -0.2)), 20)
	_mesh(bits.commit(), _brass).transform = bench_xf
	for k in 4:
		var g := _mesh(Meshes.gear(0.2 + 0.07 * k, 12 + k * 2, 0.06), [_brass, _copper][k % 2])
		g.transform = bench_xf * Transform3D(Basis(Vector3.RIGHT, -PI / 2 if k < 2 else 0.0), Vector3(-0.6 + k * 0.5, 1.53 if k < 2 else 3.0, 0.2 if k < 2 else -0.62))

	# The tall clock, stopped.
	var clock := Meshes.begin()
	Meshes.box_into(clock, Vector3(1.5, 0.5, 0.9), Transform3D(Basis.IDENTITY, Vector3(0, 0.25, 0)))
	Meshes.box_into(clock, Vector3(1.1, 2.9, 0.7), Transform3D(Basis.IDENTITY, Vector3(0, 1.9, 0)))
	Meshes.box_into(clock, Vector3(1.5, 1.5, 0.85), Transform3D(Basis.IDENTITY, Vector3(0, 4.0, 0)))
	Meshes.box_into(clock, Vector3(1.75, 0.15, 1.0), Transform3D(Basis.IDENTITY, Vector3(0, 4.8, 0)))
	var clock_xf := Transform3D(Basis(Vector3.UP, -0.6), Vector3(7.6, 0, -9.2))
	_mesh(clock.commit(), _oak(Color(0.30, 0.15, 0.08), 0.5, 0.8)).transform = clock_xf
	_furnish_clock(clock_xf)
	var dial := Meshes.begin()
	var face_xf := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 4.0, 0.43))
	Meshes.lathe_into(dial, [Vector2(0.56, 0.0), Vector2(0.6, 0.06), Vector2(0.66, 0.0)], face_xf, 32)
	for k in 12:
		Meshes.box_into(dial, Vector3(0.03, 0.12 if k % 3 == 0 else 0.07, 0.02), Transform3D(Basis(Vector3.BACK, TAU * k / 12.0), Vector3(0, 4.0, 0.46) + Basis(Vector3.BACK, TAU * k / 12.0) * Vector3(0, 0.47, 0)))
	Meshes.box_into(dial, Vector3(0.035, 0.42, 0.02), Transform3D(Basis(Vector3.BACK, 0.4), Vector3(-0.07, 4.17, 0.48)))
	Meshes.box_into(dial, Vector3(0.045, 0.3, 0.02), Transform3D(Basis(Vector3.BACK, -1.2), Vector3(0.13, 4.05, 0.48)))
	Meshes.tube_into(dial, [Vector3(0, 3.1, 0.38), Vector3(0, 1.5, 0.38)], 0.02, 6)
	Meshes.lathe_into(dial, [Vector2(0.0, 0.05), Vector2(0.24, 0.03), Vector2(0.24, -0.03), Vector2(0, -0.05)], Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 1.35, 0.38)), 24)
	_mesh(dial.commit(), _brass).transform = clock_xf
	_mesh(Meshes.lathe([Vector2(0.58, 0.02), Vector2(0, 0.02)], 32), _flat(Color(0.92, 0.86, 0.72), 0.5)).transform = clock_xf * face_xf

	# Barrels, crates and pots along the wall.
	var stave := _oak(Color(0.40, 0.24, 0.12), 0.13, 0.35)
	stave.set_shader_parameter("staves", true)
	for q: Array in [[-12.2, 1.2, 1.0], [-12.6, 2.7, 0.85], [11.8, -4.0, 1.0], [12.3, -2.4, 0.8], [3.0, -13.0, 1.0]]:
		var xf := Transform3D(Basis(Vector3.UP, float(q[0])) * Basis.from_scale(Vector3.ONE * q[2]), Vector3(q[0], 0, q[1]))
		var barrel := Meshes.begin()
		var hoops := Meshes.begin()
		Meshes.lathe_into(barrel, [Vector2(0.5, 0), Vector2(0.58, 0.25), Vector2(0.63, 0.5), Vector2(0.64, 0.7), Vector2(0.63, 0.9), Vector2(0.58, 1.15), Vector2(0.5, 1.4), Vector2(0.455, 1.4), Vector2(0.45, 1.33), Vector2(0, 1.33)], Transform3D.IDENTITY, 28)
		for y: float in [0.1, 0.36, 1.04, 1.3]:
			var r := 0.5 + 0.14 * sin(y / 1.4 * PI)
			Meshes.lathe_into(hoops, [Vector2(r, y - 0.045), Vector2(r + 0.03, y - 0.035), Vector2(r + 0.03, y + 0.035), Vector2(r, y + 0.045)], Transform3D.IDENTITY, 28)
			# One rivet where each hoop is lapped.
			Meshes.lathe_into(hoops, [Vector2(0.03, 0), Vector2(0.02, 0.02), Vector2(0, 0.025)], Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.1 * y, y, r + 0.03)), 8)
		# The bung, and a brass tap on the bigger ones.
		Meshes.lathe_into(barrel, [Vector2(0.07, 0), Vector2(0.06, 0.05), Vector2(0, 0.05)], Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.7, 0.63)), 10)
		if float(q[2]) > 0.9:
			Meshes.tube_into(hoops, [Vector3(0.3, 0.3, 0.52), Vector3(0.3, 0.3, 0.72), Vector3(0.3, 0.22, 0.74)], 0.035, 8)
			Meshes.box_into(hoops, Vector3(0.16, 0.03, 0.04), Transform3D(Basis.IDENTITY, Vector3(0.3, 0.37, 0.66)))
		_mesh(barrel.commit(), stave).transform = xf
		_mesh(hoops.commit(), _dark_iron).transform = xf
	_furnish_room()
	var pots := Meshes.begin()
	var ferns := Meshes.begin()
	for i in 9:
		var a := 3.55 + i * 0.33
		var p := Vector3(cos(a), 0, sin(a)) * 13.6
		var s := _rng.randf_range(0.7, 1.15)
		Meshes.lathe_into(pots, [Vector2(0.32, 0), Vector2(0.46, 0.62), Vector2(0.54, 0.64), Vector2(0.54, 0.76), Vector2(0.44, 0.76), Vector2(0.42, 0.66), Vector2(0, 0.66)], Transform3D(Basis.from_scale(Vector3.ONE * s), p), 18)
		for k in 16:
			var az := TAU * k / 16.0 + _rng.randf() * 0.3
			var up := _rng.randf_range(0.9, 1.7) * s
			var out := _rng.randf_range(0.5, 1.0) * s
			var d := Vector3(cos(az), 0, sin(az))
			var side := Vector3(-d.z, 0, d.x) * 0.09 * s
			var base := p + Vector3(0, 0.66 * s, 0)
			for j in 5:
				var t0 := j / 5.0
				var t1 := (j + 1) / 5.0
				var c0 := base + d * out * t0 + Vector3(0, up * sin(t0 * 2.0), 0)
				var c1 := base + d * out * t1 + Vector3(0, up * sin(t1 * 2.0), 0)
				Meshes.quad(ferns, c0 - side * sin(t0 * PI + 0.2), c0 + side * sin(t0 * PI + 0.2), c1 + side * sin(t1 * PI), c1 - side * sin(t1 * PI), Vector3.UP)
	_mesh(pots.commit(), _flat(Color(0.52, 0.27, 0.16), 0.8))
	var fern := _flat(Color(0.16, 0.36, 0.17), 0.6)
	fern.cull_mode = BaseMaterial3D.CULL_DISABLED
	fern.backlight_enabled = true
	fern.backlight = Color(0.15, 0.25, 0.08)
	_mesh(ferns.commit(), fern)
	_more_plants(fern)


# --- Valley ----------------------------------------------------------------------

## The hillside: three terraces of three plots on the slope below the glasshouse.
const HILL_A := -0.985                       ## its direction round the dome, in radians
const HILL_ROWS: Array[float] = [21.25, 26.75, 32.25]   ## middle of each terrace, from the centre
const HILL_SPAN := 0.76                     ## the share of the screen's width the nine plots take from the usual distance
const HILL_LEAN := 0.03                     ## and how far right of its middle they sit
const HILL_HALF_D := 2.25                    ## half a terrace's depth
const HILL_HALF_A := 0.42                    ## half its width, in radians


static func hill_dir() -> Vector3:
	return Vector3(cos(HILL_A), 0.0, sin(HILL_A))


static func _slope_y(d: float) -> float:
	return lerpf(-1.2, -9.0, smoothstep(17.0, 46.0, d))


## How much a point belongs to a terrace (0 to 1) and which one.
static func terrace_at(x: float, z: float) -> Vector2:
	var d := Vector2(x, z).length()
	var da := absf(wrapf(atan2(z, x) - HILL_A, -PI, PI))
	var side := 1.0 - smoothstep(HILL_HALF_A, HILL_HALF_A + 0.12, da)
	if side <= 0.0:
		return Vector2(-1, 0)
	for r in HILL_ROWS.size():
		var off := absf(d - HILL_ROWS[r])
		if off < HILL_HALF_D + 0.6:
			return Vector2(r, side * (1.0 - smoothstep(HILL_HALF_D, HILL_HALF_D + 0.6, off)))
	return Vector2(-1, 0)


func _river_x(z: float) -> float:
	return -34.0 + sin(z * 0.045) * 13.0 + sin(z * 0.11) * 3.0


func height(x: float, z: float) -> float:
	# The Archive stands on a level shelf of its own above the river (0.1.2.03).
	var ad := Vector2(x - Riverside.ARCHIVE.x, z - Riverside.ARCHIVE.y).length()
	if ad < Riverside.SHELF:
		if is_nan(_shelf_y):
			_shelf_y = maxf(_lie(Riverside.ARCHIVE.x, Riverside.ARCHIVE.y), _lie(_river_x(Riverside.ARCHIVE.y), Riverside.ARCHIVE.y) + 2.0)
		return lerpf(_shelf_y, _lie(x, z), smoothstep(Riverside.SHELF * 0.5, Riverside.SHELF, ad))
	return _lie(x, z)


var _shelf_y := NAN


## The lie of the land before anything is levelled for a building.
func _lie(x: float, z: float) -> float:
	var d := Vector2(x, z).length()
	var y := lerpf(-1.2, -9.0, smoothstep(17.0, 46.0, d))
	var hills := (_noise.get_noise_2d(x, z) * 7.0 + _noise.get_noise_2d(x * 3.0, z * 3.0) * 1.6) * smoothstep(24.0, 70.0, d)
	var w := absf(x - _river_x(z))
	var calm := smoothstep(3.0, 16.0, w)
	y += hills * lerpf(0.0, 1.0, calm) - (1.0 - smoothstep(1.5, 5.0, w)) * 0.8 * smoothstep(22.0, 34.0, d)
	var m := smoothstep(105.0, 215.0, d)
	# The last hills fall away again, so no peak is cut flat at the edge of the world.
	y += m * (16.0 + absf(_noise.get_noise_2d(x * 0.7 + 90.0, z * 0.7)) * 70.0) * (1.0 - 0.75 * smoothstep(205.0, 248.0, d))
	y = lerpf(TOWN_Y, y, smoothstep(21.0, 29.0, Vector2(x + 13.0, z + 42.0).length()))
	var t := terrace_at(x, z)
	if t.x >= 0.0:
		y = lerpf(y, _slope_y(HILL_ROWS[int(t.x)]), t.y)
	return y


## Ground kept clear for the Still Hollows and the homes of The Returning.
func _wayside_near(p: Vector3, r: float) -> bool:
	var v: Dictionary = Game.balance.valley
	for list: Array in [v.hollows, v.homes]:
		for h: Dictionary in list:
			if Vector2(p.x - float(h.at[0]), p.z - float(h.at[1])).length() < r:
				return true
	return false


func _valley_mat(grass: Variant = null) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/valley.gdshader")
	if grass != null:
		m.set_shader_parameter("is_tree", true)
		m.set_meta("fixed", true)
		m.set_shader_parameter("grass", (grass as Color) * 1.5)
		m.set_shader_parameter("field", (grass as Color) * 1.1)
	_valley.append(m)
	return m


func _build_valley() -> void:
	var st := Meshes.begin()
	var rings := 112
	var segs := 240
	var rad := func(j: int) -> float: return 16.6 * pow(250.0 / 16.6, float(j) / rings)
	var pts: Array = []
	for j in rings + 2:
		var row := PackedVector3Array()
		row.resize(segs)
		var r: float = rad.call(j)
		for i in segs:
			var a := TAU * i / segs
			row[i] = Vector3(cos(a) * r, height(cos(a) * r, sin(a) * r), sin(a) * r)
		pts.append(row)
	for j in rings + 1:
		for i in segs:
			var p: Vector3 = pts[j][i]
			# The lie of the land from its neighbours on the grid: soft, with no hard facets.
			var across: Vector3 = pts[j][(i + 1) % segs] - pts[j][(i + segs - 1) % segs]
			var along: Vector3 = pts[j + 1][i] - (pts[j - 1][i] if j > 0 else p)
			st.set_normal(across.cross(along).normalized())
			st.add_vertex(p)
	for j in rings:
		for i in segs:
			var a := j * segs + i
			var b := j * segs + (i + 1) % segs
			for k: int in [a, b + segs, b, a, a + segs, b + segs]:
				st.add_index(k)
	_ground = _valley_mat()
	_mesh(st.commit(), _ground, Vector3.ZERO, false)
	roads = Roads.new()
	_ground.set_shader_parameter("roads", roads.mask)
	_ground.set_shader_parameter("has_roads", true)
	roads.bridges(self, _valley_mat(Color(0.47, 0.44, 0.40)))

	# Woods: a few shapes of each kind of tree, so no two neighbours match.
	# (They are shaped by a die of their own, so the valley's own die rolls as it always has.)
	var die := RandomNumberGenerator.new()
	die.seed = 1887
	var kinds: Array = [[], []]
	for k in 3:
		kinds[0].append(Flora.fir(die))
		kinds[1].append(Flora.broad(die))
	var spots: Array = [[[], [], []], [[], [], []]]
	var count := 0
	var tries := 0
	while count < 900 and tries < 9000:
		tries += 1
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(21.0, 135.0)
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		if _noise.get_noise_2d(p.x * 2.2 + 300.0, p.z * 2.2) < (0.04 if d > 45.0 else 0.2) or absf(p.x - _river_x(p.z)) < 6.0 or p.distance_to(Vector3(-13, 0, -42)) < 25.0 or _near_hill(p) or _wayside_near(p, 4.5):
			continue
		p.y = height(p.x, p.z)
		var s := _rng.randf_range(0.8, 1.6)
		count += 1
		spots[0 if d > 75.0 or _rng.randf() < 0.4 else 1][die.randi() % 3].append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU) * Basis.from_scale(Vector3(s, s * _rng.randf_range(0.9, 1.3), s)), p))
	# No tree stands in a road. (Taken out after the dice are thrown, so the rest stay put.)
	for kind in 2:
		for k in 3:
			spots[kind][k] = (spots[kind][k] as Array).filter(func(t: Transform3D) -> bool: return roads.near(t.origin.x, t.origin.z) > 2.6 and not Riverside.clears(self, t.origin.x, t.origin.z, 1.5))
	for kind in 2:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/woods.gdshader")
		mat.set_shader_parameter("needles", kind == 0)
		_valley.append(mat)
		_woods.append(mat)
		for k in 3:
			_scatter(kinds[kind][k], spots[kind][k], mat)
	_build_meadow()

	# Hollowmere.
	var walls := Meshes.begin()
	Meshes.box_into(walls, Vector3(2.2, 1.6, 1.7), Transform3D(Basis.IDENTITY, Vector3(0, 0.6, 0)))
	for s: float in [-1.0, 1.0]:
		Meshes.tri(walls, Vector3(1.1 * s, 1.4, -0.85), Vector3(1.1 * s, 1.4, 0.85), Vector3(1.1 * s, 2.5, 0), Vector3(s, 0, 0))
	var roofs := Meshes.begin()
	for s: float in [-1.0, 1.0]:
		Meshes.box_into(roofs, Vector3(2.6, 0.1, 1.52), Transform3D(Basis(Vector3.RIGHT, 0.92 * s), Vector3(0, 1.98, 0.5 * s)))
	Meshes.box_into(roofs, Vector3(0.35, 1.1, 0.35), Transform3D(Basis.IDENTITY, Vector3(0.6, 2.5, -0.3)))
	var win := Meshes.begin()
	for s: float in [-1.0, 1.0]:
		for x: float in [-0.6, 0.6]:
			Meshes.box_into(win, Vector3(0.36, 0.46, 0.04), Transform3D(Basis.IDENTITY, Vector3(x, 0.75, 0.86 * s)))
		Meshes.box_into(win, Vector3(0.04, 0.46, 0.36), Transform3D(Basis.IDENTITY, Vector3(1.11 * s, 0.75, 0)))
	var homes: Array = []
	for i in 26:
		var p := Vector3(-13, 0, -42) + Vector3(_rng.randfn(0, 6.5), 0, _rng.randfn(0, 5.0))
		if i >= 17:
			var a := _rng.randf() * TAU
			p = Vector3(cos(a), 0, sin(a)) * _rng.randf_range(34.0, 70.0)
		# The middle of town is built house by house (Hollowmere); these stand round its edge.
		var off := p - Vector3(-13, 0, -42)
		if off.length() < 24.0:
			p = Vector3(-13, 0, -42) + off.normalized() * _rng.randf_range(24.0, 33.0)
		if absf(p.x - _river_x(p.z)) < 6.5:
			p.x += 14.0
		if _near_hill(p) or _wayside_near(p, 7.5):
			continue
		var ok := true
		for h: Transform3D in homes:
			ok = ok and Vector2(h.origin.x - p.x, h.origin.z - p.z).length() > 3.6
		if ok:
			p.y = height(p.x, p.z)
			homes.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * _rng.randf_range(1.1, 1.5)), p))
	# Stepping a cottage back from the river can set it down in the middle of town (one stood
	# inside the Mill). Those are left out here, after the dice are thrown, so that every
	# other cottage and all that is scattered after them stays where it was.
	homes = homes.filter(func(h: Transform3D) -> bool:
		return Vector2(h.origin.x + 13.0, h.origin.z + 42.0).length() > 22.0 and roads.near(h.origin.x, h.origin.z) > 4.5 and not Riverside.clears(self, h.origin.x, h.origin.z, 4.0))
	_scatter(walls.commit(), homes, _valley_mat(Color(0.82, 0.72, 0.56)))
	_scatter(roofs.commit(), homes, _valley_mat(Color(0.50, 0.22, 0.13)))
	_windows = StandardMaterial3D.new()
	_windows.albedo_color = Color(0.9, 0.7, 0.4)
	_windows.emission_enabled = true
	_windows.emission = Color(1.0, 0.65, 0.25)
	_scatter(win.commit(), homes, _windows)


## Grass, corn and wildflowers on the ground about the glasshouse.
func _build_meadow() -> void:
	var die := RandomNumberGenerator.new()
	die.seed = 1888
	var town_at := Hollowmere.center()
	var lane: Array = [Vector2(0, 7), Vector2(1, 12), Vector2(4, 19), Vector2(7, 25)]
	var tufts: Array = []
	var blooms: Array = []
	var tries := 0
	while tufts.size() < MEADOW_TUFTS and tries < MEADOW_TUFTS * 3:
		tries += 1
		var a := die.randf() * TAU
		var d := 17.6 + 44.0 * pow(die.randf(), 1.6)
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		if absf(p.x - _river_x(p.z)) < 3.9 or p.distance_to(town_at) < 25.0 or _near_hill(p) or _wayside_near(p, 3.2):
			continue
		var q := Vector2(p.x - town_at.x, p.z - town_at.z)
		var on_lane := false
		for i in lane.size() - 1:
			on_lane = on_lane or Geometry2D.get_closest_point_to_segment(q, lane[i], lane[i + 1]).distance_to(q) < 1.7
		if on_lane or roads.near(p.x, p.z) < 1.9:
			continue
		p.y = height(p.x, p.z) - 0.02
		var s := die.randf_range(0.75, 1.35)
		var xf := Transform3D(Basis(Vector3.UP, die.randf() * TAU) * Basis.from_scale(Vector3(s, s * die.randf_range(0.8, 1.3), s)), p)
		tufts.append(xf)
		if die.randf() < 0.16:
			blooms.append(Transform3D(Basis(Vector3.UP, die.randf() * TAU) * Basis.from_scale(Vector3.ONE * die.randf_range(0.8, 1.5)), p + Vector3(die.randf_range(-0.2, 0.2), 0, die.randf_range(-0.2, 0.2))))
	# Nothing grows through the riverside's paving and floors. (Taken out after the dice are thrown.)
	tufts = tufts.filter(func(t: Transform3D) -> bool: return not Riverside.paved(self, t.origin.x, t.origin.z))
	blooms = blooms.filter(func(t: Transform3D) -> bool: return not Riverside.paved(self, t.origin.x, t.origin.z))
	for flower: bool in [false, true]:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/meadow.gdshader")
		mat.set_shader_parameter("is_flower", flower)
		_valley.append(mat)
		_scatter(Flora.flower(die) if flower else Flora.tuft(die), blooms if flower else tufts, mat)
		_meadow.append(get_child(get_child_count() - 1))
	grass_quality = grass_quality


func set_glass_tint(c: Color) -> void:
	glasshouse.glass("tint", c)


func _near_hill(p: Vector3) -> bool:
	var d := Vector2(p.x, p.z).length()
	var da := absf(wrapf(atan2(p.z, p.x) - HILL_A, -PI, PI))
	return d < 38.0 and da < HILL_HALF_A + 0.25


func _scatter(mesh: Mesh, at: Array, mat: Material) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


# --- Particles ---------------------------------------------------------------------

func _dot_mat(additive: bool) -> StandardMaterial3D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.3, Color(1, 1, 1, 0.6))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = tex
	return m


func _build_particles() -> void:
	_motes = GPUParticles3D.new()
	_motes.amount = 340             # the most, at High particle density
	_motes.lifetime = 16.0
	_motes.preprocess = 16.0
	_motes.visibility_aabb = AABB(Vector3(-11, 0, -11), Vector3(22, 13, 22))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(9, 5.5, 9)
	pm.gravity = Vector3(0, -0.012, 0)
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.14
	pm.spread = 180
	pm.scale_min = 0.4
	pm.scale_max = 1.3
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.25
	pm.turbulence_noise_scale = 4.0
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.2, Color.WHITE)
	fade.add_point(0.8, Color.WHITE)
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	pm.color_ramp = ramp
	_motes.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	q.material = _dot_mat(true)
	_motes.draw_pass_1 = q
	_motes.position.y = 6.0
	add_child(_motes)

	# Winter snow: big soft flakes drifting down outside the glass, over the hillside and
	# the valley, swaying as they fall.
	_snow = GPUParticles3D.new()
	_snow.amount = 2400
	_snow.lifetime = 24.0
	_snow.preprocess = 24.0
	_snow.emitting = false
	_snow.visibility_aabb = AABB(Vector3(-60, -40, -60), Vector3(120, 70, 120))
	var sn := ParticleProcessMaterial.new()
	sn.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	sn.emission_ring_axis = Vector3.UP
	sn.emission_ring_radius = 46.0
	sn.emission_ring_inner_radius = 16.8
	sn.emission_ring_height = 4.0
	sn.direction = Vector3(0.15, -1, 0.05)
	sn.spread = 8.0
	sn.initial_velocity_min = 0.9
	sn.initial_velocity_max = 1.5
	sn.gravity = Vector3(0.04, -0.05, 0.0)
	sn.turbulence_enabled = true
	sn.turbulence_noise_strength = 0.9
	sn.turbulence_noise_scale = 6.0
	sn.turbulence_noise_speed = Vector3(0.2, 0, 0.1)
	sn.scale_min = 0.7
	sn.scale_max = 1.6
	var sf := Gradient.new()
	sf.set_color(0, Color(1, 1, 1, 0))
	sf.set_color(1, Color(1, 1, 1, 0))
	sf.add_point(0.06, Color.WHITE)
	sf.add_point(0.9, Color.WHITE)
	var sr := GradientTexture1D.new()
	sr.gradient = sf
	sn.color_ramp = sr
	_snow.process_material = sn
	var flake := QuadMesh.new()
	flake.size = Vector2(0.22, 0.22)
	flake.material = _dot_mat(true)
	_snow.draw_pass_1 = flake
	_snow.position.y = 22.0
	add_child(_snow)
	# A lighter fall of flakes just outside the glass, close enough to see them tumble.
	_snow_near = GPUParticles3D.new()
	_snow_near.amount = 900
	_snow_near.lifetime = 14.0
	_snow_near.preprocess = 14.0
	_snow_near.emitting = false
	_snow_near.visibility_aabb = AABB(Vector3(-24, -6, -24), Vector3(48, 28, 48))
	var sn2: ParticleProcessMaterial = sn.duplicate()
	sn2.emission_ring_radius = 22.0
	sn2.emission_ring_inner_radius = 16.6
	sn2.initial_velocity_min = 0.7
	sn2.initial_velocity_max = 1.1
	_snow_near.process_material = sn2
	var sq2 := QuadMesh.new()
	sq2.size = Vector2(0.12, 0.12)
	sq2.material = _dot_mat(true)
	_snow_near.draw_pass_1 = sq2
	_snow_near.position.y = 15.0
	add_child(_snow_near)

	_petals = GPUParticles3D.new()
	_petals.amount = 46
	_petals.lifetime = 9.0
	_petals.visibility_aabb = _motes.visibility_aabb
	var pp := ParticleProcessMaterial.new()
	pp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pp.emission_box_extents = Vector3(3.4, 0.8, 3.0)
	pp.gravity = Vector3(0.05, -0.16, 0.0)
	pp.initial_velocity_max = 0.25
	pp.spread = 180
	pp.angular_velocity_min = -90
	pp.angular_velocity_max = 90
	pp.angle_max = 360
	pp.particle_flag_rotate_y = true
	pp.scale_min = 0.18
	pp.scale_max = 0.36
	pp.turbulence_enabled = true
	pp.turbulence_noise_strength = 0.6
	_petals.process_material = pp
	_petals.draw_pass_1 = Meshes.leaf()
	var lm := _flat(Color(1, 1, 1), 0.4)
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	lm.emission_enabled = true
	lm.emission_energy_multiplier = 0.4
	_petals.material_override = lm
	add_child(_petals)

	for i in 6:
		var sp := GPUParticles3D.new()
		sp.amount = 26
		sp.lifetime = 0.9
		sp.one_shot = true
		sp.explosiveness = 0.95
		sp.emitting = false
		var m := ParticleProcessMaterial.new()
		m.direction = Vector3(0, 0.7, 1)
		m.spread = 70
		m.initial_velocity_min = 0.8
		m.initial_velocity_max = 2.8
		m.gravity = Vector3(0, -4.0, 0)
		m.scale_min = 0.5
		m.scale_max = 1.6
		m.color_ramp = ramp
		m.color = Color(1.0, 0.78, 0.35)
		sp.process_material = m
		var sq := QuadMesh.new()
		sq.size = Vector2(0.055, 0.055)
		sq.material = _dot_mat(true)
		sp.draw_pass_1 = sq
		add_child(sp)
		_spark_pool.append(sp)


func sparks(at: Vector3, col := Color(1.0, 0.78, 0.35)) -> void:
	var sp := _spark_pool[_spark_i]
	_spark_i = (_spark_i + 1) % _spark_pool.size()
	sp.global_position = at + Vector3(0, 0, 0.1)
	(sp.process_material as ParticleProcessMaterial).color = col
	sp.restart()


const WIGGLE := 3.0             ## seconds an apple shakes on the branch before it drops


## An apple ripe enough to drop: it wiggles on its branch for three seconds, when it can
## already be picked, then falls.
func drop_fruit(golden: bool) -> void:
	var at := tree.canopy_point()
	var n := _mesh(_apple, _gold_mat if golden else _apple_mat, at)
	n.scale = Vector3.ONE * (1.35 if golden else 1.15)
	falling.append({"node": n, "v": Vector3(randf_range(-0.5, 0.5), 0, randf_range(0.1, 0.9)), "golden": golden, "age": 0.0, "wiggle": WIGGLE, "hang": at})


## Whether the apple is still shaking on its branch.
func wiggling(i: int) -> bool:
	return float(falling[i].get("wiggle", 0.0)) > 0.0


func catch_at(i: int, by_hand := true) -> void:
	var f: Dictionary = falling[i]
	var wig := wiggling(i)
	falling.remove_at(i)
	sparks(f.node.global_position, Color(1.0, 0.85, 0.4) if f.golden else Color(1.0, 0.6, 0.3))
	fruit_caught.emit(f.golden, f.node.global_position, by_hand, wig)
	f.node.queue_free()


## The Fruit Catcher takes a falling apple: its arm nets it and tips it in the basket.
func catcher_take(i: int) -> void:
	var f: Dictionary = falling[i]
	falling.remove_at(i)
	catcher.take(f.node, f.golden, f.v)


func _advance_fruit(dt: float) -> void:
	for i in range(falling.size() - 1, -1, -1):
		var f: Dictionary = falling[i]
		if float(f.get("wiggle", 0.0)) > 0.0:
			# Shaking on its stalk, harder as the moment comes, swinging from where it hangs.
			f.wiggle = float(f.wiggle) - dt
			var k := 1.0 - float(f.wiggle) / WIGGLE
			var amp := 0.10 + 0.30 * k
			var w := sin(_t * (16.0 + 10.0 * k)) * amp
			f.node.rotation = Vector3(w, 0.0, sin(_t * 13.0 + 1.0) * amp * 0.8)
			f.node.position = (f.hang as Vector3) + Vector3(sin(_t * 15.0) * 0.012 * (1.0 + k), 0, 0)
			continue
		f.age += dt
		f.v.y -= 5.5 * dt
		var p: Vector3 = f.node.position + f.v * dt
		var rr := Vector2(p.x, p.z).length()
		var ground := 1.2 if rr < 1.45 else 0.15
		if p.y < ground:
			if rr < 1.45:
				var away := Vector2(p.x, p.z).normalized() if rr > 0.1 else Vector2(0, 1)
				f.v.x += away.x * 0.9
				f.v.z += away.y * 0.9
			p.y = ground
			f.v.y = absf(f.v.y) * 0.42 if absf(f.v.y) > 0.5 else 0.0
			f.v.x *= 0.82
			f.v.z *= 0.82
		f.node.position = p
		f.node.rotation.x += f.v.z * dt * 5.0
		f.node.rotation.z -= f.v.x * dt * 5.0
		# An apple left lying on the floor bursts, and its Fruit is lost.
		if p.y <= ground + 0.001:
			f.floor = float(f.get("floor", 0.0)) + dt
		if float(f.get("floor", 0.0)) > floor_seconds:
			sparks(f.node.global_position, Color(1.0, 0.85, 0.4) if f.golden else Color(0.9, 0.3, 0.2))
			fruit_burst.emit(f.golden, f.node.global_position)
			f.node.queue_free()
			falling.remove_at(i)


# --- Seasons and camera --------------------------------------------------------------

func set_season(id: String, at_once := false) -> void:
	season_id = id
	if hillside:
		hillside.garden.set_season(id)
	goal = LOOKS[id]
	if at_once or look.is_empty():
		look = goal.duplicate()
		_apply_look()
	tree.fruit_goal = 1.0 if id == "autumn" else 0.0
	tree.blossom_goal = {"spring": 0.7, "summer": 1.0, "autumn": 0.25, "winter": 0.0}[id]
	if at_once:
		tree.fruit_amt = tree.fruit_goal
		tree.blossom_amt = tree.blossom_goal
	_petals.emitting = id != "winter"
	var c: Color = {"spring": Color(1.0, 0.78, 0.86), "summer": Color(1.0, 0.86, 0.90), "autumn": Color(0.95, 0.50, 0.15), "winter": Color.WHITE}[id]
	var pm: StandardMaterial3D = _petals.material_override
	pm.albedo_color = c
	pm.emission = c
	# Dust drifts as usual in winter too; the snow is what falls.
	_motes.speed_scale = 1.0
	_snow.emitting = id == "winter"
	_snow_near.emitting = id == "winter"


## The lit lamps of the Lamplit Road and the Still Hollows, for the valley's own ground.
func set_patches(lamps: PackedVector3Array, hollows: PackedVector3Array) -> void:
	for m in _valley:
		m.set_shader_parameter("lamps", lamps)
		m.set_shader_parameter("hollows", hollows)
	if town:
		town.set_patches(lamps, hollows)


func set_thaw(r: float, at_once := false) -> void:
	if thaw_hold and not at_once:
		return
	_thaw_goal = r
	if at_once:
		_thaw = r
		_thaw_real = r


## Graphics and camera options, straight from the settings.
func apply_options(o: Settings) -> void:
	var g: Dictionary = o.all.graphics
	var vp := get_viewport()
	sun.shadow_enabled = g.shadows != "off"
	var tier: int = {"off": 0, "low": 0, "medium": 1, "high": 2, "ultra": 3}[g.shadows]
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096, 8192][tier], true)
	# Every split draws the scene's shadows again, so the Low setting uses two of them.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if g.shadows == "low" else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_ULTRA][tier])
	glasshouse.glass("fine", {"off": 0, "low": 1, "high": 2}[g.glass])
	_glass_light = 1.0 if g.floor_light else 0.0
	glasshouse.shafts = g.shafts
	glasshouse.bending = g.bending
	glasshouse.mirrors = g.mirrors
	room_quality = Settings.LEVEL[g.room]
	trees_quality = Settings.LEVEL[g.trees]
	grass_quality = Settings.LEVEL[g.grass]
	land_quality = Settings.LEVEL[g.land]
	water_quality = Settings.LEVEL[g.water]
	cloud_quality = Settings.LEVEL[g.clouds]
	town.surface_quality = Settings.LEVEL[g.town]
	rain_level = Settings.LEVEL[g.rain]
	if not look.is_empty():
		_apply_look()
	vp.msaa_3d = {"msaa2": Viewport.MSAA_2X, "msaa4": Viewport.MSAA_4X}.get(g.aa, Viewport.MSAA_DISABLED)
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if g.aa == "fxaa" else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.scaling_3d_scale = g.render_scale / 100.0
	env.ssao_enabled = g.ssao
	env.glow_enabled = g.glow
	env.volumetric_fog_enabled = g.mist
	env.ssr_enabled = g.reflections != "off"
	env.ssr_max_steps = 96 if g.reflections == "fine" else 48
	env.adjustment_brightness = g.brightness / 100.0
	var many: float = {"low": 0.35, "medium": 0.7, "high": 1.0}[g.particles]
	_motes.amount_ratio = many
	_snow.amount_ratio = many
	_snow_near.amount_ratio = many
	for sp in _spark_pool:
		sp.amount_ratio = many
	_petal_share = many
	turn_speed = o.read("controls", "sensitivity") / 100.0
	invert = o.read("controls", "invert")


## A clean stage for another orchard: the main menu, a new game or a loaded one.
func settle(s: Sim) -> void:
	for f: Dictionary in falling:
		f.node.queue_free()
	falling.clear()
	catcher.reset()
	bink.come_home_now()
	show_ring("")
	at_desk = false
	hill_view = false
	roof_look = Vector3.ZERO
	town_view = false
	_sweep = 0.0
	if not drifting and _drift <= 0.0:
		dusk = 0.0
	dusk_goal = 0.0
	yaw = 0.57
	_yaw_v = 0.0
	_pitch_goal = 0.15
	_zoom_goal = 1.0
	tree.set_rings(s.s.rings, true)
	set_season(s.season(), true)
	set_thaw(MENU_THAW if drifting and menu_showcase else s.thaw_radius(), true)


## How much snow lies on the ground in this look.
func _snow_lie(l: Dictionary) -> float:
	return float(l.get("snow", 0.0)) * (1.0 - 0.5 * winter_thin)


func _apply_look() -> void:
	var l := _dusked(look)
	if mist > 0.001:
		# The fog sky: everything pales toward pearl, the far hills go, the sun is a disc behind it.
		l = l.duplicate()
		var pearl := Color(0.80, 0.83, 0.86).lerp(l.mid as Color, 0.25) * lerpf(1.0, 0.35, dusk)
		l.top = (l.top as Color).lerp(pearl * 0.92, mist * 0.85)
		l.mid = (l.mid as Color).lerp(pearl, mist * 0.8)
		l.bot = (l.bot as Color).lerp(pearl * 0.9, mist * 0.85)
		l.fog = (l.fog as Color).lerp(pearl, mist * 0.9)
		l.fog_d = float(l.fog_d) + 0.012 * mist
		l.sun_e = float(l.sun_e) * (1.0 - 0.5 * mist)
		l.amb = float(l.amb) * (1.0 + 0.25 * mist)
		l.clouds = lerpf(float(l.clouds), 1.0, mist)
	for k: String in ["top", "mid", "bot", "clouds"]:
		_sky.set_shader_parameter(k, l[k])
	_sky.set_shader_parameter("sun_col", l.sun)
	sun.light_color = l.sun
	sun.light_energy = l.sun_e
	sun_e_now = l.sun_e
	sun_col_now = l.sun
	env.ambient_light_energy = l.amb
	env.tonemap_exposure = l.exp
	env.fog_light_color = l.fog
	env.fog_density = l.fog_d
	env.volumetric_fog_albedo = l.fog
	for m in _valley:
		if not m.has_meta("fixed"):
			m.set_shader_parameter("grass", l.grass)
			m.set_shader_parameter("field", l.field)
			m.set_shader_parameter("far_col", l.far)
		m.set_shader_parameter("snow", _snow_lie(l))
	glasshouse.set_look(l, SKY_SUN)
	_floor.set_shader_parameter("frost", l.frost)
	_floor.set_shader_parameter("sun_glass", clampf(float(l.sun_e) / 1.9, 0.0, 1.0) * _glass_light)
	_lamp_mat.emission_energy_multiplier = 0.6 + l.lamp * 1.2
	for o in _lamps:
		o.light_energy = l.lamp
	tree.set_leaf_look(l.lit, l.mix)
	if hillside:
		hillside.set_lamp(float(l.lamp), dusk)
	if town:
		town.set_look(_thaw, _snow_lie(l), float(l.lamp))
	((_motes.process_material) as ParticleProcessMaterial).color = l.mote


## Evening over a look: the sky deepens to violet and blue, the sun sinks and warms,
## and every lantern brightens.
func _dusked(l: Dictionary) -> Dictionary:
	if dusk <= 0.001:
		return l
	var d := dusk
	var o := l.duplicate()
	o.top = (l.top as Color).lerp(Color(0.025, 0.04, 0.12), d)
	o.mid = (l.mid as Color).lerp(Color(0.34, 0.20, 0.32), d * 0.92)
	o.bot = (l.bot as Color).lerp(Color(0.05, 0.05, 0.09), d)
	# Low gold at first, then the cool blue of moonlight.
	o.sun = (l.sun as Color).lerp(Color(1.0, 0.52, 0.30), minf(1.0, d * 1.6)).lerp(Color(0.55, 0.65, 1.0), smoothstep(0.55, 1.0, d))
	o.sun_e = float(l.sun_e) * (1.0 - 0.9 * d)
	# Snow gives the night its own light back, so a winter night keeps more in its corners.
	var snowlight := float(l.get("snow", 0.0))
	o.amb = float(l.amb) * (1.0 - (0.68 - 0.30 * snowlight) * d)
	o.exp = float(l.exp) * (1.0 + (0.05 + 0.07 * snowlight) * d)
	o.heart = float(l.heart) * (1.0 + 0.6 * d)
	o.fog = (l.fog as Color).lerp(Color(0.14, 0.13, 0.24), d)
	o.lamp = float(l.lamp) + 2.4 * d
	o.clouds = lerpf(float(l.clouds), 0.5, d)
	return o


func advance(dt: float) -> void:
	_t += dt
	if intro:
		pass    # the hour is the intro's to set
	elif drifting:
		# Sunset at first sight, lantern-lit evening on the far side, and round again.
		orbit = wrapf(orbit + dt * TAU / ORBIT_SECONDS, 0.0, TAU)
		dusk = 0.58 - 0.24 * cos(orbit - ORBIT_FROM)
	else:
		dusk = move_toward(dusk, dusk_goal if photo else maxf(dusk_goal, dusk_season), dt * 0.25)
	if absf(dusk - _dusk_shown) > 0.004 and not look.is_empty():
		_dusk_shown = dusk
		_apply_look()
	if look != goal and not goal.is_empty():
		var k := 1.0 - exp(-dt * 1.1)
		var done := true
		for id: String in goal:
			look[id] = lerp(look[id], goal[id], k)
			if goal[id] is float and absf(look[id] - goal[id]) > 0.002:
				done = false
		if done:
			look = goal.duplicate()
		_apply_look()
	if _thaw_real > 0.0:
		_thaw = _thaw_real          # (the Long Night only shows it smaller; see below)
	if _sweep > 0.0:
		# A Thaw Ring opening: the colour runs out across the valley while the camera watches.
		_sweep -= dt
		if _sweep < 6.4:
			_thaw = move_toward(_thaw, _thaw_goal, dt * _sweep_rate)
	else:
		_thaw = move_toward(_thaw, _thaw_goal, dt * maxf(0.4, absf(_thaw_goal - _thaw) * 0.5))
	_thaw_real = _thaw
	if stillness > 0.0:
		_thaw = lerpf(_thaw, minf(_thaw, NightLook.STILL_R), stillness)
	town.set_look(_thaw, _snow_lie(look), _dusked(look).get("lamp", 1.0) if not look.is_empty() else 1.0)
	town.advance(dt, _town > 0.01 or photo or _sweep > 0.0 or drifting or intro)
	_flow += dt * intro_flow * (1.0 - look.get("snow", 0.0) * 0.7)
	if hillside:
		hillside.garden.set_thaw(_thaw)
	riverside.advance(dt, _dusked(look).get("lamp", 1.0) if not look.is_empty() else 1.0)
	var river_ice := riverside.water()
	for m in _valley:
		m.set_shader_parameter("thaw", _thaw)
		m.set_shader_parameter("flow", _flow)
		m.set_shader_parameter("river_ice", river_ice)
	_windows.emission_energy_multiplier = smoothstep(34.0, 48.0, _thaw) * (0.7 + look.get("lamp", 1.0))
	tree.season_life = lerpf(1.0, 0.45, look.get("snow", 0.0))
	tree.advance(dt, _t)
	glasshouse.advance(dt, _t, tree.season_life)
	heart.light_energy = look.get("heart", 2.0) * (1.0 + 0.12 * sin(_t * 2.0))
	core_mat.emission_energy_multiplier = 2.6 + 0.8 * sin(_t * 2.0)
	_hatch_light.light_energy = 0.5 + 0.25 * maxf(0.0, sin(_t * TAU * 0.5))
	_petals.position = tree.fork + Vector3(0, 2.6 * tree.size() * tree.big, 0)
	_petals.amount_ratio = clampf(tree.size() * 1.2 - 0.3, 0.0, 1.0) * _petal_share
	_advance_fruit(dt)
	catcher.advance(dt)
	hillside.advance(dt)
	storm_cart.advance(dt, hillside._lamp)
	coil.advance(dt)
	twins.advance(dt)
	river_stage.advance(dt)
	night_stage.advance(dt)
	hillside.sway(dt)
	_advance_cam(dt)
	bink.advance(dt, cam.global_position)


## Looks out over the valley for a few seconds while a Thaw Ring opens from `from`.
func sweep(from: float) -> void:
	if photo or drifting:
		return
	_thaw = minf(_thaw, from)
	_thaw_real = _thaw
	_sweep = 8.0
	_sweep_rate = maxf(1.0, absf(_thaw_goal - _thaw) / 5.0)


func sweeping() -> bool:
	return _sweep > 0.0


func drag(rel: Vector2) -> void:
	if town_view:
		_town_yaw_goal -= rel.x * 0.004 * turn_speed
		_town_pitch_goal = clampf(_town_pitch_goal + rel.y * 0.003 * turn_speed * (-1.0 if invert else 1.0), 0.34, 1.2)
		return
	if hill_view:
		# Out over the hillside: turn round the terraces and tilt, within the view of them.
		_hill_yaw_goal = clampf(_hill_yaw_goal - rel.x * 0.004 * turn_speed, -1.25, 1.25)
		_hill_pitch_goal = clampf(_hill_pitch_goal + rel.y * 0.003 * turn_speed * (-1.0 if invert else 1.0), 0.22, 1.15)
		return
	_facing = false   # the Keeper's own hand always wins
	_yaw_v = -rel.x * 0.0035 * turn_speed
	yaw += _yaw_v
	_pitch_goal = clampf(_pitch_goal + rel.y * 0.003 * turn_speed * (-1.0 if invert else 1.0), -0.10, 0.85)


func zoom_by(f: float) -> void:
	if town_view:
		_town_dist_goal = clampf(_town_dist_goal * f, 13.0, 46.0)
		return
	if hill_view:
		_hill_dist_goal = clampf(_hill_dist_goal * f, 8.0, 34.0)
		return
	_zoom_goal = clampf(_zoom_goal * f, 0.55, 1.45)


## Turns the Spyglass View to a place in the valley (the Lamplit Road, a Hollow, a Valley
## Day's doings), from far enough back to take in `reach` meters round it. With no place,
## back to the town square.
func town_look(at := Vector3.INF, reach := 0.0) -> void:
	_town_focus_goal = at
	if at.is_finite():
		_town_dist_goal = clampf(reach * 2.1 + 9.0, 13.0, 46.0)
		# Stand beyond the place, looking back up the valley toward the glasshouse: from the
		# glasshouse's own side the camera would end up inside the dome for anything near it.
		var home := Vector3(13, 0, 42).normalized()
		var out := Vector3(at.x, 0.0, at.z)
		if out.length() > 1.0:
			var a := home.signed_angle_to(out.normalized(), Vector3.UP) + 0.45
			_town_yaw_goal = town_yaw + angle_difference(town_yaw, a)
		_town_pitch_goal = clampf(_town_pitch_goal, 0.42, 0.75)
	else:
		_town_dist_goal = 30.0


## How far the camera has left the tree, for the hillside, the desk, the Spyglass View or a Thaw Ring sweep: 0 at the tree, 1 away.
func away() -> float:
	return maxf(maxf(_hill, _desk), maxf(_town, _sweep_k))


## Slides the view sideways and up or down (in the valley: over the ground), as far as the
## place allows. rel is the mouse's move in pixels; the view follows the hand, as if the
## scene were being dragged.
func pan(rel: Vector2) -> void:
	if drifting or photo:
		return
	var b := cam.global_basis
	var outside := town_view or hill_view
	var k := (town_dist if town_view else (hill_dist if hill_view else 9.0)) * 0.0016
	var fwd := Vector3(-b.z.x, 0.0, -b.z.z).normalized()
	_pan_goal += (-b.x * rel.x + (fwd if outside else Vector3.UP) * rel.y) * k
	var flat := Vector2(_pan_goal.x, _pan_goal.z).limit_length(26.0 if outside else 3.2)
	_pan_goal = Vector3(flat.x, 0.0 if outside else clampf(_pan_goal.y, -2.2, 4.0), flat.y)


## Lets the view go back to where it belongs.
func pan_home() -> void:
	_pan_goal = Vector3.ZERO


func panned() -> bool:
	return _pan_goal != Vector3.ZERO


## Brings the view round the tree until a place on the glasshouse floor or wall is in sight,
## for something Bink is pointing at. It looks from the far side, a little off the trunk.
func face(at: Vector3) -> void:
	pan_home()
	var across := atan2(-at.x, -at.z)
	var a := across + 0.5
	var b := across - 0.5
	_yaw_to = a if absf(angle_difference(yaw, a)) <= absf(angle_difference(yaw, b)) else b
	_facing = true
	_pitch_goal = clampf(_pitch_goal, 0.12, 0.4)
	_zoom_goal = maxf(_zoom_goal, 1.0)


## Draws the view back and levels it until the whole tree is in sight.
func frame_tree() -> void:
	_pitch_goal = clampf(_pitch_goal, 0.05, 0.45)
	_zoom_goal = maxf(_zoom_goal, 1.2)


func face_done() -> void:
	_facing = false


## Straight across the glasshouse from Hollowmere, as an angle for the camera.
static func menu_side() -> float:
	return atan2(13.0, 42.0)


## The plain view of the room: not at the Ledger, out on the hill, in town, in a photograph
## or behind the menu.
func plain_view() -> bool:
	return not (at_desk or hill_view or town_view or photo or drifting or _sweep > 0.0 or _drift > 0.0)


func _advance_cam(dt: float) -> void:
	if intro:
		_drift = 0.0
		cam.h_offset = 0.0
		cam.fov = intro_fov
		cam.look_at_from_position(intro_at, intro_look)
		return
	_size = lerpf(_size, tree.size(), 1.0 - exp(-dt * 0.9))
	# The camera turns only when the player turns it: no glide after a drag, no sway.
	_yaw_v = 0.0
	if _facing:
		yaw = lerp_angle(yaw, _yaw_to, 1.0 - exp(-dt * 4.0))
		if absf(angle_difference(yaw, _yaw_to)) < 0.004:
			_facing = false
	pitch = lerpf(pitch, _pitch_goal, 1.0 - exp(-dt * 8.0))
	zoom = lerpf(zoom, _zoom_goal, 1.0 - exp(-dt * 6.0))
	# The great tree (past Ring 50) is looked at higher up and through a wider lens, since the
	# glass keeps the camera from standing further back.
	_tall = lerpf(_tall, tree.tall(), 1.0 - exp(-dt * 0.9))
	var target := Vector3(0, lerpf(2.45, 4.75, _size), 0)
	var dist := lerpf(7.4, 14.6, _size) * zoom
	dist = minf(dist, 15.2)
	var y := yaw
	var p := pitch
	var pos := target + Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p)) * dist
	pos.y = maxf(pos.y, 0.7)
	# The camera stays down among the lanterns and looks up into the great tree.
	target.y += 3.5 * _tall
	_drift = move_toward(_drift, 1.0 if drifting else 0.0, dt * 0.7)
	if _drift > 0.0:
		# Round the glasshouse from outside, the dome off to the right of the menu. Going in
		# and out it swings on the same circle, so it never passes through the tree.
		var k := smoothstep(0.0, 1.0, _drift)
		var a := orbit + World.menu_side()
		var far := ORBIT_FAR + 2.0 * sin(orbit * 2.0)
		var up := 10.5 + 4.5 * cos(orbit - ORBIT_FROM)   # high enough at first to see the town past the floor
		# Up and over the Great Tree on the hillside, so it stands below the glass, not across it.
		var hill := wrapf(a - atan2(cos(HILL_A), sin(HILL_A)), -PI, PI)
		up += 9.0 * exp(-hill * hill / 0.32)
		var ground := height(sin(a) * far, cos(a) * far) + 9.0
		up = 0.5 * (up + ground + sqrt((up - ground) * (up - ground) + 4.0))   # over the treetops, with no jolt
		var az := lerp_angle(y, a, k)
		var out := lerpf(Vector2(pos.x, pos.z).length(), far, k)
		pos = Vector3(sin(az) * out, lerpf(pos.y, up, k), cos(az) * out)
		target = target.lerp(Vector3(0, 5.6, 0), k)
		cam.h_offset = -7.6 * k
		_sky.set_shader_parameter("stars", smoothstep(0.50, 0.80, dusk) * k)
	elif cam.h_offset != 0.0:
		_sky.set_shader_parameter("stars", 0.0)
		cam.h_offset = 0.0
	_desk = move_toward(_desk, 1.0 if at_desk else 0.0, dt * 0.8)
	var d := smoothstep(0.0, 1.0, _desk)
	if d > 0.0:
		pos = pos.lerp(Vector3(-6.0, 3.3, -3.4), d)
		target = target.lerp(Vector3(-7.4, 1.5, -6.6), d)
	_hill = move_toward(_hill, 1.0 if hill_view else 0.0, dt * 0.55)
	var hk := smoothstep(0.0, 1.0, _hill)
	if hk > 0.0:
		# The Orchard view: out past the glass, over the terraces, turning a little with a drag.
		var hd := hill_dir()
		var side := Vector3(-hd.z, 0, hd.x)
		hill_yaw = lerpf(hill_yaw, _hill_yaw_goal, 1.0 - exp(-dt * 8.0))
		hill_pitch = lerpf(hill_pitch, _hill_pitch_goal, 1.0 - exp(-dt * 8.0))
		hill_dist = lerpf(hill_dist, _hill_dist_goal, 1.0 - exp(-dt * 6.0))
		var look_at := hd * 25.0 + Vector3(0, -3.6, 0)
		var az := 0.519 + hill_yaw
		var way := hd * cos(az) + side * sin(az)
		# An open menu covers the right of the screen: the view steps aside and back a little,
		# so all nine plots sit in what is left and no tree stands behind the menu.
		_aside = lerpf(_aside, hill_aside, 1.0 - exp(-dt * 5.0))
		var back := maxf(1.0, HILL_SPAN / (1.0 - _aside))
		var from := look_at + (way * cos(hill_pitch) + Vector3(0, sin(hill_pitch), 0)) * hill_dist * back
		from.y = maxf(from.y, height(from.x, from.z) + 1.2)
		pos = pos.lerp(from, hk)
		target = target.lerp(look_at, hk)
		var vp := get_viewport().get_visible_rect().size
		var half_w := tan(deg_to_rad(cam.fov) * 0.5) * (vp.x / maxf(vp.y, 1.0)) * pos.distance_to(target)
		cam.h_offset = (_aside + HILL_LEAN * smoothstep(0.0, 0.1, _aside)) * half_w * hk
	_town = move_toward(_town, 1.0 if town_view else 0.0, dt * 0.5)
	var tk := smoothstep(0.0, 1.0, _town)
	var square := Hollowmere.center() + Vector3(0, TOWN_Y + 2.2, 0)
	if not town_view and _town <= 0.0:
		_town_focus_goal = Vector3.INF
		_town_focus = square
	if not _town_focus.is_finite():
		_town_focus = square
	_town_focus = _town_focus.lerp(_town_focus_goal if _town_focus_goal.is_finite() else square, 1.0 - exp(-dt * 3.0))
	var tc := _town_focus
	var home := Vector3(13, 0, 42).normalized()
	if tk > 0.0:
		# The Spyglass View: down in Hollowmere, turning all the way round the square.
		town_yaw = lerpf(town_yaw, _town_yaw_goal, 1.0 - exp(-dt * 8.0))
		town_pitch = lerpf(town_pitch, _town_pitch_goal, 1.0 - exp(-dt * 8.0))
		town_dist = lerpf(town_dist, _town_dist_goal, 1.0 - exp(-dt * 6.0))
		var way := home.rotated(Vector3.UP, town_yaw)
		var from := tc + (way * cos(town_pitch) + Vector3(0, sin(town_pitch), 0)) * town_dist
		from.y = maxf(from.y, height(from.x, from.z) + 1.2)
		# Rise over the glass on the way out rather than through it.
		var arc := sin(tk * PI) * 9.0
		pos = pos.lerp(from, tk) + Vector3(0, arc, 0)
		target = target.lerp(tc, tk)
	_sweep_k = move_toward(_sweep_k, 1.0 if _sweep > 0.8 else 0.0, dt * 0.8)
	if _sweep_k > 0.0 and tk < 1.0:
		var sk := smoothstep(0.0, 1.0, _sweep_k)
		pos = pos.lerp(home * 20.0 + Vector3(0, 27.0, 0), sk)
		target = target.lerp(square * Vector3(0.6, 1.0, 0.6), sk)
	# The keeper's own pan (right button held): the whole view slides, and goes home when
	# the view changes.
	var view := 2 if town_view else (1 if hill_view else 0)
	if view != _pan_view or drifting:
		_pan_view = view
		_pan_goal = Vector3.ZERO
	_pan = _pan.lerp(_pan_goal, 1.0 - exp(-dt * 10.0))
	pos += _pan
	target += _pan
	if view == 0 and _pan != Vector3.ZERO:
		pos.y = maxf(pos.y, 0.5)
	if _tall > 0.001 and not photo and close_up == Vector3.ZERO:
		cam.fov = lerpf(42.0, 56.0, _tall * (1.0 - hk) * (1.0 - tk) * (1.0 - smoothstep(0.0, 1.0, _drift)) * (1.0 - smoothstep(0.0, 1.0, _sweep_k)) * (1.0 - smoothstep(0.0, 1.0, _desk)))
	# A look up at the roof: the camera stays where it is, turns up to the place and draws it near.
	# The same turn serves the twins at their handcart while one of their scenes is spoken.
	# and Hesk at his landing and Wren in the Archive while theirs are.
	var stage_look := twins.look if twins.look != Vector3.ZERO else (river_stage.look if river_stage.look != Vector3.ZERO else night_stage.look)
	var stage_from := twins.look_from if twins.look != Vector3.ZERO else (river_stage.look_from if river_stage.look != Vector3.ZERO else night_stage.look_from)
	var look_at_it := roof_look if roof_look != Vector3.ZERO else stage_look
	if look_at_it != Vector3.ZERO:
		if _roof_k <= 0.0:
			_roof_fov = cam.fov
		_roof_at = look_at_it
		_roof_wide = 3.4 if roof_look != Vector3.ZERO else (2.05 if twins.look != Vector3.ZERO else (river_stage.wide if river_stage.look != Vector3.ZERO else night_stage.wide))
	_roof_k = move_toward(_roof_k, 1.0 if look_at_it != Vector3.ZERO else 0.0, dt / 0.9)
	if _roof_k > 0.0:
		var rk := smoothstep(0.0, 1.0, _roof_k)
		target = target.lerp(_roof_at, rk)
		if roof_look == Vector3.ZERO and stage_look != Vector3.ZERO:
			_roof_from = stage_from
		elif roof_look != Vector3.ZERO:
			_roof_from = Vector3.ZERO
		if _roof_from != Vector3.ZERO:
			pos = pos.lerp(_roof_from, rk)      # for the twins the camera walks down to them
		# Near enough that what stands there fills near half the height of the view.
		var near := rad_to_deg(2.0 * atan(_roof_wide / maxf(1.0, pos.distance_to(_roof_at))))
		cam.fov = lerpf(_roof_fov, clampf(near, 6.0, _roof_fov), rk)
	if photo:
		target = photo_target
		pos = target + Vector3(sin(photo_yaw) * cos(photo_pitch), sin(photo_pitch), cos(photo_yaw) * cos(photo_pitch)) * photo_dist
		pos.y = maxf(pos.y, height(pos.x, pos.z) + 0.35)
		if photo_from != Vector3.ZERO:
			pos = photo_from          # a picture from an exact place (the Archive's reading room lies under the ground)
	elif close_up != Vector3.ZERO and follow:
		# Screenshots: a close look at someone out on the hill.
		var fb: Node3D = follow.get("_body")
		target = follow.global_position + Vector3(0, 1.2, 0)
		pos = target + (fb.global_basis.orthonormalized() * close_up if fb else close_up)
	elif close_up != Vector3.ZERO:
		target = bink.global_position + Vector3(0, 0.05, 0)
		pos = target + (close_up if Game.args.has("spot") else bink.global_basis * close_up)  # --spot: seen from the room
	cam.position = pos
	cam.look_at(target)


## The Camera Obscura starts where the camera is now, looking at what it looks at.
func photo_from_cam() -> void:
	var fwd := -cam.global_basis.z
	photo_dist = clampf(cam.global_position.y / maxf(0.15, -fwd.y), 4.0, 22.0) if fwd.y < -0.05 else 12.0
	photo_target = cam.global_position + fwd * photo_dist
	var back := -fwd
	photo_yaw = atan2(back.x, back.z)
	photo_pitch = asin(clampf(back.y, -1.0, 1.0))


func photo_turn(rel: Vector2) -> void:
	photo_yaw -= rel.x * 0.005
	photo_pitch = clampf(photo_pitch + rel.y * 0.004, -0.25, 1.45)


func photo_slide(rel: Vector2) -> void:
	var k := photo_dist * 0.0016
	var right := cam.global_basis.x
	var fwd := Vector3(-sin(photo_yaw), 0, -cos(photo_yaw))
	photo_target += (-right * rel.x + fwd * rel.y) * k
	photo_target.y = clampf(photo_target.y, -8.0, 14.0)
	var flat := Vector2(photo_target.x, photo_target.z)
	if flat.length() > 60.0:
		flat = flat.normalized() * 60.0
		photo_target.x = flat.x
		photo_target.z = flat.y


func photo_zoom(f: float) -> void:
	photo_dist = clampf(photo_dist * f, 1.6, 48.0)


func snap_cam() -> void:
	_size = tree.size()
	_tall = tree.tall()
	_advance_cam(0.0)


## Where the ferryman stands at the landing, the step before the Archive's door, and the
## middle of the footbridge: for staging and for Bink's rings. More places, and the Archive's
## reading room, come from stage_spots().
func landing_pos() -> Vector3:
	return riverside.hesk_spot().origin

func archive_pos() -> Vector3:
	return riverside.archive_door()

func footbridge_pos() -> Vector3:
	return riverside.bridge_mid()

## Named places at "landing", "archive" (the reading room) and "archive_outside": see Riverside.spots.
func stage_spots(place: String) -> Dictionary:
	return riverside.spots(place)


## Where Bell's coil stands, for a Lesson's ring and for clicks.
func coil_pos() -> Vector3:
	return coil.crown() - Vector3(0, 0.5 * coil.crown_radius(), 0)


func show_ring(id: String) -> void:
	if id == "coil" and coil.visible:
		# The gold ring lies round the coil's crown ring, flat as the ring is.
		ring.visible = true
		ring.position = to_local(coil.crown())
		ring.basis = Basis.from_scale(Vector3.ONE * coil.crown_radius())
		return
	if id == "" or not tree.limbs.has(id) and id != "trunk":
		ring.visible = false
		return
	ring.visible = true
	ring.position = tree.gear_pos(id)
	var n: Vector3 = ClockTree.FRONT if id == "trunk" else tree.limbs[id].gear_side
	ring.basis = Basis(Quaternion(Vector3.UP, n)) * Basis.from_scale(Vector3.ONE * tree.gear_radius(id))
