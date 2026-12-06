# Save and Load Specification

- Use `user://` for player data; do not write to project resources at runtime.
- Save schema has integer version and stable part IDs.
- Persist part ID, definition ID, transform, connections and component settings.
- Do not serialize live rigid-body velocities in MVP.
- Use temporary file then replace/backup where supported.
- Validate file size, schema, resource IDs and transforms.
- Missing part definitions become placeholder entries with warning.
- Corrupt saves must not crash or overwrite the last known good slot.
- Add migration functions when schema changes.
- Include manual save, load, and autosave behavior; autosave should not interrupt simulation.

## Implemented (WB-015, WB-016) — version and migration strategy
- Blueprint JSON carries `schema_version` (currently 1). Settings (`user://settings.cfg`) carry `[meta] version` (currently 1).
- Loading a blueprint: a missing version or a version newer than the game knows is refused with a message; older
  versions go through `BlueprintSerializer.migrate(data, from_version)`. Only version 1 exists today, so it
  returns the data unchanged. When the schema changes, bump `SCHEMA_VERSION` and add one upgrade step per
  version (`v1 → v2`, then `v2 → v3`, …) so any old save is upgraded in order, each with a test that loads a
  saved file of the old version.
- Settings from a newer version are ignored (defaults used); unknown keys are ignored; bad values fall back per key.
- Saves never store objects, only numbers, strings, arrays and dictionaries.
