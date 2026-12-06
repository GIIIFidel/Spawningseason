extends Node3D

signal ended(won: bool)
const DAY = preload("res://river_art/level-draft-day.jpg")
const NIGHT = preload("res://river_art/level-draft-night.jpg")
var fish := Node3D.new()
var larva := Node3D.new()
var camera := Camera3D.new()
var glow := DirectionalLight3D.new()
const Bed = preload("res://riverbed.gd")
var bed := Bed.new()
var stamina := 100.0
var stress := 0.0
var zoom := 1.0
var burst_left := 0.0
var tap_left := 0.0
var jump_speed := 0.0
var jumping := false
var burst_direction := Vector2.UP
var feedback := ""
var feedback_left := 0.0
var night := 0.0
var duration := float(ProjectSettings.get_setting("morrum/duration_seconds"))
var day_seconds := float(ProjectSettings.get_setting("morrum/seconds_per_day"))
var time_left := duration
var growth := 0.0
var swim_velocity := Vector2.ZERO
const FLOW := [0.0,0.12,0.33,0.55,0.76,1.0]
const FLOW_NAMES := ["Stillwasser","Langsame Strömung","Mäßige Strömung","Schnelle Strömung","Sehr schnelle Strömung","Wildwasser"]
var energy := 100.0
var cooldown := 0.0
var salmon_mesh: MeshInstance3D
var active := true
var status := ""
func _ready():

	stamina = stamina_capacity()
	add_child(bed)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var atmosphere := ProceduralSkyMaterial.new()
	atmosphere.sky_top_color = Color("427d99")
	atmosphere.sky_horizon_color = Color("bfdbcd")
	env.sky.sky_material = atmosphere
	env.fog_enabled = true
	env.fog_density = 0.031
	env.fog_light_color = Color("558788")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a9ccc9")
	env.ambient_light_energy = 0.8
	camera.environment = env
	add_child(camera)
	camera.make_current()
	camera.near = 0.06
	camera.fov = 63
	add_child(glow)
	glow.rotation_degrees = Vector3(-52,-32,0)
	add_child(fish)
	add_child(larva)
	var salmon := preload("res://assets/creatures/stage-alevin.glb").instantiate() as Node3D
	fish.add_child(salmon)
	salmon.rotation.y = deg_to_rad(175)
	salmon.scale = Vector3.ONE * 0.89
	salmon_mesh = salmon if salmon is MeshInstance3D else salmon.find_children("*", "MeshInstance3D", true, false)[0]
	var dragonfly := preload("res://assets/creatures/dragonfly-larva.glb").instantiate() as Node3D
	larva.add_child(dragonfly)
	dragonfly.basis = Basis(Vector3.FORWARD, PI) * Basis(Vector3.RIGHT, -PI / 2)
	dragonfly.scale = Vector3.ONE * 0.77
	larva.position = Vector3(1.6,-0.35,-5)
	refresh_view()

func setting(key: String) -> float:
	return float(ProjectSettings.get_setting("river_controls/" + key))

func stamina_capacity() -> float:
	return 80.0 + 50.0 * setting("power")

func length_cm() -> float:
	return lerpf(ProjectSettings.get_setting("morrum/length_min_cm"), ProjectSettings.get_setting("morrum/length_max_cm"), growth)

func weight_g() -> float:
	return lerpf(ProjectSettings.get_setting("morrum/weight_min_g"), ProjectSettings.get_setting("morrum/weight_max_g"), growth)

func flow_tier() -> int:
	var lane := absf(fish.position.x)
	if fish.position.x > 2.5: return 0
	return clampi(5-floori((lane+0.15)/0.70),1,5)

func temperature() -> float:
	var shallow := inverse_lerp(-1.2,1.42,clampf(fish.position.y,-1.2,1.42))
	var stillness := 1.0 - float(flow_tier()) / 5.0
	var sun := maxf(0,1.0-2.0*night)
	return float(ProjectSettings.get_setting("morrum/base_temp_c")) + 9.0*sun*stillness*lerpf(0.35,1.0,shallow)

func heat_warning() -> float:
	return smoothstep(ProjectSettings.get_setting("morrum/warning_temp_c"), ProjectSettings.get_setting("morrum/critical_temp_c"), temperature())

func direction() -> Vector2:
	var local_motion := Input.get_vector("swim_left", "swim_right", "swim_forward", "swim_back")
	var world_motion := fish.basis * Vector3(local_motion.x, 0, local_motion.y)
	return Vector2(world_motion.x, world_motion.z)

func handle_control(event: InputEvent) -> bool:
	if event.is_action_pressed("zoom_in") or event.is_action_pressed("zoom_out"):
		var step := setting("zoom_step") * (1 if event.is_action_pressed("zoom_in") else -1)
		zoom = clampf(zoom + step, setting("zoom_min"), setting("zoom_max"))
		refresh_view()
		return true
	if event.is_action_pressed("surge"):
		surge()
		return true
	return false

func notice(message: String):
	feedback = message
	feedback_left = 1.1

func surge():
	if jumping: return
	if tap_left > 0:
		tap_left = 0
		if bed.water.position.y - fish.position.y > setting("jump_depth"):
			notice("Zum Springen näher an die Oberfläche steigen")
			return
		var extra := maxf(0, setting("jump_stamina") - setting("burst_stamina"))
		if stamina < extra:
			notice("Zu wenig Ausdauer zum Springen")
			return
		stamina -= extra
		stress = minf(100, stress + maxf(0, setting("jump_stress") - setting("burst_stress")))
		jump_speed = sqrt(2 * 7.0 * (setting("jump_depth") + setting("power") * setting("agility") * 3))
		jumping = true
		notice("Sprung")
		return
	if burst_left > 0: return
	if stamina < setting("burst_stamina"):
		notice("Zu wenig Ausdauer")
		return
	tap_left = setting("double_tap_seconds")
	burst_left = 0.42
	burst_direction = direction()
	if burst_direction.is_zero_approx():
		burst_direction = Vector2(-sin(fish.rotation.y), -cos(fish.rotation.y))
	stamina -= setting("burst_stamina")
	stress = minf(100, stress + setting("burst_stress"))
	notice("Fluchtstoß" if larva.position.distance_to(fish.position)<2.1 and cooldown<=0 else "Sprint")

func refresh_view():
	bed.set_river_time(duration-time_left)
	var deep := smoothstep(1.45, 2.15, bed.water.position.y - fish.position.y)
	var offset := fish.basis * Vector3(0, lerpf(2.5,1.1,deep), 2.85) / zoom
	camera.position = fish.position + offset
	camera.position.y = maxf(camera.position.y, bed.height(camera.position.x, camera.position.z)+0.24)
	camera.look_at(fish.position + fish.basis * Vector3(0, lerpf(0.0,-1.85,deep), lerpf(-1.6,0.0,deep)))
	night = (1.0-cos((duration-time_left)*TAU/day_seconds))*0.5
	camera.environment.fog_density = lerpf(0.031, 0.14, deep)
	camera.environment.background_energy_multiplier = lerpf(0.94,0.17,night)
	camera.environment.fog_light_color = Color("699991").lerp(Color("213b50"),night)
	glow.light_energy = lerpf(1.25,0.22,night)
	camera.environment.ambient_light_energy = lerpf(0.8,0.32,night)

func _physics_process(dt):
	if not active:
		return
	var turn := Input.get_axis("turn_right", "turn_left")
	fish.rotate_y(turn * deg_to_rad(setting("turn_degrees_per_second")) * dt)
	var motion := direction()
	var tier := flow_tier()
	var current := float(FLOW[tier])
	var sheltered := false
	for pool: Vector2 in Bed.POOLS:
		if Vector2(fish.position.x,fish.position.z).distance_to(pool)<0.9:
			sheltered = true
			current = 0.035
	tap_left = maxf(0,tap_left-dt)
	feedback_left = maxf(0,feedback_left-dt)
	var thrust := 2.35 + setting("power") * 0.875
	swim_velocity = swim_velocity.move_toward(motion * thrust,dt*(3.0+8.0*setting("agility")))
	var velocity := swim_velocity
	var effort := maxf(motion.length(),absf(Input.get_axis("dive","rise")))
	if burst_left > 0:
		velocity += burst_direction * 4.6
		stamina = maxf(0, stamina - current * (1.0-setting("power")) * dt * 3)
		burst_left = maxf(0, burst_left-dt)
	elif not jumping:
		var delta_stamina := -effort*0.95 if effort>0.01 else 3.8
		var power_needed := 0.15 + 0.08*tier + 0.2*growth
		if tier>=2 and not sheltered and setting("power")<power_needed:
			var drain_key := "morrum/heavy_current_drain" if tier>=4 else "morrum/current_drain"
			delta_stamina = minf(0.0,delta_stamina)-float(ProjectSettings.get_setting(drain_key))
		stamina = clampf(stamina+dt*delta_stamina,0,stamina_capacity())
	fish.position.x = clampf(fish.position.x+velocity.x*dt,-3.7,3.7)
	fish.position.z = clampf(fish.position.z+(velocity.y+current)*dt,-10,2)
	var ceiling_y := bed.water.position.y-0.2
	if jumping:
		jump_speed -= 7.0*dt
		fish.position.y += jump_speed*dt
		if jump_speed < 0 and fish.position.y <= ceiling_y:
			jumping = false
			jump_speed = 0
			fish.position.y = ceiling_y
	else:
		var depth_input := Input.get_axis("dive","rise")
		fish.position.y = clampf(fish.position.y+depth_input*dt*1.3,bed.height(fish.position.x,fish.position.z)+0.45,ceiling_y)
	var stroke := sin(time_left * (8 + 6 * motion.length()))
	salmon_mesh.set_blend_shape_value(0, maxf(0, -stroke))
	salmon_mesh.set_blend_shape_value(1, maxf(0, stroke))
	time_left = maxf(0,time_left-dt)
	cooldown = maxf(0,cooldown-dt)
	var target := Vector3(2*sin(time_left*0.27),-0.34,-4+2*cos(time_left*0.18))
	var distance := larva.position.distance_to(fish.position)
	if distance < 2.1 and cooldown <= 0:
		target = fish.position
	larva.look_at(Vector3(target.x+0.0001,larva.position.y,target.z))
	larva.position = larva.position.move_toward(target,dt*(1.55 if distance<2.1 and cooldown<=0 else 0.65))
	var heat := heat_warning()
	var hot := heat>0.05
	var danger := maxf(0, 1.0 - distance/2.5)
	stress = clampf(stress + dt*(3.1*danger + heat*1.8 - (0.65 if effort<0.01 else 0.12)),0,100)
	growth = minf(1.0,growth+dt/duration*clampf(energy/100.0,0,1)*(1.0-0.8*stress/100.0))
	status = "Warmes Stillwasser" if hot else FLOW_NAMES[tier]
	if sheltered: status = "Strömungsschutz hinter dem Stein"
	energy -= dt*(0.12+0.17*motion.length()+current*0.19+heat*0.36)
	if distance<0.7 and cooldown<=0:
		energy -= 15
		cooldown = 5
	if cooldown>4:
		status = "Libellenlarve! Abstand gewinnen"
	if feedback_left > 0: status = feedback
	refresh_view()
	if time_left<=0 or energy<=0:
		active = false
		ended.emit(energy>0)
