# Suggested Unreal Project Structure

```text
WonderBuild/
├── CLAUDE.md
├── WonderBuild.uproject
├── Config/
├── Source/
│   ├── WonderBuild/
│   │   ├── Core/
│   │   ├── Build/
│   │   ├── Simulation/
│   │   ├── World/
│   │   ├── UI/
│   │   ├── Persistence/
│   │   └── WonderBuild.Build.cs
│   └── WonderBuildEditor/              # optional editor extensions later
├── Content/
│   ├── Core/
│   ├── Parts/
│   │   ├── Structural/
│   │   ├── Mechanical/
│   │   └── Decorative/
│   ├── Blueprints/
│   ├── Data/
│   ├── Maps/
│   ├── UI/
│   ├── Characters/
│   ├── Audio/
│   └── VFX/
├── Plugins/                            # only vetted plugins
├── Tests/
├── Docs/
└── Saved/                              # ignored by source control
```

## Naming
- C++ classes: `UWB...`, `AWB...`, `FWB...`
- Blueprints: `BP_...`
- Data Assets: `DA_...`
- Materials: `M_...`, instances `MI_...`
- Input Actions: `IA_...`, mapping contexts `IMC_...`
- Maps: `L_...`
