# Setup

## Requirements

- Godot 4.6.3.
- Git.

The current local Godot executable is:

```text
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot
```

## Run The Project

1. Open Godot.
2. Import this repository's `project.godot`.
3. Press `F5`.

The formal MVP entry currently supports:

- starting as Cao Cao or Liu Bei;
- creating the correct resources, starting city, and 12-card deck;
- viewing the 18-city connected map;
- inspecting the current deck;
- generating and preserving the advance, management, and opportunity node offer;
- previewing and confirming a node before entering its subsystem;
- entering and completing common, rare, epic, legendary, and destiny sieges
  against distinct Yellow Turban enemy templates;
- playing the 12-card starter decks, the 52-card non-awakened pool, and 8 awakened
  leader destiny cards with orders, stored orders, front and rear slots,
  formations, sleeping, attacks, counterattacks, momentum, faction engines,
  original-soul signature effects,
  click controls, and drag-to-play / drag-to-attack controls;
- capturing the target city and resolving copper, threat, morale, and city income;
- choosing or skipping one of three persistent post-battle card rewards;
- adding the chosen card directly to the run deck;
- resolving common, rare, epic, and legendary rest nodes;
- choosing persistent equipment rewards and inspecting automatic equipment effects;
- entering recruitment nodes with quality-based costs and persistent three-choice candidates;
- collecting the ten original Wei and Shu souls, awakening the four first-version
  Xiahou Dun and Guan Yu variants, and arranging a five-soul combat loadout;
- shuffling equipped souls into battle and moving defeated souls to the fallen-soul zone;
- entering quality-scaled shops with cards, souls, equipment, one random discount,
  persistent sold-out states, and one escalating card-removal service;
- entering one encounter sample for each quality, resolving paid and immediate options,
  choosing persistent card, equipment, or soul rewards, and completing the destiny
  encounter's reward-type, paid-upgrade, and free-removal branches;
- entering persistent Boss preparation after choices 10, 20, and 30, with one free
  recovery, one quality-scaled shop, a data-driven Boss briefing, and playable
  Boss battles against Bo Cai, Zhang Bao, and Zhang Jiao;
- resolving Boss rewards through faction soul candidates, policy candidates,
  Zhang Bao's leader awakening choice, and Zhang Jiao's first-version ending;
- applying first-version policy effects to city income, shop prices and inventory,
  reward candidate counts, recruitment odds, battle setup, formations, soul deaths,
  fate reversal, and gaze pressure;
- applying leader awakening battle effects for Cao Cao and Liu Bei, including
  upgraded passives, actives, and pressure-state bonuses;
- returning to the title and continuing from the single autosave.

All five siege qualities are currently open. Higher qualities use distinct
initial deployments, formations, spells, and follow-up logic, but their numbers
remain first-pass tuning values.

## Validation Demo

The standalone environment check remains at:

```text
res://game/validation_demo.tscn
```

## Automated Checks

Parse and import the project:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --editor --quit
```

Run the foundation data and save test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/foundation_test.gd
```

Run the 1280x720 UI flow and layout smoke test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/ui_smoke_test.gd
```

Run the three-choice generation rules test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/node_offer_test.gd
```

Run the battle rules, enemy script, automated battle, and resolution test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/battle_test.gd
```

Run the complete card-pool, formation, rear-unit, faction-engine, and soul-effect test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/full_card_pool_test.gd
```

Run the ordinary siege UI smoke test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/battle_ui_smoke_test.gd
```

Run the five-quality siege enemy rules test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/siege_quality_test.gd
```

Run the high-quality siege entry UI smoke test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/siege_quality_ui_smoke_test.gd
```

Run the card reward probabilities, persistence, and card effect test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/card_reward_test.gd
```

Run the card reward result and resume UI smoke test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/card_reward_ui_smoke_test.gd
```

Run the rest resolution, equipment reward, and equipment effect test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/rest_equipment_test.gd
```

Run the rest and equipment UI smoke test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/rest_ui_smoke_test.gd
```

Run the recruitment, soul collection, loadout, and battle-rule test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/recruit_soul_test.gd
```

Run the recruitment and soul-loadout UI smoke test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/recruit_ui_smoke_test.gd
```

Run the shop generation, pricing, persistence, purchase, and removal test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/shop_test.gd
```

Run the shop purchase, removal confirmation, resume, and layout smoke test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/shop_ui_smoke_test.gd
```

Run the encounter data, reward generation, persistence, and removal test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/encounter_test.gd
```

Run the common and destiny encounter UI smoke test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/encounter_ui_smoke_test.gd
```

Run the Boss preparation trigger, recovery, shop, and persistence test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/boss_preparation_test.gd
```

Run the Boss preparation and briefing UI smoke test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/boss_preparation_ui_smoke_test.gd
```

Run the Boss battle setup and victory settlement test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/boss_battle_test.gd
```

Run the Boss reward, policy, awakening, ending, and persistence test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/boss_reward_test.gd
```

Run the policy economy, generator, and battle-hook test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/policy_effect_test.gd
```

Run the leader awakening battle-effect test:

```bash
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot \
  --headless --path . --script res://tests/leader_awakening_effect_test.gd
```
