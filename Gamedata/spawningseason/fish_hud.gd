extends PanelContainer

const STATS := ["power", "agility", "stamina", "stress"]
const CAPTIONS := ["Kraft", "Wendigkeit", "Ausdauer", "Stress"]
var bars: Array[ProgressBar] = []
var numbers: Array[Label] = []
var identity := Label.new()
var size_line := Label.new()

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("0d2228ec")
	frame.set_corner_radius_all(7)
	frame.content_margin_left = 15
	frame.content_margin_right = 15
	frame.content_margin_top = 10
	frame.content_margin_bottom = 10
	add_theme_stylebox_override("panel", frame)
	var list := VBoxContainer.new()
	add_child(list)
	list.add_child(identity)
	identity.add_theme_color_override("font_color",Color("f1c8a1"))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",0)
	list.add_child(grid)
	for i in STATS.size():
		var caption := Label.new()
		caption.text = tr(CAPTIONS[i])
		grid.add_child(caption)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(115,9)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for part in ["background","fill"]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color("30464c") if part=="background" else Color(ProjectSettings.get_setting("fish_hud/"+STATS[i]+"_color"))
			style.set_corner_radius_all(4)
			bar.add_theme_stylebox_override(part,style)
		grid.add_child(bar)
		bars.append(bar)
		var number := Label.new()
		number.custom_minimum_size.x = 48
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(number)
		numbers.append(number)
	list.add_child(size_line)
	size_line.add_theme_font_size_override("font_size",15)

func update_stats(river, profile: String):
	identity.text = "%s  ·  Dottersacklarve  ·  L1" % profile
	var values := [river.setting("power")*100,river.setting("agility")*100,river.stamina/river.stamina_capacity()*100,river.stress]
	var strained: bool = values[2] < float(ProjectSettings.get_setting("fish_hud/low_stamina_pct"))
	var stressed: bool = values[3] >= float(ProjectSettings.get_setting("fish_hud/high_stress_pct"))
	for i in values.size():
		bars[i].value = values[i]
		numbers[i].text = "%d %%" % roundi(values[i])
		numbers[i].modulate = Color("ffba94") if ((i==2 and strained) or (i==3 and stressed)) else Color.WHITE
	size_line.text = ("Länge %.1f cm    Gewicht %.1f g" % [river.length_cm(),river.weight_g()]).replace(".",",")
