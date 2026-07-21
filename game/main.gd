extends Control

const DataRepositoryScript := preload("res://game/data_repository.gd")
const RunStateScript := preload("res://game/run_state.gd")
const SaveServiceScript := preload("res://game/save_service.gd")
const CityMapScript := preload("res://game/city_map.gd")
const NodeOfferGeneratorScript := preload("res://game/node_offer_generator.gd")
const BattleStateScript := preload("res://game/battle_state.gd")
const CardRewardGeneratorScript := preload("res://game/card_reward_generator.gd")
const EquipmentRewardGeneratorScript := preload("res://game/equipment_reward_generator.gd")
const RecruitGeneratorScript := preload("res://game/recruit_generator.gd")
const ShopGeneratorScript := preload("res://game/shop_generator.gd")
const EncounterGeneratorScript := preload("res://game/encounter_generator.gd")
const BattleDragButtonScript := preload("res://game/battle_drag_button.gd")
const BattleHandViewScript := preload("res://game/battle_hand_view.gd")
const UISkinScript := preload("res://game/ui_skin.gd")
const CardArtScript := preload("res://game/card_art.gd")
const EnemyArtScript := preload("res://game/enemy_art.gd")
const BattleUnitFaceScript := preload("res://game/battle_unit_face.gd")

const COLOR_BG := Color("#0B0E12")
const COLOR_SURFACE := Color("#12171C")
const COLOR_SURFACE_ALT := Color("#191F25")
const COLOR_BORDER := Color("#41413F")
const COLOR_TEXT := Color("#EEE7D8")
const COLOR_MUTED := Color("#A6A49D")
const COLOR_GOLD := Color("#C79A47")
const COLOR_BLUE := Color("#3E6F91")
const COLOR_RED := Color("#A84D45")
const COLOR_GREEN := Color("#4F7765")
const COLOR_IRON_DEEP := Color("#0D1115")
const COLOR_IRON := Color("#171B20")
const COLOR_IRON_RAISED := Color("#22272D")
const COLOR_BRASS_DARK := Color("#735B32")
const COLOR_PARCHMENT := Color("#E9E0CF")
const COLOR_INK := Color("#282B2F")
const QUALITY_NAMES := {
	"common": "普通",
	"rare": "稀有",
	"epic": "史诗",
	"legendary": "传奇",
	"destiny": "天命",
}
const QUALITY_COLORS := {
	"common": Color("#C7CFD8"),
	"rare": Color("#4E9DD6"),
	"epic": Color("#A66AD4"),
	"legendary": Color("#D8AA4A"),
	"destiny": Color("#D34B52"),
}
const FACTION_NAMES := {
	"neutral": "中立",
	"wei": "魏",
	"shu": "蜀",
	"wu": "吴",
	"qun": "群",
}
const POSITION_NAMES := {
	"none": "无",
	"front": "前军",
	"rear": "后援",
}
const KEYWORD_HELP := {
	"guard": "护卫：每回合第一次受到伤害-1，正伤害最低为1，并阻止破阵溢出。",
	"ranged": "远射：在后援位可攻击敌方前军，且不会受到反击伤害。",
	"raid": "奇袭：在前军位攻击时，可越过前军攻击敌方后援。",
	"rush": "突击：打出当回合即可攻击，但通常不能直接攻击城防。",
	"relentless": "连战：该单位一回合可以攻击两次。",
	"breach": "破阵：主动攻击、存活并击杀敌方前军时，对敌方城防/军心造成额外伤害；防守反击不触发。",
	"sleeping": "沉睡：刚登场或被震慑的单位本回合不能攻击。",
	"stunned": "震慑：下次准备攻击时改为沉睡，跳过一次攻击机会。",
	"momentum": "战势：从-3到+3。正值偏主动，负值偏败势。",
	"press": "压阵：战势为+3。回合开始可选择额外军令或抽牌。",
	"advantage": "胜势：战势为+1或+2。每个我方回合首次前军主动攻击伤害+1。",
	"disadvantage": "败势：战势为-1或-2。每个我方回合首次前军主动攻击伤害-1且最低1；首次计策伤害+1。",
	"deadlock": "死局：战势为-3。从死局回升会触发逆命奖励。",
	"store": "蓄势：回合结束时保留下回合可用的军令，普通蓄势最多2。",
	"foresight": "预见：查看牌堆顶一张牌，可保留在牌顶或置于牌底。",
	"death": "阵亡：单位死亡时触发的效果。",
	"pursuit": "追击：主动击杀敌方单位后触发的效果。",
	"alone": "独战：我方没有其他前军时触发的效果。",
	"comrade": "同袍：场上存在其他我方军团时触发的效果。",
	"inspire": "振奋：恢复军心时触发的效果。",
	"seize": "夺势：战势提高时触发的效果。",
}

var repository: DataRepository
var save_service: SaveService
var run_state: RunState
var node_generator: NodeOfferGenerator
var card_reward_generator: CardRewardGenerator
var equipment_reward_generator: EquipmentRewardGenerator
var recruit_generator: RecruitGenerator
var shop_generator: ShopGenerator
var encounter_generator: EncounterGenerator
var battle: BattleState
var battle_selection: Dictionary = {}
var battle_detail_host: VBoxContainer
var battle_hover_detail: Dictionary = {}
var battle_pinned_detail: Dictionary = {}
var battle_reward_summary: Dictionary = {}
var rest_result_summary: Dictionary = {}

var content_host: MarginContainer
var outgame_backdrop: TextureRect
var outgame_backdrop_veil: ColorRect
var footer_label: Label
var build_label: Label
var app_header: HBoxContainer
var app_separator: HSeparator
var app_footer: HBoxContainer
var city_detail_label: Label
var overwrite_dialog: ConfirmationDialog
var delete_card_dialog: ConfirmationDialog
var soul_awakening_dialog: ConfirmationDialog
var message_dialog: AcceptDialog
var pending_delete_card_id := ""
var pending_delete_context := ""
var pending_soul_awakening_id := ""
var pending_soul_awakening_path := ""
var card_codex_type_filter := "all"
var card_codex_faction_filter := "all"
var card_codex_rarity_filter := "all"
var battle_drop_targets: Array[BattleDragButton] = []


func _ready() -> void:
	var app_theme := Theme.new()
	app_theme.default_font = UISkinScript.body_font()
	app_theme.default_font_size = 14
	theme = app_theme
	repository = DataRepositoryScript.new()
	save_service = SaveServiceScript.new()
	_build_application_shell()
	_build_dialogs()

	if not repository.load_all():
		_show_data_error()
		return
	node_generator = NodeOfferGeneratorScript.new(repository)
	card_reward_generator = CardRewardGeneratorScript.new(repository)
	equipment_reward_generator = EquipmentRewardGeneratorScript.new(repository)
	recruit_generator = RecruitGeneratorScript.new(repository)
	shop_generator = ShopGeneratorScript.new(repository)
	encounter_generator = EncounterGeneratorScript.new(repository)
	show_title_screen()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if run_state != null:
			save_service.save_state(run_state)
		get_tree().quit()


func _build_application_shell() -> void:
	outgame_backdrop = TextureRect.new()
	outgame_backdrop.name = "OutgameBackdrop"
	outgame_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	outgame_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	outgame_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	outgame_backdrop.texture = load("res://assets/ui/command_tent_table.png") as Texture2D
	outgame_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(outgame_backdrop)

	outgame_backdrop_veil = ColorRect.new()
	outgame_backdrop_veil.name = "OutgameBackdropVeil"
	outgame_backdrop_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	outgame_backdrop_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(outgame_backdrop_veil)
	_set_title_background_brightness(false)

	var safe_margin := MarginContainer.new()
	safe_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	safe_margin.add_theme_constant_override("margin_left", 26)
	safe_margin.add_theme_constant_override("margin_top", 18)
	safe_margin.add_theme_constant_override("margin_right", 26)
	safe_margin.add_theme_constant_override("margin_bottom", 16)
	add_child(safe_margin)

	var shell := VBoxContainer.new()
	shell.add_theme_constant_override("separation", 10)
	safe_margin.add_child(shell)

	app_header = HBoxContainer.new()
	app_header.name = "AppHeader"
	app_header.custom_minimum_size = Vector2(0, 44)
	shell.add_child(app_header)

	var brand := Label.new()
	brand.text = "三国：逆命"
	brand.add_theme_font_size_override("font_size", 30)
	brand.add_theme_color_override("font_color", COLOR_TEXT)
	brand.add_theme_font_override("font", UISkinScript.heading_font())
	app_header.add_child(brand)

	var subtitle := Label.new()
	subtitle.text = "  天命劫"
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.add_theme_color_override("font_color", COLOR_GOLD)
	subtitle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	app_header.add_child(subtitle)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app_header.add_child(spacer)

	build_label = Label.new()
	build_label.text = "MVP v1 · 黄天之乱可玩切片"
	build_label.add_theme_font_size_override("font_size", 14)
	build_label.add_theme_color_override("font_color", COLOR_MUTED)
	build_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	app_header.add_child(build_label)

	app_separator = HSeparator.new()
	app_separator.name = "AppSeparator"
	app_separator.add_theme_color_override("separator", COLOR_BORDER)
	shell.add_child(app_separator)

	content_host = MarginContainer.new()
	content_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.add_child(content_host)

	app_footer = HBoxContainer.new()
	app_footer.name = "AppFooter"
	app_footer.custom_minimum_size = Vector2(0, 26)
	shell.add_child(app_footer)

	footer_label = Label.new()
	footer_label.text = "正在初始化..."
	footer_label.add_theme_font_size_override("font_size", 14)
	footer_label.add_theme_color_override("font_color", COLOR_MUTED)
	footer_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app_footer.add_child(footer_label)

	var spec_label := Label.new()
	spec_label.text = "规则基线：MVP Spec v1.0"
	spec_label.add_theme_font_size_override("font_size", 13)
	spec_label.add_theme_color_override("font_color", Color("#7F8D9C"))
	app_footer.add_child(spec_label)


func _build_dialogs() -> void:
	overwrite_dialog = ConfirmationDialog.new()
	overwrite_dialog.title = "开始新局"
	overwrite_dialog.dialog_text = "当前已有自动存档。开始新局会覆盖这局进度。"
	overwrite_dialog.ok_button_text = "覆盖并开始"
	overwrite_dialog.cancel_button_text = "取消"
	overwrite_dialog.confirmed.connect(show_leader_select)
	add_child(overwrite_dialog)
	_style_dialog_buttons(overwrite_dialog, UISkinScript.EMBER)

	delete_card_dialog = ConfirmationDialog.new()
	delete_card_dialog.title = "确认删牌"
	delete_card_dialog.ok_button_text = "支付并删除"
	delete_card_dialog.cancel_button_text = "取消"
	delete_card_dialog.confirmed.connect(_confirm_card_delete)
	add_child(delete_card_dialog)
	_style_dialog_buttons(delete_card_dialog, UISkinScript.EMBER)

	soul_awakening_dialog = ConfirmationDialog.new()
	soul_awakening_dialog.title = "确认觉醒"
	soul_awakening_dialog.ok_button_text = "完成觉醒"
	soul_awakening_dialog.cancel_button_text = "取消"
	soul_awakening_dialog.confirmed.connect(_confirm_soul_awakening)
	add_child(soul_awakening_dialog)
	_style_dialog_buttons(soul_awakening_dialog, UISkinScript.BRONZE)

	message_dialog = AcceptDialog.new()
	message_dialog.title = "提示"
	message_dialog.ok_button_text = "知道了"
	add_child(message_dialog)
	_style_dialog_buttons(message_dialog, UISkinScript.BRONZE)


func _style_dialog_buttons(dialog: AcceptDialog, accent: Color) -> void:
	var panel_style := UISkinScript.panel_style(
		Color("#17130F"),
		UISkinScript.BRONZE_DARK,
		2,
		Vector2(18, 16),
		2
	)
	dialog.add_theme_stylebox_override("panel", panel_style)
	var ok_button := dialog.get_ok_button()
	ok_button.custom_minimum_size = Vector2(132, 42)
	UISkinScript.apply_button(ok_button, accent, true)
	if dialog is ConfirmationDialog:
		var cancel_button := (dialog as ConfirmationDialog).get_cancel_button()
		cancel_button.custom_minimum_size = Vector2(108, 42)
		UISkinScript.apply_button(cancel_button, UISkinScript.BRONZE_DARK)


func show_title_screen() -> void:
	run_state = null
	battle = null
	battle_selection = {}
	rest_result_summary = {}
	pending_delete_card_id = ""
	pending_delete_context = ""
	build_label.text = "MVP v1 · 黄天之乱可玩切片"
	_clear_content()
	_set_shell_chrome_visible(false)
	_set_title_background_brightness(true)

	var stage := Control.new()
	stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	content_host.add_child(stage)

	var box := VBoxContainer.new()
	box.name = "TitleCommandColumn"
	box.anchor_left = 0.25
	box.anchor_top = 0.09
	box.anchor_right = 0.75
	box.anchor_bottom = 0.91
	box.add_theme_constant_override("separation", 10)
	stage.add_child(box)

	var eyebrow := Label.new()
	eyebrow.text = "神话三国  /  牌组构筑  /  三十次抉择"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.add_theme_font_size_override("font_size", 13)
	eyebrow.add_theme_color_override("font_color", UISkinScript.BRONZE_BRIGHT)
	box.add_child(eyebrow)

	var title := Label.new()
	title.text = "三国：逆命"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UISkinScript.heading_font())
	title.add_theme_font_size_override("font_size", 58)
	title.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "天命劫  ·  黄天之乱"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_override("font", UISkinScript.heading_font())
	subtitle.add_theme_font_size_override("font_size", 24)
	subtitle.add_theme_color_override("font_color", UISkinScript.BRONZE_BRIGHT)
	box.add_child(subtitle)

	var title_line := ColorRect.new()
	title_line.custom_minimum_size = Vector2(0, 2)
	title_line.color = Color(UISkinScript.BRONZE, 0.82)
	title_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(title_line)

	var description := Label.new()
	description.text = "从一座孤城起兵，在三十次抉择中收复天下。"
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.add_theme_font_size_override("font_size", 16)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(description)

	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(gap)

	var continue_button := _make_button("继续征途", COLOR_GREEN)
	continue_button.custom_minimum_size = Vector2(300, 52)
	continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UISkinScript.apply_button(continue_button, UISkinScript.JADE, true)
	continue_button.disabled = not save_service.has_save()
	continue_button.tooltip_text = "读取单槽自动存档。" if save_service.has_save() else "当前没有可继续的存档。"
	continue_button.pressed.connect(_continue_saved_run)
	box.add_child(continue_button)

	var new_game_button := _make_button("开始新局", COLOR_BLUE)
	new_game_button.custom_minimum_size = Vector2(300, 52)
	new_game_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UISkinScript.apply_button(new_game_button, UISkinScript.STORM, true)
	new_game_button.pressed.connect(_request_new_game)
	box.add_child(new_game_button)

	var codex_button := _make_button("卡牌图鉴", Color("#6A566C"))
	codex_button.custom_minimum_size = Vector2(300, 52)
	codex_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UISkinScript.apply_button(codex_button, UISkinScript.BRONZE_DARK)
	codex_button.tooltip_text = "局外查看当前数据文件中的全部玩家卡牌与将魂。"
	codex_button.pressed.connect(show_card_codex_screen)
	box.add_child(codex_button)

	var data_label := Label.new()
	data_label.text = repository.validation_summary()
	data_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	data_label.add_theme_font_size_override("font_size", 11)
	data_label.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(data_label)

	footer_label.text = "正式数据已通过启动校验。自动存档位置：%s" % save_service.save_path_for_display()


func _request_new_game() -> void:
	if save_service.has_save():
		overwrite_dialog.popup_centered(Vector2i(440, 180))
	else:
		show_leader_select()


func show_card_codex_screen() -> void:
	_clear_content()
	build_label.text = "局外 · 卡牌图鉴"
	card_codex_type_filter = "all"
	card_codex_faction_filter = "all"
	card_codex_rarity_filter = "all"
	_render_card_codex_screen()


func _render_card_codex_screen() -> void:
	_clear_content()

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	content_host.add_child(page)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	page.add_child(header)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_box)

	var heading := Label.new()
	heading.text = "卡牌图鉴"
	heading.add_theme_font_size_override("font_size", 28)
	heading.add_theme_color_override("font_color", COLOR_TEXT)
	title_box.add_child(heading)

	var count_label := Label.new()
	count_label.text = "卡牌 %d · 将魂 %d · 合计 %d" % [
		repository.get_all("cards").size(),
		repository.get_all("souls").size(),
		repository.get_all("cards").size() + repository.get_all("souls").size(),
	]
	count_label.add_theme_font_size_override("font_size", 16)
	count_label.add_theme_color_override("font_color", COLOR_GOLD)
	title_box.add_child(count_label)

	var back_button := _make_button("返回标题", Color("#3D4B59"))
	back_button.custom_minimum_size = Vector2(150, 44)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	back_button.pressed.connect(show_title_screen)
	header.add_child(back_button)

	page.add_child(_make_card_codex_filter_row("类型", [
		["all", "全部"],
		["corps", "军团"],
		["tactic", "计策"],
		["formation", "阵法"],
		["leader", "领袖"],
		["status", "状态"],
		["soul", "将魂"],
	], "type"))
	page.add_child(_make_card_codex_filter_row("阵营", [
		["all", "全部"],
		["wei", "魏"],
		["shu", "蜀"],
		["wu", "吴"],
		["qun", "群"],
		["neutral", "中立"],
	], "faction"))
	page.add_child(_make_card_codex_filter_row("品质", [
		["all", "全部"],
		["common", "普通"],
		["rare", "稀有"],
		["epic", "史诗"],
		["legendary", "传奇"],
		["destiny", "天命"],
	], "rarity"))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

	var shown_cards := _filtered_card_codex_entries()
	if shown_cards.is_empty():
		var empty_label := Label.new()
		empty_label.text = "当前筛选下没有卡牌。"
		empty_label.add_theme_font_size_override("font_size", 17)
		empty_label.add_theme_color_override("font_color", COLOR_MUTED)
		list.add_child(empty_label)
	else:
		for card in shown_cards:
			list.add_child(_make_card_codex_row(card))

	footer_label.text = "图鉴直接读取 data/cards.json 与 data/souls.json；只读查看，不写入存档。"


func _make_card_codex_filter_row(caption: String, options: Array, filter_kind: String) -> PanelContainer:
	var panel := _make_panel(COLOR_SURFACE_ALT)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)

	var label := Label.new()
	label.text = caption
	label.custom_minimum_size = Vector2(48, 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", COLOR_MUTED)
	row.add_child(label)

	for option in options:
		var option_id := str(option[0])
		var option_label := str(option[1])
		var active := _card_codex_filter_value(filter_kind) == option_id
		var button := _make_button(option_label, COLOR_GOLD.darkened(0.16) if active else Color("#465564"))
		button.custom_minimum_size = Vector2(74, 34)
		button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		button.add_theme_font_size_override("font_size", 13)
		button.disabled = active
		button.pressed.connect(_set_card_codex_filter.bind(filter_kind, option_id))
		row.add_child(button)
	return panel


func _card_codex_filter_value(filter_kind: String) -> String:
	match filter_kind:
		"type":
			return card_codex_type_filter
		"faction":
			return card_codex_faction_filter
		"rarity":
			return card_codex_rarity_filter
		_:
			return "all"


func _set_card_codex_filter(filter_kind: String, value: String) -> void:
	if value == "all":
		card_codex_type_filter = "all"
		card_codex_faction_filter = "all"
		card_codex_rarity_filter = "all"
		_render_card_codex_screen()
		return
	match filter_kind:
		"type":
			card_codex_type_filter = value
		"faction":
			card_codex_faction_filter = value
		"rarity":
			card_codex_rarity_filter = value
	_render_card_codex_screen()


func _filtered_card_codex_entries() -> Array:
	var entries := []
	for card_value in repository.get_all("cards"):
		var card: Dictionary = (card_value as Dictionary).duplicate(true)
		card["_codex_collection"] = "cards"
		entries.append(card)
	for soul_value in repository.get_all("souls"):
		var soul: Dictionary = (soul_value as Dictionary).duplicate(true)
		soul["_codex_collection"] = "souls"
		entries.append(soul)
	entries.sort_custom(_sort_card_codex_entries)

	var filtered := []
	for entry in entries:
		if not _card_codex_entry_matches(entry):
			continue
		filtered.append(entry)
	return filtered


func _sort_card_codex_entries(left: Dictionary, right: Dictionary) -> bool:
	var left_key := _card_codex_sort_key(left)
	var right_key := _card_codex_sort_key(right)
	for index in range(left_key.size()):
		if left_key[index] == right_key[index]:
			continue
		return left_key[index] < right_key[index]
	return false


func _card_codex_sort_key(card: Dictionary) -> Array:
	var type_order := {
		"corps": 0,
		"tactic": 1,
		"formation": 2,
		"leader": 3,
		"status": 4,
		"soul": 5,
	}
	var rarity_order := {
		"common": 0,
		"rare": 1,
		"epic": 2,
		"legendary": 3,
		"destiny": 4,
	}
	return [
		int(type_order.get(str(card.get("type", "")), 99)),
		int(rarity_order.get(str(card.get("rarity", "")), 99)),
		int(card.get("cost", 0)),
		str(card.get("faction", "")),
		str(card.get("id", "")),
	]


func _card_codex_entry_matches(card: Dictionary) -> bool:
	if card_codex_type_filter != "all" and str(card.get("type", "")) != card_codex_type_filter:
		return false
	if card_codex_faction_filter != "all" and str(card.get("faction", "")) != card_codex_faction_filter:
		return false
	if card_codex_rarity_filter != "all" and str(card.get("rarity", "")) != card_codex_rarity_filter:
		return false
	return true


func _make_card_codex_row(card: Dictionary) -> PanelContainer:
	var rarity := str(card.get("rarity", "common"))
	var rarity_color: Color = QUALITY_COLORS.get(rarity, COLOR_MUTED)
	var panel := _make_accent_panel(COLOR_SURFACE, rarity_color)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)

	var preview := _make_placeholder_card_face(
		card,
		int(card.get("cost", 0)),
		Vector2(190, 260),
		false
	)
	preview.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.add_child(preview)

	var text_box := VBoxContainer.new()
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.add_theme_constant_override("separation", 6)
	row.add_child(text_box)

	var title := Label.new()
	title.text = "%s  [%s]" % [str(card.get("name", "未知牌")), str(card.get("id", ""))]
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", rarity_color)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_box.add_child(title)

	var meta := Label.new()
	meta.text = _card_codex_meta_text(card)
	meta.add_theme_font_size_override("font_size", 14)
	meta.add_theme_color_override("font_color", COLOR_TEXT)
	meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_box.add_child(meta)

	var dev_fields := Label.new()
	dev_fields.text = _card_codex_developer_fields(card)
	dev_fields.add_theme_font_size_override("font_size", 13)
	dev_fields.add_theme_color_override("font_color", COLOR_MUTED)
	dev_fields.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_box.add_child(dev_fields)

	var description := Label.new()
	description.text = "规则文本：%s" % str(card.get("description", ""))
	description.add_theme_font_size_override("font_size", 15)
	description.add_theme_color_override("font_color", COLOR_TEXT)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_box.add_child(description)

	var keyword_text := _card_codex_keyword_text(card)
	if not keyword_text.is_empty():
		var keywords := Label.new()
		keywords.text = keyword_text
		keywords.add_theme_font_size_override("font_size", 13)
		keywords.add_theme_color_override("font_color", COLOR_MUTED)
		keywords.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text_box.add_child(keywords)
	return panel


func _card_codex_meta_text(card: Dictionary) -> String:
	var parts := [
		"ID: %s" % str(card.get("id", "")),
		"%d令" % int(card.get("cost", 0)),
		"类型: %s" % _card_type_name(str(card.get("type", ""))),
		"品质: %s" % str(QUALITY_NAMES.get(str(card.get("rarity", "")), str(card.get("rarity", "")))),
		"阵营: %s" % str(FACTION_NAMES.get(str(card.get("faction", "")), str(card.get("faction", "")))),
		"位置: %s" % str(POSITION_NAMES.get(str(card.get("position", "")), str(card.get("position", "")))),
	]
	if ["corps", "soul"].has(str(card.get("type", ""))):
		parts.append("攻击/生命: %d/%d" % [int(card.get("attack", 0)), int(card.get("health", 0))])
	return " · ".join(parts)


func _card_codex_developer_fields(card: Dictionary) -> String:
	var fields := [
		"effect_id: %s" % str(card.get("effect_id", "")),
	]
	if str(card.get("_codex_collection", "")) == "cards":
		fields.append("collectible: %s" % str(bool(card.get("collectible", false))))
	else:
		fields.append("awakened: %s" % str(bool(card.get("awakened", false))))
		if card.has("base_soul_id"):
			fields.append("base_soul_id: %s" % str(card.get("base_soul_id", "")))
	return " · ".join(fields)


func _card_codex_keyword_text(card: Dictionary) -> String:
	var lines := []
	for key in _keyword_keys_for_text(str(card.get("description", "")), card.get("keywords", [])):
		var explanation := str(KEYWORD_HELP.get(str(key), ""))
		if explanation.is_empty():
			continue
		lines.append("关键词：%s" % explanation)
	return "\n".join(lines)


func show_leader_select() -> void:
	_clear_content()
	_set_shell_chrome_visible(false)
	build_label.text = "选择领袖"

	var backdrop_root := Control.new()
	backdrop_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	backdrop_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_host.add_child(backdrop_root)

	var backdrop := TextureRect.new()
	backdrop.name = "LeaderSelectBackdrop"
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.texture = load("res://assets/ui/command_tent_table.png") as Texture2D
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop_root.add_child(backdrop)

	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.025, 0.03, 0.56)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop_root.add_child(shade)

	var page_margin := MarginContainer.new()
	page_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	page_margin.add_theme_constant_override("margin_left", 12)
	page_margin.add_theme_constant_override("margin_top", 8)
	page_margin.add_theme_constant_override("margin_right", 12)
	page_margin.add_theme_constant_override("margin_bottom", 8)
	backdrop_root.add_child(page_margin)

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	page_margin.add_child(page)

	var ritual_header := HBoxContainer.new()
	ritual_header.name = "LeaderRitualHeader"
	ritual_header.add_theme_constant_override("separation", 18)
	page.add_child(ritual_header)
	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 0)
	ritual_header.add_child(title_box)
	var brand := Label.new()
	brand.text = "三国：逆命  /  天命劫"
	brand.add_theme_font_override("font", UISkinScript.body_font())
	brand.add_theme_font_size_override("font_size", 12)
	brand.add_theme_color_override("font_color", UISkinScript.BRONZE_BRIGHT)
	title_box.add_child(brand)
	var heading := Label.new()
	heading.text = "择主承命"
	heading.add_theme_font_override("font", UISkinScript.heading_font())
	heading.add_theme_font_size_override("font_size", 36)
	heading.add_theme_color_override("font_color", UISkinScript.TEXT)
	title_box.add_child(heading)
	var hint := Label.new()
	hint.text = "命兽既定  ·  天下未决"
	hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_font_override("font", UISkinScript.heading_font())
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", UISkinScript.BRONZE_BRIGHT)
	ritual_header.add_child(hint)

	var leader_row := HBoxContainer.new()
	leader_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	leader_row.add_theme_constant_override("separation", 16)
	page.add_child(leader_row)

	for leader in repository.get_all("leaders"):
		leader_row.add_child(_make_leader_panel(leader))

	var back_button := _make_button("返回标题", Color("#3D4B59"))
	UISkinScript.apply_button(back_button, UISkinScript.BRONZE_DARK)
	back_button.custom_minimum_size = Vector2(160, 42)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back_button.pressed.connect(show_title_screen)
	page.add_child(back_button)

	footer_label.text = "领袖选择不会写入存档；确认领袖后才创建新局。"


func _make_leader_panel(leader: Dictionary) -> PanelContainer:
	var accent := Color(str(leader["color"]))
	var panel := PanelContainer.new()
	panel.name = "LeaderWarBanner_%s" % leader["id"]
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UISkinScript.panel_style(
		Color(0.018, 0.024, 0.028, 0.94),
		accent.lightened(0.10),
		2,
		Vector2.ZERO,
		2
	))

	var stage := Control.new()
	stage.name = "LeaderStage_%s" % leader["id"]
	stage.custom_minimum_size = Vector2(0, 410)
	stage.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(stage)

	var portrait := _make_leader_portrait(
		leader,
		"LeaderPortrait_%s" % leader["id"],
		Vector2.ZERO
	)
	portrait.anchor_right = 0.68
	portrait.anchor_bottom = 1.0
	portrait.offset_right = 0
	portrait.offset_bottom = 0
	stage.add_child(portrait)

	var portrait_tint := ColorRect.new()
	portrait_tint.anchor_right = 0.68
	portrait_tint.anchor_bottom = 1.0
	portrait_tint.color = Color(accent.darkened(0.25), 0.10)
	portrait_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(portrait_tint)

	var portrait_caption_bg := ColorRect.new()
	portrait_caption_bg.anchor_left = 0.02
	portrait_caption_bg.anchor_top = 0.70
	portrait_caption_bg.anchor_right = 0.57
	portrait_caption_bg.anchor_bottom = 0.96
	portrait_caption_bg.color = Color(0.01, 0.015, 0.02, 0.78)
	portrait_caption_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(portrait_caption_bg)

	var portrait_caption := VBoxContainer.new()
	portrait_caption.anchor_left = 0.05
	portrait_caption.anchor_top = 0.73
	portrait_caption.anchor_right = 0.56
	portrait_caption.anchor_bottom = 0.94
	portrait_caption.add_theme_constant_override("separation", 0)
	stage.add_child(portrait_caption)
	var leader_name := Label.new()
	leader_name.text = str(leader["name"])
	leader_name.add_theme_font_override("font", UISkinScript.heading_font())
	leader_name.add_theme_font_size_override("font_size", 36)
	leader_name.add_theme_color_override("font_color", Color.WHITE)
	leader_name.add_theme_color_override("font_shadow_color", Color.BLACK)
	leader_name.add_theme_constant_override("shadow_offset_x", 2)
	leader_name.add_theme_constant_override("shadow_offset_y", 3)
	portrait_caption.add_child(leader_name)
	var leader_title := Label.new()
	leader_title.text = "%s领袖 · %s之主" % [str(leader["title"]), str(leader["beast"])]
	leader_title.add_theme_font_override("font", UISkinScript.body_font())
	leader_title.add_theme_font_size_override("font_size", 13)
	leader_title.add_theme_color_override("font_color", accent.lightened(0.32))
	portrait_caption.add_child(leader_title)

	var info_plate := PanelContainer.new()
	info_plate.name = "LeaderSkillPlate_%s" % leader["id"]
	info_plate.anchor_left = 0.60
	info_plate.anchor_top = 0.04
	info_plate.anchor_right = 0.985
	info_plate.anchor_bottom = 0.97
	info_plate.add_theme_stylebox_override("panel", UISkinScript.rail_style(
		Color(0.025, 0.032, 0.038, 0.96),
		accent,
		4,
		Vector2(15, 12)
	))
	stage.add_child(info_plate)

	var faction_seal := Label.new()
	faction_seal.name = "LeaderFactionSeal_%s" % leader["id"]
	faction_seal.text = "魏" if str(leader.get("faction", "")) == "wei" else "蜀"
	faction_seal.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	faction_seal.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	faction_seal.add_theme_font_override("font", UISkinScript.heading_font())
	faction_seal.add_theme_font_size_override("font_size", 94)
	faction_seal.add_theme_color_override("font_color", Color(accent, 0.13))
	faction_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_plate.add_child(faction_seal)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_plate.add_child(box)

	var name_label := Label.new()
	name_label.text = "%s之命" % leader["title"]
	name_label.add_theme_font_override("font", UISkinScript.heading_font())
	name_label.add_theme_font_size_override("font_size", 25)
	name_label.add_theme_color_override("font_color", accent.lightened(0.32))
	box.add_child(name_label)

	var beast_label := Label.new()
	beast_label.text = "天命领袖  ·  命兽 %s" % leader["beast"]
	beast_label.add_theme_font_override("font", UISkinScript.body_font())
	beast_label.add_theme_font_size_override("font_size", 12)
	beast_label.add_theme_color_override("font_color", UISkinScript.BRONZE_BRIGHT)
	box.add_child(beast_label)

	var stats := HBoxContainer.new()
	stats.name = "LeaderStats_%s" % leader["id"]
	stats.add_theme_constant_override("separation", 10)
	stats.add_child(_make_icon_stat("morale", str(int(leader["morale"])), "军心", UISkinScript.TEXT, true))
	stats.add_child(_make_icon_stat("copper", str(int(leader["copper"])), "铜钱", UISkinScript.BRONZE_BRIGHT, true))
	stats.add_child(_make_icon_stat("threat", str(int(leader["threat"])), "威胁", UISkinScript.DANGER, true))
	stats.add_child(_make_icon_stat("gaze", str(int(leader["gaze"])), "注视", accent.lightened(0.25), true))
	box.add_child(stats)

	var start_city: String = str(repository.get_item("cities", str(leader["start_city_id"])).get("name", ""))
	box.add_child(_make_icon_stat("city", start_city, "起兵", UISkinScript.MUTED))

	var playstyle := Label.new()
	playstyle.text = str(leader["playstyle"])
	playstyle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	playstyle.add_theme_font_override("font", UISkinScript.body_font())
	playstyle.add_theme_font_size_override("font_size", 12)
	playstyle.add_theme_color_override("font_color", UISkinScript.BRONZE_BRIGHT)
	box.add_child(playstyle)

	var passive: Dictionary = leader["passive"]
	var active: Dictionary = leader["active"]
	box.add_child(_make_leader_skill_block("被动", str(passive["name"]), str(passive["description"]), accent))
	box.add_child(_make_leader_skill_block("主动", str(active["name"]), str(active["description"]), UISkinScript.BRONZE))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)

	var awakening := Label.new()
	awakening.text = "神 · %s    鬼 · %s" % [leader["god_awakening"], leader["ghost_awakening"]]
	awakening.add_theme_font_override("font", UISkinScript.body_font())
	awakening.add_theme_font_size_override("font_size", 10)
	awakening.add_theme_color_override("font_color", accent.lightened(0.28))
	awakening.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(awakening)

	var start_button := _make_button("以%s开局" % leader["name"], accent)
	UISkinScript.apply_button(start_button, accent, true)
	start_button.custom_minimum_size = Vector2(0, 42)
	start_button.pressed.connect(_start_new_run.bind(str(leader["id"])))
	box.add_child(start_button)

	var outline := Panel.new()
	outline.name = "LeaderBannerOutline_%s" % leader["id"]
	outline.set_anchors_preset(Control.PRESET_FULL_RECT)
	outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outline.z_index = 20
	var outline_style := StyleBoxFlat.new()
	outline_style.bg_color = Color.TRANSPARENT
	outline_style.border_color = accent.lightened(0.10)
	outline_style.set_border_width_all(2)
	outline_style.set_corner_radius_all(2)
	outline.add_theme_stylebox_override("panel", outline_style)
	stage.add_child(outline)
	return panel


func _make_leader_skill_block(kind: String, skill_name: String, description: String, accent: Color) -> VBoxContainer:
	var block := VBoxContainer.new()
	block.add_theme_constant_override("separation", 2)
	var title := Label.new()
	title.text = "%s  /  %s" % [kind, skill_name]
	title.add_theme_font_override("font", UISkinScript.heading_font())
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", accent.lightened(0.24))
	block.add_child(title)
	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(0, 1)
	line.color = Color(accent, 0.62)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_child(line)
	var body := Label.new()
	body.text = description
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_override("font", UISkinScript.body_font())
	body.add_theme_font_size_override("font_size", 11)
	body.add_theme_color_override("font_color", UISkinScript.MUTED)
	block.add_child(body)
	return block


func _start_new_run(leader_id: String) -> void:
	var leader := repository.get_item("leaders", leader_id)
	if leader.is_empty():
		_show_message("无法开始新局：领袖数据不存在。")
		return

	run_state = RunStateScript.new()
	run_state.start_new(leader)
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	show_map_screen()


func _continue_saved_run() -> void:
	var loaded_state = save_service.load_state(repository)
	if loaded_state == null:
		_show_message("无法继续本局：%s" % save_service.last_error)
		return
	run_state = loaded_state
	if not run_state.pending_encounter.is_empty():
		show_encounter_screen()
	elif not run_state.pending_shop.is_empty():
		show_shop_screen()
	elif not run_state.pending_boss_reward.is_empty():
		show_boss_reward_screen()
	elif not run_state.pending_card_reward_ids.is_empty():
		show_card_reward_screen()
	elif not run_state.pending_equipment_reward_ids.is_empty():
		show_equipment_reward_screen()
	elif not run_state.pending_recruit_options.is_empty():
		show_recruit_screen()
	elif not run_state.boss_preparation.is_empty():
		show_boss_preparation_screen()
	elif run_state.pending_node.is_empty():
		show_map_screen()
	else:
		show_node_entry_screen()


func show_map_screen() -> void:
	if run_state == null:
		show_title_screen()
		return
	if not run_state.pending_encounter.is_empty():
		show_encounter_screen()
		return
	if not run_state.pending_shop.is_empty():
		show_shop_screen()
		return
	if not run_state.pending_boss_reward.is_empty():
		show_boss_reward_screen()
		return
	if not run_state.pending_card_reward_ids.is_empty():
		show_card_reward_screen()
		return
	if not run_state.pending_equipment_reward_ids.is_empty():
		show_equipment_reward_screen()
		return
	if not run_state.pending_recruit_options.is_empty():
		show_recruit_screen()
		return
	if not run_state.boss_preparation.is_empty():
		show_boss_preparation_screen()
		return

	_clear_content()
	var leader := repository.get_item("leaders", run_state.leader_id)
	build_label.text = "第 %d / 30 次抉择 · 第 %d 阶段" % [run_state.choice_count, run_state.stage]

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	content_host.add_child(page)

	page.add_child(_make_run_status_bar(leader))

	var main_row := HBoxContainer.new()
	main_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_row.add_theme_constant_override("separation", 12)
	page.add_child(main_row)

	var map_panel := PanelContainer.new()
	map_panel.name = "MapWarTable"
	map_panel.add_theme_stylebox_override("panel", UISkinScript.rail_style(
		Color(0.025, 0.035, 0.041, 0.91),
		Color(str(leader["color"])),
		3,
		Vector2(10, 8)
	))
	map_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_row.add_child(map_panel)

	var map_view = CityMapScript.new()
	map_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_view.city_selected.connect(_on_city_selected)
	map_panel.add_child(map_view)
	map_view.setup(repository, run_state)

	var side_panel := PanelContainer.new()
	side_panel.name = "CampaignIntelRail"
	side_panel.add_theme_stylebox_override("panel", UISkinScript.rail_style(
		Color(0.035, 0.034, 0.031, 0.96),
		UISkinScript.BRONZE,
		3,
		Vector2(14, 12)
	))
	side_panel.custom_minimum_size = Vector2(280, 0)
	main_row.add_child(side_panel)
	var campaign_mark := Label.new()
	campaign_mark.text = "版图"
	campaign_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	campaign_mark.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	campaign_mark.add_theme_font_override("font", UISkinScript.heading_font())
	campaign_mark.add_theme_font_size_override("font_size", 66)
	campaign_mark.add_theme_color_override("font_color", Color(UISkinScript.BRONZE, 0.07))
	campaign_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side_panel.add_child(campaign_mark)

	var side_box := VBoxContainer.new()
	side_box.add_theme_constant_override("separation", 12)
	side_panel.add_child(side_box)

	var campaign_title := Label.new()
	campaign_title.text = "黄天之乱"
	campaign_title.add_theme_font_override("font", UISkinScript.heading_font())
	campaign_title.add_theme_font_size_override("font_size", 22)
	campaign_title.add_theme_color_override("font_color", COLOR_GOLD)
	side_box.add_child(campaign_title)

	var campaign_text := Label.new()
	campaign_text.text = "我方仅控制起兵之城，其余十七城皆为黄巾占领。下一阶段将从相邻城池生成攻城目标。"
	campaign_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	campaign_text.add_theme_font_size_override("font_size", 15)
	campaign_text.add_theme_color_override("font_color", COLOR_MUTED)
	side_box.add_child(campaign_text)

	var line := HSeparator.new()
	line.add_theme_color_override("separator", COLOR_BORDER)
	side_box.add_child(line)

	city_detail_label = Label.new()
	city_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	city_detail_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	city_detail_label.add_theme_font_size_override("font_size", 16)
	city_detail_label.add_theme_color_override("font_color", COLOR_TEXT)
	side_box.add_child(city_detail_label)
	_set_city_detail(str(leader["start_city_id"]))

	var continue_text := "查看本轮三选一" if not run_state.current_node_offer.is_empty() else "继续逐鹿"
	var continue_button := _make_button(continue_text, COLOR_GOLD.darkened(0.18), true)
	continue_button.tooltip_text = "生成推进、经营、机遇三个固定槽位；本轮内容会写入自动存档。"
	continue_button.pressed.connect(_open_or_generate_node_offer)
	side_box.add_child(continue_button)

	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 8)
	page.add_child(nav)

	var deck_button := _make_button("牌组  %d" % run_state.deck_card_ids.size(), Color("#475B70"))
	deck_button.pressed.connect(show_deck_screen)
	nav.add_child(deck_button)

	var soul_button := _make_button(
		"将魂  %d（出战%d/5）" % [run_state.owned_soul_ids.size(), _equipped_soul_count()],
		Color("#475B70")
	)
	soul_button.pressed.connect(show_soul_screen)
	nav.add_child(soul_button)

	var equipment_button := _make_button("装备  %d" % run_state.owned_equipment_ids.size(), Color("#475B70"))
	equipment_button.pressed.connect(show_equipment_screen)
	nav.add_child(equipment_button)

	var policy_button := _make_button("国策  %d" % run_state.owned_policy_ids.size(), Color("#475B70"))
	policy_button.tooltip_text = "查看已获得国策。"
	policy_button.pressed.connect(show_policy_screen)
	nav.add_child(policy_button)

	var title_button := _make_button("返回标题", Color("#3D4B59"))
	title_button.pressed.connect(_return_to_title_from_run)
	nav.add_child(title_button)

	footer_label.text = "自动存档完成。蓝/红为我方，黄色为黄巾；点击城市可查看连接。"


func _open_or_generate_node_offer() -> void:
	if run_state.current_node_offer.is_empty():
		var offer := node_generator.generate_offer(run_state)
		if offer.size() != 3:
			_show_message("无法生成完整的三选一节点，请检查节点数据。")
			return
		run_state.record_generated_offer(offer)
		if not save_service.save_state(run_state):
			_show_message(save_service.last_error)
			return
	show_node_offer_screen()


func show_node_offer_screen() -> void:
	if run_state == null:
		return
	if run_state.current_node_offer.is_empty():
		show_map_screen()
		return

	_clear_content()
	build_label.text = "第 %d 次抉择 · 三选一" % (run_state.choice_count + 1)

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	content_host.add_child(page)

	var pressure := HBoxContainer.new()
	pressure.add_theme_constant_override("separation", 12)
	pressure.add_child(_make_icon_stat("threat", str(run_state.threat), "天下威胁", Color("#DD8B52"), true))
	pressure.add_child(_make_icon_stat("gaze", str(run_state.gaze), "天道注视", Color("#C76B8C"), true))
	page.add_child(_make_outgame_page_header(
		"择一而行",
		"推进偏向攻城，经营偏向成长恢复，机遇更容易出现高品质节点。",
		UISkinScript.BRONZE,
		"择",
		pressure
	))

	var cards := HBoxContainer.new()
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("separation", 12)
	page.add_child(cards)

	for offer in run_state.current_node_offer:
		cards.add_child(_make_node_offer_card(offer))

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	page.add_child(actions)

	var map_button := _make_button("返回地图", Color("#3D4B59"))
	map_button.custom_minimum_size = Vector2(180, 46)
	map_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	map_button.pressed.connect(show_map_screen)
	actions.add_child(map_button)

	var deck_button := _make_button("查看牌组", Color("#475B70"))
	deck_button.custom_minimum_size = Vector2(180, 46)
	deck_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	deck_button.pressed.connect(show_deck_screen)
	actions.add_child(deck_button)

	footer_label.text = "本轮节点已保存。返回地图、查看牌组或退出游戏都不会刷新结果。"


func _make_node_offer_card(offer: Dictionary) -> PanelContainer:
	var quality := str(offer["quality"])
	var quality_color: Color = QUALITY_COLORS.get(quality, COLOR_MUTED)
	var panel := _make_choice_panel(quality_color, Vector2(16, 13))
	panel.name = "ChoiceFrame_Node_%s" % str(offer.get("offer_id", "unknown"))
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var slot_marks := {"advance": "进", "management": "营", "opportunity": "机"}
	var slot_mark := Label.new()
	slot_mark.text = str(slot_marks.get(str(offer.get("slot", "")), "择"))
	slot_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	slot_mark.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	slot_mark.add_theme_font_override("font", UISkinScript.heading_font())
	slot_mark.add_theme_font_size_override("font_size", 94)
	slot_mark.add_theme_color_override("font_color", Color(quality_color, 0.09))
	slot_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(slot_mark)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	var slot_label := Label.new()
	slot_label.text = "%s位  ·  %s" % [offer["slot_name"], QUALITY_NAMES.get(quality, quality)]
	slot_label.add_theme_font_size_override("font_size", 14)
	slot_label.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(slot_label)

	var title := Label.new()
	title.text = str(offer["title"])
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_override("font", UISkinScript.heading_font())
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(title)

	var description := Label.new()
	description.text = str(offer["description"])
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description.add_theme_font_size_override("font_size", 15)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(description)

	var risk := Label.new()
	risk.text = "风险  /  %s" % offer["risk"]
	risk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	risk.add_theme_font_size_override("font_size", 14)
	risk.add_theme_color_override("font_color", Color("#E29A83"))
	box.add_child(risk)

	var reward := Label.new()
	reward.text = "收益  /  %s" % offer["reward"]
	reward.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reward.add_theme_font_size_override("font_size", 14)
	reward.add_theme_color_override("font_color", Color("#8FC9A9"))
	box.add_child(reward)

	if str(offer.get("type", "")) == "recruit":
		var cost := recruit_generator.cost_for_quality(quality)
		var cost_label := Label.new()
		cost_label.text = "进入花费：%d铜钱" % cost
		cost_label.add_theme_font_size_override("font_size", 16)
		cost_label.add_theme_color_override("font_color", COLOR_GOLD)
		box.add_child(cost_label)

	var choose_button := _make_button("查看并选择", quality_color.darkened(0.28))
	choose_button.pressed.connect(show_node_preview.bind(str(offer["offer_id"])))
	box.add_child(choose_button)
	return panel


func show_node_preview(offer_id: String) -> void:
	var offer := _find_current_offer(offer_id)
	if offer.is_empty():
		_show_message("该节点已失效，请返回地图重试。")
		return

	_clear_content()
	var quality := str(offer["quality"])
	var quality_color: Color = QUALITY_COLORS.get(quality, COLOR_MUTED)
	build_label.text = "%s位 · %s" % [offer["slot_name"], QUALITY_NAMES.get(quality, quality)]

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	content_host.add_child(center)

	var panel := _make_accent_panel(COLOR_SURFACE, quality_color)
	panel.add_theme_stylebox_override("panel", UISkinScript.rail_style(
		Color(0.032, 0.040, 0.045, 0.97), quality_color, 4, Vector2(20, 18)
	))
	panel.custom_minimum_size = Vector2(720, 0)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)

	var title := Label.new()
	title.text = str(offer["title"])
	title.add_theme_font_override("font", UISkinScript.heading_font())
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", quality_color)
	box.add_child(title)

	var description := Label.new()
	description.text = str(offer["description"])
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", 18)
	description.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(description)

	var details := Label.new()
	details.text = "风险：%s\n\n收益：%s" % [offer["risk"], offer["reward"]]
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_theme_font_size_override("font_size", 16)
	details.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(details)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	box.add_child(actions)

	var back_button := _make_button("返回三选一", Color("#3D4B59"))
	back_button.pressed.connect(show_node_offer_screen)
	actions.add_child(back_button)

	var confirm_button := _make_button("选择此节点", quality_color.darkened(0.22), true)
	confirm_button.pressed.connect(_confirm_node_selection.bind(offer_id))
	actions.add_child(confirm_button)

	footer_label.text = "确认后进入节点准备入口；在真正进入子系统前仍可返回重新选择。"


func _confirm_node_selection(offer_id: String) -> void:
	if not run_state.select_pending_node(offer_id):
		_show_message("无法锁定该节点。")
		return
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	show_node_entry_screen()


func show_node_entry_screen() -> void:
	if run_state == null or run_state.pending_node.is_empty():
		show_node_offer_screen()
		return

	_clear_content()
	var offer := run_state.pending_node
	var quality := str(offer["quality"])
	var quality_color: Color = QUALITY_COLORS.get(quality, COLOR_MUTED)
	build_label.text = "节点准备 · %s" % offer["title"]

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	content_host.add_child(center)

	var panel := _make_accent_panel(COLOR_SURFACE, quality_color)
	panel.add_theme_stylebox_override("panel", UISkinScript.rail_style(
		Color(0.032, 0.040, 0.045, 0.97), quality_color, 4, Vector2(20, 18)
	))
	panel.custom_minimum_size = Vector2(760, 0)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)

	var title := Label.new()
	title.text = "%s · %s" % [QUALITY_NAMES.get(quality, quality), offer["title"]]
	title.add_theme_font_override("font", UISkinScript.heading_font())
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", quality_color)
	box.add_child(title)

	var state_label := Label.new()
	state_label.text = "节点已锁定并写入自动存档。\n%s" % _node_entry_status(str(offer["type"]))
	state_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	state_label.add_theme_font_size_override("font_size", 17)
	state_label.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(state_label)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	box.add_child(actions)

	var back_button := _make_button("进入前返回三选一", Color("#3D4B59"))
	back_button.pressed.connect(_cancel_pending_node)
	actions.add_child(back_button)

	var enter_button := _make_button(_node_entry_button_text(str(offer["type"])), quality_color.darkened(0.22), true)
	var can_enter := (
		str(offer["type"]) == "siege"
		or str(offer["type"]) == "shop"
		or str(offer["type"]) == "rest"
		or str(offer["type"]) == "recruit"
		or str(offer["type"]) == "encounter"
	)
	if str(offer["type"]) == "recruit":
		can_enter = run_state.copper >= recruit_generator.cost_for_quality(quality)
	enter_button.disabled = not can_enter
	enter_button.tooltip_text = (
		"进入%s攻城战。战斗中退出会从战前重新开始。" % QUALITY_NAMES.get(quality, quality)
		if str(offer["type"]) == "siege" and can_enter
		else "在休养生息与整军备战之间选择一项。"
		if str(offer["type"]) == "rest"
		else "生成3张卡牌、2件装备和1次删牌服务；进入后商品与折扣固定。"
		if str(offer["type"]) == "shop"
		else "抽取对应品质奇遇；进入后事件、选项与奖励候选固定。"
		if str(offer["type"]) == "encounter"
		else "支付%d铜钱后生成三名候选；进入后费用不退。" % recruit_generator.cost_for_quality(quality)
		if str(offer["type"]) == "recruit" and can_enter
		else "铜钱不足，需要%d铜钱。" % recruit_generator.cost_for_quality(quality)
		if str(offer["type"]) == "recruit"
		else "该节点尚未接入当前原型。"
	)
	if str(offer["type"]) == "siege" and can_enter:
		enter_button.pressed.connect(_start_pending_common_siege)
	elif str(offer["type"]) == "shop":
		enter_button.pressed.connect(_start_shop)
	elif str(offer["type"]) == "rest":
		enter_button.pressed.connect(show_rest_screen)
	elif str(offer["type"]) == "recruit" and can_enter:
		enter_button.pressed.connect(_start_recruit)
	elif str(offer["type"]) == "encounter":
		enter_button.pressed.connect(_start_encounter)
	actions.add_child(enter_button)

	footer_label.text = "五档攻城、全部品质修整、招募、商店与奇遇已开放。"


func _cancel_pending_node() -> void:
	run_state.pending_node = {}
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	show_node_offer_screen()


func _find_current_offer(offer_id: String) -> Dictionary:
	for offer in run_state.current_node_offer:
		if str(offer.get("offer_id", "")) == offer_id:
			return offer
	return {}


func _node_entry_status(node_type: String) -> String:
	match node_type:
		"siege":
			return "%s攻城敌军已经设防：城防、阵法、妖术、初始部署和敌军行动均已就绪。" % QUALITY_NAMES.get(
				str(run_state.pending_node.get("quality", "common")),
				str(run_state.pending_node.get("quality", "common"))
			)
		"shop":
			return "进入后固定展示3张卡牌、2件装备与1次删牌服务，随机一件商品七折。"
		"recruit":
			var quality := str(run_state.pending_node.get("quality", "common"))
			var cost := recruit_generator.cost_for_quality(quality)
			return "进入花费：%d铜钱。当前铜钱：%d。支付后展示三名军团或将魂候选；可以放弃，但费用不退。" % [
				cost,
				run_state.copper,
			]
		"rest":
			return "可在休养生息与整军备战之间选择；选择后立即消耗本次抉择。"
		"encounter":
			return "进入后抽取对应品质事件；事件选项、后续奖励与删牌步骤均会自动存档。"
		_:
			return "该节点尚未接入当前原型。"


func _node_entry_button_text(node_type: String) -> String:
	match node_type:
		"siege":
			return "进入攻城"
		"shop":
			return "进入商店"
		"recruit":
			return "开始招募"
		"rest":
			return "开始修整"
		_:
			return "进入奇遇"


func _start_pending_common_siege() -> void:
	if run_state == null or run_state.pending_node.is_empty():
		return
	if str(run_state.pending_node.get("type", "")) != "siege":
		_show_message("当前节点不是攻城战。")
		return
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	battle = BattleStateScript.new(repository)
	battle.start_common_siege(run_state, run_state.pending_node)
	battle_selection = {}
	battle_reward_summary = {}
	show_battle_screen()


func _start_shop() -> void:
	if run_state == null or str(run_state.pending_node.get("type", "")) != "shop":
		show_node_entry_screen()
		return
	var quality := str(run_state.pending_node.get("quality", "common"))
	var shop_data := shop_generator.generate(
		quality,
		run_state.leader_id,
		run_state.owned_soul_ids,
		run_state.owned_equipment_ids,
		run_state.owned_policy_ids
	)
	if shop_data.get("items", []).is_empty():
		_show_message("当前商品池无法生成商店。")
		return
	if run_state.begin_shop(shop_data).is_empty():
		_show_message("商店未能开启。")
		return
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	show_shop_screen()


func show_shop_screen() -> void:
	if run_state == null:
		show_title_screen()
		return
	if run_state.pending_shop.is_empty():
		show_map_screen()
		return
	_clear_content()
	var quality := str(run_state.pending_shop.get("quality", "common"))
	var quality_color: Color = QUALITY_COLORS.get(quality, COLOR_MUTED)
	var is_boss_shop := str(run_state.pending_shop.get("source", "")) == "boss_preparation"
	build_label.text = (
		"战前军市 · %s商店" % QUALITY_NAMES.get(quality, quality)
		if is_boss_shop
		else "军市 · %s商店" % QUALITY_NAMES.get(quality, quality)
	)

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	content_host.add_child(page)

	var hint_text := (
		"Boss前商店已经固定；离店后不能再次进入本阶段商店。"
		if is_boss_shop
		else "商品已经固定；七折商品以折扣价显示。购买和删牌会立即自动存档。"
	)
	var copper_seal := _make_resource_seal(
		"ShopCopperSeal",
		"copper",
		str(run_state.copper),
		"可用铜钱",
		UISkinScript.BRONZE_BRIGHT
	)
	page.add_child(_make_outgame_page_header(
		"战前军市" if is_boss_shop else "行商军市",
		hint_text,
		quality_color,
		"市",
		copper_seal
	))

	page.add_child(_make_section_heading("卡牌与将魂", quality_color))
	var card_row := HBoxContainer.new()
	card_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_row.add_theme_constant_override("separation", 8)
	page.add_child(card_row)

	page.add_child(_make_section_heading("军中装备", UISkinScript.BRONZE))
	var equipment_row := HBoxContainer.new()
	equipment_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	equipment_row.add_theme_constant_override("separation", 8)
	page.add_child(equipment_row)

	for product in run_state.pending_shop.get("items", []):
		var product_panel := _make_shop_product_panel(product)
		if str(product.get("kind", "")) == "equipment":
			equipment_row.add_child(product_panel)
		else:
			card_row.add_child(product_panel)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	page.add_child(actions)
	var delete_price := run_state.shop_delete_price()
	var delete_button := _make_button(
		"删牌服务 · %d铜钱" % delete_price,
		Color("#66513A")
	)
	delete_button.disabled = bool(run_state.pending_shop.get("delete_used", false))
	delete_button.tooltip_text = (
		"本店删牌服务已经使用。"
		if delete_button.disabled
		else "选择牌组中的任意一张牌删除；每个商店限一次。"
	)
	delete_button.pressed.connect(show_shop_delete_screen)
	actions.add_child(delete_button)
	var leave_button := _make_button(
		"返回战前准备" if is_boss_shop else "离开商店",
		Color("#3D4B59")
	)
	leave_button.pressed.connect(_leave_shop)
	actions.add_child(leave_button)
	footer_label.text = (
		"返回准备页后不能再次进入本阶段商店。已售罄商品不会补货。"
		if is_boss_shop
		else "离店后不能返回本次商店。已售罄商品不会补货。"
	)


func _make_shop_product_panel(product: Dictionary) -> PanelContainer:
	var kind := str(product.get("kind", ""))
	var item_id := str(product.get("id", ""))
	var item := _get_shop_item_data(kind, item_id)
	var rarity := str(product.get("rarity", "common"))
	var rarity_color: Color = QUALITY_COLORS.get(rarity, COLOR_MUTED)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UISkinScript.rail_style(
		Color(0.035, 0.043, 0.048, 0.96),
		rarity_color,
		3,
		Vector2(11, 8)
	))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 128)
	var product_mark := Label.new()
	product_mark.name = "ShopProductMark_%s" % str(product.get("slot_id", item_id))
	product_mark.text = "器" if kind == "equipment" else ("魂" if kind == "soul" else _card_art_mark(item))
	product_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	product_mark.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	product_mark.add_theme_font_override("font", UISkinScript.heading_font())
	product_mark.add_theme_font_size_override("font_size", 50)
	product_mark.add_theme_color_override("font_color", Color(rarity_color, 0.10))
	product_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(product_mark)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)

	var rarity_label := Label.new()
	rarity_label.text = "%s · %s" % [
		QUALITY_NAMES.get(rarity, rarity),
		"装备" if kind == "equipment" else ("将魂" if kind == "soul" else _card_type_name(str(item.get("type", "")))),
	]
	rarity_label.add_theme_font_size_override("font_size", 12)
	rarity_label.add_theme_color_override("font_color", rarity_color)
	box.add_child(rarity_label)

	var name_label := Label.new()
	name_label.text = str(item.get("name", item_id))
	name_label.add_theme_font_override("font", UISkinScript.heading_font())
	name_label.add_theme_font_size_override("font_size", 19)
	name_label.add_theme_color_override("font_color", COLOR_TEXT)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(name_label)

	if ["card", "soul"].has(kind):
		var stats := Label.new()
		stats.text = "%d令%s" % [
			int(item.get("cost", 0)),
			" · %d/%d" % [int(item.get("attack", 0)), int(item.get("health", 0))]
			if ["corps", "soul"].has(str(item.get("type", "")))
			else "",
		]
		stats.add_theme_font_size_override("font_size", 13)
		stats.add_theme_color_override("font_color", COLOR_GOLD)
		box.add_child(stats)
		box.add_child(_make_embedded_card_art(item, Vector2(0, 64), rarity_color))

	var description := Label.new()
	description.text = str(item.get("description", ""))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	description.max_lines_visible = 2
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description.add_theme_font_size_override("font_size", 13)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(description)

	var sold := bool(product.get("sold", false))
	var price := int(product.get("price", 0))
	var button_text := "售罄"
	if not sold:
		button_text = (
			"七折 · %d铜（原%d）" % [price, int(product.get("base_price", price))]
			if bool(product.get("discounted", false))
			else "购买 · %d铜" % price
		)
	var buy_button := _make_button(button_text, rarity_color.darkened(0.32), true)
	buy_button.custom_minimum_size = Vector2(0, 38)
	buy_button.add_theme_font_size_override("font_size", 14)
	buy_button.disabled = sold or run_state.copper < price
	buy_button.icon = UISkinScript.icon_texture("copper")
	buy_button.expand_icon = true
	buy_button.add_theme_constant_override("icon_max_width", 15)
	buy_button.tooltip_text = (
		"已售罄。"
		if sold
		else ("铜钱不足。" if run_state.copper < price else "购买后立即生效并自动存档。")
	)
	buy_button.pressed.connect(_purchase_shop_item.bind(str(product.get("slot_id", ""))))
	box.add_child(buy_button)
	return panel


func _purchase_shop_item(slot_id: String) -> void:
	if not run_state.purchase_shop_item(slot_id):
		_show_message("无法购买该商品，请检查铜钱或售罄状态。")
		return
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	show_shop_screen()


func show_shop_delete_screen() -> void:
	if run_state.pending_shop.is_empty():
		show_map_screen()
		return
	_clear_content()
	build_label.text = "军市 · 删牌"
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	content_host.add_child(page)
	var heading := Label.new()
	heading.text = "裁撤旧令"
	heading.add_theme_font_size_override("font_size", 27)
	heading.add_theme_color_override("font_color", COLOR_TEXT)
	page.add_child(heading)
	var price := run_state.shop_delete_price()
	var hint := Label.new()
	hint.text = "本次删除需要%d铜钱。牌组不设最低数量，确认后不可撤销。" % price
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", COLOR_MUTED)
	page.add_child(hint)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 7)
	scroll.add_child(list)
	var counts := {}
	var order := []
	for card_id_value in run_state.deck_card_ids:
		var card_id := str(card_id_value)
		if not counts.has(card_id):
			counts[card_id] = 0
			order.append(card_id)
		counts[card_id] = int(counts[card_id]) + 1
	for card_id in order:
		list.add_child(_make_shop_delete_row(
			repository.get_item("cards", card_id),
			int(counts[card_id]),
			price
		))

	var back_button := _make_button("返回商店", Color("#3D4B59"))
	back_button.custom_minimum_size = Vector2(180, 44)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back_button.pressed.connect(show_shop_screen)
	page.add_child(back_button)
	footer_label.text = "删除任意牌都需要确认；基础牌与领袖专属牌同样可以删除。"


func _make_shop_delete_row(card: Dictionary, count: int, price: int) -> PanelContainer:
	var panel := _make_panel(COLOR_SURFACE)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var name_label := Label.new()
	name_label.text = "%d令 · %s ×%d" % [int(card.get("cost", 0)), str(card.get("name", "")), count]
	name_label.custom_minimum_size = Vector2(210, 0)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 17)
	name_label.add_theme_color_override("font_color", COLOR_TEXT)
	row.add_child(name_label)
	var description := Label.new()
	description.text = str(card.get("description", ""))
	description.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	description.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	description.add_theme_font_size_override("font_size", 14)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	row.add_child(description)
	var delete_button := _make_button("删除此牌", Color("#743F42"))
	delete_button.custom_minimum_size = Vector2(120, 38)
	delete_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	delete_button.disabled = run_state.copper < price
	delete_button.pressed.connect(_request_shop_delete.bind(str(card.get("id", ""))))
	row.add_child(delete_button)
	return panel


func _request_shop_delete(card_id: String) -> void:
	var card := repository.get_item("cards", card_id)
	if card.is_empty() or not run_state.deck_card_ids.has(card_id):
		return
	pending_delete_card_id = card_id
	pending_delete_context = "shop"
	delete_card_dialog.ok_button_text = "支付并删除"
	delete_card_dialog.dialog_text = "支付%d铜钱，永久删除一张《%s》？" % [
		run_state.shop_delete_price(),
		card.get("name", card_id),
	]
	delete_card_dialog.popup_centered(Vector2i(460, 190))


func _confirm_card_delete() -> void:
	match pending_delete_context:
		"shop":
			_confirm_shop_delete()
		"encounter":
			_confirm_encounter_delete()
		_:
			pending_delete_card_id = ""


func _confirm_shop_delete() -> void:
	var card_id := pending_delete_card_id
	pending_delete_card_id = ""
	pending_delete_context = ""
	if card_id.is_empty() or not run_state.delete_shop_card(card_id):
		_show_message("删牌失败，请检查铜钱或本店服务状态。")
		return
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	show_shop_screen()


func _leave_shop() -> void:
	var was_boss_shop := str(run_state.pending_shop.get("source", "")) == "boss_preparation"
	if not run_state.leave_shop():
		show_map_screen()
		return
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	if was_boss_shop:
		show_boss_preparation_screen()
	else:
		show_map_screen()


func show_boss_preparation_screen() -> void:
	if run_state == null:
		show_title_screen()
		return
	if run_state.boss_preparation.is_empty():
		show_map_screen()
		return
	if not run_state.pending_shop.is_empty():
		show_shop_screen()
		return
	var boss := _current_preparation_boss()
	if boss.is_empty():
		_show_message("Boss准备数据不存在。")
		return

	_clear_content()
	var quality := str(boss.get("shop_quality", "rare"))
	var accent: Color = QUALITY_COLORS.get(quality, COLOR_GOLD)
	build_label.text = "第%d阶段 · Boss前准备" % int(boss.get("stage", run_state.stage))

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	content_host.add_child(page)
	var header := HBoxContainer.new()
	page.add_child(header)
	var heading := Label.new()
	heading.text = "决战将至 · %s" % str(boss.get("name", "Boss"))
	heading.add_theme_font_size_override("font_size", 30)
	heading.add_theme_color_override("font_color", accent)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var status := Label.new()
	status.text = "军心 %d/%d · 铜钱 %d" % [
		run_state.morale,
		run_state.max_morale,
		run_state.copper,
	]
	status.add_theme_font_size_override("font_size", 17)
	status.add_theme_color_override("font_color", COLOR_GOLD)
	header.add_child(status)

	var description := Label.new()
	description.text = str(boss.get("description", ""))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	description.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	description.add_theme_font_size_override("font_size", 16)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	var boss_intro := HBoxContainer.new()
	boss_intro.add_theme_constant_override("separation", 18)
	page.add_child(boss_intro)
	var preparation_portrait := _make_boss_portrait(
		boss,
		"BossPortrait",
		Vector2(132, 176)
	)
	if preparation_portrait != null:
		boss_intro.add_child(preparation_portrait)
	boss_intro.add_child(description)

	var options := HBoxContainer.new()
	options.size_flags_vertical = Control.SIZE_EXPAND_FILL
	options.add_theme_constant_override("separation", 14)
	page.add_child(options)
	options.add_child(_make_boss_rest_panel(boss, accent))
	options.add_child(_make_boss_shop_panel(boss, accent))

	var challenge_button := _make_button(
		"查看战况并挑战 %s" % str(boss.get("name", "Boss")),
		Color("#7A3F3F")
	)
	challenge_button.custom_minimum_size = Vector2(0, 52)
	challenge_button.pressed.connect(show_boss_briefing_screen)
	page.add_child(challenge_button)
	footer_label.text = "免费修整与战前商店均为可选项，各限一次；准备不会增加抉择次数。"


func _make_boss_rest_panel(boss: Dictionary, accent: Color) -> PanelContainer:
	var used := bool(run_state.boss_preparation.get("heal_used", false))
	var heal_amount := int(boss.get("preparation_heal", 0))
	var panel := _make_accent_panel(COLOR_SURFACE, accent)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var title := Label.new()
	title.text = "免费修整"
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(title)
	var detail := Label.new()
	detail.text = "恢复%d军心，不消耗铜钱与抉择次数。" % heal_amount
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_theme_font_size_override("font_size", 16)
	detail.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(detail)
	var button := _make_button("已完成" if used else "休整军伍", accent.darkened(0.32))
	button.disabled = used
	button.pressed.connect(_use_boss_preparation_rest)
	box.add_child(button)
	return panel


func _make_boss_shop_panel(boss: Dictionary, accent: Color) -> PanelContainer:
	var used := bool(run_state.boss_preparation.get("shop_used", false))
	var quality := str(boss.get("shop_quality", "rare"))
	var panel := _make_accent_panel(COLOR_SURFACE, accent)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var title := Label.new()
	title.text = "%s战前商店" % QUALITY_NAMES.get(quality, quality)
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(title)
	var detail := Label.new()
	detail.text = "商品、折扣与删牌服务按%s商店生成，进入后固定。" % QUALITY_NAMES.get(
		quality,
		quality
	)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_theme_font_size_override("font_size", 16)
	detail.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(detail)
	var button := _make_button("已离店" if used else "进入军市", accent.darkened(0.32))
	button.disabled = used
	button.pressed.connect(_start_boss_preparation_shop)
	box.add_child(button)
	return panel


func _use_boss_preparation_rest() -> void:
	var boss := _current_preparation_boss()
	var result := run_state.use_boss_preparation_rest(int(boss.get("preparation_heal", 0)))
	if result.is_empty():
		_show_message("本阶段免费修整已经使用。")
		return
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	show_boss_preparation_screen()


func _start_boss_preparation_shop() -> void:
	var boss := _current_preparation_boss()
	if boss.is_empty():
		return
	var quality := str(boss.get("shop_quality", "rare"))
	var shop_data := shop_generator.generate(
		quality,
		run_state.leader_id,
		run_state.owned_soul_ids,
		run_state.owned_equipment_ids,
		run_state.owned_policy_ids
	)
	if shop_data.get("items", []).is_empty():
		_show_message("当前商品池无法生成战前商店。")
		return
	if not run_state.begin_boss_preparation_shop(shop_data):
		_show_message("本阶段战前商店已经使用。")
		return
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	show_shop_screen()


func show_boss_briefing_screen() -> void:
	if run_state == null or run_state.boss_preparation.is_empty():
		show_map_screen()
		return
	var boss := _current_preparation_boss()
	if boss.is_empty():
		_show_message("Boss数据不存在。")
		return
	_clear_content()
	build_label.text = "Boss战报 · %s" % str(boss.get("name", ""))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	content_host.add_child(center)
	var panel := _make_accent_panel(COLOR_SURFACE, Color("#9A4A4A"))
	panel.custom_minimum_size = Vector2(760, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var title := Label.new()
	title.text = str(boss.get("name", "Boss"))
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", COLOR_RED.lightened(0.22))
	box.add_child(title)
	var briefing_portrait := _make_boss_portrait(
		boss,
		"BossPortrait",
		Vector2(160, 213)
	)
	if briefing_portrait != null:
		briefing_portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(briefing_portrait)
	var defense := Label.new()
	defense.text = "城防 %d · 核心机制：%s" % [
		int(boss.get("defense", 0)),
		str(boss.get("core_mechanic", "")),
	]
	defense.add_theme_font_size_override("font_size", 19)
	defense.add_theme_color_override("font_color", COLOR_GOLD)
	box.add_child(defense)
	var details := Label.new()
	details.text = "初始单位：%s\n阵法：%s\n妖术：%s\n胜利奖励：%s\n\n%s" % [
		"、".join(boss.get("initial_units", [])),
		str(boss.get("formation", "")),
		str(boss.get("spell", "")),
		str(boss.get("reward_summary", "")),
		str(boss.get("description", "")),
	]
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_theme_font_size_override("font_size", 17)
	details.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(details)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	box.add_child(actions)
	var back_button := _make_button("返回战前准备", Color("#3D4B59"))
	back_button.pressed.connect(show_boss_preparation_screen)
	actions.add_child(back_button)
	var battle_button := _make_button("挑战Boss", Color("#744247"), true)
	battle_button.tooltip_text = "进入正式Boss战；Boss战不可使用的卢撤退。"
	battle_button.pressed.connect(_start_boss_battle)
	actions.add_child(battle_button)
	footer_label.text = "战前休整与军市不会消耗选择次数；挑战胜利后推进阶段。"


func _make_boss_portrait(
	boss: Dictionary,
	node_prefix: String,
	minimum_size: Vector2
) -> TextureRect:
	var portrait := EnemyArtScript.make_texture_rect(boss, "bosses", node_prefix)
	if portrait == null:
		return null
	portrait.custom_minimum_size = minimum_size
	return portrait


func _current_preparation_boss() -> Dictionary:
	if run_state == null or run_state.boss_preparation.is_empty():
		return {}
	return repository.get_item(
		"bosses",
		str(run_state.boss_preparation.get("boss_id", ""))
	)


func _start_boss_battle() -> void:
	var boss := _current_preparation_boss()
	if boss.is_empty():
		_show_message("Boss数据不存在。")
		return
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	battle = BattleStateScript.new(repository)
	battle.start_boss_battle(run_state, boss)
	battle_selection = {}
	battle_reward_summary = {}
	show_battle_screen()


func _start_encounter() -> void:
	if run_state == null or str(run_state.pending_node.get("type", "")) != "encounter":
		show_node_entry_screen()
		return
	var quality := str(run_state.pending_node.get("quality", "common"))
	var event := encounter_generator.generate_event(quality)
	if event.is_empty():
		_show_message("当前品质没有可用的奇遇样板。")
		return
	if run_state.begin_encounter(str(event["id"]), quality).is_empty():
		_show_message("奇遇未能开启。")
		return
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	show_encounter_screen()


func show_encounter_screen() -> void:
	if run_state == null:
		show_title_screen()
		return
	if run_state.pending_encounter.is_empty():
		show_map_screen()
		return
	match str(run_state.pending_encounter.get("phase", "choice")):
		"choice":
			_show_encounter_choice_screen()
		"reward_type":
			_show_encounter_reward_type_screen()
		"sever_choice":
			_show_encounter_sever_screen()
		"delete":
			_show_encounter_delete_screen()
		"card_reward", "equipment_reward", "soul_reward":
			_show_encounter_reward_screen()
		_:
			_show_message("奇遇进度无效，无法继续。")


func _show_encounter_choice_screen() -> void:
	var encounter := run_state.pending_encounter
	var event := repository.get_item("encounters", str(encounter.get("event_id", "")))
	if event.is_empty():
		_show_message("奇遇数据不存在。")
		return
	var quality := str(encounter.get("quality", "common"))
	var quality_color: Color = QUALITY_COLORS.get(quality, COLOR_MUTED)
	_clear_content()
	build_label.text = "奇遇 · %s" % QUALITY_NAMES.get(quality, quality)

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	content_host.add_child(page)
	var status := HBoxContainer.new()
	status.add_theme_constant_override("separation", 10)
	status.add_child(_make_icon_stat("morale", "%d/%d" % [run_state.morale, run_state.max_morale], "军心", UISkinScript.TEXT, true))
	status.add_child(_make_icon_stat("copper", str(run_state.copper), "铜钱", UISkinScript.BRONZE_BRIGHT, true))
	status.add_child(_make_icon_stat("threat", str(run_state.threat), "威胁", Color("#DD8B52"), true))
	status.add_child(_make_icon_stat("gaze", str(run_state.gaze), "注视", Color("#C76B8C"), true))
	var encounter_header := _make_outgame_page_header(
		str(event.get("title", "奇遇")),
		"%s奇遇 · 一念既出，不可回头" % QUALITY_NAMES.get(quality, quality),
		quality_color,
		"遇",
		status
	)
	encounter_header.name = "EncounterNarrativeHeader"
	page.add_child(encounter_header)

	var description := Label.new()
	description.text = str(event.get("description", ""))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", 16)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	page.add_child(description)

	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	page.add_child(row)
	var options: Array = event.get("options", [])
	for option_index in range(options.size()):
		row.add_child(_make_encounter_option_panel(options[option_index], quality_color, option_index))
	footer_label.text = "选择后立即结算。需要继续挑选奖励的分支会自动保存候选。"


func _make_encounter_option_panel(option: Dictionary, accent: Color, option_index: int) -> PanelContainer:
	var effect_id := str(option.get("effect_id", ""))
	var panel := _make_choice_panel(accent, Vector2(14, 12))
	panel.name = "ChoiceFrame_Encounter_%d" % option_index
	var option_marks := ["壹", "贰", "叁"]
	var option_mark := Label.new()
	option_mark.name = "EncounterOptionMark_%d" % option_index
	option_mark.text = option_marks[mini(option_index, option_marks.size() - 1)]
	option_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	option_mark.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	option_mark.add_theme_font_override("font", UISkinScript.heading_font())
	option_mark.add_theme_font_size_override("font_size", 76)
	option_mark.add_theme_color_override("font_color", Color(accent, 0.09))
	option_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(option_mark)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var path_label := Label.new()
	path_label.text = "命途  %s" % option_marks[mini(option_index, option_marks.size() - 1)]
	path_label.add_theme_font_size_override("font_size", 12)
	path_label.add_theme_color_override("font_color", accent.lightened(0.22))
	box.add_child(path_label)
	var title := Label.new()
	title.text = str(option.get("title", "抉择"))
	title.add_theme_font_override("font", UISkinScript.heading_font())
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(title)
	var description := Label.new()
	description.text = str(option.get("description", ""))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description.add_theme_font_size_override("font_size", 16)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(description)
	var choose_button := _make_button("选择", accent.darkened(0.32), true)
	choose_button.disabled = not _encounter_option_available(effect_id)
	if choose_button.disabled:
		choose_button.tooltip_text = "当前铜钱、军心或牌组条件不足。"
	choose_button.pressed.connect(_choose_encounter_option.bind(effect_id))
	box.add_child(choose_button)
	return panel


func _encounter_option_available(effect_id: String) -> bool:
	match effect_id:
		"encounter_refugees_shelter":
			return run_state.copper >= 10
		"encounter_refugees_appease":
			return run_state.copper >= 20
		"encounter_scroll_copy":
			return run_state.copper >= 25
		"encounter_whisper_blood":
			return run_state.morale > 8 and not run_state.deck_card_ids.is_empty()
		_:
			return true


func _choose_encounter_option(effect_id: String) -> void:
	match effect_id:
		"encounter_refugees_shelter":
			_complete_encounter_with_changes(-10, 14, 0, 0)
		"encounter_refugees_enlist":
			_open_encounter_reward(
				"card",
				encounter_generator.generate_cards(run_state.leader_id, ["common"], ["corps"])
			)
		"encounter_refugees_appease":
			_open_encounter_reward(
				"card",
				encounter_generator.generate_cards(run_state.leader_id, ["common", "rare"], ["corps"]),
				-20,
				10,
				-3,
				0
			)
		"encounter_scroll_read":
			_open_encounter_reward(
				"card",
				encounter_generator.generate_cards(run_state.leader_id, ["rare"])
			)
		"encounter_scroll_copy":
			_open_encounter_reward(
				"card",
				encounter_generator.generate_cards(run_state.leader_id, ["epic"], ["tactic"]),
				-25
			)
		"encounter_scroll_burn":
			_complete_encounter_with_changes(0, 10, 0, -3)
		"encounter_battlefield_honor":
			_open_encounter_reward(
				"card",
				encounter_generator.generate_cards(run_state.leader_id, ["epic"]),
				0,
				0,
				0,
				2
			)
		"encounter_battlefield_salvage":
			_open_encounter_reward(
				"equipment",
				encounter_generator.generate_equipment(
					"epic",
					run_state.owned_equipment_ids
				),
				0,
				0,
				3
			)
		"encounter_battlefield_leave":
			_complete_encounter_with_changes(0, 18, 0, 0)
		"encounter_scholar_recruit":
			var soul_ids := encounter_generator.generate_souls(
				run_state.leader_id,
				run_state.owned_soul_ids
			)
			if encounter_generator.roll_percent(35.0) and not soul_ids.is_empty():
				_open_encounter_reward("soul", soul_ids)
			else:
				_open_encounter_reward(
					"card",
					encounter_generator.generate_cards(run_state.leader_id, ["epic"])
				)
		"encounter_scholar_discuss":
			_open_encounter_reward(
				"equipment",
				encounter_generator.generate_equipment(
					"legendary",
					run_state.owned_equipment_ids
				),
				0,
				0,
				0,
				0,
				10
			)
		"encounter_scholar_fame":
			_complete_encounter_with_changes(80, 0, 5, 0)
		"encounter_whisper_listen":
			if not run_state.apply_encounter_changes(0, 0, 0, 8):
				_show_message("无法结算该选项。")
				return
			run_state.set_encounter_phase("reward_type")
			_save_and_show_encounter()
		"encounter_whisper_blood":
			if not run_state.apply_encounter_changes(0, -8, 0, 10):
				_show_message("军心不足，无法以血问命。")
				return
			run_state.set_encounter_phase("delete", "", [], "blood_equipment")
			_save_and_show_encounter()
		"encounter_whisper_sever":
			if not run_state.apply_encounter_changes(0, 0, 0, -8):
				_show_message("无法结算该选项。")
				return
			run_state.set_encounter_phase("sever_choice")
			_save_and_show_encounter()
		_:
			_show_message("该奇遇选项尚未实现。")


func _complete_encounter_with_changes(
	copper_delta: int,
	morale_delta: int,
	threat_delta: int,
	gaze_delta: int
) -> void:
	if not run_state.apply_encounter_changes(
		copper_delta,
		morale_delta,
		threat_delta,
		gaze_delta
	):
		_show_message("当前资源不足，无法选择该项。")
		return
	run_state.complete_encounter()
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	show_map_screen()


func _open_encounter_reward(
	kind: String,
	reward_ids: Array,
	copper_delta := 0,
	morale_delta := 0,
	threat_delta := 0,
	gaze_delta := 0,
	delete_reduction_delta := 0
) -> void:
	if reward_ids.is_empty():
		_show_message("当前奖励池无法生成候选，请先补充对应内容。")
		return
	if not run_state.apply_encounter_changes(
		copper_delta,
		morale_delta,
		threat_delta,
		gaze_delta,
		delete_reduction_delta
	):
		_show_message("当前资源不足，无法选择该项。")
		return
	var phase: String = str({
		"card": "card_reward",
		"equipment": "equipment_reward",
		"soul": "soul_reward",
	}.get(kind, ""))
	if phase.is_empty() or not run_state.set_encounter_phase(phase, kind, reward_ids):
		_show_message("无法建立奇遇奖励。")
		return
	_save_and_show_encounter()


func _save_and_show_encounter() -> void:
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	show_encounter_screen()


func _show_encounter_reward_type_screen() -> void:
	_clear_content()
	build_label.text = "奇遇 · 黄天低语"
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	content_host.add_child(center)
	var panel := _make_accent_panel(COLOR_SURFACE, QUALITY_COLORS["destiny"])
	panel.custom_minimum_size = Vector2(680, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var title := Label.new()
	title.text = "选择黄天许下的馈赠"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", QUALITY_COLORS["destiny"])
	box.add_child(title)
	var hint := Label.new()
	hint.text = "天道注视已经增加。奖励类型确认后，候选将固定并写入存档。"
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(hint)
	var soul_button := _make_button("传奇将魂三选一", Color("#82464D"))
	var soul_ids := encounter_generator.generate_souls(
		run_state.leader_id,
		run_state.owned_soul_ids
	)
	soul_button.disabled = soul_ids.is_empty()
	soul_button.tooltip_text = "当前阵营已无未拥有的原版将魂。" if soul_ids.is_empty() else ""
	soul_button.pressed.connect(_choose_whisper_reward_type.bind("soul"))
	box.add_child(soul_button)
	var card_button := _make_button("史诗卡牌三选一", Color("#654377"))
	card_button.pressed.connect(_choose_whisper_reward_type.bind("card"))
	box.add_child(card_button)
	footer_label.text = "此处只决定奖励类型，不会重复增加天道注视。"


func _choose_whisper_reward_type(kind: String) -> void:
	var reward_ids := (
		encounter_generator.generate_souls(run_state.leader_id, run_state.owned_soul_ids)
		if kind == "soul"
		else encounter_generator.generate_cards(run_state.leader_id, ["epic"])
	)
	if reward_ids.is_empty():
		_show_message("当前奖励池无法生成该类候选。")
		return
	var phase := "soul_reward" if kind == "soul" else "card_reward"
	run_state.set_encounter_phase(phase, kind, reward_ids)
	_save_and_show_encounter()


func _show_encounter_sever_screen() -> void:
	_clear_content()
	build_label.text = "奇遇 · 斩断异兆"
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	content_host.add_child(center)
	var panel := _make_accent_panel(COLOR_SURFACE, QUALITY_COLORS["destiny"])
	panel.custom_minimum_size = Vector2(680, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var title := Label.new()
	title.text = "异兆已断，余力如何使用？"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(title)
	var normal_button := _make_button("稀有或史诗卡牌三选一", Color("#3F6682"))
	normal_button.pressed.connect(_choose_whisper_sever.bind(false))
	box.add_child(normal_button)
	var paid_button := _make_button("支付20铜钱 · 候选全部为史诗", Color("#654377"))
	paid_button.disabled = run_state.copper < 20
	paid_button.tooltip_text = "铜钱不足。" if paid_button.disabled else ""
	paid_button.pressed.connect(_choose_whisper_sever.bind(true))
	box.add_child(paid_button)
	footer_label.text = "天道注视已经降低；额外支付只影响本次卡牌候选品质。"


func _choose_whisper_sever(pay_for_epic: bool) -> void:
	var reward_ids := encounter_generator.generate_cards(
		run_state.leader_id,
		["epic"] if pay_for_epic else ["rare", "epic"]
	)
	if reward_ids.is_empty():
		_show_message("当前卡池无法生成候选。")
		return
	if pay_for_epic and not run_state.apply_encounter_changes(-20, 0, 0, 0):
		_show_message("铜钱不足。")
		return
	run_state.set_encounter_phase("card_reward", "card", reward_ids)
	_save_and_show_encounter()


func _show_encounter_delete_screen() -> void:
	_clear_content()
	build_label.text = "奇遇 · 以血问命"
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	content_host.add_child(page)
	var heading := Label.new()
	heading.text = "从命数中抹去一张牌"
	heading.add_theme_font_size_override("font_size", 27)
	heading.add_theme_color_override("font_color", QUALITY_COLORS["destiny"])
	page.add_child(heading)
	var hint := Label.new()
	hint.text = "军心与天道注视已经结算。删除不消耗铜钱，之后获得史诗或传奇装备三选一。"
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", COLOR_MUTED)
	page.add_child(hint)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 7)
	scroll.add_child(list)
	var counts := {}
	var order := []
	for card_id_value in run_state.deck_card_ids:
		var card_id := str(card_id_value)
		if not counts.has(card_id):
			counts[card_id] = 0
			order.append(card_id)
		counts[card_id] = int(counts[card_id]) + 1
	for card_id in order:
		list.add_child(_make_encounter_delete_row(
			repository.get_item("cards", card_id),
			int(counts[card_id])
		))
	footer_label.text = "必须删除一张牌才能继续；基础牌与领袖专属牌均可选择。"


func _make_encounter_delete_row(card: Dictionary, count: int) -> PanelContainer:
	var panel := _make_panel(COLOR_SURFACE)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var title := Label.new()
	title.text = "%d令 · %s ×%d" % [
		int(card.get("cost", 0)),
		str(card.get("name", "")),
		count,
	]
	title.custom_minimum_size = Vector2(220, 0)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", COLOR_TEXT)
	row.add_child(title)
	var description := Label.new()
	description.text = str(card.get("description", ""))
	description.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	description.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	description.add_theme_font_size_override("font_size", 14)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	row.add_child(description)
	var delete_button := _make_button("抹去此牌", Color("#743F42"))
	delete_button.custom_minimum_size = Vector2(120, 38)
	delete_button.pressed.connect(_request_encounter_delete.bind(str(card.get("id", ""))))
	row.add_child(delete_button)
	return panel


func _request_encounter_delete(card_id: String) -> void:
	var card := repository.get_item("cards", card_id)
	if card.is_empty() or not run_state.deck_card_ids.has(card_id):
		return
	pending_delete_card_id = card_id
	pending_delete_context = "encounter"
	delete_card_dialog.ok_button_text = "删除并继续"
	delete_card_dialog.dialog_text = "永久删除一张《%s》，随后选择命定装备？" % card.get(
		"name",
		card_id
	)
	delete_card_dialog.popup_centered(Vector2i(460, 190))


func _confirm_encounter_delete() -> void:
	var card_id := pending_delete_card_id
	pending_delete_card_id = ""
	pending_delete_context = ""
	var equipment_ids := encounter_generator.generate_equipment(
		"legendary",
		run_state.owned_equipment_ids,
		["epic", "legendary"]
	)
	if equipment_ids.is_empty():
		_show_message("当前装备池无法生成史诗或传奇候选。")
		return
	if card_id.is_empty() or not run_state.delete_encounter_card(card_id):
		_show_message("删牌失败，请重新选择。")
		return
	run_state.set_encounter_phase("equipment_reward", "equipment", equipment_ids)
	_save_and_show_encounter()


func _show_encounter_reward_screen() -> void:
	var encounter := run_state.pending_encounter
	var kind := str(encounter.get("reward_kind", ""))
	var reward_ids: Array = encounter.get("reward_ids", [])
	_clear_content()
	build_label.text = "奇遇 · 奖励三选一"
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	content_host.add_child(page)
	var reward_title: String = {
		"card": "择一收入牌组",
		"equipment": "择一作为军中重器",
		"soul": "择一收归将魂",
	}.get(kind, "选择奖励")
	var reward_mark := "器" if kind == "equipment" else ("魂" if kind == "soul" else "牌")
	page.add_child(_make_outgame_page_header(
		reward_title,
		"候选已由命途定下 · 领取后本次奇遇结束",
		COLOR_GOLD,
		reward_mark
	))
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	page.add_child(row)
	for item_id_value in reward_ids:
		row.add_child(_make_encounter_reward_panel(kind, str(item_id_value)))
	footer_label.text = "奇遇奖励不可跳过；卡牌、装备或将魂会立即加入本局收藏。"


func _make_encounter_reward_panel(kind: String, item_id: String) -> PanelContainer:
	var item := (
		repository.get_item("cards", item_id)
		if kind == "card"
		else repository.get_item("equipment", item_id)
		if kind == "equipment"
		else repository.get_item("souls", item_id)
	)
	var rarity := str(item.get("rarity", "common"))
	var rarity_color: Color = QUALITY_COLORS.get(rarity, COLOR_MUTED)
	var panel := _make_choice_panel(rarity_color, Vector2(16, 13))
	panel.name = "ChoiceFrame_EncounterReward_%s_%s" % [kind, item_id]
	var reward_mark := Label.new()
	reward_mark.text = "器" if kind == "equipment" else ("魂" if kind == "soul" else _card_art_mark(item))
	reward_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	reward_mark.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	reward_mark.add_theme_font_override("font", UISkinScript.heading_font())
	reward_mark.add_theme_font_size_override("font_size", 84)
	reward_mark.add_theme_color_override("font_color", Color(rarity_color, 0.09))
	reward_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(reward_mark)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	panel.add_child(box)
	var rarity_label := Label.new()
	rarity_label.text = "%s · %s" % [
		QUALITY_NAMES.get(rarity, rarity),
		"卡牌" if kind == "card" else ("装备" if kind == "equipment" else "将魂"),
	]
	rarity_label.add_theme_font_size_override("font_size", 14)
	rarity_label.add_theme_color_override("font_color", rarity_color)
	box.add_child(rarity_label)
	var title := Label.new()
	title.text = str(item.get("name", item_id))
	if kind != "equipment":
		title.text = "%d令 · %s" % [int(item.get("cost", 0)), title.text]
	title.add_theme_font_override("font", UISkinScript.heading_font())
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(title)
	if kind == "card" and str(item.get("type", "")) == "corps" or kind == "soul":
		var stats := Label.new()
		stats.text = "%d/%d · %s" % [
			int(item.get("attack", 0)),
			int(item.get("health", 0)),
			"后援" if str(item.get("position", "front")) == "rear" else "前军",
		]
		stats.add_theme_font_size_override("font_size", 15)
		stats.add_theme_color_override("font_color", COLOR_GOLD)
		box.add_child(stats)
	if ["card", "soul"].has(kind):
		box.add_child(_make_embedded_card_art(item, Vector2(0, 145), rarity_color))
	var description := Label.new()
	description.text = str(item.get("description", ""))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description.add_theme_font_size_override("font_size", 16)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(description)
	var choose_button := _make_button("领取", rarity_color.darkened(0.3), true)
	choose_button.pressed.connect(_claim_encounter_reward.bind(kind, item_id))
	box.add_child(choose_button)
	return panel


func _claim_encounter_reward(kind: String, item_id: String) -> void:
	if not run_state.claim_encounter_reward(kind, item_id):
		_show_message("该奖励已经不在当前候选中。")
		return
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	show_map_screen()


func _get_shop_item_data(kind: String, item_id: String) -> Dictionary:
	match kind:
		"soul":
			return repository.get_item("souls", item_id)
		"equipment":
			return repository.get_item("equipment", item_id)
		_:
			return repository.get_item("cards", item_id)


func show_rest_screen() -> void:
	if run_state == null or str(run_state.pending_node.get("type", "")) != "rest":
		show_node_entry_screen()
		return
	_clear_content()
	var quality := str(run_state.pending_node.get("quality", "common"))
	var quality_color: Color = QUALITY_COLORS.get(quality, COLOR_MUTED)
	build_label.text = "修整 · %s" % QUALITY_NAMES.get(quality, quality)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	content_host.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(920, 0)
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	var status := HBoxContainer.new()
	status.add_theme_constant_override("separation", 12)
	status.add_child(_make_icon_stat("morale", "%d/%d" % [run_state.morale, run_state.max_morale], "当前军心", UISkinScript.TEXT))
	status.add_child(_make_icon_stat("copper", str(run_state.copper), "铜钱", UISkinScript.BRONZE_BRIGHT))
	box.add_child(_make_outgame_page_header(
		"暂息兵锋",
		"只能选择一项；结算后不能返回本轮三选一。",
		quality_color,
		"整",
		status
	))

	var choices := HBoxContainer.new()
	choices.size_flags_vertical = Control.SIZE_EXPAND_FILL
	choices.add_theme_constant_override("separation", 16)
	box.add_child(choices)
	choices.add_child(_make_rest_option_panel(
		"休养生息",
		_rest_option_description(quality, "recover"),
		"recover",
		quality_color
	))
	choices.add_child(_make_rest_option_panel(
		"整军备战",
		_rest_option_description(quality, "prepare"),
		"prepare",
		quality_color
	))

	var back_button := _make_button("返回节点准备", Color("#3D4B59"))
	back_button.custom_minimum_size = Vector2(180, 44)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back_button.pressed.connect(show_node_entry_screen)
	box.add_child(back_button)
	footer_label.text = "正式选择前仍可返回；确认任一方案后立即结算并自动存档。"


func _make_rest_option_panel(
	title_text: String,
	description_text: String,
	option: String,
	color: Color
) -> PanelContainer:
	var panel := _make_choice_panel(color, Vector2(18, 16))
	panel.name = "ChoiceFrame_Rest_%s" % option
	panel.custom_minimum_size = Vector2(0, 250)
	var mark := Label.new()
	mark.name = "RestChoiceMark_%s" % option
	mark.text = "息" if option == "recover" else "备"
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mark.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	mark.add_theme_font_override("font", UISkinScript.heading_font())
	mark.add_theme_font_size_override("font_size", 100)
	mark.add_theme_color_override("font_color", Color(color, 0.09))
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(mark)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var title := Label.new()
	title.text = title_text
	title.add_theme_font_override("font", UISkinScript.heading_font())
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(title)
	var description := Label.new()
	description.text = description_text
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description.add_theme_font_size_override("font_size", 17)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(description)
	var choose_button := _make_button("选择%s" % title_text, color.darkened(0.3), true)
	choose_button.pressed.connect(_complete_rest.bind(option))
	box.add_child(choose_button)
	return panel


func _rest_option_description(quality: String, option: String) -> String:
	var descriptions := {
		"recover": {
			"common": "恢复12军心。",
			"rare": "恢复18军心，并获得10铜钱。",
			"epic": "恢复24军心，并获得20铜钱。",
			"legendary": "恢复30军心，然后获得装备三选一。",
		},
		"prepare": {
			"common": "恢复6军心，并获得10铜钱。",
			"rare": "恢复9军心，然后获得普通或稀有卡牌三选一。",
			"epic": "恢复12军心，然后获得稀有或史诗卡牌三选一。",
			"legendary": "恢复15军心，然后获得装备三选一。",
		},
	}
	return str(descriptions[option].get(quality, ""))


func _complete_rest(option: String) -> void:
	var quality := str(run_state.pending_node.get("quality", "common"))
	rest_result_summary = run_state.complete_rest(option)
	if rest_result_summary.is_empty():
		_show_message("修整结算失败。")
		return
	match str(rest_result_summary.get("reward_type", "")):
		"card":
			var rarities := ["common", "rare"] if quality == "rare" else ["rare", "epic"]
			run_state.set_pending_card_reward(
				card_reward_generator.generate_from_rarities(run_state.leader_id, rarities, _card_reward_count())
			)
		"equipment":
			run_state.set_pending_equipment_reward(
				equipment_reward_generator.generate(run_state.owned_equipment_ids, 3, run_state.owned_policy_ids)
			)
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	if not run_state.pending_card_reward_ids.is_empty():
		show_card_reward_screen()
	elif not run_state.pending_equipment_reward_ids.is_empty():
		show_equipment_reward_screen()
	else:
		show_rest_result_screen()


func show_rest_result_screen() -> void:
	if rest_result_summary.is_empty():
		show_map_screen()
		return
	_clear_content()
	build_label.text = "修整结算"
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	content_host.add_child(center)
	var panel := _make_panel(COLOR_SURFACE)
	panel.custom_minimum_size = Vector2(620, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var title := Label.new()
	title.text = "军伍已整"
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	box.add_child(title)
	var detail := Label.new()
	detail.text = "恢复军心：+%d\n获得铜钱：+%d\n城市收入：+%d" % [
		int(rest_result_summary.get("morale_restored", 0)),
		int(rest_result_summary.get("copper_reward", 0)),
		int(rest_result_summary.get("income", 0)),
	]
	detail.add_theme_font_size_override("font_size", 18)
	detail.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(detail)
	var continue_button := _make_button("返回版图", COLOR_GREEN)
	continue_button.pressed.connect(_leave_rest_result)
	box.add_child(continue_button)
	footer_label.text = "修整已消耗一次选择并写入自动存档。"


func _leave_rest_result() -> void:
	rest_result_summary = {}
	show_map_screen()


func _start_recruit() -> void:
	if run_state == null or str(run_state.pending_node.get("type", "")) != "recruit":
		show_node_entry_screen()
		return
	var quality := str(run_state.pending_node.get("quality", "common"))
	var cost := recruit_generator.cost_for_quality(quality)
	var options := recruit_generator.generate(
		quality,
		run_state.leader_id,
		run_state.owned_soul_ids,
		3,
		run_state.owned_policy_ids
	)
	if options.size() != 3:
		_show_message("当前卡池无法生成三名不同的招募候选。")
		return
	var summary := run_state.begin_recruit(options, cost)
	if summary.is_empty():
		_show_message("招募未能开始，请检查铜钱和节点状态。")
		return
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	show_recruit_screen()


func show_recruit_screen() -> void:
	if run_state == null:
		show_title_screen()
		return
	if run_state.pending_recruit_options.is_empty():
		show_map_screen()
		return

	_clear_content()
	build_label.text = "招募 · 三选一"
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	content_host.add_child(page)

	var header := HBoxContainer.new()
	page.add_child(header)
	var heading := Label.new()
	heading.text = "访贤募勇"
	heading.add_theme_font_size_override("font_size", 28)
	heading.add_theme_color_override("font_color", COLOR_TEXT)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var status := Label.new()
	status.text = "牌组 %d · 将魂 %d" % [
		run_state.deck_card_ids.size(),
		run_state.owned_soul_ids.size(),
	]
	status.add_theme_font_size_override("font_size", 16)
	status.add_theme_color_override("font_color", COLOR_GOLD)
	header.add_child(status)

	var hint := Label.new()
	hint.text = "费用已支付。选择一名候选收入军中，或放弃本次招募；退出后候选不会重抽。"
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", COLOR_MUTED)
	page.add_child(hint)

	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	page.add_child(row)
	for option in run_state.pending_recruit_options:
		row.add_child(_make_recruit_option_panel(option))

	var skip_button := _make_button("放弃招募", Color("#3D4B59"))
	skip_button.custom_minimum_size = Vector2(180, 44)
	skip_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	skip_button.pressed.connect(_skip_recruit)
	page.add_child(skip_button)
	footer_label.text = "军团会直接进入牌组；将魂进入收藏后，需要在将魂界面编入五个出战槽。"


func _make_recruit_option_panel(option: Dictionary) -> PanelContainer:
	var kind := str(option.get("kind", ""))
	var item_id := str(option.get("id", ""))
	var item := (
		repository.get_item("souls", item_id)
		if kind == "soul"
		else repository.get_item("cards", item_id)
	)
	var rarity := str(item.get("rarity", "common"))
	var rarity_color: Color = QUALITY_COLORS.get(rarity, COLOR_MUTED)
	var panel := _make_choice_panel(rarity_color)
	panel.name = "ChoiceFrame_Recruit_%s_%s" % [kind, item_id]
	panel.custom_minimum_size = Vector2(250, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	panel.add_child(box)

	var rarity_label := Label.new()
	rarity_label.text = "%s · %s" % [
		QUALITY_NAMES.get(rarity, rarity),
		"将魂" if kind == "soul" else "军团",
	]
	rarity_label.add_theme_font_size_override("font_size", 14)
	rarity_label.add_theme_color_override("font_color", rarity_color)
	box.add_child(rarity_label)

	var name_label := Label.new()
	name_label.text = "%d令 · %s" % [int(item.get("cost", 0)), str(item.get("name", ""))]
	name_label.add_theme_font_size_override("font_size", 23)
	name_label.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(name_label)

	var stats_label := Label.new()
	stats_label.text = "%s · %d/%d" % [
		"后援" if str(item.get("position", "front")) == "rear" else "前军",
		int(item.get("attack", 0)),
		int(item.get("health", 0)),
	]
	stats_label.add_theme_font_size_override("font_size", 15)
	stats_label.add_theme_color_override("font_color", COLOR_GOLD)
	box.add_child(stats_label)
	box.add_child(_make_embedded_card_art(item, Vector2(0, 150), rarity_color))

	var description := Label.new()
	description.text = str(item.get("description", ""))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description.add_theme_font_size_override("font_size", 16)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(description)

	var choose_button := _make_button(
		"收归将魂" if kind == "soul" else "招入牌组",
		rarity_color.darkened(0.3),
		true
	)
	choose_button.pressed.connect(_claim_recruit_option.bind(kind, item_id))
	box.add_child(choose_button)
	return panel


func _claim_recruit_option(kind: String, item_id: String) -> void:
	if not run_state.claim_recruit_option(kind, item_id):
		_show_message("该候选已经不在本次招募中。")
		return
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	if kind == "soul":
		show_soul_screen()
	else:
		show_map_screen()


func _skip_recruit() -> void:
	if not run_state.skip_recruit():
		show_map_screen()
		return
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	show_map_screen()


func show_battle_screen() -> void:
	if battle == null:
		show_node_entry_screen()
		return
	if battle.result != "":
		_show_battle_result()
		return

	_clear_content()
	_set_shell_chrome_visible(false)
	build_label.text = "%s · 第%d回合" % [battle.node.get("title", "攻城"), battle.player_turn]

	var screen := Control.new()
	screen.name = "BattleScreen"
	screen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_host.add_child(screen)

	var backdrop := TextureRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.texture = load("res://assets/ui/command_tent_table.png") as Texture2D
	backdrop.modulate = Color(0.80, 0.80, 0.80, 1.0)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(backdrop)

	var veil := ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.01, 0.015, 0.02, 0.22)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(veil)

	var page := VBoxContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("separation", 7)
	screen.add_child(page)
	page.add_child(_make_enemy_command_strip())

	var middle := HBoxContainer.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 8)
	page.add_child(middle)
	middle.add_child(_make_battle_table())
	middle.add_child(_make_battle_intel_scroll())

	page.add_child(_make_player_command_deck())

	footer_label.text = _battle_footer_text()


func _make_enemy_command_strip() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "EnemyCommandStrip"
	panel.custom_minimum_size = Vector2(0, 80)
	panel.add_theme_stylebox_override("panel", UISkinScript.band_style(
		Color(0.025, 0.025, 0.023, 0.97),
		UISkinScript.BRONZE,
		3,
		Vector2(15, 8)
	))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)

	var enemy_box := HBoxContainer.new()
	enemy_box.custom_minimum_size = Vector2(390, 0)
	enemy_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enemy_box.size_flags_stretch_ratio = 1.0
	enemy_box.add_theme_constant_override("separation", 8)
	row.add_child(enemy_box)
	if battle.is_boss_battle():
		var battle_boss := repository.get_item("bosses", str(battle.boss_id))
		var boss_portrait := _make_boss_portrait(
			battle_boss,
			"BattleBossPortrait",
			Vector2(44, 58)
		)
		if boss_portrait != null:
			enemy_box.add_child(boss_portrait)
	var enemy_copy := VBoxContainer.new()
	enemy_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enemy_box.add_child(enemy_copy)
	var enemy_name := Label.new()
	enemy_name.text = str(battle.encounter.get("name", battle.node.get("title", "敌军")))
	enemy_name.add_theme_font_override("font", UISkinScript.heading_font())
	enemy_name.add_theme_font_size_override("font_size", 24)
	enemy_name.add_theme_color_override("font_color", UISkinScript.TEXT)
	enemy_copy.add_child(enemy_name)
	var battle_kind := Label.new()
	battle_kind.text = battle.battle_briefing_title()
	battle_kind.add_theme_font_override("font", UISkinScript.body_font())
	battle_kind.add_theme_font_size_override("font_size", 11)
	battle_kind.add_theme_color_override("font_color", UISkinScript.BRONZE_BRIGHT)
	battle_kind.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	enemy_copy.add_child(battle_kind)

	var defense_button := _make_battle_core_status(
		"EnemyDefenseCoreStatus",
		"敌方城防 %d/%d" % [battle.enemy_defense, battle.enemy_max_defense],
		UISkinScript.BRONZE,
		"defense",
		_battle_stat_detail("敌方城防"),
		true
	)
	_prepare_battle_drop_target(defense_button, "enemy_defense")
	defense_button.pressed.connect(_on_battle_target_pressed.bind("enemy_defense"))
	row.add_child(defense_button)

	var right_flank := HBoxContainer.new()
	right_flank.custom_minimum_size = Vector2(390, 0)
	right_flank.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_flank.size_flags_stretch_ratio = 1.0
	right_flank.add_theme_constant_override("separation", 14)
	row.add_child(right_flank)

	var intent_box := VBoxContainer.new()
	intent_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_flank.add_child(intent_box)
	var intel_title := Label.new()
	intel_title.text = "战斗情报 · %s" % battle.enemy_intent_text()
	intel_title.add_theme_font_override("font", UISkinScript.body_font())
	intel_title.add_theme_font_size_override("font_size", 17)
	intel_title.add_theme_color_override("font_color", UISkinScript.DANGER.lightened(0.18))
	intel_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	intent_box.add_child(intel_title)
	var reason := Label.new()
	reason.text = "敌方行动 · %s  |  行动原因 %s  |  阵法 %s  |  妖术 %s" % [
		battle.enemy_intent_text(),
		battle.enemy_intent_reason_text(),
		_enemy_record_name(str(battle.encounter.get("formation_id", "")), "无"),
		_enemy_record_name(str(battle.encounter.get("spell_id", "")), "无"),
	]
	reason.add_theme_font_override("font", UISkinScript.body_font())
	reason.add_theme_font_size_override("font_size", 11)
	reason.add_theme_color_override("font_color", UISkinScript.MUTED)
	reason.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	intent_box.add_child(reason)
	if battle.is_boss_battle():
		var mechanic := Label.new()
		mechanic.text = "Boss机制 · %s" % str(battle.encounter.get("core_mechanic", "未知"))
		mechanic.add_theme_font_size_override("font_size", 11)
		mechanic.add_theme_color_override("font_color", UISkinScript.BRONZE_BRIGHT)
		intent_box.add_child(mechanic)

	var enemy_art_chips := HBoxContainer.new()
	enemy_art_chips.add_theme_constant_override("separation", 4)
	right_flank.add_child(enemy_art_chips)
	var formation_chip := _make_enemy_art_chip(
		str(battle.encounter.get("formation_id", "")),
		"EnemyFormationArt"
	)
	if formation_chip != null:
		enemy_art_chips.add_child(formation_chip)
	var spell_chip := _make_enemy_art_chip(
		str(battle.encounter.get("spell_id", "")),
		"EnemySpellArt"
	)
	if spell_chip != null:
		enemy_art_chips.add_child(spell_chip)

	var round_box := VBoxContainer.new()
	round_box.custom_minimum_size = Vector2(92, 0)
	right_flank.add_child(round_box)
	var round_value := Label.new()
	round_value.text = "第 %d 回合" % battle.player_turn
	round_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	round_value.add_theme_font_override("font", UISkinScript.heading_font())
	round_value.add_theme_font_size_override("font_size", 22)
	round_value.add_theme_color_override("font_color", UISkinScript.TEXT)
	round_box.add_child(round_value)
	var phase := Label.new()
	phase.text = "我方行动"
	phase.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	phase.add_theme_font_size_override("font_size", 11)
	phase.add_theme_color_override("font_color", UISkinScript.WEI.lightened(0.28))
	round_box.add_child(phase)
	_attach_battle_detail(panel, {
		"title": "战斗情报",
		"subtitle": battle.battle_briefing_title(),
		"body": battle.detailed_enemy_intent_text(),
		"keywords": _keyword_keys_for_text(battle.detailed_enemy_intent_text(), ["breach", "momentum"]),
	})
	return panel


func _make_enemy_art_chip(record_id: String, node_prefix: String) -> Button:
	if record_id.is_empty():
		return null
	var record := repository.get_item("enemies", record_id)
	var art := EnemyArtScript.make_texture_rect(record, "", node_prefix)
	if art == null:
		return null
	var button := _make_button("", UISkinScript.BRONZE.darkened(0.42))
	button.name = "%sChip_%s" % [node_prefix, record_id]
	button.custom_minimum_size = Vector2(48, 52)
	button.tooltip_text = "%s｜%s" % [
		str(record.get("name", "敌方战术")),
		str(record.get("description", "")),
	]
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.offset_left = 3
	art.offset_top = 3
	art.offset_right = -3
	art.offset_bottom = -3
	button.add_child(art)
	_attach_battle_detail(button, {
		"title": str(record.get("name", "敌方战术")),
		"subtitle": "敌方阵法" if str(record.get("record_type", "")) == "formation" else "敌方妖术",
		"body": str(record.get("description", "")),
		"keywords": _keyword_keys_for_text(str(record.get("description", "")), ["breach", "momentum"]),
	})
	return button


func _make_battle_core_status(
	node_name: String,
	text: String,
	accent: Color,
	icon_name: String,
	detail: Dictionary,
	accepts_battle_drop: bool = false
) -> Button:
	var button := _make_drag_button(text, accent.darkened(0.22)) if accepts_battle_drop else _make_button(text, accent.darkened(0.22))
	button.name = node_name
	button.custom_minimum_size = Vector2(190, 48)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UISkinScript.apply_battle_slot(button, accent, true)
	button.icon = UISkinScript.icon_texture(icon_name)
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 22)
	_attach_battle_detail(button, detail)
	return button


func _make_battle_table() -> PanelContainer:
	var table := PanelContainer.new()
	table.name = "BattleTable"
	table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var table_style := StyleBoxFlat.new()
	table_style.bg_color = Color(0.015, 0.022, 0.026, 0.60)
	table_style.content_margin_left = 10
	table_style.content_margin_right = 10
	table_style.content_margin_top = 8
	table_style.content_margin_bottom = 8
	table.add_theme_stylebox_override("panel", table_style)
	if not battle.pending_choice.is_empty():
		table.add_child(_make_pending_battle_choice())
		return table
	var field_box := VBoxContainer.new()
	field_box.name = "BattleFieldLayer"
	field_box.add_theme_constant_override("separation", 3)
	table.add_child(field_box)
	field_box.add_child(_make_formation_row("敌方阵法", battle.enemy_formation, true))
	field_box.add_child(_make_battle_slots_row("敌方后援", "enemy_rear", battle.enemy_rear))
	field_box.add_child(_make_battle_slots_row("敌方前军", "enemy_front", battle.enemy_front))
	field_box.add_child(_make_momentum_spine())
	field_box.add_child(_make_battle_slots_row("我方前军", "player_front", battle.player_front))
	field_box.add_child(_make_battle_slots_row("我方后援", "player_rear", battle.player_rear))
	field_box.add_child(_make_formation_row("我方阵法", battle.player_formation, false))
	return table


func _make_momentum_spine() -> PanelContainer:
	var spine := PanelContainer.new()
	spine.name = "BattleMomentumSpine"
	spine.custom_minimum_size = Vector2(0, 44)
	var accent := _momentum_color(battle.momentum)
	spine.add_theme_stylebox_override("panel", UISkinScript.band_style(
		Color(0.035, 0.032, 0.029, 0.97),
		accent,
		2,
		Vector2(9, 5)
	))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	spine.add_child(row)
	var state := Label.new()
	state.custom_minimum_size = Vector2(178, 0)
	state.text = "战势  %s  %+d" % [
		battle.momentum_name(),
		battle.momentum,
	]
	state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	state.add_theme_font_override("font", UISkinScript.heading_font())
	state.add_theme_font_size_override("font_size", 16)
	state.add_theme_color_override("font_color", accent)
	row.add_child(state)

	var track := HBoxContainer.new()
	track.name = "BattleMomentumTrack"
	track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track.add_theme_constant_override("separation", 3)
	row.add_child(track)
	for value in range(-3, 4):
		var segment := PanelContainer.new()
		segment.custom_minimum_size = Vector2(38, 26)
		segment.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var segment_color := _momentum_color(value)
		var active := value == battle.momentum
		segment.add_theme_stylebox_override("panel", UISkinScript.panel_style(
			Color(segment_color, 0.52 if active else 0.10),
			segment_color if active else Color(segment_color, 0.32),
			2 if active else 1,
			Vector2(2, 1),
			1
		))
		track.add_child(segment)
		var number := Label.new()
		number.text = "%+d" % value
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		number.add_theme_font_size_override("font_size", 12 if active else 10)
		number.add_theme_color_override("font_color", Color.WHITE if active else UISkinScript.MUTED)
		segment.add_child(number)

	var round_state := Label.new()
	round_state.custom_minimum_size = Vector2(190, 0)
	round_state.text = "本轮战况  %+d · %s" % [battle.round_situation_score, battle.round_situation_name()]
	round_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	round_state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	round_state.add_theme_font_size_override("font_size", 12)
	round_state.add_theme_color_override("font_color", UISkinScript.BRONZE_BRIGHT)
	row.add_child(round_state)
	_attach_battle_detail(spine, _battle_stat_detail("战势"))
	return spine


func _make_battle_intel_scroll() -> PanelContainer:
	var scroll_panel := PanelContainer.new()
	scroll_panel.name = "BattleIntelScroll"
	scroll_panel.custom_minimum_size = Vector2(282, 0)
	scroll_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_panel.add_theme_stylebox_override("panel", UISkinScript.rail_style(
		Color(0.035, 0.034, 0.031, 0.97),
		UISkinScript.BRONZE,
		3,
		Vector2(6, 6)
	))
	var watermark := Label.new()
	watermark.text = "军情"
	watermark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	watermark.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	watermark.add_theme_font_override("font", UISkinScript.heading_font())
	watermark.add_theme_font_size_override("font_size", 64)
	watermark.add_theme_color_override("font_color", Color(UISkinScript.BRONZE, 0.07))
	watermark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll_panel.add_child(watermark)
	battle_detail_host = VBoxContainer.new()
	battle_detail_host.custom_minimum_size = Vector2(268, 0)
	battle_detail_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_panel.add_child(battle_detail_host)
	_render_battle_detail_panel()
	return scroll_panel


func _make_player_command_deck() -> PanelContainer:
	var deck := PanelContainer.new()
	deck.name = "PlayerCommandDeck"
	deck.custom_minimum_size = Vector2(0, 220)
	deck.add_theme_stylebox_override("panel", UISkinScript.band_style(
		Color(0.018, 0.025, 0.029, 0.98),
		UISkinScript.BRONZE,
		3,
		Vector2(8, 6)
	))
	var deck_root := Control.new()
	deck.add_child(deck_root)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 8)
	deck_root.add_child(row)
	var action_panel := _make_battle_action_panel()
	action_panel.custom_minimum_size = Vector2(220, 0)
	row.add_child(action_panel)

	var hand_fan: Control = BattleHandViewScript.new()
	hand_fan.name = "BattleHandFan"
	hand_fan.custom_minimum_size = Vector2(0, 208)
	hand_fan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_fan.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(hand_fan)
	var hand_cards := []
	for hand_index in range(battle.hand.size()):
		hand_cards.append(_make_hand_card_button(hand_index))
	hand_fan.call("set_cards", hand_cards)

	row.add_child(_make_player_turn_controls())

	var morale_button := _make_battle_core_status(
		"PlayerMoraleCoreStatus",
		"我方军心 %d/%d" % [battle.player_morale, battle.player_max_morale],
		UISkinScript.STORM,
		"morale",
		_battle_stat_detail("我方军心")
	)
	morale_button.anchor_left = 0.5
	morale_button.anchor_right = 0.5
	morale_button.offset_left = -95
	morale_button.offset_top = -16
	morale_button.offset_right = 95
	morale_button.offset_bottom = 32
	morale_button.z_index = 20
	deck_root.add_child(morale_button)
	return deck


func _make_player_turn_controls() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "BattleTurnControls"
	panel.custom_minimum_size = Vector2(210, 0)
	panel.add_theme_stylebox_override("panel", UISkinScript.rail_style(
		Color(0.025, 0.032, 0.037, 0.96),
		UISkinScript.BRONZE_DARK,
		3,
		Vector2(10, 8)
	))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	box.add_child(header)
	var title := Label.new()
	title.text = "我方军令"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UISkinScript.heading_font())
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", UISkinScript.TEXT)
	header.add_child(title)
	var order_seal := PanelContainer.new()
	order_seal.name = "PlayerOrderSeal"
	order_seal.custom_minimum_size = Vector2(50, 50)
	var seal_style := UISkinScript.panel_style(
		Color(UISkinScript.STORM, 0.48),
		UISkinScript.BRONZE_BRIGHT,
		2,
		Vector2(3, 1),
		25
	)
	seal_style.shadow_color = Color(UISkinScript.STORM, 0.42)
	seal_style.shadow_size = 9
	order_seal.add_theme_stylebox_override("panel", seal_style)
	header.add_child(order_seal)
	var order_value := Label.new()
	order_value.text = str(battle.orders)
	order_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	order_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	order_value.add_theme_font_override("font", UISkinScript.heading_font())
	order_value.add_theme_font_size_override("font_size", 25)
	order_value.add_theme_color_override("font_color", Color.WHITE)
	order_seal.add_child(order_value)
	var stats := GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 12)
	stats.add_theme_constant_override("v_separation", 5)
	stats.add_child(_make_icon_stat("morale", "%d/%d" % [battle.player_morale, battle.player_max_morale], "军心", UISkinScript.TEXT, true))
	stats.add_child(_make_icon_stat("stored", str(battle.stored_orders), "蓄势", UISkinScript.JADE, true))
	stats.add_child(_make_icon_stat("deck", "%d/%d" % [battle.draw_pile.size(), battle.discard_pile.size()], "牌堆/弃牌", UISkinScript.MUTED, true))
	stats.add_child(_make_icon_stat("fallen", str(battle.fallen_souls.size()), "战殁", UISkinScript.BRONZE_BRIGHT, true))
	box.add_child(stats)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	var end_turn := _make_button("结束回合", Color("#74552D"))
	end_turn.custom_minimum_size = Vector2(0, 44)
	end_turn.add_theme_font_size_override("font_size", 14)
	UISkinScript.apply_button(end_turn, UISkinScript.BRONZE, true)
	end_turn.disabled = not battle.pending_choice.is_empty()
	end_turn.pressed.connect(_end_battle_turn)
	box.add_child(end_turn)
	return panel


func _make_battle_stat(caption: String, value: String, color: Color, important: bool = false) -> PanelContainer:
	var panel := _make_accent_panel(COLOR_IRON_RAISED, color.darkened(0.18)) if important else _make_panel(COLOR_IRON_RAISED)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(112, 52) if important else Vector2(74, 48)
	var panel_style := panel.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	panel_style.content_margin_left = 7
	panel_style.content_margin_top = 6
	panel_style.content_margin_right = 7
	panel_style.content_margin_bottom = 6
	panel_style.corner_radius_top_left = 3
	panel_style.corner_radius_top_right = 3
	panel_style.corner_radius_bottom_left = 3
	panel_style.corner_radius_bottom_right = 3
	panel.add_theme_stylebox_override("panel", panel_style)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var value_label := Label.new()
	value_label.text = value
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value_label.add_theme_font_size_override("font_size", 18 if important else 14)
	value_label.add_theme_color_override("font_color", color)
	box.add_child(value_label)
	var caption_label := Label.new()
	caption_label.text = caption
	caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption_label.add_theme_font_size_override("font_size", 12 if important else 10)
	caption_label.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(caption_label)
	return panel


func _make_battle_intent_panel() -> PanelContainer:
	var panel := _make_battle_frame("BattleIntentFrame", Color("#201B17"), COLOR_GOLD.darkened(0.18), 2)
	var style := panel.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	style.content_margin_left = 10
	style.content_margin_top = 7
	style.content_margin_right = 10
	style.content_margin_bottom = 7
	panel.add_theme_stylebox_override("panel", style)
	var detail_lines := [battle.battle_briefing_title(), "", "本场规则："]
	detail_lines.append_array(battle.battle_briefing_lines())
	detail_lines.append("")
	detail_lines.append("敌方行动：")
	detail_lines.append(battle.detailed_enemy_intent_text())
	detail_lines.append("")
	detail_lines.append("当前压力：")
	detail_lines.append_array(battle.battle_pressure_lines())
	var detail_body := "\n".join(detail_lines)
	_attach_battle_detail(panel, {
		"title": "战斗情报",
		"subtitle": "本场敌情与下回合预告",
		"body": detail_body,
		"keywords": _keyword_keys_for_text(detail_body, ["breach", "sleeping", "momentum"]),
	})
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)
	var title_label := Label.new()
	title_label.text = "战斗情报  |  %s" % battle.battle_briefing_title()
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.add_theme_font_size_override("font_size", 14)
	title_label.add_theme_color_override("font_color", COLOR_GOLD)
	box.add_child(title_label)
	var intent_label := Label.new()
	intent_label.text = "敌方行动  |  %s" % battle.enemy_intent_text()
	intent_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intent_label.add_theme_font_size_override("font_size", 14)
	intent_label.add_theme_color_override("font_color", Color("#E6BE82"))
	box.add_child(intent_label)
	var reason_label := Label.new()
	reason_label.text = "行动原因  %s  |  阵法  %s  |  妖术  %s" % [
		battle.enemy_intent_reason_text(),
		_enemy_record_name(str(battle.encounter.get("formation_id", "")), "无"),
		_enemy_record_name(str(battle.encounter.get("spell_id", "")), "无"),
	]
	reason_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reason_label.add_theme_font_size_override("font_size", 12)
	reason_label.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(reason_label)
	return panel


func _make_battle_log_panel() -> PanelContainer:
	var panel := _make_panel(Color("#131B24"))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	var title := Label.new()
	title.text = "最近战报"
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(title)
	var recent_logs := battle.log_entries.slice(maxi(0, battle.log_entries.size() - 6), battle.log_entries.size())
	if recent_logs.is_empty():
		recent_logs.append("战斗开始。悬停卡牌、单位、阵法或状态可查看说明。")
	for entry_value in recent_logs:
		var entry := str(entry_value)
		var label := Label.new()
		label.text = "• %s" % entry
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", 12)
		label.add_theme_color_override("font_color", _battle_log_color(entry))
		box.add_child(label)
	return panel


func _battle_log_color(entry: String) -> Color:
	if entry.contains("战况") or entry.contains("战势") or entry.contains("压阵") or entry.contains("死局") or entry.contains("逆命"):
		return Color("#D8AA4A")
	if entry.contains("破阵") or entry.contains("军心归零") or entry.contains("直击"):
		return Color("#D06A70")
	if entry.contains("敌方") or entry.contains("黄天") or entry.contains("妖坛") or entry.contains("战鼓"):
		return Color("#E6BE82")
	if entry.contains("阵亡") or entry.contains("战殁"):
		return Color("#A66AD4")
	return COLOR_MUTED


func _make_formation_row(caption: String, formation: Dictionary, enemy_side: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var label := Label.new()
	label.text = caption
	label.custom_minimum_size = Vector2(84, 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", COLOR_MUTED)
	row.add_child(label)
	var title := str(formation.get("name", "空阵法槽"))
	var description := str(formation.get("description", "没有阵法。阵法牌会占据此槽，新阵法会替换旧阵法。"))
	var button := _make_drag_button("%s｜%s" % [title, description], Color("#5C4B2F") if not formation.is_empty() else Color("#303B47"))
	button.custom_minimum_size = Vector2(0, 36)
	button.add_theme_font_size_override("font_size", 12)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UISkinScript.apply_battle_slot(
		button,
		UISkinScript.DANGER.darkened(0.20) if enemy_side else UISkinScript.STORM,
		not formation.is_empty()
	)
	_attach_battle_detail(button, _formation_detail(caption, formation, enemy_side))
	if not formation.is_empty():
		var formation_texture := _formation_art_texture(formation, enemy_side)
		if formation_texture != null:
			var side := "enemy" if enemy_side else "player"
			var formation_art := TextureRect.new()
			formation_art.name = "BattleFormationArt_%s_%s" % [side, str(formation.get("id", "unknown"))]
			formation_art.set_anchors_preset(Control.PRESET_FULL_RECT)
			formation_art.offset_left = 2
			formation_art.offset_top = 2
			formation_art.offset_right = -2
			formation_art.offset_bottom = -2
			formation_art.texture = formation_texture
			formation_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			formation_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			formation_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			formation_art.modulate = Color(0.76, 0.76, 0.76, 0.50)
			formation_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(formation_art)
			var veil := ColorRect.new()
			veil.set_anchors_preset(Control.PRESET_FULL_RECT)
			veil.color = Color(0.015, 0.02, 0.026, 0.40)
			veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(veil)
			var formation_title := Label.new()
			formation_title.name = "BattleFormationTitle_%s_%s" % [side, str(formation.get("id", "unknown"))]
			formation_title.set_anchors_preset(Control.PRESET_FULL_RECT)
			formation_title.offset_left = 10
			formation_title.offset_right = -10
			formation_title.text = "%s · %s" % [title, description]
			formation_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			formation_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			formation_title.add_theme_font_override("font", UISkinScript.body_font())
			formation_title.add_theme_font_size_override("font_size", 12)
			formation_title.add_theme_color_override("font_color", UISkinScript.TEXT)
			formation_title.add_theme_color_override("font_shadow_color", Color.BLACK)
			formation_title.add_theme_constant_override("shadow_offset_x", 1)
			formation_title.add_theme_constant_override("shadow_offset_y", 1)
			formation_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(formation_title)
			button.add_theme_color_override("font_color", Color.TRANSPARENT)
			button.add_theme_color_override("font_hover_color", Color.TRANSPARENT)
			button.add_theme_color_override("font_pressed_color", Color.TRANSPARENT)
			button.add_theme_color_override("font_focus_color", Color.TRANSPARENT)
			button.add_theme_color_override("font_disabled_color", Color.TRANSPARENT)
	row.add_child(button)
	return row


func _formation_art_texture(formation: Dictionary, enemy_side: bool) -> Texture2D:
	if enemy_side:
		return EnemyArtScript.texture_for(formation)
	var card_art_path := CardArtScript.path_for(formation)
	if card_art_path.is_empty() or not ResourceLoader.exists(card_art_path):
		return null
	return load(card_art_path) as Texture2D


func _make_battle_slots_row(caption: String, zone: String, slots: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var label := Label.new()
	label.text = caption
	label.custom_minimum_size = Vector2(84, 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", COLOR_MUTED)
	row.add_child(label)
	for index in range(slots.size()):
		row.add_child(_make_battle_slot_button(zone, index, slots[index]))
	return row


func _make_battle_slot_button(zone: String, index: int, unit: Variant) -> Button:
	var text := "空位"
	var color := Color("#303B47")
	if unit != null:
		var state_text := ""
		if bool(unit.get("sleeping", false)):
			state_text = " · 沉睡"
		elif int(unit.get("attacks_remaining", 0)) > 0:
			state_text = " · 可攻"
		text = "%s\n%d攻 / %d血%s" % [unit["name"], int(unit["attack"]), int(unit["health"]), state_text]
		color = Color("#6B473A") if zone.begins_with("enemy") else Color("#355A70")
	var button := _make_drag_button(text, color)
	var player_zone := ["player_front", "player_rear"].has(zone)
	button.custom_minimum_size = Vector2(0, 58)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 13)
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var slot_accent := UISkinScript.EMBER if zone.begins_with("enemy") else UISkinScript.STORM
	UISkinScript.apply_battle_slot(button, slot_accent, unit != null)
	var has_unit_face := false
	if unit != null:
		var source := {}
		var art_texture: Texture2D = null
		if player_zone:
			var card_id := str(unit.get("card_id", ""))
			source = _get_player_card_data(card_id) if not card_id.is_empty() else {}
			var card_art_path := CardArtScript.path_for(source)
			if not card_art_path.is_empty() and ResourceLoader.exists(card_art_path):
				art_texture = load(card_art_path) as Texture2D
		else:
			source = repository.get_item("enemies", str(unit.get("id", "")))
			if str(source.get("record_type", "")) == "unit":
				art_texture = EnemyArtScript.texture_for(source)
		if not source.is_empty() and art_texture != null:
			var face := BattleUnitFaceScript.new()
			face.configure(unit, source, art_texture, zone, index, slot_accent)
			face.set_anchors_preset(Control.PRESET_FULL_RECT)
			face.offset_left = 3
			face.offset_top = 3
			face.offset_right = -3
			face.offset_bottom = -3
			button.add_child(face)
			has_unit_face = true
	if has_unit_face:
		button.add_theme_color_override("font_color", Color.TRANSPARENT)
		button.add_theme_color_override("font_hover_color", Color.TRANSPARENT)
		button.add_theme_color_override("font_pressed_color", Color.TRANSPARENT)
		button.add_theme_color_override("font_focus_color", Color.TRANSPARENT)
		button.add_theme_color_override("font_hover_pressed_color", Color.TRANSPARENT)
		button.add_theme_color_override("font_disabled_color", Color.TRANSPARENT)
	elif unit != null:
		button.icon = UISkinScript.icon_texture("attack")
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 15)
	_prepare_battle_drop_target(button, "%s:%d" % [zone, index])
	_attach_battle_detail(button, _unit_slot_detail(zone, index, unit))
	if unit != null and ["player_front", "player_rear"].has(zone):
		var targets := battle.get_unit_attack_targets(zone, index)
		if not targets.is_empty():
			_prepare_battle_drag_source(button, {
				"kind": "attack",
				"attacker_zone": zone,
				"attacker_index": index,
				"targets": targets,
			}, "拖拽攻击\n%s" % unit["name"], color)
			button.tooltip_text = "拖拽到可攻击目标；也可以点击此单位后再点击目标。"
	button.pressed.connect(_on_battle_slot_pressed.bind(zone, index))
	return button


func _make_hand_card_button(hand_index: int) -> Button:
	var card := _get_player_card_data(str(battle.hand[hand_index]))
	var cost := battle.get_card_cost(hand_index)
	var stats := ""
	if ["corps", "soul"].has(str(card["type"])):
		stats = "  %d/%d" % [int(card["attack"]), int(card["health"])]
	var prefix := "弃置\n" if battle.pending_choice == "discard" else ""
	var rarity := str(card.get("rarity", "common"))
	var rarity_color: Color = QUALITY_COLORS.get(rarity, Color("#3E5265"))
	var type_name := _card_type_name(str(card["type"]))
	var quality_name := str(QUALITY_NAMES.get(rarity, rarity))
	var play_targets: Array = battle.get_play_targets(hand_index) if battle.pending_choice == "" else []
	var action_hint := "拖拽出牌"
	if battle.pending_choice == "discard":
		action_hint = "点击弃置"
	elif play_targets.is_empty():
		action_hint = "当前不可出牌"
	elif play_targets == ["none"]:
		action_hint = "点击立即使用"
	var button := _make_drag_button("%s%d令  %s\n%s%s · %s\n%s\n%s" % [
		prefix,
		cost,
		card["name"],
		type_name,
		stats,
		quality_name,
		card["description"],
		action_hint,
	], rarity_color.darkened(0.42))
	button.custom_minimum_size = Vector2(124, 176)
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.size_flags_vertical = Control.SIZE_SHRINK_END
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_color_override("font_color", Color.TRANSPARENT)
	button.add_theme_color_override("font_hover_color", Color.TRANSPARENT)
	button.add_theme_color_override("font_pressed_color", Color.TRANSPARENT)
	button.add_theme_color_override("font_disabled_color", Color.TRANSPARENT)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.tooltip_text = "悬停右侧显示详情；拖拽到合法目标出牌。\n%s｜%s\n%s" % [
		quality_name,
		type_name,
		card["description"],
	]
	var card_face := _make_hand_card_face(card, cost, prefix)
	card_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	card_face.offset_left = 3
	card_face.offset_top = 3
	card_face.offset_right = -3
	card_face.offset_bottom = -3
	button.add_child(card_face)
	_attach_battle_detail(button, _card_detail(card, cost))
	button.disabled = battle.pending_choice != "" and battle.pending_choice != "discard"
	if battle.pending_choice == "":
		button.disabled = play_targets.is_empty()
		if not play_targets.is_empty() and play_targets != ["none"]:
			_prepare_battle_drag_source(button, {
				"kind": "play",
				"hand_index": hand_index,
				"targets": play_targets,
			}, "拖拽出牌\n%d令 · %s" % [cost, card["name"]], rarity_color)
	button.pressed.connect(_on_hand_card_pressed.bind(hand_index))
	return button


func _make_hand_card_face(card: Dictionary, cost: int, prefix: String = "") -> PanelContainer:
	var rarity := str(card.get("rarity", "common"))
	var rarity_color: Color = QUALITY_COLORS.get(rarity, UISkinScript.BRONZE)
	var panel := PanelContainer.new()
	panel.name = "CardFace_%s" % str(card.get("id", "unknown"))
	var card_style := UISkinScript.panel_style(
		UISkinScript.BLACK_LACQUER,
		rarity_color.lightened(0.12),
		3,
		Vector2(3, 3),
		2
	)
	card_style.shadow_color = Color(rarity_color, 0.32)
	card_style.shadow_size = 8
	card_style.shadow_offset = Vector2(0, 4)
	panel.add_theme_stylebox_override("panel", card_style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 4)
	box.add_child(top)
	var cost_badge := PanelContainer.new()
	cost_badge.name = "CardCostSeal_%s" % str(card.get("id", "unknown"))
	cost_badge.custom_minimum_size = Vector2(28, 28)
	var cost_style := UISkinScript.panel_style(
		Color("#263F50"),
		UISkinScript.BRONZE_BRIGHT,
		2,
		Vector2(2, 1),
		14
	)
	cost_style.shadow_color = Color(UISkinScript.STORM, 0.46)
	cost_style.shadow_size = 5
	cost_badge.add_theme_stylebox_override("panel", cost_style)
	top.add_child(cost_badge)
	var cost_label := Label.new()
	cost_label.text = "%d\n令" % cost
	cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cost_label.add_theme_font_override("font", UISkinScript.body_font())
	cost_label.add_theme_font_size_override("font_size", 9)
	cost_label.add_theme_color_override("font_color", UISkinScript.TEXT)
	cost_badge.add_child(cost_label)
	var title := Label.new()
	title.text = "%s%s" % [prefix.replace("\n", ""), str(card.get("name", "未知牌"))]
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.add_theme_font_override("font", UISkinScript.heading_font())
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", UISkinScript.TEXT)
	top.add_child(title)

	var art := PanelContainer.new()
	art.name = "CardArtWindow_%s" % str(card.get("id", "unknown"))
	art.custom_minimum_size = Vector2(0, 70)
	art.add_theme_stylebox_override("panel", UISkinScript.panel_style(
		_card_art_color(card),
		rarity_color.darkened(0.08),
		2,
		Vector2(2, 1),
		1
	))
	box.add_child(art)
	_populate_card_art_window(art, card, 38, Color(rarity_color.lightened(0.44), 0.82))

	var type_bar := PanelContainer.new()
	type_bar.add_theme_stylebox_override("panel", UISkinScript.panel_style(
		Color(0.10, 0.11, 0.12, 0.94),
		Color(rarity_color, 0.54),
		0,
		Vector2(3, 1),
		0
	))
	box.add_child(type_bar)
	var type_label := Label.new()
	type_label.text = _card_face_type_line(card)
	type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	type_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	type_label.add_theme_font_override("font", UISkinScript.body_font())
	type_label.add_theme_font_size_override("font_size", 8)
	type_label.add_theme_color_override("font_color", UISkinScript.TEXT)
	type_bar.add_child(type_label)

	var rules_box := PanelContainer.new()
	rules_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rules_box.add_theme_stylebox_override("panel", UISkinScript.panel_style(
		Color("#D8CDB7"),
		Color(rarity_color, 0.46),
		0,
		Vector2(4, 2),
		0
	))
	box.add_child(rules_box)
	var rules := Label.new()
	rules.text = "效果｜%s" % _truncate_card_rules(str(card.get("description", "")), 44)
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	rules.max_lines_visible = 3
	rules.add_theme_font_override("font", UISkinScript.body_font())
	rules.add_theme_font_size_override("font_size", 8)
	rules.add_theme_color_override("font_color", UISkinScript.INK)
	rules_box.add_child(rules)

	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 4)
	box.add_child(stats)
	if ["corps", "soul"].has(str(card.get("type", ""))):
		stats.add_child(_make_card_face_stat("攻击", int(card.get("attack", 0)), true, rarity_color))
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stats.add_child(spacer)
		stats.add_child(_make_card_face_stat("生命", int(card.get("health", 0)), true, rarity_color))
	else:
		var strategy := Label.new()
		strategy.text = "谋略"
		strategy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		strategy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		strategy.add_theme_font_size_override("font_size", 9)
		strategy.add_theme_color_override("font_color", UISkinScript.MUTED)
		stats.add_child(strategy)
	_set_mouse_filter_recursive(panel, Control.MOUSE_FILTER_IGNORE)
	return panel


func _make_foresight_card_preview(card: Dictionary, cost: int) -> Control:
	var card_type := str(card.get("type", ""))
	var rarity := str(card.get("rarity", "common"))
	var rarity_color: Color = QUALITY_COLORS.get(rarity, Color("#3E5265"))
	var type_name := _card_type_name(card_type)
	var quality_name := str(QUALITY_NAMES.get(rarity, rarity))
	var stats := ""
	if ["corps", "soul"].has(card_type):
		stats = "\n%d攻击 / %d生命" % [int(card.get("attack", 0)), int(card.get("health", 0))]
	var description := str(card.get("description", ""))
	var hint := "留在牌顶会让下次抽牌优先抽到它；置于牌底会延后抽到它。"
	var preview := _make_button("%d令  %s\n%s · %s%s\n%s\n%s" % [
		cost,
		str(card.get("name", "未知牌")),
		type_name,
		quality_name,
		stats,
		description,
		hint,
	], rarity_color.darkened(0.42))
	preview.custom_minimum_size = Vector2(0, 118)
	preview.alignment = HORIZONTAL_ALIGNMENT_LEFT
	preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preview.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	preview.add_theme_font_size_override("font_size", 13)
	preview.tooltip_text = "悬停右侧显示完整说明；右键固定说明。\n%s" % hint
	preview.add_theme_color_override("font_color", Color.TRANSPARENT)
	preview.add_theme_color_override("font_hover_color", Color.TRANSPARENT)
	preview.add_theme_color_override("font_pressed_color", Color.TRANSPARENT)
	var card_face := _make_placeholder_card_face(card, cost, Vector2(0, 142), true, hint)
	card_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	card_face.offset_left = 8
	card_face.offset_top = 8
	card_face.offset_right = -8
	card_face.offset_bottom = -8
	preview.add_child(card_face)
	var detail := _card_detail(card, cost)
	detail["subtitle"] = "预见详情"
	detail["body"] = "%s\n\n%s" % [description, hint]
	_attach_battle_detail(preview, detail)
	return preview


func _make_placeholder_card_face(
	card: Dictionary,
	cost: int,
	minimum_size: Vector2,
	compact: bool,
	hint: String = "",
	prefix: String = ""
) -> PanelContainer:
	var card_type := str(card.get("type", ""))
	var rarity := str(card.get("rarity", "common"))
	var rarity_color: Color = QUALITY_COLORS.get(rarity, COLOR_GOLD)
	var panel := PanelContainer.new()
	panel.name = "CardFace_%s" % str(card.get("id", "unknown"))
	panel.custom_minimum_size = minimum_size
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_mouse_filter_recursive(panel, Control.MOUSE_FILTER_IGNORE)

	var style := StyleBoxFlat.new()
	style.bg_color = Color("#131519")
	style.border_color = rarity_color.darkened(0.18)
	style.set_border_width_all(2 if compact else 3)
	style.set_corner_radius_all(4 if compact else 6)
	style.content_margin_left = 2 if compact else 10
	style.content_margin_top = 2 if compact else 10
	style.content_margin_right = 2 if compact else 10
	style.content_margin_bottom = 2 if compact else 10
	style.shadow_color = Color(0, 0, 0, 0.42)
	style.shadow_size = 4 if compact else 7
	style.shadow_offset = Vector2(0, 2 if compact else 3)
	panel.add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1 if compact else 6)
	panel.add_child(box)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 5 if compact else 8)
	box.add_child(top_row)

	var cost_badge := PanelContainer.new()
	cost_badge.custom_minimum_size = Vector2(25, 25) if compact else Vector2(44, 44)
	var cost_style := StyleBoxFlat.new()
	cost_style.bg_color = Color("#28465A")
	cost_style.border_color = COLOR_GOLD.darkened(0.1)
	cost_style.set_border_width_all(2)
	cost_style.set_corner_radius_all(4)
	cost_badge.add_theme_stylebox_override("panel", cost_style)
	top_row.add_child(cost_badge)

	var cost_label := Label.new()
	cost_label.text = "%d\n令" % cost
	cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cost_label.add_theme_font_size_override("font_size", 9 if compact else 13)
	cost_label.add_theme_color_override("font_color", Color("#FFF7DF"))
	cost_badge.add_child(cost_label)

	var title_box := PanelContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title_style := StyleBoxFlat.new()
	title_style.bg_color = rarity_color.darkened(0.58)
	title_style.border_color = rarity_color.darkened(0.08)
	title_style.set_border_width_all(1)
	title_style.set_corner_radius_all(3)
	title_style.content_margin_left = 6
	title_style.content_margin_top = 3
	title_style.content_margin_right = 6
	title_style.content_margin_bottom = 3
	title_box.add_theme_stylebox_override("panel", title_style)
	top_row.add_child(title_box)

	var title_label := Label.new()
	title_label.text = "%s%s" % [prefix, str(card.get("name", "未知牌"))]
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_label.add_theme_font_size_override("font_size", 12 if compact else 21)
	title_label.add_theme_color_override("font_color", Color("#FFF7DF"))
	title_box.add_child(title_label)

	var art_box := PanelContainer.new()
	art_box.custom_minimum_size = Vector2(64, 48) if compact else Vector2(0, 116)
	var art_style := StyleBoxFlat.new()
	art_style.bg_color = _card_art_color(card)
	art_style.border_color = COLOR_BRASS_DARK
	art_style.set_border_width_all(1 if compact else 2)
	art_style.set_corner_radius_all(2 if compact else 4)
	art_style.border_blend = true
	art_box.add_theme_stylebox_override("panel", art_style)
	var card_detail_host: VBoxContainer = box
	if compact:
		var body_row := HBoxContainer.new()
		body_row.add_theme_constant_override("separation", 4)
		box.add_child(body_row)
		body_row.add_child(art_box)
		card_detail_host = VBoxContainer.new()
		card_detail_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_detail_host.add_theme_constant_override("separation", 2)
		body_row.add_child(card_detail_host)
	else:
		box.add_child(art_box)

	_populate_card_art_window(art_box, card, 17 if compact else 38, Color("#D7C49A"))

	var type_pill := PanelContainer.new()
	var pill_style := StyleBoxFlat.new()
	pill_style.bg_color = Color("#272A2F")
	pill_style.border_color = COLOR_BRASS_DARK.darkened(0.2)
	pill_style.set_border_width_all(1)
	pill_style.set_corner_radius_all(2)
	pill_style.content_margin_left = 5
	pill_style.content_margin_top = 1 if compact else 2
	pill_style.content_margin_right = 5
	pill_style.content_margin_bottom = 1 if compact else 2
	type_pill.add_theme_stylebox_override("panel", pill_style)
	card_detail_host.add_child(type_pill)

	var type_label := Label.new()
	type_label.text = _card_face_type_line(card)
	type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	type_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	type_label.add_theme_font_size_override("font_size", 9 if compact else 14)
	type_label.add_theme_color_override("font_color", Color("#FFF7DF"))
	type_pill.add_child(type_label)

	var rules_box := PanelContainer.new()
	rules_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var rules_style := StyleBoxFlat.new()
	rules_style.bg_color = COLOR_PARCHMENT
	rules_style.border_color = COLOR_BRASS_DARK
	rules_style.set_border_width_all(1)
	rules_style.set_corner_radius_all(2)
	rules_style.content_margin_left = 5
	rules_style.content_margin_top = 1 if compact else 3
	rules_style.content_margin_right = 5
	rules_style.content_margin_bottom = 1 if compact else 3
	rules_box.add_theme_stylebox_override("panel", rules_style)
	card_detail_host.add_child(rules_box)

	var rules := Label.new()
	var rules_text := _card_rules_text(card, compact)
	rules.text = "效果｜%s" % rules_text
	if not hint.is_empty() and not compact:
		rules.text = "%s\n%s" % [rules.text, hint]
	rules.autowrap_mode = TextServer.AUTOWRAP_OFF if compact else TextServer.AUTOWRAP_WORD_SMART
	rules.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	rules.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rules.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rules.add_theme_font_size_override("font_size", 9 if compact else 14)
	rules.add_theme_color_override("font_color", COLOR_INK)
	rules_box.add_child(rules)

	var stats_row := HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", 8)
	box.add_child(stats_row)
	if ["corps", "soul"].has(card_type):
		stats_row.add_child(_make_card_face_stat("攻击", int(card.get("attack", 0)), compact, rarity_color))
		var stat_spacer := Control.new()
		stat_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stats_row.add_child(stat_spacer)
		stats_row.add_child(_make_card_face_stat("生命", int(card.get("health", 0)), compact, rarity_color))
	else:
		var no_stats := Label.new()
		no_stats.text = "谋略"
		no_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		no_stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		no_stats.add_theme_font_size_override("font_size", 10 if compact else 13)
		no_stats.add_theme_color_override("font_color", COLOR_MUTED)
		stats_row.add_child(no_stats)

	_set_mouse_filter_recursive(panel, Control.MOUSE_FILTER_IGNORE)
	return panel


func _card_art_mark(card: Dictionary) -> String:
	match str(card.get("type", "")):
		"corps":
			return "军"
		"soul":
			return "魂"
		"tactic":
			return "策"
		"formation":
			return "阵"
		"leader":
			return "令"
		"status":
			return "势"
		_:
			return "命"


func _populate_card_art_window(
	host: Container,
	card: Dictionary,
	fallback_font_size: int,
	fallback_color: Color
) -> void:
	var texture := CardArtScript.make_texture_rect(card)
	if texture != null:
		host.add_child(texture)
		return
	var mark := Label.new()
	mark.text = _card_art_mark(card)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.add_theme_font_override("font", UISkinScript.heading_font())
	mark.add_theme_font_size_override("font_size", fallback_font_size)
	mark.add_theme_color_override("font_color", fallback_color)
	mark.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.72))
	mark.add_theme_constant_override("shadow_offset_x", 1)
	mark.add_theme_constant_override("shadow_offset_y", 2)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(mark)


func _make_embedded_card_art(
	card: Dictionary,
	minimum_size: Vector2,
	accent_color: Color
) -> PanelContainer:
	var art_box := PanelContainer.new()
	art_box.name = "CardArtWindow_%s" % str(card.get("id", "unknown"))
	art_box.custom_minimum_size = minimum_size
	art_box.add_theme_stylebox_override("panel", UISkinScript.panel_style(
		_card_art_color(card),
		accent_color.darkened(0.08),
		2,
		Vector2(2, 2),
		2
	))
	_populate_card_art_window(art_box, card, 36, accent_color.lightened(0.22))
	return art_box


func _card_art_color(card: Dictionary) -> Color:
	match str(card.get("faction", "neutral")):
		"wei":
			return Color("#263845")
		"shu":
			return Color("#49302D")
		"wu":
			return Color("#2D413A")
		"qun":
			return Color("#41372D")
		_:
			return Color("#30343A")


func _card_rules_text(card: Dictionary, compact: bool) -> String:
	var description := str(card.get("description", ""))
	if compact:
		return _truncate_card_rules(description, 30)
	return description


func _truncate_card_rules(description: String, max_length: int) -> String:
	if description.length() <= max_length:
		return description
	return "%s..." % description.substr(0, max_length)


func _make_card_face_stat(caption: String, value: int, compact: bool, color: Color) -> PanelContainer:
	var stat := PanelContainer.new()
	stat.custom_minimum_size = Vector2(42, 18) if compact else Vector2(76, 40)
	var style := StyleBoxFlat.new()
	style.bg_color = color.darkened(0.55)
	style.border_color = color.darkened(0.08)
	style.set_border_width_all(1 if compact else 2)
	style.set_corner_radius_all(3 if compact else 4)
	style.content_margin_left = 5
	style.content_margin_top = 2
	style.content_margin_right = 5
	style.content_margin_bottom = 2
	stat.add_theme_stylebox_override("panel", style)

	var label := Label.new()
	label.text = "%d %s" % [value, caption]
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 9 if compact else 15)
	label.add_theme_color_override("font_color", Color("#FFF7DF"))
	stat.add_child(label)
	return stat


func _card_face_type_line(card: Dictionary) -> String:
	var rarity := str(card.get("rarity", "common"))
	var parts := [
		str(QUALITY_NAMES.get(rarity, rarity)),
		_card_type_name(str(card.get("type", ""))),
	]
	for keyword_value in _keyword_keys_for_text(str(card.get("description", "")), card.get("keywords", [])):
		var keyword_name := _keyword_display_name(str(keyword_value))
		if not keyword_name.is_empty() and not parts.has(keyword_name):
			parts.append(keyword_name)
	return " · ".join(parts)


func _keyword_display_name(keyword_key: String) -> String:
	var explanation := str(KEYWORD_HELP.get(keyword_key, ""))
	var separator := explanation.find("：")
	if separator > 0:
		return explanation.substr(0, separator)
	return keyword_key


func _set_mouse_filter_recursive(node: Node, mouse_filter: MouseFilter) -> void:
	if node is Control:
		(node as Control).mouse_filter = mouse_filter
	for child in node.get_children():
		_set_mouse_filter_recursive(child, mouse_filter)


func _attach_battle_detail(control: Control, detail: Dictionary) -> void:
	control.mouse_entered.connect(_show_battle_detail.bind(detail))
	control.mouse_exited.connect(_hide_battle_detail)
	control.gui_input.connect(_handle_battle_detail_input.bind(detail))


func _show_battle_detail(detail: Dictionary) -> void:
	battle_hover_detail = detail.duplicate(true)
	_render_battle_detail_panel()


func _hide_battle_detail() -> void:
	battle_hover_detail = {}
	_render_battle_detail_panel()


func _handle_battle_detail_input(event: InputEvent, detail: Dictionary) -> void:
	if not event is InputEventMouseButton:
		return
	var mouse_event := event as InputEventMouseButton
	if not mouse_event.pressed or mouse_event.button_index != MOUSE_BUTTON_RIGHT:
		return
	_pin_battle_detail(detail)


func _pin_battle_detail(detail: Dictionary = {}) -> void:
	if detail.is_empty():
		battle_pinned_detail = {}
	else:
		battle_pinned_detail = detail.duplicate(true)
	_render_battle_detail_panel()


func _render_battle_detail_panel() -> void:
	if battle_detail_host == null:
		return
	for child in battle_detail_host.get_children():
		battle_detail_host.remove_child(child)
		child.queue_free()

	var detail := battle_hover_detail if not battle_hover_detail.is_empty() else battle_pinned_detail
	var detail_scroll := ScrollContainer.new()
	detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	battle_detail_host.add_child(detail_scroll)

	var panel := PanelContainer.new()
	panel.name = "BattleDetailFrame"
	var detail_style := StyleBoxFlat.new()
	detail_style.bg_color = Color.TRANSPARENT
	detail_style.content_margin_left = 8
	detail_style.content_margin_top = 6
	detail_style.content_margin_right = 8
	detail_style.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", detail_style)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	if detail.has("card"):
		var preview_card: Dictionary = detail.get("card", {})
		if not preview_card.is_empty():
			box.add_child(_make_placeholder_card_face(
				preview_card,
				int(detail.get("card_cost", preview_card.get("cost", 0))),
				Vector2(0, 330),
				false
			))

	var title := Label.new()
	title.text = str(detail.get("title", "战斗说明"))
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#F4D38B") if not detail.is_empty() else COLOR_TEXT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = str(detail.get("subtitle", "悬停或右键查看卡牌、单位与战势。"))
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", COLOR_MUTED)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(subtitle)

	var stats: Array = detail.get("stats", [])
	for stat_value in stats:
		var stat := str(stat_value)
		if stat.is_empty():
			continue
		var stat_label := Label.new()
		stat_label.text = stat
		stat_label.add_theme_font_size_override("font_size", 13)
		stat_label.add_theme_color_override("font_color", COLOR_TEXT)
		stat_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(stat_label)

	var body_text := str(detail.get("body", "先读敌方行动，再决定站位与出牌。"))
	var body := Label.new()
	body.text = body_text
	body.add_theme_font_size_override("font_size", 14)
	body.add_theme_color_override("font_color", COLOR_TEXT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(body)

	var keyword_keys := _keyword_keys_for_text(body_text, detail.get("keywords", []))
	if not keyword_keys.is_empty():
		var keyword_title := Label.new()
		keyword_title.text = "关键词"
		keyword_title.add_theme_font_size_override("font_size", 14)
		keyword_title.add_theme_color_override("font_color", COLOR_GOLD)
		box.add_child(keyword_title)
		for key in keyword_keys:
			var explanation := str(KEYWORD_HELP.get(str(key), ""))
			if explanation.is_empty():
				continue
			var keyword_label := Label.new()
			keyword_label.text = "• %s" % explanation
			keyword_label.add_theme_font_size_override("font_size", 12)
			keyword_label.add_theme_color_override("font_color", COLOR_MUTED)
			keyword_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(keyword_label)

	var pin_button := _make_button("固定当前说明" if not battle_hover_detail.is_empty() else "固定悬停说明", Color("#3D5368"))
	if battle_hover_detail.is_empty() and not battle_pinned_detail.is_empty():
		pin_button.text = "取消固定说明"
	pin_button.custom_minimum_size = Vector2(0, 34)
	pin_button.add_theme_font_size_override("font_size", 14)
	pin_button.pressed.connect(_toggle_detail_pin_from_panel)
	box.add_child(pin_button)

	var log_title := Label.new()
	log_title.text = "最近战报"
	log_title.add_theme_font_size_override("font_size", 14)
	log_title.add_theme_color_override("font_color", COLOR_GOLD)
	box.add_child(log_title)
	var recent_logs := battle.log_entries.slice(maxi(0, battle.log_entries.size() - 6), battle.log_entries.size()) if battle != null else []
	if recent_logs.is_empty():
		recent_logs.append("战斗开始。悬停卡牌、单位、阵法或状态可查看说明。")
	for entry_value in recent_logs:
		var entry := str(entry_value)
		var log_label := Label.new()
		log_label.text = "• %s" % entry
		log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		log_label.add_theme_font_size_override("font_size", 12)
		log_label.add_theme_color_override("font_color", _battle_log_color(entry))
		box.add_child(log_label)


func _toggle_detail_pin_from_panel() -> void:
	if not battle_hover_detail.is_empty():
		_pin_battle_detail(battle_hover_detail)
	elif not battle_pinned_detail.is_empty():
		_pin_battle_detail({})


func _card_detail(card: Dictionary, cost: int) -> Dictionary:
	var card_type := str(card.get("type", ""))
	var stats := [
		"%d令 · %s · %s" % [
			cost,
			QUALITY_NAMES.get(str(card.get("rarity", "common")), str(card.get("rarity", "common"))),
			_card_type_name(card_type),
		],
	]
	if ["corps", "soul"].has(card_type):
		stats.append("%d攻击 / %d生命" % [int(card.get("attack", 0)), int(card.get("health", 0))])
	return {
		"title": str(card.get("name", "卡牌")),
		"subtitle": "手牌详情",
		"stats": stats,
		"body": str(card.get("description", "")),
		"keywords": _keyword_keys_for_text(str(card.get("description", "")), card.get("keywords", [])),
		"card": card.duplicate(true),
		"card_cost": cost,
	}


func _unit_slot_detail(zone: String, index: int, unit: Variant) -> Dictionary:
	if unit == null:
		return {
			"title": "空位",
			"subtitle": _zone_name(zone, index),
			"body": "该槽位当前没有单位。前军负责交战和阻挡，后援通常提供远射或持续效果。",
			"keywords": ["ranged"] if zone.ends_with("rear") else [],
		}
	var unit_dict: Dictionary = unit
	var state_bits := []
	if bool(unit_dict.get("sleeping", false)):
		state_bits.append("沉睡")
	if bool(unit_dict.get("stunned", false)):
		state_bits.append("震慑")
	if int(unit_dict.get("attacks_remaining", 0)) > 0:
		state_bits.append("可攻击%d次" % int(unit_dict.get("attacks_remaining", 0)))
	if int(unit_dict.get("breach", 0)) > 0:
		state_bits.append("破阵%d" % int(unit_dict.get("breach", 0)))
	var stats := [
		"%s · %d攻击 / %d/%d生命" % [
			_zone_name(zone, index),
			int(unit_dict.get("attack", 0)),
			int(unit_dict.get("health", 0)),
			int(unit_dict.get("max_health", unit_dict.get("health", 0))),
		],
	]
	if not state_bits.is_empty():
		stats.append("状态：%s" % "、".join(state_bits))
	var body := _unit_description(unit_dict)
	var keyword_keys := _keyword_keys_for_text(body, unit_dict.get("keywords", []))
	if bool(unit_dict.get("sleeping", false)):
		keyword_keys.append("sleeping")
	if bool(unit_dict.get("stunned", false)):
		keyword_keys.append("stunned")
	if int(unit_dict.get("breach", 0)) > 0:
		keyword_keys.append("breach")
	return {
		"title": str(unit_dict.get("name", "单位")),
		"subtitle": "场上单位",
		"stats": stats,
		"body": body,
		"keywords": _unique_strings(keyword_keys),
	}


func _formation_detail(caption: String, formation: Dictionary, enemy_side: bool) -> Dictionary:
	var title := str(formation.get("name", "空阵法槽"))
	var body := str(formation.get("description", "没有阵法。阵法牌会占据此槽，新阵法会替换旧阵法。"))
	return {
		"title": title,
		"subtitle": "%s · %s" % [caption, "敌方" if enemy_side else "我方"],
		"body": body,
		"keywords": _keyword_keys_for_text(body, ["seize"]),
	}


func _enemy_record_name(record_id: String, fallback: String) -> String:
	if record_id.is_empty():
		return fallback
	var record := repository.get_item("enemies", record_id)
	return str(record.get("name", fallback))


func _battle_stat_detail(stat_name: String) -> Dictionary:
	match stat_name:
		"我方军心":
			return {"title": "我方军心", "subtitle": "失败条件", "body": "军心归零则本局失败。恢复军心只能延缓败亡，若场面失控仍会继续承压。"}
		"敌方城防":
			return {"title": "敌方城防", "subtitle": "胜利目标", "body": "敌方城防归零即获得胜利。没有敌方前军时，我方前军通常可以直击城防。", "keywords": ["breach"]}
		"军令":
			return {"title": "军令", "subtitle": "本回合费用", "body": "打出卡牌会消耗军令。回合结束时，未用军令会转化为蓄势。"}
		"蓄势":
			return {"title": "蓄势", "subtitle": "下回合额外军令", "body": "回合结束时可保留未用军令到下回合，普通蓄势最多2。", "keywords": ["store"]}
		"战势":
			return {"title": "战势", "subtitle": "%+d · %s" % [battle.momentum, battle.momentum_name()], "body": "战势代表战场主动权。胜势/压阵下，每个我方回合首次前军主动攻击伤害+1；败势/死局下，每个我方回合首次前军主动攻击伤害-1但最低1，首次计策伤害+1。自然击杀、直击、摧毁阵法和轮末前军战力差会先累计为本轮战况，再统一改变一次战势。", "keywords": ["momentum", "press", "advantage", "disadvantage", "deadlock"]}
		"本轮战况":
			return {"title": "本轮战况", "subtitle": "%+d · %s" % [battle.round_situation_score, battle.round_situation_name()], "body": "本轮战况记录这一轮攻防的自然优势：击杀敌军、我方直击城防、摧毁敌方阵法会提高；我方阵亡、敌方直击军心、我方阵法被毁会降低。敌方回合结束后还会比较双方前军战力，领先至少2的一方再获得战况。结算时只看正负，最多让战势变化1点。", "keywords": ["momentum", "breach"]}
		"牌堆":
			return {"title": "牌堆 / 弃牌", "subtitle": "抽牌循环", "body": "起手抽5张，每个玩家回合开始自然抽5张。回合结束时，未打出的手牌会进入弃牌堆；手牌上限10张，超出上限的新抽卡会进入弃牌堆；牌堆为空时会洗入弃牌堆继续抽。"}
		"战殁":
			return {"title": "战殁", "subtitle": "本场阵亡将魂", "body": "将魂阵亡后进入战殁区，本场战斗通常不会再洗回牌堆。", "keywords": ["death"]}
	return {"title": stat_name, "body": "战斗状态。"}


func _unit_description(unit: Dictionary) -> String:
	var card_id := str(unit.get("card_id", ""))
	if not card_id.is_empty():
		var card := _get_player_card_data(card_id)
		if not card.is_empty():
			return str(card.get("description", ""))
	var enemy := repository.get_item("enemies", str(unit.get("id", "")))
	if not enemy.is_empty():
		return str(enemy.get("description", ""))
	return "临时单位。"


func _zone_name(zone: String, index: int) -> String:
	var side := "敌方" if zone.begins_with("enemy") else "我方"
	var row := "前军" if zone.ends_with("front") else "后援"
	var labels := ["左", "中", "右"] if zone.ends_with("front") else ["左", "右"]
	return "%s%s%s" % [side, labels[index] if index < labels.size() else str(index + 1), row]


func _keyword_keys_for_text(text: String, explicit_keywords: Array = []) -> Array:
	var result := []
	for key_value in explicit_keywords:
		var key := _normalized_keyword_key(str(key_value))
		if not key.is_empty() and not result.has(key):
			result.append(key)
	var checks := {
		"破阵": "breach",
		"护卫": "guard",
		"远射": "ranged",
		"奇袭": "raid",
		"突击": "rush",
		"连战": "relentless",
		"沉睡": "sleeping",
		"震慑": "stunned",
		"压阵": "press",
		"胜势": "advantage",
		"败势": "disadvantage",
		"死局": "deadlock",
		"蓄势": "store",
		"预见": "foresight",
		"阵亡": "death",
		"追击": "pursuit",
		"独战": "alone",
		"同袍": "comrade",
		"振奋": "inspire",
		"夺势": "seize",
	}
	for phrase in checks.keys():
		if text.contains(str(phrase)) and not result.has(str(checks[phrase])):
			result.append(str(checks[phrase]))
	return result


func _normalized_keyword_key(key: String) -> String:
	match key:
		"guard", "护卫":
			return "guard"
		"ranged", "远射":
			return "ranged"
		"raid", "奇袭":
			return "raid"
		"rush", "突击":
			return "rush"
		"relentless", "连战":
			return "relentless"
		"breach", "破阵":
			return "breach"
		"sleeping", "沉睡":
			return "sleeping"
		"stunned", "震慑":
			return "stunned"
	return key if KEYWORD_HELP.has(key) else ""


func _unique_strings(values: Array) -> Array:
	var result := []
	for value in values:
		var text := str(value)
		if text.is_empty() or result.has(text):
			continue
		result.append(text)
	return result


func _make_battle_action_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "BattleActionFrame"
	panel.add_theme_stylebox_override("panel", UISkinScript.rail_style(
		Color(0.035, 0.045, 0.052, 0.96),
		UISkinScript.BRONZE,
		3,
		Vector2(9, 7)
	))
	var action_box := VBoxContainer.new()
	action_box.add_theme_constant_override("separation", 4)
	panel.add_child(action_box)

	action_box.add_child(_make_leader_action_panel())
	for rear_index in range(battle.player_rear.size()):
		if battle.can_use_guo_jia_active(rear_index):
			var guo_jia_button := _make_button("郭嘉：自损2，抽1并获1军令", Color("#66507A"))
			guo_jia_button.custom_minimum_size = Vector2(0, 30)
			guo_jia_button.add_theme_font_size_override("font_size", 12)
			guo_jia_button.pressed.connect(_use_guo_jia_active.bind(rear_index))
			action_box.add_child(guo_jia_button)
		if battle.can_use_zhuge_ba_zhen(rear_index):
			var zhuge_button := _make_button("诸葛亮：八阵图", Color("#4E6575"))
			zhuge_button.custom_minimum_size = Vector2(0, 30)
			zhuge_button.add_theme_font_size_override("font_size", 12)
			zhuge_button.pressed.connect(_use_zhuge_ba_zhen.bind(rear_index))
			action_box.add_child(zhuge_button)

	if battle.can_retreat():
		var retreat_button := _make_button("的卢：撤退", Color("#4E6575"))
		retreat_button.tooltip_text = "保留已损失军心，不获得奖励或城市；本次选择仍会消耗。"
		retreat_button.pressed.connect(_retreat_battle)
		action_box.add_child(retreat_button)
	if not battle_selection.is_empty():
		var cancel := _make_button("取消当前选择", Color("#4A5360"))
		cancel.pressed.connect(_cancel_battle_selection)
		action_box.add_child(cancel)
	return panel


func _make_leader_action_panel() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var leader := repository.get_item("leaders", battle.leader_id)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	box.add_child(header)
	header.add_child(_make_leader_portrait(
		leader,
		"BattleLeaderPortrait_%s" % battle.leader_id,
		Vector2(58, 58)
	))
	var header_text := VBoxContainer.new()
	header_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(header_text)
	var leader_name := Label.new()
	leader_name.text = "%s · %s" % [leader.get("name", "领袖"), leader.get("beast", "")]
	leader_name.add_theme_font_override("font", UISkinScript.heading_font())
	leader_name.add_theme_font_size_override("font_size", 17)
	leader_name.add_theme_color_override("font_color", Color(str(leader.get("color", "#D8AA4A"))).lightened(0.2))
	header_text.add_child(leader_name)
	var title := Label.new()
	title.text = "领袖技能"
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", COLOR_MUTED)
	header_text.add_child(title)
	var passive_button := _make_button(_leader_passive_short_text(), Color("#405062"))
	passive_button.custom_minimum_size = Vector2(0, 44)
	passive_button.add_theme_font_size_override("font_size", 11)
	passive_button.tooltip_text = "悬停右侧显示领袖被动说明。"
	passive_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_attach_battle_detail(passive_button, _leader_skill_detail("passive"))
	box.add_child(passive_button)
	var active_title := Label.new()
	active_title.text = _leader_active_header_text()
	active_title.add_theme_font_size_override("font_size", 11)
	active_title.add_theme_color_override("font_color", COLOR_MUTED)
	active_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(active_title)
	if battle.leader_id == "cao_cao":
		var choices := HBoxContainer.new()
		choices.add_theme_constant_override("separation", 4)
		box.add_child(choices)
		var momentum_text := "战势+1 · 抽1"
		if battle.leader_awakening == "god":
			momentum_text = "战势+1 · 抽1 · 蓄势1"
		elif battle.leader_awakening == "ghost":
			momentum_text = "战势+2 · 注视+2"
		var momentum_button := _make_button(momentum_text, Color("#3A668C"))
		momentum_button.custom_minimum_size = Vector2(0, 30)
		momentum_button.add_theme_font_size_override("font_size", 12)
		momentum_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		momentum_button.tooltip_text = "魏武决断的觉醒版本。" if not battle.leader_awakening.is_empty() else "魏武决断：战势+1并抽1。"
		_attach_battle_detail(momentum_button, _leader_skill_detail("active", "momentum"))
		momentum_button.disabled = battle.leader_active_used or battle.pending_choice != ""
		momentum_button.pressed.connect(_use_cao_active.bind("momentum"))
		choices.add_child(momentum_button)
		var draw_text := "抽3 · 弃1"
		if battle.leader_awakening == "god":
			draw_text = "抽3弃1 · 军团-1"
		elif battle.leader_awakening == "ghost":
			draw_text = "抽4弃1 · 失3军心"
		var draw_button := _make_button(draw_text, Color("#3A668C"))
		draw_button.custom_minimum_size = Vector2(0, 30)
		draw_button.add_theme_font_size_override("font_size", 12)
		draw_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		draw_button.tooltip_text = "魏武决断的觉醒版本。" if not battle.leader_awakening.is_empty() else "魏武决断：抽3，然后弃1。"
		_attach_battle_detail(draw_button, _leader_skill_detail("active", "draw"))
		draw_button.disabled = battle.leader_active_used or battle.pending_choice != ""
		draw_button.pressed.connect(_use_cao_active.bind("draw"))
		choices.add_child(draw_button)
	else:
		var support_text := "昭烈相援：召唤义勇"
		if battle.leader_awakening == "god":
			support_text = "昭烈仁麟：召唤义勇"
		elif battle.leader_awakening == "ghost":
			support_text = "血誓怨麟：血誓召唤"
		var support_button := _make_button(support_text, Color("#854645"))
		support_button.custom_minimum_size = Vector2(0, 30)
		support_button.add_theme_font_size_override("font_size", 12)
		support_button.tooltip_text = "悬停右侧显示昭烈相援说明。"
		_attach_battle_detail(support_button, _leader_skill_detail("active", "support"))
		support_button.disabled = battle.leader_active_used or battle.pending_choice != ""
		support_button.pressed.connect(_begin_liu_active)
		box.add_child(support_button)
	return box


func _leader_passive_short_text() -> String:
	var leader := repository.get_item("leaders", battle.leader_id)
	var passive: Dictionary = leader.get("passive", {})
	var passive_name := str(passive.get("name", "被动"))
	var short_description := ""
	if battle.leader_id == "cao_cao":
		short_description = "首次战势提高获1军令；压阵回合开始额外抽1。"
	else:
		short_description = "首次我方前军阵亡，补1/1民兵并抽1。"
	if not battle.leader_awakening.is_empty():
		short_description += "\n觉醒：%s。" % _battle_leader_awakening_name()
	return "被动：%s\n%s" % [passive_name, short_description]


func _leader_active_header_text() -> String:
	var leader := repository.get_item("leaders", battle.leader_id)
	var active: Dictionary = leader.get("active", {})
	var used_text := "已使用" if battle.leader_active_used else "每战一次"
	return "主动：%s（%s）" % [str(active.get("name", "领袖主动")), used_text]


func _leader_skill_detail(kind: String, option: String = "") -> Dictionary:
	var leader := repository.get_item("leaders", battle.leader_id)
	var passive: Dictionary = leader.get("passive", {})
	var active: Dictionary = leader.get("active", {})
	var title := str(passive.get("name", "领袖被动"))
	var subtitle := "%s · %s" % [str(leader.get("name", "领袖")), _battle_leader_awakening_name()]
	var body := str(passive.get("description", ""))
	var stats := []
	if kind == "active":
		title = str(active.get("name", "领袖主动"))
		body = _leader_active_option_description(option)
		stats.append("每场战斗限一次" if not battle.leader_active_used else "本场战斗已使用")
	else:
		if not battle.leader_awakening.is_empty():
			body = "%s\n觉醒追加：%s" % [body, _leader_awakening_description_for(battle.leader_id, battle.leader_awakening)]
		stats.append("自动触发，无需消耗军令")
	return {
		"title": title,
		"subtitle": subtitle,
		"stats": stats,
		"body": body,
		"keywords": _keyword_keys_for_text(body, ["momentum", "store", "death"]),
	}


func _leader_active_option_description(option: String) -> String:
	if battle.leader_id == "cao_cao":
		if option == "momentum":
			if battle.leader_awakening == "god":
				return "魏武决断：战势+1，抽1，并为下回合蓄势1。适合抢回主动或进入压阵。"
			if battle.leader_awakening == "ghost":
				return "魏武决断：战势+2，天道注视+2。爆发更强，但会推高注视风险。"
			return "魏武决断：战势+1并抽1。适合把场面优势转成压阵收益。"
		if battle.leader_awakening == "god":
			return "魏武决断：抽3弃1，并使下一张单位牌费用-1。适合找单位并立刻铺场。"
		if battle.leader_awakening == "ghost":
			return "魏武决断：抽4弃1，失去3军心。适合用军心换手牌爆发。"
		return "魏武决断：抽3，然后弃1。适合找关键解场牌或补足下回合资源。"
	if battle.leader_awakening == "god":
		return "昭烈仁麟：在空前军位召唤2/3仁麟义勇。若处于败势则抽1；若处于死局额外获得1军令。"
	if battle.leader_awakening == "ghost":
		return "血誓怨麟：在空前军位召唤2/1血誓民兵。若处于败势则抽1；若处于死局额外获得1军令。"
	return "昭烈相援：选择一个空前军位，召唤1/3义勇。败势时抽1，死局时额外获得1军令。"


func _battle_leader_awakening_name() -> String:
	if battle.leader_awakening.is_empty():
		return "未觉醒"
	if battle.leader_id == "cao_cao":
		return "应龙清统" if battle.leader_awakening == "god" else "黑龙吞天"
	return "仁麟复汉" if battle.leader_awakening == "god" else "怨麟血誓"


func _leader_awakening_description_for(leader_id: String, path: String) -> String:
	if leader_id == "cao_cao":
		return (
			"首次提高战势时获得1军令并预见1；压阵期间本回合第一张单位牌费用-1。"
			if path == "god"
			else "首次提高战势时获得2军令并使天道注视+2；压阵期间我方前军获得破阵1。"
		)
	return (
		"首次前军阵亡时召唤2/2民兵并抽1；每回合第一次召唤民兵时强化其生命。"
		if path == "god"
		else "首次前军阵亡时召唤2/1血誓民兵；死局下民兵阵亡会转化为军令与注视。"
	)


func _make_pending_battle_choice() -> PanelContainer:
	var panel := _make_panel(Color("#26313A"))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var label := Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", COLOR_TEXT)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(label)

	match battle.pending_choice:
		"foresight":
			var card := _get_player_card_data(battle.foresight_card_id)
			var cost := int(card.get("cost", 0))
			label.text = "预见：牌堆顶发现以下卡牌。"
			box.add_child(_make_foresight_card_preview(card, cost))
			var action_row := HBoxContainer.new()
			action_row.add_theme_constant_override("separation", 8)
			box.add_child(action_row)
			var keep := _make_button("留在牌顶", Color("#3F6B58"))
			keep.custom_minimum_size = Vector2(120, 34)
			keep.pressed.connect(_resolve_foresight.bind(true))
			action_row.add_child(keep)
			var bottom := _make_button("置于牌底", Color("#66513A"))
			bottom.custom_minimum_size = Vector2(120, 34)
			bottom.pressed.connect(_resolve_foresight.bind(false))
			action_row.add_child(bottom)
		"press":
			label.text = "压阵：选择本回合额外收益"
			var order_button := _make_button("军令+1", Color("#3A668C"))
			order_button.custom_minimum_size = Vector2(110, 34)
			order_button.pressed.connect(_resolve_press.bind("order"))
			row.add_child(order_button)
			var draw_button := _make_button("抽1", Color("#3F6B58"))
			draw_button.custom_minimum_size = Vector2(110, 34)
			draw_button.pressed.connect(_resolve_press.bind("draw"))
			row.add_child(draw_button)
		"discard":
			label.text = "请从手牌弃置%d张牌。" % battle.pending_discard_count
	return panel


func _on_hand_card_pressed(hand_index: int) -> void:
	if battle.pending_choice == "discard":
		battle.discard_pending_card(hand_index)
		show_battle_screen()
		return
	var targets := battle.get_play_targets(hand_index)
	if targets == ["none"]:
		battle.play_card(hand_index, "none")
		_after_battle_action()
		return
	battle_selection = {
		"mode": "play",
		"hand_index": hand_index,
		"targets": targets,
	}
	show_battle_screen()


func _on_battle_slot_pressed(zone: String, index: int) -> void:
	var target := "%s:%d" % [zone, index]
	if not battle_selection.is_empty():
		if battle_selection.get("mode", "") == "play" and battle_selection.get("targets", []).has(target):
			battle.play_card(int(battle_selection["hand_index"]), target)
			battle_selection = {}
			_after_battle_action()
			return
		if battle_selection.get("mode", "") == "attack" and battle_selection.get("targets", []).has(target):
			battle.player_unit_attack(
				str(battle_selection["attacker_zone"]),
				int(battle_selection["attacker_index"]),
				target
			)
			battle_selection = {}
			_after_battle_action()
			return
		if battle_selection.get("mode", "") == "liu_active" and zone == "player_front" and battle.player_front[index] == null:
			battle.use_leader_active("support", index)
			battle_selection = {}
			_after_battle_action()
			return

	if ["player_front", "player_rear"].has(zone):
		var targets := battle.get_unit_attack_targets(zone, index)
		if not targets.is_empty():
			battle_selection = {
				"mode": "attack",
				"attacker_zone": zone,
				"attacker_index": index,
				"targets": targets,
			}
			show_battle_screen()


func _on_battle_target_pressed(target: String) -> void:
	if battle_selection.get("mode", "") == "attack" and battle_selection.get("targets", []).has(target):
		battle.player_unit_attack(
			str(battle_selection["attacker_zone"]),
			int(battle_selection["attacker_index"]),
			target
		)
		battle_selection = {}
		_after_battle_action()


func _use_cao_active(option: String) -> void:
	battle.use_leader_active(option)
	_after_battle_action()


func _use_guo_jia_active(rear_index: int) -> void:
	battle.use_guo_jia_active(rear_index)
	_after_battle_action()


func _use_zhuge_ba_zhen(rear_index: int) -> void:
	battle.use_zhuge_ba_zhen(rear_index)
	_after_battle_action()


func _begin_liu_active() -> void:
	battle_selection = {"mode": "liu_active"}
	show_battle_screen()


func _resolve_foresight(keep_on_top: bool) -> void:
	battle.resolve_foresight(keep_on_top)
	show_battle_screen()


func _resolve_press(choice: String) -> void:
	battle.resolve_press_choice(choice)
	show_battle_screen()


func _end_battle_turn() -> void:
	battle_selection = {}
	battle.end_player_turn(run_state)
	_after_battle_action()


func _retreat_battle() -> void:
	battle_selection = {}
	if battle.retreat():
		_after_battle_action()


func _cancel_battle_selection() -> void:
	battle_selection = {}
	show_battle_screen()


func _after_battle_action() -> void:
	if battle.result != "":
		_show_battle_result()
	else:
		show_battle_screen()


func _show_battle_result() -> void:
	if battle == null:
		return
	if battle.result == "victory" and battle_reward_summary.is_empty():
		_apply_persistent_battle_effects()
		if battle.is_boss_battle():
			battle_reward_summary = run_state.complete_boss(battle.player_morale, battle.boss_id)
			if not battle_reward_summary.is_empty():
				run_state.set_pending_boss_reward(_make_boss_reward_state(str(battle.boss_id)))
		else:
			battle_reward_summary = run_state.complete_siege(battle.player_morale)
			var reward_ids := card_reward_generator.generate(
				run_state.stage,
				str(battle_reward_summary.get("quality", "common")),
				run_state.leader_id,
				_card_reward_count()
			)
			run_state.set_pending_card_reward(reward_ids)
		if not save_service.save_state(run_state):
			_show_message(save_service.last_error)
			return
	elif battle.result == "retreat" and battle_reward_summary.is_empty():
		_apply_persistent_battle_effects()
		battle_reward_summary = run_state.complete_retreat(battle.player_morale)
		if not save_service.save_state(run_state):
			_show_message(save_service.last_error)
			return
	elif battle.result == "defeat":
		save_service.delete_save()

	_clear_content()
	build_label.text = "战斗结算"
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	content_host.add_child(center)
	var panel := _make_panel(COLOR_SURFACE)
	panel.custom_minimum_size = Vector2(680, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)

	var title := Label.new()
	title.text = (
		("Boss击破" if battle.is_boss_battle() else "攻城胜利")
		if battle.result == "victory"
		else ("脱离战场" if battle.result == "retreat" else "军心崩溃")
	)
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override(
		"font_color",
		COLOR_GOLD if battle.result == "victory" else (COLOR_BLUE if battle.result == "retreat" else Color("#E07070"))
	)
	box.add_child(title)

	var detail := Label.new()
	if battle.result == "victory":
		if battle.is_boss_battle():
			var boss := repository.get_item("bosses", str(battle_reward_summary.get("boss_id", "")))
			detail.text = "%s已败。\n剩余军心：%d / %d\n铜钱：+%d\n当前阶段：第%d阶段\n\n国策、传奇将魂三选一与领袖觉醒将在后续奖励页接入。" % [
				boss.get("name", "Boss"),
				run_state.morale,
				run_state.max_morale,
				int(battle_reward_summary.get("copper_reward", 0)),
				int(battle_reward_summary.get("stage", run_state.stage)),
			]
		else:
			var city := repository.get_item("cities", str(battle_reward_summary.get("city_id", "")))
			detail.text = "占领：%s\n剩余军心：%d / %d\n铜钱：+%d\n天下威胁：+3\n城市收入：+%d\n\n接下来从三张战利品中选择一张，也可以跳过。" % [
				city.get("name", ""),
				run_state.morale,
				run_state.max_morale,
				int(battle_reward_summary.get("copper_reward", 0)),
				int(battle_reward_summary.get("income", 0)),
			]
	elif battle.result == "retreat":
		detail.text = "的卢载主脱离战场。\n剩余军心：%d / %d\n城市收入：+%d\n\n未占领城市，也不会获得战斗奖励。" % [
			run_state.morale,
			run_state.max_morale,
			int(battle_reward_summary.get("income", 0)),
		]
	else:
		detail.text = "本局军心已经归零，自动存档已清除。\n重新起兵后可以再次挑战。"
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_font_size_override("font_size", 17)
	detail.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(detail)

	var replay_panel := _make_panel(Color("#18202D"))
	replay_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var replay_box := VBoxContainer.new()
	replay_box.add_theme_constant_override("separation", 6)
	replay_panel.add_child(replay_box)
	var replay_title := Label.new()
	replay_title.text = "战斗复盘"
	replay_title.add_theme_font_size_override("font_size", 20)
	replay_title.add_theme_color_override("font_color", COLOR_GOLD)
	replay_box.add_child(replay_title)
	var replay_detail := Label.new()
	replay_detail.text = battle.battle_summary_text()
	replay_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	replay_detail.add_theme_font_size_override("font_size", 14)
	replay_detail.add_theme_color_override("font_color", COLOR_MUTED)
	replay_box.add_child(replay_detail)
	box.add_child(replay_panel)

	var continue_button := _make_button(
		("返回版图" if battle.is_boss_battle() else "选择卡牌奖励")
		if battle.result == "victory"
		else ("返回版图" if battle.result == "retreat" else "重新开始"),
		COLOR_GREEN
	)
	continue_button.pressed.connect(_leave_battle_result)
	box.add_child(continue_button)
	footer_label.text = "Boss战奖励页仍在后续接入。" if battle.is_boss_battle() else "普通攻城战斗闭环已完成。"


func _leave_battle_result() -> void:
	var battle_result := str(battle.result) if battle != null else ""
	battle = null
	battle_selection = {}
	battle_reward_summary = {}
	if battle_result == "victory":
		if not run_state.pending_boss_reward.is_empty():
			show_boss_reward_screen()
		elif run_state.pending_card_reward_ids.is_empty():
			show_map_screen()
		else:
			show_card_reward_screen()
	elif battle_result == "retreat":
		show_map_screen()
	else:
		show_title_screen()


func _apply_persistent_battle_effects() -> void:
	if battle.taiping_talisman_consumed:
		run_state.used_equipment_state["taiping_talisman"] = true
		run_state.gaze = clampi(run_state.gaze + 5, 0, 100)


func _make_boss_reward_state(boss_id: String) -> Dictionary:
	var soul_ids := _generate_boss_soul_candidates()
	var policy_ids := _generate_policy_candidates()
	var reward := {
		"boss_id": boss_id,
		"phase": "soul_reward",
		"soul_ids": soul_ids,
		"equipment_ids": [],
		"policy_ids": policy_ids,
	}
	if soul_ids.is_empty():
		reward["phase"] = "equipment_reward"
		reward["equipment_ids"] = equipment_reward_generator.generate(run_state.owned_equipment_ids, 3, run_state.owned_policy_ids)
	return reward


func _generate_boss_soul_candidates() -> Array:
	var leader := repository.get_item("leaders", run_state.leader_id)
	var faction := str(leader.get("faction", ""))
	var candidates := []
	for soul in repository.get_all("souls"):
		var soul_id := str(soul.get("id", ""))
		if (
			str(soul.get("faction", "")) == faction
			and str(soul.get("rarity", "")) == "legendary"
			and not bool(soul.get("awakened", false))
			and not run_state.owned_soul_ids.has(soul_id)
		):
			candidates.append(soul_id)
	candidates.shuffle()
	return candidates.slice(0, mini(3, candidates.size()))


func _generate_policy_candidates() -> Array:
	var candidates := []
	for policy in repository.get_all("policies"):
		var policy_id := str(policy.get("id", ""))
		if not run_state.owned_policy_ids.has(policy_id):
			candidates.append(policy_id)
	candidates.shuffle()
	return candidates.slice(0, mini(3, candidates.size()))


func show_boss_reward_screen() -> void:
	if run_state == null:
		show_title_screen()
		return
	if run_state.pending_boss_reward.is_empty():
		show_map_screen()
		return
	match str(run_state.pending_boss_reward.get("phase", "")):
		"soul_reward":
			_show_boss_soul_reward_screen()
		"equipment_reward":
			_show_boss_equipment_reward_screen()
		"policy_reward":
			_show_boss_policy_reward_screen()
		"awakening":
			_show_leader_awakening_screen()
		"ending":
			_show_ending_screen()
		_:
			_show_message("Boss奖励状态无效。")


func _show_boss_soul_reward_screen() -> void:
	_clear_content()
	build_label.text = "Boss奖励 · 将魂三选一"
	var page := _make_boss_reward_page("择一收为将魂", "当前阵营未拥有原版传奇将魂。")
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	page.add_child(row)
	for soul_id_value in run_state.pending_boss_reward.get("soul_ids", []):
		var soul := repository.get_item("souls", str(soul_id_value))
		row.add_child(_make_boss_soul_reward_panel(soul))
	footer_label.text = "Boss将魂奖励不可跳过；领取后进入国策三选一。"


func _show_boss_equipment_reward_screen() -> void:
	_clear_content()
	build_label.text = "Boss奖励 · 装备三选一"
	var page := _make_boss_reward_page("将魂已满，改择军中重器", "当前阵营原版将魂已全部拥有，因此改为装备奖励。")
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	page.add_child(row)
	for equipment_id_value in run_state.pending_boss_reward.get("equipment_ids", []):
		var equipment := repository.get_item("equipment", str(equipment_id_value))
		row.add_child(_make_boss_equipment_reward_panel(equipment))
	footer_label.text = "Boss装备奖励不可跳过；领取后进入国策三选一。"


func _show_boss_policy_reward_screen() -> void:
	_clear_content()
	build_label.text = "Boss奖励 · 国策三选一"
	var page := _make_boss_reward_page("择一为后世定制", "国策是Boss后大遗物，不进入商店，不可删除。")
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	page.add_child(row)
	for policy_id_value in run_state.pending_boss_reward.get("policy_ids", []):
		var policy := repository.get_item("policies", str(policy_id_value))
		row.add_child(_make_boss_policy_reward_panel(policy))
	footer_label.text = "国策奖励不可跳过；选择后会进入后续觉醒或结局流程。"


func _make_boss_reward_page(title_text: String, hint_text: String) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	content_host.add_child(page)
	var boss := repository.get_item("bosses", str(run_state.pending_boss_reward.get("boss_id", "")))
	page.add_child(_make_outgame_page_header(
		title_text,
		"%s · 来源：%s" % [hint_text, boss.get("name", "Boss")],
		QUALITY_COLORS["legendary"],
		"赏"
	))
	return page


func _make_boss_soul_reward_panel(soul: Dictionary) -> PanelContainer:
	var panel := _make_choice_panel(QUALITY_COLORS["legendary"])
	panel.name = "ChoiceFrame_BossSoul_%s" % str(soul.get("id", "unknown"))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var title := Label.new()
	title.text = "%d令 · %s" % [int(soul.get("cost", 0)), str(soul.get("name", ""))]
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(title)
	var type_label := Label.new()
	type_label.text = "%s · %d/%d" % [
		"后援" if str(soul.get("position", "front")) == "rear" else "前军",
		int(soul.get("attack", 0)),
		int(soul.get("health", 0)),
	]
	type_label.add_theme_font_size_override("font_size", 15)
	type_label.add_theme_color_override("font_color", COLOR_GOLD)
	box.add_child(type_label)
	var art_box := PanelContainer.new()
	art_box.name = "CardArtWindow_%s" % str(soul.get("id", "unknown"))
	art_box.custom_minimum_size = Vector2(0, 180)
	art_box.add_theme_stylebox_override("panel", UISkinScript.panel_style(
		_card_art_color(soul),
		QUALITY_COLORS["legendary"].darkened(0.08),
		2,
		Vector2(2, 2),
		2
	))
	_populate_card_art_window(art_box, soul, 42, QUALITY_COLORS["legendary"])
	box.add_child(art_box)
	var description := Label.new()
	description.text = str(soul.get("description", ""))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description.add_theme_font_size_override("font_size", 16)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(description)
	var choose_button := _make_button("收入将魂", QUALITY_COLORS["legendary"].darkened(0.35), true)
	choose_button.pressed.connect(_claim_boss_soul_reward.bind(str(soul["id"])))
	box.add_child(choose_button)
	return panel


func _make_boss_equipment_reward_panel(equipment: Dictionary) -> PanelContainer:
	var rarity := str(equipment.get("rarity", "common"))
	var rarity_color: Color = QUALITY_COLORS.get(rarity, COLOR_MUTED)
	var panel := _make_choice_panel(rarity_color)
	panel.name = "ChoiceFrame_BossEquipment_%s" % str(equipment.get("id", "unknown"))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var title := Label.new()
	title.text = str(equipment.get("name", ""))
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(title)
	var description := Label.new()
	description.text = str(equipment.get("description", ""))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description.add_theme_font_size_override("font_size", 16)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(description)
	var choose_button := _make_button("获得装备", rarity_color.darkened(0.3), true)
	choose_button.pressed.connect(_claim_boss_equipment_reward.bind(str(equipment["id"])))
	box.add_child(choose_button)
	return panel


func _make_boss_policy_reward_panel(policy: Dictionary) -> PanelContainer:
	var panel := _make_choice_panel(Color("#C9B15D"))
	panel.name = "ChoiceFrame_BossPolicy_%s" % str(policy.get("id", "unknown"))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var label := Label.new()
	label.text = "国策"
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", COLOR_GOLD)
	box.add_child(label)
	var title := Label.new()
	title.text = str(policy.get("name", ""))
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(title)
	var description := Label.new()
	description.text = str(policy.get("description", ""))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description.add_theme_font_size_override("font_size", 16)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(description)
	var choose_button := _make_button("颁行国策", Color("#8A7432"), true)
	choose_button.pressed.connect(_claim_boss_policy_reward.bind(str(policy["id"])))
	box.add_child(choose_button)
	return panel


func _claim_boss_soul_reward(soul_id: String) -> void:
	if not run_state.claim_boss_soul_reward(soul_id):
		_show_message("这名将魂已经不在当前奖励中。")
		return
	_save_and_show_boss_reward()


func _claim_boss_equipment_reward(equipment_id: String) -> void:
	if not run_state.claim_boss_equipment_reward(equipment_id):
		_show_message("这件装备已经不在当前奖励中。")
		return
	_save_and_show_boss_reward()


func _claim_boss_policy_reward(policy_id: String) -> void:
	if not run_state.claim_boss_policy_reward(policy_id):
		_show_message("这项国策已经不在当前奖励中。")
		return
	if policy_id == "open_armory":
		var equipment_ids := equipment_reward_generator.generate(run_state.owned_equipment_ids, 1)
		if not equipment_ids.is_empty():
			run_state.grant_equipment(str(equipment_ids[0]))
	_save_and_show_boss_reward()


func _save_and_show_boss_reward() -> void:
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	show_boss_reward_screen()


func _show_leader_awakening_screen() -> void:
	_clear_content()
	build_label.text = "领袖觉醒"
	var leader := repository.get_item("leaders", run_state.leader_id)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	content_host.add_child(page)
	var heading := Label.new()
	heading.text = "%s的神鬼岔路" % leader.get("name", "领袖")
	heading.add_theme_font_size_override("font_size", 30)
	heading.add_theme_color_override("font_color", COLOR_TEXT)
	page.add_child(heading)
	var hint := Label.new()
	hint.text = "击败张宝并完成Boss奖励后触发。第一版不做任务倾向，直接选择神觉醒或鬼觉醒；选择后不可撤销。"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", COLOR_MUTED)
	page.add_child(hint)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	page.add_child(row)
	var portrait_frame := _make_accent_panel(Color("#0A0E12"), Color(str(leader.get("color", "#D8AA4A"))))
	portrait_frame.custom_minimum_size = Vector2(240, 0)
	portrait_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(portrait_frame)
	portrait_frame.add_child(_make_leader_portrait(
		leader,
		"AwakeningLeaderPortrait_%s" % leader.get("id", "leader"),
		Vector2(240, 320)
	))
	row.add_child(_make_awakening_panel("god", str(leader.get("god_awakening", "神觉醒"))))
	row.add_child(_make_awakening_panel("ghost", str(leader.get("ghost_awakening", "鬼觉醒"))))
	footer_label.text = "领袖觉醒会写入自动存档；第一版先接入觉醒状态与结局标签。"


func _make_awakening_panel(path: String, awakening_name: String) -> PanelContainer:
	var is_god := path == "god"
	var panel := _make_choice_panel(Color("#D8C173") if is_god else Color("#B64E64"))
	panel.name = "ChoiceFrame_Awakening_%s" % path
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var title := Label.new()
	title.text = awakening_name
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(title)
	var description := Label.new()
	description.text = _leader_awakening_description(path)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description.add_theme_font_size_override("font_size", 16)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(description)
	var choose_button := _make_button("选择%s" % ("神觉醒" if is_god else "鬼觉醒"), Color("#8A7432") if is_god else Color("#7A3448"), true)
	choose_button.pressed.connect(_choose_leader_awakening.bind(path))
	box.add_child(choose_button)
	return panel


func _leader_awakening_description(path: String) -> String:
	if run_state.leader_id == "cao_cao":
		return (
			"首次提高战势时获得1军令并预见1；压阵期间本回合第一张单位牌费用-1。"
			if path == "god"
			else "首次提高战势时获得2军令并使天道注视+2；压阵期间我方前军获得破阵1。"
		)
	return (
		"首次前军阵亡时召唤2/2民兵并抽1；每回合第一次召唤民兵时强化其生命。"
		if path == "god"
		else "首次前军阵亡时召唤2/1血誓民兵；死局下民兵阵亡会转化为军令与注视。"
	)


func _choose_leader_awakening(path: String) -> void:
	if not run_state.choose_leader_awakening(path):
		_show_message("当前无法进行领袖觉醒。")
		return
	if path == "god" and run_state.has_policy("investiture_altar"):
		run_state.set_pending_card_reward(
			card_reward_generator.generate_from_rarities(run_state.leader_id, ["rare", "epic"], _card_reward_count())
		)
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	if not run_state.pending_card_reward_ids.is_empty():
		show_card_reward_screen()
	else:
		show_map_screen()


func _show_ending_screen() -> void:
	_clear_content()
	build_label.text = "结局"
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	content_host.add_child(center)
	var panel := _make_accent_panel(COLOR_SURFACE, QUALITY_COLORS["destiny"])
	panel.custom_minimum_size = Vector2(860, 420)
	center.add_child(panel)
	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation", 18)
	panel.add_child(content)
	var leader := repository.get_item("leaders", run_state.leader_id)
	var portrait_frame := _make_accent_panel(Color("#0A0E12"), Color(str(leader.get("color", "#D8AA4A"))))
	portrait_frame.custom_minimum_size = Vector2(250, 0)
	portrait_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(portrait_frame)
	portrait_frame.add_child(_make_leader_portrait(
		leader,
		"EndingLeaderPortrait_%s" % leader.get("id", "leader"),
		Vector2(250, 340)
	))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(box)
	var ending := _ending_summary()
	var title := Label.new()
	title.text = str(ending.get("title", "黄天既破"))
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(title)
	var detail := Label.new()
	detail.text = "%s\n\n城池：%d / 18\n天下威胁：%d\n天道注视：%d\n领袖觉醒：%s" % [
		str(ending.get("line", "")),
		run_state.player_city_count(),
		run_state.threat,
		run_state.gaze,
		_awakening_tag(),
	]
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_font_size_override("font_size", 18)
	detail.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(detail)
	var finish_button := _make_button("结束本局", QUALITY_COLORS["destiny"].darkened(0.3), true)
	finish_button.pressed.connect(_finish_run_from_ending)
	box.add_child(finish_button)
	footer_label.text = "第一版击败张角后直接进入结局；最终天道Boss后置。"


func _ending_summary() -> Dictionary:
	var city_count := run_state.player_city_count()
	var main_title := "偏安残局"
	if city_count >= 18:
		main_title = "逆命一统"
	elif city_count >= 14:
		main_title = "人间新鼎"
	elif city_count >= 10:
		main_title = "问鼎中原"
	elif city_count >= 6:
		main_title = "一方诸侯"
	var tags := [_awakening_tag(), _gaze_tag(), _threat_tag()]
	if city_count < 10 and (run_state.threat >= 75 or run_state.gaze >= 75):
		tags.append("失控后患")
	return {
		"title": "%s · %s" % [main_title, " · ".join(tags)],
		"line": "张角已败，黄天裂隙暂闭；天下如何记下此局，取决于你收复的城池与付出的代价。",
	}


func _awakening_tag() -> String:
	if run_state.leader_id == "cao_cao":
		return "应龙清统" if run_state.leader_awakening == "god" else ("黑龙吞天" if run_state.leader_awakening == "ghost" else "未觉醒")
	return "仁麟复汉" if run_state.leader_awakening == "god" else ("怨麟血誓" if run_state.leader_awakening == "ghost" else "未觉醒")


func _gaze_tag() -> String:
	if run_state.gaze >= 75:
		return "劫印"
	if run_state.gaze >= 50:
		return "天视"
	if run_state.gaze >= 25:
		return "微染"
	return "清明"


func _threat_tag() -> String:
	if run_state.threat >= 70:
		return "反噬"
	if run_state.threat >= 40:
		return "震怖"
	return "归服"


func _finish_run_from_ending() -> void:
	run_state.clear_ending_reward()
	save_service.delete_save()
	show_title_screen()


func _card_reward_count() -> int:
	return 4 if run_state != null and run_state.has_policy("talent_hall") else 3


func show_card_reward_screen() -> void:
	if run_state == null:
		show_title_screen()
		return
	if run_state.pending_card_reward_ids.is_empty():
		show_map_screen()
		return

	_clear_content()
	build_label.text = "奖励 · 卡牌三选一"
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	content_host.add_child(page)

	var deck_seal := _make_resource_seal(
		"RewardDeckSeal",
		"deck",
		str(run_state.deck_card_ids.size()),
		"当前牌组",
		UISkinScript.STORM
	)
	page.add_child(_make_outgame_page_header(
		"择一收归军中",
		"领取后立即加入牌组；同一次候选不会出现重复卡牌。",
		UISkinScript.BRONZE,
		"赏",
		deck_seal
	))

	var card_row := HBoxContainer.new()
	card_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_row.add_theme_constant_override("separation", 14)
	page.add_child(card_row)
	for card_id_value in run_state.pending_card_reward_ids:
		var card := repository.get_item("cards", str(card_id_value))
		card_row.add_child(_make_card_reward_panel(card))

	var skip_button := _make_button("跳过奖励", Color("#3D4B59"))
	skip_button.custom_minimum_size = Vector2(180, 44)
	skip_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	skip_button.pressed.connect(_skip_card_reward)
	page.add_child(skip_button)
	footer_label.text = "卡牌奖励可以跳过；候选已经写入自动存档，不会因退出而重抽。"


func _make_card_reward_panel(card: Dictionary) -> PanelContainer:
	var rarity := str(card.get("rarity", "common"))
	var rarity_color: Color = QUALITY_COLORS.get(rarity, COLOR_MUTED)
	var panel := _make_choice_panel(rarity_color, Vector2(8, 7))
	panel.name = "ChoiceFrame_CardReward_%s" % str(card.get("id", "unknown"))
	panel.custom_minimum_size = Vector2(250, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var card_face := _make_placeholder_card_face(
		card,
		int(card.get("cost", 0)),
		Vector2(220, 330),
		false
	)
	card_face.name = "RewardCardFace_%s" % str(card.get("id", "unknown"))
	card_face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card_face.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(card_face)
	var effect := Label.new()
	effect.text = "效果  /  %s" % str(card.get("description", "无。"))
	effect.custom_minimum_size = Vector2(220, 30)
	effect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	effect.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	effect.max_lines_visible = 2
	effect.add_theme_font_size_override("font_size", 11)
	effect.add_theme_color_override("font_color", UISkinScript.TEXT)
	box.add_child(effect)

	var choose_button := _make_button("收入牌组", rarity_color.darkened(0.3), true)
	choose_button.custom_minimum_size = Vector2(220, 44)
	choose_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	choose_button.pressed.connect(_claim_card_reward.bind(str(card["id"])))
	box.add_child(choose_button)
	return panel


func _claim_card_reward(card_id: String) -> void:
	if not run_state.claim_card_reward(card_id):
		_show_message("这张牌已经不在当前奖励中。")
		return
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	rest_result_summary = {}
	show_map_screen()


func _skip_card_reward() -> void:
	if not run_state.skip_card_reward():
		show_map_screen()
		return
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	rest_result_summary = {}
	show_map_screen()


func show_equipment_reward_screen() -> void:
	if run_state == null:
		show_title_screen()
		return
	if run_state.pending_equipment_reward_ids.is_empty():
		show_map_screen()
		return

	_clear_content()
	build_label.text = "奖励 · 装备三选一"
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	content_host.add_child(page)
	page.add_child(_make_outgame_page_header(
		"择一为军中重器",
		"装备获得后自动生效，同名装备不会重复出现。",
		UISkinScript.BRONZE,
		"器"
	))

	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	page.add_child(row)
	for equipment_id_value in run_state.pending_equipment_reward_ids:
		var equipment := repository.get_item("equipment", str(equipment_id_value))
		row.add_child(_make_equipment_reward_panel(equipment))
	footer_label.text = "装备奖励不可跳过；候选已写入自动存档。"


func _make_equipment_reward_panel(equipment: Dictionary) -> PanelContainer:
	var rarity := str(equipment.get("rarity", "common"))
	var rarity_color: Color = QUALITY_COLORS.get(rarity, COLOR_MUTED)
	var panel := _make_choice_panel(rarity_color, Vector2(18, 15))
	panel.name = "ChoiceFrame_EquipmentReward_%s" % str(equipment.get("id", "unknown"))
	var equipment_mark := Label.new()
	equipment_mark.text = "器"
	equipment_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	equipment_mark.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	equipment_mark.add_theme_font_override("font", UISkinScript.heading_font())
	equipment_mark.add_theme_font_size_override("font_size", 96)
	equipment_mark.add_theme_color_override("font_color", Color(rarity_color, 0.09))
	equipment_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(equipment_mark)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var rarity_label := Label.new()
	rarity_label.text = str(QUALITY_NAMES.get(rarity, rarity))
	rarity_label.add_theme_color_override("font_color", rarity_color)
	rarity_label.add_theme_font_size_override("font_size", 14)
	box.add_child(rarity_label)
	var name_label := Label.new()
	name_label.text = str(equipment.get("name", ""))
	name_label.add_theme_font_override("font", UISkinScript.heading_font())
	name_label.add_theme_font_size_override("font_size", 24)
	name_label.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(name_label)
	var description := Label.new()
	description.text = str(equipment.get("description", ""))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description.add_theme_font_size_override("font_size", 16)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(description)
	var choose_button := _make_button("获得装备", rarity_color.darkened(0.3), true)
	choose_button.pressed.connect(_claim_equipment_reward.bind(str(equipment["id"])))
	box.add_child(choose_button)
	return panel


func _claim_equipment_reward(equipment_id: String) -> void:
	if not run_state.claim_equipment_reward(equipment_id):
		_show_message("这件装备已经不在当前奖励中。")
		return
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	rest_result_summary = {}
	show_map_screen()


func _battle_footer_text() -> String:
	if battle.pending_choice == "discard":
		return "点击一张手牌弃置。"
	if battle.pending_choice == "foresight" or battle.pending_choice == "press":
		return "先完成当前抉择，再继续行动。"
	if battle_selection.get("mode", "") == "play":
		return "选择一个高亮规则允许的目标或空前军位。"
	if battle_selection.get("mode", "") == "attack":
		return "选择攻击目标；远射可从后援攻击前军，奇袭可越过前军攻击后援。"
	if battle_selection.get("mode", "") == "liu_active":
		return "选择一个空前军位召唤义勇。"
	return "拖拽手牌到槽位或目标出牌；拖拽可攻击单位到敌军或城防攻击。悬停任何卡牌、单位、阵法或状态可查看详情。"


func _momentum_color(value: int) -> Color:
	if value > 0:
		return Color("#79C58E")
	if value < 0:
		return Color("#D06A70")
	return COLOR_MUTED


func _situation_color(value: int) -> Color:
	if value > 0:
		return Color("#8FC9A9")
	if value < 0:
		return Color("#D06A70")
	return Color("#C7CFD8")


func _make_outgame_page_header(
	title_text: String,
	subtitle_text: String,
	accent: Color,
	watermark_text: String,
	status_control: Control = null
) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "OutgamePageHeader"
	panel.add_theme_stylebox_override("panel", UISkinScript.band_style(
		Color(0.025, 0.03, 0.033, 0.96),
		accent,
		3,
		Vector2(16, 9)
	))
	var watermark := Label.new()
	watermark.text = watermark_text
	watermark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	watermark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	watermark.add_theme_font_override("font", UISkinScript.heading_font())
	watermark.add_theme_font_size_override("font_size", 54)
	watermark.add_theme_color_override("font_color", Color(accent, 0.09))
	watermark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(watermark)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 1)
	row.add_child(titles)
	var title := Label.new()
	title.text = title_text
	title.add_theme_font_override("font", UISkinScript.heading_font())
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", accent.lightened(0.24))
	titles.add_child(title)
	var subtitle := Label.new()
	subtitle.text = subtitle_text
	subtitle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", UISkinScript.MUTED)
	titles.add_child(subtitle)
	if status_control != null:
		row.add_child(status_control)
	return panel


func _make_resource_seal(
	node_name: String,
	icon_name: String,
	value: String,
	caption: String,
	accent: Color
) -> PanelContainer:
	var seal := PanelContainer.new()
	seal.name = node_name
	seal.custom_minimum_size = Vector2(104, 54)
	var style := UISkinScript.panel_style(
		Color(accent.darkened(0.52), 0.95),
		accent.lightened(0.18),
		2,
		Vector2(10, 5),
		27
	)
	style.shadow_color = Color(accent, 0.34)
	style.shadow_size = 8
	seal.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	seal.add_child(row)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(20, 20)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = UISkinScript.icon_texture(icon_name)
	icon.modulate = accent.lightened(0.25)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var labels := VBoxContainer.new()
	labels.add_theme_constant_override("separation", 0)
	row.add_child(labels)
	var value_label := Label.new()
	value_label.text = value
	value_label.add_theme_font_override("font", UISkinScript.heading_font())
	value_label.add_theme_font_size_override("font_size", 18)
	value_label.add_theme_color_override("font_color", Color.WHITE)
	labels.add_child(value_label)
	var caption_label := Label.new()
	caption_label.text = caption
	caption_label.add_theme_font_size_override("font_size", 9)
	caption_label.add_theme_color_override("font_color", UISkinScript.MUTED)
	labels.add_child(caption_label)
	return seal


func _make_section_heading(title_text: String, accent: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	var rail := ColorRect.new()
	rail.custom_minimum_size = Vector2(3, 20)
	rail.color = accent
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(rail)
	var title := Label.new()
	title.text = title_text
	title.add_theme_font_override("font", UISkinScript.heading_font())
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", UISkinScript.TEXT)
	row.add_child(title)
	var line := HSeparator.new()
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_theme_color_override("separator", Color(accent, 0.34))
	row.add_child(line)
	return row


func _make_run_status_bar(leader: Dictionary) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "RunStatusBar"
	panel.add_theme_stylebox_override("panel", UISkinScript.band_style(
		Color(0.025, 0.032, 0.037, 0.96),
		Color(str(leader["color"])),
		2,
		Vector2(10, 6)
	))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)

	row.add_child(_make_leader_portrait(
		leader,
		"RunLeaderPortrait_%s" % leader["id"],
		Vector2(52, 52)
	))
	var leader_box := VBoxContainer.new()
	leader_box.custom_minimum_size = Vector2(150, 0)
	row.add_child(leader_box)
	var leader_name := Label.new()
	leader_name.text = "%s · %s" % [leader["name"], leader["beast"]]
	leader_name.add_theme_font_override("font", UISkinScript.heading_font())
	leader_name.add_theme_font_size_override("font_size", 17)
	leader_name.add_theme_color_override("font_color", Color(str(leader["color"])).lightened(0.28))
	leader_box.add_child(leader_name)
	var progress := Label.new()
	progress.text = "第%d阶段 · %d/30抉择" % [run_state.stage, run_state.choice_count]
	progress.add_theme_font_size_override("font_size", 11)
	progress.add_theme_color_override("font_color", UISkinScript.MUTED)
	leader_box.add_child(progress)
	row.add_child(_make_icon_stat("morale", "%d/%d" % [run_state.morale, run_state.max_morale], "军心", COLOR_TEXT))
	row.add_child(_make_icon_stat("copper", str(run_state.copper), "铜钱", COLOR_GOLD))
	row.add_child(_make_icon_stat("threat", str(run_state.threat), "天下威胁", Color("#DD8B52")))
	row.add_child(_make_icon_stat("gaze", str(run_state.gaze), "天道注视", Color("#C76B8C")))
	row.add_child(_make_icon_stat("city", "%d/18" % run_state.player_city_count(), "城池", Color(str(leader["color"])).lightened(0.22)))
	return panel


func _make_stat(value: String, caption: String, color: Color) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var value_label := Label.new()
	value_label.text = value
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value_label.add_theme_font_size_override("font_size", 18)
	value_label.add_theme_color_override("font_color", color)
	box.add_child(value_label)

	var caption_label := Label.new()
	caption_label.text = caption
	caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption_label.add_theme_font_size_override("font_size", 12)
	caption_label.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(caption_label)
	return box


func _on_city_selected(city_id: String) -> void:
	_set_city_detail(city_id)


func _set_city_detail(city_id: String) -> void:
	if city_detail_label == null:
		return
	var city := repository.get_item("cities", city_id)
	if city.is_empty():
		return

	var neighbors := []
	for neighbor_id_value in city["connections"]:
		var neighbor := repository.get_item("cities", str(neighbor_id_value))
		neighbors.append(str(neighbor.get("name", neighbor_id_value)))

	var is_owned := run_state.owned_city_ids.has(city_id)
	city_detail_label.text = "%s\n%s\n\n归属：%s\n相邻：%s\n\n%s" % [
		city["name"],
		city["region"],
		"我方势力" if is_owned else "黄巾势力",
		"、".join(neighbors),
		"此城已纳入治下。" if is_owned else "攻城节点只能从相邻的黄巾城市中选择目标。",
	]


func show_deck_screen() -> void:
	if run_state == null:
		return
	_clear_content()
	build_label.text = "军帐 · 牌组"

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	content_host.add_child(page)

	var header := HBoxContainer.new()
	page.add_child(header)

	var heading := Label.new()
	heading.text = "当前牌组"
	heading.add_theme_font_size_override("font_size", 26)
	heading.add_theme_color_override("font_color", COLOR_TEXT)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)

	var count_label := Label.new()
	count_label.text = "%d 张" % run_state.deck_card_ids.size()
	count_label.add_theme_font_size_override("font_size", 18)
	count_label.add_theme_color_override("font_color", COLOR_GOLD)
	header.add_child(count_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	var counts := {}
	var order := []
	for card_id_value in run_state.deck_card_ids:
		var card_id := str(card_id_value)
		if not counts.has(card_id):
			counts[card_id] = 0
			order.append(card_id)
		counts[card_id] = int(counts[card_id]) + 1

	for card_id in order:
		var card := repository.get_item("cards", card_id)
		list.add_child(_make_deck_row(card, int(counts[card_id])))

	var back_button := _make_button("返回地图", Color("#3D4B59"))
	back_button.custom_minimum_size = Vector2(180, 46)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back_button.pressed.connect(show_map_screen)
	page.add_child(back_button)

	footer_label.text = "战后领取和商店购买的卡牌会立即进入牌组；删牌可在商店服务中进行。"


func show_soul_screen() -> void:
	if run_state == null:
		return
	_clear_content()
	build_label.text = "军帐 · 将魂"
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	content_host.add_child(page)

	var header := HBoxContainer.new()
	page.add_child(header)
	var heading := Label.new()
	heading.text = "将魂编成"
	heading.add_theme_font_size_override("font_size", 26)
	heading.add_theme_color_override("font_color", COLOR_TEXT)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var count_label := Label.new()
	count_label.text = "收藏 %d · 出战 %d/5" % [
		run_state.owned_soul_ids.size(),
		_equipped_soul_count(),
	]
	count_label.add_theme_font_size_override("font_size", 18)
	count_label.add_theme_color_override("font_color", COLOR_GOLD)
	header.add_child(count_label)

	var slot_hint := Label.new()
	slot_hint.text = "每场战斗最多携带五名将魂。前三格为普通槽，后两格为觉醒槽；觉醒将魂只能进入觉醒槽。"
	slot_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	slot_hint.add_theme_font_size_override("font_size", 14)
	slot_hint.add_theme_color_override("font_color", COLOR_MUTED)
	page.add_child(slot_hint)

	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 8)
	page.add_child(slots)
	for slot_index in range(run_state.soul_loadout.size()):
		slots.add_child(_make_soul_slot_panel(slot_index))

	var divider := HSeparator.new()
	divider.add_theme_color_override("separator", COLOR_BORDER)
	page.add_child(divider)

	var collection_title := Label.new()
	collection_title.text = "将魂收藏"
	collection_title.add_theme_font_size_override("font_size", 20)
	collection_title.add_theme_color_override("font_color", COLOR_TEXT)
	page.add_child(collection_title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	if run_state.owned_soul_ids.is_empty():
		var empty_label := Label.new()
		empty_label.text = "尚未获得将魂。招募节点中的传奇候选会提供当前阵营将魂。"
		empty_label.add_theme_font_size_override("font_size", 17)
		empty_label.add_theme_color_override("font_color", COLOR_MUTED)
		list.add_child(empty_label)
	else:
		for soul_id_value in run_state.owned_soul_ids:
			list.add_child(_make_soul_collection_row(str(soul_id_value)))

	var back_button := _make_button("返回地图", Color("#3D4B59"))
	back_button.custom_minimum_size = Vector2(180, 44)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back_button.pressed.connect(show_map_screen)
	page.add_child(back_button)
	footer_label.text = "编成会自动存档。出战将魂会混入战斗牌堆，阵亡后进入本场战殁区。"


func _make_soul_slot_panel(slot_index: int) -> PanelContainer:
	var is_awakened_slot := slot_index >= 3
	var panel := _make_accent_panel(
		COLOR_SURFACE,
		QUALITY_COLORS["destiny"] if is_awakened_slot else COLOR_BORDER
	)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)
	var title := Label.new()
	title.text = "%s %d" % ["觉醒槽" if is_awakened_slot else "普通槽", slot_index - 2 if is_awakened_slot else slot_index + 1]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override(
		"font_color",
		QUALITY_COLORS["destiny"] if is_awakened_slot else COLOR_MUTED
	)
	box.add_child(title)

	var soul_id := str(run_state.soul_loadout[slot_index])
	var name_label := Label.new()
	name_label.text = "空位"
	if not soul_id.is_empty():
		name_label.text = str(repository.get_item("souls", soul_id).get("name", soul_id))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.add_theme_font_size_override("font_size", 17)
	name_label.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(name_label)

	var remove_button := _make_button("移出编成", Color("#4A5360"))
	remove_button.custom_minimum_size = Vector2(0, 34)
	remove_button.add_theme_font_size_override("font_size", 13)
	remove_button.disabled = soul_id.is_empty()
	remove_button.pressed.connect(_clear_soul_slot.bind(slot_index))
	box.add_child(remove_button)
	return panel


func _make_soul_collection_row(soul_id: String) -> PanelContainer:
	var soul := repository.get_item("souls", soul_id)
	var awakened := bool(soul.get("awakened", false))
	var color: Color = QUALITY_COLORS["destiny"] if awakened else QUALITY_COLORS["legendary"]
	var panel := _make_accent_panel(COLOR_SURFACE, color)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	row.add_child(_make_embedded_card_art(soul, Vector2(112, 84), color))

	var name_label := Label.new()
	name_label.text = str(soul.get("name", soul_id))
	name_label.custom_minimum_size = Vector2(120, 0)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 20)
	name_label.add_theme_color_override("font_color", color)
	row.add_child(name_label)

	var detail := Label.new()
	detail.text = "%d令 · %s · %d/%d\n%s" % [
		int(soul.get("cost", 0)),
		"后援" if str(soul.get("position", "front")) == "rear" else "前军",
		int(soul.get("attack", 0)),
		int(soul.get("health", 0)),
		str(soul.get("description", "")),
	]
	var awakening_progress_text := _soul_awakening_progress_text(soul_id)
	if not awakening_progress_text.is_empty():
		detail.text = "%s\n\n%s" % [detail.text, awakening_progress_text]
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_font_size_override("font_size", 14)
	detail.add_theme_color_override("font_color", COLOR_MUTED)
	row.add_child(detail)

	var actions := VBoxContainer.new()
	actions.custom_minimum_size = Vector2(138, 0)
	actions.add_theme_constant_override("separation", 6)
	actions.size_flags_horizontal = Control.SIZE_SHRINK_END
	row.add_child(actions)

	var equipped_index := run_state.soul_loadout.find(soul_id)
	var action_button := _make_button(
		"已编入槽%d" % (equipped_index + 1) if equipped_index >= 0 else "编入出战",
		Color("#4A5360") if equipped_index >= 0 else color.darkened(0.3)
	)
	action_button.custom_minimum_size = Vector2(0, 40)
	action_button.disabled = equipped_index >= 0
	action_button.pressed.connect(_assign_soul_first_empty.bind(soul_id))
	actions.add_child(action_button)

	if _can_show_soul_awakening(soul_id):
		for path in ["god", "ghost"]:
			var awakened_id := _awakened_soul_id(soul_id, path)
			var awakened_soul := repository.get_item("souls", awakened_id)
			var awaken_button := _make_button(
				"%s觉醒" % ("神" if path == "god" else "鬼"),
				QUALITY_COLORS["destiny"].darkened(0.18)
			)
			awaken_button.custom_minimum_size = Vector2(0, 34)
			awaken_button.add_theme_font_size_override("font_size", 13)
			awaken_button.tooltip_text = _soul_awakening_button_tooltip(
				soul_id,
				path,
				str(awakened_soul.get("name", awakened_id))
			)
			if not _can_request_soul_awakening(soul_id, path):
				awaken_button.disabled = true
			awaken_button.pressed.connect(_request_soul_awakening.bind(soul_id, path))
			actions.add_child(awaken_button)
	return panel


func _assign_soul_first_empty(soul_id: String) -> void:
	var soul := repository.get_item("souls", soul_id)
	var awakened := bool(soul.get("awakened", false))
	var start_index := 3 if awakened else 0
	var target_index := -1
	for slot_index in range(start_index, run_state.soul_loadout.size()):
		if str(run_state.soul_loadout[slot_index]).is_empty():
			target_index = slot_index
			break
	if target_index < 0:
		_show_message("没有可用的%s。" % ("觉醒槽" if awakened else "将魂槽"))
		return
	if not run_state.assign_soul_to_loadout(soul_id, target_index, awakened):
		_show_message("无法编入这名将魂。")
		return
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	show_soul_screen()


func _clear_soul_slot(slot_index: int) -> void:
	if not run_state.clear_soul_loadout_slot(slot_index):
		return
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	show_soul_screen()


func _can_show_soul_awakening(soul_id: String) -> bool:
	var soul := repository.get_item("souls", soul_id)
	return not bool(soul.get("awakened", false)) and not _awakened_soul_id(soul_id, "god").is_empty()


func _can_request_soul_awakening(soul_id: String, path: String) -> bool:
	return run_state != null and run_state.can_awaken_soul(soul_id, path, repository)


func _soul_awakening_progress_text(soul_id: String) -> String:
	if run_state == null or _awakened_soul_id(soul_id, "god").is_empty():
		return ""
	var lines := []
	for path in ["god", "ghost"]:
		var status := run_state.soul_awakening_status(soul_id, path)
		var label := "神" if path == "god" else "鬼"
		var marker := "完成" if bool(status.get("complete", false)) else "未完成"
		lines.append("%s觉醒任务·%s：%s（%s）" % [
			label,
			str(status.get("title", "")),
			str(status.get("progress_text", "")),
			marker,
		])
	return "\n".join(lines)


func _soul_awakening_button_tooltip(soul_id: String, path: String, awakened_name: String) -> String:
	var status := run_state.soul_awakening_status(soul_id, path)
	if not bool(status.get("complete", false)):
		return "未完成任务：%s（%s）。%s" % [
			str(status.get("title", "")),
			str(status.get("progress_text", "")),
			str(status.get("description", "")),
		]
	if not run_state.can_awaken_soul(soul_id, path, repository):
		return "任务已完成，但觉醒槽已满、路线不可用，或该武将已觉醒。"
	return "替换为：%s" % awakened_name


func _request_soul_awakening(soul_id: String, path: String) -> void:
	if not _can_request_soul_awakening(soul_id, path):
		_show_message("无法觉醒：%s" % _soul_awakening_button_tooltip(soul_id, path, ""))
		return
	var soul := repository.get_item("souls", soul_id)
	var awakened_id := _awakened_soul_id(soul_id, path)
	var awakened_soul := repository.get_item("souls", awakened_id)
	pending_soul_awakening_id = soul_id
	pending_soul_awakening_path = path
	soul_awakening_dialog.dialog_text = "将《%s》永久觉醒为《%s》？\n\n觉醒后会替换原版将魂，只能编入觉醒槽。" % [
		str(soul.get("name", soul_id)),
		str(awakened_soul.get("name", awakened_id)),
	]
	soul_awakening_dialog.popup_centered(Vector2i(520, 220))


func _confirm_soul_awakening() -> void:
	if pending_soul_awakening_id.is_empty() or pending_soul_awakening_path.is_empty():
		return
	if not run_state.awaken_soul(pending_soul_awakening_id, pending_soul_awakening_path, repository):
		_show_message("觉醒失败，请检查觉醒槽或将魂状态。")
		pending_soul_awakening_id = ""
		pending_soul_awakening_path = ""
		return
	pending_soul_awakening_id = ""
	pending_soul_awakening_path = ""
	if not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	show_soul_screen()


func _awakened_soul_id(soul_id: String, path: String) -> String:
	var routes := {
		"xiahou_dun": {
			"god": "xiahou_dun_god",
			"ghost": "xiahou_dun_ghost",
		},
		"guan_yu": {
			"god": "guan_yu_god",
			"ghost": "guan_yu_ghost",
		},
	}
	return str(routes.get(soul_id, {}).get(path, ""))


func _equipped_soul_count() -> int:
	if run_state == null:
		return 0
	var count := 0
	for soul_id_value in run_state.soul_loadout:
		if not str(soul_id_value).is_empty():
			count += 1
	return count


func show_policy_screen() -> void:
	if run_state == null:
		return
	_clear_content()
	build_label.text = "军帐 · 国策"
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	content_host.add_child(page)
	var header := HBoxContainer.new()
	page.add_child(header)
	var heading := Label.new()
	heading.text = "已颁国策"
	heading.add_theme_font_size_override("font_size", 26)
	heading.add_theme_color_override("font_color", COLOR_TEXT)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var count_label := Label.new()
	count_label.text = "%d / %d" % [run_state.owned_policy_ids.size(), repository.get_all("policies").size()]
	count_label.add_theme_font_size_override("font_size", 18)
	count_label.add_theme_color_override("font_color", COLOR_GOLD)
	header.add_child(count_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	if run_state.owned_policy_ids.is_empty():
		var empty_label := Label.new()
		empty_label.text = "尚未获得国策。击败阶段Boss后会出现国策三选一。"
		empty_label.add_theme_font_size_override("font_size", 17)
		empty_label.add_theme_color_override("font_color", COLOR_MUTED)
		list.add_child(empty_label)
	else:
		for policy_id_value in run_state.owned_policy_ids:
			var policy := repository.get_item("policies", str(policy_id_value))
			list.add_child(_make_policy_row(policy))

	var back_button := _make_button("返回地图", Color("#3D4B59"))
	back_button.custom_minimum_size = Vector2(180, 46)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back_button.pressed.connect(show_map_screen)
	page.add_child(back_button)
	footer_label.text = "国策获得后自动记录；具体规则钩子会逐步接入战斗、商店和经济。"


func _make_policy_row(policy: Dictionary) -> PanelContainer:
	var panel := _make_accent_panel(COLOR_SURFACE, Color("#C9B15D"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	var name_label := Label.new()
	name_label.text = str(policy.get("name", ""))
	name_label.custom_minimum_size = Vector2(170, 0)
	name_label.add_theme_font_size_override("font_size", 19)
	name_label.add_theme_color_override("font_color", COLOR_GOLD)
	row.add_child(name_label)
	var description := Label.new()
	description.text = str(policy.get("description", ""))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	description.add_theme_font_size_override("font_size", 15)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	row.add_child(description)
	return panel


func show_equipment_screen() -> void:
	if run_state == null:
		return
	_clear_content()
	build_label.text = "军帐 · 装备"
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	content_host.add_child(page)
	var header := HBoxContainer.new()
	page.add_child(header)
	var heading := Label.new()
	heading.text = "已获装备"
	heading.add_theme_font_size_override("font_size", 26)
	heading.add_theme_color_override("font_color", COLOR_TEXT)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var count_label := Label.new()
	count_label.text = "%d 件" % run_state.owned_equipment_ids.size()
	count_label.add_theme_font_size_override("font_size", 18)
	count_label.add_theme_color_override("font_color", COLOR_GOLD)
	header.add_child(count_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	if run_state.owned_equipment_ids.is_empty():
		var empty_label := Label.new()
		empty_label.text = "尚未获得装备。传奇修整、商店与高品质事件会提供装备。"
		empty_label.add_theme_font_size_override("font_size", 17)
		empty_label.add_theme_color_override("font_color", COLOR_MUTED)
		list.add_child(empty_label)
	else:
		for equipment_id_value in run_state.owned_equipment_ids:
			var equipment := repository.get_item("equipment", str(equipment_id_value))
			list.add_child(_make_equipment_row(equipment))

	var back_button := _make_button("返回地图", Color("#3D4B59"))
	back_button.custom_minimum_size = Vector2(180, 46)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back_button.pressed.connect(show_map_screen)
	page.add_child(back_button)
	footer_label.text = "装备无需穿戴，获得后自动生效。"


func _make_equipment_row(equipment: Dictionary) -> PanelContainer:
	var rarity := str(equipment.get("rarity", "common"))
	var rarity_color: Color = QUALITY_COLORS.get(rarity, COLOR_MUTED)
	var panel := _make_accent_panel(COLOR_SURFACE, rarity_color)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	var name_label := Label.new()
	name_label.text = str(equipment.get("name", ""))
	name_label.custom_minimum_size = Vector2(150, 0)
	name_label.add_theme_font_size_override("font_size", 19)
	name_label.add_theme_color_override("font_color", rarity_color)
	row.add_child(name_label)
	var description := Label.new()
	description.text = str(equipment.get("description", ""))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	description.add_theme_font_size_override("font_size", 15)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	row.add_child(description)
	return panel


func _make_deck_row(card: Dictionary, count: int) -> PanelContainer:
	var panel := _make_panel(COLOR_SURFACE)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	var rarity_color: Color = QUALITY_COLORS.get(str(card.get("rarity", "common")), COLOR_MUTED)
	row.add_child(_make_embedded_card_art(card, Vector2(96, 72), rarity_color))

	var cost_label := Label.new()
	cost_label.text = str(card["cost"])
	cost_label.custom_minimum_size = Vector2(38, 38)
	cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cost_label.add_theme_font_size_override("font_size", 22)
	cost_label.add_theme_color_override("font_color", COLOR_GOLD)
	row.add_child(cost_label)

	var text_box := VBoxContainer.new()
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text_box)

	var name_label := Label.new()
	name_label.text = "%s  ×%d" % [card["name"], count]
	name_label.add_theme_font_size_override("font_size", 19)
	name_label.add_theme_color_override("font_color", COLOR_TEXT)
	text_box.add_child(name_label)

	var description := Label.new()
	description.text = str(card["description"])
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", 14)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	text_box.add_child(description)

	var type_label := Label.new()
	type_label.text = _card_type_name(str(card["type"]))
	type_label.custom_minimum_size = Vector2(90, 0)
	type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	type_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	type_label.add_theme_font_size_override("font_size", 15)
	type_label.add_theme_color_override("font_color", Color("#8297AC"))
	row.add_child(type_label)
	return panel


func _return_to_title_from_run() -> void:
	if run_state != null and not save_service.save_state(run_state):
		_show_message(save_service.last_error)
		return
	show_title_screen()


func _show_data_error() -> void:
	_clear_content()
	build_label.text = "数据错误"

	var panel := _make_panel(Color("#3A1F24"))
	content_host.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	var title := Label.new()
	title.text = "正式数据未能通过启动校验"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("#FFB4B4"))
	box.add_child(title)

	var details := Label.new()
	details.text = "\n".join(repository.errors)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_theme_font_size_override("font_size", 15)
	details.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(details)
	footer_label.text = "修复 data/*.json 后重新启动项目。"


func _show_message(text: String) -> void:
	message_dialog.dialog_text = text
	message_dialog.popup_centered(Vector2i(460, 180))


func _clear_content() -> void:
	_set_shell_chrome_visible(true)
	_set_title_background_brightness(false)
	city_detail_label = null
	battle_detail_host = null
	battle_hover_detail = {}
	battle_drop_targets.clear()
	for child in content_host.get_children():
		content_host.remove_child(child)
		child.queue_free()


func _set_title_background_brightness(title_mode: bool) -> void:
	if outgame_backdrop != null:
		var brightness := 0.72 if title_mode else 0.48
		outgame_backdrop.modulate = Color(brightness, brightness, brightness, 1.0)
	if outgame_backdrop_veil != null:
		var veil_alpha := 0.38 if title_mode else 0.66
		outgame_backdrop_veil.color = Color(0.015, 0.02, 0.025, veil_alpha)


func _set_shell_chrome_visible(visible: bool) -> void:
	if app_header != null:
		app_header.visible = visible
	if app_separator != null:
		app_separator.visible = visible
	if app_footer != null:
		app_footer.visible = visible


func _make_leader_portrait(leader: Dictionary, node_name: String, minimum_size: Vector2) -> TextureRect:
	var portrait := TextureRect.new()
	portrait.name = node_name
	portrait.custom_minimum_size = minimum_size
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var portrait_path := str(leader.get("portrait_path", ""))
	if ResourceLoader.exists(portrait_path):
		portrait.texture = load(portrait_path) as Texture2D
	portrait.tooltip_text = "%s · %s" % [leader.get("name", "领袖"), leader.get("title", "")]
	return portrait


func _make_icon_stat(
	icon_name: String,
	value: String,
	caption: String,
	color: Color,
	compact: bool = false
) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.tooltip_text = "%s · %s" % [caption, value]
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(16, 16) if compact else Vector2(20, 20)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = UISkinScript.icon_texture(icon_name)
	icon.modulate = color
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var labels := VBoxContainer.new()
	labels.add_theme_constant_override("separation", 0)
	row.add_child(labels)
	var value_label := Label.new()
	value_label.text = value
	value_label.add_theme_font_override("font", UISkinScript.body_font())
	value_label.add_theme_font_size_override("font_size", 12 if compact else 14)
	value_label.add_theme_color_override("font_color", color)
	labels.add_child(value_label)
	var caption_label := Label.new()
	caption_label.text = caption
	caption_label.add_theme_font_override("font", UISkinScript.body_font())
	caption_label.add_theme_font_size_override("font_size", 8 if compact else 10)
	caption_label.add_theme_color_override("font_color", UISkinScript.MUTED)
	labels.add_child(caption_label)
	return row


func _make_battle_frame(
	node_name: String,
	color: Color,
	accent: Color,
	accent_width: int
) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = node_name
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = accent
	style.border_width_left = accent_width
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = accent_width
	style.set_corner_radius_all(4)
	style.content_margin_left = 10
	style.content_margin_top = 6
	style.content_margin_right = 10
	style.content_margin_bottom = 6
	style.shadow_color = Color(0, 0, 0, 0.28)
	style.shadow_size = 3
	style.shadow_offset = Vector2(0, 2)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _make_panel(color: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = COLOR_BORDER
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 14
	style.content_margin_top = 12
	style.content_margin_right = 14
	style.content_margin_bottom = 12
	style.shadow_color = Color(0, 0, 0, 0.2)
	style.shadow_size = 2
	style.shadow_offset = Vector2(0, 1)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _make_accent_panel(color: Color, accent: Color) -> PanelContainer:
	var panel := _make_panel(color)
	var style := panel.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	style.border_color = accent
	style.set_border_width_all(2)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _make_choice_panel(
	accent: Color,
	margins: Vector2 = Vector2(16, 13)
) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UISkinScript.choice_panel_style(accent, margins))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return panel


func _make_button(text: String, color: Color, primary: bool = false) -> Button:
	var button := Button.new()
	_apply_button_style(button, text, color, primary)
	return button


func _make_drag_button(text: String, color: Color) -> Button:
	var button = BattleDragButtonScript.new()
	_apply_button_style(button, text, color)
	button.battle_drop.connect(_on_battle_drop)
	button.drag_state_changed.connect(_on_battle_drag_state_changed)
	return button


func _apply_button_style(button: Button, text: String, color: Color, primary: bool = false) -> void:
	button.text = text
	button.custom_minimum_size = Vector2(0, 50)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 17)
	UISkinScript.apply_button(button, color, primary)


func _prepare_battle_drag_source(
	button: Button,
	data: Dictionary,
	preview_text: String,
	preview_color: Color
) -> void:
	if not button is BattleDragButton:
		return
	var drag_button := button as BattleDragButton
	drag_button.drag_data = data.duplicate(true)
	drag_button.drag_preview_text = preview_text
	drag_button.drag_preview_color = preview_color
	drag_button.mouse_default_cursor_shape = Control.CURSOR_DRAG


func _prepare_battle_drop_target(button: Button, target_id: String) -> void:
	if not button is BattleDragButton:
		return
	var drag_button := button as BattleDragButton
	drag_button.drop_enabled = true
	drag_button.drop_target_id = target_id
	if not battle_drop_targets.has(drag_button):
		battle_drop_targets.append(drag_button)


func _on_battle_drag_state_changed(active: bool, targets: Array) -> void:
	for target in battle_drop_targets:
		if target == null or not is_instance_valid(target):
			continue
		if not active:
			target.set_drop_feedback(BattleDragButton.DropFeedback.DEFAULT)
		elif targets.has(target.drop_target_id):
			target.set_drop_feedback(BattleDragButton.DropFeedback.LEGAL)
		else:
			target.set_drop_feedback(BattleDragButton.DropFeedback.ILLEGAL)


func _on_battle_drop(data: Dictionary, target_id: String) -> void:
	if battle == null or battle.result != "":
		return
	match str(data.get("kind", "")):
		"play":
			var hand_index := int(data.get("hand_index", -1))
			if battle.get_play_targets(hand_index).has(target_id):
				battle_selection = {}
				battle.play_card(hand_index, target_id)
				_after_battle_action()
		"attack":
			var attacker_zone := str(data.get("attacker_zone", ""))
			var attacker_index := int(data.get("attacker_index", -1))
			if battle.get_unit_attack_targets(attacker_zone, attacker_index).has(target_id):
				battle_selection = {}
				battle.player_unit_attack(attacker_zone, attacker_index, target_id)
				_after_battle_action()


func _card_type_name(card_type: String) -> String:
	match card_type:
		"corps":
			return "军团牌"
		"tactic":
			return "计策牌"
		"leader":
			return "领袖牌"
		"formation":
			return "阵法牌"
		"soul":
			return "将魂牌"
		_:
			return "状态牌"


func _get_player_card_data(card_id: String) -> Dictionary:
	var card := repository.get_item("cards", card_id)
	if not card.is_empty():
		return card
	return repository.get_item("souls", card_id)
