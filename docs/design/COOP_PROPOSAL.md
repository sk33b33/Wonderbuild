# Invite-only co-op: design proposal (WB-024)

Status: **proposal only, nothing implemented.** Written 2026-12-06 for the owner to review. Per CLAUDE.md and
GAME_DESIGN.md, multiplayer is post-MVP; this document exists so the single-player code keeps a path open to it
and so the safety rules are agreed before any networking code is written.

## 1. What co-op is (and isn't)
- **Is:** 2–4 people who already know each other build on one island together, take turns testing, and watch the
  cart together. The host's island; guests help.
- **Isn't:** public lobbies, matchmaking with strangers, open text or voice chat, trading, competitive modes,
  anything that rewards playing every day. None of these are planned.

## 2. Safety and abuse controls (must ship with the first version)
| Risk | Control |
|---|---|
| Strangers joining | Invite only. The host shows a short code (6 letters, no ambiguous characters) that works for one session and expires after 10 minutes or when the host closes it. Later: platform friends lists (Steam, Google Play Games) instead of codes. No browsing of sessions. |
| Unwanted messages | **No free text or voice.** A fixed set of friendly quick messages ("Nice!", "Can you help here?", "Let's test!", "Thanks!") and a ping that marks a spot for 5 s. Messages come from a list in the game, so nothing can be typed. |
| Griefing (deleting or messing up the build) | Host chooses who may build: *Everyone*, *Ask me first* (guest edits wait for the host's OK), or *Only me* (guests watch). Every edit is tagged with its author; the host can undo one person's edits or go back to a checkpoint (taken automatically every 25 edits and before each test). The host's saved builds are never changed by a guest: the session works on a copy until the host saves. |
| Removing someone | Host can remove a guest at once; a removed guest can't rejoin that session. Each player can block another (stored on their device); blocked players can't join each other's sessions. |
| Flooding | Each guest may send at most 10 edits per second and 1 quick message per 2 seconds; the shared part budget (200) still applies. Excess is dropped silently. |
| Children | Co-op is **off by default** and turned on in a parent-facing setting (behind a simple parental gate). Age and consent rules (COPPA in the US, GDPR Art. 8 and the UK Age Appropriate Design Code in Europe/UK, Google Play Families policy) need a legal review before any online version. LAN-only play shares no data with us, which is why it comes first. |
| Personal data | No accounts in phase 1. Display names come from a word list ("Blue Otter"), not typed. IP addresses are only seen by the host's game for a direct connection (phase 1) or by the relay (phase 2, see §5) and are not stored. |

## 3. How the game already helps
The single-player code was built with this in mind:
- Every edit goes through `BuildController.perform()` → `UndoRedoService` → `ConstructionService` — one path that
  can be turned into a network command.
- Parts have stable instance IDs; the blueprint format is versioned JSON with validation (`BlueprintSerializer`).
- `ConstructionService.validate_placement()` gives a yes/no with a reason for any placement: the host can run it
  on every guest request.
- Build and test are separate modes with explicit transitions (`GameState`), and a test runs on copies of the build
  (`SimulationController`), so only one machine needs to run it.

## 4. Replication architecture (Godot 4.5)
**Host-authoritative commands, host-run physics.**

1. **Transport:** Godot's high-level multiplayer API (`MultiplayerAPI`) with `ENetMultiplayerPeer`. Phase 1 is
   local network only (host IP shown with the code; no internet traffic). Phase 2 adds a relay (see §5).
2. **Handshake:** guest sends game version, part-catalog hash and blueprint schema version; mismatches are refused
   with a friendly message ("Update the game to join").
3. **Edits are intents, not state.** A guest sends `request_edit(seq, kind, part_id, transform, target_id)` by RPC to
   the host only. The host checks: sender allowed to build, rate limit, `part_id` in the catalog, transform finite
   and inside the island, then `validate_placement()`. Accepted edits get a host-made instance ID, go through the
   host's `UndoRedoService` with the author's peer ID, and are broadcast as `apply_edit(host_seq, …)` to everyone.
   Guests apply edits strictly in `host_seq` order; a refused request is answered with the reason (shown in the
   status line, as today).
4. **Late join:** the host sends the current blueprint JSON (same serializer as saves), then edits from the next
   `host_seq`.
5. **Undo:** one shared history on the host; each guest's Undo undoes *their own* latest edit (host can undo anyone's).
6. **Tests:** the host starts a test for everyone. Godot physics is not deterministic across machines, so only the
   host simulates; it sends the transforms of the test bodies and the cart at 20 Hz (quantized position + rotation,
   about 20 bytes per body), and guests interpolate. The challenge result comes from the host. Worst case 200
   bodies × 20 bytes × 20 Hz ≈ 80 KB/s; plan to sync only moving bodies and cap at 60, which covers normal builds.
7. **Changes needed in the current code:** instance IDs made only by the host; `UndoRedoService` actions carry an
   author; a `NetSession` node beside the services that turns `BuildController` actions into requests when
   connected (single-player keeps calling them directly); evaluator and simulation run on the host only; a
   watch-only mode for guests during tests (the follow camera from BUG-007 already works this way).

## 5. Phases
| Phase | Scope | Gate before starting |
|---|---|---|
| 0 | This proposal reviewed and agreed by the owner. | — |
| 1 | LAN co-op, 2–4 players, invite code, quick messages, build permissions, per-author undo, host-run tests. | Vertical slice passed on devices; parental gate design; test plan for griefing and disconnects. |
| 2 | Online play through a relay (no public listing): needs a server, privacy notice, legal review for children's data, abuse reporting to the team. | Legal review; hosting cost estimate; moderation staffing. |
| 3 | Platform friends lists instead of codes. | Platform SDK licences reviewed (CLAUDE.md rule on plugins). |

## 6. Testing plan (for when it's built)
Automated: two or three headless instances on one machine (ENet on localhost) running scripted sessions: edits
from all sides, conflicting edits, rate-limit floods, a guest leaving mid-edit and mid-test, late join, version
mismatch, removed guest rejoining. Soak test as today, with random disconnects. Manual: two phones on one Wi-Fi.

## 7. Questions for the owner
1. Is LAN-only an acceptable first version?
2. Default build permission for guests: *Everyone* or *Ask me first*?
3. Should guests be able to keep a copy of the shared build?
4. Which platforms' friends lists matter most (Steam, Google Play Games)?
