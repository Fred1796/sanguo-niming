# Antique Interaction Skin Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give every player-facing button and every three-choice candidate a cohesive antique military-command material language while preserving readability and interaction behavior at 1280×720.

**Architecture:** `UISkin` remains the single source of truth for button states and gains one choice-frame style factory. Two reusable SVG nine-slice textures provide the physical lacquered-wood and bronze material; `main.gd` delegates button construction to `UISkin` and explicitly marks choice containers through a small helper, without changing game rules or state transitions.

**Tech Stack:** Godot 4.6, GDScript, SVG textures imported by Godot, headless SceneTree tests.

## Global Constraints

- Preserve the existing three-front/two-rear battle frame and all current mouse interactions.
- Keep all visible controls inside the existing 1280×720 smoke-test viewport.
- Keep IDs, save data, JSON content, gameplay rules, and generated offers unchanged.
- Preserve blue, green, red, rarity, and quality colors as semantic accents rather than full-surface fills.
- Do not reformat or rewrite unrelated files in the dirty worktree.

---

### Task 1: Reusable Antique Interaction Materials

**Files:**
- Create: `assets/ui/frames/command-plaque.svg`
- Create: `assets/ui/frames/choice-scroll-frame.svg`
- Modify: `game/ui_skin.gd`
- Create: `tests/interaction_skin_test.gd`

**Interfaces:**
- Consumes: Godot `StyleBoxTexture`, existing `UISkin.body_font()`, and caller-supplied semantic `Color` values.
- Produces: `UISkin.apply_button(button: Button, accent: Color, primary: bool = false) -> void` and `UISkin.choice_panel_style(accent: Color, margins: Vector2 = Vector2(16, 13)) -> StyleBoxTexture`.

- [x] **Step 1: Write the failing interaction-skin test**

```gdscript
extends SceneTree

const UISkinScript := preload("res://game/ui_skin.gd")

func _init() -> void:
	var button := Button.new()
	UISkinScript.apply_button(button, UISkinScript.BRONZE, true)
	assert(button.get_theme_stylebox("normal") is StyleBoxTexture)
	assert(button.get_theme_stylebox("hover") is StyleBoxTexture)
	assert(button.get_theme_stylebox("pressed") is StyleBoxTexture)
	assert(button.get_theme_stylebox("disabled") is StyleBoxTexture)
	assert(button.get_theme_stylebox("focus") != null)
	var choice := UISkinScript.choice_panel_style(UISkinScript.STORM)
	assert(choice is StyleBoxTexture)
	assert(choice.content_margin_left >= 16.0)
	print("INTERACTION_SKIN_TEST_OK antique_button choice_frame=ok")
	quit(0)
```

- [x] **Step 2: Run the test and verify RED**

Run: `/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot --headless --path . -s res://tests/interaction_skin_test.gd`

Expected: FAIL because current button states are `StyleBoxFlat` and `choice_panel_style` does not exist.

- [x] **Step 3: Add the two scalable SVG materials**

Create a 256×64 command plaque with clipped end caps, black-brown lacquer grain, double bronze rules, corner studs, and a narrow semantic-accent channel. Create a 640×420 choice frame using the same lacquer, bronze rules, corner bindings, and faint paper fibers. Neither texture contains text, icons, or gameplay-specific colors.

- [x] **Step 4: Implement texture-backed `UISkin` factories**

```gdscript
static func choice_panel_style(accent: Color, margins: Vector2 = Vector2(16, 13)) -> StyleBoxTexture:
	var style := _texture_style(CHOICE_FRAME_PATH, Vector2(36, 34), margins)
	style.modulate_color = Color(accent.lightened(0.18), 0.96)
	return style

static func apply_button(button: Button, accent: Color, primary: bool = false) -> void:
	# Install texture-backed normal, hover, pressed, disabled, and visible focus states.
	# Keep semantic color in the tint and text while the lacquer-and-bronze material remains consistent.
```

- [x] **Step 5: Run the test and verify GREEN**

Run: `/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot --headless --path . -s res://tests/interaction_skin_test.gd`

Expected: exit 0 with `INTERACTION_SKIN_TEST_OK antique_button choice_frame=ok`.

### Task 2: Apply the Material Language to All Choice Surfaces

**Files:**
- Modify: `game/main.gd`
- Modify: `tests/ui_smoke_test.gd`
- Modify: `tests/card_reward_ui_smoke_test.gd`
- Modify: `tests/encounter_ui_smoke_test.gd`

**Interfaces:**
- Consumes: `UISkin.apply_button` and `UISkin.choice_panel_style` from Task 1.
- Produces: `_make_choice_panel(accent: Color, margins: Vector2 = Vector2(16, 13)) -> PanelContainer`; named `ChoiceFrame_*` controls on node, encounter, recruitment, rest, reward, Boss reward, and awakening choice screens.

- [x] **Step 1: Add failing smoke assertions for the global style and representative three-choice screens**

```gdscript
var title_action := _find_button_contains(main, "开始新局")
_expect(title_action != null and title_action.get_theme_stylebox("normal") is StyleBoxTexture,
	"标题页主按钮没有使用古朴军令牌材质。")

_expect(_count_controls_starting(main, "ChoiceFrame_Node_") == 3,
	"节点三选一没有使用统一古朴候选框。")
```

Card reward and encounter smoke tests assert three `ChoiceFrame_CardReward_*` and three `ChoiceFrame_Encounter_*` controls respectively.

- [x] **Step 2: Run the three scoped UI tests and verify RED**

Run each of:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot --headless --path . -s res://tests/ui_smoke_test.gd
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot --headless --path . -s res://tests/card_reward_ui_smoke_test.gd
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot --headless --path . -s res://tests/encounter_ui_smoke_test.gd
```

Expected: each new assertion fails because buttons still receive local flat styles and candidate frames are unnamed/local styles.

- [x] **Step 3: Route all button construction through `UISkin`**

Replace the local `StyleBoxFlat` block in `_apply_button_style` with:

```gdscript
button.text = text
button.custom_minimum_size = Vector2(0, 50)
button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
button.add_theme_font_size_override("font_size", 17)
UISkinScript.apply_button(button, color)
```

- [x] **Step 4: Add and use the choice-panel helper**

```gdscript
func _make_choice_panel(accent: Color, margins: Vector2 = Vector2(16, 13)) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UISkinScript.choice_panel_style(accent, margins))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return panel
```

Use the helper for node offers, encounter options, recruitment candidates, rest options, card/equipment rewards, Boss soul/equipment/policy rewards, and leader awakening choices. Assign stable `ChoiceFrame_<screen>_<id/index>` names without changing signal connections or content layout.

- [x] **Step 5: Run scoped tests and verify GREEN**

Run the three commands from Step 2 plus `tests/rest_ui_smoke_test.gd` and `tests/recruit_ui_smoke_test.gd`.

Expected: all exit 0; style assertions pass and all buttons remain inside 1280×720.

- [x] **Step 6: Run full regression verification**

Run:

```bash
for test_file in tests/*_test.gd; do
  echo "RUN $test_file"
  /Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot --headless --path . -s "res://$test_file" || exit 1
done
```

Expected: every test exits 0 with no new parser, resource-load, layout, or interaction failure.
