---
name: unreal-multiplayer
description: Unreal Engine 5 co-op multiplayer with a player-hosted listen server - authority, property replication, RPCs, client prediction for shooting, relevancy and bandwidth, and sessions with NAT traversal through Epic Online Services or Steam. Use when writing networked gameplay, debugging desync or replication bugs, or setting up hosting and joining.
origin: ECC
---

# Unreal Engine 5 Co-op Multiplayer (Listen Server)

Co-op where one player hosts and the others join, with no dedicated servers. In Unreal this
is the **listen server** model: the host's game is both the server and a client.

## When to Use

- Adding any gameplay that other players must see
- Writing replicated properties, RPCs or `OnRep` handlers
- Implementing networked shooting, damage, loot or interaction
- Setting up host / join / invite flow with EOS or Steam
- Debugging "works for host, broken for clients" bugs

## How It Works

### Mental Model

- The **host is the authority.** It runs the real simulation. Clients send requests and
  display replicated results.
- `HasAuthority()` is true on the host for host-spawned actors.
- `GetNetMode()` returns `NM_ListenServer` on the host, `NM_Client` on joined players,
  `NM_Standalone` offline.
- `IsLocallyControlled()` tells you whether this pawn belongs to the player at this
  machine. On the host, the host's own pawn is both authority and locally controlled.

### Which Class Exists Where

| Class | Host | Owning client | Other clients |
|---|---|---|---|
| `AGameMode` | yes | no | no |
| `AGameState` | yes | yes | yes |
| `APlayerController` | all | own only | no |
| `APlayerState` | all | all | all |
| `APawn` / `ACharacter` | all | all (relevant) | all (relevant) |
| HUD / widgets | local only | local only | local only |

### Property Replication

```cpp
// Header
UPROPERTY(ReplicatedUsing = OnRep_Health)
float Health = 100.f;

UFUNCTION()
void OnRep_Health(float OldHealth);

virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const override;
```

```cpp
// Source
#include "Net/UnrealNetwork.h"

AEnemy::AEnemy()
{
    bReplicates = true;
}

void AEnemy::GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const
{
    Super::GetLifetimeReplicatedProps(OutLifetimeProps);
    DOREPLIFETIME(AEnemy, Health);
}

void AEnemy::SetHealth(float NewHealth)
{
    check(HasAuthority());
    const float OldHealth = Health;
    Health = NewHealth;
    // OnRep does not fire on the host in C++; call it so the host's view updates too.
    OnRep_Health(OldHealth);
}
```

Listen-server rule: **`OnRep` functions do not run on the host automatically in C++.** Call
them yourself after changing the value on the host, or the host player misses the update.

Use `DOREPLIFETIME_CONDITION` (`COND_OwnerOnly`, `COND_SkipOwner`, `COND_InitialOnly`) to
avoid sending data nobody needs, for example ammo counts only to the owner.

### RPCs

| Type | Runs on | Use for |
|---|---|---|
| `UFUNCTION(Server, Reliable)` | Host | Requests from the owning client (fire, interact, use item) |
| `UFUNCTION(Client, Reliable)` | Owning client | Owner-only feedback (hit marker, UI prompt) |
| `UFUNCTION(NetMulticast, Unreliable)` | Everyone | Cosmetic effects (muzzle flash, impact sound) |

- Server RPCs only work on actors the client owns: its `PlayerController`, `PlayerState`,
  possessed pawn, or actors whose owner chain leads to its connection.
- Add `WithValidation` to Server RPCs that change gameplay state, and reject bad input in
  `_Validate`. In co-op this is less about cheating and more about the host not crashing on
  a bad or stale request.
- Never send a Reliable RPC every frame. Reliable floods can disconnect players.
- State that late joiners must see belongs in replicated properties, not multicast RPCs.

### Networked Shooting

1. Owning client fires: plays effects and the local hit trace immediately for feel.
2. Client sends `ServerFire(Origin, Direction, Timestamp)`.
3. Host validates (fire rate, ammo, plausible origin), runs the authoritative trace and
   applies damage.
4. Host replicates results: health through properties, cosmetics through an unreliable
   multicast that skips the shooter, who already played them.

For projectiles, the host spawns the replicated projectile. The owner may show a cosmetic
copy immediately and hide it when the real one arrives. Gameplay Ability System abilities
have prediction built in and are a good fit for weapons and skills.

### Bandwidth and Host Cost

The host machine pays the server cost on top of rendering its own game. In an open world:

- Tune `NetCullDistanceSquared` and `NetUpdateFrequency` per actor class.
- Use net dormancy for actors that rarely change (chests, doors, loot on the ground).
- Do not replicate what clients can derive locally (cosmetic animation state, ambient life).
- `UCharacterMovementComponent` already predicts and corrects movement; build on it rather
  than replicating transforms by hand. It is the default until an ADR says otherwise:
  Mover is still Experimental (and its network format changed in 5.9), and Iris replication
  needs an ADR and a soak test before it is turned on.
- Every player in a session must run the same build and engine version.
- Profile with Network Insights and `stat net`.

### Sessions and Connecting Players

Players behind home routers cannot simply connect to each other's IP. Use an online service
that handles discovery, NAT traversal and relays:

- **Epic Online Services (EOS):** free, cross-store. Create a product in the EOS Developer
  Portal, enable the EOS online plugin, and use its P2P sockets. EOS relays traffic when a
  direct connection fails.
- **Steam:** if shipping on Steam, the Steam online subsystem with Steam Sockets gives
  invites, friends and relay through Steam's network.
- Flow: host creates a session, friends find it or accept an invite, join the session, then
  `ClientTravel` to the host.
- Whether to use the newer Online Services plugins or the classic Online Subsystem is
  decided in the online-platform ADR, together with Steam vs EOS. Epic is moving between
  them and the APIs differ.
- Prove the relay fallback in a **packaged** build early. NAT behavior in PIE says nothing.

### Host Leaving

Unreal has no built-in host migration. When the host quits, everyone disconnects. Design
for it: checkpoint each joiner's progress during the session (on level-up, loot pickup and
leave), return clients to the menu cleanly, and let them rejoin or host from their own save.

## Examples

### Testing in the Editor

- Play settings: set Number of Players to 2-4 and Net Mode to **Play As Listen Server**.
- Enable network emulation (latency and packet loss) in the advanced play settings, since
  bugs hide on zero-latency localhost.
- Test from the client windows, not only the host window: most bugs only show there.
- Run packaged builds on two PCs before trusting a feature.

### Common Bugs

| Symptom | Likely cause |
|---|---|
| Works on host, not on clients | Logic only ran on authority, or the value is not replicated |
| Works on clients, host never updates | `OnRep` not called manually on the host |
| Server RPC silently does nothing | Actor not owned by the calling client's connection |
| Late joiners see the wrong state | State sent by multicast RPC instead of a replicated property |
| Effects play twice for the shooter | Multicast did not skip the locally predicted owner |

## Related Skills

- `unreal-cpp-patterns` - gameplay architecture and GAS
- `unreal-testing` - two-client replication smoke test and Gauntlet
- `unreal-windows-build` - packaging builds to test on multiple PCs
