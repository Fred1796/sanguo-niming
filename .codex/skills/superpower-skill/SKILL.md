---
name: superpower-skill
description: Use when working on the 三国：逆命 Godot project, a mythic Three Kingdoms roguelike card game with three-choice nodes, territory, war momentum, city defense, souls, equipment, policies, and divine/ghost awakening.
---

# SuperpowerSkill

## Project

This repository is for **《三国：逆命》**, subtitle **天命劫**: a mythic Three Kingdoms roguelike card game built with **Godot 4 + GDScript**.

## Core Direction

- Build the MVP before expanding content or presentation.
- Keep implementation data-driven: leaders, cards, cities, nodes, souls, equipment, and policies should be authored as data.
- Preserve the first-version core loop: 30 three-choice decisions and 3 stage bosses.
- Zhang Jiao is the first-version final boss; the final heaven boss is deferred.
- Every node has a quality tier: white, blue, purple, gold, or red.
- The map is light strategy, not full grand strategy.
- Combat uses units, souls, commands, formations, leader cards, and war momentum.

## Required Systems

- Three-choice node generation.
- 18-city territory map.
- War momentum from -3 to +3.
- Unique soul cards and a five-soul combat loadout.
- Equipment as leader-wide passive relics.
- Policies as boss-level global rewards.
- Leader and soul divine/ghost awakening.

## Constraints

- Do not add new major systems unless they directly support the MVP.
- Do not turn the game into a full strategy simulation.
- Prefer simple, testable rules over complex historical simulation.
- Keep naming stylish and mythic, but keep code and data names clear.
- Treat `docs/mvp-spec-v1.0.md` as the authoritative first-version specification.
- Use `docs/card-catalog-v0.1.md`, `docs/enemy-boss-table-v0.1.md`, and
  `docs/reward-economy-table-v0.1.md` as normative appendices.
- Treat `docs/design-v0.4.md` as historical and long-term direction only.
- Enemy war reports, city-defense pressure, defensive battles, diplomacy, and
  the final heaven boss are outside the first-version scope.
