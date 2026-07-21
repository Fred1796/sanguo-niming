extends SceneTree

const CardArtScript := preload("res://game/card_art.gd")
const DataRepositoryScript := preload("res://game/data_repository.gd")

var failed := false


func _init() -> void:
	var repository = DataRepositoryScript.new()
	_expect(repository.load_all(), "卡图测试无法加载正式数据。")
	if failed:
		quit(1)
		return

	var cards: Array = repository.get_all("cards")
	var souls: Array = repository.get_all("souls")
	_expect(cards.size() == 60, "正式卡牌应为60张，实际为%d。" % cards.size())
	_expect(souls.size() == 14, "正式将魂应为14张，实际为%d。" % souls.size())
	var paths := {}
	var directory_counts := {}
	for card in cards:
		_check_art(card, "cards")
		_record_path(CardArtScript.path_for(card), paths, directory_counts)
	for soul in souls:
		_check_art(soul, "souls")
		_record_path(CardArtScript.path_for(soul), paths, directory_counts)

	_expect(paths.size() == 74, "74张卡牌必须各自映射到唯一图片，实际唯一映射为%d。" % paths.size())
	var expected_counts := {
		"corps": 26,
		"tactics": 20,
		"formations": 2,
		"leaders": 12,
		"souls": 10,
		"awakened_souls": 4,
	}
	for directory in expected_counts:
		_expect(
			int(directory_counts.get(directory, 0)) == int(expected_counts[directory]),
			"%s 卡图数量应为%d，实际为%d。" % [
				directory,
				int(expected_counts[directory]),
				int(directory_counts.get(directory, 0)),
			]
		)
	var sample := repository.get_item("souls", "xiahou_dun_god")
	var art := CardArtScript.make_texture_rect(sample)
	_expect(art != null, "卡图工厂没有为有效卡牌创建 TextureRect。")
	if art != null:
		_expect(art.name == "CardArt_xiahou_dun_god", "卡图控件缺少稳定节点名。")
		_expect(art.texture != null, "卡图控件没有加载纹理。")
		_expect(
			art.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED,
			"卡图必须完整居中显示，不能使用会裁掉人物的 COVERED 模式。"
		)
		_expect(
			art.expand_mode == TextureRect.EXPAND_IGNORE_SIZE,
			"卡图纹理不应反向撑大卡牌布局。"
		)
		_expect(art.mouse_filter == Control.MOUSE_FILTER_IGNORE, "卡图不能截断卡牌交互。")
		art.free()

	if failed:
		quit(1)
		return
	print("CARD_ART_TEST_OK mapping=74 full_figure_mode=centered")
	quit(0)


func _check_art(card: Dictionary, collection: String) -> void:
	var path := CardArtScript.path_for(card)
	_expect(not path.is_empty(), "%s/%s 没有卡图路径。" % [collection, card.get("id", "")])
	_expect(ResourceLoader.exists(path), "%s/%s 的卡图不存在：%s" % [collection, card.get("id", ""), path])
	if ResourceLoader.exists(path):
		_expect(load(path) is Texture2D, "%s 不是可用纹理。" % path)


func _record_path(path: String, paths: Dictionary, directory_counts: Dictionary) -> void:
	_expect(not paths.has(path), "卡图路径重复映射：%s" % path)
	paths[path] = true
	var directory := path.get_base_dir().get_file()
	directory_counts[directory] = int(directory_counts.get(directory, 0)) + 1


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	failed = true
	push_error(message)
