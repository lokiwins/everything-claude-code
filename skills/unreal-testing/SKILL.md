---
name: unreal-testing
description: Testing Unreal Engine 5 C++ projects on Windows - Automation Tests for gameplay logic, Functional Tests in test maps, Gauntlet for multi-process multiplayer runs, running tests headless from PowerShell, and keeping game logic testable. Use when writing or running tests for an Unreal project, or adding regression tests for gameplay bugs.
origin: ECC
---

# Testing Unreal Engine 5 Projects

## When to Use

- Writing tests for damage, stats, inventory, loot, quests or save data
- Adding a regression test after fixing a gameplay bug
- Running tests headless from the command line or a build script
- Testing in-world behavior (spawning, triggers, AI reaching a point)
- Automating multiplayer checks across a host and clients

## How It Works

### Pick the Right Test Type

| What you are testing | Framework |
|---|---|
| Pure logic in `F` structs, `UObject`s, subsystems | Automation Test (`IMPLEMENT_SIMPLE_AUTOMATION_TEST`) |
| Many inputs through the same logic | Complex Automation Test (`IMPLEMENT_COMPLEX_AUTOMATION_TEST`) |
| Behavior inside a level | Functional Test actors (`AFunctionalTest`) in a test map |
| Host plus clients in separate processes | Gauntlet |

Newer engine versions also include CQTest, a more readable wrapper over Automation Tests.
Use it if your engine version ships it; the concepts below still apply.

### Where Tests Live

Put tests in the module they test, under `Private/Tests/`, and compile them only when
automation tests are enabled:

```cpp
#if WITH_DEV_AUTOMATION_TESTS
// tests here
#endif
```

Name tests with a dotted path so they can be filtered as a group, for example
`MyGame.Combat.Damage.ArmorReducesDamage`.

### Keep Logic Testable

Tests are cheap when logic does not need a running world. Put rules in plain functions or
structs, and have actors call them:

```cpp
// DamageMath.h
struct MYGAME_API FDamageMath
{
    static float ApplyArmor(float RawDamage, float Armor);
};
```

## Examples

### Simple Automation Test

```cpp
// Private/Tests/DamageMathTests.cpp
#include "Misc/AutomationTest.h"
#include "Combat/DamageMath.h"

#if WITH_DEV_AUTOMATION_TESTS

IMPLEMENT_SIMPLE_AUTOMATION_TEST(
    FDamageArmorReducesDamageTest,
    "MyGame.Combat.Damage.ArmorReducesDamage",
    EAutomationTestFlags::EditorContext | EAutomationTestFlags::EngineFilter)

bool FDamageArmorReducesDamageTest::RunTest(const FString& Parameters)
{
    // Arrange
    const float RawDamage = 100.f;
    const float Armor = 50.f;

    // Act
    const float Result = FDamageMath::ApplyArmor(RawDamage, Armor);

    // Assert
    TestTrue(TEXT("Armor reduces damage"), Result < RawDamage);
    TestTrue(TEXT("Damage never goes negative"), Result >= 0.f);
    return true;
}

#endif
```

The exact `EAutomationTestFlags` names have changed between engine versions. If these do not
compile, copy the flags from an engine test in your installed version.

### Running Tests

In the editor: **Tools > Session Frontend > Automation**, filter by `MyGame.`, run.

Headless from PowerShell:

```powershell
$UE   = "C:\Program Files\Epic Games\UE_5.9"
$Proj = "D:\Projects\MyGame\MyGame.uproject"

& "$UE\Engine\Binaries\Win64\UnrealEditor-Cmd.exe" "$Proj" `
    -ExecCmds="Automation RunTests MyGame.; Quit" `
    -unattended -nullrhi -nosplash -nosound -log `
    -ReportExportPath="D:\Builds\TestReports"
```

- `-nullrhi` runs without a GPU, which suits logic tests and build machines.
- Functional tests that render need a real RHI; drop `-nullrhi` for those.
- A non-zero exit code or failures in the report mean the run failed.

### Functional Tests

1. Create a map under `Content/Tests/`.
2. Place an `AFunctionalTest` actor (or a Blueprint subclass) and script the scenario:
   spawn, wait, check, then call `FinishTest` with a result.
3. These run from the same Automation window, under the map's name.

### Multiplayer Testing

- Manual: Play In Editor with 2-4 players as **Listen Server**, with network emulation on.
- Automated: Gauntlet launches a host and clients as separate processes from a packaged or
  editor build and runs scripted checks. Set it up once replication-heavy features exist.

### Two-Client Replication Smoke Test

Most listen-server bugs hide here. Run it for any change to inventory, loot or XP:

1. PIE with 2 players, Net Mode **Play As Listen Server**. Turn on network emulation with
   the "Average" or "Bad" profile.
2. From the **client** window: pick up loot, equip it, drop it, use a consumable.
3. Kill an enemy as the client. Both windows must show the same XP and level.
4. Have the client leave and rejoin. Its inventory and XP must survive, from its own save.
5. Watch the log for `LogNet` warnings and for ensure or check failures.

Automate steps 2 to 4 as a Functional Test in a test map when they stabilize. Unreal MCP can
start PIE and run the automation tests for an agent (see `unreal-editor-mcp`).

## Related Skills

- `unreal-cpp-patterns` - structuring code so it can be tested
- `unreal-multiplayer` - what to verify in networked tests
- `unreal-windows-build` - building before running tests
- `unreal-editor-mcp` - running tests and PIE from an agent
