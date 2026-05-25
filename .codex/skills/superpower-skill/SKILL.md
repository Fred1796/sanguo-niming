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
- Preserve the core loop: 30 three-choice decisions, 3 stage bosses, 1 final heaven boss.
- Every node has a quality tier: white, blue, purple, gold, or red.
- The map is light strategy, not full grand strategy.
- Combat uses units, souls, commands, formations, leader cards, and war momentum.

## Required Systems

- Three-choice node generation.
- 18-city territory map.
- Enemy war reports and city defense pressure.
- City defense values and temporary defense cards.
- War momentum from -3 to +3.
- Unique soul cards with costs from 0 to 5.
- Equipment for leaders or souls.
- Policies as boss-level global rewards.
- Leader and soul divine/ghost awakening.

## Constraints

- Do not add new major systems unless they directly support the MVP.
- Do not turn the game into a full strategy simulation.
- Prefer simple, testable rules over complex historical simulation.
- Keep naming stylish and mythic, but keep code and data names clear.
- Read `docs/design-v0.4.md` before making gameplay or balance changes.

