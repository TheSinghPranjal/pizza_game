# Pizza Shop: Architecture

*Cook • Prepare • Serve.* A landscape pizza restaurant game in Flutter.

This document was written before any asset or screen. Code must follow it; when a
decision changes, change this file in the same edit.

---

## 0. Stage 0: assessment of the existing project

| Area | Found | Decision |
|---|---|---|
| Source | Stock `flutter create` counter app (`lib/main.dart`, one widget test) | Replace both; nothing reusable |
| Flutter / Dart | 3.41.6 / 3.11.4 | Keep |
| Dependencies | `cupertino_icons`, `flutter_lints` | Add Riverpod, hive_ce, path_provider, go_router, audioplayers |
| State, navigation, assets, audio | None | Defined below |
| Android | `com.the_lazy_bear_club.pizza_game`, Kotlin DSL, AGP 8.11.1, release signed with debug key | Keep IDs; lock to landscape; real signing key is the owner's to supply |
| iOS | `com.thelazybearclub.pizzaGame`, scene-based, iOS 13 | Keep IDs and team; remove portrait; raise to iOS 15, the minimum for current Xcode |

`hive_ce` is used rather than `hive`: it is the maintained fork with the same API.

### Reference study: patterns adopted, not content

| Documented pattern | How this game uses it |
|---|---|
| Good Pizza, Great Pizza: exact orders, reactions, shop upgrades, day structure | Order → accuracy score → reaction and tip; 100 restaurant days |
| Tasty Diary: staged restaurant levels, unlocking machines and ingredients | Tiered unlocks and measurable upgrades |
| Bubadu pizza maker: bake then slice as a playful step | Swipe-to-cut on the board |
| Yateland: interactive customers with likes, offline, gentle | Personalities, relaxed mode, no failure shaming |
| Mamo Pizza: tactile tap, drag, slice with no time pressure | Every prep step is a gesture; Free Cooking mode |

No public listing was found for "Pizzoo" or "Pizza Parlor Rush"; the project brief
is the only source for those. No names, art, dialogue or layouts are copied.
The setting is original: a woodland town pizzeria run by Chef Bruno, a bear.

---

## 1. Overall system architecture

```mermaid
flowchart TD
  subgraph Presentation
    Screens[Screens and stations] --> Painters[CustomPainters]
    Screens --> Fx[FX layer]
  end
  subgraph Application
    Notifier[GameNotifier - Riverpod] --> Loop[Ticker game loop]
    Feedback[FeedbackDirector - sound, haptics]
  end
  subgraph Domain[Domain - pure Dart, no Flutter imports]
    RGC[RestaurantGameController]
    RGC --> CM[CustomerManager]
    RGC --> OM[OrderManager]
    RGC --> PB[PizzaBuilderService]
    RGC --> PREP[PreparationService]
    RGC --> OVEN[OvenManager]
    RGC --> SERVE[ServingService]
    PREP --> KTM[KitchenTaskManager]
    OVEN --> KTM
    PREP --> INV[IngredientInventoryService]
    PB --> INV
    SERVE --> RM[RecipeMatcher]
    SERVE --> PQE[PizzaQualityEvaluator]
    SERVE --> REW[RewardManager]
  end
  subgraph Data
    Catalog[Catalog and level repositories - JSON]
    Save[SaveGameManager - hive_ce]
  end
  Screens -- commands --> Notifier
  Notifier -- commands, tick --> RGC
  RGC -- GameEvents --> Notifier
  Notifier --> Feedback
  Notifier -- revision --> Screens
  RGC --- Catalog
  Notifier --> Save
```

Dependency rule: `presentation → application → domain ← data`. Files under any
`domain/` folder must not import `package:flutter`. A test enforces this.

## 2. Folder structure

```
lib/
  main.dart
  app/            app.dart, router.dart, theme.dart, providers.dart
  core/
    constants/    asset paths, tuning constants
    errors/       ActionResult
    utilities/    seeded random, json helpers
    audio/        AudioService, FeedbackDirector
    animations/   particle FX
    lifecycle/    LifecycleGate
  features/
    home/         presentation
    restaurant/   data (SaveGameManager), domain (session, controller), presentation (kitchen screen)
    customers/    domain, presentation
    orders/       domain, presentation
    kitchen/      domain (tasks, preparation), presentation (stations)
    ingredients/  data (catalog), domain, presentation (shelf)
    pizza_builder/ domain, presentation
    oven/         domain, presentation
    progression/  data (levels), domain, presentation (map, results)
    upgrades/     domain, presentation
    settings/     domain, presentation
    update/       domain (rule), data (source), presentation (gate)
  shared/         widgets
assets/           images, audio, fonts, data
tool/             asset, audio and level generators (Python)
```

## 3–4. Domain entities and data models

| Entity | Key fields | Notes |
|---|---|---|
| `Ingredient` | id, name, category, raw/prepared/cooked asset, unlockLevel, prep | Static, from JSON |
| `PreparationRecipe` | station, rawCost, outputQuantity, cutPattern, `steps[]` | Data-driven, see §11 |
| `Recipe` | id, name, sauce, cheese, toppings, unlockLevel | Static |
| `CustomerOrder` | id, orderNumber, customerId, recipeId, size, crust, sauceId, cheeseId, cheeseCount, toppings (id, count, half), bake, sliceCount, note, status, createdAt, patience, rewardValue | Runtime |
| `CustomerProfile` / `Personality` | id, name, patienceFactor, tipFactor, strictness | Static |
| `Pizza` | id, orderId, size, crust, shapeQuality, sauceId, sauceCells, placements, stage, bakeLevel, cuts, history | Runtime |
| `DoughBase` | id, size, crust, shapeQuality | On the dough rack |
| `KitchenTask` | taskId, stationId, taskType, ingredientId, orderId, startedAt, duration, progress, status, outputQuantity, completionTimestamp, stepIndex | Runtime |
| `OvenSlot` | ovenIndex, slotIndex, pizzaId, taskId | Runtime |
| `LevelConfig` | number, name, orders, ingredients, stock, stations, ovens, target, timeGoal, patience, objective | Static, validated |
| `GameSession` | Aggregate of every runtime entity plus the clock and counters | The only thing serialised mid-day |
| `PlayerProgress` | coins, xp, reputation, stars, upgrades, tutorial steps, claimed run IDs | Persistent |

Runtime entities convert to and from JSON by hand, so there is no code generation.

## 5. Repository interfaces

| Interface | Methods | Implementation |
|---|---|---|
| `CatalogRepository` | `load() → GameCatalog` | `AssetCatalogRepository` |
| `UpdateSource` | `fetch() → UpdateRule?`, `installedVersion` | `WebUpdateSource` |
| `KeyValueStore` | `read`, `write`, `delete` | `HiveStore`, `MemoryStore` (tests) |

`SaveGameManager` sits on `KeyValueStore` and owns four documents: `progress`,
`settings`, `session`, `update`. Corrupt or newer-version documents are discarded, never crash.

## 6. Use cases (controller commands)

Every command is synchronous and returns an `ActionResult` (ok, or a friendly reason).

`acceptOrder`, `selectOrder`, `startPreparation`, `addPreparationWork`,
`collectTask`, `cancelTask`, `rollDough`, `tossDough`, `confirmDough`,
`placeBase`, `spreadSauce`, `sprinkleCheese`, `placeTopping`, `autoPlace`,
`removePlacement`, `undo`, `discardPizza`, `sendToOven`, `removeFromOven`,
`cutPizza`, `boxPizza`, `servePizza`, `restock`, `pause`, `resume`, `tick`.

## 7. Game state management

- `RestaurantGameController` owns one mutable `GameSession`. It is the **single writer**.
- `GameNotifier` (Riverpod) wraps it, and publishes a new `GameView(revision)` only
  when something discrete changed. Widgets read the session and never mutate it.
- Smooth progress is **not** state. It is a pure function of the clock:
  `progress = (now − startedAt) / duration`. Progress widgets listen to a clock
  notifier and repaint locally, so a running oven never rebuilds the kitchen.

## 8. Station state machine

```mermaid
stateDiagram-v2
  [*] --> Idle
  Idle --> InProgress: start, raw stock available
  InProgress --> InProgress: gesture work or next step
  InProgress --> Paused: pause
  Paused --> InProgress: resume
  InProgress --> Ready: last step finished
  Ready --> Completed: collect, storage has room
  InProgress --> Cancelled: cancel, nothing consumed
  Completed --> Idle
  Cancelled --> Idle
```

Stations: dough, cheese, vegetable, sauce, meat, pantry (deliveries), and one per
oven slot. Each holds at most one task and never reads another station's state.

## 9. Customer order lifecycle

```mermaid
stateDiagram-v2
  [*] --> Waiting: customer arrives
  Waiting --> Accepted: player taps the bubble
  Accepted --> Preparing: base placed
  Preparing --> Baking: sent to oven
  Baking --> Finishing: removed from oven
  Finishing --> ReadyToServe: cut and boxed
  ReadyToServe --> Served: box given to its owner
  Waiting --> Departed: patience ends
  Accepted --> Departed: patience ends
  Preparing --> Departed: patience ends
  Preparing --> Accepted: pizza discarded
  Finishing --> Accepted: pizza discarded
  Served --> [*]
  Departed --> [*]
```

Patience pauses while a customer's pizza is boxed, so a finished order is never lost
at the last second. Relaxed and Free modes have no patience loss at all.

## 10. Pizza preparation lifecycle

```mermaid
stateDiagram-v2
  [*] --> Assembling: dough base placed, bound to one order
  Assembling --> WaitingForOven: no free slot
  Assembling --> Baking: slot free
  WaitingForOven --> Baking: slot frees, first in first out
  Baking --> Cutting: removed
  Cutting --> Boxed: cut and confirmed
  Boxed --> Served: correct customer
  Assembling --> Discarded
  Cutting --> Discarded
```

Bake level = baking time ÷ bake duration. Zones: raw < 0.6 ≤ light < 1.0 ≤
perfect < 1.6 ≤ well done < 2.4 ≤ overcooked. A raw pizza cannot be taken out. The oven rings when the
pizza enters the zone its own order asked for.

## 11. Ingredient inventory

Two ledgers per ingredient: **raw** units and **prepared** portions.

- Raw stock is consumed in the same step that stores the prepared output, not when the
  task starts, so a cancelled task loses nothing.
- Prepared stock is consumed when a piece lands on a pizza; undo refunds it.
- `consume` is atomic: it succeeds in full or changes nothing. Quantities cannot go negative.
- Capacity limits prepared stock: a full bowl blocks new prep, and a finished task waits in
  Ready until there is room. The last batch may overfill, so output is never thrown away.
- Restocking runs as a pantry delivery task. If the player has no coins, a slower free
  delivery is offered, so a day can never be soft-locked.

Preparation is configuration, not screen code:

```json
{"station": "meat", "rawCost": 1, "outputQuantity": 10, "cutPattern": "strip",
 "steps": [{"type": "cook", "durationMs": 7000}, {"type": "chop", "work": 5}]}
```

| Step type | Driven by | Used for |
|---|---|---|
| `add` | Tap each item | Sauce ingredients, seasoning |
| `stir` | Circular drag | Sauce |
| `grate` | Back-and-forth drag | Cheese |
| `chop` | Swipes | Vegetables, meat |
| `cook`, `simmer`, `drain` | The clock, in the background | Sauce, bacon, chicken, seafood |

## 12. Parallel task architecture

`KitchenTaskManager` is the only code that changes task status.

```mermaid
sequenceDiagram
  participant P as Player
  participant C as Controller
  participant K as KitchenTaskManager
  participant O as Oven slot
  participant V as Vegetable station
  P->>C: sendToOven(pizza 1)
  C->>K: start bake task (startedAt = now)
  K->>O: InProgress
  P->>C: addPreparationWork(mushroom)
  C->>K: work on chop task
  K->>V: InProgress
  Note over C,K: tick(dt) advances one clock, every task derives progress
  K-->>C: chop Ready, then bake Ready
  P->>C: collect / remove
```

Safety rules:

1. All commands and ticks run synchronously on the main isolate. There is no `await`
   inside the engine, so two updates cannot interleave.
2. Time is one monotonic **game clock**. No `Timer` per station.
3. Status changes go through one transition table. `Ready → Completed` happens once,
   so output cannot be granted twice.
4. A tick promotes all tasks that are due, in start order, however large the step.

**Background and restore.** On background the session is saved with a wall-clock
timestamp. On return the time away is applied once: timed tasks advance by it, but
only as far as *ready*; pizzas never overcook and customers never lose patience while
the player is away. If the player had paused manually, nothing advances.

## 13. Level progression

100 curated days in `assets/data/levels/levels.json`. Each order is written out
explicitly. `LevelValidator` rejects a level if any order needs an ingredient, station
or recipe that is not available, if stock cannot cover the orders, or if the target
exceeds what the orders can pay. A test also *plays* every level with a simulated
player using the public commands.

| Days | Focus |
|---|---|
| 1–10 | Tutorial, cheese pizzas, one customer at a time |
| 11–20 | Pepperoni, mushroom, onion |
| 21–35 | Multiple toppings, stock, parallel prep |
| 36–50 | Sauces, sizes, oven scheduling |
| 51–65 | Half-and-half, special requests |
| 66–80 | Several ovens, limited stock |
| 81–100 | VIPs, complex recipes, objectives |

Modes share the engine and differ only by `ModeRules` (patience, overcooking, time
limit, end condition) and by where orders come from.

## 14. Persistence

`KeyValueStore` documents are versioned JSON. The session autosaves shortly after
discrete changes and immediately on background. Finishing a day writes `progress`
(including the run ID) **before** deleting `session`; a run ID already claimed pays nothing,
so a crash between the two writes cannot duplicate rewards.

## 15. Animation and interaction

| Layer | Mechanism |
|---|---|
| Station gestures | `GestureDetector` → normalised work → controller command |
| Pizza | `PizzaPainter`, cached picture keyed by pizza revision and bake bucket |
| Progress | Painters listening to the clock notifier |
| Characters, oven door, box, buttons | Implicit animations and `AnimationController` |
| Particles (flour, shreds, steam, coins) | One `FxLayer` painter with a fixed-size pool |

Animations are cosmetic. No command waits for one.

## 16. Sound and haptics

The engine emits `GameEvent`s. `FeedbackDirector` maps each to a sound and haptic and
respects the settings toggles. Handling food gives light ticks, at most one every 120 ms. Looping sounds are not tied to widgets. Audio failures are swallowed:
the game must be playable with no audio device.

### Day and night

`Skin` (`context.skin`) holds every colour that changes; `Palette` never does. Backgrounds and panels
are the same pictures recoloured while drawing, so there is no second set of art. Text without a colour
takes its panel's. Text on a light chip, the pizza board or a button must ask for `Palette.ink`.

### Required updates

`UpdateNotifier` checks at launch and on return. `UpdateGate` covers the app when the installed version is
older than `minVersion`, but never while a kitchen is open. The last rule is stored, so going offline does
not avoid it. A missing, broken or unreachable file never locks anyone out.

## 17. Testing strategy

| Level | What |
|---|---|
| Unit | Every domain service; clock injected through `tick` |
| Property | Inventory never negative, task completes once |
| Simulation | A simulated player completes all 100 days |
| Persistence | JSON round-trip of a mid-day session; restore; reward claimed once |
| Widget | Kitchen at 16:9, 19.5:9 and 4:3 with no overflow; gestures reach the engine |
| Guard | Domain has no Flutter imports; every referenced asset exists |

## 18. Asset dependency map

| Domain data | Asset family | Consumer |
|---|---|---|
| Ingredient | `ingredients/raw`, `prepared`, `cooked`, `bowls` | Stations, shelf, pizza painter, tickets |
| Customer | `characters/<id>_<mood>` | Customer area |
| Station | `equipment/*` | Workbench, oven |
| Screens | `background/*`, `ui/*` | All |

Details are in `docs/ASSETS.md`.

## 19. Landscape composition

Reference stage 1920 × 1080. `StageScaler` computes `u = min(w/1920, h/1080)` and gives
the child a logical stage of `w/u × h/u`, so it is always at least 1920 × 1080, with extra
width on phones and extra height on tablets. Nothing stretches.

```
┌───────────────────────── status bar: day, coins, customers, tasks ─────────────────────────┐
│ CUSTOMERS 20%     │ ASSEMBLY 43%                         │ PREPARATION 35%                  │
│ up to 4 guests    │ active ticket │ pizza board          │ ovens (always visible)           │
│ bubble, patience  │               │ assemble, cut, box   │ station strip with live progress │
│                   │               │                      │ workbench for chosen station     │
│                   ├──────────── prepared ingredient shelf ──────────────────────────────────┤
└───────────────────┴─────────────────────────────────────────────────────────────────────────┘
```

Station strip entries show each station's own progress at all times, so parallel work is
visible without leaving the screen. Safe-area insets pad the stage.

## 20. Data flow

```mermaid
flowchart LR
  Gesture --> Widget --> Notifier --> Controller --> Services --> Session
  Controller --> Events --> Feedback & FX
  Session --> View[GameView revision] --> Widget
  Session --> Save[(hive_ce)]
  JSON[(assets/data)] --> Catalog --> Controller
```

## Service responsibilities

| Service | Owns | Must not |
|---|---|---|
| `RestaurantGameController` | Command entry, tick order, day end | Contain recipe or scoring rules |
| `CustomerManager` | Arrivals, patience, departures | Touch pizzas |
| `OrderManager` | Tickets, active order, status | Score orders |
| `PizzaBuilderService` | Base, sauce, placements, undo, cuts | Touch ovens |
| `IngredientInventoryService` | Both ledgers, capacity | Know about tasks |
| `KitchenTaskManager` | Task status, time, completion | Know about ingredients |
| `PreparationService` | Generic step workflow | Hardcode an ingredient |
| `Dough/Cheese/Vegetable/SaucePreparationService` | Station-specific rules over `PreparationService` | Duplicate the workflow |
| `OvenManager` | Slots, queue, bake level | Judge quality |
| `RecipeMatcher` | Pizza against order | Give coins |
| `PizzaQualityEvaluator` | Coverage, spread, shape, bake quality | Compare with the order's toppings |
| `ServingService` | Boxing and owner check | Persist |
| `RewardManager` | Coins, tips, XP, stars | Write progress |
| `LevelManager` | Load and validate levels | Track progress |
| `ProgressManager` | Unlocks, upgrades, claims | Run gameplay |
| `SaveGameManager` | Local documents | Interpret them |
