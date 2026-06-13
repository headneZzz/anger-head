class_name SettingsStore
extends Object

# Глобальные настройки, живут в user://settings.cfg

static var sensitivity := 1.0
static var volume := 1.0
static var fisheye := 1.0
static var fullscreen := false
static var _loaded := false


static func load_settings() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load("user://settings.cfg") == OK:
		sensitivity = cfg.get_value("s", "sens", 1.0)
		volume = cfg.get_value("s", "volume", 1.0)
		fisheye = cfg.get_value("s", "fisheye", 1.0)
		fullscreen = cfg.get_value("s", "fullscreen", false)
	apply()


static func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("s", "sens", sensitivity)
	cfg.set_value("s", "volume", volume)
	cfg.set_value("s", "fisheye", fisheye)
	cfg.set_value("s", "fullscreen", fullscreen)
	cfg.save("user://settings.cfg")


static func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(clampf(volume, 0.001, 1.0)))
	if OS.get_environment("ANGER_TEST") == "1":
		return  # в автотестах окно не трогаем
	var mode := DisplayServer.window_get_mode()
	if fullscreen and mode != DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not fullscreen and mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
