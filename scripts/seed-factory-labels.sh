#!/usr/bin/env bash
set -euo pipefail

# Idempotently create or update all Software Factory labels in the current GitHub repo.
create_label() {
  local name="$1"
  local color="$2"
  local description="$3"
  gh label create "$name" --color "$color" --description "$description" --force
}

# Stage labels
create_label "factory:intake"                 "BFDADC" "New work accepted into the software factory; awaiting triage"
create_label "factory:triage"                 "5319E7" "Triage worker is evaluating scope, clarity, and duplicates"
create_label "factory:planning"               "7057FF" "Planner worker is decomposing feature into sub-issues and dependencies"
create_label "factory:awaiting-plan-approval" "FBCA04" "Human Gate #1: plan ready; waiting for factory:plan-approved"
create_label "factory:ready"                  "0E8A16" "Approved and unblocked; ready for implementation"
create_label "factory:in-progress"            "1D76DB" "Delegated to implementer worker; branch/PR in flight"
create_label "factory:review"                 "006B75" "PR open; delegated to reviewer worker"
create_label "factory:verify"                 "0052CC" "Review passed; delegated to verifier worker"
create_label "factory:ready-to-merge"         "2EA44F" "Human Gate #2: CI, review, and verify passed; ready for human merge"
create_label "factory:blocked"                "D93F0B" "Blocked by open dependencies or external issue"
create_label "factory:done"                   "6E7781" "Merged and completed"

# Signal labels
create_label "factory:plan-approved"          "0E8A16" "Human approval clearing Gate #1 (plan approved for implementation)"
create_label "factory:needs-human"            "B60205" "Escalated: requires human input, decision, or intervention"
create_label "factory:fast-track"             "C2E0C6" "Small self-contained bug/chore eligible to skip planning"

echo "All 14 factory:* labels synced."
