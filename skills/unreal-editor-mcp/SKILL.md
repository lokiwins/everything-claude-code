---
name: unreal-editor-mcp
description: Drive the Unreal Editor from an AI agent through Epic's Unreal MCP server and the editor Python API - connect Claude Code, run automation tests and PIE, inspect and create assets, and keep the server locked to localhost. Use when an agent needs to see or change editor state, verify a C++ change in the editor, or automate editor work on the Windows host.
origin: ECC
---

# Unreal Editor MCP

Epic ships an MCP server inside the Unreal Editor. With it, an agent can work with the editor
instead of only editing text files. It can check that a change works in PIE, run tests, and
create or inspect assets.

## When to Use

- After a C++ change builds: open the test map, run automation tests or a PIE session, and
  read the log.
- To create or adjust assets that are tedious to do by hand: data assets, Blueprint
  defaults, widgets, materials, PCG graphs.
- To inspect the editor's state: what's in a level, an asset's properties, profiling data.
- Not for C++ edits. Edit source files directly, then build with `/unreal-build`.

## How It Works

### Status and Version

- Unreal MCP arrived in UE 5.8. From **5.9** it starts automatically with the editor. It is
  still **Experimental**, so expect its tool names and behavior to change between hotfixes.
- Unreal Assistant (formerly Epic Developer Assistant) can connect Claude Code, Codex,
  Cursor or OpenCode to the editor.
- Default endpoint: `http://127.0.0.1:8000/mcp`, over Streamable HTTP or SSE. It doesn't
  support stdio. Change the port and path in Editor Preferences, or pass
  `-ModelContextProtocolPort=<port>` when you launch the editor. The plugin ID is
  `ModelContextProtocol`.
- To turn off auto-start: Editor Preferences > Agentic Workflows > Model Context Protocol >
  **Auto Start Server**. Start it by hand with `ModelContextProtocol.StartServer`.
  `-ModelContextProtocolStartServer` forces it on.
  Docs: <https://dev.epicgames.com/documentation/en-us/unreal-engine/unreal-mcp-in-unreal-editor>

### Connecting Claude Code (Windows host)

1. Open the project in the editor. The server only exists while the editor runs.
2. Have the editor write the project's `.mcp.json` if it offers to. Otherwise add the server
   with the endpoint from the docs:

   ```powershell
   claude mcp add --transport http unreal http://127.0.0.1:8000/mcp
   ```

3. Allowlist only Epic's server. Don't add community Unreal MCP servers next to it.

### Security

- The server has **no authentication**, only an Origin allow-list. Keep
  `[HTTPServer.Listeners] DefaultBindAddress` at `127.0.0.1`, and never set it to `any` or a
  LAN address.
- To give the Linux agent access, open a reverse SSH tunnel from Windows so the port stays on
  loopback at both ends:

  ```powershell
  ssh -N -R 127.0.0.1:8000:127.0.0.1:8000 ueagent@<linux-host>
  ```

- Never commit a `.mcp.json` that holds tokens or machine-specific paths. Commit a template
  and keep the real file ignored.
- The server runs calls one at a time on the game thread. Don't run several agents against
  one editor in parallel.

### Agent Loop on the Windows Host

1. Plan, then edit the C++.
2. `/unreal-build`. Fix compile and UHT errors until the build is clean.
3. Through MCP: run the relevant automation tests and read the results.
4. Through MCP: open the test map and run a PIE session. For replicated features, use the
   two-client smoke test from `unreal-testing`.
5. `/unreal-review`, then commit.

### Python Fallback

If an MCP tool is missing or broken, the editor's Python API (expanded in 5.9) can do the
same job. Run a script inside the open editor with the `py` console command. Headless, pass
`-ExecutePythonScript=<file>` to `UnrealEditor-Cmd.exe`. Keep these scripts in the repo
under `Scripts/Editor/` so the work can be repeated.

## Examples

- "Run the `MyGame.Inventory` automation tests and summarize failures." The agent calls the
  MCP test tool, reads the report and fixes the C++.
- "Create item data assets for these 10 rows of the loot table." The agent creates the
  `UPrimaryDataAsset` instances through MCP, then checks them in the Asset Manager.

## Related Skills

- `unreal-testing` - automation, functional and two-client tests
- `unreal-windows-build` - building before using the editor
- `unreal-cpp-patterns` - where code and data should live
