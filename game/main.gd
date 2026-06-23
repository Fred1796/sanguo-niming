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

const COLOR_BG := Color("#0E141B")
const COLOR_SURFACE := Color("#151E28")
const COLOR_SURFACE_ALT := Color("#1B2733")
const COLOR_BORDER := Color("#344353")
const COLOR_TEXT := Color("#F1EBDD")
const COLOR_MUTED := Color("#AAB7C5")
const COLOR_GOLD := Color("#D8AA4A")
const COLOR_BLUE := Color("#3A78C2")
const COLOR_RED := Color("#B94A48")
const COLOR_GREEN := Color("#3F7A64")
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
const KEYWORD_HELP := {
	"guard": "护卫：每回合第一次受到伤害-1，并阻止破阵溢出。",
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
var footer_label: Label
var build_label: Label
var city_detail_label: Label
var overwrite_dialog: ConfirmationDialog
var delete_card_dialog: ConfirmationDialog
var soul_awakening_dialog: ConfirmationDialog
var message_dialog: AcceptDialog
var pending_delete_card_id := ""
var pending_delete_context := ""
var pending_soul_awakening_id := ""
var pending_soul_awakening_path := ""


func _ready() -> void:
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
	var background := ColorRect.new()
	background.color = COLOR_BG
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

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

	var header := HBoxContainer.new()
	header.custom_minimum_size = Vector2(0, 44)
	shell.add_child(header)

	var brand := Label.new()
	brand.text = "三国：逆命"
	brand.add_theme_font_size_override("font_size", 30)
	brand.add_theme_color_override("font_color", COLOR_TEXT)
	header.add_child(brand)

	var subtitle := Label.new()
	subtitle.text = "  天命劫"
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.add_theme_color_override("font_color", COLOR_GOLD)
	subtitle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(subtitle)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)

	build_label = Label.new()
	build_label.text = "MVP v1 · 黄天之乱可玩切片"
	build_label.add_theme_font_size_override("font_size", 14)
	build_label.add_theme_color_override("font_color", COLOR_MUTED)
	build_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(build_label)

	var separator := HSeparator.new()
	separator.add_theme_color_override("separator", COLOR_BORDER)
	shell.add_child(separator)

	content_host = MarginContainer.new()
	content_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.add_child(content_host)

	var footer := HBoxContainer.new()
	footer.custom_minimum_size = Vector2(0, 26)
	shell.add_child(footer)

	footer_label = Label.new()
	footer_label.text = "正在初始化..."
	footer_label.add_theme_font_size_override("font_size", 14)
	footer_label.add_theme_color_override("font_color", COLOR_MUTED)
	footer_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(footer_label)

	var spec_label := Label.new()
	spec_label.text = "规则基线：MVP Spec v1.0"
	spec_label.add_theme_font_size_override("font_size", 13)
	spec_label.add_theme_color_override("font_color", Color("#7F8D9C"))
	footer.add_child(spec_label)


func _build_dialogs() -> void:
	overwrite_dialog = ConfirmationDialog.new()
	overwrite_dialog.title = "开始新局"
	overwrite_dialog.dialog_text = "当前已有自动存档。开始新局会覆盖这局进度。"
	overwrite_dialog.ok_button_text = "覆盖并开始"
	overwrite_dialog.cancel_button_text = "取消"
	overwrite_dialog.confirmed.connect(show_leader_select)
	add_child(overwrite_dialog)

	delete_card_dialog = ConfirmationDialog.new()
	delete_card_dialog.title = "确认删牌"
	delete_card_dialog.ok_button_text = "支付并删除"
	delete_card_dialog.cancel_button_text = "取消"
	delete_card_dialog.confirmed.connect(_confirm_card_delete)
	add_child(delete_card_dialog)

	soul_awakening_dialog = ConfirmationDialog.new()
	soul_awakening_dialog.title = "确认觉醒"
	soul_awakening_dialog.ok_button_text = "完成觉醒"
	soul_awakening_dialog.cancel_button_text = "取消"
	soul_awakening_dialog.confirmed.connect(_confirm_soul_awakening)
	add_child(soul_awakening_dialog)

	message_dialog = AcceptDialog.new()
	message_dialog.title = "提示"
	message_dialog.ok_button_text = "知道了"
	add_child(message_dialog)


func show_title_screen() -> void:
	run_state = null
	battle = null
	battle_selection = {}
	rest_result_summary = {}
	pending_delete_card_id = ""
	pending_delete_context = ""
	build_label.text = "MVP v1 · 黄天之乱可玩切片"
	_clear_content()

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	content_host.add_child(center)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(520, 0)
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	var title := Label.new()
	title.text = "黄天之乱"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(title)

	var description := Label.new()
	description.text = "从一座孤城起兵，在三十次抉择中收复天下。"
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.add_theme_font_size_override("font_size", 18)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(description)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 12)
	box.add_child(gap)

	var continue_button := _make_button("继续征途", COLOR_GREEN)
	continue_button.disabled = not save_service.has_save()
	continue_button.tooltip_text = "读取单槽自动存档。" if save_service.has_save() else "当前没有可继续的存档。"
	continue_button.pressed.connect(_continue_saved_run)
	box.add_child(continue_button)

	var new_game_button := _make_button("开始新局", COLOR_BLUE)
	new_game_button.pressed.connect(_request_new_game)
	box.add_child(new_game_button)

	var data_panel := _make_panel(COLOR_SURFACE)
	box.add_child(data_panel)
	var data_label := Label.new()
	data_label.text = repository.validation_summary()
	data_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	data_label.add_theme_font_size_override("font_size", 14)
	data_label.add_theme_color_override("font_color", COLOR_MUTED)
	data_panel.add_child(data_label)

	footer_label.text = "正式数据已通过启动校验。自动存档位置：%s" % save_service.save_path_for_display()


func _request_new_game() -> void:
	if save_service.has_save():
		overwrite_dialog.popup_centered(Vector2i(440, 180))
	else:
		show_leader_select()


func show_leader_select() -> void:
	_clear_content()
	build_label.text = "选择领袖"

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	content_host.add_child(page)

	var heading := Label.new()
	heading.text = "选择承载命格之人"
	heading.add_theme_font_size_override("font_size", 26)
	heading.add_theme_color_override("font_color", COLOR_TEXT)
	page.add_child(heading)

	var hint := Label.new()
	hint.text = "第一版开放曹操与刘备。初始资源、城池和十二张牌均由正式数据生成。"
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", COLOR_MUTED)
	page.add_child(hint)

	var leader_row := HBoxContainer.new()
	leader_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	leader_row.add_theme_constant_override("separation", 16)
	page.add_child(leader_row)

	for leader in repository.get_all("leaders"):
		leader_row.add_child(_make_leader_panel(leader))

	var back_button := _make_button("返回标题", Color("#3D4B59"))
	back_button.custom_minimum_size = Vector2(180, 46)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back_button.pressed.connect(show_title_screen)
	page.add_child(back_button)

	footer_label.text = "领袖选择不会写入存档；确认领袖后才创建新局。"


func _make_leader_panel(leader: Dictionary) -> PanelContainer:
	var accent := Color(str(leader["color"]))
	var panel := _make_panel(COLOR_SURFACE)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	var name_label := Label.new()
	name_label.text = "%s · %s" % [leader["name"], leader["beast"]]
	name_label.add_theme_font_size_override("font_size", 28)
	name_label.add_theme_color_override("font_color", accent.lightened(0.20))
	box.add_child(name_label)

	var resources := Label.new()
	resources.text = "军心 %d    铜钱 %d    威胁 %d    注视 %d\n起兵：%s" % [
		int(leader["morale"]),
		int(leader["copper"]),
		int(leader["threat"]),
		int(leader["gaze"]),
		repository.get_item("cities", str(leader["start_city_id"])).get("name", ""),
	]
	resources.add_theme_font_size_override("font_size", 17)
	resources.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(resources)

	var playstyle := Label.new()
	playstyle.text = str(leader["playstyle"])
	playstyle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	playstyle.add_theme_font_size_override("font_size", 16)
	playstyle.add_theme_color_override("font_color", COLOR_GOLD)
	box.add_child(playstyle)

	var passive: Dictionary = leader["passive"]
	var active: Dictionary = leader["active"]
	var skill_text := Label.new()
	skill_text.text = "被动 · %s\n%s\n\n主动 · %s\n%s" % [
		passive["name"],
		passive["description"],
		active["name"],
		active["description"],
	]
	skill_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	skill_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	skill_text.add_theme_font_size_override("font_size", 15)
	skill_text.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(skill_text)

	var start_button := _make_button("以%s开局" % leader["name"], accent)
	start_button.pressed.connect(_start_new_run.bind(str(leader["id"])))
	box.add_child(start_button)
	return panel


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

	var map_panel := _make_panel(COLOR_SURFACE)
	map_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_row.add_child(map_panel)

	var map_view = CityMapScript.new()
	map_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_view.city_selected.connect(_on_city_selected)
	map_panel.add_child(map_view)
	map_view.setup(repository, run_state)

	var side_panel := _make_panel(COLOR_SURFACE_ALT)
	side_panel.custom_minimum_size = Vector2(280, 0)
	main_row.add_child(side_panel)

	var side_box := VBoxContainer.new()
	side_box.add_theme_constant_override("separation", 12)
	side_panel.add_child(side_box)

	var campaign_title := Label.new()
	campaign_title.text = "黄天之乱"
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
	var continue_button := _make_button(continue_text, COLOR_GOLD.darkened(0.18))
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

	var header := HBoxContainer.new()
	page.add_child(header)

	var heading_box := VBoxContainer.new()
	heading_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading_box)

	var heading := Label.new()
	heading.text = "择一而行"
	heading.add_theme_font_size_override("font_size", 28)
	heading.add_theme_color_override("font_color", COLOR_TEXT)
	heading_box.add_child(heading)

	var hint := Label.new()
	hint.text = "推进位偏向攻城，经营位偏向成长恢复，机遇位更容易出现高品质节点。"
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", COLOR_MUTED)
	heading_box.add_child(hint)

	var pressure := Label.new()
	pressure.text = "威胁 %d  ·  注视 %d" % [run_state.threat, run_state.gaze]
	pressure.add_theme_font_size_override("font_size", 16)
	pressure.add_theme_color_override("font_color", COLOR_GOLD)
	pressure.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(pressure)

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
	var panel := _make_accent_panel(COLOR_SURFACE, quality_color)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	var slot_label := Label.new()
	slot_label.text = "%s位" % offer["slot_name"]
	slot_label.add_theme_font_size_override("font_size", 14)
	slot_label.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(slot_label)

	var quality_label := Label.new()
	quality_label.text = QUALITY_NAMES.get(quality, quality)
	quality_label.add_theme_font_size_override("font_size", 18)
	quality_label.add_theme_color_override("font_color", quality_color)
	box.add_child(quality_label)

	var title := Label.new()
	title.text = str(offer["title"])
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 25)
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
	risk.text = "风险\n%s" % offer["risk"]
	risk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	risk.add_theme_font_size_override("font_size", 14)
	risk.add_theme_color_override("font_color", Color("#E29A83"))
	box.add_child(risk)

	var reward := Label.new()
	reward.text = "收益\n%s" % offer["reward"]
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
	panel.custom_minimum_size = Vector2(720, 0)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)

	var title := Label.new()
	title.text = str(offer["title"])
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

	var confirm_button := _make_button("选择此节点", quality_color.darkened(0.22))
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
	panel.custom_minimum_size = Vector2(760, 0)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)

	var title := Label.new()
	title.text = "%s · %s" % [QUALITY_NAMES.get(quality, quality), offer["title"]]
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

	var enter_button := _make_button(_node_entry_button_text(str(offer["type"])), quality_color.darkened(0.22))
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

	var header := HBoxContainer.new()
	page.add_child(header)
	var heading := Label.new()
	heading.text = "战前军市" if is_boss_shop else "行商军市"
	heading.add_theme_font_size_override("font_size", 28)
	heading.add_theme_color_override("font_color", quality_color)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var copper_label := Label.new()
	copper_label.text = "铜钱 %d" % run_state.copper
	copper_label.add_theme_font_size_override("font_size", 20)
	copper_label.add_theme_color_override("font_color", COLOR_GOLD)
	header.add_child(copper_label)

	var hint := Label.new()
	hint.text = (
		"Boss前商店已经固定；离店后不能再次进入本阶段商店。"
		if is_boss_shop
		else "商品已经固定；七折商品以折扣价显示。购买和删牌会立即自动存档。"
	)
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", COLOR_MUTED)
	page.add_child(hint)

	var card_title := Label.new()
	card_title.text = "卡牌与将魂"
	card_title.add_theme_font_size_override("font_size", 17)
	card_title.add_theme_color_override("font_color", COLOR_TEXT)
	page.add_child(card_title)
	var card_row := HBoxContainer.new()
	card_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_row.add_theme_constant_override("separation", 8)
	page.add_child(card_row)

	var equipment_title := Label.new()
	equipment_title.text = "装备"
	equipment_title.add_theme_font_size_override("font_size", 17)
	equipment_title.add_theme_color_override("font_color", COLOR_TEXT)
	page.add_child(equipment_title)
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
	var panel := _make_accent_panel(COLOR_SURFACE, rarity_color)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	var buy_button := _make_button(button_text, rarity_color.darkened(0.32))
	buy_button.custom_minimum_size = Vector2(0, 38)
	buy_button.add_theme_font_size_override("font_size", 14)
	buy_button.disabled = sold or run_state.copper < price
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
	description.add_theme_font_size_override("font_size", 16)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	page.add_child(description)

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
	var battle_button := _make_button("挑战Boss", Color("#744247"))
	battle_button.tooltip_text = "进入正式Boss战；Boss战不可使用的卢撤退。"
	battle_button.pressed.connect(_start_boss_battle)
	actions.add_child(battle_button)
	footer_label.text = "战前休整与军市不会消耗选择次数；挑战胜利后推进阶段。"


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
	var header := HBoxContainer.new()
	page.add_child(header)
	var heading := Label.new()
	heading.text = str(event.get("title", "奇遇"))
	heading.add_theme_font_size_override("font_size", 30)
	heading.add_theme_color_override("font_color", quality_color)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var status := Label.new()
	status.text = "军心 %d/%d · 铜钱 %d · 威胁 %d · 注视 %d" % [
		run_state.morale,
		run_state.max_morale,
		run_state.copper,
		run_state.threat,
		run_state.gaze,
	]
	status.add_theme_font_size_override("font_size", 15)
	status.add_theme_color_override("font_color", COLOR_GOLD)
	header.add_child(status)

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
	for option in event.get("options", []):
		row.add_child(_make_encounter_option_panel(option, quality_color))
	footer_label.text = "选择后立即结算。需要继续挑选奖励的分支会自动保存候选。"


func _make_encounter_option_panel(option: Dictionary, accent: Color) -> PanelContainer:
	var effect_id := str(option.get("effect_id", ""))
	var panel := _make_accent_panel(COLOR_SURFACE, accent)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var title := Label.new()
	title.text = str(option.get("title", "抉择"))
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
	var choose_button := _make_button("选择", accent.darkened(0.32))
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
	var heading := Label.new()
	heading.text = {
		"card": "择一收入牌组",
		"equipment": "择一作为军中重器",
		"soul": "择一收归将魂",
	}.get(kind, "选择奖励")
	heading.add_theme_font_size_override("font_size", 28)
	heading.add_theme_color_override("font_color", COLOR_TEXT)
	page.add_child(heading)
	var hint := Label.new()
	hint.text = "候选已经固定并写入自动存档；领取后本次奇遇结束。"
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", COLOR_MUTED)
	page.add_child(hint)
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
	var panel := _make_accent_panel(COLOR_SURFACE, rarity_color)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	var description := Label.new()
	description.text = str(item.get("description", ""))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description.add_theme_font_size_override("font_size", 16)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(description)
	var choose_button := _make_button("领取", rarity_color.darkened(0.3))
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
	box.custom_minimum_size = Vector2(820, 0)
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	var heading := Label.new()
	heading.text = "暂息兵锋"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 32)
	heading.add_theme_color_override("font_color", quality_color)
	box.add_child(heading)

	var status := Label.new()
	status.text = "当前军心 %d / %d · 铜钱 %d\n只能选择一项；结算后不能返回本轮三选一。" % [
		run_state.morale,
		run_state.max_morale,
		run_state.copper,
	]
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 16)
	status.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(status)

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
	var panel := _make_accent_panel(COLOR_SURFACE, color)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var title := Label.new()
	title.text = title_text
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
	var choose_button := _make_button("选择%s" % title_text, color.darkened(0.3))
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
	var panel := _make_accent_panel(COLOR_SURFACE, rarity_color)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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

	var description := Label.new()
	description.text = str(item.get("description", ""))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description.add_theme_font_size_override("font_size", 16)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(description)

	var choose_button := _make_button(
		"收归将魂" if kind == "soul" else "招入牌组",
		rarity_color.darkened(0.3)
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
	build_label.text = "%s · 第%d回合" % [battle.node.get("title", "攻城"), battle.player_turn]

	var page := HBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	content_host.add_child(page)

	var battle_left := VBoxContainer.new()
	battle_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	battle_left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	battle_left.add_theme_constant_override("separation", 4)
	page.add_child(battle_left)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	battle_left.add_child(top_row)
	var morale_stat := _make_battle_stat("我方军心", "%d / %d" % [battle.player_morale, battle.player_max_morale], COLOR_TEXT, true)
	_attach_battle_detail(morale_stat, _battle_stat_detail("我方军心"))
	top_row.add_child(morale_stat)
	var defense_stat := _make_battle_stat("敌方城防", "%d / %d" % [battle.enemy_defense, battle.enemy_max_defense], Color("#E5B64E"), true)
	_attach_battle_detail(defense_stat, _battle_stat_detail("敌方城防"))
	top_row.add_child(defense_stat)
	var orders_stat := _make_battle_stat("军令", str(battle.orders), Color("#70B7E6"))
	_attach_battle_detail(orders_stat, _battle_stat_detail("军令"))
	top_row.add_child(orders_stat)
	var stored_stat := _make_battle_stat("蓄势", str(battle.stored_orders), Color("#8FC9A9"))
	_attach_battle_detail(stored_stat, _battle_stat_detail("蓄势"))
	top_row.add_child(stored_stat)
	var momentum_stat := _make_battle_stat("战势", "%+d · %s" % [battle.momentum, battle.momentum_name()], _momentum_color(battle.momentum), true)
	_attach_battle_detail(momentum_stat, _battle_stat_detail("战势"))
	top_row.add_child(momentum_stat)
	var situation_stat := _make_battle_stat("本轮战况", "%+d · %s" % [battle.round_situation_score, battle.round_situation_name()], _situation_color(battle.round_situation_score), true)
	_attach_battle_detail(situation_stat, _battle_stat_detail("本轮战况"))
	top_row.add_child(situation_stat)
	var deck_stat := _make_battle_stat("牌堆", "%d / %d" % [battle.draw_pile.size(), battle.discard_pile.size()], COLOR_MUTED)
	_attach_battle_detail(deck_stat, _battle_stat_detail("牌堆"))
	top_row.add_child(deck_stat)
	var fallen_stat := _make_battle_stat("战殁", str(battle.fallen_souls.size()), QUALITY_COLORS["legendary"])
	_attach_battle_detail(fallen_stat, _battle_stat_detail("战殁"))
	top_row.add_child(fallen_stat)

	var intent_panel := _make_battle_intent_panel()
	battle_left.add_child(intent_panel)

	var battlefield := _make_panel(COLOR_SURFACE)
	battlefield.size_flags_vertical = Control.SIZE_EXPAND_FILL
	battle_left.add_child(battlefield)
	var field_box := VBoxContainer.new()
	field_box.add_theme_constant_override("separation", 4)
	battlefield.add_child(field_box)

	field_box.add_child(_make_formation_row("敌方阵法", battle.enemy_formation, true))
	field_box.add_child(_make_battle_slots_row("敌方后援", "enemy_rear", battle.enemy_rear))
	field_box.add_child(_make_battle_slots_row("敌方前军", "enemy_front", battle.enemy_front))

	var defense_row := HBoxContainer.new()
	defense_row.add_theme_constant_override("separation", 8)
	field_box.add_child(defense_row)
	var momentum_label := Label.new()
	momentum_label.text = "战势  %s  %+d" % [battle.momentum_name(), battle.momentum]
	momentum_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	momentum_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	momentum_label.add_theme_font_size_override("font_size", 17)
	momentum_label.add_theme_color_override("font_color", _momentum_color(battle.momentum))
	defense_row.add_child(momentum_label)
	var defense_button := _make_drag_button("敌方城防 %d" % battle.enemy_defense, Color("#72542B"))
	defense_button.custom_minimum_size = Vector2(210, 40)
	defense_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_prepare_battle_drop_target(defense_button, "enemy_defense")
	_attach_battle_detail(defense_button, _battle_stat_detail("敌方城防"))
	defense_button.pressed.connect(_on_battle_target_pressed.bind("enemy_defense"))
	defense_row.add_child(defense_button)

	field_box.add_child(_make_battle_slots_row("我方前军", "player_front", battle.player_front))
	field_box.add_child(_make_battle_slots_row("我方后援", "player_rear", battle.player_rear))
	field_box.add_child(_make_formation_row("我方阵法", battle.player_formation, false))

	if not battle.pending_choice.is_empty():
		battle_left.add_child(_make_pending_battle_choice())

	var hand_scroll := ScrollContainer.new()
	hand_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_scroll.custom_minimum_size = Vector2(0, 104)
	battle_left.add_child(hand_scroll)

	var hand_row := HBoxContainer.new()
	hand_row.add_theme_constant_override("separation", 8)
	hand_scroll.add_child(hand_row)
	for hand_index in range(battle.hand.size()):
		hand_row.add_child(_make_hand_card_button(hand_index))

	var battle_side := VBoxContainer.new()
	battle_side.custom_minimum_size = Vector2(286, 0)
	battle_side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	battle_side.add_theme_constant_override("separation", 8)
	page.add_child(battle_side)
	battle_detail_host = VBoxContainer.new()
	battle_detail_host.custom_minimum_size = Vector2(286, 0)
	battle_detail_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	battle_detail_host.add_theme_constant_override("separation", 8)
	battle_side.add_child(battle_detail_host)
	_render_battle_detail_panel()
	battle_side.add_child(_make_battle_action_panel())

	footer_label.text = _battle_footer_text()


func _make_battle_stat(caption: String, value: String, color: Color, important: bool = false) -> PanelContainer:
	var panel := _make_accent_panel(COLOR_SURFACE_ALT, color.darkened(0.15)) if important else _make_panel(COLOR_SURFACE_ALT)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(112, 52) if important else Vector2(74, 48)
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
	var panel := _make_panel(Color("#241F1A"))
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
	button.custom_minimum_size = Vector2(0, 32)
	button.add_theme_font_size_override("font_size", 12)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_attach_battle_detail(button, _formation_detail(caption, formation, enemy_side))
	row.add_child(button)
	return row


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
	button.custom_minimum_size = Vector2(0, 44)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 13)
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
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
	button.custom_minimum_size = Vector2(164, 100)
	button.add_theme_font_size_override("font_size", 12)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.tooltip_text = "悬停右侧显示详情；拖拽到合法目标出牌。\n%s｜%s\n%s" % [
		quality_name,
		type_name,
		card["description"],
	]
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
	var detail := _card_detail(card, cost)
	detail["subtitle"] = "预见详情"
	detail["body"] = "%s\n\n%s" % [description, hint]
	_attach_battle_detail(preview, detail)
	return preview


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

	var panel := _make_panel(Color("#17212B"))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var title := Label.new()
	title.text = str(detail.get("title", "战斗说明"))
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#F4D38B") if not detail.is_empty() else COLOR_TEXT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = str(detail.get("subtitle", "悬停手牌、单位、阵法、战势或敌方意图查看详情。右键对象可固定说明。"))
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

	var body_text := str(detail.get("body", "战斗中最重要的是判断敌方下回合动作、场上单位是否可攻击，以及战势是否会让双方滚雪球。"))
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
	var panel := _make_panel(Color("#1A242E"))
	var action_box := VBoxContainer.new()
	action_box.add_theme_constant_override("separation", 4)
	panel.add_child(action_box)

	var title := Label.new()
	title.text = "行动"
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", COLOR_GOLD)
	action_box.add_child(title)

	action_box.add_child(_make_leader_action_panel())
	for rear_index in range(battle.player_rear.size()):
		if battle.can_use_guo_jia_active(rear_index):
			var guo_jia_button := _make_button("郭嘉：自损2，抽1并获1军令", Color("#66507A"))
			guo_jia_button.custom_minimum_size = Vector2(0, 30)
			guo_jia_button.add_theme_font_size_override("font_size", 12)
			guo_jia_button.pressed.connect(_use_guo_jia_active.bind(rear_index))
			action_box.add_child(guo_jia_button)

	var end_turn := _make_button("结束回合", Color("#74552D"))
	end_turn.custom_minimum_size = Vector2(0, 34)
	end_turn.add_theme_font_size_override("font_size", 13)
	end_turn.disabled = not battle.pending_choice.is_empty()
	end_turn.pressed.connect(_end_battle_turn)
	action_box.add_child(end_turn)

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
	var title := Label.new()
	title.text = "领袖技能"
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(title)
	var passive_button := _make_button(_leader_passive_short_text(), Color("#405062"))
	passive_button.custom_minimum_size = Vector2(0, 52)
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
	var heading := Label.new()
	heading.text = title_text
	heading.add_theme_font_size_override("font_size", 28)
	heading.add_theme_color_override("font_color", COLOR_TEXT)
	page.add_child(heading)
	var hint := Label.new()
	hint.text = "%s\n来源：%s" % [hint_text, boss.get("name", "Boss")]
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", COLOR_MUTED)
	page.add_child(hint)
	return page


func _make_boss_soul_reward_panel(soul: Dictionary) -> PanelContainer:
	var panel := _make_accent_panel(COLOR_SURFACE, QUALITY_COLORS["legendary"])
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	var description := Label.new()
	description.text = str(soul.get("description", ""))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description.add_theme_font_size_override("font_size", 16)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(description)
	var choose_button := _make_button("收入将魂", QUALITY_COLORS["legendary"].darkened(0.35))
	choose_button.pressed.connect(_claim_boss_soul_reward.bind(str(soul["id"])))
	box.add_child(choose_button)
	return panel


func _make_boss_equipment_reward_panel(equipment: Dictionary) -> PanelContainer:
	var rarity := str(equipment.get("rarity", "common"))
	var rarity_color: Color = QUALITY_COLORS.get(rarity, COLOR_MUTED)
	var panel := _make_accent_panel(COLOR_SURFACE, rarity_color)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	var choose_button := _make_button("获得装备", rarity_color.darkened(0.3))
	choose_button.pressed.connect(_claim_boss_equipment_reward.bind(str(equipment["id"])))
	box.add_child(choose_button)
	return panel


func _make_boss_policy_reward_panel(policy: Dictionary) -> PanelContainer:
	var panel := _make_accent_panel(COLOR_SURFACE, Color("#C9B15D"))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	var choose_button := _make_button("颁行国策", Color("#8A7432"))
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
	row.add_child(_make_awakening_panel("god", str(leader.get("god_awakening", "神觉醒"))))
	row.add_child(_make_awakening_panel("ghost", str(leader.get("ghost_awakening", "鬼觉醒"))))
	footer_label.text = "领袖觉醒会写入自动存档；第一版先接入觉醒状态与结局标签。"


func _make_awakening_panel(path: String, awakening_name: String) -> PanelContainer:
	var is_god := path == "god"
	var panel := _make_accent_panel(COLOR_SURFACE, Color("#D8C173") if is_god else Color("#B64E64"))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	var choose_button := _make_button("选择%s" % ("神觉醒" if is_god else "鬼觉醒"), Color("#8A7432") if is_god else Color("#7A3448"))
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
	panel.custom_minimum_size = Vector2(720, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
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
	var finish_button := _make_button("结束本局", QUALITY_COLORS["destiny"].darkened(0.3))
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

	var header := HBoxContainer.new()
	page.add_child(header)
	var heading := Label.new()
	heading.text = "择一收归军中"
	heading.add_theme_font_size_override("font_size", 28)
	heading.add_theme_color_override("font_color", COLOR_TEXT)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var deck_count := Label.new()
	deck_count.text = "当前牌组 %d 张" % run_state.deck_card_ids.size()
	deck_count.add_theme_font_size_override("font_size", 16)
	deck_count.add_theme_color_override("font_color", COLOR_GOLD)
	header.add_child(deck_count)

	var hint := Label.new()
	hint.text = "领取后立即加入牌组；同一次候选不会出现重复卡牌。"
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", COLOR_MUTED)
	page.add_child(hint)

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
	var panel := _make_accent_panel(COLOR_SURFACE, rarity_color)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(250, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	panel.add_child(box)

	var rarity_label := Label.new()
	rarity_label.text = str(QUALITY_NAMES.get(rarity, rarity))
	rarity_label.add_theme_font_size_override("font_size", 14)
	rarity_label.add_theme_color_override("font_color", rarity_color)
	box.add_child(rarity_label)

	var title := Label.new()
	title.text = "%d令 · %s" % [int(card.get("cost", 0)), str(card.get("name", ""))]
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", COLOR_TEXT)
	box.add_child(title)

	var type_text := _card_type_name(str(card.get("type", "")))
	if str(card.get("type", "")) == "corps":
		type_text += " · %d/%d" % [int(card.get("attack", 0)), int(card.get("health", 0))]
	var type_label := Label.new()
	type_label.text = type_text
	type_label.add_theme_font_size_override("font_size", 15)
	type_label.add_theme_color_override("font_color", COLOR_GOLD)
	box.add_child(type_label)

	var description := Label.new()
	description.text = str(card.get("description", ""))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description.add_theme_font_size_override("font_size", 16)
	description.add_theme_color_override("font_color", COLOR_MUTED)
	box.add_child(description)

	var choose_button := _make_button("收入牌组", rarity_color.darkened(0.3))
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
	var heading := Label.new()
	heading.text = "择一为军中重器"
	heading.add_theme_font_size_override("font_size", 28)
	heading.add_theme_color_override("font_color", COLOR_TEXT)
	page.add_child(heading)
	var hint := Label.new()
	hint.text = "装备获得后自动生效，同名装备不会重复出现。"
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", COLOR_MUTED)
	page.add_child(hint)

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
	var panel := _make_accent_panel(COLOR_SURFACE, rarity_color)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	var choose_button := _make_button("获得装备", rarity_color.darkened(0.3))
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


func _make_run_status_bar(leader: Dictionary) -> PanelContainer:
	var panel := _make_panel(COLOR_SURFACE_ALT)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	panel.add_child(row)

	row.add_child(_make_stat("%s · %s" % [leader["name"], leader["beast"]], "领袖", Color(str(leader["color"])).lightened(0.20)))
	row.add_child(_make_stat("%d / %d" % [run_state.morale, run_state.max_morale], "军心", COLOR_TEXT))
	row.add_child(_make_stat(str(run_state.copper), "铜钱", COLOR_GOLD))
	row.add_child(_make_stat(str(run_state.threat), "天下威胁", Color("#DD8B52")))
	row.add_child(_make_stat(str(run_state.gaze), "天道注视", Color("#C76B8C")))
	row.add_child(_make_stat("%d / 18" % run_state.player_city_count(), "城池", Color(str(leader["color"])).lightened(0.15)))
	row.add_child(_make_stat("%d / 30" % run_state.choice_count, "抉择", COLOR_MUTED))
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
	city_detail_label = null
	battle_detail_host = null
	battle_hover_detail = {}
	for child in content_host.get_children():
		content_host.remove_child(child)
		child.queue_free()


func _make_panel(color: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = COLOR_BORDER
	style.set_border_width_all(1)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.content_margin_left = 14
	style.content_margin_top = 12
	style.content_margin_right = 14
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _make_accent_panel(color: Color, accent: Color) -> PanelContainer:
	var panel := _make_panel(color)
	var style := panel.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	style.border_color = accent
	style.set_border_width_all(2)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _make_button(text: String, color: Color) -> Button:
	var button := Button.new()
	_apply_button_style(button, text, color)
	return button


func _make_drag_button(text: String, color: Color) -> Button:
	var button = BattleDragButtonScript.new()
	_apply_button_style(button, text, color)
	button.battle_drop.connect(_on_battle_drop)
	return button


func _apply_button_style(button: Button, text: String, color: Color) -> void:
	button.text = text
	button.custom_minimum_size = Vector2(0, 50)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", COLOR_TEXT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color("#71808D"))

	var normal := StyleBoxFlat.new()
	normal.bg_color = color.darkened(0.12)
	normal.border_color = color.lightened(0.12)
	normal.set_border_width_all(1)
	normal.corner_radius_top_left = 5
	normal.corner_radius_top_right = 5
	normal.corner_radius_bottom_left = 5
	normal.corner_radius_bottom_right = 5
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 9
	normal.content_margin_bottom = 9
	button.add_theme_stylebox_override("normal", normal)

	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = color
	button.add_theme_stylebox_override("hover", hover)

	var pressed: StyleBoxFlat = normal.duplicate()
	pressed.bg_color = color.darkened(0.25)
	button.add_theme_stylebox_override("pressed", pressed)

	var disabled: StyleBoxFlat = normal.duplicate()
	disabled.bg_color = Color("#26313B")
	disabled.border_color = Color("#37434E")
	button.add_theme_stylebox_override("disabled", disabled)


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
