class_name CastViewer
extends Control
## The developer menu's cast viewer (dev code 2026cast, 0.0.1.13): the eight 3D models, one
## at a time, on a plain stand. Drag to turn, scroll to zoom. A model is only loaded when
## its name is pressed, and freed when another is chosen or the viewer closes, so the game's
## start and memory are the same as without it.

const CAST := [["Ottilie", "cast/ottilie"], ["Wren", "cast/wren"], ["Bell", "cast/bell"], ["Bram", "cast/bram"],
	["Hesk", "cast/hesk"], ["Marrow", "marrow"], ["The Warden", "cast/warden"], ["Bink", "bink"]]

var shown := ""               ## the name of the model on the stand
var _kit: UiKit
var _view: SubViewport
var _stand: Node3D
var _model: Node3D
var _cam: Camera3D
var _yaw := 0.35
var _pitch := 0.12
var _dist := 2.6
var _mid := 0.5               ## the height the camera looks at
var _drag := false
var _names: Array[Button] = []


func _init(kit: UiKit, back: Callable) -> void:
	_kit = kit
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.05, 0.04)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var hold := SubViewportContainer.new()
	hold.stretch = true
	hold.set_anchors_preset(Control.PRESET_FULL_RECT)
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hold)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	hold.add_child(_view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.20, 0.17, 0.15)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1.0, 0.95, 0.88)
	env.environment.ambient_light_energy = 0.42
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_view.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.65, 0.55, 0)
	sun.light_energy = 0.62
	sun.shadow_enabled = true
	_view.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation = Vector3(-0.2, -2.2, 0)
	fill.light_energy = 0.2
	_view.add_child(fill)
	_stand = Node3D.new()
	_view.add_child(_stand)
	var disc := MeshInstance3D.new()
	var round_mesh := CylinderMesh.new()
	round_mesh.top_radius = 0.62
	round_mesh.bottom_radius = 0.66
	round_mesh.height = 0.04
	round_mesh.radial_segments = 48
	disc.mesh = round_mesh
	disc.position.y = -0.02
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.30, 0.20, 0.12)
	wood.roughness = 0.7
	disc.material_override = wood
	_stand.add_child(disc)
	_cam = Camera3D.new()
	_cam.fov = 30.0
	_view.add_child(_cam)
	# The names along the top, and the way back.
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 16)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(bar)
	for c: Array in CAST:
		var b := kit.button(c[0], show_model.bind(c[0]))
		b.focus_mode = Control.FOCUS_ALL
		b.toggle_mode = true
		bar.add_child(b)
		_names.append(b)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 16)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	var hint := kit.label("Drag to turn. Scroll to zoom.", 17, UiKit.CREAM)
	foot.add_child(hint)
	var out := kit.button("Back", back)
	out.focus_mode = Control.FOCUS_ALL
	foot.add_child(out)
	add_child(foot)
	# Placed once it has its children, so it sits its own height above the bottom edge.
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 16)
	_aim()


## Puts one model on the stand, in place of whichever was there.
func show_model(who: String) -> void:
	if _model:
		_stand.remove_child(_model)
		_model.free()
		_model = null
	shown = ""
	for i in CAST.size():
		_names[i].set_pressed_no_signal(CAST[i][0] == who)
		if CAST[i][0] != who:
			continue
		if CAST[i][1] == "bink":
			# Her eyes, mouth and collar gears are built by her own script, so she is shown
			# as the game shows her, breathing and blinking.
			_model = BinkBody.new()
		else:
			var scene: PackedScene = load("res://art/models/%s.glb" % CAST[i][1])
			if scene == null:
				return
			_model = scene.instantiate()
		_stand.add_child(_model)
		if _model is BinkBody:
			(_model as BinkBody).on_stand()
		shown = who
	if _model == null:
		return
	# Stand it on the disc, centred, whatever space the file was made in.
	var box := AABB()
	var first := true
	for m: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	_model.position -= Vector3(box.get_center().x, box.position.y, box.get_center().z)
	_mid = box.size.y * 0.5
	_dist = clampf(maxf(box.size.y, box.size.x) * 2.6, 1.0, 6.0)
	_yaw = 0.35
	_pitch = 0.12
	_aim()


func _process(dt: float) -> void:
	if _model is BinkBody:
		(_model as BinkBody)._mood_and_parts(minf(dt, 0.05), 0.0)


func triangles() -> int:
	var n := 0
	if _model:
		for m: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
			if not m.mesh is ArrayMesh:
				continue
			for s in m.mesh.get_surface_count():
				n += m.mesh.surface_get_array_index_len(s) / 3
	return n


func _aim() -> void:
	var at := Vector3(0, _mid, 0)
	var from := at + Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch)) * _dist
	_cam.look_at_from_position(from, at)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			_drag = e.pressed
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_dist = maxf(0.35, _dist * 0.9)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_dist = minf(8.0, _dist * 1.1)
		_aim()
	elif e is InputEventMouseMotion and _drag:
		_yaw -= e.relative.x * 0.008
		_pitch = clampf(_pitch + e.relative.y * 0.006, -0.3, 1.2)
		_aim()
