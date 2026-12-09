---
name: complex-tasks
description: >-
  Orchestrate subagents for complex work with independent branches, parallel
  edits, staged pipelines, or independent re-verification of subagent errors.
  Use when delegation speeds up delivery or improves reliability.
---

# Complex Task Orchestration

## 1. Plan & Decompose

- Define the target outcome and acceptance criteria first.
- Split work into independent subtasks vs. sequential dependencies.
- **Handle directly** when tasks are simple, tightly coupled, or require shared context that outweighs coordination cost.
- **Delegate in parallel** when independent branches or read-only investigations can run concurrently.

## 2. Match Tooling & Models

- **Read-only exploration:** use the `research` subagent.
- **Edits / execution:** use `self` (or a write-enabled custom subagent via `define_subagent`). Assign **disjoint file sets** for parallel writers, or use isolated `Workspace: "share"` / `"branch"` (handle shared files yourself after merging).
- **Large fan-outs / pipelines:** consider `run_workflow` for many homogeneous items.
- **Model selection:**
  - Use `flash_lite` or `flash` for bounded, easily verifiable work (search, extraction, classification, simple edits).
  - Use `inherit` (or do it yourself) for ambiguous architecture, concurrency, security, critical debugging, or hard-to-verify changes.
- **Escalating above the orchestrator's model:**
  - **Daytime (interactive) mode:** get human approval before invoking a model stronger than the orchestrating model (e.g., `pro` when orchestrating on a lighter model).
  - **Night / unattended mode:** try handling the task inside the orchestrator first (the orchestrator typically already runs on a strong model). If an even stronger model is still needed in a large plan and the task is not a blocker, adjust the plan and defer it—or its second-pass review—to daytime mode with the human.
- **Lifecycle:** launch independent subagents in one parallel batch; continue an existing subagent with `send_message` instead of spawning a duplicate. Do not poll in a loop—notifications arrive automatically.

## 3. Prompting & Reporting Contract

Keep each subagent brief minimal and explicit:
- Goal, required inputs/paths, allowed scope (read-only vs. files to edit), and verification expected.
- Require the subagent to report:
  1. Concrete findings/changes with exact file paths or sources.
  2. Checks run and their observed results.
  3. **Problems, open questions, or low-confidence decisions** (or explicitly state `"none"`).

## 4. Integrate & Verify

- Verify subagent claims against actual files and diffs before integrating.
- For sequential dependencies, validate stage outputs before launching the next stage.
- After integration, run the project's standard verification (tests, build, lint, or entrypoint).

## 5. Independent Re-Verification

- If a lighter subagent's result contains a significant error, omission, or contradiction on a complex task, run an **independent verification** using a stronger available model (`inherit` over `flash`/`flash_lite`, or a stronger model such as `pro` after daytime human approval).
- Pass the original task, minimal artifacts, and the detected discrepancy; instruct it to reproduce the check independently and list any remaining doubts.
- In night/unattended mode, verify directly in the orchestrator first; if an even stronger model is still required and it is not a blocker, defer the second-pass review to daytime mode with the human.
- If a stronger subagent is unavailable, blocked by session rules, or deferred for human approval, perform a thorough manual verification yourself and tell the user what independent check remains unrun or deferred and why. Report models and check results strictly as observed.
