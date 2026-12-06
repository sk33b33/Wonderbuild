# Curated blueprint sharing: design (WB-025)

Status: **design only, nothing implemented.** Written 2026-12-06 for the owner to review. CLAUDE.md forbids public
UGC without a safety and moderation design; this is that design. It specifies privacy, moderation, reporting and
content controls, and proposes building it in low-risk steps.

## 1. Principles
- **Curated, not public.** Nobody sees another stranger's build until a person on the team has approved it.
- **Nothing personal can be shared.** A shared blueprint holds parts and positions, a name picked from word lists,
  and nothing typed, no photos, no accounts, no location.
- **Kind by design.** No comments, no public like counts, no follower counts, no leaderboards. A player can tell a
  build "I like this" privately (it goes into their own favourites).
- **Reversible.** Anything shared can be withdrawn by its maker, hidden by a report, or removed by moderators.

## 2. What a shared blueprint contains
The existing save format (`BlueprintSerializer`, schema v1: parts with stable part IDs and transforms, connections)
plus a sharing wrapper:
```
{ "share_version": 1, "blueprint": { …schema v1… }, "name_words": ["Sunny", "Bridge"],
  "challenge_id": "bridge_cart" | null, "parts_used": 42, "game_version": "0.2.0" }
```
- **Name:** two or three words chosen from curated lists (adjectives, nouns: "Wobbly Rainbow Tower"). Free text is
  never shared, so names can't carry personal details or rude words.
- **Thumbnail:** not uploaded. The game draws it from the blueprint on the viewer's device.
- **Stripped on export:** the autosave/slot name, device info, timestamps beyond the date.

## 3. Phases
| Phase | What players get | Risk | Needs |
|---|---|---|---|
| A | **Share with people you know:** export a build as a small file or a share code; import one. Goes through the phone's share sheet or a file; no server. | Low: no strangers involved; import is validated like a save. | Android share intent (a plugin: licence to review per CLAUDE.md) or copy-to-clipboard code; parental setting. |
| B | **Showcase (read-only):** the team publishes a few great builds (made in-house or sent by players with consent); players download and try them. | Low: everything is chosen by the team. | A signed list on a static web host; content update pipeline. |
| C | **Submit to the Showcase:** players send a build for review; approved ones may appear in the Showcase, credited with a generated nickname (or not at all). | Medium: needs moderation, privacy notice, parental consent for children. | Server, moderation tools and staff, legal review. |

There is no phase with open publishing.

## 4. Privacy
- **Data collected:** phase A — none (files stay between players). Phase B — the download of a public list
  (standard web logs, kept no more than 14 days). Phase C — the submitted blueprint, a random submission ID, a
  generated nickname and, for under-13s / under-16s where required, a record that a parent consented. No email,
  name, age, photo or location.
- **Children:** submission (phase C) is off until a parent turns it on behind a parental gate; laws to review before
  launch: COPPA (US), GDPR Art. 8 and the UK Age Appropriate Design Code, Google Play Families policy. Needs a lawyer's
  review; this document is not legal advice.
- **Rights:** a maker can withdraw a submission at any time from their device (by submission ID); withdrawn and
  rejected builds are deleted from the server within 30 days.
- **Licence:** submitting asks for permission to show the build in the game, in plain words; makers keep their build.

## 5. Moderation
- **Automatic checks (all phases, on import and on the server):** valid JSON and schema version, size ≤ 256 KB,
  ≤ 200 parts, every part ID in the catalog (unknown ones become placeholders on import, as with saves), positions
  finite and inside the island, name words all from the current lists.
- **Human review (phase C, every item):** builds can still form shapes, symbols or letters that are offensive. A
  reviewer looks at the build from a few angles in a review tool (the game in a review mode) and approves or
  rejects with a reason code. Guidelines: no symbols of hate, no rude shapes or words, no copies of trademarked
  logos or characters, no weapon-like constructions (CLAUDE.md content rule). Unsure cases go to a second reviewer.
- **Turnaround:** best effort; the game says "Thanks! The team will look at it" and never promises a time.

## 6. Reporting
- Every Showcase build has **Report** (two taps: pick a reason from a short list, confirm). Reporting hides the
  build for the reporter at once.
- Any report sends the build back to review; 3 reports from different devices hide it for everyone until reviewed.
- Reports carry only the build ID, reason and a random device token (to count distinct reporters), deleted after
  the review.
- Moderators can remove a build everywhere: the signed Showcase list is updated and clients drop removed builds the
  next time they refresh.

## 7. Content controls (player and parent settings)
| Setting | Default | Notes |
|---|---|---|
| Import builds from files or codes | On | Imports are validated like saves; nothing runs as code. |
| Showcase (browse team-picked builds) | On | Read-only; needs a network connection. |
| Submit builds to the Showcase | **Off** | Behind the parental gate; phase C only. |
| Show makers' nicknames | On | Generated nicknames only. |

## 8. Security
- Blueprints are data only: the serializer never instantiates scenes or scripts from shared data, only part IDs
  from the built-in catalog (already true for saves).
- The Showcase list is signed (Ed25519) and the game checks the signature with a public key it ships with, so a
  tampered list or man-in-the-middle can't inject builds.
- Import limits: file size, JSON nesting depth (the serializer already rejects wrong types), part count.
- Server (phase C): rate limits per device token (3 submissions per day), no accounts, HTTPS only.

## 9. What to build first, when the owner says go
Phase A, local only: "Share build" in the Saves menu (export to a file / share code), "Import build" (validated;
lands in a new slot and can be undone, like loading today), and the word-list namer. Tests: round-trip, damaged
codes, oversized files, unknown parts, name words not in the list. No server.

## 10. Questions for the owner
1. Is phase A (sharing with people you know, no server) enough for now?
2. Share codes (copy/paste text) or files through the share sheet (needs an Android plugin)?
3. Should the Showcase credit makers at all, or stay anonymous?
