class_name Main
extends Node
## Entry point. Switches between the main menu and a running game.

@export var save_root: String = WorldSave.ROOT

var settings := Settings.new()
var menu: MainMenu
var game: Game
var ui: GameUi


func _ready() -> void:
	get_tree().auto_accept_quit = false
	settings.apply(get_viewport())
	show_menu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit()


func show_menu() -> void:
	_close_game()
	menu = MainMenu.new()
	menu.settings = settings
	menu.save_root = save_root
	menu.world_chosen.connect(start)
	menu.quit_requested.connect(quit)
	add_child(menu)


func start(save: WorldSave) -> void:
	if menu:
		menu.queue_free()
		menu = null
	game = Game.new()
	game.setup(save, settings)
	ui = GameUi.new()
	ui.settings = settings
	ui.game = game
	ui.menu_requested.connect(show_menu)
	ui.quit_requested.connect(quit)
	# The loading screen must be drawn once before the world blocks the thread.
	add_child(ui)
	await get_tree().process_frame
	await get_tree().process_frame
	add_child(game)
	ui.connect_game()


func quit() -> void:
	_close_game()
	get_tree().quit()


func _close_game() -> void:
	get_tree().paused = false
	if not game:
		return
	game.save_game()
	game.queue_free()
	ui.queue_free()
	game = null
	ui = null
