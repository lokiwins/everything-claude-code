---
paths:
  - "**/Source/**/*.h"
  - "**/Source/**/*.cpp"
  - "**/Plugins/**/Source/**/*.h"
  - "**/Plugins/**/Source/**/*.cpp"
  - "**/*.Build.cs"
  - "**/*.uproject"
  - "**/*.uplugin"
---
# Unreal Engine Security

> This file overrides [common/security.md](../common/security.md) for code inside an Unreal
> Engine project. Where they disagree, this file wins.

## Overrides of the General Rules

- **The web checklist doesn't apply to game code.** SQL injection, XSS, CSRF and endpoint rate
  limiting only matter when the game talks to a web service. They are not a pre-commit gate
  for gameplay C++.
- **Secrets still never go in source.** Online-service product IDs, client secrets and keys
  stay in local, ignored config (for example `Config/Local*.ini` or environment variables),
  not in `DefaultEngine.ini` or in code.

## The Threat Model: A Host-Trusted PvE Co-op Game

One player hosts as a listen server and the others join. The host is authoritative, and every
joiner is untrusted. There's no anti-cheat server. The aim is to stop one player from
spoiling the session for the others, not to stop someone from cheating in their own game.

## What to Check

- **Validate every `Server` RPC on the host.** Treat its parameters as hostile: check fire
  rate, ammo, cooldowns, ranges, plausible origins and item ownership. Use `WithValidation`
  only for checks that should disconnect the client. Clamp or reject anything else quietly.
- **The host decides the outcome.** Damage, loot rolls, XP grants and inventory changes run
  on the host. Clients send intent, such as "use item 3", never results such as "I now have
  item X".
- **Saves can be tampered with.** A joiner's local save can be edited. On join, the host
  sanity-checks the incoming character (level and XP caps, item validity, stat ranges)
  against data assets, and rejects or clamps impossible values. Version every save format.
- **Filter chat.** Cap message length and rate on the host. Strip control and markup
  characters before showing a message. Never run chat text as a console command or format
  string.
- **Console and cheat commands** must be stripped from or gated in Shipping builds. Never
  expose `exec` functions that a client can trigger on the host.
- **Online services:** use platform authentication (Steam or EOS) for identity. Never trust
  a player name or ID that a client sends in an RPC.
- **Editor automation:** Unreal MCP and any editor-side servers listen on localhost only.
  Never bind them to other network interfaces.
