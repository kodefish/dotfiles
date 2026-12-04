---
name: type-it-yourself
description: Typing round where the user learns code by typing it themselves. Claude builds and tests a reference first, puts the tests in place, then walks through it step by step (top-down map, tutorial style, LSP-clean order), reviews what the user typed and quizzes them. Use when the user asks for a typing round, "type-it-yourself", "I'll type it", "I want to understand every line", or to retype existing work they must defend.
---

# Type it yourself

The user types the important code to understand every line and be able to defend it to colleagues. Claude does
everything around it. What the user types is what gets merged.

## Who does what

- **User:** types the core logic, commits per logical step.
- **Claude:** builds and tests the reference, writes the tests into the repo, explains, reviews, quizzes. Claude also
  owns boilerplate (packaging, wiring, READMEs, test scaffolding) and may write that directly.
- Never edit the user's files during a round unless they say so ("implement it", "fix it"). Running commands to
  check their work is always fine.

## Setup (once per round)

1. **Find the reference.**
   - Retyping existing work: the existing branch or commits. Back it up first (e.g. `backup/<topic>` pushed), with
     the user's go, then branch from the commit before it. The backup is the reference and the rollback.
   - New work: Claude implements and tests it in a scratch copy first (scratchpad, or a scratch worktree), and that
     becomes the reference the user types from. Verify it fully (tests, a real run) before handing anything over.
2. **Cut it into small logical steps**, in the order that makes sense to build it, not the git history. Each step
   is testable on its own.
3. **Record the round** in the project's plan file if there is one (PLAN.md or similar): the mode, the reference,
   the steps, and per step the status and commit. That is how the round survives across sessions.

## Each step

1. **Top-down map first.** The overall flow (e.g. `log_model` → lock → pack → `predict`), where this step sits in
   it, and a concrete before/after example of the real data it handles. Only then the edits. Bottom-up steps lose
   the user ("I don't see the big picture").
2. **Tests in place first, red.** Claude writes this step's tests into the repo and shows them failing.
3. **Tutorial style, no diffs.** Per edit: what to remove, what replaces it, and why (the concept, and the dead end
   it avoids). Give the signatures and complete, verified code to type, never TODO skeletons. Explain what each
   block does. Diffs are hard to read; don't use them in a round.
4. **LSP-clean order,** so the editor never shows errors while typing: inside out. New helpers before their
   callers, each import together with its first use, a signature change together with all its callers (other
   modules included), deletions last, once unreferenced. Still show the end state first (the function the helpers
   serve, as a sketch), so no helper arrives without context.
5. **Small chunks.** Assume the user remembers nothing; give the exact commands to run and the expected output.
6. **The user types,** then says "review" or "done".
7. **Review against the reference.** Run the tests and checks; compare with the reference without copying it in.
   Differences that are improvements are kept (update the reference). Point out real problems only.
8. **The user commits** the step. Update the plan file's status.

## After the steps: quiz and "defend it"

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
- If the user changes the design mid-round, record the decision in the plan file before continuing.
