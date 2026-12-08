extends Control
## Screen flow: title card -> garden (home) <-> practice menu -> practice round -> garden.
## Grown-up settings open from the garden's gear (press and hold).

const TitleScreen := preload("res://scripts/title_screen.gd")
const GardenScreen := preload("res://scripts/garden_screen.gd")
const PracticeMenu := preload("res://scripts/practice_menu.gd")
const PracticeScreen := preload("res://scripts/practice_screen.gd")
const SettingsScreen := preload("res://scripts/settings_screen.gd")
const ReportScreen := preload("res://scripts/report_screen.gd")

var current: Control


func _ready() -> void:
	theme = Game.theme
	var args := OS.get_cmdline_user_args()
	if "--selftest" in args:
		add_child(load("res://tools/selftest.gd").new())
		return
	show_title()


func show_title() -> void:
	var title := TitleScreen.new()
	title.start.connect(show_garden)
	_swap(title)


func _swap(screen: Control) -> void:
	if current:
		current.queue_free()
	current = screen
	add_child(screen)
	screen.modulate.a = 0.0
	screen.create_tween().tween_property(screen, "modulate:a", 1.0, 0.25)


func show_garden() -> void:
	Game.save_data()
	var g := GardenScreen.new()
	g.go_practice.connect(show_menu)
	g.go_settings.connect(show_settings)
	_swap(g)


func show_menu() -> void:
	var m := PracticeMenu.new()
	m.go_garden.connect(show_garden)
	m.start_round.connect(show_practice)
	_swap(m)


func show_practice(mode: String) -> void:
	var p := PracticeScreen.new()
	p.go_garden.connect(show_garden)
	p.play_again.connect(show_practice)
	_swap(p)
	p.start(mode)


func show_settings() -> void:
	var s := SettingsScreen.new()
	s.done.connect(show_garden)
	s.report.connect(show_report)
	_swap(s)


func show_report() -> void:
	var r := ReportScreen.new()
	r.done.connect(show_settings)
	_swap(r)
