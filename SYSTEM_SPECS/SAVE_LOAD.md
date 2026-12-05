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
