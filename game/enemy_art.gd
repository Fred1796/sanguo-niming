class_name EnemyArt
extends RefCounted


static func path_for(record: Dictionary, category: String = "") -> String:
	var record_id := str(record.get("id", ""))
	if record_id.is_empty():
		return ""
	var directory := category
	if directory.is_empty():
		match str(record.get("record_type", "")):
			"unit":
				directory = "units"
			"formation":
				directory = "formations"
			"spell":
				directory = "spells"
			_:
				return ""
	return "res://assets/enemy_art/%s/%s.png" % [directory, record_id]


static func texture_for(record: Dictionary, category: String = "") -> Texture2D:
	var path := path_for(record, category)
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


static func make_texture_rect(
	record: Dictionary,
	category: String = "",
	node_prefix: String = "EnemyArt"
) -> TextureRect:
	var texture := texture_for(record, category)
	if texture == null:
		return null
	var art := TextureRect.new()
	art.name = "%s_%s" % [node_prefix, str(record.get("id", "unknown"))]
	art.texture = texture
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return art
