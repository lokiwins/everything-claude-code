---
name: game-design-doc
description: Write and maintain game design documents and per-feature specs - pillars, core loop, systems, progression, combat and shooting feel, co-op rules, content scope and open questions - in a form that feeds /plan and implementation. Use when defining a new game, designing a feature or system before building it, or turning a vague idea into a buildable spec.
origin: ECC
---

# Game Design Docs and Feature Specs

## When to Use

- Starting the game: writing the top-level design document
- Designing a system (combat, inventory, crafting, quests, progression, co-op) before code
- A feature idea is vague and needs to become something buildable
- Checking a feature against the game's pillars before committing to it

## How It Works

### Two Levels of Document

1. **Game design document (GDD):** one living file, `docs/design/GDD.md`. Short. Describes what
   the game is and why. Changes rarely.
2. **Feature specs:** one file per system in `docs/design/features/`. Describes exactly what
   to build. Feeds `/plan`.

Keep both in the game repository next to the code, so specs and code change together.

### GDD Template

```markdown
# <Game title> - Game Design Document

## Pitch
One or two sentences a player would understand.

## Pillars
3-4 statements every feature must support. Example: "Every fight is better with a friend."

## Player Fantasy
What the player gets to feel and be.

## Core Loop
Moment to moment (seconds), session (minutes), progression (hours).

## Co-op Model
Player count, host and join flow, what is shared versus per-player (loot, quests, progress),
what happens when the host leaves.

## Systems Overview
One line per system, linking to its feature spec.

## Scope
What is in the first playable, in early access, and explicitly out of scope.

## Open Questions
```

### Feature Spec Template

```markdown
# Feature: <name>

## Goal
Which pillar it serves and what the player should feel.

## Player-Facing Behavior
What the player sees and does, step by step.

## Rules
Exact numbers and conditions: damage formulas, cooldowns, drop rates, limits. Mark tuning
values that belong in data assets.

## Co-op Behavior
Who has authority, what replicates, what each player sees, edge cases (late join, host
leaves, two players interact at once).

## Data
Data assets, tables and save data this feature needs.

## Dependencies
Other systems this needs first.

## Acceptance Criteria
Testable statements. These become Automation or Functional tests where possible.

## Out of Scope

## Open Questions
```

### Workflow

1. Write or update the feature spec.
2. Check it against the pillars. Cut or change features that serve none of them.
3. Fill in co-op behavior. Most bugs in co-op games come from cases nobody specified.
4. Run `/plan` with the spec to break it into implementation steps.
5. Turn acceptance criteria into tests (see `unreal-testing`).
6. After playtesting, update the spec with the tuned values and decisions.

### Writing Good Rules

- Use numbers, not adjectives: "reload takes 2.1 s, cancelled by sprinting", not "fast reload".
- Separate rules from tuning: rules go in the spec, values go in data assets and the spec
  links to them.
- Write the failure and edge cases: empty magazine, full inventory, target dies mid-ability.

## Examples

### Co-op Section for a Loot Feature

```markdown
## Co-op Behavior
- Loot drops are per-player instanced: each player sees and picks up their own drops.
- The host spawns all drops and replicates each one only to its owning player (COND_OwnerOnly).
- Quest items drop once and are shared: any player picking one up completes it for the group.
- A player who joins mid-session sees no previous drops.
- If the host leaves, unpicked drops are lost; picked-up items are already in each player's save.
```

## Related Skills

- `product-lens` - pressure-testing whether a feature is worth building
- `plan` command - turning a spec into implementation steps
- `unreal-multiplayer` - implementing the co-op behavior a spec defines
- `architecture-decision-records` - recording technical decisions behind a design
