---
paths:
  - "**/Source/**/*.h"
  - "**/Source/**/*.cpp"
  - "**/Plugins/**/Source/**/*.h"
  - "**/Plugins/**/Source/**/*.cpp"
  - "**/*.Build.cs"
  - "**/*.Target.cs"
  - "**/*.uproject"
  - "**/*.uplugin"
---
# Unreal Engine C++ Coding Style

> This file overrides [cpp/coding-style.md](../cpp/coding-style.md) and parts of
> [common/coding-style.md](../common/coding-style.md) for code inside an Unreal
> Engine project. Where they disagree, this file wins.

## Why Unreal Is Different

Unreal C++ runs inside an engine with its own object model, garbage collector,
reflection system and container library. Standard-library and Core Guidelines
advice that is right for plain C++ is often wrong here.

## Overrides of the General Rules

| General rule | In Unreal code |
|---|---|
| Prefer `std::unique_ptr` / `std::shared_ptr` | Never for `UObject`s. Use `UPROPERTY() TObjectPtr<>` for owning refs, `TWeakObjectPtr<>` for non-owning, `TSoftObjectPtr<>` for lazy asset refs. `TUniquePtr` / `TSharedPtr` only for non-`UObject` types |
| Use `std::vector`, `std::string`, `std::map` | Use `TArray`, `FString` / `FName` / `FText`, `TMap`, `TSet` |
| Immutability everywhere | Game state is mutable by design (per-frame updates, replicated properties). Keep functions `const` where possible and avoid hidden side effects, but do not fight the engine |
| Exceptions for errors | Unreal builds with exceptions disabled. Use `check()` for invariants, `ensure()` for recoverable bugs, return values or `TOptional` for expected failures |
| `std::cout` / `printf` logging | `UE_LOG` with a declared log category |
| Free naming conventions | Epic's naming conventions are mandatory, because reflection and Blueprints depend on them |

## Naming (Epic Conventions)

- `U` prefix: classes derived from `UObject` (`UInventoryComponent`)
- `A` prefix: classes derived from `AActor` (`AWeaponPickup`)
- `F` prefix: structs and non-`UObject` classes (`FDamageEvent`)
- `E` prefix: enums, preferably `enum class` with `UENUM()` (`EWeaponSlot`)
- `I` prefix: interfaces (`IInteractable`), with a matching `U` class from `UINTERFACE()`
- `T` prefix: templates (`TStatModifier<T>`)
- `b` prefix: booleans (`bIsReloading`)
- PascalCase for types, functions, variables and parameters

## Reflection and Headers

- Every reflected type needs `UCLASS()` / `USTRUCT()` / `UENUM()` and `GENERATED_BODY()`.
- `#include "MyType.generated.h"` must be the last include in the header.
- Follow Include-What-You-Use: include what a file uses, forward-declare in headers where you can.
- Every `UObject*` member must be a `UPROPERTY()`. A raw `UObject*` member that is not a
  `UPROPERTY` is invisible to the garbage collector and will dangle.
- Expose to Blueprints deliberately: `BlueprintCallable`, `BlueprintReadOnly`,
  `BlueprintImplementableEvent`, `BlueprintNativeEvent`. Do not mark everything `EditAnywhere`.
- Renaming a `UPROPERTY`, `UFUNCTION` or class breaks saved assets and Blueprints. Add a
  `CoreRedirects` entry in `DefaultEngine.ini` when you rename.

## Object Lifetime

- Create components with `CreateDefaultSubobject<>()` in the constructor only.
- Create objects at runtime with `NewObject<>()` and actors with `GetWorld()->SpawnActor<>()`.
- Never `new` / `delete` a `UObject`.
- Call `Super::` in every overridden lifecycle function (`BeginPlay`, `EndPlay`, `Tick`,
  `GetLifetimeReplicatedProps`, `PostInitializeComponents`).
- Check `IsValid()` before using a pointer that may have been destroyed.

## Performance Defaults

- Set `PrimaryActorTick.bCanEverTick = false` unless the actor needs to tick. Prefer timers,
  events and delegates over `Tick`.
- Prefer soft references (`TSoftObjectPtr`, `TSoftClassPtr`) for large assets, so loading one
  Blueprint does not pull in half the game.
- Profile with Unreal Insights before optimizing.

## Code Quality Checklist

- [ ] Naming follows Epic conventions
- [ ] Every `UObject*` member is a `UPROPERTY()`
- [ ] Every lifecycle override calls `Super::`
- [ ] `Tick` disabled unless needed
- [ ] No standard-library containers or smart pointers holding `UObject`s
- [ ] Renamed reflected members have `CoreRedirects`
