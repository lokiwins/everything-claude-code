---
paths:
  - "**/Source/**/*.h"
  - "**/Source/**/*.cpp"
  - "**/Plugins/**/Source/**/*.h"
  - "**/Plugins/**/Source/**/*.cpp"
---
# Unreal Engine Testing

> This file overrides [common/testing.md](../common/testing.md) and
> [cpp/testing.md](../cpp/testing.md) for code inside an Unreal Engine project.

## Overrides of the General Rules

- **No 80% coverage target.** Much of a game lives in Blueprints, assets and tuning data,
  so line coverage of C++ is not a meaningful measure. Test the logic that is costly to get
  wrong instead.
- **TDD is encouraged, not mandatory.** Use it for pure logic (damage math, inventory,
  stat modifiers, save data, quest state). Gameplay feel, animation and level work are
  iterated in the editor.
- **Use Unreal's test frameworks, not GoogleTest.** Automation Tests for C++ logic,
  Functional Tests for in-world behavior, and Gauntlet for multi-process multiplayer runs.

## What Must Have Tests

- Damage, stats and ability math
- Inventory, crafting, loot and economy rules
- Save and load (including loading saves from older versions)
- Replication-critical logic: anything the host validates for a client
- Bug fixes: add a regression test when the bug was in testable logic

## Keep Logic Testable

Put rules in plain `F` structs, `UObject`s or subsystems that do not need a running world.
Actors and components should forward input and display state, and call into that logic.

See the `unreal-testing` skill for framework usage and commands.
