class_name CardArt
extends RefCounted


static func path_for(card: Dictionary) -> String:
	var card_id := str(card.get("id", ""))
	if card_id.is_empty():
		return ""
	var directory := ""
	match str(card.get("type", "")):
		"corps":
			directory = "corps"
		"tactic":
			directory = "tactics"
		"formation":
			directory = "formations"
		"leader":
			directory = "leaders"
		"soul":
			directory = "awakened_souls" if bool(card.get("awakened", false)) else "souls"
		_:
			return ""
	return "res://assets/card_art/%s/%s.png" % [directory, card_id]


static func make_texture_rect(card: Dictionary) -> TextureRect:
	var path := path_for(card)
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var art := TextureRect.new()
	art.name = "CardArt_%s" % str(card.get("id", "unknown"))
	art.texture = load(path) as Texture2D
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# The generated paintings are 4:3. Centered containment keeps the full figure,
	# weapon and mount visible even when a compact card window is not exactly 4:3.
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return art
