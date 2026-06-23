class_name SaveService
extends RefCounted

const DEFAULT_SAVE_PATH := "user://run_save_v1.json"
const RunStateScript := preload("res://game/run_state.gd")

var last_error := ""
var save_path := DEFAULT_SAVE_PATH


func _init(custom_save_path := "") -> void:
	if not str(custom_save_path).is_empty():
		save_path = str(custom_save_path)


func has_save() -> bool:
	return FileAccess.file_exists(save_path)


func save_state(state: RunState) -> bool:
	last_error = ""
	state.last_saved_at_unix = int(Time.get_unix_time_from_system())
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		last_error = "无法写入自动存档：%s。" % save_path
		return false
	file.store_string(JSON.stringify(state.to_dict(), "\t"))
	file.flush()
	return true


func load_state(repository: DataRepository) -> Variant:
	last_error = ""
	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		last_error = "无法读取自动存档。"
		return null

	var parser := JSON.new()
	var parse_error := parser.parse(file.get_as_text())
	if parse_error != OK or not parser.data is Dictionary:
		last_error = "自动存档损坏，无法解析。"
		return null

	var state = RunStateScript.new()
	if not state.load_from_dict(parser.data, repository):
		last_error = state.load_error
		return null
	return state


func delete_save() -> bool:
	last_error = ""
	if not has_save():
		return true
	var absolute_path := ProjectSettings.globalize_path(save_path)
	var error := DirAccess.remove_absolute(absolute_path)
	if error != OK:
		last_error = "无法删除旧存档。"
		return false
	return true


func save_path_for_display() -> String:
	return ProjectSettings.globalize_path(save_path)
