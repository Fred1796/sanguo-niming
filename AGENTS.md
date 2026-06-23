# AGENTS.md

Project-level instructions for Codex and other coding agents working in this
repository.

## Project Baseline

This repository contains the MVP for **《三国：逆命》 / 天命劫**, a Godot 4 +
GDScript mythic Three Kingdoms roguelike card game.

Treat these documents as the current sources of truth:

- `docs/mvp-spec-v1.0.md`: authoritative first-version specification.
- `docs/card-catalog-v0.1.md`: normative card and soul appendix.
- `docs/enemy-boss-table-v0.1.md`: normative enemy and Boss appendix.
- `docs/reward-economy-table-v0.1.md`: normative reward and economy appendix.
- `docs/design-v0.4.md`: historical and long-term direction only.

Do not use older design notes to override the v1.0 spec unless the user
explicitly asks to revise the spec.

## Project Structure

- `data/`: JSON game data, including leaders, cards, souls, cities, nodes,
  enemies, bosses, equipment, policies, encounters, and keywords.
- `game/`: Godot gameplay and UI code, including the main scene, battle state,
  run state, generators, city map, save service, and drag controls.
- `tests/`: Godot headless rule tests and UI smoke tests.
- `docs/`: specification, card catalog, enemy and Boss table, reward economy
  table, setup notes, and task tracking.
- `assets/`: future art and media entry point.

## Development Principles

- Prefer data-driven changes. Change `data/*.json` for content and balance when
  the rule implementation already exists.
- Change `game/*.gd` when behavior, rules, UI flow, validation, save handling, or
  generation logic must change.
- Keep MVP scope tight. Do not add grand-strategy simulation, diplomacy, enemy war
  reports, defensive battles, city-defense pressure, cloud saves, achievements,
  audio, release packaging, or the final heaven Boss unless explicitly requested.
- Keep rules simple and testable. Balance changes should include focused tests or
  clear manual-play observations.
- Keep user and existing work intact. Do not reset, revert, clean, reformat, or
  rewrite unrelated files.
- UI work should prioritize readability, clear feedback, and playable controls
  over final art direction.
- When changing cards, souls, enemies, rewards, equipment, or policies, keep data,
  docs, and tests aligned.
- If implementation and spec disagree, either fix the implementation or update
  the spec intentionally. Do not leave a known long-term mismatch.
- Keep combat terminology consistent with the spec: orders, stored orders,
  morale, city defense, momentum, round situation, corps, souls, tactics,
  formations, equipment, and policies.
- Treat "unit cards" as corps plus souls. Tactics, formations, status cards, and
  leader-only effects are not unit cards unless the spec explicitly says so.

## Combat And Balance Principles

- Preserve the current battle frame: three front slots, two rear slots, one
  formation slot per side, player-first turns, hand cleanup at player end turn,
  and draw/discard reshuffle.
- Natural combat momentum changes must flow through round situation settlement.
  Explicit card, leader, equipment, policy, and Boss text may still change
  momentum immediately.
- Do not reintroduce runaway permanent momentum damage as a default. Momentum
  should create pressure and identity without making early advantage irreversible.
- Souls are unique, high-impact cards. They should feel stronger than ordinary
  corps, but should not become repeatable loop damage after entering the
  fallen-soul zone.
- Enemy difficulty should come from readable pressure patterns, not only larger
  numbers. Prefer distinct deployments, formations, spells, swarms, Boss
  mechanics, and intent text before raw stat inflation.
- Rewards and economy should support roguelike variance. Low-quality nodes can
  still have small chances at high-value outcomes when the relevant table says
  so, but odds and costs must stay documented.

## UI And Player Information Principles

- Combat UI must explain current state before asking the player to act. Important
  state includes morale, enemy defense, orders, stored orders, momentum, round
  situation, enemy intent, formations, and Boss mechanics.
- Hover or click details should expose complete card, unit, formation, equipment,
  policy, keyword, and enemy-intent text whenever the player needs to make a
  tactical decision.
- Battle logs should record cause and effect for major events: enemy actions,
  momentum changes, round situation changes, deaths, breach damage, formations,
  Boss mechanics, and reward resolution.
- UI changes should not break drag-to-play, drag-to-attack, click targeting, or
  keyboard/mouse readability at the existing 1280x720 smoke-test baseline.

## Data, Save, And Compatibility Principles

- Keep IDs stable once referenced by saves, tests, or docs. Prefer adding new IDs
  over renaming existing IDs unless migration is explicitly handled.
- When adding required JSON fields, update validation in `game/data_repository.gd`
  and ensure old saves either remain valid or fail with a clear reason.
- Autosave is single-slot and local. Do not add cloud sync or multi-profile save
  behavior without an explicit task.
- Generated offers, shops, rewards, recruitment choices, encounters, Boss
  preparation, and pending rewards should remain persistent when leaving and
  returning to a screen.

## Implementation Style

- Use GDScript patterns already present in `game/`. Avoid introducing broad
  abstractions unless they reduce concrete duplication or make a rule testable.
- Keep helper functions small and named after gameplay intent, not UI accidents.
- Prefer deterministic tests with fixed RNG seeds for generators and combat.
- For UI smoke tests, assert user-visible text and reachable controls instead of
  brittle node ordering when possible.
- Do not run formatters or broad rewrites as part of focused gameplay changes.

## Validation

Local Godot executable:

```text
/Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot
```

Run all tests:

```bash
for test_file in tests/*_test.gd; do
  echo "RUN $test_file"
  /Users/ruifu/Desktop/Godot.app/Contents/MacOS/Godot --headless --path . -s "res://$test_file" || exit 1
done
```

For scoped changes, run the most relevant tests first:

- Battle rules, cards, souls, and combat balance: `tests/battle_test.gd`,
  `tests/full_card_pool_test.gd`, `tests/recruit_soul_test.gd`, and relevant
  battle UI smoke tests.
- Node generation and run loop: `tests/node_offer_test.gd`,
  `tests/full_run_balance_test.gd`.
- Rewards, shops, rest, equipment, and policies: the matching `*_test.gd` and
  `*_ui_smoke_test.gd` files.
- Startup data and save validation: `tests/foundation_test.gd`.

Pure documentation-only changes do not require Godot tests, but still verify the
Markdown and referenced paths manually.

## Collaboration Notes

- Discuss speculative design changes in plans or docs before implementation.
- Keep pending design ideas out of `AGENTS.md` until they are stable project
  rules.
- Prefer small, reviewable changes with explicit verification notes.
- Use repository-local patterns before introducing new abstractions.
