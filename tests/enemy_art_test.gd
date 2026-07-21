extends SceneTree

const DataRepositoryScript := preload("res://game/data_repository.gd")

var failed := false


func _init() -> void:
	var repository = DataRepositoryScript.new()
	_expect(repository.load_all(), "敌方美术测试无法加载正式数据。")
	if failed:
		quit(1)
		return

	var expected_paths := []
	for enemy in repository.get_all("enemies"):
		var record_type := str(enemy.get("record_type", ""))
		if not ["unit", "formation", "spell"].has(record_type):
			continue
		expected_paths.append("res://assets/enemy_art/%ss/%s.png" % [
			record_type,
			str(enemy.get("id", "")),
		])
	for boss in repository.get_all("bosses"):
		expected_paths.append("res://assets/enemy_art/bosses/%s.png" % str(boss.get("id", "")))

	_expect(expected_paths.size() == 28, "敌方战斗美术应映射28张图片，实际为%d张。" % expected_paths.size())
	var unique_paths := {}
	for path in expected_paths:
		_expect(not unique_paths.has(path), "敌方美术路径重复：%s" % path)
		unique_paths[path] = true
		_expect(ResourceLoader.exists(path), "敌方美术不存在：%s" % path)
		if not ResourceLoader.exists(path):
			continue
		var texture := load(path) as Texture2D
		_expect(texture != null, "敌方美术不是可用纹理：%s" % path)
		if texture == null:
			continue
		var is_boss: bool = str(path).contains("/bosses/")
		var expected_size := Vector2i(1086, 1448) if is_boss else Vector2i(1448, 1086)
		_expect(
			Vector2i(texture.get_width(), texture.get_height()) == expected_size,
			"敌方美术尺寸错误：%s，应为%s。" % [path, expected_size]
		)

	_expect(FileAccess.file_exists("res://game/enemy_art.gd"), "缺少EnemyArt资源加载助手。")

	if failed:
		quit(1)
		return
	print("ENEMY_ART_TEST_OK mapping=28 landscape=25 portrait=3")
	quit(0)


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	failed = true
	push_error(message)
