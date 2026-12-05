# Recommended Godot Project Structure

```text
WonderBuild/
├── project.godot
├── CLAUDE.md
├── README.md
├── GAME_DESIGN.md
├── GODOT_ARCHITECTURE.md
├── TASKS.md
├── PROGRESS.md
├── scenes/
│   ├── main/
│   ├── world/
│   ├── player/
│   ├── parts/
│   ├── vehicles/
│   └── ui/
├── scripts/
│   ├── core/
│   ├── player/
│   ├── construction/
│   ├── simulation/
│   ├── persistence/
│   ├── challenges/
│   └── ui/
├── resources/
│   ├── parts/
│   ├── challenges/
│   └── palettes/
├── assets/
│   ├── models/
│   ├── materials/
│   ├── textures/
│   ├── audio/
│   ├── fonts/
│   └── icons/
├── tests/
├── docs/
└── addons/                  # reviewed plugins only
```

## Naming
- Scenes: `part_block.tscn`, `world_meadowworks.tscn`
- Scripts: `build_controller.gd`, `save_service.gd`
- Resources: `part_block.tres`, `challenge_bridge_cart.tres`
- Signals: past-tense or event names (`part_placed`, `simulation_started`)
- Input actions: `move_forward`, `build_place`, `build_rotate`, `build_undo`
