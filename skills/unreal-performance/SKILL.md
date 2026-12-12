---
name: unreal-performance
description: Profiling and optimizing Unreal Engine 5 games on Windows - Unreal Insights, stat commands, frame and memory budgets, game-thread vs render-thread vs GPU bottlenecks, Nanite, Lumen, World Partition streaming, scalability settings and listen-server host cost. Use when a build stutters, frame rate drops, memory grows, streaming hitches, or before setting performance budgets for an open world.
origin: ECC
---

# Unreal Engine 5 Performance

## When to Use

- Frame rate is low or uneven, or the game hitches
- Memory grows over a session or the game runs out of video memory
- Open-world streaming hitches when moving fast through the world
- The co-op host's frame rate is worse than the clients'
- Setting frame-time and memory budgets before content production scales up

## How It Works

### Rules

1. **Measure before changing anything.** Guessing at Unreal performance is almost always wrong.
2. **Profile packaged builds.** The editor adds a lot of overhead. Use a `Development` or
   `Test` build with Insights for real numbers.
3. **Find the bound thread first.** Fix the game thread, render thread or GPU, whichever is
   slowest. Improving the others does nothing.
4. **Set budgets early.** For 60 FPS the whole frame is 16.6 ms. Give each system a share.

### Find the Bottleneck

| Command | Shows |
|---|---|
| `stat unit` | Frame, Game, Draw (render thread), GPU and RHI times. The largest is the bottleneck |
| `stat fps` | Frame rate |
| `stat game` | Game thread breakdown (tick, physics, AI) |
| `stat gpu` | GPU passes (Lumen, shadows, Nanite, post-processing) |
| `stat streaming` | Texture streaming pool and over-budget assets |
| `stat net` | Replication cost, useful on the host |
| `profilegpu` | One-frame GPU capture |

### Unreal Insights

1. Launch the packaged game with `-trace=default,memory -statnamedevents` (add `-tracehost=127.0.0.1`
   if Insights is already running).
2. Open `Engine\Binaries\Win64\UnrealInsights.exe`.
3. Use **Timing Insights** to find long frames and the functions inside them, **Memory Insights**
   for allocation growth, and **Networking Insights** for replication cost.
4. Add your own scopes around suspect code: `TRACE_CPUPROFILER_EVENT_SCOPE(MyGame_UpdateQuests);`

### Common Fixes by Bound

**Game thread:**
- Turn off `Tick` on actors and components that do not need it; use timers and events.
- Lower tick rates for distant or off-screen actors (`SetActorTickInterval`, significance manager).
- Avoid `GetAllActorsOfClass`, heavy traces and Blueprint loops every frame.
- Move expensive Blueprint logic to C++.
- Animation: use update rate optimization and the animation budget allocator for crowds.

**Render thread / draw calls:**
- Nanite meshes cut draw-call cost for static geometry; enable Nanite on dense meshes.
- Merge or instance repeated props (Instanced Static Meshes, Packed Level Actors).
- Reduce dynamic shadow-casting lights.

**GPU:**
- Check Lumen and shadow costs in `stat gpu`. Lower Lumen and Virtual Shadow Map quality
  through scalability settings rather than disabling them outright.
- Use Temporal Super Resolution with a lower screen percentage on weaker GPUs.
- Watch overdraw from translucent effects and foliage.

**Memory:**
- Use soft references and async loading so assets load only when needed.
- Check `stat streaming` and `memreport -full` for oversized textures.
- Keep the texture streaming pool within budget for your target GPU's video memory.

### Open-World Streaming

- Tune World Partition streaming cell size and loading range per grid.
- Use HLODs so distant areas render cheaply.
- Keep heavy work out of `BeginPlay` on streamed actors; spread it over frames.
- Precompile shaders with a PSO cache so players do not hitch on first sight of a material.
- Test by flying fast across the map in a packaged build and watching for hitches.

### Listen-Server Host Cost

The host runs the server simulation and renders its own view. If the host is slower:

- Profile the host with `stat net` and Networking Insights.
- Reduce `NetUpdateFrequency`, use dormancy and tighten `NetCullDistanceSquared`.
- Keep AI and simulation for areas with no players at low tick rates or paused.

### Scalability

Ship Low/Medium/High/Epic presets in `DefaultScalability.ini` and test the lowest preset on
your minimum-spec target. Players with weaker PCs will also be co-op hosts.

## Examples

### Budget Template (60 FPS target)

| System | Budget |
|---|---|
| Game thread total | 10 ms |
| AI and gameplay tick | 3 ms |
| Animation | 2 ms |
| Physics | 1.5 ms |
| Replication on host | 1 ms |
| GPU total | 14 ms |

Adjust per project; the point is to agree on numbers before content grows.

### Investigating a Hitch

1. Record an Insights trace while reproducing the hitch.
2. Find the long frame in Timing Insights.
3. Expand the game thread track; look for loading (`LoadPackage`), shader compilation,
   garbage collection or a single expensive function.
4. Fix the cause: preload or async load, PSO cache, spread GC with incremental settings, or
   move work off the frame.

## Related Skills

- `unreal-cpp-patterns` - tick, soft references and subsystem patterns
- `unreal-multiplayer` - replication cost and relevancy
- `benchmark-optimization-loop` - running a measured optimization loop
