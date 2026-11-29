class_name MapNames
extends RefCounted

const PATH_ZH := "res://i18n/maps_zh.json"
const PATH_EN := "res://i18n/maps_en.json"

static var _zh := {}
static var _en := {}
static var _loaded := false


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_zh = _read(PATH_ZH)
	_en = _read(PATH_EN)


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}


static func title(slug: String, fallback: String) -> String:
	_load()
	# 内容包生成的 index.json 里可能已经写入了某种语言的标题，
	# 这里按当前语言重新取，保证跟随语言设置。
	if Lang.is_zh():
		var z := str(_zh.get(slug, ""))
		return z if z != "" else fallback
	var e := str(_en.get(slug, ""))
	return e if e != "" else fallback
