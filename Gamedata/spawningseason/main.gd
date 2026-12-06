extends Node

const River = preload("res://river.gd")
const SAVES := "user://morrum_saves"
var river: River
var ui := CanvasLayer.new()
var screen := Control.new()
var panel: VBoxContainer
var hint: Label
var hud: Label
const FishHud = preload("res://fish_hud.gd")
var stats: FishHud
var heat_overlay: ColorRect
var page := ""
var profile := ""
var profile_id := ""
var field: LineEdit

func _ready():
	add_child(ui)
	ui.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_menu()

func reset(next: String):
	page = next
	for child in screen.get_children():
		screen.remove_child(child)
		child.queue_free()
	if next == "game":
		return
	if not is_instance_valid(river):
		var art := TextureRect.new()
		art.texture = River.NIGHT if next=="new" else River.DAY
		screen.add_child(art)
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var shade := ColorRect.new()
	shade.color = Color(0.022,0.067,0.075,0.67)
	screen.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	screen.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	center.add_child(card)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("10272be9")
	style.set_corner_radius_all(10)
	style.set_content_margin_all(24)
	card.add_theme_stylebox_override("panel",style)
	panel = VBoxContainer.new()
	panel.custom_minimum_size.x = 380
	panel.add_theme_constant_override("separation",9)
	card.add_child(panel)

func label(value: String, size: int, color := Color("e7e6cf")) -> Label:
	var item := Label.new()
	item.text = value
	item.add_theme_font_size_override("font_size",size)
	item.modulate = color
	panel.add_child(item)
	return item

func title(value: String):
	var item := label(value,38,Color("f0bb9f"))
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia","serif"])
	item.add_theme_font_override("font",serif)

func button(value: String, action: Callable) -> Button:
	var item := Button.new()
	item.text = value
	item.custom_minimum_size.y = 37
	panel.add_child(item)
	item.pressed.connect(action)
	return item

func main_menu():
	if is_instance_valid(river):
		remove_child(river)
		river.queue_free()
		river = null
	reset("main")
	title("Spawning Season")
	button("Neues Spiel",new_menu).grab_focus()
	var records := saves()
	var resume := button("Fortsetzen",func(): restore(records[0]))
	resume.disabled = records.is_empty()
	button("Spiel laden",load_menu)
	button("Beenden",get_tree().quit)

func new_menu():
	reset("new")
	title("Neues Spiel")
	label("Profilname",17)
	field = LineEdit.new()
	field.max_length = 24
	field.placeholder_text = "2 bis 24 Zeichen"
	panel.add_child(field)
	field.grab_focus()
	label("Mörrum  ·  Südschweden",23)
	label("Stufe 1   /   Dottersacklarve",16)
	label("Überlebe drei Minuten im Kiesbett.\nSpare Energie und weiche der Libellenlarve aus.",16)
	hint = label("",15)
	button("An der Mörrum starten",start_new)
	field.text_submitted.connect(func(_s): start_new())
	button("Zurück",main_menu)

func start_new():
	profile = field.text.strip_edges()
	if profile.length()<2:
		hint.text = "Bitte gib mindestens zwei Zeichen ein."
		return
	profile_id = ResourceUID.id_to_text(ResourceUID.create_id())
	begin()

func begin():
	river = River.new()
	add_child(river)
	river.ended.connect(finish)
	show_game()

func show_game():
	river.active = true
	reset("game")
	heat_overlay = ColorRect.new()
	screen.add_child(heat_overlay)
	heat_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heat_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	heat_overlay.color = Color.TRANSPARENT
	stats = FishHud.new()
	screen.add_child(stats)
	stats.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	stats.grow_vertical = Control.GROW_DIRECTION_BEGIN
	stats.offset_left = 20
	stats.offset_bottom = -18
	hud = Label.new()
	screen.add_child(hud)
	hud.position = Vector2(24,16)
	hud.add_theme_font_size_override("font_size",20)
	hud.add_theme_constant_override("outline_size",6)
	var pause_button := Button.new()
	pause_button.text = "Pause  ·  Esc"
	screen.add_child(pause_button)
	pause_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause_button.offset_left = -148
	pause_button.offset_right = -20
	pause_button.offset_top = 20
	pause_button.pressed.connect(pause_menu)

func _process(_dt):
	if page=="game":
		var secs := ceili(river.time_left)
		hud.text = "MÖRRUM    %d:%02d    Energie %d %%\n%s" % [secs/60,secs%60,ceili(river.energy),river.status]
		hud.text += "  ·  %.1f °C" % river.temperature()
		stats.update_stats(river, profile)
		heat_overlay.color = Color(0.83,0.12,0.06,0.19*river.heat_warning())
		if river.duration-river.time_left < 12:
			hud.text += "\nW/S vor und zurück · A/D seitwärts · Q/E drehen\nShift steigen · Strg tauchen · Mausrad zoomen\nLeertaste Sprint · zweimal Leertaste Sprung"

func _input(event):
	if page == "game" and river.handle_control(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.keycode == KEY_F11 and event.pressed and not event.echo:
		var window := get_window()
		window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		get_viewport().set_input_as_handled()

func _unhandled_input(event):
	if event.is_action_pressed("pause_river"):
		match page:
			"game": pause_menu()
			"pause": show_game()
			"load","new": main_menu()
		get_viewport().set_input_as_handled()

func pause_menu():
	river.active = false
	reset("pause")
	title("Pause")
	label(profile+"  ·  Mörrum",18)
	label("W/S vor und zurück · A/D seitwärts · Q/E drehen\nShift steigen · Strg tauchen · Mausrad zoomen\nLeertaste Sprint · Doppeltippen für Sprung an der Oberfläche",15)
	river.tap_left = 0
	hint = label("",16)
	button("Weiterspielen",show_game).grab_focus()
	button("Spiel speichern",func(): hint.text = "Spiel gespeichert." if save_run(false) else "Speichern fehlgeschlagen.")
	button("Speichern und zum Startmenü",func():
		if save_run(false): main_menu()
		else: hint.text = "Speichern fehlgeschlagen."
	)

func finish(won: bool):
	reset("end")
	title("Kiesbett überlebt" if won else "Energie erschöpft")
	label("Verbleibende Energie   %d %%" % maxi(0,ceili(river.energy)),22)
	if won:
		label("Ergebnis gespeichert." if save_run(true) else "Speichern fehlgeschlagen.",16)
	button("Erneut spielen",func():
		remove_child(river)
		river.queue_free()
		begin()
	).grab_focus()
	button("Zum Startmenü",main_menu)

func point(v: Vector3) -> Array:
	return [v.x,v.y,v.z]

func coords(a: Array) -> Vector3:
	return Vector3(a[0],a[1],a[2])

func save_run(done: bool) -> bool:
	if DirAccess.make_dir_recursive_absolute(SAVES)!=OK:
		return false
	var data := {"version":1,"profile":profile,"id":profile_id,"growth":river.growth,"stamina":river.stamina,"stress":river.stress,"zoom":river.zoom,"jumping":river.jumping,"jump_speed":river.jump_speed,"burst_left":river.burst_left,"burst_x":river.burst_direction.x,"burst_z":river.burst_direction.y,"heading":river.fish.rotation.y,"remaining":river.time_left,"energy":river.energy,"fish":point(river.fish.position),"larva":point(river.larva.position),"cooldown":river.cooldown,"done":done,"date":Time.get_datetime_string_from_system(false,true)}
	var path := SAVES.path_join("%020d-%s.json" % [int(Time.get_unix_time_from_system()*1000000),str(ResourceUID.create_id())])
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if file==null: return false
	var ok := file.store_string(JSON.stringify(data))
	file.close()
	if not ok or DirAccess.rename_absolute(path+".tmp",path)!=OK: return false
	var count := 0
	for record in saves():
		if record.id==profile_id:
			count += 1
			if count>5: DirAccess.remove_absolute(record.path)
	return true

func saves() -> Array:
	var records := []
	var dir := DirAccess.open(SAVES)
	if dir==null: return records
	var files := dir.get_files()
	files.sort()
	files.reverse()
	for name_ in files:
		if not name_.ends_with(".json"): continue
		var path := SAVES.path_join(name_)
		var data = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not data is Dictionary or not data.has_all(["version","profile","id","remaining","energy","fish","larva","cooldown","done","date"]): continue
		if data.version!=1 or not data.profile is String or not data.date is String: continue
		if not valid_point(data.fish) or not valid_point(data.larva): continue
		if typeof(data.remaining) not in [TYPE_FLOAT,TYPE_INT] or typeof(data.energy) not in [TYPE_FLOAT,TYPE_INT] or typeof(data.cooldown) not in [TYPE_FLOAT,TYPE_INT]: continue
		data.path = path
		records.append(data)
	return records

func valid_point(value) -> bool:
	if not value is Array or value.size()!=3: return false
	for coordinate in value:
		if typeof(coordinate) not in [TYPE_FLOAT,TYPE_INT]: return false
	return true

func load_menu():
	reset("load")
	title("Spiel laden")
	var records := saves()
	if records.is_empty(): label("Noch keine Spielstände vorhanden.",17)
	else:
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(455,260)
		panel.add_child(scroll)
		var outer := panel
		panel = VBoxContainer.new()
		scroll.add_child(panel)
		for record in records:
			var state := "Abgeschlossen" if record.done else "%d s übrig" % ceili(record.remaining)
			button("%s  ·  %s\n%s  ·  Mörrum" % [record.profile,state,record.date],restore.bind(record))
		panel = outer
	button("Zurück",main_menu).grab_focus()

func restore(record: Dictionary):
	profile = record.profile
	profile_id = record.id
	begin()
	river.time_left = record.remaining
	river.energy = record.energy
	river.fish.position = coords(record.fish)
	river.larva.position = coords(record.larva)
	river.growth = clampf(float(record.get("growth",0)),0,1)
	river.stamina = clampf(float(record.get("stamina",river.stamina_capacity())),0,river.stamina_capacity())
	river.stress = clampf(float(record.get("stress",0)),0,100)
	river.zoom = clampf(float(record.get("zoom",1)),river.setting("zoom_min"),river.setting("zoom_max"))
	river.jump_speed = float(record.get("jump_speed",0))
	river.jumping = record.get("jumping",false) == true
	river.burst_left = clampf(float(record.get("burst_left",0)),0,0.42)
	river.burst_direction = Vector2(float(record.get("burst_x",0)),float(record.get("burst_z",-1))).limit_length()
	river.fish.rotation.y = float(record.get("heading",0))
	river.cooldown = record.cooldown
	river.refresh_view()
	if record.done:
		river.active = false
		reset("end")
		title("Kiesbett überlebt")
		label("%s  ·  Energie %d %%" % [profile,ceili(river.energy)],20)
		button("Zum Startmenü",main_menu).grab_focus()
