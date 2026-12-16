extends RefCounted
## Stage S13.6: the interface's few sounds, quiet and short (client/sounds, Kenney's
## "Interface Sounds", CC0). One player per sound, made the first time it is wanted; the
## pointer's tick and a slider's click are rate-limited so sweeping the board or dragging
## does not rattle. Nothing plays, and no player is made, without a display (headless runs)
## or with the sound off. On or off and the volume are kept in user://settings.cfg.
## Stage S32: music, one quiet piece looped low under the interface's sounds ("Waiting II" by
## Kistol, CC0; client/sounds/CREDITS.md). It follows the sound's volume, has its own on or off
## (the Menu's "Music"), and fades in when it starts.

const FILES := {"tick": "tick_002", "open": "open_001", "close": "close_001", "change": "click_002",
	"bill": "confirmation_001", "withdraw": "back_001", "month": "pluck_001", "notice": "error_004",
	"question": "question_001", "election": "bong_001"}
## Each sound's level against the others: the tick, heard most, is the softest.
const LEVEL := {"tick": 0.35, "change": 0.5, "open": 0.6, "close": 0.5}
## The least time between two plays of a sound, in milliseconds.
const GAP := {"tick": 110, "change": 90}
const SETTINGS := "user://settings.cfg"
const Settings := preload("res://scripts/settings.gd")

static var enabled := true
static var volume := 0.5
## Stage S32: the music on or off, under the sound's own switch.
static var music := true
const MUSIC_FILE := "res://sounds/waiting_ii.ogg"
## Its level against the interface's sounds: well under them.
const MUSIC_LEVEL := 0.3
## Seconds it takes to fade in.
const MUSIC_FADE := 3.0
static var _music: AudioStreamPlayer
static var _fade: Tween
## The sounds asked for, latest last (the last 32), heard or not: for the checks.
static var asked: PackedStringArray = []
static var _players := {}
static var _last := {}


static func load_settings() -> void:
	# Stage S29: read as every setting is (settings.gd): a wrong value is the default.
	enabled = Settings.read("sound", "on", true)
	volume = Settings.read("sound", "volume", 0.5, 0.0, 1.0)
	music = Settings.read("sound", "music", true)


static func save_settings() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS)
	config.set_value("sound", "on", enabled)
	config.set_value("sound", "volume", volume)
	config.set_value("sound", "music", music)
	config.save(SETTINGS)
	update_music()


## Stage S32: the music as the settings have it: playing (made the first time, faded in) while
## it would be heard, stopped otherwise. Never made without a display.
static func update_music() -> void:
	var on := music and audible()
	if not on:
		if _music != null and is_instance_valid(_music):
			_music.stop()
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var level := linear_to_db(volume * MUSIC_LEVEL)
	if _music == null or not is_instance_valid(_music):
		_music = AudioStreamPlayer.new()
		_music.name = "music"
		var stream: AudioStream = load(MUSIC_FILE)
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		_music.stream = stream
		tree.root.add_child.call_deferred(_music)
	if _music.playing:
		if _fade != null and _fade.is_valid():
			_fade.kill()
		_music.volume_db = level
		return
	_music.volume_db = -60.0
	var fade := func() -> void:
		_music.play()
		_fade = _music.create_tween()
		_fade.tween_property(_music, "volume_db", level, MUSIC_FADE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _music.is_inside_tree():
		fade.call()
	else:
		_music.tree_entered.connect(fade, CONNECT_ONE_SHOT)


## For the checks: true while the music plays.
static func music_playing() -> bool:
	return _music != null and is_instance_valid(_music) and _music.playing


## True when a sound would be heard: a display, the sound on and some volume.
static func audible() -> bool:
	return enabled and volume > 0.0 and DisplayServer.get_name() != "headless"


static func play(name: String) -> void:
	if not FILES.has(name):
		return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(name, -100000)) < int(GAP.get(name, 40)):
		return
	_last[name] = now
	asked.append(name)
	if asked.size() > 32:
		asked = asked.slice(asked.size() - 32)
	if not audible():
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var player: AudioStreamPlayer = _players.get(name)
	if player == null or not is_instance_valid(player):
		player = AudioStreamPlayer.new()
		player.stream = load("res://sounds/%s.ogg" % FILES[name])
		tree.root.add_child(player)
		_players[name] = player
	player.volume_db = linear_to_db(volume * float(LEVEL.get(name, 0.8)))
	player.play()


## For the checks: how many players exist (none in a headless run, the music's among them).
static func players() -> int:
	return _players.values().filter(func(p): return is_instance_valid(p)).size() + (1 if _music != null and is_instance_valid(_music) else 0)
