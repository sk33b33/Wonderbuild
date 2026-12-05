# Vertical Slice QA Checklist

## Build mode
- [ ] Palette selection and preview
- [ ] Placement valid/invalid feedback includes symbol/text
- [ ] Grid/surface snap and rotation
- [ ] Select/move/duplicate/delete
- [ ] Connector compatibility
- [ ] Undo/redo for edits
- [ ] Controller navigation and actions

## Simulation
- [ ] Enter test captures state
- [ ] Build tools locked
- [ ] Pause and resume
- [ ] Cart objective succeeds/fails gracefully
- [ ] Reset restores exact construction
- [ ] Repeated test runs do not leak actors/constraints

## Persistence
- [ ] Save/load round trip
- [ ] Missing part definition handled
- [ ] Corrupt file handled
- [ ] Schema version migration strategy documented
- [ ] Last good save preserved

## UX / performance
- [ ] Tutorial skippable/replayable
- [ ] UI scale and accessibility settings
- [ ] No colour-only feedback
- [ ] Reduced motion/camera shake
- [ ] Profile representative build and physics load
