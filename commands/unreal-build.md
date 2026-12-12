---
description: Build the Unreal Engine editor target on Windows and fix compile, link and reflection errors incrementally. Invokes the unreal-build-resolver agent.
---

# Unreal Build and Fix

Build the current Unreal project's editor target and fix errors with minimal changes.

## What This Command Does

1. Find the `.uproject` in the current directory or its parents, and the engine version it uses
2. Build `<Project>Editor Win64 Development` with `Build.bat`
3. If the build fails, invoke the **unreal-build-resolver** agent to fix errors one at a time
4. Rebuild after each fix until the build passes
5. Report what was fixed and the final result

## When to Use

- After C++ changes, before opening the editor
- When Live Coding fails or the editor will not open after a code change
- When the build fails with UBT, MSVC, linker or generated-header errors

## Usage

```text
/unreal-build
/unreal-build package   # also run RunUAT BuildCookRun for a Win64 Development package
```

## Notes

- Close the editor first if the build reports locked DLLs.
- Toolchain errors (missing MSVC or Windows SDK) are reported, not fixed: they need Visual Studio Installer.
- See the `unreal-windows-build` skill for commands and setup.
