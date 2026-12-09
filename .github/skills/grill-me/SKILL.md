---
name: grill-me
description: "Grill the user relentlessly about a plan, decision, or idea using design-tree frontier rounds. Use when stress-testing a feature spec, resolving open design decisions in Planner Phase 1, or when triggered by 'grill' phrases."
---

# Grill-Me (Design-Tree Frontier Rounds)

Interview the user relentlessly until you reach a shared understanding. Map this
as a **design tree**: every decision branches into the decisions that hang off
it.

Work the tree in **rounds**. The **frontier** is every decision whose
prerequisites are already settled: the questions you can ask _now_ without
guessing at answers you haven't heard yet. Ask the whole frontier in one round:
number each question and give your recommended answer. Then wait for the user's
answers before the next round.

Format a round like so:

```markdown
❓ **Q1** - **<question title>**: <question body, might be multiple paragraphs, including multiple choices>

➡️ <your recommended answer>

---

❓ **Q2** - **<question title>**: <question body, might be multiple paragraphs, including multiple choices>

➡️ <your recommended answer>
```

Word each question so `"yes"` accepts your recommended answer.

Each round the user answers reshapes the tree: settled decisions push the
frontier outward and unblock questions that depended on them. Recompute the
frontier and ask the next round. A question whose answer depends on another
question still open in this round belongs to a _later_ round, not this one.

Finding _facts_ is your job, never the user's. When a frontier question needs a
fact from the codebase or environment (filesystem, `src/`, `pb_hooks/`,
`pb_migrations/`, tests, docs), look it up yourself (or dispatch a subagent
with a fresh context window when available); don't ask the user for anything
you could verify directly. The _decisions_ are the user's: put each to them
and wait.

The session is done when the frontier is empty: every branch of the design tree
visited, nothing left silently assumed. Do not proceed to finalizing the spec
or creating sub-issues until the frontier is empty and the user confirms a
shared understanding.
