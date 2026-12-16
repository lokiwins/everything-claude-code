---
paths:
  - "**/Source/**/*.h"
  - "**/Source/**/*.cpp"
  - "**/Plugins/**/Source/**/*.h"
  - "**/Plugins/**/Source/**/*.cpp"
  - "**/*.Build.cs"
  - "**/*.Target.cs"
---
# Unreal Engine Code Review

> This file overrides [common/code-review.md](../common/code-review.md) for code inside an
> Unreal Engine project. Where they disagree, this file wins.

## Overrides of the General Rules

- **Use the `unreal-reviewer` agent** (`/unreal-review`) for C++ under `Source/` or
  `Plugins/`, not the generic `code-reviewer`. Add `security-reviewer` only for code that
  touches online services, saves or chat.
- **There's no 80% coverage gate.** Check the tests named under "What Must Have Tests" in
  [testing.md](testing.md) instead.
- **Don't apply the web security checklist.** Use [security.md](security.md) instead.
- **Size limits are a guide, not a hard rule.** Generated code, `UCLASS` boilerplate and
  replication setup make Unreal files longer. Flag a file only when it mixes responsibilities.
- **Allow in-place mutation.** Components and actors change their own state by design.

## What a Review Must Check

1. **It builds.** The editor target compiles (`/unreal-build`) and UHT reports no errors.
2. **GC safety.** `UObject` pointers are tracked through `UPROPERTY()`, `TObjectPtr` or
   `TWeakObjectPtr`. There are no raw `UObject*` members.
3. **Authority.** State changes run on the host, and every `Server` RPC validates its inputs.
4. **Replication.** State late joiners need is replicated, not sent by multicast. Each
   `OnRep` is called on the host when the host changes the value.
5. **Tuning stays in data.** Numbers live in DataAssets, DataTables or curves keyed by
   GameplayTags, not in code.
6. **Performance.** No unneeded `Tick`, no synchronous loads of large assets during
   gameplay, and net update rates are set per class.
7. **Blueprint API stability.** Renamed or removed `BlueprintCallable` and `UPROPERTY`
   members get core redirects.
