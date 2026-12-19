extends RefCounted

## Emitted on the main thread, with an empty message if the save succeeded.
signal background_save_finished(message: String)

const VERSION := 3
# The JSON saves from before the database kept their own format version.
const LEGACY_VERSION := 1
const MAX_SPEED := 210.0
const MAX_MONEY := 1000000000
const BIKE_TIERS := 3
const BIKE_COLORS := 8
var path := "user://commute.sqlite"
var legacy_path := "user://commute-save.json"
var error := ""
var _thread: Thread
# The newest progress to arrive while an earlier save was still being written.
var _queued: Dictionary = {}


func exists() -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(legacy_path)


## Writes progress without holding up the ride. Call poll() to collect the result.
func save_in_background(data: Dictionary) -> bool:
	error = ""
	if not _validate(data):
		return false
	if _thread != null:
		_queued = data.duplicate()
		return true
	return _start(data.duplicate())


## Reports a finished background save and starts the next one. Never waits.
func poll() -> void:
	if _thread != null and not _thread.is_alive():
		_collect()


## Waits until background saving is done, so the file holds the latest progress.
func finish() -> void:
	while _thread != null:
		_collect()


func _start(data: Dictionary) -> bool:
	# The thread gets its own object, so no state is shared with the game.
	var writer: RefCounted = get_script().new()
	writer.path = path
	writer.legacy_path = legacy_path
	_thread = Thread.new()
	var result := _thread.start(func() -> String: return "" if writer.save(data) else writer.error, Thread.PRIORITY_LOW)
	if result != OK:
		_thread = null
		error = "Could not start saving: " + error_string(result)
		return false
	return true


func _collect() -> void:
	var message: String = _thread.wait_to_finish()
	_thread = null
	var next := _queued
	_queued = {}
	if not next.is_empty() and not _start(next):
		message = error
	background_save_finished.emit(message)


func save(data: Dictionary) -> bool:
	# Anything still queued is older than this.
	_queued = {}
	finish()
	error = ""
	if not _validate(data):
		return false
	var db := _open_database()
	if db == null:
		return false
	var success: bool = db.query_with_bindings(
		"INSERT INTO progress (id, distance, speed, player_x, is_returning, finished, crashes, money, bikes_owned, bike, color) VALUES (1, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?) ON CONFLICT(id) DO UPDATE SET distance=excluded.distance, speed=excluded.speed, player_x=excluded.player_x, is_returning=excluded.is_returning, finished=excluded.finished, crashes=excluded.crashes, money=excluded.money, bikes_owned=excluded.bikes_owned, bike=excluded.bike, color=excluded.color;",
		[data.distance, data.speed, data.player_x, int(data.returning), int(data.finished), data.crashes, data.money, data.bikes_owned, data.bike, data.color])
	if not success:
		error = "Could not write progress: " + db.error_message
	return _close_database(db) and success


func load_game() -> Dictionary:
	finish()
	error = ""
	if FileAccess.file_exists(path):
		var db := _open_database()
		if db == null:
			return {}
		var success: bool = db.query("SELECT distance, speed, player_x, is_returning, finished, crashes, money, bikes_owned, bike, color FROM progress WHERE id = 1;")
		if not success:
			error = "Could not read progress: " + db.error_message
		var rows: Array = db.query_result if success else []
		if not _close_database(db) or not success:
			return {}
		if not rows.is_empty():
			var data: Dictionary = rows[0]
			if data.is_returning not in [0, 1] or data.finished not in [0, 1]:
				error = "Save file contains invalid trip state."
				return {}
			data["returning"] = bool(data.is_returning)
			data.erase("is_returning")
			data.finished = bool(data.finished)
			return data if _validate(data) else {}
	if FileAccess.file_exists(legacy_path):
		var legacy := _load_legacy()
		if not error.is_empty():
			return {}
		if not save(legacy):
			error = "Could not migrate the existing save: " + error
			return {}
		return legacy
	error = "No saved game was found."
	return {}


func _open_database() -> Object:
	if not ClassDB.class_exists("SQLite"):
		error = "SQLite extension is not available."
		return null
	var db: Object = ClassDB.instantiate("SQLite")
	db.path = path
	db.verbosity_level = 0
	if not db.open_db():
		error = "Could not open database: " + db.error_message
		return null
	if not db.query("PRAGMA user_version;"):
		error = "Could not read database version: " + db.error_message
		_close_database(db)
		return null
	var version: int = int(db.query_result[0].user_version)
	if version > VERSION:
		error = "Save database version %d is not supported." % version
		_close_database(db)
		return null
	if version < VERSION:
		if not db.query("BEGIN IMMEDIATE;"):
			error = "Could not begin database setup: " + db.error_message
			_close_database(db)
			return null
		var statements: Array[String] = []
		if version == 0:
			statements.append("CREATE TABLE IF NOT EXISTS progress (id INTEGER PRIMARY KEY CHECK(id = 1), distance REAL NOT NULL, speed REAL NOT NULL, player_x REAL NOT NULL, is_returning INTEGER NOT NULL CHECK(is_returning IN (0, 1)), finished INTEGER NOT NULL CHECK(finished IN (0, 1)), crashes INTEGER NOT NULL, money INTEGER NOT NULL DEFAULT 0, bikes_owned INTEGER NOT NULL DEFAULT 0, bike INTEGER NOT NULL DEFAULT 0, color INTEGER NOT NULL DEFAULT 0);")
			statements.append("CREATE TABLE IF NOT EXISTS settings (key TEXT PRIMARY KEY, value TEXT NOT NULL);")
		else:
			# Older saves keep their ride. Version 1 had no money or bikes, and neither
			# it nor version 2 had a paint colour.
			if version == 1:
				statements.append("ALTER TABLE progress ADD COLUMN money INTEGER NOT NULL DEFAULT 0;")
				statements.append("ALTER TABLE progress ADD COLUMN bikes_owned INTEGER NOT NULL DEFAULT 0;")
				statements.append("ALTER TABLE progress ADD COLUMN bike INTEGER NOT NULL DEFAULT 0;")
			statements.append("ALTER TABLE progress ADD COLUMN color INTEGER NOT NULL DEFAULT 0;")
		statements.append("PRAGMA user_version = %d;" % VERSION)
		statements.append("COMMIT;")
		for statement in statements:
			if not db.query(statement):
				error = "Could not initialise database: " + db.error_message
				if not db.query("ROLLBACK;"):
					error += " Rollback failed: " + db.error_message
				_close_database(db)
				return null
	return db


func _close_database(db: Object) -> bool:
	if not db.close_db():
		var close_error: String = "Could not close database: " + db.error_message
		error = close_error if error.is_empty() else error + " " + close_error
		return false
	return true


func _load_legacy() -> Dictionary:
	var file := FileAccess.open(legacy_path, FileAccess.READ)
	if file == null:
		error = "Could not open save file: %s" % error_string(FileAccess.get_open_error())
		return {}
	var content := file.get_as_text()
	var read_error := file.get_error()
	file.close()
	if read_error != OK and read_error != ERR_FILE_EOF:
		error = "Could not read save file: %s" % error_string(read_error)
		return {}
	var parser := JSON.new()
	if parser.parse(content) != OK:
		error = "Save file is not valid JSON."
		return {}
	var root: Variant = parser.data
	if not root is Dictionary or root.get("version") != LEGACY_VERSION or not root.get("game") is Dictionary:
		error = "Save file format or version is unsupported."
		return {}
	var game: Dictionary = root["game"]
	# Saves from before money and bikes existed start with neither.
	for key in ["money", "bikes_owned", "bike", "color"]:
		if not game.has(key):
			game[key] = 0
	return game if _validate(game) else {}


func _validate(game: Dictionary) -> bool:
	for key in ["distance", "speed", "player_x", "crashes", "money", "bikes_owned", "bike", "color"]:
		if not game.has(key) or not (game[key] is int or game[key] is float):
			error = "Save file has an invalid %s value." % key
			return false
	for key in ["returning", "finished"]:
		if not game.has(key) or not game[key] is bool:
			error = "Save file has an invalid %s value." % key
			return false
	if not is_finite(float(game.distance)) or not is_finite(float(game.speed)) or not is_finite(float(game.player_x)) or not is_finite(float(game.crashes)):
		error = "Save file contains non-finite values."
		return false
	if game.distance < 0 or game.distance > 7500 or game.speed < 0 or game.speed > MAX_SPEED or game.player_x < -18.0 or game.player_x > 21.0 or game.crashes < 0 or game.crashes > 1000000 or floor(game.crashes) != game.crashes:
		error = "Save file contains out-of-range values."
		return false
	for key in ["money", "bikes_owned", "bike", "color"]:
		if not is_finite(float(game[key])) or floor(game[key]) != game[key]:
			error = "Save file has an invalid %s value." % key
			return false
	if game.money < 0 or game.money > MAX_MONEY or game.bikes_owned < 0 or game.bikes_owned >= BIKE_TIERS or game.bike < 0 or game.bike > game.bikes_owned or game.color < 0 or game.color >= BIKE_COLORS:
		error = "Save file contains out-of-range money, bikes or paint."
		return false
	return true
