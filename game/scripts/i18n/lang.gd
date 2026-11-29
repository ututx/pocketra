

extends Node

const SETTINGS := "user://settings.cfg"
const DEFAULT_LOCALE := "en"
const SUPPORTED := ["de", "en", "zh"]


func _init() -> void:
	TranslationServer.set_locale(_detect())


func _detect() -> String:
	var args := OS.get_cmdline_user_args()
	var k := args.find("--lang")
	if k >= 0 and k + 1 < args.size() and args[k + 1] in SUPPORTED:
		return args[k + 1]
	var cfg := ConfigFile.new()
	if UserSettings.read(cfg) == OK and cfg.has_section_key("general", "language"):
		var v := str(cfg.get_value("general", "language", ""))
		if v in SUPPORTED:
			return v
	var sys := OS.get_locale_language()
	if sys == "de":
		return "de"
	if sys == "zh":
		return "zh"
	return DEFAULT_LOCALE


func is_de() -> bool:
	return TranslationServer.get_locale().begins_with("de")


func is_zh() -> bool:
	return TranslationServer.get_locale().begins_with("zh")


func code() -> String:
	if is_zh():
		return "zh"
	return "de" if is_de() else "en"


func set_language(new_code: String) -> void:
	if not (new_code in SUPPORTED):
		return
	TranslationServer.set_locale(new_code)
	var cfg := ConfigFile.new()
	UserSettings.read(cfg)
	cfg.set_value("general", "language", new_code)
	UserSettings.write(cfg)
