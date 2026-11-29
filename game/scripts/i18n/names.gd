

extends Node

const CSV_PATH := "res://i18n/actor_names_de.csv"
const CSV_ZH := "res://i18n/actor_names_zh.csv"

var _de := {}
var _zh := {}
var _loaded := false


func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_read(CSV_PATH, _de)
	_read(CSV_ZH, _zh)


func _read(path: String, into: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	f.get_csv_line()
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() >= 2 and row[0] != "":
			into[row[0]] = row[1]


func of(t: Dictionary) -> String:
	_load()
	var key := str(t.get("name", ""))
	if Lang.is_de() and _de.has(key):
		return _de[key]
	if Lang.is_zh() and _zh.has(key):
		return _zh[key]
	return str(t.get("display_name", key))


func of_key(key: String, fallback: String = "") -> String:
	_load()
	if Lang.is_de() and _de.has(key):
		return _de[key]
	if Lang.is_zh() and _zh.has(key):
		return _zh[key]
	return fallback if fallback != "" else key
