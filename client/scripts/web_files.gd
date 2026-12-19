extends RefCounted
## Stage S45: where the game's own files are (the models, and the notices). On a desktop they are
## next to the project. In a web browser there is no disk: the engine reads its files through the
## browser's in-memory file system, so the web build carries them in one archive
## (tools/build_web.py) and they are written out there once, the first time they are asked for.
## Saves and settings stay in user://, which the browser keeps between visits.

const ARCHIVE := "res://game_files.zip"
const ROOT := "/polisim/"

static var _unpacked := false


## The folder that holds `models/` (or its parent, on a desktop checkout: main.gd looks in both).
## Stage S46: in a game exported for a desktop (tools/build_desktop.py), the folder of the
## executable, where the build puts the models; res:// is then inside the game's pack.
static func root() -> String:
	if not OS.has_feature("web"):
		if OS.has_feature("template"):
			return OS.get_executable_path().get_base_dir()
		return ProjectSettings.globalize_path("res://")
	if not _unpacked:
		# A failed unpacking is tried again at the next call.
		_unpacked = unpack(ARCHIVE, ROOT) > 0
	return ROOT


## Writes every file of the zip `archive` under the folder `to`; the number of files written.
static func unpack(archive: String, to: String) -> int:
	var zip := ZIPReader.new()
	if zip.open(archive) != OK:
		push_error("cannot open " + archive)
		return 0
	var written := 0
	for name in zip.get_files():
		if name.ends_with("/") or name.contains(".."):
			continue
		var path := to.path_join(name)
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			push_error("cannot write " + path)
			continue
		file.store_buffer(zip.read_file(name))
		file.close()
		written += 1
	zip.close()
	return written
