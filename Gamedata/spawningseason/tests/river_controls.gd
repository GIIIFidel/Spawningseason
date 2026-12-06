extends SceneTree

# Run with godot --headless --script res://tests/river_controls.gd
var failures := 0

func _initialize():
	run.call_deferred()

func key(code: Key, down: bool):
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	if code in [KEY_SHIFT, KEY_CTRL]:
		event.location = KEY_LOCATION_LEFT
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code: Key):
	key(code, true)
	key(code, false)

func check(value: bool, description: String):
	if not value:
		failures += 1
		push_error(description)

func advance(river, frames: int):
	for i in frames:
		river._physics_process(1.0/60.0)

func run():
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	app.begin()
	var r = app.river
	r.set_physics_process(false)
	key(KEY_Q, true)
	advance(r,36)
	key(KEY_Q,false)
	check(is_equal_approx(r.fish.rotation.y,PI/2),"Q turns left by 90 degrees")
	check((r.camera.position-r.fish.position).dot(r.fish.basis.z)>0,"camera follows turn")
	for binding in [[KEY_W,Vector2.LEFT],[KEY_S,Vector2.RIGHT],[KEY_A,Vector2.DOWN],[KEY_D,Vector2.UP]]:
		key(binding[0],true)
		check(r.direction().is_equal_approx(binding[1]),"relative movement: "+OS.get_keycode_string(binding[0]))
		advance(r,4)
		check(is_equal_approx(r.fish.rotation.y,PI/2),"movement must preserve yaw")
		key(binding[0],false)
	key(KEY_W,true)
	key(KEY_E,true)
	key(KEY_CTRL,true)
	advance(r,36)
	key(KEY_E,false)
	key(KEY_W,false)
	advance(r,60)
	key(KEY_CTRL,false)
	check(absf(r.fish.rotation.y)<0.001,"E turns while swimming and diving")
	check(r.fish.position.y>=r.bed.height(r.fish.position.x,r.fish.position.z)+0.44,"bed clearance")
	check(r.camera.project_ray_normal(Vector2(root.size.x/2,0)).y<0,"surface outside deep view")
	r.larva.position = r.fish.position+Vector3(0,0,-1)
	r.cooldown = 0
	r.fish.rotation.y = PI/2
	key(KEY_D,true)
	tap(KEY_SPACE)
	key(KEY_D,false)
	check(r.feedback=="Fluchtstoß" and r.burst_direction.is_equal_approx(Vector2.UP),"escape burst uses rotated strafe direction")
	tap(KEY_SPACE)
	check(not r.jumping,"deep jump blocked")
	key(KEY_SHIFT,true)
	advance(r,145)
	key(KEY_SHIFT,false)
	r.stamina = r.stamina_capacity()
	tap(KEY_SPACE)
	tap(KEY_SPACE)
	check(r.jumping,"surface double tap")
	tap(KEY_ESCAPE)
	var frozen: Vector3 = r.fish.position
	advance(r,10)
	check(app.page=="pause" and r.fish.position==frozen,"escape freezes jump")
	tap(KEY_ESCAPE)
	check(app.page=="game" and r.active,"escape resumes")
	for button in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		for i in 32:
			var wheel := InputEventMouseButton.new()
			wheel.button_index = button
			wheel.pressed = true
			root.push_input(wheel)
		check(is_equal_approx(r.zoom,r.setting("zoom_max" if button==MOUSE_BUTTON_WHEEL_UP else "zoom_min")),"zoom limit")
	print("Chapter 7 control failures: ",failures)
	quit(1 if failures else 0)
