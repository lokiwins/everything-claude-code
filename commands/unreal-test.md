---
description: Write Unreal Automation Tests for gameplay logic and run them headless on Windows with UnrealEditor-Cmd, then report and fix failures.
---

# Unreal Test

Write and run Unreal Engine Automation Tests for the current project.

## What This Command Does

1. Find the `.uproject` and the module the change belongs to
2. If asked to add tests, write them under `<Module>/Private/Tests/` with
   `IMPLEMENT_SIMPLE_AUTOMATION_TEST`, named `<Project>.<Area>.<Feature>.<Case>`
3. Build the editor target (as `/unreal-build` does)
4. Run tests headless:

   ```powershell
   & "$UE\Engine\Binaries\Win64\UnrealEditor-Cmd.exe" "<path>\<Project>.uproject" `
       -ExecCmds="Automation RunTests <Project>.<filter>; Quit" `
       -unattended -nullrhi -nosplash -nosound -log
   ```

5. Report passed and failed tests; for failures, show the assertion and fix the logic or the
   test when the test is wrong

## When to Use

- Adding gameplay logic that can be tested without a running world (damage, stats, inventory, save data)
- After fixing a gameplay bug, to add a regression test
- Before committing changes to tested systems

## Usage

```text
/unreal-test                       # run all <Project>. tests
/unreal-test Combat                # run tests under <Project>.Combat
/unreal-test add DamageMath        # write tests for a class, then run them
```

## Notes

- `-nullrhi` skips rendering; Functional Tests that need rendering must run without it.
- No coverage target: test the logic that is costly to get wrong (see `rules/unreal/testing.md`).
- See the `unreal-testing` skill for frameworks and patterns.
