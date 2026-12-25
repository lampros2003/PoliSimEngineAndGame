extends RefCounted
## The interface's few sounds, quiet and short. One player per sound, made the
## first time it is wanted; a slider's click is rate-limited so dragging does not rattle.
## Nothing plays, and no player is made, without a display (headless runs) or with the sound
## off. On or off and the volume are kept in user://settings.cfg.
## Music, one quiet piece looped low under the interface's sounds ("Waiting II" by
## Kistol, CC0; client/sounds/CREDITS.md). It follows the sound's volume, has its own on or off
## (the Menu's "Music"), and fades in when it starts.
## Sounds of a desk: paper, wood, a gavel and two bells, all recorded and CC0
## (client/sounds/CREDITS.md). Each file is trimmed, mono and levelled, so the loudness lives
## in the files: every event at one level, the slider's tap a few dB under it. Pointing at the
## board makes no sound. tests/feel_check.gd measures every file against the bands below.

## Each sound and its file or files in res://sounds (several: one is picked at random each time).
const FILES := {"open": ["paper_open"], "close": ["paper_close"], "change": ["tap_1", "tap_2", "tap_3"],
	"bill": ["gavel"], "withdraw": ["file_close"], "month": ["page_turn"], "notice": ["thud"],
	"question": ["bell_ring"], "election": ["bell_low"]}
## The sounds heard most vary a little in pitch each time (1.04: about 4% up or down),
## so a run of them does not tire the ear.
const PITCH := {"change": 1.04, "month": 1.03}
## What each sound's file must measure, for the check: the longest it may sound, in
## milliseconds, and its loudness (the RMS of its loud part, dB under full scale) as low and high.
const LONGEST := {"change": 250, "election": 2500}
const LONGEST_REST := 600
const LOUDNESS := {"change": [-27.0, -23.0]}
const LOUDNESS_REST := [-22.0, -19.0]
## The least time between two plays of a sound, in milliseconds.
const GAP := {"change": 90}
const SETTINGS := "user://settings.cfg"
const Settings := preload("res://scripts/settings.gd")

static var enabled := true
static var volume := 0.5
## The music on or off, under the sound's own switch.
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
	# Read as every setting is (settings.gd): a wrong value is the default.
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


## The music as the settings have it: playing (made the first time, faded in) while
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
		_music = music_player()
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


static func music_player() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = "music"
	var stream: AudioStream = load(MUSIC_FILE)
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	player.stream = stream
	# Decoded as it plays. A browser otherwise decodes the whole piece before the game's first frame,
	# with the page stood still for 0.4 s.
	player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	return player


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
		player.stream = stream(name)
		tree.root.add_child(player)
		_players[name] = player
	player.volume_db = linear_to_db(volume)
	player.play()


## The stream a sound plays: its file, or a randomizer over its files that varies
## the pitch where PITCH says. Also used by the check, which measures each file.
static func stream(name: String) -> AudioStream:
	var files: Array = FILES[name]
	if files.size() == 1 and not PITCH.has(name):
		return load(path(files[0]))
	var pick := AudioStreamRandomizer.new()
	pick.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS if files.size() > 2 else AudioStreamRandomizer.PLAYBACK_RANDOM
	pick.random_pitch = float(PITCH.get(name, 1.0))
	for i in files.size():
		pick.add_stream(i, load(path(files[i])))
	return pick


static func path(file: String) -> String:
	return "res://sounds/%s.ogg" % file


## For the checks: how many players exist (none in a headless run, the music's among them).
static func players() -> int:
	return _players.values().filter(func(p): return is_instance_valid(p)).size() + (1 if _music != null and is_instance_valid(_music) else 0)
