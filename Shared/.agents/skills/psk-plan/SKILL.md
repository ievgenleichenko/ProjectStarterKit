---
name: psk-plan
description: "Turn a brief, issue or proposed change into a grounded implementation plan with testable outcomes, dependencies and rollout steps. Use for scoping and splitting work before implementation."
---

## 1. Reconstruct the request

Read the brief and supplied sources. List requested outcomes, constraints, exclusions and unresolved decisions. Map the intended user journey from entry point through state, service and storage to the visible result. Distinguish planned interfaces from implemented ones.

For a small localized fix, give the failure sequence, intended change and regression check. Use the longer workflow when multiple owners, deployments or contracts are involved.

## 2. Resolve the decisions

List vague requirements and missing inputs. Map the modules, interfaces and tests to create or change. Start with choices that determine the remaining design.

Cover the unresolved parts of scope and non-goals; behaviour, business rules and edge cases; error handling; data model, migrations, backfill and backward compatibility; API contracts and their consumers; UI/UX; security, permissions and PII; dependencies on other services or teams; feature flags, rollout and rollback; performance and scale; testing strategy; acceptance criteria — what "done" looks like and how it is verified.

**Trust is a root when the caller says who someone is.** If the change adds or starts trusting a caller-supplied identity — a customer, user, account, tenant or partner id, an email, an API key — or lets a caller spend, grant or read something of value on someone's behalf (points, credits, balances, discounts, personal data), then "who is allowed to act for that identity, and how is it verified?" goes in the **first** round. Everything downstream (storage, response shape, error handling) is designed differently once the answer is "the caller is trusted" vs "we verify a token". Discovered in the last round, it forces rework of decisions already made.

### Facts are yours, decisions are the user's

Apply the platform rules directly. Resolve facts from the brief and supplied sources. Ask about decisions that change behavior, scope, trust boundaries or data loss. Group independent questions, give the recommended answer first and explain the trade-off. Record each answer with its rationale and source.

If the user calls it early ("enough, just write it"), stop. Move every unvisited branch into `### Open Questions` with your recommended default, marked as not confirmed.

Then post a short **shared-understanding summary** with three parts:
- **Agreed** — scope, the key decisions, notable risks;
- **Assumed unless you object** — every low-value default you chose instead of asking, one line each with its reason (e.g. "Coupon codes are trimmed before lookup — matches how `sku` is handled"). This keeps them visible without spending a round on them; nothing is silently assumed;
- **Open** — anything the user chose to leave open.

## 3. Compose the plan

Use this structure for a multi-layer feature. Include planned paths for new modules. Omit irrelevant sections and keep the plan in the conversation unless the user requests a file.

```markdown
# Mission Brief: <TICKET-ID or Mission Title>

**Mission ID:** <mission-id>
**Status:** Draft
**Created:** YYYY-MM-DD

## Context

### Sources
- Issue: <KEY> — <url> — <summary> (or N/A)
- Spec draft: <path> (or N/A)
- Description: <one-line paraphrase> (or N/A)
- Other links: <Designs, related tickets> (or N/A)

### Business Summary
...

### Problem Statement
...

### Scope
- In scope:
  - ...
- Out of scope:
  - ...

### Code Map
| Path | Role | Change |
|---|---|---|
| `path/to/file` | what it does in this mission | modify / new / read-only reference |

### Impacted Areas
- Services/modules: ...
- Data model / DB: ...
- API contracts: ...
- External dependencies: ...

### Decisions
| # | Decision | Rationale | Source |
|---|---|---|---|
| D1 | ... | ... | user (round 1) |

### Business Rules and Edge Cases
- Rules: ...
- Edge cases: ...

### Security / Compliance Notes
...

### Open Questions
- ... (only what the user chose to leave open; each with a recommended default)

## Acceptance Criteria

- [ ] ...

## Implementation Plan

<Tasks as checkboxes, grouped into sections where that helps.>

---
```


## 4. Build independently verifiable slices

For each slice include the following.

- **Outcome** — What a user or downstream caller can do after this slice.
- **Change** — Existing and proposed paths, symbols, interfaces and compatibility decisions.
- **Prerequisites** — The specific output required from another slice. Distinguish a dependency from a shared file that needs coordination.
- **Proof** — Focused tests, manual journey or measurable acceptance check, including the failure path.
- **Recovery** — How to disable, revert or recover data if the change fails.

Prefer a thin working path through the necessary layers. Separate additive schema preparation from data backfill and destructive cleanup when rollout requires it. Check for circular dependencies, unowned steps and acceptance criteria with no corresponding test.

## 5. Deliver the plan

Present the goal, scope, ordered slices, verification, rollout and open decisions. Identify work that can proceed independently and where integration must be checked together. Keep it in conversation unless a file was requested. Planning alone does not authorize implementation, ticket updates or publication.
