class_name MusicDirector
extends Node
## Chooses music. Songs are played once through and then followed by quiet, so that the
## land can be heard. Fights and the Warden cut in.

enum Mood { QUIET, DAY, NIGHT, VILLAGE, BATTLE, BOSS }

const SONGS: Dictionary[Mood, StringName] = {
	Mood.DAY: &"music_day", Mood.NIGHT: &"music_night", Mood.VILLAGE: &"music_village",
	Mood.BATTLE: &"music_battle", Mood.BOSS: &"music_boss",
}
const VOLUMES: Dictionary[Mood, float] = {Mood.DAY: -16.0, Mood.NIGHT: -16.0, Mood.VILLAGE: -17.0, Mood.BATTLE: -14.0, Mood.BOSS: -11.0}
const PRESSING: Array[Mood] = [Mood.BATTLE, Mood.BOSS]
const FIRST_PAUSE: float = 12.0
const PAUSE := Vector2(50.0, 130.0)
## A fight has music once it has lasted this long, and keeps it for a moment after.
const BATTLE_DELAY: float = 1.6
const BATTLE_REST: float = 6.0
const BATTLE_REACH: float = 32.0

var context: GameContext
var mood: Mood = Mood.QUIET

var _player := AudioStreamPlayer.new()
var _leaving := AudioStreamPlayer.new()
var _until_song: float = FIRST_PAUSE
var _time_left: float = 0.0
var _fighting: float = 0.0


func _ready() -> void:
	for player: AudioStreamPlayer in [_player, _leaving]:
		player.bus = &"Music"
		add_child(player)


func _process(delta: float) -> void:
	_until_song -= delta
	_time_left -= delta
	if _time_left <= 0.0:
		_time_left = 0.4
		_fighting = clampf(_fighting + (0.4 if is_in_danger() else -0.4 * BATTLE_DELAY / BATTLE_REST), 0.0, BATTLE_DELAY)
		_follow(_read_mood())
	if mood != Mood.QUIET and not _player.playing and _until_song <= 0.0:
		_play_song()


func is_playing() -> bool:
	return _player.playing


## Something means the player harm, and is close.
func is_in_danger() -> bool:
	var here := context.player.controller.global_position
	return context.spawner.get_wild().any(func(creature: Creature) -> bool:
		return (creature.combatant.team == Combatant.Team.HOSTILE and creature.brain.target != null
				and creature.global_position.distance_to(here) < BATTLE_REACH))


func _read_mood() -> Mood:
	if context.encounter.is_active():
		return Mood.BOSS
	if _fighting >= BATTLE_DELAY or mood == Mood.BATTLE and _fighting > 0.0:
		return Mood.BATTLE
	var here := context.player.controller.global_position
	for place: SettledPlace in context.places.values():
		if place.get_distance(here) < place.site.definition.radius + 8.0 and place.site.definition.id == TerrainGenerator.HAMLET:
			return Mood.VILLAGE
	return Mood.NIGHT if context.cycle.is_night() else Mood.DAY


func _follow(new_mood: Mood) -> void:
	if new_mood == mood:
		return
	var was_pressing := mood in PRESSING
	mood = new_mood
	if mood in PRESSING:
		_fade_out(1.0)
		_until_song = 0.0
	elif was_pressing:
		_fade_out(4.0)
		_until_song = randf_range(PAUSE.x, PAUSE.y) * 0.6
	elif not _player.playing:
		_until_song = minf(_until_song, FIRST_PAUSE)
	# A song that has begun by day may end at dusk.


func _play_song() -> void:
	var is_pressing := mood in PRESSING
	_player.stream = SoundBank.pick_loop(SONGS[mood]) if is_pressing else SoundBank.pick(SONGS[mood])
	if not _player.stream:
		return
	_player.volume_db = VOLUMES[mood]
	_player.play()
	_until_song = _player.stream.get_length() + randf_range(PAUSE.x, PAUSE.y)


func _fade_out(seconds: float) -> void:
	if not _player.playing:
		return
	_leaving.stop()
	var player := _player
	_player = _leaving
	_leaving = player
	var tween := create_tween()
	tween.tween_property(player, "volume_db", -45.0, seconds)
	tween.tween_callback(player.stop)
