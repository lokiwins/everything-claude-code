---
name: unreal-windows-build
description: Build, package and manage an Unreal Engine 5 C++ project on Windows - Visual Studio or Rider toolchain, UnrealBuildTool and RunUAT BuildCookRun commands, Live Coding, build errors, packaging Win64 builds for co-op testing, and Git LFS source control. Use when setting up a Windows Unreal workstation, fixing build or cook failures, packaging, or configuring source control for an Unreal project.
origin: ECC
---

# Unreal Engine 5 on Windows: Build, Package, Source Control

## When to Use

- Setting up a Windows PC for Unreal C++ development
- Compiling the game module or the editor target from the command line
- Fixing UnrealBuildTool, linker, cook or packaging errors
- Packaging a Win64 build to test co-op across machines
- Setting up Git LFS, `.gitattributes` and `.gitignore` for an Unreal project

## How It Works

### Workstation Setup

1. **Unreal Engine** from the Epic Games Launcher. Pick the latest 5.x release and install
   the "Editor symbols for debugging" option so crashes show real call stacks.
2. **Visual Studio** with these workloads, even if you edit in Rider, because the MSVC
   compiler comes from it:
   - "Game development with C++", including the Unreal Engine installer and debugger support
   - "Desktop development with C++"
   - The MSVC toolset and Windows SDK versions Epic lists for your engine version
3. **IDE:** JetBrains Rider (best Unreal-aware C++ tooling, opens `.uproject` directly) or
   Visual Studio with its Unreal Engine integration.
4. **Git for Windows** and **Git LFS** (`git lfs install` once per machine).
5. Put the engine, the project and the Derived Data Cache on a fast NVMe drive. Add them to
   Windows Defender exclusions; real-time scanning slows compiles and shader builds a lot.

Check Epic's "Setting Up Visual Studio" page for the exact Visual Studio, MSVC and Windows SDK
versions for the engine release you install. Mismatched toolchains cause most first-build
failures.

### Paths

Launcher installs live at `C:\Program Files\Epic Games\UE_5.9\` (the project pins 5.9.x). Below, `$UE` means that
folder and `$Proj` means the full path to `MyGame.uproject`.

### Building From the Command Line (PowerShell)

```powershell
$UE   = "C:\Program Files\Epic Games\UE_5.9"
$Proj = "D:\Projects\MyGame\MyGame.uproject"

# Build the editor target (what you need before opening the editor after C++ changes)
& "$UE\Engine\Build\BatchFiles\Build.bat" MyGameEditor Win64 Development -Project="$Proj" -WaitMutex

# Regenerate project files after adding or removing source files or modules
& "$UE\Engine\Build\BatchFiles\Build.bat" -ProjectFiles -Project="$Proj" -Game
```

### Packaging a Win64 Build

```powershell
& "$UE\Engine\Build\BatchFiles\RunUAT.bat" BuildCookRun `
    -project="$Proj" -platform=Win64 -clientconfig=Development `
    -build -cook -stage -pak -archive -archivedirectory="D:\Builds\MyGame" `
    -noP4 -utf8output
```

- `Development` keeps logging and the console for playtests; use `Shipping` for releases.
- Copy the archived folder to a second PC to test hosting and joining over a real network.
- Iterative cooking (`-iterativecooking`) speeds up repeat packages.

### Live Coding

- Live Coding (Ctrl+Alt+F11 in the editor) patches function bodies while the editor runs.
- Restart the editor and do a full build after changing headers, adding `UPROPERTY` /
  `UFUNCTION` / `UCLASS`, changing constructors or adding modules. Live Coding cannot
  safely apply those.
- Do not use the old Hot Reload path.

### Modules

Add engine modules in `Source/MyGame/MyGame.Build.cs`:

```csharp
PublicDependencyModuleNames.AddRange(new[] {
    "Core", "CoreUObject", "Engine", "InputCore", "EnhancedInput",
    "GameplayAbilities", "GameplayTags", "GameplayTasks", "NetCore"
});
```

An "unresolved external symbol" linker error for an engine class usually means its module
is missing here.

### Source Control: Git and Git LFS

`.gitignore`:

```gitignore
Binaries/
Intermediate/
Saved/
DerivedDataCache/
.vs/
.idea/
*.sln
*.suo
*.VC.db
Plugins/**/Binaries/
Plugins/**/Intermediate/
```

`.gitattributes`:

```gitattributes
*.uasset filter=lfs diff=lfs merge=lfs -text lockable
*.umap   filter=lfs diff=lfs merge=lfs -text lockable
*.fbx    filter=lfs diff=lfs merge=lfs -text
*.png    filter=lfs diff=lfs merge=lfs -text
*.tga    filter=lfs diff=lfs merge=lfs -text
*.wav    filter=lfs diff=lfs merge=lfs -text
*.mp4    filter=lfs diff=lfs merge=lfs -text
```

- `.uasset` and `.umap` are binary and cannot be merged. Lock them (`git lfs lock`) before
  editing when more than one person works on the project.
- World Partition's One File Per Actor makes level edits far less likely to collide.
- Watch your Git host's LFS storage and bandwidth quotas as assets grow.

## Examples

### Common Build Failures

| Error | Fix |
|---|---|
| "Unable to find valid MSVC toolchain" / wrong compiler | Install the MSVC and Windows SDK versions Epic lists for your engine |
| `unresolved external symbol` for an engine type | Add the module to `PublicDependencyModuleNames` |
| `cannot open include file '*.generated.h'` | Class missing `UCLASS()` / `GENERATED_BODY()`, or project files need regenerating |
| `.generated.h` must be the last include | Move it to the bottom of the include list |
| Editor will not open after C++ changes | Build `MyGameEditor` from the IDE or command line, then open |
| Cook fails on one asset | Read `Saved\Logs\` for the asset path; usually a broken reference or redirector. Run "Fix Up Redirectors" |
| Build slow every time | Defender exclusions, NVMe, and check that unity builds are not disabled |

## Related Skills

- `unreal-cpp-patterns` - code structure and modules
- `unreal-testing` - running tests from the command line and in CI
- `unreal-build-resolver` agent (`/unreal-build`) - compiler, linker, reflection and cook errors
