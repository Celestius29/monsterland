class_name ControlsPanel
extends VBoxContainer
## The list of keys.

signal closed

const CONTROLS: Array[Array] = [
	["W A S D", "Move"], ["Shift", "Sprint"], ["Space", "Jump, or swim up"],
	["Left click", "Strike, gather, dig or build"], ["Right click", "Eat, feed, throw a charm, raise ground"],
	["1 to 8", "Choose from the bar"], ["E", "Use what you point at"], ["Tab", "Bag and crafting"],
	["B", "Companions"], ["F", "Call or send back a companion"], ["Q", "Send it to attack"],
	["C", "Its strongest skill"], ["G", "Tell it to stay or follow"], ["R", "Turn a building piece"],
	["X", "Take down a building piece"], ["V", "First or third person"], ["Wheel", "Zoom"], ["Esc", "Pause"]]


func _init() -> void:
	add_theme_constant_override("separation", 12)
	add_child(UiTheme.make_title("Controls"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 30)
	for entry: Array in CONTROLS:
		grid.add_child(UiTheme.make_label(entry[0], 20, UiTheme.ACCENT))
		grid.add_child(UiTheme.make_label(entry[1], 20))
	add_child(grid)
	add_child(UiTheme.make_button("Back", func() -> void: closed.emit()))
