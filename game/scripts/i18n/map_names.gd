class_name MapNames
extends RefCounted

const PATH := "res://i18n/maps_zh.json"

static var _zh := {}
static var _loaded := false


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if data is Dictionary:
		_zh = data


static func title(slug: String, fallback: String) -> String:
	if not Lang.is_zh():
		return fallback
	_load()
	var v := str(_zh.get(slug, ""))
	return v if v != "" else fallback
