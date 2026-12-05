# WonderBuild — Game Design Document

## Elevator pitch
A joyful, open-ended construction playground where players build imaginative structures and machines, test them with approachable physics, and turn a tiny island into a living wonderland.

## Genre and audience
Creative sandbox + approachable engineering puzzles + physics playground. Designed for children, teens and adults. Complexity is layered: simple first actions, optional advanced tools.

## Design pillars
1. **Creative freedom:** build without resource anxiety in Creative mode.
2. **Functional imagination:** structures and contraptions can work, not just look good.
3. **Safe experimentation:** collapse, reset, undo and learn; no shame or irreversible failure.
4. **Readable physics:** clear feedback about weight, connection and movement.
5. **A living playground:** visitors react to useful, fun creations.
6. **Accessible by design:** controller parity, visual/audio settings, non-colour-only feedback.

## Core loop
Explore island → choose parts → construct → test → observe → revise → complete optional goals → unlock cosmetic/part variants → expand.

## Modes
- Creative Sandbox: unlimited building and no fail conditions.
- Workshop Challenges: focused tasks with multiple valid solutions and optional hints.
- Town/Island Growth: satisfy gentle requests from visitors and unlock themed zones.
- Physics Playground: sandbox test scenarios with pause, slow motion and reset.
- Co-op (future, post-MVP): invite-only construction sessions.

## MVP vertical slice
- One compact island/test map.
- Third-person movement and build camera.
- 8 starter parts: block, beam, long beam, panel, ramp, pillar, wheel, cart chassis.
- Placement ghost, grid snap, surface snap, rotate, select, move, duplicate, delete.
- Basic structural connection graph.
- Undo/redo for primary edits.
- Simulation mode with physics and a cart goal.
- Reset to pre-simulation snapshot.
- Local save/load of a structure/blueprint.
- Friendly UI and keyboard/controller support.

## Signature “Make It Work”
Build bridges, ramps, lifts, rides, vehicles and chain reactions from modular pieces. Begin with fixed structural connectors and simple cart behavior; introduce hinges, motors and stress visualization only after core stability.

## World themes
- Meadowworks: basic blocks, paths, bridges
- Geargarden: gears, motors and lifts
- Waterway: boats and buoyancy (later)
- SkyFoundry: gliders and wind (later)
- Festival Park: rides, visitor routes and decorations (later)

## Art and tone
Stylized, tactile, toy-like forms; strong silhouettes; premium lighting; friendly nonverbal reactions; customizable palettes. Avoid harsh failure audio, overwhelming VFX, or childish UI assumptions.

## Progression
Creative mode is available from the start. Challenges unlock optional parts, cosmetic styles and themed areas—not access to basic creativity. No loot boxes, forced daily streaks, or pressure timers.

## Out of scope for first playable
Multiplayer, public user-generated content, user scripting, giant procedural world, complex fluids, realistic structural engineering certification, advanced automation circuits.

## Success criteria
A first-time player can place, rotate, connect, test, undo and save parts within five minutes; can complete the bridge/cart challenge; and never loses a build when simulation fails.
