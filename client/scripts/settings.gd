extends RefCounted
## Stage S29: the one way a setting is read from user://settings.cfg. The file is the player's (or
## anyone's) to edit, so a value of the wrong kind ("yes" for a tick, a list for a size), a number
## out of its range or not a number at all, a key or a section missing, or a file that does not
## parse is simply the default: no settings file, however wrong, stops the game or raises an error
## (tests/text_check.gd writes such files and starts the game on them).

const PATH := "user://settings.cfg"


## The value of `key` in `section`, of the kind `fallback` is (a bool, an int, a float or a
## String), from `least` to `most` for a number; `fallback` where the file gives anything else.
## An int is taken where a float is wanted (1 for 1.0); nothing else is turned into another kind.
static func read(section: String, key: String, fallback: Variant, least := -INF, most := INF) -> Variant:
	var config := ConfigFile.new()
	if config.load(PATH) != OK or not config.has_section_key(section, key):
		return fallback
	var value: Variant = config.get_value(section, key, fallback)
	match typeof(fallback):
		TYPE_BOOL:
			return value if value is bool else fallback
		TYPE_FLOAT:
			if not (value is float or value is int):
				return fallback
			var number := float(value)
			return number if is_finite(number) and number >= least and number <= most else fallback
		TYPE_INT:
			if not value is int:
				return fallback
			return value if float(value) >= least and float(value) <= most else fallback
		TYPE_STRING:
			return value if value is String else fallback
	return fallback
