extends RefCounted
## Stage S46: whether a save is kept, in a web browser. There the engine writes a save into a
## folder in memory; Godot copies that folder to the browser's storage (IndexedDB) a frame later,
## and says nothing when the copy is done. So the game looks in the browser's storage itself and
## calls a save done only once the file there is the one just written. While it waits, the page
## asks before it closes. On a desktop none of this is used.

## The browser's store for user:// (Emscripten's IDBFS names it after the folder it holds).
const STORE := "/userfs"
## How long a copy may take before the save counts as lost.
const WAIT_MS := 20000
## The bytes compared at the end of the file: a save ends with its own checksum.
const TAIL := 32

const SCRIPT := """
window.polisimKeep = window.polisimKeep || {
	state: 'idle', serial: 0,
	watch(store, path, size, tail, label, waitMs) {
		const me = ++this.serial;
		const since = Date.now();
		this.state = 'waiting';
		window.onbeforeunload = (e) => { e.preventDefault(); e.returnValue = ''; return ''; };
		const done = (state) => {
			if (me !== this.serial) return;
			this.state = state;
			window.onbeforeunload = null;
			if (state === 'kept') window.polisimSaved = label;
		};
		const hex = (b) => Array.from(new Uint8Array(b.buffer, b.byteOffset, b.byteLength), (x) => x.toString(16).padStart(2, '0')).join('');
		const again = () => setTimeout(look, 200);
		const look = () => {
			if (me !== this.serial) return;
			if ((window.polisimSyncFailed || 0) >= since || Date.now() - since > waitMs) return done('failed');
			let req;
			try { req = indexedDB.open(store); } catch (e) { return done('failed'); }
			req.onupgradeneeded = () => req.transaction.abort();
			req.onerror = (e) => { e.preventDefault(); again(); };
			req.onsuccess = () => {
				const db = req.result;
				try {
					const get = db.transaction('FILE_DATA').objectStore('FILE_DATA').get(path);
					get.onsuccess = () => {
						db.close();
						const c = get.result && get.result.contents;
						if (c && c.length === size && hex(c.subarray(size - tail.length / 2)) === tail) done('kept');
						else again();
					};
					get.onerror = (e) => { e.preventDefault(); db.close(); again(); };
				} catch (e) { db.close(); again(); }
			};
		};
		look();
	},
};
"""

static var _installed := false


## Whether this build keeps files in a browser's storage that may fail: the web build.
static func wanted() -> bool:
	return OS.has_feature("web")


## Whether the browser keeps user:// at all (false where storage is blocked or missing).
static func persistent() -> bool:
	return not wanted() or OS.is_userfs_persistent()


## Stage S46.1: the file of the save at each month's end, beside the player's own save `path`.
## The two are kept apart, so the player's own save stays at the month they chose.
static func month_save(path: String) -> String:
	return path.get_basename() + "-month.psave"


## Stage S46.1: the month a save holds, kept beside it in a small file ("" when not known).
static func label_of(path: String) -> String:
	return FileAccess.get_file_as_string(path + ".txt").strip_edges() if FileAccess.file_exists(path + ".txt") else ""


static func set_label(path: String, label: String) -> void:
	var file := FileAccess.open(path + ".txt", FileAccess.WRITE)
	if file != null:
		file.store_string(label + "\n")
		file.close()


## Starts looking for the file at `path`, as it is now, in the browser's storage; `label` is the
## month it holds, which the page shows if the game stops. state() gives the answer.
static func watch(path: String, label: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < TAIL:
		_eval("window.polisimKeep && (window.polisimKeep.state = 'failed');")
		return
	var size := file.get_length()
	file.seek(size - TAIL)
	var tail := file.get_buffer(TAIL).hex_encode()
	file.close()
	_eval("window.polisimKeep.watch(%s, %s, %d, %s, %s, %d);" % [JSON.stringify(STORE), JSON.stringify(path), size, JSON.stringify(tail), JSON.stringify(label), WAIT_MS])


## "waiting", "kept" or "failed" for the last file watched ("idle" before any).
static func state() -> String:
	return str(_eval("window.polisimKeep ? window.polisimKeep.state : 'idle'"))


static func _eval(code: String) -> Variant:
	if not _installed:
		JavaScriptBridge.eval(SCRIPT, true)
		_installed = true
	return JavaScriptBridge.eval(code, true)
