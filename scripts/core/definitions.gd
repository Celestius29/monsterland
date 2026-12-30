class_name Definitions
extends RefCounted
## Read-only access to every definition resource under res://data.
##
## Call load_all() once at startup, before worker threads read from it.

static var biomes: Array[BiomeDefinition] = []
static var props: Dictionary[StringName, PropDefinition] = {}
static var items: Dictionary[StringName, ItemDefinition] = {}
static var pieces: Dictionary[StringName, BuildPieceDefinition] = {}
static var creatures: Dictionary[StringName, CreatureDefinition] = {}
static var elements: Dictionary[Elements.Id, ElementDefinition] = {}
static var places: Dictionary[StringName, PlaceDefinition] = {}
static var people: Dictionary[StringName, NpcDefinition] = {}
static var quests: Dictionary[StringName, QuestDefinition] = {}
static var recipes: Dictionary[StringName, RecipeDefinition] = {}
static var looks: Dictionary[StringName, LookPart] = {}
static var styles: Dictionary[StringName, WeaponStyle] = {}


static func load_all() -> void:
	if not biomes.is_empty():
		return
	for resource: Resource in _load_folder("res://data/elements"):
		var element := resource as ElementDefinition
		elements[element.id] = element
	for resource: Resource in _load_folder("res://data/props"):
		var prop := resource as PropDefinition
		props[prop.id] = prop
	for resource: Resource in _load_folder("res://data/biomes"):
		biomes.append(resource as BiomeDefinition)
	for resource: Resource in _load_folder("res://data/items"):
		var item := resource as ItemDefinition
		items[item.id] = item
	for resource: Resource in _load_folder("res://data/recipes"):
		var recipe := resource as RecipeDefinition
		recipes[recipe.id] = recipe
	for resource: Resource in _load_folder("res://data/pieces"):
		var piece := resource as BuildPieceDefinition
		pieces[piece.id] = piece
	for resource: Resource in _load_folder("res://data/places"):
		var place := resource as PlaceDefinition
		places[place.id] = place
	for resource: Resource in _load_folder("res://data/folk"):
		var person := resource as NpcDefinition
		people[person.id] = person
	for resource: Resource in _load_folder("res://data/quests"):
		var quest := resource as QuestDefinition
		quests[quest.id] = quest
	for resource: Resource in _load_folder("res://data/creatures"):
		var creature := resource as CreatureDefinition
		creatures[creature.id] = creature
	for resource: Resource in _load_folder("res://data/styles"):
		var style := resource as WeaponStyle
		styles[style.id] = style
	for resource: Resource in _load_folder("res://data/looks"):
		var look := resource as LookPart
		looks[look.id] = look


static func get_looks(slot: LookPart.Slot) -> Array[LookPart]:
	var found: Array[LookPart] = []
	for look: LookPart in looks.values():
		if look.slot == slot:
			found.append(look)
	found.sort_custom(func(a: LookPart, b: LookPart) -> bool: return a.order < b.order)
	return found


static func get_biome(id: StringName) -> BiomeDefinition:
	for biome: BiomeDefinition in biomes:
		if biome.id == id:
			return biome
	return null


static func _load_folder(path: String) -> Array[Resource]:
	var resources: Array[Resource] = []
	# list_directory also works in exported builds, where .tres files are remapped.
	var files := ResourceLoader.list_directory(path)
	files.sort()
	for file: String in files:
		var resource := load(path.path_join(file))
		if resource:
			resources.append(resource)
		else:
			push_error("Could not load definition %s" % path.path_join(file))
	return resources
