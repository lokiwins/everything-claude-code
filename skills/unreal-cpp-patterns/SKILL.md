---
name: unreal-cpp-patterns
description: Unreal Engine 5 C++ gameplay patterns - UObject lifetime and garbage collection, reflection macros, Actor/Component design, Gameplay Ability System, Enhanced Input, data assets, World Partition and Blueprint/C++ split. Use when writing or reviewing Unreal C++ gameplay code or deciding where game logic should live.
origin: ECC
---

# Unreal Engine 5 C++ Patterns

Patterns for gameplay code in Unreal Engine 5 projects, aimed at a co-op action RPG with
shooting and melee. The project pins **UE 5.9.x** (see the engine ADR). Confirm
version-specific APIs against the docs for the engine version in the `.uproject`.

## When to Use

- Writing or reviewing C++ under `Source/` in an Unreal project
- Deciding whether a feature belongs in C++, Blueprints or data assets
- Designing actors, components, subsystems or abilities
- Debugging crashes from dangling `UObject` pointers or missing `Super::` calls
- Setting up input, abilities, attributes, inventory or open-world streaming

## How It Works

### Core Principles

1. **C++ for systems, Blueprints for content.** Write reusable systems, base classes and
   performance-critical code in C++. Designers build specific weapons, enemies and quests as
   Blueprint subclasses and data assets.
2. **Composition over deep inheritance.** Put behavior in `UActorComponent`s (health,
   inventory, interaction) and attach them to actors.
3. **Data lives in assets.** Weapon stats, loot tables and ability tuning go in
   `UPrimaryDataAsset` subclasses or Data Tables, not hard-coded constants.
4. **The garbage collector only sees `UPROPERTY`s.** Every `UObject*` member is a
   `UPROPERTY()`.
5. **Server authority.** Gameplay state changes happen on the host; see `unreal-multiplayer`.

### Where Code Lives

| Need | Use |
|---|---|
| Game-wide service (save system, quest tracker) | `UGameInstanceSubsystem` |
| Per-world service (spawn manager, AI director) | `UWorldSubsystem` |
| Per-player persistent state (XP, inventory owner) | `APlayerState` |
| Rules of the match / session (host only) | `AGameModeBase` |
| State every client sees (time of day, world events) | `AGameStateBase` |
| Reusable actor behavior | `UActorComponent` / `USceneComponent` |
| Abilities, buffs, attributes | Gameplay Ability System |
| Static tuning data | `UPrimaryDataAsset`, Data Tables |

### Actor and Component Skeleton

```cpp
// HealthComponent.h
#pragma once

#include "CoreMinimal.h"
#include "Components/ActorComponent.h"
#include "HealthComponent.generated.h"

DECLARE_DYNAMIC_MULTICAST_DELEGATE_TwoParams(FOnHealthChanged, float, NewHealth, float, Delta);

UCLASS(ClassGroup = (Game), meta = (BlueprintSpawnableComponent))
class MYGAME_API UHealthComponent : public UActorComponent
{
    GENERATED_BODY()

public:
    UHealthComponent();

    UFUNCTION(BlueprintCallable, Category = "Health")
    void ApplyDamage(float Amount);

    UPROPERTY(BlueprintAssignable, Category = "Health")
    FOnHealthChanged OnHealthChanged;

protected:
    UPROPERTY(EditDefaultsOnly, Category = "Health", meta = (ClampMin = "1"))
    float MaxHealth = 100.f;

    UPROPERTY(VisibleInstanceOnly, Category = "Health")
    float CurrentHealth = 0.f;

    virtual void BeginPlay() override;
};
```

```cpp
// HealthComponent.cpp
#include "HealthComponent.h"

UHealthComponent::UHealthComponent()
{
    PrimaryComponentTick.bCanEverTick = false;
}

void UHealthComponent::BeginPlay()
{
    Super::BeginPlay();
    CurrentHealth = MaxHealth;
}

void UHealthComponent::ApplyDamage(float Amount)
{
    if (Amount <= 0.f || CurrentHealth <= 0.f)
    {
        return;
    }
    const float OldHealth = CurrentHealth;
    CurrentHealth = FMath::Clamp(CurrentHealth - Amount, 0.f, MaxHealth);
    OnHealthChanged.Broadcast(CurrentHealth, CurrentHealth - OldHealth);
}
```

### Pointer Types

| Situation | Type |
|---|---|
| Owning reference to a `UObject` member | `UPROPERTY() TObjectPtr<UType>` |
| Non-owning reference that may be destroyed | `TWeakObjectPtr<UType>` |
| Asset that should load on demand | `TSoftObjectPtr<UType>` / `TSoftClassPtr<UType>` |
| Class to spawn, chosen in the editor | `UPROPERTY(EditDefaultsOnly) TSubclassOf<AType>` |
| Non-`UObject` heap data | `TUniquePtr<>` / `TSharedPtr<>` |

### Gameplay Ability System (GAS)

For an action RPG with many abilities, buffs and stats, GAS is usually worth its setup cost:

- `UAbilitySystemComponent` on the `APlayerState` for players (survives pawn death and
  respawn), and on the pawn itself for AI enemies.
- `UAttributeSet` subclasses for Health, Stamina, Damage and similar stats.
- `UGameplayAbility` subclasses for actions (fire weapon, dodge, cast).
- `UGameplayEffect` assets for damage, buffs, cooldowns and costs.
- Gameplay Tags for state (`State.Dead`, `Ability.Weapon.Fire`) instead of booleans.
- GAS has built-in client prediction for abilities, which matters for responsive shooting.

### Input

Use Enhanced Input: `UInputAction` assets per action, `UInputMappingContext` per mode
(on foot, vehicle, menu). Bind in `SetupPlayerInputComponent` and add mapping contexts
from the local player subsystem. Swap contexts instead of checking mode flags.

### Framework Defaults (UE 5.9)

These are the defaults until an ADR says otherwise. Check status against Epic's docs for the
pinned engine version before you depend on anything marked Experimental.

| Need | Default | Notes |
|------|---------|-------|
| Abilities, stats, talents | GAS | Talents grant abilities or apply `UGameplayEffect`s |
| Character movement | `UCharacterMovementComponent` | Mover is Experimental. Adopt it only through an ADR |
| Replication | Classic replication | Iris is Experimental and opt-in in 5.9. It needs an ADR and a soak test |
| Enemy AI | StateTree | Use Smart Objects for world interactions |
| Menus, HUD, inventory, talents UI | Common UI | Beta in 5.9 but widely shipped. Re-test the UI at each hotfix |
| Modular content | Game Feature plugins | Weapons, enemy sets and modes ship as features |
| Reference architecture | Lyra sample | Read it for patterns. Don't fork it wholesale |

**Data-driven by default:** items, talents, XP curves and loot tables live in
`UPrimaryDataAsset`s, DataTables and curve assets keyed by GameplayTags. Code reads tuning
values and never hardcodes them. Load them through the Asset Manager with soft references.

### Open World

- World Partition for streaming, with Data Layers for world states and HLODs for distance.
- One File Per Actor (default with World Partition) keeps level edits mergeable in source
  control.
- Level Instances / Packed Level Actors for reusable building blocks (camps, villages).
- Use soft references from world actors to large assets so streaming stays cheap.

## Examples

### Spawning a Weapon From a Data Asset

```cpp
UPROPERTY(EditDefaultsOnly, Category = "Weapon")
TSubclassOf<AWeaponBase> DefaultWeaponClass;

void AGameCharacter::EquipDefaultWeapon()
{
    if (!HasAuthority() || !DefaultWeaponClass)
    {
        return;
    }
    FActorSpawnParameters Params;
    Params.Owner = this;
    Params.Instigator = this;
    CurrentWeapon = GetWorld()->SpawnActor<AWeaponBase>(DefaultWeaponClass, GetActorTransform(), Params);
    CurrentWeapon->AttachToComponent(GetMesh(), FAttachmentTransformRules::SnapToTargetNotIncludingScale, TEXT("hand_r"));
}
```

### Anti-Patterns

| Avoid | Do instead |
|---|---|
| `UObject*` member without `UPROPERTY()` | `UPROPERTY() TObjectPtr<>` |
| Logic in `Tick` that could be an event | Timers, delegates, ability tasks |
| Hard `UPROPERTY` refs to big assets on common actors | `TSoftObjectPtr` and async loading |
| `GetAllActorsOfClass` every frame | Register with a subsystem on `BeginPlay` |
| Casting to concrete Blueprint classes from C++ | Interfaces or C++ base classes |
| Game rules in the `PlayerController` | `GameMode`, components, abilities |

## Related Skills

- `unreal-multiplayer` - replication and co-op sessions
- `unreal-windows-build` - building, packaging and source control on Windows
- `unreal-testing` - Automation and Functional tests
- `unreal-editor-mcp` - driving the editor from an agent: assets, PIE, tests
- `cpp-coding-standards` - general C++ guidance; Unreal rules override it inside a project
