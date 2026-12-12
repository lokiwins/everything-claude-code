---
description: Review changed Unreal Engine C++ for garbage-collection safety, lifecycle bugs, listen-server replication and RPC correctness, performance and Blueprint API stability. Invokes the unreal-reviewer agent.
---

# Unreal Code Review

Review the current Unreal C++ changes with the **unreal-reviewer** agent.

## What This Command Does

1. Find changed `.h`, `.cpp`, `.Build.cs`, `.Target.cs`, `.uproject` and `.uplugin` files with `git diff`
2. Invoke **unreal-reviewer** on those files
3. Report findings by severity: CRITICAL (GC safety, authority, RPC ownership), HIGH (listen-server
   correctness, performance), MEDIUM (API stability, conventions)
4. Give a verdict: Approve, Warning or Block

## When to Use

- After writing or changing gameplay C++
- Before committing or opening a pull request
- After adding replicated properties or RPCs

## Usage

```text
/unreal-review            # uncommitted changes
/unreal-review main       # changes since main
```

## Notes

- Blueprints and other `.uasset` files are binary and are not reviewed; review their C++ base classes.
- See the `unreal-cpp-patterns` and `unreal-multiplayer` skills for the conventions checked.
