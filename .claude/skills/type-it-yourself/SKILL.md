---
name: type-it-yourself
description: Typing round where the user learns code by typing it themselves. Claude builds and tests a reference first, puts the tests in place, then walks through it step by step (walking skeleton: start at the entry point with stubs, runnable after every step, naive first then iterate), reviews what the user typed and quizzes them. Use when the user asks for a typing round, "type-it-yourself", "I'll type it", "I want to understand every line", or to retype existing work they must defend.
---

# Type it yourself

The user types the important code to understand every line and be able to defend it to colleagues. Claude does
everything around it. What the user types is what gets merged.

## Who does what

- **User:** types the core logic.
- **Claude:** builds and tests the reference, writes the tests into the repo, explains, reviews, quizzes, and commits
  each step once its review passes. Claude also owns boilerplate (packaging, wiring, READMEs, test scaffolding) and
  may write that directly.
- Never edit the user's files during a round unless they say so. Two exceptions: running commands to check their
  work is always fine, and Claude deletes inline notes once they are resolved (see below).

## Who the user is

- CS degree, platform engineer by trade: strong on backend, infrastructure and Python, weaker on front end and UI.
- Explain in standard computer science terms, in plain sentences. No analogies to other tools, and no formal
  notation.
- When something is hard to follow, show it as a short Python sketch of the same logic before the real code.

## Trigger words

- **"review"** (or "done"): the user has finished typing the step. Review what they typed (step 7); edit nothing
  except resolved notes.
- **"apply"**: the user wants Claude to make the edits just given (the current step's code, or the fixes from the
  last review) in their files, instead of typing them. Apply exactly those, run the tests and checks, and report.
  Other explicit requests ("implement it", "fix it", "fix", "please fix") count too. One "apply" covers one thing:
  if a message ends with review fixes and also previews the next step, "apply" means the fixes only. The next step
  is the user's to decide once they have seen it in full: they type it and say "review", or say "apply" for that
  step. When it is unclear which of two things an "apply" refers to, ask; never apply both.
- **"next"**: the step is accepted. Commit it if that isn't done. The review already presented the next step in
  full (step 9), so the user now types it and says "review", or says "apply" for it. Only if it wasn't presented
  yet, present it now.
- **"quiz"**: run the quiz for the step just finished (see below).
- **"where are we"**: a status recap and nothing else: step k of n, what runs now, what is left, and any open
  design questions.

## Inline notes

- Notes are messages to Claude, written in the files: `(note: ...)` inside markdown text, `# NOTE: ...` in code.
- They count at any time during a round, not only on "review": on every message, check the step's files for notes
  and answer each one, before doing whatever the message asks.
- Resolve each note, with the user's decision where it is a choice. Once a note is resolved, Claude deletes that
  note (only the note, nothing around it).
- All notes of a step must be resolved and gone from the files before moving to the next step.

## Setup (once per round)

1. **Settle the design first.** Before building the reference, run the `grilling` skill on the design: every open
   decision is answered before typing starts, so typing is about the code and not the design. A plan the user didn't
   write themselves counts as not yet understood: walk through it first.
2. **Find the reference.**
   - Retyping existing work: the existing branch or commits. Back it up first (e.g. `backup/<topic>` pushed), with
     the user's go, then branch from the commit before it. The backup is the reference and the rollback.
   - New work: Claude implements and tests it in a scratch copy first (scratchpad, or a scratch worktree), and that
     becomes the reference the user types from. Verify it fully (tests, a real run) before handing anything over.
3. **Cut it into steps top-down, as a walking skeleton.** Step 1 starts at the entry point the user can run (a
   route, a CLI command, the public function) and calls the next layer down as a stub. Each later step fills one
   stub, or deepens a naive version (hardcoded value → variable → real logic). After every step the thing runs end
   to end (`curl`, a command, a test of the entry point) and its output gets closer to the goal. Never a sequence
   of self-contained building blocks that only fit together at the end: the user doesn't have the end state, so
   each piece must already have its caller.
4. **Split the steps into "type" and "approve",** and get the user's yes on the split. *Type*: the core logic the
   user must be able to defend. *Approve*: everything else (auth plumbing, wiring, UI, migrations); Claude writes
   it and the user reads a short summary of what changed and why. If the user says "apply" three steps in a row,
   offer to move the remaining steps to approve.
5. **Record the round** in the project's plan file if there is one (PLAN.md or similar): the mode, the reference,
   the steps with their type/approve split, and per step the status and commit. That is how the round survives
   across sessions.

## Each step

1. **Top-down map first.** Open with the position: "Step k of n", one line on what runs once this step is done, and
   what is left after it. Then the overall flow (e.g. `log_model` → lock → pack → `predict`), where this step sits in
   it, and a concrete before/after example of the real data it handles. Only then the edits. Bottom-up steps lose
   the user ("I don't see the big picture").
2. **Tests in place first, red.** Prefer one test at the entry point (the route returns the expected response) that
   goes from "not implemented" to closer and finally green; unit tests only where a piece has edge cases worth
   pinning. Claude writes them into the repo and shows them failing.
3. **Tutorial style, no diffs.** Per edit: what to remove, what replaces it, and why (the concept, and the dead end
   it avoids). Give the signatures and complete, verified code to type. The only placeholders are explicit stubs
   (`raise NotImplementedError`, or a deliberately naive return) that a later step fills. Explain what each
   block does. Diffs are hard to read; don't use them in a round.
4. **Overview, then helper first, called right away.** Open the step with an overview: the pieces in the order
   they'll be typed, one line each on what it does. Then per piece: write the helper complete, and in the same chunk
   call it where it's used and run something (a test, curl) that exercises it. Never type a call to a function that
   doesn't exist yet ("caller first" overshot: the user typed calls to things they hadn't seen). Across steps the
   walking skeleton still holds: the entry point exists from step 1 and runs after every step. Each import arrives
   with its first use; a signature change comes together with all its callers; deletions last, once unreferenced.
   Iterating is fine: a function can be written naive now and rewritten in a later step.
5. **Small chunks.** A step is one commit; a chunk is one logical edit inside it, short enough to read without much
   scrolling on half a wide screen. Don't cut smaller than a logical edit. Each chunk names the file and line to
   open. Assume the user remembers nothing; give the exact commands to run and the expected output.
6. **The user types,** then says "review" (or "done"), or "apply" to have Claude make that step's edits instead.
7. **Review against the reference.** Run the tests and checks; compare with the reference without copying it in.
   The user skips docstrings: check the logic and code first, then add any missing docstrings yourself (in the
   project's style) and rerun the checks; never flag a missing docstring as a problem.
   Differences that are improvements are kept (update the reference). Point out real problems only. Answer and
   resolve any inline notes (see above); the review doesn't pass while notes are left.
8. **Claude commits** the step once the review passes, and updates the plan file's status.
9. **Present the next step in the same message as the review,** in full (position, overview, the complete code to
   type, as in 1–5), but don't write it into the files until the user answers for that step ("next" then typing,
   or "apply").

## After the steps: quiz and "defend it"

- **Keep it short and optional:** two or three questions, offer to skip. Every question must be answerable from
  the code typed this round; point at the file or line it's about. Never ask about logic from later work, and no
  trick questions.
- **Quiz per step:** "what happens if …?", "where would it break?".
- **Colleague questions:** the ones a reviewer would ask (why not the obvious alternative, what's guaranteed and
  what isn't, cost, failure modes, security). The user answers in their own words; Claude corrects against the code
  and the measured numbers.
- **Multiple choice** with AskUserQuestion, about the concepts and the feature, never about language trivia
  (dataclass defaults and the like).

## Style

- Respect the project's own conventions (CLAUDE.md, memories): docstring style, module order, type checker, test
  style.
- Plain language in explanations; one idea per paragraph.
- If the user changes the design mid-round, stop typing: settle the question, record the decision in the plan
  file, then rebuild and retest the reference and re-cut the remaining steps before presenting the next one.
