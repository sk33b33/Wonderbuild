# Architecture Decision Records

## ADR-001: PC-first single-player prototype
**Decision:** Build Windows PC single-player first; controller support is required.
**Reason:** Validate the creative loop and physics before network complexity.
**Revisit:** After external playtests show a compelling repeatable loop.

## ADR-002: Stylized, broad-age presentation
**Decision:** Tactile stylized visuals, friendly characters, configurable visual intensity.
**Reason:** Accessible readability and long-term content flexibility.

## ADR-003: Creative mode is always generous
**Decision:** Unlimited resources and no fail pressure in Creative.
**Reason:** The game must welcome casual and younger players.

## ADR-004: Data-driven parts
**Decision:** Part definitions use Data Assets and stable IDs.
**Reason:** Add content without rewriting core placement logic.

## ADR-005: Multiplayer deferred
**Decision:** No multiplayer in vertical slice.
**Reason:** Networking and moderation substantially increase cost; validate local gameplay first.
