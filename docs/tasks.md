# MVP Task List

## Phase 0: Project Foundation

- [x] Initialize the Godot 4 project.
- [x] Keep a standalone environment validation scene.
- [x] Complete and approve `docs/mvp-spec-v1.0.md`.
- [x] Align the repository-local SuperpowerSkill with the v1.0 specification.

## Phase 1A: Formal Run Foundation

- [x] Replace the old prototype data with Cao Cao, Liu Bei, the 18-city graph, and the two 12-card starter decks.
- [x] Add startup JSON validation and indexed data access.
- [x] Add the minimum `RunState` fields required by the specification.
- [x] Add a single local autosave with version and reference validation.
- [x] Implement title, continue, leader selection, map, and deck inspection screens.
- [x] Add a repeatable foundation test for data and save round trips.

## Phase 1B: Three-Choice Run Loop

- [x] Implement the fixed advance, management, and opportunity slots.
- [x] Implement stage quality weights plus threat and gaze modifiers.
- [x] Implement legal adjacent-city siege targeting.
- [x] Preserve generated offers when leaving and returning to the map.
- [x] Implement shop/rest pity weights and per-round duplicate limits.
- [x] Implement node preview, pre-entry confirmation, and autosave restoration.
- [x] Implement ordinary siege choice completion, city capture, and city income.
- [x] Add persistent Boss preparation transitions after choices 10, 20, and 30.

## Phase 2A: Ordinary Siege Battle Slice

- [x] Implement three front slots, two rear slots, and one formation slot per side.
- [x] Implement draw pile, hand, discard pile, fallen-soul zone, orders, and stored orders.
- [x] Implement unit placement, sleeping, targeting, attack, counterattack, and momentum.
- [x] Implement the starter cards and the first ordinary siege enemy.
- [x] Return ordinary siege results to `RunState` and autosave.
- [x] Add deterministic rule tests, 20 automated battles, and a battle UI smoke test.
- [x] Add the post-battle three-choice card reward with skip, persistence, and deck insertion.
- [x] Add the first 12 collectible Wei, Shu, and neutral reward cards.

## Phase 2B: Battle Expansion

- [x] Add drag-to-play and drag-to-attack interaction.
- [x] Add complete rear-unit, formation-card, and advanced-keyword content.
- [x] Add original souls to the battle deck, basic soul keywords, and the fallen-soul zone.
- [x] Add rare, epic, legendary, and destiny siege enemies without reusing the ordinary enemy.
- [x] Expand the collectible pool from the first 12 cards to the full v1 card catalog.
- [x] Implement equipment battle hooks currently reachable without the soul system.

## Phase 3: Content And Progression

- [x] Add the full Cao Cao and Liu Bei card pools.
- [x] Add ten original souls, persistent collection, and five-slot combat loadouts.
- [x] Add four awakening variants.
- [x] Add recruitment nodes with quality-based costs and three-choice candidates.
- [x] Add shops with cards, equipment, one discounted item, and escalating card removal.
- [x] Add five quality-based encounter samples with persistent choices and rewards.
- [x] Add all four qualities of the rest node.
- [x] Add twelve equipment items, persistent equipment rewards, and equipment inventory.
- [x] Add ten policies and persistent Boss policy rewards.
- [x] Add playable Bo Cai, Zhang Bao, and Zhang Jiao Boss battles with preparation, data-driven scripts, and victory settlement.
- [x] Add Boss reward screens, leader awakening selection, and first-version ending screen.
- [x] Add first-version policy rule hooks for economy, rewards, shops, and combat.
- [x] Add awakened leader passive, active, and pressure-state skill effects.
- [x] Add awakened leader-card replacements.
- [x] Add awakened soul variants.
- [x] Add soul awakening controls in the soul loadout screen.
- [x] Add full-run balancing.
