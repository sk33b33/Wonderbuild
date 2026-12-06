# Third-party software and assets

| What | Licence | Where it's used | Notes |
|---|---|---|---|
| Godot Engine 4.5.1 | MIT (Godot Engine contributors) | Every build | Godot also bundles libraries under their own permissive licences (see Godot's `COPYRIGHT.txt`). The MIT notice is shown in-game under Menu → Controls and help → Licences (`Engine.get_license_text()`). |
| Godot export templates 4.5.1 | MIT | Exported builds | Official templates from the Godot release page, checksum checked. |
| Android SDK build tools | Android SDK licence | Building the APK only | Not shipped in the game. |

No other plugins, fonts, textures, models or sounds are used. All meshes are Godot primitive meshes made in the
scenes, and `icon.svg` was drawn for this project. The sound effects in `assets/audio/sfx/` are synthesized from
sine waves and noise by `tools/make_sounds.py` (written for this project, run with Python 3 and NumPy, which are
only needed to remake the sounds and are not shipped), so they belong to the project. Before adding any asset or plugin, record its licence here and
the tradeoffs in `TASKS.md` (CLAUDE.md rule).
