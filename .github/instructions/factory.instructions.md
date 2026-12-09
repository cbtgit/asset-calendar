---
applyTo: ".github/**"
---

# Software Factory Contract

This repository uses a multi-agent **Software Factory** orchestrated by the
**Foreman**. GitHub (issues, sub-issues, `blocked_by` dependencies, pull
requests, and `factory:*` labels) is the single durable source of truth for
factory state.

## 1. Lifecycle State Machine

Every tracked work item carries **at most one** active stage label:

| Stage Label                      | Meaning                                                                                                                            | Owner / Next Action                                                                                                                  |
| :------------------------------- | :--------------------------------------------------------------------------------------------------------------------------------- | :----------------------------------------------------------------------------------------------------------------------------------- |
| `factory:intake`                 | New work accepted into the factory                                                                                                 | Foreman delegates to **Triage**                                                                                                      |
| `factory:triage`                 | Triage worker is evaluating scope & duplicates                                                                                     | **Triage** transitions to `factory:planning`, `factory:ready` (if `factory:fast-track`), or `factory:needs-human`                    |
| `factory:planning`               | Planner Phase 1: factory-initiated Grill-Me (if open decisions exist) + Feature Spec & draft breakdown (no sub-issues created yet) | **Planner** transitions parent to `factory:needs-human` (if grilling) or `factory:awaiting-plan-approval`                            |
| `factory:awaiting-plan-approval` | **Human Gate #1** — Feature Spec & draft breakdown ready for review                                                                | Paused until a human adds `factory:plan-approved`, which triggers **Planner Phase 2** to create real sub-issues & `blocked_by` edges |
| `factory:ready`                  | Approved and unblocked; ready to build                                                                                             | Foreman delegates to **Implementer** when all `blocked_by` issues are closed                                                         |
| `factory:in-progress`            | Implementer is building on a branch / PR                                                                                           | **Implementer** opens a linked PR and transitions to `factory:review`                                                                |
| `factory:review`                 | Reviewer is auditing diff, scope, and `AGENTS.md` compliance                                                                       | **Reviewer** requests changes (`factory:in-progress`) or advances to `factory:verify`                                                |
| `factory:verify`                 | Verifier is running live checks (tests, build, PocketBase, UI checks)                                                              | **Verifier** posts evidence and advances to `factory:ready-to-merge` (or returns to `factory:in-progress`)                           |
| `factory:ready-to-merge`         | **Human Gate #2** — CI, Review, and Verify all passed                                                                              | Paused for human merge to `main`                                                                                                     |
| `factory:blocked`                | Blocked by open `blocked_by` issues or external dependency                                                                         | Foreman re-checks when blockers close and moves to `factory:ready`                                                                   |
| `factory:done`                   | PR merged or issue closed with `state_reason: completed`                                                                           | Terminal state (unblocks dependents)                                                                                                 |

### Signal Labels (orthogonal to stage labels)

- `factory:plan-approved` — Applied by a human to clear **Human Gate #1**.
- `factory:needs-human` — Applied when ambiguity, missing permissions, or repeated failure (2+ retries on the same stage) requires human intervention.
- `factory:fast-track` — Applied by **Triage** for small, self-contained bugs or chores that do not require feature decomposition and may skip `factory:planning` directly to `factory:ready`.

## 2. Worker Roster

The Foreman orchestrates five specialist workers and delegates stage execution
to them rather than doing their work directly:

1. **`triage`** — Validates incoming issues, checks for duplicates, verifies clarity, classifies `feature` vs. `bug`/`chore`, and routes to `factory:planning`, `factory:ready` (with `factory:fast-track`), or `factory:needs-human`.
2. **`planner`** — Two-phase spec and decomposition worker:
   - **Phase 1 (Grill-Me + Spec):** When an issue enters `factory:planning`, Planner inspects the codebase and **initiates its own Grill-Me design interview** if any UX, data-model, PocketBase, or scope decisions are unresolved (interactive in chat; numbered decision branches with recommended defaults + `factory:needs-human` in async GitHub workflows, waking up automatically on human reply). Once settled, it posts the Feature Spec + draft task breakdown/dependency map on the parent issue and pauses at `factory:awaiting-plan-approval` (**without** creating child GitHub issues yet).
   - **Phase 2 (Materialize Sub-issues):** Triggered only after a human applies `factory:plan-approved`. Creates the scoped child GitHub issues with `<!-- factory-task-id: ... -->` / `<!-- factory-depends-on: ... -->` markers, links them as native sub-issues of the parent, and dispatches `.github/workflows/wire-dependencies.yml` to wire native `blocked_by` dependencies, verify read-back, and label unblocked children `factory:ready` and blocked children `factory:blocked`.
3. **`implementer`** — Implements one unblocked, scoped issue on a dedicated branch following `AGENTS.md` (strict issue scope, TanStack Query optimistic mutations, PocketBase as source of truth) and opens a PR linked to the issue.
4. **`reviewer`** — Audits the PR against issue scope, `AGENTS.md` rules, PocketBase migration/hook safety, and test coverage.
5. **`verifier`** — Runs end-to-end verification (`vp check`, `vp test`, `vp build`, PocketBase health/migrations, and UI/layout checks when relevant) and attaches concrete verification evidence to the PR.

## 3. Non-Negotiable Guardrails

- **Human Gate #1 (Spec & Plan Approval):** Never create child implementation sub-issues or move a planned feature into `factory:ready` / `factory:in-progress` until a human has applied `factory:plan-approved` on the parent feature issue.
- **Human Gate #2 (Merge to `main`):** Never merge a PR or push directly to `main`. Every push to `main` triggers an automatic production deploy in `.github/workflows/ci.yml`.
- **Dependency Respect:** Never dispatch an issue to `implementer` while any GitHub `blocked_by` dependency is still open.
- **Single Dispatch Owner:** **Foreman** is the sole GitHub event router; specialist worker workflows (`triage`, `planner`, etc.) run only via `workflow_dispatch` so a single GitHub event can never trigger duplicate worker runs.
- **Verified Dependency Wiring:** Never label materialized sub-issues `factory:ready` or `factory:blocked` until native `blocked_by` edges have been written and verified via read-back (handled deterministically by `.github/workflows/wire-dependencies.yml`).
- **Completion vs. Non-Planned Closure:** Only mark `factory:done` and unblock `factory:blocked` dependents when a PR is merged or an issue closes with `state_reason == "completed"`. If an issue closes as `not_planned` (duplicate/cancelled/wontfix), clear its stage label without adding `factory:done` and flag dependent `factory:blocked` issues with `factory:needs-human`.
- **Single Stage & No Duplicate Dispatch:** Remove the previous `factory:*` stage label whenever transitioning to a new stage, and never dispatch a second worker for an issue that already has an active worker or open PR.
- **Bounded Retries:** If an issue bounces back from `review` or `verify` more than twice without converging, apply `factory:needs-human` with a concise diagnosis and stop retrying automatically.
- **Scope Discipline:** Follow `AGENTS.md` — implement only what is explicitly in the issue, and keep PocketBase as the backend source of truth.
